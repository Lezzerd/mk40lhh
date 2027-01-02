// ---------------------------------------------------------------------------
// КИБЕРДЕКА: Сеть: деки и кабель, лёд и видимость, аватар, консоль, вид, крепости отделов.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «augments»          кибердека (3 слота скриптов), нейропорт, чипы скриптов
//   «datajack»          датаджек и подключение к APC
//   «web_core»          /singleton/cyber_web: ICE, видимость, лифты, общее состояние Веба, магистрали
//   «web_nodes»         реестр узлов (какая машинерия доступна раннеру)
//   «handhelds»         NTOS-устройства в Сети: консоли, КПК, планшеты
//   «web_channels»      каналы отделов, линии трафика, прослушка
//   «web_decor»         декоративное наполнение (реестр)
//   «web_render»        рендереры и экранные объекты (HUD)
//   «proxy»             прокси, соединения, брутфорс, лог консоли
//   «devices»           камеры (просмотр) и интеркомы (слух и речь)
//   «scripts»           реестр скриптов (ping, breach) и эффекты в реальном мире
//   «avatar»            аватар: движение, обзор, клики, сессия, выход
//   «hacking»           люди с имплантами: видимость, взлом, отключение по одному
//   «purge»             сброс: антивирус (программа консоли, кнопка на APC с прокси)
//   «style»             стиль: ЭЛТ-экран, анимации, переходы, голос системы, звук
//   «console»           консоль раннера и взлом файрвола
//   «entities»          база сущностей раннера, призрак, инфопомехи
//   «ambient»           живой Веб: волна по полу, бегущие декорации
//   «font»              пиксельный шрифт NID
//   «fortress»          крепости данных отделов и их стражи
//   «fortress_defense»  ловушки, мины, трассировщик
//   «fortress_ops»      операции корня: ивенты билда и базы данных по отделам
//   «infotech»          инфотехник: кресло сисопа
//   «sysop_scripts»     скрипты кресла сисопа: MEND, SCRUB, TRACE
//   «spectacle»         общие эффекты крупных событий: надписи, кольца, потоки данных
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «augments»
// ===========================================================================
// ---------------------------------------------------------------------------
// КИБЕРДЕКА (голова). В реальном мире у неё нет ни кнопки, ни меню: скрипты
// меняют за компьютером, программой deckware («deckware»).
// Хранит тепло (ресурс колоды): скрипты нагревают её, она остывает со временем.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	name = "cyberdeck"
	desc = "A cranial cyberdeck: a neural processor with seven script bays that lets its owner dive into the Web."
	action_button_name = null
	icon = CYBER_ITEM_ICON
	icon_state = "deck"
	default_action_type = /datum/action/item_action/organ/augment/cyber
	augment_slots = AUGMENT_HEAD
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE   // только в плоть (не в протезы)
	origin_tech = list(TECH_DATA = 4, TECH_MAGNET = 3, TECH_ENGINEERING = 3, TECH_ESOTERIC = 2)
	/// Скрипты в слотах: null или /singleton/cyber_script.
	var/list/scripts
	/// Что стоит в слотах при создании деки.
	var/list/default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/tapeworm, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)
	var/heat = 0
	var/max_heat = 100
	/// Сколько в деке слотов под скрипты.
	var/script_bays = CYBER_SCRIPT_SLOTS
	/// Множитель мощности взлома.
	var/hack_power = 1


/obj/item/organ/internal/augment/active/cyberdeck/Initialize()
	. = ..()
	scripts = new /list(script_bays)
	for (var/i = 1 to min(length(default_scripts), script_bays))
		scripts[i] = GET_SINGLETON(default_scripts[i])


/obj/item/organ/internal/augment/active/cyberdeck/proc/integrity_percent()
	if (!max_damage)
		return 100
	return clamp(round(100 - (damage * 100 / max_damage)), 0, 100)


/obj/item/organ/internal/augment/active/cyberdeck/activate()
	return


// ---------------------------------------------------------------------------
// НЕЙРОПОРТ (любая рука). active/item: кнопка достаёт и убирает датаджек.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/item/neuroport
	name = "neuroport"
	desc = "A neural interface port in the forearm housing a retractable fibre-optic datajack."
	action_button_name = "Deploy datajack"
	icon = CYBER_ITEM_ICON
	icon_state = "neuroport"
	default_action_type = /datum/action/item_action/organ/augment/cyber
	augment_slots = AUGMENT_ARM
	item = /obj/item/cyber_datajack
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE   // только в плоть (не в протезы)
	origin_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_ENGINEERING = 2)


// ---------------------------------------------------------------------------
// Хелперы
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/get_cyberdeck()
	var/obj/item/organ/internal/augment/active/cyberdeck/D = locate() in internal_organs
	if (D && !D.is_broken())
		return D

/mob/living/carbon/human/proc/get_neuroport()
	var/obj/item/organ/internal/augment/active/item/neuroport/N = locate() in internal_organs
	if (N && !N.is_broken())
		return N


// Готовые имплантеры для проверки и спавна: ударить себя (выбрав голову / руку) -- имплант встанет сразу.
/obj/item/device/augment_implanter/cyberdeck
	augment = /obj/item/organ/internal/augment/active/cyberdeck
	instant = TRUE

/obj/item/device/augment_implanter/neuroport
	augment = /obj/item/organ/internal/augment/active/item/neuroport
	instant = TRUE


// ===========================================================================
// РАЗДЕЛ «datajack»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДАТАДЖЕК -- предмет, который достаёт нейропорт (active/item).
// Втягивание/выдвижение и звуки обрабатывает сам аугмент, как у armblade.
// ---------------------------------------------------------------------------
/obj/item/cyber_datajack
	name = "neuroport datajack"
	desc = "A retractable fibre-optic cable running into the owner's forearm. Plug it into an APC to dive into the Web, or into an intercom to load a cracked channel key."
	// в руках (datajack.dmi, tools/hands.ps1) он часть руки: кабель выходит из гнезда на предплечье
	icon = CYBER_ITEM_ICON
	icon_state = "datajack"
	item_icons = list(
		slot_l_hand_str = 'mods/cyberdeck/icons/datajack.dmi',
		slot_r_hand_str = 'mods/cyberdeck/icons/datajack.dmi')
	item_state_slots = list(
		slot_l_hand_str = "datajack_l",
		slot_r_hand_str = "datajack_r")
	w_class = ITEM_SIZE_SMALL
	item_flags = ITEM_FLAG_NO_BLUDGEON
	var/mob/observer/cyberspace/session


// resolve_attackby вызывается только для соседних целей
/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (istype(A, /obj/machinery/power/apc))
		try_jack_in(A, user)
		return TRUE
	if (istype(A, /obj/item/device/radio/intercom))
		use_on_intercom(A, user)
		return TRUE
	return ..()


/obj/item/cyber_datajack/proc/try_jack_in(obj/machinery/power/apc/APC, mob/user)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || loc != H)
		return
	if (session)
		to_chat(H, SPAN_WARNING("You are already jacked in."))
		return
	if (!H.Adjacent(APC))
		return
	if (!H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	if (!H.get_cyberdeck())
		to_chat(H, SPAN_WARNING("The jack finds no working cyberdeck to handshake with."))
		return
	if (!H.client || H.stat)
		return
	H.visible_message(
		SPAN_NOTICE("[H] plugs a datajack into \the [APC]."),
		SPAN_NOTICE("You plug the datajack into \the [APC] and begin the handshake..."))
	if (!do_after(H, CYBER_JACK_DELAY, APC))
		return
	if (session || QDELETED(src) || loc != H || !H.client || !H.get_cyberdeck() || !H.get_neuroport())
		return
	var/mob/observer/cyberspace/C = new (get_turf(APC))
	if (!C.begin(H, APC, src))
		qdel(C)


// Если кабель уничтожен во время сессии -- обрыв связи
/obj/item/cyber_datajack/Destroy()
	if (session)
		var/mob/observer/cyberspace/S = session
		session = null
		S.jack = null
		S.jack_out(CYBER_EXIT_FORCED)
	return ..()


// ===========================================================================
// РАЗДЕЛ «web_core»
// ===========================================================================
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
	/// админы, которые смотрят на Сеть из призрака («admin_panel»): видят всё, их не видит никто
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


// ===========================================================================
// РАЗДЕЛ «web_nodes»
// ===========================================================================
// ---------------------------------------------------------------------------
// РЕЕСТР УЗЛОВ. Раннер видит и трогает ТОЛЬКО те объекты, для которых есть подтип
// /singleton/cyber_node. Вентиляция, грядки, автоматы и прочее сюда не попадают.
// Узлы -- это /obj (интерком, например, предмет, а не машина). Новая поддержка =
// новый подтип, без правок ядра.
// Узел виден только после PING (10 с), после соединения или если на нём прокси.
// ---------------------------------------------------------------------------
/singleton/cyber_node
	var/name = "device"
	var/desc = "A networked device."
	/// Состояние иконки в cyberweb.dmi (node_*). У узлов с NID иконки нет: вместо неё подпись.
	var/glyph = "node_generic"
	var/color = CYBER_COLOR_NODE
	var/list/machine_types = list()
	var/list/exclude_types = list()
	var/priority = 0
	/// 1-3: влияет на шанс установки прокси на этот узел
	var/security = 1
	/// Можно ли поставить на узел прокси (консоль или APC)
	var/proxy_host = FALSE


/singleton/cyber_node/proc/matches(obj/O)
	for (var/path in exclude_types)
		if (istype(O, path))
			return FALSE
	for (var/path in machine_types)
		if (istype(O, path))
			return TRUE
	return FALSE


/// Иконка узла в текущем состоянии.
/singleton/cyber_node/proc/status_state(obj/O)
	return glyph


/// Подпись вместо иконки: NID устройства в сети (мод ntnet, например AL1234), если он есть.
/// Через vars, чтобы мод собирался и без ntnet.
/singleton/cyber_node/proc/label(obj/O)
	if ("NTNet_id" in O.vars)
		var/id = O.vars["NTNet_id"]
		if (istext(id) && length(id))
			return id
	return null


/// Мёртвый узел (нет питания/сломан): виден, но тускл и недоступен.
/singleton/cyber_node/proc/is_dead(obj/O)
	var/obj/machinery/M = O
	return istype(M) && M.inoperable()


/// null -- можно работать; текст -- причина отказа.
/singleton/cyber_node/proc/denial(mob/observer/cyberspace/user, obj/O)
	return null


/// Работа с узлом после соединения. По умолчанию -- тот же путь, что у ИИ.
/singleton/cyber_node/proc/interact(mob/observer/cyberspace/user, obj/O)
	O.attack_ai(user)


/singleton/cyber_node/proc/describe(obj/O)
	var/id = label(O)
	return "[name][id ? " [id]" : ""]: [O.name]. [desc] Security rating [security]."


// ---------------------------------------------------------------------------
// ПОДТИПЫ
// ---------------------------------------------------------------------------
/singleton/cyber_node/gateway
	name = "Gateway"
	desc = "A door controller."
	glyph = "node_door"
	machine_types = list(/obj/machinery/door/airlock, /obj/machinery/door/blast)
	exclude_types = list(/obj/machinery/door/window)      // дверца на стойке -- тоже airlock, но в Сети её нет
	security = 2

/singleton/cyber_node/gateway/status_state(obj/O)
	var/obj/machinery/door/D = O
	return D.density ? "node_door" : "node_door_open"


// Камера: сессия переносит зрение раннера на камеру
/singleton/cyber_node/optic
	name = "Optic"
	desc = "A camera. A link lets you look through it."
	glyph = "node_camera"
	machine_types = list(/obj/machinery/camera)
	security = 1

/singleton/cyber_node/optic/is_dead(obj/O)
	var/obj/machinery/camera/C = O
	return !C.can_use()

/singleton/cyber_node/optic/interact(mob/observer/cyberspace/user, obj/O)
	user.start_device_session(O)


// Интерком: слух вокруг него и речь через него
/singleton/cyber_node/intercom
	name = "Intercom"
	desc = "An intercom. A link lets you hear its surroundings and speak through it."
	glyph = "node_intercom"
	machine_types = list(/obj/item/device/radio/intercom)
	security = 1

/singleton/cyber_node/intercom/is_dead(obj/O)
	var/obj/item/device/radio/intercom/I = O
	return !I.on

/singleton/cyber_node/intercom/interact(mob/observer/cyberspace/user, obj/O)
	user.start_device_session(O)


/singleton/cyber_node/sentry
	name = "Sentry"
	desc = "A turret or its control node."
	glyph = "node_turret"
	machine_types = list(/obj/machinery/porta_turret, /obj/machinery/turretid)
	security = 3


/singleton/cyber_node/terminal
	name = "Terminal"
	desc = "A computer console. Can host a proxy."
	glyph = "node_console"
	machine_types = list(/obj/machinery/computer)
	security = 2
	proxy_host = TRUE


/singleton/cyber_node/apc
	name = "Power node"
	desc = "An area power controller. A proxy here covers the whole compartment."
	glyph = "node_power"
	machine_types = list(/obj/machinery/power/apc)
	security = 2
	proxy_host = TRUE

// Запертый APC не пускает не-силикона: открыть его можно, только поставив прокси на него самого
/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/O)
	var/obj/machinery/power/apc/A = O
	if (A.locked && !A.emagged)
		return "The control panel is locked. The APC itself has to be broken into first."


/singleton/cyber_node/grid
	name = "Grid node"
	desc = "A power storage or shield system."
	glyph = "node_power"
	machine_types = list(/obj/machinery/power/smes, /obj/machinery/power/shield_generator)
	security = 3


/singleton/cyber_node/environment
	name = "Environment node"
	desc = "An atmospheric or fire alarm."
	glyph = "node_alarm"
	machine_types = list(/obj/machinery/alarm, /obj/machinery/firealarm)
	security = 1


/singleton/cyber_node/switch_node
	name = "Switch"
	desc = "A button or switch."
	glyph = "node_switch"
	machine_types = list(/obj/machinery/button, /obj/machinery/light_switch)
	security = 1


/singleton/cyber_node/comms
	name = "Comms node"
	desc = "Telecommunications equipment."
	glyph = "node_comms"
	machine_types = list(/obj/machinery/telecomms)
	security = 3


// ===========================================================================
// РАЗДЕЛ «handhelds»
// ===========================================================================
// ---------------------------------------------------------------------------
// NTOS-УСТРОЙСТВА В ВЕБЕ.
//  * Модульные консоли (NTOS) подписаны своим настоящим сетевым NID ("NID417"),
//    как в мониторе NTNet; соединение открывает раннеру их ОС.
//  * Портативные устройства -- КПК, планшеты, ноутбуки, телеэкраны, наручные и
//    прочие /obj/item/modular_computer -- тоже узлы Веба. Пинг находит их и в
//    кармане, и в руке: узел рисуется на том, кто несёт устройство, и ходит за ним.
//  * На портативное устройство можно поставить прокси (BREACH, затем PROXY): зона
//    прокси -- радиус вокруг устройства, и она перемещается вместе с ним.
// ---------------------------------------------------------------------------

/// Все портативные NTOS-устройства (их нет в range() тайлов, пока они в инвентаре).
GLOBAL_LIST_EMPTY(cyber_handhelds)

/obj/item/modular_computer/Initialize()
	. = ..()
	GLOB.cyber_handhelds += src

/obj/item/modular_computer/Destroy()
	GLOB.cyber_handhelds -= src
	return ..()


/// Атом, который стоит на тайле и несёт O (сам O, если он лежит на тайле). null -- вне карты.
/proc/cyber_anchor(atom/movable/O)
	var/atom/movable/A = O
	while (A && !isturf(A.loc))
		if (!istype(A.loc, /atom/movable))
			return null
		A = A.loc
	return A

/// Настоящий сетевой NID NTOS-устройства ("NID417") или null.
/proc/cyber_ntos_nid(obj/O)
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os)
		return null
	var/obj/item/stock_parts/computer/network_card/card = os.get_component(PART_NETWORK)
	if (!card || isnull(card.identification_id))
		return null
	return "NID[card.identification_id]"

/// Открыть раннеру ОС устройства; выключенное устройство включается само. FALSE -- у объекта нет NTOS.
/proc/cyber_open_ntos(mob/user, obj/O)
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os)
		return FALSE
	if (!os.on)
		var/obj/item/modular_computer/C = O
		if (istype(C))
			if (C.bsod || !C.processor_unit || !(C.apc_power(0) || C.battery_power(0)))
				to_chat(user, SPAN_WARNING("\The [C] has no power to boot."))
				return TRUE
			C.enable_computer()
		else
			var/obj/machinery/M = O
			if (istype(M) && M.inoperable())
				return TRUE
			os.system_boot()
	os.ui_interact(user)
	return TRUE


// ---------------------------------------------------------------------------
// Узлы
// ---------------------------------------------------------------------------
/singleton/cyber_node/terminal/label(obj/O)
	. = ..()
	if (!.)
		. = cyber_ntos_nid(O)

/singleton/cyber_node/terminal/interact(mob/observer/cyberspace/user, obj/O)
	if (!cyber_open_ntos(user, O))
		..()


/singleton/cyber_node/handheld
	name = "Handheld"
	desc = "A portable NTOS device: a PDA, tablet, laptop or wrist computer. Can host a proxy that travels with its carrier."
	glyph = "node_handheld"
	machine_types = list(/obj/item/modular_computer)
	security = 1
	proxy_host = TRUE

/singleton/cyber_node/handheld/label(obj/O)
	return cyber_ntos_nid(O)

/// Без сетевой карты устройство в Сети не видно -- как мёртвое.
/singleton/cyber_node/handheld/is_dead(obj/O)
	var/obj/item/modular_computer/C = O
	return !cyber_ntos_nid(O) || (istype(C) && C.bsod)

/singleton/cyber_node/handheld/interact(mob/observer/cyberspace/user, obj/O)
	cyber_open_ntos(user, O)

/singleton/cyber_node/handheld/describe(obj/O)
	. = ..()
	var/atom/movable/A = cyber_anchor(O)
	if (ismob(A))
		. += " Carried by [A]."


/// Узел на носителе (человеке): не наследовать его поворот (лёг), цвет и прозрачность.
/proc/cyber_follow(image/I, atom/at)
	if (I && ismob(at))
		I.appearance_flags |= RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	return I


// ===========================================================================
// РАЗДЕЛ «web_channels»
// ===========================================================================
// ---------------------------------------------------------------------------
// КАНАЛЫ ОТДЕЛОВ. Каждому отделу -- цвет и полоса на линиях трафика.
// Клик по линии подключает "тап": раннер временно слушает радиоканал отдела.
// area_prefixes сопоставляются с началом текстового пути области ("/area/security...")
// без жёсткой привязки к типам -- поправьте под карту, не трогая код.
// ---------------------------------------------------------------------------
/singleton/cyber_channel
	var/name = "channel"
	var/freq = PUB_FREQ
	var/color = "#ffffff"
	var/list/area_prefixes = list()

/singleton/cyber_channel/command
	name = "Command"
	freq = COMM_FREQ
	color = "#3d7bff"
	area_prefixes = list("/area/command", "/area/bridge", "/area/crew_quarters/heads")

/singleton/cyber_channel/security
	name = "Security"
	freq = SEC_FREQ
	color = "#ff3b3b"
	area_prefixes = list("/area/security")

/singleton/cyber_channel/medical
	name = "Medical"
	freq = MED_FREQ
	color = "#19e6d2"
	area_prefixes = list("/area/medical")

/singleton/cyber_channel/engineering
	name = "Engineering"
	freq = ENG_FREQ
	color = "#ff9a1f"
	area_prefixes = list("/area/engineering")

/singleton/cyber_channel/science
	name = "Science"
	freq = SCI_FREQ
	color = "#c24dff"
	area_prefixes = list("/area/rnd", "/area/science", "/area/research")

/singleton/cyber_channel/supply
	name = "Supply"
	freq = SUP_FREQ
	color = "#c9964f"
	area_prefixes = list("/area/supply", "/area/cargo", "/area/quartermaster")

/singleton/cyber_channel/service
	name = "Service"
	freq = SRV_FREQ
	color = "#8fe02d"
	area_prefixes = list("/area/crew_quarters", "/area/hydroponics", "/area/chapel", "/area/janitor", "/area/service")

/singleton/cyber_channel/exploration
	name = "Exploration"
	freq = EXP_FREQ
	color = "#e1e84a"
	area_prefixes = list("/area/exploration", "/area/hangar")


/// Смещение полосы канала в пикселях (одинаково по обеим осям: линии идут параллельно).
/singleton/cyber_channel/proc/lane_offset(index, total)
	return round((index - (total + 1) / 2) * 3)


// ---------------------------------------------------------------------------
// КЛЮЧИ КАНАЛОВ. Клик по магистрали вскрывает её и даёт деке временный ключ
// канала отдела (CYBER_KEY_TIME). В реальном мире ключ вводится через датаджек
// в интерком: интерком получает этот канал до истечения ключа. Ключ одноразовый.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// канал -> world.time истечения
	var/list/channel_keys = list()

/obj/item/organ/internal/augment/active/cyberdeck/proc/live_keys()
	. = list()
	for (var/singleton/cyber_channel/C in channel_keys)
		if (channel_keys[C] > world.time)
			.[C] = channel_keys[C]
		else
			channel_keys -= C

/mob/observer/cyberspace/proc/grab_channel_key(singleton/cyber_channel/C)
	if (!deck)
		return
	var/expire = deck.channel_keys[C]
	if (expire && expire > world.time)
		console_print("KEY [uppertext(C.name)] already held: [cyber_clock(expire - world.time)] left.", CYBER_COLOR_DEAD)
		return
	if (!deck.can_take(10))
		console_error("Deck is overheating: cannot crack another stream.")
		return
	deck.add_heat(10)
	deck.channel_keys[C] = world.time + CYBER_KEY_TIME
	console_print("KEY ACQUIRED: [uppertext(C.name)] channel, valid [CYBER_KEY_TIME / (1 MINUTE)] min.", C.color)
	console_print("Jack into an intercom in realspace to open the channel on it.", CYBER_COLOR_DEAD)
	command_flash()
	cyber_sparks_hud_flash()


/// Интерком, вскрытый ключом: какие частоты добавлены нами и до какого времени.
/obj/item/device/radio/intercom
	var/list/cyber_unlocked
	/// на чём интерком стоял до вскрытия: туда он вернётся, когда ключ истечёт
	var/cyber_home_freq

/obj/item/device/radio/intercom/proc/cyber_unlock(singleton/cyber_channel/C, expire)
	var/key = num2text(C.freq)
	LAZYINITLIST(cyber_unlocked)
	if (!internal_channels)
		internal_channels = list()
	if (!(key in internal_channels))
		internal_channels[key] = list()
		cyber_unlocked[key] = expire
	else if (cyber_unlocked[key])   // уже открыт нами -- продлеваем
		cyber_unlocked[key] = max(cyber_unlocked[key], expire)
	else
		return FALSE   // канал и так был на интеркоме
	if (isnull(cyber_home_freq))
		cyber_home_freq = frequency
	addtimer(new Callback(src, PROC_REF(cyber_relock), key), expire - world.time + 1)
	return TRUE

/obj/item/device/radio/intercom/proc/cyber_relock(key)
	if (!cyber_unlocked || isnull(cyber_unlocked[key]) || cyber_unlocked[key] > world.time)
		return
	cyber_unlocked -= key
	internal_channels -= key
	if (num2text(frequency) == key)
		set_frequency(cyber_home_freq || PUB_FREQ)
	if (!length(cyber_unlocked))
		cyber_home_freq = null

/// Переключить интерком на канал: приём включён, эфир слышен сразу.
/obj/item/device/radio/intercom/proc/cyber_tune(singleton/cyber_channel/C)
	set_frequency(C.freq)
	listening = TRUE
	SSnano.update_uis(src)


/// Датаджек в интерком: выбрать ключ и открыть канал.
/obj/item/cyber_datajack/proc/use_on_intercom(obj/item/device/radio/intercom/I, mob/user)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || loc != H)
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.get_cyberdeck()
	if (!D)
		to_chat(H, SPAN_WARNING("The jack finds no working cyberdeck to handshake with."))
		return
	var/list/keys = D.live_keys()
	if (!length(keys))
		to_chat(H, SPAN_WARNING("Your deck holds no channel keys. Crack a traffic line in the Web first."))
		return
	var/list/choices = list()
	var/list/by_name = list()
	for (var/singleton/cyber_channel/C in keys)
		var/image/key_image = image(CYBER_ICON, "crystal")
		key_image.color = C.color
		choices[C.name] = key_image
		by_name[C.name] = C
	var/pick = length(choices) == 1 ? choices[1] : show_radial_menu(H, I, choices, require_near = TRUE, tooltips = TRUE)
	if (!pick || QDELETED(I) || !H.Adjacent(I))
		return
	var/singleton/cyber_channel/C = by_name[pick]
	H.visible_message(
		SPAN_NOTICE("[H] plugs a datajack into \the [I]."),
		SPAN_NOTICE("You plug the datajack into \the [I] and load the [C.name] key..."))
	if (!do_after(H, 2 SECONDS, I))
		return
	var/expire = D.channel_keys[C]
	if (!expire || expire <= world.time)
		to_chat(H, SPAN_WARNING("The key has expired."))
		return
	if (!I.cyber_unlock(C, expire))
		I.cyber_tune(C)
		to_chat(H, SPAN_NOTICE("\The [I] already carries the [C.name] channel: tuned to it. The key stays in the deck."))
		return
	I.cyber_tune(C)
	D.channel_keys -= C
	playsound(I, 'sound/machines/twobeep.ogg', 40, TRUE)
	to_chat(H, SPAN_NOTICE("<b>[C.name] channel unlocked</b> on \the [I] for [round((expire - world.time) / (1 MINUTE), 0.1)] min. The intercom is tuned to it."))


// ===========================================================================
// РАЗДЕЛ «web_decor»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДЕКОР ВЕБА. Чистая атмосфера: ничего не хранится и не занимает карту.
// Для каждого видимого тайла по детерминированному хэшу координат решается, будет
// ли на нём декор, поэтому картина стабильна между заходами. Добавить декор =
// новый подтип /singleton/cyber_decor.
// ---------------------------------------------------------------------------
/// Детерминированный псевдослучайный 0..999 по тайлу и "соли". Числа держим < 2^24.
/proc/cyber_hash(turf/T, salt = 0)
	var/h = (T.x * 331 + T.y * 7919 + T.z * 104729 + salt * 65537) % 65521
	h = (h * 251 + 9973) % 65521
	return h % 1000


/singleton/cyber_decor
	var/state = "mote"
	var/color = CYBER_COLOR_NODE
	/// Шанс на тайл в промилле
	var/chance = 20
	var/salt = 1
	var/layer = CYBER_LAYER_DECOR
	var/alpha = 200
	/// Меньше число = проверяется раньше
	var/order = 10

/// Подходит ли тайл.
/singleton/cyber_decor/proc/applies(turf/T, area/A)
	return TRUE

/// Создать image (loc = T). Доп. стилизация -- в подтипах.
/singleton/cyber_decor/proc/make(turf/T, area/A)
	var/image/I = image(CYBER_ICON, T, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = layer
	I.color = color
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	return I

/// Выбирает декор для тайла (первый сработавший по order) или null.
/proc/cyber_pick_decor(turf/T, area/A)
	var/singleton/cyber_decor/best
	for (var/singleton/cyber_decor/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_decor))
		if (best && D.order >= best.order)
			continue
		if (cyber_hash(T, D.salt) < D.chance && D.applies(T, A))
			best = D
	return best


/// Парящие частицы данных.
/singleton/cyber_decor/mote
	state = "mote"
	chance = 55
	salt = 3
	order = 50
	alpha = 170

/// Шум/сбой сигнала.
/singleton/cyber_decor/glitch
	state = "glitch"
	color = "#dc48a8"
	chance = 14
	salt = 5
	order = 30
	alpha = 140

/// Световой столп данных.
/singleton/cyber_decor/pillar
	state = "pillar"
	color = "#86d8ac"
	chance = 14
	salt = 11
	order = 10
	alpha = 190

/// Заброшенный сегмент: в техтоннелях Веб "мёртв" и мерцает.
/singleton/cyber_decor/husk
	state = "husk"
	color = "#9080cc"
	chance = 90
	salt = 13
	order = 15
	alpha = 150

/singleton/cyber_decor/husk/applies(turf/T, area/A)
	return A && findtext("[A.type]", "/area/maintenance") == 1


/// Подписи секторов: названия областей парящим текстом.
/singleton/cyber_decor/tag
	state = ""
	color = "#70b4c8"
	chance = 1001   // срабатывает по сетке (см. applies), а не по случайности
	salt = 17
	order = 5
	alpha = 150

/singleton/cyber_decor/tag/applies(turf/T, area/A)
	if (!A || !A.name || findtext("[A.type]", "/area/space") == 1)
		return FALSE
	return ((T.x % 7) == 0) && ((T.y % 5) == 0)

// у подписи нет случайности: срабатывает по сетке
/singleton/cyber_decor/tag/make(turf/T, area/A)
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 128
	I.maptext_height = 16
	I.maptext_x = -48
	I.maptext_y = 10
	I.maptext = cyber_mt("// [uppertext(A.name)]", color, 6)
	return I


// ===========================================================================
// РАЗДЕЛ «web_render»
// ===========================================================================
// ---------------------------------------------------------------------------
// РЕНДЕР ВЕБА. Два опциональных рендерера (подключаются только аватару через
// mob/AddRenderer): пустота (плоскость 13) и содержимое Веба (плоскость 14, с
// bloom-свечением). Они лежат над игровой сценой и под HUD, поэтому всё, что
// нарисовано на этих плоскостях, полностью скрывает реальный мир для раннера
// и не существует ни для кого другого.
// ---------------------------------------------------------------------------
/atom/movable/renderer/cyber_void
	name = "Cyberspace Void"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_VOID
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL


/atom/movable/renderer/cyber_web
	name = "Cyberspace Web"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_WEB
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/atom/movable/renderer/cyber_web/Initialize(mapload, mob/owner)
	. = ..()
	// неоновое свечение всей плоскости разом (дешевле, чем фильтры на каждом спрайте)
	filters = list(filter(type = "bloom", size = 2, offset = 1, alpha = 110))


/// Текст Веба (NID-подписи, имена отсеков): отдельная плоскость без bloom -- чёткие буквы.
/atom/movable/renderer/cyber_text
	name = "Cyberspace Text"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_TEXT
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL


// ---------------------------------------------------------------------------
// Корабль под Сетью. Пустота закрывает его целиком, но клиент всё равно собирал бы его каждый кадр вместе со
// светом, размытием и бликами ламп. Пока раннер в Сети, эти слои не выводятся. Мышь ловят клетки экрана
// (click_catcher), ей корабль не нужен.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_ship(show)
	if (!client)
		return
	for (var/atom/movable/renderer/R as anything in renderer_plane_map)
		if (!R.relay || R.group != RENDER_GROUP_SCENE || R.plane >= CYBER_PLANE_VOID || R.plane == BLACKNESS_PLANE)
			continue
		if (show)
			client.screen |= R.relay
		else
			client.screen -= R.relay

/// Привязать картинку. К предмету -- через его тайл: сам предмет за стеной раннеру не виден, и картинка пропала бы вместе с ним.
/mob/observer/cyberspace/proc/pin(image/I, atom/at)
	var/turf/T = isobj(at) ? get_turf(at) : null
	var/atom/holder = T || at
	if (I.loc != holder)
		I.loc = holder
	var/dx = T ? at.pixel_x + at.pixel_w : 0
	var/dy = T ? at.pixel_y + at.pixel_z : 0
	if (I.pixel_w != dx)
		I.pixel_w = dx
	if (I.pixel_z != dy)
		I.pixel_z = dy


// ---------------------------------------------------------------------------
// Пустота: тайловый чёрно-синий фон на весь экран
// ---------------------------------------------------------------------------
/obj/screen/cyber_void
	name = ""
	icon = CYBER_ICON
	icon_state = "void"
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	plane = CYBER_PLANE_VOID
	layer = 1
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE


// Пыль данных: медленно дрейфующие точки на экране (анимация целиком на клиенте)
/obj/screen/cyber_dust
	name = ""
	icon = CYBER_ICON
	icon_state = "dust"
	plane = CYBER_PLANE_VOID
	layer = 2
	color = "#7aa6c0"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/screen/cyber_dust/Initialize()
	. = ..()
	scatter(15, 15)
	alpha = rand(60, 170)
	var/dx = rand(-48, 48)
	var/dy = rand(-48, 48)
	animate(src, pixel_x = dx, pixel_y = dy, alpha = rand(30, 140), time = rand(70, 150), loop = -1, easing = SINE_EASING)
	animate(pixel_x = -dx, pixel_y = -dy, alpha = rand(60, 170), time = rand(70, 150), easing = SINE_EASING)

/// Разбросать по экрану реального размера (раньше пыль жила только в левых 15x15 клетках).
/obj/screen/cyber_dust/proc/scatter(view_w, view_h)
	screen_loc = "[rand(1, max(1, view_w))],[rand(1, max(1, view_h))]"


/// Размер экрана клиента в тайлах: list(ширина, высота).
/proc/cyber_view_size(client/C)
	if (!C)
		return list(15, 15)
	var/list/sz = getviewsize(C.view)
	return list(max(1, sz[1]), max(1, sz[2]))


// Подложка под пустотой: один экранный объект в центре, растянутый transform'ом далеко за
// края экрана. Сетка "WEST,SOUTH to EAST,NORTH" покрывает только целые тайлы обзора, а при
// растяжке окна клиент дорисовывает неполные тайлы по краям -- там проглядывал реальный мир.
// transform не расширяет границы карты (в отличие от screen_loc за краем), поэтому HUD не едет.
// Цвет-матрица с одной константной строкой делает спрайт сплошным цветом фона.
/obj/screen/cyber_void/backdrop
	screen_loc = "CENTER"
	layer = 0
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR

/obj/screen/cyber_void/backdrop/Initialize()
	. = ..()
	color = list(0, 0, 0, 0, 0, 0, 0, 0, 0, 3 / 255, 6 / 255, 12 / 255)
	transform = matrix(80, 0, 0, 0, 80, 0)


