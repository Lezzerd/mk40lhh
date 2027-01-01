// ---------------------------------------------------------------------------
// ФЛЕШКА -- один носитель на всё. Это переносной накопитель ядра (data crystal): он и так лежит в автолате и
// снаряжении, влезает в любой компьютер и хранит файлы. Мод даёт ему вид, имя, цвет и обмен из рук в руки:
//   щелчок в руке          -- подписать, перекрасить, посмотреть файлы;
//   флешкой по флешке      -- перекинуть файл с той, что в руке, на другую.
// Отдельных чипов скриптов и дискет льда нет, всё это файлы:
//   .NSX скрипт или код (deckware.dm)   .NSC исходник (schematics.dm)   .ICE лёд для стола (здесь)
//   .SVC сервисный режим стола (здесь)  .KEY .ENT .SKI -- ключ, сущность, навык.
// Файл перемещается. Копия защищённого файла через файловый менеджер пуста.
// Готовая флешка: подтип portable/cyber с preload, или new /obj/item/.../portable/cyber(место, путь).
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable
	icon = CYBER_ITEM_ICON
	icon_state = "flash"
	/// цвет кристалла
	var/shell_color = "#c8383e"
	/// подпись владельца
	var/label
	var/base_name

/obj/item/stock_parts/computer/hard_drive/portable/advanced
	icon_state = "flash"
	shell_color = "#4080e6"

/obj/item/stock_parts/computer/hard_drive/portable/super
	icon_state = "flash"
	shell_color = "#944de0"

/obj/item/stock_parts/computer/hard_drive/portable/Initialize()
	. = ..()
	update_icon()

/// Огонёк горит, пока на флешке что-то есть.
/obj/item/stock_parts/computer/hard_drive/portable/recalculate_size()
	..()
	update_icon()

/obj/item/stock_parts/computer/hard_drive/portable/on_update_icon()
	..()
	if (icon != CYBER_ITEM_ICON)   // диски чертежей рисуют себя сами
		return
	ClearOverlays()
	var/image/shell = image(icon, "flash_shell")
	shell.color = shell_color
	AddOverlays(shell)
	if (length(stored_files))
		AddOverlays(image(icon, "flash_led"))

/obj/item/stock_parts/computer/hard_drive/portable/proc/set_label(text)
	if (!base_name)
		base_name = name
	label = text
	SetName(label ? "[base_name] ([label])" : base_name)

/// Файлы, которые видно хозяину.
/obj/item/stock_parts/computer/hard_drive/portable/proc/visible_files()
	. = list()
	for (var/datum/computer_file/F in stored_files)
		if (!F.hidden)
			.["[F.filename].[F.filetype]"] = F

/obj/item/stock_parts/computer/hard_drive/portable/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	var/list/files = visible_files()
	if (length(files) > 12)
		to_chat(user, SPAN_NOTICE("[length(files)] files, [used_capacity] / [max_capacity] GQ."))
	else if (length(files))
		to_chat(user, SPAN_NOTICE("[used_capacity] / [max_capacity] GQ: [jointext(files, ", ")]."))

/obj/item/stock_parts/computer/hard_drive/portable/attack_self(mob/living/user)
	var/list/options = list("Label")
	if (icon == CYBER_ITEM_ICON)
		options += "Color"
	if (length(visible_files()))
		options += "Files"
	var/choice = input(user, "[used_capacity] / [max_capacity] GQ", name) as null|anything in options
	if (!choice || !in_hands_of(user))
		return
	switch (choice)
		if ("Label")
			var/text = input(user, "Leave it empty to peel the label off.", name, label) as null|text
			if (isnull(text) || !in_hands_of(user))
				return
			set_label(sanitizeSafe(text, MAX_NAME_LEN))
		if ("Color")
			var/new_color = input(user, "Crystal", name, shell_color) as null|color
			if (!new_color || !in_hands_of(user))
				return
			shell_color = new_color
			update_icon()
		if ("Files")
			var/datum/computer_file/F = pick_file(user)
			if (!F)
				return
			var/list/readout = F.cyber_readout()
			if (readout)
				to_chat(user, cyber_listing(readout[1], readout[2], readout[3]))
			else
				to_chat(user, SPAN_NOTICE("[F.filename].[F.filetype], [F.size] GQ. It takes a computer to open this one."))

/obj/item/stock_parts/computer/hard_drive/portable/proc/in_hands_of(mob/living/user)
	return !QDELETED(src) && istype(user) && loc == user && !user.incapacitated()

/obj/item/stock_parts/computer/hard_drive/portable/proc/pick_file(mob/living/user)
	var/list/files = visible_files()
	var/choice = input(user, "[used_capacity] / [max_capacity] GQ", name) as null|anything in files
	if (!choice || !in_hands_of(user))
		return null
	var/datum/computer_file/F = files[choice]
	return (F in stored_files) ? F : null

/obj/item/stock_parts/computer/hard_drive/portable/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/obj/item/stock_parts/computer/hard_drive/portable/from = tool
	if (!istype(from))
		return ..()
	if (!length(from.visible_files()))
		to_chat(user, SPAN_WARNING("\The [from] is empty."))
		return TRUE
	var/datum/computer_file/F = from.pick_file(user)
	if (!F || QDELETED(src) || !user.Adjacent(src))
		return TRUE
	var/denial = from.move_file(F, src)
	if (denial)
		to_chat(user, SPAN_WARNING(denial))
		return TRUE
	playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("[F.filename].[F.filetype] is on \the [src] now."))
	return TRUE

