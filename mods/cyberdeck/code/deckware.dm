// ---------------------------------------------------------------------------
// НАСТРОЙКА ДЕКИ в реальном мире. Своего меню у деки нет: это скучная работа за компьютером.
//  1. Скачать с NTNet программу "deckware" (доступна всем, любой модульный компьютер).
//  2. Выпустить датаджек из нейропорта и щёлкнуть им по этому компьютеру.
//  3. В программе: гнёзда (сохранить скрипт на флешку, прочесть исходник),
//     флешка (расшифровать находку, собрать исходник, поставить готовый скрипт), кэш деки (выписать
//     добычу или сразу собрать), ход сборки, ботнет и бэкдоры. Вкладка Signatures -- коды отделов (gates.dm).
// Дискета -- в другой руке или в гнезде самого компьютера. Кабель держится, пока датаджек в
// руке, а компьютер вплотную. Сидящему в кресле сисопа без кабеля открывается дека кресла, с кабелем -- своя.
// ---------------------------------------------------------------------------
#define CYBER_PLUG_DELAY   (2 SECONDS)
#define CYBER_PLUG_CHECK   (1 SECOND)

/obj/item/cyber_datajack
	/// компьютер, в который воткнут кабель
	var/obj/plugged

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (isobj(A) && get_extension(A, /datum/extension/interactive/ntos))
		plug_into(A, user)
		return TRUE
	return ..()

/obj/item/cyber_datajack/Destroy()
	plugged = null
	return ..()

/obj/item/cyber_datajack/proc/plug_into(obj/O, mob/living/carbon/human/H)
	if (!istype(H) || loc != H || session)
		return
	if (plugged == O)
		unplug("You pull the datajack out of \the [O].")
		return
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os.on)
		to_chat(H, SPAN_WARNING("\The [O] is off."))
		return
	if (!H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	H.visible_message(SPAN_NOTICE("[H] plugs a datajack into \the [O]."), SPAN_NOTICE("You plug the datajack into \the [O]."))
	if (!do_after(H, CYBER_PLUG_DELAY, O) || QDELETED(src) || QDELETED(O) || loc != H || session)
		return
	plugged = O
	playsound(O, 'sound/machines/click.ogg', 30, TRUE)
	addtimer(new Callback(src, PROC_REF(plug_watch)), CYBER_PLUG_CHECK)
	os.ui_interact(H)

/obj/item/cyber_datajack/proc/plug_holds()
	return plugged && !QDELETED(plugged) && ishuman(loc) && !session && get_dist(get_turf(loc), get_turf(plugged)) <= 1

/obj/item/cyber_datajack/proc/plug_watch()
	if (QDELETED(src) || !plugged)
		return
	if (!plug_holds())
		unplug("The datajack comes loose.")
		return
	addtimer(new Callback(src, PROC_REF(plug_watch)), CYBER_PLUG_CHECK, TIMER_UNIQUE)

/obj/item/cyber_datajack/proc/unplug(text)
	plugged = null
	if (ismob(loc) && text)
		to_chat(loc, SPAN_NOTICE(text))

/// Дека человека, чей датаджек воткнут в этот компьютер.
/mob/living/carbon/human/proc/deck_plugged_into(atom/host)
	for (var/obj/item/cyber_datajack/J in list(get_active_hand(), get_inactive_hand()))
		if (J.plugged == host && J.plug_holds())
			return get_cyberdeck()
	var/obj/structure/bed/chair/office/netrunner/N = buckled
	if (istype(N) && host && N.deck && !N.deck.is_broken() && get_dist(src, get_turf(host)) <= 1)
		return N.deck


// ---------------------------------------------------------------------------
// Дискеты. Скрипт на дискете -- файл .NSX: его пишет сборка или кнопка Save, обратно в деку
// ставит Install. Файл перемещается, а не копируется: копия через файловый менеджер пуста.
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_script_file
	filetype = "NSX"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/script_type

/datum/computer_file/data/cyber_script_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_script_file/F = ..()
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_script_file/calculate_size()
	size = initial(size)

/// Имя скрипта, пригодное для файла: диск не принимает пробелов.
/proc/cyber_file_name(singleton/cyber_script/S)
	return replacetext(lowertext(S.name), " ", "_")

/proc/cyber_script_file(singleton/cyber_script/S)
	var/datum/computer_file/data/cyber_script_file/F = new
	F.script_type = S.type
	F.filename = cyber_file_name(S)
	F.stored_data = "\[b\][S.name]\[/b\]\[br\][replacetext(html_encode(S.nfo()), "\n", "\[br\]")]"
	return F

/// Записать файл, не затирая тёзку. Не поместился -- файл удаляется, FALSE.
/proc/cyber_write_file(obj/item/stock_parts/computer/hard_drive/drive, datum/computer_file/F)
	if (!drive || !F)
		return FALSE
	var/base = F.filename
	var/n = 2
	while (drive.find_file_by_name(F.filename))
		F.filename = "[base]_[n++]"
	if (drive.create_file(F))
		return TRUE
	qdel(F)
	return FALSE

/// Носитель под рукой: дискета или кристалл в руке, иначе в гнезде компьютера, куда воткнут кабель.
/mob/living/carbon/human/proc/cyber_data_disk(atom/host)
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in list(get_active_hand(), get_inactive_hand()))
		return D
	if (!host)
		for (var/obj/item/cyber_datajack/J in list(get_active_hand(), get_inactive_hand()))
			if (J.plug_holds())
				host = J.plugged
	return host ? (locate(/obj/item/stock_parts/computer/hard_drive/portable) in host.contents) : null

