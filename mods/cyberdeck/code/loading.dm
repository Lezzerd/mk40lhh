// ---------------------------------------------------------------------------
// ВХОД В СЕТЬ И ВЫХОД ИЗ НЕЁ: оцифровка сознания. Картинка перед глазами плывёт и выцветает, рвётся по извилинам,
// у трещин грубеет в клетки, клетки становятся символами, а из символов собирается новая. При КАЖДОМ переходе.
//   Вход: рассыпается мир, под ним Сеть. Выход: рассыпается Сеть, под ней настоящий мир. Это один эффект,
//   /datum/cyber_psy: разница только в снимке и в скорости. У выброшенного он быстрее и тускло-красный.
//   Без вспышек, негатива и скачков: это одно непрерывное движение. Так и держать, мигание опасно для людей.
//   Как сделано. Движение посчитано заранее: 32 кадра карт в icons/cyber_psy.dmi.
//     flow_N -- карта смещения (красный -- сдвиг по x, зелёный -- по y, 128 -- на месте), одна и для снимка, и для
//               живой сцены под ним: новая картинка собирается из тех же клеток;
//     old_N  -- где ещё видна старая картинка;  sym_N -- где символы;  остальное -- дыра, сквозь неё живая сцена.
//   Символы (cyber_psy_glyphs.dmi) -- это маска: красит их сам снимок, поэтому в них ещё угадывается комната.
//   Вся анимация -- у клиента, сервер задаёт её один раз. Раскадровка размечена от 0 до 36, в настоящее время её
//   переводит at(): skip -- сколько пропустить с начала, pace -- во сколько раз быстрее.
//   У ИИ и энграммы глаз нет, им -- короткий переход со шторками.
// ---------------------------------------------------------------------------
#define CYBER_PSY_ICON       'mods/cyberdeck/icons/cyber_psy.dmi'           // 304x240, полразмера экрана 19x15
#define CYBER_PSY_GLYPHS     'mods/cyberdeck/icons/cyber_psy_glyphs.dmi'    // четыре четверти по 304x240, клетка символа 8x8
#define CYBER_PSY_W          304
#define CYBER_PSY_H          240
#define CYBER_PSY_FRAMES     32
#define CYBER_PSY_REACH      160     // сдвиг при полном красном или зелёном, в пикселях
#define CYBER_PSY_END        36
#define CYBER_PSY_IN         0.90    // вход: 3,2 с
#define CYBER_PSY_OUT        0.66    // выход: 2,2 с
#define CYBER_PSY_OUT_HARD   0.50    // выбросило: 1,7 с
#define CYBER_PSY_OUT_SKIP   3       // на выходе раскачиваться некогда
#define CYBER_LOAD_QUICK     10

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
// Плоскости. На экран попадают старая картинка, подложка символов и сами символы, остальные -- заготовки для них
// ---------------------------------------------------------------------------
/// Снимок, уже сдвинутый картой.
/atom/movable/renderer/cyber_psy
	name = "Cyberspace Entry Sight"
	group = RENDER_GROUP_NONE
	plane = CYBER_PLANE_PSY
	render_target_name = "*cyber_psy"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/atom/movable/renderer/cyber_psy/flow
	name = "Cyberspace Entry Flow"
	plane = CYBER_PLANE_PSY + 1
	render_target_name = "*cyber_psy_flow"

/atom/movable/renderer/cyber_psy/mask
	name = "Cyberspace Entry Mask"
	plane = CYBER_PLANE_PSY + 2
	render_target_name = "*cyber_psy_mask"

/// Тот же снимок, но красный, зелёный и синий чуть разошлись.
/atom/movable/renderer/cyber_psy/split
	name = "Cyberspace Entry Split"
	plane = CYBER_PLANE_PSY + 3
	render_target_name = "*cyber_psy_split"

/atom/movable/renderer/cyber_psy/glyphs
	name = "Cyberspace Entry Glyphs"
	plane = CYBER_PLANE_PSY + 4
	render_target_name = "*cyber_psy_glyphs"

/atom/movable/renderer/cyber_psy/fading
	name = "Cyberspace Entry Fading Sight"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 5
	render_target_name = "*cyber_psy_fading"

