// ---------------------------------------------------------------------------
// СХЕМАТИКИ СКРИПТОВ И БОТНЕТ.
//  1. НАЙТИ. Обрывки исходников сами всплывают в Сети, пока в ней есть раннеры. Видны
//     вблизи; PING и SCAN показывают направление. За пределами станции (через
//     нет-станцию) они попадаются вдвое чаще.
//  2. ЗАБРАТЬ. GRAB вплотную, CYBER_SCHEM_GRAB_TIME не отходить. Схематика ложится в кэш
//     деки (общий с военными чертежами); разрыв связи портит её с шансом 50%.
//  3. ВЫНЕСТИ. Write Stolen Data пишет её на дискету. Осмотр дискеты показывает, сколько
//     вычислительной мощности просит сборка.
//  4. БОТНЕТ. INSTALL BOTNET <NID> на взломанную консоль (10 TFLOPS) или КПК (5). Боты
//     живут и после выхода из Сети. Их убивают антивирус, SCRUB и поломка консоли,
//     а внимательный техник видит их в журнале консоли.
//  5. СОБРАТЬ. Compile Schematic с дискетой в руке: CYBER_COMPILE_TIME, пока мощности
//     хватает. Не хватает -- сборка ждёт. Итог -- чип скрипта; треть ботов сгорает.
//
// Скрипт попадает в находки, если у него задан schematic_weight.
// ---------------------------------------------------------------------------
#define CYBER_SCHEM_MAX        2
#define CYBER_SCHEM_LIFE       (6 MINUTES)
#define CYBER_SCHEM_FIRST      (3 MINUTES)
#define CYBER_SCHEM_GAP_MIN    (5 MINUTES)
#define CYBER_SCHEM_GAP_MAX    (9 MINUTES)
#define CYBER_SCHEM_GRAB_TIME  (5 SECONDS)
#define CYBER_SCHEM_FILE_SIZE  4
#define CYBER_SCHEM_COLOR      "#7fb8a4"
#define CYBER_BOT_CONSOLE      10            // TFLOPS с консоли
#define CYBER_BOT_HANDHELD     5
#define CYBER_BOT_HEAT         12
#define CYBER_COMPILE_TIME     (90 SECONDS)
#define CYBER_COMPILE_STEP     (3 SECONDS)

/singleton/cyber_script
	/// вес находки в Сети; 0 -- схематики не бывает
	var/schematic_weight = 0
	/// сколько TFLOPS нужно, чтобы собрать скрипт
	var/schematic_power = 30
	/// подпись и цвет обрывка в Сети
	var/schematic_label = "SOURCE"
	var/schematic_color = CYBER_SCHEM_COLOR

/// Что выдаёт сборка.
/singleton/cyber_script/proc/compiled(atom/at)
	return new /obj/item/cyber_script_chip(at, type)

/singleton/cyber_script/solntsepek
	schematic_weight = 3

/singleton/cyber_script/hussar
	schematic_weight = 3


// ---------------------------------------------------------------------------
// Скрипты, которые можно получить только сборкой (вместе с TAPEWORM и BACKDOOR)
// ---------------------------------------------------------------------------
/singleton/cyber_script/cryo
	name = "CRYO"
	desc = "Dumps fifty points of heat from the deck at once."
	heat = 0
	cooldown = 2 MINUTES
	command = "cryo"
	usage = "cryo"
	schematic_weight = 8
	schematic_power = 20

/singleton/cyber_script/cryo/use(mob/observer/cyberspace/user, atom/target, mode)
	user.deck.heat = max(0, user.deck.heat - 50)
	user.cyber_ring(get_turf(user), "#b9c7c2", 5, 8)
	user.ice_shards(get_turf(user), 12, 34)
	sound_to(user, sound('sound/effects/spray.ogg', volume = 35))
	user.console_print("CRYO: deck heat [round(user.deck.heat)]/[user.deck.max_heat].", "#b9c7c2")

/singleton/cyber_script/veil
	name = "VEIL"
	desc = "Shakes every sentry and hunter off your trail at once. The fortress stays alert, but they have to be called again."
	heat = 25
	cooldown = 90 SECONDS
	command = "veil"
	usage = "veil"
	schematic_weight = 6
	schematic_power = 50

