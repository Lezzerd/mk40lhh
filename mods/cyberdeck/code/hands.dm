// ---------------------------------------------------------------------------
// РУКИ РАННЕРА: скрипты применяются мышью, без кнопок и окон.
//
//  ОРБИТА. Зажать ЛКМ на своём аватаре: вокруг раскрываются глифы скриптов деки и
//  шнур (выход). Короткий щелчок по себе оставляет орбиту открытой. В покое на экране
//  нет ничего.
//  БРОСОК. Потянуть глиф за пределы орбиты и отпустить над целью. Между аватаром и
//  глифом тянется нить; замах видят ВСЕ раннеры рядом. Удержать глиф над одним местом
//  -- он заряжается (charged): BREACH бьёт молотом, у остальных -- см. quirks.dm.
//  РУКА. Щелчок по глифу орбиты, колесо мыши или цифры 1-8 кладут скрипт в ладонь,
//  следующий щелчок по Вебу бросает его. 0, средняя кнопка или пустое деление колеса -- убрать.
//  ШНУР. Отпустить над точкой входа -- чистый выход; оттянуть далеко, дождаться
//  заряда и отпустить -- аварийный разрыв.
//  РОСЧЕРК. Провести ЛКМ по пустому полу -- начертить знак (quirks.dm).
//
// Как скрипт ложится на цель, решает /singleton/cyber_script/proc/cast().
// ---------------------------------------------------------------------------
#define CYBER_RING_RADIUS    48      // пикселей от аватара до глифов
#define CYBER_RING_GRAB      76      // дальше -- глиф сорван с орбиты
#define CYBER_SELF_RADIUS    17
#define CYBER_CHARGE_TIME    12      // сколько держать над одним местом
#define CYBER_RING_IDLE      (6 SECONDS)
#define CYBER_CORD           "cord"
#define CYBER_CORD_COLOR     "#ff5a4a"

/singleton/cyber_script
	/// состояние глифа в руке (hand_*) и его цвет
	var/hand = "hand_script"
	var/hand_color = CYBER_COLOR_NODE
	/// "self" -- отпустить на себе; "device" -- на узле; "dir" -- по направлению; "any" -- на любой тайл
	var/aim = "self"

/singleton/cyber_script/ping
	hand = "hand_ping"
	hand_color = CYBER_COLOR_PING
/singleton/cyber_script/solntsepek
	hand = "hand_rocket"
	hand_color = "#ffb033"
	aim = "dir"
/singleton/cyber_script/hussar
	hand = "hand_hussar"
	hand_color = "#fff0b0"
/singleton/cyber_script/proxy
	hand = "hand_seed"
	hand_color = CYBER_COLOR_PROXY
	aim = "device"
/singleton/cyber_script/breach
	hand = "hand_pick"
	hand_color = "#ff7a5a"
	aim = "device"
/singleton/cyber_script/tapeworm
	hand = "hand_worm"
	hand_color = "#b6ff3a"
	aim = "dir"
/singleton/cyber_script/backdoor
	hand = "hand_needle"
	hand_color = "#ffd23f"
	aim = "device"
/singleton/cyber_script/cryo
	hand = "hand_cryo"
	hand_color = "#9fe8ff"
/singleton/cyber_script/veil
	hand = "hand_veil"
	hand_color = "#c45cff"
/singleton/cyber_script/tech
	hand_color = "#5affc8"
/singleton/cyber_script/tech/mend
	hand = "hand_mend"
/singleton/cyber_script/tech/scrub
	hand = "hand_scrub"
/singleton/cyber_script/tech/trace
	hand = "hand_trace"
	aim = "any"
/singleton/cyber_script/tech/sever
	hand = "hand_sever"
	aim = "any"
/singleton/cyber_script/tech/quarantine
	hand = "hand_cage"
	aim = "any"
/singleton/cyber_script/tech/decrypt
	hand = "hand_key"
	aim = "any"
/singleton/cyber_script/sysop_wall
	hand = "hand_wall"
	hand_color = CYBER_COLOR_ICE_HARD
	aim = "dir"
/singleton/cyber_script/sysop_lift
	hand = "hand_lift"
	hand_color = CYBER_COLOR_PAD
/singleton/cyber_script/sysop_trap
	hand = "hand_trap"
	hand_color = CYBER_COLOR_PURGE
/singleton/cyber_script/sysop_warden
	hand = "hand_warden"
	hand_color = "#7dff6a"

