// ---------------------------------------------------------------------------
// СУЩНОСТИ ВЕБА. /datum/cyber_entity -- база для обитателей Сети (демоны, ICE-
// конструкты...). Сущность живёт рядом с раннером и обновляется его тиком.
// Сброс (purge.dm) в будущем сможет их уничтожать.
//
// Первая сущность -- ПРИЗРАК. Выглядит как аватар раннера, видна только ему
// (галлюцинация Сети). Редко появляется на краю обзора, смотрит; иногда бросается
// на раннера со вспышкой и помехами, потом отступает и тает. Ощущение, что ты
// здесь не один -- даже когда один.
// ---------------------------------------------------------------------------
/datum/cyber_entity
	var/mob/observer/cyberspace/runner
	var/finished = FALSE

/datum/cyber_entity/New(mob/observer/cyberspace/who)
	..()
	runner = who

/datum/cyber_entity/Destroy()
	runner = null
	return ..()

/// FALSE -- появиться не удалось
/datum/cyber_entity/proc/start()
	return TRUE

/// Вызывается тиком раннера (раз в CYBER_TICK)
/datum/cyber_entity/proc/tick()
	return


// ---------------------------------------------------------------------------
// ПРИЗРАК
// ---------------------------------------------------------------------------
/datum/cyber_entity/phantom
	var/image/body
	var/turf/spot
	/// "watcher" -- смотрит и уходит; "lunge" -- бросается и уходит
	var/mode = "watcher"
	/// "appear" / "stare" / "lunge" / "retreat"
	var/stage = "appear"
	var/stage_until = 0
	var/static/list/whispers = list(
		"you are not alone here",
		"i see you",
		"turn around",
		"same serial. same me",
		"i bought this copy from you",
		"this was my deck once",
		"stay",
		"we are still connected",
		"who let you in")

/datum/cyber_entity/phantom/Destroy()
	if (runner && runner.client && body)
		runner.client.images -= body
	body = null
	spot = null
	return ..()

/datum/cyber_entity/phantom/start()
	if (!runner || !runner.client)
		return FALSE
	// место: проходимый видимый тайл подальше от раннера (у края обзора)
	var/list/candidates = list()
	var/far = max(runner.view_hx, runner.view_hy) - 2
	for (var/turf/T in runner.visible)
		var/d = get_dist(runner, T)
		if (d >= 5 && d <= far && runner.web.can_enter(T) && !runner.web.ice_level(T))
			candidates += T
	if (!length(candidates))
		return FALSE
	spot = pick(candidates)
	mode = prob(55) ? "lunge" : "watcher"
	body = image(CYBER_ICON, spot, "avatar")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_AVATAR - 0.05
	body.color = CYBER_COLOR_AVATAR
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.dir = get_dir(spot, runner)
	body.alpha = 0
	body.overlays += cyber_serial_label(spot, runner.serial())
	body.filters += filter(type = "wave", x = 0, y = 9, size = 2, offset = 0, flags = WAVE_SIDEWAYS)
	animate(body.filters[length(body.filters)], offset = 1, time = 7, loop = -1)
	runner.client.images += body
	// проявляется неровно, как плохой сигнал
	animate(body, alpha = 70, time = 3)
	animate(alpha = 15, time = 1)
	animate(alpha = 110, time = 4)
	animate(alpha = 50, time = 1)
	animate(alpha = 95, time = 3)
	sound_to(runner, sound('sound/hallucinations/veryfar_noise.ogg', volume = 25))
	set_stage("stare", mode == "lunge" ? rand(15, 30) : rand(40, 80))
	return TRUE

/datum/cyber_entity/phantom/proc/set_stage(new_stage, duration)
	stage = new_stage
	stage_until = world.time + duration

/datum/cyber_entity/phantom/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || !spot || spot.z != runner.z)
		finish()
		return
	switch (stage)
		if ("stare")
			body.dir = get_dir(spot, runner)   // всегда смотрит на раннера
			if (prob(15))                       // подёргивается
				animate(body, alpha = 25, time = 1)
				animate(alpha = 95, time = 2)
			// подошёл слишком близко к наблюдателю -- тот уходит
			if (world.time >= stage_until || (mode == "watcher" && get_dist(runner, spot) <= 3))
				if (mode == "lunge")
					lunge()
				else
					retreat()
		if ("lunge")
			if (world.time >= stage_until)
				retreat()
		if ("retreat")
			if (world.time >= stage_until)
				finish()


