// ---------------------------------------------------------------------------
// СКРИПТЫ КИБЕРДЕКИ. Три слота; каждый слот хранит /singleton/cyber_script.
// Новый скрипт = новый подтип + подтип чипа + КОМАНДА КОНСОЛИ (command, usage,
// console()). Запускаются скрипты только из консоли раннера (code/console.dm).
// Нагрев (heat) -- ресурс деки: растёт от скриптов, остывает со временем.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/name = "script"
	var/desc = "Does something."
	/// Иконки: кнопка HUD (btn_*) и предмет-чип (chip_*)
	var/glyph = "btn_script"
	var/chip_state = "chip"
	var/heat = 10
	var/cooldown = 5 SECONDS
	/// Команда консоли (первое слово) и строка справки
	var/command
	var/usage

/// null -- можно; текст -- отказ. mode -- уточнение из консоли (например, soft/hard).
/singleton/cyber_script/proc/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return null

/singleton/cyber_script/proc/use(mob/observer/cyberspace/user, atom/target, mode)
	return

/// Берёт ли скрипт эту команду: у нескольких скриптов может быть одно первое слово (INSTALL).
/singleton/cyber_script/proc/accepts(list/args_list)
	return TRUE

/// Разбор аргументов команды. По умолчанию -- запуск без цели.
/singleton/cyber_script/proc/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src)


// PING: расходящаяся волна раскрывает устройства вокруг на 10 секунд (видно ВСЕМ раннерам)
/singleton/cyber_script/ping
	name = "PING"
	desc = "Sweeps the area and reveals every networked device in reach for ten seconds."
	glyph = "btn_ping"
	chip_state = "chip_ping"
	heat = 8
	cooldown = 8 SECONDS
	command = "ping"
	usage = "ping"

/singleton/cyber_script/ping/use(mob/observer/cyberspace/user, atom/target, mode)
	user.do_ping()


// SOLNTSEPEK: цифровая ракета. Летит по прямой, пробивает лёд, пока хватает заряда,
// и аркадно взрывается, ломая лёд вокруг
/singleton/cyber_script/solntsepek
	name = "SOLNTSEPEK"
	desc = "Launches a burning packet missile. It ploughs through ICE along its path until its charge runs dry, then detonates and shatters the ICE around it. Black fortress ICE raises the alarm."
	glyph = "btn_script"
	chip_state = "chip"
	heat = 18
	cooldown = 5 SECONDS
	command = "fire"
	usage = "fire \[north|south|east|west\]"

/singleton/cyber_script/solntsepek/console(mob/observer/cyberspace/user, list/args_list)
	var/direction = user.dir
	if (length(args_list))
		var/word = lowertext(args_list[1])
		var/static/list/short = list("n" = "north", "s" = "south", "e" = "east", "w" = "west", "up" = "north", "down" = "south", "left" = "west", "right" = "east")
		if (short[word])
			word = short[word]
		direction = text2dir(word)
	if (!(direction in GLOB.cardinal))
		user.console_error("Usage: fire \[north|south|east|west\]")
		return
	user.run_script(src, null, direction)

/singleton/cyber_script/solntsepek/use(mob/observer/cyberspace/user, atom/target, mode)
	user.fire_solntsepek(mode)


// HUSSAR: защитник. Рубит стражей крепостей и отвлекает их на себя; гибнет от одного удара
/singleton/cyber_script/hussar
	name = "HUSSAR"
	desc = "Summons a winged guardian program. It rides at your side and charges fortress sentries, cutting them down one by one and drawing their attention away from you. One hit destroys it."
	glyph = "btn_script"
	chip_state = "chip"
	heat = 20
	cooldown = 45 SECONDS
	command = "hussar"
	usage = "hussar"

/singleton/cyber_script/hussar/use(mob/observer/cyberspace/user, atom/target, mode)
	user.summon_hussar()


// PROXY: ставит прокси на консоль или APC с пробитым файрволом; прокси открывает соединения
/singleton/cyber_script/proxy
	name = "PROXY"
	desc = "Installs a relay on a console or an APC whose firewall is down. Through it you can link to devices: within five tiles of a console, or anywhere in an APC's compartment."
	glyph = "btn_proxy"
	chip_state = "chip_proxy"
	heat = 25
	cooldown = 20 SECONDS
	command = "install"
	usage = "install proxy &lt;NID&gt;"

/singleton/cyber_script/proxy/accepts(list/args_list)
	return !length(args_list) || !(lowertext(args_list[1]) in list("backdoor", "botnet"))

