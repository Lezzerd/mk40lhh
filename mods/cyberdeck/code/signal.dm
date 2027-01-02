// ---------------------------------------------------------------------------
// СИГНАЛ. Сеть держится на связи, и связь бывает плохой.
//  МЕСТО. Отсеки, экранированные от радиации, и пустота (космос, проёмы) глушат сигнал; вдали от
//    корабля он тает с расстоянием до портативной нет-станции. Картинка сереет и сыплется, шаги
//    вязнут и порой теряются, подписи врут.
//  ИОННАЯ АНОМАЛИЯ (штатный ивент communications_blackout, он же RUN SILENCE). Пока она идёт,
//    сущности лезут в Сеть одна за другой, а сама Сеть рвётся: строки уезжают, куски пола
//    проваливаются, гаснет свет. Экипажу Веб ничего не сообщает.
// Всё, что здесь рисуется, -- рывки уже нарисованных картинок: конечные значения анимаций равны
// исходным, поэтому обычная отрисовка ничего не замечает.
// ---------------------------------------------------------------------------
#define CYBER_ION_TIME       (3 MINUTES)     // при severity 1; дальше +1 минута за ступень
#define CYBER_ION_RAMP       (15 SECONDS)    // разгон и затухание
#define CYBER_ION_SWARM      14              // больше сущностей разом буря не держит
#define CYBER_ION_NEAR       60              // % -- родится рядом с раннером, а не где попало
#define CYBER_ION_LIFE_MIN   (70 SECONDS)
#define CYBER_ION_LIFE_MAX   (140 SECONDS)
#define CYBER_LOSS_SHIELDED  0.6
#define CYBER_LOSS_VOID      0.75
#define CYBER_STATION_CLEAR  12              // столько тайлов от нет-станции сигнал чистый
#define CYBER_STATION_FADE   45              // за столько следующих он пропадает
#define CYBER_ION_WAVE       "cyber_ion"

/datum/cyber_anomaly
	/// вынесло бурей: живёт недолго, гнёзд не вьёт и исчезает вместе с ней
	var/ion_born = FALSE

/singleton/cyber_web
	var/ion_from = 0
	var/ion_until = 0

/// Сила бури 0..1.
/singleton/cyber_web/proc/ion_level()
	if (world.time >= ion_until)
		return 0
	return clamp(min(world.time - ion_from, ion_until - world.time) / CYBER_ION_RAMP, 0.25, 1)

/// Буря там, где раннер: она бьёт по кораблю, до выездных карт не достаёт.
/mob/observer/cyberspace/proc/storm_level()
	return web.aboard(z) ? web.ion_level() : 0

/singleton/cyber_web
	/// "z" -> работающие реле. Спрашивают о каждом тайле экрана, поэтому список живёт один такт
	var/list/relay_cache = list()
	var/relay_cache_until = 0

/singleton/cyber_web/proc/relays_on(zlevel)
	if (world.time >= relay_cache_until)
		relay_cache_until = world.time + CYBER_TICK
		relay_cache.Cut()
	. = relay_cache["[zlevel]"]
	if (!.)
		. = list()
		for (var/obj/machinery/ntnet_relay/R in ntnet_global.relays)
			if (R.z == zlevel && R.operable())
				. += R
		relay_cache["[zlevel]"] = .

/// Насколько плох сигнал на тайле без бури: 0 -- чистый, 1 -- его нет.
/singleton/cyber_web/proc/signal_loss_at(turf/T)
	. = 0
	if (!T)
		return
	var/area/A = T.loc
	if (cyber_is_void(T))
		. = CYBER_LOSS_VOID
	else if (A.area_flags & AREA_FLAG_RAD_SHIELDED)
		. = CYBER_LOSS_SHIELDED
	if (aboard(T.z) || (T.z in GLOB.using_map.contact_levels) || !ntnet_global)
		return
	var/near = INFINITY
	for (var/obj/machinery/ntnet_relay/R in relays_on(T.z))
		near = min(near, get_dist(R, T))
	. = max(., clamp((near - CYBER_STATION_CLEAR) / CYBER_STATION_FADE, 0, 0.9))


// ---------------------------------------------------------------------------
// Буря
// ---------------------------------------------------------------------------
/datum/event/communications_blackout/start()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.start_ion_storm(severity)

/singleton/cyber_web/proc/start_ion_storm(severity = 1)
	var/time = CYBER_ION_TIME + (max(1, severity) - 1) MINUTES
	if (!ion_level())
		ion_from = world.time
		for (var/mob/observer/cyberspace/R in runners)
			if (aboard(R.z))
				R.ion_strike()
	ion_until = max(ion_until, world.time + time)
	cyber_log("An ion storm has hit cyberspace for [round((ion_until - world.time) / 600, 0.1)] min: network entities will swarm.")

