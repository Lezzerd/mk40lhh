// ---------------------------------------------------------------------------
// ОТРЕЗАННЫЙ КОНТУР (инженеры). Зажим-изолятор ставится на APC и выводит его отсек из общей сети целиком:
//   * в Сети на месте отсека дыра: ни пола, ни стен, ни устройств; раннеру туда не войти и не дотянуться;
//   * воткнутый в этот APC кабель даёт NO CARRIER; кто вошёл через него раньше -- вылетает;
//   * ИИ не видит отсек и не трогает в нём ничего; ядро, оставшееся внутри, в Сеть не выходит;
//   * сущность внутрь не пройдёт, а застигнутая внутри заперта и ломает технику там же;
//   * цена: рации молчат в обе стороны, у компьютеров нет NTNet, камеры не передают.
// Снять: инженер рукой за пару секунд; кто угодно ломом -- долго, громко и насовсем. APC погиб -- зажим упал.
// Отсек считается по зоне APC. Всё держится на in_void()/net_dead() (ai_void.dm): дыра она и есть дыра.
// ---------------------------------------------------------------------------
#define CYBER_GAP_FIT        (5 SECONDS)
#define CYBER_GAP_REMOVE     (2 SECONDS)
#define CYBER_GAP_TEAR       (12 SECONDS)

/obj/item/device/cyber_isolator
	name = "line isolator"
	desc = "A heavy clamp with two insulated jaws. Fitted over the data trunk of an APC, it takes the whole compartment off the ship's network - and off everything that lives on it."
	icon = CYBER_ITEM_ICON
	icon_state = "isolator_item"
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_ENGINEERING = 2, TECH_DATA = 2)
	matter = list(MATERIAL_STEEL = 2000, MATERIAL_PLASTIC = 1000)

/obj/item/device/cyber_isolator/use_before(atom/target, mob/living/user, click_parameters)
	var/obj/machinery/power/apc/P = target
	if (!istype(P))
		return ..()
	fit(P, user)
	return TRUE

