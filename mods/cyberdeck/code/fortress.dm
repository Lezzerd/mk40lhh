// ---------------------------------------------------------------------------
// КРЕПОСТИ ДАННЫХ, СОЛНЦЕПЁК И ГУСАР.
//
// У блоков льда есть прочность: обычный -- CYBER_ICE_HP_1 ударов, укреплённый -- _2,
// чёрный лёд крепости -- _3. Трещины затягиваются, если долго не бить; разбитый лёд
// нарастает снова. Лёд ломает СОЛНЦЕПЁК (команда FIRE): цифровая ракета пробивает
// блоки на своём пути, пока хватает заряда, и взрывается, задевая лёд вокруг.
//
// Крепость данных -- кабинет главы отдела (ст. инженер, гл. врач, глава охраны,
// капитан, научрук). Её периметр (стены, двери, окна) покрыт чёрным льдом.
// Удар по чёрному льду поднимает тревогу: из ядра выходят стражи (охотятся на
// раннера, жгут деку), по радио отдела проходит сигнал, а информационный техник
// получает громкое предупреждение (он -- защитник крепостей).
// ГУСАР (команда HUSSAR) -- защитник раннера: рубит стражей и отвлекает их на себя.
// ACCESS изнутри крепости рядом с ядром открывает корневой доступ. Операции
// (влияние на реальный мир) подключаются через /datum/cyber_fortress/proc/operations().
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
		if (4)
			return CYBER_ICE_HP_4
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


/// Сколько ударов осталось блоку до разрушения.
/singleton/cyber_web/proc/ice_left(turf/T)
	var/level = ice_level(T)
	if (!level)
		return 0
	var/list/D = ice_damage[T]
	var/done = (D && world.time - D[2] <= CYBER_ICE_FORGET) ? D[1] : 0
	return max(0, ice_hp(level) - done)


// ---------------------------------------------------------------------------
// СОЛНЦЕПЁК: цифровая ракета. Летит по прямой, пробивает блоки льда, пока хватает
// заряда (CYBER_SOLNTSEPEK_POWER ударов), затем взрывается и бьёт лёд вокруг.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/fire_solntsepek(direction)
	var/turf/start = get_turf(src)
	if (!start || !client)
		return
	set_dir(direction)
	var/image/R = image(CYBER_ICON, start, "beacon")
	R.plane = CYBER_PLANE_WEB
	R.layer = CYBER_LAYER_FX
	R.color = "#d0993a"
	R.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	R.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
	var/image/core = image(CYBER_ICON, "mote")
	core.color = "#ffffff"
	R.overlays += core
	client.images += R
	animate(R, color = "#ff5a1f", time = 1, loop = -1)
	animate(color = "#d0993a", time = 1)
	sound_to(src, sound('sound/effects/rocket.ogg', volume = 45))
	cyber_shake(1, 2)
	rocket_step(R, start, direction, CYBER_SOLNTSEPEK_POWER, CYBER_SOLNTSEPEK_RANGE)

/mob/observer/cyberspace/proc/rocket_step(image/R, turf/at, direction, power, steps_left)
	if (QDELETED(src) || !client || leaving)
		return
	var/turf/N = get_step(at, direction)
	if (!N || steps_left <= 0 || N.z != at.z || istype(N, /turf/space) || istype(N, /turf/simulated/open))
		rocket_explode(R, at)
		return
	// шаг ракеты и огненный след
	R.loc = N
	R.pixel_x = (at.x - N.x) * world.icon_size
	R.pixel_y = (at.y - N.y) * world.icon_size
	animate(R, pixel_x = 0, pixel_y = 0, time = 1, flags = ANIMATION_PARALLEL)
	rocket_trail(at)
	if (web.ice_level(N))
		var/datum/cyber_fortress/F = web.fortress_of(N)
		if (F)
			F.alarm(src)
		var/hit = min(power, web.ice_left(N))
		power -= hit
		if (web.ice_hit(N, hit))
			ice_shatter_fx(N)
			sound_to(src, sound(pick('sound/effects/Glassbr1.ogg', 'sound/effects/Glassbr2.ogg', 'sound/effects/Glassbr3.ogg'), volume = 40))
			if (power <= 0)
				rocket_explode(R, N)
				return
		else
			rocket_explode(R, N)
			return
	addtimer(new Callback(src, PROC_REF(rocket_step), R, N, direction, power, steps_left - 1), 1)