/// Скрипт долетел до тайла T. charged -- глиф был заряжен. TRUE, если сработал.
/singleton/cyber_script/proc/cast(mob/observer/cyberspace/user, turf/T, charged)
	switch (aim)
		if ("self")
			return T == user.loc && user.run_script(src, null, null)
		if ("device")
			var/obj/O = user.node_at(T)
			return O && user.run_script(src, O, null)
		if ("dir")
			return user.run_script(src, null, user.cast_dir)
	return user.run_script(src, null, null)

/singleton/cyber_script/breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	var/obj/O = user.node_at(T)
	return O && user.run_script(src, O, charged ? "hard" : "soft")

/singleton/cyber_script/tapeworm/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, get_step(user, user.cast_dir))

/singleton/cyber_script/sysop_trap/cast(mob/observer/cyberspace/user, turf/T, charged)
	return T == user.loc && user.run_script(src, null, charged ? "tar" : "mine")

/singleton/cyber_script/tech/decrypt/cast(mob/observer/cyberspace/user, turf/T, charged)
	if (user.cast_dir)
		user.set_dir(user.cast_dir)
	return ..()

/// Брошенный SEVER бьёт только того, кто стоит на тайле: замах видно, от него можно уйти.
/mob/observer/cyberspace/foreign_runners(range)
	. = ..()
	if (!cast_turf)
		return
	var/list/all = .
	for (var/mob/observer/cyberspace/R in all.Copy())
		if (get_dist(R, cast_turf) > (range > 5 ? 1 : 0))   // TRACE прощает промах на тайл
			. -= R


// ---------------------------------------------------------------------------
// Состояние
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// null / "press" (зажат аватар) / "open" (орбита висит) / "drag" (глиф сорван) / "sigil"
	var/grip
	var/grip_until = 0
	var/grip_since = 0
	/// что выбрано на орбите или тянется: /singleton/cyber_script или CYBER_CORD
	var/grip_entry
	/// скрипт в ладони
	var/singleton/cyber_script/hand_entry
	var/turf/hold_turf
	var/hold_since = 0
	var/grip_charged = FALSE
	var/no_click_until = 0
	/// пока cast() выполняется: куда и в какую сторону бросали
	var/turf/cast_turf
	var/cast_dir = 0

	var/image/ring_image
	var/image/wind_image
	var/image/thread_image
	/// клиенты, которые видят замах
	var/list/wind_viewers = list()

/// Смещение курсора от аватара в пикселях: list(px, py). Аватар всегда в центре экрана.
/mob/observer/cyberspace/proc/cursor_offset(params)
	if (!client || !params)
		return null
	var/list/mods = islist(params) ? params : params2list(params)
	var/list/parts = splittext("[mods["screen-loc"]]", ",")
	if (length(parts) < 2)
		return null
	var/list/a = splittext(parts[1], ":")
	var/list/b = splittext(parts[2], ":")
	if (length(a) < 2 || length(b) < 2)
		return null
	var/tx = text2num(a[length(a) - 1])
	var/ty = text2num(b[length(b) - 1])
	if (isnull(tx) || isnull(ty))
		return null
	var/list/vs = cyber_view_size(client)
	return list((tx - 1) * 32 + text2num(a[length(a)]) - vs[1] * 16, (ty - 1) * 32 + text2num(b[length(b)]) - vs[2] * 16)

/mob/observer/cyberspace/proc/offset_turf(list/off)
	return locate(clamp(x + round(off[1] / 32, 1), 1, world.maxx), clamp(y + round(off[2] / 32, 1), 1, world.maxy), z)

/mob/observer/cyberspace/proc/ring_entries()
	. = list()
	for (var/singleton/cyber_script/S in deck?.scripts)
		. += S
	. += CYBER_CORD

/// Какой глиф орбиты ближе всего к направлению на курсор.
/mob/observer/cyberspace/proc/ring_pick(list/off)
	var/list/entries = ring_entries()
	var/n = length(entries)
	var/angle = 450 - arctan(off[1], off[2])   // по часовой от севера
	return entries[round(angle / (360 / n), 1) % n + 1]

/proc/cyber_hand_state(entry, charged = FALSE)
	if (entry == CYBER_CORD)
		return "hand_cord"
	var/singleton/cyber_script/S = entry
	return (charged && istype(S, /singleton/cyber_script/breach)) ? "hand_hammer" : S.hand

