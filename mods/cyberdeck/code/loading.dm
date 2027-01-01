// ---------------------------------------------------------------------------
// ВХОД В СЕТЬ И ВЫХОД ИЗ НЕЁ. Картинка перед глазами разъезжается: срывается полосами, двоится, течёт, от предметов
// остаются контуры, потом она ломается на косые пласты, и в щелях видно то, что под ней. Пласты уезжают, а новая
// картинка дрожит теми же помехами и встаёт на место. При КАЖДОМ переходе, без сцен и текста.
//   Вход: рвётся мир, под ним Сеть. Выход: рвётся Сеть, под ней настоящий мир. Это один эффект, /datum/cyber_psy:
//   разница только в снимке, который он рвёт, и в скорости. Выброшенному рвёт быстрее и красным.
//   Как сделано. Снимок (по объекту на тайл) лежит на своей плоскости, на экран её выводят три копии: красная, зелёная
//   и синяя, поэтому картинка двоится цветом. Всё остальное -- карты смещения (icons/cyber_psy.dmi: красный -- сдвиг
//   по x, зелёный -- по y, 128 -- на месте); сила каждой идёт по своей раскадровке.
//   Пласты рисуются на отдельную карту: цвет пласта -- куда он уехал, пусто -- дыра, и сквозь неё видна живая сцена.
//   Вся анимация -- у клиента: сервер задаёт её один раз. Раскадровка размечена от 0 до 42, в настоящее время её
//   переводит at(): skip -- сколько пропустить с начала, pace -- во сколько раз быстрее.
//   У ИИ и энграммы глаз нет, им -- короткий переход со шторками.
// ---------------------------------------------------------------------------
#define CYBER_PSY_ICON       'mods/cyberdeck/icons/cyber_psy.dmi'    // 304x240: swirl, melt, glitch (8 кадров)
#define CYBER_PSY_W          304
#define CYBER_PSY_H          240
#define CYBER_PSY_CRACK      20      // картинка ломается
#define CYBER_PSY_BURST      34      // пласты разлетаются
#define CYBER_PSY_END        42
#define CYBER_PSY_SETTLED    52      // новая картинка успокоилась
#define CYBER_PSY_IN         0.76    // вход: 3,2 с
#define CYBER_PSY_OUT        0.60    // выход: 2 с
#define CYBER_PSY_OUT_HARD   0.48    // выбросило: 1,6 с
#define CYBER_PSY_OUT_SKIP   8       // на выходе раскачиваться некогда
#define CYBER_LOAD_QUICK     10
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


// ---------------------------------------------------------------------------
// Снимки: list(list(dx, dy, картинки, слой, цвет), ...)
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

/// Мир, каким его видит тело.
/mob/observer/cyberspace/proc/psy_world()
	. = list()
	var/turf/C = get_turf(body) || loc
	var/list/vs = cyber_view_size(client)
	var/hx = round(vs[1] / 2)
	var/hy = round(vs[2] / 2)
	for (var/turf/T in dview(max(hx, hy), C))          // обычный view() тёмных тайлов не отдаёт
		if (abs(T.x - C.x) > hx || abs(T.y - C.y) > hy)
			continue
		var/light = T.lighting_overlay ? 0.3 + 0.7 * T.get_lumcount() : 1
		. += list(list(T.x - C.x, T.y - C.y, loading_snapshot(T), 1 - (T.y - C.y) * 0.01, list(light, 0, 0, 0, light, 0, 0, 0, light, 0, 0, 0)))

