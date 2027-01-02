// ---------------------------------------------------------------------------
// ПРЯМОЕ КОМАНДОВАНИЕ МАШИНАМИ (только ИИ).
//   ЛКМ, протянуть по полу          рамка: все боты внутри -- в отряде. Щелчок по пустому полу -- снять;
//   щелчок по боту                  выбрать его и открыть меню: вести самому, держать позицию, огонь по
//                                   готовности, отпустить;
//   ПКМ по полу                     идти туда, строем;      ПКМ по живому  -- бить;
//   ПКМ по своему боту              идти за ним;
//   Ctrl + ПКМ                      идти и бить всех по дороге;  Shift + ПКМ -- патруль отсюда туда;
//   щелчок по живому при отряде     в меню ATTACK, WORK (бот делает с ним своё дело: секьюритрон вяжет,
//                                   медбот лечит), ESCORT.
//   Большой секьюритрон (ED-209) стреляет, пока цель на ногах; если вести его самому -- по щелчку.
//   Консоль: army -- список отряда.
//
// Бот, взятый в отряд, слушает только ИИ, своего дела не делает, открывает все шлюзы и светится красным.
// Его глазами ИИ видит живых вокруг (contacts): людей без имплантов Сеть сама не показывает.
// Бросает он службу, если его выключили, ударили ЭМИ, вытащили из отсека скованного ИИ или ИИ погиб.
//
// Экзокостюмы и оболочки B.O.R.I.S. ИИ берёт как любой раннер (puppets.dm), но без прокси и вдвое быстрее.
// ---------------------------------------------------------------------------
#define CYBER_ARMY_COLOR    "#ff3048"
#define CYBER_ARMY_HOLD     "#ffb060"
#define CYBER_ARMY_STEP     4
#define CYBER_ARMY_SIGHT    7
#define CYBER_ARMY_CHASE    5                 // как далеко от себя бот сам выбирает цель
#define CYBER_ED_DELAY      12                // выстрел большого секьюритрона, раз в столько
#define CYBER_ARMY_HEAT     4
#define CYBER_ARMY_MAX      16
#define CYBER_BOX_MIN       14                // пикселей: короче -- это щелчок

/mob/living/silicon/ai
	/// боты, которые ему служат
	var/list/cyber_army = list()

/mob/living/bot
	var/mob/living/silicon/ai/cyber_lord
	/// null (стоять) / "move" / "attack" / "work" / "follow" / "patrol"
	var/cyber_order
	var/atom/cyber_order_at
	/// второй конец патруля
	var/turf/cyber_patrol_back
	/// нападать на всех, кого увидит
	var/cyber_at_will = FALSE
	var/cyber_unit_loop = FALSE
	var/list/cyber_route
	var/cyber_pathing = FALSE
	var/cyber_next_path = 0
	var/cyber_stuck = 0


// ---------------------------------------------------------------------------
// Бот на службе
// ---------------------------------------------------------------------------
/mob/living/bot/proc/cyber_enlist(mob/living/silicon/ai/A)
	if (cyber_lord == A)
		return TRUE
	if (cyber_lord || stat || client || length(A.cyber_army) >= CYBER_ARMY_MAX)
		return FALSE
	if (!on)
		turn_on()
	if (!on)
		return FALSE
	cyber_forget_home()
	cyber_lord = A
	A.cyber_army |= src
	resetTarget()
	patrol_path = list()
	cyber_open_doors()
	cyber_give(null)
	cyber_at_will = FALSE
	set_light(3, 0.7, CYBER_ARMY_COLOR)
	visible_message(SPAN_WARNING("\The [src] stops, and its lights turn red."))
	playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
	if (!cyber_unit_loop)
		cyber_unit_loop = TRUE
		cyber_unit_step()
	return TRUE

/// Большой секьюритрон: выключен -- сидит, включён -- стоит и смотрит, куда идёт.
/mob/living/bot/secbot/ed209/update_icons()
	icon_state = "ed209[on ? 1 : 0]"

