// ---------------------------------------------------------------------------
// ИММУНИТЕТ СЕТИ. Раннер здесь -- инородное тело, и убить его может любая защитная программа,
// а не только антивирус.
//  * Все удары идут через defense_burn(): лёд, файрволы, мины, приманки, стражи, охотники,
//    демоны. Удар греет и ломает деку и отдаётся болью в теле. Дека раскалилась до предела
//    от удара -- раннера ЛИКВИДИРУЮТ (принудительный разрыв).
//  * Лёд жжётся: прикосновение к обычному выдаёт, к укреплённому греет, чёрный и военный калечат.
//  * ЗАМЕТНОСТЬ (notice, 0..100) копится от шума и медленно спадает:
//      30 -- обход WATCHDOG: по экрану идёт луч, пока он идёт, двигаться нельзя;
//      60 -- из льда выходит демон Сети, с 80 их двое;
//     100 -- сегмент вокруг раннера изолируют и чистят: восемь секунд, чтобы уйти.
// Своих (сисоп, админская дека) обход, демоны и лёд не трогают.
// ---------------------------------------------------------------------------
#define CYBER_NOTICE_FADE     0.25           // за CYBER_TICK, пока никто не гонится
#define CYBER_NOTICE_SWEEP    30
#define CYBER_NOTICE_DAEMON   60
#define CYBER_NOTICE_PACK     80
#define CYBER_SWEEP_MIN       (40 SECONDS)
#define CYBER_SWEEP_MAX       (70 SECONDS)
#define CYBER_SWEEP_WARNING   (1.5 SECONDS)
#define CYBER_SWEEP_TIME      (3 SECONDS)
#define CYBER_DAEMON_GAP      (45 SECONDS)
#define CYBER_KILL_RADIUS     4
#define CYBER_ICE_TOUCH_GAP   (1 SECOND)

/mob/observer/cyberspace
	/// насколько раннер заметен защите Сети, 0..100
	var/notice = 0
	var/next_sweep = 0
	var/sweep_from = 0
	var/sweep_until = 0
	var/next_daemon = 0
	var/next_ice_touch = 0

/// Сеть считает раннера своим.
/mob/observer/cyberspace/proc/network_friend()
	return sysop_rights() && (!web.wild_z["[z]"] || has_admin_deck())

/mob/observer/cyberspace/proc/expose(amount)
	if (leaving || network_friend())
		return
	if (amount > 0 && deck)
		amount *= deck.noise
	notice = clamp(notice + amount, 0, 100)

/mob/observer/cyberspace/proc/lose_notice(amount)
	notice = max(0, notice - amount)
	sweep_from = 0
	sweep_until = 0

/// Удар защитной программы. После него раннера может уже не быть: вызывать последним.
/mob/observer/cyberspace/proc/defense_burn(heat, damage, source, exposure = 0)
	if (leaving || QDELETED(src))
		return
	expose(exposure)
	if (!deck)
		return
	if (ice_soak(heat, source))             // body_ice.dm
		lens_kick(1.3, 4)
		return
	deck.add_heat(heat)
	deck.take_internal_damage(damage)
	lens_kick(1.7, 6)
	cyber_shake(3, 5)
	if (istype(body))
		body.adjustHalLoss(round(heat * 0.4))
	deck.hit_taken(src)
	if (deck.heat >= deck.max_heat && !deck.overheat_saved(src, source))
		cyber_title("LIQUIDATED", source, CYBER_COLOR_PURGE)
		web_kick(CYBER_EXIT_FORCED, "[source] burns through the last of your deck and cuts the link for you.", TRUE)
		return
	console_error("[source]: deck [deck.integrity_percent()]%, heat [round(deck.heat)]/[deck.max_heat].")


// ---------------------------------------------------------------------------
// Лёд жжётся
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/bump(turf/dest)
	. = ..()
	var/ice = web.ice_level(dest)
	if (!ice || world.time < next_ice_touch || network_friend())
		return
	next_ice_touch = world.time + CYBER_ICE_TOUCH_GAP
	switch (ice)
		if (1)
			expose(1)
		if (2)
			expose(2)
			if (deck && deck.heat < deck.max_heat * 0.9)   // греет, но сам не убивает
				deck.add_heat(3)
			sound_to(src, sound('sound/effects/sparks1.ogg', volume = 15))
		if (3)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 25))
			defense_burn(8, 2, "BLACK ICE", 4)
		if (4)
			body?.adjustBrainLoss(1)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
			defense_burn(12, 3, "MILITARY ICE", 6)
		if (5)
			body?.adjustBrainLoss(2)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
			defense_burn(16, 4, "ICE", 6)