/// Бросок к раннеру: вплотную, вспышка, тряска, помехи, шёпот.
/datum/cyber_entity/phantom/proc/lunge()
	var/turf/target = get_step(get_turf(runner), get_dir(runner, spot))
	if (!target)
		target = get_turf(runner)
	var/dx = (target.x - spot.x) * world.icon_size
	var/dy = (target.y - spot.y) * world.icon_size
	body.dir = get_dir(spot, runner)
	animate(body, pixel_x = dx, pixel_y = dy, alpha = 200, time = 3, easing = QUAD_EASING | EASE_IN)
	animate(transform = matrix(1.6, 0, 0, 0, 1.6, 0), color = "#ffffff", alpha = 255, time = 1)
	animate(color = CYBER_COLOR_BREACHED, time = 1)
	animate(transform = matrix(1.2, 0, 0, 0, 1.2, 0), color = CYBER_COLOR_AVATAR, time = 2)
	addtimer(new Callback(src, PROC_REF(scare)), 3)
	set_stage("lunge", 10)

/datum/cyber_entity/phantom/proc/scare()
	if (finished || !runner || !runner.client)
		return
	runner.cyber_shake(5, 8)
	runner.command_flash()
	runner.purge_flash()
	sound_to(runner, sound(pick('sound/hallucinations/behind_you1.ogg', 'sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/im_here1.ogg', 'sound/effects/ghost2.ogg'), volume = 45))
	to_chat(runner, "<span style='font-family: monospace; color: [CYBER_COLOR_BREACHED];'><b>[cyber_glitch_text("??? &gt;", 40)]</b> <i>[cyber_glitch_text(pick(whispers), 25)]</i></span>")


/// Отступает прочь от раннера и тает.
/datum/cyber_entity/phantom/proc/retreat()
	var/away = get_dir(runner, spot)
	if (!away)
		away = pick(GLOB.cardinal)
	var/turf/from = locate(spot.x + round(body.pixel_x / world.icon_size), spot.y + round(body.pixel_y / world.icon_size), spot.z)
	var/turf/dest = from
	for (var/i = 1 to rand(5, 8))
		var/turf/next = get_step(dest, away)
		if (!next)
			break
		dest = next
	body.dir = away
	animate(body, pixel_x = (dest.x - spot.x) * world.icon_size, pixel_y = (dest.y - spot.y) * world.icon_size, alpha = 0, transform = matrix(), time = 25, easing = SINE_EASING)
	set_stage("retreat", 26)

/datum/cyber_entity/phantom/proc/finish()
	finished = TRUE
	if (runner && runner.phantom == src)
		runner.phantom = null
	qdel(src)


// ---------------------------------------------------------------------------
// Аватар: появление призрака
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_entity/phantom/phantom
	var/next_phantom = 0

/mob/observer/cyberspace/proc/phantom_tick()
	if (phantom)
		phantom.tick()
		return
	if (world.time < next_phantom || leaving || web_suspended || !client)
		return
	if (world.time < session_end - CYBER_SESSION_LIMIT + CYBER_PHANTOM_GRACE)
		return
	if (!prob(CYBER_PHANTOM_CHANCE))
		return
	next_phantom = world.time + CYBER_PHANTOM_COOLDOWN
	phantom = new (src)
	if (!phantom.start())
		QDEL_NULL(phantom)

/mob/observer/cyberspace/proc/drop_phantom()
	if (phantom)
		var/datum/cyber_entity/phantom/P = phantom
		phantom = null
		qdel(P)


// ---------------------------------------------------------------------------
// ИНФОПОМЕХИ: облака битых пакетов, медленно блуждающие по Вебу. Влетишь в
// облако -- экран рвут помехи. Видны только своему раннеру, живут рядом с ним.
// ---------------------------------------------------------------------------
/datum/cyber_entity/noise
	var/image/body
	var/turf/spot
	var/next_step = 0

/datum/cyber_entity/noise/Destroy()
	if (runner)
		runner.noises -= src
		if (runner.client && body)
			runner.client.images -= body
	body = null
	spot = null
	return ..()

