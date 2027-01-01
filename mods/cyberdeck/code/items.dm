// ---------------------------------------------------------------------------
// ВЕЩИ РЕАЛЬНОГО МИРА: как выглядят предметы мода (icons/cyber_items.dmi). Цвет запечён, color им не ставить.
// Палитра и стиль -- как у аугментов, дискет и деталей модульных компьютеров в ядре.
// Рисунки собирает tools/items.ps1 из tools/items.txt: там же палитра. Имена состояний -- в icons/README.md.
// Чип скрипта узнаётся по цвету платы: красная рвёт и бьёт, синяя смотрит и открывает, зелёная защищает и чинит,
// жёлтая оставляет что-то после себя, чёрная -- ИИ. По умолчанию синий (scripts.dm).
// ---------------------------------------------------------------------------
/// Кнопка импланта берёт картинку из нашего файла: в icons/obj/augment.dmi таких состояний нет.
/datum/action/item_action/organ/augment/cyber
	button_icon = CYBER_ITEM_ICON

/singleton/cyber_script/breach
	chip_state = "script_red"

/singleton/cyber_script/hard_breach
	chip_state = "script_red"

/singleton/cyber_script/shiv
	chip_state = "script_red"

/singleton/cyber_script/lance
	chip_state = "script_red"

/singleton/cyber_script/logic_bomb
	chip_state = "script_red"

/singleton/cyber_script/turncoat
	chip_state = "script_red"

/singleton/cyber_script/aegis
	chip_state = "script_green"

/singleton/cyber_script/ice_image
	chip_state = "script_green"

/singleton/cyber_script/tech
	chip_state = "script_green"

/singleton/cyber_script/tech/vulcan
	chip_state = "script_red"

/singleton/cyber_script/proxy
	chip_state = "script_gold"

/singleton/cyber_script/backdoor
	chip_state = "script_gold"

/singleton/cyber_script/tapeworm
	chip_state = "script_gold"

/singleton/cyber_script/protocol
	chip_state = "script_gold"

/singleton/cyber_script/protocol/ai
	chip_state = "script_ai"

/singleton/cyber_script/ai
	chip_state = "script_ai"


/// В чипсете видно занятые гнёзда.
/obj/item/organ/internal/augment/active/chipset/on_update_icon()
	..()
	ClearOverlays()
	for (var/i = 1 to min(length(chips), 2))
		AddOverlays(image(icon, "chipset_bay[i]"))

/// Наклейка прожжённого чипа -- цвета отдела.
/obj/item/cyber_chip/skill/on_update_icon()
	..()
	ClearOverlays()
	icon_state = skill ? "neurochip" : "neurochip_blank"
	if (skill)
		var/image/label = image(icon, "neurochip_label")
		label.color = skill.dept_color()
		AddOverlays(label)