/singleton/cyber_web/anomaly_tick()
	. = ..()
	ion_tick()

/singleton/cyber_web/proc/ion_tick()
	if (!ion_until)
		return
	if (world.time >= ion_until)
		end_ion_storm()
		return
	if (loose_anomalies() < CYBER_ION_SWARM && prob(40 + 45 * ion_level()))
		ion_spawn()

/singleton/cyber_web/proc/end_ion_storm()
	ion_until = 0
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.ion_born)
			A.expire = min(A.expire, world.time + rand(2, 20) SECONDS)
	for (var/mob/observer/cyberspace/R in runners)
		if (aboard(R.z))
			R.ion_calm()

/// Техтуннель поодаль от раннера, но на его экране.
/singleton/cyber_web/proc/ion_spot(mob/observer/cyberspace/R)
	if (R.leaving || !aboard(R.z))
		return null
	for (var/i = 1 to 25)
		var/turf/T = locate(R.x + rand(-11, 11), R.y + rand(-9, 9), R.z)
		if (T && get_dist(T, R) >= 5 && anomaly_den_ok(T))
			return T

/singleton/cyber_web/proc/ion_spawn()
	var/turf/at = (length(runners) && prob(CYBER_ION_NEAR)) ? ion_spot(pick(runners)) : null
	var/datum/cyber_anomaly/A = spawn_anomaly(pick(cyber_wild_anomalies()), at, TRUE)
	if (!A)
		return
	A.ion_born = TRUE
	A.broods = 0
	A.expire = world.time + rand(CYBER_ION_LIFE_MIN, CYBER_ION_LIFE_MAX)
	A.next_fault = world.time + rand(5, 12) SECONDS
	A.next_report = INFINITY                // о рое защитник знает и так
	if (prob(65))
		A.shrink()
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z != A.spot.z || get_dist(R, A.spot) > 14)
			continue
		R.cyber_ring(A.spot, A.color, 5, 7)
		R.glitch_fx(A.spot, "script")
		sound_to(R, sound(A.cry, volume = 14))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// насколько плох сигнал сейчас (плавно идёт к настоящему), 0..1
	var/signal_loss = 0
	var/obj/screen/cyber_crt/strain/hud_signal
	var/signal_alpha = 0
	/// ступень серости картинки, 0..10; -1 -- перекрасить заново
	var/signal_grey = 0
	var/ion_wave = FALSE
	var/next_tear = 0
	var/next_fall = 0
	var/next_quake = 0
	var/next_ion_voice = 0

/mob/observer/cyberspace/add_lens()
	. = ..()
	if (!client || hud_signal)
		return
	hud_signal = new
	client.screen += hud_signal
	signal_alpha = 0
	signal_grey = -1
	ion_wave = FALSE

/mob/observer/cyberspace/remove_lens()
	if (client)
		client.screen -= hud_signal
	QDEL_NULL(hud_signal)
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended && !length(loading_fx))
		signal_tick()

/mob/observer/cyberspace/proc/signal_tick()
	var/storm = storm_level()
	var/goal = max(web.signal_loss_at(loc), storm * 0.8)
	signal_loss += (goal - signal_loss) * 0.25
	if (signal_loss < 0.02)
		signal_loss = 0
	var/a = round(signal_loss * 85 + (storm ? rand(0, 45) : 0), 5)
	if (hud_signal && a != signal_alpha)
		signal_alpha = a
		animate(hud_signal, alpha = a, color = storm ? pick("#7aa6c0", "#b072d8", "#ffffff") : "#8a9aa4", time = 3)
	grey_out(storm)
	set_ion_wave(storm)
	if (signal_loss > 0.15)
		tile_noise(round(signal_loss * (storm ? 16 : 9)))
	if (storm)
		ion_fx(storm)

/// Картинка сереет и тускнеет; в бурю цвета ещё и уплывают.
/mob/observer/cyberspace/proc/grey_out(storm)
	var/step = storm ? 10 : round(signal_loss * 10)
	if (step == signal_grey && !(storm && prob(12)))
		return
	signal_grey = step
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (!R)
		return
	if (storm)
		var/s = 0.35 * storm
		var/list/m = pick(
			list(1, s, 0, 0, 1 - s, s, s, 0, 1),
			list(1, 0, s, s, 1 - s, 0, 0, s, 1),
			list(1 - s, 0, s, 0, 1, 0, s, 0, 1))
		animate(R, color = m, time = 2)
		return
	if (!step)
		animate(R, color = null, time = 8)
		return
	var/g = step / 10
	var/dim = 1 - g * 0.35
	var/own = (1 - g * 0.8) * dim          // сколько остаётся своего цвета
	var/mix = g * 0.8 * dim / 3
	animate(R, color = list(own + mix, mix, mix, mix, own + mix, mix, mix, mix, own + mix), time = 5)

