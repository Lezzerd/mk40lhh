// ---------------------------------------------------------------------------
// СХЕМАТИКИ СКРИПТОВ И БОТНЕТ.
//  1. НАЙТИ. Обрывки исходников сами всплывают в Сети, пока в ней есть раннеры. Видны
//     вблизи; PING и SCAN показывают направление. За пределами станции (через
//     нет-станцию) они попадаются вдвое чаще.
//  2. ЗАБРАТЬ. GRAB вплотную, CYBER_SCHEM_GRAB_TIME не отходить. Схематика ложится в кэш
//     деки (общий с военными чертежами); разрыв связи портит её с шансом 50%.
//  3. ВЫНЕСТИ. Программа deckware пишет её на дискету. Осмотр дискеты показывает, сколько
//     вычислительной мощности просит сборка.
//     Найденный код неизвестен, пока его не расшифруют в той же программе (cipher.dm).
//  4. БОТНЕТ. INSTALL BOTNET <NID> на взломанную консоль (10 TFLOPS) или КПК (5). Боты
//     живут и после выхода из Сети. Их убивают антивирус, SCRUB и поломка консоли,
//     а внимательный техник видит их в журнале консоли.
//  5. СОБРАТЬ. Там же, в deckware, с дискеты или прямо из кэша: считает ботнет любой
//     силы: труд = schematic_power x CYBER_COMPILE_TIME, время = труд / мощность. Ботнет
//     погас -- сборка ждёт. Итог -- файл скрипта на дискете, а без неё чип; треть ботов сгорает.
//
// Скрипт попадает в находки, если у него задан schematic_weight. Каждый -- ОДИН на раунд: забрали -- больше не
// всплывёт (taken_code, сюда же исходники с военных баз), истлел нетронутым -- вернулся в общую кучу.
// ---------------------------------------------------------------------------
#define CYBER_SCHEM_MAX        3
#define CYBER_SCHEM_HOME       80            // %, что обрывок с родным отделом всплывёт там
#define CYBER_SCHEM_LIFE       (6 MINUTES)
#define CYBER_SCHEM_FIRST      (3 MINUTES)
#define CYBER_SCHEM_GAP_MIN    (3 MINUTES)
#define CYBER_SCHEM_GAP_MAX    (6 MINUTES)
#define CYBER_SCHEM_GRAB_TIME  (5 SECONDS)
#define CYBER_SCHEM_FILE_SIZE  4
#define CYBER_SCHEM_COLOR      "#6cd8b8"
#define CYBER_BOT_CONSOLE      10            // TFLOPS с обычного процессора
#define CYBER_BOT_CPU          5             // TFLOPS на единицу processing_power: 5 КПК, 10 консоль, 20 фотонный
#define CYBER_CPU_WEAR         (1 MINUTE)    // работы под нагрузкой на единицу износа; отказ на 50
#define CYBER_COMPILE_TIME     90            // секунд, если мощность ботнета равна schematic_power
#define CYBER_COMPILE_STEP     (3 SECONDS)

/singleton/cyber_script
	/// вес находки в Сети; 0 -- схематики не бывает
	var/schematic_weight = 0
	/// сколько TFLOPS нужно, чтобы собрать скрипт
	var/schematic_power = 30
	/// начала путей отсеков, где этот обрывок обычно всплывает; пусто -- где угодно
	var/list/schematic_home

/// Что выдаёт сборка.
/singleton/cyber_script/proc/compiled_file()
	return cyber_script_file(src)


// ---------------------------------------------------------------------------
// Скрипты, которые можно получить только сборкой (вместе с TAPEWORM и BACKDOOR)
// ---------------------------------------------------------------------------


// Лёд для имплантов тоже пишут из исходников: сборка выдаёт файл .ICE для
// стола реконфигурации. Команды нет, в деку такое не ставится. Уровни льда -- body_ice.dm.
/singleton/cyber_script/ice_image
	/// какой лёд собирается
	var/ice_type

/singleton/cyber_script/ice_image/compiled_file()
	return cyber_ice_file(ice_type)

/singleton/cyber_script/ice_image/black
	name = "BLACK ICE"
	desc = "Lethal ICE for implants. Compiles into an image for a neural reconfiguration table."
	hand_color = CYBER_COLOR_ICE_BLACK
	schematic_weight = 5
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/black

/singleton/cyber_script/ice_image/military
	name = "MILITARY ICE"
	desc = "Fleet ICE for implants. Compiles into an image for a neural reconfiguration table."
	hand_color = CYBER_COLOR_MIL
	schematic_weight = 2
	schematic_power = 90
	ice_type = /singleton/cyber_body_ice/black/military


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
	web.refresh_around(spot)
	spot = null
	return ..()