// ---------------------------------------------------------------------------
// Текстовые панели HUD (maptext)
// ---------------------------------------------------------------------------
/obj/screen/cyber_text
	name = ""
	icon = null   // иначе наследуется screen1.dmi, и пустое состояние рисуется серым квадратом
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	maptext_width = 260
	maptext_height = 120

/obj/screen/cyber_text/banner
	screen_loc = "WEST+1,NORTH-1"
	maptext_height = 48

/obj/screen/cyber_text/banner/Initialize()
	. = ..()
	alpha = 0

/obj/screen/cyber_text/status
	screen_loc = "WEST+1,NORTH-9"
	maptext_height = 224


// ---------------------------------------------------------------------------
// Значки у машины, в которой сидит раннер: шнур возврата и голос бота («puppets»)
// ---------------------------------------------------------------------------
/obj/screen/cyber_button
	name = "button"
	icon = CYBER_ICON
	icon_state = "hand_cord"
	plane = HUD_PLANE
	layer = HUD_ITEM_LAYER
	color = CYBER_COLOR_NODE
	maptext_width = 32
	maptext_height = 12
	maptext_y = -11
	var/action_id = "stop"
	var/slot = 0

/obj/screen/cyber_button/Click()
	var/mob/observer/cyberspace/C = usr
	if (istype(C))
		C.hud_press(action_id, slot)
	return TRUE

/obj/screen/cyber_button/proc/set_look(new_state, new_color, label)
	var/new_text = label ? "<center>[cyber_mt(label, new_color, 6)]</center>" : null
	if (icon_state == new_state && color == new_color && maptext == new_text)
		return   // HUD обновляется каждый тик: не гоняем одинаковые appearance клиенту
	icon_state = new_state
	color = new_color
	maptext = new_text

/// Шнур под ботом: щелчок возвращает в Веб
/obj/screen/cyber_button/stop
	name = "cord"
	screen_loc = "CENTER,CENTER-1"

/obj/screen/cyber_button/stop/Initialize()
	. = ..()
	set_look("hand_cord", "#ff5a4a")


// ===========================================================================
// РАЗДЕЛ «proxy»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРОКСИ. Взлом в Вебе устроен так:
//   1. PING раскрывает устройства (на 10 с, видно всем раннерам);
//   2. скрипт BREACH (soft -- тихо и долго, hard -- быстро и шумно) снимает файрвол
//      КОНСОЛИ или APC; затем скрипт PROXY ставит на него прокси;
//   3. прокси даёт право устанавливать соединения с устройствами в его зоне:
//      консоль -- радиус CYBER_PROXY_RADIUS, APC -- весь отсек этого APC;
//   4. соединение (клик по раскрытому устройству, небольшой кулдаун) открывает
//      работу с ним; быстрые повторные клики запускают брутфорс -- он обходит
//      кулдаун, но сыплет искрами в реальном мире.
// ---------------------------------------------------------------------------
/datum/cyber_proxy
	var/obj/target
	var/mob/observer/cyberspace/owner
	/// Отсек APC (null для консоли)
	var/area/area
	var/expire = 0
	var/saved_emagged = FALSE
	/// зона вдвое шире, у APC -- ещё и за стены отсека
	var/wide = FALSE

/datum/cyber_proxy/New(obj/T, mob/observer/cyberspace/who)
	..()
	target = T
	owner = who
	expire = world.time + CYBER_PROXY_TIME
	var/obj/machinery/power/apc/A = T
	if (istype(A))
		// Взломанный APC выглядит взломанным: штатная иконка apcemag (через emagged).
		// emagged заодно снимает замок панели. По снятии прокси всё возвращается.
		area = A.area
		saved_emagged = A.emagged
		A.emagged = TRUE
		A.update_icon()
	else
		var/obj/machinery/computer/C = T
		if (istype(C))
			LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - [who.proxy_log_line()]")

/datum/cyber_proxy/Destroy()
	var/obj/machinery/power/apc/A = target
	if (istype(A) && !QDELETED(A))
		A.emagged = saved_emagged
		A.update_icon()
	target = null
	owner = null
	area = null
	return ..()

/datum/cyber_proxy/proc/covers(obj/O)
	if (QDELETED(target) || QDELETED(O))
		return FALSE
	// по тайлам, а не по объектам: прокси на КПК в кармане покрывает радиус вокруг носителя
	var/turf/TT = get_turf(target)
	var/turf/OT = get_turf(O)
	if (!TT || !OT || TT.z != OT.z)
		return FALSE
	if (area && get_area(OT) == area)
		return TRUE
	return (!area || wide) && get_dist(OT, TT) <= radius()

/datum/cyber_proxy/proc/radius()
	return CYBER_PROXY_RADIUS * (wide ? 2 : 1)


// Журнал консоли: никнейм раннера остаётся в системе. Видит тот, кто разбирается в компьютерах.
/obj/machinery/computer
	var/list/cyber_proxy_log

/obj/machinery/computer/examine(mob/user)
	. = ..()
	if (length(cyber_proxy_log) && get_dist(user, src) <= 1 && user.skill_check(SKILL_COMPUTER, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("The system log shows unauthorised remote sessions:"))
		var/shown = 0
		for (var/i = length(cyber_proxy_log), i >= 1 && shown < 5, i--)
			to_chat(user, SPAN_WARNING("  [cyber_proxy_log[i]]"))
			shown++


// ---------------------------------------------------------------------------
// Установка прокси (аватар)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin_proxy(obj/O)
	job_target = O
	job_kind = "proxy"
	seed_type = /datum/cyber_proxy
	job_steps = 0
	console_print("SEED: injecting a relay into [web.nid_of(O)]. Stay within range.")

/mob/observer/cyberspace/proc/abort_job(reason)
	job_twin = null
	job_target = null
	job_kind = null
	job_steps = 0
	if (reason)
		console_error(reason)

/// Фоновая задача (прокси или мягкий BREACH): шаг раз в CYBER_TICK.
/mob/observer/cyberspace/proc/process_job()
	var/obj/O = job_target
	if (!O)
		return
	var/turf/OT = get_turf(O)
	if (QDELETED(O) || !OT || OT.z != z || get_dist(src, OT) > CYBER_PROXY_RANGE)
		abort_job("The [job_kind == "breach" ? "breach" : "proxy injection"] failed: the link to the target was lost.")
		return
	job_steps++
	if (job_kind == "breach")
		if (job_steps % 3 == 1)                // тихо -- не значит незаметно: железо в отсеке искрит
			cyber_sparks(O, 1)
		if (job_steps >= job_total())
			finish_breach()
	else if (job_steps >= CYBER_PROXY_STEPS)
		finish_proxy()

/mob/observer/cyberspace
	/// второе устройство, которое ломают заодно
	var/obj/job_twin
	/// чем ставят прокси
	var/seed_type = /datum/cyber_proxy

/mob/observer/cyberspace/proc/job_total()
	return job_kind == "breach" ? CYBER_BREACH_STEPS * (job_twin ? 2 : 1) : CYBER_PROXY_STEPS

/mob/observer/cyberspace/proc/finish_proxy()
	var/obj/O = job_target
	job_target = null
	job_kind = null
	job_steps = 0
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || !N.proxy_host || web.proxy_on(O) || !web.is_breached(O))
		return
	var/chance = clamp(round((92 - N.security * 8 - deck.heat / 6) * deck.hack_power), 20, 95)
	if (prob(chance))
		web.add_proxy(new seed_type(O, src))
		cyber_sparks_hud_flash()
		web_tell(SPAN_NOTICE("<b>SEEDING</b> on the [N.name]. [istype(O, /obj/machinery/power/apc) ? "The whole compartment is now in reach." : "Devices within [CYBER_PROXY_RADIUS * (seed_type == /datum/cyber_proxy ? 1 : 2)] tiles are now in reach."][istype(O, /obj/item/modular_computer) ? " The zone travels with the device." : ""]"))
		system_voice("proxy", TRUE)
	else
		cyber_sparks(O, 4)
		web_tell(SPAN_DANGER("<b>SEED FAILED.</b> A counter-pulse scorches your deck."))
		system_voice("denied", TRUE)
		defense_burn(10, rand(3, 8), "FIREWALL", 5)


// ---------------------------------------------------------------------------
// BREACH (взлом файрвола консоли/APC)
// ---------------------------------------------------------------------------
/// Мягкий: тихий фоновый подбор, CYBER_BREACH_STEPS тиков.
/mob/observer/cyberspace/proc/begin_breach(obj/O)
	job_target = O
	job_kind = "breach"
	job_steps = 0
	job_twin = null
	console_print("CRACK: probing the firewall of [web.nid_of(O)]. Stay within range.")

/mob/observer/cyberspace/proc/finish_breach()
	var/obj/O = job_target
	job_target = null
	job_kind = null
	job_steps = 0
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || QDELETED(O))
		return
	var/chance = clamp(round((85 - N.security * 10 - deck.heat / 5) * deck.hack_power), 15, 90)
	var/obj/twin = job_twin
	job_twin = null
	if (prob(chance))
		breach_success(O, N)
		if (twin && !QDELETED(twin) && !QDELETED(src) && get_z(twin) == z && web.node_for(twin) && !web.is_breached(twin))
			breach_success(twin, web.node_for(twin))
	else
		console_error("The firewall of [web.nid_of(O)] bites the probe off and follows it back to you.")
		defense_burn(8, rand(1, 3), "FIREWALL", 4)

/// Жёсткий взлом слышит и видит весь отсек: устройство бьёт искрами, лампы мигают, часть из них искрит.
/proc/cyber_hard_echo(atom/A)
	var/turf/T = get_turf(A)
	if (!T)
		return
	cyber_sparks(A, 6)
	cyber_malfunction_fx(A, CYBER_COLOR_BREACHED, FALSE)
	playsound(T, 'sound/effects/bang.ogg', 35, TRUE)
	var/struck = 0
	cyber_blink_lights(T, 7, 6, rand(4, 7), T.loc)
	for (var/obj/machinery/light/L in range(7, T))
		if (L.loc?.loc != T.loc || !L.operable())
			continue
		if (struck < 6 && prob(45))
			struck++
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_sparks), L, 2), rand(1, 12))

/// Жёсткий: мгновенно и почти наверняка, но греет деку.
/mob/observer/cyberspace/proc/hard_breach(obj/O)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return
	deck.add_heat(CYBER_BREACH_HARD_HEAT)
	cyber_hard_echo(O)
	cyber_shake(2, 4)
	system_voice("brute")
	var/chance = clamp(round((97 - N.security * 4) * deck.hack_power), 60, 98)
	if (prob(chance))
		breach_success(O, N)
	else
		console_error("SERIAL failed: the firewall burned back into your deck.")
		defense_burn(5, rand(4, 9), "FIREWALL", 10)

/mob/observer/cyberspace/proc/breach_success(obj/O, singleton/cyber_node/N)
	web.set_breached(O, world.time + CYBER_BREACH_TIME)
	remember_device(O)
	cyber_sparks_hud_flash()
	console_print("FIREWALL DOWN on the [N.name] [web.nid_of(O)] for [round(CYBER_BREACH_TIME / 600)] min.", CYBER_COLOR_LINKED)
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Соединение с устройством через прокси; брутфорс при быстрых повторных кликах
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/try_connect(obj/O)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return
	if (!web.proxy_covering(O))
		web_tell(SPAN_WARNING("No proxy covers that device."))
		return
	if (N.is_dead(O))
		web_tell(SPAN_WARNING("The [N.name] is dark: no signal."))
		return
	if (world.time >= next_connect)
		establish_link(O, N)
		return
	// кулдаун: быстрые клики подряд = брутфорс
	if (world.time - last_connect_click > CYBER_BRUTE_WINDOW)
		connect_spam = 0
	last_connect_click = world.time
	connect_spam++
	if (connect_spam >= CYBER_BRUTE_CLICKS)
		brute_force(O, N)
	else
		web_tell(SPAN_WARNING("The handshake is still cooling down ([round((next_connect - world.time) / 10, 0.1)]s). It rattles."))

/mob/observer/cyberspace/proc/establish_link(obj/O, singleton/cyber_node/N)
	linked[O] = world.time + CYBER_LINK_TIME
	next_connect = world.time + CYBER_CONNECT_COOLDOWN
	connect_spam = 0
	deck.add_heat(2)
	var/id = N.label(O)
	web_tell(SPAN_NOTICE("Link established with the [N.name][id ? " [id]" : ""]."))
	refresh_view(TRUE)

/mob/observer/cyberspace/proc/brute_force(obj/O, singleton/cyber_node/N)
	connect_spam = 0
	if (!deck.can_take(8))
		web_tell(SPAN_WARNING("The deck is too hot to brute-force anything."))
		return
	deck.add_heat(8)
	cyber_sparks(O, 3)
	cyber_sparks_hud_flash()
	establish_link(O, N)
	web_tell(SPAN_DANGER("<b>BRUTE FORCE:</b> the handshake is forced."))
	system_voice("brute")

/// Снять истёкшие или потерявшие прокси соединения.
/mob/observer/cyberspace/proc/expire_links()
	for (var/obj/O in linked.Copy())
		if (QDELETED(O) || linked[O] < world.time || !web.proxy_covering(O))
			if (device_target == O)
				stop_device_session()
			linked -= O
			if (!QDELETED(O))
				web_tell(SPAN_WARNING("The link to \the [O] has dropped."))


// ===========================================================================
// РАЗДЕЛ «devices»
// ===========================================================================
// ---------------------------------------------------------------------------
// СЕССИИ С УСТРОЙСТВАМИ (после соединения через прокси)
//  - КАМЕРА: зрение раннера переносится на камеру, как в приложении просмотра камер
//    (client.eye = камера). Пока идёт просмотр, Веб не виден. Прекратить можно в любой
//    момент: кнопка STOP, верб или просто шаг.
//  - ИНТЕРКОМ: раннер слышит речь в радиусе интеркома и может говорить через него
//    обычным чатом (Say); слышат все рядом с интеркомом в реальном мире.
// ---------------------------------------------------------------------------
/// Невидимое "ухо" на месте интеркома: регистрируется в GLOB.listening_objects
/// (как радио), получает hear_talk() от речи поблизости и пересылает раннеру.
/obj/effect/cyber_ear
	name = "intercom tap"
	invisibility = INVISIBILITY_MAXIMUM
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/mob/observer/cyberspace/owner
	var/hear_range = 2

/obj/effect/cyber_ear/Initialize(mapload, mob/observer/cyberspace/who, new_range)
	. = ..()
	owner = who
	if (new_range)
		hear_range = new_range
	GLOB.listening_objects += src

/obj/effect/cyber_ear/Destroy()
	GLOB.listening_objects -= src
	owner = null
	return ..()

/obj/effect/cyber_ear/hear_talk(mob/M, msg, verb = "says", datum/language/speaking = null)
	if (!owner || M == owner || get_dist(src, M) > hear_range)
		return
	var/mob/living/L = M
	var/voice = istype(L) ? L.GetVoice() : M.name
	owner.web_tell("<span class='radio'>\[INTERCOM\] <b>[voice]</b> [verb], \"[msg]\"</span>")


/mob/observer/cyberspace/proc/start_device_session(obj/O)
	if (web_suspended || leaving)
		return
	if (linked[O] < world.time)
		return
	stop_device_session(TRUE)
	if (istype(O, /obj/machinery/camera))
		var/obj/machinery/camera/cam = O
		if (!cam.can_use())
			web_tell(SPAN_WARNING("The camera is offline."))
			return
		device_kind = "camera"
		device_target = cam
		suspend_web()
		client.perspective = EYE_PERSPECTIVE
		client.eye = cam
		web_tell(SPAN_NOTICE("You are looking through [cam.c_tag ? cam.c_tag : cam.name]. "))
	else if (istype(O, /obj/item/device/radio/intercom))
		var/obj/item/device/radio/intercom/I = O
		if (!I.on)
			web_tell(SPAN_WARNING("The intercom is dead."))
			return
		device_kind = "intercom"
		device_target = I
		ear = new (get_turf(I), src, max(I.canhear_range, 2))
		web_tell(SPAN_NOTICE("You tap into \the [I]."))
	else
		return
	update_hud()


/mob/observer/cyberspace/proc/stop_device_session(silent = FALSE)
	if (!device_kind)
		return
	var/kind = device_kind
	device_kind = null
	device_target = null
	QDEL_NULL(ear)
	if (kind == "camera" && client)
		client.perspective = MOB_PERSPECTIVE
		client.eye = src
		if (!leaving)
			resume_web()
	if (!silent)
		web_tell(SPAN_NOTICE("You end the [kind] session."))
	update_hud()


/mob/observer/cyberspace/verb/web_stop_session()
	set name = "Stop Device Session"
	set category = "Web"
	stop_device_session()


/// Камера/интерком должны оставаться исправными; пока сессия идёт, связь не гаснет.
/mob/observer/cyberspace/proc/check_device_session()
	if (!device_kind)
		return
	var/obj/O = device_target
	if (QDELETED(O))
		stop_device_session()
		return
	linked[O] = max(linked[O], world.time + 150)
	if (device_kind == "camera")
		var/obj/machinery/camera/cam = O
		if (!cam.can_use())
			web_tell(SPAN_WARNING("The camera went dark."))
			stop_device_session()
	else
		var/obj/item/device/radio/intercom/I = O
		if (!I.on)
			web_tell(SPAN_WARNING("The intercom went dead."))
			stop_device_session()


/// На время просмотра камеры Веб прячется: нет ни слоёв, ни рендереров, ни фона.
/mob/observer/cyberspace/proc/suspend_web()
	web_suspended = TRUE
	if (!client)
		return
	for (var/list/store in all_stores())
		for (var/key in store)
			client.images -= store[key]
		store.Cut()
	for (var/image/I in store_fx)
		client.images -= I
	store_fx.Cut()
	node_mode.Cut()   // новые image после возврата должны заново получить режим (мигание/парение)
	client.screen -= hud_void
	client.screen -= hud_backdrop
	for (var/obj/screen/D in hud_dust)
		client.screen -= D
	remove_web_renderers()
	set_sight(0)
	see_invisible = SEE_INVISIBLE_LIVING


/mob/observer/cyberspace/proc/resume_web()
	web_suspended = FALSE
	if (!client)
		return
	add_web_renderers()
	client.screen += hud_backdrop
	client.screen += hud_void
	for (var/obj/screen/D in hud_dust)
		client.screen += D
	set_sight(CYBER_SIGHT)
	see_invisible = SEE_INVISIBLE_OBSERVER
	refresh_view(TRUE)


// Речь через интерком. Вне сессии с интеркомом Веб молчит.
/mob/observer/cyberspace/say(message)
	var/obj/item/device/radio/intercom/I = device_target
	if (device_kind != "intercom" || QDELETED(I))
		web_tell(SPAN_WARNING("The Web is silent. Link to an intercom to speak through it."))
		return
	message = sanitize(message)
	if (!message)
		return
	if (world.time < next_speech)
		web_tell(SPAN_WARNING("Your line is still busy."))
		return
	if (!I.on)
		web_tell(SPAN_WARNING("The intercom is dead."))
		stop_device_session()
		return
	next_speech = world.time + 10
	log_say("[ckey]/[real_name] (via web, [I] at [get_area(I)]): [message]", src)
	I.audible_message("<b>\The [I]</b> crackles, \"[message]\"", hearing_distance = 7)
	web_tell(SPAN_NOTICE("You say through \the [I]: \"[message]\""))


// ===========================================================================
// РАЗДЕЛ «scripts»
// ===========================================================================
// ---------------------------------------------------------------------------
// СКРИПТЫ КИБЕРДЕКИ. Три слота; каждый слот хранит /singleton/cyber_script.
// Новый скрипт = новый подтип + КОМАНДА КОНСОЛИ (command, usage,
// console()). Запускаются скрипты только из консоли раннера («console»).
// Нагрев (heat) -- ресурс деки: растёт от скриптов, остывает со временем.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/name = "script"
	var/desc = "Does something."
	/// Иконка кнопки HUD (btn_*)
	var/glyph = "btn_script"
	var/heat = 10
	var/cooldown = 5 SECONDS
	/// Команда консоли (первое слово) и строка справки
	var/command
	var/usage

/// null -- можно; текст -- отказ. mode -- уточнение из консоли (например, soft/hard).
/singleton/cyber_script/proc/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return null

/singleton/cyber_script/proc/use(mob/observer/cyberspace/user, atom/target, mode)
	return

/// Берёт ли скрипт эту команду: у нескольких скриптов может быть одно первое слово (INSTALL).
/singleton/cyber_script/proc/accepts(list/args_list)
	return TRUE

/// Разбор аргументов команды. По умолчанию -- запуск без цели.
/singleton/cyber_script/proc/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src)


// PING: расходящаяся волна раскрывает устройства вокруг на 10 секунд (видно ВСЕМ раннерам)
/singleton/cyber_script/ping
	name = "PING"
	desc = "Lights up every networked device in the compartment you stand in, whatever its size, and the implants of everyone inside. Everybody in the Web sees the wave."
	glyph = "btn_ping"
	heat = 8
	cooldown = 8 SECONDS
	command = "ping"
	usage = "ping"

/singleton/cyber_script/ping/use(mob/observer/cyberspace/user, atom/target, mode)
	user.do_ping()


// PROXY: ставит прокси на консоль или APC с пробитым файрволом; прокси открывает соединения
/singleton/cyber_script/proxy
	name = "SEED"
	desc = "One-shot code. Installs a relay on a console or an APC whose firewall is down. Through it you can link to devices: within five tiles of a console, or anywhere in an APC's compartment."
	glyph = "btn_proxy"
	heat = 25
	cooldown = 20 SECONDS
	command = "install"
	usage = "seed &lt;NID&gt;"

/singleton/cyber_script/proxy/accepts(list/args_list)
	return !length(args_list) || !(lowertext(args_list[1]) in list("backdoor", "botnet"))

/singleton/cyber_script/proxy/console(mob/observer/cyberspace/user, list/args_list)
	if (!length(args_list) || lowertext(args_list[1]) != "proxy")
		user.console_error("Usage: install proxy &lt;NID&gt;")
		return
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/proxy/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	if (!istype(O))
		return "SEED needs a console or an APC as its target."
	var/singleton/cyber_node/N = user.web.node_for(O)
	if (!N || !N.proxy_host)
		return "SEED can only be installed on a console or an APC."
	if (user.web.proxy_on(O))
		return "That device already hosts a proxy."
	if (!user.knows(O) && !(user.linked[O] > world.time))
		return "The target is hidden. PING first."
	if (!user.web.is_breached(O))
		return "The [N.name]'s firewall is intact. CRACK it first."
	if (user.job_target)
		return "Another injection is already running."
	var/turf/OT = get_turf(O)
	if (!OT || user.z != OT.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	return null

/singleton/cyber_script/proxy/use(mob/observer/cyberspace/user, atom/target, mode)
	user.begin_proxy(target)


// BREACH: пробивает файрвол консоли или APC (без этого PROXY не встаёт)
/singleton/cyber_script/breach
	name = "CRACK"
	desc = "Cracks the firewall of a console or an APC so a SEED can be installed. It is slow and quiet; the one-shot SERIAL code does the same at once."
	glyph = "btn_script"
	heat = 10
	cooldown = 12 SECONDS
	command = "breach"
	usage = "crack &lt;NID&gt;"

/singleton/cyber_script/breach/accepts(list/args_list)
	return !length(args_list) || lowertext(args_list[1]) != "hard"

/singleton/cyber_script/breach/console(mob/observer/cyberspace/user, list/args_list)
	var/mode = "soft"
	var/index = 1
	if (length(args_list) && lowertext(args_list[1]) == "soft")
		index = 2
	var/obj/O = user.console_target(args_list, index)
	if (O)
		user.run_script(src, O, mode)

/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	var/singleton/cyber_node/N = istype(O) ? user.web.node_for(O) : null
	if (!N || !N.proxy_host)
		return "CRACK works on consoles and APCs."
	if (user.web.proxy_on(O))
		return "That device already hosts a proxy."
	if (user.web.is_breached(O))
		return "That firewall is already down."
	if (N.is_dead(O))
		return "The [N.name] is dark: no signal."
	var/turf/OT = get_turf(O)
	if (!OT || user.z != OT.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	if (mode == "soft" && user.job_target)
		return "Another injection is already running."
	if (mode == "hard" && !user.deck.can_take(CYBER_BREACH_HARD_HEAT))
		return "The deck is too hot for a hard breach."
	return null

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target, mode)
	if (mode == "hard")
		user.hard_breach(target)
	else
		user.begin_breach(target)

// ---------------------------------------------------------------------------
// PING (аватар): волну видят все раннеры поблизости
// ---------------------------------------------------------------------------
/// PING раскрывает отсек целиком, а не круг: стены соседей ему мешают, размер комнаты -- нет.
/mob/observer/cyberspace/proc/ping_covers(turf/T)
	return T && T.z == z && T.loc == get_area(src)

/// Всё, что отзовётся: техника отсека и шлюзы на его границе.
/mob/observer/cyberspace/proc/ping_objects()
	. = list()
	var/area/room = get_area(src)
	for (var/obj/O in room)
		if (O.z == z && isturf(O.loc) && web.node_for(O))
			. += O
	for (var/turf/T in room)
		if (T.z != z)
			continue
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			if (!N || N.loc == room)
				continue
			for (var/obj/machinery/door/D in N)
				if (web.node_for(D))
					. |= D

/mob/observer/cyberspace/proc/do_ping()
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/obj/O in ping_objects())
		var/delay = get_dist(src, O)   // узлы проявляются, когда до них доходит волна
		web.reveal(O, world.time + delay, world.time + delay + CYBER_DETECT_TIME)
		found++
	// портативные NTOS-устройства в карманах и руках: range() их не видит
	for (var/obj/item/modular_computer/H in GLOB.cyber_handhelds)
		if (isturf(H.loc))
			continue
		var/turf/HT = get_turf(H)
		if (!HT || !ping_covers(HT))
			continue
		var/hdelay = get_dist(T, HT)
		web.reveal(H, world.time + hdelay, world.time + hdelay + CYBER_DETECT_TIME)
		found++
	for (var/mob/observer/cyberspace/C in web.runners)
		C.show_ping_fx(T)
	web_tell(SPAN_NOTICE("PING: [found] device\s answered."))
	sound_to(src, sound(CYBER_PING_SOUND, volume = 25))
	if (prob(25))
		system_voice("ping")
	addtimer(new Callback(src, PROC_REF(refresh_view), TRUE), 3)

/mob/observer/cyberspace/proc/show_ping_fx(turf/T)
	if (!client || web_suspended || T.z != z || get_dist(src, T) > CYBER_PING_RANGE * 2)
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PING
	I.alpha = 220
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.2)
	client.images += I
	store_fx += I
	animate(I, transform = CYBER_RING_SCALE(CYBER_PING_RANGE * 2), alpha = 0, time = 14, easing = SINE_EASING)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 16)

/mob/observer/cyberspace/proc/drop_fx(image/I)
	if (client)
		client.images -= I
	store_fx -= I


// ---------------------------------------------------------------------------
// ЭФФЕКТЫ В РЕАЛЬНОМ МИРЕ
// ---------------------------------------------------------------------------
/proc/cyber_sparks(atom/target, amount = 3)
	if (QDELETED(target))
		return
	sparks(amount, 1, get_turf(target))


// ===========================================================================
// РАЗДЕЛ «avatar»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДВИЖЕНИЕ АВАТАРА: свободный полёт по проходимым тайлам Веба. Лёд (стены) не
// пускает, пустота (космос/открытое пространство) не пускает, между палубами --
// только лифты. Базовый список обработчиков /mob содержит "death" (для мёртвого
// клиента он зовёт ghostize()), а наблюдатели всегда DEAD, поэтому список подменён.
// ---------------------------------------------------------------------------
/datum/movement_handler/mob/cyberspace
	var/next_step = 0

/datum/movement_handler/mob/cyberspace/DoMove(direction, mob/mover, is_external)
	if (is_external)
		return MOVEMENT_HANDLED
	if (world.time < next_step)
		return MOVEMENT_HANDLED
	var/mob/observer/cyberspace/C = mover
	if (istype(C) && (!(direction & (UP | DOWN)) || C.climbs))
		C.cyber_step(direction)
	next_step = world.time + (istype(C) ? C.step_delay() : CYBER_MOVE_DELAY)
	return MOVEMENT_HANDLED


// ---------------------------------------------------------------------------
// АВАТАР
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	name = "web avatar"
	icon = CYBER_ICON
	icon_state = "avatar"
	color = CYBER_COLOR_AVATAR
	density = FALSE
	invisibility = INVISIBILITY_OBSERVER
	see_invisible = SEE_INVISIBLE_OBSERVER
	ghost_image_flag = GHOST_IMAGE_NONE
	movement_handlers = list(/datum/movement_handler/mob/cyberspace)

	var/mob/living/carbon/human/body
	var/obj/machinery/power/apc/entry_apc
	var/turf/entry_turf
	var/obj/item/cyber_datajack/jack
	var/obj/item/organ/internal/augment/active/cyberdeck/deck
	var/obj/item/card/id/idcard
	var/singleton/cyber_web/web
	var/list/allowed_z

	var/leaving = FALSE
	var/was_resting = FALSE
	var/last_damage = 0
	var/session_end = 0
	var/session_warned = FALSE
	var/next_refresh = 0
	var/next_hack = 0
	var/next_bump = 0
	var/list/cooldowns = list()   // "тип скрипта" -> время готовности

	/// ходит ли между палубами без лифта (наблюдатель из «admin_panel»)
	var/climbs = FALSE
	/// устройство -> до какого времени раннер чует его сам, без пинга
	var/list/sensed = list()
	var/list/visible = list()     // turf -> TRUE (текущая линия зрения)
	var/list/linked = list()      // obj -> время истечения соединения (личное)

	// Установка прокси
	var/obj/job_target
	var/job_steps = 0
	// Соединения и брутфорс
	var/next_connect = 0
	var/connect_spam = 0
	var/last_connect_click = 0
	// Сессия с камерой/интеркомом
	var/device_kind
	var/obj/device_target
	var/obj/effect/cyber_ear/ear
	var/web_suspended = FALSE
	var/next_speech = 0

	// Клиентские слои (ключ -> image)
	var/list/shown_floor = list()
	var/list/shown_ice = list()
	var/list/shown_lines = list()
	var/list/shown_pads = list()
	var/list/shown_decor = list()
	var/list/shown_nodes = list()     // узлы с иконкой
	var/list/shown_labels = list()    // узлы с NID: подпись вместо иконки
	var/list/label_text = list()      // ключ подписи -> нарисованный текст
	var/list/shown_actors = list()
	var/list/shown_purge = list()     // зона надвигающегося сброса (красная пульсация)
	var/list/store_fx = list()
	/// obj -> режим иконки узла: "glyph" (обычная) / "blink" (мигающая метка вместо иконки)
	var/list/node_mode = list()
	/// тайл под курсором: иконка раскрытого пингом узла видна только при наведении
	var/turf/hover_turf
	/// полуразмеры области отрисовки (экран клиента + запас), обновляются в refresh_view
	var/view_hx = 10
	var/view_hy = 8
	/// "тип-ступень" -> list(цвет, альфа): затухание льда к краю экрана
	var/list/fade_cache = list()
	/// turf -> /singleton/cyber_decor или FALSE: бросок кубика на тайл делается один раз
	var/list/decor_roll = list()

	// HUD
	var/obj/screen/cyber_void/hud_void
	var/obj/screen/cyber_void/backdrop/hud_backdrop
	var/list/hud_dust
	var/obj/screen/cyber_text/status/hud_status
	var/obj/screen/cyber_button/stop/hud_stop


/mob/observer/cyberspace/Initialize()
	. = ..()
	plane = CYBER_PLANE_WEB
	layer = CYBER_LAYER_AVATAR
	web = GET_SINGLETON(/singleton/cyber_web)


/mob/observer/cyberspace/Destroy()
	if (!leaving && body)
		jack_out(CYBER_EXIT_FORCED)
	web.unregister_runner(src)
	QDEL_NULL(ear)
	teardown_view()
	QDEL_NULL(idcard)
	body = null
	entry_apc = null
	jack = null
	deck = null
	device_target = null
	job_target = null
	return ..()


// Запасной путь движения, если билд обходит movement handlers
/mob/observer/cyberspace/Move(atom/newloc, direct)
	if (direct)
		cyber_step(direct)
	return FALSE


// ---------------------------------------------------------------------------
// Подключение
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	body = H
	entry_apc = A
	jack = J
	deck = H.get_cyberdeck()
	if (!deck || !H.ckey)
		return FALSE
	// APC висит в стене (= лёд), поэтому точка входа -- ближайший проходимый тайл
	entry_turf = web.nearest_enterable(get_turf(A))
	if (!entry_turf)
		to_chat(H, SPAN_WARNING("The handshake fails: there is nowhere to anchor an entry point."))
		return FALSE
	allowed_z = GetConnectedZlevels(entry_turf.z)
	J.session = src
	real_name = "[H.real_name] (web)"
	SetName(real_name)
	last_damage = H.getBruteLoss() + H.getFireLoss()
	session_end = world.time + CYBER_SESSION_LIMIT
	forceMove(entry_turf)
	was_resting = H.resting
	H.resting = TRUE           // тело оседает на месте (без паралича: он выбил бы кабель из руки)
	web.register_runner(src)   // до переноса клиента: Login() уже рисует общее состояние
	ckey = H.ckey              // клиент переходит в аватар
	if (!client)
		web.unregister_runner(src)
		J.session = null
		H.resting = was_resting
		return FALSE
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	return TRUE


/mob/observer/cyberspace/Login()
	..()
	setup_view()


