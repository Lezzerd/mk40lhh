// ---------------------------------------------------------------------------
// ВЗЛОМ С ТЕРМИНАЛА. Тот же язык команд, что в консоли раннера, но без погружения: человек сидит за модульным
// компьютером, датаджек из нейропорта воткнут в него (или сисоп сидит в кресле рядом), и в терминале NTOS
// набирает "deck". Дальше терминал принадлежит деке, пока не набрать "exit".
//
// Внутри это аватар без клиента (/desk): скрипты, код и протоколы работают через него как есть, поэтому новый
// скрипт получает терминал одной строкой desk = TRUE. Стоит он на самом компьютере; в web.runners его нет --
// в Сети его не видно и поймать его там некому.
//
// ПРОТИВ ПРОГУЛКИ ПО СЕТИ: тело не беспомощно, лёд не мешает. Зато нет глаз -- только список "scan", ходить можно
// лишь скачками (jump) по устройствам, которые уже держишь, и на каждый новый отсек уходит копия PROXY.
// Двери отделов (MUTEX) держат и здесь: сперва sudo <NID>.
//
//   scan, ping, breach, install, connect, протоколы, scrub, trace, botnet, netstat, status, say, stop -- как у раннера;
//   jump <NID> | home          стать на устройство; с двери ping слышит отсеки по обе стороны;
//   use <NID> [действие]       без действия -- список;
//   sudo <NID>, bomb <NID>, aim <NID> (дуга FRIENDSHIP);
//   strike <SIG>, use <SIG> [имплант] [действие]   люди с железом: подпись даёт scan после ping;
//   wake [номер] [действие]    сработать своим бэкдором издалека, бэкдор сгорает;
//   code, build <название>     запас кода и заказ сборки.
//
// НЕ РАБОТАЕТ (нужно быть в Сети): крепости и их ядра, военный сегмент, бой, лёд, лифты, перехват машин, LIMELIGHT.
//
// ОТВЕТ СЕТИ. Заметность та же. На 60 компьютер начинает искрить и попадает в журнал IDS, на 100 деку выжигает.
// Антивирус в отсеке с компьютером рвёт сеанс, TRACE и NETSTAT показывают, где этот компьютер стоит.
// Отойти, вынуть кабель, закрыть окно -- чистый выход, но прокси сеанса гаснут вместе с ним.
// ---------------------------------------------------------------------------
#define CYBER_DESK_BETRAY   60
#define CYBER_DESK_GAP      (10 SECONDS)
#define CYBER_DESK_LINES    120
#define CYBER_DESK_TRACE    14
#define CYBER_DESK_REACH    CYBER_PROXY_RANGE

/singleton/cyber_web
	var/list/desks = list()

/singleton/cyber_script
	/// работает ли скрипт с терминала
	var/desk = FALSE

/singleton/cyber_script/ping
	desk = TRUE
/singleton/cyber_script/proxy
	desk = TRUE
/singleton/cyber_script/breach
	desk = TRUE
/singleton/cyber_script/hard_breach
	desk = TRUE
/singleton/cyber_script/backdoor
	desk = TRUE
/singleton/cyber_script/sudo
	desk = TRUE
/singleton/cyber_script/logic_bomb
	desk = TRUE
/singleton/cyber_script/protocol
	desk = TRUE
/singleton/cyber_script/protocol/limelight
	desk = FALSE
/singleton/cyber_script/tech/scrub
	desk = TRUE
/singleton/cyber_script/tech/trace
	desk = TRUE

/mob/living/carbon/human
	/// сеанс деки в терминале
	var/mob/observer/cyberspace/desk/cyber_desk


// ---------------------------------------------------------------------------
// Терминал
// ---------------------------------------------------------------------------
/datum/terminal
	var/mob/observer/cyberspace/desk/cyber_desk
	/// идёт разбор команды: окно перерисует сам терминал
	var/cyber_busy = FALSE

/datum/terminal_command/deck
	name = "deck"
	man_entry = list(
		"Format: deck",
		"Hands this terminal over to a coprocessor on the datajack line."
	)
	pattern = "^deck$"