/singleton/cyber_web
	var/list/schematics = list()
	/// исходники, которые кто-то уже унёс
	var/list/taken_code = list()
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
	if (!aboard(lucky.z))                  // на выезде свои находки: den.dm, darkweb.dm
		return
	next_schematic = world.time + rand(CYBER_SCHEM_GAP_MIN, CYBER_SCHEM_GAP_MAX)
	spawn_schematic(lucky.z)

/// Исходники, которых ещё никто не забрал и которые сейчас нигде не лежат.
/singleton/cyber_web/proc/loose_code()
	. = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.schematic_weight && !(S in taken_code))
			.[S] = S.schematic_weight
	for (var/datum/cyber_schematic/F in schematics)
		. -= F.script

/// Пол станции в отсеке, путь которого начинается с одного из prefixes.
/singleton/cyber_web/proc/home_turf(list/prefixes)
	for (var/i = 1 to 2000)
		var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), pick(GLOB.using_map.station_levels))
		if (!istype(T, /turf/simulated/floor))
			continue
		var/where = "[T.loc.type]"
		for (var/prefix in prefixes)
			if (findtext(where, prefix) == 1 && can_enter(T) && !fortress_turfs[T])
				return T
	return null

/// Выбросить обрывок на уровень z (или точно на тайл at).
/singleton/cyber_web/proc/spawn_schematic(zlevel, turf/at)
	var/list/pool = loose_code()
	if (!length(pool))                     // всё уже разобрали
		return null
	var/singleton/cyber_script/what = pickweight(pool)
	if (!at && length(what.schematic_home) && prob(CYBER_SCHEM_HOME))
		at = home_turf(what.schematic_home)
	if (!at)
		for (var/i = 1 to 300)
			var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), zlevel)
			if (istype(T, /turf/simulated/floor) && can_enter(T) && !fortress_turfs[T])
				at = T
				break
	if (!at)
		return null
	var/datum/cyber_schematic/F = new
	F.spot = at
	F.script = what
	F.expire = world.time + CYBER_SCHEM_LIFE
	schematics += F
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z == at.z && get_dist(R, at) <= CYBER_PING_RANGE * 2)
			R.console_print("Your deck catches a stray checksum: unsigned source code is drifting nearby.", CYBER_SCHEM_COLOR)
			sound_to(R, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
	refresh_around(at)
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
		var/image/I = schematic_image(S.spot)
		shown_schematics[S] = I
		client.images += I
	prune(shown_schematics, keep)

/mob/observer/cyberspace/proc/schematic_image(turf/T)
	var/image/I = image(CYBER_ICON, T, "schematic")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_NODE
	I.color = CYBER_CIPHER_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/image/label = image(loc = T)
	label.plane = CYBER_PLANE_TEXT
	label.color = CYBER_CIPHER_COLOR
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, "UNKNOWN", 30)
	I.overlays += label
	animate(I, pixel_y = 5, time = 12, loop = -1, easing = SINE_EASING)
	animate(pixel_y = -2, time = 12, easing = SINE_EASING)
	return I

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
				console_error("The TRAINER script is not loaded in your deck.")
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
		for (var/turf/T in range(1, src))
			var/datum/cyber_defense/D = web.defense_at(T)
			if (D?.touched(src))
				return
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
	var/datum/cyber_cipher/C = new (S.script)
	web.taken_code |= S.script
	deck.loot += C
	cyber_ring(S.spot, CYBER_SCHEM_COLOR, 6, 8)
	cyber_title("UNKNOWN CODE", C.mark, CYBER_CIPHER_COLOR)
	command_flash()
	sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 35))
	console_print("[C.label()] is in your deck cache.", CYBER_COLOR_LINKED)
	cyber_log("grabbed an encrypted schematic ([S.script.name]).", src)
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
	filename = "[cyber_file_name(S)]_src"
	stored_data = "\[b\][S.name]\[/b\]\[br\][replacetext(html_encode(S.nfo()), "\n", "\[br\]")]\[br\]\[br\]Work to compile: \[b\][cyber_compile_work(S)] TFLOPS*s\[/b\]."

/// Сколько очков обработки просит сборка, TFLOPS x секунды.
/proc/cyber_compile_work(singleton/cyber_script/S)
	return S.schematic_power * CYBER_COMPILE_TIME


