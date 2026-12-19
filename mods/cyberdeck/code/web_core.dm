// ---------------------------------------------------------------------------
// ЯДРО ВЕБА. Единственный синглтон, который знает правила Сети:
//  - где ICE (стены и усиленные стены; позже -- кольца вокруг значимых объектов);
//  - что проходимо и что видно (собственная линия зрения: ICE её режет);
//  - где лифты между палубами;
//  - где идут линии коммуникационного трафика.
// Ничего не хранится в мире: всё вычисляется по текущей карте, поэтому разрушенная
// стена сама перестаёт быть льдом, а Веб не нагружает карту.
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> время, до которого лёд "расплавлен" (под будущие скрипты-ледоколы)
	var/list/ice_melted = list()
	/// turf -> уровень льда (1-2): кольца вокруг объектов высокой значимости (расширение)
	var/list/guards = list()
	/// turf -> list(UP = turf, DOWN = turf): лифты, найденные при использовании
	var/list/pads = list()
	/// "z" -> результат build_lines()
	var/list/line_cache = list()
	var/list/line_busy = list()
	/// typepath машины -> /singleton/cyber_node или FALSE
	var/list/node_cache = list()
	/// area -> /singleton/cyber_channel или FALSE
	var/list/area_cache = list()


// ---------------------------------------------------------------------------
// ICE
// ---------------------------------------------------------------------------
/// 0 -- льда нет; 1 -- обычный (стена); 2 -- усиленный (укреплённая стена).
/singleton/cyber_web/proc/ice_level(turf/T)
	if (!T)
		return 0
	if (ice_melted[T] > world.time)
		return 0
	if (guards[T])
		return guards[T]
	if (istype(T, /turf/simulated/wall))
		var/turf/simulated/wall/W = T
		return W.reinf_material ? 2 : 1
	return 0


/// Вырастить кольцо льда (радиус r) вокруг объекта высокой значимости. Для будущих систем.
/singleton/cyber_web/proc/add_guard_ring(atom/center, radius, level = 2)
	var/turf/C = get_turf(center)
	if (!C)
		return
	for (var/turf/T in range(radius, C))
		if (T != C && !(T.density))
			guards[T] = level


/// Временно растопить лёд на тайле (для скриптов-ледоколов).
/singleton/cyber_web/proc/melt_ice(turf/T, duration)
	ice_melted[T] = world.time + duration


/// Может ли аватар находиться на тайле.
/singleton/cyber_web/proc/can_enter(turf/T)
	if (!T)
		return FALSE
	if (istype(T, /turf/space) || istype(T, /turf/simulated/open))
		return FALSE
	return !ice_level(T)


/// Ближайший проходимый тайл к T (сам T, затем кольца вокруг).
/singleton/cyber_web/proc/nearest_enterable(turf/T)
	if (can_enter(T))
		return T
	for (var/r = 1 to 3)
		for (var/turf/N in orange(r, T))
			if (N.z == T.z && can_enter(N))
				return N
	return null


// ---------------------------------------------------------------------------
// Линия зрения. Тайл виден, если по прямой (Брезенхэм) до него нет ЛЬДА.
// Сам ледяной тайл виден (его "лицо"), а то, что за ним -- нет.
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/compute_visible(turf/origin, range)
	var/list/vis = list()
	var/list/block_cache = list()
	var/ox = origin.x
	var/oy = origin.y
	var/oz = origin.z
	var/r2 = range * range + range
	for (var/dx = -range to range)
		for (var/dy = -range to range)
			if (dx * dx + dy * dy > r2)
				continue
			var/turf/T = locate(ox + dx, oy + dy, oz)
			if (T && line_clear(ox, oy, T.x, T.y, oz, block_cache))
				vis[T] = TRUE
	return vis