/// В бурю вся сцена идёт волной.
/mob/observer/cyberspace/proc/set_ion_wave(storm)
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (!R)
		return
	if (!storm)
		if (ion_wave)
			ion_wave = FALSE
			R.filters -= CYBER_ION_WAVE
		return
	if (!ion_wave)
		ion_wave = TRUE
		R.filters += filter(name = CYBER_ION_WAVE, type = "wave", x = 0, y = 90, size = 0, offset = 0, flags = WAVE_SIDEWAYS)
	var/flt = R.filters[CYBER_ION_WAVE]
	if (!flt)
		return
	if (prob(20))                          // рывок
		animate(flt, size = rand(5, 14) * storm, offset = rand(), time = 1)
		animate(size = 1.5 * storm, time = 4)
	else
		animate(flt, size = rand(1, 3) * storm, offset = rand(), time = 5, easing = SINE_EASING)


// ---------------------------------------------------------------------------
// Рывки плиток
// ---------------------------------------------------------------------------
/// Плитка дёргается вбок и встаёт на место.
/proc/cyber_jolt(image/I, dx, dy = 0, hold = 1)
	if (!I)
		return
	animate(I, pixel_x = dx, pixel_y = dy, time = 1)
	animate(time = hold)
	animate(pixel_x = 0, pixel_y = 0, time = 1)

/// Плитка пропадает и возвращается. Падающая ещё и проваливается вниз.
/proc/cyber_dropout(image/I, hold = 4, fall = FALSE, wait = 0)
	if (!I)
		return
	var/keep = I.alpha
	animate(I, alpha = keep, time = max(wait, 0.1))      // пустой первый шаг BYOND отбрасывает, и цепочка рвётся
	if (fall)
		animate(pixel_y = -26, alpha = 0, time = 5, easing = QUAD_EASING | EASE_IN)
	else
		animate(alpha = 0, time = 1)
	animate(time = hold)
	animate(pixel_y = 0, time = 0)
	animate(alpha = keep, time = 4)

/mob/observer/cyberspace/proc/tile_noise(count)
	for (var/i = 1 to count)
		if (length(shown_floor))
			var/image/F = shown_floor[pick(shown_floor)]
			if (prob(60))
				cyber_dropout(F, rand(2, 10))
			else
				cyber_jolt(F, rand(-6, 6), rand(-3, 3), rand(1, 4))
		if (length(shown_ice) && prob(45))
			cyber_jolt(shown_ice[pick(shown_ice)], rand(-7, 7), 0, rand(1, 3))

/// Несколько соседних строк экрана уезжают вбок.
/mob/observer/cyberspace/proc/row_tear(power)
	var/base = y + rand(-view_hy, view_hy)
	var/rows = rand(1, 3)
	var/list/shift = list()
	for (var/i = 0 to rows - 1)
		shift["[base + i]"] = pick(-1, 1) * rand(8, 14 + 30 * power)
	for (var/list/store in list(shown_floor, shown_ice))
		for (var/turf/T in store)
			var/dx = shift["[T.y]"]
			if (dx)
				cyber_jolt(store[T], dx, 0, rand(1, 3))

/// Кусок сцены проваливается, под ним пустота. Для ног раннера ничего не меняется.
/mob/observer/cyberspace/proc/floor_fall(power)
	var/turf/C = locate(x + rand(-view_hx, view_hx), y + rand(-view_hy, view_hy), z)
	if (!C)
		return
	var/radius = rand(1, 2 + round(power))
	var/hold = rand(15, 40)
	for (var/turf/T in range(radius, C))
		if (T == loc || prob(15))
			continue
		var/wait = get_dist(T, C) * 2 + rand(0, 2)
		cyber_dropout(shown_floor[T], hold, TRUE, wait)
		cyber_dropout(shown_ice[T], hold, TRUE, wait)
	cyber_ring(C, "#b072d8", radius + 1, 6)
	sound_to(src, sound(pick('sound/effects/metalscrape1.ogg', 'sound/effects/metalscrape2.ogg', 'sound/effects/metalscrape3.ogg'), volume = 25))