/proc/cyber_hand_color(entry)
	var/singleton/cyber_script/S = entry
	return istype(S) ? S.hand_color : CYBER_CORD_COLOR


// ---------------------------------------------------------------------------
// Орбита (видит только хозяин)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/draw_ring(opening = FALSE)
	if (!client)
		return
	if (!ring_image)
		ring_image = image(loc = src)
		ring_image.plane = CYBER_PLANE_WEB
		ring_image.layer = CYBER_LAYER_FX + 0.2
		ring_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		ring_image.appearance_flags = RESET_COLOR | RESET_ALPHA
		client.images += ring_image
	ring_image.overlays.Cut()
	var/list/entries = ring_entries()
	var/n = length(entries)
	for (var/i = 1 to n)
		var/entry = entries[i]
		if (grip == "drag" && entry == grip_entry)
			continue                       // он уже не на орбите
		var/angle = (i - 1) * 360 / n
		var/image/G = image(CYBER_ICON, cyber_hand_state(entry))
		G.pixel_x = round(sin(angle) * CYBER_RING_RADIUS)
		G.pixel_y = round(cos(angle) * CYBER_RING_RADIUS)
		G.color = cyber_hand_color(entry)
		G.alpha = (grip == "drag") ? 90 : 200
		var/singleton/cyber_script/S = entry
		if (istype(S))
			var/left = script_ready_at(S) - world.time
			if (left > 0)
				// остывает: тусклый огрызок собирается обратно в глиф
				var/part = clamp(1 - left / max(1, S.cooldown), 0, 1)
				G.color = CYBER_COLOR_DEAD
				G.alpha = 70 + round(110 * part)
				G.transform = matrix(0.4 + 0.5 * part, 0, 0, 0, 0.4 + 0.5 * part, 0)
		if (entry == grip_entry && grip != "drag")
			G.alpha = 255
			G.transform = matrix(1.45, 0, 0, 0, 1.45, 0)
			var/image/name_tag = image(loc = null)
			name_tag.plane = CYBER_PLANE_TEXT
			name_tag.color = G.color
			name_tag.appearance_flags = RESET_COLOR | RESET_TRANSFORM
			cyber_draw_text(name_tag, istype(S) ? S.name : "CORD", -10, FALSE)
			G.overlays += name_tag
		ring_image.overlays += G
	if (opening)
		ring_image.transform = turn(matrix(0.1, 0, 0, 0, 0.1, 0), -90)
		ring_image.alpha = 0
		animate(ring_image, transform = matrix(), alpha = 255, time = 3, easing = BACK_EASING | EASE_OUT)
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 18))

/mob/observer/cyberspace/proc/drop_ring()
	if (!ring_image)
		return
	var/image/I = ring_image
	ring_image = null
	if (client)
		animate(I, transform = matrix(0.1, 0, 0, 0, 0.1, 0), alpha = 0, time = 2)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 3)


// ---------------------------------------------------------------------------
// Замах: глиф и нить. Одни и те же картинки у хозяина и у всех раннеров рядом
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_windup(entry, px, py, with_thread = TRUE)
	hide_windup()
	wind_image = image(CYBER_ICON, src, cyber_hand_state(entry))
	wind_image.plane = CYBER_PLANE_WEB
	wind_image.layer = CYBER_LAYER_FX + 0.3
	wind_image.color = cyber_hand_color(entry)
	wind_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	wind_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	wind_image.pixel_x = px
	wind_image.pixel_y = py
	if (with_thread)
		thread_image = image(CYBER_ICON, src, "thread")
		thread_image.plane = CYBER_PLANE_WEB
		thread_image.layer = CYBER_LAYER_FX + 0.1
		thread_image.color = wind_image.color
		thread_image.alpha = 170
		thread_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		thread_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		thread_image.transform = thread_matrix(px, py)
	share_windup()

/mob/observer/cyberspace/proc/thread_matrix(px, py)
	var/matrix/M = matrix()
	M.Scale(max(1, sqrt(px * px + py * py)) / 32, 1)
	M.Turn(-arctan(px, py))
	M.Translate(px / 2, py / 2)
	return M

/// Раннеры, у которых на экране этот тайл.
/mob/observer/cyberspace/proc/onlookers(turf/T)
	. = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.client && !R.leaving && !R.web_suspended && T && R.z == T.z && get_dist(R, T) <= max(R.view_hx, R.view_hy))
			. += R