/mob/observer/cyberspace/Logout()
	..()
	if (!leaving && !remote)
		web_kick(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")



// ---------------------------------------------------------------------------
// Права и интерфейсы. Раннер -- не силикон: работать можно только с тем, с чем
// установлено соединение через прокси (и пока этот прокси жив).
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/incapacitated(incapacitation_flags = INCAPACITATION_DEFAULT)
	return 0

/mob/observer/cyberspace/direct_machine_interface(obj/machinery/machine)
	return TRUE

/mob/observer/cyberspace/proc/cyber_topic_status(src_object)
	if (!client || leaving)
		return STATUS_CLOSE
	var/obj/O = src_object
	if (!istype(O))
		return STATUS_CLOSE
	return can_reach(O) ? STATUS_INTERACTIVE : STATUS_CLOSE

/mob/observer/cyberspace/default_can_use_topic(src_object)
	return cyber_topic_status(src_object)

/mob/observer/cyberspace/shared_nano_interaction()
	return STATUS_INTERACTIVE

/mob/observer/cyberspace/check_physical_distance(src_object)
	return cyber_topic_status(src_object)

/mob/observer/cyberspace/default_can_use_tgui_topic(src_object)
	return cyber_topic_status(src_object)

/mob/observer/cyberspace/shared_tgui_interaction(src_object)
	return STATUS_INTERACTIVE

/mob/observer/cyberspace/GetIdCard()
	if (!idcard)
		idcard = new /obj/item/card/id(src)
		idcard.access = get_all_station_access()
		idcard.registered_name = "Web Avatar"
	return idcard

/mob/observer/cyberspace/GetAccess()
	return get_all_station_access()


/// Есть живое соединение с объектом и его накрывает прокси.
/mob/observer/cyberspace/proc/can_reach(obj/O)
	if (QDELETED(O) || get_z(O) != z)
		return FALSE
	return (linked[O] > world.time) && web.proxy_covering(O)


// ---------------------------------------------------------------------------
// Шаг
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/cyber_step(direction)
	if (leaving || !client)
		return
	if (device_kind == "camera")
		stop_device_session()          // шаг прекращает просмотр камеры
		return
	var/turf/dest = get_step(src, direction)
	if (!dest)
		return
	// по диагонали -- только если проходимы оба соседних тайла (углы не срезаем)
	if (direction & (direction - 1))
		var/turf/a = get_step(src, direction & (NORTH | SOUTH))
		var/turf/b = get_step(src, direction & (EAST | WEST))
		if (!web.can_enter(a) || !web.can_enter(b))
			bump(dest)
			return
	if (!web.can_enter(dest) || !(dest.z in allowed_z))
		bump(dest)
		return
	set_dir(direction)
	var/turf/old = loc
	forceMove(dest)
	avatar_trail(old)
	noise_check()
	if (world.time >= next_refresh)
		refresh_view()


/// Упёрся в лёд: только вспышка блока, без сообщений (это стена).
/mob/observer/cyberspace/proc/bump(turf/dest)
	if (!web.ice_level(dest) || world.time < next_bump)
		return
	next_bump = world.time + 3
	var/image/I = shown_ice[dest]
	if (I)
		var/base = I.color   // цвет уже учитывает затухание по расстоянию
		animate(I, color = "#ffffff", time = 1)
		animate(color = base, time = 5)


// ---------------------------------------------------------------------------
// Вид: пустота, пыль, HUD и слои Веба
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/setup_view()
	if (!client)
		return
	set_sight(CYBER_SIGHT)
	see_invisible = SEE_INVISIBLE_OBSERVER
	add_web_renderers()

	hud_backdrop = new
	client.screen += hud_backdrop
	hud_void = new
	client.screen += hud_void
	var/list/vsz = cyber_view_size(client)
	hud_dust = list()
	for (var/i = 1 to round(14 * vsz[1] * vsz[2] / 225))   // плотность как раньше на 15x15
		var/obj/screen/cyber_dust/D = new
		D.scatter(vsz[1], vsz[2])
		hud_dust += D
		client.screen += D
	hud_stop = new
	console_hud_show(TRUE)

	setup_style()
	refresh_view(TRUE)
	refresh_cyber_hud()
	loading_screen()           // «loading»
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))
	addtimer(new Callback(src, PROC_REF(system_voice), "enter", TRUE), loading_time + 2 SECONDS)


/mob/observer/cyberspace/proc/all_stores()
	return list(shown_floor, shown_ice, shown_lines, shown_pads, shown_decor, shown_nodes, shown_labels, shown_actors, shown_purge)


/mob/observer/cyberspace/proc/teardown_view()
	teardown_style()
	if (client)
		for (var/list/store in all_stores())
			for (var/key in store)
				client.images -= store[key]
		for (var/image/I in store_fx)
			client.images -= I
		client.screen -= hud_backdrop
		client.screen -= hud_void
		client.screen -= hud_status
		client.screen -= hud_stop
		for (var/obj/screen/D in hud_dust)
			client.screen -= D
		console_hud_show(FALSE)
		close_console_window()
		remove_web_renderers()
	for (var/list/store in all_stores())
		store.Cut()
	store_fx.Cut()
	node_mode.Cut()
	hover_turf = null
	QDEL_NULL(hud_backdrop)
	QDEL_NULL(hud_void)
	QDEL_NULL(hud_status)
	QDEL_NULL(hud_stop)
	QDEL_NULL_LIST(hud_dust)
	QDEL_NULL_LIST(hud_console)


/// Создать/обновить image на слое и вернуть его.
/mob/observer/cyberspace/proc/place(list/store, key, atom/at, state, layer_val, col, alpha_val = 255)
	var/image/I = store[key]
	if (!I)
		I = image(CYBER_ICON, at, state)
		I.plane = CYBER_PLANE_WEB
		I.layer = layer_val
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		center_on(I, at)
		pin(I, at)
		store[key] = I
		client.images += I
	else
		pin(I, at)                     // носитель сменился (КПК переложили)
	if (I.icon_state != state)
		I.icon_state = state
	if (I.color != col)
		I.color = col
	if (!isnull(alpha_val) && I.alpha != alpha_val)   // null: альфой управляет анимация
		I.alpha = alpha_val
	return I


/// Подпись узла (NID) цифровым шрифтом.
/mob/observer/cyberspace/proc/place_label(key, obj/at, text, col, alpha_val)
	var/image/I = shown_labels[key]
	if (!I)
		I = image(loc = at)
		I.plane = CYBER_PLANE_TEXT   // вне bloom: текст чёткий
		I.layer = CYBER_LAYER_NODE
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.appearance_flags = PIXEL_SCALE
		shown_labels[key] = I
		label_text -= key
		pin(I, at)
		client.images += I
		// подпись "проявляется" и потом слегка парит, как голограмма
		I.alpha = 0
		animate(I, alpha = alpha_val, time = 4)
		animate(I, pixel_y = 2, time = 14, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
		animate(pixel_y = -1, time = 14, easing = SINE_EASING)
	else
		pin(I, at)
	if (label_text[key] != text)
		label_text[key] = text
		cyber_draw_text(I, text, 12)
	if (I.color != col)
		I.color = col
	if (I.alpha != alpha_val)
		I.alpha = alpha_val
	return I


/// Убрать из клиента всё, чего нет в keep.
/mob/observer/cyberspace/proc/prune(list/store, list/keep)
	var/list/drop = list()
	for (var/key in store)
		if (!keep[key])
			drop += key
	for (var/key in drop)
		client.images -= store[key]
		store -= key


/// Что видно отсюда.
/mob/observer/cyberspace/proc/seen_turfs(turf/T)
	return web.compute_visible(T, view_hx, view_hy)

/mob/observer/cyberspace/proc/refresh_view(force = FALSE)
	if (!client || leaving || web_suspended)
		return
	var/turf/T = get_turf(src)
	if (!T)
		return
	next_refresh = world.time + 2
	next_full = world.time + CYBER_FULL_REDRAW
	seen_rev = web.view_rev
	seen_from = T
	update_view_extent()
	visible = seen_turfs(T)
	sync_tiles()
	tiles_fresh = TRUE
	sync_fortresses()
	tiles_fresh = FALSE
	sync_nodes()
	sync_actors(T)

/mob/observer/cyberspace
	/// когда перерисовать плитки, даже если ничего не случилось (лёд отрастает сам)
	var/next_full = 0
	var/seen_rev = -1
	var/turf/seen_from
	/// TRUE, пока идёт полная перерисовка: слои, которые перебирают все плитки, работают только тогда
	var/tiles_fresh = FALSE
	/// тайлы, на которых сейчас нарисованы узлы
	var/list/node_spots = list()

/// Такт: плитки стоят на месте, поэтому их не трогаем; движется только то, что живёт поверх.
/mob/observer/cyberspace/proc/tick_view()
	if (loc != seen_from || world.time >= next_full || seen_rev != web.view_rev)
		refresh_view()
		return
	if (!client || leaving || web_suspended)
		return
	sync_fortresses()
	sync_nodes()
	sync_actors(loc)


/// Полуразмеры области отрисовки: весь экран клиента (19x15, 17x15, 15x15...) + запас,
/// чтобы Веб доходил до краёв экрана, а тайлы у края не появлялись/исчезали на глазах.
/mob/observer/cyberspace/proc/update_view_extent()
	var/list/vsz = cyber_view_size(client)
	view_hx = min(CYBER_DRAW_MAX, round((vsz[1] - 1) / 2) + CYBER_DRAW_MARGIN)
	view_hy = min(CYBER_DRAW_MAX, round((vsz[2] - 1) / 2) + CYBER_DRAW_MARGIN)


/// Насколько тайл близко к раннеру: CYBER_FADE_STEPS -- вплотную, 0 -- край экрана и дальше. Считается вместе с видимостью.
/mob/observer/cyberspace/proc/closeness(turf/T)
	return max(0, visible[T] - 1)


/// Вид льда на ступени близости: list(цвет, альфа). Ближе -- плотнее, ярче и непрозрачнее;
/// у края экрана лёд тусклый (цвет уходит к фону) и почти прозрачный.
/mob/observer/cyberspace/proc/ice_look(ice, level)
	var/hard = ice > 1
	var/key = "ice[ice]-[level]"
	var/list/look = fade_cache[key]
	if (!look)
		var/t = level / CYBER_FADE_STEPS
		var/base = (ice > 4) ? CYBER_COLOR_DARK : (ice > 3) ? CYBER_COLOR_MIL : (ice > 2) ? CYBER_COLOR_ICE_BLACK : (hard ? CYBER_COLOR_ICE_HARD : CYBER_COLOR_ICE)
		var/near_alpha = hard ? 255 : CYBER_ICE_ALPHA_NEAR
		look = list(
			BlendRGB(CYBER_COLOR_FAR, base, 0.3 + 0.7 * t),
			round(CYBER_ICE_ALPHA_FAR + (near_alpha - CYBER_ICE_ALPHA_FAR) * (t ** 1.4)))
		fade_cache[key] = look
	return look


/// Цвет плитки там, где сигнала не хватает: серая пыль, у соседних тайлов разная.
/mob/observer/cyberspace/proc/dead_color(col, turf/T, loss)
	var/grain = cyber_hash(T, 27) % 3
	var/key = "dead-[col]-[loss]-[grain]"
	if (!fade_cache[key])
		fade_cache[key] = BlendRGB(col, grain ? (grain == 1 ? "#3a4145" : "#1b1f22") : "#07090a", min(1, loss + 0.2))
	return fade_cache[key]

/mob/observer/cyberspace/proc/floor_alpha(level)
	return round(CYBER_FLOOR_ALPHA_FAR + (CYBER_FLOOR_ALPHA_NEAR - CYBER_FLOOR_ALPHA_FAR) * level / CYBER_FADE_STEPS)


/// Плитки разные, но у каждого тайла всегда одна и та же.
/proc/cyber_ice_state(turf/T, ice)
	switch (ice)
		if (1)
			var/n = cyber_hash(T, 21) % 3
			return n ? "ice_[n + 1]" : "ice"
		if (2)
			return "ice_hard"
		if (3)
			return "ice_black"
	return "ice_mil"

/proc/cyber_floor_state(turf/T)
	var/n = cyber_hash(T, 22) % 12
	return n > 1 ? "floor_[n]" : (n ? "floor_alt" : "floor")


/// Красная пульсация на тайле, который накроет сброс.
/mob/observer/cyberspace/proc/show_purge_tile(turf/T)
	var/fresh = !shown_purge[T]
	var/image/I = place(shown_purge, T, T, "ice", CYBER_LAYER_ICE + 0.5, CYBER_COLOR_PURGE, null)
	if (fresh)
		I.alpha = 40
		animate(I, alpha = 150, time = 4, loop = -1, easing = SINE_EASING)
		animate(alpha = 40, time = 4, easing = SINE_EASING)


/// Пол, лёд, магистрали связи, лифты и декор на видимых тайлах.
/mob/observer/cyberspace/proc/sync_tiles()
	var/list/keep_floor = list()
	var/list/keep_ice = list()
	var/list/keep_line = list()
	var/list/keep_pad = list()
	var/list/keep_decor = list()
	var/list/keep_purge = list()
	var/list/proxied = web.proxied_areas
	var/list/zlifts = web.lifts_on(z)
	var/list/purge_list = web.purges
	for (var/turf/T in visible)
		var/level = closeness(T)
		var/loss = round(web.signal_loss_at(T), 0.1)      // где связь плоха, Сеть серая и зернистая: видно издали
		if (length(purge_list))
			for (var/datum/cyber_purge/P as anything in purge_list)
				if (P.turfs[T])
					keep_purge[T] = TRUE
					show_purge_tile(T)
					break
		var/ice = web.ice_level(T)
		if (ice)
			keep_ice[T] = TRUE
			var/list/look = ice_look(ice, level)
			var/col = look[1]
			var/cracked = web.ice_crack(T)    // 0..1: трещины от ледокола светлеют
			if (cracked)
				col = BlendRGB(col, "#ffffff", cracked * 0.6)
			if (loss >= 0.2)
				col = dead_color(col, T, loss)
			var/image/was = shown_ice[T]
			place(shown_ice, T, T, (was && ice <= 1 && copytext(was.icon_state, 1, 6) != "ice_h") ? was.icon_state : cyber_ice_state(T, ice), CYBER_LAYER_ICE, col, look[2])
			continue
		if (cyber_is_void(T) ? !web.can_enter(T) : web.in_void(T))    // льда здесь нет, это уже проверено
			continue
		keep_floor[T] = TRUE
		// отсек под прокси APC подсвечивается; по свежей плитке пускаем волну
		var/floor_col = web.floor_tint(T) || (proxied[T.loc] ? CYBER_COLOR_PROXY : CYBER_COLOR_FLOOR)
		if (loss >= 0.2)
			floor_col = dead_color(floor_col, T, loss)
		var/image/old_floor = shown_floor[T]
		var/fresh_floor = !old_floor || old_floor.color != floor_col   // новая плитка или сменился цвет отсека
		var/image/FI = place(shown_floor, T, T, old_floor ? old_floor.icon_state : cyber_floor_state(T), CYBER_LAYER_FLOOR, floor_col, floor_alpha(level))
		if (fresh_floor && !(cyber_hash(T, 24) % CYBER_FLOOR_ALIVE))
			floor_wave(FI, T, floor_col, TRUE)
		var/occupied = (T == entry_turf)
		var/list/streams_here = web.stream_index[T]
		if (streams_here)
			occupied = TRUE
			for (var/datum/cyber_stream/S in streams_here)
				var/key = "\ref[T]-\ref[S]"
				keep_line[key] = TRUE
				// последние 10 секунд жизни магистраль тускнеет: скоро распадётся
				var/image/LI = place(shown_lines, key, T, "line_[streams_here[S]]", CYBER_LAYER_LINE, S.channel.color, ((S.expire - world.time) < 100) ? 110 : 235)
				LI.pixel_x = S.lane
				LI.pixel_y = S.lane
		if (T in zlifts)
			var/list/links = web.elevator_links(T)
			if (links)
				occupied = TRUE
				keep_pad[T] = TRUE
				var/st = (links["up"] && links["down"]) ? "elevator_ud" : (links["up"] ? "elevator_u" : "elevator_d")
				var/fresh = !shown_pads[T]
				var/image/PI = place(shown_pads, T, T, st, CYBER_LAYER_PAD, CYBER_COLOR_PAD, 255)
				if (fresh)   // лифт "проявляется" на новом месте
					PI.alpha = 0
					animate(PI, alpha = 255, time = 8)
		if (!occupied)
			var/roll = decor_roll[T]
			if (isnull(roll))
				roll = cyber_pick_decor(T, T.loc)
				decor_roll[T] = roll ? roll : FALSE
			if (roll)
				var/singleton/cyber_decor/D = roll
				keep_decor[T] = TRUE
				if (!shown_decor[T])
					var/image/DI = D.make(T, T.loc)
					shown_decor[T] = DI
					client.images += DI
	prune(shown_floor, keep_floor)
	prune(shown_ice, keep_ice)
	prune(shown_lines, keep_line)
	prune(shown_pads, keep_pad)
	prune(shown_decor, keep_decor)
	prune(shown_purge, keep_purge)


/// Узлы. Без PING их не видно вообще. Видны: раскрытые пингом (общий список, 10 с),
/// соединённые (личный список) и хосты прокси (видны всем раннерам).
/// Узел с NID рисуется подписью "AL1234" вместо иконки.
/mob/observer/cyberspace/proc/sync_nodes()
	var/list/keep_icon = list()
	var/list/keep_label = list()
	var/list/cands = list()
	for (var/obj/O in web.revealed)
		cands[O] = TRUE
	for (var/obj/O in linked)
		cands[O] = TRUE
	for (var/obj/O in sensed)
		cands[O] = TRUE
	for (var/datum/cyber_proxy/P in web.proxies)
		if (!QDELETED(P.target))
			cands[P.target] = TRUE
	node_spots = list()
	for (var/obj/O in cands)
		// КПК в кармане рисуется на том, кто его несёт, и ходит вместе с ним
		var/atom/movable/AN = QDELETED(O) ? null : cyber_anchor(O)
		if (!AN || AN.z != z || get_dist(src, AN) > CYBER_NODE_VIEW || web.in_void(get_turf(AN)))
			continue
		var/singleton/cyber_node/N = web.node_for(O)
		if (!N)
			continue
		var/is_linked = (linked[O] > world.time)
		var/is_proxy = web.proxy_on(O) ? TRUE : FALSE
		var/shown_until = web.reveal_end(O)
		var/felt = (sensed[O] > world.time)
		if (!is_linked && !is_proxy && !shown_until && !felt)
			continue
		var/col = CYBER_COLOR_DETECTED
		var/a = 255
		if (!is_linked && !is_proxy && (shown_until - world.time) < 20)
			a = 110                       // узел вот-вот скроется
		if (is_linked)
			col = CYBER_COLOR_LINKED
		if (is_proxy)
			col = CYBER_COLOR_PROXY
		if (N.is_dead(O))
			col = CYBER_COLOR_DEAD
			a = min(a, 130)
		node_spots[AN.loc] = TRUE
		remember_device(O)            // NID увиденного устройства годится для консоли
		// Раскрытый только пингом узел: подпись NID (настоящий у NTOS и ntnet, у остальных --
		// псевдо-NID Веба), иконка -- лишь под курсором (NID тогда убирается, чтобы её было видно).
		// Соединённые узлы и хосты прокси -- иконка и NID (для консоли).
		var/ping_only = !is_linked && !is_proxy
		var/hovered = (hover_turf == AN.loc)
		if (ping_only && !hovered && felt && !shown_until)      // чутьё ИИ: тусклый знак без подписи
			keep_icon[O] = TRUE
			set_node_mode(cyber_follow(place(shown_nodes, O, AN, N.status_state(O), CYBER_LAYER_NODE, col, a), AN), O, "felt", a)
		else if (ping_only && !hovered)
			keep_label[O] = TRUE
			cyber_follow(place_label(O, AN, web.nid_of(O), col, a), AN)
		else
			keep_icon[O] = TRUE
			set_node_mode(cyber_follow(place(shown_nodes, O, AN, N.status_state(O), CYBER_LAYER_NODE, col, a), AN), O, "glyph", a)
			if (!hovered)
				keep_label[O] = TRUE
				cyber_follow(place_label(O, AN, web.nid_of(O), col, a), AN)
	prune(shown_nodes, keep_icon)
	prune(shown_labels, keep_label)
	for (var/key in label_text.Copy())
		if (!shown_labels[key])
			label_text -= key
	for (var/O in node_mode.Copy())
		if (!shown_nodes[O])
			node_mode -= O


/// Переключить иконку узла между обычной и маленькой мигающей меткой.
/mob/observer/cyberspace/proc/set_node_mode(image/I, obj/O, mode, a)
	if (node_mode[O] == mode)
		return
	node_mode[O] = mode
	animate(I)          // остановить мигание, если было
	if (mode == "blink")
		I.transform = matrix(0.4, 0, 0, 0, 0.4, 0)
		I.alpha = 40
		animate(I, alpha = 210, time = 5, loop = -1)
		animate(alpha = 40, time = 5)
	else
		// узел "собирается" из точки и дальше парит: кристалл данных над полом
		I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
		I.alpha = 0
		animate(I, transform = matrix(), alpha = a, time = 4, easing = BACK_EASING | EASE_OUT)
		if (mode == "felt")      // своих у ИИ полный отсек: парят только те, с кем работают
			return
		animate(I, pixel_y = 3, time = 12, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
		animate(pixel_y = 0, time = 12, easing = SINE_EASING)


/// Курсор переехал на другой тайл: перерисовать узлы (иконка видна только под курсором).
/mob/observer/cyberspace/proc/cyber_hover(atom/A)
	var/turf/T = istype(A) ? get_turf(A) : null
	if (T == hover_turf)
		return
	var/turf/old = hover_turf
	hover_turf = T
	if (client && !leaving && !web_suspended && ((old && node_spots[old]) || (T && node_spots[T])))
		sync_nodes()
		hover_blip(T)


// Наведение курсора: клиент уже ловит MouseEntered для click handler'ов, дописываем раннера.
/client/MouseEntered(object, location, control, params)
	..()
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.cyber_hover(C.lens_target(object, params))


/// Точка входа, зоны прокси, люди с аугментами и другие раннеры.
/mob/observer/cyberspace/proc/sync_actors(turf/T0)
	var/list/keep = list()
	if (entry_turf)
		keep["entry"] = TRUE
		place(shown_actors, "entry", entry_turf, "entry", CYBER_LAYER_PAD, CYBER_COLOR_ENTRY, 255)
	// радиус прокси консоли (у APC подсвечен весь отсек -- см. sync_tiles)
	for (var/datum/cyber_proxy/P in web.proxies)
		// зона прокси на КПК висит на носителе и ходит вместе с ним
		var/atom/movable/PA = ((P.area && !P.wide) || QDELETED(P.target)) ? null : cyber_anchor(P.target)
		if (!PA || PA.z != z || get_dist(src, PA) > CYBER_VIEW_RANGE + P.radius())
			continue
		keep[P] = TRUE
		var/image/RI = cyber_follow(place(shown_actors, P, isturf(PA.loc) && !ismob(PA) ? PA.loc : PA, "ping", CYBER_LAYER_FX, P.wide ? "#ffe27a" : CYBER_COLOR_PROXY, 110), PA)
		var/sz = P.radius() * 2 + 1
		RI.icon = CYBER_RING_ICON
		RI.transform = CYBER_RING_SCALE(sz)
	sync_bodies(T0, keep)
	// другие раннеры видны друг другу
	for (var/mob/observer/cyberspace/O in web.runners)
		if (O == src || QDELETED(O) || !isturf(O.loc) || O.z != z || get_dist(src, O) > max(view_hx, view_hy) || !visible[O.loc])
			continue
		keep[O] = TRUE
		var/image/OI = place(shown_actors, O, O, O.icon_state, CYBER_LAYER_AVATAR, "#ffffff", O.big_avatar ? 255 : 210)   // у сисопа свой аватар
		if (O.big_avatar && OI.icon != O.icon)      // картинка висит на аватаре и берёт его смещение
			OI.icon = O.icon
			OI.pixel_x = 0
			OI.pixel_y = 0
	prune(shown_actors, keep)


// ---------------------------------------------------------------------------
// HUD
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/hud_press(action, slot)
	if (leaving)
		return
	if (action == "stop")
		stop_device_session()


/mob/observer/cyberspace/proc/cyber_sparks_hud_flash()
	if (hud_void)
		animate(hud_void, color = "#88e4e8", time = 1)
		animate(color = "#ffffff", time = 5)


/proc/cyber_bar(value, max_value, length_chars = 10)
	var/filled = max_value ? clamp(round(value / max_value * length_chars), 0, length_chars) : 0
	var/out = ""
	for (var/i = 1 to length_chars)
		out += (i <= filled) ? "|" : "."
	return out


/proc/cyber_clock(ticks)
	var/secs = max(0, round(ticks / 10))
	return "[round(secs / 60)]:[(secs % 60) < 10 ? "0" : ""][secs % 60]"


/mob/observer/cyberspace/proc/status_lines()
	var/list/lines = list()
	lines += "LINK  [cyber_clock(session_end - world.time)]"
	lines += "HEAT  [cyber_bar(deck.heat, deck.max_heat)]"
	lines += "DECK  [deck.integrity_percent()]%"
	for (var/datum/cyber_proxy/P in web.proxies)
		if (P.owner == src)
			lines += "SEED [P.area ? "APC" : "TERM"] [cyber_clock(P.expire - world.time)]"
	if (job_target)
		lines += "[job_kind == "breach" ? "CRACK" : "INJECT"] [cyber_bar(job_steps, job_total())]"
	if (next_connect > world.time)
		lines += "SYNC  [round((next_connect - world.time) / 10, 0.1)]s"
	if (deck)
		for (var/singleton/cyber_script/S in ring_entries())
			var/ready = script_ready_at(S)
			lines += "[S.name][S.stock_max && !deck.endless ? " x[deck.copies(S)]" : ""] [ready > world.time ? "[round((ready - world.time) / 10)]s" : "READY"]"
	if (deck)
		var/list/keys = deck.live_keys()
		for (var/singleton/cyber_channel/C in keys)
			lines += "KEY   [C.name] [cyber_clock(keys[C] - world.time)]"
	if (device_kind)
		lines += "[uppertext(device_kind)] SESSION"
	return lines


/// Сколько секунд осталось до беды, от которой надо бежать (цифра под ногами); null -- всё тихо.
/mob/observer/cyberspace/proc/danger_seconds()
	var/datum/cyber_purge/P = web.purge_threat(src)
	return P ? (P.fire_at - world.time) / 10 : null


/mob/observer/cyberspace/proc/refresh_cyber_hud()
	if (!client || !deck)
		return
	show_danger(danger_seconds())
	console_hud_tick()


// ---------------------------------------------------------------------------
// Клики. Раннер кликает по тайлу: реальный объект под курсором может быть стеной
// или мебелью, поэтому цель выбирается среди того, что показано в Вебе.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/node_at(turf/T)
	for (var/obj/O in T)
		if (shown_nodes[O] || shown_labels[O])
			return O
	// устройства, которые кто-то несёт
	for (var/list/store in list(shown_nodes, shown_labels))
		for (var/obj/O in store)
			var/atom/movable/A = cyber_anchor(O)
			if (A && A != O && A.loc == T)
				return O

/mob/observer/cyberspace/proc/aug_at(turf/T)
	for (var/mob/living/carbon/human/H in T)
		if (shown_actors[H])
			return H


/mob/observer/cyberspace/proc/cyber_call(atom/target, proc_name)
	if (hascall(target, proc_name))
		return call(target, proc_name)(src)
	return FALSE


/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (!client || leaving || web_suspended || !A)
		return
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z)
		return
	var/obj/O = node_at(T)
	var/mob/living/carbon/human/H = O ? null : aug_at(T)

	if (mods["shift"])
		if (O && node_permitted(O, TRUE) && cyber_call(O, "AIShiftClick"))
			return
		web_examine(T, O, H)
		return

	if (O)
		click_node(O, mods)
		return
	if (H)
		hack_human(H)
		return
	if (click_line(T, mods))
		return
	if (click_pad(T))
		return


/// Можно ли сейчас работать с узлом (без вывода причин, если quiet).
/mob/observer/cyberspace/proc/node_permitted(obj/O, quiet = FALSE)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return FALSE
	if (!can_reach(O))
		if (!quiet)
			web_tell(SPAN_WARNING("No live link to the [N.name]."))
		return FALSE
	if (N.is_dead(O))
		if (!quiet)
			web_tell(SPAN_WARNING("The [N.name] is dark: no signal."))
		return FALSE
	var/denial = N.denial(src, O)
	if (denial)
		if (!quiet)
			web_tell(SPAN_WARNING(denial))
		return FALSE
	return TRUE


/mob/observer/cyberspace/proc/click_node(obj/O, list/mods)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return
	if (!can_reach(O))
		try_connect(O)                 // нет соединения: попытка установить его через прокси
		return
	if (!node_permitted(O))
		return
	linked[O] = max(linked[O], world.time + 150)
	if (mods["ctrl"])
		cyber_call(O, "AICtrlClick")
		return
	if (mods["alt"])
		cyber_call(O, "AIAltClick")
		return
	N.interact(src, O)


/mob/observer/cyberspace/proc/click_line(turf/T, list/mods)
	var/list/here = web.stream_index[T]
	if (!here)
		return FALSE
	if (get_dist(src, T) > CYBER_INTERACT_RANGE)
		to_chat(src, SPAN_WARNING("That traffic line is too far away."))
		return TRUE
	var/ix = text2num(mods["icon-x"])
	var/iy = text2num(mods["icon-y"])
	var/datum/cyber_stream/best
	var/best_d = 1e9
	for (var/datum/cyber_stream/S in here)
		var/d = (isnull(ix) || isnull(iy)) ? 0 : min(abs(ix - (16 + S.lane)), abs(iy - (16 + S.lane)))
		if (d < best_d)
			best_d = d
			best = S
	if (best)
		grab_channel_key(best.channel)
	return TRUE


/mob/observer/cyberspace/proc/click_pad(turf/T)
	if (!web.elevator_links(T))
		return FALSE
	use_lift(T, null)
	return TRUE


/// Поездка на лифте (клик по площадке или команда консоли LIFT UP/DOWN).
/// direction: "up" / "down" / null (спросить, если можно в обе стороны).
/mob/observer/cyberspace/proc/use_lift(turf/T, direction)
	var/list/links = web.elevator_links(T)
	if (!links)
		console_error("That lift is offline.")
		return
	if (get_dist(src, T) > 1)
		console_error("Move onto the lift to use it.")
		return
	var/choice = direction
	if (choice && !links[choice])
		console_error("This lift does not go [choice].")
		return
	if (!choice)
		if (links["up"] && links["down"])   // оба пути: выбор лепестками («petals»)
			console_error("Up or down?")
			return
		choice = links["up"] ? "up" : "down"
	// пока лепестки были раскрыты, лифт мог переехать (раз в минуту) или сессия оборваться
	if (leaving || !client)
		return
	if (!web.is_lift(T) || get_dist(src, T) > 1)
		console_error("The lift has drifted away.")
		return
	var/turf/landing = web.lift_landing(T, links[choice])
	if (!landing || !(landing.z in allowed_z))
		console_error("The lift is offline.")
		return
	forceMove(landing)
	lift_fx(choice == "up")
	if (prob(30))
		system_voice("lift")
	console_print("LIFT: [choice].")
	refresh_view(TRUE)


/mob/observer/cyberspace/proc/web_examine(turf/T, obj/O, mob/living/carbon/human/H)
	var/text
	var/ice = web.ice_level(T)
	if (O)
		var/singleton/cyber_node/N = web.node_for(O)
		text = N ? N.describe(O) : "Unknown node."
		if (linked[O] > world.time)
			text += " <b>LINKED</b>."
		else if (web.proxy_covering(O))
			text += " In seed reach."
		else
			text += " Out of seed reach."
	else if (H)
		text = "Meat with hardware in it. "
		if (!H.cyber_ice)
			text += "No ICE at all."
		else if (H.body_ice_open())
			text += "[H.cyber_ice.name]: <b>BREACHED</b>."
		else
			text += "[H.cyber_ice.name], [ceil(H.body_ice_left())] layer\s."
		text += web.proxy_covering(H) ? " In seed reach." : " Out of seed reach."
	else if (ice)
		text = (ice > 1) ? "Hardened ICE: a dense barrier. Nothing passes and nothing is visible beyond it." : "ICE: a frozen barrier of defensive code. Nothing passes and nothing is visible beyond it."
	else if (T == entry_turf)
		text = "ENTRY POINT: the only way back out. Click it from up close."
	else if (web.elevator_links(T))
		text = "A lift. It never stays in one place for long."
	else if (web.stream_index[T])
		text = "A traffic line. Somebody's voices, encrypted."
	else
		text = "Web floor."
	to_chat(src, SPAN_NOTICE(text))


// ---------------------------------------------------------------------------
// Сессия и выходы
// ---------------------------------------------------------------------------
/// Держит ли сессию тело (у ИИ -- ядро). FALSE -- раннера уже выбросило.
/mob/observer/cyberspace/proc/body_holds()
	if (!body || QDELETED(body) || body.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "Your body has flatlined.")
		return FALSE
	deck = body.get_cyberdeck()
	var/damage = body.getBruteLoss() + body.getFireLoss()
	if (!deck)
		jack_out(CYBER_EXIT_FORCED, "Your cyberdeck is gone.")
		return FALSE
	if (!link_ok())
		jack_out(CYBER_EXIT_FORCED, "The datajack link was severed!")
		return FALSE
	if (damage > last_damage + 0.5)
		jack_out(CYBER_EXIT_FORCED, "Your body is under attack - the link tears loose!")
		return FALSE
	last_damage = damage
	return TRUE

/mob/observer/cyberspace/proc/tick()
	if (leaving || QDELETED(src))
		return
	if (!body_holds())
		return
	var/left = session_end - world.time
	if (left <= 0 && !deep && !sink())       // «deepdive»
		jack_out(CYBER_EXIT_FORCED, "The session timed out and the link collapses.")
		return
	if (!session_warned && left < 600)
		session_warned = TRUE
		to_chat(src, SPAN_DANGER("Link time is nearly spent. Return to your entry point."))
		system_voice("time", TRUE)
	deck.heat = max(0, deck.heat - 1)
	if (deck.heat > deck.max_heat * 0.85 && prob(10))
		deck.take_internal_damage(1)
	expire_links()
	process_job()
	check_device_session()
	if (!web_suspended)
		set_sight(CYBER_SIGHT)
		tick_view()
		if (world.time >= next_pulse)
			next_pulse = world.time + CYBER_PULSE_PERIOD
			grid_pulse()
		if (prob(45))
			ice_glint()
		phantom_tick()
		noise_tick()
		sentry_tick()
		ambient_tick()
	forget_stale_devices()
	refresh_cyber_hud()
	refresh_style()
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)


