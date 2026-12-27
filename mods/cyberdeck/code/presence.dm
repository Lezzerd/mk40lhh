// ---------------------------------------------------------------------------
// СОСТОЯНИЕ НА АВАТАРЕ вместо цифр на экране. Всё это видят и другие раннеры.
//   нагрев        -- аватар раскаляется, искрит и дымит, гул Веба растёт;
//   поломка деки  -- битые пиксели в силуэте;
//   конец сессии  -- силуэт расползается по строкам;
//   добыча        -- кристаллы летят следом; мигают, если связь вот-вот порвётся;
//   погоня        -- пол идёт рябью со стороны преследователя;
//   сброс, обрыв  -- отсчёт под ногами.
// Ход взлома нарисован на самой цели: замок, корни прокси, шов бэкдора.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_wear = list()
	var/list/shown_jobs = list()
	var/heat_stage = -1
	var/base_color
	var/next_ripple = 0
	var/list/cooling = list()
	var/image/danger_image
	var/danger_text

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_wear, shown_jobs)

/// Насколько близко конец связи: 0..3.
/mob/observer/cyberspace/proc/fray_stage()
	if (net_lost_at)
		return 3
	var/left = session_end - world.time
	return left < 1 MINUTES ? 3 : (left < 3 MINUTES ? 2 : (left < 6 MINUTES ? 1 : 0))

/mob/observer/cyberspace/proc/dead_stage()
	var/ok = deck ? deck.integrity_percent() : 100
	return ok < 62 ? 3 : (ok < 78 ? 2 : (ok < 92 ? 1 : 0))   // на 50% дека отключается

/mob/observer/cyberspace/sync_actors(turf/T0)
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (QDELETED(R) || R.leaving || !isturf(R.loc) || R.z != z || (R != src && !shown_actors[R]))
			continue
		var/dead = R.dead_stage()
		var/fray = R.fray_stage()
		var/files = R.deck ? min(3, length(R.deck.loot)) : 0
		if (!dead && !fray && !files)
			continue
		var/key = "\ref[R]-[dead][fray][files]"
		keep[key] = TRUE
		if (shown_wear[key])
			continue
		var/image/I = image(loc = R)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_AVATAR + 0.1
		I.appearance_flags = RESET_COLOR | RESET_ALPHA
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		if (dead)
			var/image/D = image(CYBER_ICON, "deadpix_[dead]")
			D.color = "#04070d"
			I.overlays += D
		if (fray)
			var/image/F = image(CYBER_ICON, "fray_[fray]")
			F.color = "#04070d"
			I.overlays += F
		var/list/spots = list(list(-19, 9), list(-23, -5), list(-14, -16))
		for (var/i = 1 to files)
			var/image/C = image(CYBER_ICON, fray == 3 ? "crystal_bad" : "crystal")
			C.color = "#e6bc46"
			C.pixel_x = spots[i][1]
			C.pixel_y = spots[i][2]
			I.overlays += C
		shown_wear[key] = I
		client.images += I
		if (files)
			animate(I, pixel_y = 2, time = 9, loop = -1, easing = SINE_EASING)
			animate(pixel_y = -1, time = 9, easing = SINE_EASING)
	prune(shown_wear, keep)


// ---------------------------------------------------------------------------
// Ход работы на целях
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/mark_target(list/keep, obj/O, state, col, layer_val)
	var/atom/movable/AN = QDELETED(O) ? null : cyber_anchor(O)
	if (!AN || AN.z != z || get_dist(src, AN) > CYBER_NODE_VIEW)
		return
	var/key = "\ref[O]-[state]"
	keep[key] = TRUE
	cyber_follow(place(shown_jobs, key, AN, state, layer_val, col, 255), AN)

/// Журнал идущей работы над целью (cyber_cast.dmi).
/mob/observer/cyberspace/proc/mark_work(list/keep, obj/O, state)
	var/atom/movable/AN = QDELETED(O) ? null : cyber_anchor(O)
	if (!AN || AN.z != z || get_dist(src, AN) > CYBER_NODE_VIEW)
		return
	var/key = "\ref[O]-work"
	keep[key] = TRUE
	var/image/I = cyber_follow(place(shown_jobs, key, AN, state, CYBER_LAYER_FX, "#ffffff", 255), AN)
	I.icon = CYBER_CAST_ICON
	I.plane = CYBER_PLANE_TEXT
	I.pixel_w = -8
	I.pixel_y = 18

/mob/observer/cyberspace/sync_nodes()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (!R.job_target)
			continue
		// открыто столько знаков пароля (или залито столько файла), сколько пройдено на самом деле
		var/stage = clamp(round(R.job_steps / max(1, R.job_total()) * 8), 0, 8)
		mark_work(keep, R.job_target, "[R.job_kind == "breach" ? "brute" : "upload"]_[stage]")
	for (var/datum/cyber_proxy/P in web.proxies)
		mark_target(keep, P.target, "root_3", CYBER_COLOR_PROXY, CYBER_LAYER_LINE)
	if (deck)
		for (var/datum/cyber_backdoor/B in deck.backdoors)
			mark_target(keep, B.target, "seam", "#e6bc46", CYBER_LAYER_NODE + 0.1)
	prune(shown_jobs, keep)

