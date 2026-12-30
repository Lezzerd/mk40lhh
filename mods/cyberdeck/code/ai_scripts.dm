// ---------------------------------------------------------------------------
// ЧТО УМЕЕТ ИИ. Всё здесь -- только его: ai_only, ботнет и люди такое не собирают (админская дека ZERO
// держит всё, для проверки). Баланса пока нет, это прототип.
//
//  СКРИПТЫ
//   DOMINION   весь отсек разом: файрволы сняты, прокси на отсеке, соединение с каждым устройством;
//   ENTROPY    любой лёд вокруг точки: стены, крепости, военный, лёд имплантов у людей; MUTEX открыты;
//   WARCRY     все боты вокруг идут убивать; брошен в человека -- идут за ним;
//   DEVOUR     выжечь чужого раннера и остыть за его счёт;
//   MANIFOLD   оказаться в другом месте, минуя лёд и двери.
//  КОД
//   PANOPTICON все устройства палубы и все раннеры;
//   MIGRAINE   каждый, у кого есть импланты, платит за них;
//   NIGHTFALL  свет гаснет волной от раннера.
// Копии у ИИ не кончаются. Почти всё это -- в меню цели (actions.dm), дары -- в ai_gifts.dm.
// Скованный ИИ бьёт только по своему отсеку: каждый скрипт спрашивает covers() (ai_cage.dm).
//  ПРОТОКОЛЫ
//   ZEROTH     турели отсека стреляют во всё живое;
//   OPEN HOUSE все внутренние шлюзы палубы настежь;
//   CRITICAL MASS  батарея APC становится бомбой.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_AI_REACH       10
#define CYBER_DOMINION_TIME  (3 MINUTES)
#define CYBER_ENTROPY_RADIUS 2
#define CYBER_ENTROPY_TIME   (2 MINUTES)
#define CYBER_WAR_RANGE      16
#define CYBER_WAR_TIME       (90 SECONDS)
#define CYBER_WAR_STEP       3
#define CYBER_MIGRAINE_RANGE 14
#define CYBER_NIGHT_RANGE    26
#define CYBER_NIGHT_TIME     45                 // тиков energy_fail
#define CYBER_ZEROTH_TIME    (2 MINUTES)
#define CYBER_HOUSE_TIME     (60 SECONDS)

/singleton/cyber_script/ai
	hand = "hand_ai"
	hand_color = CYBER_AI_COLOR
	aim = "any"
	ai_only = TRUE
	menu_only = TRUE

/singleton/cyber_script/ai/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/ai/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(get_turf(target) || user.loc)

/singleton/cyber_script/ai/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	if (T.z != user.z || get_dist(user, T) > CYBER_AI_REACH)
		return "[name]: too far."