/mob/observer/cyberspace/proc/share_windup()
	if (!wind_image)
		return
	for (var/mob/observer/cyberspace/R in onlookers(get_turf(src)) | src)
		if (!R.client || (R.client in wind_viewers))
			continue
		wind_viewers += R.client
		R.client.images += wind_image
		if (thread_image)
			R.client.images += thread_image
		if (R != src)   // чужой замах слышно
			sound_to(R, sound('sound/machines/quiet_double_beep.ogg', volume = 15))

/mob/observer/cyberspace/proc/hide_windup()
	for (var/client/C in wind_viewers)
		C.images -= wind_image
		C.images -= thread_image
	wind_viewers.Cut()
	wind_image = null
	thread_image = null

/mob/observer/cyberspace/proc/move_windup(list/off)
	if (!wind_image)
		return
	animate(wind_image, pixel_x = off[1], pixel_y = off[2], time = 1)
	if (thread_image)
		animate(thread_image, transform = thread_matrix(off[1], off[2]), time = 1)
	var/turf/T = offset_turf(off)
	if (T != hold_turf)
		hold_turf = T
		hold_since = world.time
		if (grip_charged)
			grip_charged = FALSE
			wind_image.icon_state = cyber_hand_state(grip_entry)
			wind_image.color = cyber_hand_color(grip_entry)
			wind_image.transform = matrix()

/// Глиф зарядился: дрожит и белеет.
/mob/observer/cyberspace/proc/charge_windup()
	grip_charged = TRUE
	if (!wind_image)
		return
	wind_image.icon_state = cyber_hand_state(grip_entry, TRUE)
	wind_image.color = "#ffffff"
	animate(wind_image, transform = turn(matrix(1.5, 0, 0, 0, 1.5, 0), 12), time = 1, loop = -1)
	animate(transform = turn(matrix(1.35, 0, 0, 0, 1.35, 0), -12), time = 1)
	for (var/client/C in wind_viewers)
		sound_to(C, sound('sound/machines/defib_charge.ogg', volume = 20))
	if (grip_entry == CYBER_CORD)
		cyber_shake(4, 6)


// ---------------------------------------------------------------------------
// Ввод
// ---------------------------------------------------------------------------
/client/MouseDown(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && C.grip_down(object, params))
		return
	return ..()

/client/MouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.grip_drag(params)
		return
	return ..()

/client/MouseUp(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && C.grip_up(params))
		return
	return ..()

/client/MouseWheel(object, delta_x, delta_y, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.grip_wheel(object, delta_y > 0 ? 1 : -1)
		return
	return ..()

/mob/observer/cyberspace/proc/grip_down(object, params)
	if (!client || leaving || web_suspended || (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher)))
		return FALSE
	var/list/mods = params2list(params)
	if (mods["button"] == "middle")
		drop_grip()
		put_away()
		no_click_until = world.time + 2
		return TRUE
	if ((mods["button"] && mods["button"] != "left") || mods["shift"] || mods["ctrl"] || mods["alt"])
		return FALSE
	var/list/off = cursor_offset(mods)
	if (!off || hand_entry)
		return FALSE
	var/d = sqrt(off[1] * off[1] + off[2] * off[2])
	grip_since = world.time
	if (grip == "open")
		if (d > CYBER_SELF_RADIUS && d <= CYBER_RING_GRAB)
			tear_off(ring_pick(off), off)
		else
			drop_grip()
		no_click_until = world.time + 5
		return TRUE
	if (d <= CYBER_SELF_RADIUS)
		grip = "press"
		grip_entry = null
		draw_ring(TRUE)
		return TRUE
	grip = "sigil"
	sigil_start(off)
	return FALSE

/mob/observer/cyberspace/proc/tear_off(entry, list/off)
	grip = "drag"
	grip_entry = entry
	hold_turf = null
	grip_charged = FALSE
	draw_ring()
	show_windup(entry, off[1], off[2])
	move_windup(off)
	sound_to(src, sound('sound/machines/click.ogg', volume = 25))

/mob/observer/cyberspace/proc/grip_drag(params)
	if (!grip || grip == "open" || leaving || web_suspended)
		return
	var/list/off = cursor_offset(params)
	if (!off)
		return
	if (grip == "sigil")
		sigil_drag(off)
		return
	if (grip == "drag")
		move_windup(off)
		return
	var/d = sqrt(off[1] * off[1] + off[2] * off[2])
	var/entry = d > CYBER_SELF_RADIUS ? ring_pick(off) : null
	if (entry && d > CYBER_RING_GRAB)
		tear_off(entry, off)
	else if (entry != grip_entry)
		grip_entry = entry
		draw_ring()

