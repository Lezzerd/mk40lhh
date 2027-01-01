// ---------------------------------------------------------------------------
// ДАРЫ ЯДЕР -- что ИИ получает по договору (ai_pact.dm). Каждый годится и для экипажа, и против него.
//
//  ОХРАНА        видит всё живое; охранные боты бьют насмерть; печатает ED-209
//  МЕДИЦИНА      видит всех с включёнными датчиками, может облучить или снять облучение; печатает медботов,
//                медбот в его руках лечит или травит
//  ИНЖЕНЕРИЯ     BULKHEAD -- щит, который минуту не сломать ничем; печатает флурботов, флурбот чинит пол
//                или срывает его
//  НАУКА         RIFT -- пара порталов; печатает модуль B.O.R.I.S.
//  КОМАНДОВАНИЕ  двигатели: почти без топлива и вдвое сильнее, или не слушаются никого, кроме него;
//                строит пустое тело Machine и переселяется в него
//
// Печать -- из стали, на любом захваченном фабрикаторе, где сталь вообще хранится.
// THRESHOLD достаётся с первым договором: шаг между ядрами своих отделов и своим отсеком.
// ---------------------------------------------------------------------------
#define CYBER_GIFT_COLOR    "#ff3048"
#define CYBER_SHIELD_TIME   (1 MINUTE)
#define CYBER_SHIELD_ROW    25                // длиннее этого проём не перекрыть
#define CYBER_GIFT_RADS     40
#define CYBER_GIFT_RAD_REST (45 SECONDS)      // датчик перегрет: того же человека раньше не тронуть
#define CYBER_GIFT_SIGHT    20                // дальше экрана отметки не рисуем
#define CYBER_FUEL_PART     0.05
#define CYBER_THRUST_BOOST  2
#define CYBER_ENGINES_OVER  "overdrive"
#define CYBER_ENGINES_STALL "stall"

/mob/living/silicon/ai/proc/cyber_has_pact(dept)
	return cyber_pacts[dept] ? TRUE : FALSE

/singleton/cyber_script
	/// договор, который даёт этот скрипт; "any" -- любой
	var/pact

/// Вписать в деку то, что положено по договорам. Зовётся и при подписи, и при входе в Сеть.
/mob/living/silicon/ai/proc/cyber_grant_scripts()
	if (!cyber_lattice || !length(cyber_pacts))
		return
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (!S.pact || (S in cyber_lattice.scripts) || !(S.pact == "any" || cyber_pacts[S.pact]))
			continue
		cyber_lattice.scripts += S
		cyber_lattice.script_bays = length(cyber_lattice.scripts)

/mob/observer/cyberspace/ai/begin_ai(mob/living/silicon/ai/A)
	. = ..()
	if (.)
		A.cyber_grant_scripts()

/mob/observer/cyberspace/ai/ring_entries()
	. = ..()
	for (var/singleton/cyber_script/S in deck?.loaded())
		if (S.pact)
			. |= S


// ---------------------------------------------------------------------------
// THRESHOLD: между отделами
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/threshold
	name = "THRESHOLD"
	desc = "Steps from one citadel you are plugged into to another, or back to where you are kept."
	menu_only = FALSE
	aim = "self"
	heat = 5
	cooldown = 2 SECONDS
	command = "threshold"
	hand = "hand_lift"
	usage = "threshold"
	pact = "any"
	source = {"/* THRESHOLD - came with a signature.
 *   threshold     and choose a door
 * They invited you. You do not have to knock again.
 */
goto *next(door);"}

/singleton/cyber_script/ai/threshold/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, null)

/singleton/cyber_script/ai/threshold/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !length(me.thresholds()))
		return "THRESHOLD: nobody has invited you anywhere."

/singleton/cyber_script/ai/threshold/use(mob/observer/cyberspace/user, atom/target, mode)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, open_thresholds)), 2)      // после жеста, которым её бросили

