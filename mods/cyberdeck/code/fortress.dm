// ---------------------------------------------------------------------------
// КРЕПОСТИ ДАННЫХ И ЛЕДОКОЛ.
//
// Ледокол (скрипт ICEBREAKER, команда BREAK) разбивает блоки льда за несколько
// ударов: обычный лёд -- CYBER_ICE_HP_1, укреплённый -- _2, чёрный лёд крепости -- _3.
// Трещины затягиваются, если долго не бить; разбитый лёд нарастает снова.
//
// Крепость данных -- кабинет главы отдела (ст. инженер, гл. врач, глава охраны,
// капитан, научрук). Её периметр (стены, двери, окна) и кольцо вокруг ядра покрыты
// чёрным льдом. Удар по чёрному льду поднимает тревогу: из ядра выходят стражи
// (охотятся на раннера, жгут деку), а по радио отдела проходит сигнал вторжения.
// Ядро крепости -- цель раннера: команда ACCESS рядом с ним открывает корневой доступ.
// Операции корневого доступа (влияние на реальный мир) подключаются через
// /datum/cyber_fortress/proc/operations().
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Урон льду (общий для всех раннеров)
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> list(ударов, время последнего удара)
	var/list/ice_damage = list()

/singleton/cyber_web/proc/ice_hp(level)
	switch (level)
		if (1)
			return CYBER_ICE_HP_1
		if (2)
			return CYBER_ICE_HP_2
	return CYBER_ICE_HP_3

/// 0..1 -- насколько блок разбит (для отрисовки трещин).
/singleton/cyber_web/proc/ice_crack(turf/T)
	var/list/D = ice_damage[T]
	if (!D)
		return 0
	if (world.time - D[2] > CYBER_ICE_FORGET)
		ice_damage -= T
		return 0
	var/level = ice_level(T)
	return level ? clamp(D[1] / ice_hp(level), 0, 1) : 0

/// Удар по льду. TRUE -- блок разбит.
/singleton/cyber_web/proc/ice_hit(turf/T, power = 1)
	var/level = ice_level(T)
	if (!level)
		return FALSE
	var/list/D = ice_damage[T]
	if (!D || world.time - D[2] > CYBER_ICE_FORGET)
		D = list(0, 0)
	D[1] += power
	D[2] = world.time
	ice_damage[T] = D
	if (D[1] < ice_hp(level))
		return FALSE
	ice_damage -= T
	melt_ice(T, CYBER_ICE_REGROW)
	return TRUE


// ---------------------------------------------------------------------------
// Ледокол: удар, треск, осколки
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/ice_strike(turf/T)
	var/level = web.ice_level(T)
	if (!level)
		return
	var/datum/cyber_fortress/F = web.fortress_of(T)
	set_dir(get_dir(src, T))
	icebreaker_bolt(T)
	var/broken = web.ice_hit(T, deck ? deck.hack_power : 1)
	if (F)
		F.alarm(src)
	if (!broken)
		var/image/I = shown_ice[T]
		if (I)
			var/base_x = I.pixel_x
			animate(I, color = "#ffffff", pixel_x = base_x + rand(-2, 2), pixel_y = rand(-2, 2), time = 1)
			animate(pixel_x = base_x, pixel_y = 0, time = 1)
		ice_shards(T, 3, 10)
		sound_to(src, sound(pick('sound/effects/glass_crack1.ogg', 'sound/effects/glass_crack2.ogg', 'sound/effects/glass_crack3.ogg', 'sound/effects/glass_crack4.ogg'), volume = 45))
		sound_to(src, sound('sound/effects/zapbeep.ogg', volume = 15))
		var/left = web.ice_hp(level) - round(web.ice_crack(T) * web.ice_hp(level))
		console_print("ICEBREAKER: [level > 2 ? "BLACK ICE" : (level > 1 ? "HARDENED ICE" : "ICE")] cracked, [max(1, left)] more.", "#8fe9ff")
		refresh_view(TRUE)
		return
	// разбит: блок разлетается
	var/image/I = shown_ice[T]
	if (I)
		shown_ice -= T
		animate(I, transform = matrix(1.6, 0, 0, 0, 1.6, 0), alpha = 0, color = "#ffffff", time = 4, easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 5)
	ice_shards(T, 8, 22)
	cyber_shake(2, 3)
	sound_to(src, sound(pick('sound/effects/Glassbr1.ogg', 'sound/effects/Glassbr2.ogg', 'sound/effects/Glassbr3.ogg'), volume = 55))
	sound_to(src, sound('sound/effects/bsd_zap_2.ogg', volume = 20))
	console_print("ICEBREAKER: block shattered. It regrows in [round(CYBER_ICE_REGROW / 600)] min.", "#ffffff")
	refresh_view(TRUE)