/mob/living/bot/proc/cyber_dismiss()
	if (!cyber_lord)
		return
	cyber_lord.cyber_army -= src
	cyber_lord = null
	cyber_give(null)
	if (QDELETED(src))
		return
	cyber_close_doors()
	resetTarget()
	if (on)
		set_light(light_strength, 0.5, null)
		visible_message(SPAN_NOTICE("\The [src] shudders and goes back to its work."))

/mob/living/bot/proc/cyber_give(order, atom/at, turf/back)
	cyber_order = order
	cyber_order_at = at
	cyber_patrol_back = back
	cyber_route = null
	cyber_stuck = 0

/mob/living/bot/proc/cyber_unit_step()
	if (QDELETED(src))
		return
	if (!cyber_lord)
		cyber_unit_loop = FALSE
		return
	if (stat || !on || QDELETED(cyber_lord) || cyber_lord.stat == DEAD)
		cyber_unit_loop = FALSE
		cyber_dismiss()
		return
	addtimer(new Callback(src, PROC_REF(cyber_unit_step)), CYBER_ARMY_STEP)
	if (cyber_session || buckled || !isturf(loc))
		return
	if (cyber_order && cyber_order != "move" && cyber_order != "patrol" && QDELETED(cyber_order_at))
		cyber_give(null)
	var/mob/living/foe
	if (cyber_order == "attack" || cyber_order == "work")
		foe = cyber_order_at
		// лежачих не добиваем без приказа, но приказ на лежачего -- это приказ
		if (!cyber_prey_ok(foe))
			cyber_give(null)
			return
		if (cyber_shoot(foe) || !cyber_walk(foe, 1))
			return
		if (cyber_order == "attack")
			cyber_bash(foe)
		else
			cyber_job(foe)
		return
	if (cyber_at_will)
		for (var/mob/living/M in view(CYBER_ARMY_CHASE, src))
			if (cyber_prey_ok(M) && !M.incapacitated() && (!foe || get_dist(src, M) < get_dist(src, foe)))
				foe = M
	if (foe)
		if (cyber_shoot(foe))
			return
		if (cyber_walk(foe, 1))
			cyber_bash(foe)
		return
	switch (cyber_order)
		if ("move")
			if (cyber_walk(cyber_order_at, 0))
				cyber_give(null)
		if ("follow")
			cyber_walk(cyber_order_at, 2)
		if ("patrol")
			if (cyber_walk(cyber_order_at, 0))
				cyber_give("patrol", cyber_patrol_back, cyber_order_at)
	if (!cyber_order)
		cyber_chore()

/// То, ради чего бот построен: дубинка, наручники, шприц.
/mob/living/bot/proc/cyber_job(mob/living/M)
	set waitfor = FALSE
	if (busy || world.time < cyber_next_hit)
		return
	cyber_next_hit = world.time + 2 SECONDS
	set_dir(get_dir(src, M))
	UnarmedAttack(M, TRUE)

/// Стрелять умеют только большие секьюритроны. TRUE -- занят стрельбой, подходить незачем.
/mob/living/bot/proc/cyber_shoot(mob/living/M)
	return FALSE

/// Пока цель на ногах -- огонь с места, упала -- подойти и добить руками.
/mob/living/bot/secbot/ed209/cyber_shoot(mob/living/M)
	if (M.incapacitated() || M.z != z || !(M in view(CYBER_ARMY_SIGHT, src)))
		return FALSE
	cyber_fire_at(M)
	return TRUE

/// Один выстрел, куда укажут.
/mob/living/bot/proc/cyber_fire_at(atom/A)
	return FALSE

/mob/living/bot/secbot/ed209/cyber_fire_at(atom/A)
	if (stat || !on || !isturf(loc) || world.time < cyber_next_hit || get_turf(A) == loc)
		return FALSE
	cyber_next_hit = world.time + CYBER_ED_DELAY
	set_dir(get_dir(src, A))
	RangedAttack(A)
	return TRUE