/// Сеть, какой её видит раннер: всё, что сейчас нарисовано ему одному. Снимать до teardown_view().
/mob/observer/cyberspace/proc/psy_sight()
	if (!client || web_suspended || length(loading_fx) || !has_eyes() || !isturf(loc))
		return null
	var/list/vs = cyber_view_size(client)
	var/hx = round(vs[1] / 2) + 1
	var/hy = round(vs[2] / 2) + 1
	var/list/ground = list()
	var/list/top = list()
	for (var/list/store in all_stores())
		for (var/key in store)
			var/image/I = store[key]
			var/turf/T = istype(I) ? get_turf(I.loc) : null
			if (!T || T.z != z || abs(T.x - x) > hx || abs(T.y - y) > hy || !I.alpha)
				continue
			var/mutable_appearance/MA = new (I)
			MA.plane = FLOAT_PLANE
			MA.layer = FLOAT_LAYER
			var/list/pile = I.layer < CYBER_LAYER_NODE ? ground : top
			if (!pile[T])
				pile[T] = list()
			pile[T] += MA
	// себя раннер видит не картинкой, а самим аватаром
	var/mutable_appearance/self = new (src)
	self.plane = FLOAT_PLANE
	self.layer = FLOAT_LAYER
	if (!top[loc])
		top[loc] = list()
	top[loc] += self
	. = list()
	for (var/turf/T in ground)
		. += list(list(T.x - x, T.y - y, ground[T], 1, null))
	for (var/turf/T in top)
		. += list(list(T.x - x, T.y - y, top[T], 2, null))


// ---------------------------------------------------------------------------
// Сам эффект
// ---------------------------------------------------------------------------
GLOBAL_LIST_EMPTY(cyber_psy_running)            // ckey -> /datum/cyber_psy

/datum/cyber_psy
	/// у кого перед глазами
	var/mob/watcher
	var/key
	var/list/fx = list()
	var/skip = 0
	var/pace = 1
	/// выбросило: быстрее и красным
	var/hard = FALSE
	/// рвётся Сеть (выход), а не мир (вход)
	var/leaving_web = FALSE
	var/torn = FALSE

/datum/cyber_psy/New(mob/M, list/sight, leaving_web, hard)
	..()
	watcher = M
	key = M.ckey
	src.leaving_web = leaving_web
	src.hard = hard
	pace = leaving_web ? (hard ? CYBER_PSY_OUT_HARD : CYBER_PSY_OUT) : CYBER_PSY_IN
	skip = leaving_web ? CYBER_PSY_OUT_SKIP : 0
	var/datum/cyber_psy/old = GLOB.cyber_psy_running[key]
	if (old)
		qdel(old)
	GLOB.cyber_psy_running[key] = src
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		M.AddRenderer(path)
	lay_sight(sight)
	lay_maps()
	lay_slabs()
	set_filters()
	set_output()
	shake_scene()
	for (var/t in list(4, 11, CYBER_PSY_CRACK, 28, CYBER_PSY_BURST))
		if (t >= skip)
			addtimer(new Callback(src, PROC_REF(hit), t), at(t))
	addtimer(new Callback(src, PROC_REF(tear_off)), at(CYBER_PSY_END))
	QDEL_IN(src, at(CYBER_PSY_SETTLED))

/datum/cyber_psy/Destroy()
	if (GLOB.cyber_psy_running[key] == src)
		GLOB.cyber_psy_running -= key
	drop(fx)
	if (watcher?.client && length(watcher.path_renderer_map))
		var/atom/movable/renderer/scene = watcher.GetRenderer(/atom/movable/renderer/scene_group)
		if (scene)
			scene.filters -= "cyber_psy_swirl"
			scene.filters -= "cyber_psy_glitch"
		for (var/path in typesof(/atom/movable/renderer/cyber_psy))
			watcher.RemoveRenderer(path)
	watcher = null
	return ..()

/// Момент раскадровки в настоящем времени, в десятых секунды от начала.
/datum/cyber_psy/proc/at(t)
	return max(0, (t - skip) * pace)

/datum/cyber_psy/proc/add(obj/screen/F, plane, layer)
	F.plane = plane
	F.layer = layer
	fx += F
	watcher.client.screen += F

/datum/cyber_psy/proc/drop(list/what)
	for (var/obj/screen/S in what.Copy())
		if (watcher?.client)
			watcher.client.screen -= S
		fx -= S
		qdel(S)

