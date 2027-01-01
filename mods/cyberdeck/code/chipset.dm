// ---------------------------------------------------------------------------
// ЧИПСЕТ -- имплант в голову с двумя гнёздами под чипы. Стоит рядом с кибердекой и глазами (свой слот).
// Кнопка импланта: чип в активной руке -- вставить, рука свободна -- вынуть.
//
// Новый вид чипа: подтип /obj/item/cyber_chip, действие -- в on_insert()/on_eject().
//
// ЧИП НАВЫКА. Поднимает один навык до «тренированного». Навык и так не ниже -- чип ничего не меняет.
//   1. образ навыка лежит в ядре отдела: операция SKILLS у ядра (корень или ключ от ядра) кладёт его
//      в кэш деки;
//   2. deckware пишет образ из кэша на дискету (.SKI; образ, в отличие от скриптов, копируется);
//   3. программа "chipburn" прошивает им пустой чип: дискета в компьютере или в руке, чип в другой руке;
//   4. чип -- в гнездо чипсета.
// Образ, который пишет ИИ (SKILL в ai_seize.dm), снят с энграммы живого человека и учит до его уровня
// (и не только: ai_trojan.dm).
// Энграмма на чипе -- engram.dm.
// Новый навык: подтип /singleton/cyber_skill_image.
// ---------------------------------------------------------------------------
#define CYBER_CHIP_SLOTS   2
#define CYBER_BURN_TIME    (6 SECONDS)

/obj/item/organ/internal/augment/active/chipset
	name = "chipset"
	desc = "A cranial socket array with two bays for neural chips. What it does depends on what you put in."
	action_button_name = "Chip bays"
	icon = CYBER_ITEM_ICON
	icon_state = "chipset"
	default_action_type = /datum/action/item_action/organ/augment/cyber
	augment_slots = AUGMENT_FLUFF                              // AUGMENT_HEAD занят кибердекой
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE
	origin_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_BIO = 2)
	var/list/chips = list()
	var/busy = FALSE
	/// TRUE -- чипы на миг молчат: спрашиваем собственный навык человека
	var/quiet = FALSE

/obj/item/organ/internal/augment/active/chipset/onInstall()
	..()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_insert(owner)

/obj/item/organ/internal/augment/active/chipset/onRemove()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_eject(owner)
	..()

/obj/item/organ/internal/augment/active/chipset/Destroy()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_eject(owner)
	QDEL_NULL_LIST(chips)
	return ..()

/obj/item/organ/internal/augment/active/chipset/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		var/list/names = list()
		for (var/obj/item/cyber_chip/C in chips)
			names += C.name
		to_chat(user, SPAN_NOTICE("[length(chips)] of [CYBER_CHIP_SLOTS] bays taken[length(names) ? ": [english_list(names)]" : ""]."))

/obj/item/organ/internal/augment/active/chipset/activate()
	if (busy || !can_activate() || !ishuman(owner))
		return
	var/mob/living/carbon/human/H = owner
	var/obj/item/cyber_chip/held = H.get_active_hand()
	busy = TRUE
	if (istype(held))
		insert_chip(held, H)
	else
		eject_menu(H)
	busy = FALSE

/obj/item/organ/internal/augment/active/chipset/proc/insert_chip(obj/item/cyber_chip/C, mob/living/carbon/human/H)
	if (length(chips) >= CYBER_CHIP_SLOTS)
		to_chat(H, SPAN_WARNING("Both chip bays are taken."))
		return
	H.visible_message(SPAN_NOTICE("[H] tilts their head and slides \a [C] into a socket behind the ear."), SPAN_NOTICE("You slide \the [C] into a free bay..."))
	if (!do_after(H, 2 SECONDS, C) || owner != H || length(chips) >= CYBER_CHIP_SLOTS || C.loc != H)
		return
	if (!H.unEquip(C, src))
		return
	chips += C
	update_icon()
	C.on_insert(H)
	playsound(H, 'sound/machines/twobeep.ogg', 20, TRUE)

/obj/item/organ/internal/augment/active/chipset/proc/eject_menu(mob/living/carbon/human/H)
	if (!length(chips))
		to_chat(H, SPAN_WARNING("The bays are empty. Hold a chip to insert it."))
		return
	var/list/options = list()
	var/list/by_name = list()
	for (var/obj/item/cyber_chip/C in chips)
		var/label = C.name
		if (by_name[label])
			label = "[label] (2)"
		var/image/face = image(C.icon, C.icon_state)
		face.overlays = C.overlays
		options[label] = face
		by_name[label] = C
	var/choice = show_radial_menu(H, H, options, tooltips = TRUE)
	var/obj/item/cyber_chip/C = choice ? by_name[choice] : null
	if (!C || !(C in chips) || owner != H || H.incapacitated())
		return
	chips -= C
	update_icon()
	C.on_eject(H)
	H.put_in_hands(C)
	H.visible_message(SPAN_NOTICE("[H] pops a chip out from behind their ear."), SPAN_NOTICE("You eject \the [C]."))


