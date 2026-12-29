// ---------------------------------------------------------------------------
// ИНФОТЕХНИК -- СИСОП СЕТИ.
//
// В комнате мониторинга телекоммуникаций стоит КРЕСЛО НЕТРАННЕРА со встроенной
// декой сисопа: имплант не нужен, нужен доступ к телекомам. Сел, пристегнулся,
// "Dive into the Web" -- и ты в Сети как сисоп:
//  * защита крепостей тебя не трогает, мины и приманки видны, чёрный лёд
//    крепостей проходим, выход -- откуда угодно (связь держит кресло);
//  * ACCESS даёт корень всех крепостей сразу -- только служебные операции;
//  * NETSTAT -- кто сейчас в Сети, откуда подключён и насколько горяча его дека;
//  * скрипты деки сисопа: WALL (временный лёд), UPLIFT (временный лифт),
//    TRAP (мина или смола), WARDEN (страж против чужих раннеров), PING.
// Сессия длиннее обычной, но тело в кресле беззащитно: встал или кресло
// сдвинули -- связь рвётся.
// ---------------------------------------------------------------------------

#define CYBER_SYSOP_SESSION      (60 MINUTES)
#define CYBER_SYSOP_WALL_TIME    (3 MINUTES)
#define CYBER_SYSOP_LIFT_TIME    (2 MINUTES)
#define CYBER_SYSOP_TRAP_TIME    (10 MINUTES)
#define CYBER_SYSOP_TRAP_MAX     6
#define CYBER_SYSOP_ACCESS       access_tcomsat

// ---------------------------------------------------------------------------
// Кресло и встроенная дека
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/sysop
	name = "sysop deck"
	desc = "A console-grade deck built into a netrunner chair."
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/sysop_wall, /singleton/cyber_script/sysop_lift, /singleton/cyber_script/sysop_trap, /singleton/cyber_script/sysop_warden, /singleton/cyber_script/tech/sever, /singleton/cyber_script/tech/vulcan, /singleton/cyber_script/tech/quarantine, /singleton/cyber_script/tech/decrypt, /singleton/cyber_script/sudo)
	max_heat = 150
	script_bays = 10
	sealed = TRUE

/obj/structure/bed/chair/office/netrunner
	name = "netrunner chair"
	desc = "A reworked operating table wired straight into the telecommunications core. Lie down, buckle in and it lets the system operator dive into the Web without a neural deck."
	anchored = TRUE
	// спрайт -- переделанный операционный стол: неоновый кабель, тёмная обивка; во время сессии мигает
	icon = 'mods/cyberdeck/icons/netrunner_chair.dmi'
	icon_state = "netrunner"
	color = null
	buckle_stance = BUCKLE_FORCE_PRONE
	buckle_pixel_shift = list(0, 0, 4)
	obj_flags = 0
	var/obj/item/organ/internal/augment/active/cyberdeck/sysop/deck
	var/mob/observer/cyberspace/session

/obj/structure/bed/chair/office/netrunner/Initialize()
	. = ..()
	deck = new (src)

// Без материалов, обивки и подлокотников офисного кресла: свой спрайт целиком.
/obj/structure/bed/chair/office/netrunner/on_update_icon()
	ClearOverlays()
	icon_state = session ? "netrunner_active" : "netrunner"
	SetName(initial(name))

/obj/structure/bed/chair/office/netrunner/Destroy()
	if (session)
		var/mob/observer/cyberspace/S = session
		session = null
		S.jack_out(CYBER_EXIT_FORCED, "The netrunner chair is torn apart!")
	QDEL_NULL(deck)
	return ..()

/obj/structure/bed/chair/office/netrunner/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("Sit down, buckle in and use the <b>Dive into the Web</b> verb. Telecommunications access required."))
		if (deck)
			to_chat(user, SPAN_NOTICE("Sysop deck: [deck.integrity_percent()]%, heat [round(deck.heat)]/[deck.max_heat]."))

/obj/structure/bed/chair/office/netrunner/verb/dive()
	set name = "Dive into the Web"
	set category = "Object"
	set src in view(0)
	var/mob/living/carbon/human/H = usr
	if (!istype(H) || H.buckled != src || H.stat || !H.client)
		to_chat(usr, SPAN_WARNING("Buckle into the chair first."))
		return
	if (session)
		to_chat(H, SPAN_WARNING("The chair already carries a session."))
		return
	if (!deck || deck.is_broken())
		to_chat(H, SPAN_WARNING("The sysop deck is fried."))
		return
	var/obj/item/card/id/I = H.GetIdCard()
	if (!I || !(CYBER_SYSOP_ACCESS in I.GetAccess()))
		to_chat(H, SPAN_WARNING("The chair refuses your credentials: telecommunications access required."))
		return
	H.visible_message(SPAN_NOTICE("[H] leans back as the netrunner chair's headrest clamps around their skull."), SPAN_NOTICE("The headrest clamps down. Handshake with the telecommunications core..."))
	if (!do_after(H, CYBER_JACK_DELAY, src))
		return
	if (session || H.buckled != src || !H.client)
		return
	var/mob/observer/cyberspace/C = new (get_turf(src))
	if (!C.begin_sysop(H, src))
		qdel(C)

