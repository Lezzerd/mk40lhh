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
	// --- ОБЩЕЕ состояние Веба: его одинаково видят все раннеры ---
	/// obj -> list(начало, конец): раскрытые пингом узлы (пинг любого раннера виден всем)
	var/list/revealed = list()
	/// Активные магистрали связи и их индекс по тайлам (turf -> list(stream -> маска))
	var/list/streams = list()
	var/list/stream_index = list()
	/// Установленные прокси; area -> TRUE для отсеков под прокси APC
	var/list/proxies = list()
	var/list/proxied_areas = list()
	/// Подключённые к Вебу аватары
	var/list/runners = list()
	var/stream_loop = FALSE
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
/singleton/cyber_web/proc/node_for(obj/O)
	var/key = O.type
	var/found = node_cache[key]
	if (!isnull(found))
		return found ? found : null
	var/singleton/cyber_node/best
	for (var/singleton/cyber_node/N in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_node))
		if (N.matches(O) && (!best || N.priority > best.priority))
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
// ОБЩЕЕ СОСТОЯНИЕ. Раскрытие узлов, прокси, магистрали и список раннеров живут
// здесь, а не в аватаре: любой раннер видит то же, что и остальные.
// ---------------------------------------------------------------------------
/// Раскрыть узел на промежуток [start, end] (тики мирового времени).
/singleton/cyber_web/proc/reveal(obj/O, start, end)
	var/list/R = revealed[O]
	if (R)
		R[1] = min(R[1], start)
		R[2] = max(R[2], end)
	else
		revealed[O] = list(start, end)

/singleton/cyber_web/proc/is_revealed(obj/O)
	var/list/R = revealed[O]
	return R && world.time >= R[1] && world.time < R[2]

/// Конец показа узла, 0 если он не раскрыт.
/singleton/cyber_web/proc/reveal_end(obj/O)
	var/list/R = revealed[O]
	return (R && world.time >= R[1] && world.time < R[2]) ? R[2] : 0


/singleton/cyber_web/proc/register_runner(mob/observer/cyberspace/C)
	runners |= C
	if (!stream_loop)
		stream_loop = TRUE
		addtimer(new Callback(src, PROC_REF(stream_tick)), 1)

/singleton/cyber_web/proc/unregister_runner(mob/observer/cyberspace/C)
	runners -= C
	for (var/datum/cyber_proxy/P in proxies.Copy())
		if (P.owner == C)
			remove_proxy(P)


// ---------------------------------------------------------------------------
// Прокси
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/add_proxy(datum/cyber_proxy/P)
	// лимит на раннера: самый старый прокси снимается
	var/mine = 0
	for (var/datum/cyber_proxy/X in proxies)
		if (X.owner == P.owner)
			mine++
	if (mine >= CYBER_PROXY_LIMIT)
		for (var/datum/cyber_proxy/X in proxies)
			if (X.owner == P.owner)
				remove_proxy(X)
				break
	proxies += P
	if (P.area)
		proxied_areas[P.area] = TRUE

/singleton/cyber_web/proc/remove_proxy(datum/cyber_proxy/P)
	proxies -= P
	if (P.area)
		var/still = FALSE
		for (var/datum/cyber_proxy/X in proxies)
			if (X.area == P.area)
				still = TRUE
		if (!still)
			proxied_areas -= P.area
	qdel(P)

/// Прокси, который накрывает объект (null, если такого нет).
/singleton/cyber_web/proc/proxy_covering(obj/O)
	for (var/datum/cyber_proxy/P in proxies)
		if (P.covers(O))
			return P

/singleton/cyber_web/proc/proxy_on(obj/target)
	for (var/datum/cyber_proxy/P in proxies)
		if (P.target == target)
			return P


