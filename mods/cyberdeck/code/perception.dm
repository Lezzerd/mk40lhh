// ---------------------------------------------------------------------------
// ВОСПРИЯТИЕ. Сеть не рисуют для человека: мозг кое-как собирает картинку из сырых данных.
//  РЫБИЙ ГЛАЗ. Карта искажения лежит на своей плоскости и правит разом всю сцену раннера
//    (HUD и ЭЛТ-слой не трогает). Гнёт только края экрана: до CYBER_LENS_FLAT всё стоит ровно там,
//    где его ловит мышь. У края щелчки и броски пересчитываются по той же формуле: lens_to_web(),
//    обратная -- web_to_lens().
//  ПРИЛИПАНИЕ. Щелчок мимо узла, но у самой его кромки, достаётся узлу: snap_turf().
//  ПЕРЕГРУЗКА (strain, 0..1). Растёт от нагрева, заметности и близости охотников и сбросов:
//    линза чуть выпячивается, появляется шум, подписи сбоят, дека пищит.
//  ДАМПЫ. Рядом проступают куски чужой памяти -- иногда о самом раннере.
// Формула: точка экрана r показывает точку сцены r * (1 - S * bend(|r|)); середина края = 1, угол = 1.41.
// ---------------------------------------------------------------------------
#define CYBER_LENS_TARGET  "*cyber_lens"
#define CYBER_LENS_FILTER  "cyber_lens"
#define CYBER_LENS_CORNER  1.4142
#define CYBER_SNAP_EDGE    7        // пикселей от центра тайла: дальше щелчок уже может достаться соседу
#define CYBER_LENS_COVER   1.2      // карта с запасом: клиент показывает неполные тайлы по краям

/atom/movable/renderer/cyber_lens
	name = "Cyberspace Lens"
	group = RENDER_GROUP_NONE
	plane = CYBER_PLANE_LENS
	render_target_name = CYBER_LENS_TARGET
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/// Насколько линза гнёт точку: 0 в рабочей области, плавно до 1 в углу экрана.
/proc/cyber_lens_bend(u, v)
	var/t = clamp((sqrt(u * u + v * v) - CYBER_LENS_FLAT) / (CYBER_LENS_CORNER - CYBER_LENS_FLAT), 0, 1)
	return t * t * (3 - 2 * t)

/// Карта искажения для экрана w x h: красный -- сдвиг по x, зелёный -- по y, 128 -- на месте.
/proc/cyber_lens_icon(w, h)
	var/static/list/cache = list()
	var/key = "[w]x[h]"
	if (!cache[key])
		var/icon/I = cyber_blank_icon(64)
		for (var/x = 1 to 64)
			for (var/y = 1 to 64)
				var/u = (x - 32.5) / 32 * CYBER_LENS_COVER
				var/v = (y - 32.5) / 32 * CYBER_LENS_COVER
				var/k = 127 * cyber_lens_bend(u, v)
				I.DrawBox(rgb(clamp(round(128 - u * k, 1), 0, 255), clamp(round(128 + v * k * h / w, 1), 0, 255), 128), x, y)
		cache[key] = I
	return cache[key]

/obj/screen/cyber_crt/lens
	screen_loc = "CENTER"
	plane = CYBER_PLANE_LENS
	layer = 1

/obj/screen/cyber_crt/lens/fit(client/C)
	if (!..())
		return FALSE
	var/list/vs = cyber_view_size(C)
	icon = cyber_lens_icon(vs[1], vs[2])
	transform = matrix(vs[1] * CYBER_LENS_COVER / 2, 0, -16, 0, vs[2] * CYBER_LENS_COVER / 2, -16)
	return TRUE

/// Шум перегруженного мозга.
/obj/screen/cyber_crt/strain
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	blend_mode = BLEND_ADD
	alpha = 0

/obj/screen/cyber_crt/strain/Initialize()
	. = ..()
	icon = cyber_static_icon()
	icon_state = "static"


/mob/observer/cyberspace
	var/strain = 0
	/// во сколько раз линза сейчас сильнее обычного
	var/lens_gain = 1
	var/lens_on = FALSE
	var/obj/screen/cyber_crt/lens/hud_lens
	var/obj/screen/cyber_crt/strain/hud_strain
	var/strain_alpha = 0
	var/next_beat = 0

/mob/observer/cyberspace/proc/lens_base()
	return CYBER_LENS * cyber_view_size(client)[1] * world.icon_size / 2

/mob/observer/cyberspace/proc/add_lens()
	if (!client || hud_strain)
		return
	hud_strain = new
	client.screen += hud_strain
	strain_alpha = 0
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	if (!CYBER_LENS || !scene)
		return
	AddRenderer(/atom/movable/renderer/cyber_lens)
	hud_lens = new
	hud_lens.fit(client)
	client.screen += hud_lens
	lens_gain = 1
	scene.filters += filter(name = CYBER_LENS_FILTER, type = "displace", render_source = CYBER_LENS_TARGET, size = lens_base())
	lens_on = TRUE

