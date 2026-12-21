// ---------------------------------------------------------------------------
// NTOS-УСТРОЙСТВА В ВЕБЕ.
//  * Модульные консоли (NTOS) подписаны своим настоящим сетевым NID ("NID417"),
//    как в мониторе NTNet; соединение открывает раннеру их ОС.
//  * Портативные устройства -- КПК, планшеты, ноутбуки, телеэкраны, наручные и
//    прочие /obj/item/modular_computer -- тоже узлы Веба. Пинг находит их и в
//    кармане, и в руке: узел рисуется на том, кто несёт устройство, и ходит за ним.
//  * На портативное устройство можно поставить прокси (BREACH, затем PROXY): зона
//    прокси -- радиус вокруг устройства, и она перемещается вместе с ним.
// ---------------------------------------------------------------------------

/// Все портативные NTOS-устройства (их нет в range() тайлов, пока они в инвентаре).
GLOBAL_LIST_EMPTY(cyber_handhelds)

/obj/item/modular_computer/Initialize()
	. = ..()
	GLOB.cyber_handhelds += src

/obj/item/modular_computer/Destroy()
	GLOB.cyber_handhelds -= src
	return ..()


/// Атом, который стоит на тайле и несёт O (сам O, если он лежит на тайле). null -- вне карты.
/proc/cyber_anchor(atom/movable/O)
	var/atom/movable/A = O
	while (A && !isturf(A.loc))
		if (!istype(A.loc, /atom/movable))
			return null
		A = A.loc
	return A

/// Настоящий сетевой NID NTOS-устройства ("NID417") или null.
/proc/cyber_ntos_nid(obj/O)
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os)
		return null
	var/obj/item/stock_parts/computer/network_card/card = os.get_component(PART_NETWORK)
	if (!card || isnull(card.identification_id))
		return null
	return "NID[card.identification_id]"

/// Открыть раннеру ОС устройства; выключенное устройство включается само. FALSE -- у объекта нет NTOS.
/proc/cyber_open_ntos(mob/user, obj/O)
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os)
		return FALSE
	if (!os.on)
		var/obj/item/modular_computer/C = O
		if (istype(C))
			if (C.bsod || !C.processor_unit || !(C.apc_power(0) || C.battery_power(0)))
				to_chat(user, SPAN_WARNING("\The [C] has no power to boot."))
				return TRUE
			C.enable_computer()
			var/mob/living/holder = cyber_anchor(C)
			if (istype(holder) && holder != C)
				to_chat(holder, SPAN_WARNING("\The [C] lights up on its own."))
		else
			var/obj/machinery/M = O
			if (istype(M) && M.inoperable())
				return TRUE
			os.system_boot()
	os.ui_interact(user)
	return TRUE


// ---------------------------------------------------------------------------
// Узлы
// ---------------------------------------------------------------------------
/singleton/cyber_node/terminal/label(obj/O)
	. = ..()
	if (!.)
		. = cyber_ntos_nid(O)

/singleton/cyber_node/terminal/interact(mob/observer/cyberspace/user, obj/O)
	if (!cyber_open_ntos(user, O))
		..()


/singleton/cyber_node/handheld
	name = "Handheld"
	desc = "A portable NTOS device: a PDA, tablet, laptop or wrist computer. Can host a proxy that travels with its carrier."
	glyph = "node_handheld"
	machine_types = list(/obj/item/modular_computer)
	security = 1
	proxy_host = TRUE

/singleton/cyber_node/handheld/label(obj/O)
	return cyber_ntos_nid(O)

/// Без сетевой карты устройство в Сети не видно -- как мёртвое.
/singleton/cyber_node/handheld/is_dead(obj/O)
	var/obj/item/modular_computer/C = O
	return !cyber_ntos_nid(O) || (istype(C) && C.bsod)

/singleton/cyber_node/handheld/interact(mob/observer/cyberspace/user, obj/O)
	cyber_open_ntos(user, O)

/singleton/cyber_node/handheld/describe(obj/O)
	. = ..()
	var/atom/movable/A = cyber_anchor(O)
	if (ismob(A))
		. += " Carried by [A]."


/// Узел на носителе (человеке): не наследовать его поворот (лёг), цвет и прозрачность.
/proc/cyber_follow(image/I, atom/at)
	if (I && ismob(at))
		I.appearance_flags |= RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	return I
