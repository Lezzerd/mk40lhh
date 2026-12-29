// ---------------------------------------------------------------------------
// РУКИ РАННЕРА: скрипты применяются мышью, без кнопок и окон.
//
//  ГЛИФЫ. Каждый скрипт -- мелкий знак в помехах (cyber_glyphs.dmi). Выбранный разгорается и рвётся,
//  остывающий осыпан и собирается снизу вверх.
//  ОРБИТА. Зажать ЛКМ на своём аватаре: из него вылетают знаки скриптов деки и
//  шнур (выход). Пустых мест нет: орбита сама раздвигается и смыкается по составу деки.
//  Отпустил кнопку -- орбита закрылась. Короткий щелчок её не показывает. В покое на экране нет ничего.
//  БРОСОК. Потянуть глиф за пределы орбиты и отпустить над целью. Между аватаром и
//  глифом тянется нить; замах видят ВСЕ раннеры рядом. Удержать глиф над одним местом
//  -- он заряжается (charged): VULCAN бьёт длинной очередью, у остальных -- см. quirks.dm.
//  РУКА. Отпустить ЛКМ над глифом орбиты, колесо мыши или цифры 1-9 кладут скрипт в ладонь,
//  следующий щелчок по Вебу бросает его. 0, средняя кнопка или пустое деление колеса -- убрать.
//  ШНУР. Отпустить над точкой входа -- чистый выход; оттянуть далеко, дождаться
//  заряда и отпустить -- аварийный разрыв.
//  МЕНЮ ЦЕЛИ. Скрипты, которые годятся только для определённых вещей, на орбиту не ложатся: они
//  в лепестках той вещи, по которой щёлкнули (actions.dm).
//  РОСЧЕРК. Провести ЛКМ по пустому полу -- начертить знак (quirks.dm).
//
// Как скрипт ложится на цель, решает /singleton/cyber_script/proc/cast().
// ---------------------------------------------------------------------------
#define CYBER_RING_RADIUS    32      // пикселей от аватара до глифов, пока их немного
#define CYBER_RING_PITCH     23      // меньше этого между глифами нельзя: орбита растёт
#define CYBER_RING_ONE       10      // больше глифов -- второе кольцо
#define CYBER_HAND_X         24      // где висит глиф взятого скрипта: рядом с аватаром, не на нём
#define CYBER_HAND_Y         14
#define CYBER_RING_GRAB      24      // оттянул на столько за орбиту -- глиф сорван
#define CYBER_RING_DELAY     2       // щелчок короче орбиту не раскрывает
#define CYBER_SELF_RADIUS    17
#define CYBER_CHARGE_TIME    12      // сколько держать над одним местом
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
	hand_color = "#acd850"
	aim = "dir"
/singleton/cyber_script/backdoor
	hand = "hand_needle"
	hand_color = "#e6bc46"
	aim = "device"
/singleton/cyber_script/cryo
	hand = "hand_cryo"
	hand_color = "#a0dce4"
/singleton/cyber_script/veil
	hand = "hand_veil"
	hand_color = "#b072d8"
/singleton/cyber_script/tech
	hand_color = "#6cd8b8"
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
	hand_color = "#86dc7c"

/// Скрипт долетел до тайла T. charged -- глиф был заряжен. TRUE, если сработал.
/singleton/cyber_script/proc/cast(mob/observer/cyberspace/user, turf/T, charged)
	switch (aim)
		if ("self")
			return T == user.loc && user.run_script(src, null, null)
		if ("device")
			return user.cast_on_device(src, T, null, charged)
		if ("dir")
			return user.run_script(src, null, user.cast_dir)
	return user.run_script(src, null, null)

/singleton/cyber_script/breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.cast_on_device(src, T, "soft", charged)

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
	/// null / "press" (зажат аватар) / "drag" (глиф сорван) / "sigil"
	var/grip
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

	/// раскрытая орбита: запись -> image; null -- закрыта
	var/list/ring_glyphs
	/// запись -> что для неё уже нарисовано
	var/list/ring_looks
	var/image/ring_name
	var/ring_named
	var/image/wind_image
	/// аватар крупнее тайла: своя иконка со смещением, орбита шире
	var/big_avatar = FALSE
	/// внутри этого радиуса ЛКМ держит сам аватар
	var/self_radius = CYBER_SELF_RADIUS
	/// ближе этого к аватару глифы не встают
	var/ring_min = CYBER_RING_RADIUS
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
	return lens_to_web((tx - 1) * 32 + text2num(a[length(a)]) - vs[1] * 16, (ty - 1) * 32 + text2num(b[length(b)]) - vs[2] * 16)

/mob/observer/cyberspace/proc/offset_turf(list/off)
	return locate(clamp(x + round(off[1] / 32, 1), 1, world.maxx), clamp(y + round(off[2] / 32, 1), 1, world.maxy), z)