/mob/observer/cyberspace/proc/rocket_trail(turf/T)
	var/image/P = image(CYBER_ICON, T, "mote")
	P.plane = CYBER_PLANE_WEB
	P.layer = CYBER_LAYER_FX - 0.1
	P.color = pick("#ff5a1f", "#d0993a", "#ffffff")
	P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	P.pixel_x = rand(-4, 4)
	P.pixel_y = rand(-4, 4)
	client.images += P
	animate(P, transform = matrix(2, 0, 0, 0, 2, 0), alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), P), 7)

/// Аркадный взрыв: вспышка, два кольца, искры, тряска; лёд вокруг получает удар.
/mob/observer/cyberspace/proc/rocket_explode(image/R, turf/T)
	if (client)
		client.images -= R
	if (!client || !T)
		return
	for (var/turf/N in range(1, T))
		if (!web.ice_level(N))
			continue
		var/datum/cyber_fortress/F = web.fortress_of(N)
		if (F)
			F.alarm(src)
		if (web.ice_hit(N, CYBER_SOLNTSEPEK_SPLASH))
			ice_shatter_fx(N)
		else
			var/image/I = shown_ice[N]
			if (I)
				animate(I, color = "#ffffff", time = 1)
	// кольца
	for (var/ring = 1 to 2)
		var/image/B = image(CYBER_RING_ICON, T, "ping")
		B.plane = CYBER_PLANE_WEB
		B.layer = CYBER_LAYER_FX
		B.color = ring == 1 ? "#d0993a" : "#ffffff"
		B.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		B.transform = CYBER_RING_SCALE(0.2)
		client.images += B
		var/size = ring == 1 ? 3.5 : 2
		animate(B, transform = CYBER_RING_SCALE(size), alpha = 0, time = ring == 1 ? 6 : 3, easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), B), 7)
	// вспышка-ядро
	var/image/C = image(CYBER_ICON, T, "sigil")
	C.plane = CYBER_PLANE_WEB
	C.layer = CYBER_LAYER_FX
	C.color = "#ffffff"
	C.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += C
	animate(C, transform = turn(matrix(2.5, 0, 0, 0, 2.5, 0), 90), color = "#ff5a1f", alpha = 0, time = 5)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), C), 6)
	// искры
	for (var/i = 1 to 16)
		var/image/S = image(CYBER_ICON, T, pick("mote", "dust"))
		S.plane = CYBER_PLANE_WEB
		S.layer = CYBER_LAYER_FX
		S.color = pick("#d0993a", "#ff5a1f", "#ffffff")
		S.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		client.images += S
		var/ang = i * 22.5 + rand(-8, 8)
		var/dist = rand(24, 48)
		animate(S, pixel_x = round(cos(ang) * dist), pixel_y = round(sin(ang) * dist), alpha = 0, time = rand(5, 8), easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), S), 9)
	command_flash()
	cyber_shake(4, 6)
	sound_to(src, sound(pick('sound/effects/Explosion1.ogg', 'sound/effects/Explosion2.ogg'), volume = 45))
	sound_to(src, sound('sound/effects/explosionfar.ogg', volume = 30))
	refresh_view(TRUE)

/// Разбитый блок гаснет на месте: без разлёта и осколков.
/mob/observer/cyberspace/proc/ice_shatter_fx(turf/T)
	var/image/I = shown_ice[T]
	if (I)
		shown_ice -= T
		animate(I, color = "#ffffff", time = 1)
		animate(alpha = 0, time = 3)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 5)

/mob/observer/cyberspace/proc/drop_fx_image(image/I)
	if (client)
		client.images -= I


/// Осколки льда разлетаются от блока.
/mob/observer/cyberspace/proc/ice_shards(turf/T, count, spread, col)
	if (!client)
		return
	if (!col)
		col = (web.ice_level(T) > 2) ? CYBER_COLOR_ICE_BLACK : CYBER_COLOR_ICE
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
	/// Путь кабинета СТРОКОЙ: на картах, где его нет, мод обязан собираться, крепости просто не будет
	var/area_type
	var/area/area
	var/turf/core
	/// "\ref раннера" -> время, до которого тревога по нему не повторяется
	var/list/alarmed = list()
	var/next_radio = 0
	var/next_tech_warning = 0

