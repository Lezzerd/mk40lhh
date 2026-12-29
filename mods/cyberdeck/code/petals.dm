// ---------------------------------------------------------------------------
// ЛЕПЕСТКИ: выбор действия прямо на предмете вместо окна. Держатель -- клиентская
// картинка на цели, в её vis_contents лежат обычные экранные кнопки, поэтому видит и
// нажимает их только хозяин (тот же приём, что у радиального меню ядра).
//
// Здесь же всё, что раннер трогает в Сети руками: узлы, лифты, ядра, шифр военного
// сегмента, дискеты, мины, обрывки исходников -- и шнур возврата из машин.
// ---------------------------------------------------------------------------
#define CYBER_PETAL_LIFE  (8 SECONDS)

/obj/screen/cyber_petal
	name = ""
	icon = CYBER_ICON
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER
	mouse_opacity = 2
	maptext_width = 96
	maptext_x = -32
	maptext_y = -12
	var/mob/user
	var/payload
	var/datum/callback/on_click
	/// цифра шифра (1..CYBER_DIAL_MAX); 0 -- обычный лепесток
	var/digit = 0
	/// цифры, которых в шифре нет (ROSETTA): диск их перескакивает
	var/list/skip

/obj/screen/cyber_petal/Destroy()
	user = null
	payload = null
	on_click = null
	return ..()

/obj/screen/cyber_petal/Click(location, control, params)
	if (usr != user)
		return TRUE
	if (digit)
		spin(1)
	else if (on_click)
		invoke_async(on_click, payload, params2list(params))
	return TRUE

/obj/screen/cyber_petal/MouseEntered(location, control, params)
	animate(src, transform = matrix(1.25, 0, 0, 0, 1.25, 0), time = 1)

/obj/screen/cyber_petal/MouseExited(location, control, params)
	animate(src, transform = matrix(), time = 1)

/obj/screen/cyber_petal/proc/spin(step)
	for (var/i = 1 to CYBER_DIAL_MAX)
		digit = (digit - 1 + step + CYBER_DIAL_MAX) % CYBER_DIAL_MAX + 1
		if (!(digit in skip))
			break
	icon_state = "[digit]"
	if (user)
		sound_to(user, sound('sound/machines/click.ogg', volume = 25))

/obj/screen/cyber_petal/proc/fly_to(px, py, delay = 0)
	alpha = 0
	pixel_x = round(px / 3)
	pixel_y = round(py / 3)
	animate(src, alpha = 0, time = delay)
	animate(pixel_x = px, pixel_y = py, alpha = 255, time = 3, easing = BACK_EASING | EASE_OUT)


/mob/observer/cyberspace
	var/image/petal_holder
	var/list/petals = list()
	var/atom/petal_anchor
	var/petals_until = 0

/mob/observer/cyberspace/proc/close_petals()
	if (client && petal_holder)
		client.images -= petal_holder
	if (petal_holder)
		petal_holder.vis_contents.Cut()
	petal_holder = null
	petal_anchor = null
	QDEL_NULL_LIST(petals)
	petals = list()

/mob/observer/cyberspace/proc/begin_petals(atom/at)
	close_petals()
	if (!client || !at)
		return FALSE
	petal_anchor = at
	petals_until = world.time + CYBER_PETAL_LIFE
	petal_holder = image(loc = at)
	petal_holder.plane = HUD_PLANE
	petal_holder.layer = HUD_ABOVE_ITEM_LAYER
	petal_holder.appearance_flags = KEEP_APART | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	client.images += petal_holder
	return TRUE

/mob/observer/cyberspace/proc/add_petal(state, col, payload, datum/callback/cb, px, py, label)
	var/obj/screen/cyber_petal/P = new
	P.user = src
	P.icon_state = state
	P.color = col
	P.payload = payload
	P.on_click = cb
	if (label)
		P.maptext = "<center>[cyber_mt(label, col, 6)]</center>"
		if (py > 20)
			P.maptext_y = 27   // верхний лепесток: подпись над ним, снизу уже подпись узла
	petals += P
	petal_holder.vis_contents += P
	P.fly_to(px, py, length(petals) / 2)
	return P

/// options: "действие" -> состояние иконки. cb получает выбранное действие.
/mob/observer/cyberspace/proc/open_petals(atom/at, list/options, col, datum/callback/cb, labels = FALSE)
	if (!length(options) || !begin_petals(at))
		return
	var/n = length(options)
	var/radius = 34 + max(0, n - 5) * (labels ? 12 : 7)
	for (var/i = 1 to n)
		var/angle = (i - 1) * 360 / n
		var/key = options[i]
		add_petal(options[key], col, key, cb, round(sin(angle) * radius), round(cos(angle) * radius), labels ? uppertext(key) : null)
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 20))

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !petal_anchor)
		return
	if (world.time > petals_until || web_suspended || QDELETED(petal_anchor) || get_z(petal_anchor) != z || get_dist(src, get_turf(petal_anchor)) > CYBER_NODE_VIEW)
		close_petals()