/obj/item/organ/internal/augment/active/cyberdeck
	/// гнёзда опечатаны: скрипты не поставить и не снять (дека ИИ)
	var/sealed = FALSE

/// Скрипт ушёл из гнезда на дискету.
/obj/item/organ/internal/augment/active/cyberdeck/proc/drop_script(slot)
	scripts[slot] = null

/// Все эти действия возвращают текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/save_script(slot, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = scripts[slot]
	if (!S)
		return "That bay is empty."
	if (!cyber_write_file(drive, cyber_script_file(S)))
		return "The crystal refuses the file: no space or write protection."
	drop_script(slot)
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S)
		return "The image is empty."
	for (var/singleton/cyber_script/old in scripts)
		if (old.same_line(S))
			return old == S ? "[S.name] is already installed." : "[S.name] and [old.name] are the same program. The deck will not hold both."
	var/slot = scripts.Find(null)
	if (!slot)
		return "Every script bay is taken."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the script cannot be moved."
	qdel(F)
	scripts[slot] = S
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_loot(index, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/datum/L = loot[index]
	if (!cyber_write_file(drive, cyber_loot_file(L)))
		return "The crystal refuses [cyber_loot_name(L)]: no space or write protection."
	loot.Cut(index, index + 1)
	return null

/// Исходник в кэше деки: сама схематика или военный файл с кодом внутри.
/proc/cyber_loot_script(singleton/L)
	var/singleton/cyber_mil_file/M = L
	if (istype(M))
		return M.source ? GET_SINGLETON(M.source) : null
	return istype(L, /singleton/cyber_script) ? L : null


// ---------------------------------------------------------------------------
// Программа
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_deckware
	filename = "deckware"
	filedesc = "Neural Deck Configurator"
	extended_desc = "Service utility for cranial cyberdecks: script bays, data crystals, compiler. Requires a wired neuroport connection."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "wrench"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware
	name = "Neural Deck Configurator"
	var/template = "mods-cyber_deckware.tmpl"
	var/ui_height = 720
	/// FALSE -- программа работает и без деки: fill_deck() и deck_topic() получают null
	var/needs_deck = TRUE
	/// открытая вкладка: deck или sign
	var/tab = "deck"

/datum/nano_module/program/cyber_deckware/proc/get_host()
	var/datum/extension/interactive/ntos/os = (program && program.computer) ? program.computer : get_extension(nano_host(), /datum/extension/interactive/ntos)
	return os ? os.get_physical_host() : null

/datum/nano_module/program/cyber_deckware/proc/get_deck(mob/living/carbon/human/H)
	if (!istype(H) || H.incapacitated())
		return null
	return H.deck_plugged_into(get_host())

/datum/nano_module/program/cyber_deckware/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(user)
	data["linked"] = deck ? TRUE : FALSE
	if (deck || !needs_deck)
		fill_deck(data, deck, user)

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, template, name, 620, ui_height, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/datum/nano_module/program/cyber_deckware/proc/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	var/power = web.bot_power(deck)
	data["deck"] = deck.name
	data["tab"] = tab
	if (tab == "sign")
		fill_signatures(data, deck)
	data["integrity"] = deck.integrity_percent()
	data["heat"] = round(deck.heat)
	data["max_heat"] = deck.max_heat
	data["sealed"] = deck.sealed
	data["power"] = power

	var/list/bays = list()
	for (var/i = 1 to deck.script_bays)
		var/singleton/cyber_script/S = deck.scripts[i]
		bays += list(list(
			"slot" = i,
			"name" = S ? S.title() : null,
			"heat" = S ? S.heat : 0,
			"cooldown" = S ? round(S.cooldown / 10) : 0
		))
	data["bays"] = bays

	data["compiling"] = deck.compiling ? deck.compiling.title() : null
	if (deck.compiling)
		data["progress"] = round(100 - deck.compile_left * 100 / cyber_compile_work(deck.compiling))
		data["left"] = cyber_clock(max(0, deck.compile_left) / max(1, power) * 10)
		data["stalled"] = power <= 0

	data["decoding"] = deck.decoding ? deck.decoding.label() : null
	data["decoded"] = deck.decode_progress()
	data["decode_left"] = deck.decode_eta()
	deck.read_ciphers()
	var/list/cache = list()
	for (var/i = 1 to length(deck.loot))
		var/singleton/cyber_script/S = cyber_loot_script(deck.loot[i])
		cache += list(list(
			"index" = i,
			"name" = cyber_loot_name(deck.loot[i]),
			"source" = S ? TRUE : FALSE,
			"cipher" = istype(deck.loot[i], /datum/cyber_cipher),
			"need" = S ? cyber_compile_work(S) : 0,
			"can" = S && !deck.compiling && power > 0
		))
	data["cache"] = cache
	data["cache_max"] = deck.loot_max

	data["disk"] = drive ? drive.name : null
	if (drive)
		data["disk_used"] = drive.used_capacity
		data["disk_max"] = drive.max_capacity
		var/has_bay = deck.spare_bay()                     // aicore.dm
		var/list/files = list()
		for (var/datum/computer_file/F in drive.stored_files)
			var/datum/computer_file/data/cyber_schematic/C = F
			var/datum/computer_file/data/cyber_script_file/X = F
			var/singleton/cyber_script/S
			if (istype(C))
				S = C.get_script()
				if (!S && C.cipher)
					files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "cipher" = TRUE, "need" = 0, "can" = !deck.decoding))
					continue
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = TRUE, "script" = FALSE, "need" = S ? cyber_compile_work(S) : 0, "can" = S && !deck.compiling && power > 0))
			else if (istype(X))
				S = GET_SINGLETON(X.script_type)
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = TRUE, "need" = 0, "can" = S && (S.stock_max ? (deck.takes_files() && deck.code[S] < S.stock_max) : (has_bay && !deck.has_version(S)))))
			else if (istype(F, /datum/computer_file/data/cyber_key))
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "need" = 0, "can" = TRUE))
			else if (istype(F, /datum/computer_file/data/cyber_specimen))
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "alive" = TRUE, "need" = 0, "can" = TRUE))
		data["files"] = files

	var/list/net = list()
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		var/tflops = B.power()
		net += list(list("kind" = "bot", "id" = web.nid_of(B.target), "area" = cyber_area_name(B.target), "state" = tflops ? "[tflops] TFLOPS" : "OFFLINE"))
	for (var/datum/cyber_backdoor/B in deck.backdoors)
		if (!QDELETED(B.target))
			net += list(list("kind" = "backdoor", "key" = "\ref[B]", "id" = istype(B, /datum/cyber_backdoor/flesh) ? B.label() : web.nid_of(B.target), "area" = cyber_area_name(B.target), "state" = B.active_until ? "OPEN" : "SLEEPING"))
	data["net"] = net