/datum/cyber_fortress/engineering
	name = "ENGINEERING FORTRESS"
	dept = "ENG"
	radio_channel = "Engineering"
	color = "#a89574"
	area_type = "/area/crew_quarters/heads/office/ce"

/datum/cyber_fortress/medical
	name = "MEDICAL FORTRESS"
	dept = "MED"
	radio_channel = "Medical"
	color = "#93b09a"
	area_type = "/area/crew_quarters/heads/office/cmo"

/datum/cyber_fortress/security
	name = "SECURITY FORTRESS"
	dept = "SEC"
	radio_channel = "Security"
	color = "#ff3b30"
	area_type = "/area/crew_quarters/heads/office/hos"

/datum/cyber_fortress/command
	name = "COMMAND FORTRESS"
	dept = "CMD"
	radio_channel = "Command"
	color = "#5aa7ff"
	area_type = "/area/crew_quarters/heads/office/captain"

/datum/cyber_fortress/science
	name = "SCIENCE FORTRESS"
	dept = "SCI"
	radio_channel = "Science"
	color = "#9a7fae"
	area_type = "/area/crew_quarters/heads/office/rd"

/// Возвести крепость: чёрный лёд по периметру кабинета (стены, двери, окна).
/datum/cyber_fortress/proc/build(singleton/cyber_web/web)
	var/area_path = area_type ? text2path(area_type) : null
	if (!area_path)
		return FALSE
	for (var/area/A in world)
		if (A.type == area_path)
			area = A
			break
	if (!area)
		return FALSE
	var/list/turf/turfs = list()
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
	web.fortress_turfs[core] = src
	return TRUE

/// Тревога: стражи против раннера, сигнал по радио отдела и громкое предупреждение инфотехнику.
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
	warn_technicians("[name] IS UNDER ATTACK", "Black ICE of the [lowertext(name)] ([area.name]) is being broken. Intrusion traced to the APC in [runner.entry_apc ? cyber_area_name(runner.entry_apc) : "an unknown compartment"].")
	if (world.time >= next_radio && GLOB.global_announcer)
		next_radio = world.time + 2 MINUTES
		GLOB.global_announcer.autosay("Warning: unauthorized neural intrusion into the [lowertext(name)]. Ice integrity compromised.", "Data Fortress Warden", radio_channel)

/// Громкое предупреждение всем информационным техникам (защитникам крепостей).
/datum/cyber_fortress/proc/warn_technicians(headline, details, force = FALSE)
	if (!force && world.time < next_tech_warning)
		return
	next_tech_warning = world.time + CYBER_TECH_WARN_COOLDOWN
	for (var/mob/M in GLOB.player_list)
		if (!M.mind || M.mind.assigned_role != CYBER_DEFENDER_JOB)
			continue
		to_chat(M, "<span style='font-size: 175%; color: [CYBER_COLOR_ICE_BLACK];'><b>!! DATA FORTRESS ALERT: [headline] !!</b></span>")
		to_chat(M, "<span style='font-size: 115%; color: [color];'><b>[details]</b></span>")
		sound_to(M, sound('sound/effects/siren.ogg', volume = 50))
		sound_to(M, sound('sound/misc/notice1.ogg', volume = 60))

/// Операции корневого доступа. Пока пусто: список действий в разработке.
/datum/cyber_fortress/proc/operations()
	return list()

/// Раннер внутри крепости (за периметром чёрного льда).
/datum/cyber_fortress/proc/contains(atom/A)
	var/turf/T = get_turf(A)
	return T && T.loc == area


/singleton/cyber_web
	var/list/fortresses
	/// turf -> /datum/cyber_fortress (периметр и ядро)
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
	body = image(CYBER_ICON, spot, "sentry")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_ACTOR
	body.color = fortress.color
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.alpha = 0
	runner.client.images += body
	// выше раннера и дёргается: не ходит, а перескакивает
	body.transform = matrix(1.3, 0, 0, 0, 1.3, 4)
	animate(body, alpha = 255, time = 4)
	animate(body, transform = matrix(1.4, 0.06, 1, 0, 1.25, 4), time = 1, loop = -1, flags = ANIMATION_PARALLEL)
	animate(transform = matrix(1.25, -0.08, -1, 0, 1.45, 5), time = 1)
	animate(transform = matrix(1.3, 0, 0, 0, 1.3, 4), time = 2)
	return TRUE