/mob/observer/cyberspace/proc/ring_entries()
	. = list()
	for (var/singleton/cyber_script/S in deck?.loaded())
		if (!S.menu_only)                       // остальным место в меню цели (actions.dm)
			. += S
	. += CYBER_CORD

/// Места глифов: запись -> list(px, py). Мест ровно столько, сколько глифов. Больше CYBER_RING_ONE --
/// два кольца в шахматном порядке: у каждого глифа по-прежнему своё направление от аватара.
/mob/observer/cyberspace/proc/ring_layout(list/entries)
	. = list()
	var/n = length(entries)
	var/twin = n > CYBER_RING_ONE
	var/radius = max(ring_min, round((twin ? n / 2 : n) * CYBER_RING_PITCH / 6.28))
	for (var/i = 1 to n)
		var/r = radius
		if (twin && !(i % 2))
			r += CYBER_RING_PITCH
		else if (twin && i == n)               // нечётный последний: рядом с первым ему тесно
			r += CYBER_RING_PITCH * 1.5
		var/angle = (i - 1) * 360 / n
		.[entries[i]] = list(round(sin(angle) * r), round(cos(angle) * r))

/// До какого расстояния от аватара тянется орбита.
/mob/observer/cyberspace/proc/ring_radius()
	. = ring_min
	var/list/spots = ring_layout(ring_entries())
	for (var/entry in spots)
		var/list/spot = spots[entry]
		. = max(., round(sqrt(spot[1] * spot[1] + spot[2] * spot[2])))

/// Какой глиф орбиты ближе всего к направлению на курсор.
/mob/observer/cyberspace/proc/ring_pick(list/off)
	var/list/entries = ring_entries()
	var/n = length(entries)
	var/angle = 450 - arctan(off[1], off[2])   // по часовой от севера
	return entries[round(angle / (360 / n), 1) % n + 1]

/// Имя глифа без приставки hand_: под ним лежат состояния в cyber_glyphs.dmi и cyber_cast.dmi.
/proc/cyber_glyph_name(entry, charged = FALSE)
	if (entry == CYBER_CORD)
		return "cord"
	var/singleton/cyber_script/S = entry
	return copytext(S.hand, 6)

/// Состояние глифа: в покое, выбранный (active) или остывающий (stage 1..8). Скрипту без своего
/// глифа достаётся безымянный.
/proc/cyber_glyph_state(entry, active = FALSE, charged = FALSE, stage = 0)
	var/static/list/known = icon_states(CYBER_GLYPH_ICON)
	. = cyber_glyph_name(entry, charged)
	if (!(. in known))
		. = "script"
	if (stage)
		return "[.]_[stage]"
	if (active)
		. += "_on"

/proc/cyber_hand_color(entry)
	var/singleton/cyber_script/S = entry
	return istype(S) ? S.hand_color : CYBER_CORD_COLOR


// ---------------------------------------------------------------------------
// Орбита (видит только хозяин). Каждый глиф -- своя картинка: состав деки сменился или глиф
// сорвали -- остальные сами съезжаются или раздвигаются
// ---------------------------------------------------------------------------
/// Орбита раскрывается не сразу: короткий щелчок по себе ничего не рисует.
/mob/observer/cyberspace/proc/open_ring(since)
	if (grip == "press" && grip_since == since && !ring_glyphs && !leaving && !web_suspended)
		draw_ring()

/// Привести орбиту к нынешнему составу. Глиф, у которого ничего не изменилось, не трогаем.
/mob/observer/cyberspace/proc/draw_ring()
	if (!client)
		return
	var/list/entries = ring_entries()
	var/torn = (grip == "drag")
	if (torn)
		entries -= grip_entry                  // он уже в руке: остальные смыкаются
	var/list/spots = ring_layout(entries)
	var/opening = !ring_glyphs
	if (opening)
		ring_glyphs = list()
		ring_looks = list()
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 18))
	for (var/entry in ring_glyphs.Copy())
		if (!(entry in spots))
			drop_ring_glyph(entry, torn && entry == grip_entry)
	var/i = 0
	for (var/entry in spots)
		i++
		var/list/spot = spots[entry]
		var/singleton/cyber_script/S = entry
		// ступени остывания: 0 -- готов, 1..8 -- собирается
		var/left = istype(S) ? script_ready_at(S) - world.time : 0
		var/stage = left > 0 ? clamp(8 - round(8 * left / max(1, S.cooldown)), 1, 8) : 0
		var/chosen = (entry == grip_entry && !torn)
		var/state = cyber_glyph_state(entry, chosen, FALSE, stage)
		var/px = spot[1]
		var/py = spot[2]
		if (chosen)                            // выбранный подаётся наружу; масштаб сломал бы пиксели
			var/reach = sqrt(px * px + py * py)
			px = round(px * (reach + 5) / reach, 1)
			py = round(py * (reach + 5) / reach, 1)
		var/fade = torn ? 120 : 255
		var/look = "[state]|[px]|[py]|[fade]"
		if (ring_looks[entry] == look)
			continue
		var/image/G = ring_glyphs[entry]
		var/time = 2
		if (!G)                                // новый глиф вылетает из аватара, на открытии -- по очереди
			G = image(CYBER_GLYPH_ICON, src, state)
			G.plane = CYBER_PLANE_TEXT         // без свечения: мелкий знак должен быть чётким
			G.layer = CYBER_LAYER_FX + 0.2
			G.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			G.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
			G.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
			G.alpha = 0
			center_on(G, src)
			ring_glyphs[entry] = G
			client.images += G
			time = opening ? min(2 + i * 0.4, 5) : 4
		ring_looks[entry] = look
		// место -- в transform; прерванная анимация продолжается с того места, где застали
		animate(G, icon_state = state, transform = matrix(1, 0, px, 0, 1, py), alpha = fade, time = time, easing = QUAD_EASING | EASE_OUT)
	name_ring(torn ? null : grip_entry)

