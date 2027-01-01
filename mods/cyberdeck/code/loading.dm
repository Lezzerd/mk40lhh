// ---------------------------------------------------------------------------
// ВХОД В СЕТЬ. Первый раз за раунд человека оцифровывают, и это видно: то, на что он смотрел, рассыпается на блоки,
// блоки гаснут и складываются рядами, как на карте дефрагментации; из рядов собирается срез мозга, его проходит
// строка сканера; срез схлопывается в точку, из неё открывается Сеть.
//   Показывается ОДИН раз за раунд на игрока (cyber_digitised), дальше -- переход в секунду.
//   Палитра: холодная, почти чёрно-белая. Красное -- только сбойные сектора. Без шуток и логотипов.
// Вся анимация -- у клиента: сервер задаёт её один раз. Время -- в десятых секунды от начала.
// ---------------------------------------------------------------------------
#define CYBER_SCAN_ICON      'mods/cyberdeck/icons/cyber_scan.dmi'   // 192x160: scan (20 кадров), whole, bad
#define CYBER_LOADING_LAYER  (HUD_ABOVE_ITEM_LAYER + 2)
#define CYBER_LOAD_QUICK     10
#define CYBER_LOAD_TEXT      "#9fb9c0"
#define CYBER_LOAD_BAD       "#c8323c"
#define CYBER_LOAD_STACK     28      // блоки сложены в ряды
#define CYBER_LOAD_SCAN      40      // блоки сложились в срез, пошёл сканер
#define CYBER_LOAD_FALL      60      // срез падает в точку
#define CYBER_LOAD_COLS      26
#define CYBER_LOAD_CELL      14

/// ckey тех, кто это уже видел
GLOBAL_LIST_EMPTY(cyber_digitised)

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

/mob/observer/cyberspace
	/// сколько длится вход на этот раз
	var/loading_time = CYBER_LOAD_QUICK
	var/list/loading_fx                       // объекты экрана загрузки: пока они есть, раннера не трогают
	var/obj/screen/cyber_fx/text/loading_text
	var/obj/screen/cyber_fx/loading_brain
	var/loading_count = 0

/// Есть ли что оцифровывать.
/mob/observer/cyberspace/proc/has_brain()
	return TRUE

/mob/observer/cyberspace/ai/has_brain()
	return FALSE

/mob/observer/cyberspace/digital/has_brain()
	return FALSE

/mob/observer/cyberspace/proc/loading_add(obj/screen/cyber_fx/F, layer_add)
	F.layer = CYBER_LOADING_LAYER + layer_add
	loading_fx += F
	client.screen += F
	return F

/mob/observer/cyberspace/proc/loading_screen()
	if (!client)
		return
	end_loading(FALSE)
	loading_fx = list()
	var/first = has_brain() && !(ckey in GLOB.cyber_digitised)
	loading_time = first ? CYBER_LOADING_TIME : CYBER_LOAD_QUICK
	var/obj/screen/cyber_fx/back = new
	back.solid(0.01, 0.015, 0.02)
	back.screen_loc = "WEST,SOUTH to EAST,NORTH"
	loading_add(back, 0)
	addtimer(new Callback(src, PROC_REF(end_loading), TRUE), loading_time)
	if (!first)
		return
	GLOB.cyber_digitised += ckey
	loading_blocks()
	loading_text = new
	loading_text.screen_loc = "CENTER-6,SOUTH:10"
	loading_text.maptext_width = 416
	loading_text.maptext_height = 30
	loading_add(loading_text, 0.5)
	loading_count = 0
	for (var/t = 2 to CYBER_LOAD_FALL step 2)
		addtimer(new Callback(src, PROC_REF(loading_step), t), t)
	addtimer(new Callback(src, PROC_REF(loading_scan)), CYBER_LOAD_SCAN)
	addtimer(new Callback(src, PROC_REF(loading_fall)), CYBER_LOAD_FALL)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 20, frequency = 0.5))