/singleton/cyber_script/veil/use(mob/observer/cyberspace/user, atom/target, mode)
	var/lost = 0
	for (var/datum/cyber_entity/sentry/S in user.sentries.Copy())
		if (!S.finished)
			S.fade()
			lost++
	animate(user, alpha = 40, time = 3)
	animate(alpha = 255, time = 30)
	user.lose_notice(40)
	user.cyber_ring(get_turf(user), "#9a7fae", 6, 10)
	sound_to(user, sound('sound/effects/ghost.ogg', volume = 30))
	user.console_print("VEIL: [lost] pursuer\s lost your trail.", "#9a7fae")

// Лёд для имплантов тоже пишут из исходников: сборка выдаёт не чип, а многоразовую дискету для
// стола реконфигурации. Команды нет, в деку такое не ставится. Уровни льда -- body_ice.dm.
/singleton/cyber_script/ice_image
	schematic_label = "ICE CODE"
	/// дискета, которую выдаёт сборка
	var/disk

/singleton/cyber_script/ice_image/compiled(atom/at)
	return new disk (at)

/singleton/cyber_script/ice_image/black
	name = "BLACK ICE"
	desc = "Lethal ICE for implants. Compiles into a reusable disk for a neural reconfiguration table."
	hand_color = CYBER_COLOR_ICE_BLACK
	schematic_color = CYBER_COLOR_ICE_BLACK
	schematic_weight = 5
	schematic_power = 60
	disk = /obj/item/cyber_ice_disk/black

/singleton/cyber_script/ice_image/military
	name = "MILITARY ICE"
	desc = "Fleet ICE for implants. Compiles into a reusable disk for a neural reconfiguration table."
	hand_color = CYBER_COLOR_MIL
	schematic_color = CYBER_COLOR_MIL
	schematic_weight = 2
	schematic_power = 90
	disk = /obj/item/cyber_ice_disk/military

/obj/item/cyber_script_chip/tapeworm
	script_type = /singleton/cyber_script/tapeworm

/obj/item/cyber_script_chip/backdoor
	script_type = /singleton/cyber_script/backdoor

/obj/item/cyber_script_chip/cryo
	script_type = /singleton/cyber_script/cryo

/obj/item/cyber_script_chip/veil
	script_type = /singleton/cyber_script/veil


// ---------------------------------------------------------------------------
// Обрывок в Сети
// ---------------------------------------------------------------------------
/datum/cyber_schematic
	var/turf/spot
	var/singleton/cyber_script/script
	var/expire = 0

/datum/cyber_schematic/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.schematics -= src
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.grab_target == src)
			R.grab_target = null
			R.console_error("GRAB: the fragment has decayed.")
		R.refresh_view(TRUE)
	spot = null
	return ..()

/singleton/cyber_web
	var/list/schematics = list()
	var/next_schematic = 0
	var/list/botnet = list()

/singleton/cyber_web/register_runner(mob/observer/cyberspace/C)
	. = ..()
	if (!next_schematic)
		next_schematic = world.time + CYBER_SCHEM_FIRST

/singleton/cyber_web/stream_tick()
	. = ..()
	for (var/datum/cyber_schematic/S in schematics.Copy())
		if (S.expire <= world.time)
			qdel(S)
	if (!length(runners) || world.time < next_schematic || length(schematics) >= CYBER_SCHEM_MAX)
		return
	var/mob/observer/cyberspace/lucky = pick(runners)
	var/away = !(lucky.z in GLOB.using_map.station_levels)
	next_schematic = world.time + rand(CYBER_SCHEM_GAP_MIN, CYBER_SCHEM_GAP_MAX) / (away ? 2 : 1)
	spawn_schematic(lucky.z)

