// ---------------------------------------------------------------------------
// КОНСОЛЬ РАННЕРА. Заменяет чат: клавиша T (Say) открывает строку команды.
// Скрипты деки запускаются только отсюда (панели скриптов больше нет).
//
// Встроенные команды: help, scan, connect <NID>, open <NID>, access, lift up|down,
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
/mob/observer/cyberspace/proc/console_print(text, col = "#9ff3ff", kind)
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
/obj/screen/cyber_console_part
	name = ""
	icon = null
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR

/// Полупрозрачная тёмная подложка, тайлится на всю панель.
/proc/cyber_console_bg_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		I.DrawBox(rgb(2, 10, 16, 175), 1, 1, 32, 32)
		for (var/y = 2 to 32 step 3)
			I.DrawBox(rgb(0, 229, 255, 10), 1, y, 32, y)
		cached = I
	return cached

/// Акцент слева: две полосы -- яркая и тусклая.
/proc/cyber_console_edge_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		I.DrawBox(rgb(255, 47, 160, 230), 1, 1, 2, 32)
		I.DrawBox(rgb(0, 229, 255, 90), 4, 1, 4, 32)
		cached = I
	return cached

/// Верхняя кромка: тонкая линия с разрывами.
/proc/cyber_console_top_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		I.DrawBox(rgb(0, 229, 255, 160), 1, 32, 20, 32)
		I.DrawBox(rgb(0, 229, 255, 60), 24, 32, 28, 32)
		cached = I
	return cached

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
		var/obj/screen/cyber_console_part/bg = new
		bg.icon = cyber_console_bg_icon()
		bg.screen_loc = "WEST+1,SOUTH+1 to WEST+13,SOUTH+3"
		var/obj/screen/cyber_console_part/edge = new
		edge.icon = cyber_console_edge_icon()
		edge.screen_loc = "WEST+1,SOUTH+1 to WEST+1,SOUTH+3"
		edge.layer = HUD_BASE_LAYER + 0.1
		var/obj/screen/cyber_console_part/top = new
		top.icon = cyber_console_top_icon()
		top.screen_loc = "WEST+1,SOUTH+3 to WEST+13,SOUTH+3"
		top.layer = HUD_BASE_LAYER + 0.1
		hud_console_text = new
		hud_console = list(bg, edge, top, hud_console_text)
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
		hud_console_text.maptext = "[cyber_mt("WEB://[uppertext(ckey)] :: TTY0", "#ff2fa0", 6)]<br>[jointext(lines, "<br>")]"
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
	console_print(html_encode(raw), "#ffffff", "cmd")
	command_flash()
	sound_to(src, sound(pick('sound/machines/keyboard/keystroke1.ogg', 'sound/machines/keyboard/keystroke2.ogg', 'sound/machines/keyboard/keystroke3.ogg'), volume = 20))

	// сначала -- команды установленных скриптов
	if (deck)
		for (var/singleton/cyber_script/S in deck.scripts)
			if (S.command == cmd)
				S.console(src, args_list)
				return

	switch (cmd)
		if ("help", "?")
			console_help()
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
				console_error("No live link to [web.nid_of(O)]. CONNECT first.")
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
				console_error("The [uppertext(cmd)] script is not loaded in your deck.")
			else
				console_error("Unknown command '[cmd]'. Type HELP.")


/mob/observer/cyberspace/proc/is_script_command(cmd)
	for (var/path in subtypesof(/singleton/cyber_script))
		var/singleton/cyber_script/S = GET_SINGLETON(path)
		if (S.command == cmd)
			return TRUE
	return FALSE


/mob/observer/cyberspace/proc/console_help()
	console_print("BUILT-IN: scan | connect &lt;NID&gt; | open &lt;NID&gt; | access | lift up/down | say &lt;text&gt; | stop | status | clear | exit | emergency")
	if (!deck)
		return
	var/list/parts = list()
	for (var/singleton/cyber_script/S in deck.scripts)
		parts += S.usage
	console_print("SCRIPTS: [length(parts) ? jointext(parts, " | ") : "none loaded"]")


/// Список известных устройств рядом.
/mob/observer/cyberspace/proc/console_scan()
	var/count = 0
	for (var/obj/O in known)
		if (!knows(O) || O.z != z || get_dist(src, O) > CYBER_NODE_VIEW)
			continue
		var/singleton/cyber_node/N = web.node_for(O)
		if (!N)
			continue
		var/list/flags = list()
		if (linked[O] > world.time)
			flags += "LINKED"
		if (web.proxy_on(O))
			flags += "PROXY"
		else if (N.proxy_host)
			flags += web.is_breached(O) ? "FIREWALL DOWN" : "FIREWALL"
		if (web.proxy_covering(O))
			flags += "IN REACH"
		if (N.is_dead(O))
			flags += "DARK"
		console_print("[web.nid_of(O)]  [uppertext(N.name)]  [get_dist(src, O)]m [dir2text(get_dir(src, O))][length(flags) ? "  [jointext(flags, " ")]" : ""]")
		count++
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core && F.core.z == z && get_dist(src, F.core) <= CYBER_NODE_VIEW * 2)
			console_print("[F.dept]-CORE  [F.name]  [get_dist(src, F.core)]m [dir2text(get_dir(src, F.core))]  [F.contains(src) ? "INSIDE" : "BLACK ICE PERIMETER"]", F.color)
			count++
	if (!count)
		console_print("No known devices nearby. PING to discover some.")


/// Разобрать NID из аргумента index; null (с сообщением), если не найден.
/mob/observer/cyberspace/proc/console_target(list/args_list, index)
	if (length(args_list) < index)
		console_error("Missing NID.")
		return null
	var/id = uppertext(args_list[index])
	for (var/obj/O in known)
		if (knows(O) && O.z == z && uppertext(web.nid_of(O)) == id)
			return O
	console_error("Unknown NID '[id]'. PING to discover devices, SCAN to list them.")
	return null


/mob/observer/cyberspace/proc/knows(obj/O)
	return !QDELETED(O) && isturf(O.loc) && known[O] > world.time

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
		console_error("No lift here. Stand on or next to one.")
		return
	use_lift(pad, direction)


// ---------------------------------------------------------------------------
// Запуск скрипта (общий путь для всех команд скриптов)
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/proc/get_script(path)
	var/singleton/cyber_script/S = GET_SINGLETON(path)
	return (S in scripts) ? S : null

/mob/observer/cyberspace/proc/script_ready_at(singleton/cyber_script/S)
	return cooldowns["[S.type]"] || 0

/mob/observer/cyberspace/proc/run_script(singleton/cyber_script/S, atom/target, mode)
	if (web_suspended)
		console_error("Stop the device session first.")
		return FALSE
	if (!deck || !(S in deck.scripts))
		console_error("The [S.name] script is not loaded in your deck.")
		return FALSE
	var/ready = script_ready_at(S)
	if (ready > world.time)
		console_error("[S.name] is still recompiling ([round((ready - world.time) / 10, 0.1)]s).")
		return FALSE
	var/denial = S.can_use(src, target, mode)
	if (denial)
		console_error(denial)
		return FALSE
	if (deck.heat + S.heat > deck.max_heat)
		console_error("The deck is overheating. Wait for it to cool.")
		return FALSE
	deck.heat += S.heat
	cooldowns["[S.type]"] = world.time + S.cooldown
	S.use(src, target, mode)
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