/// Раннер или ИИ внутри бота: щелчок -- выстрел.
/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	var/mob/living/bot/B = puppet
	if (device_kind == "bot" && istype(B) && A && !istype(A, /obj/screen))
		if (get_z(A) == B.z)
			B.cyber_fire_at(A)
		return
	return ..()

/// Шаг к цели. TRUE -- уже на месте.
/mob/living/bot/proc/cyber_walk(atom/goal, reach)
	var/turf/G = get_turf(goal)
	if (!G || G.z != z)
		cyber_give(null)
		return FALSE
	if (reach == 1 ? Adjacent(goal) : (get_dist(src, G) <= reach))
		cyber_stuck = 0
		return TRUE
	if (cyber_pathing)
		return FALSE
	// близкая цель на виду: путь искать незачем
	if (!length(cyber_route) && !cyber_stuck && get_dist(src, G) <= 5 && (G in view(5, src)))
		var/turf/was = loc
		step_towards(src, G)
		if (loc == was)
			cyber_stuck = 1
		return FALSE
	if (!length(cyber_route) || get_dist(cyber_route[length(cyber_route)], G) > 2)
		if (world.time < cyber_next_path)
			return FALSE
		cyber_next_path = world.time + rand(15, 25)
		cyber_pathing = TRUE
		cyber_find_path(G)
		return FALSE
	if (cyber_route[1] == loc)
		cyber_route.Cut(1, 2)
	if (!length(cyber_route))
		return FALSE
	var/turf/N = cyber_route[1]
	if (get_dist(src, N) > 1)                 // снесли с пути
		cyber_route = null
		return FALSE
	step_towards(src, N)
	if (loc == N)
		cyber_stuck = 0
	else if (++cyber_stuck % 8 == 0)           // дверь открывается не сразу
		cyber_route = null
		if (cyber_stuck >= 40)
			cyber_give(null)
	return FALSE

/mob/living/bot/proc/cyber_find_path(turf/G)
	set waitfor = FALSE
	var/order = cyber_order
	var/list/route = get_path_to(src, G, 80, id = botcard)
	if (QDELETED(src))
		return
	cyber_pathing = FALSE
	if (order != cyber_order)
		return
	cyber_route = route
	if (!length(route) && ++cyber_stuck >= 5)
		cyber_give(null)

/mob/living/bot/turn_off()
	. = ..()
	cyber_dismiss()

/mob/living/bot/emp_act(severity)
	. = ..()
	if (cyber_lord)
		cyber_sparks(src, 3)
		cyber_dismiss()

/mob/living/bot/Destroy()
	cyber_dismiss()
	cyber_order_at = null
	return ..()

/mob/living/silicon/ai/proc/cyber_disband()
	for (var/mob/living/bot/B in cyber_army.Copy())
		B.cyber_dismiss()
	cyber_army.Cut()

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	cyber_disband()
	return ..()

/mob/living/silicon/ai/Destroy()
	cyber_disband()
	return ..()


// ---------------------------------------------------------------------------
// Рамка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	/// выбранные боты
	var/list/units = list()
	var/list/box_from
	var/list/box_to
	var/list/box_images = list()
	/// живые, которых видят его машины -> до какого времени
	var/list/contacts = list()
	var/next_contacts = 0
	var/list/shown_contacts = list()
	var/list/shown_units = list()

/mob/observer/cyberspace/ai/drag_start(list/off)
	clear_box()
	box_from = off

/mob/observer/cyberspace/ai/drag_move(list/off)
	if (!box_from)
		return
	if (!box_to && max(abs(off[1] - box_from[1]), abs(off[2] - box_from[2])) < CYBER_BOX_MIN)
		return
	box_to = off
	wipe_box()
	var/list/b = list(box_to[1], box_from[2])
	var/list/d = list(box_from[1], box_to[2])
	box_images = list(box_line(box_from, b), box_line(b, box_to), box_line(box_to, d), box_line(d, box_from))