/// Человек в кресле "носит" деку кресла.
/mob/living/carbon/human/get_cyberdeck()
	. = ..()
	if (!.)
		var/obj/structure/bed/chair/office/netrunner/N = buckled
		if (istype(N) && N.deck && !N.deck.is_broken())
			return N.deck

/// Свободна ли клетка под кресло: пол без плотных вещей, конструкций и машин (кабели и трубы не мешают).
/proc/cyber_chair_spot_ok(turf/T)
	if (!istype(T, /turf/simulated/floor) || T.density)
		return FALSE
	for (var/atom/movable/AM in T)
		if (AM.density || istype(AM, /obj/structure) || istype(AM, /obj/machinery))
			return FALSE
	return TRUE

/// Кресло в комнате мониторинга телекомов (если на карте его ещё нет): у компьютера, лицом к нему.
/hook/roundstart/proc/cyber_place_netrunner_chair()
	if (locate(/obj/structure/bed/chair/office/netrunner) in world)
		return TRUE
	var/room = text2path("/area/tcommsat/computer")   // строкой: комната есть не на каждой карте
	if (!room)
		return TRUE
	for (var/area/A in world)
		if (!istype(A, room))
			continue
		var/turf/best
		var/face
		for (var/obj/machinery/computer/C in A)
			for (var/d in GLOB.cardinal)
				var/turf/T = get_step(C, d)
				if (T && T.loc == A && cyber_chair_spot_ok(T))
					best = T
					face = get_dir(T, C)
					break
			if (best)
				break
		if (!best)
			for (var/turf/T in A)
				if (cyber_chair_spot_ok(T))
					best = T
					break
		if (best)
			var/obj/structure/bed/chair/office/netrunner/N = new (best)
			if (face)
				N.set_dir(face)
			log_debug("Netrunner chair placed at [best.x],[best.y],[best.z] ([A.name]).")
			return TRUE
	log_debug("Netrunner chair: no free spot in /area/tcommsat/computer.")
	return TRUE



// ---------------------------------------------------------------------------
// Сессия сисопа
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/obj/structure/bed/chair/office/netrunner/sysop_chair
	var/list/sysop_traps = list()

/mob/observer/cyberspace/proc/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	body = H
	sysop = TRUE
	sysop_chair = chair
	var/area/A = get_area(chair)
	entry_apc = A ? A.apc : null
	deck = chair.deck
	if (!deck || !H.ckey)
		return FALSE
	entry_turf = web.nearest_enterable(get_turf(chair))
	if (!entry_turf)
		to_chat(H, SPAN_WARNING("The core finds nowhere to anchor you."))
		return FALSE
	allowed_z = GetConnectedZlevels(entry_turf.z)
	chair.session = src
	chair.update_icon()
	real_name = "[H.real_name] (sysop)"
	SetName(real_name)
	color = "#86dc7c"
	last_damage = H.getBruteLoss() + H.getFireLoss()
	session_end = world.time + CYBER_SYSOP_SESSION
	forceMove(entry_turf)
	was_resting = H.resting
	web.register_runner(src)
	ckey = H.ckey
	if (!client)
		web.unregister_runner(src)
		chair.session = null
		chair.update_icon()
		return FALSE
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	addtimer(new Callback(src, PROC_REF(console_print), "SYSOP SESSION.", CYBER_COLOR_LINKED), CYBER_LOADING_TIME + 5)
	return TRUE

/mob/observer/cyberspace/link_ok()
	if (!sysop)
		return ..()
	return sysop_chair && !QDELETED(sysop_chair) && body && body.buckled == sysop_chair

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (sysop_chair)
		sysop_chair.session = null
		sysop_chair.update_icon()
		sysop_chair = null
	for (var/datum/cyber_defense/D in sysop_traps)
		if (!QDELETED(D))
			D.placed_by = null   // ловушки остаются в Сети до своего срока
	sysop_traps.Cut()
	return ..()

