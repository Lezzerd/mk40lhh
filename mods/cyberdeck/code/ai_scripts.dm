// ---------------------------------------------------------------------------
// ЧТО УМЕЕТ ИИ. Всё здесь -- только его: ai_only, ботнет и люди такое не собирают (админская дека ZERO
// держит всё, для проверки). Баланса пока нет, это прототип.
//
//  СКРИПТЫ
//   DOMINION   весь отсек разом: файрволы сняты, прокси на отсеке, соединение с каждым устройством;
//   ENTROPY    любой лёд вокруг точки: стены, крепости, военный, лёд имплантов у людей; MUTEX открыты;
//   CONSCRIPT  все боты отсека -- в отряд ИИ (ai_army.dm);
//   SEIZE      захватить станок и пользоваться им по-своему (ai_seize.dm);
//   COLLAPSE   сжать саму Сеть вокруг цели (ai_collapse.dm).
//  КОД
//   NIGHTFALL  гаснет отсек и все, что с ним граничат.
// Копии у ИИ не кончаются. Почти всё это -- в меню цели (actions.dm).
// Устройства отсека, в котором он стоит, ИИ видит всегда, без PING (ai_collapse.dm).
// Скованный ИИ бьёт только по своему отсеку: каждый скрипт спрашивает covers() (ai_cage.dm).
//  ПРОТОКОЛЫ
//   CRITICAL MASS  батарея APC становится бомбой.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_AI_REACH       10
#define CYBER_DOMINION_TIME  (3 MINUTES)
#define CYBER_ENTROPY_RADIUS 2
#define CYBER_ENTROPY_TIME   (2 MINUTES)
#define CYBER_WAR_RANGE      16
#define CYBER_NIGHT_TIME     45                 // тиков energy_fail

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
// CONSCRIPT
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/conscript
	name = "CONSCRIPT"
	menu_only = FALSE
	desc = "Every working bot in a compartment stops what it was built for and waits for you."
	heat = 40
	cooldown = 30 SECONDS
	command = "conscript"
	hand = "hand_warcry"
	usage = "conscript"
	source = {"/* CONSCRIPT - no author, no date.
 *   conscript, or throw it into a room
 * Floor scrubbers first, then the ones with batons.
 * They do not salute. They stop asking.
 */
foreach (unit in room) unit->master = ME;"}

/singleton/cyber_script/ai/conscript/proc/recruits(turf/T)
	. = list()
	for (var/mob/living/bot/B in range(CYBER_NODE_VIEW, T))
		if (get_area(B) == get_area(T) && !B.cyber_lord && !B.stat && !B.client && !B.cyber_session)
			. += B

/singleton/cyber_script/ai/conscript/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && !length(recruits(get_turf(target) || user.loc)))
		return "CONSCRIPT: no idle machines in that compartment."

/singleton/cyber_script/ai/conscript/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !me.core)
		return
	var/turf/T = get_turf(target) || user.loc
	var/list/taken = list()
	for (var/mob/living/bot/B in recruits(T))
		if (me.covers(get_turf(B)) && B.cyber_enlist(me.core))
			taken += B
			user.data_stream_fx(get_turf(B), hand_color, 3)
	user.cyber_ring(T, hand_color, CYBER_NODE_VIEW, 9)
	me.select_units(taken)
	cyber_log("(AI) conscripted [length(taken)] bots in [cyber_area_name(T)].", user, T)


// ---------------------------------------------------------------------------
// Боты: доступ и удар (служба -- ai_army.dm)
// ---------------------------------------------------------------------------
/mob/living/bot
	var/cyber_next_hit = 0
	/// доступ, с которым бот пришёл на службу
	var/list/cyber_peace_access

/mob/living/bot/proc/cyber_open_doors()
	if (botcard && !cyber_peace_access)
		cyber_peace_access = botcard.access.Copy()
		botcard.access = get_all_station_access()

/mob/living/bot/proc/cyber_close_doors()
	if (botcard && cyber_peace_access)
		botcard.access = cyber_peace_access
	cyber_peace_access = null

/mob/living/bot/proc/cyber_prey_ok(mob/living/M)
	return M && !QDELETED(M) && M.stat != DEAD && M.z == z && !istype(M, /mob/living/bot) && !istype(M, /mob/living/silicon/ai) && get_dist(src, M) <= CYBER_WAR_RANGE + 4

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
	if (cyber_lord)
		return
	return ..()


// ---------------------------------------------------------------------------
// Код
// ---------------------------------------------------------------------------

/singleton/cyber_script/ai/nightfall
	name = "NIGHTFALL"
	desc = "One-shot code. A compartment goes dark, and so does everything that shares a wall with it."
	heat = 60
	cooldown = 30 SECONDS
	command = "nightfall"
	hand = "hand_nightfall"
	usage = "nightfall"
	stock_max = 1
	build_work = 4000
	source = {"/* NIGHTFALL - one-shot.
 * Give it a breaker. It folds that room and every room behind its walls.
 * The engine room is spared. You live on this ship too.
 */
dark(here); foreach (room touching here) dark(room);"}

/singleton/cyber_script/ai/nightfall/menu_fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/power/apc) && user.has_hacked(A)

/// Отсек и все, кто делит с ним стену: зона -> расстояние от неё до центра темноты.
/proc/cyber_near_areas(area/A, turf/from)
	. = list()
	.[A] = 0
	for (var/turf/T in A)
		if (T.z != from.z)
			continue
		// два шага: между отсеками обычно стоит стена, и она чья-то
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			for (var/i = 1 to 2)
				var/area/B = N ? N.loc : null
				if (B && B != A && isnull(.[B]) && B.requires_power && B.apc)
					.[B] = get_dist(from, N)
				N = N ? get_step(N, d) : null

/singleton/cyber_script/ai/nightfall/use(mob/observer/cyberspace/user, atom/target, mode)
	var/area/home = null
	var/mob/observer/cyberspace/ai/me = user
	if (istype(me) && me.core)
		home = get_area(me.core)
	var/turf/center = get_turf(target) || user.loc
	var/obj/machinery/power/apc/first = target
	var/list/dark = cyber_near_areas(istype(first) ? first.area : center.loc, center)
	var/count = 0
	for (var/area/A in dark)
		var/obj/machinery/power/apc/P = A.apc
		if (!P || A == home || !user.covers(get_turf(P)) || findtext("[A.type]", "/area/engineering/engine_room") == 1)
			continue
		count++
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_night), P), 1 + min(20, dark[A]))
	user.cyber_title("NIGHTFALL", "[count] COMPARTMENTS", hand_color, 28)
	user.cyber_ring(center, "#ffffff", CYBER_NODE_VIEW * 2, 20)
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
#undef CYBER_NIGHT_TIME
