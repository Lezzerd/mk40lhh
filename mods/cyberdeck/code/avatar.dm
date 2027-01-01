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

	/// ходит ли между палубами без лифта (наблюдатель из admin_panel.dm)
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
	var/obj/screen/cyber_glitch/hud_glitch
	var/glitch_flash_until = 0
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
	set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
	see_invisible = SEE_INVISIBLE_OBSERVER
	add_web_renderers()

	hud_backdrop = new
	client.screen += hud_backdrop
	hud_void = new
	client.screen += hud_void
#if CYBER_GLITCH_OVERLAY   // глитч-рамка выключена: будет заменена новым оверлеем
	hud_glitch = new
	hud_glitch.fit(client)
	client.screen += hud_glitch
#endif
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
	loading_screen()           // loading.dm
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
		client.screen -= hud_glitch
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
	QDEL_NULL(hud_glitch)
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
		store[key] = I
		client.images += I
	else if (I.loc != at)
		I.loc = at                     // носитель сменился (КПК переложили)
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
		client.images += I
		// подпись "проявляется" и потом слегка парит, как голограмма
		I.alpha = 0
		animate(I, alpha = alpha_val, time = 4)
		animate(I, pixel_y = 2, time = 14, loop = -1, easing = SINE_EASING, flags = ANIMATION_PARALLEL)
		animate(pixel_y = -1, time = 14, easing = SINE_EASING)
	else if (I.loc != at)
		I.loc = at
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
		var/base = (ice > 3) ? CYBER_COLOR_MIL : (ice > 2) ? CYBER_COLOR_ICE_BLACK : (hard ? CYBER_COLOR_ICE_HARD : CYBER_COLOR_ICE)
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
		if (!web.can_enter(T))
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


/// Яркость глитч-рамки растёт с нагревом деки: перегретая дека "сыплется" сильнее.
/mob/observer/cyberspace/proc/glitch_alpha()
	var/ratio = (deck && deck.max_heat) ? clamp(deck.heat / deck.max_heat, 0, 1) : 0
	return 150 + round(105 * ratio)


/mob/observer/cyberspace/proc/cyber_sparks_hud_flash()
	if (hud_void)
		animate(hud_void, color = "#88e4e8", time = 1)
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
			lines += "[S.name][S.stock_max && !deck.endless ? " x[deck.code[S]]" : ""] [ready > world.time ? "[round((ready - world.time) / 10)]s" : "READY"]"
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
	if (hud_glitch)
		hud_glitch.fit(client)
		if (world.time > glitch_flash_until)
			hud_glitch.alpha = glitch_alpha()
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
		if (links["up"] && links["down"])   // оба пути: выбор лепестками (petals.dm)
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
		text = "ENTRY POINT: the only way back into your body."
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
	expire_links()
	process_job()
	check_device_session()
	if (!web_suspended)
		set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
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
	jack_out(CYBER_EXIT_EMERGENCY, "You rip yourself out of the Web!")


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