/singleton/cyber_script/proxy/console(mob/observer/cyberspace/user, list/args_list)
	if (!length(args_list) || lowertext(args_list[1]) != "proxy")
		user.console_error("Usage: install proxy &lt;NID&gt;")
		return
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/proxy/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	if (!istype(O))
		return "PROXY needs a console or an APC as its target."
	var/singleton/cyber_node/N = user.web.node_for(O)
	if (!N || !N.proxy_host)
		return "PROXY can only be installed on a console or an APC."
	if (user.web.proxy_on(O))
		return "That device already hosts a proxy."
	if (!user.knows(O) && !(user.linked[O] > world.time))
		return "The target is hidden. PING first."
	if (!user.web.is_breached(O))
		return "The [N.name]'s firewall is intact. BREACH it first."
	if (user.job_target)
		return "Another injection is already running."
	var/turf/OT = get_turf(O)
	if (!OT || user.z != OT.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	return null

/singleton/cyber_script/proxy/use(mob/observer/cyberspace/user, atom/target, mode)
	user.begin_proxy(target)


// BREACH: пробивает файрвол консоли или APC (без этого PROXY не встаёт)
/singleton/cyber_script/breach
	name = "BREACH"
	desc = "Cracks the firewall of a console or an APC so a PROXY can be installed. SOFT is slow and quiet; HARD is instant, loud and leaves traces."
	glyph = "btn_script"
	chip_state = "chip"
	heat = 10
	cooldown = 12 SECONDS
	command = "breach"
	usage = "breach soft|hard &lt;NID&gt;"

/singleton/cyber_script/breach/console(mob/observer/cyberspace/user, list/args_list)
	var/mode = "soft"
	var/index = 1
	if (length(args_list) && (lowertext(args_list[1]) in list("soft", "hard")))
		mode = lowertext(args_list[1])
		index = 2
	var/obj/O = user.console_target(args_list, index)
	if (O)
		user.run_script(src, O, mode)

/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	var/singleton/cyber_node/N = istype(O) ? user.web.node_for(O) : null
	if (!N || !N.proxy_host)
		return "BREACH works on consoles and APCs."
	if (user.web.proxy_on(O))
		return "That device already hosts a proxy."
	if (user.web.is_breached(O))
		return "That firewall is already down."
	if (N.is_dead(O))
		return "The [N.name] is dark: no signal."
	var/turf/OT = get_turf(O)
	if (!OT || user.z != OT.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	if (mode == "soft" && user.job_target)
		return "Another injection is already running."
	if (mode == "hard" && user.deck.heat + CYBER_BREACH_HARD_HEAT > user.deck.max_heat)
		return "The deck is too hot for a hard breach."
	return null

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target, mode)
	if (mode == "hard")
		user.hard_breach(target)
	else
		user.begin_breach(target)

// ---------------------------------------------------------------------------
// PING (аватар): волну видят все раннеры поблизости
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/do_ping()
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/obj/O in range(CYBER_PING_RANGE, T))
		if (!isturf(O.loc) || !web.node_for(O))
			continue
		var/delay = get_dist(src, O)   // узлы проявляются, когда до них доходит волна
		web.reveal(O, world.time + delay, world.time + delay + CYBER_DETECT_TIME)
		found++
	// портативные NTOS-устройства в карманах и руках: range() их не видит
	for (var/obj/item/modular_computer/H in GLOB.cyber_handhelds)
		if (isturf(H.loc))
			continue
		var/turf/HT = get_turf(H)
		if (!HT || HT.z != T.z || get_dist(T, HT) > CYBER_PING_RANGE)
			continue
		var/hdelay = get_dist(T, HT)
		web.reveal(H, world.time + hdelay, world.time + hdelay + CYBER_DETECT_TIME)
		found++
	for (var/mob/observer/cyberspace/C in web.runners)
		C.show_ping_fx(T)
	to_chat(src, SPAN_NOTICE("PING: [found] device\s answered."))
	sound_to(src, sound(CYBER_PING_SOUND, volume = 25))
	if (prob(25))
		system_voice("ping")
	addtimer(new Callback(src, PROC_REF(refresh_view), TRUE), 3)

/mob/observer/cyberspace/proc/show_ping_fx(turf/T)
	if (!client || web_suspended || T.z != z || get_dist(src, T) > CYBER_PING_RANGE * 2)
		return
	var/image/I = image(CYBER_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PING
	I.alpha = 220
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
	client.images += I
	store_fx += I
	animate(I, transform = matrix(CYBER_PING_RANGE * 2, 0, 0, 0, CYBER_PING_RANGE * 2, 0), alpha = 0, time = 14, easing = SINE_EASING)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 16)

/mob/observer/cyberspace/proc/drop_fx(image/I)
	if (client)
		client.images -= I
	store_fx -= I


// ---------------------------------------------------------------------------
// ЭФФЕКТЫ В РЕАЛЬНОМ МИРЕ
// ---------------------------------------------------------------------------
/proc/cyber_sparks(atom/target, amount = 3)
	if (QDELETED(target))
		return
	sparks(amount, 1, get_turf(target))

/// Красная вспышка-маячок на месте брутфорса (живёт недолго)
/obj/effect/cyber_beacon
	name = "intrusion beacon"
	desc = "A flickering red light. Something is hammering at a device here."
	icon = CYBER_ICON
	icon_state = "beacon"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/effect/cyber_beacon/Initialize(mapload)
	. = ..()
	pixel_y = 6
	set_light(3, 0.7, "#ff2a2a")
	pulse()

/obj/effect/cyber_beacon/proc/pulse()
	if (QDELETED(src))
		return
	animate(src, alpha = 90, time = 3)
	animate(alpha = 255, time = 3)
	addtimer(new Callback(src, PROC_REF(pulse)), 6)