/mob/observer/cyberspace/proc/drop_fx_image(image/I)
	if (client)
		client.images -= I

/// Короткий разряд от аватара к блоку.
/mob/observer/cyberspace/proc/icebreaker_bolt(turf/T)
	if (!client)
		return
	var/image/B = image(CYBER_ICON, get_turf(src), "ping")
	B.plane = CYBER_PLANE_WEB
	B.layer = CYBER_LAYER_FX
	B.color = "#bff7ff"
	B.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	B.transform = matrix(0.3, 0, 0, 0, 0.3, 0)
	client.images += B
	animate(B, pixel_x = (T.x - x) * world.icon_size * 0.6, pixel_y = (T.y - y) * world.icon_size * 0.6, transform = matrix(0.8, 0, 0, 0, 0.8, 0), alpha = 0, time = 2)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), B), 3)

/// Осколки льда разлетаются от блока.
/mob/observer/cyberspace/proc/ice_shards(turf/T, count, spread)
	if (!client)
		return
	var/col = (web.ice_level(T) > 2) ? CYBER_COLOR_ICE_BLACK : CYBER_COLOR_ICE
	for (var/i = 1 to count)
		var/image/S = image(CYBER_ICON, T, pick("mote", "dust"))
		S.plane = CYBER_PLANE_WEB
		S.layer = CYBER_LAYER_FX
		S.color = prob(30) ? "#ffffff" : col
		S.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		client.images += S
		var/ang = rand(0, 359)
		var/dist = rand(round(spread / 2), spread)
		animate(S, pixel_x = round(cos(ang) * dist), pixel_y = round(sin(ang) * dist), alpha = 0, transform = turn(matrix(), rand(-180, 180)), time = rand(4, 8), easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), S), 9)


// ---------------------------------------------------------------------------
// Крепости
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	var/name = "data fortress"
	var/dept
	var/radio_channel
	var/color = CYBER_COLOR_ICE_BLACK
	var/area_type
	var/area/area
	var/turf/core
	/// "\ref раннера" -> время, до которого тревога по нему не повторяется
	var/list/alarmed = list()
	var/next_radio = 0

/datum/cyber_fortress/engineering
	name = "ENGINEERING FORTRESS"
	dept = "ENG"
	radio_channel = "Engineering"
	color = "#ffb347"
	area_type = /area/crew_quarters/heads/office/ce

/datum/cyber_fortress/medical
	name = "MEDICAL FORTRESS"
	dept = "MED"
	radio_channel = "Medical"
	color = "#7dffb0"
	area_type = /area/crew_quarters/heads/office/cmo

/datum/cyber_fortress/security
	name = "SECURITY FORTRESS"
	dept = "SEC"
	radio_channel = "Security"
	color = "#ff3b30"
	area_type = /area/crew_quarters/heads/office/hos

/datum/cyber_fortress/command
	name = "COMMAND FORTRESS"
	dept = "CMD"
	radio_channel = "Command"
	color = "#5aa7ff"
	area_type = /area/crew_quarters/heads/office/captain

/datum/cyber_fortress/science
	name = "SCIENCE FORTRESS"
	dept = "SCI"
	radio_channel = "Science"
	color = "#c45cff"
	area_type = /area/crew_quarters/heads/office/rd