// ---------------------------------------------------------------------------
// Что шумит
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/do_ping()
	. = ..()
	expose(6)

/mob/observer/cyberspace/finish_proxy()
	expose(8)
	return ..()

/mob/observer/cyberspace/breach_success(obj/O, singleton/cyber_node/N)
	. = ..()
	expose(5)

/mob/observer/cyberspace/hard_breach(obj/O)
	expose(22)
	return ..()

/mob/observer/cyberspace/brute_force(obj/O, singleton/cyber_node/N)
	expose(18)
	return ..()

/mob/observer/cyberspace/status_lines()
	. = ..()
	. += "SEEN  [cyber_bar(notice, 100)]"


// ---------------------------------------------------------------------------
// Такт
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended)
		immune_tick()

/mob/observer/cyberspace/proc/hunters()
	. = 0
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (!S.finished && !S.turned_until)
			.++

/mob/observer/cyberspace/proc/immune_tick()
	if (network_friend())
		notice = 0
		return
	var/chased = hunters()
	if (!chased)
		notice = max(0, notice - CYBER_NOTICE_FADE)
	if (length(loading_fx))
		return
	if (web.wild_z["[z]"])                 // в руинах сторожей нет: на шум приходит тот, кому за это платят
		if (notice >= 100)
			notice = 50
			web.send_contract(src, weakref(body))
		return
	if (notice >= 100)
		process_kill()
		return
	if (notice >= CYBER_NOTICE_DAEMON && world.time >= next_daemon && chased < (notice >= CYBER_NOTICE_PACK ? 2 : 1))
		next_daemon = world.time + CYBER_DAEMON_GAP
		spawn_daemon()
		return
	if (chased || world.time < sweep_until)   // замирать перед охотником -- нечестно
		return
	if (notice >= CYBER_NOTICE_SWEEP && world.time >= next_sweep)
		next_sweep = world.time + rand(CYBER_SWEEP_MIN, CYBER_SWEEP_MAX)
		begin_sweep()


// ---------------------------------------------------------------------------
// WATCHDOG: пока луч идёт по экрану -- не двигаться
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin_sweep()
	sweep_from = world.time + CYBER_SWEEP_WARNING
	sweep_until = sweep_from + CYBER_SWEEP_TIME
	console_error("WATCHDOG: PROCESS COUNT. HOLD STILL.")
	system_voice("sweep", TRUE)
	sound_to(src, sound('sound/effects/scanbeep.ogg', volume = 40))
	cyber_float_text("HOLD STILL", CYBER_COLOR_PURGE)
	addtimer(new Callback(src, PROC_REF(sweep_beam)), CYBER_SWEEP_WARNING)
	addtimer(new Callback(src, PROC_REF(end_sweep), sweep_until), CYBER_SWEEP_WARNING + CYBER_SWEEP_TIME)

/// Столб света проходит сцену слева направо. Он на плоскости Веба: линза гнёт и его.
/mob/observer/cyberspace/proc/sweep_beam()
	if (!client || web_suspended || !sweep_until)
		return
	var/edge = (cyber_view_size(client)[1] / 2 + 2) * world.icon_size
	var/obj/screen/cyber_fx/B = new
	B.icon = cyber_band_icon()
	B.icon_state = ""
	B.plane = CYBER_PLANE_WEB
	B.layer = CYBER_LAYER_FX + 0.5
	B.color = CYBER_COLOR_PURGE
	B.blend_mode = BLEND_ADD
	B.alpha = 190
	var/matrix/from = matrix()
	from.Scale(60, 3)
	from.Turn(90)
	var/matrix/goal = matrix(from)
	from.Translate(-edge, 0)
	goal.Translate(edge, 0)
	B.transform = from
	animate(B, transform = goal, time = CYBER_SWEEP_TIME)
	cyber_screen_fx(client, B, CYBER_SWEEP_TIME + 1)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 20))