/// Обломки больше не нужны, но карты помех ещё держат дрожь новой картинки.
/datum/cyber_psy/proc/tear_off()
	if (QDELETED(src) || !watcher?.client)
		return
	torn = TRUE
	var/list/rest = list()
	for (var/obj/screen/S in fx)
		if (S.plane != CYBER_PLANE_PSY + 1 && S.plane != CYBER_PLANE_PSY + 3)
			rest += S
	drop(rest)
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		if (path != /atom/movable/renderer/cyber_psy/swirl && path != /atom/movable/renderer/cyber_psy/glitch)
			watcher.RemoveRenderer(path)

/datum/cyber_psy/proc/lay_sight(list/sight)
	var/obj/screen/cyber_fx/back = new
	if (leaving_web)
		back.solid(3 / 255, 6 / 255, 12 / 255)
	else
		back.solid(0.015, 0.02, 0.03)
	back.transform = matrix(80, 0, 0, 0, 80, 0)
	add(back, CYBER_PLANE_PSY, 0)
	for (var/list/tile in sight)
		var/obj/screen/cyber_fx/F = new
		F.icon = null
		F.screen_loc = "CENTER:[tile[1] * 32],CENTER:[tile[2] * 32]"
		F.overlays = tile[3]
		if (tile[5])
			F.color = tile[5]
		add(F, CYBER_PLANE_PSY, tile[4])

/datum/cyber_psy/proc/lay_maps()
	var/list/vs = cyber_view_size(watcher.client)
	var/list/planes = list("swirl" = CYBER_PLANE_PSY + 1, "melt" = CYBER_PLANE_PSY + 2, "glitch" = CYBER_PLANE_PSY + 3)
	for (var/state in planes)
		var/obj/screen/cyber_fx/F = new
		F.icon = CYBER_PSY_ICON
		F.icon_state = state
		if (state == "swirl")
			F.appearance_flags = NO_CLIENT_COLOR          // плавная карта: без зубцов
		cyber_center(F, CYBER_PSY_W, CYBER_PSY_H)
		F.transform = matrix(vs[1] * 32 / CYBER_PSY_W * 1.04, 0, 0, 0, vs[2] * 32 / CYBER_PSY_H * 1.04, 0)
		add(F, planes[state], 1)

/// Где пласт и какого он цвета, когда уехал на dx, dy от своего места (sx, sy).
/datum/cyber_psy/proc/slab_matrix(sx, sy, length, width)
	var/matrix/M = matrix(length / 32, 0, 0, 0, width / 32, 0)
	M.Turn(-CYBER_SLAB_TILT)
	M.Translate(sx, sy)
	return M

/datum/cyber_psy/proc/slab_color(dx, dy)
	return list(0, 0, 0, 0, 0, 0, 0, 0, 0,
		128 / 255 + clamp(-dx / CYBER_SLAB_REACH, -1, 1) * 127 / 255,
		128 / 255 + clamp(dy / CYBER_SLAB_REACH, -1, 1) * 127 / 255,
		128 / 255)

/datum/cyber_psy/proc/lay_slabs()
	var/list/vs = cyber_view_size(watcher.client)
	var/w = vs[1] * 32
	var/h = vs[2] * 32
	// пока картинка цела, карту закрывает один ровный лист
	var/obj/screen/cyber_fx/whole = new
	whole.color = slab_color(0, 0)
	whole.transform = matrix(w / 16, 0, 0, 0, h / 16, 0)
	animate(whole, time = at(CYBER_PSY_CRACK))
	animate(alpha = 0, time = 0)
	add(whole, CYBER_PLANE_PSY + 4, 2)
	var/ax = cos(CYBER_SLAB_TILT)
	var/ay = sin(CYBER_SLAB_TILT)
	var/count = ceil((w * ay + h * ax) / 2 / CYBER_SLAB_WIDTH) + 1
	// насколько разъехались: срыв, пауза, срыв -- и разлёт
	var/list/steps = list(list(20, 0.07), list(26, 0.10), list(27, 0.18), list(33, 0.26), list(35, 0.45), list(41, 3.2))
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
		var/was = CYBER_PSY_CRACK - 1
		animate(F, time = at(was))
		for (var/list/step in steps)
			var/s = step[2]
			var/along = speed * s * 330
			var/apart = k * s * (34 + min(s, 1) * 60)
			var/dx = ax * along - ay * apart
			var/dy = ay * along + ax * apart
			animate(transform = slab_matrix(sx + dx, sy + dy, w * 1.2, width), color = slab_color(dx, dy), time = at(step[1]) - at(was), easing = s > 1 ? (QUAD_EASING | EASE_IN) : LINEAR_EASING)
			was = step[1]
		add(F, CYBER_PLANE_PSY + 4, 1)