/datum/cyber_entity/sentry/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || runner.z != spot.z || world.time > expire)
		fade()
		return
	var/turf/R = get_turf(runner)
	// гусар отвлекает: если он не сильно дальше раннера, страж бросается на него
	var/datum/cyber_entity/hussar/H = runner.hussar
	if (H && !grudge && !H.finished && H.spot && H.spot.z == spot.z && get_dist(spot, H.spot) <= get_dist(spot, R) + 3)
		if (get_dist(spot, H.spot) <= 1)
			H.die(src)
			return
		R = H.spot
	else if (get_dist(spot, R) <= 1)
		strike()
		return
	// жадный шаг к цели по проходимому Вебу (чёрный лёд стражу не помеха)
	walk_to_turf(R)

/datum/cyber_entity/sentry/proc/walk_to_turf(turf/R)
	var/d = get_dir(spot, R)
	if (!d)
		return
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
	QDEL_IN(src, 4)
	C.console_error("SENTRY TRACE HOOK: it is inside your deck.")
	C.defense_burn(CYBER_SENTRY_HEAT, CYBER_SENTRY_DAMAGE, "SENTRY", 10)

/// Срублен гусаром.
/datum/cyber_entity/sentry/proc/cut_down()
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = turn(matrix(1.6, 0, 0, 0, 0.2, 0), 45), color = "#ffffff", alpha = 0, time = 4)
	if (C && C.client)
		C.ice_shards(spot, 10, 20)
	QDEL_IN(src, 5)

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
	if (hussar)
		QDEL_NULL(hussar)
	for (var/datum/cyber_entity/sentry/S in sentries.Copy())
		qdel(S)
	sentries.Cut()


// ---------------------------------------------------------------------------
// Консоль: ACCESS у ядра
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/console_access()
	var/datum/cyber_fortress/F
	for (var/datum/cyber_fortress/C in web.fortresses)
		if (C.core && C.core.z == z && get_dist(src, C.core) <= CYBER_ACCESS_RANGE)
			F = C
			break
	if (!F)
		console_error("No fortress core within reach.")
		return
	if (!F.contains(src))
		console_error("[F.name]: you are outside the black ICE perimeter.")
		return
	F.alarm(src)
	F.warn_technicians("ROOT ACCESS TO THE [F.name]", "A runner has reached the core of the [lowertext(F.name)] ([F.area.name]). Intrusion traced to the APC in [entry_apc ? cyber_area_name(entry_apc) : "an unknown compartment"].", TRUE)
	console_print("ROOT ACCESS :: [F.name]", F.color)
	var/list/ops = F.operations()
	if (!length(ops))
		console_print("No root payloads are compiled for this fortress yet.", "#b9c7c2")
		return
	for (var/op in ops)
		console_print("  [op]", "#b9c7c2")


// ---------------------------------------------------------------------------
// ГУСАР: защитник раннера. Держится рядом, а завидев стражей крепости -- скачет на
// них и рубит по одному. Стражи отвлекаются на него. Один удар стража -- и гусар пал.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_entity/hussar/hussar

/datum/cyber_entity/hussar
	var/image/body
	var/turf/spot
	var/expire = 0

/datum/cyber_entity/hussar/Destroy()
	if (runner)
		if (runner.hussar == src)
			runner.hussar = null
		if (runner.client && body)
			runner.client.images -= body
	body = null
	spot = null
	return ..()

