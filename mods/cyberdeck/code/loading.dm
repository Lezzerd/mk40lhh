// ---------------------------------------------------------------------------
// ВХОД В СЕТЬ. Картинка мира перед глазами разъезжается: срывается полосами, двоится, течёт, от предметов остаются
// контуры, потом она ломается на косые пласты, и в щелях между ними уже видна Сеть. Пласты уезжают, Сеть
// дрожит теми же помехами и встаёт на место. Играет при КАЖДОМ подключении, без сцен и текста.
//   Как сделано. Снимок того, что видит тело (по объекту на тайл), лежит на своей плоскости, на экран её выводят
//   три копии: красная, зелёная и синяя, поэтому картинка двоится цветом. Всё остальное -- карты смещения
//   (icons/cyber_psy.dmi: красный -- сдвиг по x, зелёный -- по y, 128 -- на месте); сила каждой идёт по своей раскадровке.
//   Пласты рисуются на отдельную карту: цвет пласта -- куда он уехал, пусто -- дыра, и сквозь неё видна настоящая Сеть.
//   Вся анимация -- у клиента: сервер задаёт её один раз. Время -- в десятых секунды от начала.
//   У ИИ и энграммы глаз нет, им -- короткий переход со шторками.
// ---------------------------------------------------------------------------
#define CYBER_PSY_ICON       'mods/cyberdeck/icons/cyber_psy.dmi'    // 304x240: swirl, melt, glitch (8 кадров)
#define CYBER_PSY_W          304
#define CYBER_PSY_H          240
#define CYBER_LOAD_QUICK     10
#define CYBER_LOAD_CRACK     20      // картинка ломается
#define CYBER_LOAD_BURST     34      // пласты разлетаются
#define CYBER_LOAD_SETTLE    12      // сколько потом успокаивается Сеть
#define CYBER_SLAB_REACH     320     // на сколько пикселей пласт умеет увезти картинку
#define CYBER_SLAB_TILT      18.8
#define CYBER_SLAB_WIDTH     58

/// Статический шум: 4 кадра случайных серых точек, тайлится на весь экран.
/proc/cyber_static_icon()
	var/global/icon/cached
	if (cached)
		return cached
	var/icon/I = new
	for (var/f = 1 to 4)
		var/icon/F = cyber_blank_icon(32)
		for (var/n = 1 to 260)
			var/v = rand(90, 255)
			F.DrawBox(rgb(v, v, v, rand(60, 200)), rand(1, 32), rand(1, 32))
		I.Insert(F, "static", frame = f, delay = 1)
	cached = I
	return cached


// ---------------------------------------------------------------------------
// Плоскости. На экран попадает только последняя, остальные -- заготовки для неё
// ---------------------------------------------------------------------------
/atom/movable/renderer/cyber_psy
	name = "Cyberspace Entry World"
	group = RENDER_GROUP_NONE
	plane = CYBER_PLANE_PSY
	render_target_name = "*cyber_psy"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/atom/movable/renderer/cyber_psy/swirl
	name = "Cyberspace Entry Swirl"
	plane = CYBER_PLANE_PSY + 1
	render_target_name = "*cyber_psy_swirl"

/atom/movable/renderer/cyber_psy/melt
	name = "Cyberspace Entry Melt"
	plane = CYBER_PLANE_PSY + 2
	render_target_name = "*cyber_psy_melt"

/atom/movable/renderer/cyber_psy/glitch
	name = "Cyberspace Entry Glitch"
	plane = CYBER_PLANE_PSY + 3
	render_target_name = "*cyber_psy_glitch"

/atom/movable/renderer/cyber_psy/slabs
	name = "Cyberspace Entry Slabs"
	plane = CYBER_PLANE_PSY + 4
	render_target_name = "*cyber_psy_slabs"

/atom/movable/renderer/cyber_psy/edges
	name = "Cyberspace Entry Edges"
	plane = CYBER_PLANE_PSY + 5
	render_target_name = "*cyber_psy_edges"

/atom/movable/renderer/cyber_psy/out
	name = "Cyberspace Entry"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 6
	render_target_name = TRUE

/// Копия готовой плоскости: встаёт так же, как её собственный вывод на экран.
/obj/screen/cyber_psy_copy
	name = ""
	icon = null
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR | KEEP_TOGETHER


