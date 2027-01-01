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
//  * скрипты сисопа (sysop_scripts.dm) и UPLIFT (временный лифт); гнёзда открыты, их меняют
//    программой deckware с любого компьютера рядом с креслом;
//  * своя дека не отключается: её скрипты, код, подписи отделов и ботнет работают вместе со скриптами кресла, греется
//    и получает урон тоже она. Кресло добавляет запас по нагреву и мощность. Сгорела -- сессию держит дека кресла;
//  * кто сел без своего льда, того на время сессии закрывает лёд кресла.
// Сессия длиннее обычной, но тело в кресле беззащитно: встал или кресло
// сдвинули -- связь рвётся.
// ---------------------------------------------------------------------------

#define CYBER_SYSOP_SESSION      (60 MINUTES)
#define CYBER_SYSOP_LIFT_TIME    (2 MINUTES)
#define CYBER_SYSOP_ACCESS       access_tcomsat
#define CYBER_SYSOP_COOLING      50              // на столько больше держит своя дека, пока её охлаждает кресло

// ---------------------------------------------------------------------------
// Кресло и встроенная дека
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/sysop
	name = "sysop deck"
	desc = "A console-grade deck built into a netrunner chair."
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/tech/mend, /singleton/cyber_script/tech/scrub, /singleton/cyber_script/tech/trace, /singleton/cyber_script/tech/vulcan, /singleton/cyber_script/aegis, /singleton/cyber_script/tech/quarantine, /singleton/cyber_script/tech/howitzer, /singleton/cyber_script/tech/steamroller, /singleton/cyber_script/tech/recall, /singleton/cyber_script/sysop_lift, /singleton/cyber_script/sudo)
	icon_state = "deck_sysop"
	max_heat = 150
	script_bays = 13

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

/// Своя дека в кресле остаётся главной, кресло её дополняет. Нет своей или сгорела -- работает дека кресла.
/mob/living/carbon/human/get_cyberdeck()
	. = ..()
	var/obj/structure/bed/chair/office/netrunner/N = buckled
	if (!. && istype(N) && N.deck && !N.deck.is_broken())
		return N.deck

/// Дека кресла, в котором сидит хозяин этой. live -- только пока он в Сети через кресло.
/obj/item/organ/internal/augment/active/cyberdeck/proc/chair_deck(live = TRUE)
	var/mob/living/carbon/human/H = owner
	var/obj/structure/bed/chair/office/netrunner/N = istype(H) ? H.buckled : null
	if (!istype(N) || !N.deck || N.deck == src || N.deck.is_broken())
		return null
	if (live && N.session?.body != H)
		return null
	return N.deck

/// Сколько копий кода под рукой, вместе с памятью кресла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/copies(singleton/cyber_script/S)
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	return (code[S] || 0) + (C ? (C.code[S] || 0) : 0)

/// Подпись отдела собрана в этой деке или в кресле.
/obj/item/organ/internal/augment/active/cyberdeck/proc/gate_signed(id)
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	return gate_keys[id] || C?.gate_keys[id]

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
	/// лёд одолжило кресло: с концом сессии он уйдёт
	var/lent_ice = FALSE
	/// своя дека, которую охлаждает кресло
	var/obj/item/organ/internal/augment/active/cyberdeck/docked

/mob/observer/cyberspace/proc/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	body = H
	sysop = TRUE
	sysop_chair = chair
	var/area/A = get_area(chair)
	entry_apc = A ? A.apc : null
	deck = H.get_cyberdeck() || chair.deck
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
	if (!H.cyber_ice && !length(H.cyber_oc_parts))
		lent_ice = TRUE
		H.cyber_ice = GET_SINGLETON(/singleton/cyber_body_ice/corporate)     // не set_body_ice(): тот ещё и лечит
		H.cyber_ice_damage = 0
		H.cyber_ice_open_until = 0
	if (deck != chair.deck)
		docked = deck
		docked.max_heat += CYBER_SYSOP_COOLING
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	addtimer(new Callback(src, PROC_REF(console_print), "SYSOP SESSION.", CYBER_COLOR_LINKED), loading_time + 5)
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
	if (docked)
		docked.max_heat -= CYBER_SYSOP_COOLING
		docked.heat = min(docked.heat, docked.max_heat)
		docked = null
	if (lent_ice)
		lent_ice = FALSE
		if (istype(body) && body.cyber_ice && body.cyber_ice.type == /singleton/cyber_body_ice/corporate)
			body.set_body_ice(null)
	return ..()

/// Сисоп выходит откуда угодно: связь держит кресло.
/mob/observer/cyberspace/request_exit()
	if (sysop && !leaving)
		jack_out(CYBER_EXIT_NORMAL)
		return
	return ..()

/// Сисоп проходит сквозь чёрный лёд крепостей (это его лёд).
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
		if (!sysop_rights())
			console_error("NETSTAT needs sysop credentials.")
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

/// Никого ли на этом тайле нет: лёд не растёт сквозь тех, кто в Сети.
/singleton/cyber_web/proc/ice_fits(turf/T)
	if (!T || istype(T, /turf/space) || istype(T, /turf/simulated/open))
		return FALSE
	for (var/mob/observer/cyberspace/R in runners)
		if (R.loc == T)
			return FALSE
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.spot == T && !A.dead)
			return FALSE
	return TRUE

/singleton/cyber_web/proc/raise_temp_ice(turf/T, duration)
	if (!T || guards[T] || ice_level(T) || !can_enter(T) || !ice_fits(T))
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


#undef CYBER_SYSOP_SESSION
#undef CYBER_SYSOP_LIFT_TIME
#undef CYBER_SYSOP_ACCESS
#undef CYBER_SYSOP_COOLING