/// Перенести файл на другую флешку. Возвращает текст отказа или null.
/obj/item/stock_parts/computer/hard_drive/portable/proc/move_file(datum/computer_file/F, obj/item/stock_parts/computer/hard_drive/portable/target)
	if (F.undeletable || !target.can_write_file(F))
		return "The file refuses to move."
	if (!target.can_store_file(F.size))
		return "There is no room for it on \the [target]."
	if (!remove_file(F))
		return "\The [src] is write-protected."
	if (!cyber_write_file(target, F))
		return "The file is lost in transfer."

/// Что видно в файле без компьютера: list(заголовок, текст, цвет) или null.
/datum/computer_file/proc/cyber_readout()
	return null

/datum/computer_file/data/cyber_script_file/cyber_readout()
	var/singleton/cyber_script/S = GET_SINGLETON(script_type)
	return S ? list("[S.name].NFO", S.nfo(), S.hand_color) : null

/datum/computer_file/data/cyber_schematic/cyber_readout()
	var/singleton/cyber_script/S = get_script()
	if (!S && cipher)
		return list(cipher.label(), cipher.dump(), CYBER_CIPHER_COLOR)
	return S ? list("[S.name].NFO", S.nfo(), S.hand_color) : null


// ---------------------------------------------------------------------------
// Лёд для имплантов и сервисный режим стола реконфигурации (reconfig_table.dm)
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_ice_file
	filetype = "ICE"
	size = 4
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/ice_type

/datum/computer_file/data/cyber_ice_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_ice_file/F = ..()
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_ice_file/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_ice_file/cyber_readout()
	var/singleton/cyber_body_ice/ice = ice_type ? GET_SINGLETON(ice_type) : null
	return ice ? list(ice.name, "[ice.maker ? "[ice.maker]. " : ""][ice.layers] layer\s. [ice.desc]", ice.color) : null

/proc/cyber_ice_file(ice_type)
	var/singleton/cyber_body_ice/ice = GET_SINGLETON(ice_type)
	var/datum/computer_file/data/cyber_ice_file/F = new
	F.ice_type = ice_type
	F.filename = replacetext(lowertext(ice.name), " ", "_")
	F.stored_data = "\[b\][ice.name]\[/b\]\[br\][ice.maker ? "[ice.maker]. " : ""][ice.layers] layer\s. [ice.desc]"
	return F

/datum/computer_file/data/cyber_service_key
	filename = "fine_tuning"
	filetype = "SVC"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	stored_data = "SERVICE MODE. NOT FOR PATIENTS."
	var/live = TRUE

/datum/computer_file/data/cyber_service_key/clone(rename = 0)
	var/datum/computer_file/data/cyber_service_key/F = ..()
	F.live = FALSE
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_service_key/calculate_size()
	size = initial(size)


// ---------------------------------------------------------------------------
// Флешки с готовым содержимым: сборка деки, аплинк, спавн администрацией
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/cyber
	name = "data crystal"
	shell_color = "#3cb8a5"
	/// пути: скрипт, лёд или тип файла
	var/list/preload

/obj/item/stock_parts/computer/hard_drive/portable/cyber/Initialize(mapload, extra)
	if (extra)
		preload = list(extra)
	. = ..()
	if (!label && length(stored_files) == 1)
		var/datum/computer_file/F = stored_files[1]
		set_label(F.filename)
	else if (label)
		set_label(label)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/install_default_programs()
	if (length(stored_files))
		return
	for (var/path in preload)
		var/datum/computer_file/F
		if (ispath(path, /singleton/cyber_body_ice))
			F = cyber_ice_file(path)
		else if (ispath(path, /singleton/cyber_script))
			var/singleton/cyber_script/S = GET_SINGLETON(path)
			F = S.compiled_file()
		else if (ispath(path, /datum/computer_file))
			F = new path
		cyber_write_file(src, F)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ping
	preload = list(/singleton/cyber_script/ping)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/proxy
	preload = list(/singleton/cyber_script/proxy)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/breach
	preload = list(/singleton/cyber_script/breach)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/shiv
	preload = list(/singleton/cyber_script/shiv)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/tapeworm
	preload = list(/singleton/cyber_script/tapeworm)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/backdoor
	preload = list(/singleton/cyber_script/backdoor)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/turncoat
	preload = list(/singleton/cyber_script/turncoat)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/parry
	preload = list(/singleton/cyber_script/parry)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/aegis
	preload = list(/singleton/cyber_script/aegis)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/hook
	preload = list(/singleton/cyber_script/hook)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/lance
	preload = list(/singleton/cyber_script/lance)

/// Лежит в столе реконфигурации с начала смены.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice
	label = "ICE"
	shell_color = "#61a5d1"
	preload = list(/singleton/cyber_body_ice, /singleton/cyber_body_ice/corporate)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_black
	shell_color = "#3a3a40"
	preload = list(/singleton/cyber_body_ice/black)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_military
	shell_color = "#7d8a4a"
	preload = list(/singleton/cyber_body_ice/black/military)

/// Открывает разгон на столе. В игре её нет, выдаёт администрация.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/tuning
	desc = "The label has been scraped off. What is left reads: SERVICE MODE, NOT FOR PATIENTS."
	shell_color = "#c88000"
	preload = list(/datum/computer_file/data/cyber_service_key)