/// Возвести крепость: чёрный лёд по периметру кабинета и кольцом вокруг ядра.
/datum/cyber_fortress/proc/build(singleton/cyber_web/web)
	for (var/area/A in world)
		if (A.type == area_type)
			area = A
			break
	if (!area)
		return FALSE
	var/list/turfs = list()
	for (var/turf/T in area)
		turfs += T
	if (!length(turfs))
		return FALSE
	// ядро: у рабочего компьютера главы, иначе -- ближе к середине кабинета
	for (var/obj/machinery/computer/C in area)
		var/turf/T = get_turf(C)
		for (var/turf/N in orange(1, T))
			if (N.loc == area && !N.density && !(locate(/obj/machinery/door) in N))
				core = N
				break
		if (core)
			break
	if (!core)
		var/sx = 0
		var/sy = 0
		for (var/turf/T in turfs)
			sx += T.x
			sy += T.y
		var/turf/mid = locate(round(sx / length(turfs)), round(sy / length(turfs)), turfs[1].z)
		var/best = INFINITY
		for (var/turf/T in turfs)
			if (T.density)
				continue
			var/d = get_dist(T, mid)
			if (d < best)
				best = d
				core = T
	if (!core)
		return FALSE
	// периметр: тайлы кабинета, у которых сосед по стороне -- уже другой отсек
	for (var/turf/T in turfs)
		for (var/dir in GLOB.cardinal)
			var/turf/N = get_step(T, dir)
			if (N && N.loc != area)
				web.guards[T] = 3
				web.fortress_turfs[T] = src
				break
	// кольцо вокруг ядра
	for (var/turf/T in orange(1, core))
		if (T.loc == area && !T.density)
			web.guards[T] = 3
			web.fortress_turfs[T] = src
	web.fortress_turfs[core] = src
	return TRUE

/// Тревога: стражи против раннера и сигнал по радио отдела.
/datum/cyber_fortress/proc/alarm(mob/observer/cyberspace/runner)
	var/key = "\ref[runner]"
	if (alarmed[key] > world.time)
		return
	alarmed[key] = world.time + CYBER_SENTRY_LIFE
	runner.console_error("[name]: INTRUSION DETECTED. Sentries deployed.")
	runner.system_voice("brute", TRUE)
	sound_to(runner, sound('sound/machines/warning-buzzer.ogg', volume = 30))
	for (var/i = 1 to CYBER_FORTRESS_SENTRIES)
		runner.spawn_sentry(src)
	if (world.time >= next_radio && GLOB.global_announcer)
		next_radio = world.time + 2 MINUTES
		GLOB.global_announcer.autosay("Warning: unauthorized neural intrusion into the [lowertext(name)]. Ice integrity compromised.", "Data Fortress Warden", radio_channel)

/// Операции корневого доступа. Пока пусто: список действий в разработке.
/datum/cyber_fortress/proc/operations()
	return list()

/datum/cyber_fortress/proc/core_open()
	for (var/turf/T in orange(1, core))
		if (T.loc == area && !T.density && web_ice(T))
			return FALSE
	return TRUE

/datum/cyber_fortress/proc/web_ice(turf/T)
	var/singleton/cyber_web/W = GET_SINGLETON(/singleton/cyber_web)
	return W.ice_level(T)


/singleton/cyber_web
	var/list/fortresses
	/// turf -> /datum/cyber_fortress (периметр, кольцо, ядро)
	var/list/fortress_turfs = list()

/singleton/cyber_web/proc/build_fortresses()
	if (fortresses)
		return
	fortresses = list()
	for (var/path in subtypesof(/datum/cyber_fortress))
		var/datum/cyber_fortress/F = new path
		if (F.build(src))
			fortresses += F
		else
			qdel(F)

/singleton/cyber_web/proc/fortress_of(turf/T)
	return fortress_turfs[T]

/singleton/cyber_web/register_runner(mob/observer/cyberspace/C)
	build_fortresses()
	return ..()


// ---------------------------------------------------------------------------
// Ядро на экране раннера: пульсирующий знак цвета отдела и подпись
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_cores = list()
	var/list/sentries = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_cores)

/mob/observer/cyberspace/proc/sync_fortresses()
	if (!client || !web.fortresses)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || !visible[F.core])
			continue
		keep[F] = TRUE
		var/image/I = shown_cores[F]
		if (!I)
			I = image(CYBER_ICON, F.core, "sigil")
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_NODE
			I.color = F.color
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			I.appearance_flags = PIXEL_SCALE
			var/image/label = image(loc = F.core)
			label.plane = CYBER_PLANE_TEXT
			label.color = F.color
			label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
			cyber_draw_text(label, "[F.dept]-CORE", 30)
			I.overlays += label
			shown_cores[F] = I
			client.images += I
			animate(I, transform = matrix(1.5, 0, 0, 0, 1.5, 0), alpha = 255, time = 10, loop = -1, easing = SINE_EASING)
			animate(transform = matrix(1.15, 0, 0, 0, 1.15, 0), alpha = 170, time = 10, easing = SINE_EASING)
	prune(shown_cores, keep)