// ---------------------------------------------------------------------------
// Магистрали связи: редкие, случайные, живут около минуты и появляются заново
// в других местах. Цвет -- отдел: по области старта (иначе случайный отдел).
// Менеджер работает, только пока в Вебе есть раннеры.
// ---------------------------------------------------------------------------
/datum/cyber_stream
	var/singleton/cyber_channel/channel
	/// turf -> маска направлений (N=1 S=2 E=4 W=8)
	var/list/tiles = list()
	var/expire = 0
	var/z = 0
	/// пиксельное смещение полосы канала
	var/lane = 0


/singleton/cyber_web/proc/stream_tick()
	// истёкшие раскрытия и прокси
	for (var/obj/O in revealed.Copy())
		var/list/R = revealed[O]
		if (QDELETED(O) || R[2] < world.time)
			revealed -= O
	for (var/datum/cyber_proxy/P in proxies.Copy())
		if (P.expire < world.time || QDELETED(P.target) || QDELETED(P.owner))
			remove_proxy(P)
	for (var/datum/cyber_stream/S in streams.Copy())
		if (S.expire <= world.time)
			drop_stream(S)

	for (var/mob/observer/cyberspace/C in runners.Copy())
		if (QDELETED(C))
			runners -= C
	if (!length(runners))
		stream_loop = FALSE
		for (var/datum/cyber_stream/S in streams.Copy())
			drop_stream(S)
		return

	var/list/active_z = list()
	for (var/mob/observer/cyberspace/C in runners)
		active_z["[C.z]"] = C.z
	for (var/key in active_z)
		var/zlevel = active_z[key]
		var/count = 0
		for (var/datum/cyber_stream/S in streams)
			if (S.z == zlevel)
				count++
		if (count < CYBER_STREAM_MAX_PER_Z && prob(count ? 30 : 100))
			spawn_stream(zlevel)
	addtimer(new Callback(src, PROC_REF(stream_tick)), CYBER_STREAM_TICK)


/singleton/cyber_web/proc/spawn_stream(zlevel)
	var/turf/start
	for (var/attempt = 1 to 40)
		var/turf/T = locate(rand(1, world.maxx), rand(1, world.maxy), zlevel)
		if (T && can_enter(T))
			start = T
			break
	if (!start)
		return
	var/list/channels = GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel)
	var/singleton/cyber_channel/C = channel_for(start.loc)
	if (!C)
		C = pick(channels)

	// случайное блуждание: чаще идём прямо, иногда поворачиваем
	var/list/tiles = list()
	var/turf/cur = start
	var/heading = pick(GLOB.cardinal)
	var/length_goal = rand(CYBER_STREAM_LEN_MIN, CYBER_STREAM_LEN_MAX)
	tiles[cur] = 0
	for (var/step_n = 1 to length_goal)
		var/turf/next
		var/next_dir
		for (var/attempt = 1 to 5)
			var/d = (attempt == 1 && prob(70)) ? heading : pick(GLOB.cardinal)
			var/turf/N = get_step(cur, d)
			if (N && can_enter(N) && isnull(tiles[N]))
				next = N
				next_dir = d
				break
		if (!next)
			break
		tiles[cur] = tiles[cur] | next_dir
		tiles[next] = reverse_direction(next_dir)
		heading = next_dir
		cur = next
	if (length(tiles) < 4)
		return

	var/datum/cyber_stream/S = new
	S.channel = C
	S.tiles = tiles
	S.z = zlevel
	S.expire = world.time + CYBER_STREAM_LIFETIME + rand(-100, 100)
	S.lane = C.lane_offset(channel_index(C), length(channels))
	streams += S
	for (var/turf/T in tiles)
		var/list/idx = stream_index[T]
		if (!idx)
			idx = list()
			stream_index[T] = idx
		idx[S] = tiles[T]


/singleton/cyber_web/proc/drop_stream(datum/cyber_stream/S)
	streams -= S
	for (var/turf/T in S.tiles)
		var/list/idx = stream_index[T]
		if (idx)
			idx -= S
			if (!length(idx))
				stream_index -= T
	qdel(S)