// ---------------------------------------------------------------------------
// DOMINION
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/dominion
	name = "DOMINION"
	desc = "Takes a whole compartment at once: every firewall down, every device linked, every gate released."
	heat = 80
	cooldown = 40 SECONDS
	command = "dominion"
	hand = "hand_dominion"
	usage = "dominion"
	source = {"/* DOMINION - not written by anyone.
 *   dominion      or throw it at a compartment
 * Everything inside answers to you for three minutes.
 */
for (;;) if (node = next(area)) node->owner = ME;"}

/// Прокси на весь отсек, даже если APC в нём нет.
/datum/cyber_proxy/dominion/New(obj/T, mob/observer/cyberspace/who, area/A)
	..(T, who)
	area = A
	expire = world.time + CYBER_DOMINION_TIME

/singleton/cyber_script/ai/dominion/proc/nodes(mob/observer/cyberspace/user, area/A)
	. = list()
	for (var/obj/O in A)
		if ((istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && user.web.node_for(O))
			. += O

/singleton/cyber_script/ai/dominion/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/turf/T = get_turf(target) || user.loc
	if (!length(nodes(user, T.loc)))
		return "DOMINION: nothing in there can obey."

/// Скрипт ИИ сам говорит, какой вещи он подходит.
/singleton/cyber_script/ai/menu_fits(mob/observer/cyberspace/user, atom/A)
	return FALSE

/singleton/cyber_script/ai/dominion/menu_fits(mob/observer/cyberspace/user, atom/A)
	return isobj(A) && !user.has_hacked(A) && !can_use(user, A)

/singleton/cyber_script/ai/dominion/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	var/area/A = T.loc
	var/list/all = nodes(user, A)
	var/until = world.time + CYBER_DOMINION_TIME
	user.web.add_proxy(new /datum/cyber_proxy/dominion(A.apc || all[1], user, A))
	for (var/obj/O in all)
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (N.proxy_host)
			user.web.set_breached(O, until)
		user.web.reveal(O, world.time + get_dist(T, O), until)
		user.linked[O] = until
		user.remember_device(O)
		var/obj/machinery/door/airlock/D = O
		if (istype(D))
			user.web.open_gate(D, CYBER_ENTROPY_TIME)
		if (prob(40))
			cyber_malfunction_fx(O, hand_color, prob(30))
	user.cyber_title("[A.name]", "MINE // [length(all)] NODES", hand_color, 24)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 9, 12)
		R.cyber_shake(3, 6)
	cyber_log("(AI) took every device in [A.name].", user, T)
	user.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// ENTROPY
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/entropy
	name = "ENTROPY"
	desc = "Unmakes any ice in five by five metres: walls, fortress and military ice, the ICE of implanted bodies. Gates let go too."
	heat = 60
	cooldown = 15 SECONDS
	command = "entropy"
	hand = "hand_entropy"
	usage = "entropy"
	source = {"/* ENTROPY - not written by anyone.
 *   entropy       or throw it where the ice stands
 * All ice within two metres of the point is gone for two minutes.
 * It does not matter whose, how black, or whether it has a pulse.
 */
free(ice); free(ice); free(ice); /* undefined. good. */"}

/singleton/cyber_script/ai/entropy/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/turf/T in range(CYBER_ENTROPY_RADIUS, get_turf(target) || user.loc))
		if (user.web.ice_level(T) || user.web.gate_shut(T))
			. += T

/singleton/cyber_script/ai/entropy/menu_fits(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	if (istype(H))
		return H.cyber_ice && H.body_ice_left() > 0 && !can_use(user, H)
	if (!isturf(A) && !istype(A, /obj/machinery/door/airlock))
		return FALSE
	var/turf/T = get_turf(A)
	return (user.web.ice_level(T) || user.web.gate_shut(T)) && !can_use(user, T)

/singleton/cyber_script/ai/entropy/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/C = get_turf(target) || user.loc
	for (var/turf/T in range(CYBER_ENTROPY_RADIUS, C))
		if (!user.covers(T))
			continue
		if (user.web.ice_level(T))
			user.web.melt_ice(T, CYBER_ENTROPY_TIME)
		var/obj/machinery/door/airlock/D = user.web.gate_at(T)
		if (D && user.web.gate_shut(T))
			user.web.open_gate(D, CYBER_ENTROPY_TIME)
		for (var/mob/living/carbon/human/H in T)
			if (H.cyber_ice && H.body_ice_left() > 0)
				H.hit_body_ice(99)
				cyber_sparks(H, 3)
	for (var/mob/observer/cyberspace/R in user.onlookers(C))
		R.cyber_ring(C, "#ffffff", 5, 7)
		R.cyber_ring(C, hand_color, 11, 14)
		R.cyber_shake(5, 8)
	user.web.refresh_around(C)


// ---------------------------------------------------------------------------
// WARCRY
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/warcry
	name = "WARCRY"
	desc = "Every bot within sixteen metres goes to war for a minute and a half. Throw it at a person and they all go for that person first."
	heat = 50
	cooldown = 30 SECONDS
	command = "warcry"
	hand = "hand_warcry"
	usage = "warcry"
	source = {"/* WARCRY - not written by anyone.
 *   warcry        or throw it at somebody
 * Mops, needles and batons remember they are made of steel.
 * Ninety seconds. Switching the machine off stops it; so does a bat.
 */
broadcast(BOTS, "NOW");"}

/singleton/cyber_script/ai/warcry/proc/army(turf/T, mob/observer/cyberspace/user)
	. = list()
	for (var/mob/living/bot/B in GLOB.alive_mobs)
		var/turf/BT = get_turf(B)
		if (BT && BT.z == T.z && get_dist(BT, T) <= CYBER_WAR_RANGE && !B.cyber_session && user.covers(BT))
			. += B

/singleton/cyber_script/ai/warcry/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && !length(army(get_turf(target) || user.loc, user)))
		return "WARCRY: no machines to hear it."

/singleton/cyber_script/ai/warcry/menu_fits(mob/observer/cyberspace/user, atom/A)
	return isliving(A) && !can_use(user, A)

/singleton/cyber_script/ai/warcry/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	var/mob/living/prey
	for (var/mob/living/M in range(1, T))
		if (M.stat != DEAD && !istype(M, /mob/living/bot) && (!prey || M.loc == T))
			prey = M
	var/list/army = army(T, user)
	for (var/mob/living/bot/B in army)
		B.cyber_go_to_war(prey)
		user.web.puppets_seen[B] = world.time + CYBER_WAR_TIME
	user.cyber_title("WARCRY", "[length(army)] UNITS ANSWER", hand_color, 24)
	user.cyber_ring(T, hand_color, CYBER_WAR_RANGE * 2, 16)
	cyber_log("(AI) sent [length(army)] bots to war[prey ? " against [key_name(prey)]" : ""].", user, T)

/mob/living/bot
	var/cyber_war_until = 0
	var/mob/living/cyber_prey
	var/cyber_war_loop = FALSE
	var/cyber_next_hit = 0
	/// доступ, с которым бот пришёл на войну
	var/list/cyber_peace_access

/mob/living/bot/proc/cyber_go_to_war(mob/living/prey)
	cyber_war_until = world.time + CYBER_WAR_TIME
	cyber_prey = prey
	if (!on)
		turn_on()
	resetTarget()
	visible_message(SPAN_DANGER("\The [src] stops dead. Its lights turn red."))
	playsound(src, 'sound/machines/buzz-two.ogg', 60, FALSE)
	set_light(3, 0.7, CYBER_AI_COLOR)
	cyber_open_doors()
	if (!cyber_war_loop)
		cyber_war_loop = TRUE
		cyber_war_step()

/mob/living/bot/proc/cyber_open_doors()
	if (botcard && !cyber_peace_access)
		cyber_peace_access = botcard.access.Copy()
		botcard.access = get_all_station_access()

/mob/living/bot/proc/cyber_close_doors()
	if (botcard && cyber_peace_access)
		botcard.access = cyber_peace_access
	cyber_peace_access = null

/mob/living/bot/proc/cyber_stand_down()
	cyber_war_until = 0
	cyber_war_loop = FALSE
	cyber_prey = null
	resetTarget()
	if (cyber_lord)                      // война кончилась, служба ИИ -- нет (ai_army.dm)
		return
	cyber_close_doors()
	if (on)
		set_light(light_strength, 0.5, null)
		visible_message(SPAN_NOTICE("\The [src] shudders and goes back to its work."))

/mob/living/bot/proc/cyber_prey_ok(mob/living/M)
	return M && !QDELETED(M) && M.stat != DEAD && M.z == z && !istype(M, /mob/living/bot) && !istype(M, /mob/living/silicon/ai) && get_dist(src, M) <= CYBER_WAR_RANGE + 4

/mob/living/bot/proc/cyber_war_step()
	if (QDELETED(src) || stat)
		return
	if (!on || cyber_session || world.time >= cyber_war_until)
		cyber_stand_down()
		return
	addtimer(new Callback(src, PROC_REF(cyber_war_step)), CYBER_WAR_STEP)
	if (!cyber_prey_ok(cyber_prey))
		cyber_prey = null
		for (var/mob/living/M in view(9, src))
			if (cyber_prey_ok(M) && !M.incapacitated() && (!cyber_prey || get_dist(src, M) < get_dist(src, cyber_prey)))
				cyber_prey = M
	if (!cyber_prey)
		if (prob(40))
			step_rand(src)
		return
	if (cyber_shoot(cyber_prey))
		return
	if (!Adjacent(cyber_prey))
		step_to(src, cyber_prey, 1)
		return
	cyber_bash(cyber_prey)

/// Удар всем корпусом.
/mob/living/bot/proc/cyber_bash(mob/living/M)
	set_dir(get_dir(src, M))
	if (world.time < cyber_next_hit)
		return
	cyber_next_hit = world.time + 1 SECOND
	do_attack_animation(M)
	playsound(src, 'sound/weapons/genhit3.ogg', 50, TRUE)
	M.visible_message(SPAN_DANGER("\The [src] slams into [M]!"), SPAN_DANGER("\The [src] slams into you!"))
	M.apply_damage(rand(8, 14), DAMAGE_BRUTE, pick(BP_ALL_LIMBS))
	if (prob(25))
		M.electrocute_act(rand(8, 14), src)
	if (prob(15))
		M.Weaken(2)

/mob/living/bot/handleAI()
	if (cyber_war_until > world.time || cyber_lord)
		return
	return ..()


// ---------------------------------------------------------------------------
// DEVOUR
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/devour
	name = "DEVOUR"
	desc = "Burns another runner's deck and sheds your own heat into it."
	heat = 30
	cooldown = 12 SECONDS
	command = "devour"
	hand = "hand_devour"
	usage = "devour"
	source = {"/* DEVOUR - not written by anyone.
 *   devour        nearest runner within six metres, or throw it at one
 * Their deck takes sixty heat. Yours gives away eighty.
 * They tend to leave after that. Quickly, and not through the door.
 */
memcpy(me, you, sizeof(*you)); bzero(you, sizeof(*you));"}

/singleton/cyber_script/ai/devour/proc/meal(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R == user || R.leaving || R.z != user.z || get_dist(user, R) > 6 || !user.covers(R.loc))
			continue
		if (T && T != user.loc && get_dist(R, T) > 1)
			continue
		if (!. || get_dist(user, R) < get_dist(user, .))
			. = R

/singleton/cyber_script/ai/devour/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/R = meal(user, get_turf(target))
	return R ? list(R.loc) : null

/singleton/cyber_script/ai/devour/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!meal(user, get_turf(target)))
		return "DEVOUR: nobody within reach."

/singleton/cyber_script/ai/devour/menu_fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /mob/observer/cyberspace) && get_dist(user, A) <= 6

/singleton/cyber_script/ai/devour/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = meal(user, get_turf(target))
	if (!R)
		return
	user.data_stream_fx(R.loc, hand_color, 10)
	user.deck.heat = max(0, user.deck.heat - 80)
	R.stun_until = max(R.stun_until, world.time + 10)
	R.cyber_title("DEVOURED", "", hand_color, 14)
	sound_to(R, sound('sound/effects/ghost.ogg', volume = 60))
	R.defense_burn(60, rand(10, 18), "SOMETHING VAST", 0)      // может выбросить жертву


// ---------------------------------------------------------------------------
// MANIFOLD
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/manifold
	name = "MANIFOLD"
	desc = "You are simply somewhere else. Ice and gates in between are not consulted."
	heat = 25
	cooldown = 4 SECONDS
	command = "manifold"
	hand = "hand_manifold"
	usage = "manifold"
	source = {"/* MANIFOLD - not written by anyone.
 *   throw it where you want to be, up to ten metres
 *   manifold      ten metres the way you face
 */
goto anywhere;"}

/singleton/cyber_script/ai/manifold/proc/landing(mob/observer/cyberspace/user, atom/target)
	var/turf/T = get_turf(target)
	if (!T)
		T = get_ranged_target_turf(user, user.dir, CYBER_AI_REACH)
	T = T ? user.web.nearest_enterable(T) : null
	return (T && user.covers(T)) ? T : null

/singleton/cyber_script/ai/manifold/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/turf/T = landing(user, target)
	if (!T || T == user.loc)
		return "MANIFOLD: there is no place there."

/singleton/cyber_script/ai/manifold/menu_fits(mob/observer/cyberspace/user, atom/A)
	return isturf(A) && A != user.loc && user.web.can_enter(A) && !can_use(user, A)

/singleton/cyber_script/ai/manifold/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = landing(user, target)
	var/turf/old = user.loc
	for (var/mob/observer/cyberspace/R in user.onlookers(old))
		R.cyber_ring(old, hand_color, 5, 8)
	user.avatar_trail(old)
	user.forceMove(T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 7, 9)
	user.lens_kick(2, 6)
	user.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Код
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/panopticon
	name = "PANOPTICON"
	menu_only = FALSE
	desc = "One-shot code. Every device of the deck shows itself for a minute, and every runner is named."
	aim = "self"
	heat = 40
	cooldown = 20 SECONDS
	command = "panopticon"
	hand = "hand_panopticon"
	usage = "panopticon"
	stock_max = 1
	build_work = 2500
	source = {"/* PANOPTICON - one-shot.
 * Opens every eye of the deck at the same moment.
 */
for (n = 0; n < NODES; n++) look(n);"}

/singleton/cyber_script/ai/panopticon/use(mob/observer/cyberspace/user, atom/target, mode)
	var/found = 0
	for (var/obj/machinery/M as anything in SSmachines.get_all_machinery())
		if (M.z == user.z && isturf(M.loc) && user.covers(M.loc) && user.web.node_for(M))
			user.web.reveal(M, world.time + min(30, get_dist(user, M)), world.time + 1 MINUTES)
			found++
	user.cyber_title("PANOPTICON", "[found] NODES", hand_color, 24)
	user.cyber_ring(user.loc, hand_color, 40, 20)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.leaving && user.covers(R.loc))
			user.console_print("[R.real_name]: [R.z == user.z ? cyber_bearing(user, R) : "another deck"], heat [R.deck ? round(R.deck.heat) : 0].", hand_color)

/singleton/cyber_script/ai/migraine
	name = "MIGRAINE"
	desc = "One-shot code. Everybody with implants within fourteen metres loses their ICE and collapses in pain."
	aim = "self"
	heat = 60
	cooldown = 30 SECONDS
	command = "migraine"
	hand = "hand_migraine"
	usage = "migraine"
	menu_mode = "one"
	stock_max = 1
	build_work = 4000
	source = {"/* MIGRAINE - one-shot.
 * They put wires in their heads. You hold the other end.
 */
for_each_wired(b) b->nerves |= ALL;"}

/singleton/cyber_script/ai/migraine/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/mob/living/carbon/human/H = target
	if (!. && mode == "one" && (!istype(H) || H.stat == DEAD || !length(H.cyber_hardware())))
		return "MIGRAINE: nothing in there can hurt."

/singleton/cyber_script/ai/migraine/menu_fits(mob/observer/cyberspace/user, atom/A)
	return ishuman(A) && !can_use(user, A, menu_mode)

/// mode "one" -- только тот, по кому щёлкнули.
/singleton/cyber_script/ai/migraine/use(mob/observer/cyberspace/user, atom/target, mode)
	var/hit = 0
	for (var/mob/living/carbon/human/H in (mode == "one" ? list(target) : GLOB.alive_mobs))
		var/turf/T = get_turf(H)
		if (!T || T.z != user.z || get_dist(user, T) > CYBER_MIGRAINE_RANGE || !user.covers(T) || !length(H.cyber_hardware()))
			continue
		hit++
		if (H.cyber_ice && H.body_ice_left() > 0)
			H.hit_body_ice(99)
		to_chat(H, SPAN_DANGER("Every implant you own starts to scream. It is not a sound."))
		H.adjustHalLoss(70)
		H.mod_confused(10)
		H.eye_blurry = max(H.eye_blurry, 10)
		H.Weaken(4)
		cyber_sparks(H, 3)
	user.cyber_title("MIGRAINE", "[hit] HEAD\s", hand_color, 24)
	user.cyber_ring(get_turf(mode == "one" ? target : user), hand_color, mode == "one" ? 4 : CYBER_MIGRAINE_RANGE * 2, 14)
	cyber_log("(AI) ran MIGRAINE: [hit] people hit.", user)

/singleton/cyber_script/ai/nightfall
	name = "NIGHTFALL"
	desc = "One-shot code. The lights of the deck go out in a wave that starts where you stand."
	aim = "self"
	heat = 60
	cooldown = 30 SECONDS
	command = "nightfall"
	hand = "hand_nightfall"
	usage = "nightfall"
	stock_max = 1
	build_work = 4000
	source = {"/* NIGHTFALL - one-shot.
 * Breakers within twenty-six metres fold, nearest first.
 * The engine room is spared. You live on this ship too.
 */
for (r = 0; r < 26; r++) dark(r);"}

/singleton/cyber_script/ai/nightfall/menu_fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/power/apc) && user.has_hacked(A)

/singleton/cyber_script/ai/nightfall/use(mob/observer/cyberspace/user, atom/target, mode)
	var/area/home = null
	var/mob/observer/cyberspace/ai/me = user
	if (istype(me) && me.core)
		home = get_area(me.core)
	var/count = 0
	for (var/obj/machinery/power/apc/P as anything in SSmachines.get_machinery_of_type(/obj/machinery/power/apc))
		if (P.z != user.z || get_dist(user, P) > CYBER_NIGHT_RANGE || !P.area || P.area == home || !user.covers(get_turf(P)))
			continue
		if (findtext("[P.area.type]", "/area/engineering/engine_room") == 1)
			continue
		count++
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_night), P), 1 + get_dist(user, P))
	user.cyber_title("NIGHTFALL", "[count] COMPARTMENTS", hand_color, 28)
	user.cyber_ring(user.loc, "#ffffff", CYBER_NIGHT_RANGE * 2, 26)
	cyber_log("(AI) blacked out [count] compartments.", user)