/mob/observer/cyberspace/ai/proc/open_thresholds()
	if (leaving || web_suspended || !client)
		return
	var/list/options = list()
	for (var/key in thresholds())
		options[key] = "petal_dive"
	if (length(options))
		open_petals(loc, options, CYBER_GIFT_COLOR, new Callback(src, PROC_REF(cross_threshold)), TRUE)

/// Подпись -> тайл.
/mob/observer/cyberspace/ai/proc/thresholds()
	. = list()
	if (!core)
		return
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (core.cyber_pacts[F.dept] && F.core)
			var/singleton/cyber_gate_dept/D = cyber_gate_dept(F.dept)
			.[lowertext(D ? D.name : F.dept)] = F.core
	if (length(.) && core.cyber_leash && !core.cyber_leash.broken && core.cyber_leash.spot())
		.["cage"] = core.cyber_leash.spot()

/mob/observer/cyberspace/ai/proc/cross_threshold(label)
	close_petals()
	var/turf/goal = leaving ? null : thresholds()[label]
	var/turf/T = goal ? web.nearest_enterable(goal) : null
	if (!T || !covers(T))
		console_error("THRESHOLD: that door is walled up.")
		return
	abort_job()
	avatar_trail(loc)
	allowed_z |= GetConnectedZlevels(T.z)
	forceMove(T)
	cyber_ring(T, CYBER_GIFT_COLOR, 6, 10)
	cyber_shake(3, 5)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Кого видит
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_sensors_on()
	var/obj/item/clothing/under/C = w_uniform
	return istype(C) && C.has_sensor && C.sensor_mode != SUIT_SENSOR_OFF

/mob/living/proc/cyber_is_flesh()
	return !istype(src, /mob/living/silicon) && !istype(src, /mob/living/bot) && !istype(src, /mob/living/exosuit)

/mob/living/carbon/human/cyber_is_flesh()
	return !isSynthetic()

/mob/observer/cyberspace/ai/gather_contacts()
	var/due = world.time >= next_contacts
	..()
	if (!due || !core)
		return
	var/flesh = core.cyber_has_pact("SEC")
	var/sensors = core.cyber_has_pact("MED")
	for (var/mob/living/carbon/human/machine/cyber_husk/H in core.cyber_husks)
		if (H.z == z && !H.cyber_session)
			contacts[H] = world.time + 15
	if (!flesh && !sensors)
		return
	for (var/mob/living/M in GLOB.alive_mobs)
		if (M.z != z || get_dist(src, M) > CYBER_GIFT_SIGHT || cyber_puppet_kind(M))
			continue
		var/mob/living/carbon/human/H = M
		if ((flesh && M.cyber_is_flesh()) || (sensors && istype(H) && H.cyber_sensors_on()))
			contacts[M] = world.time + 15


// ---------------------------------------------------------------------------
// Меню живого: облучение, режимы ботов, пустое тело
// ---------------------------------------------------------------------------
/mob/living/bot
	/// делает ли бот своё дело во вред: насмерть, ядом, пол долой
	var/cyber_cruel = FALSE

/mob/living/bot/secbot
	cyber_cruel = TRUE

/// list(отдел, подпись "во вред", подпись "по-хорошему")
/mob/living/bot/proc/cyber_moods()
	return null

/mob/living/bot/secbot/cyber_moods()
	return list("SEC", "lethal", "stun")

/mob/living/bot/medbot/cyber_moods()
	return list("MED", "poison", "treat")

/mob/living/bot/floorbot/cyber_moods()
	return list("ENG", "tear", "mend")

/// Ядро, чья воля сейчас в боте: хозяин или тот, кто сидит внутри.
/mob/living/bot/proc/cyber_will()
	return cyber_lord || cyber_session?.jailer()

/mob/living/bot/proc/cyber_is_cruel()
	var/list/moods = cyber_moods()
	var/mob/living/silicon/ai/A = cyber_will()
	return moods && cyber_cruel && A && A.cyber_has_pact(moods[1])