/// Сисоп выходит откуда угодно: связь держит кресло.
/mob/observer/cyberspace/request_exit()
	if (sysop && !leaving)
		jack_out(CYBER_EXIT_NORMAL)
		return
	return ..()

/// Сисоп и дека-ключ проходят сквозь чёрный лёд крепостей (это их лёд).
/mob/observer/cyberspace/cyber_step(direction)
	if (core_key() && !leaving && client && world.time >= stun_until)
		var/turf/dest = get_step(src, direction)
		if (dest && web.guards[dest] == 3 && (dest.z in allowed_z))
			set_dir(direction)
			var/turf/old = loc
			forceMove(dest)
			avatar_trail(old)
			refresh_view()
			return
	return ..()

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "netstat")
		if (!is_cybertech())
			console_error("NETSTAT needs sysop credentials or a cybertech deck.")
		else
			console_netstat()
		return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_netstat()
	var/n = 0
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving)
			continue
		n++
		var/where = (R.z == z) ? "[get_dist(src, R)]m [dir2text(get_dir(src, R))]" : "another deck"
		var/col = R.sysop ? CYBER_COLOR_LINKED : CYBER_COLOR_BREACHED
		var/list/flags = list()
		if (R.sysop)
			flags += "SYSOP"
		if (R.root_fortress && R.root_until > world.time)
			flags += "ROOT:[R.root_fortress.dept]"
		if (R.traced_until > world.time && R.body)
			flags += "BODY:[cyber_area_name(R.body)]"
		console_print("RUNNER-[copytext(md5("\ref[R]"), 1, 5)]  jack: [R.entry_apc ? cyber_area_name(R.entry_apc) : "?"]  [where]  heat [R.deck ? round(R.deck.heat) : 0]  [jointext(flags, " ")]", col)
	if (!n)
		console_print("The Web is quiet: no other runners.", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// Временный лёд и временные лифты
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> world.time: лёд, поднятый сисопом
	var/list/temp_ice = list()
	/// turf -> world.time: лифты, поднятые сисопом
	var/list/temp_lifts = list()

/singleton/cyber_web/proc/raise_temp_ice(turf/T, duration)
	if (!T || guards[T] || ice_level(T) || !can_enter(T))
		return FALSE
	for (var/mob/observer/cyberspace/R in runners)
		if (R.loc == T)
			return FALSE
	guards[T] = 2
	temp_ice[T] = world.time + duration
	addtimer(new Callback(src, PROC_REF(drop_temp_ice), T), duration)
	return TRUE

/singleton/cyber_web/proc/drop_temp_ice(turf/T)
	if (!temp_ice[T] || temp_ice[T] > world.time)
		return
	temp_ice -= T
	if (guards[T] == 2)
		guards -= T

/singleton/cyber_web/lifts_on(z)
	. = ..()
	var/list/extra
	for (var/turf/T in temp_lifts)
		if (temp_lifts[T] <= world.time)
			temp_lifts -= T
			continue
		if (T.z == z && !(T in .))
			LAZYADD(extra, T)
	if (extra)
		. = . + extra   // копия: не портим список случайных площадок

/singleton/cyber_web/proc/raise_temp_lift(turf/T, duration)
	if (!T || !can_enter(T) || (!HasAbove(T.z) && !HasBelow(T.z)))
		return FALSE
	temp_lifts[T] = world.time + duration
	return TRUE


// ---------------------------------------------------------------------------
// Скрипты деки сисопа
// ---------------------------------------------------------------------------
/singleton/cyber_script/sysop_wall
	name = "WALL"
	desc = "Sysop only. Raises hardened ICE across a corridor: three blocks in a line, facing the given direction, for three minutes."
	heat = 15
	cooldown = 10 SECONDS
	command = "wall"
	usage = "wall \[north|south|east|west\]"

/singleton/cyber_script/sysop_wall/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "WALL answers only to sysop credentials."

/singleton/cyber_script/sysop_wall/console(mob/observer/cyberspace/user, list/args_list)
	var/direction = user.dir
	if (length(args_list))
		direction = text2dir(lowertext(args_list[1]))
	if (!(direction in GLOB.cardinal))
		user.console_error("Usage: wall \[north|south|east|west\]")
		return
	user.run_script(src, null, direction)

/singleton/cyber_script/sysop_wall/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/C = get_step(user, mode)
	var/n = 0
	for (var/turf/T in list(C, get_step(C, turn(mode, 90)), get_step(C, turn(mode, -90))))
		if (user.web.raise_temp_ice(T, CYBER_SYSOP_WALL_TIME))
			n++
	user.console_print("WALL: [n] block\s of ICE raised for [CYBER_SYSOP_WALL_TIME / (1 MINUTE)] min.", CYBER_COLOR_ICE)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.refresh_view(TRUE)

/singleton/cyber_script/sysop_lift
	name = "UPLIFT"
	desc = "Sysop only. Opens a temporary lift pad under you for two minutes."
	heat = 15
	cooldown = 30 SECONDS
	command = "uplift"
	usage = "uplift"

/singleton/cyber_script/sysop_lift/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "UPLIFT answers only to sysop credentials."

/singleton/cyber_script/sysop_lift/use(mob/observer/cyberspace/user, atom/target, mode)
	if (!user.web.raise_temp_lift(get_turf(user), CYBER_SYSOP_LIFT_TIME))
		user.console_error("No deck above or below to link a lift to.")
		return
	user.console_print("UPLIFT: lift pad open here for [CYBER_SYSOP_LIFT_TIME / (1 MINUTE)] min. LIFT UP/DOWN to ride.", CYBER_COLOR_PAD)
	user.refresh_view(TRUE)

/singleton/cyber_script/sysop_trap
	name = "TRAP"
	desc = "Sysop only. Lays a hidden logic mine (default) or a patch of tar code under you for ten minutes."
	heat = 10
	cooldown = 5 SECONDS
	command = "trap"
	usage = "trap \[mine|tar\]"

/singleton/cyber_script/sysop_trap/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!user.sysop_rights())
		return "TRAP answers only to sysop credentials."
	if (length(user.sysop_traps) >= CYBER_SYSOP_TRAP_MAX)
		return "You already keep [CYBER_SYSOP_TRAP_MAX] traps in the Web."
	return null