/mob/observer/cyberspace
	/// сколько длится вход на этот раз
	var/loading_time = CYBER_LOAD_QUICK
	/// объекты экрана входа: пока они есть, раннера не трогают
	var/list/loading_fx
	/// Сеть ещё дрожит после входа
	var/psy_settling = FALSE

/// Есть ли глаза, перед которыми разъезжаться картинке.
/mob/observer/cyberspace/proc/has_eyes()
	return TRUE

/mob/observer/cyberspace/ai/has_eyes()
	return FALSE

/mob/observer/cyberspace/digital/has_eyes()
	return FALSE

/mob/observer/cyberspace/proc/loading_add(obj/screen/F, plane, layer)
	F.plane = plane
	F.layer = layer
	loading_fx += F
	client.screen += F
	return F

/mob/observer/cyberspace/proc/loading_screen()
	if (!client)
		return
	end_loading(FALSE)
	loading_fx = list()
	var/eyes = has_eyes()
	loading_time = eyes ? CYBER_LOADING_TIME : CYBER_LOAD_QUICK
	addtimer(new Callback(src, PROC_REF(end_loading), TRUE), loading_time)
	if (!eyes)
		var/obj/screen/cyber_fx/back = new
		back.solid(0.01, 0.015, 0.02)
		back.screen_loc = "WEST,SOUTH to EAST,NORTH"
		loading_add(back, HUD_PLANE, HUD_ABOVE_ITEM_LAYER + 2)
		return
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		AddRenderer(path)
	psy_world()
	psy_maps()
	psy_slabs()
	psy_filters()
	psy_output()
	psy_web()
	for (var/t in list(4, 11, CYBER_LOAD_CRACK, 28, CYBER_LOAD_BURST))
		addtimer(new Callback(src, PROC_REF(psy_hit), t), t)


// ---------------------------------------------------------------------------
// Из чего собрано
// ---------------------------------------------------------------------------
/// Один тайл того, что человек видел: копия пола и всего, что на нём.
/mob/observer/cyberspace/proc/loading_snapshot(turf/T)
	var/list/stack = list(T)
	for (var/atom/movable/A in T)
		if (A == src || A.invisibility || !A.alpha || istype(A, /atom/movable/lighting_overlay))
			continue
		var/at = length(stack) + 1
		while (at > 2)
			var/atom/below = stack[at - 1]
			if (below.layer <= A.layer)
				break
			at--
		stack.Insert(at, A)
		if (length(stack) >= 8)
			break
	. = list()
	for (var/atom/A in stack)
		var/mutable_appearance/MA = new (A)
		MA.plane = FLOAT_PLANE
		MA.layer = FLOAT_LAYER
		MA.maptext = null
		. += MA

/mob/observer/cyberspace/proc/psy_world()
	var/turf/C = get_turf(body) || loc
	var/list/vs = cyber_view_size(client)
	var/hx = round(vs[1] / 2)
	var/hy = round(vs[2] / 2)
	var/list/seen = list()
	for (var/turf/T in dview(max(hx, hy), C))          // обычный view() тёмных тайлов не отдаёт
		seen[T] = TRUE
	for (var/dx = -hx to hx)
		for (var/dy = -hy to hy)
			var/turf/T = locate(C.x + dx, C.y + dy, C.z)
			var/obj/screen/cyber_fx/F = new
			F.screen_loc = "CENTER:[dx * 32],CENTER:[dy * 32]"
			if (T && seen[T])
				F.icon = null
				F.overlays = loading_snapshot(T)
				var/light = T.lighting_overlay ? 0.3 + 0.7 * T.get_lumcount() : 1
				F.color = list(light, 0, 0, 0, light, 0, 0, 0, light, 0, 0, 0)
			else
				F.solid(0.015, 0.02, 0.03)
			loading_add(F, CYBER_PLANE_PSY, 1 + (hy - dy) * 0.01)

/mob/observer/cyberspace/proc/psy_maps()
	var/list/vs = cyber_view_size(client)
	var/list/planes = list("swirl" = CYBER_PLANE_PSY + 1, "melt" = CYBER_PLANE_PSY + 2, "glitch" = CYBER_PLANE_PSY + 3)
	for (var/state in planes)
		var/obj/screen/cyber_fx/F = new
		F.icon = CYBER_PSY_ICON
		F.icon_state = state
		if (state == "swirl")
			F.appearance_flags = NO_CLIENT_COLOR          // плавная карта: без зубцов
		cyber_center(F, CYBER_PSY_W, CYBER_PSY_H)
		F.transform = matrix(vs[1] * 32 / CYBER_PSY_W * 1.04, 0, 0, 0, vs[2] * 32 / CYBER_PSY_H * 1.04, 0)
		loading_add(F, planes[state], 1)