/mob/observer/cyberspace/suspend_web()
	close_petals()
	return ..()

/mob/observer/cyberspace/teardown_view()
	close_petals()
	return ..()


// ---------------------------------------------------------------------------
// Узлы
// ---------------------------------------------------------------------------
/// Частые действия узла: то же, что умеет бэкдор, но по живому соединению.
/singleton/cyber_node/proc/petal_options(obj/O)
	return backdoor_options(O)

// Ослепить камеру и погасить консоль может только BACKDOOR.
/singleton/cyber_node/optic/petal_options(obj/O)
	return null

/singleton/cyber_node/terminal/petal_options(obj/O)
	return null

/mob/observer/cyberspace/click_node(obj/O, list/mods)
	if (device_kind == "intercom" && device_target == O)
		stop_device_session()
		return
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || mods["ctrl"] || mods["alt"] || !can_reach(O))
		return ..()
	if (!node_permitted(O))
		return
	var/list/options = node_petals(O, N)
	if (length(options) < 2)
		return ..()
	linked[O] = max(linked[O], world.time + 150)
	open_petals(cyber_anchor(O), options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(petal_act), O))

/mob/observer/cyberspace/proc/node_petals(obj/O, singleton/cyber_node/N)
	. = list("Dive" = "petal_dive")
	var/list/acts = N.petal_options(O)
	for (var/key in acts)
		.[key] = acts[key]
	if (istype(O, /obj/machinery/computer) || istype(O, /obj/item/modular_computer))
		.["Infect"] = "petal_infect"

/mob/observer/cyberspace/proc/petal_act(obj/O, action)
	close_petals()
	if (leaving || QDELETED(O) || !node_permitted(O))
		return
	var/singleton/cyber_node/N = web.node_for(O)
	switch (action)
		if ("Dive")
			N.interact(src, O)
			return
		if ("Infect")
			install_bot(O)
			return
	if (!(action in N.petal_options(O)))
		return
	if (deck.heat + 2 > deck.max_heat)
		fizzle_fx(get_turf(O), CYBER_COLOR_LINKED)
		return
	deck.heat += 2
	cyber_ring(get_turf(O), CYBER_COLOR_LINKED, 2, 5)
	sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	N.backdoor_act(O, action, src)
	cyber_log("used \the [O] from cyberspace: [action].", src, get_turf(O))


// ---------------------------------------------------------------------------
// Лифт
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/use_lift(turf/T, direction)
	var/list/links = web.elevator_links(T)
	if (!direction && links && links["up"] && links["down"] && get_dist(src, T) <= 1)
		open_petals(T, list("up" = "petal_up", "down" = "petal_down"), CYBER_COLOR_PAD, new Callback(src, PROC_REF(lift_petal), T))
		return
	return ..()

/mob/observer/cyberspace/proc/lift_petal(turf/T, direction)
	close_petals()
	if (!leaving && client)
		use_lift(T, direction)


// ---------------------------------------------------------------------------
// Ядра, мины, обрывки
// ---------------------------------------------------------------------------
/// TRUE -- щелчок пришёлся на что-то из обстановки Веба.
/mob/observer/cyberspace/proc/click_scenery(atom/A, params)
	if (!client || leaving || web_suspended || !A)
		return FALSE
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z || mods["shift"] || mods["ctrl"] || mods["alt"])
		return FALSE
	if (petal_anchor && get_turf(petal_anchor) == T)
		close_petals()
		return TRUE
	var/datum/cyber_fortress/military/M = web.milbase
	if (M && M.core && M.core.z == z && get_dist(T, M.core) <= (M.unlocked ? 1 : 0))
		var/index = M.unlocked ? floppy_at(M, params) : 0
		if (index)
			console_take(index)
			return TRUE
		if (T == M.core)
			click_milcore(M)
			return TRUE
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core == T)
			click_core(F)
			return TRUE
	var/datum/cyber_defense/D = web.defense_at(T)
	if (D && D.visible_to(src))
		if (istype(D, /datum/cyber_defense/decoy))
			console_access()
			return TRUE
		if (istype(D, /datum/cyber_defense/mine) && get_dist(src, T) <= 1)
			console_defuse()
			return TRUE
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot == T)
			console_grab()
			return TRUE
	return FALSE