/mob/observer/cyberspace/proc/end_sweep(stamp)
	if (leaving || QDELETED(src) || sweep_until != stamp)
		return   // пойман или сбросил обход
	sweep_from = 0
	sweep_until = 0
	lose_notice(15)
	console_print("WATCHDOG: count matches. It moves on.", CYBER_COLOR_DEAD)

/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (leaving || QDELETED(src) || loc == old || !sweep_until || world.time < sweep_from || world.time > sweep_until)
		return
	sweep_from = 0
	sweep_until = 0
	expose(25)
	console_error("WATCHDOG: UNREGISTERED PROCESS.")
	command_flash()
	purge_flash()
	lens_kick(1.8, 8)
	sound_to(src, sound('sound/machines/warning-buzzer.ogg', volume = 40))
	next_daemon = world.time + CYBER_DAEMON_GAP
	spawn_daemon()


// ---------------------------------------------------------------------------
// ДЕМОН: страж без крепости, выходит прямо из льда на краю обзора
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/daemon
	/// откуда вышел
	var/turf/from

/datum/cyber_entity/sentry/daemon/start()
	if (!runner || !runner.client || !from)
		return FALSE
	var/datum/cyber_fortress/stub = new      // стражу нужна крепость-хозяин
	stub.core = from
	stub.color = CYBER_COLOR_BREACHED
	stub.name = "NETWORK DAEMON"
	fortress = stub
	return ..()

/datum/cyber_entity/sentry/daemon/Destroy()
	var/datum/cyber_fortress/stub = fortress
	. = ..()
	if (stub && !stub.area)
		qdel(stub)

/mob/observer/cyberspace/proc/spawn_daemon()
	var/list/walls = list()
	var/list/open = list()
	for (var/turf/T in visible)
		var/d = get_dist(src, T)
		if (d < 5 || d > 9)
			continue
		if (web.ice_level(T))
			walls += T
		else if (web.can_enter(T))
			open += T
	var/turf/at = length(walls) ? pick(walls) : (length(open) ? pick(open) : null)
	if (!at)
		return
	var/datum/cyber_entity/sentry/daemon/W = new (src)
	W.from = at
	if (!W.start())
		qdel(W)
		return
	sentries += W
	cyber_ring(at, CYBER_COLOR_BREACHED, 4, 8)
	ice_shards(at, 8, 24)
	console_error("DAEMON [cyber_bearing(src, at)]. It has your signature.")
	system_voice("daemon", TRUE)
	sound_to(src, sound('sound/machines/sensors/newcontact.ogg', volume = 40))


// ---------------------------------------------------------------------------
// ЛИКВИДАЦИЯ: антивирус чистит место, где стоит раннер. Экипаж слышит сирену устройства.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/process_kill()
	notice = 50
	system_voice("kill", TRUE)
	var/turf/entry = get_turf(entry_apc)
	var/obj/machinery/source
	for (var/obj/machinery/M in range(CYBER_KILL_RADIUS, src))
		if (M == entry_apc || !M.operable() || istype(M, /obj/machinery/power/apc))
			continue
		source = M
		if (istype(M, /obj/machinery/computer) || istype(M, /obj/machinery/door/airlock))
			break
	if (!source)
		spawn_daemon()
		spawn_daemon()
		return
	// точку входа не трогаем: от такого сброса было бы не уйти
	var/list/zone = list()
	for (var/turf/T in range(CYBER_KILL_RADIUS, src))
		if (T != entry)
			zone += T
	web.start_purge(source, zone, "process liquidation")
	cyber_title("LIQUIDATION", "leave the red zone", CYBER_COLOR_PURGE)

#undef CYBER_NOTICE_FADE
#undef CYBER_NOTICE_SWEEP
#undef CYBER_NOTICE_DAEMON
#undef CYBER_NOTICE_PACK
#undef CYBER_SWEEP_MIN
#undef CYBER_SWEEP_MAX
#undef CYBER_SWEEP_WARNING
#undef CYBER_SWEEP_TIME
#undef CYBER_DAEMON_GAP
#undef CYBER_KILL_RADIUS
#undef CYBER_ICE_TOUCH_GAP