/// Выбросить обрывок на уровень z (или точно на тайл at).
/singleton/cyber_web/proc/spawn_schematic(zlevel, turf/at)
	if (!at)
		for (var/i = 1 to 300)
			var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), zlevel)
			if (istype(T, /turf/simulated/floor) && can_enter(T) && !fortress_turfs[T])
				at = T
				break
	if (!at)
		return null
	var/list/pool = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.schematic_weight)
			pool[S] = S.schematic_weight
	var/datum/cyber_schematic/F = new
	F.spot = at
	F.script = pickweight(pool)
	F.expire = world.time + CYBER_SCHEM_LIFE
	schematics += F
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z == at.z && get_dist(R, at) <= CYBER_PING_RANGE * 2)
			R.console_print("Your deck catches a stray checksum: unsigned source code is drifting nearby.", CYBER_SCHEM_COLOR)
			sound_to(R, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
		R.refresh_view(TRUE)
	return F


/mob/observer/cyberspace
	var/list/shown_schematics = list()
	var/datum/cyber_schematic/grab_target
	var/grab_until = 0

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_schematics)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_schematic/S in web.schematics)
		if (!S.spot || S.spot.z != z || !visible[S.spot])
			continue
		keep[S] = TRUE
		if (shown_schematics[S])
			continue
		var/image/I = image(CYBER_ICON, S.spot, "schematic")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_NODE
		I.color = S.script.schematic_color
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		var/image/label = image(loc = S.spot)
		label.plane = CYBER_PLANE_TEXT
		label.color = S.script.schematic_color
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, S.script.schematic_label, 30)
		I.overlays += label
		shown_schematics[S] = I
		client.images += I
		animate(I, pixel_y = 5, time = 12, loop = -1, easing = SINE_EASING)
		animate(pixel_y = -2, time = 12, easing = SINE_EASING)
	prune(shown_schematics, keep)

/mob/observer/cyberspace/proc/schematic_bearings()
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot && S.spot.z == z && get_dist(src, S.spot) <= CYBER_PING_RANGE * 2)
			console_print("SOURCE FRAGMENT  [cyber_bearing(src, S.spot)]  decays in [cyber_clock(S.expire - world.time)]", CYBER_SCHEM_COLOR)

/mob/observer/cyberspace/do_ping()
	. = ..()
	schematic_bearings()

/mob/observer/cyberspace/console_scan()
	. = ..()
	schematic_bearings()

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("grab")
			console_grab()
			return TRUE
		if ("botnet")
			console_botnet()
			return TRUE
		if ("install")
			if (length(args_list) && lowertext(args_list[1]) == "backdoor")
				console_error("The BACKDOOR script is not loaded in your deck.")
				return TRUE
			if (length(args_list) && lowertext(args_list[1]) == "botnet")
				var/obj/O = console_target(args_list, 2)
				if (O)
					install_bot(O)
				return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_grab()
	var/datum/cyber_schematic/S
	for (var/datum/cyber_schematic/X in web.schematics)
		if (X.spot && X.spot.z == z && get_dist(src, X.spot) <= 1)
			S = X
			break
	if (!S)
		console_error("Nothing to grab. Stand right next to a source fragment.")
		return
	if (grab_target)
		console_error("Already copying.")
		return
	if (length(deck.loot) >= deck.loot_max)
		console_error("The deck cache is full ([deck.loot_max]). Write it to a drive first.")
		return
	grab_target = S
	grab_until = world.time + CYBER_SCHEM_GRAB_TIME
	console_print("COPYING the fragment... do not move away for [CYBER_SCHEM_GRAB_TIME / 10]s.", CYBER_SCHEM_COLOR)
	sound_to(src, sound('sound/machines/dotprinter.ogg', volume = 25))
	grab_step()

/mob/observer/cyberspace/proc/grab_step()
	if (QDELETED(src) || leaving || !grab_target)
		return
	var/datum/cyber_schematic/S = grab_target
	if (!S.spot || S.spot.z != z || get_dist(src, S.spot) > 1 || !deck)
		grab_target = null
		console_error("GRAB: copy broken, you moved away.")
		return
	if (world.time < grab_until)
		data_stream_fx(S.spot, CYBER_SCHEM_COLOR, 4)
		addtimer(new Callback(src, PROC_REF(grab_step)), 1 SECOND)
		return
	grab_target = null
	var/singleton/cyber_script/script = S.script
	deck.loot += script
	deck.offer_loot_verb()
	cyber_ring(S.spot, CYBER_SCHEM_COLOR, 6, 8)
	cyber_title("SOURCE CODE", script.name, CYBER_SCHEM_COLOR)
	command_flash()
	sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 35))
	console_print("[script.name] schematic is in your deck cache.", CYBER_COLOR_LINKED)
	qdel(S)