/// Чистый выход: только через точку входа.
/mob/observer/cyberspace/proc/request_exit()
	if (leaving)
		return
	if (!entry_turf || z != entry_turf.z || get_dist(src, entry_turf) > 1)
		to_chat(src, SPAN_WARNING("There is nothing here to leave through."))
		return
	jack_out(CYBER_EXIT_NORMAL)


/mob/observer/cyberspace
	var/emergency_until = 0

/// Аварийный выход откуда угодно: ломает деку и может задеть мозг.
/mob/observer/cyberspace/proc/emergency_exit()
	if (leaving)
		return
	if (world.time > emergency_until)      // команда консоли: подтверждается повтором
		emergency_until = world.time + 5 SECONDS
		console_error("This will hurt. Say it again.")
		return
	web_kick(CYBER_EXIT_EMERGENCY, "You rip yourself out of the Web!")


/mob/observer/cyberspace/proc/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (leaving)
		return
	leaving = TRUE
	abort_job()
	stop_device_session(TRUE)
	web.unregister_runner(src)       // снимает и его прокси (APC снова выглядит целым)
	var/list/last_sight = psy_sight()      // снимок Сети, пока она ещё нарисована
	teardown_view()
	var/mob/living/carbon/human/H = body
	if (H && !QDELETED(H))
		H.resting = was_resting
		if (ckey)
			H.ckey = ckey            // клиент возвращается в тело
		if (H.client)
			cyber_tear_out(H, last_sight, mode != CYBER_EXIT_NORMAL)
			sound_to(H, sound(mode == CYBER_EXIT_NORMAL ? 'sound/machines/sensors/contact_lost.ogg' : 'sound/effects/bsd_zap_1.ogg', volume = 35))
		cyber_voice_to(H, mode == CYBER_EXIT_NORMAL ? "exit" : "kicked")
		if (mode == CYBER_EXIT_NORMAL)
			to_chat(H, SPAN_NOTICE("You disconnect from the Web cleanly."))
		else
			var/forced = (mode == CYBER_EXIT_FORCED)
			if (deck && !QDELETED(deck))
				deck.take_internal_damage(forced ? rand(20, 35) : rand(12, 22))
			cyber_sparks(H, 3)
			to_chat(H, SPAN_DANGER(reason ? reason : "The link collapses."))
			if (prob(forced ? CYBER_FORCED_BRAIN_CHANCE : CYBER_EMERGENCY_BRAIN_CHANCE))
				H.adjustBrainLoss(forced ? rand(8, 18) : rand(5, 12))
				to_chat(H, SPAN_DANGER("A needle of white static drives through your skull."))
			if (forced)
				H.Weaken(3)
	else if (!H)
		leave_bodiless(mode, reason)
	if (jack)
		jack.session = null
		jack = null
	qdel(src)


/// Жив ли физический канал связи (кабель в руке и в APC). Сисоп из кресла переопределяет.
/mob/observer/cyberspace/proc/link_ok()
	return !(QDELETED(jack) || jack.loc != body || !entry_apc || QDELETED(entry_apc) || !body.Adjacent(entry_apc))


// ---------------------------------------------------------------------------
// Большой аватар (ИИ) сам смещён, и всё, что на нём висит, уезжает следом. Возвращаем на середину тайла.
// ---------------------------------------------------------------------------
/proc/center_on(image/I, mob/observer/cyberspace/at)
	if (istype(at) && at.big_avatar)
		I.pixel_x -= at.pixel_x
		I.pixel_y -= at.pixel_y

/// Между палубами -- только лифты: ни «+»/«-», ни глаголы Move Upwards/Down в Сети не работают.
/mob/observer/cyberspace/up()
	set hidden = TRUE
	return

/mob/observer/cyberspace/down()
	set hidden = TRUE
	return


// ===========================================================================
// РАЗДЕЛ «hacking»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛЮДИ С ЖЕЛЕЗОМ В СЕТИ
//  1. Их видно только после PING. Чем больше имплантов, тем ярче силуэт: один протез еле
//     тлеет, полный протез тела или робот светится целиком.
//  2. Взлом работает только в зоне действия прокси.
//  3. Все импланты человека закрыты общим льдом («body_ice»). Каждый щелчок скалывает слой,
//     и на каждый удар лёд отвечает раннеру.
//  4. Лёд снят -- лепестки: каждый имплант отдельно (/singleton/cyber_implant_act).
// ---------------------------------------------------------------------------
#define CYBER_BODY_HEAT       6              // нагрев за удар по льду (сверх ответа самого льда)
#define CYBER_BODY_PAGE       7              // имплантов на одном круге лепестков
#define CYBER_BODY_MARK_TIME  (15 SECONDS)   // сколько взломщик видит цель без пинга после удара

/// Железо, до которого можно дотянуться из Сети и со стола. Мозги, корпус и голова не в счёт.
/obj/item/organ/proc/cyber_hackable()
	return BP_IS_ROBOTIC(src) && !(status & (ORGAN_DEAD|ORGAN_CUT_AWAY))

/obj/item/organ/internal/mmi_holder/cyber_hackable()
	return FALSE

/obj/item/organ/internal/posibrain/cyber_hackable()
	return FALSE

/obj/item/organ/internal/shackles/cyber_hackable()
	return FALSE

/obj/item/organ/external/cyber_hackable()
	return ..() && !is_stump() && (organ_tag in list(BP_L_ARM, BP_R_ARM, BP_L_HAND, BP_R_HAND, BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT))

/mob/living/carbon/human/proc/cyber_hardware()
	. = list()
	for (var/obj/item/organ/internal/I in internal_organs)
		if (I.cyber_hackable())
			. += I
	for (var/obj/item/organ/external/E in organs)
		if (E.cyber_hackable())
			. += E

/// Сколько железа в человеке. Протез считается один раз, сколько бы частей в нём ни было.
/mob/living/carbon/human/proc/cyber_metal()
	. = 0
	for (var/obj/item/organ/internal/I in internal_organs)
		if (BP_IS_ROBOTIC(I))
			.++
	for (var/obj/item/organ/external/E in organs)
		if (BP_IS_ROBOTIC(E) && !BP_IS_ROBOTIC(E.parent))
			.++

/proc/cyber_is_augmented(mob/living/carbon/human/H)
	return istype(H) && H.cyber_metal() > 0

/// "left arm", "mechanical muscles / right leg"
/obj/item/organ/proc/cyber_place()
	return name

/obj/item/organ/internal/cyber_place()
	var/obj/item/organ/external/E = owner ? owner.get_organ(parent_organ) : null
	return E ? "[name] / [E.name]" : name


// ---------------------------------------------------------------------------
// Видимость
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// человек или киборг -> list(с какого, до какого времени виден после пинга)
	var/list/bodies_seen = list()

/mob/observer/cyberspace
	/// кого раннер ломает: такая цель видна ему и без пинга
	var/mob/living/carbon/human/hack_mark
	var/hack_mark_until = 0
	/// подпись лепестка -> имплант
	var/list/implant_menu

/mob/observer/cyberspace/Destroy()
	hack_mark = null
	implant_menu = null
	return ..()

/mob/observer/cyberspace/do_ping()
	. = ..()
	for (var/mob/living/old in web.bodies_seen.Copy())
		var/list/times = web.bodies_seen[old]
		if (QDELETED(old) || times[2] < world.time)
			web.bodies_seen -= old
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/mob/living/carbon/human/H in get_area(src))
		if (!ping_covers(H.loc) || H == body || !isturf(H.loc) || !cyber_is_augmented(H))
			continue
		var/start = world.time + get_dist(T, H)
		web.bodies_seen[H] = list(start, start + CYBER_DETECT_TIME)
		found++
	// киборгов видно, но взломать их нельзя; оболочки и ботов показывает «puppets»
	for (var/mob/living/silicon/robot/R in get_area(src))
		if (ping_covers(R.loc) && !cyber_puppet_kind(R))
			var/start = world.time + get_dist(T, R)
			web.bodies_seen[R] = list(start, start + CYBER_DETECT_TIME)
	if (found)
		console_print("PING: [found] implant signature\s.", CYBER_COLOR_AUGMENTED)

/mob/observer/cyberspace/proc/body_visible(mob/living/H)
	if (H == hack_mark && world.time < hack_mark_until)
		return TRUE
	var/list/times = web.bodies_seen[H]
	return times && world.time >= times[1] && world.time < times[2]

/// Кого вообще проверять: раскрытых пингом и свою цель, а не всё, что лежит вокруг.
/mob/observer/cyberspace/proc/body_candidates()
	. = list()
	for (var/mob/living/carbon/human/H in web.bodies_seen)
		. += H
	if (hack_mark && world.time < hack_mark_until)
		. |= hack_mark

/mob/observer/cyberspace/proc/sync_bodies(turf/T0, list/keep)
	for (var/mob/living/silicon/robot/R in web.bodies_seen)
		if (QDELETED(R) || R.z != z || !isturf(R.loc) || !visible[R.loc] || !body_visible(R))
			continue
		keep[R] = TRUE
		var/image/RI = place(shown_actors, R, R, "body_full", CYBER_LAYER_ACTOR, "#f0cae0", 255)
		RI.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	for (var/mob/living/carbon/human/H in body_candidates())
		if (H == body || H.z != z || !isturf(H.loc) || !visible[H.loc] || !body_visible(H))
			continue
		var/metal = H.cyber_metal()
		if (!metal)
			continue
		var/full = H.isSynthetic()
		var/state = full ? "body_full" : (metal > 3 ? "body_wired" : "body_trace")
		var/glow = full ? 255 : min(215, 80 + (metal - 1) * 22)
		keep[H] = TRUE
		var/image/I = place(shown_actors, H, H, state, CYBER_LAYER_ACTOR, full ? "#f0cae0" : CYBER_COLOR_AUGMENTED, glow)
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
		// лёд вокруг силуэта: цвет -- какой именно, трещины -- сколько осталось
		sync_hacked(H, keep)
		var/singleton/cyber_body_ice/ice = H.cyber_ice
		if (!ice)
			continue
		var/key = "\ref[H]-ice"
		keep[key] = TRUE
		var/ice_state = "body_open"
		if (!H.body_ice_open())
			ice_state = "body_ice_[clamp(4 - ceil(3 * H.body_ice_left() / ice.layers), 1, 3)]"
		var/ice_glow = (H == hack_mark && world.time < hack_mark_until) ? 230 : max(35, round(glow * 0.5))
		I = place(shown_actors, key, H, ice_state, CYBER_LAYER_ACTOR + 0.1, ice.color, ice_glow)
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM


// ---------------------------------------------------------------------------
// Взлом
// ---------------------------------------------------------------------------
/// Почему до человека сейчас не дотянуться; null -- можно.
/mob/observer/cyberspace/proc/body_denial(mob/living/carbon/human/H)
	if (QDELETED(H) || H.z != z || get_dist(src, H) > CYBER_INTERACT_RANGE)
		return "The signature is too far away."
	if (!body_visible(H))
		return "The signature is gone. PING again."
	if (!web.proxy_covering(H))
		return "No proxy covers that signature. Lure them into one, or plant it closer."
	return null

/mob/observer/cyberspace/proc/hack_human(mob/living/carbon/human/H)
	var/denial = body_denial(H)
	if (denial)
		console_error(denial)
		return
	if (!length(H.cyber_hardware()))
		console_error("Nothing in there answers.")
		return
	if (H.body_ice_open())
		open_implants(H)
		return
	if (world.time < next_hack)
		console_error("Your intrusion routines are still cooling down.")
		return
	if (!deck.can_take(CYBER_BODY_HEAT))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(CYBER_BODY_HEAT)
	next_hack = world.time + CYBER_HACK_COOLDOWN
	strike_body_ice(H, 1)

/// Удар по льду человека. power -- сколько слоёв снимает обычная дека.
/mob/observer/cyberspace/proc/strike_body_ice(mob/living/carbon/human/H, power)
	var/singleton/cyber_body_ice/ice = H.cyber_ice
	if (!ice || H.body_ice_open())
		return
	var/turf/T = get_turf(H)
	hack_mark = H
	hack_mark_until = world.time + CYBER_BODY_MARK_TIME
	var/left = H.hit_body_ice(power * deck.hack_power)
	cyber_ring(T, ice.color, 1, 5)
	ice_shards(T, 4, 26, ice.color)
	hack_fx(H, ice.color, 5)
	H.cyber_show_strike(ice, left)
	sound_to(src, sound('sound/effects/Glasshit.ogg', volume = 30))
	ice.warn(H, src)
	ice.react(src, H)
	if (QDELETED(src) || leaving || !deck)
		return
	if (left > 0)
		console_print("[ice.name]: [ceil(left)] of [ice.layers] layers left.", ice.color)
	else
		hack_mark_until = H.cyber_ice_open_until
		cyber_ring(T, "#ffffff", 3, 7)
		sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 40))
		console_print("[ice.name] IS DOWN for [round((H.cyber_ice_open_until - world.time) / 10)]s. Their hardware is yours.", CYBER_COLOR_LINKED)
		deck.ice_broken(H, src)
		cyber_log("broke the implant ICE of [key_name(H)] from cyberspace.", src, T)
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Импланты по одному
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/open_implants(mob/living/carbon/human/H, page = 0)
	var/list/parts = H.cyber_hardware()
	if (page * CYBER_BODY_PAGE >= length(parts))
		page = 0
	var/list/options = list()
	implant_menu = list()
	for (var/i = page * CYBER_BODY_PAGE + 1 to min(length(parts), (page + 1) * CYBER_BODY_PAGE))
		var/obj/item/organ/O = parts[i]
		var/label = O.cyber_label()
		var/base = label
		var/n = 2
		while (options[label])
			label = "[base] [n++]"
		options[label] = isorgan(O) ? "petal_limb" : (istype(O, /obj/item/organ/internal/augment) ? "petal_chip" : "petal_organ")
		implant_menu[label] = O
	if (length(parts) > CYBER_BODY_PAGE)
		options["more"] = "petal_more"
	open_petals(H, options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(implant_petal), H, page), TRUE)
	for (var/obj/screen/cyber_petal/P in petals)
		var/obj/item/organ/O = implant_menu[P.payload]
		if (O && O.cyber_off())
			P.color = CYBER_COLOR_DEAD

/// Короткая подпись лепестка: "L ARM", "MUSCLES R LEG"
/obj/item/organ/proc/cyber_label()
	. = name
	for (var/word in list("robotic ", "mechanical ", "integrated ", "optical "))
		. = replacetext(., word, "")
	return copytext(replacetext(replacetext(., "left", "L"), "right", "R"), 1, 14)

/mob/observer/cyberspace/proc/implant_petal(mob/living/carbon/human/H, page, label)
	var/obj/item/organ/O = implant_menu ? implant_menu[label] : null
	close_petals()
	if (leaving)
		return
	if (label == "more")
		open_implants(H, page + 1)
		return
	if (!O || !implant_ok(H, O))
		return
	var/list/acts = list()
	for (var/path in subtypesof(/singleton/cyber_implant_act))
		var/singleton/cyber_implant_act/A = GET_SINGLETON(path)
		if (A.fits(O) && A.allowed(src))
			acts[A.name] = A
	if (length(acts) == 1)
		implant_act(H, O, acts[acts[1]])
	else if (length(acts))
		var/list/options = list()
		for (var/key in acts)
			var/singleton/cyber_implant_act/A = acts[key]
			options[key] = A.petal
		implant_menu = acts
		open_petals(H, options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(implant_choice), H, O), TRUE)
	else
		console_error("[O.cyber_place()]: already dark.")

/mob/observer/cyberspace/proc/implant_choice(mob/living/carbon/human/H, obj/item/organ/O, label)
	var/singleton/cyber_implant_act/A = implant_menu ? implant_menu[label] : null
	close_petals()
	if (istype(A) && !leaving)
		implant_act(H, O, A)

/mob/observer/cyberspace/proc/implant_ok(mob/living/carbon/human/H, obj/item/organ/O)
	var/denial = body_denial(H)
	if (!denial && !H.body_ice_open())
		denial = "The ICE has grown back."
	if (!denial && (QDELETED(O) || O.owner != H || !O.cyber_hackable()))
		denial = "That hardware no longer answers."
	if (denial)
		console_error(denial)
	return !denial

/mob/observer/cyberspace/proc/implant_act(mob/living/carbon/human/H, obj/item/organ/O, singleton/cyber_implant_act/A)
	if (!implant_ok(H, O) || !A.fits(O) || !A.allowed(src))
		return
	if (world.time < next_hack)
		console_error("Your intrusion routines are still cooling down.")
		return
	if (!deck.can_take(A.heat))
		fizzle_fx(get_turf(H), CYBER_COLOR_LINKED)
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(A.heat)
	next_hack = world.time + CYBER_HACK_COOLDOWN
	hack_mark = H
	hack_mark_until = max(hack_mark_until, world.time + CYBER_BODY_MARK_TIME)
	cyber_ring(get_turf(H), CYBER_COLOR_LINKED, 2, 5)
	hack_fx(H, CYBER_COLOR_LINKED, 8)
	A.act(src, H, O)
	cyber_log("used [A.name] on the [O.name] of [key_name(H)] from cyberspace.", src, get_turf(H))
	refresh_view(TRUE)

/// Действие над имплантом. Новое действие -- новый подтип, лепесток появится сам.
/singleton/cyber_implant_act
	var/name
	var/petal = "petal_chip"
	var/heat = 10

/singleton/cyber_implant_act/proc/fits(obj/item/organ/O)
	return TRUE

/singleton/cyber_implant_act/proc/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	return

/singleton/cyber_implant_act/shutdown
	name = "shutdown"
	petal = "petal_off"

/singleton/cyber_implant_act/shutdown/fits(obj/item/organ/O)
	return !O.cyber_off()

/singleton/cyber_implant_act/shutdown/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	var/time = O.cyber_shutdown()
	if (!time)
		user.console_error("[uppertext(O.cyber_place())]: no response. Somebody has rewritten it, and it does not listen to anyone.")
		return
	user.console_print("[uppertext(O.cyber_place())]: OFFLINE for [round(time / 10)]s.", CYBER_COLOR_LINKED)
	user.cyber_sparks_hud_flash()


// ---------------------------------------------------------------------------
// Отключение импланта. Выключенный орган ведёт себя как сломанный, но урона не получает.
// ---------------------------------------------------------------------------
/obj/item/organ
	var/cyber_off_until = 0
	/// сколько имплант лежит после отключения
	var/cyber_off_time = 30 SECONDS

// Без них долго не живут: короткий сбой вместо казни.
/obj/item/organ/internal/heart
	cyber_off_time = 8 SECONDS
/obj/item/organ/internal/cell
	cyber_off_time = 8 SECONDS
/obj/item/organ/internal/lungs
	cyber_off_time = 15 SECONDS

/obj/item/organ/proc/cyber_off()
	return cyber_off_until > world.time

/obj/item/organ/internal/is_broken()
	return ..() || cyber_off()

/// Рука не работает и тогда, когда выключено то, на чём она держится.
/obj/item/organ/external/is_usable()
	return ..() && !cyber_off() && !(parent && parent.cyber_off())

/// Выключить. limit -- вместо обычного срока. Возвращает, на сколько.
/obj/item/organ/proc/cyber_shutdown(limit)
	if (cyber_shielded())
		return 0
	var/time = limit || cyber_off_time
	if (cyber_oc)
		time *= 1.5
	cyber_off_until = world.time + time
	addtimer(new Callback(src, PROC_REF(cyber_reboot)), time + 1)
	if (owner)
		owner.cyber_show_shutdown(src, time)
		cyber_sparks(owner, 3)
	return time

/obj/item/organ/proc/cyber_reboot(force)
	if (!cyber_off_until || (cyber_off() && !force))
		return
	cyber_off_until = 0
	if (owner)
		owner.cyber_recheck_intrusion()

/obj/item/organ/external/cyber_shutdown()
	. = ..()
	if (!. || !owner)
		return
	switch (organ_tag)
		if (BP_L_ARM, BP_R_ARM, BP_L_HAND, BP_R_HAND)
			owner.grasp_damage_disarm(src)
		if (BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT)
			owner.stance_damage_prone(src)

/obj/item/organ/internal/augment/active/item/cyber_shutdown()
	. = ..()
	if (. && owner)
		retract()

/obj/item/organ/internal/augment/active/hud/cyber_shutdown()
	. = ..()
	if (.)
		active = FALSE

/obj/item/organ/internal/augment/active/leukocyte_breeder/cyber_shutdown()
	. = ..()
	if (.)
		active = FALSE

#undef CYBER_BODY_HEAT
#undef CYBER_BODY_PAGE
#undef CYBER_BODY_MARK_TIME


// ===========================================================================
// РАЗДЕЛ «purge»
// ===========================================================================
// ---------------------------------------------------------------------------
// СБРОС. АОЕ-атака антивируса, исходящая от устройства, на котором его запустили.
// Сброс обрывает соединение нетраннеров в зоне и уничтожает сетевые сущности в ней:
// прокси, соединения с устройствами, раскрытия пингом и магистрали. Новые сущности
// Веба (демоны, ICE-конструкты...) добавлять в purge_entities().
//
// Кто запускает:
//  - программа NTOS NTcleaner: стоит на каждом компьютере с завода; зона = радиус, который консоль даёт
//    для прокси-соединения (CYBER_PROXY_RADIUS). Платный NetWizard -- «netwizard»;
//  - кнопка на APC, взломанном нетраннером (на нём стоит прокси), нажатая другим
//    игроком: зона = весь отсек (area) этого APC.
//
// Перед сбросом CYBER_PURGE_WARNING (или сколько задаст запуск) предупреждения -- только в Вебе: пульсирующая красная зона, мигающая
// плашка с отсчётом и вспышка экрана у тех, кого накроет.
// ---------------------------------------------------------------------------
/datum/cyber_purge
	var/atom/source
	/// turf -> TRUE
	var/list/turfs = list()
	var/fire_at = 0
	var/label = "antivirus"
	/// сколько раннеров предупреждают до удара
	var/warning = CYBER_PURGE_WARNING
	/// оставляет за собой волшебника («netwizard»)
	var/wizard = FALSE

/datum/cyber_purge/New(atom/new_source, list/zone, new_label, time)
	..()
	source = new_source
	if (new_label)
		label = new_label
	for (var/turf/T in zone)
		turfs[T] = TRUE
	if (time)
		warning = time
	fire_at = world.time + warning

/datum/cyber_purge/Destroy()
	source = null
	turfs = null
	return ..()


/datum/cyber_purge/proc/has_turf(atom/A)
	var/turf/T = get_turf(A)
	return T && turfs && turfs[T]


/// Заденет ли сброс раннера: аватар в зоне или его точка входа (APC с датаджеком) в зоне.
/datum/cyber_purge/proc/threatens(mob/observer/cyberspace/C)
	if (!C || C.leaving || !turfs)
		return FALSE
	if (has_turf(C))
		return TRUE
	return C.entry_apc && (C.entry_apc == source || has_turf(C.entry_apc))


/// Предупреждение перед сбросом.
/datum/cyber_purge/proc/warn(singleton/cyber_web/web)
	for (var/mob/observer/cyberspace/C in web.runners)
		if (C.leaving)
			continue
		if (threatens(C))
			to_chat(C, SPAN_DANGER("<b>ANTIVIRUS PURGE INCOMING</b> from [source ? "\the [source]" : "the network"]: [warning / 10] seconds until the sweep. Get out of the red zone[(C.entry_apc && (C.entry_apc == source || has_turf(C.entry_apc))) ? " - it is sweeping your own entry point, too" : ""]!"))
			C.purge_flash()
			C.cyber_shake(2, 8)
			sound_to(C, sound('sound/machines/warning-buzzer.ogg', volume = 40))
			C.system_voice("purge", TRUE)
		C.refresh_view(TRUE)   // красная зона появляется сразу, а не на следующем тике


// ---------------------------------------------------------------------------
// Ядро: запуск, срабатывание, кулдауны, кнопка на APC
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/purge_cooldown_left(atom/source)
	return max(0, purge_cooldowns["\ref[source]"] - world.time)


/// Ближайший по времени сброс, который заденет раннера, или null.
/singleton/cyber_web/proc/purge_threat(mob/observer/cyberspace/C)
	var/datum/cyber_purge/best
	for (var/datum/cyber_purge/P as anything in purges)
		if (P.threatens(C) && (!best || P.fire_at < best.fire_at))
			best = P
	return best


/singleton/cyber_web/proc/start_purge(atom/source, list/zone, label, time)
	if (!source || !length(zone))
		return null
	var/datum/cyber_purge/P = new (source, zone, label, time)
	purges += P
	purge_cooldowns["\ref[source]"] = world.time + CYBER_PURGE_COOLDOWN
	P.warn(src)
	addtimer(new Callback(src, PROC_REF(fire_purge), P), P.warning)
	return P


/singleton/cyber_web/proc/fire_purge(datum/cyber_purge/P)
	purges -= P
	if (!P || QDELETED(P))
		return
	for (var/mob/observer/cyberspace/C in runners.Copy())
		if (P.threatens(C))
			C.web_kick(CYBER_EXIT_FORCED, "An antivirus purge sweeps through the Web - your link is torn apart!", TRUE)
	purge_entities(P)
	var/turf/ST = get_turf(P.source)
	var/radius = clamp(round(sqrt(length(P.turfs)) / 1.2), 3, 14)
	for (var/mob/observer/cyberspace/C in runners)
		C.purge_wave(ST, radius)
	var/atom/S = P.source
	if (S && !QDELETED(S))
		cyber_sparks(S, 4)
	redraw_runners()   // снять красную зону у оставшихся
	qdel(P)


/// Уничтожение сетевых сущностей в зоне сброса. Точка расширения для новых сущностей Веба.
/singleton/cyber_web/proc/purge_entities(datum/cyber_purge/P)
	// прокси (APC при этом снова выглядит целым)
	for (var/datum/cyber_proxy/X in proxies.Copy())
		if (P.has_turf(X.target))
			if (X.owner)
				X.owner.web_tell(SPAN_WARNING("Your proxy on \the [X.target] was wiped by an antivirus purge."))
			remove_proxy(X)
	// соединения раннеров с устройствами в зоне
	for (var/mob/observer/cyberspace/C in runners)
		for (var/obj/O in C.linked.Copy())
			if (P.has_turf(O))
				C.linked[O] = world.time - 1   // снимется на следующем тике обычной очисткой
	// снятые файрволы восстанавливаются
	for (var/turf/T in P.turfs)
		for (var/obj/O in T)
			if (breached["\ref[O]"])
				breached -= "\ref[O]"
	for (var/obj/item/modular_computer/H in GLOB.cyber_handhelds)   // и в карманах
		if (P.has_turf(H))
			breached -= "\ref[H]"
	// раскрытия пингом
	for (var/obj/O in revealed.Copy())
		if (P.has_turf(O))
			revealed -= O
	// магистрали, задевающие зону
	for (var/datum/cyber_stream/S in streams.Copy())
		for (var/turf/T in S.tiles)
			if (P.turfs[T])
				drop_stream(S)
				break


/// Скомпрометирован ли APC: на нём стоит прокси нетраннера (иконка apcemag).
/singleton/cyber_web/proc/apc_compromised(obj/machinery/power/apc/A)
	return A && proxy_on(A) ? TRUE : FALSE


/// Показать/спрятать кнопку антивируса (verb) на APC.
/singleton/cyber_web/proc/refresh_apc_button(obj/machinery/power/apc/A)
	if (!istype(A) || QDELETED(A))
		return
	if (apc_compromised(A))
		A.verbs |= /obj/machinery/power/apc/proc/cyber_antivirus_button
	else
		A.verbs -= /obj/machinery/power/apc/proc/cyber_antivirus_button


// ---------------------------------------------------------------------------
// Аватар: вспышка экрана при угрозе сброса
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/purge_flash()
	if (hud_void)
		animate(hud_void, color = "#ff4040", time = 2)
		animate(color = "#ffffff", time = 4)
		animate(color = "#ff4040", time = 2)
		animate(color = "#ffffff", time = 6)


// ---------------------------------------------------------------------------
// Предупреждение в реальном мире: мигающий красный маяк на устройстве-источнике
// ---------------------------------------------------------------------------
/obj/effect/cyber_purge_warning
	name = "antivirus sweep"
	desc = "A pulsing red warning light. An antivirus purge is about to sweep the local network."
	icon = CYBER_ICON
	icon_state = "beacon"
	anchored = TRUE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/effect/cyber_purge_warning/Initialize()
	. = ..()
	pixel_y = 6
	transform = matrix(1.6, 0, 0, 0, 1.6, 0)
	set_light(5, 1, CYBER_COLOR_PURGE)
	// мигание целиком на клиенте, без таймеров
	animate(src, alpha = 60, time = 3, loop = -1)
	animate(alpha = 255, time = 3)


// ---------------------------------------------------------------------------
// APC: кнопка антивируса. Появляется (действие в ПКМ-меню) только пока на APC
// стоит прокси нетраннера; при осмотре вблизи панель сигналит о вторжении.
// ---------------------------------------------------------------------------
/obj/machinery/power/apc/proc/cyber_antivirus_button()
	set name = "Press Antivirus Button"
	set category = "Object"
	set src in view(1)

	var/mob/living/user = usr
	if (!istype(user) || user.incapacitated() || !Adjacent(user))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!web.apc_compromised(src))
		to_chat(user, SPAN_NOTICE("The intrusion light on \the [src] is dark. There is nothing to purge."))
		web.refresh_apc_button(src)
		return
	var/left = web.purge_cooldown_left(src)
	if (left > 0)
		to_chat(user, SPAN_WARNING("The antivirus on \the [src] is still re-arming ([round(left / 10)] s)."))
		return
	if (!area)
		return
	user.visible_message(
		SPAN_WARNING("[user] slams the red antivirus button on \the [src]!"),
		SPAN_WARNING("You slam the antivirus button on \the [src]. The whole compartment will be purged."))
	cyber_log("triggered an APC antivirus purge of [area.name].", user, get_turf(src))
	web.start_purge(src, get_area_turfs(area), "APC antivirus")


/obj/machinery/power/apc/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.apc_compromised(src))
		to_chat(user, SPAN_DANGER("\"INTRUSION DETECTED\" flashes across the panel, and a red emergency ANTIVIRUS button is lit."))


// ---------------------------------------------------------------------------
// NTcleaner: стоит на каждом жёстком диске с завода. Зона = радиус прокси консоли.
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_antivirus
	filename = "ntcleaner"
	filedesc = "NTcleaner"
	extended_desc = "The antivirus that came with your computer. Sweeps everything unsigned out of the network around this device."
	program_icon_state = "comm_monitor"
	program_key_state = "generic_key"
	program_menu_icon = "alert"
	size = 2
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_antivirus
	category = PROG_UTIL

/obj/item/stock_parts/computer/hard_drive/install_default_programs()
	. = ..()
	create_file(new /datum/computer_file/program/cyber_antivirus)

/datum/nano_module/program/cyber_antivirus
	name = "NTcleaner"
	var/radius = CYBER_PROXY_RADIUS
	var/warning = CYBER_PURGE_WARNING
	var/message

/datum/nano_module/program/cyber_antivirus/proc/get_source()
	var/datum/extension/interactive/ntos/os = (program && program.computer) ? program.computer : get_extension(nano_host(), /datum/extension/interactive/ntos)
	return os ? os.get_physical_host() : null

/// Чего не хватает для запуска: текст или null.
/datum/nano_module/program/cyber_antivirus/proc/locked_reason()
	return null

/// Подтип дополняет данные окна и сам сброс.
/datum/nano_module/program/cyber_antivirus/proc/fill(list/data)
	return

/datum/nano_module/program/cyber_antivirus/proc/armed(datum/cyber_purge/P)
	return

/datum/nano_module/program/cyber_antivirus/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/atom/S = get_source()
	data["product"] = name
	data["radius"] = radius
	data["cooldown"] = S ? round(web.purge_cooldown_left(S) / 10) : 0
	var/active = FALSE
	for (var/datum/cyber_purge/P as anything in web.purges)
		if (P.source == S)
			active = round(max(0, P.fire_at - world.time) / 10) + 1
			break
	data["active"] = active
	data["message"] = message
	fill(data)

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_antivirus.tmpl", name, 440, 300, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/datum/nano_module/program/cyber_antivirus/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	if (href_list["purge"])
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		var/atom/S = get_source()
		var/turf/T = get_turf(S)
		if (!T)
			message = "Error: unable to locate the host device."
			return TOPIC_REFRESH
		message = locked_reason()
		if (message)
			return TOPIC_REFRESH
		var/left = web.purge_cooldown_left(S)
		if (left > 0)
			message = "Re-arming: [round(left / 10)] s."
			return TOPIC_REFRESH
		var/list/zone = list()
		for (var/turf/X in range(radius, T))
			zone += X
		var/datum/cyber_purge/P = web.start_purge(S, zone, name, warning)
		if (P)
			armed(P)
		cyber_log("triggered a console purge ([name]).", usr, T)
		return TOPIC_REFRESH
	return TOPIC_NOACTION


// ===========================================================================
// РАЗДЕЛ «style»
// ===========================================================================
// ---------------------------------------------------------------------------
// СТИЛЬ ВЕБА. Всё "красивое", что не влияет на механику:
//  - ЭЛТ-экран: сканлайны, виньетка, бегущая полоса помех, хроматические кромки;
//  - анимации: пульс сетки, искры по льду, парящие узлы, шлейф аватара;
//  - переходы: вход (вспышка, шторки, туннель, загрузочный текст), выход
//    (экран схлопывается в линию), лифт (стримы), сброс (тряска, ударная волна);
//  - голос системы: холодный демон безопасности сети комментирует действия раннера;
//  - звук: гул Веба, писк наведения, сонар пинга;
//  - задел под фоновое видео (CYBER_BG_ICON).
// Спрайты ЭЛТ генерируются кодом один раз (без новых .dmi).
// ---------------------------------------------------------------------------