/singleton/cyber_web/proc/line_clear(ox, oy, tx, ty, z, list/block_cache)
	var/dx = abs(tx - ox)
	var/dy = abs(ty - oy)
	var/sx = (ox < tx) ? 1 : -1
	var/sy = (oy < ty) ? 1 : -1
	var/err = dx - dy
	var/x = ox
	var/y = oy
	while (TRUE)
		if (x == tx && y == ty)
			return TRUE
		var/e2 = 2 * err
		if (e2 > -dy)
			err -= dy
			x += sx
		if (e2 < dx)
			err += dx
			y += sy
		if (x == tx && y == ty)
			return TRUE
		var/turf/T = locate(x, y, z)
		if (!T)
			return FALSE
		var/blocked = block_cache[T]
		if (isnull(blocked))
			blocked = ice_level(T) ? TRUE : FALSE
			block_cache[T] = blocked
		if (blocked)
			return FALSE


// ---------------------------------------------------------------------------
// Лифты. Источники: лестницы и трапы мира + ранее использованные площадки.
// Лифт обнаруживается лениво, когда его тайл попадает в поле зрения.
// ---------------------------------------------------------------------------
/// Возвращает list(UP = turf, DOWN = turf) или null.
/singleton/cyber_web/proc/elevator_links(turf/T)
	var/list/L
	for (var/obj/structure/ladder/LD in T)
		if (LD.target_up)
			if (!L)
				L = list()
			L[UP] = get_turf(LD.target_up)
		if (LD.target_down)
			if (!L)
				L = list()
			L[DOWN] = get_turf(LD.target_down)
	for (var/obj/structure/stairs/S in T)
		var/turf/above = GetAbove(T)
		if (above)
			if (!L)
				L = list()
			L[UP] = get_step(above, S.dir)
	var/list/P = pads[T]
	if (P)
		if (!L)
			L = list()
		for (var/k in P)
			L[k] = P[k]
	return L


/// Запомнить площадку: из src_turf по направлению direction (UP/DOWN) попадаем в dest.
/singleton/cyber_web/proc/register_pad(turf/src_turf, direction, turf/dest)
	var/list/P = pads[src_turf]
	if (!P)
		P = list()
		pads[src_turf] = P
	P[direction] = dest


// ---------------------------------------------------------------------------
// Реестры
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/node_for(obj/machinery/M)
	var/key = M.type
	var/found = node_cache[key]
	if (!isnull(found))
		return found ? found : null
	var/singleton/cyber_node/best
	for (var/singleton/cyber_node/N in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_node))
		if (N.matches(M) && (!best || N.priority > best.priority))
			best = N
	node_cache[key] = best ? best : FALSE
	return best


/singleton/cyber_web/proc/channel_for(area/A)
	if (!A)
		return null
	var/found = area_cache[A]
	if (!isnull(found))
		return found ? found : null
	var/text = "[A.type]"
	for (var/singleton/cyber_channel/C in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel))
		for (var/prefix in C.area_prefixes)
			if (findtext(text, prefix) == 1)
				area_cache[A] = C
				return C
	area_cache[A] = FALSE
	return null


/// Индекс канала (для полос линий и пиксельного смещения).
/singleton/cyber_web/proc/channel_index(singleton/cyber_channel/C)
	var/i = 0
	for (var/singleton/cyber_channel/X in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel))
		i++
		if (X == C)
			return i
	return 0


// ---------------------------------------------------------------------------
// Линии коммуникационного трафика.
// Для палубы z: от "магистрали" (хаб телекомма, иначе центр палубы) по кратчайшим
// путям (BFS по проходимым тайлам) к якорю каждого отдела. Общие участки идут
// параллельными полосами разных цветов. Строится один раз на палубу.
// ---------------------------------------------------------------------------
/// Возвращает list("masks" = (turf -> (индекс канала -> маска направлений)), "origin" = turf)
/// или null, пока линии для палубы ещё строятся (первый запрос запускает фоновую генерацию,
/// чтобы не подвешивать вызывающего: BFS по палубе может уступать тик через CHECK_TICK).
/singleton/cyber_web/proc/lines_for(z)
	var/key = "[z]"
	if (!isnull(line_cache[key]))
		return line_cache[key] ? line_cache[key] : null
	if (!line_busy[key])
		line_busy[key] = TRUE
		spawn (0)
			generate_lines(z)
	return null