// ---------------------------------------------------------------------------
// Файл на носителе. Кэш деки общий: военные чертежи и схематики (синглтоны)
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_schematic
	filetype = "NSC"
	size = CYBER_SCHEM_FILE_SIZE
	read_only = TRUE
	unsendable = TRUE   // по сети не переслать: только из рук в руки
	do_not_edit = TRUE
	var/script_type

/datum/computer_file/data/cyber_schematic/clone(rename = 0)
	var/datum/computer_file/data/cyber_schematic/F = ..()
	F.script_type = script_type
	return F

/datum/computer_file/data/cyber_schematic/calculate_size()
	size = CYBER_SCHEM_FILE_SIZE

/datum/computer_file/data/cyber_schematic/proc/setup(singleton/cyber_script/S)
	script_type = S.type
	filename = "[lowertext(S.name)]_src"
	stored_data = "\[b\][S.name]\[/b\]\[br\][replacetext(html_encode(S.source), "\n", "\[br\]")]\[br\]\[br\]Required processing power: \[b\][S.schematic_power] TFLOPS\[/b\] (botnet of [cyber_consoles_for(S.schematic_power)] consoles)."

/proc/cyber_consoles_for(power)
	return -round(-power / CYBER_BOT_CONSOLE)

/proc/cyber_loot_name(singleton/L)
	var/singleton/cyber_mil_file/M = L
	if (istype(M))
		return M.name
	var/singleton/cyber_script/S = L
	return istype(S) ? "[S.name] schematic" : "unknown file"

/// Новый файл для носителя из добычи в кэше деки.
/proc/cyber_loot_file(singleton/L)
	var/singleton/cyber_mil_file/M = L
	if (istype(M) && !M.source)
		var/datum/design/D = M.get_design()
		return D.file.clone()
	var/singleton/cyber_script/S = istype(M) ? GET_SINGLETON(M.source) : L
	if (!istype(S))
		return null
	var/datum/computer_file/data/cyber_schematic/F = new
	F.setup(S)
	return F

/obj/item/stock_parts/computer/hard_drive/portable/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	for (var/datum/computer_file/data/cyber_schematic/F in stored_files)
		var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
		to_chat(user, SPAN_NOTICE("Its label glows: <b>[S.name]</b> source code. Processing power to compile: <b>[S.schematic_power] TFLOPS</b> (a botnet of [cyber_consoles_for(S.schematic_power)] consoles)."))


// ---------------------------------------------------------------------------
// Ботнет
// ---------------------------------------------------------------------------
/datum/cyber_bot
	var/obj/target
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/datum/cyber_bot/New(obj/T, obj/item/organ/internal/augment/active/cyberdeck/D)
	..()
	target = T
	deck = D
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.botnet += src

/datum/cyber_bot/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.botnet -= src
	target = null
	deck = null
	return ..()

/// TFLOPS этого бота сейчас: без питания или без NTNet -- ноль.
/datum/cyber_bot/proc/power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(target)
	if (!N || N.is_dead(target) || !web.ntnet_on(get_z(target)))
		return 0
	return istype(target, /obj/machinery/computer) ? CYBER_BOT_CONSOLE : CYBER_BOT_HANDHELD