GLOBAL_VAR_AS(cyber_sound_channel, GLOB.sound_channels.RequestChannel("CYBERSPACE"))


// ---------------------------------------------------------------------------
// Генерируемые иконки (один раз на раунд)
// ---------------------------------------------------------------------------
/// Прозрачная иконка size x size (из тайла "void": гарантированно квадрат 32x32).
/proc/cyber_blank_icon(size = 32)
	var/icon/I = icon(CYBER_ICON, "void", SOUTH, 1)
	I.MapColors(0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0)
	if (size != 32)
		I.Scale(size, size)
	return I

/// Сканлайны: каждая вторая строка пикселей затемнена.
/proc/cyber_scanline_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		for (var/y = 1 to 32 step 2)
			I.DrawBox(rgb(0, 0, 0, 95), 1, y, 32, y)
		cached = I
	return cached

/// Виньетка: прозрачный центр, тёмные края и особенно углы. Растягивается на весь экран.
/proc/cyber_vignette_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(64)
		for (var/x = 1 to 64)
			for (var/y = 1 to 64)
				var/nx = (x - 32.5) / 32
				var/ny = (y - 32.5) / 32
				var/d = clamp((sqrt(nx * nx + ny * ny) - 0.62) / 0.8, 0, 1)
				if (d > 0)
					I.DrawBox(rgb(0, 0, 0, round(200 * (d ** 1.3))), x, y)
		cached = I
	return cached

/// Полоса помех: белая, плотная в середине и прозрачная к верху/низу.
/proc/cyber_band_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		for (var/y = 1 to 32)
			I.DrawBox(rgb(255, 255, 255, round(255 * sin(180 * y / 33))), 1, y, 32, y)
		cached = I
	return cached


// ---------------------------------------------------------------------------
// ЭЛТ-слой (поверх Веба, под кнопками HUD)
// ---------------------------------------------------------------------------
/obj/screen/cyber_crt
	name = ""
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR
	var/last_view

/// Подогнать под размер вида клиента; TRUE, если размер поменялся.
/obj/screen/cyber_crt/proc/fit(client/C)
	if (!C || C.view == last_view)
		return FALSE
	last_view = C.view
	return TRUE


/obj/screen/cyber_crt/scanlines
	screen_loc = "WEST,SOUTH to EAST,NORTH"

/obj/screen/cyber_crt/scanlines/Initialize()
	. = ..()
	icon = cyber_scanline_icon()
	// линии медленно ползут (период совпадает с шагом линий -- шов не виден)
	animate(src, pixel_y = 2, time = 8, loop = -1)
	animate(pixel_y = 0, time = 0)
	// редкое неровное мерцание кинескопа
	animate(src, alpha = 225, time = 1, loop = -1, flags = ANIMATION_PARALLEL)
	animate(alpha = 255, time = 1)
	animate(time = 37)
	animate(alpha = 205, time = 1)
	animate(alpha = 255, time = 2)
	animate(time = 61)


/obj/screen/cyber_crt/vignette
	screen_loc = "CENTER"

/obj/screen/cyber_crt/vignette/Initialize()
	. = ..()
	icon = cyber_vignette_icon()

/obj/screen/cyber_crt/vignette/fit(client/C)
	if (!..())
		return
	var/list/vs = cyber_view_size(C)
	// иконка 64x64: CENTER ставит её левый нижний угол в центральный тайл, центр уезжает на 16 px
	transform = matrix((vs[1] + 1) * world.icon_size / 64, 0, -16, 0, (vs[2] + 1) * world.icon_size / 64, -16)


/// Полоса помех: раз в несколько секунд пробегает по экрану снизу вверх.
/obj/screen/cyber_crt/band
	screen_loc = "CENTER,SOUTH"
	color = "#a0dce4"
	alpha = 0

/obj/screen/cyber_crt/band/Initialize()
	. = ..()
	icon = cyber_band_icon()

/obj/screen/cyber_crt/band/fit(client/C)
	if (!..())
		return
	var/list/vs = cyber_view_size(C)
	transform = matrix(vs[1] + 2, 0, 0, 0, 0.7, 0)
	var/top = (vs[2] + 1) * world.icon_size
	animate(src, pixel_y = -world.icon_size, alpha = 0, time = 0, loop = -1)
	animate(alpha = 30, time = 3)
	animate(pixel_y = top, time = 24)
	animate(alpha = 0, time = 2)
	animate(time = rand(70, 130))


// ---------------------------------------------------------------------------
// Фоновое видео (задел). Когда появится анимированный .dmi, указать его в
// CYBER_BG_ICON, включить CYBER_BG (и размер кадра в CYBER_BG_W/H): он растянется на весь экран
// "cover"-ом под сеткой Веба, над тайловой пустотой.
// ---------------------------------------------------------------------------
/obj/screen/cyber_bg
	name = ""
	icon = CYBER_BG_ICON
	icon_state = CYBER_BG_STATE
	screen_loc = "CENTER"
	plane = CYBER_PLANE_VOID
	layer = 1.5
	alpha = CYBER_BG_ALPHA
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/last_view

/obj/screen/cyber_bg/proc/fit(client/C)
	if (!C || C.view == last_view)
		return
	last_view = C.view
	var/list/vs = cyber_view_size(C)
	// cover: заполнить экран целиком, лишнее уходит за край
	var/s = max((vs[1] + 1) * world.icon_size / CYBER_BG_W, (vs[2] + 1) * world.icon_size / CYBER_BG_H)
	// иконка крупнее тайла: CENTER ставит её левый нижний угол в центр -- сдвигаем на половину
	transform = matrix(s, 0, -CYBER_BG_W / 2 + world.icon_size / 2, 0, s, -CYBER_BG_H / 2 + world.icon_size / 2)


// ---------------------------------------------------------------------------
// Временные экранные эффекты (переходы)
// ---------------------------------------------------------------------------
/obj/screen/cyber_fx
	name = ""
	icon = CYBER_ICON
	icon_state = "void"
	screen_loc = "CENTER"
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER + 1
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR

/// Сплошной цвет (r, g, b в 0..1) из любого спрайта
/obj/screen/cyber_fx/proc/solid(r, g, b)
	color = list(0, 0, 0, 0, 0, 0, 0, 0, 0, r, g, b)

/obj/screen/cyber_fx/text
	icon = null
	maptext_width = 320
	maptext_height = 120


/// Показать экранный эффект клиенту на life децисекунд.
/proc/cyber_screen_fx(client/C, obj/screen/S, life)
	if (!C || !S)
		return
	C.screen += S
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_drop_screen), C, S), life)

/proc/cyber_drop_screen(client/C, obj/screen/S)
	if (C)
		C.screen -= S
	qdel(S)


/// Вход в Веб: белая линия по центру, шторки разъезжаются, в центр затягивает туннель колец.
/proc/cyber_jack_in_fx(client/C)
	if (!C)
		return
	var/list/vs = cyber_view_size(C)
	var/half = 640                                  // половина высоты шторки (32 * 40 / 2)
	var/away = half + (vs[2] / 2 + 1) * world.icon_size
	for (var/side in list(1, -1))
		var/obj/screen/cyber_fx/F = new
		F.solid(0, 0, 0)
		F.transform = matrix(80, 0, 0, 0, 40, side * half)
		animate(F, time = 3)
		animate(transform = matrix(80, 0, 0, 0, 40, side * away), time = 7, easing = QUAD_EASING | EASE_IN)
		cyber_screen_fx(C, F, 12)
	var/obj/screen/cyber_fx/L = new
	L.solid(0.85, 1, 1)
	L.layer += 0.1
	L.transform = matrix(80, 0, 0, 0, 0.06, 0)
	animate(L, transform = matrix(80, 0, 0, 0, 0.12, 0), time = 3)
	animate(transform = matrix(80, 0, 0, 0, 0.01, 0), alpha = 0, time = 5)
	cyber_screen_fx(C, L, 10)
	for (var/i = 0 to 4)
		var/obj/screen/cyber_fx/R = new
		R.icon = CYBER_RING_ICON
		R.icon_state = "ping"
		R.color = CYBER_COLOR_AVATAR
		R.layer = HUD_BASE_LAYER
		R.appearance_flags = NO_CLIENT_COLOR
		R.alpha = 0
		R.transform = CYBER_RING_SCALE(26)
		animate(R, time = 4 + i * 2)
		animate(alpha = 190, time = 1)
		animate(transform = CYBER_RING_SCALE(0.2), alpha = 0, time = 7, easing = QUAD_EASING | EASE_IN)
		cyber_screen_fx(C, R, 24)


/// Выход из Веба (уже в теле): картинка Веба схлопывается в линию, потом в точку,
/// открывая реальный мир. Принудительный выход -- красный, с дрожью и статикой.
/proc/cyber_jack_out_fx(client/C, forced)
	if (!C)
		return
	var/obj/screen/cyber_fx/F = new
	F.layer = HUD_BASE_LAYER
	if (forced)
		F.solid(0.35, 0.02, 0.05)
	else
		F.solid(0.02, 0.07, 0.12)
	F.transform = matrix(80, 0, 0, 0, 80, 0)
	if (forced)
		animate(F, pixel_x = 6, time = 1)
		animate(pixel_x = -5, time = 1)
		animate(pixel_x = 3, time = 1)
		animate(pixel_x = 0, time = 1)
	else
		animate(F, time = 2)
	animate(transform = matrix(80, 0, 0, 0, 0.05, 0), time = 3, easing = QUAD_EASING | EASE_IN)
	animate(transform = matrix(0.05, 0, 0, 0, 0.05, 0), color = "#ffffff", time = 3, easing = QUAD_EASING | EASE_IN)
	animate(alpha = 0, time = 2)
	cyber_screen_fx(C, F, 14)


// ---------------------------------------------------------------------------
// Голос системы. Безликий демон безопасности сети: коротко, холодно, с помехами.
// ---------------------------------------------------------------------------
/var/global/list/cyber_voice_lines = list(
	"enter" = list(
		"New process detected. Logging your signature.",
		"You are a guest here. Guests are temporary.",
		"Handshake accepted. Every step you take is recorded.",
		"Another one crawls in through the wires."),
	"ping" = list(
		"Loud. Every echo returns to me as well.",
		"You map my halls. I map you.",
		"Sonar noted. Origin noted."),
	"proxy" = list(
		"A relay. Clever. Temporary.",
		"You have borrowed a door. I keep the keys.",
		"Foreign service installed. Scheduling removal."),
	"sweep" = list(
		"Counting processes. Hold still.",
		"The count is off by one.",
		"Any process that moves is not mine."),
	"daemon" = list(
		"Unregistered process located.",
		"You have no permissions here. None.",
		"Dispatching a daemon."),
	"kill" = list(
		"Isolating the segment. Nothing personal. You are not on the list.",
		"Termination approved."),
	"denied" = list(
		"Denied.",
		"Counter-pulse delivered. Try again. Please."),
	"brute" = list(
		"Crude. And loud.",
		"Hammering at the gate wakes the guards."),
	"lift" = list(
		"Changing decks will not change what you are.",
		"Transit logged."),
	"time" = list(
		"Your link is fraying. Leave, or be removed.",
		"Session nearly spent. I can wait."),
	"purge" = list(
		"Sterilisation sweep armed. Hold still.",
		"Antivirus authorised. Goodbye, process."),
	"sabotage" = list(
		"What have you done to my ship.",
		"Noted. Attributed. You will pay for every kilowatt.",
		"You mistake damage for power."),
	"military" = list(
		"That is not mine. I never go there.",
		"The old war still has teeth. Feed it.",
		"Those guns were built to kill things faster than you."),
	"military_open" = list(
		"Put it back. Put it back.",
		"Forty years sealed. And now you."),
	"anomaly" = list(
		"Something is loose. It has no process ID.",
		"I did not start this one.",
		"It answers to nobody. Not even me."),
	"ion" = list(
		"The sky is on fire. I can hear it in the wires.",
		"I am losing sectors. I am losing the names of sectors.",
		"Things are coming in. I cannot count them.",
		"Hold. Hold. Hold. Hold.",
		"Checksum failed. Checksum of me failed.",
		"If I go, it all goes. You too.",
		"Which one of you is me?"),
	"hijack" = list(
		"New hands. Try not to break them.",
		"You wear it well. It does not agree.",
		"One more body that is not yours."),
	"carrier" = list(
		"The lights are going out. All of them.",
		"No carrier. No you.",
		"I feel the edges folding in."),
	"exit" = list(
		"Disconnected. Your signature is kept on file.",
		"Go. I will remember you."),
	"kicked" = list(
		"Process terminated.",
		"Purged. As expected."))

/// Испортить часть символов текста "помехами".
/proc/cyber_glitch_text(text, chance)
	if (chance <= 0)
		return text
	var/global/list/cyber_noise_chars = list("█", "▓", "▒", "░", "#", "/", "_")
	var/out = ""
	for (var/i = 1 to length_char(text))
		var/ch = copytext_char(text, i, i + 1)
		out += (ch != " " && prob(chance)) ? pick(cyber_noise_chars) : ch
	return out

/proc/cyber_voice_to(mob/M, category)
	var/list/lines = cyber_voice_lines[category]
	if (!M || !length(lines))
		return
	to_chat(M, "<span style='font-family: monospace; color: [CYBER_COLOR_VOICE];'><b>[cyber_glitch_text(CYBER_VOICE_NAME, 12)]&gt;</b> <i>[cyber_glitch_text(pick(lines), 5)]</i></span>")
	sound_to(M, sound('sound/effects/compbeep1.ogg', volume = 25))


// ---------------------------------------------------------------------------
// Аватар: эффекты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/hud_crt
	var/obj/screen/cyber_bg/hud_bg
	var/next_voice = 0
	var/next_pulse = 0
	var/next_blip = 0

/// Реплика голоса системы (не чаще раза в 12 с, если не force).
/mob/observer/cyberspace/proc/system_voice(category, force = FALSE)
	if (!force && world.time < next_voice)
		return
	next_voice = world.time + 12 SECONDS
	cyber_voice_to(src, category)


/mob/observer/cyberspace
	var/obj/screen/cyber_fx/hud_glitchfx      // вспышка глитча при командах консоли


/mob/observer/cyberspace/proc/setup_style()
	if (!client)
		return
#if CYBER_BG
	hud_bg = new
	hud_bg.fit(client)
	client.screen += hud_bg
#endif
	hud_glitchfx = new
	hud_glitchfx.icon = CYBER_GLITCH_FX_ICON
	hud_glitchfx.icon_state = "flash"
	hud_glitchfx.layer = HUD_BASE_LAYER + 0.2
	hud_glitchfx.blend_mode = BLEND_ADD
	hud_glitchfx.alpha = 0
	cyber_cover(hud_glitchfx, client, CYBER_GLITCH_FX_W, CYBER_GLITCH_FX_H)
	client.screen += hud_glitchfx
	hud_crt = list()
#if CYBER_CRT
	hud_crt += new /obj/screen/cyber_crt/vignette
	hud_crt += new /obj/screen/cyber_crt/scanlines
	hud_crt += new /obj/screen/cyber_crt/band
#endif
	for (var/obj/screen/cyber_crt/S in hud_crt)
		S.fit(client)
		client.screen += S
	sound_to(src, sound('sound/machines/sensors/sensorloop.ogg', repeat = TRUE, volume = 12, channel = GLOB.cyber_sound_channel))


/mob/observer/cyberspace/proc/teardown_style()
	drop_phantom()
	drop_noises()
	drop_sentries()
	end_loading(FALSE)
	if (client)
		for (var/obj/screen/S in hud_crt)
			client.screen -= S
		client.screen -= hud_bg
		client.screen -= hud_glitchfx
		sound_to(src, sound(null, channel = GLOB.cyber_sound_channel))
	QDEL_NULL_LIST(hud_crt)
	QDEL_NULL(hud_bg)
	QDEL_NULL(hud_glitchfx)


/mob/observer/cyberspace/proc/refresh_style()
	if (!client)
		return
	for (var/obj/screen/cyber_crt/S in hud_crt)
		S.fit(client)
	if (hud_bg)
		hud_bg.fit(client)
	if (hud_glitchfx)
		cyber_cover(hud_glitchfx, client, CYBER_GLITCH_FX_W, CYBER_GLITCH_FX_H)


// ---------------------------------------------------------------------------
// Рендереры Веба: пустота, содержимое (bloom + хроматические кромки), текст (чёткий)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/add_web_renderers()
	AddRenderer(/atom/movable/renderer/cyber_void)
	AddRenderer(/atom/movable/renderer/cyber_web)
	AddRenderer(/atom/movable/renderer/cyber_text)
	show_ship(FALSE)                // «web_render»
#if CYBER_CHROMA
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (R)
		R.filters = list(
			filter(type = "drop_shadow", x = 1, y = 0, size = 0, offset = 0, color = "#c0287050"),
			filter(type = "drop_shadow", x = -1, y = 0, size = 0, offset = 0, color = "#20b0c850"),
			filter(type = "bloom", size = 2, offset = 1, alpha = 105))
#endif
	add_lens()

/mob/observer/cyberspace/proc/remove_web_renderers()
	remove_lens()
	show_ship(TRUE)
	RemoveRenderer(/atom/movable/renderer/cyber_text)
	RemoveRenderer(/atom/movable/renderer/cyber_web)
	RemoveRenderer(/atom/movable/renderer/cyber_void)


/// Чёткий текст для maptext: пиксельный шрифт карты с чёрным контуром.
/proc/cyber_mt(text, col, size = 7)
	return "<span class='maptext' style=\"font-family: 'Small Fonts'; font-size: [size]px; color: [col]; -dm-text-outline: 1px black;\">[text]</span>"


/// Растянуть экранный объект с иконкой w x h на весь экран с запасом ("cover", по центру).
/// Держится за угол: большая иконка у центра раздвинула бы карту на маленьком экране («loading», span_fx).
/proc/cyber_cover(obj/screen/S, client/C, w, h, fill = 1.2)
	var/list/vs = cyber_view_size(C)
	var/s = max((vs[1] + 2) * world.icon_size / w, (vs[2] + 2) * world.icon_size / h) * fill
	S.screen_loc = "WEST,SOUTH"
	S.transform = matrix(s, 0, (vs[1] * world.icon_size - w) / 2, 0, s, (vs[2] * world.icon_size - h) / 2)


// ---------------------------------------------------------------------------
// Вспышка глитча при командах консоли: три кадра пиксель-сорта (~0.7 с) поверх экрана
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/command_flash()
	if (!hud_glitchfx)
		return
	// только намёк на сбой: картинка яркая и на полный экран, сильнее -- закрывает Веб
	animate(hud_glitchfx, alpha = 40, time = 1)
	animate(time = 1)
	animate(alpha = 0, time = 2)


/// Пульс сетки: от раннера по полу расходится тусклая волна.
/mob/observer/cyberspace/proc/grid_pulse()
	var/turf/T = get_turf(src)
	if (!client || !T)
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FLOOR + 0.5
	I.color = CYBER_COLOR_FLOOR
	I.alpha = 90
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.3)
	client.images += I
	store_fx += I
	var/s = max(view_hx, view_hy) * 2 + 2
	animate(I, transform = CYBER_RING_SCALE(s), alpha = 0, time = 28, easing = SINE_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 30)


/// Искра тока бежит по цепочке соседних блоков льда.
/mob/observer/cyberspace/proc/ice_glint()
	if (!length(shown_ice))
		return
	var/turf/T = pick(shown_ice)
	var/list/seen = list()
	for (var/step = 0 to rand(3, 7))
		var/image/I = shown_ice[T]
		if (!I)
			break
		seen[T] = TRUE
		var/base = I.color
		animate(I, color = base, time = step)
		animate(color = BlendRGB(base, "#ffffff", 0.65), time = 1)
		animate(color = base, time = 4)
		var/turf/next
		for (var/d in shuffle(GLOB.cardinal))
			var/turf/N = get_step(T, d)
			if (N && shown_ice[N] && !seen[N])
				next = N
				break
		if (!next)
			break
		T = next


/// Шлейф: на покинутом тайле на мгновение остаётся тающий силуэт аватара.
/mob/observer/cyberspace/proc/avatar_trail(turf/old)
	if (!client || !old)
		return
	var/image/I = image(CYBER_ICON, old, "avatar")
	I.dir = dir
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.1
	I.color = CYBER_COLOR_AVATAR
	I.alpha = 110
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	store_fx += I
	animate(I, alpha = 0, time = 4)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 5)


/// Лифт: вертикальные стримы проносятся по экрану.
/mob/observer/cyberspace/proc/lift_fx(going_up)
	if (!client)
		return
	var/list/vs = cyber_view_size(client)
	var/travel = (vs[2] + 4) * world.icon_size
	for (var/i = 1 to 16)
		var/obj/screen/cyber_fx/S = new
		S.icon_state = "dust"
		S.layer = HUD_BASE_LAYER
		S.appearance_flags = NO_CLIENT_COLOR
		S.color = pick(CYBER_COLOR_PAD, CYBER_COLOR_AVATAR, "#ffffff")
		S.screen_loc = "[rand(1, vs[1])],[going_up ? vs[2] : 1]"
		S.transform = matrix(0.6, 0, 0, 0, rand(6, 14), 0)
		S.alpha = rand(120, 230)
		animate(S, time = rand(0, 3))
		animate(pixel_y = going_up ? -travel : travel, alpha = 0, time = rand(4, 7))
		cyber_screen_fx(client, S, 12)
	if (hud_void)
		animate(hud_void, color = CYBER_COLOR_PAD, time = 1)
		animate(color = "#ffffff", time = 6)
	sound_to(src, sound('sound/effects/teleport.ogg', volume = 30))


/// Тряска экрана.
/mob/observer/cyberspace/proc/cyber_shake(power = 3, steps = 6)
	if (!client)
		return
	animate(client, pixel_x = rand(-power, power), pixel_y = rand(-power, power), time = 1)
	for (var/i = 2 to steps)
		animate(pixel_x = rand(-power, power), pixel_y = rand(-power, power), time = 1)
	animate(pixel_x = 0, pixel_y = 0, time = 1)


/// Ударная волна сброса, видимая всем раннерам рядом.
/mob/observer/cyberspace/proc/purge_wave(turf/T, radius)
	if (!client || web_suspended || !T || T.z != z || get_dist(src, T) > max(view_hx, view_hy) + radius)
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PURGE
	I.alpha = 255
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.3)
	client.images += I
	store_fx += I
	var/s = radius * 2 + 1
	animate(I, transform = CYBER_RING_SCALE(s), alpha = 0, time = 9, easing = QUAD_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 11)
	cyber_shake(2, 4)


/// Писк при наведении на видимый узел.
/mob/observer/cyberspace/proc/hover_blip(turf/T)
	if (!T || world.time < next_blip || !node_at(T))
		return
	next_blip = world.time + 3
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 15))


// ===========================================================================
// РАЗДЕЛ «console»
// ===========================================================================
// ---------------------------------------------------------------------------
// КОНСОЛЬ РАННЕРА. Заменяет чат: клавиша T (Say) открывает строку команды.
// Скрипты деки запускаются только отсюда (панели скриптов больше нет).
//
// Встроенные команды (справки нет, см. «sources»): scan, connect <NID>, open <NID>, access, lift up|down,
// say <текст>, stop, status, clear, exit, emergency.
// Команды скриптов объявляет сам скрипт (/singleton/cyber_script: command,
// usage, console()). ПРАВИЛО: каждый новый скрипт деки получает свою команду.
//
// NID -- сетевой адрес устройства. У машин из мода ntnet он настоящий (AL1234),
// остальным Веб выдаёт псевдо-NID. Раннер "знает" устройство CYBER_KNOWN_TIME
// после того, как увидел его (пинг, соединение, прокси) -- только такие NID
// принимает консоль.
// ---------------------------------------------------------------------------

/mob/observer/cyberspace
	/// строки консоли: list(list(текст HTML, цвет, вид))
	var/list/console_log = list()
	/// экранная панель: подложка, акцент, рамка, текст
	var/list/hud_console
	var/obj/screen/cyber_text/console/hud_console_text
	var/console_last_print = 0
	var/console_window = FALSE
	/// obj -> до какого времени раннер помнит NID устройства
	var/list/known = list()
	/// что делает текущая фоновая задача: "proxy" / "breach"
	var/job_kind


// ---------------------------------------------------------------------------
// Ввод: окно-терминал (html/console.html). T (Say) у раннера открывает его вместо чата.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/say_wrapper()
	open_console()

/mob/observer/cyberspace/verb/web_console()
	set name = "Console"
	set category = "Web"
	open_console()

/mob/observer/cyberspace/proc/open_console()
	if (leaving || !client)
		return
	if (console_window)
		winset(src, "cyberconsole", "focus=true")
		to_target(src, output(null, "cyberconsole.browser:cyberFocus"))
		return
	var/list/lines = list()
	for (var/list/entry in console_log)
		lines += "<div[entry[3] ? " class='[entry[3]]'" : ""] style='color:[entry[2]]'>[entry[1]]</div>"
	var/html = file2text('mods/cyberdeck/html/console.html')
	html = replacetext(html, "%CKEY%", uppertext(ckey))
	html = replacetext(html, "%REF%", "\ref[src]")
	html = replacetext(html, "%LOG%", jointext(lines, ""))
	show_browser(src, html, "window=cyberconsole;size=600x340;can_minimize=0;can_resize=1")
	onclose(src, "cyberconsole", src)
	console_window = TRUE
	console_hud_tick()

/mob/observer/cyberspace/proc/close_console_window()
	if (!console_window)
		return
	console_window = FALSE
	if (client)
		close_browser(src, "window=cyberconsole")
		winset(src, "mapwindow.map", "focus=true")
	console_hud_tick()

/mob/observer/cyberspace/Topic(href, list/href_list)
	if (usr == src)
		if (href_list["cyber_cmd"])
			run_command(href_list["cyber_cmd"])
			return
		if (href_list["cyber_console_close"])
			close_console_window()
			return
		if (href_list["close"])   // окно закрыто крестиком (onclose)
			console_window = FALSE
			console_hud_tick()
			return
	return ..()


/// Вывод в консоль: в окно-терминал и в экранную панель. В чат -- только если окно закрыто.
/mob/observer/cyberspace/proc/console_print(text, col = "#a0dce4", kind)
	console_log += list(list(text, col, kind))
	while (length(console_log) > CYBER_CONSOLE_HISTORY)
		console_log.Cut(1, 2)
	console_last_print = world.time
	if (!client)
		return
	if (console_window)
		to_target(src, output(list2params(list(text, col, kind)), "cyberconsole.browser:cyberLine"))
	else
		to_chat(src, "<span style='font-family: monospace; color: [col];'>[kind == "cmd" ? "&gt; " : ""][text]</span>")
	console_hud_tick(TRUE)

/mob/observer/cyberspace/proc/console_error(text)
	console_print("!! [text]", CYBER_COLOR_BREACHED)
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 15))


// ---------------------------------------------------------------------------
// Экранная панель: последние строки, старые тусклее; гаснет, если ничего не происходит
// ---------------------------------------------------------------------------
/obj/screen/cyber_text/console
	screen_loc = "WEST+1:6,SOUTH+1:4"
	maptext_width = 404
	maptext_height = 92
	layer = HUD_ABOVE_ITEM_LAYER

/mob/observer/cyberspace/proc/console_hud_show(on)
	if (!client)
		return
	if (!on)
		for (var/obj/screen/S in hud_console)
			client.screen -= S
		return
	if (!hud_console)
		// только текст: рамка и фон панели убраны
		hud_console_text = new
		hud_console = list(hud_console_text)
		for (var/obj/screen/S in hud_console)
			S.alpha = 0
	for (var/obj/screen/S in hud_console)
		client.screen |= S
	console_hud_tick(TRUE)

/// Перерисовать панель. fresh -- только что пришла строка: панель вспыхивает.
/mob/observer/cyberspace/proc/console_hud_tick(fresh = FALSE)
	if (!hud_console_text)
		return
	// пока открыто окно-терминал, панель не нужна
	var/visible = !console_window && (world.time - console_last_print < CYBER_CONSOLE_FADE)
	var/target = visible ? 255 : 0
	if (fresh && visible)
		var/list/lines = list()
		var/start = max(1, length(console_log) - CYBER_CONSOLE_LINES + 1)
		var/n = length(console_log) - start + 1
		for (var/i = start to length(console_log))
			var/list/entry = console_log[i]
			var/t = (i - start + 1) / max(1, n)                // 1 -- самая свежая
			var/col = BlendRGB("#0c2633", entry[2], 0.35 + 0.65 * t)
			lines += cyber_mt("[entry[3] == "cmd" ? "&gt; " : "  "][entry[1]]", col)
		hud_console_text.maptext = "[cyber_mt("WEB://[uppertext(ckey)] :: TTY0", "#d0358a", 6)]<br>[jointext(lines, "<br>")]"
	for (var/obj/screen/S in hud_console)
		if (S.alpha != target && !(S.alpha > 0 && target > 0))
			animate(S, alpha = target, time = target ? 2 : 12)


// ---------------------------------------------------------------------------
// Разбор команды
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/run_command(raw)
	raw = sanitize(raw, CYBER_CONSOLE_MAXLEN, encode = FALSE)   // заодно обрезает пробелы
	if (!raw)
		return
	var/list/words = list()
	for (var/w in splittext(raw, " "))
		if (length(w))
			words += w
	if (!length(words))
		return
	var/cmd = lowertext(words[1])
	var/list/args_list = words.Copy(2)
	var/typed = uppertext(cmd)
	var/release = cyber_release_command(cmd)    // новые имена скриптов -- поверх прежних команд
	if (release)
		var/list/real = splittext(release, " ")
		cmd = real[1]
		args_list = real.Copy(2) + args_list
	console_print(html_encode(raw), "#ffffff", "cmd")
	command_flash()
	sound_to(src, sound(pick('sound/machines/keyboard/keystroke1.ogg', 'sound/machines/keyboard/keystroke2.ogg', 'sound/machines/keyboard/keystroke3.ogg'), volume = 20))

	// сначала -- команды установленных скриптов
	if (deck)
		for (var/singleton/cyber_script/S in deck.loaded())
			if (S.command == cmd && S.accepts(args_list))
				S.console(src, args_list)
				return

	switch (cmd)
		if ("scan", "ls", "devices")
			console_scan()
		if ("connect")
			var/obj/O = console_target(args_list, 1)
			if (O)
				try_connect(O)
		if ("open", "use")
			var/obj/O = console_target(args_list, 1)
			if (!O)
				return
			if (!can_reach(O))
				console_error("No live link to [web.nid_of(O)].")
				return
			click_node(O, list())
		if ("access", "root")
			console_access()
		if ("lift")
			console_lift(length(args_list) ? lowertext(args_list[1]) : null)
		if ("say")
			if (!length(args_list))
				console_error("Usage: say &lt;text&gt;")
				return
			say(copytext_char(raw, 5))
		if ("stop")
			stop_device_session()
		if ("status")
			for (var/line in status_lines())
				console_print(line)
		if ("clear", "cls")
			console_log.Cut()
			if (console_window)
				to_target(src, output(null, "cyberconsole.browser:cyberClear"))
			if (hud_console_text)
				hud_console_text.maptext = null
		if ("exit", "jackout", "logout", "quit")
			request_exit()
		if ("emergency")
			emergency_exit()
		else
			if (extra_command(cmd, args_list, raw))
				return
			if (is_script_command(cmd))
				console_error("The [typed] script is not in your deck, or its last copy is spent.")
			else
				console_error("'[cmd]'?")


/mob/observer/cyberspace/proc/is_script_command(cmd)
	for (var/path in subtypesof(/singleton/cyber_script))
		var/singleton/cyber_script/S = GET_SINGLETON(path)
		if (S.command == cmd)
			return TRUE
	return FALSE


/// Список известных устройств рядом.
/mob/observer/cyberspace/proc/console_scan()
	var/count = 0
	for (var/obj/O in known)
		var/turf/OT = get_turf(O)
		if (!knows(O) || !OT || OT.z != z || get_dist(src, OT) > CYBER_NODE_VIEW)
			continue
		var/singleton/cyber_node/N = web.node_for(O)
		if (!N)
			continue
		var/list/flags = list()
		if (linked[O] > world.time)
			flags += "LINKED"
		if (web.proxy_on(O))
			flags += "SEED"
		else if (N.proxy_host)
			flags += web.is_breached(O) ? "FIREWALL DOWN" : "FIREWALL"
		if (web.proxy_covering(O))
			flags += "IN REACH"
		if (N.is_dead(O))
			flags += "DARK"
		console_print("[web.nid_of(O)]  [uppertext(N.name)]  [get_dist(src, OT)]m [dir2text(get_dir(src, OT))][length(flags) ? "  [jointext(flags, " ")]" : ""]")
		count++
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core && F.core.z == z && get_dist(src, F.core) <= CYBER_NODE_VIEW * 2)
			console_print("[F.dept]-CORE  [F.name]  [get_dist(src, F.core)]m [dir2text(get_dir(src, F.core))]  [F.contains(src) ? "INSIDE" : "BLACK ICE PERIMETER"]", F.color)
			count++
	if (!count)
		console_print("Nothing answers.")


/// Разобрать NID из аргумента index; null (с сообщением), если не найден.
/mob/observer/cyberspace/proc/console_target(list/args_list, index)
	if (length(args_list) < index)
		console_error("Missing NID.")
		return null
	var/id = uppertext(args_list[index])
	for (var/obj/O in known)
		if (knows(O) && get_z(O) == z && uppertext(web.nid_of(O)) == id)
			return O
	console_error("Unknown NID '[id]'.")
	return null


/mob/observer/cyberspace/proc/knows(obj/O)
	return !QDELETED(O) && cyber_anchor(O) && known[O] > world.time