/// Сторона рамки между двумя точками экрана.
/mob/observer/cyberspace/ai/proc/box_line(list/a, list/b)
	var/dx = b[1] - a[1]
	var/dy = b[2] - a[2]
	var/image/I = image(CYBER_ICON, loc, "thread")
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR + 0.5
	I.color = CYBER_ARMY_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/matrix/M = matrix()
	M.Scale(max(1, sqrt(dx * dx + dy * dy)) / 32, 2)
	M.Turn(-arctan(dx, dy))
	M.Translate(a[1] + dx / 2, a[2] + dy / 2)
	I.transform = M
	client.images += I
	return I

/// TRUE -- это была рамка, щелчком она не считается.
/mob/observer/cyberspace/ai/drag_finish()
	var/list/a = box_from
	var/list/b = box_to
	clear_box()
	if (!a || !b)
		return FALSE
	var/turf/A = offset_turf(a)
	var/turf/B = offset_turf(b)
	var/list/found = list()
	for (var/mob/living/bot/M in felt_puppets)
		var/turf/T = get_turf(M)
		if (T && T.z == z && T.x >= min(A.x, B.x) && T.x <= max(A.x, B.x) && T.y >= min(A.y, B.y) && T.y <= max(A.y, B.y))
			found += M
	select_units(found)
	return TRUE

/mob/observer/cyberspace/ai/proc/wipe_box()
	for (var/image/I in box_images)
		drop_fx_image(I)
	box_images = list()

/mob/observer/cyberspace/ai/proc/clear_box()
	wipe_box()
	box_from = null
	box_to = null

/mob/observer/cyberspace/ai/drop_grip()
	clear_box()
	return ..()

/mob/observer/cyberspace/ai/setup_view()
	. = ..()
	if (client)
		client.show_popup_menus = FALSE       // правая кнопка -- приказ

/mob/observer/cyberspace/ai/teardown_view()
	clear_box()
	if (client)
		client.show_popup_menus = TRUE
	return ..()

/mob/observer/cyberspace/ai/proc/select_units(list/found)
	units = list()
	for (var/mob/living/bot/B in found)
		if (QDELETED(B) || !core)
			continue
		if (B.cyber_lord != core)
			if (!deck.can_take(CYBER_ARMY_HEAT) || !B.cyber_enlist(core))
				continue
			deck.add_heat(CYBER_ARMY_HEAT)
			data_stream_fx(get_turf(B), CYBER_ARMY_COLOR, 3)
		units += B
	if (length(units))
		cyber_float_text("[length(units)] UNIT\s", CYBER_ARMY_COLOR)
		sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Приказы
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/grip_down(object, params)
	var/list/mods = params2list(params)
	if (mods["button"] != "right")
		return ..()
	if (client && !leaving && !web_suspended && (!istype(object, /obj/screen) || istype(object, /obj/screen/click_catcher)))
		var/list/off = cursor_offset(mods)
		if (off)
			give_order(offset_turf(off), mods)
	return TRUE

/mob/observer/cyberspace/ai/ClickOn(atom/A, params, use_in_world = FALSE)
	var/list/mods = params2list(params)
	if (mods["right"] || mods["button"] == "right")
		return
	if (device_kind == "bot")
		return ..()
	var/turf/T = get_turf(A)
	if (length(units) && !hand_entry && world.time > no_click_until && T && T.z == z && T != entry_turf && !petal_anchor && !length(tile_targets(T)))
		units = list()
		refresh_view(TRUE)
		return
	return ..()

/mob/observer/cyberspace/ai/proc/living_at(turf/T)
	for (var/mob/living/M in T)
		if (istype(M, /mob/living/bot) ? sees_puppet(M) : (contacts[M] || shown_actors[M] || (cyber_puppet_kind(M) && sees_puppet(M))))
			return M