/singleton/cyber_web/proc/bots_of(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = list()
	for (var/datum/cyber_bot/B in botnet.Copy())
		if (QDELETED(B.target) || QDELETED(B.deck))
			qdel(B)
		else if (B.deck == D)
			. += B

/singleton/cyber_web/proc/bot_power(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = 0
	for (var/datum/cyber_bot/B in bots_of(D))
		. += B.power()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_bot/B in botnet.Copy())
		if (P.has_turf(B.target))
			qdel(B)

/// SCRUB вычищает ботов и бэкдоры вокруг.
/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/count = 0
	for (var/datum/cyber_bot/B in user.web.botnet.Copy())
		if (B.deck != user.deck && get_z(B.target) == user.z && get_dist(user, get_turf(B.target)) <= 10)
			qdel(B)
			count++
	for (var/datum/cyber_backdoor/D in user.web.backdoors.Copy())
		if (D.deck != user.deck && get_z(D.target) == user.z && get_dist(user, get_turf(D.target)) <= 10)
			D.wiped("scrubbed by a cybertech")
			count++
	if (count)
		user.console_print("SCRUB: [count] bot\s and backdoors erased.", CYBER_COLOR_LINKED)

/mob/observer/cyberspace/proc/install_bot(obj/O)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!istype(O, /obj/machinery/computer) && !istype(O, /obj/item/modular_computer))
		console_error("BOTNET runs on consoles and handhelds only.")
		return
	if (!has_hacked(O))
		console_error("The [N.name] is not hacked.")
		return
	var/turf/OT = get_turf(O)
	if (!OT || OT.z != z || get_dist(src, OT) > CYBER_PROXY_RANGE)
		console_error("The target is out of range.")
		return
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		if (B.target == O)
			console_error("That machine already works for you.")
			return
	if (deck.heat + CYBER_BOT_HEAT > deck.max_heat)
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.heat += CYBER_BOT_HEAT
	var/datum/cyber_bot/B = new (O, deck)
	var/obj/machinery/computer/C = O
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - unknown background process, processor load 80%")
	console_print("BOT online on [web.nid_of(O)]: +[B.power()] TFLOPS. Botnet total: [web.bot_power(deck)] TFLOPS.", CYBER_COLOR_LINKED)
	cyber_ring(OT, CYBER_SCHEM_COLOR, 4, 7)
	data_stream_fx(OT, CYBER_SCHEM_COLOR, 5)
	sound_to(src, sound('sound/machines/twobeep.ogg', volume = 30))
	deck.offer_loot_verb()

/mob/observer/cyberspace/proc/console_botnet()
	var/list/bots = web.bots_of(deck)
	console_print("BOTNET: [length(bots)] machine\s, [web.bot_power(deck)] TFLOPS.", CYBER_SCHEM_COLOR)
	for (var/datum/cyber_bot/B in bots)
		console_print("  [web.nid_of(B.target)]  [cyber_area_name(B.target)]  [B.power() ? "[B.power()] TFLOPS" : "OFFLINE"]", CYBER_SCHEM_COLOR)


// ---------------------------------------------------------------------------
// Сборка в реальном мире
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// собираемый скрипт и сколько времени сборки осталось
	var/singleton/cyber_script/compiling
	var/compile_left = 0
	var/compile_stalled = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_bot/B in web.botnet.Copy())
		if (B.deck == src)
			qdel(B)
	return ..()

/mob/living/carbon/human/proc/cyber_compile_schematic()
	set name = "Compile Schematic"
	set category = "Object"
	set desc = "Compile script source code from a data disk in your hand on your botnet."

	if (incapacitated())
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_cyberdeck()
	if (!deck)
		to_chat(src, SPAN_WARNING("You have no working cyberdeck."))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/have = web.bot_power(deck)
	if (deck.compiling)
		to_chat(src, SPAN_NOTICE("[deck.compiling.name]: [round(deck.compile_left / 10)]s of work left. Botnet: [have]/[deck.compiling.schematic_power] TFLOPS."))
		return
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = get_active_hand()
	if (!istype(drive))
		drive = get_inactive_hand()
	var/list/options = list()
	if (istype(drive))
		for (var/datum/computer_file/data/cyber_schematic/F in drive.stored_files)
			options[F.filename] = F
	if (!length(options))
		to_chat(src, SPAN_WARNING("Hold a data disk with script source code. Your botnet: [have] TFLOPS."))
		return
	var/choice = options[1]
	if (length(options) > 1)
		choice = input(src, "Which source?", "Compile Schematic") as null|anything in options
		if (!choice)
			return
	cyber_compile_file(options[choice])