/// Имя выбранного скрипта -- одна строка под всей орбитой.
/mob/observer/cyberspace/proc/name_ring(entry)
	var/singleton/cyber_script/S = entry
	var/text = istype(S) ? S.name : (entry == CYBER_CORD ? "EXIT" : null)
	if (istype(S) && S.stock_max && !deck?.endless)   // у кода виден остаток
		text += " X[deck?.code[S]]"
	if (!text)
		if (ring_name)
			drop_fx_image(ring_name)
			ring_name = null
		ring_named = null
		return
	if (ring_name && ring_named == entry)
		return
	if (!ring_name)
		ring_name = image(loc = src)
		center_on(ring_name, src)
		ring_name.plane = CYBER_PLANE_TEXT
		ring_name.layer = CYBER_LAYER_FX + 0.3
		ring_name.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		ring_name.appearance_flags = RESET_COLOR | RESET_ALPHA
		client.images += ring_name
	ring_named = entry
	ring_name.color = cyber_hand_color(entry)
	cyber_draw_text(ring_name, text, -(ring_radius() + 7), FALSE)

/// Убрать один глиф: сорванный исчезает сразу, вынутый из деки гаснет на месте.
/mob/observer/cyberspace/proc/drop_ring_glyph(entry, at_once = FALSE)
	var/image/G = ring_glyphs[entry]
	ring_glyphs -= entry
	ring_looks -= entry
	if (at_once || !client)
		drop_fx_image(G)
		return
	animate(G, icon_state = cyber_glyph_state(entry, FALSE, FALSE, entry == CYBER_CORD ? 0 : 1), alpha = 0, time = 4)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 5)

/mob/observer/cyberspace/proc/drop_ring()
	name_ring(null)
	if (!ring_glyphs)
		return
	for (var/entry in ring_glyphs)
		var/image/G = ring_glyphs[entry]
		if (client)
			animate(G, transform = matrix(0.2, 0, 0, 0, 0.2, 0), alpha = 0, time = 2, easing = QUAD_EASING | EASE_IN)
			addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 3)
	ring_glyphs = null
	ring_looks = null


// ---------------------------------------------------------------------------
// Замах: глиф и нить. Одни и те же картинки у хозяина и у всех раннеров рядом
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_windup(entry, px, py, with_thread = TRUE)
	hide_windup()
	wind_image = image(CYBER_GLYPH_ICON, src, cyber_glyph_state(entry, TRUE))
	wind_image.plane = CYBER_PLANE_TEXT
	wind_image.layer = CYBER_LAYER_FX + 0.3
	wind_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	wind_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	wind_image.pixel_x = px
	wind_image.pixel_y = py
	center_on(wind_image, src)
	if (with_thread)
		thread_image = image(CYBER_ICON, src, "thread")
		thread_image.plane = CYBER_PLANE_WEB
		thread_image.layer = CYBER_LAYER_FX + 0.1
		thread_image.color = cyber_hand_color(entry)
		thread_image.alpha = 170
		thread_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		thread_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		thread_image.transform = thread_matrix(px, py)
		center_on(thread_image, src)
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
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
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
	// без animate: между двумя поворотами матрица сминается, и нить отрывается от аватара
	wind_image.pixel_x = off[1]
	wind_image.pixel_y = off[2]
	center_on(wind_image, src)
	if (thread_image)
		thread_image.transform = thread_matrix(off[1], off[2])
	var/turf/T = offset_turf(off)
	if (T != hold_turf)
		hold_turf = T
		hold_since = world.time
		if (grip_charged)
			grip_charged = FALSE
			wind_image.icon_state = cyber_glyph_state(grip_entry, TRUE)
			wind_image.transform = matrix()