/datum/nano_module/program/cyber_deckware/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	var/mob/living/carbon/human/H = usr
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(H)
	return (deck || !needs_deck) ? deck_topic(href_list, deck, H) : TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/proc/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/act = href_list["act"]
	if (act == "tab")
		tab = href_list["tab"] == "sign" ? "sign" : "deck"
		return TOPIC_REFRESH
	if (act == "code")
		enter_signature(deck, H)           // gates.dm
		return TOPIC_REFRESH
	var/denial
	if (href_list["slot"])
		var/slot = text2num(href_list["slot"])
		if (!isnum(slot) || slot != round(slot) || slot < 1 || slot > deck.script_bays)
			return TOPIC_HANDLED
		denial = bay_act(act, slot, deck, H)
	else if (href_list["cache"])
		var/index = text2num(href_list["cache"])
		if (!isnum(index) || index != round(index) || index < 1 || index > length(deck.loot))
			return TOPIC_REFRESH
		denial = cache_act(act, index, deck, H)
	else if (href_list["file"])
		denial = file_act(act, text2num(href_list["file"]), deck, H)
	else if (act == "key")
		denial = write_key(locate(href_list["door"]) in deck.backdoors, H)
	if (denial)
		to_chat(H, SPAN_WARNING(denial))
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/proc/write_key(datum/cyber_backdoor/B, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	if (!drive)
		return "No data crystal."
	if (!istype(B) || QDELETED(B.target))
		return "That backdoor is gone."
	var/datum/computer_file/data/cyber_key/F = new
	F.door = B
	F.filename = "door_[rand(1000, 9999)]"
	F.stored_data = "[B.label()]"
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the key: no space or write protection."
	playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)