/mob/observer/cyberspace/proc/remove_lens()
	if (client)
		client.screen -= hud_strain
		client.screen -= hud_lens
	if (lens_on && client && length(path_renderer_map))
		var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
		if (scene)
			scene.filters -= CYBER_LENS_FILTER
		RemoveRenderer(/atom/movable/renderer/cyber_lens)
	lens_on = FALSE
	QDEL_NULL(hud_strain)
	QDEL_NULL(hud_lens)

/// Удар по глазам: линзу выпучивает в power раз, и она с дрожью возвращается.
/mob/observer/cyberspace/proc/lens_kick(power = 1.6, time = 6)
	if (!lens_on)
		return
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	var/flt = scene?.filters[CYBER_LENS_FILTER]
	if (!flt)
		return
	var/base = lens_base()
	power = 1 + (power - 1) * 2        // гнутся только края: чтобы удар было видно, он сильнее
	animate(flt, size = base * lens_gain * power, time = 1)
	animate(size = base * lens_gain * 0.5, time = 2)
	animate(size = base * lens_gain * (1 + (power - 1) / 2), time = 2)
	animate(size = base * lens_gain, time = time, easing = SINE_EASING)

/mob/observer/cyberspace/refresh_style()
	. = ..()
	if (lens_on && hud_lens?.fit(client))
		var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
		var/flt = scene?.filters[CYBER_LENS_FILTER]
		if (flt)
			animate(flt, size = lens_base() * lens_gain, time = 0)


// ---------------------------------------------------------------------------
// Экран <-> сцена. Смещения -- в пикселях от центра экрана
// ---------------------------------------------------------------------------
/// Доля, на которую линза стягивает точку экрана к центру.
/mob/observer/cyberspace/proc/lens_factor(px, py)
	var/list/vs = cyber_view_size(client)
	return 1 - CYBER_LENS * lens_gain * cyber_lens_bend(px / (vs[1] * 16), py / (vs[2] * 16))

/// Что нарисовано под точкой экрана.
/mob/observer/cyberspace/proc/lens_to_web(px, py)
	if (!lens_on)
		return list(px, py)
	var/k = lens_factor(px, py)
	return list(round(px * k, 1), round(py * k, 1))

/// Где на экране видна точка сцены.
/mob/observer/cyberspace/proc/web_to_lens(px, py)
	if (!lens_on)
		return list(px, py)
	var/ox = px
	var/oy = py
	for (var/i = 1 to 12)
		var/k = max(0.3, lens_factor(ox, oy))
		ox = (ox + px / k) / 2
		oy = (oy + py / k) / 2
	return list(round(ox, 1), round(oy, 1))

/// Есть ли на тайле что нажать.
/mob/observer/cyberspace/proc/tile_busy(turf/T)
	return T == loc || length(tile_targets(T)) || web.defense_at(T) || (web.milbase && web.milbase.core && get_dist(T, web.milbase.core) <= 1)

/// Тайл под курсором. На нём пусто, а курсор у самой кромки соседа с узлом -- значит, целились в узел.
/mob/observer/cyberspace/proc/snap_turf(list/off)
	var/turf/T = offset_turf(off)
	if (!T || tile_busy(T))
		return T
	var/fx = off[1] - round(off[1], 32)
	var/fy = off[2] - round(off[2], 32)
	var/turf/side = abs(fx) >= CYBER_SNAP_EDGE ? get_step(T, fx > 0 ? EAST : WEST) : null
	var/turf/above = abs(fy) >= CYBER_SNAP_EDGE ? get_step(T, fy > 0 ? NORTH : SOUTH) : null
	for (var/turf/N in (abs(fx) >= abs(fy) ? list(side, above) : list(above, side)))
		if (node_at(N) || aug_at(N))
			return N
	return T

/// Настоящая цель курсора. Кнопки HUD линза не искажает, они остаются собой.
/mob/observer/cyberspace/proc/lens_target(atom/object, params)
	if (leaving || web_suspended || !object || (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher)))
		return object
	var/list/off = cursor_offset(params)
	return off ? snap_turf(off) : object

/// Те же параметры щелчка, но пиксель внутри тайла -- настоящий.
/mob/observer/cyberspace/proc/lens_params(params)
	var/list/off = cursor_offset(params)
	if (!off)
		return params
	var/list/mods = params2list(params)
	mods["icon-x"] = "[(off[1] + 16 + 32 * 64) % 32 + 1]"
	mods["icon-y"] = "[(off[2] + 16 + 32 * 64) % 32 + 1]"
	return list2params(mods)

/client/Click(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && !C.web_suspended)
		var/turf/T = C.lens_target(object, params)
		if (istype(T))
			return ..(T, T, control, C.lens_params(params))
	return ..()