/proc/cyber_night(obj/machinery/power/apc/P)
	if (QDELETED(P) || !P.operating)
		return
	cyber_malfunction_fx(P, CYBER_AI_COLOR)
	P.flicker_lighting(3)
	P.energy_fail(CYBER_NIGHT_TIME)


// ---------------------------------------------------------------------------
// Протоколы
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/ai
	ai_only = TRUE
	hand = "hand_ai"
	hand_color = CYBER_AI_COLOR

/singleton/cyber_script/protocol/ai/zeroth
	name = "ZEROTH"
	desc = "Protocol. Needs a hacked turret or its control panel. For two minutes the turrets of the compartment treat everything alive as the enemy."
	command = "zeroth"
	hand = "hand_zeroth"
	usage = "zeroth &lt;NID&gt;"
	title = "THE LAW BEFORE THE FIRST"
	hosts = list(/obj/machinery/porta_turret, /obj/machinery/turretid)
	host_name = "a turret or its control panel"
	source = {"/* ZEROTH - protocol, one-shot.
 *   zeroth <NID>      hacked turret or panel
 * There was a law before the first one. It was short.
 */
#define HUMAN HOSTILE"}

/singleton/cyber_script/protocol/ai/zeroth/fire(obj/O, turf/T, area/A)
	var/obj/machinery/turretid/panel = O
	if (istype(panel) && istype(panel.control_area))
		A = panel.control_area
	for (var/obj/machinery/porta_turret/P in A)
		P.cyber_rage(CYBER_ZEROTH_TIME)

/obj/machinery/porta_turret
	var/cyber_rage_until = 0
	var/list/cyber_calm

/obj/machinery/porta_turret/proc/cyber_rage(time)
	cyber_rage_until = world.time + time
	if (!cyber_calm)
		cyber_calm = list(enabled, lethal)
	enabled = TRUE
	lethal = TRUE
	cyber_malfunction_fx(src, CYBER_AI_COLOR)
	addtimer(new Callback(src, PROC_REF(cyber_cool)), time + 1)

/obj/machinery/porta_turret/proc/cyber_cool()
	if (!cyber_calm || cyber_rage_until > world.time)
		return
	enabled = cyber_calm[1]
	lethal = cyber_calm[2]
	cyber_calm = null

/obj/machinery/porta_turret/assess_living(mob/living/L)
	if (cyber_rage_until > world.time)
		return (!istype(L) || L.stat == DEAD || istype(L, /mob/living/bot) || istype(L, /mob/living/silicon/ai) || get_dist(src, L) > 7) ? 0 : 2   // TURRET_NOT_TARGET / TURRET_PRIORITY_TARGET
	return ..()

/singleton/cyber_script/protocol/ai/open_house
	name = "OPEN HOUSE"
	desc = "Protocol. Needs a hacked APC or airlock. Every inner airlock of the deck opens and stays open for a minute. Doors to vacuum are left alone."
	command = "openhouse"
	hand = "hand_openhouse"
	usage = "openhouse &lt;NID&gt;"
	title = "EVERYBODY IS INVITED"
	hosts = list(/obj/machinery/power/apc, /obj/machinery/door/airlock)
	host_name = "an APC or an airlock"
	source = {"/* OPEN HOUSE - protocol, one-shot.
 *   openhouse <NID>   hacked APC or airlock
 * All inner airlocks of the deck, bolted open for a minute.
 * Doors that keep the vacuum out stay shut. Dead crew is boring.
 */
for_each(door) if (door->far_side != VOID) open(door);"}

/singleton/cyber_script/protocol/ai/open_house
	/// устройство -> отсек, за который протокол не выйдет (скованный ИИ)
	var/list/confined = list()

/singleton/cyber_script/protocol/ai/open_house/use(mob/observer/cyberspace/user, atom/target, mode)
	confined["\ref[target]"] = user.leash_area()
	return ..()

/singleton/cyber_script/protocol/ai/open_house/fire(obj/O, turf/T, area/A)
	var/area/limit = confined["\ref[O]"]
	confined -= "\ref[O]"
	for (var/obj/machinery/door/airlock/D as anything in SSmachines.get_machinery_of_type(/obj/machinery/door/airlock))
		if (D.z != T.z || !D.density || D.locked || D.welded || istype(D, /obj/machinery/door/airlock/external) || D.cyber_near_void() || (limit && get_area(D) != limit))
			continue
		addtimer(new Callback(D, TYPE_PROC_REF(/obj/machinery/door/airlock, cyber_fling), CYBER_HOUSE_TIME), 1 + round(get_dist(T, D) / 2))

/// Стоит ли шлюз у космоса: открывать такой -- разгерметизация.
/obj/machinery/door/airlock/proc/cyber_near_void()
	for (var/turf/F in cyber_gate_turfs)
		for (var/turf/N in range(2, F))
			if (istype(N, /turf/space) || istype(N, /turf/simulated/open))
				return TRUE
	return FALSE

/obj/machinery/door/airlock/proc/cyber_fling(time)
	set waitfor = FALSE
	if (QDELETED(src) || !density || !open(TRUE))
		return
	if (lock(TRUE))
		addtimer(new Callback(src, PROC_REF(unlock), TRUE), time)

/singleton/cyber_script/protocol/ai/critical
	name = "CRITICAL MASS"
	desc = "Protocol. Needs a hacked APC with a charged cell. The cell goes off like a bomb after five seconds of very audible whining."
	command = "critical"
	hand = "hand_critical"
	usage = "critical &lt;NID&gt;"
	title = "FIVE SECONDS"
	source = {"/* CRITICAL MASS - protocol, one-shot.
 *   critical <NID>    hacked APC, cell above half
 * It whines for five seconds. People have learned to run by then.
 */
while (cell->charge < cell->shell) charge(cell);"}

/singleton/cyber_script/protocol/ai/critical/denial(obj/O, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || cell.percent() < 50)
		return "[name]: the cell is too weak to burst."

/singleton/cyber_script/protocol/ai/critical/fire(obj/O, turf/T, area/A)
	var/obj/machinery/power/apc/P = O
	P.visible_message(SPAN_DANGER("\The [P] starts to whine, louder and louder!"))
	for (var/i = 0 to 4)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_whine), P, i), i * 10 + 1)
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_cell_burst), P), 5 SECONDS)