/singleton/cyber_web/proc/generate_lines(z)
	var/key = "[z]"
	var/list/result = build_lines(z)
	line_cache[key] = result ? result : FALSE
	line_busy -= key


/singleton/cyber_web/proc/build_lines(z)
	var/list/channels = GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel)
	var/list/walkable = list()
	var/list/by_channel = list()
	var/min_x = 255
	var/max_x = 0
	var/min_y = 255
	var/max_y = 0
	var/count = 0
	for (var/turf/T in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
		count++
		if (!(count % 3000))
			CHECK_TICK
		if (!can_enter(T))
			continue
		walkable[T] = TRUE
		min_x = min(min_x, T.x)
		max_x = max(max_x, T.x)
		min_y = min(min_y, T.y)
		max_y = max(max_y, T.y)
		var/singleton/cyber_channel/C = channel_for(T.loc)
		if (C)
			var/list/L = by_channel[C]
			if (!L)
				L = list()
				by_channel[C] = L
			L += T
	if (!length(walkable))
		return null

	// Магистраль: хаб телекомма на палубе или центр проходимой области
	var/target_x = (min_x + max_x) / 2
	var/target_y = (min_y + max_y) / 2
	for (var/obj/machinery/telecomms/hub/H as anything in SSmachines.get_machinery_of_type(/obj/machinery/telecomms/hub))
		if (H.z == z)
			target_x = H.x
			target_y = H.y
			break
	var/turf/origin = nearest_in(walkable, target_x, target_y)
	if (!origin)
		return null

	// BFS от магистрали
	var/list/parent = list()
	var/list/queue = list(origin)
	parent[origin] = origin
	var/head = 1
	while (head <= length(queue))
		var/turf/cur = queue[head]
		head++
		for (var/d in GLOB.cardinal)
			var/turf/nb = get_step(cur, d)
			if (nb && !parent[nb] && walkable[nb])
				parent[nb] = cur
				queue += nb
		if (!(head % 1500))
			CHECK_TICK

	// Пути к якорям отделов
	var/list/masks = list()
	var/idx = 0
	for (var/singleton/cyber_channel/C in channels)
		idx++
		var/list/tiles = by_channel[C]
		if (!length(tiles))
			continue
		var/sx = 0
		var/sy = 0
		for (var/turf/T in tiles)
			sx += T.x
			sy += T.y
		var/turf/anchor
		var/best = 1e9
		var/cx = sx / length(tiles)
		var/cy = sy / length(tiles)
		for (var/turf/T in tiles)
			if (!parent[T])
				continue
			var/dist = (T.x - cx) ** 2 + (T.y - cy) ** 2
			if (dist < best)
				best = dist
				anchor = T
		if (!anchor)
			continue
		var/turf/cur = anchor
		var/guard = 0
		while (cur != origin && guard < 4000)
			guard++
			var/turf/prev = parent[cur]
			if (!prev)
				break
			var/step_dir = get_dir(cur, prev)
			add_mask(masks, cur, idx, step_dir)
			add_mask(masks, prev, idx, reverse_direction(step_dir))
			cur = prev
	return list("masks" = masks, "origin" = origin)


/singleton/cyber_web/proc/add_mask(list/masks, turf/T, idx, step_dir)
	var/list/m = masks[T]
	if (!m)
		m = list()
		masks[T] = m
	m[idx] = m[idx] | step_dir


/singleton/cyber_web/proc/nearest_in(list/assoc, x, y)
	var/turf/best
	var/best_d = 1e9
	for (var/turf/T in assoc)
		var/d = (T.x - x) ** 2 + (T.y - y) ** 2
		if (d < best_d)
			best_d = d
			best = T
	return best
