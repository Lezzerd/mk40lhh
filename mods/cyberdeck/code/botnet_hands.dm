// ---------------------------------------------------------------------------
// БОТНЕТ РУКАМИ: бот на машину без выхода в Сеть. Взлом не нужен, кто стоит у клавиатуры, тот уже внутри.
//  * датаджек: кабель в компьютер, botctl, Install. Долго, зато сразу;
//  * флешка: botctl пишет на неё установщик .RUN, флешкой щёлкают по любой консоли, ноутбуку или КПК. Быстро,
//    дека и имплант не нужны: отнести может кто угодно. То же самое делает файловый менеджер, если флешка вставлена.
//    Один файл -- одна машина. Жар дека платит при записи.
// Бот такой же, как поставленный из Сети (schematics.dm). След: журнал консоли, отпечатки, сам файл на флешке.
// ---------------------------------------------------------------------------
#define CYBER_BOT_JACK_TIME    (15 SECONDS)
#define CYBER_BOT_FLASH_TIME   (6 SECONDS)

/obj/item/organ/internal/augment/active/cyberdeck
	/// идёт установка через датаджек
	var/seeding = FALSE

/// Почему на машину бота не поставить; null -- можно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/bot_denial(obj/O)
	if (!istype(O, /obj/machinery/computer) && !istype(O, /obj/item/modular_computer))
		return "It runs on consoles and handhelds only."
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || N.is_dead(O))
		return "\The [O] does not respond."
	for (var/datum/cyber_bot/B in web.bots_of(src))
		if (B.target == O)
			return "That machine already works for you."
	return null

/// Поставить бота: общая часть для Сети, датаджека и флешки.
/obj/item/organ/internal/augment/active/cyberdeck/proc/plant_bot(obj/O)
	var/datum/cyber_bot/B = new (O, src)
	var/obj/machinery/computer/C = O
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - unknown background process, processor load 80%")
	return B


// ---------------------------------------------------------------------------
// Датаджек
// ---------------------------------------------------------------------------
/datum/nano_module/program/cyber_deckware/botctl/proc/seed_host(obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	set waitfor = FALSE
	var/obj/O = get_host()
	if (!O || deck.seeding)
		return
	var/denial = deck.bot_denial(O)
	if (!denial && !deck.can_take(CYBER_BOT_HEAT))
		denial = "The deck is overheating. Wait for it to cool."
	if (denial)
		to_chat(H, SPAN_WARNING(denial))
		return
	deck.seeding = TRUE
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	var/done = do_after(H, CYBER_BOT_JACK_TIME, O)
	if (QDELETED(deck))
		return
	deck.seeding = FALSE
	// за это время могли выдернуть кабель, выключить машину или поставить бота из Сети
	if (!done || QDELETED(O) || QDELETED(H) || H.deck_plugged_into(O) != deck || deck.bot_denial(O) || !deck.can_take(CYBER_BOT_HEAT))
		return
	deck.add_heat(CYBER_BOT_HEAT)
	deck.plant_bot(O)
	O.add_fingerprint(H)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	cyber_log("installed a bot on \the [O] by datajack.", H, get_turf(O))


// ---------------------------------------------------------------------------
// Флешка
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_seeder
	filename = "update"
	filetype = "RUN"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	/// weakref деки, на которую будет работать машина
	var/controller

/datum/computer_file/data/cyber_seeder/clone(rename = 0)
	var/datum/computer_file/data/cyber_seeder/F = ..()
	F.controller = null
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_seeder/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_seeder/cyber_readout()
	return controller ? list("[filename].RUN", stored_data, CYBER_COLOR_LINKED) : null

/datum/computer_file/data/cyber_seeder/proc/get_deck()
	var/weakref/W = controller
	var/obj/item/organ/internal/augment/active/cyberdeck/D = istype(W) ? W.resolve() : null
	return QDELETED(D) ? null : D

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_seeder(obj/item/stock_parts/computer/hard_drive/portable/drive)
	if (!drive)
		return "No data crystal."
	if (!can_take(CYBER_BOT_HEAT))
		return "The deck is overheating. Wait for it to cool."
	var/datum/computer_file/data/cyber_seeder/F = new
	F.controller = weakref(src)
	F.stored_data = "One machine. Runs on contact. Reports to: [name]."
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the file: no space or write protection."
	add_heat(CYBER_BOT_HEAT)
	return null

/obj/item/stock_parts/computer/hard_drive/portable/resolve_attackby(atom/A, mob/living/user, click_params)
	if (istype(A, /obj/machinery/computer) || istype(A, /obj/item/modular_computer))
		for (var/datum/computer_file/data/cyber_seeder/F in stored_files)
			if (!F.controller)
				continue
			if (run_seeder(F, A, user))
				return TRUE
			break
	return ..()

/// FALSE -- человек хочет просто вставить флешку.
/obj/item/stock_parts/computer/hard_drive/portable/proc/run_seeder(datum/computer_file/data/cyber_seeder/F, obj/O, mob/living/user)
	// во что флешка вставляется, там её могли нести не за этим
	if (get_extension(O, /datum/extension/interactive/ntos))
		var/choice = alert(user, "[F.filename].[F.filetype]", name, "Run", "Insert", "Cancel")
		if (choice == "Insert")
			return FALSE
		if (choice != "Run")
			return TRUE
	if (!in_hands_of(user) || QDELETED(O) || !user.Adjacent(O))
		return TRUE
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = F.get_deck()
	var/denial = deck ? deck.bot_denial(O) : "Nobody answers at the other end."
	if (denial)
		to_chat(user, SPAN_WARNING(denial))
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] holds \the [src] to \the [O]."), SPAN_NOTICE("You hold \the [src] to \the [O]."))
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (!do_after(user, CYBER_BOT_FLASH_TIME, O) || !in_hands_of(user) || QDELETED(O) || QDELETED(F) || !(F in stored_files))
		return TRUE
	deck = F.get_deck()
	if (!deck || deck.bot_denial(O))
		return TRUE
	if (!remove_file(F))
		to_chat(user, SPAN_WARNING("\The [src] is write-protected."))
		return TRUE
	qdel(F)
	deck.plant_bot(O)
	O.add_fingerprint(user)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("\The [O] blinks once and goes on as before."))
	cyber_log("installed a bot on \the [O] from a flash drive.", user, get_turf(O))
	return TRUE