/datum/nano_module/program/cyber_deckware/proc/bay_act(act, slot, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (act)
		if ("source")
			var/singleton/cyber_script/S = deck.scripts[slot]
			if (S)
				to_chat(H, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))
	if (deck.sealed)
		return
	switch (act)
		if ("save")
			var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
			return drive ? deck.save_script(slot, drive) : "No data crystal."

/datum/nano_module/program/cyber_deckware/proc/cache_act(act, index, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (act)
		if ("write")
			var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
			if (!drive)
				return "No data crystal."
			var/what = cyber_loot_name(deck.loot[index])
			. = deck.write_loot(index, drive)
			if (!.)
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
				cyber_log("wrote a stolen file ([what]) to \the [drive].", H)
		if ("decode")
			var/datum/cyber_cipher/C = deck.loot[index]
			. = deck.decode_denial(C)
			if (!.)
				deck.start_decode(C)
		if ("compile")
			var/singleton/cyber_script/S = cyber_loot_script(deck.loot[index])
			. = deck.compile_denial(S)
			if (!.)
				deck.loot.Cut(index, index + 1)
				deck.start_compile(S)

/datum/nano_module/program/cyber_deckware/proc/file_act(act, uid, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	if (!drive)
		return "No data crystal."
	for (var/datum/computer_file/F in drive.stored_files)
		if (F.uid != uid)
			continue
		if (act == "decode" && istype(F, /datum/computer_file/data/cyber_schematic))
			var/datum/computer_file/data/cyber_schematic/X = F
			X.get_script()
			. = deck.decode_denial(X.cipher)
			if (!.)
				deck.start_decode(X.cipher)
		else if (act == "compile" && istype(F, /datum/computer_file/data/cyber_schematic))
			var/datum/computer_file/data/cyber_schematic/C = F
			var/singleton/cyber_script/S = C.get_script()
			. = deck.compile_denial(S)
			if (.)
				return
			if (!drive.remove_file(C))
				return "The crystal is write-protected: the source cannot be moved."
			qdel(C)
			deck.start_compile(S)
		else if (act == "install" && deck.takes_files() && istype(F, /datum/computer_file/data/cyber_script_file))
			return deck.install_file(F, drive)
		else if (act == "install" && istype(F, /datum/computer_file/data/cyber_key))
			return deck.install_key(F, drive)
		else if (act == "release" && istype(F, /datum/computer_file/data/cyber_specimen))
			var/datum/computer_file/data/cyber_specimen/E = F
			. = E.release(get_host(), H)
			if (!. && drive.remove_file(E))
				qdel(E)
		return

#undef CYBER_PLUG_DELAY
#undef CYBER_PLUG_CHECK