/mob/observer/cyberspace/proc/grip_up(params)
	if (!grip || grip == "open" || leaving)
		return FALSE
	var/list/off = cursor_offset(params)
	if (grip == "sigil")
		grip = null
		if (sigil_finish())
			no_click_until = world.time + 2
		return FALSE
	no_click_until = world.time + 2
	if (grip == "press")
		if (grip_entry)
			var/entry = grip_entry
			drop_grip()
			take_in_hand(entry)
		else if (world.time - grip_since < 4 && self_click_matters())
			drop_grip()
			no_click_until = 0        // на тайле есть что нажать: щелчок достанется ему
		else
			grip = "open"
			grip_until = world.time + CYBER_RING_IDLE
		return TRUE
	// drag
	var/entry = grip_entry
	var/charged = grip_charged
	if (!off)
		drop_grip()
		return TRUE
	var/d = sqrt(off[1] * off[1] + off[2] * off[2])
	drop_grip()
	if (world.time - grip_since < 4 && d > CYBER_SELF_RADIUS && d <= CYBER_RING_GRAB)
		take_in_hand(entry)           // щелчок по глифу, а не бросок
	else
		throw_entry(entry, off, charged)
	return TRUE

/mob/observer/cyberspace/proc/self_click_matters()
	var/turf/T = loc
	return node_at(T) || web.elevator_links(T) || web.stream_index[T]

/mob/observer/cyberspace/proc/drop_grip()
	grip = null
	grip_entry = null
	grip_charged = FALSE
	hold_turf = null
	hide_windup()
	drop_ring()
	if (hand_entry)
		show_windup(hand_entry, 13, 5, FALSE)

/// Раз в CYBER_TICK: заряд, тайм-аут орбиты, новые зрители замаха.
/mob/observer/cyberspace/proc/grip_tick()
	if (web_suspended)
		return
	if (grip == "open" && world.time > grip_until)
		drop_grip()
	else if (grip == "open" || grip == "press")
		draw_ring()
	if (grip == "drag" && !grip_charged && hold_turf && world.time - hold_since >= CYBER_CHARGE_TIME)
		charge_windup()
	share_windup()

/// Пока орбита раскрыта, время вязнет.
/mob/observer/cyberspace/step_delay()
	. = ..()
	if (grip && grip != "sigil" && !web_suspended)
		. += 1


// ---------------------------------------------------------------------------
// Ладонь
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/take_in_hand(entry)
	var/singleton/cyber_script/S = entry
	if (!istype(S))              // шнур в ладонь не положишь
		sound_to(src, sound('sound/machines/click.ogg', volume = 15))
		return
	drop_grip()
	hand_entry = S
	show_windup(S, 13, 5, FALSE)
	cyber_float_text(S.name, S.hand_color)
	sound_to(src, sound('sound/machines/click.ogg', volume = 25))

/mob/observer/cyberspace/proc/put_away()
	if (!hand_entry)
		return
	hand_entry = null
	hide_windup()

/mob/observer/cyberspace/proc/grip_wheel(object, step)
	if (!client || leaving)
		return
	var/obj/screen/cyber_petal/P = object
	if (istype(P) && P.digit)
		P.spin(step)
		return
	if (device_kind == "bot")
		cycle_phrase(step)
		return
	if (web_suspended || (grip && grip != "open"))
		return
	var/list/order = list(null)
	for (var/singleton/cyber_script/S in deck?.scripts)
		order += S
	var/i = hand_entry ? order.Find(hand_entry) : 1
	i = (i - 1 - step + length(order)) % length(order) + 1
	if (order[i])
		take_in_hand(order[i])
	else
		drop_grip()
		put_away()

/mob/observer/cyberspace/key_down(key, client/user)
	. = ..()
	if (web_suspended || leaving || !deck)
		return
	if (key == "0")
		drop_grip()
		put_away()
		return
	var/n = (length(key) == 1) ? text2num(key) : null
	if (!n || n > length(deck.scripts) || !deck.scripts[n])
		return
	if (hand_entry == deck.scripts[n])
		put_away()
	else
		take_in_hand(deck.scripts[n])

/// Короткое слово над аватаром.
/mob/observer/cyberspace/proc/cyber_float_text(text, col)
	if (!client)
		return
	var/image/I = image(loc = src)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(I, text, 38, FALSE)
	client.images += I
	animate(I, pixel_y = 6, time = 6)
	animate(alpha = 0, time = 5)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 12)