// ---------------------------------------------------------------------------
// Чипы
// ---------------------------------------------------------------------------
/obj/item/cyber_chip
	name = "neural chip"
	desc = "A sliver of memory for a cranial chipset."
	icon = CYBER_ITEM_ICON
	icon_state = "neurochip_blank"
	w_class = ITEM_SIZE_TINY

/obj/item/cyber_chip/proc/on_insert(mob/living/carbon/human/H)
	return

/obj/item/cyber_chip/proc/on_eject(mob/living/carbon/human/H)
	return

/obj/item/cyber_chip/skill
	name = "blank skill chip"
	desc = "An empty skill chip. It needs a skill image, burned in with the chipburn program."
	var/singleton/cyber_skill_image/skill
	/// до какого уровня поднимает; образ от ИИ -- до предела
	var/teaches = SKILL_TRAINED

/obj/item/cyber_chip/skill/proc/burn(singleton/cyber_skill_image/S, new_level = SKILL_TRAINED)
	skill = S
	teaches = new_level
	update_icon()
	SetName("skill chip ([S.name])")
	desc = "A burned skill chip: [S.name]. In a cranial chipset it brings that skill up to a trained level."
	if (teaches > SKILL_TRAINED)
		SetName("skill chip ([S.name], unbound)")
		desc = "A burned skill chip: [S.name]. There is more on it than a person could learn in one life."

/obj/item/cyber_chip/skill/on_insert(mob/living/carbon/human/H)
	if (!istype(H))
		return
	if (!skill)
		to_chat(H, SPAN_WARNING("The chip is blank."))
		return
	var/obj/item/organ/internal/augment/active/chipset/set_in = loc
	var/own = teaches
	if (istype(set_in))
		set_in.quiet = TRUE
		own = H.get_skill_value(skill.skill)
		set_in.quiet = FALSE
	H.skillset?.on_levels_change()
	if (own < teaches)
		to_chat(H, SPAN_NOTICE("Someone else's habits settle into your hands. <b>[skill.name]</b>: [teaches > SKILL_TRAINED ? "mastered" : "trained"]."))
	else
		to_chat(H, SPAN_NOTICE("The chip has nothing to teach you about [lowertext(skill.name)]."))

/obj/item/cyber_chip/skill/on_eject(mob/living/carbon/human/H)
	if (istype(H) && skill)
		H.skillset?.on_levels_change()

/// До какого уровня чипы поднимают навык; 0 -- не поднимают.
/mob/living/carbon/human/proc/cyber_chip_teaches(skill_path)
	var/obj/item/organ/internal/augment/active/chipset/C = locate() in internal_organs
	if (!C || C.quiet || C.is_broken())
		return 0
	. = 0
	for (var/obj/item/cyber_chip/skill/S in C.chips)
		if (S.skill && S.skill.skill == skill_path)
			. = max(., S.teaches)

/datum/skillset/get_value(skill_path)
	. = ..()
	if (. < SKILL_MASTER)
		var/mob/living/carbon/human/H = owner
		if (istype(H))
			return max(., H.cyber_chip_teaches(skill_path))


// ---------------------------------------------------------------------------
// Образы навыков
// ---------------------------------------------------------------------------
/singleton/cyber_skill_image
	/// имя в консоли и на лепестке
	var/id
	var/name
	var/skill
	/// из чьего ядра скачивается
	var/dept

/singleton/cyber_skill_image/proc/dept_color()
	var/singleton/cyber_gate_dept/D = cyber_gate_dept(dept)
	return D ? D.color : CYBER_COLOR_NODE