/// Установщик забирают файловым менеджером с вставленной флешки: копии у него нет, он сразу ставится на эту машину.
/obj/item/stock_parts/computer/hard_drive/portable/proc/pull_seeder(datum/computer_file/data/cyber_seeder/F, obj/O, mob/user, datum/computer_file/program/filemanager/PRG)
	set waitfor = FALSE
	if (pulling_seeder)
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = F.get_deck()
	var/denial = deck ? deck.bot_denial(O) : "Nobody answers at the other end."
	if (!denial && read_only)
		denial = "The crystal is write-protected."
	if (denial)
		PRG.error = denial
		SStgui.update_uis(PRG.NM)
		return
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	pulling_seeder = TRUE
	// раннер и ИИ работают с машиной издалека: им стоять рядом не нужно
	var/done = !isliving(user) || !user.Adjacent(O) || do_after(user, CYBER_BOT_FLASH_TIME, O)
	pulling_seeder = FALSE
	if (!done || QDELETED(src) || QDELETED(O) || QDELETED(F) || !(F in stored_files) || !(src in O.GetAllContents()))
		return
	deck = F.get_deck()
	if (!deck || deck.bot_denial(O) || !remove_file(F))
		return
	qdel(F)
	deck.plant_bot(O)
	if (isliving(user) && user.Adjacent(O))
		O.add_fingerprint(user)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("\The [O] blinks once and goes on as before."))
	cyber_log("installed a bot on \the [O] through its file manager.", user, get_turf(O))
	if (!QDELETED(PRG))
		SStgui.update_uis(PRG.NM)

/obj/item/stock_parts/computer/hard_drive/portable
	var/pulling_seeder = FALSE

/datum/nano_module/program/computer_filemanager/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if (action == "PRG_copyfromusb" && ui && !ui.closing && ui.user == usr && ui.status == STATUS_INTERACTIVE && istext(params["name"]))
		var/datum/computer_file/program/filemanager/PRG = program
		var/obj/item/stock_parts/computer/hard_drive/portable/drive = get_portable_drive()
		var/datum/computer_file/data/cyber_seeder/F = drive?.find_file_by_name(params["name"])
		var/obj/O = PRG?.computer?.get_physical_host()
		if (O && istype(F) && F.controller)
			drive.pull_seeder(F, O, ui.user, PRG)
			return TRUE
	return ..()

#undef CYBER_BOT_JACK_TIME
#undef CYBER_BOT_FLASH_TIME