/mob/observer/cyberspace/proc/remember_device(obj/O)
	known[O] = world.time + CYBER_KNOWN_TIME

/mob/observer/cyberspace/proc/forget_stale_devices()
	for (var/obj/O in known.Copy())
		if (QDELETED(O) || known[O] < world.time)
			known -= O


/mob/observer/cyberspace/proc/console_lift(direction)
	var/turf/T = get_turf(src)
	var/turf/pad
	for (var/turf/L in web.lifts_on(z))
		if (get_dist(T, L) <= 1)
			pad = L
			break
	if (!pad)
		console_error("No lift here.")
		return
	use_lift(pad, direction)


// ---------------------------------------------------------------------------
// Запуск скрипта (общий путь для всех команд скриптов)
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/proc/get_script(path)
	var/singleton/cyber_script/S = GET_SINGLETON(path)
	return (S in loaded()) ? S : null

/mob/observer/cyberspace/proc/script_ready_at(singleton/cyber_script/S)
	return cooldowns["[S.type]"] || 0

/mob/observer/cyberspace/proc/run_script(singleton/cyber_script/S, atom/target, mode)
	if (web_suspended)
		console_error("Stop the device session first.")
		return FALSE
	if (!deck || !(S in deck.loaded()))
		console_error(S.stock_max ? "[S.name]: no copies left." : "The [S.name] script is not loaded in your deck.")
		return FALSE
	var/ready = script_ready_at(S)
	if (ready > world.time)
		console_error("[S.name] is still recompiling ([round((ready - world.time) / 10, 0.1)]s).")
		return FALSE
	var/denial = S.can_use(src, target, mode)
	if (denial)
		console_error(S.own_words(denial))
		return FALSE
	if (deck.stalled())
		return FALSE
	var/cost = deck.script_cost(S)
	if (!deck.can_take(cost))
		console_error("The deck is overheating. Wait for it to cool.")
		return FALSE
	deck.add_heat(cost)
	cooldowns["[S.type]"] = world.time + S.cooldown * (deck.tuning_works(/singleton/cyber_tuning/deck) ? 0.7 : 1)
	S.use(src, target, mode)
	if (QDELETED(src) || leaving || !deck)
		return TRUE
	deck.script_ran(S, src)
	refresh_cyber_hud()
	return TRUE


// ---------------------------------------------------------------------------
// BREACH: пробивает файрвол консоли/APC. Пока файрвол цел, PROXY не встаёт.
//   soft -- тихо и долго (CYBER_BREACH_STEPS тиков), шанс ниже, следов нет;
//   hard -- мгновенно, почти наверняка, но искры, маяк, запись в журнале NTNet.
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// "\ref устройства" -> время, до которого его файрвол снят
	var/list/breached = list()

/singleton/cyber_web/proc/is_breached(obj/O)
	return O && breached["\ref[O]"] > world.time

/singleton/cyber_web/proc/set_breached(obj/O, until)
	breached["\ref[O]"] = until


// ---------------------------------------------------------------------------
// NID: настоящий (мод ntnet) или псевдо-NID, выданный Вебом
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// "\ref устройства" -> псевдо-NID для машин без настоящего
	var/list/fake_nids = list()
	var/list/used_nids = list()

/singleton/cyber_web/proc/nid_of(obj/O)
	var/singleton/cyber_node/N = node_for(O)
	var/id = N ? N.label(O) : null
	if (id)
		return id
	var/key = "\ref[O]"
	id = fake_nids[key]
	if (!id)
		var/prefix = uppertext(copytext(N ? N.name : "XX", 1, 3))
		do
			id = "[prefix][rand(1000, 9999)]"
		while (used_nids[id])
		used_nids[id] = TRUE
		fake_nids[key] = id
	return id


/// Крючок для команд из других файлов мода: вернуть TRUE, если команда обработана.
/mob/observer/cyberspace/proc/extra_command(cmd, list/args_list, raw)
	return FALSE


// ===========================================================================
// РАЗДЕЛ «entities»
// ===========================================================================
// ---------------------------------------------------------------------------
// СУЩНОСТИ ВЕБА. /datum/cyber_entity -- база для обитателей Сети (демоны, ICE-
// конструкты...). Сущность живёт рядом с раннером и обновляется его тиком.
// Сброс («purge») в будущем сможет их уничтожать.
//
// Первая сущность -- ПРИЗРАК. Выглядит как аватар раннера, видна только ему
// (галлюцинация Сети). Редко появляется на краю обзора, смотрит; иногда бросается
// на раннера со вспышкой и помехами, потом отступает и тает. Ощущение, что ты
// здесь не один -- даже когда один.
// ---------------------------------------------------------------------------
/datum/cyber_entity
	var/mob/observer/cyberspace/runner
	var/finished = FALSE

/datum/cyber_entity/New(mob/observer/cyberspace/who)
	..()
	runner = who

/datum/cyber_entity/Destroy()
	runner = null
	return ..()

/// FALSE -- появиться не удалось
/datum/cyber_entity/proc/start()
	return TRUE

/// Вызывается тиком раннера (раз в CYBER_TICK)
/datum/cyber_entity/proc/tick()
	return


// ---------------------------------------------------------------------------
// ПРИЗРАК
// ---------------------------------------------------------------------------
/datum/cyber_entity/phantom
	var/image/body
	var/turf/spot
	/// "watcher" -- смотрит и уходит; "lunge" -- бросается и уходит
	var/mode = "watcher"
	/// "appear" / "stare" / "lunge" / "retreat"
	var/stage = "appear"
	var/stage_until = 0
	var/static/list/whispers = list(
		"you are not alone here",
		"i see you",
		"turn around",
		"this was my deck once",
		"stay",
		"we are still connected",
		"who let you in")

/datum/cyber_entity/phantom/Destroy()
	if (runner && runner.client && body)
		runner.client.images -= body
	body = null
	spot = null
	return ..()

/datum/cyber_entity/phantom/start()
	if (!runner || !runner.client)
		return FALSE
	// место: проходимый видимый тайл подальше от раннера (у края обзора)
	var/list/candidates = list()
	var/far = max(runner.view_hx, runner.view_hy) - 2
	for (var/turf/T in runner.visible)
		var/d = get_dist(runner, T)
		if (d >= 5 && d <= far && runner.web.can_enter(T) && !runner.web.ice_level(T))
			candidates += T
	if (!length(candidates))
		return FALSE
	spot = pick(candidates)
	mode = prob(55) ? "lunge" : "watcher"
	body = image(CYBER_ICON, spot, "avatar")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_AVATAR - 0.05
	body.color = CYBER_COLOR_AVATAR
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.dir = get_dir(spot, runner)
	body.alpha = 0
	runner.client.images += body
	// проявляется неровно, как плохой сигнал
	animate(body, alpha = 70, time = 3)
	animate(alpha = 15, time = 1)
	animate(alpha = 110, time = 4)
	animate(alpha = 50, time = 1)
	animate(alpha = 95, time = 3)
	sound_to(runner, sound('sound/hallucinations/veryfar_noise.ogg', volume = 25))
	set_stage("stare", mode == "lunge" ? rand(15, 30) : rand(40, 80))
	return TRUE

/datum/cyber_entity/phantom/proc/set_stage(new_stage, duration)
	stage = new_stage
	stage_until = world.time + duration

/datum/cyber_entity/phantom/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || !spot || spot.z != runner.z)
		finish()
		return
	switch (stage)
		if ("stare")
			body.dir = get_dir(spot, runner)   // всегда смотрит на раннера
			if (prob(15))                       // подёргивается
				animate(body, alpha = 25, time = 1)
				animate(alpha = 95, time = 2)
			// подошёл слишком близко к наблюдателю -- тот уходит
			if (world.time >= stage_until || (mode == "watcher" && get_dist(runner, spot) <= 3))
				if (mode == "lunge")
					lunge()
				else
					retreat()
		if ("lunge")
			if (world.time >= stage_until)
				retreat()
		if ("retreat")
			if (world.time >= stage_until)
				finish()


/// Бросок к раннеру: вплотную, вспышка, тряска, помехи, шёпот.
/datum/cyber_entity/phantom/proc/lunge()
	var/turf/target = get_step(get_turf(runner), get_dir(runner, spot))
	if (!target)
		target = get_turf(runner)
	var/dx = (target.x - spot.x) * world.icon_size
	var/dy = (target.y - spot.y) * world.icon_size
	body.dir = get_dir(spot, runner)
	animate(body, pixel_x = dx, pixel_y = dy, alpha = 200, time = 3, easing = QUAD_EASING | EASE_IN)
	animate(transform = matrix(1.6, 0, 0, 0, 1.6, 0), color = "#ffffff", alpha = 255, time = 1)
	animate(color = CYBER_COLOR_BREACHED, time = 1)
	animate(transform = matrix(1.2, 0, 0, 0, 1.2, 0), color = CYBER_COLOR_AVATAR, time = 2)
	addtimer(new Callback(src, PROC_REF(scare)), 3)
	set_stage("lunge", 10)

/datum/cyber_entity/phantom/proc/scare()
	if (finished || !runner || !runner.client)
		return
	runner.cyber_shake(5, 8)
	runner.command_flash()
	runner.purge_flash()
	sound_to(runner, sound(pick('sound/hallucinations/behind_you1.ogg', 'sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/im_here1.ogg', 'sound/effects/ghost2.ogg'), volume = 45))
	to_chat(runner, "<span style='font-family: monospace; color: [CYBER_COLOR_BREACHED];'><b>[cyber_glitch_text("??? &gt;", 40)]</b> <i>[cyber_glitch_text(pick(whispers), 25)]</i></span>")


/// Отступает прочь от раннера и тает.
/datum/cyber_entity/phantom/proc/retreat()
	var/away = get_dir(runner, spot)
	if (!away)
		away = pick(GLOB.cardinal)
	var/turf/from = locate(spot.x + round(body.pixel_x / world.icon_size), spot.y + round(body.pixel_y / world.icon_size), spot.z)
	var/turf/dest = from
	for (var/i = 1 to rand(5, 8))
		var/turf/next = get_step(dest, away)
		if (!next)
			break
		dest = next
	body.dir = away
	animate(body, pixel_x = (dest.x - spot.x) * world.icon_size, pixel_y = (dest.y - spot.y) * world.icon_size, alpha = 0, transform = matrix(), time = 25, easing = SINE_EASING)
	set_stage("retreat", 26)

/datum/cyber_entity/phantom/proc/finish()
	finished = TRUE
	if (runner && runner.phantom == src)
		runner.phantom = null
	qdel(src)


// ---------------------------------------------------------------------------
// Аватар: появление призрака
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_entity/phantom/phantom
	var/next_phantom = 0

/mob/observer/cyberspace/proc/phantom_tick()
	if (phantom)
		phantom.tick()
		return
	if (world.time < next_phantom || leaving || web_suspended || !client)
		return
	if (world.time < session_end - CYBER_SESSION_LIMIT + CYBER_PHANTOM_GRACE)
		return
	if (!prob(CYBER_PHANTOM_CHANCE))
		return
	next_phantom = world.time + CYBER_PHANTOM_COOLDOWN
	phantom = new (src)
	if (!phantom.start())
		QDEL_NULL(phantom)

/mob/observer/cyberspace/proc/drop_phantom()
	if (phantom)
		var/datum/cyber_entity/phantom/P = phantom
		phantom = null
		qdel(P)


// ---------------------------------------------------------------------------
// ИНФОПОМЕХИ: облака битых пакетов, медленно блуждающие по Вебу. Влетишь в
// облако -- экран рвут помехи. Видны только своему раннеру, живут рядом с ним.
// ---------------------------------------------------------------------------
/datum/cyber_entity/noise
	var/image/body
	var/turf/spot
	var/next_step = 0

/datum/cyber_entity/noise/Destroy()
	if (runner)
		runner.noises -= src
		if (runner.client && body)
			runner.client.images -= body
	body = null
	spot = null
	return ..()

/datum/cyber_entity/noise/start()
	if (!runner || !runner.client)
		return FALSE
	var/list/candidates = list()
	for (var/turf/T in runner.visible)
		var/d = get_dist(runner, T)
		if (d >= 4 && d <= CYBER_NOISE_RANGE && runner.web.can_enter(T))
			candidates += T
	if (!length(candidates))
		return FALSE
	spot = pick(candidates)
	body = image(CYBER_ICON, spot, "glitch")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_FX - 0.5
	body.blend_mode = BLEND_ADD
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.color = pick("#6fd0dc", "#d0358a", "#9484c8")
	var/image/core = image(CYBER_ICON, "glitch")
	core.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
	core.color = "#ffffff"
	core.alpha = 120
	body.overlays += core
	body.alpha = 0
	runner.client.images += body
	// мерцание и "дыхание" облака; цвет гуляет по палитре Веба
	animate(body, alpha = 200, transform = matrix(1.2, 0, 0, 0, 0.9, 0), time = 4, loop = -1)
	animate(alpha = 90, transform = matrix(0.9, 0, 0, 0, 1.25, 0), time = 3)
	animate(alpha = 170, transform = matrix(1.3, 0, 0, 0, 1.1, 0), time = 2)
	animate(body, color = "#d0358a", time = 15, loop = -1, flags = ANIMATION_PARALLEL)
	animate(color = "#6fd0dc", time = 15)
	animate(color = "#9484c8", time = 15)
	next_step = world.time + CYBER_NOISE_STEP
	return TRUE

/datum/cyber_entity/noise/tick()
	if (finished)
		return
	if (!runner || !runner.client || !spot || spot.z != runner.z || get_dist(spot, runner) > CYBER_NOISE_RANGE + 4)
		vanish()
		return
	if (world.time >= next_step)
		next_step = world.time + CYBER_NOISE_STEP + rand(0, 10)
		var/list/dirs = shuffle(GLOB.cardinal.Copy())
		for (var/d in dirs)
			var/turf/N = get_step(spot, d)
			if (N && runner.web.can_enter(N))
				var/dx = (spot.x - N.x) * world.icon_size
				var/dy = (spot.y - N.y) * world.icon_size
				spot = N
				body.loc = N
				body.pixel_x = dx
				body.pixel_y = dy
				animate(body, pixel_x = 0, pixel_y = 0, time = CYBER_NOISE_STEP, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
				break
	if (get_turf(runner) == spot)
		runner.noise_hit(src)

/datum/cyber_entity/noise/proc/vanish()
	finished = TRUE
	if (body)
		animate(body, alpha = 0, time = 5, flags = ANIMATION_PARALLEL)
	QDEL_IN(src, 6)

/mob/observer/cyberspace
	var/list/noises = list()
	var/next_noise_hit = 0

/mob/observer/cyberspace/proc/noise_tick()
	for (var/datum/cyber_entity/noise/N in noises.Copy())
		N.tick()
	if (length(noises) < CYBER_NOISE_MAX && prob(25))
		var/datum/cyber_entity/noise/N = new (src)
		if (N.start())
			noises += N
		else
			qdel(N)

/// Влетел в облако помех: экран рвёт, звук трещит, облако рассыпается.
/mob/observer/cyberspace/proc/noise_hit(datum/cyber_entity/noise/N)
	if (world.time < next_noise_hit)
		return
	next_noise_hit = world.time + CYBER_NOISE_HIT_COOLDOWN
	command_flash()
	purge_flash()
	cyber_shake(2, 4)
	sound_to(src, sound(pick('sound/effects/sparks1.ogg', 'sound/effects/sparks2.ogg', 'sound/effects/sparks3.ogg'), volume = 30))
	sound_to(src, sound('sound/effects/radio_chatter.ogg', volume = 20))
	if (N)
		N.vanish()

/mob/observer/cyberspace/proc/noise_check()
	var/turf/T = get_turf(src)
	for (var/datum/cyber_entity/noise/N in noises)
		if (!N.finished && N.spot == T)
			noise_hit(N)
			return

/mob/observer/cyberspace/proc/drop_noises()
	for (var/datum/cyber_entity/noise/N in noises.Copy())
		qdel(N)
	noises.Cut()


// ===========================================================================
// РАЗДЕЛ «ambient»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЖИВОЙ ВЕБ: волна по полу и бегущие декорации.
//
// Всё здесь -- только картинки клиента раннера, "выстрелил и забыл": один вызов
// animate() задаёт движение, дальше его крутит клиент, сервер не тикает.
//  * Пол: по сетке бежит диагональная волна яркости (фаза = x + y), раз в
//    CYBER_FLOOR_WAVE_PERIOD; плитки floor_alt ещё и коротко искрят.
//  * Пакеты: светящийся пакет со шлейфом проносится по прямой в 4-8 тайлов.
//  * Дождь данных: вертикальные струи падают сквозь сетку и гаснут.
//  * Дампы: блок сырой памяти проступает и гаснет («perception»).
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


// ===========================================================================
// РАЗДЕЛ «font»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЦИФРОВОЙ ШРИФТ ВЕБА. Пиксельный 5x7 с рублеными углами (перечёркнутый ноль,
// "зубчатые" B и D, чтобы не путать с 8 и O) и чёрным контуром для читаемости.
// Глифы рисуются в коде один раз и складываются в одну иконку; строка собирается
// из оверлеев image, поэтому её цвет -- это просто color у image.
// ---------------------------------------------------------------------------
#define CYBER_GLYPH_ADVANCE 6   // ширина буквы + 1 пиксель зазора

/proc/cyber_glyphs()
	var/global/list/glyphs
	if (!glyphs)
		glyphs = list(
	"0" = list("#####", "#   #", "#  ##", "# # #", "##  #", "#   #", "#####"),
	"1" = list(" ##  ", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", " ### "),
	"2" = list("#####", "    #", "    #", "#####", "#    ", "#    ", "#####"),
	"3" = list("#####", "    #", "    #", " ####", "    #", "    #", "#####"),
	"4" = list("#   #", "#   #", "#   #", "#####", "    #", "    #", "    #"),
	"5" = list("#####", "#    ", "#    ", "#####", "    #", "    #", "#####"),
	"6" = list("#####", "#    ", "#    ", "#####", "#   #", "#   #", "#####"),
	"7" = list("#####", "#   #", "    #", "    #", "    #", "    #", "    #"),
	"8" = list("#####", "#   #", "#   #", "#####", "#   #", "#   #", "#####"),
	"9" = list("#####", "#   #", "#   #", "#####", "    #", "    #", "#####"),
	"A" = list("#####", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"),
	"B" = list("#### ", "#   #", "#   #", "#####", "#   #", "#   #", "#### "),
	"C" = list("#####", "#    ", "#    ", "#    ", "#    ", "#    ", "#####"),
	"D" = list("#### ", "#   #", "#   #", "#   #", "#   #", "#   #", "#### "),
	"E" = list("#####", "#    ", "#    ", "#### ", "#    ", "#    ", "#####"),
	"F" = list("#####", "#    ", "#    ", "#### ", "#    ", "#    ", "#    "),
	"G" = list("#####", "#    ", "#    ", "# ###", "#   #", "#   #", "#####"),
	"H" = list("#   #", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"),
	"I" = list("#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "#####"),
	"J" = list("    #", "    #", "    #", "    #", "#   #", "#   #", "#####"),
	"K" = list("#   #", "#  # ", "# #  ", "##   ", "# #  ", "#  # ", "#   #"),
	"L" = list("#    ", "#    ", "#    ", "#    ", "#    ", "#    ", "#####"),
	"M" = list("#   #", "## ##", "# # #", "#   #", "#   #", "#   #", "#   #"),
	"N" = list("#   #", "##  #", "# # #", "#  ##", "#   #", "#   #", "#   #"),
	"O" = list("#####", "#   #", "#   #", "#   #", "#   #", "#   #", "#####"),
	"P" = list("#####", "#   #", "#   #", "#####", "#    ", "#    ", "#    "),
	"Q" = list("#####", "#   #", "#   #", "#   #", "# # #", "#  ##", "#####"),
	"R" = list("#####", "#   #", "#   #", "#####", "# #  ", "#  # ", "#   #"),
	"S" = list(" ####", "#    ", "#    ", " ### ", "    #", "    #", "#### "),
	"T" = list("#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "  #  "),
	"U" = list("#   #", "#   #", "#   #", "#   #", "#   #", "#   #", "#####"),
	"V" = list("#   #", "#   #", "#   #", "#   #", "#   #", " # # ", "  #  "),
	"W" = list("#   #", "#   #", "#   #", "#   #", "# # #", "## ##", "#   #"),
	"X" = list("#   #", "#   #", " # # ", "  #  ", " # # ", "#   #", "#   #"),
	"Y" = list("#   #", "#   #", "#   #", "#####", "  #  ", "  #  ", "  #  "),
	"Z" = list("#####", "    #", "   # ", "  #  ", " #   ", "#    ", "#####"),
	"-" = list("     ", "     ", "     ", " ### ", "     ", "     ", "     "),
	"_" = list("     ", "     ", "     ", "     ", "     ", "     ", "#####"),
	"." = list("     ", "     ", "     ", "     ", "     ", "     ", "  #  "),
	":" = list("     ", "  #  ", "     ", "     ", "     ", "  #  ", "     "),
	"/" = list("    #", "    #", "   # ", "  #  ", " #   ", "#    ", "#    "),
	"#" = list(" # # ", "#####", " # # ", " # # ", " # # ", "#####", " # # "),
	"+" = list("     ", "  #  ", "  #  ", "#####", "  #  ", "  #  ", "     "),
	">" = list("#    ", " #   ", "  #  ", "   # ", "  #  ", " #   ", "#    "),
	"<" = list("    #", "   # ", "  #  ", " #   ", "  #  ", "   # ", "    #"),
	"\[" = list("###  ", "#    ", "#    ", "#    ", "#    ", "#    ", "###  "),
	"]" = list("  ###", "    #", "    #", "    #", "    #", "    #", "  ###"),
	"!" = list("  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "     ", "  #  "),
	"?" = list("#####", "    #", "    #", "  ###", "  #  ", "     ", "  #  "),
	"%" = list("##  #", "##  #", "   # ", "  #  ", " #   ", "#  ##", "#  ##"))
	return glyphs


/// Иконка со всеми глифами (state = символ) и чертой-подложкой "_line".
/proc/cyber_font_icon()
	var/global/icon/cached
	if (cached)
		return cached
	var/icon/font = new
	for (var/ch in cyber_glyphs())
		var/list/rows = cyber_glyphs()[ch]
		var/icon/G = cyber_blank_icon(32)
		// сначала контур (чёрные соседи), затем сами пиксели -- белые, их красит color
		for (var/pass = 1 to 2)
			for (var/r = 1 to 7)
				var/row = rows[r]
				for (var/c = 1 to 5)
					if (copytext(row, c, c + 1) != "#")
						continue
					var/px = c + 1          // x 2..6
					var/py = 10 - r         // y 9..3 (сверху вниз)
					if (pass == 1)
						G.DrawBox(rgb(0, 0, 0, 230), px - 1, py - 1, px + 1, py + 1)
					else
						G.DrawBox(rgb(255, 255, 255), px, py)
		font.Insert(G, ch)
	// "цифровая" черта под строкой: пунктир по ширине буквы
	var/icon/U = cyber_blank_icon(32)
	for (var/x = 1 to CYBER_GLYPH_ADVANCE step 2)
		U.DrawBox(rgb(255, 255, 255, 130), x + 1, 1)
	font.Insert(U, "_line")
	cached = font
	return cached


/// Ширина строки в пикселях.
/proc/cyber_text_width(text)
	return max(0, length_char(text) * CYBER_GLYPH_ADVANCE - 1)


/// Собрать строку цифровым шрифтом в оверлеи image I (по центру тайла, на высоте y).
/proc/cyber_draw_text(image/I, text, y = 10, underline = TRUE)
	I.overlays.Cut()
	text = uppertext(text)
	var/icon/font = cyber_font_icon()
	var/n = length_char(text)
	var/left = round(16 - cyber_text_width(text) / 2)
	for (var/i = 1 to n)
		var/ch = copytext_char(text, i, i + 1)
		var/x = left + (i - 1) * CYBER_GLYPH_ADVANCE - 1   // глиф нарисован с x=2
		if (underline)
			var/image/U = image(font, "_line")
			U.pixel_x = x
			U.pixel_y = y - 3
			I.overlays += U
		if (ch == " ")
			continue
		if (!cyber_glyphs()[ch])
			ch = "?"
		var/image/G = image(font, ch)
		G.pixel_x = x
		G.pixel_y = y - 3
		I.overlays += G

#undef CYBER_GLYPH_ADVANCE


// ===========================================================================
// РАЗДЕЛ «fortress»
// ===========================================================================
// ---------------------------------------------------------------------------
// КРЕПОСТИ ДАННЫХ.
//
// У блоков льда есть прочность: обычный -- CYBER_ICE_HP_1 ударов, укреплённый -- _2,
// чёрный лёд крепости -- _3. Трещины затягиваются, если долго не бить; разбитый лёд
// нарастает снова. Сейчас лёд проходит только TAPEWORM («tapeworm»), он считает по той же
// прочности. Бить лёд (ice_hit) пока нечем: взлом крепостей перерабатывается.
//
// Крепость данных -- кабинет главы отдела (ст. инженер, гл. врач, глава охраны,
// капитан, научрук). Её периметр (стены, двери, окна) покрыт чёрным льдом.
// Тревогу поднимают мины, ложное ядро и ACCESS: из ядра выходят стражи (охотятся на
// раннера, жгут деку), по радио отдела проходит сигнал, а информационный техник
// получает громкое предупреждение (он -- защитник крепостей).
// Отбиваются от стражей оружием и защитой деки («combat», «duel»).
// ACCESS изнутри крепости рядом с ядром открывает корневой доступ. Операции
// (влияние на реальный мир) подключаются через /datum/cyber_fortress/proc/operations().
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Урон льду (общий для всех раннеров)
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> list(ударов, время последнего удара)
	var/list/ice_damage = list()

/singleton/cyber_web/proc/ice_hp(level)
	switch (level)
		if (1)
			return CYBER_ICE_HP_1
		if (2)
			return CYBER_ICE_HP_2
		if (4)
			return CYBER_ICE_HP_4
		if (5)
			return CYBER_ICE_HP_5
	return CYBER_ICE_HP_3

/// 0..1 -- насколько блок разбит (для отрисовки трещин).
/singleton/cyber_web/proc/ice_crack(turf/T)
	var/list/D = ice_damage[T]
	if (!D)
		return 0
	if (world.time - D[2] > CYBER_ICE_FORGET)
		ice_damage -= T
		return 0
	var/level = ice_level(T)
	return level ? clamp(D[1] / ice_hp(level), 0, 1) : 0

/// Удар по льду. TRUE -- блок разбит.
/singleton/cyber_web/proc/ice_hit(turf/T, power = 1)
	var/level = ice_level(T)
	if (!level)
		return FALSE
	var/list/D = ice_damage[T]
	if (!D || world.time - D[2] > CYBER_ICE_FORGET)
		D = list(0, 0)
	D[1] += power
	D[2] = world.time
	ice_damage[T] = D
	if (D[1] < ice_hp(level))
		return FALSE
	ice_damage -= T
	melt_ice(T, CYBER_ICE_REGROW)
	return TRUE


/// Сколько ударов осталось блоку до разрушения.
/singleton/cyber_web/proc/ice_left(turf/T)
	var/level = ice_level(T)
	if (!level)
		return 0
	var/list/D = ice_damage[T]
	var/done = (D && world.time - D[2] <= CYBER_ICE_FORGET) ? D[1] : 0
	return max(0, ice_hp(level) - done)


// ---------------------------------------------------------------------------
// Эффекты льда
// ---------------------------------------------------------------------------
/// Разбитый блок гаснет на месте: без разлёта и осколков.
/mob/observer/cyberspace/proc/ice_shatter_fx(turf/T)
	var/image/I = shown_ice[T]
	if (I)
		shown_ice -= T
		animate(I, color = "#ffffff", time = 1)
		animate(alpha = 0, time = 3)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 5)

/mob/observer/cyberspace/proc/drop_fx_image(image/I)
	if (client)
		client.images -= I


/// Осколки льда разлетаются от блока.
/mob/observer/cyberspace/proc/ice_shards(turf/T, count, spread, col)
	if (!client)
		return
	if (!col)
		col = (web.ice_level(T) > 2) ? CYBER_COLOR_ICE_BLACK : CYBER_COLOR_ICE
	for (var/i = 1 to count)
		var/image/S = image(CYBER_ICON, T, pick("mote", "dust"))
		S.plane = CYBER_PLANE_WEB
		S.layer = CYBER_LAYER_FX
		S.color = prob(30) ? "#ffffff" : col
		S.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		client.images += S
		var/ang = rand(0, 359)
		var/dist = rand(round(spread / 2), spread)
		animate(S, pixel_x = round(cos(ang) * dist), pixel_y = round(sin(ang) * dist), alpha = 0, transform = turn(matrix(), rand(-180, 180)), time = rand(4, 8), easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), S), 9)


// ---------------------------------------------------------------------------
// Крепости
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	var/name = "data fortress"
	var/dept
	var/color = CYBER_COLOR_ICE_BLACK
	/// Путь кабинета СТРОКОЙ: на картах, где его нет, мод обязан собираться, крепости просто не будет
	var/area_type
	var/area/area
	var/turf/core
	/// "\ref раннера" -> время, до которого тревога по нему не повторяется
	var/list/alarmed = list()
	var/next_tech_warning = 0

/datum/cyber_fortress/engineering
	name = "ENGINEERING FORTRESS"
	dept = "ENG"
	color = "#cf9f5c"
	area_type = "/area/crew_quarters/heads/office/ce"

/datum/cyber_fortress/medical
	name = "MEDICAL FORTRESS"
	dept = "MED"
	color = "#86d8ac"
	area_type = "/area/crew_quarters/heads/office/cmo"

/datum/cyber_fortress/security
	name = "SECURITY FORTRESS"
	dept = "SEC"
	color = "#ff3b30"
	area_type = "/area/crew_quarters/heads/office/hos"

/datum/cyber_fortress/command
	name = "COMMAND FORTRESS"
	dept = "CMD"
	color = "#5aa7ff"
	area_type = "/area/crew_quarters/heads/office/captain"

/datum/cyber_fortress/science
	name = "SCIENCE FORTRESS"
	dept = "SCI"
	color = "#b072d8"
	area_type = "/area/crew_quarters/heads/office/rd"

/// Возвести крепость: чёрный лёд по периметру кабинета (стены, двери, окна).
/datum/cyber_fortress/proc/build(singleton/cyber_web/web)
	var/area_path = area_type ? text2path(area_type) : null
	if (!area_path)
		return FALSE
	for (var/area/A in world)
		if (A.type == area_path)
			area = A
			break
	if (!area)
		return FALSE
	var/list/turf/turfs = list()
	for (var/turf/T in area)
		turfs += T
	if (!length(turfs))
		return FALSE
	// ядро: у рабочего компьютера главы, иначе -- ближе к середине кабинета
	for (var/obj/machinery/computer/C in area)
		var/turf/T = get_turf(C)
		for (var/turf/N in orange(1, T))
			if (N.loc == area && !N.density && !(locate(/obj/machinery/door) in N))
				core = N
				break
		if (core)
			break
	if (!core)
		var/sx = 0
		var/sy = 0
		for (var/turf/T in turfs)
			sx += T.x
			sy += T.y
		var/turf/mid = locate(round(sx / length(turfs)), round(sy / length(turfs)), turfs[1].z)
		var/best = INFINITY
		for (var/turf/T in turfs)
			if (T.density)
				continue
			var/d = get_dist(T, mid)
			if (d < best)
				best = d
				core = T
	if (!core)
		return FALSE
	// периметр: тайлы кабинета, у которых сосед по стороне -- уже другой отсек
	for (var/turf/T in turfs)
		for (var/dir in GLOB.cardinal)
			var/turf/N = get_step(T, dir)
			if (N && N.loc != area)
				web.guards[T] = 3
				web.fortress_turfs[T] = src
				break
	web.fortress_turfs[core] = src
	return TRUE

/// Тревога: стражи против раннера и предупреждение защитникам, которые сейчас в Сети.
/datum/cyber_fortress/proc/alarm(mob/observer/cyberspace/runner)
	var/key = "\ref[runner]"
	if (alarmed[key] > world.time)
		return
	alarmed[key] = world.time + CYBER_SENTRY_LIFE
	runner.console_error("[name]: INTRUSION DETECTED. Sentries compiling.")
	runner.system_voice("brute", TRUE)
	sound_to(runner, sound('sound/machines/warning-buzzer.ogg', volume = 30))
	addtimer(new Callback(runner, TYPE_PROC_REF(/mob/observer/cyberspace, wake_sentries), src), CYBER_SENTRY_WAKE)
	warn_technicians("[name] IS UNDER ATTACK", "Black ICE of the [lowertext(name)] ([area.name]) is being broken. Intrusion traced to the APC in [runner.entry_apc ? cyber_area_name(runner.entry_apc) : "an unknown compartment"].")

/// Предупреждение сисопу, если он сейчас в Сети. В реальный мир ничего не уходит.
/datum/cyber_fortress/proc/warn_technicians(headline, details, force = FALSE)
	if (!force && world.time < next_tech_warning)
		return
	next_tech_warning = world.time + CYBER_TECH_WARN_COOLDOWN
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.leaving || !R.sysop_rights() || !R.same_net(core))
			continue
		R.console_print("!! [headline] !! [details]", color)
		sound_to(R, sound('sound/misc/notice1.ogg', volume = 50))

/// Операции корневого доступа. Пока пусто: список действий в разработке.
/datum/cyber_fortress/proc/operations()
	return list()

/// Раннер внутри крепости (за периметром чёрного льда).
/datum/cyber_fortress/proc/contains(atom/A)
	var/turf/T = get_turf(A)
	return T && T.loc == area


/singleton/cyber_web
	var/list/fortresses
	/// turf -> /datum/cyber_fortress (периметр и ядро)
	var/list/fortress_turfs = list()

/singleton/cyber_web/proc/build_fortresses()
	if (fortresses)
		return
	fortresses = list()
	for (var/path in subtypesof(/datum/cyber_fortress))
		var/datum/cyber_fortress/F = new path
		if (F.build(src))
			fortresses += F
		else
			qdel(F)

/singleton/cyber_web/proc/fortress_of(turf/T)
	return fortress_turfs[T]

/singleton/cyber_web/register_runner(mob/observer/cyberspace/C)
	build_fortresses()
	return ..()


// ---------------------------------------------------------------------------
// Ядро на экране раннера: пульсирующий знак цвета отдела и подпись
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_cores = list()
	var/list/sentries = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_cores)

/mob/observer/cyberspace/proc/sync_fortresses()
	if (!client || !web.fortresses)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || !visible[F.core])
			continue
		keep[F] = TRUE
		var/image/I = shown_cores[F]
		if (!I)
			I = image(CYBER_ICON, F.core, "sigil")
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_NODE
			I.color = F.color
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			I.appearance_flags = PIXEL_SCALE
			var/image/label = image(loc = F.core)
			label.plane = CYBER_PLANE_TEXT
			label.color = F.color
			label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
			cyber_draw_text(label, "[F.dept]-CORE", 30)
			I.overlays += label
			shown_cores[F] = I
			client.images += I
			animate(I, transform = matrix(1.5, 0, 0, 0, 1.5, 0), alpha = 255, time = 10, loop = -1, easing = SINE_EASING)
			animate(transform = matrix(1.15, 0, 0, 0, 1.15, 0), alpha = 170, time = 10, easing = SINE_EASING)
	prune(shown_cores, keep)


// ---------------------------------------------------------------------------
// Стражи крепости: вид, шаг и смерть. Как дерутся -- «hunters»
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry
	var/datum/cyber_fortress/fortress
	var/image/body
	var/turf/spot
	var/expire = 0

/datum/cyber_entity/sentry/Destroy()
	if (runner)
		runner.sentries -= src
		if (runner.client && body)
			runner.client.images -= body
	body = null
	spot = null
	fortress = null
	return ..()

/datum/cyber_entity/sentry/start()
	if (!runner || !runner.client || !fortress?.core)
		return FALSE
	spot = fortress.core
	expire = world.time + CYBER_SENTRY_LIFE
	body = image(CYBER_ICON, spot, "sentry")
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_ACTOR
	body.color = fortress.color
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.alpha = 0
	runner.client.images += body
	// выше раннера, ровно висит над полом
	body.transform = matrix(1.3, 0, 0, 0, 1.3, 4)
	animate(body, alpha = 255, time = 4)
	animate(body, transform = matrix(1.3, 0, 0, 0, 1.3, 7), time = 8, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
	animate(transform = matrix(1.3, 0, 0, 0, 1.3, 4), time = 8, easing = SINE_EASING)
	return TRUE

/datum/cyber_entity/sentry/tick()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || runner.web_suspended || runner.z != spot.z || world.time > expire)
		fade()
		return
	fight(get_turf(runner))                     // «hunters»

/datum/cyber_entity/sentry/proc/walk_to_turf(turf/R)
	var/d = get_dir(spot, R)
	if (!d)
		return
	for (var/try_dir in list(d, turn(d, 45), turn(d, -45), turn(d, 90), turn(d, -90)))
		var/turf/N = get_step(spot, try_dir)
		if (N && (runner.web.can_enter(N) || runner.web.fortress_of(N)))
			glide(N)
			return

/datum/cyber_entity/sentry/proc/glide(turf/N)
	var/dx = (spot.x - N.x) * world.icon_size
	var/dy = (spot.y - N.y) * world.icon_size
	spot = N
	body.loc = N
	body.dir = get_dir(N, runner)
	body.pixel_x = dx
	body.pixel_y = dy
	animate(body, pixel_x = 0, pixel_y = 0, time = CYBER_TICK, flags = ANIMATION_PARALLEL)

/// Срублен.
/datum/cyber_entity/sentry/proc/cut_down()
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = turn(matrix(1.6, 0, 0, 0, 0.2, 0), 45), color = "#ffffff", alpha = 0, time = 4)
	if (C && C.client)
		C.ice_shards(spot, 10, 20)
	QDEL_IN(src, 5)

