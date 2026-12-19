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
	var/list/cooldowns = list()   // слот -> время готовности

	var/list/visible = list()     // turf -> TRUE (текущая линия зрения)
	var/list/detected = list()    // machinery -> время истечения пинга
	var/list/breached = list()    // machinery -> время истечения взлома
	var/list/beacons = list()     // machinery -> маячок в реальном мире
	var/list/taps = list()        // канал -> list(radio, expire)
	var/obj/machinery/breach_target
	var/breach_steps = 0

	// Клиентские слои (ключ -> image)
	var/list/shown_floor = list()
	var/list/shown_ice = list()
	var/list/shown_lines = list()
	var/list/shown_pads = list()
	var/list/shown_decor = list()
	var/list/shown_nodes = list()
	var/list/shown_actors = list()
	var/list/store_fx = list()
	/// turf -> /singleton/cyber_decor или FALSE: бросок кубика на тайл делается один раз
	var/list/decor_roll = list()

	// HUD
	var/obj/screen/cyber_void/hud_void
	var/list/hud_dust
	var/obj/screen/cyber_text/banner/hud_banner
	var/obj/screen/cyber_text/status/hud_status
	var/list/hud_slots
	var/obj/screen/cyber_button/exit/hud_exit
	var/obj/screen/cyber_button/emergency/hud_emerg


/mob/observer/cyberspace/Initialize()
	. = ..()
	plane = CYBER_PLANE_WEB
	layer = CYBER_LAYER_AVATAR
	web = GET_SINGLETON(/singleton/cyber_web)


/mob/observer/cyberspace/Destroy()
	if (!leaving && body)
		jack_out(CYBER_EXIT_FORCED)
	expire_taps(TRUE)
	teardown_view()
	QDEL_NULL(idcard)
	body = null
	entry_apc = null
	jack = null
	deck = null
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
	ckey = H.ckey              // клиент переходит в аватар
	if (!client)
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


/mob/observer/cyberspace/say(message)
	to_chat(src, SPAN_WARNING("The Web is silent. Tap a department channel to listen instead."))


/mob/observer/cyberspace/verb/web_jack_out()
	set name = "Jack Out"
	set category = "Web"
	request_exit()

/mob/observer/cyberspace/verb/web_emergency_disconnect()
	set name = "Emergency Disconnect"
	set category = "Web"
	emergency_exit()


// ---------------------------------------------------------------------------
// Права и интерфейсы. Раннер -- не силикон: ограничения AI-control для него сам
// мод проверяет в /singleton/cyber_node/denial(). Здесь -- только "достаёт ли связь".
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/incapacitated(incapacitation_flags = INCAPACITATION_DEFAULT)
	return 0

/mob/observer/cyberspace/direct_machine_interface(obj/machinery/machine)
	return TRUE

/mob/observer/cyberspace/proc/cyber_topic_status(src_object)
	if (!client || leaving)
		return STATUS_CLOSE
	var/obj/machinery/M = src_object
	if (!istype(M))
		return STATUS_CLOSE
	return can_reach(M) ? STATUS_INTERACTIVE : STATUS_CLOSE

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


/// Есть ли связь с машиной: она в линии зрения (в пределах дальности) или взломана.
/mob/observer/cyberspace/proc/can_reach(obj/machinery/M)
	if (!isturf(M.loc) || M.z != z)
		return FALSE
	if (breached[M] > world.time)
		return TRUE
	return visible[M.loc] && get_dist(src, M) <= CYBER_INTERACT_RANGE


// ---------------------------------------------------------------------------
// Шаг
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/cyber_step(direction)
	if (leaving || !client)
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
	forceMove(dest)
	if (world.time >= next_refresh)
		refresh_view()


/mob/observer/cyberspace/proc/bump(turf/dest)
	var/level = web.ice_level(dest)
	if (level)
		var/image/I = shown_ice[dest]
		if (I)
			var/base = (level > 1) ? CYBER_COLOR_ICE_HARD : CYBER_COLOR_ICE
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

	hud_void = new
	client.screen += hud_void
	hud_dust = list()
	for (var/i = 1 to 14)
		var/obj/screen/cyber_dust/D = new
		hud_dust += D
		client.screen += D
	hud_banner = new
	hud_status = new
	hud_exit = new
	hud_emerg = new
	hud_slots = list(new /obj/screen/cyber_button/script_slot/one, new /obj/screen/cyber_button/script_slot/two, new /obj/screen/cyber_button/script_slot/three)
	client.screen += hud_banner
	client.screen += hud_status
	client.screen += hud_exit
	client.screen += hud_emerg
	for (var/obj/screen/cyber_button/B in hud_slots)
		client.screen += B

	refresh_view(TRUE)
	update_hud()
	to_chat(src, SPAN_NOTICE("<b>You dive into the Web.</b> Machinery answers like it does for an AI; ICE bars the walls; coloured traffic lines can be tapped to listen to a department. Return to your entry point to disconnect cleanly."))