/mob/observer/cyberspace/proc/click_core(datum/cyber_fortress/F)
	if (get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return
	if (!sysop && (root_fortress != F || world.time > root_until))
		console_access()
		if (root_fortress != F)
			return
	var/list/options = list()
	for (var/singleton/cyber_root_op/O in F.ops())
		if (!core_key() || (!O.sabotage && !O.hacker_only))
			options[O.id] = O.sabotage ? "petal_op_bad" : "petal_op"
	open_petals(F.core, options, F.color, new Callback(src, PROC_REF(core_petal), F), TRUE)

/mob/observer/cyberspace/proc/core_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (!leaving)
		console_run(sysop ? list(id, F.dept) : list(id))


// ---------------------------------------------------------------------------
// Военное ядро: кольца шифра, затем дискеты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/click_milcore(datum/cyber_fortress/military/M)
	if (!M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		return
	if (M.unlocked)
		console_access()
		return
	open_dial(M)

/// Вращающиеся цифры (щелчок или колесо) и ключ, который их проверяет. known -- уже известные (0 -- нет),
/// absent -- цифры, которых в шифре нет, digits -- прошлая попытка: над диском загорятся огоньки ответа.
/mob/observer/cyberspace/proc/draw_dial(turf/at, list/code, list/known, list/absent, list/digits, col, datum/callback/cb)
	if (!begin_petals(at))
		return
	petals_until = world.time + 60 SECONDS
	var/n = length(code)
	for (var/i = 1 to n)
		var/value = known[i] || (digits ? digits[i] : 1)
		var/obj/screen/cyber_petal/P = add_petal("[value]", known[i] ? CYBER_COLOR_LINKED : col, i, null, round((i - (n + 1) / 2) * 20) + 10, 40)
		P.icon = cyber_font_icon()
		P.digit = value
		P.skip = absent
		if (value in absent)
			P.spin(1)
	add_petal("hand_key", "#ffffff", null, cb, 0, -30)
	if (digits)
		// зелёные -- цифра на месте, остальные -- не на месте
		var/list/score = code_score(code, digits)
		var/total = score[1] + score[2]
		for (var/i = 1 to total)
			var/image/P = image(CYBER_ICON, "mote")
			P.color = (i <= score[1]) ? CYBER_COLOR_LINKED : col
			P.pixel_x = round((i - (total + 1) / 2) * 14)
			P.pixel_y = 62
			P.transform = matrix(2, 0, 0, 0, 2, 0)
			petal_holder.overlays += P

/mob/observer/cyberspace/proc/open_dial(datum/cyber_fortress/military/M, list/digits)
	draw_dial(M.core, M.code, M.known, M.absent, digits, "#e6bc46", new Callback(src, PROC_REF(dial_try), M))

/mob/observer/cyberspace/proc/dial_digits()
	. = list()
	for (var/obj/screen/cyber_petal/P in petals)
		if (P.digit)
			. += P.digit

/// list(на месте, не на месте)
/proc/code_score(list/code, list/digits)
	var/locked = 0
	var/common = 0
	for (var/i = 1 to length(code))
		if (digits[i] == code[i])
			locked++
	for (var/n = 1 to CYBER_DIAL_MAX)
		var/a = 0
		var/b = 0
		for (var/i = 1 to length(code))
			a += (digits[i] == n)
			b += (code[i] == n)
		common += min(a, b)
	return list(locked, common - locked)

/mob/observer/cyberspace/proc/dial_try(datum/cyber_fortress/military/M)
	var/list/digits = dial_digits()
	close_petals()
	if (leaving || M != web.milbase || length(digits) != length(M.code))
		return
	console_crack(jointext(digits, ""))
	if (web.milbase == M && !M.unlocked && !M.collapsed && !leaving)
		open_dial(M, digits)

/// Номер дискеты под курсором (висят в ряд под ядром, картинка ядра слегка дышит).
/mob/observer/cyberspace/proc/floppy_at(datum/cyber_fortress/military/M, params)
	var/list/off = cursor_offset(params)
	if (!off || !length(M.files))
		return 0
	var/px = off[1] - (M.core.x - x) * 32
	var/py = off[2] - (M.core.y - y) * 32
	if (py > -12 || py < -42)
		return 0
	var/n = length(M.files)
	var/i = round(px / 23 + (n + 1) / 2, 1)
	return (i >= 1 && i <= n) ? i : 0


// ---------------------------------------------------------------------------
// Портал: вернулся, замер на нём -- и Сеть отпускает
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/portal_armed = FALSE
	var/portal_since = 0

/mob/observer/cyberspace/proc/portal_tick()
	if (sysop || !entry_turf || web_suspended)
		return
	if (loc != entry_turf)
		portal_since = 0
		if (z != entry_turf.z || get_dist(src, entry_turf) > 1)
			portal_armed = TRUE
		return
	if (!portal_armed || grip || hand_entry || hijack_target || job_target)
		portal_since = 0
		return
	if (!portal_since)
		portal_since = world.time
	cyber_ring(entry_turf, CYBER_COLOR_ENTRY, 3, 5)
	data_stream_fx(entry_turf, CYBER_COLOR_ENTRY, 3)
	if (world.time - portal_since >= 2 SECONDS)
		request_exit()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src))
		portal_tick()


// ---------------------------------------------------------------------------
// Бот: колесо выбирает фразу, щелчок по значку у него над головой её произносит
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/phrase_index = 1

/mob/observer/cyberspace/proc/cycle_phrase(step)
	var/mob/living/bot/B = puppet
	if (!istype(B) || !hud_speak)
		return
	var/list/phrases = B.cyber_phrases()
	phrase_index = (phrase_index - 1 - step + length(phrases)) % length(phrases) + 1
	hud_speak.maptext = "<center>[cyber_mt(phrases[phrase_index], "#dc6cc0", 7)]</center>"

#undef CYBER_PETAL_LIFE