/datum/cyber_entity/sentry/proc/fade()
	finished = TRUE
	if (body)
		animate(body, alpha = 0, time = 5)
	QDEL_IN(src, 6)

/mob/observer/cyberspace/proc/spawn_sentry(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/S = new (src)
	S.fortress = F
	if (!S.start())
		qdel(S)
		return
	sentries += S

/// Ядро собрало стражей: у раннера было время на одно дело.
/mob/observer/cyberspace/proc/wake_sentries(datum/cyber_fortress/F)
	if (leaving || QDELETED(src) || QDELETED(F))
		return
	for (var/i = 1 to CYBER_FORTRESS_SENTRIES)
		spawn_sentry(F)

/mob/observer/cyberspace/proc/sentry_tick()
	for (var/datum/cyber_entity/sentry/S in sentries.Copy())
		S.tick()

/mob/observer/cyberspace/proc/drop_sentries()
	for (var/datum/cyber_entity/sentry/S in sentries.Copy())
		qdel(S)
	sentries.Cut()


// ---------------------------------------------------------------------------
// Консоль: ACCESS у ядра
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/console_access()
	var/datum/cyber_fortress/F
	for (var/datum/cyber_fortress/C in web.fortresses)
		if (C.core && C.core.z == z && get_dist(src, C.core) <= CYBER_ACCESS_RANGE)
			F = C
			break
	if (!F)
		console_error("No fortress core within reach.")
		return
	if (!F.contains(src))
		console_error("[F.name]: you are outside the black ICE perimeter.")
		return
	F.alarm(src)
	F.warn_technicians("ROOT ACCESS TO THE [F.name]", "A runner has reached the core of the [lowertext(F.name)] ([F.area.name]). Intrusion traced to the APC in [entry_apc ? cyber_area_name(entry_apc) : "an unknown compartment"].", TRUE)
	console_print("ROOT ACCESS :: [F.name]", F.color)
	var/list/ops = F.operations()
	if (!length(ops))
		console_print("No root payloads are compiled for this fortress yet.", "#a0dce4")
		return
	for (var/op in ops)
		console_print("  [op]", "#a0dce4")


// ===========================================================================
// РАЗДЕЛ «fortress_defense»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЗАЩИТНЫЕ ПРОГРАММЫ КРЕПОСТЕЙ.
//
//  * ЛОГИЧЕСКАЯ МИНА -- скрыта. Наступил -- взрыв: нагрев, урон деке, оглушение
//    аватара и тревога крепости. PING проявляет мины в радиусе (каждому раннеру --
//    свои). Проявленную мину можно разминировать: DEFUSE рядом с ней и не двигаться
//    CYBER_MINE_DEFUSE_TIME; шаг в сторону во время разминирования -- подрыв.
//  * СМОЛА -- вязкий код вокруг ядра: шаг по ней втрое медленнее.
//  * ТРАССИРОВЩИК -- выходит из ядра по тревоге, держится поодаль и светит лучом: три
//    засечки -- местоположение ТЕЛА раннера уходит инфотехнику («hunters»).
//
// Защиту ставит сама крепость при постройке, а инфотехник-сисоп может расставлять
// мины и смолу где угодно (см. «infotech»). Всё хранится в Вебе, общее для всех.
// ---------------------------------------------------------------------------

#define CYBER_MINES_PER_FORTRESS 3
#define CYBER_MINE_HEAT          25
#define CYBER_MINE_DAMAGE        10
#define CYBER_MINE_STUN          (2 SECONDS)
#define CYBER_MINE_DEFUSE_TIME   (3 SECONDS)
#define CYBER_TAR_SLOW           3              // множитель задержки шага на смоле

/datum/cyber_defense
	var/name = "defense"
	var/kind
	var/turf/spot
	var/datum/cyber_fortress/fortress
	/// скрыта ли от раннеров, пока её не проявят
	var/hidden = FALSE
	/// "\ref раннера" -> TRUE: кому проявлена
	var/list/revealed_to = list()
	/// ckey поставившего техника (null -- родная защита крепости)
	var/placed_by
	/// 0 -- вечная; иначе world.time, когда исчезнет
	var/expire = 0

/datum/cyber_defense/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (spot && web.defenses[spot] == src)
		web.defenses -= spot
	spot = null
	fortress = null
	return ..()

/datum/cyber_defense/proc/visible_to(mob/observer/cyberspace/C)
	return !hidden || C.core_key() || revealed_to["\ref[C]"]

/datum/cyber_defense/proc/make_image(mob/observer/cyberspace/C)
	return null

/// Раннер вошёл на тайл.
/datum/cyber_defense/proc/stepped(mob/observer/cyberspace/C)
	return

/datum/cyber_defense/mine
	name = "logic mine"
	kind = "mine"
	hidden = TRUE

/datum/cyber_defense/mine/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "mine")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = CYBER_COLOR_PURGE
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
	animate(I, transform = turn(matrix(0.7, 0, 0, 0, 0.7, 0), 180), alpha = 255, time = 6, loop = -1)
	animate(transform = turn(matrix(0.55, 0, 0, 0, 0.55, 0), 360), alpha = 150, time = 6)
	return I

/datum/cyber_defense/mine/stepped(mob/observer/cyberspace/C)
	// ключ -- от своих крепостей, военные мины его не знают
	if (C.core_key() && !istype(fortress, /datum/cyber_fortress/military))
		return
	detonate(C)

/datum/cyber_defense/mine/proc/detonate(mob/observer/cyberspace/C)
	var/turf/T = spot
	for (var/mob/observer/cyberspace/R in C.web.runners)
		R.mine_blast_fx(T)
	C.stun_to(world.time + CYBER_MINE_STUN)
	C.defusing = null
	C.console_error("LOGIC MINE DETONATED: deck [C.deck ? C.deck.integrity_percent() : 0]%, signal frozen.")
	sound_to(C, sound('sound/effects/Explosion1.ogg', volume = 40))
	if (fortress)
		fortress.alarm(C)
	tell_owner("Your logic mine at [cyber_area_name(T)] caught a runner.")
	qdel(src)
	C.defense_burn(CYBER_MINE_HEAT, CYBER_MINE_DAMAGE, "LOGIC MINE", 15)

/datum/cyber_defense/proc/tell_owner(text)
	if (!placed_by)
		return
	// хозяин ловушки узнаёт о ней, только пока сам в Сети
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.ckey == placed_by)
			R.console_print("SYSOP: [text]", CYBER_COLOR_LINKED)

/datum/cyber_defense/tar
	name = "tar code"
	kind = "tar"

/datum/cyber_defense/tar/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "husk")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR + 0.2
	I.color = "#5b1d7a"
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	animate(I, alpha = 110, time = 12, loop = -1, easing = SINE_EASING)
	animate(alpha = 170, time = 12, easing = SINE_EASING)
	return I



// ---------------------------------------------------------------------------
// Реестр защиты в Вебе
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> /datum/cyber_defense (одна на тайл)
	var/list/defenses = list()

/singleton/cyber_web/proc/add_defense(path, turf/T, datum/cyber_fortress/F, owner, lifetime)
	if (!T || defenses[T])
		return null
	var/datum/cyber_defense/D = new path
	D.spot = T
	D.fortress = F
	D.placed_by = owner
	if (lifetime)
		D.expire = world.time + lifetime
		QDEL_IN(D, lifetime)
	defenses[T] = D
	return D

/singleton/cyber_web/proc/defense_at(turf/T)
	return defenses[T]

/// Крепость при постройке ставит смолу у ядра и мины по кабинету.
/datum/cyber_fortress/build(singleton/cyber_web/web)
	. = ..()
	if (!.)
		return
	var/list/free = list()
	for (var/turf/T in area)
		if (T.density || T == core || web.guards[T] || (locate(/obj/machinery/door) in T))
			continue
		free += T
	for (var/turf/T in free.Copy())
		if (get_dist(T, core) == 1)
			web.add_defense(/datum/cyber_defense/tar, T, src)
			free -= T
	for (var/i = 1 to CYBER_MINES_PER_FORTRESS)
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		if (get_dist(T, core) >= 2)
			web.add_defense(/datum/cyber_defense/mine, T, src)

/// По тревоге из ядра выходит ещё и трассировщик.
/datum/cyber_fortress/alarm(mob/observer/cyberspace/runner)
	var/fresh = !(alarmed["\ref[runner]"] > world.time)
	. = ..()
	if (fresh && runner && !runner.core_key())
		runner.spawn_tracer(src)


// ---------------------------------------------------------------------------
// Раннер: шаг, пинг, ACCESS, отрисовка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// сисоп (инфотехник из кресла): защита его не трогает и видна ему вся
	var/sysop = FALSE
	var/stun_until = 0
	var/datum/cyber_defense/mine/defusing
	var/list/shown_defenses = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_defenses)

/// Задержка шага: оглушение миной и вязкая смола.
/mob/observer/cyberspace/proc/step_delay()
	var/datum/cyber_defense/D = web.defense_at(loc)
	if (!core_key() && istype(D, /datum/cyber_defense/tar))
		return CYBER_MOVE_DELAY * CYBER_TAR_SLOW
	return CYBER_MOVE_DELAY

/mob/observer/cyberspace/cyber_step(direction)
	if (world.time < stun_until)
		return
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src))
		return
	if (defusing)
		var/datum/cyber_defense/mine/M = defusing
		defusing = null
		console_error("You moved while defusing!")
		if (!QDELETED(M))
			M.detonate(src)
		return
	var/datum/cyber_defense/D = web.defense_at(loc)
	if (D)
		D.stepped(src)

/mob/observer/cyberspace/do_ping()
	. = ..()
	var/key = "\ref[src]"
	var/found = 0
	for (var/turf/T in range(CYBER_PING_RANGE, src))
		var/datum/cyber_defense/D = web.defense_at(T)
		if (!D)
			continue
		if (D.hidden && !D.revealed_to[key])
			D.revealed_to[key] = TRUE
			found++
	if (found)
		console_print("PING: [found] trap\s exposed.", CYBER_COLOR_PURGE)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	sync_defenses()

/mob/observer/cyberspace/proc/sync_defenses()
	if (!client)
		return
	var/list/keep = list()
	for (var/turf/T in web.defenses)
		if (!visible[T])
			continue
		var/datum/cyber_defense/D = web.defenses[T]
		if (!D || !D.visible_to(src))
			continue
		keep[D] = TRUE
		if (!shown_defenses[D])
			var/image/I = D.make_image(src)
			if (I)
				shown_defenses[D] = I
				client.images += I
	prune(shown_defenses, keep)


// ---------------------------------------------------------------------------
// DEFUSE
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/console_defuse()
	var/key = "\ref[src]"
	var/datum/cyber_defense/mine/M
	for (var/turf/T in range(1, src))
		var/datum/cyber_defense/mine/D = web.defense_at(T)
		if (istype(D) && (D.revealed_to[key] || core_key()))
			M = D
			break
	if (!M)
		console_error("No exposed logic mine next to you.")
		return
	if (core_key())
		console_print("Mine disarmed.", CYBER_COLOR_LINKED)
		qdel(M)
		return
	defusing = M
	console_print("DEFUSING... hold still for [CYBER_MINE_DEFUSE_TIME / 10]s.", "#e6bc46")
	sound_to(src, sound('sound/machines/click.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(defuse_done), M), CYBER_MINE_DEFUSE_TIME)

/mob/observer/cyberspace/proc/defuse_done(datum/cyber_defense/mine/M)
	if (defusing != M)
		return
	defusing = null
	if (QDELETED(M))
		return
	if (deck)
		deck.add_heat(5)
	console_print("Logic mine disarmed.", CYBER_COLOR_LINKED)
	sound_to(src, sound('sound/machines/twobeep.ogg', volume = 30))
	ice_shards(M.spot, 8, 16)
	M.tell_owner("A runner disarmed your logic mine at [cyber_area_name(M.spot)].")
	qdel(M)

/// Взрыв мины: красные кольца, искры, тряска (виден всем раннерам рядом).
/mob/observer/cyberspace/proc/mine_blast_fx(turf/T)
	if (!client || web_suspended || T.z != z || get_dist(src, T) > 12)
		return
	for (var/i = 1 to 2)
		var/image/R = image(CYBER_RING_ICON, T, "ping")
		R.plane = CYBER_PLANE_WEB
		R.layer = CYBER_LAYER_FX
		R.color = i == 1 ? "#ff2a2a" : "#e6bc46"
		R.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.transform = CYBER_RING_SCALE(0.2)
		client.images += R
		animate(R, transform = CYBER_RING_SCALE(3 + i * 2), alpha = 0, time = 6 + i * 3, easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), R), 14)
	ice_shards(T, 12, 40)
	if (get_dist(src, T) <= 3)
		cyber_shake(4, 6)
		command_flash()


// ---------------------------------------------------------------------------
// Трассировщик: сам он в «hunters»
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/traced_until = 0

/mob/observer/cyberspace/proc/spawn_tracer(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/tracer/S = new (src)
	S.fortress = F
	if (!S.start())
		qdel(S)
		return
	sentries += S

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "defuse")
		console_defuse()
		return TRUE
	return ..()


// ===========================================================================
// РАЗДЕЛ «fortress_ops»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОПЕРАЦИИ КОРНЕВОГО ДОСТУПА.
//
// После ACCESS у ядра раннер на CYBER_ROOT_TIME получает корень крепости и
// запускает операции командой RUN <op> [аргументы]. Операции двух видов:
//  * чтение баз (sabotage = FALSE): досье охраны, медкарты, трудовые дела; тихо, без
//    отдельной тревоги. Их же читает сисоп из кресла (кроме hacker_only -- компромата);
//  * саботаж (sabotage = TRUE) -- только раннеру. Запускает ивенты билда, закреплённые за
//    отделом крепости; каждый запуск поднимает тревогу, идёт инфотехнику и админам.
// Новая операция = подтип /singleton/cyber_root_op.
// ---------------------------------------------------------------------------

#define CYBER_ROOT_TIME (90 SECONDS)
#define CYBER_MELTDOWN_STEPS 5   // по 2 секунды до взрыва пролата

/singleton/cyber_root_op
	var/id
	var/name
	var/desc
	/// "ENG"/"MED"/"SEC"/"CMD"/"SCI"; null -- есть у любой крепости
	var/dept
	var/sabotage = FALSE
	/// не саботаж, но сисопу недоступно (компромат)
	var/hacker_only = FALSE
	var/heat = 5
	var/cooldown = 30 SECONDS
	var/usage

/// Выполнить. Вернуть FALSE, если не вышло (тогда ни нагрева, ни кулдауна).
/singleton/cyber_root_op/proc/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	return TRUE


// ---------------------------------------------------------------------------
// Крепость: операции и их кулдауны
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	/// id операции -> world.time готовности
	var/list/op_ready = list()

/datum/cyber_fortress/proc/ops()
	. = list()
	for (var/singleton/cyber_root_op/O in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_root_op))
		if (O.id && (!O.dept || O.dept == dept))
			. += O

/datum/cyber_fortress/operations()
	. = list()
	for (var/singleton/cyber_root_op/O in ops())
		. += "[O.sabotage ? "!" : " "] [O.usage ? O.usage : O.id] -- [O.desc]"

/datum/cyber_fortress/proc/find_op(id)
	for (var/singleton/cyber_root_op/O in ops())
		if (O.id == id)
			return O


// ---------------------------------------------------------------------------
// Раннер: корень и команда RUN
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_fortress/root_fortress
	var/root_until = 0

/mob/observer/cyberspace/console_access()
	if (sysop)
		sysop_access()
		return
	. = ..()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core && F.core.z == z && get_dist(src, F.core) <= CYBER_ACCESS_RANGE && F.contains(src))
			root_fortress = F
			root_until = world.time + CYBER_ROOT_TIME
			console_print("Root session open for [CYBER_ROOT_TIME / 10]s. RUN &lt;op&gt; while inside the fortress. ! marks sabotage.", F.color)
			return

/// Сисоп: корень всех крепостей сразу, без тревоги; только служебные операции.
/mob/observer/cyberspace/proc/sysop_access()
	console_print("SYSOP ROOT :: maintenance operations available on every fortress.", CYBER_COLOR_LINKED)
	for (var/datum/cyber_fortress/F in web.fortresses)
		var/list/names = list()
		for (var/singleton/cyber_root_op/O in F.ops())
			if (!O.sabotage && !O.hacker_only)
				names += O.usage ? O.usage : O.id
		console_print("[F.dept]: [jointext(names, " | ")]", F.color)
	console_print("Usage: RUN &lt;op&gt; &lt;dept&gt; [args] (e.g. run patients).", CYBER_COLOR_DEAD)

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "run")
		console_run(args_list)
		return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_run(list/args_list)
	if (!length(args_list))
		console_error("Usage: run &lt;op&gt; [args]")
		return
	var/id = lowertext(args_list[1])
	var/list/rest = args_list.Copy(2)
	var/datum/cyber_fortress/F
	if (sysop)
		// крепость -- по отделу во втором слове или по отделу самой операции
		if (length(rest))
			for (var/datum/cyber_fortress/X in web.fortresses)
				if (lowertext(X.dept) == lowertext(rest[1]))
					F = X
					rest.Cut(1, 2)
					break
		if (!F)
			for (var/datum/cyber_fortress/X in web.fortresses)
				var/singleton/cyber_root_op/O = X.find_op(id)
				if (O && O.dept)
					F = X
					break
		if (!F)
			console_error("Name the department: run [id] eng|med|sec|cmd|sci")
			return
	else
		if (!root_fortress || world.time > root_until)
			root_fortress = null
			console_error("No root session.")
			return
		if (!root_fortress.contains(src))
			console_error("Root session dropped: you left the [root_fortress.name].")
			root_fortress = null
			return
		F = root_fortress
	var/singleton/cyber_root_op/O = F.find_op(id)
	if (!O)
		console_error("[F.name] has no '[id]' operation.")
		return
	if ((O.sabotage || O.hacker_only) && core_key())
		console_error("Signed credentials cannot run that payload.")
		return
	if (F.op_ready[O.id] > world.time)
		console_error("[uppertext(O.id)] is cooling down: [cyber_clock(F.op_ready[O.id] - world.time)].")
		return
	if (!sysop && deck && !deck.can_take(O.heat))
		console_error("Deck is too hot to run [uppertext(O.id)].")
		return
	console_print("RUN [uppertext(O.id)] @ [F.name]", F.color)
	if (!O.run_op(src, F, rest))
		return
	F.op_ready[O.id] = world.time + O.cooldown
	if (!sysop && deck)
		deck.add_heat(O.heat)
	if (O.sabotage)
		F.alarm(src)
		F.warn_technicians("SABOTAGE IN THE [F.name]", "Root payload '[O.name]' was executed from inside the [lowertext(F.name)].", TRUE)


// ---------------------------------------------------------------------------
// Помощники
// ---------------------------------------------------------------------------
/// Запустить ивент билда один раз: в очередь случайных ивентов он не вернётся.
/proc/cyber_launch_event(path, severity, name)
	return new path(new /datum/event_meta(severity, name, path, 0, null, 1, 0, 0, 0))

/// Саботаж виден всем раннерам: удар по ядру, волна цвета крепости и надпись на весь экран.
/mob/observer/cyberspace/proc/sabotage_fx(datum/cyber_fortress/F, title, subtitle)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(F.core, F.color, 14, 12)
		R.cyber_ring(F.core, "#ffffff", 8, 7)
		R.cyber_title(title, subtitle, F.color)
		R.cyber_shake(5, 9)
		R.command_flash()
		sound_to(R, sound('sound/ambience/bsd_alarm.ogg', volume = 30))
	system_voice("sabotage", TRUE)


// ---------------------------------------------------------------------------
// ИНЖЕНЕРНЫЙ: обесточивание, метеоры, отключение связи
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/gridfall
	id = "gridfall"
	dept = "ENG"
	name = "grid collapse"
	desc = "drop every APC and SMES on the ship for a few minutes"
	sabotage = TRUE
	heat = 45
	cooldown = 15 MINUTES

/singleton/cyber_root_op/gridfall/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/grid_check, EVENT_LEVEL_MODERATE, "Netrunner: Grid Check")
	C.sabotage_fx(F, "GRID COLLAPSE", "ALL COMPARTMENTS // 0 kW")
	C.console_print("Breaker network folded. The ship goes dark.", CYBER_COLOR_BREACHED)
	cyber_log("collapsed the power grid via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/meteors
	id = "meteors"
	dept = "ENG"
	name = "debris vectoring"
	desc = "blind the deflection grid and pull a meteor wave onto the hull"
	sabotage = TRUE
	heat = 60
	cooldown = 30 MINUTES

/singleton/cyber_root_op/meteors/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/meteor_wave, EVENT_LEVEL_MODERATE, "Netrunner: Meteor Wave")
	C.sabotage_fx(F, "COLLISION COURSE", "IMPACT IN ~60 SECONDS")
	C.console_print("Course correction denied. Debris field inbound in about a minute. Your body is on this ship too.", CYBER_COLOR_BREACHED)
	cyber_log("called a meteor wave via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/silence
	id = "silence"
	dept = "ENG"
	name = "comms blackout"
	desc = "overload the telecommunications core"
	sabotage = TRUE
	heat = 40
	cooldown = 15 MINUTES

/singleton/cyber_root_op/silence/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/communications_blackout, EVENT_LEVEL_MODERATE, "Netrunner: Communications Blackout")
	C.sabotage_fx(F, "SILENCE", "NO CARRIER // NO CARRIER // NO CARRIER")
	C.console_print("Telecommunications overloaded. Nobody can call for help.", CYBER_COLOR_BREACHED)
	cyber_log("blacked out telecommunications via cyberdeck.", C)
	return TRUE


// ---------------------------------------------------------------------------
// Досье: общая основа. Без имени -- список, с именем -- полная запись.
// Чтение баз тихое: тревогу поднимает уже сам вход в ядро.
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/records
	heat = 8
	cooldown = 3 SECONDS

/// Есть ли у человека запись в этой базе.
/singleton/cyber_root_op/records/proc/has_entry(datum/computer_file/report/crew_record/R)
	return TRUE

/// Приписка к строке списка.
/singleton/cyber_root_op/records/proc/summary(datum/computer_file/report/crew_record/R)
	return ""

/// Поля полной записи: list("Подпись" = значение).
/singleton/cyber_root_op/records/proc/fields(datum/computer_file/report/crew_record/R)
	return list()

