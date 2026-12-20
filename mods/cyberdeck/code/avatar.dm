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
	if (istype(C))
		C.cyber_step(direction)
	next_step = world.time + CYBER_MOVE_DELAY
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
	var/armed_slot = 0
	var/list/cooldowns = list()   // "слот" -> время готовности

	var/list/visible = list()     // turf -> TRUE (текущая линия зрения)
	var/list/linked = list()      // obj -> время истечения соединения (личное)
	var/list/taps = list()        // канал -> list(radio, expire)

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
	var/obj/screen/cyber_text/alert/hud_alert
	var/obj/screen/cyber_glitch/hud_glitch
	var/glitch_flash_until = 0
	var/list/hud_dust
	var/obj/screen/cyber_text/banner/hud_banner
	var/obj/screen/cyber_text/status/hud_status
	var/list/hud_slots
	var/obj/screen/cyber_button/exit/hud_exit
	var/obj/screen/cyber_button/emergency/hud_emerg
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
	expire_taps(TRUE)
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
	if (!leaving)
		jack_out(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")


/mob/observer/cyberspace/verb/web_jack_out()
	set name = "Jack Out"
	set category = "Web"
	request_exit()

/mob/observer/cyberspace/verb/web_emergency_disconnect()
	set name = "Emergency Disconnect"
	set category = "Web"
	emergency_exit()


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
	if (QDELETED(O) || O.z != z)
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
	if (world.time >= next_refresh)
		refresh_view()


/mob/observer/cyberspace/proc/bump(turf/dest)
	var/level = web.ice_level(dest)
	if (level)
		var/image/I = shown_ice[dest]
		if (I)
			var/base = I.color   // цвет уже учитывает затухание по расстоянию
			animate(I, color = "#ffffff", time = 1)
			animate(color = base, time = 5)
		if (world.time >= next_bump)
			next_bump = world.time + 15
			to_chat(src, SPAN_WARNING("[level > 1 ? "Hardened ICE" : "ICE"] blocks the way."))
	else if (world.time >= next_bump)
		next_bump = world.time + 15
		to_chat(src, SPAN_WARNING("There is only void there."))


// ---------------------------------------------------------------------------
// Вид: пустота, пыль, HUD и слои Веба
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/setup_view()
	if (!client)
		return
	set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
	see_invisible = SEE_INVISIBLE_OBSERVER
	AddRenderer(/atom/movable/renderer/cyber_void)
	AddRenderer(/atom/movable/renderer/cyber_web)

	hud_backdrop = new
	client.screen += hud_backdrop
	hud_void = new
	client.screen += hud_void
	if (CYBER_GLITCH_OVERLAY)   // глитч-рамка выключена: будет заменена новым оверлеем
		hud_glitch = new
		hud_glitch.fit(client)
		client.screen += hud_glitch
	var/list/vsz = cyber_view_size(client)
	hud_dust = list()
	for (var/i = 1 to round(14 * vsz[1] * vsz[2] / 225))   // плотность как раньше на 15x15
		var/obj/screen/cyber_dust/D = new
		D.scatter(vsz[1], vsz[2])
		hud_dust += D
		client.screen += D
	hud_banner = new
	hud_status = new
	hud_alert = new
	client.screen += hud_alert
	hud_exit = new
	hud_emerg = new
	hud_stop = new
	hud_slots = list(new /obj/screen/cyber_button/script_slot/one, new /obj/screen/cyber_button/script_slot/two, new /obj/screen/cyber_button/script_slot/three)
	client.screen += hud_banner
	client.screen += hud_status
	client.screen += hud_exit
	client.screen += hud_emerg
	for (var/obj/screen/cyber_button/B in hud_slots)
		client.screen += B

	setup_style()
	update_slot_buttons()
	refresh_view(TRUE)
	refresh_cyber_hud()
	cyber_jack_in_fx(client)
	boot_sequence()
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))
	addtimer(new Callback(src, PROC_REF(system_voice), "enter", TRUE), 4 SECONDS)
	to_chat(src,SPAN_NOTICE("<b>You dive into the Web.</b> Devices stay hidden until you PING. Install a PROXY on a console or APC, then click revealed devices in its reach to link with them. Coloured traffic lines can be tapped to listen to a department. Return to your entry point to disconnect cleanly."))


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
		client.screen -= hud_alert
		client.screen -= hud_glitch
		client.screen -= hud_banner
		client.screen -= hud_status
		client.screen -= hud_exit
		client.screen -= hud_emerg
		client.screen -= hud_stop
		for (var/obj/screen/D in hud_dust)
			client.screen -= D
		for (var/obj/screen/B in hud_slots)
			client.screen -= B
		RemoveRenderer(/atom/movable/renderer/cyber_web)
		RemoveRenderer(/atom/movable/renderer/cyber_void)
	for (var/list/store in all_stores())
		store.Cut()
	store_fx.Cut()
	node_mode.Cut()
	hover_turf = null
	QDEL_NULL(hud_backdrop)
	QDEL_NULL(hud_void)
	QDEL_NULL(hud_alert)
	QDEL_NULL(hud_glitch)
	QDEL_NULL(hud_banner)
	QDEL_NULL(hud_status)
	QDEL_NULL(hud_exit)
	QDEL_NULL(hud_emerg)
	QDEL_NULL(hud_stop)
	QDEL_NULL_LIST(hud_dust)
	QDEL_NULL_LIST(hud_slots)


