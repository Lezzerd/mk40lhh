// ---------------------------------------------------------------------------
// КОНСОЛЬ РАННЕРА. Заменяет чат: клавиша T (Say) открывает строку команды.
// Скрипты деки запускаются только отсюда (панели скриптов больше нет).
//
// Встроенные команды: help, scan, connect <NID>, open <NID>, lift up|down,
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
	/// последние строки консоли (уже в HTML)
	var/list/console_log = list()
	var/obj/screen/cyber_text/console/hud_console
	/// obj -> до какого времени раннер помнит NID устройства
	var/list/known = list()
	/// что делает текущая фоновая задача: "proxy" / "breach"
	var/job_kind


// ---------------------------------------------------------------------------
// Ввод
// ---------------------------------------------------------------------------
// T (Say) у раннера открывает консоль вместо чата.
/mob/observer/cyberspace/say_wrapper()
	open_console()

/mob/observer/cyberspace/verb/web_console()
	set name = "Console"
	set category = "Web"
	open_console()

/mob/observer/cyberspace/proc/open_console()
	if (leaving || !client)
		return
	var/cmd = input(src, "Type HELP for the command list.", "WEB://[uppertext(ckey)]") as null | text
	if (!cmd || leaving || QDELETED(src))
		return
	run_command(cmd)


/// Вывод в консоль: в экранную панель и (копией) в чат.
/mob/observer/cyberspace/proc/console_print(text, col = "#9ff3ff")
	console_log += cyber_mt(text, col)
	while (length(console_log) > CYBER_CONSOLE_LINES)
		console_log.Cut(1, 2)
	if (hud_console)
		hud_console.maptext = jointext(console_log, "<br>")
	to_chat(src, "<span style='font-family: monospace; color: [col];'>[text]</span>")

/mob/observer/cyberspace/proc/console_error(text)
	console_print("!! [text]", CYBER_COLOR_BREACHED)
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 15))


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
	console_print("&gt; [html_encode(raw)]", "#ffffff")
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
		if ("lift")
			console_lift(length(args_list) ? lowertext(args_list[1]) : null)
		if ("say")
			if (!length(args_list))
				console_error("Usage: say <text>")
				return
			say(copytext_char(raw, 5))
		if ("stop")
			stop_device_session()
		if ("status")
			for (var/line in status_lines())
				console_print(line)
		if ("clear", "cls")
			console_log.Cut()
			if (hud_console)
				hud_console.maptext = null
		if ("exit", "jackout", "logout", "quit")
			request_exit()
		if ("emergency")
			emergency_exit()
		else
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
	console_print("BUILT-IN: scan | connect &lt;NID&gt; | open &lt;NID&gt; | lift up/down | say &lt;text&gt; | stop | status | clear | exit | emergency")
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
// Панель консоли на экране (вместо кнопок скриптов)
// ---------------------------------------------------------------------------
/obj/screen/cyber_text/console
	screen_loc = "WEST+1,SOUTH+1"
	maptext_width = 420
	maptext_height = 112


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