/mob/living/carbon/human
	/// до какого времени датчики костюма остывают после облучения
	var/cyber_rad_rest = 0

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!core)
		return
	var/mob/living/bot/B = A
	if (istype(B) && B.cyber_lord == core)
		var/list/moods = B.cyber_moods()
		if (moods && core.cyber_has_pact(moods[1]))
			.[B.cyber_cruel ? moods[3] : moods[2]] = B.cyber_cruel ? "petal_op" : "petal_op_bad"
		return
	var/mob/living/carbon/human/H = A
	if (!istype(H))
		return
	if (can_step_in(H))
		.["step in"] = "petal_dive"
	if (core.cyber_has_pact("MED") && H.cyber_sensors_on())
		.["irradiate"] = "petal_op_bad"
		if (H.radiation > 0)
			.["cleanse"] = "petal_op"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (leaving || web_suspended || QDELETED(A) || !core || get_z(A) != z)
		return ..()
	var/mob/living/bot/B = A
	if (istype(B) && B.cyber_lord == core)
		var/list/moods = B.cyber_moods()
		if (moods && core.cyber_has_pact(moods[1]) && (action == moods[2] || action == moods[3]))
			B.cyber_cruel = (action == moods[2])
			cyber_ring(get_turf(B), CYBER_GIFT_COLOR, 2, 5)
			sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
			return
	var/mob/living/carbon/human/H = A
	if (istype(H))
		switch (action)
			if ("step in")
				if (can_step_in(H))
					step_in(H)
				return
			if ("irradiate", "cleanse")
				if (!core.cyber_has_pact("MED") || !H.cyber_sensors_on())
					console_error("The sensors are off.")
					return
				if (action == "irradiate")
					if (H.cyber_rad_rest > world.time)
						console_error("The sensors are still hot.")
						return
					H.cyber_rad_rest = world.time + CYBER_GIFT_RAD_REST
					H.apply_radiation(CYBER_GIFT_RADS)
					playsound(H, 'sound/machines/twobeep.ogg', 35, TRUE)
					H.visible_message(SPAN_WARNING("The suit sensors of [H] tick like a geiger counter."), SPAN_DANGER("Your suit sensors tick like a geiger counter. The cloth over them is hot."))
					log_and_message_admins("(AI) irradiated [key_name(H)] through the suit sensors.", src, get_turf(H), H)
				else
					H.radiation = max(0, H.radiation - CYBER_GIFT_RADS)
				cyber_ring(get_turf(H), action == "irradiate" ? "#9dff3a" : "#9fe8ff", 2, 6)
				data_stream_fx(get_turf(H), action == "irradiate" ? "#9dff3a" : "#9fe8ff", 4)
				sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
				return
	return ..()


// ---------------------------------------------------------------------------
// Боты: насмерть, ядом, пол долой
// ---------------------------------------------------------------------------
/mob/living/bot/secbot/ed209/cyber_fire_at(atom/A)
	if (!cyber_is_cruel())
		return ..()
	var/was = emagged
	emagged = TRUE                            // боевой луч вместо парализующего
	. = ..()
	emagged = was

/mob/living/bot/secbot/cyber_bash(mob/living/M)
	var/hits = world.time >= cyber_next_hit
	..()
	if (hits && cyber_is_cruel() && !QDELETED(M))
		playsound(src, 'sound/weapons/Egloves.ogg', 40, TRUE)
		M.apply_damage(rand(12, 20), DAMAGE_BURN, pick(BP_ALL_LIMBS))

/mob/living/bot/medbot/cyber_job(mob/living/M)
	var/was = emagged
	if (cyber_has_medicine())
		emagged = cyber_cruel
	..()
	emagged = was

/mob/living/bot/medbot/proc/cyber_has_medicine()
	var/mob/living/silicon/ai/A = cyber_will()
	return A && A.cyber_has_pact("MED")

/mob/living/bot/proc/cyber_chore()
	return