/// Тёмная подложка символов; она же -- маска, по которой их вырезают.
/atom/movable/renderer/cyber_psy/cells
	name = "Cyberspace Entry Cells"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 6
	render_target_name = "*cyber_psy_cells"

/atom/movable/renderer/cyber_psy/symbols
	name = "Cyberspace Entry Symbols"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 7
	render_target_name = "*cyber_psy_symbols"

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
	var/hx = round(vs[1] / 2)          // ни тайла больше: предмет за краем экрана раздвинул бы карту
	var/hy = round(vs[2] / 2)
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
	/// выбросило: быстрее и тускло-красным
	var/hard = FALSE
	/// рассыпается Сеть (выход), а не мир (вход)
	var/leaving_web = FALSE
	/// во сколько раз карты растянуты до экрана этого клиента
	var/stretch_x = 2
	var/stretch_y = 2
	var/reach = CYBER_PSY_REACH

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
	var/list/vs = cyber_view_size(M.client)
	stretch_x = vs[1] * 32 / CYBER_PSY_W
	stretch_y = vs[2] * 32 / CYBER_PSY_H
	reach = CYBER_PSY_REACH * stretch_x / 2
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		M.AddRenderer(path)
	lay_sight(sight)
	lay_map("flow", CYBER_PLANE_PSY + 1)
	lay_map("old", CYBER_PLANE_PSY + 2)
	var/obj/screen/cyber_fx/cells = lay_map("sym", CYBER_PLANE_PSY + 6)
	cells.solid(0.008, 0.014, 0.018)
	lay_glyphs()
	set_filters()
	set_output()
	for (var/t in list(3, 12, 20, 29))
		addtimer(new Callback(src, PROC_REF(hit), t), at(t))
	QDEL_IN(src, at(CYBER_PSY_END))

/datum/cyber_psy/Destroy()
	if (GLOB.cyber_psy_running[key] == src)
		GLOB.cyber_psy_running -= key
	for (var/obj/screen/S in fx)
		if (watcher?.client)
			watcher.client.screen -= S
		qdel(S)
	fx.Cut()
	if (watcher?.client && length(watcher.path_renderer_map))
		var/atom/movable/renderer/scene = watcher.GetRenderer(/atom/movable/renderer/scene_group)
		if (scene)
			scene.filters -= "cyber_psy_flow"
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
	return F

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

/// Растянуть кусок (col, row) на его место в экране. Держится за угол, размер и место -- только transform: к тайлу из
/// screen_loc BYOND прибавляет всю иконку, сдвиг в пикселях не учитывает и раздвигает карту, если она не влезла.
/datum/cyber_psy/proc/span_fx(obj/screen/F, sx, sy, col = 0, row = 0)
	F.screen_loc = "WEST,SOUTH"
	F.transform = matrix(sx, 0, ((col + 0.5) * sx - 0.5) * CYBER_PSY_W, 0, sy, ((row + 0.5) * sy - 0.5) * CYBER_PSY_H)

/// Одна из трёх карт: 32 кадра подряд, все три идут в ногу.
/datum/cyber_psy/proc/lay_map(state, plane)
	var/obj/screen/cyber_fx/F = new
	F.icon = CYBER_PSY_ICON
	span_fx(F, stretch_x, stretch_y)
	var/step = CYBER_PSY_END / CYBER_PSY_FRAMES
	var/first = min(round(skip / step), CYBER_PSY_FRAMES - 1)
	F.icon_state = "[state]_[first]"
	animate(F, time = at((first + 1) * step))
	for (var/n = first + 1 to CYBER_PSY_FRAMES - 1)
		animate(icon_state = "[state]_[n]", time = step * pace)
	return add(F, plane, 1)

/datum/cyber_psy/proc/lay_glyphs()
	for (var/col = 0 to 1)
		for (var/row = 0 to 1)
			var/obj/screen/cyber_fx/F = new
			F.icon = CYBER_PSY_GLYPHS
			F.icon_state = "glyphs_[col]_[row]"
			span_fx(F, stretch_x / 2, stretch_y / 2, col, row)
			add(F, CYBER_PLANE_PSY + 4, 1)