/obj/item/device/cyber_isolator/proc/fit(obj/machinery/power/apc/P, mob/living/user)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!user.skill_check(SKILL_ELECTRICAL, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("There are forty cables behind that panel, and you have no idea which ones to bite."))
		return
	if (!P.area || web.airgaps[P.area])
		to_chat(user, SPAN_WARNING("\The [P] is already cut off."))
		return
	user.visible_message(SPAN_NOTICE("\The [user] starts fitting \a [src] to \the [P]."), SPAN_NOTICE("You start fitting \the [src] to \the [P]."))
	playsound(P, 'sound/items/Ratchet.ogg', 40, TRUE)
	if (!do_after(user, CYBER_GAP_FIT, P, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !P.area || web.airgaps[P.area] || !user.use_sanity_check(P, src))
		return
	if (!user.unEquip(src))
		return
	var/obj/structure/cyber_isolator/I = new (get_turf(P), P)
	user.visible_message(SPAN_NOTICE("\The [user] locks \the [I] shut."), SPAN_NOTICE("You lock \the [I] shut. The hum behind the panel stops."))
	cyber_log("cut [P.area.name] off the network.", user, P)
	qdel(src)


/obj/structure/cyber_isolator
	name = "line isolator"
	desc = "A clamp on the data trunk. Everything in this compartment is on its own."
	icon = CYBER_ITEM_ICON
	icon_state = "isolator"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	var/obj/machinery/power/apc/host
	var/area/cut

/obj/structure/cyber_isolator/Initialize(mapload, obj/machinery/power/apc/P)
	. = ..()
	if (!P?.area)
		return INITIALIZE_HINT_QDEL
	host = P
	cut = P.area
	pixel_x = P.pixel_x
	pixel_y = P.pixel_y
	GLOB.destroyed_event.register(P, src, PROC_REF(host_gone))
	playsound(src, 'sound/machines/BoltsDown.ogg', 50, TRUE)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.airgaps[cut] = src
	web.gap_changed(cut)

/obj/structure/cyber_isolator/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (host)
		GLOB.destroyed_event.unregister(host, src, PROC_REF(host_gone))
		host = null
	if (cut && web.airgaps[cut] == src)
		web.airgaps -= cut
		web.gap_changed(cut)
	cut = null
	return ..()

/obj/structure/cyber_isolator/proc/host_gone()
	come_off()

/// Зажим снят целым.
/obj/structure/cyber_isolator/proc/come_off(mob/living/user)
	if (QDELETED(src))
		return
	var/obj/item/device/cyber_isolator/I = new (get_turf(src))
	playsound(src, 'sound/machines/BoltsUp.ogg', 50, TRUE)
	qdel(src)
	user?.put_in_hands(I)

/obj/structure/cyber_isolator/attack_hand(mob/living/user)
	if (!istype(user) || user.incapacitated())
		return ..()
	if (!user.skill_check(SKILL_ELECTRICAL, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("The clamp does not budge. There is a trick to it, and you do not know it."))
		return TRUE
	user.visible_message(SPAN_NOTICE("\The [user] starts releasing \the [src]."), SPAN_NOTICE("You start releasing \the [src]."))
	if (do_after(user, CYBER_GAP_REMOVE, src, DO_REPAIR_CONSTRUCT) && !QDELETED(src))
		cyber_log("put [cut?.name] back on the network.", user, src)
		come_off(user)
	return TRUE

/obj/structure/cyber_isolator/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!isCrowbar(tool))
		return ..()
	user.visible_message(SPAN_WARNING("\The [user] wedges \the [tool] under \the [src] and leans on it!"), SPAN_WARNING("You wedge \the [tool] under \the [src] and lean on it."))
	playsound(src, 'sound/machines/airlock_creaking.ogg', 60, TRUE)
	if (!do_after(user, CYBER_GAP_TEAR, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !user.use_sanity_check(src, tool))
		return TRUE
	visible_message(SPAN_WARNING("\The [src] tears off in pieces!"))
	playsound(src, 'sound/effects/bang.ogg', 50, TRUE)
	cyber_sparks(src, 4)
	cyber_log("tore the isolator off in [cut?.name].", user, src)
	new /obj/item/stack/material/steel (get_turf(src))
	qdel(src)
	return TRUE


// ---------------------------------------------------------------------------
// Сеть
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// зона -> зажим, который её держит
	var/list/airgaps = list()

/singleton/cyber_web/proc/gapped(turf/T)
	return T && length(airgaps) && airgaps[T.loc]

/// Между этими двумя местами провода перерезаны.
/singleton/cyber_web/proc/gap_between(atom/A, atom/B)
	if (!length(airgaps))
		return FALSE
	var/area/here = get_area(A)
	var/area/there = get_area(B)
	return here != there && (airgaps[here] || airgaps[there])

/singleton/cyber_web/proc/gap_changed(area/A)
	view_rev++
	for (var/obj/machinery/camera/C in A)
		C.update_coverage()
	for (var/mob/observer/cyberspace/R in runners)
		R.refresh_view(TRUE)

/singleton/cyber_web/in_void(turf/T)
	return gapped(T) || ..()

/singleton/cyber_web/net_dead(turf/T)
	return gapped(T) || ..()

/// Застигнут внутри: десять секунд, чтобы выскочить наружу.
/mob/observer/cyberspace/carrier()
	return ..() && !web.gapped(loc) && !web.gapped(anchor_turf())

/mob/observer/cyberspace/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	if (!gap_refuses(H, A))
		return ..()
	return FALSE

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	if (!gap_refuses(H, chair))
		return ..()
	return FALSE

/mob/observer/cyberspace/proc/gap_refuses(mob/living/carbon/human/H, atom/port)
	var/obj/machinery/power/apc/P = port
	if (!web.gapped(get_turf(port)) && !(istype(P) && P.area && web.airgaps[P.area]))
		return FALSE
	to_chat(H, SPAN_WARNING("NO CARRIER."))
	sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
	return TRUE

/mob/observer/cyberspace/puppet_denial(mob/living/M)
	return ..() || (web.gapped(get_turf(M)) ? "NO CARRIER" : null)

/mob/observer/cyberspace/puppet_lost()
	return ..() || (web.gapped(get_turf(puppet)) ? "the machine left NTNet coverage" : null)

/datum/cyber_anomaly/prowl(singleton/cyber_web/web)
	if (!web.gapped(spot))      // заперта: стоит и ломает то, до чего достаёт
		return ..()


// ---------------------------------------------------------------------------
// ИИ
// ---------------------------------------------------------------------------
/mob/living/silicon/ai/cyber_dive_denial()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!. && web.gapped(get_turf(src)))
		return "NO CARRIER. There is no NTNet around the core."

/mob/living/silicon/ai/default_can_use_topic(src_object)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (istype(src_object, /atom) && web.gap_between(src, src_object))
		return STATUS_CLOSE
	return ..()

/mob/living/silicon/ai/ClickOn(atom/A, params)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (A && !istype(A, /obj/screen) && get_turf(A) && web.gap_between(src, A))
		to_chat(src, SPAN_WARNING("No response."))
		return
	return ..()


// ---------------------------------------------------------------------------
// Камеры и рации
// ---------------------------------------------------------------------------
/proc/cyber_gapped(atom/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return length(web.airgaps) && web.gapped(get_turf(A))

/obj/machinery/camera/can_use()
	return cyber_gapped(src) ? 0 : ..()

/obj/item/device/radio/talk_into(mob/living/M, message, channel, verb = "says", datum/language/speaking = null)
	if (cyber_gapped(src))
		if (loc == M)
			to_chat(M, SPAN_WARNING("\The [src] gives you nothing. Not even static."))
		return FALSE
	return ..()

/obj/item/device/radio/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()

/obj/item/device/radio/intercom/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()

/obj/item/device/radio/cyber_tap/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/item/storage/box/cyber_isolators
	name = "box of line isolators"
	desc = "Four clamps, one page of instructions, eleven pages of warnings."
	startswith = list(/obj/item/device/cyber_isolator = 4)

/obj/structure/closet/secure_closet/engineering_senior/LateInitialize(mapload)
	..()
	new /obj/item/storage/box/cyber_isolators (opened ? loc : src)

/obj/structure/closet/secure_closet/engineering_chief_sierra/LateInitialize(mapload)
	..()
	new /obj/item/storage/box/cyber_isolators (opened ? loc : src)

/singleton/hierarchy/supply_pack/engineering/cyber_isolators
	name = "Equipment - Line isolators"
	contains = list(/obj/item/storage/box/cyber_isolators)
	cost = 20
	containername = "line isolator crate"

/datum/design/item/cyber_isolator
	name = "line isolator"
	id = "cyber_isolator"
	req_tech = list(TECH_ENGINEERING = 2, TECH_DATA = 2)
	materials = list(MATERIAL_STEEL = 2000, MATERIAL_PLASTIC = 1000)
	build_path = /obj/item/device/cyber_isolator

/datum/technology/telecommunications/New()
	..()
	if (id == "ntnet_relay_communications_dais")
		unlocks_designs = unlocks_designs + "cyber_isolator"

#undef CYBER_GAP_FIT
#undef CYBER_GAP_REMOVE
#undef CYBER_GAP_TEAR
