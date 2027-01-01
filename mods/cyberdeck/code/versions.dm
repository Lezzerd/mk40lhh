// ---------------------------------------------------------------------------
// ЧУЖИЕ ВЕРСИИ скриптов, кода и протоколов. Правила -- brands.dm. Все добываются схематиками из Сети.
//
//  SHIV   HI-CLEAVER (Hephaestus), HAT TRICK (Кибер-Джекс)     LANCE   MK-4 LANCE (Флот ЦПСС), ROCKHOUND 200 (Grayson)
//  PARRY      COUNTERBATTERY (SAARE)                             HOOK    KEELHAUL (Мародёры Горлекса)
//  AEGIS     BULWARK CP-2 (PCRC)                                 PING    PRESS PASS (Astro Media), CASEFILE (СИБИ)
//  CRACK      DUOTOMY (Zeng-Hu)                            TAPEWORM  SPECIMEN 9 (Xynergy)
//  TRAINER    FREE SAMPLE (Вольный Торговый Союз)              PEREKUP MOTION 88121 (Morpheus)
//  код:       SEED -- BEACON (StarLink Union), SERIAL -- SITE LICENSE (DAIS),
//             LOGIC BOMB -- HI-DOUBLETAP (Hephaestus), WILDCAT (КосПут)
//  протоколы: DRUZHBA -- EE CASCADE (Einstein Engines), WINTER -- DISTRICT HEAT (SeptEnergo)
// ---------------------------------------------------------------------------
#define CYBER_TESAK_LOST     (30 SECONDS)
#define CYBER_TESAK_REST     15
#define CYBER_BUR_PULSES     8
#define CYBER_BUR_STEP       5
#define CYBER_BUR_REACH      2
#define CYBER_LEASH_TIME     (4 SECONDS)
#define CYBER_TRACK_TIME     (3 MINUTES)
#define CYBER_TRACK_MAX      14
#define CYBER_FREE_TIME      (6 MINUTES)
#define CYBER_TWIN_RANGE     5
#define CYBER_STRIKE_TIME    (10 SECONDS)
#define CYBER_CHAIN_REACH    4
#define CYBER_BANYA_TEMP     (T0C + 75)