/datum/cyber_psy/proc/set_filters()
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	if (R)
		if (leaving_web)
			R.filters += filter(type = "bloom", size = 2, offset = 1, alpha = 110)     // Сеть светится, снимок тоже должен
		R.filters += filter(name = "flow", type = "displace", render_source = "*cyber_psy_flow", size = 0)
		animate(R.filters["flow"], size = reach, time = at(skip + 5), easing = SINE_EASING)
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/fading)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_mask")
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/glyphs)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_cells")
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/symbols)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_glyphs")
	// живая сцена под снимком собирается из тех же клеток
	R = watcher.GetRenderer(/atom/movable/renderer/scene_group)
	if (R)
		R.filters += filter(name = "cyber_psy_flow", type = "displace", render_source = "*cyber_psy_flow", size = reach)

/// Матрица цвета: сколько осталось от своих красок, остальное -- пепел нужного оттенка.
/datum/cyber_psy/proc/ash(keep, gain = 1, lift = 0)
	var/list/tint = hard ? list(1.1, 0.72, 0.68) : list(0.8, 1, 0.97)
	var/list/weight = list(0.3, 0.59, 0.11)
	. = list()
	for (var/from = 1 to 3)
		for (var/to_color = 1 to 3)
			. += weight[from] * tint[to_color] * gain * (1 - keep) + (from == to_color ? keep : 0)
	for (var/to_color = 1 to 3)
		. += lift * tint[to_color]

/datum/cyber_psy/proc/copy_of(source, plane, layer)
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	var/obj/screen/cyber_psy_copy/F = new
	if (R)
		F.screen_loc = R.screen_loc
	F.render_source = source
	return add(F, plane, layer)

/datum/cyber_psy/proc/set_output()
	// красный, зелёный и синий чуть расходятся и сходятся обратно
	var/list/tints = list(
		list(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0),
		list(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0))
	var/list/side = list(0, 5, -5)
	for (var/i = 1 to 3)
		var/obj/screen/F = copy_of("*cyber_psy", CYBER_PLANE_PSY + 3, i)
		F.blend_mode = i == 1 ? BLEND_OVERLAY : BLEND_ADD
		F.color = tints[i]
		if (!side[i])
			continue
		animate(F, transform = matrix(1, 0, side[i], 0, 1, side[i] * 0.2), time = at(20), easing = SINE_EASING)     // pixel_x у копии плоскости не действует
		animate(time = at(26) - at(20))
		animate(transform = matrix(), time = at(CYBER_PSY_END) - at(26), easing = SINE_EASING)
	// старая картинка выцветает
	var/obj/screen/fading = copy_of("*cyber_psy_split", CYBER_PLANE_PSY + 5, 1)
	fading.color = list(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	animate(fading, color = ash(0.2), time = at(20), easing = SINE_EASING)
	// символы ярче того, из чего сделаны: от клетки остаются одни штрихи
	var/obj/screen/symbols = copy_of("*cyber_psy_split", CYBER_PLANE_PSY + 7, 1)
	symbols.color = ash(0, 1.9, 0.08)

/datum/cyber_psy/proc/hit(t)
	if (QDELETED(src) || !watcher?.client)
		return
	switch (t)
		if (3)
			sound_to(watcher, cyber_tone('sound/effects/EMPulse.ogg', volume = 25, frequency = 0.4))
		if (29)
			if (!leaving_web)
				sound_to(watcher, cyber_tone('sound/effects/phasein.ogg', volume = 35, frequency = 0.6))
		else
			sound_to(watcher, cyber_tone('sound/effects/sparks1.ogg', volume = 14, frequency = 0.4))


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
#undef CYBER_PSY_GLYPHS
#undef CYBER_PSY_W
#undef CYBER_PSY_H
#undef CYBER_PSY_FRAMES
#undef CYBER_PSY_REACH
#undef CYBER_PSY_END
#undef CYBER_PSY_IN
#undef CYBER_PSY_OUT
#undef CYBER_PSY_OUT_HARD
#undef CYBER_PSY_OUT_SKIP
#undef CYBER_LOAD_QUICK
