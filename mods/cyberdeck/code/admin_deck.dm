// ---------------------------------------------------------------------------
// АДМИНСКАЯ ДЕКА: не ломается, практически не греется, держит сколько угодно файлов и
// бэкдоров и сама набирает ВСЕ скрипты мода -- новый подтип /singleton/cyber_script с
// командой попадёт в неё без правок здесь. Скрипты сисопа и кибертехника ей подчиняются.
// В игре не встречается: только спавн.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/admin
	name = "prototype cyberdeck ZERO"
	desc = "No maker's mark, no serial number, no seams. Whatever it is, it does not get warm."
	augment_flags = AUGMENT_MECHANICAL | AUGMENT_BIOLOGICAL | AUGMENT_CRYSTALINE
	icon_state = "deck_zero"
	origin_tech = null
	unacidable = TRUE
	max_heat = 999999
	hack_power = 100
	loot_max = 999
	backdoor_max = 999

/obj/item/organ/internal/augment/active/cyberdeck/admin/Initialize()
	default_scripts = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.command && !S.stock_max)   // без команды -- заготовка вроде /tech; код лежит отдельно (payloads.dm)
			default_scripts += S.type
	script_bays = length(default_scripts)
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/admin/take_internal_damage(amount, silent = 0)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/bruise()
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/die()
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/is_broken()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/admin/emp_act(severity)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/ex_act(severity)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/fire_act(datum/gas_mixture/air, exposed_temperature, exposed_volume)
	return

/// Чип -- копия: сам скрипт из деки не пропадает.
/obj/item/organ/internal/augment/active/cyberdeck/admin/eject_script(slot, mob/living/carbon/human/H)
	var/singleton/cyber_script/S = scripts[slot]
	if (!S)
		return FALSE
	H.put_in_hands(new /obj/item/cyber_script_chip(get_turf(H), S.type))
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/admin/drop_script(slot)
	return

/obj/item/device/augment_implanter/cyberdeck_admin
	name = "augment implanter (ZERO)"
	augment = /obj/item/organ/internal/augment/active/cyberdeck/admin
	instant = TRUE

/mob/observer/cyberspace/proc/has_admin_deck()
	return istype(deck, /obj/item/organ/internal/augment/active/cyberdeck/admin)

/// Слушаются ли раннера скрипты сисопа.
/mob/observer/cyberspace/proc/sysop_rights()
	return sysop || has_admin_deck()