// ---------------------------------------------------------------------------
// Стражи крепости: охотятся на раннера, при касании жгут деку и исчезают
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry
	var/datum/cyber_fortress/fortress
	var/image/body
	var/turf/spot
	var/expire = 0

/datum/cyber_entity/sentry/Destroy()
	if (runner)
		runner.sentries -= src
		if (runner.client && body)
			runner.client.images -= body
	body = null
	spot = null
	fortress = null
	return ..()

/datum/cyber_entity/sentry/start()
	if (!runner || !runner.client || !fortress?.core)
		return FALSE
	spot = fortress.core
	expire = world.time + CYBER_SENTRY_LIFE
	body = image(CYBER_ICON, spot, "avatar")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_ACTOR
	body.color = fortress.color
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/image/halo = image(CYBER_ICON, "sigil")
	halo.color = CYBER_COLOR_BREACHED
	halo.alpha = 150
	body.underlays += halo
	body.alpha = 0
	runner.client.images += body
	animate(body, alpha = 255, time = 4)
	animate(alpha = 140, time = 3, loop = -1)
	animate(alpha = 255, time = 3)
	return TRUE

/datum/cyber_entity/sentry/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || runner.z != spot.z || world.time > expire)
		fade()
		return
	var/turf/R = get_turf(runner)
	if (get_dist(spot, R) <= 1)
		strike()
		return
	// жадный шаг к раннеру по проходимому Вебу (чёрный лёд стражу не помеха)
	var/d = get_dir(spot, R)
	for (var/try_dir in list(d, turn(d, 45), turn(d, -45), turn(d, 90), turn(d, -90)))
		var/turf/N = get_step(spot, try_dir)
		if (N && (runner.web.can_enter(N) || runner.web.fortress_of(N)))
			glide(N)
			return

/datum/cyber_entity/sentry/proc/glide(turf/N)
	var/dx = (spot.x - N.x) * world.icon_size
	var/dy = (spot.y - N.y) * world.icon_size
	spot = N
	body.loc = N
	body.dir = get_dir(N, runner)
	body.pixel_x = dx
	body.pixel_y = dy
	animate(body, pixel_x = 0, pixel_y = 0, time = CYBER_TICK, flags = ANIMATION_PARALLEL)

/datum/cyber_entity/sentry/proc/strike()
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = matrix(2, 0, 0, 0, 2, 0), color = "#ffffff", alpha = 0, time = 3)
	C.cyber_shake(5, 8)
	C.command_flash()
	C.purge_flash()
	sound_to(C, sound('sound/effects/bsd_zap_1.ogg', volume = 45))
	if (C.deck)
		C.deck.heat = min(C.deck.max_heat, C.deck.heat + CYBER_SENTRY_HEAT)
		C.deck.take_internal_damage(CYBER_SENTRY_DAMAGE)
	C.console_error("SENTRY TRACE HOOK: deck burned ([C.deck ? C.deck.integrity_percent() : 0]%).")
	QDEL_IN(src, 4)

/datum/cyber_entity/sentry/proc/fade()
	finished = TRUE
	if (body)
		animate(body, alpha = 0, time = 5)
	QDEL_IN(src, 6)

/mob/observer/cyberspace/proc/spawn_sentry(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/S = new (src)
	S.fortress = F
	if (!S.start())
		qdel(S)
		return
	sentries += S

/mob/observer/cyberspace/proc/sentry_tick()
	for (var/datum/cyber_entity/sentry/S in sentries.Copy())
		S.tick()

/mob/observer/cyberspace/proc/drop_sentries()
	for (var/datum/cyber_entity/sentry/S in sentries.Copy())
		qdel(S)
	sentries.Cut()


// ---------------------------------------------------------------------------
// Консоль: ACCESS у ядра
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/console_access()
	var/datum/cyber_fortress/F
	for (var/datum/cyber_fortress/C in web.fortresses)
		if (C.core && C.core.z == z && get_dist(src, C.core) <= 1)
			F = C
			break
	if (!F)
		console_error("No fortress core within reach. Stand next to a CORE.")
		return
	if (!F.core_open())
		console_error("[F.name]: the core is still sealed in black ICE. BREAK it first.")
		return
	F.alarm(src)
	console_print("ROOT ACCESS :: [F.name]", F.color)
	var/list/ops = F.operations()
	if (!length(ops))
		console_print("No root payloads are compiled for this fortress yet.", "#9ff3ff")
		return
	for (var/op in ops)
		console_print("  [op]", "#9ff3ff")
