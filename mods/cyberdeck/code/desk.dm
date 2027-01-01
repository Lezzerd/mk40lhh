// ---------------------------------------------------------------------------
// ВЗЛОМ С ТЕРМИНАЛА. Ни деки, ни нейропорта, ни погружения: любой человек, который умеет обращаться с компьютером,
// открывает терминал NTOS и набирает "rsh". Дальше терминал -- сырая оболочка сети, пока не набрать "exit".
//
//   ping                     отозваться всей технике отсека; с двери слышно обе стороны;
//   scan                     список того, что отозвалось;
//   breach <NID>             подобрать пароль к APC, консоли или КПК; удачно -- его зона твоя (APC: отсек, консоль: радиус);
//   use <NID> [действие]     управлять устройством в своей зоне; без действия -- список;
//   jump <NID> | home        говорить с сетью от имени устройства, которое уже держишь;
//   say, stop                речь через интерком, конец просмотра камеры или прослушки;
//   status, clear, exit.
//
// Кода, протоколов, бэкдоров, имплантов и всего, что живёт в Сети, здесь нет и не будет: это дело раннера.
// Подбор долгий и ненадёжный, и то и другое решает навык компьютеров. Двери отделов (MUTEX) с терминала не открыть:
// чужой отдел ломают с компьютера, который стоит внутри него.
//
// С раннером это складывается: файрвол и прокси общие, один пробил -- другой пользуется.
//
// ОТВЕТ СЕТИ. Шум копит заметность. На 60 компьютер искрит, пищит и попадает в журнал IDS, на 100 его выключают, а адрес
// закрывают на CYBER_RSH_BAN. Антивирус в отсеке с компьютером делает то же. TRACE и NETSTAT показывают, где он стоит,
// в журналах взломанных консолей остаётся его адрес.
//
// Внутри это аватар без клиента и без деки (deck == null), который стоит на самом компьютере. В web.runners его нет.
// ---------------------------------------------------------------------------
#define CYBER_RSH_BETRAY    60
#define CYBER_RSH_GAP       (10 SECONDS)
#define CYBER_RSH_BAN       (5 MINUTES)
#define CYBER_RSH_LINES     120
#define CYBER_RSH_TRACE     14
#define CYBER_RSH_LINK      (2 MINUTES)
#define CYBER_RSH_PING      (8 SECONDS)
#define CYBER_RSH_ACT       (2 SECONDS)      // пауза между действиями

/singleton/cyber_web
	var/list/desks = list()
	/// "\ref компьютера" -> до какого времени его адрес закрыт
	var/list/banned = list()

/mob/living/carbon/human
	/// открытая оболочка сети
	var/mob/observer/cyberspace/desk/cyber_desk

/// Своё место: зона вокруг компьютера, за которым сидят. В лимит прокси не входит и не истекает.
/datum/cyber_proxy
	var/pinned = FALSE

/datum/cyber_proxy/local
	pinned = TRUE

/// Что останется в журнале взломанной консоли.
/mob/observer/cyberspace/proc/proxy_log_line()
	return "relay service installed by a remote session, user: [ckey]"

/mob/observer/cyberspace/desk/proxy_log_line()
	return "raw shell opened, source: [web.nid_of(host())], [cyber_area_name(host())]"


// ---------------------------------------------------------------------------
// Терминал
// ---------------------------------------------------------------------------
/datum/terminal
	var/mob/observer/cyberspace/desk/cyber_desk
	/// идёт разбор команды: окно перерисует сам терминал
	var/cyber_busy = FALSE

/datum/terminal_command/rsh
	name = "rsh"
	man_entry = list(
		"Format: rsh",
		"Opens a raw shell on the local network segment.",
		"Verbs: ping, scan, breach, use, jump, say, stop, status, clear, exit.",
		"NOTICE: Unsigned sessions are a violation of network policy."
	)
	pattern = "^rsh$"

/datum/terminal_command/rsh/proper_input_entered(text, mob/living/carbon/human/user, datum/terminal/terminal)
	if (!istype(user))
		return "[name]: Error; no operator."
	if (user.cyber_desk)
		return "[name]: Error; another shell is open."
	var/obj/host = terminal.computer.get_physical_host()
	if (!terminal.computer.get_ntnet_status() || !istype(host) || !get_turf(host))
		return network_error()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.banned["\ref[host]"] > world.time)
		return "[name]: Error; this address is quarantined."
	var/mob/observer/cyberspace/desk/S = new (get_turf(host))
	S.begin_desk(user, terminal)
	return list()