/// Один тайл того, что человек видел: копия пола и всего, что на нём, поверх экрана.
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

/// Места клеток среза: эллипс с бороздой посередине, пиксели от центра экрана.
/mob/observer/cyberspace/proc/loading_cells()
	var/static/list/cells
	if (!cells)
		cells = list()
		for (var/y = 6 to -6 step -1)
			for (var/x = -7 to 7)
				if ((x / 7.4) ** 2 + (y / 6.4) ** 2 <= 1 && (x || abs(y) <= 1))
					cells += list(list(x * 24, y * 24))
	return cells

/mob/observer/cyberspace/proc/loading_blocks()
	var/turf/C = get_turf(body) || loc
	var/list/vs = cyber_view_size(client)
	var/hx = round((vs[1] - 1) / 2)
	var/hy = round((vs[2] - 1) / 2)
	var/list/seen = list()
	for (var/turf/T in view(max(hx, hy), C))
		seen[T] = TRUE
	var/list/spots = list()
	for (var/dx = -hx to hx)
		for (var/dy = -hy to hy)
			spots += list(list(dx, dy))
	spots = shuffle(spots)
	var/list/cells = loading_cells()
	var/count = length(spots)
	var/list/plain = list(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	var/list/cold = list(0.10, 0.14, 0.16, 0.22, 0.30, 0.33, 0.05, 0.07, 0.08, 0.03, 0.05, 0.06)
	for (var/i = 1 to count)
		var/dx = spots[i][1]
		var/dy = spots[i][2]
		var/turf/T = locate(C.x + dx, C.y + dy, C.z)
		var/obj/screen/cyber_fx/F = new
		F.screen_loc = "CENTER:[dx * 32],CENTER:[dy * 32]"
		if (T && seen[T])
			F.icon = null
			F.overlays = loading_snapshot(T)
			F.color = plain
		else
			F.solid(0, 0, 0)
		loading_add(F, 0.1 + i * 0.0005)
		var/bad = prob(4)
		var/list/flat = bad ? list(0, 0, 0, 0, 0, 0, 0, 0, 0, 0.72, 0.16, 0.2) : list(0, 0, 0, 0, 0, 0, 0, 0, 0, 0.30 + rand() * 0.2, 0.40 + rand() * 0.2, 0.44 + rand() * 0.2)
		var/wait = 3 + round(15 * i / count)
		var/col = (i - 1) % CYBER_LOAD_COLS
		var/row = round((i - 1) / CYBER_LOAD_COLS)
		var/tx = (col - (CYBER_LOAD_COLS - 1) / 2) * CYBER_LOAD_CELL - dx * 32
		var/ty = (round(count / CYBER_LOAD_COLS) / 2 - row) * CYBER_LOAD_CELL - dy * 32
		animate(F, time = wait)
		animate(color = cold, transform = matrix(0.9, 0, 0, 0, 0.9, 0), time = 2)
		animate(transform = matrix(0.38, 0, tx, 0, 0.38, ty), color = flat, time = 7, easing = CUBIC_EASING | EASE_OUT)
		if (bad)                                   // нечитаемый: дёргается в своей ячейке
			animate(transform = matrix(0.38, 0, tx + rand(-9, 9), 0, 0.38, ty), time = 1)
			animate(transform = matrix(0.38, 0, tx, 0, 0.38, ty), time = 1)
			wait += 2
		animate(time = max(1, CYBER_LOAD_STACK - wait - 9 + rand(0, 3)))
		if (i > length(cells))
			animate(alpha = 0, time = 3)
			continue
		var/list/cell = cells[i]
		animate(transform = matrix(0.7, 0, cell[1] - dx * 32, 0, 0.7, cell[2] - dy * 32), time = 7, easing = CUBIC_EASING | EASE_IN)
		// строка сканера идёт сверху вниз и забирает их
		animate(time = 4 + round((144 - cell[2]) / 16))
		animate(alpha = 0, time = 2)

/mob/observer/cyberspace/proc/loading_hex()
	return "0x[uppertext(copytext(md5("[rand()][world.time]"), 1, 5))]:[uppertext(copytext(md5("[rand()]"), 1, 5))]"

/// Адреса и счётчик. Иногда он идёт назад: прочитанное пришлось перечитать.
/mob/observer/cyberspace/proc/loading_step(t)
	if (!loading_text)
		return
	var/goal = round(4096 * t / CYBER_LOAD_FALL)
	loading_count = prob(16) ? max(0, loading_count - rand(40, 260)) : clamp(goal + rand(-30, 30), loading_count, 4096)
	var/bad = prob(12)
	var/line = bad ? "[loading_hex()]  READ ERROR" : (t < CYBER_LOAD_SCAN ? "[loading_hex()] &gt; [loading_hex()]" : loading_hex())
	loading_text.maptext = "<center>[cyber_mt(line, bad ? CYBER_LOAD_BAD : "#5f747a", 6)]<br>[cyber_mt("[loading_count] / 4096", CYBER_LOAD_TEXT, 7)]</center>"
	if (t % 4 == 0)
		sound_to(src, sound(pick('sound/machines/keyboard/keystroke1.ogg', 'sound/machines/keyboard/keystroke2.ogg', 'sound/machines/keyboard/keystroke3.ogg'), volume = 12, frequency = 0.6))
	if (bad)
		sound_to(src, sound('sound/effects/sparks1.ogg', volume = 10))

/mob/observer/cyberspace/proc/loading_scan()
	if (!client || !loading_text)
		return
	loading_brain = new
	loading_brain.icon = CYBER_SCAN_ICON
	loading_brain.icon_state = "scan"
	cyber_center(loading_brain, 192, 160)
	loading_brain.transform = matrix(2, 0, 0, 0, 2, 0)
	loading_add(loading_brain, 0.3)
	var/obj/screen/cyber_fx/B = new
	B.icon = CYBER_SCAN_ICON
	B.icon_state = "bad"
	cyber_center(B, 192, 160)
	B.transform = matrix(2, 0, 0, 0, 2, 0)
	B.alpha = 0
	loading_add(B, 0.31)
	animate(B, time = 10)
	animate(alpha = 230, time = 1)
	animate(time = CYBER_LOAD_FALL - CYBER_LOAD_SCAN - 12)
	animate(alpha = 0, time = 1)
	sound_to(src, sound('sound/machines/sensors/newcontact.ogg', volume = 15, frequency = 0.5))

/mob/observer/cyberspace/proc/loading_fall()
	if (!client || !loading_brain)
		return
	loading_brain.icon_state = "whole"
	animate(loading_brain, transform = matrix(2.2, 0, 0, 0, 1.9, 0), time = 2)
	animate(transform = matrix(0.02, 0, 0, 0, 0.02, 0), time = 5, easing = CUBIC_EASING | EASE_IN)
	if (loading_text)
		loading_text.maptext = "<center><br>[cyber_mt("4096 / 4096", CYBER_LOAD_TEXT, 7)]</center>"
		animate(loading_text, alpha = 0, time = 5)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 30))

/// Убрать экран загрузки; with_shutters -- открыть Веб.
/mob/observer/cyberspace/proc/end_loading(with_shutters)
	if (with_shutters && !loading_fx)
		return
	if (client)
		for (var/obj/screen/S in loading_fx)
			client.screen -= S
	QDEL_NULL_LIST(loading_fx)
	loading_text = null
	loading_brain = null
	if (with_shutters && client && !leaving)
		cyber_jack_in_fx(client)

#undef CYBER_SCAN_ICON
#undef CYBER_LOADING_LAYER
#undef CYBER_LOAD_QUICK
#undef CYBER_LOAD_TEXT
#undef CYBER_LOAD_BAD
#undef CYBER_LOAD_STACK
#undef CYBER_LOAD_SCAN
#undef CYBER_LOAD_FALL
#undef CYBER_LOAD_COLS
#undef CYBER_LOAD_CELL