#define CYBER_SKILL(TYPE, DEPT, ID, NAME, SKILL) /singleton/cyber_skill_image/##TYPE { id = ID; name = NAME; dept = DEPT; skill = SKILL }
CYBER_SKILL(construction, "ENG", "construction", "Construction", SKILL_CONSTRUCTION)
CYBER_SKILL(electrical, "ENG", "electrical", "Electrical Engineering", SKILL_ELECTRICAL)
CYBER_SKILL(atmos, "ENG", "atmos", "Atmospherics", SKILL_ATMOS)
CYBER_SKILL(engines, "ENG", "engines", "Engines", SKILL_ENGINES)
CYBER_SKILL(eva, "ENG", "eva", "Extra-vehicular Activity", SKILL_EVA)
CYBER_SKILL(medical, "MED", "medicine", "Medicine", SKILL_MEDICAL)
CYBER_SKILL(anatomy, "MED", "anatomy", "Anatomy", SKILL_ANATOMY)
CYBER_SKILL(chemistry, "MED", "chemistry", "Chemistry", SKILL_CHEMISTRY)
CYBER_SKILL(virology, "MED", "virology", "Virology", SKILL_VIROLOGY)
CYBER_SKILL(combat, "SEC", "combat", "Close Combat", SKILL_COMBAT)
CYBER_SKILL(weapons, "SEC", "weapons", "Weapons Expertise", SKILL_WEAPONS)
CYBER_SKILL(forensics, "SEC", "forensics", "Forensics", SKILL_FORENSICS)
CYBER_SKILL(devices, "SCI", "devices", "Complex Devices", SKILL_DEVICES)
CYBER_SKILL(science, "SCI", "science", "Science", SKILL_SCIENCE)
CYBER_SKILL(computer, "SCI", "computers", "Information Technology", SKILL_COMPUTER)
CYBER_SKILL(mech, "SCI", "exosuits", "Exosuit Operation", SKILL_MECH)
CYBER_SKILL(pilot, "CMD", "pilot", "Piloting", SKILL_PILOT)
CYBER_SKILL(bureaucracy, "CMD", "bureaucracy", "Bureaucracy", SKILL_BUREAUCRACY)
CYBER_SKILL(finance, "CMD", "finance", "Finance", SKILL_FINANCE)
CYBER_SKILL(hauling, "CMD", "hauling", "Athletics", SKILL_HAULING)
CYBER_SKILL(cooking, "CMD", "cooking", "Cooking", SKILL_COOKING)
CYBER_SKILL(botany, "CMD", "botany", "Botany", SKILL_BOTANY)
#undef CYBER_SKILL

/singleton/cyber_root_op/skills
	id = "skills"
	name = "Skill images"
	desc = "download a skill image from the department's training base into the deck cache"
	heat = 12
	cooldown = 45 SECONDS
	usage = "skills &lt;skill&gt;"

/singleton/cyber_root_op/skills/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/options = list()
	var/singleton/cyber_skill_image/pick
	for (var/singleton/cyber_skill_image/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_skill_image))
		if (S.dept != F.dept)
			continue
		options[S.id] = "petal_chip"
		if (length(args_list) && lowertext(args_list[1]) == S.id)
			pick = S
	if (!length(options))
		C.console_error("[F.name] keeps no training base.")
		return FALSE
	if (!pick)
		C.console_print("TRAINING BASE: [jointext(options, ", ")]", F.color)
		C.open_petals(F.core, options, F.color, new Callback(C, TYPE_PROC_REF(/mob/observer/cyberspace, skill_petal), F), TRUE)
		return FALSE
	if (!C.deck)
		return FALSE
	if (pick in C.deck.loot)
		C.console_error("That image is already in the deck cache.")
		return FALSE
	if (length(C.deck.loot) >= C.deck.loot_max)
		C.console_error("The deck cache is full.")
		return FALSE
	C.deck.loot += pick
	C.data_stream_fx(F.core, F.color, 8)
	C.console_print("IMAGE CACHED: [pick.name]. Write it to a disk in deckware, then burn a blank chip with chipburn.", F.color)
	return TRUE

/mob/observer/cyberspace/proc/skill_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (!leaving)
		console_run(sysop ? list("skills", F.dept, id) : list("skills", id))

/datum/computer_file/data/cyber_skill_file
	filetype = "SKI"
	size = 6
	read_only = TRUE
	do_not_edit = TRUE
	var/image_type
	var/teaches = SKILL_TRAINED
	/// ИИ, который это записал
	var/mob/living/silicon/ai/author

/datum/computer_file/data/cyber_skill_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_skill_file/F = ..()
	F.image_type = image_type
	F.teaches = teaches
	F.author = author
	return F

/datum/computer_file/data/cyber_skill_file/calculate_size()
	size = initial(size)