/proc/cyber_loot_name(datum/L)
	var/datum/cyber_cipher/C = L
	if (istype(C))
		return C.label()
	var/datum/cyber_imprint/P = L
	if (istype(P))
		return "pass of [P.owner]"
	var/singleton/cyber_mil_file/M = L
	if (istype(M))
		return M.name
	var/singleton/cyber_skill_image/I = L
	if (istype(I))
		return "[I.name] skill image"
	var/singleton/cyber_specimen/E = L
	if (istype(E))
		return "[E.name] archive"
	var/singleton/cyber_script/S = L
	return istype(S) ? "[S.title()] schematic" : "unknown file"

/// Новый файл для носителя из добычи в кэше деки.
/proc/cyber_loot_file(datum/L)
	var/datum/cyber_cipher/C = L
	if (istype(C))
		var/datum/computer_file/data/cyber_schematic/X = new
		X.lock(C)
		return X
	var/datum/cyber_imprint/P = L
	if (istype(P))
		return P.as_file()
	var/singleton/cyber_mil_file/M = L
	if (istype(M) && !M.source)
		var/datum/design/D = M.get_design()
		return D.file.clone()
	if (istype(L, /singleton/cyber_skill_image))
		return cyber_skill_file(L)
	if (istype(L, /singleton/cyber_specimen))
		var/datum/computer_file/data/cyber_specimen/E = new
		E.setup(L)
		return E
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
		var/singleton/cyber_script/S = F.get_script()
		if (!S)
			continue
		to_chat(user, SPAN_NOTICE("Its label glows: <b>[S.title()]</b> source code. Work to compile: <b>[cyber_compile_work(S)] TFLOPS*s</b>."))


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

/// TFLOPS этого бота сейчас: без питания, без NTNet или с мёртвым процессором -- ноль.
/datum/cyber_bot/proc/power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(target)
	if (!N || N.is_dead(target) || !web.ntnet_on(get_z(target)))
		return 0
	if (!istype(target, /obj/machinery/computer/modular) && !istype(target, /obj/item/modular_computer))
		return CYBER_BOT_CONSOLE                     // у старой консоли процессора-детали нет
	var/obj/item/stock_parts/computer/processor_unit/CPU = locate(PART_CPU) in target
	if (!CPU || !CPU.enabled || CPU.is_failing())
		return 0
	// до порога сбоев считает в полную силу, дальше слабеет: перед отказом остаётся меньше половины
	var/worn = max(0, CPU.get_damage_value() - CPU.damage_malfunction) / max(1, CPU.damage_failure - CPU.damage_malfunction)
	return max(1, round(CPU.processing_power * CYBER_BOT_CPU * (1 - 0.6 * worn), 1))

/datum/cyber_bot
	/// сколько процессор отработал с последней отметины
	var/strain = 0

/// Машина считала time: процессор изнашивается.
/datum/cyber_bot/proc/wear(time)
	strain += time
	if (strain < CYBER_CPU_WEAR || QDELETED(target))
		return
	strain -= CYBER_CPU_WEAR
	var/obj/item/stock_parts/computer/processor_unit/CPU = locate(PART_CPU) in target
	if (!CPU || CPU.is_failing())
		return
	CPU.damage_health(1)
	if (!CPU.is_failing())
		return
	note("processor failure")
	cyber_sparks(target, 3)
	if (!QDELETED(deck))
		deck.tell("PROCESSOR FAILURE: [cyber_area_name(target)].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')

/// Ботнет отработал time на деку.
/obj/item/organ/internal/augment/active/cyberdeck/proc/wear_bots(time)
	if (bot_mode != "compute" || mode_until > world.time)
		return
	for (var/datum/cyber_bot/B in bots())
		if (B.power())
			B.wear(time)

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
		if (!QDELETED(B) && P.has_turf(B.target))
			B.burn(null, "antivirus")

/// SCRUB вычищает ботов и бэкдоры вокруг.
/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/count = 0
	for (var/datum/cyber_bot/B in user.web.botnet.Copy())
		if (!QDELETED(B) && B.deck != user.deck && B.deck != user.sysop_chair?.deck && get_z(B.target) == user.z && get_dist(user, get_turf(B.target)) <= 10)
			B.burn(user, "SCRUB")
			count++
	for (var/datum/cyber_backdoor/D in user.web.backdoors.Copy())
		if (D.deck != user.deck && get_z(D.target) == user.z && get_dist(user, get_turf(D.target)) <= 10)
			D.wiped("scrubbed by the sysop")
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
	if (!deck.can_take(CYBER_BOT_HEAT))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(CYBER_BOT_HEAT)
	var/datum/cyber_bot/B = deck.plant_bot(O)          // botnet_hands.dm
	console_print("BOT online on [web.nid_of(O)]: +[B.power()] TFLOPS. Botnet total: [web.bot_power(deck)] TFLOPS.", CYBER_COLOR_LINKED)
	cyber_ring(OT, CYBER_SCHEM_COLOR, 4, 7)
	data_stream_fx(OT, CYBER_SCHEM_COLOR, 5)
	sound_to(src, sound('sound/machines/twobeep.ogg', volume = 30))

/mob/observer/cyberspace/proc/console_botnet()
	var/list/bots = web.bots_of(deck)
	console_print("BOTNET: [length(bots)] machine\s, [deck.raw_power()] TFLOPS, [deck.mode_until > world.time ? "restarting" : lowertext(cyber_bot_modes()[deck.bot_mode])].", CYBER_SCHEM_COLOR)
	for (var/datum/cyber_bot/B in bots)
		console_print("  [web.nid_of(B.target)]  [cyber_area_name(B.target)]  [B.power() ? "[B.power()] TFLOPS" : "OFFLINE"]", CYBER_SCHEM_COLOR)


// ---------------------------------------------------------------------------
// Сборка в реальном мире
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// собираемый скрипт и сколько труда осталось, TFLOPS x секунды
	var/singleton/cyber_script/compiling
	var/compile_left = 0
	var/compile_stalled = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_bot/B in web.botnet.Copy())
		if (B.deck == src)
			qdel(B)
	return ..()