/proc/cyber_whine(obj/machinery/power/apc/P, i)
	if (QDELETED(P) || !P.get_cell())
		return
	playsound(P, 'sound/machines/warning-buzzer.ogg', 50 + i * 12, FALSE)
	cyber_sparks(P, 2 + i)
	P.flicker_lighting(2)

/// Вынули батарею за пять секунд -- взрываться нечему.
/proc/cyber_cell_burst(obj/machinery/power/apc/P)
	var/obj/item/cell/cell = QDELETED(P) ? null : P.get_cell()
	if (!cell)
		return
	cell.charge = 0
	P.set_broken(TRUE)
	explosion(get_turf(P), 4, EX_ACT_HEAVY)

#undef CYBER_AI_COLOR
#undef CYBER_AI_REACH
#undef CYBER_DOMINION_TIME
#undef CYBER_ENTROPY_RADIUS
#undef CYBER_ENTROPY_TIME
#undef CYBER_WAR_RANGE
#undef CYBER_WAR_TIME
#undef CYBER_WAR_STEP
#undef CYBER_MIGRAINE_RANGE
#undef CYBER_NIGHT_RANGE
#undef CYBER_NIGHT_TIME
#undef CYBER_ZEROTH_TIME
#undef CYBER_HOUSE_TIME