// ---------------------------------------------------------------------------
// Буря на экране
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/ion_fx(storm)
	if (world.time >= next_tear)
		next_tear = world.time + rand(4, 16)
		row_tear(storm)
		if (prob(35))
			command_flash()
	if (world.time >= next_fall)
		next_fall = world.time + rand(12, 35)
		floor_fall(storm)
	if (world.time >= next_quake)
		next_quake = world.time + rand(45, 110)
		ion_quake(storm)
	if (world.time >= next_ion_voice)
		next_ion_voice = world.time + rand(18, 32) SECONDS
		system_voice("ion", TRUE)

/// Удар: Сеть на миг складывается целиком.
/mob/observer/cyberspace/proc/ion_quake(storm)
	cyber_shake(round(3 + 5 * storm), rand(6, 12))
	lens_kick(1.4 + 0.5 * storm, 10)
	purge_flash()
	for (var/i = 1 to 3)
		row_tear(1)
	sound_to(src, sound(pick('sound/misc/interference.ogg', 'sound/effects/EMPulse.ogg', 'sound/effects/meteorimpact.ogg', 'sound/effects/cascade.ogg'), volume = round(20 + 25 * storm)))
	if (prob(45 * storm))
		blackout_blink(rand(1, 4))
	if (prob(30))
		cyber_title(pick("SEGMENT LOST", "ROUTE FAILURE", "CHECKSUM MISMATCH", "NO MEMORY AT THIS ADDRESS", "CARRIER UNSTABLE"), cyber_glitch_text("THE WEB IS COMING APART", 20), pick(CYBER_COLOR_PURGE, "#b072d8", "#e6bc46"), 12)

/// Картинка пропадает совсем.
/mob/observer/cyberspace/proc/blackout_blink(time)
	var/obj/screen/cyber_fx/F = new
	F.solid(0, 0, 0)
	F.layer = HUD_BASE_LAYER
	F.transform = matrix(80, 0, 0, 0, 80, 0)
	animate(F, time = time)
	animate(alpha = 0, time = 1)
	animate(alpha = 200, time = 1)
	animate(alpha = 0, time = 2)
	cyber_screen_fx(client, F, time + 5)

/mob/observer/cyberspace/proc/ion_strike()
	next_ion_voice = world.time + 25 SECONDS
	if (!client || web_suspended)
		return
	blackout_blink(5)
	cyber_title("ION STORM", "THE CARRIER IS TEARING", CYBER_COLOR_PURGE, 34)
	console_error("IONOSPHERIC ANOMALY. Carrier integrity is falling. Signatures without owners are pouring in through the gaps.")
	cyber_shake(8, 16)
	system_voice("ion", TRUE)
	sound_to(src, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	sound_to(src, sound('sound/misc/interference.ogg', volume = 35))

/mob/observer/cyberspace/proc/ion_calm()
	if (!client || web_suspended)
		return
	cyber_title("CARRIER STABLE", "WHAT CAME THROUGH IS FADING", CYBER_COLOR_LINKED, 24)
	console_print("The storm has passed. The Web is stitching itself together.", CYBER_COLOR_LINKED)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))


// ---------------------------------------------------------------------------
// Что плохой сигнал делает с раннером
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/step_delay()
	. = ..()
	if (signal_loss > 0.4 && !web_suspended)
		. += 1

/// Потерянный пакет: шаг не дошёл.
/mob/observer/cyberspace/cyber_step(direction)
	if (signal_loss > 0.4 && !web_suspended && prob(signal_loss * 14))
		cyber_ring(loc, "#8a9aa4", 2, 4)
		return
	return ..()

/mob/observer/cyberspace/strain_target()
	. = ..()
	. = max(., storm_level() * 0.8)

/mob/observer/cyberspace/place_label(key, obj/at, text, col, alpha_val)
	if (signal_loss > 0.3 && prob(signal_loss * 12))
		text = cyber_glitch_label(text)
	return ..(key, at, text, col, alpha_val)

/// Часть знаков подписи подменена.
/proc/cyber_glitch_label(text)
	. = ""
	var/noise = uppertext(md5("[text][world.time]"))
	for (var/i = 1 to length(text))
		. += (i <= 32 && prob(45)) ? copytext(noise, i, i + 1) : copytext(text, i, i + 1)

/mob/observer/cyberspace/status_lines()
	. = ..()
	. += "SIGNAL [cyber_bar(round((1 - signal_loss) * 100), 100)]"

#undef CYBER_ION_TIME
#undef CYBER_ION_RAMP
#undef CYBER_ION_SWARM
#undef CYBER_ION_NEAR
#undef CYBER_ION_LIFE_MIN
#undef CYBER_ION_LIFE_MAX
#undef CYBER_LOSS_SHIELDED
#undef CYBER_LOSS_VOID
#undef CYBER_STATION_CLEAR
#undef CYBER_STATION_FADE
#undef CYBER_ION_WAVE