// Лепестки лежат на HUD, а их предмет -- под линзой: держим их там, где предмет виден.
/mob/observer/cyberspace/proc/petals_follow_lens()
	if (!petal_holder || !petal_anchor)
		return
	var/turf/T = get_turf(petal_anchor)
	if (!T)
		return
	var/dx = (T.x - x) * 32
	var/dy = (T.y - y) * 32
	var/list/seen = web_to_lens(dx, dy)
	petal_holder.pixel_x = seen[1] - dx
	petal_holder.pixel_y = seen[2] - dy

/mob/observer/cyberspace/begin_petals(atom/at)
	. = ..()
	petals_follow_lens()

/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	petals_follow_lens()


// ---------------------------------------------------------------------------
// Перегрузка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/strain_target()
	. = max(heat_ratio() * 0.5, notice / 100 * 0.7)
	if (web.purge_threat(src))
		. = max(., 0.9)
	if (session_end - world.time < 1 MINUTES)
		. = max(., 0.7)
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (!S.finished && !S.turned_until && S.spot && S.spot.z == z)
			. = max(., 0.95 - 0.07 * get_dist(src, S.spot))

/mob/observer/cyberspace/proc/strain_tick()
	strain += (strain_target() - strain) * 0.3
	if (lens_on)
		var/gain = 1 + round(strain * 0.15, 0.05)
		if (gain != lens_gain)
			lens_gain = gain
			var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
			var/flt = scene?.filters[CYBER_LENS_FILTER]
			if (flt)
				animate(flt, size = lens_base() * gain, time = 4)
		petals_follow_lens()
	var/a = round(3 + 24 * strain * strain, 3)
	if (hud_strain && a != strain_alpha)
		strain_alpha = a
		animate(hud_strain, alpha = a, color = BlendRGB("#7aa6c0", CYBER_COLOR_PURGE, strain * 0.6), time = 5)
	if (strain > 0.55 && world.time >= next_beat)   // дека предупреждает писком, чем хуже, тем чаще
		next_beat = world.time + round(45 - 25 * strain)
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = round(25 * strain)))
	if (strain > 0.8 && prob(2))   // мозг на миг теряет картинку
		lens_kick(1.3, 8)
		command_flash()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended)
		strain_tick()

/// Перегруженный глаз читает не то, что написано. Следующее обновление вернёт настоящее.
/mob/observer/cyberspace/place_label(key, obj/at, text, col, alpha_val)
	if (strain > 0.7 && prob(3))
		text = copytext(uppertext(md5("[text][world.time]")), 1, length(text) + 1)
	return ..(key, at, text, col, alpha_val)


// ---------------------------------------------------------------------------
// Дамп: блок сырой памяти
// ---------------------------------------------------------------------------
/// Строка о самом раннере: Сеть читает его так же, как он её.
/mob/observer/cyberspace/proc/dump_line()
	var/mob/living/carbon/human/H = body
	if (!istype(H))
		return "PID ???? NO PARENT"
	if (prob(50))
		return pick(GLOB.cyber_scraps)
	switch (rand(1, 7))
		if (1)
			return "SUBJ [uppertext(H.real_name)]"
		if (2)
			return "TYPE external"
		if (3)
			return "AGE [H.age] // UNVERIFIED"
		if (4)
			return "LOC [uppertext(cyber_area_name(H))]"
		if (5)
			return "DMG [round(H.getBruteLoss() + H.getFireLoss())] NEURO [round(H.getBrainLoss())]"
		if (6)
			return "ACCESS none"
	return "ACTION under review"

/mob/observer/cyberspace/proc/ambient_dump(turf/T)
	var/list/lines = list()
	for (var/i = 1 to rand(5, 9))
		var/hex = uppertext(md5("[rand()][i]"))
		var/line = ""
		for (var/k = 0 to rand(2, 6))
			line += "[copytext(hex, k * 2 + 1, k * 2 + 3)] "
		lines += line
	if (prob(30))
		lines[rand(1, length(lines))] = "<span style='color: #f6ecd6'>[dump_line()]</span>"
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 192
	I.maptext_height = 96
	I.maptext_x = rand(-60, 0)
	I.maptext = cyber_mt(jointext(lines, "<br>"), "#5f98a4", 6)
	I.alpha = 0
	client.images += I
	animate(I, alpha = 170, time = 1)
	animate(alpha = 60, pixel_x = rand(-5, 5), time = 1)
	animate(alpha = 150, pixel_x = 0, time = 1)
	animate(time = 11)
	animate(alpha = 0, pixel_x = rand(-24, 24), time = 4, easing = QUAD_EASING | EASE_IN)
	return list(I)

#undef CYBER_LENS_TARGET
#undef CYBER_LENS_FILTER
#undef CYBER_LENS_CORNER
#undef CYBER_SNAP_EDGE
#undef CYBER_LENS_COVER
