// ---------------------------------------------------------------------------
// ТЕРМИНАЛ УПРАВЛЕНИЯ БОТНЕТОМ: программа NTOS "botctl". Дека подключается так же, как к deckware:
// датаджеком к компьютеру (сисоп -- из кресла, компьютер рядом).
//  * машины: где стоит, сколько даёт, отпустить (след в журнале консоли остаётся);
//  * режим нагрузки и кошелёк (botwar.dm);
//  * сборка кода: заказать копии, очередь, ход. Чем больше ботнет, тем быстрее (payloads.dm).
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_botctl
	filename = "botctl"
	filedesc = "Distributed Node Manager"
	extended_desc = "Schedules background work across remote nodes and rebuilds single-use deck code. Requires a wired neuroport connection."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "signal-diag"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware/botctl
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware/botctl
	name = "Distributed Node Manager"
	template = "mods-cyber_botctl.tmpl"
	ui_height = 640

/datum/nano_module/program/cyber_deckware/botctl/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/power = deck.total_power()
	data["deck"] = deck.name
	data["own"] = deck.base_power()
	data["power"] = power
	data["busy"] = deck.compiling ? deck.compiling.name : null
	data["paused"] = deck.decoding ? TRUE : FALSE
	var/brew = deck.brew_power()

	var/list/nodes = list()
	var/online = 0
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		var/tflops = B.power()
		if (tflops)
			online++
		nodes += list(list("ref" = "\ref[B]", "id" = web.nid_of(B.target), "name" = B.target.name, "area" = cyber_area_name(B.target), "power" = tflops))
	data["nodes"] = nodes
	var/obj/host = get_host()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(host)
	data["disk"] = drive ? "[drive.name], [drive.used_capacity] / [drive.max_capacity] GQ" : null
	data["here"] = host ? host.name : null
	data["can_seed"] = host && !deck.seeding && !deck.bot_denial(host)
	data["seeding"] = deck.seeding
	data["online"] = online
	data["raw"] = deck.raw_power()
	data["restarting"] = deck.mode_until > world.time
	data["coins"] = "[round(deck.coins, 0.01)]"
	data["has_coins"] = deck.coins >= 0.01
	var/list/modes = list()
	for (var/key in cyber_bot_modes())           // botwar.dm
		modes += list(list("id" = key, "name" = cyber_bot_modes()[key], "on" = (deck.bot_mode == key)))
	data["modes"] = modes

	var/list/queued = list()
	for (var/singleton/cyber_script/S in deck.brew_queue)
		queued["[S.type]"] = (queued["[S.type]"] || 0) + 1
	var/list/stock = list()
	var/list/protocols = list()
	for (var/singleton/cyber_script/S in deck.buildable())
		var/have = deck.code[S] || 0
		var/coming = queued["[S.type]"] || 0
		var/list/row = list(list(
			"type" = "[S.type]",
			"name" = S.title(),
			"desc" = S.desc,
			"have" = have,
			"coming" = coming,
			"max" = S.stock_max,
			"time" = cyber_clock(S.build_work / max(1, brew) * 10),
			"full" = (have + coming >= S.stock_max)
		))
		if (istype(S, /singleton/cyber_script/protocol))
			protocols += row
		else
			stock += row
	data["stock"] = stock
	data["protocols"] = protocols

	var/list/queue = list()
	for (var/i = 1 to length(deck.brew_queue))
		var/singleton/cyber_script/S = deck.brew_queue[i]
		queue += list(list("index" = i, "name" = S.name))
	data["queue"] = queue
	if (length(queue))
		var/singleton/cyber_script/S = deck.brew_queue[1]
		data["progress"] = clamp(round(deck.brew_done * 100 / S.build_work), 0, 100)
		data["left"] = cyber_clock(max(0, S.build_work - deck.brew_done) / max(1, brew) * 10)

/datum/nano_module/program/cyber_deckware/botctl/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (href_list["act"])
		if ("seed")                 // botnet_hands.dm
			seed_host(deck, H)
		if ("seeder")
			var/denial = deck.write_seeder(H.cyber_data_disk(get_host()))
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
			else
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
		if ("mode")
			deck.set_bot_mode(href_list["mode"])
		if ("wallet")
			var/denial = deck.write_wallet(H.cyber_data_disk(get_host()))
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
			else
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
		if ("build")
			var/path = text2path(href_list["code"])
			var/singleton/cyber_script/S = ispath(path, /singleton/cyber_script) ? GET_SINGLETON(path) : null
			var/denial = (S && S.ai_only) ? "Unknown code." : deck.queue_code(S)
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
		if ("cancel")
			deck.unqueue_code(text2num(href_list["index"]))
		if ("source")
			var/path = text2path(href_list["code"])
			var/singleton/cyber_script/S = ispath(path, /singleton/cyber_script) ? GET_SINGLETON(path) : null
			if (S)
				to_chat(H, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))
		if ("drop")
			for (var/datum/cyber_bot/B in deck.bots())
				if ("\ref[B]" == href_list["node"])
					qdel(B)
					break
	return TOPIC_REFRESH