/// level выше «тренированного» и source -- с энграммы (engram.dm); без них -- образ из ядра отдела.
/proc/cyber_skill_file(singleton/cyber_skill_image/S, level = SKILL_TRAINED, mob/living/silicon/ai/author, source)
	var/datum/computer_file/data/cyber_skill_file/F = new
	F.image_type = S.type
	F.author = author
	F.teaches = max(level, SKILL_TRAINED)
	F.filename = "[source ? "mind" : "skill"]_[S.id]"
	F.stored_data = "\[b\]SKILL IMAGE: [S.name]\[/b\]\[br\]Source: [source || "[S.dept] training base"].\[br\]Burn it into a blank skill chip with chipburn."
	return F


// ---------------------------------------------------------------------------
// Программа "chipburn": образ -> пустой чип. Дека не нужна.
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_chipburn
	filename = "chipburn"
	filedesc = "Neural Chip Writer"
	extended_desc = "Burns skill images into blank neural chips. Put the data crystal into the computer and hold the chip to the reader."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "disk"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware/chipburn
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware/chipburn
	name = "Neural Chip Writer"
	template = "mods-cyber_chipburn.tmpl"
	ui_height = 420
	needs_deck = FALSE
	var/burning = FALSE

/mob/living/carbon/human/proc/held_blank_chip()
	for (var/obj/item/cyber_chip/skill/C in list(get_active_hand(), get_inactive_hand()))
		if (!C.skill)
			return C

/datum/nano_module/program/cyber_deckware/chipburn/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = istype(H) ? H.cyber_data_disk(get_host()) : null
	data["disk"] = drive ? drive.name : null
	data["chip"] = (istype(H) && H.held_blank_chip()) ? TRUE : FALSE
	data["burning"] = burning
	var/list/images = list()
	for (var/datum/computer_file/data/cyber_skill_file/F in drive?.stored_files)
		var/singleton/cyber_skill_image/S = GET_SINGLETON(F.image_type)
		if (S)
			images += list(list("uid" = F.uid, "file" = "[F.filename].[F.filetype]", "name" = S.name, "dept" = S.dept))
	data["images"] = images

/datum/nano_module/program/cyber_deckware/chipburn/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	if (href_list["act"] != "burn" || burning || !istype(H) || H.incapacitated())
		return TOPIC_REFRESH
	var/atom/host = get_host()
	var/obj/item/cyber_chip/skill/C = H.held_blank_chip()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(host)
	if (!C || !drive || !host)
		return TOPIC_REFRESH
	var/uid = text2num(href_list["uid"])
	for (var/datum/computer_file/data/cyber_skill_file/F in drive.stored_files)
		if (F.uid == uid)
			burn_chip(C, GET_SINGLETON(F.image_type), H, host, F.teaches, F.author)
			break
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/chipburn/proc/burn_chip(obj/item/cyber_chip/skill/C, singleton/cyber_skill_image/S, mob/living/carbon/human/H, atom/host, level = SKILL_TRAINED, mob/living/silicon/ai/author)
	set waitfor = FALSE
	if (!S)
		return
	burning = TRUE
	H.visible_message(SPAN_NOTICE("[H] holds \the [C] to the reader of \the [host]."), SPAN_NOTICE("Writing <b>[S.name]</b>. Hold the chip still."))
	playsound(host, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (do_after(H, CYBER_BURN_TIME, C) && !QDELETED(C) && !C.skill && C.loc == H && !QDELETED(host))
		C.burn(S, level)
		C.author = author
		playsound(host, 'sound/machines/ping.ogg', 30, TRUE)
		to_chat(H, SPAN_NOTICE("Chip burned: <b>[S.name]</b>."))
	burning = FALSE


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/datum/gear/augment/chipset
	display_name = "chipset"
	path = /obj/item/organ/internal/augment/active/chipset
	cost = 3

/obj/item/device/augment_implanter/chipset
	augment = /obj/item/organ/internal/augment/active/chipset
	instant = TRUE

/datum/design/item/mechfab/augment/cyber_chipset
	name = "Chipset"
	id = "augment_cyber_chipset"
	build_path = /obj/item/organ/internal/augment/active/chipset
	req_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_BIO = 2)
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 500)

/datum/design/item/cyber_skill_chip
	name = "blank skill chip"
	id = "cyber_skill_chip"
	req_tech = list(TECH_DATA = 3)
	materials = list(MATERIAL_STEEL = 200, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 100)
	build_path = /obj/item/cyber_chip/skill

/singleton/hierarchy/supply_pack/science/cyber_chips
	name = "Neural - Chipset and blank skill chips"
	contains = list(/obj/item/device/augment_implanter/chipset, /obj/item/cyber_chip/skill = 4)
	cost = 40
	containername = "neural chip crate"

#undef CYBER_CHIP_SLOTS
#undef CYBER_BURN_TIME