/// Собрать конкретный исходник с дискеты в руках.
/mob/living/carbon/human/proc/cyber_compile_file(datum/computer_file/data/cyber_schematic/F)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_cyberdeck()
	if (QDELETED(F) || !deck || deck.compiling || incapacitated())
		return
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = F.holder
	if (!istype(drive) || drive.loc != src)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	var/have = web.bot_power(deck)
	if (have < S.schematic_power)
		to_chat(src, SPAN_WARNING("[S.name] needs [S.schematic_power] TFLOPS, your botnet gives [have]. Install bots on [cyber_consoles_for(S.schematic_power - have)] more console\s."))
		return
	if (!drive.remove_file(F))
		to_chat(src, SPAN_WARNING("\The [drive] is write-protected: the source cannot be moved."))
		return
	qdel(F)
	deck.start_compile(S)

/obj/item/organ/internal/augment/active/cyberdeck/proc/start_compile(singleton/cyber_script/S)
	compiling = S
	compile_left = CYBER_COMPILE_TIME
	compile_stalled = FALSE
	var/mob/living/carbon/human/H = wearer()
	if (H)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace;'><b>COMPILING [S.name]</b> :: [S.schematic_power] TFLOPS :: [CYBER_COMPILE_TIME / 10]s</span>")
		playsound(H, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	if (ntnet_global)
		ntnet_global.add_log_with_ids_check("Distributed computation detected across [length(bots())] terminal\s. Probable botnet.")
	addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/bots()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.bots_of(src)

/obj/item/organ/internal/augment/active/cyberdeck/proc/compile_step()
	if (QDELETED(src) || !compiling)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/carbon/human/H = wearer()
	if (web.bot_power(src) < compiling.schematic_power)
		if (!compile_stalled)
			compile_stalled = TRUE
			if (H)
				to_chat(H, SPAN_WARNING("Compilation stalled: the botnet dropped to [web.bot_power(src)]/[compiling.schematic_power] TFLOPS."))
				sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
		addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)
		return
	compile_stalled = FALSE
	compile_left -= CYBER_COMPILE_STEP
	var/list/bots = bots()
	// нагруженные машины видно: экран рвёт, корпус трещит
	var/datum/cyber_bot/busy = pick(bots)
	cyber_malfunction_fx(cyber_anchor(busy.target) || busy.target, CYBER_SCHEM_COLOR, prob(25))
	if (prob(40))
		playsound(get_turf(busy.target), 'sound/machines/dotprinter.ogg', 20, TRUE)
	if (compile_left > 0)
		addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)
		return
	var/singleton/cyber_script/S = compiling
	compiling = null
	var/burned = 0
	for (var/i = 1 to max(1, round(length(bots) / 3)))
		var/datum/cyber_bot/B = pick_n_take(bots)
		if (!B)
			break
		cyber_sparks(B.target, 3)
		qdel(B)
		burned++
	var/obj/item/product = S.compiled(get_turf(H || src))
	if (H)
		H.put_in_hands(product)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace; font-size: 120%;'><b>[S.name] COMPILED.</b></span>")
		to_chat(H, SPAN_NOTICE("Your deck ejects \a [product]. [burned] bot\s burned out."))
		playsound(H, 'sound/machines/synth_yes.ogg', 35, FALSE)
		log_and_message_admins("compiled [S.name] (\the [product]).", H)

#undef CYBER_SCHEM_MAX
#undef CYBER_SCHEM_LIFE
#undef CYBER_SCHEM_FIRST
#undef CYBER_SCHEM_GAP_MIN
#undef CYBER_SCHEM_GAP_MAX
#undef CYBER_SCHEM_GRAB_TIME
#undef CYBER_SCHEM_FILE_SIZE
#undef CYBER_SCHEM_COLOR
#undef CYBER_BOT_CONSOLE
#undef CYBER_BOT_HANDHELD
#undef CYBER_BOT_HEAT
#undef CYBER_COMPILE_TIME
#undef CYBER_COMPILE_STEP