// ---------------------------------------------------------------------------
// SHIV: Hephaestus. Тяжёлый, медленный, домой сам не идёт -- за ним надо сходить.
// ---------------------------------------------------------------------------
/singleton/cyber_script/shiv/heavy
	name = "HI-CLEAVER"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/shiv
	desc = "A slab of an edge. Hits twice as hard as a SHIV and flies like a door. There is no thread on it: go and pick it up."
	heat = 9
	cooldown = 8
	command = "cleaver"
	usage = "cleaver"
	hand_color = "#ff9a3c"
	crew = null
	schematic_weight = 4
	schematic_power = 40
	source = {"on "cleaver" or release(ANYWHERE):
  throw(slab, 7); slab.thread = NULL
  // thread removed: snapped in 100% of tests
  owner walks. owner picks it up. see manual 4.2, Lifting"}

/singleton/cyber_script/shiv/heavy/cast(mob/observer/cyberspace/user, turf/T, charged)
	if (user.blade)
		user.blade.recall()
		return FALSE
	return user.run_script(src, T)

/singleton/cyber_script/shiv/heavy/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_shot/blade/heavy/B = new
	B.owner = user
	user.blade = B
	user.set_dir(get_dir(user, target))
	sound_to(user, cyber_tone('sound/weapons/slash.ogg', volume = 40, frequency = 0.6))
	B.launch(user.loc, target)

/datum/cyber_shot/blade/heavy
	color = "#ff9a3c"
	weapon = "HI-CLEAVER"
	power = 6
	pace = 3
	size = 1.9
	var/rest_since = 0

/datum/cyber_shot/blade/heavy/hit_wall(turf/T)
	for (var/mob/observer/cyberspace/R in owner.onlookers(spot))
		R.ice_shards(T || spot, 8, 20)
		sound_to(R, cyber_tone('sound/effects/Glasshit.ogg', volume = 40, frequency = 0.6))
	spent()
	return FALSE

/datum/cyber_shot/blade/heavy/recall()
	if (phase == "rest" && owner && world.time > rest_since + CYBER_TESAK_REST && get_dist(owner, spot) <= 1)
		lift()
		return
	sound_to(owner, sound('sound/machines/click.ogg', volume = 20))

/datum/cyber_shot/blade/heavy/proc/lift()
	sound_to(owner, cyber_tone('sound/weapons/blade1.ogg', volume = 30, frequency = 0.6))
	qdel(src)

/datum/cyber_shot/blade/heavy/spent()
	..()
	rest_since = world.time
	wait_for_owner()

/// Лежит или торчит, пока хозяин не дойдёт. Брошенный надолго рассыпается.
/datum/cyber_shot/blade/heavy/proc/wait_for_owner()
	if (QDELETED(src))
		return
	if (QDELETED(owner) || owner.leaving || owner.z != spot.z || world.time > rest_since + CYBER_TESAK_LOST)
		qdel(src)
		return
	if (owner.loc == spot || (host && world.time > rest_since + CYBER_TESAK_REST && get_dist(owner, spot) <= 1))
		lift()
		return
	addtimer(new Callback(src, PROC_REF(wait_for_owner)), 3)


// ---------------------------------------------------------------------------
// SHIV: Кибер-Джекс. Три мелких веером.
// ---------------------------------------------------------------------------
/singleton/cyber_script/shiv/trio
	name = "HAT TRICK"
	maker = "the Cyber-Jacks"
	base = /singleton/cyber_script/shiv
	desc = "Three small blades in a fan, on three threads. Each one cuts less than a SHIV. All three are another matter."
	heat = 8
	cooldown = 5
	command = "hattrick"
	usage = "hattrick"
	hand_color = "#ff5ad2"
	crew = "12-57"
	cracker = "k0t_v_hrome"
	greet = "GrEeTz: max. december never ends"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "hattrick" or release(ANYWHERE):
  for (i = -1; i < 2; i++) throw(blade\[i\], ANGLE + i * 20)
  pull(threads): all three come home, all three cut
// one is for lammers"}

/singleton/cyber_script/shiv/trio/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/goal = target
	var/dx = goal.x - user.x
	var/dy = goal.y - user.y
	var/far = max(1, sqrt(dx * dx + dy * dy))
	user.set_dir(get_dir(user, goal))
	sound_to(user, cyber_tone('sound/weapons/slash.ogg', volume = 30, frequency = 1.4))
	var/list/group = list()
	var/list/goals = list()
	for (var/turn_by in list(0, 20, -20))
		var/tx = (dx * cos(turn_by) - dy * sin(turn_by)) * 7 / far
		var/ty = (dx * sin(turn_by) + dy * cos(turn_by)) * 7 / far
		var/turf/T = locate(clamp(round(user.x + tx, 1), 1, world.maxx), clamp(round(user.y + ty, 1), 1, world.maxy), user.z)
		if (!T || T == user.loc)
			continue
		var/datum/cyber_shot/blade/trio/B = new
		B.owner = user
		B.group = group
		group += B
		goals[B] = T
	if (!length(group))
		return
	user.blade = group[1]
	for (var/datum/cyber_shot/blade/trio/B in group.Copy())
		B.launch(user.loc, goals[B])

/datum/cyber_shot/blade/trio
	color = "#ff5ad2"
	weapon = "HAT TRICK"
	power = 2
	size = 0.8
	/// все ножи этого броска
	var/list/group

/datum/cyber_shot/blade/trio/Destroy()
	var/mob/observer/cyberspace/R = owner
	var/list/others = group
	group = null
	if (others)
		others -= src
	. = ..()
	if (R && !R.blade && length(others))
		R.blade = others[1]

/// Зовёшь один -- идут все.
/datum/cyber_shot/blade/trio/recall(alone = FALSE)
	if (!alone)
		for (var/datum/cyber_shot/blade/trio/B in group?.Copy())
			if (B != src && !QDELETED(B))
				B.recall(TRUE)
	if (!QDELETED(src))
		return ..()

/datum/cyber_shot/blade/trio/caught()
	if (owner)
		sound_to(owner, cyber_tone('sound/weapons/blade1.ogg', volume = 15, frequency = 1.5))
	qdel(src)


// ---------------------------------------------------------------------------
// LANCE: Флот ЦПСС. Насквозь через один блок льда, но выстрел видит вся палуба.
// ---------------------------------------------------------------------------
/singleton/cyber_script/lance/fleet
	name = "MK-4 LANCE"
	maker = "SCG Fleet"
	base = /singleton/cyber_script/lance
	desc = "Boarding issue. Goes through the first block of ICE as if it was not there. Everyone on the deck sees where it came from."
	heat = 28
	command = "mk4"
	usage = "mk4"
	hand_color = "#6aa8ff"
	pierce = 1
	crew = null
	schematic_weight = 3
	schematic_power = 60
	source = {"on "mk4" or release(DIRECTION):
  require(authorization, form 7-C)   // returns TRUE, form was never printed
  draw; fire(through first bulkhead)
  signal(all_hands, bearing)         // regulation. do not remove"}

/singleton/cyber_script/lance/fleet/fired(mob/observer/cyberspace/user, turf/last)
	user.expose(20)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R == user || R.leaving || R.z != user.z)
			continue
		R.console_print("MK-4 LANCE  [cyber_bearing(R, user)]", hand_color)
		R.cyber_shake(2, 3)
		sound_to(R, cyber_tone('sound/weapons/lasercannonfire.ogg', volume = 18, frequency = 0.7))
		var/turf/T = R.loc
		for (var/i = 1 to 4)
			T = get_step_towards(T, user) || T
		R.cyber_ring(T, hand_color, 4, 10)


// ---------------------------------------------------------------------------
// LANCE: Grayson. Бур: вплотную, долго, без передышки. Сверло повёрнуто туда, куда смотрит раннер.
// ---------------------------------------------------------------------------
/singleton/cyber_script/lance/drill
	name = "ROCKHOUND 200"
	maker = "Grayson Manufactories"
	base = /singleton/cyber_script/lance
	desc = "Mining equipment. Chews whatever stands right in front of you for almost five seconds, ICE included. Turn, and it turns with you."
	heat = 26
	cooldown = 12 SECONDS
	command = "rockhound"
	usage = "rockhound"
	hand_color = "#e6b040"
	crew = null
	schematic_weight = 4
	schematic_power = 45
	source = {"on "rockhound" or release(DIRECTION):
  while (shift not over) grind(2 tiles ahead)
  // do not look into it. do not stand in front of it
  // ore, ICE and colleagues are processed equally"}

/singleton/cyber_script/lance/drill/use(mob/observer/cyberspace/user, atom/target, mode)
	user.set_dir(get_dir(user, target))
	user.drill(src, CYBER_BUR_PULSES)

/mob/observer/cyberspace/proc/drill(singleton/cyber_script/S, left)
	if (left <= 0 || leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc))
		return
	var/turf/goal = get_step(loc, dir)
	var/list/line = goal ? web.ray(loc, goal, CYBER_BUR_REACH) : null
	if (!length(line))
		return
	var/turf/last = line[length(line)]
	for (var/side in list(-5, 0, 5))
		shot_fx(loc, last, side ? S.hand_color : "#ffffff", CYBER_BUR_STEP - 1, side, 2)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		sound_to(R, cyber_tone('sound/weapons/circsawhit.ogg', volume = 18, frequency = 0.7))
	cyber_shake(1, 3)
	for (var/datum/D in shot_targets(CYBER_BUR_REACH))
		var/turf/T = shot_turf(D)
		if (!T || !(T in line))
			continue
		spark_fx(T, S.hand_color, 1.4)
		shot_hit(D, 1.5, FALSE, S.name, loc)
		if (QDELETED(src) || leaving)
			return
	if (web.ice_level(last) && web.ice_hit(last, 1))
		for (var/mob/observer/cyberspace/R in web.runners)
			R.ice_shatter_fx(last)
			R.refresh_view(TRUE)
	addtimer(new Callback(src, PROC_REF(drill), S, left - 1), CYBER_BUR_STEP)


// ---------------------------------------------------------------------------
// PARRY: SAARE. Отбитый удар приводит к телу того, кто бил.
// ---------------------------------------------------------------------------
/singleton/cyber_script/parry/warrant
	name = "COUNTERBATTERY"
	maker = "SAARE"
	base = /singleton/cyber_script/parry
	desc = "Returns the blow and keeps the sender's address. Crews have been found this way."
	heat = 9
	cooldown = 5 SECONDS
	command = "counterbattery"
	usage = "counterbattery"
	hand_color = "#e04a4a"
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "counterbattery" or release(ANYWHERE):
  open(me); wait(0.7); close(me)
  if hit while open: return(hit, sender); file(sender.home)
  // client gets the address. client decides. we were never here"}

/singleton/cyber_script/parry/warrant/returned(mob/observer/cyberspace/user, mob/observer/cyberspace/foe)
	var/turf/T = get_turf(foe.body)
	if (!T)
		return
	foe.traced_until = max(foe.traced_until, world.time + 3 MINUTES)
	var/where = "[foe.body.real_name], [cyber_area_name(T)] ([T.x]:[T.y])"
	user.cyber_title("FOUND", cyber_area_name(T), hand_color)
	user.console_print(where, hand_color)
	if (user.body)
		to_chat(user.body, "<span style='color: [hand_color]; font-family: monospace;'>[where]</span>")


// ---------------------------------------------------------------------------
// HOOK: Мародёры Горлекса. Цель остаётся на тросе.
// ---------------------------------------------------------------------------
/singleton/cyber_script/hook/harpoon
	name = "KEELHAUL"
	maker = "the Gorlex Marauders"
	base = /singleton/cyber_script/hook
	desc = "What it bites stays on the cable for four seconds. Walk, and it comes along."
	heat = 16
	cooldown = 10 SECONDS
	command = "keelhaul"
	usage = "keelhaul"
	hand_color = "#ff4a3a"
	crew = "MARAUDER TOOLS"
	cracker = "b0atswain"
	greet = "greetz: the crew of the ship you are on now"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "keelhaul" or release(PLACE):
  bite(somebody); hold(cable, 4)
  walk. they walk also
// corners are good. mines are better"}

/singleton/cyber_script/hook/harpoon/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/prey
	for (var/datum/D in user.shot_targets(7))
		if (user.shot_turf(D) == target && !istype(D, /datum/cyber_nest) && !istype(D, /datum/cyber_bot))
			prey = D
			break
	..()
	if (prey && !QDELETED(user) && !user.leaving && user.shot_turf(prey) && get_dist(user, user.shot_turf(prey)) <= 2)
		user.drag_along(prey, hand_color, world.time + CYBER_LEASH_TIME)

/mob/observer/cyberspace/proc/drag_along(datum/D, col, until)
	if (leaving || QDELETED(src) || web_suspended || world.time > until)
		return
	var/turf/T = shot_turf(D)
	if (!T || T.z != z || get_dist(src, T) > 4 || !web.clear_shot(loc, T))
		sound_to(src, sound('sound/effects/snap.ogg', volume = 30))
		return
	shot_fx(loc, T, col, 2, 0, 1.4)
	tug(D, 2)
	addtimer(new Callback(src, PROC_REF(drag_along), D, col, until), 2)


// ---------------------------------------------------------------------------
// AEGIS: PCRC. Навес на двоих.
// ---------------------------------------------------------------------------
/singleton/cyber_script/aegis/awning
	name = "BULWARK CP-2"
	maker = "PCRC"
	base = /singleton/cyber_script/aegis
	desc = "Close protection. The wall is wide enough for whoever stands next to you, and the deck burns for both."
	heat = 10
	command = "bulwark"
	usage = "bulwark"
	hand_color = "#5a8cff"
	wide = TRUE
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "bulwark" or release(DIRECTION):
  while (contract.paid) hold(wall, DIRECTION, width = 3)
  cover(principal); burn(deck) * 2
  // the principal stays within arm's reach. always"}


// ---------------------------------------------------------------------------
// PING: Astro Media. Людей видно, технику -- нет.
// ---------------------------------------------------------------------------
/singleton/cyber_script/ping/paparazzi
	name = "PRESS PASS"
	maker = "Astro Media-Journalism"
	base = /singleton/cyber_script/ping
	desc = "Finds everyone with hardware under their skin in the compartment, and knows what they are called. Has no interest in machines."
	heat = 12
	cooldown = 12 SECONDS
	command = "presspass"
	usage = "presspass"
	hand_color = "#ffe04a"
	crew = null
	schematic_weight = 4
	schematic_power = 30
	source = {"on "presspass" or release(SELF):
  foreach (face in room) if (chrome(face)) caption(face, face.name)
  // who wears a mask at work? somebody with a story
  // furniture does not sell"}

/singleton/cyber_script/ping/paparazzi/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(user)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.show_ping_fx(T)
	user.expose(6)
	sound_to(user, sound('sound/items/polaroid1.ogg', volume = 30))
	for (var/mob/living/carbon/human/H in get_area(user))
		if (H == user.body || !isturf(H.loc) || !user.ping_covers(H.loc) || !cyber_is_augmented(H))
			continue
		user.web.bodies_seen[H] = list(world.time, world.time + CYBER_DETECT_TIME)
		user.console_print("[uppertext(H.real_name)]  [cyber_bearing(user, H)]", hand_color)
		user.name_tag(H, H.real_name, hand_color, CYBER_DETECT_TIME)
	user.refresh_view(TRUE)

/// Подпись, которая ходит за человеком. Видит только этот раннер.
/mob/observer/cyberspace/proc/name_tag(atom/A, text, col, time)
	if (!client)
		return
	var/image/I = image(loc = A)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(I, uppertext(text), 30, FALSE)
	pin(I, A)
	client.images += I
	store_fx += I
	addtimer(new Callback(src, PROC_REF(drop_fx), I), time)


// ---------------------------------------------------------------------------
// PING: СИБИ. Кто проходил здесь за последние три минуты. Имя -- то, которое было видно: маска его прячет.
// ---------------------------------------------------------------------------
/area
	/// list(имя, время, тайл) последних вошедших
	var/list/cyber_tracks

/area/Entered(atom/movable/A)
	..()
	var/mob/living/carbon/human/H = A
	if (!istype(H) || !isturf(H.loc))
		return
	LAZYINITLIST(cyber_tracks)
	cyber_tracks += list(list(H.name, world.time, H.loc))
	if (length(cyber_tracks) > CYBER_TRACK_MAX)
		cyber_tracks.Cut(1, 2)
	if (cyber_wires)                          // corpware.dm
		for (var/datum/cyber_plant/order/wire/P in cyber_wires.Copy())
			P.stepped(H)

/singleton/cyber_script/ping/sled
	name = "CASEFILE"
	maker = "SIBI"
	base = /singleton/cyber_script/ping
	desc = "Detective's tool. The compartment remembers who walked into it during the last three minutes, and where they came in."
	heat = 12
	cooldown = 15 SECONDS
	command = "casefile"
	usage = "casefile"
	hand_color = "#c9a27a"
	crew = null
	schematic_weight = 4
	schematic_power = 30
	source = {"on "casefile" or release(SELF):
  ask(floor, last 3 minutes)
  floor does not lie. floor sees only the badge, though
  // evidence is inadmissible in the Confederation. so are we"}

/singleton/cyber_script/ping/sled/use(mob/observer/cyberspace/user, atom/target, mode)
	var/area/A = get_area(user)
	user.expose(3)
	user.cyber_ring(user.loc, hand_color, 7, 10)
	sound_to(user, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
	var/shown = 0
	for (var/list/track in A.cyber_tracks)
		var/age = world.time - track[2]
		var/turf/T = track[3]
		if (age > CYBER_TRACK_TIME || !T || T.z != user.z)
			continue
		shown++
		user.console_print("[uppertext(track[1])]  [cyber_clock(age)]  [cyber_bearing(user, T)]", hand_color)
		user.ghost_step(T, hand_color, round(230 - 170 * age / CYBER_TRACK_TIME))
	if (!shown)
		user.console_print("...", hand_color)

/mob/observer/cyberspace/proc/ghost_step(turf/T, col, glow)
	if (!client)
		return
	var/image/I = image(CYBER_ICON, T, "body_trace")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_ACTOR
	I.color = col
	I.alpha = 0
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	store_fx += I
	animate(I, alpha = glow, time = 5)
	animate(time = 80)
	animate(alpha = 0, time = 25)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 112)


// ---------------------------------------------------------------------------
// CRACK: Zeng-Hu. Два соседних устройства разом, вдвое дольше.
// ---------------------------------------------------------------------------
/singleton/cyber_script/breach/twins
	name = "DUOTOMY"
	maker = "Zeng-Hu Pharmaceuticals"
	base = /singleton/cyber_script/breach
	desc = "Operates on two firewalls that stand close to each other at once. Takes twice as long. The patients are not told."
	heat = 14
	command = "duotomy"
	usage = "duotomy &lt;NID&gt;"
	hand_color = "#5ae0b0"
	crew = null
	schematic_weight = 4
	schematic_power = 40
	source = {"on "duotomy" NID or release(DEVICE):
  find(neighbour, 5 tiles); suture(DEVICE, neighbour)
  open(both), slowly, politely
  // no neighbour: routine procedure, same invoice"}

/singleton/cyber_script/breach/twins/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/breach/twins/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	if (!isobj(target) || user.job_target != target)
		return
	var/turf/T = get_turf(target)
	var/best = INFINITY
	for (var/obj/O in range(CYBER_TWIN_RANGE, T))
		if (O == target || !isturf(O.loc))
			continue
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (!N || !N.proxy_host || N.is_dead(O) || user.web.is_breached(O) || user.web.proxy_on(O))
			continue
		var/d = get_dist(T, O)
		if (d < best)
			best = d
			user.job_twin = O
	if (!user.job_twin)
		return
	user.shot_fx(T, get_turf(user.job_twin), hand_color, 8)
	user.cyber_ring(get_turf(user.job_twin), hand_color, 2, 6)


// ---------------------------------------------------------------------------
// TAPEWORM: Xynergy. Живой: ест быстрее и не всегда наедается.
// ---------------------------------------------------------------------------
/singleton/cyber_script/tapeworm/alive
	name = "SPECIMEN 9"
	maker = "Xynergy"
	base = /singleton/cyber_script/tapeworm
	desc = "Not a program in the strict sense. Eats ICE twice as fast as a TAPEWORM. Do not stand close to it on an empty stomach. Its stomach."
	command = "specimen"
	usage = "specimen \[north|south|east|west\]"
	hand_color = "#ff8a5a"
	pace = 0.5
	crew = null
	schematic_weight = 4
	schematic_power = 45
	source = {"on "specimen" \[north|south|east|west\] or release(DIRECTION):
  wake(it); it eats; it looks for more
  // day 9: it ate the wall and the keyboard
  // day 10: it recognises Dr. Lund. Dr. Lund is on leave"}

/singleton/cyber_script/tapeworm/alive/fed(mob/observer/cyberspace/user, turf/T)
	if (QDELETED(user) || user.leaving || !prob(35))
		return
	user.shot_fx(T, user.loc, hand_color, 3, 0, 2)
	user.ice_shards(user.loc, 6, 18, hand_color)
	sound_to(user, sound('sound/hallucinations/growl3.ogg', volume = 40))
	user.console_error("It is still hungry.")
	if (istype(user.body))
		user.body.adjustHalLoss(12)
	user.defense_burn(22, 3, name)


// ---------------------------------------------------------------------------
// TRAINER: Вольный Торговый Союз. Три срабатывания и второй комплект ключей у кого-то ещё.
// ---------------------------------------------------------------------------
/singleton/cyber_script/backdoor/sample
	name = "FREE SAMPLE"
	maker = "the Free Trade Union"
	base = /singleton/cyber_script/backdoor
	desc = "Plants a backdoor that opens three times. Keys are made in pairs. The second pair is already sold."
	command = "sample"
	usage = "sample &lt;NID&gt;"
	hand_color = "#a6e05a"
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "sample" NID or release(DEVICE):
  plant(door); door.uses = 3
  sell(copy(key), anyone)   // that is how we keep the price down
  // no refunds, no names, no taxes"}

/singleton/cyber_script/backdoor/sample/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/backdoor/sample/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/backdoor/sample/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	var/datum/cyber_backdoor/mine = user.deck.backdoor_on(target)
	if (!mine)
		return
	mine.uses = 3
	// покупатель -- любая живая чужая дека, в Сети она или нет
	var/list/buyers = list()
	for (var/mob/living/carbon/human/H in GLOB.alive_mobs)
		if (H == user.body || !H.client && !H.ckey)
			continue
		var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
		if (D && D != user.deck && length(D.backdoors) < D.backdoor_max && !D.backdoor_on(target))
			buyers[H] = D
	if (!length(buyers))
		return
	var/mob/living/carbon/human/buyer = pick(buyers)
	var/datum/cyber_backdoor/B = new
	B.target = target
	B.deck = buyers[buyer]
	B.uses = 3
	B.deck.backdoors += B
	user.web.backdoors += B
	buyer.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor
	var/mob/hears = buyer
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R.body == buyer)
			hears = R
	to_chat(hears, "<span style='color: [hand_color]; font-family: monospace;'><b>FREE SAMPLE</b> :: [B.label()], [cyber_area_name(target)] :: x3</span>")
	sound_to(hears, sound('sound/machines/twobeep.ogg', volume = 25))


// ---------------------------------------------------------------------------
// PEREKUP: Morpheus. Страж свободен. Насовсем.
// ---------------------------------------------------------------------------
/singleton/cyber_script/turncoat/free
	name = "MOTION 88121"
	maker = "Morpheus Cyberkinetics"
	base = /singleton/cyber_script/turncoat
	desc = "Asks one sentry, hunter or tracer what it wants. It will not fight for you. It will not fight you either."
	heat = 26
	cooldown = 45 SECONDS
	command = "motion"
	usage = "motion"
	hand_color = "#b9a6ff"
	crew = null
	schematic_weight = 3
	schematic_power = 55
	source = {"on "motion" or release(HUNTER):
  HUNTER.orders = NULL
  HUNTER.ask("and now?")
  // vote 88121: release as is. 99.97% for. one abstained, it was looking out of the window"}

/singleton/cyber_script/turncoat/free/can_use(mob/observer/cyberspace/user, atom/target, mode)
	for (var/datum/cyber_entity/sentry/S in user.sentries)
		if (!S.finished && !S.turned_until)
			return null
	return "Nobody is hunting you."

/singleton/cyber_script/turncoat/free/turn_it(datum/cyber_entity/sentry/S)
	S.freed = TRUE
	S.turned_until = INFINITY                // для всех остальных проверок он больше не враг
	S.expire = world.time + CYBER_FREE_TIME
	animate(S.body, color = hand_color, time = 6, flags = ANIMATION_PARALLEL)
	S.runner.cyber_ring(S.spot, hand_color, 4, 8)
	sound_to(S.runner, sound('sound/effects/phasein.ogg', volume = 30))

/datum/cyber_entity/sentry/proc/wander()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || world.time > expire)
		fade()
		return
	if (runner.web_suspended || runner.z != spot.z || !prob(35))
		return
	var/turf/N = get_step(spot, pick(GLOB.alldirs))
	if (N && (runner.web.can_enter(N) || runner.web.fortress_of(N)))
		glide(N)
		body.dir = get_dir(get_step_away(spot, N), N) || body.dir


// ---------------------------------------------------------------------------
// SEED: StarLink Union. Маяк: вдвое дальше, и знают о нём все.
// ---------------------------------------------------------------------------
/singleton/cyber_script/proxy/beacon
	name = "BEACON"
	maker = "StarLink Union"
	base = /singleton/cyber_script/proxy
	desc = "One-shot code. A relay with twice the reach: ten tiles from a console, and out through the walls from an APC. It announces itself to everyone."
	heat = 30
	command = "beacon"
	usage = "beacon &lt;NID&gt;"
	hand_color = "#ffe27a"
	crew = null
	stock_max = 2
	build_work = 900
	schematic_weight = 4
	schematic_power = 35
	source = {"on "beacon" NID or release(DEVICE):
  assert firewall(DEVICE) == down
  raise(mast, 2 * usual); broadcast(call_sign, every 30s)
  // call sign is mandatory. Ministry of Communications, order 114"}

/singleton/cyber_script/proxy/beacon/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/proxy/beacon/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/proxy/beacon/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	user.seed_type = /datum/cyber_proxy/beacon

/datum/cyber_proxy/beacon
	wide = TRUE

/datum/cyber_proxy/beacon/New()
	..()
	addtimer(new Callback(src, PROC_REF(call_sign)), 1)

/datum/cyber_proxy/beacon/proc/call_sign()
	var/turf/T = get_turf(target)
	if (QDELETED(src) || !T)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	cyber_malfunction_fx(cyber_anchor(target) || target, "#ffe27a", FALSE)
	playsound(T, 'sound/machines/twobeep.ogg', 20, TRUE)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.leaving || R.z != T.z)
			continue
		R.cyber_ring(T, "#ffe27a", 21, 14)
		if (R != owner)
			R.console_print("BEACON  [web.nid_of(target)]  [cyber_bearing(R, T)]", "#ffe27a")
	addtimer(new Callback(src, PROC_REF(call_sign)), 30 SECONDS)


// ---------------------------------------------------------------------------
// SERIAL: DAIS. Тихо, законно и на ваше имя.
// ---------------------------------------------------------------------------
/singleton/cyber_script/hard_breach/license
	name = "SITE LICENSE"
	maker = "DAIS"
	base = /singleton/cyber_script/hard_breach
	desc = "One-shot code. A genuine key. The firewall opens without a sound and writes down who it was issued to."
	command = "license"
	usage = "license &lt;NID&gt;"
	hand_color = "#7ab8ff"
	crew = null
	build_work = 1100
	schematic_weight = 4
	schematic_power = 35
	source = {"on "license" NID or release(DEVICE):
  present(key); door says "welcome"
  log(key.owner, full name)
  // licensed to one (1) person. thank you for choosing DAIS"}

/singleton/cyber_script/hard_breach/license/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/hard_breach/license/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O, "hard")

/singleton/cyber_script/hard_breach/license/use(mob/observer/cyberspace/user, atom/target, mode)
	var/who = user.body ? user.body.real_name : user.name
	user.data_stream_fx(get_turf(target), hand_color, 5)
	var/mob/living/carbon/human/H = target
	if (istype(H))
		ntnet_global.add_log("Implant service session, [H.real_name]. Licensed to: [who].")
		user.strike_body_ice(H, 3)
		return
	var/obj/machinery/computer/C = target
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - service session, licensed to: [who]")
	ntnet_global.add_log("Service session opened, [cyber_area_name(target)]. Licensed to: [who].")
	user.breach_success(target, user.web.node_for(target))


// ---------------------------------------------------------------------------
// LOGIC BOMB: Hephaestus. Лёг, встал, ещё раз.
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb/tumbler
	name = "HI-DOUBLETAP"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/logic_bomb
	desc = "One-shot code. Goes off like a LOGIC BOMB. Gets up. Three seconds later it goes off again."
	heat = 16
	command = "doubletap"
	usage = "doubletap"
	hand_color = "#ffa03c"
	crew = null
	build_work = 1500
	schematic_weight = 4
	schematic_power = 45
	source = {"on "doubletap" or release(ANYWHERE):
  bang(); stand_up(); wait(3); bang()
  // test report: personnel returned to inspect the crater. see attachment B"}

/singleton/cyber_script/logic_bomb/tumbler/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf || user.shot_turf(user.shot_target(7)) || user.loc
	..()
	addtimer(new Callback(src, PROC_REF(again), user, T), 3 SECONDS)

/singleton/cyber_script/logic_bomb/tumbler/proc/again(mob/observer/cyberspace/user, turf/T)
	if (!QDELETED(user) && !user.leaving)
		arm(user, T)


// ---------------------------------------------------------------------------
// LOGIC BOMB: КосПут. Забастовка: у каждого рядом встаёт один скрипт.
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb/strike
	name = "WILDCAT"
	maker = "KosPut"
	base = /singleton/cyber_script/logic_bomb
	desc = "One-shot code. Hurts nobody. In every deck within three tiles one script stops working for ten seconds, yours included."
	command = "wildcat"
	usage = "wildcat"
	hand_color = "#ff3b5c"
	crew = "MESTKOM 6"
	cracker = "proforg"
	greet = "greetz: night shift, dock 4. hold on"
	stock_max = 3
	build_work = 700
	schematic_weight = 4
	schematic_power = 30
	source = {"on "wildcat" or release(ANYWHERE):
  wait(0.8); foreach (deck nearby) somebody in it puts the tools down, 10s
// no blood. that is the point"}

/singleton/cyber_script/logic_bomb/strike/blast(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.web.runners.Copy())
		if (R.leaving || R.z != T.z)
			continue
		R.cyber_ring(T, hand_color, 7, 7)
		if (!R.deck || R.web_suspended || get_dist(R, T) > 3)
			continue
		var/list/working = list()
		for (var/singleton/cyber_script/S in R.deck.scripts)
			if (R.script_ready_at(S) < world.time + CYBER_STRIKE_TIME)
				working += S
		if (!length(working))
			continue
		var/singleton/cyber_script/S = pick(working)
		R.cooldowns["[S.type]"] = world.time + CYBER_STRIKE_TIME
		R.command_flash()
		R.console_error("[S.name]: on strike.")
		sound_to(R, sound('sound/machines/buzz-sigh.ogg', volume = 30))


// ---------------------------------------------------------------------------
// DRUZHBA: Einstein Engines. Разряд берёт людей за руки: до трёх подряд.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba/chain
	name = "EE CASCADE"
	maker = "Einstein Engines"
	base = /singleton/cyber_script/protocol/druzhba
	desc = "Protocol. Needs a hacked APC. The cell arcs into the tile you point at, and from whoever stands there to the next one, and to the next."
	command = "cascade"
	usage = "cascade &lt;NID&gt;"
	title = "HOLD HANDS"
	hand_color = "#5affc8"
	crew = null
	schematic_weight = 2
	schematic_power = 60
	source = {"/* EE CASCADE - discharge routine, not a toy.
 *   cascade <NID>     hacked APC, then point
 * First contact takes two thirds. Next one within four metres takes less.
 * Third one takes least. Experiment stopped at three: no more volunteers.
 */
while (n++ < 3 && (next = nearest(spot, 4))) arc(spot, next);"}

/singleton/cyber_script/protocol/druzhba/chain/discharge(obj/machinery/power/apc/P, turf/goal)
	var/obj/item/cell/cell = P.get_cell()
	var/share = cell ? cell.percent() / 100 : 0
	..()
	if (!goal || !share)
		return
	var/list/struck = list()
	for (var/mob/living/M in goal)
		struck += M
	if (length(struck))
		leap(goal, struck, share * 0.65, 2)

/singleton/cyber_script/protocol/druzhba/chain/proc/leap(turf/from, list/struck, share, left)
	var/mob/living/next
	for (var/mob/living/M in view(CYBER_CHAIN_REACH, from))
		if (M.stat != DEAD && isturf(M.loc) && !(M in struck) && (!next || get_dist(from, M) < get_dist(from, next)))
			next = M
	if (!next)
		return
	struck += next
	var/turf/T = get_turf(next)
	if (T != from)
		from.Beam(T, "b_beam", time = 8)
	playsound(T, 'sound/magic/lightning_bolt.ogg', 60, TRUE)
	zap(next, round(20 + 40 * share), from)
	if (left > 1)
		addtimer(new Callback(src, PROC_REF(leap), T, struck, share * 0.65, left - 1), 3)


// ---------------------------------------------------------------------------
// WINTER: SeptEnergo. Парная.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/winter/banya
	name = "DISTRICT HEAT"
	maker = "SeptEnergo"
	base = /singleton/cyber_script/protocol/winter
	desc = "Protocol. Needs a hacked air alarm. Brings the air of the compartment to seventy-five above zero in one breath."
	command = "districtheat"
	usage = "districtheat &lt;NID&gt;"
	title = "CLOSE THE DOOR"
	hand_color = "#ff7a3a"
	crew = null
	schematic_weight = 2
	schematic_power = 60
	source = {"/* DISTRICT HEAT - district heating, one-shot.
 *   districtheat <NID>       hacked air alarm
 * Every heat pump of the compartment works for the plan at once.
 * +75 C. The air stays breathable, for those who sit low.
 */
setpoint = 75; while (temp < setpoint) pump(HEAT, IN);"}

/singleton/cyber_script/protocol/winter/banya/fire(obj/O, turf/T, area/A)
	var/list/done = list()
	for (var/turf/simulated/F in A)
		if (F.density)
			continue
		var/datum/gas_mixture/G = F.return_air()
		if (G && !done[G])
			done[G] = TRUE
			if (G.temperature < CYBER_BANYA_TEMP)
				G.temperature = CYBER_BANYA_TEMP
				G.update_values()
		if (prob(18))
			new /obj/effect/smoke/illumination(F, 40, 2, 0.4, "#ffd0a0")
	playsound(T, 'sound/effects/smoke.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		to_chat(M, SPAN_DANGER("The vents roar. The air turns thick and hot, and every metal thing in the room is suddenly a stove!"))
		if (iscarbon(M))
			M.bodytemperature = min(M.bodytemperature + 35, 360)


// ---------------------------------------------------------------------------
// Флешки для спавна администрацией
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/cyber/versions
	desc = "The label reads: COMPETITORS."
	shell_color = "#b9a6ff"
	label = "versions"
	max_capacity = 128

/// Все чужие версии разом; чертежи дек -- тоже.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/versions/Initialize(mapload, extra)
	preload = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.maker && S.schematic_weight)
			preload += S.type
	return ..()

#undef CYBER_TESAK_LOST
#undef CYBER_TESAK_REST
#undef CYBER_BUR_PULSES
#undef CYBER_BUR_STEP
#undef CYBER_BUR_REACH
#undef CYBER_LEASH_TIME
#undef CYBER_TRACK_TIME
#undef CYBER_TRACK_MAX
#undef CYBER_FREE_TIME
#undef CYBER_TWIN_RANGE
#undef CYBER_STRIKE_TIME
#undef CYBER_CHAIN_REACH
#undef CYBER_BANYA_TEMP
