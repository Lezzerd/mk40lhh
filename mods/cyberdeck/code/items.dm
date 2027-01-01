// ---------------------------------------------------------------------------
// ВЕЩИ РЕАЛЬНОГО МИРА: как выглядят предметы мода (icons/cyber_items.dmi). Цвет запечён, color им не ставить.
// Палитра и стиль -- как у аугментов, дискет и деталей модульных компьютеров в ядре.
// Рисунки собирает tools/items.ps1 из tools/items.txt: там же палитра. Имена состояний -- в icons/README.md.
// Флешка -- flash.dm. Вещи объёмные, в изометрии; машины -- лицом к зрителю, как в ядре; плоские иконки остаются Сети (cyberweb.dmi).
// ---------------------------------------------------------------------------
/// Кнопка импланта берёт картинку из нашего файла: в icons/obj/augment.dmi таких состояний нет.
/datum/action/item_action/organ/augment/cyber
	button_icon = CYBER_ITEM_ICON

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