/datum/terminal_command/deck/proper_input_entered(text, mob/living/carbon/human/user, datum/terminal/terminal)
	if (!istype(user))
		return "[name]: Error; no coprocessor."
	if (user.cyber_desk)
		return "[name]: Error; the coprocessor is busy."
	var/obj/item/organ/internal/augment/active/cyberdeck/D = user.deck_plugged_into(terminal.cyber_cable_host())
	if (!D || D.is_broken())
		return "[name]: Error; no coprocessor on the datajack line."
	if (!terminal.computer.get_ntnet_status())
		return network_error()
	var/atom/host = terminal.computer.get_physical_host()
	if (!get_turf(host))
		return network_error()
	var/mob/observer/cyberspace/desk/S = new (get_turf(host))
	S.begin_desk(user, terminal, D)
	return list()

/// Куда воткнут кабель: у удалённого терминала (ssh) это компьютер, за которым сидят.
/datum/terminal/proc/cyber_cable_host()
	return computer?.get_physical_host()

/datum/terminal/remote/cyber_cable_host()
	return origin_computer?.get_physical_host()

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

/// Пока терминал у деки, строки приходят и сами: их дописывает скрипт, не трогая набранное.
/datum/terminal/update_content()
	if (!cyber_desk)
		return ..()
	panel.set_content({"<div id='deck'>[jointext(history, "<br>")]</div>
<form action='byond://'><input type='hidden' name='src' value='\ref[src]'>
<span style='color: [CYBER_COLOR_LINKED]'>DECK&gt;</span> <input type='text' size='60' name='input' autocomplete='off' autofocus><input type='submit' value='Enter'></form>
<script>
function deckLine(t) {
	var d = document.createElement('div');
	d.innerHTML = t;
	document.getElementById('deck').appendChild(d);
	window.scrollTo(0, document.body.scrollHeight);
}
window.scrollTo(0, document.body.scrollHeight);
</script>"})

/datum/terminal/proc/cyber_line(text)
	history += text
	if (length(history) > CYBER_DESK_LINES)
		history.Cut(1, length(history) - CYBER_DESK_LINES + 1)
	if (panel && !cyber_busy)
		send_output(panel.user, list2params(list(text)), "[panel.window_id].browser:deckLine")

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

/mob/observer/cyberspace/desk/proc/begin_desk(mob/living/carbon/human/H, datum/terminal/term, obj/item/organ/internal/augment/active/cyberdeck/D)
	body = H
	terminal = term
	deck = D
	sysop = istype(D, /obj/item/organ/internal/augment/active/cyberdeck/sysop)
	real_name = "[H.real_name]/[H.ckey] (terminal)"
	SetName(real_name)
	entry_turf = loc
	allowed_z = GetConnectedZlevels(z)
	term.history_max_length = CYBER_DESK_LINES
	term.cyber_desk = src
	H.cyber_desk = src
	web.desks += src
	cyber_log("opened a deck session on \the [host()].", src, loc)
	var/obj/O = host()
	var/singleton/cyber_node/N = web.node_for(O)
	console_print("[uppertext(deck.name)] :: [N ? web.nid_of(O) : "LOCAL"] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)
	if (N?.proxy_host)                       // этот компьютер и так у тебя под руками
		web.set_breached(O, max(web.breached["\ref[O]"], world.time + CYBER_BREACH_TIME))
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
	web.unregister_runner(src)               // его прокси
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
	console_print(reason || "SESSION CLOSED.", mode == CYBER_EXIT_FORCED ? CYBER_COLOR_BREACHED : CYBER_COLOR_DEAD)
	var/mob/living/carbon/human/H = body
	var/atom/O = host()
	leave()
	if (mode == CYBER_EXIT_FORCED && !QDELETED(H))
		if (!QDELETED(deck))
			deck.take_internal_damage(rand(20, 35))
		cyber_sparks(O || H, 5)
		to_chat(H, SPAN_DANGER("The terminal spits white light, and the cord carries it straight into your skull."))
		if (prob(CYBER_FORCED_BRAIN_CHANCE))
			H.adjustBrainLoss(rand(8, 18))
		H.Weaken(3)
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
	if (QDELETED(body) || !body.client || !home)      // ушёл в Сеть или отключился
		jack_out()
		return
	deck = body.deck_plugged_into(terminal.cyber_cable_host())
	if (!deck || deck.is_broken())
		jack_out(CYBER_EXIT_NORMAL, "DATAJACK LINE LOST.")
		return
	if (!terminal.computer.get_ntnet_status())
		jack_out(CYBER_EXIT_NORMAL, "NO CARRIER.")
		return
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	session_end = world.time + CYBER_SESSION_LIMIT
	deck.heat = max(0, deck.heat - 1)
	if (deck.heat > deck.max_heat * 0.85 && prob(10))
		deck.take_internal_damage(1)
	if (web.node_for(O))
		remember_device(O)
	if (perch)
		if (QDELETED(perch) || get_z(perch) != z || !holds(perch))
			console_error("The ground under you is gone.")
			perch = null
		else
			remember_device(perch)
			if (can_reach(perch))
				linked[perch] = max(linked[perch], world.time + 150)
	var/turf/spot = perch ? get_turf(perch) : home
	if (loc != spot)                         // компьютер носят с собой, КПК с прокси -- тоже
		forceMove(spot)
	entry_turf = home
	expire_links()
	process_job()
	check_device_session()
	forget_stale_devices()
	watchdog()

/// Дека греет сеть вокруг одного и того же адреса: прятаться ему негде.
/mob/observer/cyberspace/desk/proc/watchdog()
	if (leaving)
		return
	notice = max(0, notice - 0.25)
	if (notice >= 100)
		jack_out(CYBER_EXIT_FORCED, "WATCHDOG: PROCESS KILLED AT SOURCE.")
		return
	if (notice < CYBER_DESK_BETRAY)
		return
	if (!betrayed)
		betrayed = TRUE
		console_error("WATCHDOG: SOURCE ADDRESS RESOLVED.")
		ntnet_global.add_log_with_ids_check("Hostile process traced to this address, [cyber_area_name(host())].", terminal.computer.get_component(PART_NETWORK))
	if (world.time >= next_betray)
		next_betray = world.time + CYBER_DESK_GAP
		cyber_sparks(host(), 2)
		playsound(get_turf(host()), 'sound/machines/triple_beep.ogg', 45, TRUE)

/// Устройство в руках: свой прокси на нём или живая линия.
/mob/observer/cyberspace/desk/proc/holds(obj/O)
	var/datum/cyber_proxy/P = web.proxy_on(O)
	return (P && P.owner == src) || can_reach(O)


// ---------------------------------------------------------------------------
// Вывод. Клиента у сеанса нет: всё, что раннер увидел бы в чате и консоли, идёт в терминал.
// ---------------------------------------------------------------------------
/// Сообщение раннеру.
/mob/observer/cyberspace/proc/web_tell(text)
	to_chat(src, text)

/mob/observer/cyberspace/desk/web_tell(text)
	terminal?.cyber_line(text)

/mob/observer/cyberspace/desk/console_print(text, col = "#a0dce4", kind)
	if (kind == "cmd")                       // набранное терминал уже показал
		return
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
	. = ..()
	for (var/line in .)
		if (findtext(line, "LINK") == 1)     // срока у сеанса нет
			. -= line
	. = list("AT    [perch ? web.nid_of(perch) : "HOME"]  [cyber_area_name(src)]") + .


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
		if ("clear", "cls")
			terminal.history = list()
			return
		if ("jump")
			console_jump(args_list)
			return
		if ("use", "open")
			console_use(args_list)
			return
		if ("strike")
			console_strike(args_list)
			return
		if ("sudo")
			console_sudo(args_list)
			return
		if ("bomb")
			console_bomb(args_list)
			return
		if ("aim")
			console_aim(args_list)
			return
		if ("wake")
			console_wake(args_list)
			return
		if ("code")
			console_code()
			return
		if ("build")
			console_build(args_list)
			return
		if ("access", "root", "run", "lift", "grab", "take", "crack", "defuse", "hijack", "shell", "shells", "speak")
			no_presence(cmd)
			return
	for (var/singleton/cyber_script/S in deck.loaded())
		if (S.command == cmd && S.accepts(args_list) && !S.desk)
			no_presence(cmd)
			return
	return ..()

/mob/observer/cyberspace/desk/proc/no_presence(cmd)
	console_error("[uppertext(html_encode(cmd))]: you are not in there.")

/mob/observer/cyberspace/desk/run_script(singleton/cyber_script/S, atom/target, mode)
	if (S && !S.desk)
		no_presence(S.name)
		return FALSE
	return ..()

/// Подпись человека вместо NID: так BREACH берёт и железо под кожей.
/mob/observer/cyberspace/desk/console_target(list/args_list, index)
	var/id = length(args_list) >= index ? uppertext(args_list[index]) : null
	if (!id || findtext(id, "SIG-") != 1)
		return ..()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H.z == z && body_visible(H) && signature(H) == id)
			return H
	console_error("Unknown signature '[html_encode(id)]'.")

/mob/observer/cyberspace/desk/proc/signature(mob/living/carbon/human/H)
	return "SIG-[uppertext(copytext(md5("\ref[H]"), 1, 5))]"

/// Глаз нет, поэтому ping сразу запоминает всё, что отозвалось. С двери слышно обе стороны.
/mob/observer/cyberspace/desk/do_ping()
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
	for (var/turf/T in spots)
		forceMove(T)
		..()
		for (var/obj/O in ping_objects())
			remember_device(O)
		for (var/obj/item/modular_computer/C in GLOB.cyber_handhelds)
			if (!isturf(C.loc) && ping_covers(get_turf(C)))
				remember_device(C)
	forceMove(at)

/mob/observer/cyberspace/desk/console_scan()
	. = ..()
	for (var/mob/living/carbon/human/H in web.bodies_seen)
		if (QDELETED(H) || H.z != z || H == body || !body_visible(H) || !cyber_is_augmented(H))
			continue
		var/singleton/cyber_body_ice/ice = H.cyber_ice
		console_print("[signature(H)]  [length(H.cyber_hardware())] PARTS  [H.body_ice_open() ? "OPEN" : "[ice.name] [ceil(H.body_ice_left())]"]  [cyber_bearing(src, H)][web.proxy_covering(H) ? "  IN REACH" : ""]", CYBER_COLOR_AUGMENTED)

/mob/observer/cyberspace/desk/proc/console_jump(list/args_list)
	if (!length(args_list) || lowertext(args_list[1]) == "home")
		perch = null
		forceMove(get_turf(host()))
		console_print("HOME.", CYBER_COLOR_LINKED)
		return
	var/obj/O = console_target(args_list, 1)
	if (!O)
		return
	if (!istype(O) || !holds(O))
		console_error("Nothing of yours is holding [html_encode(uppertext(args_list[1]))].")
		return
	var/turf/T = get_turf(O)
	if (web.gate_shut(T))
		console_error("MUTEX held. Signature: [jointext(web.gate_at(T).cyber_gate_owners(), " / ")].")
		return
	perch = O
	forceMove(T)
	console_print("[web.nid_of(O)] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)

/// Выбор из списка по номеру или началу названия; пустая строка -- единственный вариант.
/proc/cyber_pick_word(list/options, text)
	if (!length(text))
		return length(options) == 1 ? options[1] : null
	var/n = text2num(text)
	if (isnum(n))
		return (n >= 1 && n <= length(options) && n == round(n)) ? options[n] : null
	for (var/key in options)
		if (findtext(key, text) == 1)
			return key

/mob/observer/cyberspace/desk/proc/print_options(list/options)
	for (var/i = 1 to length(options))
		console_print("  [i]. [lowertext(options[i])]")

/mob/observer/cyberspace/desk/proc/console_use(list/args_list)
	var/atom/A = console_target(args_list, 1)
	if (!A)
		return
	if (ishuman(A))
		use_body(A, args_list.Copy(2))
		return
	var/obj/O = A
	if (!can_reach(O))
		console_error("No live link to [web.nid_of(O)].")
		return
	if (!node_permitted(O))
		return
	linked[O] = max(linked[O], world.time + 150)
	var/singleton/cyber_node/N = web.node_for(O)
	var/list/options = node_petals(O, N)
	var/action = cyber_pick_word(options, jointext(args_list.Copy(2), " "))
	if (!action)
		print_options(options)
		return
	if (action != "Dive")
		petal_act(O, action)
		return
	if (istype(N, /singleton/cyber_node/optic) || istype(N, /singleton/cyber_node/intercom))
		start_device_session(O)
	else if (istype(N, /singleton/cyber_node/reconfig))
		N.interact(src, O)
	else
		N.interact(body, O)                  // окно устройства открывается прямо на экране у человека
	cyber_log("opened \the [O] from a terminal.", src, get_turf(O))

/mob/observer/cyberspace/desk/proc/use_body(mob/living/carbon/human/H, list/args_list)
	var/denial = body_denial(H)
	if (!denial && !H.body_ice_open())
		denial = "[H.cyber_ice.name]: [ceil(H.body_ice_left())] of [H.cyber_ice.layers] layers left."
	if (denial)
		console_error(denial)
		return
	var/list/parts = H.cyber_hardware()
	var/index = length(args_list) ? text2num(args_list[1]) : null
	if (!isnum(index) || index < 1 || index > length(parts) || index != round(index))
		for (var/i = 1 to length(parts))
			var/obj/item/organ/P = parts[i]
			console_print("  [i]. [P.cyber_place()][P.cyber_off() ? "  DARK" : ""]")
		return
	var/obj/item/organ/O = parts[index]
	var/list/acts = list()
	for (var/path in subtypesof(/singleton/cyber_implant_act))
		var/singleton/cyber_implant_act/A = GET_SINGLETON(path)
		if (A.fits(O) && A.allowed(src))
			acts[A.name] = A
	if (!length(acts))
		console_error("[O.cyber_place()]: already dark.")
		return
	var/picked = cyber_pick_word(acts, jointext(args_list.Copy(2), " "))
	if (picked)
		implant_act(H, O, acts[picked])
	else
		print_options(acts)

/mob/observer/cyberspace/desk/proc/console_strike(list/args_list)
	var/mob/living/carbon/human/H = console_target(args_list, 1)
	if (!H)
		return
	if (!istype(H))
		console_error("There is nobody inside it.")
		return
	if (H.body_ice_open())
		use_body(H, list())
		return
	menu_remember(H)                         // без меню: сразу удар
	hack_human(H)

/mob/observer/cyberspace/desk/proc/console_sudo(list/args_list)
	var/singleton/cyber_script/sudo/S = deck.get_script(/singleton/cyber_script/sudo)
	if (!S)
		console_error("The SUDO script is not in your deck.")
		return
	var/obj/machinery/door/airlock/D = console_target(args_list, 1)
	if (!D)
		return
	var/turf/T = get_turf(D)
	if (!istype(D) || !web.gate_shut(T))
		console_error("SUDO: no MUTEX here.")
		return
	if (get_dist(src, T) > CYBER_DESK_REACH)
		console_error("SUDO: the gate is out of range.")
		return
	var/denial = gate_denial(D)
	if (denial)
		console_error("SUDO: permission denied. Signature required: [denial].")
		return
	if (deck.heat + S.heat > deck.max_heat)
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.heat += S.heat
	S.use(src, D)
	console_print("SUDO: MUTEX released.", CYBER_COLOR_LINKED)

/mob/observer/cyberspace/desk/proc/console_bomb(list/args_list)
	var/singleton/cyber_script/S = deck.get_script(/singleton/cyber_script/logic_bomb)
	if (!S)
		console_error("LOGIC BOMB: no copies left.")
		return
	var/atom/A = console_target(args_list, 1)
	if (!A)
		return
	cast_turf = get_turf(A)
	run_script(S, A)
	cast_turf = null

/mob/observer/cyberspace/desk/proc/console_aim(list/args_list)
	if (!arc_from)
		console_error("Nothing is charged.")
		return
	var/atom/A = console_target(args_list, 1)
	if (A)
		aim_arc(get_turf(A))

/// Свой бэкдор срабатывает один раз и на одно действие, зато откуда угодно.
/mob/observer/cyberspace/desk/proc/console_wake(list/args_list)
	var/list/mine = list()
	for (var/datum/cyber_backdoor/B in deck.backdoors)
		if (B.type == /datum/cyber_backdoor && !QDELETED(B.target) && !B.active_until)
			mine += B
	if (!length(mine))
		console_error("Nothing of yours is planted.")
		return
	var/index = length(args_list) ? text2num(args_list[1]) : null
	if (!isnum(index) || index < 1 || index > length(mine) || index != round(index))
		for (var/i = 1 to length(mine))
			var/datum/cyber_backdoor/B = mine[i]
			console_print("  [i]. [web.nid_of(B.target)]  [B.label()]  [cyber_area_name(B.target)]")
		return
	var/datum/cyber_backdoor/B = mine[index]
	var/obj/O = B.target
	if (!web.ntnet_on(get_z(O)) || web.in_dark(get_turf(O)))
		console_error("No NTNet there.")
		return
	var/singleton/cyber_node/N = web.node_for(O)
	var/list/options = N?.backdoor_options(O)
	var/action = length(options) ? cyber_pick_word(options, jointext(args_list.Copy(2), " ")) : null
	if (!action)
		print_options(options)
		return
	if (deck.heat + 5 > deck.max_heat)
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.heat += 5
	cyber_malfunction_fx(O, "#e6bc46", FALSE)
	cyber_log("used a cyberdeck backdoor on \the [O] from a terminal: [action].", src, get_turf(O))
	N.backdoor_act(O, action, body)
	console_print("[web.nid_of(O)]: [lowertext(action)]. The backdoor burns out.", "#e6bc46")
	qdel(B)

/mob/observer/cyberspace/desk/proc/console_code()
	for (var/singleton/cyber_script/S in cyber_code_list())
		var/coming = 0
		for (var/singleton/cyber_script/Q in deck.brew_queue)
			if (Q == S)
				coming++
		console_print("  [S.name]  [deck.code[S] || 0]/[S.stock_max][coming ? "  +[coming]" : ""]", S.hand_color)
	console_print("[deck.total_power()] TFLOPS.", CYBER_COLOR_DEAD)

/mob/observer/cyberspace/desk/proc/console_build(list/args_list)
	var/text = jointext(args_list, " ")
	var/list/names = list()
	for (var/singleton/cyber_script/S in cyber_code_list())
		names[S.name] = S
	var/picked = length(text) ? cyber_pick_word(names, text) : null
	if (!picked)
		console_error("Build what?")
		return
	var/denial = deck.queue_code(names[picked])
	if (denial)
		console_error(denial)
	else
		console_print("[picked]: queued.", CYBER_COLOR_LINKED)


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
/// Охотнику идти не за кем: удар приходит по проводу.
/mob/observer/cyberspace/desk/spawn_killer(datum/cyber_fortress/F)
	expose(30)
	defense_burn(25, rand(4, 8), F ? F.name : "HUNTER", 0)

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
		console_print("TTY-[copytext(md5("\ref[D]"), 1, 5)]  [cyber_area_name(D.host())]  heat [D.deck ? round(D.deck.heat) : 0][D.traced_until > world.time ? "  [web.nid_of(D.host())]" : ""]", CYBER_COLOR_BREACHED)

/// TRACE: если в Сети рядом никого чужого, находит терминал.
/singleton/cyber_script/tech/trace/use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.nearest_foreign(CYBER_DESK_TRACE))
		return ..()
	var/mob/observer/cyberspace/desk/found
	for (var/mob/observer/cyberspace/desk/D in user.web.desks)
		if (D == user || D.is_cybertech() || D.z != user.z || get_dist(user, D) > CYBER_DESK_TRACE)
			continue
		if (!found || get_dist(user, D) < get_dist(user, found))
			found = D
	if (!found)
		return ..()
	found.traced_until = world.time + 5 MINUTES
	user.console_print("TRACE: a terminal, [user.web.nid_of(found.host())], [cyber_area_name(found.host())].", CYBER_COLOR_PURGE)
	found.console_error("TRACE: they know which chair you are in.")
	cyber_log("traced a terminal session ([key_name(found)]).", user)

#undef CYBER_DESK_BETRAY
#undef CYBER_DESK_GAP
#undef CYBER_DESK_LINES
#undef CYBER_DESK_TRACE
#undef CYBER_DESK_REACH