/// Где пласт и какого он цвета, когда уехал на dx, dy от своего места (sx, sy).
/mob/observer/cyberspace/proc/slab_matrix(sx, sy, length, width)
	var/matrix/M = matrix(length / 32, 0, 0, 0, width / 32, 0)
	M.Turn(-CYBER_SLAB_TILT)
	M.Translate(sx, sy)
	return M

/mob/observer/cyberspace/proc/slab_color(dx, dy)
	return list(0, 0, 0, 0, 0, 0, 0, 0, 0,
		128 / 255 + clamp(-dx / CYBER_SLAB_REACH, -1, 1) * 127 / 255,
		128 / 255 + clamp(dy / CYBER_SLAB_REACH, -1, 1) * 127 / 255,
		128 / 255)

/mob/observer/cyberspace/proc/psy_slabs()
	var/list/vs = cyber_view_size(client)
	var/w = vs[1] * 32
	var/h = vs[2] * 32
	// пока картинка цела, карту закрывает один ровный лист
	var/obj/screen/cyber_fx/whole = new
	whole.color = slab_color(0, 0)
	whole.transform = matrix(w / 16, 0, 0, 0, h / 16, 0)
	animate(whole, time = CYBER_LOAD_CRACK)
	animate(alpha = 0, time = 0)
	loading_add(whole, CYBER_PLANE_PSY + 4, 2)
	var/ax = cos(CYBER_SLAB_TILT)
	var/ay = sin(CYBER_SLAB_TILT)
	var/count = ceil((w * ay + h * ax) / 2 / CYBER_SLAB_WIDTH) + 1
	// насколько разъехались: срыв, пауза, срыв -- и разлёт
	var/list/steps = list(list(1, 0.07), list(6, 0.10), list(1, 0.18), list(6, 0.26), list(2, 0.45), list(CYBER_LOADING_TIME - CYBER_LOAD_BURST - 2, 3.2))
	var/edge = -count * CYBER_SLAB_WIDTH
	for (var/k = -count to count - 1)
		var/next = (k + 1) * CYBER_SLAB_WIDTH + rand(-20, 20)
		var/mid = (edge + next) / 2
		var/width = next - edge
		edge = next
		var/sx = -ay * mid
		var/sy = ax * mid
		var/speed = (k % 2 ? -1 : 1) * (0.45 + rand())
		var/obj/screen/cyber_fx/F = new
		F.transform = slab_matrix(sx, sy, w * 1.2, width)
		F.color = slab_color(0, 0)
		animate(F, time = CYBER_LOAD_CRACK - 1)
		for (var/list/step in steps)
			var/s = step[2]
			var/along = speed * s * 330
			var/apart = k * s * (34 + min(s, 1) * 60)
			var/dx = ax * along - ay * apart
			var/dy = ay * along + ax * apart
			animate(transform = slab_matrix(sx + dx, sy + dy, w * 1.2, width), color = slab_color(dx, dy), time = step[1], easing = s > 1 ? (QUAD_EASING | EASE_IN) : LINEAR_EASING)
		loading_add(F, CYBER_PLANE_PSY + 4, 1)

/// Раскадровка одной величины фильтра: list(list(время, сила), ...), первая точка -- в нуле.
/proc/cyber_psy_size(flt, list/keys)
	if (!flt)
		return
	var/was = 0
	for (var/i = 1 to length(keys))
		var/list/key = keys[i]
		if (i == 1)
			animate(flt, size = key[2], time = key[1], flags = ANIMATION_PARALLEL)     // у объекта несколько таких фильтров
		else
			animate(size = key[2], time = key[1] - was)
		was = key[1]