/// Глиф зарядился: дрожит.
/mob/observer/cyberspace/proc/charge_windup()
	grip_charged = TRUE
	if (!wind_image)
		return
	wind_image.icon_state = cyber_glyph_state(grip_entry, TRUE, TRUE)
	animate(wind_image, transform = turn(matrix(1.4, 0, 0, 0, 1.4, 0), 4), time = 1, loop = -1)
	animate(transform = turn(matrix(1.25, 0, 0, 0, 1.25, 0), -4), time = 1)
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
	if (grip)                  // отпускание потерялось (кнопку отжали вне окна)
		drop_grip()
	if (d <= self_radius)
		grip = "press"
		grip_entry = null
		addtimer(new Callback(src, PROC_REF(open_ring), grip_since), CYBER_RING_DELAY)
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
	if (!grip || leaving || web_suspended)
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
	var/entry = d > self_radius ? ring_pick(off) : null
	if (entry && d > ring_radius() + CYBER_RING_GRAB)
		tear_off(entry, off)
	else if (entry != grip_entry)
		grip_entry = entry
		draw_ring()

/mob/observer/cyberspace/proc/grip_up(params)
	if (!grip || leaving)
		return FALSE
	var/list/off = cursor_offset(params)
	if (grip == "sigil")
		grip = null
		if (sigil_finish())
			no_click_until = world.time + 2
		return FALSE
	no_click_until = world.time + 2
	if (grip == "press")
		var/entry = grip_entry
		drop_grip()
		if (entry)
			take_in_hand(entry)
		else if (world.time - grip_since < 4 && self_click_matters())
			no_click_until = 0        // на тайле есть что нажать: щелчок достанется ему
		return TRUE
	// drag
	var/entry = grip_entry
	var/charged = grip_charged
	if (!off)
		drop_grip()
		return TRUE
	drop_grip()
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
		show_windup(hand_entry, CYBER_HAND_X, CYBER_HAND_Y, FALSE)

/// Раз в CYBER_TICK: заряд, остывание глифов, новые зрители замаха.
/mob/observer/cyberspace/proc/grip_tick()
	if (web_suspended)
		return
	if (ring_glyphs)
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
	show_windup(S, CYBER_HAND_X, CYBER_HAND_Y, FALSE)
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
	if (web_suspended || grip)
		return
	var/list/order = list(null)
	for (var/singleton/cyber_script/S in ring_entries())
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
	// цифра -- номер глифа на орбите, пустые гнёзда деки не считаются
	var/list/order = ring_entries() - CYBER_CORD
	var/n = (length(key) == 1) ? text2num(key) : null
	if (!n || n > length(order))
		return
	if (hand_entry == order[n])
		put_away()
	else
		take_in_hand(order[n])

/// Короткое слово над аватаром.
/mob/observer/cyberspace/proc/cyber_float_text(text, col)
	if (!client)
		return
	var/image/I = image(loc = src)
	center_on(I, src)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(I, text, 38, FALSE)
	client.images += I
	animate(I, pixel_y = I.pixel_y + 6, time = 6)
	animate(alpha = 0, time = 5)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 12)


// ---------------------------------------------------------------------------
// Бросок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/throw_entry(entry, list/off, charged)
	var/singleton/cyber_script/aimed = entry
	var/turf/T = (istype(aimed) && aimed.aim == "device") ? snap_turf(off) : offset_turf(off)
	if (!T || leaving || web_suspended)
		return
	if (entry == CYBER_CORD)
		throw_cord(T, charged)
		return
	var/singleton/cyber_script/S = entry
	if (!istype(S) || !deck || !(S in deck.loaded()))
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
	var/image/I = image(CYBER_GLYPH_ICON, src.loc, cyber_glyph_state(S, TRUE, charged))
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX + 0.3
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(T) | onlookers(loc))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), flight + 1)
	// знак ныряет в цель
	animate(I, pixel_x = (T.x - x) * 32, pixel_y = (T.y - y) * 32, transform = matrix(0.6, 0, 0, 0, 0.6, 0), time = flight, easing = QUAD_EASING | EASE_IN)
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
	if (worked != CYBER_CAST_PENDING)       // иначе раннер ещё выбирает цель (targets.dm)
		cast_done(S, T, charged, worked)

/mob/observer/cyberspace/proc/cast_done(singleton/cyber_script/S, turf/T, charged, worked)
	if (!worked)
		fizzle_fx(T, S.hand_color)
		return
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
	if (choose_target(A, params))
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
#undef CYBER_RING_PITCH
#undef CYBER_RING_ONE
#undef CYBER_HAND_X
#undef CYBER_HAND_Y
#undef CYBER_RING_DELAY
#undef CYBER_CORD
#undef CYBER_CORD_COLOR