/datum/cyber_entity/hussar/start()
	if (!runner || !runner.client)
		return FALSE
	spot = get_turf(runner)
	expire = world.time + CYBER_HUSSAR_LIFE
	body = image(CYBER_ICON, spot, "avatar")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_ACTOR + 0.1
	body.color = "#c9a24a"
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	// "крылья": два золотых знака за спиной
	for (var/side in list(-7, 7))
		var/image/W = image(CYBER_ICON, "mine")
		W.color = "#ffe9a0"
		W.alpha = 170
		W.pixel_x = side
		W.pixel_y = 4
		W.transform = matrix(0.6, 0, 0, 0, 1.1, 0)
		body.underlays += W
	body.transform = matrix(0.2, 0, 0, 0, 2, 0)
	body.alpha = 0
	runner.client.images += body
	animate(body, transform = matrix(), alpha = 255, time = 4, easing = BACK_EASING | EASE_OUT)
	sound_to(runner, sound('sound/effects/phasein.ogg', volume = 35))
	sound_to(runner, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
	return TRUE

/datum/cyber_entity/hussar/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || world.time > expire)
		dismiss()
		return
	var/turf/R = get_turf(runner)
	if (!spot || spot.z != R.z)
		spot = R
		body.loc = R
	// ближайший страж в поле зрения
	var/datum/cyber_entity/sentry/target
	var/best = CYBER_HUSSAR_SIGHT + 1
	for (var/datum/cyber_entity/sentry/S in runner.sentries)
		if (S.finished || S.turned_until || !S.spot || S.spot.z != spot.z)
			continue
		var/d = get_dist(spot, S.spot)
		if (d < best)
			best = d
			target = S
	if (target)
		if (best <= 1)
			charge(target)
			return
		// скачет: два шага за тик
		step_toward(target.spot)
		if (get_dist(spot, target.spot) <= 1)
			charge(target)
		else
			step_toward(target.spot)
		return
	if (get_dist(spot, R) > CYBER_HUSSAR_LEASH)
		step_toward(R)

/datum/cyber_entity/hussar/proc/step_toward(turf/goal)
	var/d = get_dir(spot, goal)
	if (!d)
		return
	for (var/try_dir in list(d, turn(d, 45), turn(d, -45), turn(d, 90), turn(d, -90)))
		var/turf/N = get_step(spot, try_dir)
		if (N && (runner.web.can_enter(N) || runner.web.fortress_of(N)))
			var/dx = (spot.x - N.x) * world.icon_size
			var/dy = (spot.y - N.y) * world.icon_size
			spot = N
			body.loc = N
			body.dir = try_dir
			body.pixel_x = dx
			body.pixel_y = dy
			animate(body, pixel_x = 0, pixel_y = 0, time = 2, flags = ANIMATION_PARALLEL)
			return

/// Удар саблей: выпад к стражу и обратно, страж рассыпается.
/datum/cyber_entity/hussar/proc/charge(datum/cyber_entity/sentry/S)
	var/dx = (S.spot.x - spot.x) * world.icon_size
	var/dy = (S.spot.y - spot.y) * world.icon_size
	body.dir = get_dir(spot, S.spot)
	animate(body, pixel_x = dx * 0.7, pixel_y = dy * 0.7, color = "#ffffff", time = 1, flags = ANIMATION_PARALLEL)
	animate(pixel_x = 0, pixel_y = 0, color = "#c9a24a", time = 2)
	S.cut_down()
	sound_to(runner, sound('sound/effects/bsd_zap_2.ogg', volume = 35))
	runner.console_print("HUSSAR: sentry cut down.", "#c9a24a")

/// Один удар стража -- гусар пал.
/datum/cyber_entity/hussar/proc/die(datum/cyber_entity/sentry/killer)
	finished = TRUE
	animate(body, transform = matrix(1.5, 0, 0, 0, 0.1, 0), color = CYBER_COLOR_BREACHED, alpha = 0, time = 4)
	runner.ice_shards(spot, 12, 24)
	runner.cyber_shake(2, 3)
	sound_to(runner, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
	runner.console_error("HUSSAR has fallen.")
	QDEL_IN(src, 5)

/datum/cyber_entity/hussar/proc/dismiss()
	finished = TRUE
	if (body)
		animate(body, alpha = 0, transform = matrix(0.2, 0, 0, 0, 2, 0), time = 4)
	QDEL_IN(src, 5)

/mob/observer/cyberspace/proc/summon_hussar()
	if (hussar)
		qdel(hussar)
	hussar = new (src)
	if (!hussar.start())
		QDEL_NULL(hussar)
		return
	console_print("HUSSAR deployed. It rides against fortress sentries for [round(CYBER_HUSSAR_LIFE / 10)]s.", "#c9a24a")

/mob/observer/cyberspace/proc/hussar_tick()
	if (hussar)
		hussar.tick()