/// Раскадровка силы одного фильтра: list(list(момент, сила), ...).
/datum/cyber_psy/proc/play(flt, list/keys)
	if (!flt)
		return
	var/start = 1
	while (start < length(keys) && at(keys[start + 1][1]) <= 0)        // пропущенное начало
		start++
	var/was = at(keys[start][1])
	animate(flt, size = keys[start][2], time = was, flags = ANIMATION_PARALLEL)     // у объекта несколько таких фильтров
	for (var/i = start + 1 to length(keys))
		var/now = at(keys[i][1])
		animate(size = keys[i][2], time = now - was)
		was = now

/datum/cyber_psy/proc/set_filters()
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	if (!R)
		return
	if (leaving_web)
		R.filters += filter(type = "bloom", size = 2, offset = 1, alpha = 110)     // Сеть светится, снимок тоже должен
	R.filters += filter(name = "swirl", type = "displace", render_source = "*cyber_psy_swirl", size = 1)
	R.filters += filter(name = "melt", type = "displace", render_source = "*cyber_psy_melt", size = 1)
	R.filters += filter(name = "glitch", type = "displace", render_source = "*cyber_psy_glitch", size = 1)
	R.filters += filter(name = "slabs", type = "displace", render_source = "*cyber_psy_slabs", size = CYBER_SLAB_REACH)
	R.filters += filter(name = "holes", type = "alpha", render_source = "*cyber_psy_slabs")
	play(R.filters["swirl"], list(list(4, 0), list(12, 12), list(20, 34), list(28, 62), list(34, 85), list(42, 110)))
	play(R.filters["melt"], list(list(14, 0), list(24, 90), list(34, 230), list(42, 250)))
	play(R.filters["glitch"], list(list(3, 0), list(3.5, 75), list(5, 0), list(10, 0), list(10.5, 65), list(12, 5), list(19, 14), list(20, 140), list(22, 22), list(27, 30), list(28, 120), list(30, 40), list(34, 150), list(42, 70)))