/// Молот: на полу остаются трещины.
/mob/observer/cyberspace/hard_breach(obj/O)
	var/turf/T = get_turf(O)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		var/image/C = image(CYBER_ICON, T, "crack")
		C.plane = CYBER_PLANE_WEB
		C.layer = CYBER_LAYER_DECOR
		C.color = "#ff7a5a"
		C.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += C
		C.transform = matrix(2, 0, 0, 0, 2, 0)
		animate(C, time = 60)
		animate(alpha = 0, time = 30)
		addtimer(new Callback(R, PROC_REF(drop_fx_image), C), 91)
	return ..()


// ---------------------------------------------------------------------------
// Жар, звон остывших скриптов, рябь погони
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/heat_ratio()
	return (deck && deck.max_heat) ? clamp(deck.heat / deck.max_heat, 0, 1) : 0

/mob/observer/cyberspace/proc/presence_tick()
	if (isnull(base_color))
		base_color = color || CYBER_COLOR_AVATAR
	var/ratio = heat_ratio()
	var/stage = round(ratio * 8)
	if (stage != heat_stage)
		heat_stage = stage
		var/hot = ratio > 0.6 ? BlendRGB("#ff8a3a", "#ffffff", (ratio - 0.6) / 0.4) : BlendRGB(base_color, "#ff8a3a", ratio / 0.6)
		animate(src, color = hot, time = 5)
		var/sound/hum = sound('sound/machines/sensors/sensorloop.ogg', repeat = TRUE, volume = 10 + stage * 4, channel = GLOB.cyber_sound_channel)
		hum.status = SOUND_UPDATE
		sound_to(src, hum)
	if (web_suspended)
		return
	if (ratio > 0.55 && prob(40 + ratio * 50))
		heat_spark(ratio)
	for (var/key in cooling)
		if (cooldowns[key] <= world.time)
			cooling -= key
			sound_to(src, sound('sound/machines/ping.ogg', volume = 14))
	for (var/key in cooldowns)
		if (cooldowns[key] > world.time)
			cooling[key] = TRUE
	if (world.time >= next_ripple)
		next_ripple = world.time + 2 SECONDS
		for (var/datum/cyber_entity/sentry/S in sentries)
			if (S.turned_until || !S.spot || S.spot.z != z || get_dist(src, S.spot) < 5)
				continue
			var/turf/T = loc
			for (var/i = 1 to 4)
				T = get_step_towards(T, S.spot) || T
			cyber_ring(T, CYBER_COLOR_BREACHED, 3, 12)

/mob/observer/cyberspace/proc/heat_spark(ratio)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		var/image/P = image(CYBER_ICON, loc, "mote")
		P.plane = CYBER_PLANE_WEB
		P.layer = CYBER_LAYER_FX
		P.color = ratio > 0.8 ? "#ffffff" : "#ffa24a"
		P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += P
		animate(P, pixel_x = rand(-14, 14), pixel_y = rand(14, 32), alpha = 0, time = rand(6, 11))
		addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 12)

/mob/observer/cyberspace/avatar_trail(turf/old)
	. = ..()
	if (!client || !old || heat_ratio() < 0.6)
		return
	var/image/I = image(CYBER_ICON, old, "dust")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.2
	I.color = "#7a6a66"
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	animate(I, pixel_y = 14, transform = matrix(4, 0, 0, 0, 4, 0), alpha = 0, time = 12)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 13)

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client)
		presence_tick()


// ---------------------------------------------------------------------------
// Отсчёт под ногами: сброс антивируса и потеря NTNet
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_danger(seconds)
	var/text = isnull(seconds) ? null : "[max(0, round(seconds))]"
	if (text == danger_text)
		return
	danger_text = text
	if (client && danger_image)
		client.images -= danger_image
	danger_image = null
	if (!client || !text)
		return
	danger_image = image(loc = src)
	danger_image.plane = CYBER_PLANE_TEXT
	danger_image.layer = CYBER_LAYER_PAD
	danger_image.color = CYBER_COLOR_PURGE
	danger_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	danger_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(danger_image, text, 16, FALSE)
	danger_image.transform = matrix(5, 0, 0, 0, 5, -46)
	client.images += danger_image
	animate(danger_image, transform = matrix(3, 0, 0, 0, 3, -46), time = 3, easing = QUAD_EASING | EASE_OUT)

/mob/observer/cyberspace/teardown_view()
	show_danger(null)
	return ..()

/mob/observer/cyberspace/suspend_web()
	show_danger(null)
	return ..()