/mob/observer/cyberspace/proc/teardown_view()
	if (client)
		for (var/list/store in list(shown_floor, shown_ice, shown_lines, shown_pads, shown_decor, shown_nodes, shown_actors))
			for (var/key in store)
				client.images -= store[key]
		for (var/image/I in store_fx)
			client.images -= I
		client.screen -= hud_void
		client.screen -= hud_banner
		client.screen -= hud_status
		client.screen -= hud_exit
		client.screen -= hud_emerg
		for (var/obj/screen/D in hud_dust)
			client.screen -= D
		for (var/obj/screen/B in hud_slots)
			client.screen -= B
		RemoveRenderer(/atom/movable/renderer/cyber_web)
		RemoveRenderer(/atom/movable/renderer/cyber_void)
	for (var/list/store in list(shown_floor, shown_ice, shown_lines, shown_pads, shown_decor, shown_nodes, shown_actors))
		store.Cut()
	store_fx.Cut()
	QDEL_NULL(hud_void)
	QDEL_NULL(hud_banner)
	QDEL_NULL(hud_status)
	QDEL_NULL(hud_exit)
	QDEL_NULL(hud_emerg)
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
	if (!client || leaving)
		return
	var/turf/T = get_turf(src)
	if (!T)
		return
	next_refresh = world.time + 2
	visible = web.compute_visible(T, CYBER_VIEW_RANGE)
	sync_tiles()
	sync_nodes(T)
	sync_actors(T)


/// Пол, лёд, линии трафика, лифты и декор на видимых тайлах.
/mob/observer/cyberspace/proc/sync_tiles()
	var/list/keep_floor = list()
	var/list/keep_ice = list()
	var/list/keep_line = list()
	var/list/keep_pad = list()
	var/list/keep_decor = list()
	var/list/line_data = web.lines_for(z)
	var/list/masks = line_data ? line_data["masks"] : null
	var/list/channels = GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel)
	var/total = length(channels)
	for (var/turf/T in visible)
		var/ice = web.ice_level(T)
		if (ice)
			keep_ice[T] = TRUE
			place(shown_ice, T, T, (ice > 1) ? "ice_hard" : "ice", CYBER_LAYER_ICE, (ice > 1) ? CYBER_COLOR_ICE_HARD : CYBER_COLOR_ICE, (ice > 1) ? 235 : 215)
			continue
		if (!web.can_enter(T))
			continue
		keep_floor[T] = TRUE
		place(shown_floor, T, T, ((T.x + T.y) % 5) ? "floor" : "floor_alt", CYBER_LAYER_FLOOR, CYBER_COLOR_FLOOR, 150)
		var/occupied = (T == entry_turf)
		if (masks)
			var/list/m = masks[T]
			if (m)
				occupied = TRUE
				for (var/idx in m)
					var/singleton/cyber_channel/C = channels[idx]
					var/key = "\ref[T]-[idx]"
					keep_line[key] = TRUE
					var/image/LI = place(shown_lines, key, T, "line_[m[idx]]", CYBER_LAYER_LINE, C.color, 235)
					var/off = C.lane_offset(idx, total)
					LI.pixel_x = off
					LI.pixel_y = off
		var/list/links = web.elevator_links(T)
		if (links)
			occupied = TRUE
			keep_pad[T] = TRUE
			var/st = (links[UP] && links[DOWN]) ? "elevator_ud" : (links[UP] ? "elevator_u" : "elevator_d")
			place(shown_pads, T, T, st, CYBER_LAYER_PAD, CYBER_COLOR_PAD, 255)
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


/// Узлы: видимые в линии зрения и обнаруженные пингом (сквозь лёд).
/mob/observer/cyberspace/proc/sync_nodes(turf/T0)
	var/list/keep = list()
	for (var/obj/machinery/M in range(CYBER_VIEW_RANGE, T0))
		if (!isturf(M.loc) || M.invisibility > see_invisible)
			continue
		var/singleton/cyber_node/N = web.node_for(M)
		if (!N)
			continue
		if (visible[M.loc])
			keep[M] = TRUE
			show_node(M, N, FALSE)
		else if (detected[M] > world.time)
			keep[M] = TRUE
			show_node(M, N, TRUE)
	for (var/obj/machinery/M in detected.Copy())
		if (QDELETED(M) || detected[M] < world.time)
			detected -= M
			continue
		if (keep[M] || !isturf(M.loc) || M.z != z || get_dist(src, M) > CYBER_PING_RANGE + 1)
			continue
		var/singleton/cyber_node/N = web.node_for(M)
		if (N)
			keep[M] = TRUE
			show_node(M, N, TRUE)
	prune(shown_nodes, keep)


