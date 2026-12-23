// ---------------------------------------------------------------------------
// НАСТРОЙКА ДЕКИ в реальном мире. Своего меню у деки нет: это скучная работа за компьютером.
//  1. Скачать с NTNet программу "deckware" (доступна всем, любой модульный компьютер).
//  2. Выпустить датаджек из нейропорта и щёлкнуть им по этому компьютеру.
//  3. В программе: вставить чип из другой руки, вынуть, поменять гнёзда местами, прочесть исходник.
// Кабель держится, пока датаджек в руке, а компьютер вплотную.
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

/mob/living/carbon/human/proc/held_script_chip()
	var/obj/item/cyber_script_chip/chip = get_active_hand()
	if (!istype(chip))
		chip = get_inactive_hand()
	return istype(chip) ? chip : null


// ---------------------------------------------------------------------------
// Гнёзда
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/proc/load_chip(slot, obj/item/cyber_script_chip/chip, mob/living/carbon/human/H)
	if (!chip || scripts[slot])
		return FALSE
	if (chip.script in scripts)
		return FALSE
	if (!H.unEquip(chip))
		return FALSE
	scripts[slot] = chip.script
	qdel(chip)
	return TRUE

/// Вынуть скрипт: чип падает в руку тому, кто сидит за компьютером.
/obj/item/organ/internal/augment/active/cyberdeck/proc/eject_script(slot, mob/living/carbon/human/H)
	var/singleton/cyber_script/S = scripts[slot]
	if (!S)
		return FALSE
	scripts[slot] = null
	H.put_in_hands(new /obj/item/cyber_script_chip(get_turf(H), S.type))
	return TRUE


// ---------------------------------------------------------------------------
// Программа
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_deckware
	filename = "deckware"
	filedesc = "Neural Deck Configurator"
	extended_desc = "Service utility for cranial cyberdecks. Requires a wired neuroport connection."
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

/datum/nano_module/program/cyber_deckware/proc/get_deck(mob/living/carbon/human/H)
	if (!istype(H) || H.incapacitated())
		return null
	var/datum/extension/interactive/ntos/os = (program && program.computer) ? program.computer : get_extension(nano_host(), /datum/extension/interactive/ntos)
	return os ? H.deck_plugged_into(os.get_physical_host()) : null

/datum/nano_module/program/cyber_deckware/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(user)
	data["linked"] = deck ? TRUE : FALSE
	if (deck)
		var/mob/living/carbon/human/H = user
		var/obj/item/cyber_script_chip/chip = H.held_script_chip()
		data["deck"] = deck.name
		data["integrity"] = deck.integrity_percent()
		data["heat"] = round(deck.heat)
		data["max_heat"] = deck.max_heat
		data["cache"] = length(deck.loot)
		data["chip"] = chip ? chip.script.name : null
		data["chip_ok"] = chip && !(chip.script in deck.scripts)
		var/list/bays = list()
		for (var/i = 1 to deck.script_bays)
			var/singleton/cyber_script/S = deck.scripts[i]
			bays += list(list(
				"slot" = i,
				"name" = S ? S.name : null,
				"heat" = S ? S.heat : 0,
				"cooldown" = S ? round(S.cooldown / 10) : 0,
				"first" = (i == 1),
				"last" = (i == deck.script_bays)
			))
		data["bays"] = bays

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_deckware.tmpl", name, 560, 460, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/datum/nano_module/program/cyber_deckware/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	var/mob/living/carbon/human/H = usr
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(H)
	if (!deck)
		return TOPIC_REFRESH
	if (href_list["firmware"])
		to_chat(H, cyber_listing("DECK.ROM", cyber_firmware(), CYBER_COLOR_NODE))
		return TOPIC_HANDLED
	var/slot = text2num(href_list["slot"])
	if (!isnum(slot) || slot != round(slot) || slot < 1 || slot > deck.script_bays)
		return TOPIC_HANDLED
	switch (href_list["act"])
		if ("load")
			deck.load_chip(slot, H.held_script_chip(), H)
		if ("eject")
			deck.eject_script(slot, H)
		if ("up")
			if (slot > 1)
				deck.scripts.Swap(slot, slot - 1)
		if ("down")
			if (slot < deck.script_bays)
				deck.scripts.Swap(slot, slot + 1)
		if ("source")
			var/singleton/cyber_script/S = deck.scripts[slot]
			if (S)
				to_chat(H, cyber_listing("[S.name].NSC", S.source, S.hand_color))
			return TOPIC_HANDLED
	return TOPIC_REFRESH

#undef CYBER_PLUG_DELAY
#undef CYBER_PLUG_CHECK
