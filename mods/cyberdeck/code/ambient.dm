// ---------------------------------------------------------------------------
// ЖИВОЙ ВЕБ: волна по полу и бегущие декорации.
//
// Всё здесь -- только картинки клиента раннера, "выстрелил и забыл": один вызов
// animate() задаёт движение, дальше его крутит клиент, сервер не тикает.
//  * Пол: по сетке бежит диагональная волна яркости (фаза = x + y), раз в
//    CYBER_FLOOR_WAVE_PERIOD; плитки floor_alt ещё и коротко искрят.
//  * Пакеты: светящийся пакет со шлейфом проносится по прямой в 4-8 тайлов.
//  * Дождь данных: вертикальные струи падают сквозь сетку и гаснут.
//  * Дампы: блок сырой памяти проступает и гаснет (perception.dm).
//  * Осколки сбоя: глитч-обрывок дёргается по горизонтали и пропадает.
// ---------------------------------------------------------------------------

#define CYBER_FLOOR_WAVE_PERIOD  48     // тиков на проход волны
#define CYBER_AMBIENT_MAX        7      // одновременно живых декораций
#define CYBER_AMBIENT_RANGE      8      // где их зажигать (тайлов от раннера)

/mob/observer/cyberspace
	var/ambient_live = 0

/// Запустить волну на свежей плитке пола. Цикл заканчивается на базовом цвете,
/// поэтому place() не сбивает анимацию, пока цвет отсека не поменяется.
/mob/observer/cyberspace/proc/floor_wave(image/I, turf/T, col, alt)
	var/phase = ((T.x + T.y) * 2) % CYBER_FLOOR_WAVE_PERIOD
	var/bright = BlendRGB(col, "#c8eef4", 0.55)
	var/hold = CYBER_FLOOR_WAVE_PERIOD - 8 - phase   // весь цикл = ровно период: волна не расползается
	animate(I, color = col, time = phase, loop = -1)
	animate(color = bright, time = 3, easing = SINE_EASING)
	animate(color = col, time = 5, easing = SINE_EASING)
	if (alt && hold > 8)   // редкие плитки ещё и искрят после волны
		var/half = round(hold / 2)
		animate(color = col, time = half)
		animate(color = "#ffffff", time = 1)
		animate(color = col, time = 3)
		animate(color = col, time = hold - half - 4)
	else
		animate(color = col, time = hold)


/// Свободный тайл пола рядом с раннером (или null).
/mob/observer/cyberspace/proc/ambient_spot(min_dist = 2)
	if (!length(visible))
		return null
	for (var/i = 1 to 6)
		var/turf/T = pick(visible)
		var/d = get_dist(T, src)
		if (d < min_dist || d > CYBER_AMBIENT_RANGE)
			continue
		if (web.ice_level(T) || !web.can_enter(T))
			continue
		return T
	return null

/mob/observer/cyberspace/proc/ambient_image(turf/T, state, col, layer_val = CYBER_LAYER_DECOR + 0.5)
	var/image/I = image(CYBER_ICON, T, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = layer_val
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_TRANSFORM | PIXEL_SCALE
	client.images += I
	return I

/mob/observer/cyberspace/proc/ambient_done(list/images)
	ambient_live = max(0, ambient_live - 1)
	if (client)
		client.images -= images

/mob/observer/cyberspace/proc/ambient_tick()
	if (!client || ambient_live >= CYBER_AMBIENT_MAX || !prob(70))
		return
	var/turf/T = ambient_spot()
	if (!T)
		return
	ambient_live++
	var/list/made
	var/life
	switch (pickweight(list("dump" = 5, "rain" = 3, "shard" = 3, "packet" = 2)))
		if ("packet")
			made = ambient_packet(T)
			life = 14
		if ("rain")
			made = ambient_rain(T)
			life = 16
		if ("dump")
			made = ambient_dump(T)
			life = 20
		else
			made = ambient_shard(T)
			life = 10
	addtimer(new Callback(src, PROC_REF(ambient_done), made), life)


/// Пакет со шлейфом: голова и два эха, которые отстают.
/mob/observer/cyberspace/proc/ambient_packet(turf/T)
	. = list()
	var/dir = pick(GLOB.cardinal)
	var/dist = rand(4, 8) * world.icon_size
	var/dx = (dir == EAST) ? dist : ((dir == WEST) ? -dist : 0)
	var/dy = (dir == NORTH) ? dist : ((dir == SOUTH) ? -dist : 0)
	var/col = pick("#a0dce4", "#c0a8dc", "#ff9a7a")
	for (var/i = 0 to 2)
		var/image/P = ambient_image(T, "mote", i ? col : "#ffffff")
		P.alpha = 0
		var/s = 1 - i * 0.25
		P.transform = matrix(s, 0, 0, 0, s, 0)
		animate(P, alpha = 0, time = i)
		animate(alpha = 230 - i * 70, time = 1)
		animate(pixel_x = dx, pixel_y = dy, time = 9, easing = SINE_EASING)
		animate(alpha = 0, time = 2)
		. += P

/// Дождь данных: две-три струи падают вниз и гаснут.
/mob/observer/cyberspace/proc/ambient_rain(turf/T)
	. = list()
	for (var/i = 1 to rand(2, 3))
		var/image/R = ambient_image(T, "line_3", pick("#70b4c8", "#9080cc", "#86d8ac"))
		R.pixel_x = rand(-12, 12) + (i - 2) * 10
		R.pixel_y = 64 + rand(0, 24)
		R.alpha = 0
		R.transform = matrix(0.3, 0, 0, 0, 1.6, 0)
		var/fall = rand(4, 6) * world.icon_size
		animate(R, alpha = 0, time = rand(0, 4))
		animate(alpha = 200, time = 1)
		animate(pixel_y = R.pixel_y - fall, alpha = 0, time = 10, easing = QUAD_EASING | EASE_IN)
		. += R

/// Осколок сбоя: дёргается по горизонтали и пропадает.
/mob/observer/cyberspace/proc/ambient_shard(turf/T)
	var/image/G = ambient_image(T, "glitch", pick("#dc48a8", "#6fd0dc"))
	G.alpha = 0
	G.transform = matrix(rand(15, 30) / 10, 0, 0, 0, 0.5, 0)
	animate(G, alpha = 200, time = 1)
	animate(pixel_x = rand(-14, 14), time = 1)
	animate(pixel_x = rand(-6, 6), alpha = 90, time = 1)
	animate(pixel_x = rand(-20, 20), alpha = 220, time = 1)
	animate(alpha = 0, time = 3)
	return list(G)

#undef CYBER_AMBIENT_RANGE