/datum/cyber_entity/noise/start()
	if (!runner || !runner.client)
		return FALSE
	var/list/candidates = list()
	for (var/turf/T in runner.visible)
		var/d = get_dist(runner, T)
		if (d >= 4 && d <= CYBER_NOISE_RANGE && runner.web.can_enter(T))
			candidates += T
	if (!length(candidates))
		return FALSE
	spot = pick(candidates)
	body = image(CYBER_ICON, spot, "glitch")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_FX - 0.5
	body.blend_mode = BLEND_ADD
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.color = pick("#6fd0dc", "#d0358a", "#9484c8")
	var/image/core = image(CYBER_ICON, "glitch")
	core.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
	core.color = "#ffffff"
	core.alpha = 120
	body.overlays += core
	body.alpha = 0
	runner.client.images += body
	// мерцание и "дыхание" облака; цвет гуляет по палитре Веба
	animate(body, alpha = 200, transform = matrix(1.2, 0, 0, 0, 0.9, 0), time = 4, loop = -1)
	animate(alpha = 90, transform = matrix(0.9, 0, 0, 0, 1.25, 0), time = 3)
	animate(alpha = 170, transform = matrix(1.3, 0, 0, 0, 1.1, 0), time = 2)
	animate(body, color = "#d0358a", time = 15, loop = -1, flags = ANIMATION_PARALLEL)
	animate(color = "#6fd0dc", time = 15)
	animate(color = "#9484c8", time = 15)
	next_step = world.time + CYBER_NOISE_STEP
	return TRUE

/datum/cyber_entity/noise/tick()
	if (finished)
		return
	if (!runner || !runner.client || !spot || spot.z != runner.z || get_dist(spot, runner) > CYBER_NOISE_RANGE + 4)
		vanish()
		return
	if (world.time >= next_step)
		next_step = world.time + CYBER_NOISE_STEP + rand(0, 10)
		var/list/dirs = shuffle(GLOB.cardinal.Copy())
		for (var/d in dirs)
			var/turf/N = get_step(spot, d)
			if (N && runner.web.can_enter(N))
				var/dx = (spot.x - N.x) * world.icon_size
				var/dy = (spot.y - N.y) * world.icon_size
				spot = N
				body.loc = N
				body.pixel_x = dx
				body.pixel_y = dy
				animate(body, pixel_x = 0, pixel_y = 0, time = CYBER_NOISE_STEP, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
				break
	if (get_turf(runner) == spot)
		runner.noise_hit(src)

/datum/cyber_entity/noise/proc/vanish()
	finished = TRUE
	if (body)
		animate(body, alpha = 0, time = 5, flags = ANIMATION_PARALLEL)
	QDEL_IN(src, 6)

/mob/observer/cyberspace
	var/list/noises = list()
	var/next_noise_hit = 0

/mob/observer/cyberspace/proc/noise_tick()
	for (var/datum/cyber_entity/noise/N in noises.Copy())
		N.tick()
	if (length(noises) < CYBER_NOISE_MAX && prob(25))
		var/datum/cyber_entity/noise/N = new (src)
		if (N.start())
			noises += N
		else
			qdel(N)

/// Влетел в облако помех: экран рвёт, звук трещит, облако рассыпается.
/mob/observer/cyberspace/proc/noise_hit(datum/cyber_entity/noise/N)
	if (world.time < next_noise_hit)
		return
	next_noise_hit = world.time + CYBER_NOISE_HIT_COOLDOWN
	command_flash()
	purge_flash()
	cyber_shake(2, 4)
	sound_to(src, sound(pick('sound/effects/sparks1.ogg', 'sound/effects/sparks2.ogg', 'sound/effects/sparks3.ogg'), volume = 30))
	sound_to(src, sound('sound/effects/radio_chatter.ogg', volume = 20))
	if (N)
		N.vanish()

/mob/observer/cyberspace/proc/noise_check()
	var/turf/T = get_turf(src)
	for (var/datum/cyber_entity/noise/N in noises)
		if (!N.finished && N.spot == T)
			noise_hit(N)
			return

/mob/observer/cyberspace/proc/drop_noises()
	for (var/datum/cyber_entity/noise/N in noises.Copy())
		qdel(N)
	noises.Cut()