/// Создать/обновить image на слое и вернуть его.
/mob/observer/cyberspace/proc/place(list/store, key, atom/at, state, layer_val, col, alpha_val = 255)
	var/image/I = store[key]
	if (!I)
		I = image(CYBER_ICON, at, state)
		I.plane = CYBER_PLANE_WEB
		I.layer = layer_val
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		store[key] = I
		client.images += I
	if (I.icon_state != state)
		I.icon_state = state
	if (I.color != col)
		I.color = col
	if (!isnull(alpha_val) && I.alpha != alpha_val)   // null: альфой управляет анимация
		I.alpha = alpha_val
	return I


/// Подпись узла (NID) вместо иконки.
/mob/observer/cyberspace/proc/place_label(key, obj/at, text, col, alpha_val)
	var/image/I = shown_labels[key]
	if (!I)
		I = image(loc = at)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_NODE
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.maptext_width = 64
		I.maptext_height = 12
		I.maptext_x = -16
		I.maptext_y = 10
		I.filters = filter(type = "outline", size = 1, color = "#000000")
		shown_labels[key] = I
		client.images += I
		// подпись "проявляется" и потом слегка парит, как голограмма
		I.alpha = 0
		animate(I, alpha = alpha_val, time = 4)
		animate(I, pixel_y = 2, time = 14, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
		animate(pixel_y = -1, time = 14, easing = SINE_EASING)
	var/txt = "<center><span style='font-family: monospace; font-size: 6px; color: [col];'>\[[text]\]</span></center>"
	if (I.maptext != txt)
		I.maptext = txt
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


/mob/observer/cyberspace/proc/refresh_view(force = FALSE)
	if (!client || leaving || web_suspended)
		return
	var/turf/T = get_turf(src)
	if (!T)
		return
	next_refresh = world.time + 2
	update_view_extent()
	visible = web.compute_visible(T, view_hx, view_hy)
	sync_tiles()
	sync_nodes()
	sync_actors(T)


/// Полуразмеры области отрисовки: весь экран клиента (19x15, 17x15, 15x15...) + запас,
/// чтобы Веб доходил до краёв экрана, а тайлы у края не появлялись/исчезали на глазах.
/mob/observer/cyberspace/proc/update_view_extent()
	var/list/vsz = cyber_view_size(client)
	view_hx = min(CYBER_DRAW_MAX, round((vsz[1] - 1) / 2) + CYBER_DRAW_MARGIN)
	view_hy = min(CYBER_DRAW_MAX, round((vsz[2] - 1) / 2) + CYBER_DRAW_MARGIN)


/// Насколько тайл близко к раннеру: CYBER_FADE_STEPS -- вплотную, 0 -- край экрана и дальше.
/// Расстояние нормируется на полуразмеры экрана, поэтому "край" -- это именно граница экрана.
/mob/observer/cyberspace/proc/closeness(turf/T)
	var/nx = (T.x - x) / max(1, view_hx - CYBER_DRAW_MARGIN + 0.5)
	var/ny = (T.y - y) / max(1, view_hy - CYBER_DRAW_MARGIN + 0.5)
	var/f = sqrt(nx * nx + ny * ny)
	return clamp(round((1 - f) * CYBER_FADE_STEPS), 0, CYBER_FADE_STEPS)


/// Вид льда на ступени близости: list(цвет, альфа). Ближе -- плотнее, ярче и непрозрачнее;
/// у края экрана лёд тусклый (цвет уходит к фону) и почти прозрачный.
/mob/observer/cyberspace/proc/ice_look(hard, level)
	var/key = "ice[hard]-[level]"
	var/list/look = fade_cache[key]
	if (!look)
		var/t = level / CYBER_FADE_STEPS
		var/base = hard ? CYBER_COLOR_ICE_HARD : CYBER_COLOR_ICE
		var/near_alpha = hard ? 255 : CYBER_ICE_ALPHA_NEAR
		look = list(
			BlendRGB(CYBER_COLOR_FAR, base, 0.3 + 0.7 * t),
			round(CYBER_ICE_ALPHA_FAR + (near_alpha - CYBER_ICE_ALPHA_FAR) * (t ** 1.4)))
		fade_cache[key] = look
	return look


/mob/observer/cyberspace/proc/floor_alpha(level)
	return round(CYBER_FLOOR_ALPHA_FAR + (CYBER_FLOOR_ALPHA_NEAR - CYBER_FLOOR_ALPHA_FAR) * level / CYBER_FADE_STEPS)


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
		if (length(purge_list))
			for (var/datum/cyber_purge/P as anything in purge_list)
				if (P.turfs[T])
					keep_purge[T] = TRUE
					show_purge_tile(T)
					break
		var/ice = web.ice_level(T)
		if (ice)
			keep_ice[T] = TRUE
			var/list/look = ice_look(ice > 1, level)
			place(shown_ice, T, T, (ice > 1) ? "ice_hard" : "ice", CYBER_LAYER_ICE, look[1], look[2])
			continue
		if (!web.can_enter(T))
			continue
		keep_floor[T] = TRUE
		// отсек под прокси APC подсвечивается
		place(shown_floor, T, T, ((T.x + T.y) % 5) ? "floor" : "floor_alt", CYBER_LAYER_FLOOR, proxied[T.loc] ? CYBER_COLOR_PROXY : CYBER_COLOR_FLOOR, floor_alpha(level))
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
	for (var/datum/cyber_proxy/P in web.proxies)
		if (!QDELETED(P.target))
			cands[P.target] = TRUE
	for (var/obj/O in cands)
		if (QDELETED(O) || !isturf(O.loc) || O.z != z || get_dist(src, O) > CYBER_NODE_VIEW)
			continue
		var/singleton/cyber_node/N = web.node_for(O)
		if (!N)
			continue
		var/is_linked = (linked[O] > world.time)
		var/is_proxy = web.proxy_on(O) ? TRUE : FALSE
		var/shown_until = web.reveal_end(O)
		if (!is_linked && !is_proxy && !shown_until)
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
		var/text = N.label(O)
		// Раскрытый только пингом узел: иконка -- лишь под курсором. В остальное время
		// у узла с NID видна подпись, у узла без NID -- маленькая мигающая метка.
		// Соединённые узлы и хосты прокси показываются как раньше.
		var/ping_only = !is_linked && !is_proxy
		if (ping_only && hover_turf == O.loc)
			keep_icon[O] = TRUE
			set_node_mode(place(shown_nodes, O, O, N.status_state(O), CYBER_LAYER_NODE, col, a), O, "glyph", a)
		else if (text)
			keep_label[O] = TRUE
			place_label(O, O, text, col, a)
		else if (ping_only)
			keep_icon[O] = TRUE
			set_node_mode(place(shown_nodes, O, O, N.status_state(O), CYBER_LAYER_NODE, col, null), O, "blink", a)
		else
			keep_icon[O] = TRUE
			set_node_mode(place(shown_nodes, O, O, N.status_state(O), CYBER_LAYER_NODE, col, a), O, "glyph", a)
	prune(shown_nodes, keep_icon)
	prune(shown_labels, keep_label)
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
		animate(I, pixel_y = 3, time = 12, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
		animate(pixel_y = 0, time = 12, easing = SINE_EASING)


/// Курсор переехал на другой тайл: перерисовать узлы (иконка видна только под курсором).
/mob/observer/cyberspace/proc/cyber_hover(atom/A)
	var/turf/T = istype(A) ? get_turf(A) : null
	if (T == hover_turf)
		return
	hover_turf = T
	if (client && !leaving && !web_suspended)
		sync_nodes()
		hover_blip(T)


// Наведение курсора: клиент уже ловит MouseEntered для click handler'ов, дописываем раннера.
/client/MouseEntered(object, location, control, params)
	..()
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.cyber_hover(object)


/// Точка входа, зоны прокси, люди с аугментами и другие раннеры.
/mob/observer/cyberspace/proc/sync_actors(turf/T0)
	var/list/keep = list()
	if (entry_turf)
		keep["entry"] = TRUE
		place(shown_actors, "entry", entry_turf, "entry", CYBER_LAYER_PAD, CYBER_COLOR_ENTRY, 255)
	// радиус прокси консоли (у APC подсвечен весь отсек -- см. sync_tiles)
	for (var/datum/cyber_proxy/P in web.proxies)
		if (P.area || QDELETED(P.target) || P.target.z != z || get_dist(src, P.target) > CYBER_VIEW_RANGE + CYBER_PROXY_RADIUS)
			continue
		keep[P] = TRUE
		var/image/RI = place(shown_actors, P, get_turf(P.target), "ping", CYBER_LAYER_FX, CYBER_COLOR_PROXY, 110)
		var/sz = CYBER_PROXY_RADIUS * 2 + 1
		RI.transform = matrix(sz, 0, 0, 0, sz, 0)
	for (var/mob/living/carbon/human/H in range(max(view_hx, view_hy), T0))
		if (H == body || !isturf(H.loc) || !visible[H.loc] || !cyber_is_augmented(H))
			continue
		keep[H] = TRUE
		place(shown_actors, H, H, "node_aug", CYBER_LAYER_ACTOR, CYBER_COLOR_AUGMENTED, 235)
	// другие раннеры видны друг другу
	for (var/mob/observer/cyberspace/O in web.runners)
		if (O == src || QDELETED(O) || !isturf(O.loc) || O.z != z || get_dist(src, O) > max(view_hx, view_hy) || !visible[O.loc])
			continue
		keep[O] = TRUE
		place(shown_actors, O, O, "avatar", CYBER_LAYER_AVATAR, "#ffffff", 210)
	prune(shown_actors, keep)


// ---------------------------------------------------------------------------
// HUD
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/hud_press(action, slot)
	if (leaving)
		return
	switch (action)
		if ("script")
			use_slot(slot)
		if ("exit")
			request_exit()
		if ("emergency")
			emergency_exit()
		if ("stop")
			stop_device_session()


/// Яркость глитч-рамки растёт с нагревом деки: перегретая дека "сыплется" сильнее.
/mob/observer/cyberspace/proc/glitch_alpha()
	var/ratio = (deck && deck.max_heat) ? clamp(deck.heat / deck.max_heat, 0, 1) : 0
	return 150 + round(105 * ratio)


/mob/observer/cyberspace/proc/cyber_sparks_hud_flash()
	if (hud_void)
		animate(hud_void, color = "#40ffff", time = 1)
		animate(color = "#ffffff", time = 5)
	if (hud_glitch)
		glitch_flash_until = world.time + 10
		animate(hud_glitch, alpha = 255, time = 1)
		animate(alpha = glitch_alpha(), time = 8)


/proc/cyber_bar(value, max_value, length_chars = 10)
	var/filled = max_value ? clamp(round(value / max_value * length_chars), 0, length_chars) : 0
	var/out = ""
	for (var/i = 1 to length_chars)
		out += (i <= filled) ? "|" : "."
	return out


/proc/cyber_clock(ticks)
	var/secs = max(0, round(ticks / 10))
	return "[round(secs / 60)]:[(secs % 60) < 10 ? "0" : ""][secs % 60]"


/mob/observer/cyberspace/proc/slot_ready_at(slot)
	return cooldowns["[slot]"] || 0


/// Кнопки скриптов: иконка (глиф скрипта) выставляется при создании HUD и на каждом обновлении.
/mob/observer/cyberspace/proc/update_slot_buttons()
	if (!deck || !hud_slots)
		return
	for (var/i = 1 to CYBER_SCRIPT_SLOTS)
		var/obj/screen/cyber_button/B = hud_slots[i]
		var/singleton/cyber_script/S = deck.scripts[i]
		var/ready = slot_ready_at(i)
		if (!S)
			B.set_look("btn_empty", CYBER_COLOR_DEAD, "EMPTY")
		else if (armed_slot == i)
			B.set_look(S.glyph, "#ffffff", "ARMED")
		else if (ready > world.time)
			B.set_look(S.glyph, CYBER_COLOR_DEAD, "[round((ready - world.time) / 10)]s")
		else
			B.set_look(S.glyph, CYBER_COLOR_NODE, S.name)


/mob/observer/cyberspace/proc/refresh_cyber_hud()
	if (!client || !deck || !hud_status)
		return
	update_slot_buttons()
	if (hud_glitch)
		hud_glitch.fit(client)
		if (world.time > glitch_flash_until)
			hud_glitch.alpha = glitch_alpha()
	var/list/lines = list()
	lines += "LINK  [cyber_clock(session_end - world.time)]"
	lines += "HEAT  [cyber_bar(deck.heat, deck.max_heat)]"
	lines += "DECK  [deck.integrity_percent()]%"
	if (entry_turf)
		lines += "ENTRY [(z == entry_turf.z) ? "[get_dist(src, entry_turf)] tiles [dir2text(get_dir(src, entry_turf))]" : "other deck"]"
	for (var/datum/cyber_proxy/P in web.proxies)
		if (P.owner == src)
			lines += "PROXY [P.area ? "APC" : "TERM"] [cyber_clock(P.expire - world.time)]"
	if (job_target)
		lines += "INJECT [cyber_bar(job_steps, CYBER_PROXY_STEPS)]"
	if (next_connect > world.time)
		lines += "SYNC  [round((next_connect - world.time) / 10, 0.1)]s"
	for (var/singleton/cyber_channel/C in taps)
		var/list/entry = taps[C]
		lines += "TAP   [C.name] [cyber_clock(entry["expire"] - world.time)]"
	if (device_kind)
		lines += "[uppertext(device_kind)] SESSION"
	hud_status.maptext = "<span style='font-family: monospace; font-size: 6px; color: #7fe9ff;'>[jointext(lines, "<br>")]</span>"
	if (hud_alert)
		var/datum/cyber_purge/P = web.purge_threat(src)
		hud_alert.set_alert(P ? "!! ANTIVIRUS PURGE IN [max(0, round((P.fire_at - world.time) / 10))]s - LEAVE THE RED ZONE !!" : null)


// ---------------------------------------------------------------------------
// Скрипты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/use_slot(slot)
	if (web_suspended)
		to_chat(src, SPAN_WARNING("Stop the device session first."))
		return
	var/singleton/cyber_script/S = deck ? deck.scripts[slot] : null
	if (!S)
		to_chat(src, SPAN_WARNING("Bay [slot] is empty."))
		return
	if (slot_ready_at(slot) > world.time)
		to_chat(src, SPAN_WARNING("[S.name] is still recompiling."))
		return
	if (S.targeted)
		if (armed_slot == slot)
			armed_slot = 0
			to_chat(src, SPAN_NOTICE("[S.name] disarmed."))
		else
			armed_slot = slot
			to_chat(src, SPAN_NOTICE("[S.name] armed. Click a target."))
		refresh_cyber_hud()
		return
	use_script(slot, S, null)


/mob/observer/cyberspace/proc/use_script(slot, singleton/cyber_script/S, atom/target)
	var/denial = S.can_use(src, target)
	if (denial)
		to_chat(src, SPAN_WARNING(denial))
		return
	if (deck.heat + S.heat > deck.max_heat)
		to_chat(src, SPAN_WARNING("The deck is overheating. Wait for it to cool."))
		return
	deck.heat += S.heat
	cooldowns["[slot]"] = world.time + S.cooldown
	S.use(src, target)
	refresh_cyber_hud()


// ---------------------------------------------------------------------------
// Клики. Раннер кликает по тайлу: реальный объект под курсором может быть стеной
// или мебелью, поэтому цель выбирается среди того, что показано в Вебе.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/node_at(turf/T)
	for (var/obj/O in T)
		if (shown_nodes[O] || shown_labels[O])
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

	if (armed_slot)
		var/slot = armed_slot
		armed_slot = 0
		var/singleton/cyber_script/S = deck ? deck.scripts[slot] : null
		if (S)
			use_script(slot, S, O ? O : (H ? H : T))
		refresh_cyber_hud()
		return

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
	if (T == entry_turf)
		to_chat(src, SPAN_NOTICE("ENTRY POINT. Stand here and press JACK OUT to disconnect cleanly."))


/// Можно ли сейчас работать с узлом (без вывода причин, если quiet).
/mob/observer/cyberspace/proc/node_permitted(obj/O, quiet = FALSE)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return FALSE
	if (!can_reach(O))
		if (!quiet)
			to_chat(src, SPAN_WARNING("No live link to the [N.name]."))
		return FALSE
	if (N.is_dead(O))
		if (!quiet)
			to_chat(src, SPAN_WARNING("The [N.name] is dark: no signal."))
		return FALSE
	var/denial = N.denial(src, O)
	if (denial)
		if (!quiet)
			to_chat(src, SPAN_WARNING(denial))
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
		tap_channel(best.channel)
	return TRUE


/mob/observer/cyberspace/proc/click_pad(turf/T)
	var/list/links = web.elevator_links(T)
	if (!links)
		return FALSE
	if (get_dist(src, T) > 1)
		to_chat(src, SPAN_WARNING("Move onto the lift to use it."))
		return TRUE
	var/choice
	if (links["up"] && links["down"])
		var/picked = input(src, "Which way?", "Lift") as null | anything in list("Up", "Down")
		if (!picked)
			return TRUE
		choice = (picked == "Up") ? "up" : "down"
	else
		choice = links["up"] ? "up" : "down"
	// пока висело окно выбора, лифт мог переехать (раз в минуту) или сессия оборваться
	if (leaving || !client)
		return TRUE
	if (!web.is_lift(T) || get_dist(src, T) > 1)
		to_chat(src, SPAN_WARNING("The lift has drifted away."))
		return TRUE
	var/turf/landing = web.lift_landing(T, links[choice])
	if (!landing || !(landing.z in allowed_z))
		to_chat(src, SPAN_WARNING("The lift is offline."))
		return TRUE
	forceMove(landing)
	lift_fx(choice == "up")
	if (prob(30))
		system_voice("lift")
	to_chat(src, SPAN_NOTICE("You ride the lift [choice]."))
	refresh_view(TRUE)
	return TRUE


/mob/observer/cyberspace/proc/web_examine(turf/T, obj/O, mob/living/carbon/human/H)
	var/text
	var/ice = web.ice_level(T)
	if (O)
		var/singleton/cyber_node/N = web.node_for(O)
		text = N ? N.describe(O) : "Unknown node."
		if (linked[O] > world.time)
			text += " <b>LINKED</b>."
		else if (web.proxy_covering(O))
			text += " In proxy reach: click to link."
		else
			text += " Out of proxy reach."
	else if (H)
		text = "A person carrying hardware. Click to attack their implants."
	else if (ice)
		text = (ice > 1) ? "Hardened ICE: a dense barrier. Nothing passes and nothing is visible beyond it." : "ICE: a frozen barrier of defensive code. Nothing passes and nothing is visible beyond it."
	else if (T == entry_turf)
		text = "ENTRY POINT: the only way back into your body."
	else if (web.elevator_links(T))
		text = "Lift: the only way between decks. Lifts drift to new spots every minute."
	else if (web.stream_index[T])
		text = "A traffic line. Click it to tap the department channel."
	else
		text = "Web floor."
	to_chat(src, SPAN_NOTICE(text))


// ---------------------------------------------------------------------------
// Сессия и выходы
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/tick()
	if (leaving || QDELETED(src))
		return
	if (!body || QDELETED(body) || body.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "Your body has flatlined.")
		return
	deck = body.get_cyberdeck()
	var/damage = body.getBruteLoss() + body.getFireLoss()
	if (!deck)
		jack_out(CYBER_EXIT_FORCED, "Your cyberdeck is gone.")
		return
	if (QDELETED(jack) || jack.loc != body || !entry_apc || QDELETED(entry_apc) || !body.Adjacent(entry_apc))
		jack_out(CYBER_EXIT_FORCED, "The datajack link was severed!")
		return
	if (damage > last_damage + 0.5)
		jack_out(CYBER_EXIT_FORCED, "Your body is under attack - the link tears loose!")
		return
	last_damage = damage
	var/left = session_end - world.time
	if (left <= 0)
		jack_out(CYBER_EXIT_FORCED, "The session timed out and the link collapses.")
		return
	if (!session_warned && left < 600)
		session_warned = TRUE
		to_chat(src, SPAN_DANGER("Link time is nearly spent. Return to your entry point."))
		system_voice("time", TRUE)
	deck.heat = max(0, deck.heat - 1)
	if (deck.heat > deck.max_heat * 0.85 && prob(10))
		deck.take_internal_damage(1)
	expire_taps()
	expire_links()
	process_job()
	check_device_session()
	if (!web_suspended)
		set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
		refresh_view()
		if (world.time >= next_pulse)
			next_pulse = world.time + CYBER_PULSE_PERIOD
			grid_pulse()
		if (prob(45))
			ice_glint()
	refresh_cyber_hud()
	refresh_style()
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)


/// Чистый выход: только через точку входа.
/mob/observer/cyberspace/proc/request_exit()
	if (leaving)
		return
	if (!entry_turf || z != entry_turf.z || get_dist(src, entry_turf) > 1)
		to_chat(src, SPAN_WARNING("You can only disconnect cleanly at your entry point ([entry_turf && z == entry_turf.z ? "[get_dist(src, entry_turf)] tiles [dir2text(get_dir(src, entry_turf))]" : "on another deck"]). The emergency disconnect works anywhere, at a price."))
		return
	jack_out(CYBER_EXIT_NORMAL)


/// Аварийный выход откуда угодно: ломает деку и может задеть мозг.
/mob/observer/cyberspace/proc/emergency_exit()
	if (leaving)
		return
	var/answer = alert(src, "An emergency disconnect damages your cyberdeck and may damage your brain. Continue?", "Emergency disconnect", "Disconnect", "Stay")
	if (answer != "Disconnect" || leaving)
		return
	jack_out(CYBER_EXIT_EMERGENCY, "You rip yourself out of the Web!")


/mob/observer/cyberspace/proc/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (leaving)
		return
	leaving = TRUE
	abort_job()
	stop_device_session(TRUE)
	expire_taps(TRUE)
	web.unregister_runner(src)       // снимает и его прокси (APC снова выглядит целым)
	teardown_view()
	var/mob/living/carbon/human/H = body
	if (H && !QDELETED(H))
		H.resting = was_resting
		if (ckey)
			H.ckey = ckey            // клиент возвращается в тело
		if (H.client)
			cyber_jack_out_fx(H.client, mode != CYBER_EXIT_NORMAL)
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
	if (jack)
		jack.session = null
		jack = null
	qdel(src)