/singleton/cyber_script/sysop_trap/console(mob/observer/cyberspace/user, list/args_list)
	var/kind = length(args_list) ? lowertext(args_list[1]) : "mine"
	if (!(kind in list("mine", "tar")))
		user.console_error("Usage: trap \[mine|tar\]")
		return
	user.run_script(src, null, kind)

/singleton/cyber_script/sysop_trap/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(user)
	var/path = (mode == "tar") ? /datum/cyber_defense/tar : /datum/cyber_defense/mine
	var/datum/cyber_fortress/F
	for (var/datum/cyber_fortress/X in user.web.fortresses)
		if (X.contains(T))
			F = X
	var/datum/cyber_defense/D = user.web.add_defense(path, T, F, user.ckey, CYBER_SYSOP_TRAP_TIME)
	if (!D)
		user.console_error("Something is already set on this tile.")
		return
	user.sysop_traps += D
	for (var/datum/cyber_defense/old in user.sysop_traps.Copy())
		if (QDELETED(old))
			user.sysop_traps -= old
	user.console_print("TRAP: [D.name] set here for [CYBER_SYSOP_TRAP_TIME / (1 MINUTE)] min ([length(user.sysop_traps)]/[CYBER_SYSOP_TRAP_MAX]).", CYBER_COLOR_PURGE)
	user.refresh_view(TRUE)

/singleton/cyber_script/sysop_warden
	name = "WARDEN"
	desc = "Sysop only. Releases a warden against every foreign runner within ten tiles: it hunts them like a fortress sentry."
	heat = 30
	cooldown = 40 SECONDS
	command = "warden"
	usage = "warden"

/singleton/cyber_script/sysop_warden/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "WARDEN answers only to sysop credentials."

/singleton/cyber_script/sysop_warden/use(mob/observer/cyberspace/user, atom/target, mode)
	var/n = 0
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R == user || R.sysop || R.leaving || R.z != user.z || get_dist(R, user) > 10)
			continue
		var/datum/cyber_entity/sentry/warden/W = new (R)
		W.from = get_turf(user)
		if (!W.start())
			qdel(W)
			continue
		R.sentries += W
		R.console_error("A SYSOP WARDEN is hunting you!")
		n++
	user.console_print(n ? "WARDEN released against [n] runner\s." : "No foreign runners within reach.", n ? CYBER_COLOR_LINKED : CYBER_COLOR_DEAD)

/// Страж сисопа: выходит из точки сисопа, без крепости.
/datum/cyber_entity/sentry/warden
	var/turf/from

/datum/cyber_entity/sentry/warden/start()
	if (!runner || !runner.client || !from)
		return FALSE
	var/datum/cyber_fortress/stub = new
	stub.core = from
	stub.color = "#86dc7c"
	stub.name = "SYSOP WARDEN"
	fortress = stub
	. = ..()

/datum/cyber_entity/sentry/warden/Destroy()
	if (fortress && !fortress.area)
		QDEL_NULL(fortress)
	return ..()

#undef CYBER_SYSOP_ACCESS