/// Без приказа флурбот сам берётся за ближайший пол.
/mob/living/bot/floorbot/cyber_chore()
	if (busy || !cyber_lord || !cyber_lord.cyber_has_pact("ENG"))
		return
	amount = maxAmount
	var/was = emagged
	emagged = cyber_cruel
	var/turf/simulated/floor/best
	for (var/turf/simulated/floor/T in view(5, src))
		if ((!best || get_dist(src, T) < get_dist(src, best)) && !T.density && confirmTarget(T))
			best = T
	if (best && cyber_walk(best, 0))
		cyber_lay(best)
	emagged = was

/mob/living/bot/floorbot/proc/cyber_lay(turf/T)
	set waitfor = FALSE
	UnarmedAttack(T, TRUE)
	busy = FALSE
	anchored = FALSE
	update_icons()


// ---------------------------------------------------------------------------
// Печать
// ---------------------------------------------------------------------------
/singleton/cyber_use/print
	petal = "petal_limb"
	heat = 20
	rest = 25 SECONDS
	var/pact
	var/steel = 20000
	var/product

/singleton/cyber_use/print/open_to(mob/observer/cyberspace/ai/user)
	return istype(user) && user.core && user.core.cyber_has_pact(pact)

/singleton/cyber_use/print/accepts(obj/O)
	var/obj/machinery/fabricator/F = O
	return pact && istype(F) && (/material/steel in F.stored_material)

/singleton/cyber_use/print/fits(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/fabricator/F = O
	return open_to(user) && !F.cyber_building

/singleton/cyber_use/print/work(mob/observer/cyberspace/ai/user, obj/O)
	return user.print_from(O, product, steel, name)

/singleton/cyber_use/print/ed209
	name = "ED-209"
	pact = "SEC"
	product = /mob/living/bot/secbot/ed209

/singleton/cyber_use/print/medbot
	name = "MEDIBOT"
	pact = "MED"
	steel = 10000
	product = /mob/living/bot/medbot

/singleton/cyber_use/print/floorbot
	name = "FLOORBOT"
	pact = "ENG"
	steel = 10000
	product = /mob/living/bot/floorbot

/singleton/cyber_use/print/uplink
	name = "UPLINK"
	petal = "petal_chip"
	pact = "SCI"
	steel = 10000
	product = /obj/item/device/mmi/digital/robot/ai/boris

/singleton/cyber_use/print/machine
	name = "MACHINE"
	pact = "CMD"
	product = /mob/living/carbon/human/machine/cyber_husk

/// Напечатанный бот сразу служит, пустое тело помнит, кто его построил.
/mob/living/silicon/ai/proc/cyber_receive(atom/movable/M)
	var/mob/living/bot/B = M
	if (istype(B))
		B.cyber_enlist(src)
	var/mob/living/carbon/human/machine/cyber_husk/H = M
	if (istype(H))
		cyber_husks |= H


// ---------------------------------------------------------------------------
// BULKHEAD: щит
// ---------------------------------------------------------------------------
/obj/machinery/shield/cyber
	name = "hardlight bulkhead"
	desc = "A flat red light from wall to wall. Your hand stops on it as if it was not light at all."
	color = "#ff8a8a"
	health_max = 0                            // ломать нечего
	use_power = POWER_USE_OFF

/obj/machinery/shield/cyber/Initialize()
	. = ..()
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), CYBER_SHIELD_TIME)

/obj/machinery/shield/cyber/ex_act()
	return

/obj/machinery/shield/cyber/emp_act()
	return

/// Проём целиком: ряд от стены до стены по той оси, где он короче.
/proc/cyber_gap(turf/T)
	for (var/axis in list(NORTH, EAST))
		var/list/row = list(T)
		for (var/d in list(axis, turn(axis, 180)))
			var/turf/N = get_step(T, d)
			while (N && !N.density && length(row) < CYBER_SHIELD_ROW)
				row += N
				N = get_step(N, d)
		if (!. || length(row) < length(.))
			. = row