/mob/observer/cyberspace/ai/proc/give_order(turf/T, list/mods)
	prune_units()
	if (!T || !length(units))
		return
	var/mob/living/M = living_at(T)
	var/mob/living/bot/friend = M
	if (istype(friend) && friend.cyber_lord == core)
		order_units("follow", friend)
	else if (M && !istype(friend))
		order_units("attack", M)
	else
		order_ground(T, mods["shift"] ? "patrol" : "move", mods["ctrl"] ? TRUE : null)

/mob/observer/cyberspace/ai/proc/order_units(order, mob/living/M)
	var/list/told = list()
	for (var/mob/living/bot/B in units)
		if (B == M)
			continue
		B.cyber_give(order, M)
		told += B
	if (!length(told))
		return
	order_fx(get_turf(M), order == "attack" ? "order_attack" : "order_move", order == "attack" ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
	if (order == "attack")
		cyber_log("(AI) ordered [length(told)] bots to attack [key_name(M)].", src, get_turf(M))

/// Строем: каждому свой тайл вокруг точки. at_will = null -- не менять.
/mob/observer/cyberspace/ai/proc/order_ground(turf/T, order, at_will)
	var/list/spots = list()
	for (var/r = 0 to 3)
		for (var/turf/N in (r ? orange(r, T) : list(T)))
			if (!(N in spots) && N.z == T.z && !N.density && web.can_enter(N))
				spots += N
		if (length(spots) >= length(units))
			break
	if (!length(spots))
		fizzle_fx(T, CYBER_ARMY_COLOR)
		return
	for (var/mob/living/bot/B in units)
		var/turf/N = length(spots) ? spots[1] : T
		spots -= N
		if (!isnull(at_will))
			B.cyber_at_will = at_will
		else if (order == "move")
			B.cyber_at_will = FALSE
		B.cyber_give(order, N, get_turf(B))
	order_fx(T, at_will ? "order_attack" : "order_move", at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/proc/order_fx(turf/T, state, col)
	var/image/I = image(CYBER_ICON, T, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(1.8, 0, 0, 0, 1.8, 0)
	client.images += I
	animate(I, transform = matrix(), time = 3, easing = QUAD_EASING | EASE_OUT)
	animate(alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 10)
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))

/mob/observer/cyberspace/ai/proc/prune_units()
	for (var/mob/living/bot/B in units)
		if (QDELETED(B) || !core || B.cyber_lord != core)
			units -= B
	units -= null

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!isliving(A) || !core)
		return
	prune_units()
	var/mob/living/bot/B = A
	if (istype(B))
		if (B.cyber_lord == core)
			.[B.cyber_at_will ? "hold fire" : "at will"] = B.cyber_at_will ? "petal_op" : "petal_op_bad"
			.["halt"] = "act_lock"
			.["dismiss"] = "act_unlock"
		else
			.["enlist"] = "petal_op"
		return
	if (length(units))
		.["attack"] = "petal_op_bad"
		.["work"] = "petal_limb"
		.["escort"] = "petal_op"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (leaving || web_suspended || QDELETED(A) || !core || !isliving(A))
		return
	prune_units()
	var/mob/living/M = A
	if (get_z(M) != z)
		console_error("It is not where you left it.")
		return
	var/mob/living/bot/B = A
	switch (action)
		if ("enlist")
			select_units(list(B))
		if ("at will", "hold fire")
			B.cyber_at_will = (action == "at will")
			order_fx(get_turf(B), B.cyber_at_will ? "order_attack" : "order_move", B.cyber_at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
		if ("halt")
			B.cyber_give(null)
		if ("dismiss")
			B.cyber_dismiss()
			prune_units()
		if ("attack", "work")
			order_units(action, M)
		if ("escort")
			order_units("follow", M)
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/click_puppet(mob/living/M)
	var/mob/living/bot/B = M
	if (istype(B) && core && B.cyber_lord == core)
		select_units(list(B))
	return ..()

/mob/observer/cyberspace/ai/extra_command(cmd, list/args_list, raw)
	if (cmd != "army")
		return ..()
	if (!length(core?.cyber_army))
		console_error("Nobody answers to you.")
		return TRUE
	for (var/mob/living/bot/B in core.cyber_army)
		console_print("[web.puppet_nid(B)]  [uppertext(B.name)]  [cyber_area_name(B)]  [round(100 * B.health / max(1, B.maxHealth))]%  [uppertext(B.cyber_order || "hold")][B.cyber_at_will ? " // AT WILL" : ""]", CYBER_ARMY_COLOR)
	return TRUE


// ---------------------------------------------------------------------------
// Глаза отряда
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/proc/gather_contacts()
	if (world.time < next_contacts || !core)
		return
	next_contacts = world.time + 1 SECOND
	for (var/mob/living/M in contacts.Copy())
		if (QDELETED(M) || contacts[M] <= world.time)
			contacts -= M
	contacts -= null
	for (var/mob/living/bot/B in core.cyber_army)
		if (QDELETED(B) || B.z != z)
			continue
		for (var/mob/living/M in view(CYBER_ARMY_SIGHT, B))
			if (!cyber_puppet_kind(M) && !istype(M, /mob/living/silicon/ai))
				contacts[M] = world.time + 15

/mob/observer/cyberspace/ai/all_stores()
	. = ..()
	. += list(shown_contacts, shown_units)

/mob/observer/cyberspace/ai/sync_fortresses()
	. = ..()
	if (!client)
		return
	gather_contacts()
	prune_units()
	var/list/keep = list()
	for (var/mob/living/M in contacts)
		if (QDELETED(M) || !isturf(M.loc) || M.z != z || shown_actors[M])      // с железом он виден и так
			continue
		var/key = "\ref[M]-[M.stat == DEAD]"
		keep[key] = TRUE
		if (!shown_contacts[key])
			shown_contacts[key] = army_image(M, "contact", M.stat == DEAD ? CYBER_COLOR_DEAD : CYBER_ARMY_HOLD, CYBER_LAYER_ACTOR)
	prune(shown_contacts, keep)
	keep = list()
	for (var/mob/living/bot/B in core?.cyber_army)
		if (B.z != z || !isturf(B.loc))
			continue
		var/state = (B in units) ? "unit_on" : "unit"
		var/key = "\ref[B]-[state]-[B.cyber_at_will]"
		keep[key] = TRUE
		if (!shown_units[key])
			shown_units[key] = army_image(B, state, B.cyber_at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD, CYBER_LAYER_ACTOR + 0.1)
	prune(shown_units, keep)

/mob/observer/cyberspace/ai/proc/army_image(mob/living/M, state, col, layer)
	var/image/I = image(CYBER_ICON, M, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = layer
	I.color = col
	I.pixel_x = -M.default_pixel_x
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	return I

/mob/observer/cyberspace/ai/tile_targets(turf/T)
	. = ..()
	for (var/mob/living/M in T)
		if (contacts[M] && !shown_actors[M])
			. += list(list("contact", M))


// ---------------------------------------------------------------------------
// Оболочки и экзокостюмы
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	needs_no_proxy = TRUE

/mob/observer/cyberspace/ai/operator_mob()
	return core

/mob/observer/cyberspace/ai/start_hijack(mob/living/M)
	. = ..()
	if (hijack_target == M)
		hijack_until = world.time + (hijack_until - world.time) / 2

#undef CYBER_ARMY_COLOR
#undef CYBER_ARMY_HOLD
#undef CYBER_ARMY_STEP
#undef CYBER_ARMY_SIGHT
#undef CYBER_ARMY_CHASE
#undef CYBER_ED_DELAY
#undef CYBER_ARMY_HEAT
#undef CYBER_ARMY_MAX
#undef CYBER_BOX_MIN