/singleton/cyber_root_op/records/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/word = lowertext(jointext(args_list, " "))
	if (!word)
		var/n = 0
		for (var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
			if (!has_entry(R))
				continue
			C.console_print("  [R.get_name()] :: [R.get_job()][summary(R)]", F.color)
			n++
		C.console_print(n ? "[n] entr[n == 1 ? "y" : "ies"]. RUN [uppertext(id)] &lt;name&gt; opens the file." : "The database is empty.", CYBER_COLOR_LINKED)
		sound_to(C, sound('sound/machines/dotprinter.ogg', volume = 20))
		return TRUE
	for (var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
		if (!has_entry(R) || !findtext(lowertext(html_decode("[R.get_name()]")), word))
			continue
		C.console_print("===== [uppertext("[R.get_name()]")] // [R.get_job()] =====", "#ffffff")
		var/list/data = fields(R)
		for (var/key in data)
			var/value = "[data[key]]"
			if (!length(value))
				value = "no data"
			C.console_print("[key]: [replacetext(value, "\n", "<br>")]", F.color)
		C.command_flash()
		sound_to(C, sound('sound/machines/dotprinter.ogg', volume = 25))
		return TRUE
	C.console_error("No file matching '[html_encode(word)]'.")
	return FALSE


// ---------------------------------------------------------------------------
// ОХРАННЫЙ: Gr3yT1d3, деавторизация оружия, база охраны
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/greytide
	id = "greytide"
	dept = "SEC"
	name = "Gr3yT1d3 virus"
	desc = "infect the brig: in two minutes every door there opens and bolts"
	sabotage = TRUE
	heat = 45
	cooldown = 20 MINUTES

/singleton/cyber_root_op/greytide/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/prison_break, EVENT_LEVEL_MODERATE, "Netrunner: Gr3yT1d3")
	C.sabotage_fx(F, "Gr3yT1d3", "TH3 D00RS B3L0NG T0 US N0W")
	C.console_print("Gr3yT1d3 seeded into the brig subroutines. Doors fold in about two minutes.", CYBER_COLOR_BREACHED)
	cyber_log("released the Gr3yT1d3 virus into the brig via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/disarm
	id = "disarm"
	dept = "SEC"
	name = "firearms deauthorization"
	desc = "wipe the registration and fire authorization of every secured weapon aboard"
	sabotage = TRUE
	heat = 45
	cooldown = 20 MINUTES

/singleton/cyber_root_op/disarm/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zlevels = GetConnectedZlevels(F.core.z)
	var/n = 0
	for (var/obj/item/gun/G in GLOB.secure_weapons)
		if (!(get_z(G) in zlevels))
			continue
		// всегда разрешённые режимы не трогаем: без регистрации оружие всё равно не стреляет,
		// а программа Use of Force вернуть такой режим не умеет
		for (var/i = 1 to length(G.authorized_modes))
			if (G.authorized_modes[i] == AUTHORIZED)
				G.authorized_modes[i] = UNAUTHORIZED
		G.registered_owner = null
		G.verbs -= /obj/item/gun/proc/reset_registration
		n++
	if (!n)
		C.console_error("No secured weapons answer the network.")
		return FALSE
	C.sabotage_fx(F, "WEAPONS LOCKED", "[n] FIREARMS // AUTHORIZATION REVOKED")
	C.console_print("[n] secured weapon\s stripped of registration.", CYBER_COLOR_BREACHED)
	cyber_log("deauthorized [n] secured weapons via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/records/crime
	id = "crime"
	dept = "SEC"
	name = "security records"
	usage = "crime \[name\]"
	desc = "security database: criminal status, records, DNA and prints"

/singleton/cyber_root_op/records/crime/summary(datum/computer_file/report/crew_record/R)
	var/status = R.get_criminalStatus()
	return (status && status != GLOB.default_security_status) ? " <b>\[[status]\]</b>" : ""

/singleton/cyber_root_op/records/crime/fields(datum/computer_file/report/crew_record/R)
	return list("CRIMINAL STATUS" = R.get_criminalStatus(), "RECORD" = R.get_secRecord(), "DNA" = R.get_dna(), "FINGERPRINT" = R.get_fingerprint())


// ---------------------------------------------------------------------------
// МЕДИЦИНСКИЙ: датчики костюмов, ложная биоугроза, медкарты
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/flatline
	id = "flatline"
	dept = "MED"
	name = "life-sign failure"
	desc = "scramble suit sensors across the crew for a few minutes"
	sabotage = TRUE
	heat = 35
	cooldown = 12 MINUTES

/singleton/cyber_root_op/flatline/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/sensor_suit_jamming, EVENT_LEVEL_MAJOR, "Netrunner: Sensor Jamming")
	C.sabotage_fx(F, "FLATLINE", "ALL LIFE SIGNS LOST")
	sound_to(C, sound('sound/machines/flatline.ogg', volume = 25))
	C.console_print("Life-sign telemetry scrambled.", CYBER_COLOR_BREACHED)
	cyber_log("jammed suit sensors via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/outbreak
	id = "outbreak"
	dept = "MED"
	name = "false biohazard"
	desc = "announce a level 5 biohazard that does not exist"
	sabotage = TRUE
	heat = 35
	cooldown = 20 MINUTES

/singleton/cyber_root_op/outbreak/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	GLOB.using_map.level_x_biohazard_announcement(5)
	C.sabotage_fx(F, "OUTBREAK", "BIOHAZARD LEVEL 5 // CONFIRMED BY NOBODY")
	C.console_print("Level 5 biohazard announced. Let them hunt shadows.", CYBER_COLOR_BREACHED)
	cyber_log("faked a level 5 biohazard announcement via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/records/medical
	id = "patients"
	dept = "MED"
	name = "medical records"
	usage = "patients \[name\]"
	desc = "medical database: status, blood type, implants, allergies"

/singleton/cyber_root_op/records/medical/summary(datum/computer_file/report/crew_record/R)
	return " ([R.get_status()], [R.get_bloodtype()])"

/singleton/cyber_root_op/records/medical/fields(datum/computer_file/report/crew_record/R)
	return list("STATUS" = R.get_status(), "SPECIES" = R.get_species(), "BLOOD TYPE" = R.get_bloodtype(), "RECORD" = R.get_medRecord(), "IMPLANTS" = R.get_implants(), "ALLERGIES" = R.get_allergies())


// ---------------------------------------------------------------------------
// НАУЧНЫЙ: ложный псионический хор, подрыв пролатов
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/choir
	id = "choir"
	dept = "SCI"
	name = "false psionic choir"
	desc = "announce a psionic signal that nobody is singing"
	sabotage = TRUE
	heat = 35
	cooldown = 20 MINUTES

/singleton/cyber_root_op/choir/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	// тот же текст, что у настоящего ивента (mods/psionics, minispasm): отличить на слух нельзя
	priority_announcement.Announce("ПРИОРИТЕТНОЕ ОПОВЕЩЕНИЕ: Ф-[rand(50, 80)] ОБНАРУЖЕНА ЛОКАЛЬНАЯ ПЕРЕДАЧА ПСИОНИЧЕСКОГО СИГНАЛА ([rand(70, 100)]% СОВПАДЕНИЕ) (ИСТОЧНИК СИГНАЛА ТРИАНГУЛИРОВАН — СОСЕДНИЙ МЕСТНЫЙ УЧАСТОК): Всем сотрудникам рекомендуется избегать воздействия активного аудиопередающего оборудования, включая радиогарнитуры и переговорные устройства на время трансляции сигнала.", "Автоматическое сообщение массива датчиков Фонда Кухулин")
	C.sabotage_fx(F, "THE CHOIR", "SIGNAL SIGNAL SIGNAL SIGNAL")
	sound_to(C, sound('sound/hallucinations/wail.ogg', volume = 25))
	C.console_print("The Foundation array reports a choir. There is no choir.", CYBER_COLOR_BREACHED)
	cyber_log("faked a psionic signal announcement via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/meltdown
	id = "meltdown"
	dept = "SCI"
	name = "protolathe meltdown"
	desc = "overload every protolathe aboard until it explodes"
	sabotage = TRUE
	heat = 60
	cooldown = 30 MINUTES

/singleton/cyber_root_op/meltdown/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zlevels = GetConnectedZlevels(F.core.z)
	var/list/lathes = list()
	for (var/obj/machinery/fabricator/rnd/protolathe/P in SSmachines.get_machinery_of_type(/obj/machinery/fabricator/rnd/protolathe))
		if (P.z in zlevels)
			lathes += P
	if (!length(lathes))
		C.console_error("No protolathe answers the network.")
		return FALSE
	for (var/obj/machinery/fabricator/rnd/protolathe/P in lathes)
		cyber_lathe_meltdown(P, CYBER_MELTDOWN_STEPS)
	C.sabotage_fx(F, "MELTDOWN", "[length(lathes)] PROTOLATHE[length(lathes) == 1 ? "" : "S"] // CONTAINMENT RELEASED")
	C.console_print("[length(lathes)] protolathe\s past the safety limit. Detonation in [CYBER_MELTDOWN_STEPS * 2] seconds.", CYBER_COLOR_BREACHED)
	cyber_log("is detonating [length(lathes)] protolathe\s via cyberdeck.", C, get_turf(lathes[1]))
	return TRUE

/// Пролат воет и искрит всё чаще -- время убежать есть, -- затем взрывается.
/proc/cyber_lathe_meltdown(obj/machinery/P, steps_left)
	if (QDELETED(P))
		return
	var/turf/T = get_turf(P)
	if (!T)
		return
	if (steps_left <= 0)
		qdel(P)
		explosion(T, 6, EX_ACT_HEAVY)
		return
	if (steps_left == CYBER_MELTDOWN_STEPS)
		var/obj/effect/cyber_purge_warning/W = new (T)
		QDEL_IN(W, CYBER_MELTDOWN_STEPS * 2 SECONDS)
		playsound(T, 'sound/effects/siren.ogg', 60, FALSE)
	playsound(T, 'sound/machines/warning-buzzer.ogg', 70, FALSE)
	cyber_sparks(P, 6 - steps_left)
	P.shake_animation(4)
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_lathe_meltdown), P, steps_left - 1), 2 SECONDS)


// ---------------------------------------------------------------------------
// КОМАНДНЫЙ: взломанное оповещение, компромат, трудовые дела
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/hijack
	id = "hijack"
	dept = "CMD"
	name = "hijacked broadcast"
	usage = "hijack &lt;text&gt;"
	desc = "break into the announcement channel with your own words"
	sabotage = TRUE
	heat = 35
	cooldown = 5 MINUTES

/singleton/cyber_root_op/hijack/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/text = sanitize(jointext(args_list, " "), 300)
	if (!text)
		C.console_error("Usage: run hijack &lt;text&gt;")
		return FALSE
	// слова хакера не портим, помехи -- только вокруг них
	var/frame_a = cyber_glitch_text("ЗАЩИЩЁННЫЙ КАНАЛ КОМАНДОВАНИЯ", 45)
	var/frame_b = cyber_glitch_text("ПОДПИСЬ ОТПРАВИТЕЛЯ НЕ НАЙДЕНА", 35)
	priority_announcement.Announce("<span style='font-family: monospace'>[frame_a]<br><br><b>&gt; [text]</b><br><br>[frame_b]</span>", "▓▒░ К4НАЛ П3РЕХВ4ЧЕН ░▒▓", new_sound = sound('sound/misc/interference.ogg', volume = 55), msg_sanitized = 1)
	C.sabotage_fx(F, "ON AIR", "EVERYONE IS LISTENING")
	C.console_print("Broadcast hijacked. They all heard you.", CYBER_COLOR_BREACHED)
	cyber_log("hijacked the announcement channel via cyberdeck: [text]", C)
	return TRUE

/singleton/cyber_root_op/records/leverage
	id = "leverage"
	dept = "CMD"
	name = "compromising material"
	usage = "leverage \[name\]"
	desc = "exploitable information, the kind syndicate uplinks sell"
	hacker_only = TRUE
	heat = 20
	cooldown = 10 SECONDS

/singleton/cyber_root_op/records/leverage/has_entry(datum/computer_file/report/crew_record/R)
	return length(R.get_antagRecord())

/singleton/cyber_root_op/records/leverage/fields(datum/computer_file/report/crew_record/R)
	return list("FACTION" = R.get_faction(), "EXPLOITABLE" = R.get_antagRecord())

/singleton/cyber_root_op/records/employment
	id = "employment"
	dept = "CMD"
	name = "employment records"
	usage = "employment \[name\]"
	desc = "employment database: home system, qualifications, history"

/singleton/cyber_root_op/records/employment/fields(datum/computer_file/report/crew_record/R)
	return list("RANK" = R.get_rank(), "BRANCH" = R.get_branch(), "HOME SYSTEM" = R.get_homeSystem(), "QUALIFICATIONS" = R.get_skillset(), "RECORD" = R.get_emplRecord())

#undef CYBER_ROOT_TIME
#undef CYBER_MELTDOWN_STEPS


// ===========================================================================
// РАЗДЕЛ «infotech»
// ===========================================================================
// ---------------------------------------------------------------------------
// ИНФОТЕХНИК -- СИСОП СЕТИ.
//
// В комнате мониторинга телекоммуникаций стоит КРЕСЛО НЕТРАННЕРА со встроенной
// декой сисопа: имплант не нужен, нужен доступ к телекомам. Сел, пристегнулся,
// "Dive into the Web" -- и ты в Сети как сисоп:
//  * защита крепостей тебя не трогает, мины и приманки видны, чёрный лёд
//    крепостей проходим, выход -- откуда угодно (связь держит кресло);
//  * ACCESS даёт корень всех крепостей сразу -- только служебные операции;
//  * NETSTAT -- кто сейчас в Сети, откуда подключён и насколько горяча его дека;
//  * скрипты сисопа («sysop_scripts») и UPLIFT (временный лифт); гнёзда открыты, их меняют
//    программой deckware с любого компьютера рядом с креслом;
//  * своя дека не отключается: её скрипты, код, подписи отделов и ботнет работают вместе со скриптами кресла, греется
//    и получает урон тоже она. Кресло добавляет запас по нагреву и мощность. Сгорела -- сессию держит дека кресла;
//  * кто сел без своего льда, того на время сессии закрывает лёд кресла.
// Сессия длиннее обычной, но тело в кресле беззащитно: встал или кресло
// сдвинули -- связь рвётся.
// ---------------------------------------------------------------------------

#define CYBER_SYSOP_SESSION      (60 MINUTES)
#define CYBER_SYSOP_LIFT_TIME    (2 MINUTES)
#define CYBER_SYSOP_ACCESS       access_tcomsat
#define CYBER_SYSOP_COOLING      50              // на столько больше держит своя дека, пока её охлаждает кресло

// ---------------------------------------------------------------------------
// Кресло и встроенная дека
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/sysop
	name = "sysop deck"
	desc = "A console-grade deck built into a netrunner chair."
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/tech/mend, /singleton/cyber_script/tech/scrub, /singleton/cyber_script/tech/trace, /singleton/cyber_script/tech/vulcan, /singleton/cyber_script/aegis, /singleton/cyber_script/tech/quarantine, /singleton/cyber_script/tech/howitzer, /singleton/cyber_script/tech/steamroller, /singleton/cyber_script/tech/recall, /singleton/cyber_script/sysop_lift, /singleton/cyber_script/sudo)
	icon_state = "deck_sysop"
	max_heat = 150
	script_bays = 13

/obj/structure/bed/chair/office/netrunner
	name = "netrunner chair"
	desc = "A reworked operating table wired straight into the telecommunications core. Lie down, buckle in and it lets the system operator dive into the Web without a neural deck."
	anchored = TRUE
	// спрайт -- переделанный операционный стол: неоновый кабель, тёмная обивка; во время сессии мигает
	icon = 'mods/cyberdeck/icons/netrunner_chair.dmi'
	icon_state = "netrunner"
	color = null
	buckle_stance = BUCKLE_FORCE_PRONE
	buckle_pixel_shift = list(0, 0, 4)
	obj_flags = 0
	var/obj/item/organ/internal/augment/active/cyberdeck/sysop/deck
	var/mob/observer/cyberspace/session

/obj/structure/bed/chair/office/netrunner/Initialize()
	. = ..()
	deck = new (src)

// Без материалов, обивки и подлокотников офисного кресла: свой спрайт целиком.
/obj/structure/bed/chair/office/netrunner/on_update_icon()
	ClearOverlays()
	icon_state = session ? "netrunner_active" : "netrunner"
	SetName(initial(name))

/obj/structure/bed/chair/office/netrunner/Destroy()
	if (session)
		var/mob/observer/cyberspace/S = session
		session = null
		S.jack_out(CYBER_EXIT_FORCED, "The netrunner chair is torn apart!")
	QDEL_NULL(deck)
	return ..()

/obj/structure/bed/chair/office/netrunner/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		if (deck)
			to_chat(user, SPAN_NOTICE("Sysop deck: [deck.integrity_percent()]%, heat [round(deck.heat)]/[deck.max_heat]."))

/obj/structure/bed/chair/office/netrunner/verb/dive()
	set name = "Dive into the Web"
	set category = "Object"
	set src in view(0)
	var/mob/living/carbon/human/H = usr
	if (!istype(H) || H.buckled != src || H.stat || !H.client)
		to_chat(usr, SPAN_WARNING("Buckle into the chair first."))
		return
	if (session)
		to_chat(H, SPAN_WARNING("The chair already carries a session."))
		return
	if (!deck || deck.is_broken())
		to_chat(H, SPAN_WARNING("The sysop deck is fried."))
		return
	var/obj/item/card/id/I = H.GetIdCard()
	if (!I || !(CYBER_SYSOP_ACCESS in I.GetAccess()))
		to_chat(H, SPAN_WARNING("The chair refuses your credentials: telecommunications access required."))
		return
	H.visible_message(SPAN_NOTICE("[H] leans back as the netrunner chair's headrest clamps around their skull."), SPAN_NOTICE("The headrest clamps down. Handshake with the telecommunications core..."))
	if (!do_after(H, CYBER_JACK_DELAY, src))
		return
	if (session || H.buckled != src || !H.client)
		return
	var/mob/observer/cyberspace/C = new (get_turf(src))
	if (!C.begin_sysop(H, src))
		qdel(C)

/// Своя дека в кресле остаётся главной, кресло её дополняет. Нет своей или сгорела -- работает дека кресла.
/mob/living/carbon/human/get_cyberdeck()
	. = ..()
	var/obj/structure/bed/chair/office/netrunner/N = buckled
	if (!. && istype(N) && N.deck && !N.deck.is_broken())
		return N.deck

/// Дека кресла, в котором сидит хозяин этой. live -- только пока он в Сети через кресло.
/obj/item/organ/internal/augment/active/cyberdeck/proc/chair_deck(live = TRUE)
	var/mob/living/carbon/human/H = owner
	var/obj/structure/bed/chair/office/netrunner/N = istype(H) ? H.buckled : null
	if (!istype(N) || !N.deck || N.deck == src || N.deck.is_broken())
		return null
	if (live && N.session?.body != H)
		return null
	return N.deck

/// Сколько копий кода под рукой, вместе с памятью кресла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/copies(singleton/cyber_script/S)
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	return (code[S] || 0) + (C ? (C.code[S] || 0) : 0)

/// Подпись отдела собрана в этой деке или в кресле.
/obj/item/organ/internal/augment/active/cyberdeck/proc/gate_signed(id)
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	return gate_keys[id] || C?.gate_keys[id]

/// Свободна ли клетка под кресло: пол без плотных вещей, конструкций и машин (кабели и трубы не мешают).
/proc/cyber_chair_spot_ok(turf/T)
	if (!istype(T, /turf/simulated/floor) || T.density)
		return FALSE
	for (var/atom/movable/AM in T)
		if (AM.density || istype(AM, /obj/structure) || istype(AM, /obj/machinery))
			return FALSE
	return TRUE

/// Кресло в комнате мониторинга телекомов (если на карте его ещё нет): у компьютера, лицом к нему.
/hook/roundstart/proc/cyber_place_netrunner_chair()
	if (locate(/obj/structure/bed/chair/office/netrunner) in world)
		return TRUE
	var/room = text2path("/area/tcommsat/computer")   // строкой: комната есть не на каждой карте
	if (!room)
		return TRUE
	for (var/area/A in world)
		if (!istype(A, room))
			continue
		var/turf/best
		var/face
		for (var/obj/machinery/computer/C in A)
			for (var/d in GLOB.cardinal)
				var/turf/T = get_step(C, d)
				if (T && T.loc == A && cyber_chair_spot_ok(T))
					best = T
					face = get_dir(T, C)
					break
			if (best)
				break
		if (!best)
			for (var/turf/T in A)
				if (cyber_chair_spot_ok(T))
					best = T
					break
		if (best)
			var/obj/structure/bed/chair/office/netrunner/N = new (best)
			if (face)
				N.set_dir(face)
			log_debug("Netrunner chair placed at [best.x],[best.y],[best.z] ([A.name]).")
			return TRUE
	log_debug("Netrunner chair: no free spot in /area/tcommsat/computer.")
	return TRUE


// ---------------------------------------------------------------------------
// Сессия сисопа
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/obj/structure/bed/chair/office/netrunner/sysop_chair
	/// лёд одолжило кресло: с концом сессии он уйдёт
	var/lent_ice = FALSE
	/// своя дека, которую охлаждает кресло
	var/obj/item/organ/internal/augment/active/cyberdeck/docked

/mob/observer/cyberspace/proc/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	body = H
	sysop = TRUE
	sysop_chair = chair
	var/area/A = get_area(chair)
	entry_apc = A ? A.apc : null
	deck = H.get_cyberdeck() || chair.deck
	if (!deck || !H.ckey)
		return FALSE
	entry_turf = web.nearest_enterable(get_turf(chair))
	if (!entry_turf)
		to_chat(H, SPAN_WARNING("The core finds nowhere to anchor you."))
		return FALSE
	allowed_z = GetConnectedZlevels(entry_turf.z)
	chair.session = src
	chair.update_icon()
	real_name = "[H.real_name] (sysop)"
	SetName(real_name)
	color = "#86dc7c"
	last_damage = H.getBruteLoss() + H.getFireLoss()
	session_end = world.time + CYBER_SYSOP_SESSION
	forceMove(entry_turf)
	was_resting = H.resting
	web.register_runner(src)
	ckey = H.ckey
	if (!client)
		web.unregister_runner(src)
		chair.session = null
		chair.update_icon()
		return FALSE
	if (!H.cyber_ice && !length(H.cyber_oc_parts))
		lent_ice = TRUE
		H.cyber_ice = GET_SINGLETON(/singleton/cyber_body_ice/corporate)     // не set_body_ice(): тот ещё и лечит
		H.cyber_ice_damage = 0
		H.cyber_ice_open_until = 0
	if (deck != chair.deck)
		docked = deck
		docked.max_heat += CYBER_SYSOP_COOLING
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	addtimer(new Callback(src, PROC_REF(console_print), "SYSOP SESSION.", CYBER_COLOR_LINKED), loading_time + 5)
	return TRUE

/mob/observer/cyberspace/link_ok()
	if (!sysop)
		return ..()
	return sysop_chair && !QDELETED(sysop_chair) && body && body.buckled == sysop_chair

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (sysop_chair)
		sysop_chair.session = null
		sysop_chair.update_icon()
		sysop_chair = null
	if (docked)
		docked.max_heat -= CYBER_SYSOP_COOLING
		docked.heat = min(docked.heat, docked.max_heat)
		docked = null
	if (lent_ice)
		lent_ice = FALSE
		if (istype(body) && body.cyber_ice && body.cyber_ice.type == /singleton/cyber_body_ice/corporate)
			body.set_body_ice(null)
	return ..()

/// Сисоп выходит откуда угодно: связь держит кресло.
/mob/observer/cyberspace/request_exit()
	if (sysop && !leaving)
		jack_out(CYBER_EXIT_NORMAL)
		return
	return ..()

/// Сисоп проходит сквозь чёрный лёд крепостей (это его лёд).
/mob/observer/cyberspace/cyber_step(direction)
	if (core_key() && !leaving && client && world.time >= stun_until)
		var/turf/dest = get_step(src, direction)
		if (dest && web.guards[dest] == 3 && (dest.z in allowed_z))
			set_dir(direction)
			var/turf/old = loc
			forceMove(dest)
			avatar_trail(old)
			refresh_view()
			return
	return ..()

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "netstat")
		if (!sysop_rights())
			console_error("NETSTAT needs sysop credentials.")
		else
			console_netstat()
		return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_netstat()
	var/n = 0
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving)
			continue
		n++
		var/where = (R.z == z) ? "[get_dist(src, R)]m [dir2text(get_dir(src, R))]" : "another deck"
		var/col = R.sysop ? CYBER_COLOR_LINKED : CYBER_COLOR_BREACHED
		var/list/flags = list()
		if (R.sysop)
			flags += "SYSOP"
		if (R.root_fortress && R.root_until > world.time)
			flags += "ROOT:[R.root_fortress.dept]"
		if (R.traced_until > world.time && R.body)
			flags += "BODY:[cyber_area_name(R.body)]"
		console_print("RUNNER-[copytext(md5("\ref[R]"), 1, 5)]  jack: [R.entry_apc ? cyber_area_name(R.entry_apc) : "?"]  [where]  heat [R.deck ? round(R.deck.heat) : 0]  [jointext(flags, " ")]", col)
	if (!n)
		console_print("The Web is quiet: no other runners.", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// Временный лёд и временные лифты
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> world.time: лёд, поднятый сисопом
	var/list/temp_ice = list()
	/// turf -> world.time: лифты, поднятые сисопом
	var/list/temp_lifts = list()

/// Никого ли на этом тайле нет: лёд не растёт сквозь тех, кто в Сети.
/singleton/cyber_web/proc/ice_fits(turf/T)
	if (!T || istype(T, /turf/space) || istype(T, /turf/simulated/open))
		return FALSE
	for (var/mob/observer/cyberspace/R in runners)
		if (R.loc == T)
			return FALSE
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.spot == T && !A.dead)
			return FALSE
	return TRUE

/singleton/cyber_web/proc/raise_temp_ice(turf/T, duration)
	if (!T || guards[T] || ice_level(T) || !can_enter(T) || !ice_fits(T))
		return FALSE
	guards[T] = 2
	temp_ice[T] = world.time + duration
	addtimer(new Callback(src, PROC_REF(drop_temp_ice), T), duration)
	return TRUE

/singleton/cyber_web/proc/drop_temp_ice(turf/T)
	if (!temp_ice[T] || temp_ice[T] > world.time)
		return
	temp_ice -= T
	if (guards[T] == 2)
		guards -= T

/singleton/cyber_web/lifts_on(z)
	. = ..()
	var/list/extra
	for (var/turf/T in temp_lifts)
		if (temp_lifts[T] <= world.time)
			temp_lifts -= T
			continue
		if (T.z == z && !(T in .))
			LAZYADD(extra, T)
	if (extra)
		. = . + extra   // копия: не портим список случайных площадок

/singleton/cyber_web/proc/raise_temp_lift(turf/T, duration)
	if (!T || !can_enter(T) || (!HasAbove(T.z) && !HasBelow(T.z)))
		return FALSE
	temp_lifts[T] = world.time + duration
	return TRUE


// ---------------------------------------------------------------------------
// Скрипты деки сисопа
// ---------------------------------------------------------------------------


/singleton/cyber_script/sysop_lift
	name = "UPLIFT"
	desc = "Sysop only. Opens a temporary lift pad under you for two minutes."
	heat = 15
	cooldown = 30 SECONDS
	command = "uplift"
	usage = "uplift"

/singleton/cyber_script/sysop_lift/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "UPLIFT answers only to sysop credentials."

/singleton/cyber_script/sysop_lift/use(mob/observer/cyberspace/user, atom/target, mode)
	if (!user.web.raise_temp_lift(get_turf(user), CYBER_SYSOP_LIFT_TIME))
		user.console_error("No deck above or below to link a lift to.")
		return
	user.console_print("UPLIFT: lift pad open here for [CYBER_SYSOP_LIFT_TIME / (1 MINUTE)] min. LIFT UP/DOWN to ride.", CYBER_COLOR_PAD)
	user.refresh_view(TRUE)


#undef CYBER_SYSOP_SESSION
#undef CYBER_SYSOP_LIFT_TIME
#undef CYBER_SYSOP_ACCESS
#undef CYBER_SYSOP_COOLING


// ===========================================================================
// РАЗДЕЛ «sysop_scripts»
// ===========================================================================
// ---------------------------------------------------------------------------
// СКРИПТЫ СИСОПА. Работают только из кресла нетраннера («infotech») и с админской деки:
//    MEND  -- на себя: заново выращивает разбитый лёд и заживляет трещины вокруг; в тайл: чинит его
//             или ставит там блок льда на минуту;
//    SCRUB -- срывает чужие прокси и поднимает снятые файрволы вокруг;
//    TRACE -- пеленгует ближайшего чужого раннера: его тело видно в NETSTAT;
//    VULCAN («vulcan») -- пулемёт: взять в ладонь, зажать ЛКМ и наводить;
//    QUARANTINE («anomaly») -- клетка для сущности;
//    HOWITZER, STEAMROLLER, RECALL («artillery») -- тяжёлые орудия.
// Своя дека необязательна; есть -- работает вместе с креслом.
// ---------------------------------------------------------------------------
#define CYBER_TECH_MEND_RANGE   6
#define CYBER_TECH_WALL_TIME    (60 SECONDS)   // сколько стоит лёд, выращенный на пустом месте
#define CYBER_TECH_WALL_MAX     5              // столько таких блоков на одну деку
#define CYBER_TECH_SCRUB_RANGE  10
#define CYBER_TECH_TRACE_RANGE  14
#define CYBER_TECH_TRACE_TIME   (5 MINUTES)


/// Аватар стража Сети.
/mob/observer/cyberspace/proc/warden_look()
	icon_state = "avatar_tech"

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	. = ..()
	if (.)
		warden_look()

/// Чужой раннер: не ты, не страж Сети и не уходит.
/mob/observer/cyberspace/proc/foreign_runners(range)
	. = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving || R.sysop_rights() || R.z != z || get_dist(src, R) > range)
			continue
		. += R

/mob/observer/cyberspace/proc/nearest_foreign(range)
	var/best_d = INFINITY
	for (var/mob/observer/cyberspace/R in foreign_runners(range))
		var/d = get_dist(src, R)
		if (d < best_d)
			best_d = d
			. = R

/mob/observer/cyberspace/proc/runner_tag()
	return "RUNNER-[copytext(md5("\ref[src]"), 1, 5)]"


// ---------------------------------------------------------------------------
// Скрипты
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech
	glyph = "btn_script"

/singleton/cyber_script/tech/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "[name] answers only to sysop credentials."


/singleton/cyber_script/tech/mend
	name = "MEND"
	desc = "Sysop only. On yourself it regrows shattered ICE and seals cracks within six tiles. Thrown at a tile, it grows a block of ICE there."
	heat = 12
	cooldown = 20 SECONDS
	aim = "any"
	command = "mend"
	usage = "mend"

/singleton/cyber_script/tech/mend/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T == user.loc ? null : T)

/singleton/cyber_script/tech/mend/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (. || !isturf(target))
		return
	var/singleton/cyber_web/web = user.web
	if (target.z != user.z || get_dist(user, target) > CYBER_TECH_MEND_RANGE)
		return "MEND: too far."
	if (web.ice_level(target) || web.ice_melted[target] > world.time)
		return
	if (length(user.deck.grown_ice()) >= CYBER_TECH_WALL_MAX)
		return "MEND: this deck cannot hold more ICE than that."
	if (!web.ice_fits(target))
		return "MEND: nothing can grow there."

/obj/item/organ/internal/augment/active/cyberdeck
	/// тайлы, на которых стоит лёд этой деки
	var/list/own_ice = list()

/obj/item/organ/internal/augment/active/cyberdeck/proc/grown_ice()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/turf/T in own_ice)
		if (!web.temp_ice[T])
			own_ice -= T
	return own_ice

/// Один тайл: заживить, вернуть разбитый блок или вырастить новый.
/singleton/cyber_script/tech/mend/proc/mend_tile(mob/observer/cyberspace/user, turf/T)
	var/singleton/cyber_web/web = user.web
	web.ice_damage -= T
	web.heal_scar(T)
	if (web.ice_melted[T] > world.time && web.ice_fits(T))
		web.ice_melted -= T
	else if (!web.ice_level(T) && web.raise_temp_ice(T, CYBER_TECH_WALL_TIME))
		user.deck.own_ice += T
	user.cooldowns["[type]"] = world.time + 3 SECONDS     // блок за блоком: стену ставят по кирпичу
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, CYBER_COLOR_ICE, 2, 5)
		R.ice_shards(T, 6, 14, CYBER_COLOR_ICE)
	sound_to(user, sound('sound/effects/phasein.ogg', volume = 20))
	web.redraw_runners()

/singleton/cyber_script/tech/mend/use(mob/observer/cyberspace/user, atom/target, mode)
	if (isturf(target))
		mend_tile(user, target)
		return
	var/singleton/cyber_web/web = user.web
	var/regrown = 0
	var/sealed = 0
	for (var/turf/T in range(CYBER_TECH_MEND_RANGE, get_turf(user)))
		if (web.ice_damage[T])
			web.ice_damage -= T
			sealed++
		if (web.ice_melted[T] > world.time)
			if (!web.ice_fits(T))
				continue                       // не замуровываем раннера в лёд
			web.ice_melted -= T
			if (web.ice_level(T))
				regrown++
	user.console_print("MEND: [regrown] block\s of ICE regrown, [sealed] crack\s sealed.", CYBER_COLOR_ICE)
	sound_to(user, sound('sound/effects/phasein.ogg', volume = 20))
	web.redraw_runners()


/singleton/cyber_script/tech/scrub
	name = "SCRUB"
	desc = "Sysop only. Wipes every foreign proxy and restores cracked firewalls within ten tiles."
	heat = 25
	cooldown = 40 SECONDS
	command = "scrub"
	usage = "scrub"

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_web/web = user.web
	var/proxies = 0
	for (var/datum/cyber_proxy/P in web.proxies.Copy())
		if (P.owner == user || (P.owner && P.owner.sysop_rights()))
			continue
		var/turf/PT = get_turf(P.target)
		if (!PT || PT.z != user.z || get_dist(user, PT) > CYBER_TECH_SCRUB_RANGE)
			continue
		if (P.owner)
			P.owner.console_error("SCRUB: the sysop wiped your proxy on [web.nid_of(P.target)].")
		web.remove_proxy(P)
		proxies++
	var/walls = 0
	for (var/key in web.breached.Copy())
		var/obj/O = locate(key)
		if (!O)
			web.breached -= key
			continue
		var/turf/OT = get_turf(O)
		if (OT && OT.z == user.z && get_dist(user, OT) <= CYBER_TECH_SCRUB_RANGE)
			web.breached -= key
			walls++
	user.console_print("SCRUB: [proxies] foreign prox[proxies == 1 ? "y" : "ies"] wiped, [walls] firewall\s restored.", CYBER_COLOR_LINKED)
	web.redraw_runners()


/singleton/cyber_script/tech/trace
	name = "TRACE"
	desc = "Sysop only. Locks onto the nearest foreign runner: their body shows up in NETSTAT for five minutes."
	heat = 15
	cooldown = 30 SECONDS
	command = "trace"
	usage = "trace"

/singleton/cyber_script/tech/trace/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(CYBER_TECH_TRACE_RANGE)
	if (!R)
		user.console_error("TRACE: no foreign runner within [CYBER_TECH_TRACE_RANGE] tiles.")
		return
	R.traced_until = world.time + CYBER_TECH_TRACE_TIME
	var/where = R.body ? cyber_area_name(R.body) : (R.entry_apc ? cyber_area_name(R.entry_apc) : "unknown")
	user.console_print("TRACE: [R.runner_tag()] -- body in [where], jacked in at [R.entry_apc ? cyber_area_name(R.entry_apc) : "?"].", CYBER_COLOR_PURGE)
	R.console_error("TRACE: the sysop has locked onto your link. They know where your body is.")
	sound_to(R, sound('sound/machines/warning-buzzer.ogg', volume = 25))
	cyber_log("traced a netrunner ([key_name(R)]) to [where] from a netrunner chair.", user)


#undef CYBER_TECH_MEND_RANGE
#undef CYBER_TECH_WALL_TIME
#undef CYBER_TECH_WALL_MAX
#undef CYBER_TECH_SCRUB_RANGE
#undef CYBER_TECH_TRACE_RANGE
#undef CYBER_TECH_TRACE_TIME


// ===========================================================================
// РАЗДЕЛ «spectacle»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЗРЕЛИЩА: общие эффекты крупных событий Веба (саботаж крепостей, военные базы,
// сетевые сущности). Только картинки клиента раннера, сервер ничего не тикает.
// ---------------------------------------------------------------------------

/// Крупная надпись через весь экран: рвётся помехами, держится и гаснет.
/mob/observer/cyberspace/proc/cyber_title(title, subtitle, col = "#ffffff", hold = 22)
	if (!client || web_suspended)
		return
	// тёмная полоса под текстом во всю ширину экрана
	var/obj/screen/cyber_fx/band = new
	band.screen_loc = "WEST,CENTER to EAST,CENTER+1"
	band.solid(0, 0, 0)
	band.alpha = 0
	animate(band, alpha = 150, time = 2)
	animate(time = hold)
	animate(alpha = 0, time = 5)
	cyber_screen_fx(client, band, hold + 9)
	// три слоя: два цветных "отслоения" и основной
	var/list/tint = list("#6fd0dc", "#d0358a", col)
	for (var/i = 1 to 3)
		var/obj/screen/cyber_fx/text/S = new
		S.layer += 0.1 * i
		S.screen_loc = "CENTER-7,CENTER"
		S.maptext_width = 15 * world.icon_size
		S.maptext_height = 64
		S.maptext = "<center>[cyber_mt(i == 3 ? title : cyber_glitch_text(title, 30), tint[i], 18)]<br>[i == 3 ? cyber_mt(subtitle, "#d0ccd8", 7) : ""]</center>"
		S.alpha = 0
		var/shift = (i == 1) ? -14 : ((i == 2) ? 14 : 0)
		S.pixel_x = shift
		animate(S, alpha = i == 3 ? 255 : 170, time = 1)
		animate(pixel_x = -shift, time = 2)
		animate(pixel_x = round(shift / 4), time = 2)
		if (i < 3)
			animate(alpha = 0, time = 4)
		else
			animate(time = hold - 6)
			animate(alpha = 90, time = 1)
			animate(alpha = 255, time = 1)
			animate(alpha = 0, time = 5)
		cyber_screen_fx(client, S, hold + 9)

/// Расходящееся кольцо размером size тайлов.
/mob/observer/cyberspace/proc/cyber_ring(turf/T, col, size, time_val = 10)
	if (!client || web_suspended || !T || T.z != z || get_dist(src, T) > size + max(view_hx, view_hy))
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.2)
	client.images += I
	animate(I, transform = CYBER_RING_SCALE(size), alpha = 0, time = time_val, easing = QUAD_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), time_val + 1)

/// Поток данных: частицы летят из точки к раннеру.
/mob/observer/cyberspace/proc/data_stream_fx(turf/from, col, count = 5)
	if (!client || web_suspended || !from || from.z != z)
		return
	var/dx = (x - from.x) * world.icon_size
	var/dy = (y - from.y) * world.icon_size
	for (var/i = 1 to count)
		var/image/P = image(CYBER_ICON, from, "mote")
		P.plane = CYBER_PLANE_WEB
		P.layer = CYBER_LAYER_FX
		P.color = prob(40) ? "#ffffff" : col
		P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		P.pixel_x = rand(-10, 10)
		P.pixel_y = rand(-10, 10)
		P.alpha = 0
		client.images += P
		animate(P, time = i)
		animate(alpha = 255, time = 1)
		animate(pixel_x = dx, pixel_y = dy, time = 5, easing = QUAD_EASING | EASE_IN)
		animate(alpha = 0, time = 1)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), P), i + 9)

/// Сбой в реальном мире: по устройству бежит цветной глитч и летят искры.
/obj/effect/cyber_malfunction
	name = "digital distortion"
	desc = "The air over the machine tears into coloured static."
	icon = CYBER_ICON
	icon_state = "glitch"
	anchored = TRUE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	blend_mode = BLEND_ADD

/proc/cyber_malfunction_fx(atom/target, col, spark = TRUE)
	var/turf/T = get_turf(target)
	if (!T)
		return
	var/obj/effect/cyber_malfunction/E = new (T)
	E.pixel_x = target.pixel_x
	E.pixel_y = target.pixel_y
	E.color = col
	E.alpha = 0
	animate(E, alpha = 220, time = 1)
	animate(alpha = 60, pixel_x = E.pixel_x + 3, time = 2)
	animate(alpha = 230, pixel_x = E.pixel_x - 3, time = 2)
	animate(alpha = 0, transform = matrix(1.5, 0, 0, 0, 0.3, 0), time = 6)
	QDEL_IN(E, 12)
	if (spark)
		cyber_sparks(target, 2)

/// Название отсека, где стоит объект. (get_area_name() ядра делает обратное: ищет отсек по имени.)
/proc/cyber_area_name(atom/A)
	var/area/R = get_area(A)
	return R ? "[R.name]" : "an unknown compartment"

/// "12m north" или "right here".
/proc/cyber_bearing(atom/origin, atom/goal)
	var/d = get_dist(origin, goal)
	return d ? "[d]m [dir2text(get_dir(origin, goal))]" : "right here"

/// Звук с другой скоростью. sound() в BYOND такого аргумента не знает и роняет вызвавший код: частоту ставят после.
/proc/cyber_tone(sample, volume = 100, frequency = 1)
	var/sound/S = sound(sample, volume = volume)
	S.frequency = frequency
	return S