/datum/terminal/Destroy()
	var/mob/observer/cyberspace/desk/S = cyber_desk
	cyber_desk = null
	if (S)
		S.terminal = null
		S.jack_out(CYBER_EXIT_NORMAL)
	return ..()

/datum/terminal/parse(text, mob/user)
	if (!cyber_desk)
		return ..()
	if (user != cyber_desk.body)
		return "ACCESS DENIED"
	cyber_busy = TRUE
	cyber_desk.run_command(html_decode(text))
	cyber_busy = FALSE
	return list()

/// Пока открыта оболочка, строки приходят и сами: их дописывает скрипт, не трогая набранное.
/datum/terminal/update_content()
	if (!cyber_desk)
		return ..()
	panel.set_content({"<div id='shell'>[jointext(history, "<br>")]</div>
<form action='byond://'><input type='hidden' name='src' value='\ref[src]'>
# <input type='text' size='60' name='input' autocomplete='off' autofocus><input type='submit' value='Enter'></form>
<script>
function shellLine(t) {
	var d = document.createElement('div');
	d.innerHTML = t;
	document.getElementById('shell').appendChild(d);
	window.scrollTo(0, document.body.scrollHeight);
}
window.scrollTo(0, document.body.scrollHeight);
</script>"})

/datum/terminal/proc/cyber_line(text)
	history += text
	if (length(history) > CYBER_RSH_LINES)
		history.Cut(1, length(history) - CYBER_RSH_LINES + 1)
	if (panel && !cyber_busy)
		send_output(panel.user, list2params(list(text)), "[panel.window_id].browser:shellLine")

/datum/terminal/proc/cyber_redraw()
	if (panel && !cyber_busy && !QDELETED(src))
		update_content()
		panel.update()


// ---------------------------------------------------------------------------
// Сеанс
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk
	name = "terminal session"
	alpha = 0
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/datum/terminal/terminal
	/// устройство, на которое перескочили; null -- сам компьютер
	var/obj/perch
	var/betrayed = FALSE
	var/next_betray = 0
	var/next_ping = 0
	var/next_act = 0

/mob/observer/cyberspace/desk/proc/begin_desk(mob/living/carbon/human/H, datum/terminal/term)
	body = H
	terminal = term
	real_name = "[H.real_name]/[H.ckey] (terminal)"
	SetName(real_name)
	entry_turf = loc
	allowed_z = GetConnectedZlevels(z)
	term.history_max_length = CYBER_RSH_LINES
	term.cyber_desk = src
	H.cyber_desk = src
	web.desks += src
	var/obj/O = host()
	cyber_log("opened a raw shell on \the [O].", src, loc)
	console_print("[web.nid_of(O)] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)
	if (!web.proxy_on(O))
		var/datum/cyber_proxy/local/P = new (O, src)
		P.expire = INFINITY
		web.add_proxy(P)
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)

/mob/observer/cyberspace/desk/proc/host()
	return terminal?.computer?.get_physical_host()

/mob/observer/cyberspace/desk/Destroy()
	leave()
	perch = null
	return ..()

/// Конец сеанса без удаления: его зовут и выход, и Destroy().
/mob/observer/cyberspace/desk/proc/leave()
	if (leaving)
		return FALSE
	stop_device_session(TRUE)
	leaving = TRUE
	abort_job()
	web.desks -= src
	web.unregister_runner(src)               // всё, что было взломано, отпускает
	if (body?.cyber_desk == src)
		body.cyber_desk = null
	var/datum/terminal/T = terminal
	terminal = null
	if (T)
		T.cyber_desk = null
		T.cyber_redraw()
	return TRUE

/mob/observer/cyberspace/desk/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (leaving)
		return
	console_print(reason || "SHELL CLOSED.", mode == CYBER_EXIT_FORCED ? CYBER_COLOR_BREACHED : CYBER_COLOR_DEAD)
	var/datum/extension/interactive/ntos/os = terminal?.computer
	var/obj/O = host()
	leave()
	if (mode == CYBER_EXIT_FORCED && O)
		web.banned["\ref[O]"] = world.time + CYBER_RSH_BAN
		cyber_sparks(O, 5)
		O.visible_message(SPAN_DANGER("\The [O] spits sparks, and its screen goes black!"))
		if (os?.on)
			os.system_shutdown()
	qdel(src)

/mob/observer/cyberspace/desk/request_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/desk/emergency_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/desk/operator_mob()
	return body

/mob/observer/cyberspace/desk/anchor_turf()
	return get_turf(host())

/mob/observer/cyberspace/desk/tick()
	if (leaving || QDELETED(src))
		return
	var/obj/O = host()
	var/turf/home = get_turf(O)
	if (QDELETED(body) || !body.client || !home)
		jack_out()
		return
	if (!terminal.computer.get_ntnet_status())
		jack_out(CYBER_EXIT_NORMAL, "NO CARRIER.")
		return
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	session_end = world.time + CYBER_SESSION_LIMIT
	remember_device(O)
	for (var/datum/cyber_proxy/P in web.proxies.Copy())      // Сеть сама их чистит, только пока в ней есть раннеры
		if (P.owner != src || (P.expire >= world.time && !QDELETED(P.target)))
			continue
		if (!QDELETED(P.target))
			console_print("[web.nid_of(P.target)]: the password has been rotated.", CYBER_COLOR_DEAD)
		web.remove_proxy(P)
	if (perch)
		if (QDELETED(perch) || get_z(perch) != z || !holds(perch))
			console_error("The relay is gone. HOME.")
			perch = null
		else
			remember_device(perch)
			if (can_reach(perch))
				linked[perch] = max(linked[perch], world.time + 150)
	var/turf/spot = perch ? get_turf(perch) : home
	if (loc != spot)                         // компьютер носят с собой, взломанный КПК -- тоже
		forceMove(spot)
	entry_turf = home
	expire_links()
	process_job()
	check_device_session()
	forget_stale_devices()
	watchdog()

/// Прятаться сеансу негде: весь его шум идёт с одного адреса.
/mob/observer/cyberspace/desk/proc/watchdog()
	if (leaving)
		return
	notice = max(0, notice - 0.25)
	if (notice >= 100)
		jack_out(CYBER_EXIT_FORCED, "WATCHDOG: ADDRESS QUARANTINED.")
		return
	if (notice < CYBER_RSH_BETRAY)
		return
	if (!betrayed)
		betrayed = TRUE
		console_error("WATCHDOG: SOURCE ADDRESS RESOLVED.")
		ntnet_global.add_log_with_ids_check("Unsigned shell traced to this address, [cyber_area_name(host())].", terminal.computer.get_component(PART_NETWORK))
	if (world.time >= next_betray)
		next_betray = world.time + CYBER_RSH_GAP
		cyber_sparks(host(), 2)
		playsound(get_turf(host()), 'sound/machines/triple_beep.ogg', 45, TRUE)

/// Устройство в руках: взломано отсюда или на живой линии.
/mob/observer/cyberspace/desk/proc/holds(obj/O)
	var/datum/cyber_proxy/P = web.proxy_on(O)
	return (P && P.owner == src) || can_reach(O)

/// Линии открывает сама команда use, поэтому и гаснут они молча.
/mob/observer/cyberspace/desk/expire_links()
	for (var/obj/O in linked.Copy())
		if (!QDELETED(O) && linked[O] >= world.time && web.proxy_covering(O))
			continue
		if (device_target == O)
			stop_device_session()
		linked -= O


// ---------------------------------------------------------------------------
// Вывод. Клиента у сеанса нет: всё, что раннер увидел бы в чате и консоли, идёт в терминал.
// ---------------------------------------------------------------------------
/// Сообщение раннеру.
/mob/observer/cyberspace/proc/web_tell(text)
	to_chat(src, text)

/mob/observer/cyberspace/desk/web_tell(text)
	terminal?.cyber_line(text)

/mob/observer/cyberspace/desk/console_print(text, col = "#a0dce4", kind)
	terminal?.cyber_line("<span style='color: [col]; font-family: monospace'>[text]</span>")

/mob/observer/cyberspace/desk/console_error(text)
	console_print("!! [text]", CYBER_COLOR_BREACHED)
	if (body)
		sound_to(body, sound('sound/machines/buzz-two.ogg', volume = 15))

/mob/observer/cyberspace/desk/open_console()
	return

/mob/observer/cyberspace/desk/system_voice(category, force = FALSE)
	return

/mob/observer/cyberspace/desk/status_lines()
	. = list("AT     [perch ? web.nid_of(perch) : "HOME"]  [cyber_area_name(src)]")
	for (var/datum/cyber_proxy/P in web.proxies)
		if (P.owner == src && !P.pinned)
			. += "ROOT   [web.nid_of(P.target)]  [cyber_clock(P.expire - world.time)]"
	if (job_target)
		. += "BREACH [cyber_bar(job_steps, job_total())]"
	if (device_kind)
		. += "[uppertext(device_kind)] SESSION"
	. += "SEEN   [cyber_bar(notice, 100)]"


// ---------------------------------------------------------------------------
// Команды
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/run_command(raw)
	var/list/words = list()
	for (var/w in splittext(raw, " "))
		if (length(w))
			words += w
	if (!length(words) || leaving)
		return
	var/cmd = lowertext(words[1])
	var/list/args_list = words.Copy(2)
	switch (cmd)
		if ("ping")
			do_ping()
		if ("scan", "ls")
			console_scan()
		if ("breach", "crack")
			console_breach(args_list)
		if ("use", "open")
			console_use(args_list)
		if ("jump")
			console_jump(args_list)
		if ("home")
			console_jump()
		if ("say")
			if (device_kind == "intercom")
				say(jointext(args_list, " "))
			else
				console_error("No intercom on the line.")
		if ("stop")
			if (job_target)
				abort_job("Aborted.")
			stop_device_session()
		if ("status")
			for (var/line in status_lines())
				console_print(line)
		if ("clear", "cls")
			terminal.history = list()
		if ("exit", "logout", "quit")
			request_exit()
		else
			console_error("[html_encode(cmd)]: not found.")

/// Весь отсек разом; глаз нет, поэтому отозвавшееся сразу попадает в список. С двери слышно обе стороны.
/mob/observer/cyberspace/desk/do_ping()
	if (world.time < next_ping)
		console_error("The last echo is still coming back.")
		return
	next_ping = world.time + CYBER_RSH_PING
	var/turf/at = loc
	var/list/spots = list(at)
	if (istype(perch, /obj/machinery/door))
		var/list/rooms = list()
		rooms[get_area(at)] = TRUE
		for (var/d in GLOB.cardinal)
			var/turf/T = get_step(at, d)
			var/area/A = get_area(T)
			if (!T || T.density || istype(A, /area/space) || rooms[A])
				continue
			rooms[A] = TRUE
			spots += T
	var/list/found = list()
	for (var/turf/T in spots)
		forceMove(T)
		found |= ping_objects()
		for (var/obj/item/modular_computer/C in GLOB.cyber_handhelds)
			if (!isturf(C.loc) && ping_covers(get_turf(C)))
				found |= C
	forceMove(at)
	for (var/obj/O in found)
		remember_device(O)
		web.reveal(O, world.time, world.time + CYBER_DETECT_TIME)
	for (var/mob/observer/cyberspace/C in web.runners)       // раннеры видят и чужую волну
		C.show_ping_fx(at)
	console_print("PING: [length(found)] device\s answered.")
	expose(6)

/mob/observer/cyberspace/desk/console_scan()
	var/count = 0
	for (var/obj/O in known)
		var/singleton/cyber_node/N = web.node_for(O)
		var/turf/T = get_turf(O)
		if (!N || !T || !knows(O) || T.z != z || get_dist(src, T) > CYBER_NODE_VIEW)
			continue
		var/list/flags = list()
		var/datum/cyber_proxy/P = web.proxy_on(O)
		if (P)
			flags += P.owner == src ? "ROOT" : "TAKEN"
		else if (N.proxy_host)
			flags += web.is_breached(O) ? "OPEN" : "LOCKED"
		if (web.proxy_covering(O))
			flags += "IN REACH"
		if (N.is_dead(O))
			flags += "DARK"
		console_print("[web.nid_of(O)]  [uppertext(N.name)]  [get_dist(src, T)]m [dir2text(get_dir(src, T))]  [jointext(flags, " ")]")
		count++
	if (!count)
		console_print("Nothing answers.")

/mob/observer/cyberspace/desk/proc/console_jump(list/args_list)
	if (!length(args_list) || lowertext(args_list[1]) == "home")
		perch = null
		forceMove(get_turf(host()))
		console_print("HOME.", CYBER_COLOR_LINKED)
		return
	var/obj/O = console_target(args_list, 1)
	if (!O || !(holds(O) || open_line(O)))
		return
	var/turf/T = get_turf(O)
	if (web.gate_shut(T))
		console_error("MUTEX held by [jointext(web.gate_at(T).cyber_gate_owners(), " / ")].")
		return
	perch = O
	forceMove(T)
	console_print("[web.nid_of(O)] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// BREACH: только тихий подбор. Навык решает и срок, и удачу.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/proc/operator_skill()
	return body ? body.get_skill_value(SKILL_COMPUTER) : SKILL_MIN

/mob/observer/cyberspace/desk/job_total()
	return round(CYBER_BREACH_STEPS * (8 - operator_skill()) / 2)      // от 15 секунд у новичка до 7 у мастера

/mob/observer/cyberspace/desk/proc/console_breach(list/args_list)
	var/obj/O = console_target(args_list, 1)
	if (!O)
		return
	var/singleton/cyber_node/N = web.node_for(O)
	var/turf/T = get_turf(O)
	var/datum/cyber_proxy/P = web.proxy_on(O)
	if (!N?.proxy_host)
		console_error("[web.nid_of(O)] has no shell to break into.")
	else if (P)
		console_error(P.owner == src ? "[web.nid_of(O)] is already yours." : "Somebody is already in there.")
	else if (N.is_dead(O) || web.cut_off(T))
		console_error("[web.nid_of(O)]: no signal.")
	else if (get_dist(src, T) > CYBER_PROXY_RANGE)
		console_error("[web.nid_of(O)] is out of range.")
	else if (job_target)
		console_error("Another breach is running.")
	else if (web.is_breached(O))             // файрвол уже кто-то снял
		breach_success(O, N)
	else
		begin_breach(O)

/mob/observer/cyberspace/desk/finish_breach()
	var/obj/O = job_target
	job_target = null
	job_kind = null
	job_steps = 0
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || QDELETED(O) || web.proxy_on(O))
		return
	if (prob(clamp(45 + operator_skill() * 12 - N.security * 8, 10, 95)))
		breach_success(O, N)
		return
	cyber_sparks(O, 3)
	console_error("[web.nid_of(O)]: ACCESS DENIED.")
	expose(15)

/mob/observer/cyberspace/desk/breach_success(obj/O, singleton/cyber_node/N)
	web.set_breached(O, world.time + CYBER_BREACH_TIME)
	web.add_proxy(new /datum/cyber_proxy(O, src))
	remember_device(O)
	expose(8)
	cyber_log("broke into \the [O] from a terminal.", src, get_turf(O))
	console_print("[web.nid_of(O)]: ROOT, [cyber_clock(CYBER_PROXY_TIME)].", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// USE: управление устройствами в своей зоне
// ---------------------------------------------------------------------------
/// Выбор из списка по номеру или началу названия; пустая строка -- ничего.
/proc/cyber_pick_word(list/options, text)
	if (!length(text))
		return null
	var/n = text2num(text)
	if (isnum(n))
		return (n >= 1 && n <= length(options) && n == round(n)) ? options[n] : null
	for (var/key in options)
		if (findtext(key, text) == 1)
			return key

/// Линия к устройству в зоне. FALSE -- отказ уже напечатан.
/mob/observer/cyberspace/desk/proc/open_line(obj/O)
	if (!web.proxy_covering(O))
		console_error("[web.nid_of(O)]: nothing you hold can reach it.")
		return FALSE
	linked[O] = max(linked[O], world.time + CYBER_RSH_LINK)
	return node_permitted(O)

/mob/observer/cyberspace/desk/node_petals(obj/O, singleton/cyber_node/N)
	. = list("Control" = "petal_dive")
	var/list/acts = N.petal_options(O)
	for (var/key in acts)
		.[key] = acts[key]

/mob/observer/cyberspace/desk/petal_act(obj/O, action)
	return

/mob/observer/cyberspace/desk/proc/console_use(list/args_list)
	var/obj/O = console_target(args_list, 1)
	if (!O || !open_line(O))
		return
	var/singleton/cyber_node/N = web.node_for(O)
	var/list/options = node_petals(O, N)
	var/text = jointext(args_list.Copy(2), " ")
	var/action = length(options) == 1 ? options[1] : cyber_pick_word(options, text)
	if (!action)
		for (var/i = 1 to length(options))
			console_print("  [i]. [lowertext(options[i])]")
		return
	if (world.time < next_act)
		console_error("Busy.")
		return
	next_act = world.time + CYBER_RSH_ACT
	expose(3)
	cyber_log("used \the [O] from a terminal: [action].", src, get_turf(O))
	if (action != "Control")
		N.backdoor_act(O, action, body)
		console_print("[web.nid_of(O)]: [lowertext(action)].", CYBER_COLOR_LINKED)
	else if (istype(N, /singleton/cyber_node/optic) || istype(N, /singleton/cyber_node/intercom))
		start_device_session(O)
	else if (istype(N, /singleton/cyber_node/reconfig))
		N.interact(src, O)
	else
		N.interact(body, O)                  // окно устройства открывается прямо на экране у человека


// ---------------------------------------------------------------------------
// Камера и устройства на экране у человека
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/start_device_session(obj/O)
	var/obj/machinery/camera/K = O
	if (!istype(K))
		return ..()
	if (leaving || linked[K] < world.time)
		return
	stop_device_session(TRUE)
	if (!K.can_use())
		web_tell(SPAN_WARNING("The camera is offline."))
		return
	device_kind = "camera"
	device_target = K
	hold_camera()

/// Зрение человека держится за камеру, пока она -- его "машина".
/mob/observer/cyberspace/desk/proc/hold_camera()
	if (device_kind != "camera" || !body)
		return
	if (body.machine != device_target)
		body.set_machine(device_target)
	if (body.client && body.client.eye != device_target)
		body.reset_view(device_target)

/mob/observer/cyberspace/desk/check_device_session()
	. = ..()
	hold_camera()

/mob/observer/cyberspace/desk/stop_device_session(silent = FALSE)
	var/obj/K = device_kind == "camera" ? device_target : null
	. = ..()
	if (K && body)
		if (body.machine == K)
			body.unset_machine()
		body.reset_view(null)

/mob/living/carbon/human/default_can_use_topic(src_object)
	if (cyber_desk && isobj(src_object) && !incapacitated() && cyber_desk.can_reach(src_object))
		return STATUS_INTERACTIVE
	return ..()

/mob/living/carbon/human/default_can_use_tgui_topic(src_object)
	if (cyber_desk && isobj(src_object) && !incapacitated() && cyber_desk.can_reach(src_object))
		return STATUS_INTERACTIVE
	return ..()

/// Взломанному устройству всё равно, чей пропуск.
/atom/movable/allowed(mob/M)
	. = ..()
	if (. || !ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if (H.cyber_desk?.can_reach(src))
		return TRUE


// ---------------------------------------------------------------------------
// Чем на это отвечают
// ---------------------------------------------------------------------------
/// Охотнику идти не за кем: Сеть просто видит источник.
/mob/observer/cyberspace/desk/spawn_killer(datum/cyber_fortress/F)
	expose(30)

/datum/cyber_purge/proc/hits_desk(mob/observer/cyberspace/desk/D)
	return has_turf(D.host())

/datum/cyber_purge/warn(singleton/cyber_web/web)
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in web.desks)
		if (hits_desk(D) || has_turf(D))
			D.console_error("ANTIVIRUS PURGE IN [round(warning / 10)]s[hits_desk(D) ? ". YOUR ADDRESS IS IN IT" : ""].")

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in desks.Copy())
		if (P.hits_desk(D))
			D.jack_out(CYBER_EXIT_FORCED, "ANTIVIRUS PURGE.")
			continue
		for (var/obj/O in D.linked.Copy())
			if (P.has_turf(O))
				D.linked[O] = world.time - 1

/mob/observer/cyberspace/console_netstat()
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in web.desks)
		if (D == src)
			continue
		console_print("TTY-[copytext(md5("\ref[D]"), 1, 5)]  [cyber_area_name(D.host())]  seen [round(D.notice)]%[D.traced_until > world.time ? "  [web.nid_of(D.host())]" : ""]", CYBER_COLOR_BREACHED)

/// TRACE: если в Сети рядом никого чужого, находит терминал.
/singleton/cyber_script/tech/trace/use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.nearest_foreign(CYBER_RSH_TRACE))
		return ..()
	var/mob/observer/cyberspace/desk/found
	for (var/mob/observer/cyberspace/desk/D in user.web.desks)
		if (D == user || D.z != user.z || get_dist(user, D) > CYBER_RSH_TRACE)
			continue
		if (!found || get_dist(user, D) < get_dist(user, found))
			found = D
	if (!found)
		return ..()
	found.traced_until = world.time + 5 MINUTES
	user.console_print("TRACE: a terminal, [user.web.nid_of(found.host())], [cyber_area_name(found.host())].", CYBER_COLOR_PURGE)
	found.console_error("TRACE: they know which chair you are in.")
	cyber_log("traced a terminal session ([key_name(found)]).", user)

#undef CYBER_RSH_BETRAY
#undef CYBER_RSH_GAP
#undef CYBER_RSH_BAN
#undef CYBER_RSH_LINES
#undef CYBER_RSH_TRACE
#undef CYBER_RSH_LINK
#undef CYBER_RSH_PING
#undef CYBER_RSH_ACT
