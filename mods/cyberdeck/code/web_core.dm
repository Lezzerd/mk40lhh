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
	/// "z" -> list(turf): текущие площадки лифтов палубы (случайные, меняются раз в минуту)
	var/list/lifts = list()
	/// когда площадки всех известных палуб переедут в другое место
	var/next_lift_shuffle = 0
	/// идущие сбросы (/datum/cyber_purge)
	var/list/purges = list()
	/// "\ref источника" -> время, когда антивирус источника снова готов
	var/list/purge_cooldowns = list()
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
	/// админы, которые смотрят на Сеть из призрака (admin_panel.dm): видят всё, их не видит никто
	var/list/watchers = list()
	var/stream_loop = FALSE
	/// typepath машины -> /singleton/cyber_node или FALSE
	var/list/node_cache = list()
	/// area -> /singleton/cyber_channel или FALSE
	var/list/area_cache = list()


// ---------------------------------------------------------------------------
// ICE
// ---------------------------------------------------------------------------
/// 0 -- льда нет; 1 -- обычный (стена, окно); 2 -- усиленный (укреплённая стена, армированное окно).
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
	// окно во весь тайл; тонкие перегородки по краю тайла лёд не держат
	for (var/obj/structure/window/G in T)
		if (G.anchored && G.is_fulltile())
			return G.reinf_material ? 2 : 1
	return 0


/// Временно растопить лёд на тайле (для скриптов-ледоколов).
/singleton/cyber_web/proc/melt_ice(turf/T, duration)
	ice_melted[T] = world.time + duration
	view_rev++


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
/// range_x/range_y -- полуразмеры прямоугольника (обычно экран клиента). Без range_y -- квадрат.
/singleton/cyber_web/proc/compute_visible(turf/origin, range_x, range_y)
	if (isnull(range_y))
		range_y = range_x
	var/list/vis = list()
	var/datum/cyber_sight/S = sight_for(range_x, range_y)
	var/count = length(S.dx)
	var/list/open = new /list(count)
	var/ox = origin.x
	var/oy = origin.y
	var/oz = origin.z
	for (var/i = 1 to count)
		var/before = S.parent[i]
		if (before && !open[before])
			continue
		var/turf/T = locate(ox + S.dx[i], oy + S.dy[i], oz)
		if (!T)
			continue
		vis[T] = S.near[i]
		if (!before || !(ice_level(T) || gate_shut(T)))
			open[i] = TRUE
	return vis


/// Разложенный по кольцам прямоугольник обзора: для каждого тайла известен предыдущий на луче от середины, поэтому
/// видимость всего экрана считается за один проход. Таблица одна на размер экрана.
/datum/cyber_sight
	var/list/dx = list()
	var/list/dy = list()
	/// номер предыдущего тайла луча; 0 -- сама середина
	var/list/parent = list()
	/// ступень близости + 1: сразу и "видно", и насколько ярко
	var/list/near = list()

/datum/cyber_sight/New(range_x, range_y)
	..()
	var/list/index = list()
	for (var/ring = 0 to max(range_x, range_y))
		for (var/x = -min(ring, range_x) to min(ring, range_x))
			for (var/y = -min(ring, range_y) to min(ring, range_y))
				if (max(abs(x), abs(y)) != ring)
					continue
				dx += x
				dy += y
				parent += ring ? index["[round(x * (ring - 1) / ring, 1)],[round(y * (ring - 1) / ring, 1)]"] : 0
				index["[x],[y]"] = length(dx)
				var/fx = x / max(1, range_x - CYBER_DRAW_MARGIN + 0.5)
				var/fy = y / max(1, range_y - CYBER_DRAW_MARGIN + 0.5)
				near += clamp(round((1 - sqrt(fx * fx + fy * fy)) * CYBER_FADE_STEPS), 0, CYBER_FADE_STEPS) + 1

/singleton/cyber_web
	/// "ШxВ" -> таблица обзора
	var/list/sights = list()
	/// растёт, когда меняется то, что нарисовано на плитках: раннеры перерисуют их, не дожидаясь срока
	var/view_rev = 0

/singleton/cyber_web/proc/sight_for(range_x, range_y)
	var/key = "[range_x]x[range_y]"
	if (!sights[key])
		sights[key] = new /datum/cyber_sight (range_x, range_y)
	return sights[key]


// ---------------------------------------------------------------------------
// Лифты. НЕ зависят от лестниц и турболифтов мира: на каждой палубе, у которой
// есть соседняя сверху или снизу, стоит от CYBER_LIFTS_MIN до CYBER_LIFTS_MAX
// площадок в случайных местах. Раз в CYBER_LIFT_ROTATE они переезжают.
// Любой лифт ведёт и вверх, и вниз (если там есть палуба); приезжаешь на
// случайный лифт целевой палубы. Всё лениво: пока Вебом никто не пользуется,
// ничего не считается.
// ---------------------------------------------------------------------------
/// Площадки лифтов палубы z (list(turf)). Первый запрос палубы создаёт их.
/singleton/cyber_web/proc/lifts_on(z)
	if (world.time >= next_lift_shuffle)
		shuffle_lifts()
	var/key = "[z]"
	var/list/L = lifts[key]
	if (isnull(L))
		L = spawn_lifts(z)
		lifts[key] = L
	return L


/// Переставить лифты всех уже известных палуб.
/singleton/cyber_web/proc/shuffle_lifts()
	next_lift_shuffle = world.time + CYBER_LIFT_ROTATE
	for (var/key in lifts)
		lifts[key] = spawn_lifts(text2num(key))