/mob/observer/cyberspace/proc/psy_filters()
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_psy)
	if (!R)
		return
	R.filters += filter(name = "swirl", type = "displace", render_source = "*cyber_psy_swirl", size = 1)
	R.filters += filter(name = "melt", type = "displace", render_source = "*cyber_psy_melt", size = 1)
	R.filters += filter(name = "glitch", type = "displace", render_source = "*cyber_psy_glitch", size = 1)
	R.filters += filter(name = "slabs", type = "displace", render_source = "*cyber_psy_slabs", size = CYBER_SLAB_REACH)
	R.filters += filter(name = "holes", type = "alpha", render_source = "*cyber_psy_slabs")
	cyber_psy_size(R.filters["swirl"], list(list(4, 0), list(12, 12), list(20, 34), list(28, 62), list(34, 85), list(42, 110)))
	cyber_psy_size(R.filters["melt"], list(list(14, 0), list(24, 90), list(34, 230), list(42, 250)))
	cyber_psy_size(R.filters["glitch"], list(list(3, 0), list(3.5, 75), list(5, 0), list(10, 0), list(10.5, 65), list(12, 5), list(19, 14), list(20, 140), list(22, 22), list(27, 30), list(28, 120), list(30, 40), list(34, 150), list(42, 70)))

/// Красный, зелёный и синий разъезжаются каждый в свою сторону; контуры ложатся поверх.
/mob/observer/cyberspace/proc/psy_output()
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_psy)
	if (!R)
		return
	var/plane = CYBER_PLANE_PSY + 6
	// зелёная копия первой: она же даёт непрозрачность, пустоты в ней -- окна в Сеть
	var/list/tints = list(
		list(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0),
		list(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0))
	var/list/side = list(0, 1, -0.8)
	// время, насколько разошлись глаза, сколько осталось от самой картинки
	var/list/keys = list(list(3, 0, 1), list(3.5, 12, 1), list(5, 0, 1), list(12, 9, 1), list(20, 38, 1), list(28, 84, 0.7), list(34, 125, 0.45), list(42, 210, 0.3))
	for (var/i = 1 to 3)
		var/obj/screen/cyber_psy_copy/F = new
		F.screen_loc = R.screen_loc
		F.render_source = "*cyber_psy"
		F.blend_mode = i == 1 ? BLEND_OVERLAY : BLEND_ADD
		F.color = tints[i]
		var/was = 0
		for (var/list/key in keys)
			var/off = key[2] * side[i]
			var/list/tint = tints[i].Copy()
			for (var/n = 1 to length(tint))
				tint[n] *= key[3]
			if (!was)
				animate(F, transform = matrix(1, 0, off, 0, 1, off * 0.2), color = tint, time = key[1])
			else
				animate(transform = matrix(1, 0, off, 0, 1, off * 0.2), color = tint, time = key[1] - was, easing = SINE_EASING)
			was = key[1]
		loading_add(F, plane, i)
	// контур: картинка минус она же со сдвигом на два пикселя
	for (var/i = 1 to 2)
		var/obj/screen/cyber_psy_copy/E = new
		E.screen_loc = R.screen_loc
		E.render_source = "*cyber_psy"
		if (i == 2)
			E.blend_mode = BLEND_SUBTRACT
			E.transform = matrix(1, 0, 2, 0, 1, -2)     // pixel_x у копии плоскости не действует
		loading_add(E, CYBER_PLANE_PSY + 5, i)
	var/list/cold = list(0.2, 1.4, 1.6, 0.3, 2.6, 2.9, 0.1, 0.6, 0.7, 0, 0, 0)
	var/list/hot = list(1.6, 0.2, 0.5, 2.9, 0.4, 0.9, 0.7, 0.1, 0.2, 0, 0, 0)
	var/obj/screen/cyber_psy_copy/L = new
	L.screen_loc = R.screen_loc
	L.render_source = "*cyber_psy_edges"
	L.blend_mode = BLEND_ADD
	L.color = cold
	L.alpha = 0
	animate(L, time = CYBER_LOAD_CRACK)
	animate(alpha = 90, time = 4)
	animate(alpha = 150, color = hot, time = 4)
	animate(alpha = 200, color = cold, time = 3)
	animate(alpha = 255, color = hot, time = 3)
	animate(color = cold, time = 4)
	loading_add(L, plane, 4)
	// удар: негатив на миг; последние пласты гаснут
	var/atom/movable/renderer/O = GetRenderer(/atom/movable/renderer/cyber_psy/out)
	if (!O?.relay)
		return
	var/list/plain = list(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	var/list/negative = list(-1, 0, 0, 0, -1, 0, 0, 0, -1, 1, 1, 1)
	O.relay.color = plain
	animate(O.relay, time = CYBER_LOAD_CRACK)
	animate(color = negative, time = 0)
	animate(time = 1)
	animate(color = plain, time = 0)
	animate(time = CYBER_LOAD_BURST - CYBER_LOAD_CRACK - 1)
	animate(color = negative, time = 0)
	animate(time = 1)
	animate(color = plain, time = 0)
	animate(time = CYBER_LOADING_TIME - CYBER_LOAD_BURST - 4)
	animate(alpha = 0, time = 3)

/// Сеть под обломками собрана из тех же помех и успокаивается, когда мир разлетелся.
/mob/observer/cyberspace/proc/psy_web()
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	if (!scene)
		return
	psy_settling = TRUE
	scene.filters += filter(name = "cyber_psy_swirl", type = "displace", render_source = "*cyber_psy_swirl", size = 110)
	scene.filters += filter(name = "cyber_psy_glitch", type = "displace", render_source = "*cyber_psy_glitch", size = 90)
	cyber_psy_size(scene.filters["cyber_psy_swirl"], list(list(CYBER_LOAD_BURST, 110), list(CYBER_LOADING_TIME + 6, 0)))
	cyber_psy_size(scene.filters["cyber_psy_glitch"], list(list(CYBER_LOAD_BURST, 90), list(CYBER_LOADING_TIME, 45), list(CYBER_LOADING_TIME + 3, 4), list(CYBER_LOADING_TIME + 5, 22), list(CYBER_LOADING_TIME + 8, 0)))

/mob/observer/cyberspace/proc/psy_hit(t)
	if (!client || !loading_fx)
		return
	switch (t)
		if (CYBER_LOAD_CRACK)
			sound_to(src, sound('sound/effects/Glassbr1.ogg', volume = 30, frequency = 0.5))
			sound_to(src, sound('sound/effects/EMPulse.ogg', volume = 30, frequency = 0.5))
		if (CYBER_LOAD_BURST)
			sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 40, frequency = 0.6))
			sound_to(src, sound('sound/effects/phasein.ogg', volume = 40, frequency = 0.6))
		else
			sound_to(src, sound('sound/effects/sparks1.ogg', volume = 18, frequency = 0.5))