/// Почему сборку нельзя начать; null -- можно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/compile_denial(singleton/cyber_script/S)
	if (!istype(S))
		return "The source is unreadable."
	if (compiling)
		return "The deck is already compiling [compiling.name]."
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.bot_power(src) <= 0)
		return "Compilation runs on a botnet, and none of your machines is online."
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/start_compile(singleton/cyber_script/S)
	compiling = S
	compile_left = cyber_compile_work(S)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	compile_stalled = FALSE
	var/mob/living/carbon/human/H = wearer()
	if (H)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace;'><b>COMPILING [S.name]</b> :: [compile_left] TFLOPS*s :: [cyber_clock(compile_left / max(1, web.bot_power(src)) * 10)]</span>")
		playsound(H, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/bots()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.bots_of(src)

/obj/item/organ/internal/augment/active/cyberdeck/proc/compile_step()
	if (QDELETED(src) || !compiling)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/carbon/human/H = wearer()
	var/power = web.bot_power(src)
	if (power <= 0)
		if (!compile_stalled)
			compile_stalled = TRUE
			if (H)
				to_chat(H, SPAN_WARNING("Compilation stalled: the botnet is not computing."))
				sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
		addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)
		return
	compile_stalled = FALSE
	compile_left -= power * CYBER_COMPILE_STEP / 10
	wear_bots(CYBER_COMPILE_STEP)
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
		if (istype(B, /datum/cyber_bot/core))      // aicore.dm
			continue
		cyber_sparks(B.target, 3)
		qdel(B)
		burned++
	if (H)
		playsound(H, 'sound/machines/synth_yes.ogg', 35, FALSE)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace; font-size: 120%;'><b>[S.name] COMPILED.</b></span>")
	// есть куда писать -- файл ложится туда, иначе дека выплёвывает новую флешку
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H ? H.cyber_data_disk() : own_disk()
	if (drive && cyber_write_file(drive, S.compiled_file()))
		if (!H)
			tell("[S.name] COMPILED. It is in your scratch space.", CYBER_SCHEM_COLOR, 'sound/machines/synth_yes.ogg')
			return
		to_chat(H, SPAN_NOTICE("The image is written to \the [drive]. [burned] bot\s burned out."))
		cyber_log("compiled [S.name] (to \the [drive]).", H)
		return
	if (!H && own_disk())                              // на пол рядом с ядром не плюём
		tell("No room in the scratch space for [S.name]. Delete something and compile it again.", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
		loot += S
		return
	var/obj/item/product = new /obj/item/stock_parts/computer/hard_drive/portable/cyber(get_turf(H || src), S.type)
	if (H)
		H.put_in_hands(product)
		to_chat(H, SPAN_NOTICE("Your deck ejects \a [product]. [burned] bot\s burned out."))
		cyber_log("compiled [S.name] (\the [product]).", H)

#undef CYBER_SCHEM_MAX
#undef CYBER_SCHEM_LIFE
#undef CYBER_SCHEM_FIRST
#undef CYBER_SCHEM_GAP_MIN
#undef CYBER_SCHEM_GAP_MAX
#undef CYBER_SCHEM_GRAB_TIME
#undef CYBER_SCHEM_FILE_SIZE
#undef CYBER_SCHEM_COLOR
#undef CYBER_BOT_CONSOLE
#undef CYBER_BOT_CPU
#undef CYBER_CPU_WEAR
#undef CYBER_COMPILE_TIME
#undef CYBER_COMPILE_STEP