/singleton/cyber_web/proc/spawn_lifts(z)
	var/list/out = list()
	if (!HasAbove(z) && !HasBelow(z))
		return out
	var/want = rand(CYBER_LIFTS_MIN, CYBER_LIFTS_MAX)
	var/tries = 0
	while (length(out) < want && tries < CYBER_LIFT_TRIES)
		tries++
		var/turf/T = locate(rand(1, world.maxx), rand(1, world.maxy), z)
		if (lift_site_ok(T, out))
			out += T
	// гарантия минимума: если случайные пробы промахнулись, берём первый подходящий тайл
	if (length(out) < CYBER_LIFTS_MIN)
		for (var/turf/T in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			if (lift_site_ok(T, out))
				out += T
				break
	return out


/// Подходит ли тайл под площадку: проходимый пол отсека с APC, не вплотную к другим лифтам.
/singleton/cyber_web/proc/lift_site_ok(turf/T, list/taken)
	if (!istype(T, /turf/simulated/floor) || !can_enter(T))
		return FALSE
	var/area/A = T.loc
	if (!A || istype(A, /area/space) || !A.apc)
		return FALSE
	for (var/turf/O in taken)
		if (get_dist(O, T) < CYBER_LIFT_SPACING)
			return FALSE
	return TRUE


/singleton/cyber_web/proc/is_lift(turf/T)
	return T && (T in lifts_on(T.z))


/// Возвращает list("up" = z, "down" = z) для лифта на T или null, если тут лифта нет.
/// (Ключи текстовые: числовые UP/DOWN в пустом списке дали бы "index out of bounds".)
/singleton/cyber_web/proc/elevator_links(turf/T)
	if (!is_lift(T))
		return null
	var/list/L = list()
	var/turf/above = GetAbove(T)
	var/turf/below = GetBelow(T)
	if (above)
		L["up"] = above.z
	if (below)
		L["down"] = below.z
	return length(L) ? L : null


/// Куда приезжает лифт на палубе z: случайная площадка этой палубы, иначе ближайший проходимый тайл.
/singleton/cyber_web/proc/lift_landing(turf/from, z)
	var/list/L = lifts_on(z)
	if (length(L))
		return pick(L)
	var/turf/T = locate(from.x, from.y, z)
	return T ? nearest_enterable(T) : null


/// Сеть самого корабля. Магистрали, блокировки отделов, обрывки исходников, архивы и ионные бури бывают только в ней:
/// на выездных картах нет ни отделов, ни их связи.
/singleton/cyber_web/proc/aboard(zlevel)
	return zlevel in GLOB.using_map.station_levels

/// Слышно ли раннеру то, что творится в Сети рядом с A: весь корабль -- одна сеть, выездная карта -- другая.
/mob/observer/cyberspace/proc/same_net(atom/A)
	var/where = get_z(A)
	return where == z || (web.aboard(where) && web.aboard(z))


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
		if (X.owner == P.owner && !X.pinned)
			mine++
	if (!P.pinned && mine >= CYBER_PROXY_LIMIT)
		for (var/datum/cyber_proxy/X in proxies)
			if (X.owner == P.owner && !X.pinned)
				remove_proxy(X)
				break
	proxies += P
	if (P.area)
		proxied_areas[P.area] = TRUE
	view_rev++
	refresh_apc_button(P.target)   // на взломанном APC загорается кнопка антивируса

/singleton/cyber_web/proc/remove_proxy(datum/cyber_proxy/P)
	proxies -= P
	if (P.area)
		var/still = FALSE
		for (var/datum/cyber_proxy/X in proxies)
			if (X.area == P.area)
				still = TRUE
		if (!still)
			proxied_areas -= P.area
	view_rev++
	var/obj/target = P.target
	qdel(P)
	refresh_apc_button(target)     // после qdel: APC уже вернул свой вид, прокси снят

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
		if (aboard(C.z))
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
		if (T && can_enter(T) && !cyber_is_void(T))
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


/singleton/cyber_web/proc/redraw_runners()
	for (var/mob/observer/cyberspace/R in runners)
		R.refresh_view(TRUE)

/// Лёд на тайле разбит: осколки и новая картинка тем, кто рядом.
/singleton/cyber_web/proc/shatter_at(turf/T)
	for (var/mob/observer/cyberspace/R in runners)
		R.ice_shatter_fx(T)
	refresh_around(T)

/// Сдвинуть раннера на тайл, если туда можно.
/mob/observer/cyberspace/proc/shove_to(turf/N)
	if (!N || !web.can_enter(N))
		return
	shoved(N)
	refresh_view(TRUE)


/singleton/cyber_web/proc/drop_stream(datum/cyber_stream/S)
	streams -= S
	for (var/turf/T in S.tiles)
		var/list/idx = stream_index[T]
		if (idx)
			idx -= S
			if (!length(idx))
				stream_index -= T
	qdel(S)


// ---------------------------------------------------------------------------
// Журнал: всё, что происходит в Сети, пишется в отладочный лог, а не в админский
// ---------------------------------------------------------------------------
/proc/cyber_log(text, mob/user, atom/where)
	var/turf/T = get_turf(where || user)
	log_debug("CYBERSPACE: [user ? key_name(user) : "EVENT"] [text][T ? " ([T.x],[T.y],[T.z])" : ""]")