/mob/observer/cyberspace/proc/show_node(obj/machinery/M, singleton/cyber_node/N, ghost)
	var/col = ghost ? CYBER_COLOR_DETECTED : N.color
	var/a = ghost ? 150 : 255
	if (N.is_dead(M))
		col = CYBER_COLOR_DEAD
		a = min(a, 120)
	if (breached[M] > world.time)
		col = CYBER_COLOR_BREACHED
	place(shown_nodes, M, M, N.status_state(M), CYBER_LAYER_NODE, col, a)


/// Точка входа, люди с аугментами и другие раннеры.
/mob/observer/cyberspace/proc/sync_actors(turf/T0)
	var/list/keep = list()
	if (entry_turf)
		keep["entry"] = TRUE
		place(shown_actors, "entry", entry_turf, "entry", CYBER_LAYER_PAD, CYBER_COLOR_ENTRY, 255)
	for (var/mob/living/carbon/human/H in range(CYBER_VIEW_RANGE, T0))
		if (H == body || !isturf(H.loc) || !visible[H.loc] || !cyber_is_augmented(H))
			continue
		keep[H] = TRUE
		place(shown_actors, H, H, "node_aug", CYBER_LAYER_ACTOR, CYBER_COLOR_AUGMENTED, 235)
	for (var/mob/observer/cyberspace/O in range(CYBER_VIEW_RANGE, T0))
		if (O == src || !isturf(O.loc) || !visible[O.loc])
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


/mob/observer/cyberspace/proc/cyber_sparks_hud_flash()
	if (hud_void)
		animate(hud_void, color = "#40ffff", time = 1)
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


// ---------------------------------------------------------------------------
// Скрипты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/use_slot(slot)
	var/singleton/cyber_script/S = deck ? deck.scripts[slot] : null
	if (!S)
		to_chat(src, SPAN_WARNING("Bay [slot] is empty."))
		return
	if (cooldowns[slot] > world.time)
		to_chat(src, SPAN_WARNING("[S.name] is still recompiling."))
		return
	if (S.targeted)
		if (armed_slot == slot)
			armed_slot = 0
			to_chat(src, SPAN_NOTICE("[S.name] disarmed."))
		else
			armed_slot = slot
			to_chat(src, SPAN_NOTICE("[S.name] armed. Click a target."))
		update_hud()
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
	cooldowns[slot] = world.time + S.cooldown
	S.use(src, target)
	update_hud()


// ---------------------------------------------------------------------------
// Клики. Раннер кликает по тайлу: реальный объект под курсором может быть стеной
// или мебелью, поэтому цель выбирается среди того, что показано в Вебе.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/node_at(turf/T)
	for (var/obj/machinery/M in T)
		if (shown_nodes[M])
			return M

/mob/observer/cyberspace/proc/aug_at(turf/T)
	for (var/mob/living/carbon/human/H in T)
		if (shown_actors[H])
			return H


/mob/observer/cyberspace/proc/cyber_call(atom/target, proc_name)
	if (hascall(target, proc_name))
		return call(target, proc_name)(src)
	return FALSE


/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (!client || leaving || !A)
		return
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z)
		return
	var/obj/machinery/M = node_at(T)
	var/mob/living/carbon/human/H = M ? null : aug_at(T)

	if (armed_slot)
		var/slot = armed_slot
		armed_slot = 0
		var/singleton/cyber_script/S = deck ? deck.scripts[slot] : null
		if (S)
			use_script(slot, S, M ? M : (H ? H : T))
		update_hud()
		return

	if (mods["shift"])
		if (M && node_permitted(M, TRUE) && cyber_call(M, "AIShiftClick"))
			return
		web_examine(T, M, H)
		return

	if (M)
		click_node(M, mods)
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
/mob/observer/cyberspace/proc/node_permitted(obj/machinery/M, quiet = FALSE)
	var/singleton/cyber_node/N = web.node_for(M)
	if (!N)
		return FALSE
	if (!can_reach(M))
		if (!quiet)
			to_chat(src, SPAN_WARNING("No stable link to the [N.name]. A BREACH on a detected device can force one."))
		return FALSE
	if (N.is_dead(M))
		if (!quiet)
			to_chat(src, SPAN_WARNING("The [N.name] is dark: no signal."))
		return FALSE
	var/denial = N.denial(src, M, breached[M] > world.time)
	if (denial)
		if (!quiet)
			to_chat(src, SPAN_WARNING(denial))
		return FALSE
	return TRUE