// ---------------------------------------------------------------------------
// Конец
// ---------------------------------------------------------------------------
/// Убрать экран входа; finished -- вход доигран, можно смотреть.
/mob/observer/cyberspace/proc/end_loading(finished)
	if (finished && !loading_fx)
		return
	if (finished && psy_settling)
		// обломки мира больше не нужны, но карты помех ещё держат дрожь Сети
		if (client)
			for (var/obj/screen/S in loading_fx.Copy())
				if (S.plane != CYBER_PLANE_PSY + 1 && S.plane != CYBER_PLANE_PSY + 3)
					client.screen -= S
					loading_fx -= S
					qdel(S)
		psy_rest = loading_fx
		loading_fx = null
		for (var/path in typesof(/atom/movable/renderer/cyber_psy))
			if (path != /atom/movable/renderer/cyber_psy/swirl && path != /atom/movable/renderer/cyber_psy/glitch)
				RemoveRenderer(path)
		addtimer(new Callback(src, PROC_REF(psy_clear)), CYBER_LOAD_SETTLE)
		return
	if (client)
		for (var/obj/screen/S in loading_fx)
			client.screen -= S
	QDEL_NULL_LIST(loading_fx)
	psy_clear()
	if (finished && client && !leaving)
		cyber_jack_in_fx(client)

/mob/observer/cyberspace
	/// карты помех, пока Сеть успокаивается
	var/list/psy_rest

/mob/observer/cyberspace/proc/psy_clear()
	if (client)
		for (var/obj/screen/S in psy_rest)
			client.screen -= S
	QDEL_NULL_LIST(psy_rest)
	if (!psy_settling)
		return
	psy_settling = FALSE
	if (!client || !length(path_renderer_map))
		return
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	if (scene)
		scene.filters -= "cyber_psy_swirl"
		scene.filters -= "cyber_psy_glitch"
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		RemoveRenderer(path)

#undef CYBER_PSY_ICON
#undef CYBER_PSY_W
#undef CYBER_PSY_H
#undef CYBER_LOAD_QUICK
#undef CYBER_LOAD_CRACK
#undef CYBER_LOAD_BURST
#undef CYBER_LOAD_SETTLE
#undef CYBER_SLAB_REACH
#undef CYBER_SLAB_TILT
#undef CYBER_SLAB_WIDTH