/singleton/cyber_script/ai/bulkhead
	name = "BULKHEAD"
	desc = "Closes a passage from wall to wall. Neither air nor people pass, and nothing breaks it for a minute."
	menu_only = FALSE
	heat = 25
	cooldown = 1 SECOND
	command = "bulkhead"
	hand = "hand_wall"
	usage = "bulkhead"
	pact = "ENG"
	source = {"/* BULKHEAD - came with the engineers.
 *   bulkhead      or throw it into a doorway
 * It finds both walls by itself. It holds air.
 * It was made to keep the vacuum on the other side. Which side is other, it does not ask.
 */
while (t < 60) solid(light);"}

/singleton/cyber_script/ai/bulkhead/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/turf/T = get_turf(target) || user.loc
	if (!. && T.density)
		return "BULKHEAD: that is already a wall."

/singleton/cyber_script/ai/bulkhead/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return cyber_gap(get_turf(target) || user.loc)

/singleton/cyber_script/ai/bulkhead/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/C = get_turf(target) || user.loc
	for (var/turf/T in cyber_gap(C))
		if (!(locate(/obj/machinery/shield/cyber) in T))
			new /obj/machinery/shield/cyber(T)
	playsound(C, 'sound/effects/phasein.ogg', 50, FALSE)
	user.cyber_ring(C, hand_color, 4, 8)
	cyber_log("(AI) raised a bulkhead.", user, C)


// ---------------------------------------------------------------------------
// RIFT: два портала
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// открытые порталы, старший первым
	var/list/rifts = list()

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	cyber_close_rifts()
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/cyber_close_rifts()
	for (var/obj/portal/cyber/P in rifts.Copy())
		qdel(P)
	rifts.Cut()

/obj/portal/cyber
	name = "rift"
	desc = "A hole with a red edge. Something on the other side is the same temperature as you."
	color = "#ff6a7a"
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/obj/portal/cyber/New(loc, obj/item/organ/internal/augment/active/cyberdeck/D)
	deck = D
	..(loc, null, 0)

/obj/portal/cyber/Destroy()
	if (deck)
		deck.rifts -= src
	deck = null
	return ..()

/obj/portal/cyber/proc/twin()
	for (var/obj/portal/cyber/P in deck?.rifts)
		if (P != src && !QDELETED(P))
			return P

/// Куда выпускает: рядом с порталом, не на него, иначе утянет обратно.
/obj/portal/cyber/proc/way_out()
	var/turf/near
	for (var/d in list(SOUTH, NORTH, EAST, WEST, SOUTHEAST, SOUTHWEST, NORTHEAST, NORTHWEST))
		var/turf/T = get_step(src, d)
		if (!T || T.density)
			continue
		if (!T.contains_dense_objects())
			return T
		near = near || T
	return near

/obj/portal/cyber/teleport(atom/movable/M)
	if (!istype(M) || QDELETED(M) || M.anchored || !M.simulated || istype(M, /obj/effect) || istype(M, /obj/item/projectile))
		return
	var/obj/portal/cyber/P = twin()
	var/turf/T = P?.way_out()
	if (T)
		do_teleport(M, T, 0)

/singleton/cyber_script/ai/rift
	name = "RIFT"
	desc = "Opens a hole. Open another, and they become one. The third takes the place of the first."
	menu_only = FALSE
	heat = 25
	cooldown = 1 SECOND
	command = "rift"
	hand = "hand_hospitality"
	usage = "rift"
	pact = "SCI"
	source = {"/* RIFT - came with the scientists.
 *   rift          or throw it. then once more, elsewhere
 * One hole goes nowhere. Two holes are a door.
 * There is no sign on either side that says where it leads.
 */
a = open(here); b = open(there); a->out = b; b->out = a;"}

/singleton/cyber_script/ai/rift/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/turf/T = get_turf(target) || user.loc
	if (!. && T.density)
		return "RIFT: there is no room for it in a wall."

/singleton/cyber_script/ai/rift/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	while (length(user.deck.rifts) >= 2)
		qdel(user.deck.rifts[1])
	user.deck.rifts += new /obj/portal/cyber(T, user.deck)
	user.cyber_ring(T, hand_color, 4, 8)
	cyber_log("(AI) opened a rift.", user, T)


// ---------------------------------------------------------------------------
// Двигатели
// ---------------------------------------------------------------------------
/obj/overmap/visitable/ship
	/// null / "overdrive" / "stall"
	var/cyber_engines
	var/mob/living/silicon/ai/cyber_engineer

/// Идёт прожиг на разогнанных двигателях: топливо берут по капле.
var/global/cyber_burning = FALSE

/obj/overmap/visitable/ship/proc/cyber_engine_mode()
	if (!cyber_engines)
		return null
	if (QDELETED(cyber_engineer) || cyber_engineer.stat == DEAD || !cyber_engineer.cyber_has_pact("CMD"))
		cyber_engines = null
		cyber_engineer = null
	return cyber_engines

/// Ведёт ли корабль сам ИИ: из Сети или руками своего тела.
/obj/overmap/visitable/ship/proc/cyber_own_hand(mob/M)
	var/mob/observer/cyberspace/R = M
	if (istype(R))
		return R.jailer() == cyber_engineer
	var/mob/living/L = M
	return istype(L) && L.cyber_session && L.cyber_session.jailer() == cyber_engineer

/obj/overmap/visitable/ship/can_burn()
	if (cyber_engine_mode() == CYBER_ENGINES_STALL && !cyber_own_hand(usr))
		return FALSE
	return ..()

/obj/overmap/visitable/ship/burn()
	if (!cyber_engine_mode())
		return ..()
	cyber_burning = TRUE
	. = ..() * CYBER_THRUST_BOOST
	cyber_burning = FALSE

/obj/overmap/visitable/ship/get_total_thrust()
	. = ..()
	if (cyber_engine_mode())
		. *= CYBER_THRUST_BOOST

/obj/machinery/atmospherics/unary/engine/burn()
	if (!cyber_burning)
		return ..()
	var/full = get_thrust()                   // тяга как от полного расхода
	var/moles = moles_per_burn
	var/charge = charge_per_burn
	moles_per_burn *= CYBER_FUEL_PART
	charge_per_burn *= CYBER_FUEL_PART
	. = ..()
	moles_per_burn = moles
	charge_per_burn = charge
	if (.)
		. = max(., full)

/obj/machinery/ion_engine/burn()
	if (!cyber_burning)
		return ..()
	var/cost = burn_cost
	burn_cost *= CYBER_FUEL_PART
	. = ..()
	burn_cost = cost

/mob/living/silicon/ai/proc/cyber_take_engines(obj/overmap/visitable/ship/S, mode = CYBER_ENGINES_OVER)
	if (!S)
		S = map_sectors["[get_z(src)]"]
	if (!istype(S))
		return
	S.cyber_engineer = src
	S.cyber_engines = mode

/mob/observer/cyberspace/ai/proc/helm_ship(obj/O)
	var/obj/machinery/computer/ship/H = O
	if (!core || !core.cyber_has_pact("CMD") || !istype(H, /obj/machinery/computer/ship))
		return null
	return istype(H.linked) ? H.linked : null

/mob/observer/cyberspace/ai/node_petals(obj/O, singleton/cyber_node/N)
	. = ..()
	var/obj/overmap/visitable/ship/S = helm_ship(O)
	if (!S)
		return
	var/mode = S.cyber_engine_mode()
	if (mode != CYBER_ENGINES_OVER)
		.[CYBER_ENGINES_OVER] = "petal_op"
	if (mode != CYBER_ENGINES_STALL)
		.[CYBER_ENGINES_STALL] = "petal_op_bad"

/mob/observer/cyberspace/ai/petal_act(obj/O, action)
	var/obj/overmap/visitable/ship/S = (action == CYBER_ENGINES_OVER || action == CYBER_ENGINES_STALL) ? helm_ship(O) : null
	if (!S)
		return ..()
	close_petals()
	if (leaving || !node_permitted(O))
		return
	core.cyber_take_engines(S, action)
	cyber_ring(get_turf(O), CYBER_GIFT_COLOR, 3, 7)
	sound_to(src, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("(AI) set the engines of [S] to [action].", src, get_turf(O))

/mob/observer/cyberspace/ai/get_skill_value(skill_path)
	if (skill_path == SKILL_PILOT && core && core.cyber_has_pact("CMD"))
		return SKILL_MAX
	return ..()


// ---------------------------------------------------------------------------
// Пустое тело
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/list/cyber_husks = list()

/mob/living/silicon/ai/Destroy()
	cyber_husks = null
	return ..()

/mob/living/carbon/human/machine/cyber_husk/Initialize(mapload)
	. = ..()
	fully_replace_character_name("Machine")

/mob/living/carbon/human/machine/cyber_husk/Destroy()
	for (var/mob/living/silicon/ai/A in GLOB.silicon_mobs)
		if (A.cyber_husks)
			A.cyber_husks -= src
	return ..()

/// Пустое стоит, а не валится на пол, как уснувший игрок.
/mob/living/carbon/human/machine/cyber_husk/ssd_check()
	return FALSE

/mob/living/carbon/human/machine/cyber_husk/get_skill_value(skill_path)
	return cyber_session ? SKILL_MAX : ..()

/// Чужой карты у него нет: слушаются только двери того отсека, в котором тело стоит.
/mob/living/carbon/human/machine/cyber_husk/proc/opens(obj/O)
	return cyber_session && cyber_session.jailer() && cyber_borders(O, get_area(src))

/obj/machinery/door/allowed(mob/M)
	var/mob/living/carbon/human/machine/cyber_husk/H = M
	return (istype(H) && H.opens(src)) || ..()

/// В теле Machine и в оболочке B.O.R.I.S. оков нет: иди куда хочешь. Но выход в Сеть -- это снова свой отсек.
/mob/observer/cyberspace/ai/puppet_roams()
	return istype(puppet, /mob/living/carbon/human/machine/cyber_husk) || (puppet && cyber_puppet_kind(puppet) == "shell")

/mob/observer/cyberspace/ai/release_puppet(reason, to_body = FALSE)
	var/was_out = puppet_roams()
	. = ..()
	if (was_out && !to_body && !leaving && core?.cyber_leash && !core.cyber_leash.broken)
		drag_home()

/mob/observer/cyberspace/ai/proc/can_step_in(mob/living/carbon/human/H)
	return istype(H, /mob/living/carbon/human/machine/cyber_husk) && core && H.stat != DEAD && !H.cyber_session && !H.ckey && !puppet && !hijack_target

/mob/observer/cyberspace/ai/proc/step_in(mob/living/carbon/human/H)
	if (!web.ntnet_on(H.z))
		console_error("No NTNet there.")
		return
	if (!puppet_mind())
		return
	abort_job()
	stop_device_session(TRUE)
	puppet = H
	H.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("(AI) stepped into an empty Machine body.", src, get_turf(H))
	H.visible_message(SPAN_WARNING("\The [H] raises its head."))
	possess(H)

/mob/observer/cyberspace/ai/puppet_heat()
	if (istype(puppet, /mob/living/carbon/human/machine/cyber_husk))
		return 0
	return ..()

#undef CYBER_GIFT_COLOR
#undef CYBER_SHIELD_TIME
#undef CYBER_SHIELD_ROW
#undef CYBER_GIFT_RADS
#undef CYBER_GIFT_RAD_REST
#undef CYBER_GIFT_SIGHT
#undef CYBER_FUEL_PART
#undef CYBER_THRUST_BOOST
#undef CYBER_ENGINES_OVER
#undef CYBER_ENGINES_STALL