/mob/observer/cyberspace/proc/click_node(obj/machinery/M, list/mods)
	if (!node_permitted(M))
		return
	var/singleton/cyber_node/N = web.node_for(M)
	if (mods["ctrl"])
		cyber_call(M, "AICtrlClick")
		return
	if (mods["alt"])
		cyber_call(M, "AIAltClick")
		return
	N.interact(src, M)


/mob/observer/cyberspace/proc/click_line(turf/T, list/mods)
	var/list/data = web.lines_for(z)
	if (!data)
		return FALSE
	var/list/masks = data["masks"]
	var/list/m = masks[T]
	if (!m)
		return FALSE
	if (get_dist(src, T) > CYBER_INTERACT_RANGE)
		to_chat(src, SPAN_WARNING("That traffic line is too far away."))
		return TRUE
	var/list/channels = GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_channel)
	var/total = length(channels)
	var/ix = text2num(mods["icon-x"])
	var/iy = text2num(mods["icon-y"])
	var/best_idx
	var/best_d = 1e9
	for (var/idx in m)
		var/singleton/cyber_channel/C = channels[idx]
		var/off = C.lane_offset(idx, total)
		var/d = (isnull(ix) || isnull(iy)) ? 0 : min(abs(ix - (16 + off)), abs(iy - (16 + off)))
		if (d < best_d)
			best_d = d
			best_idx = idx
	tap_channel(channels[best_idx])
	return TRUE


/mob/observer/cyberspace/proc/click_pad(turf/T)
	var/list/links = web.elevator_links(T)
	if (!links)
		return FALSE
	if (get_dist(src, T) > 1)
		to_chat(src, SPAN_WARNING("Move onto the lift to use it."))
		return TRUE
	var/choice
	if (links[UP] && links[DOWN])
		var/picked = input(src, "Which way?", "Lift") as null | anything in list("Up", "Down")
		if (!picked)
			return TRUE
		choice = (picked == "Up") ? UP : DOWN
	else
		choice = links[UP] ? UP : DOWN
	var/turf/dest = links[choice]
	var/turf/landing = dest ? web.nearest_enterable(dest) : null
	if (!landing || !(landing.z in allowed_z))
		to_chat(src, SPAN_WARNING("The lift is offline."))
		return TRUE
	web.register_pad(landing, (choice == UP) ? DOWN : UP, T)
	forceMove(landing)
	cyber_sparks_hud_flash()
	to_chat(src, SPAN_NOTICE("You ride the lift [choice == UP ? "up" : "down"]."))
	refresh_view(TRUE)
	return TRUE


/mob/observer/cyberspace/proc/web_examine(turf/T, obj/machinery/M, mob/living/carbon/human/H)
	var/text
	var/ice = web.ice_level(T)
	if (M)
		var/singleton/cyber_node/N = web.node_for(M)
		text = N ? N.describe(M) : "Unknown node."
		if (breached[M] > world.time)
			text += " <b>BREACHED</b>."
		else if (!visible[T])
			text += " Detected by PING; a BREACH can force a link."
	else if (H)
		text = "A person carrying hardware. Click to attack their implants."
	else if (ice)
		text = (ice > 1) ? "Hardened ICE: a dense barrier. Nothing passes and nothing is visible beyond it." : "ICE: a frozen barrier of defensive code. Nothing passes and nothing is visible beyond it."
	else if (T == entry_turf)
		text = "ENTRY POINT: the only way back into your body."
	else if (web.elevator_links(T))
		text = "Lift: the only way between decks."
	else
		var/list/data = web.lines_for(z)
		if (data && data["masks"][T])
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
	deck.heat = max(0, deck.heat - 1)
	if (deck.heat > deck.max_heat * 0.85 && prob(10))
		deck.take_internal_damage(1)
	expire_taps()
	expire_breaches()
	process_breach()
	set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
	refresh_view()
	update_hud()
	if (prob(4))
		cyber_sparks_hud_flash()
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
	if (breach_target)
		abort_breach()
	expire_breaches(TRUE)
	expire_taps(TRUE)
	for (var/obj/machinery/M in beacons.Copy())
		end_beacon(M, 8 SECONDS)
	teardown_view()
	var/mob/living/carbon/human/H = body
	if (H && !QDELETED(H))
		H.resting = was_resting
		if (ckey)
			H.ckey = ckey            // клиент возвращается в тело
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
