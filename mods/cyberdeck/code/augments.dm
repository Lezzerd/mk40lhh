// ---------------------------------------------------------------------------
// КИБЕРДЕКА (голова). Active-аугмент: кнопка открывает меню слотов скриптов.
// Хранит тепло (ресурс колоды): скрипты нагревают её, она остывает со временем.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	name = "cyberdeck"
	desc = "A cranial cyberdeck: a neural processor with six script bays that lets its owner dive into the Web."
	action_button_name = "Cyberdeck scripts"
	augment_slots = AUGMENT_HEAD
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE   // только в плоть (не в протезы)
	origin_tech = list(TECH_DATA = 4, TECH_MAGNET = 3, TECH_ENGINEERING = 3, TECH_ESOTERIC = 2)
	/// Скрипты в слотах: null или /singleton/cyber_script.
	var/list/scripts
	/// Что стоит в слотах при создании деки.
	var/list/default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/proxy, /singleton/cyber_script/breach, /singleton/cyber_script/solntsepek, /singleton/cyber_script/hussar)
	var/heat = 0
	var/max_heat = 100
	/// Сколько в деке слотов под скрипты.
	var/script_bays = CYBER_SCRIPT_SLOTS
	/// Множитель мощности взлома.
	var/hack_power = 1


/obj/item/organ/internal/augment/active/cyberdeck/Initialize()
	. = ..()
	scripts = new /list(script_bays)
	for (var/i = 1 to min(length(default_scripts), script_bays))
		scripts[i] = GET_SINGLETON(default_scripts[i])


/obj/item/organ/internal/augment/active/cyberdeck/proc/integrity_percent()
	if (!max_damage)
		return 100
	return clamp(round(100 - (damage * 100 / max_damage)), 0, 100)


/obj/item/organ/internal/augment/active/cyberdeck/proc/status_text()
	return "Cyberdeck: heat [round(heat)]/[max_heat], integrity [integrity_percent()]%."


/obj/item/organ/internal/augment/active/cyberdeck/activate()
	if (!can_activate())
		return
	var/list/options = list()
	for (var/i = 1 to script_bays)
		var/singleton/cyber_script/S = scripts[i]
		options["Eject bay [i]: [S ? S.name : "empty"]"] = i
	options["Deck status"] = 0
	if (length(backdoors))
		options["Trigger backdoor ([length(backdoors)])"] = "backdoor"
	options["Compile schematic"] = "compile"
	if (length(loot))
		options["Write stolen data ([length(loot)])"] = "write"
	var/choice = input(owner, "Script bays. To install a script, use a script chip in your hand.", "Cyberdeck") as null | anything in options
	if (isnull(choice) || !owner || QDELETED(src))
		return
	var/slot = options[choice]
	var/mob/living/carbon/human/H = owner
	switch (slot)
		if ("backdoor")
			H.cyber_trigger_backdoor()
			return
		if ("compile")
			H.cyber_compile_schematic()
			return
		if ("write")
			H.cyber_write_loot()
			return
	if (!slot)
		to_chat(owner, SPAN_NOTICE(status_text()))
		return
	eject_script(slot)


/obj/item/organ/internal/augment/active/cyberdeck/proc/eject_script(slot)
	var/singleton/cyber_script/S = scripts[slot]
	if (!S)
		to_chat(owner, SPAN_WARNING("Bay [slot] is already empty."))
		return
	scripts[slot] = null
	var/obj/item/cyber_script_chip/chip = new (get_turf(owner), S.type)
	owner.put_in_hands(chip)
	to_chat(owner, SPAN_NOTICE("You eject \the [S.name] from bay [slot]."))


/obj/item/organ/internal/augment/active/cyberdeck/proc/install_script(obj/item/cyber_script_chip/chip, mob/user)
	var/list/options = list()
	for (var/i = 1 to script_bays)
		var/singleton/cyber_script/S = scripts[i]
		options["Bay [i]: [S ? S.name : "empty"]"] = i
	var/choice = input(user, "Install \the [chip.script.name] into which bay?", "Cyberdeck") as null | anything in options
	if (isnull(choice) || QDELETED(chip) || chip.loc != user)
		return
	var/slot = options[choice]
	if (scripts[slot])
		eject_script(slot)
	scripts[slot] = chip.script
	to_chat(user, SPAN_NOTICE("[chip.script.name] installed in bay [slot]."))
	qdel(chip)


// ---------------------------------------------------------------------------
// ЧИП СКРИПТА. Использовать в руке: устанавливает скрипт в свободный слот деки.
// ---------------------------------------------------------------------------
/obj/item/cyber_script_chip
	name = "script chip"
	desc = "A data chip holding one netrunner script."
	icon = CYBER_ICON
	icon_state = "chip"
	color = CYBER_COLOR_NODE
	w_class = ITEM_SIZE_TINY
	var/script_type
	var/singleton/cyber_script/script


/obj/item/cyber_script_chip/Initialize(mapload, new_script_type)
	. = ..()
	if (ispath(new_script_type))
		script_type = new_script_type
	script = GET_SINGLETON(script_type)
	if (!script)
		return INITIALIZE_HINT_QDEL
	icon_state = script.chip_state
	SetName("script chip ([script.name])")
	desc = "A data chip holding the '[script.name]' script. [script.desc]"


/obj/item/cyber_script_chip/attack_self(mob/user)
	var/mob/living/carbon/human/H = user
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = istype(H) ? H.get_cyberdeck() : null
	if (!deck)
		to_chat(user, SPAN_WARNING("You have no working cyberdeck to load this into."))
		return
	deck.install_script(src, user)


/obj/item/cyber_script_chip/ping
	script_type = /singleton/cyber_script/ping

/obj/item/cyber_script_chip/proxy
	script_type = /singleton/cyber_script/proxy


// ---------------------------------------------------------------------------
// НЕЙРОПОРТ (любая рука). active/item: кнопка достаёт и убирает датаджек.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/item/neuroport
	name = "neuroport"
	desc = "A neural interface port in the forearm housing a retractable fibre-optic datajack."
	action_button_name = "Deploy datajack"
	augment_slots = AUGMENT_ARM
	item = /obj/item/cyber_datajack
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE   // только в плоть (не в протезы)
	origin_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_ENGINEERING = 2)


// ---------------------------------------------------------------------------
// Хелперы
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/get_cyberdeck()
	var/obj/item/organ/internal/augment/active/cyberdeck/D = locate() in internal_organs
	if (D && !D.is_broken())
		return D

/mob/living/carbon/human/proc/get_neuroport()
	var/obj/item/organ/internal/augment/active/item/neuroport/N = locate() in internal_organs
	if (N && !N.is_broken())
		return N

/obj/item/cyber_script_chip/breach
	script_type = /singleton/cyber_script/breach

/obj/item/cyber_script_chip/solntsepek
	script_type = /singleton/cyber_script/solntsepek

/obj/item/cyber_script_chip/hussar
	script_type = /singleton/cyber_script/hussar


// Готовые имплантеры для проверки и спавна: ударить себя (выбрав голову / руку) -- имплант встанет сразу.
/obj/item/device/augment_implanter/cyberdeck
	augment = /obj/item/organ/internal/augment/active/cyberdeck
	instant = TRUE

/obj/item/device/augment_implanter/neuroport
	augment = /obj/item/organ/internal/augment/active/item/neuroport
	instant = TRUE