/// Красный, зелёный и синий разъезжаются каждый в свою сторону; контуры ложатся поверх.
/datum/cyber_psy/proc/set_output()
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	if (!R)
		return
	var/plane = CYBER_PLANE_PSY + 6
	// зелёная копия первой: она же даёт непрозрачность, пустоты в ней -- окна в то, что под картинкой
	var/rest = hard ? 0.55 : 1                                // выброшенному остаётся красное
	var/list/tints = list(
		list(0, 0, 0, 0, rest, 0, 0, 0, 0, 0, 0, 0),
		list(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0, 0, 0, rest, 0, 0, 0))
	var/list/side = list(0, 1, -0.8)
	// момент, насколько разошлись глаза, сколько осталось от самой картинки
	var/list/keys = list(list(3, 0, 1), list(3.5, 12, 1), list(5, 0, 1), list(12, 9, 1), list(20, 38, 1), list(28, 84, 0.7), list(34, 125, 0.45), list(42, 210, 0.3))
	for (var/i = 1 to 3)
		var/obj/screen/cyber_psy_copy/F = new
		F.screen_loc = R.screen_loc
		F.render_source = "*cyber_psy"
		F.blend_mode = i == 1 ? BLEND_OVERLAY : BLEND_ADD
		F.color = tints[i]
		var/was = -1
		for (var/list/key in keys)
			var/now = at(key[1])
			if (now <= 0)
				continue
			var/off = key[2] * side[i]
			var/list/tint = tints[i]
			tint = tint.Copy()
			for (var/n = 1 to length(tint))
				tint[n] *= key[3]
			if (was < 0)
				animate(F, transform = matrix(1, 0, off, 0, 1, off * 0.2), color = tint, time = now)     // pixel_x у копии плоскости не действует
			else
				animate(transform = matrix(1, 0, off, 0, 1, off * 0.2), color = tint, time = now - was, easing = SINE_EASING)
			was = now
		add(F, plane, i)
	// контур: картинка минус она же со сдвигом на два пикселя
	for (var/i = 1 to 2)
		var/obj/screen/cyber_psy_copy/E = new
		E.screen_loc = R.screen_loc
		E.render_source = "*cyber_psy"
		if (i == 2)
			E.blend_mode = BLEND_SUBTRACT
			E.transform = matrix(1, 0, 2, 0, 1, -2)
		add(E, CYBER_PLANE_PSY + 5, i)
	var/list/hot = list(1.6, 0.2, 0.5, 2.9, 0.4, 0.9, 0.7, 0.1, 0.2, 0, 0, 0)
	var/list/cold = hard ? hot : list(0.2, 1.4, 1.6, 0.3, 2.6, 2.9, 0.1, 0.6, 0.7, 0, 0, 0)
	var/obj/screen/cyber_psy_copy/L = new
	L.screen_loc = R.screen_loc
	L.render_source = "*cyber_psy_edges"
	L.blend_mode = BLEND_ADD
	L.color = cold
	L.alpha = 0
	animate(L, time = at(CYBER_PSY_CRACK))
	animate(alpha = 90, time = 4 * pace)
	animate(alpha = 150, color = hot, time = 4 * pace)
	animate(alpha = 200, color = cold, time = 3 * pace)
	animate(alpha = 255, color = hot, time = 3 * pace)
	animate(color = cold, time = 4 * pace)
	add(L, plane, 4)
	// удар: негатив на миг; последние пласты гаснут
	var/atom/movable/renderer/O = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/out)
	if (!O?.relay)
		return
	var/list/plain = list(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	var/list/negative = list(-1, 0, 0, 0, -1, 0, 0, 0, -1, 1, 1, 1)
	O.relay.color = plain
	animate(O.relay, time = at(CYBER_PSY_CRACK))
	animate(color = negative, time = 0)
	animate(time = 1)
	animate(color = plain, time = 0)
	animate(time = at(CYBER_PSY_BURST) - at(CYBER_PSY_CRACK) - 1)
	animate(color = negative, time = 0)
	animate(time = 1)
	animate(color = plain, time = 0)
	animate(time = max(0, at(CYBER_PSY_END) - at(CYBER_PSY_BURST) - 3))
	animate(alpha = 0, time = 2)

/// Под обломками всё собрано из тех же помех и успокаивается, когда они разлетелись.
/datum/cyber_psy/proc/shake_scene()
	var/atom/movable/renderer/scene = watcher.GetRenderer(/atom/movable/renderer/scene_group)
	if (!scene)
		return
	scene.filters += filter(name = "cyber_psy_swirl", type = "displace", render_source = "*cyber_psy_swirl", size = 110)
	scene.filters += filter(name = "cyber_psy_glitch", type = "displace", render_source = "*cyber_psy_glitch", size = 90)
	play(scene.filters["cyber_psy_swirl"], list(list(CYBER_PSY_BURST, 110), list(48, 0)))
	play(scene.filters["cyber_psy_glitch"], list(list(CYBER_PSY_BURST, 90), list(42, 45), list(45, 4), list(47, 22), list(50, 0)))

/datum/cyber_psy/proc/hit(t)
	if (QDELETED(src) || !watcher?.client)
		return
	switch (t)
		if (CYBER_PSY_CRACK)
			sound_to(watcher, sound('sound/effects/Glassbr1.ogg', volume = 30, frequency = 0.5))
			sound_to(watcher, sound('sound/effects/EMPulse.ogg', volume = 30, frequency = 0.5))
		if (CYBER_PSY_BURST)
			sound_to(watcher, sound('sound/effects/Glassbr3.ogg', volume = 40, frequency = 0.6))
			if (!leaving_web)
				sound_to(watcher, sound('sound/effects/phasein.ogg', volume = 40, frequency = 0.6))
		else
			sound_to(watcher, sound('sound/effects/sparks1.ogg', volume = 18, frequency = 0.5))


// ---------------------------------------------------------------------------
// Вход
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// сколько длится вход на этот раз
	var/loading_time = CYBER_LOAD_QUICK
	/// объекты экрана входа: пока они есть, раннера не трогают
	var/list/loading_fx
	var/datum/cyber_psy/entry_psy

/// Есть ли глаза, перед которыми разъезжаться картинке.
/mob/observer/cyberspace/proc/has_eyes()
	return TRUE

/mob/observer/cyberspace/ai/has_eyes()
	return FALSE

/mob/observer/cyberspace/digital/has_eyes()
	return FALSE

/mob/observer/cyberspace/proc/loading_screen()
	if (!client)
		return
	end_loading(FALSE)
	if (has_eyes() && length(path_renderer_map))
		entry_psy = new (src, psy_world(), FALSE, FALSE)
		loading_fx = entry_psy.fx
		loading_time = entry_psy.at(CYBER_PSY_END)
	else
		loading_time = CYBER_LOAD_QUICK
		var/obj/screen/cyber_fx/back = new
		back.solid(0.01, 0.015, 0.02)
		back.screen_loc = "WEST,SOUTH to EAST,NORTH"
		back.layer = HUD_ABOVE_ITEM_LAYER + 2
		loading_fx = list(back)
		client.screen += back
	addtimer(new Callback(src, PROC_REF(end_loading), TRUE), loading_time)

/// finished -- вход доигран, можно смотреть; иначе убрать всё сразу.
/mob/observer/cyberspace/proc/end_loading(finished)
	if (finished && !loading_fx)
		return
	if (entry_psy)
		loading_fx = null
		if (!finished)
			QDEL_NULL(entry_psy)
		entry_psy = null                          // доиграет и уберёт себя сам
		return
	if (client)
		for (var/obj/screen/S in loading_fx)
			client.screen -= S
	QDEL_NULL_LIST(loading_fx)
	if (finished && client && !leaving)
		cyber_jack_in_fx(client)


// ---------------------------------------------------------------------------
// Выход (jack_out): раннер уже снова в теле
// ---------------------------------------------------------------------------
/// sight -- последнее, что он видел в Сети (psy_sight()); без снимка -- прежний короткий переход.
/proc/cyber_tear_out(mob/M, list/sight, hard)
	if (!M?.client)
		return
	if (!length(sight) || !length(M.path_renderer_map))
		cyber_jack_out_fx(M.client, hard)
		return
	new /datum/cyber_psy(M, sight, TRUE, hard)

#undef CYBER_PSY_ICON
#undef CYBER_PSY_W
#undef CYBER_PSY_H
#undef CYBER_PSY_CRACK
#undef CYBER_PSY_BURST
#undef CYBER_PSY_END
#undef CYBER_PSY_SETTLED
#undef CYBER_PSY_IN
#undef CYBER_PSY_OUT
#undef CYBER_PSY_OUT_HARD
#undef CYBER_PSY_OUT_SKIP
#undef CYBER_LOAD_QUICK
#undef CYBER_SLAB_REACH
#undef CYBER_SLAB_TILT
#undef CYBER_SLAB_WIDTH