// ---------------------------------------------------------------------------
// Бросок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/throw_entry(entry, list/off, charged)
	var/turf/T = offset_turf(off)
	if (!T || leaving || web_suspended)
		return
	if (entry == CYBER_CORD)
		throw_cord(T, charged)
		return
	var/singleton/cyber_script/S = entry
	if (!istype(S) || !deck || !(S in deck.scripts))
		return
	var/direction = 0
	if (max(abs(off[1]), abs(off[2])) > CYBER_SELF_RADIUS)
		direction = (abs(off[1]) > abs(off[2])) ? (off[1] > 0 ? EAST : WEST) : (off[2] > 0 ? NORTH : SOUTH)
	if (S.aim == "dir")
		if (!direction)
			fizzle_fx(T, S.hand_color)
			return
		land_script(S, T, charged, direction)
		return
	if (T == loc)
		land_script(S, T, charged, direction)
		return
	var/flight = clamp(round(get_dist(src, T) / 2), 1, 5)
	var/image/I = image(CYBER_ICON, src.loc, cyber_hand_state(S, charged))
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.3
	I.color = charged ? "#ffffff" : S.hand_color
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(T) | onlookers(loc))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), flight + 1)
	animate(I, pixel_x = (T.x - x) * 32, pixel_y = (T.y - y) * 32, transform = turn(matrix(0.8, 0, 0, 0, 0.8, 0), 180), time = flight, easing = QUAD_EASING | EASE_IN)
	sound_to(src, sound('sound/weapons/punchmiss.ogg', volume = 20))
	addtimer(new Callback(src, PROC_REF(land_script), S, T, charged, direction), flight)

/mob/observer/cyberspace/proc/land_script(singleton/cyber_script/S, turf/T, charged, direction)
	if (leaving || QDELETED(src) || web_suspended || !deck)
		return
	cast_turf = T
	cast_dir = direction
	var/worked = S.cast(src, T, charged)
	cast_turf = null
	cast_dir = 0
	if (!worked)
		fizzle_fx(T, S.hand_color)
		return
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, S.hand_color, 2, 5)
	after_cast(S, T, charged)

/// Скрипт рассыпался, не найдя цели.
/mob/observer/cyberspace/proc/fizzle_fx(turf/T, col)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		for (var/i = 1 to 6)
			var/image/P = image(CYBER_ICON, T, "mote")
			P.plane = CYBER_PLANE_WEB
			P.layer = CYBER_LAYER_FX
			P.color = col
			P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			R.client.images += P
			animate(P, pixel_x = rand(-22, 22), pixel_y = rand(-26, 4), alpha = 0, time = rand(5, 9), easing = QUAD_EASING | EASE_OUT)
			addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 10)
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 12))

/// Шнур: чистый выход у портала, разрыв -- если рвануть далеко и с силой.
/mob/observer/cyberspace/proc/throw_cord(turf/T, charged)
	if (sysop || (T == entry_turf && get_dist(src, entry_turf) <= 1))
		request_exit()
		return
	if (charged && get_dist(src, T) >= 3)
		jack_out(CYBER_EXIT_EMERGENCY, "You rip yourself out of the Web!")
		return
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/snap.ogg', volume = 25))


// ---------------------------------------------------------------------------
// Щелчки: скрипт из ладони летит туда, куда щёлкнули
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (world.time <= no_click_until)
		no_click_until = 0
		return
	if (hand_entry && client && !leaving && !web_suspended)
		var/list/mods = params2list(params)
		if (mods["shift"])
			read_script(hand_entry)
			return
		var/list/off = cursor_offset(mods)
		if (off && !mods["ctrl"] && !mods["alt"])
			var/singleton/cyber_script/S = hand_entry
			put_away()
			throw_entry(S, off, FALSE)
			return
	if (click_scenery(A, params))
		return
	return ..()

/mob/observer/cyberspace/suspend_web()
	put_away()
	drop_grip()
	return ..()

/mob/observer/cyberspace/teardown_view()
	put_away()
	drop_grip()
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client)
		grip_tick()

#undef CYBER_RING_RADIUS
#undef CYBER_RING_GRAB
#undef CYBER_SELF_RADIUS
#undef CYBER_CHARGE_TIME
#undef CYBER_RING_IDLE
#undef CYBER_CORD
#undef CYBER_CORD_COLOR
