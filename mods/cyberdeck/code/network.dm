// ---------------------------------------------------------------------------
// ПОКРЫТИЕ. Веб живёт только там, где есть NTNet: правила те же, что у сетевых карт
// (палубы станции -- пока работает хоть одно реле; прочие уровни -- если рабочее реле
// стоит на этом же уровне или связанной с ним палубе).
//
//  * Есть покрытие -- раннер летает и над пустотой: космос вокруг корпуса и проёмы между
//    палубами. У самого края карты Сеть обрывается.
//  * Покрытие пропало -- всех раннеров уровня предупреждают и через CYBER_NET_GRACE
//    выбрасывают, как при аварийном выходе. Успел дойти до точки входа -- вышел чисто.
//  * НЕТ-СТАНЦИЯ -- портативное реле: ставится на пол, даёт NTNet своему уровню (и
//    компьютерам тоже), работает от батареи или от сети отсека. В неё саму можно
//    воткнуть датаджек, если на месте нет ни одного APC.
// ---------------------------------------------------------------------------
#define CYBER_NET_GRACE      (10 SECONDS)
#define CYBER_VOID_COLOR     "#1d2f7a"
#define CYBER_STATION_DRAIN  1.1             // Вт*ч за такт машины (2 с): батарея на 1000 -- около 30 минут

/// Пустота: космос или проём между палубами.
/proc/cyber_is_void(turf/T)
	return istype(T, /turf/space) || istype(T, /turf/simulated/open)

/// Есть ли NTNet на уровне.
/singleton/cyber_web/proc/ntnet_on(zlevel)
	if (!ntnet_global || !ntnet_global.check_function())
		return FALSE
	if ((zlevel in GLOB.using_map.station_levels) || (zlevel in GLOB.using_map.contact_levels))
		return TRUE
	var/list/connected = GetConnectedZlevels(zlevel)
	for (var/obj/machinery/ntnet_relay/R in ntnet_global.relays)
		if ((R.z in connected) && R.operable())
			return TRUE
	return FALSE

/// Пустота проходима, кроме полосы у края карты: там мир перебрасывает на другой уровень.
/singleton/cyber_web/can_enter(turf/T)
	if (!cyber_is_void(T))
		return ..()
	if (T.x <= TRANSITIONEDGE + 1 || T.y <= TRANSITIONEDGE + 1 || T.x >= world.maxx - TRANSITIONEDGE || T.y >= world.maxy - TRANSITIONEDGE)
		return FALSE
	return !ice_level(T)

/// Точку входа по возможности не ставим в космосе за обшивкой.
/singleton/cyber_web/nearest_enterable(turf/T)
	if (!cyber_is_void(T) && can_enter(T))
		return T
	for (var/r = 1 to 3)
		for (var/turf/N in orange(r, T))
			if (N.z == T.z && !cyber_is_void(N) && can_enter(N))
				return N
	return ..()

/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (!. && cyber_is_void(T))
		return CYBER_VOID_COLOR


// ---------------------------------------------------------------------------
// Раннер: вход только при покрытии, выброс при его потере
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// когда раннера выбросит из-за потери NTNet (0 -- связь есть)
	var/net_lost_at = 0
	var/net_beep = 0

/mob/observer/cyberspace/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	if (!no_carrier(H, get_z(A)))
		return ..()
	return FALSE

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	if (!no_carrier(H, get_z(chair)))
		return ..()
	return FALSE

/mob/observer/cyberspace/proc/no_carrier(mob/living/carbon/human/H, zlevel)
	if (web.ntnet_on(zlevel))
		return FALSE
	to_chat(H, SPAN_WARNING("NO CARRIER. There is no NTNet here. A working relay or a portable NET station would bring the Web up."))
	sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src))
		return
	network_tick()

/mob/observer/cyberspace/proc/network_tick()
	if (web.ntnet_on(z))
		if (net_lost_at)
			net_lost_at = 0
			console_print("CARRIER RESTORED.", CYBER_COLOR_LINKED)
			cyber_title("CARRIER RESTORED", "", CYBER_COLOR_LINKED, 12)
		return
	if (!net_lost_at)
		net_lost_at = world.time + CYBER_NET_GRACE
		console_error("NTNET CARRIER LOST. The Web folds in [CYBER_NET_GRACE / 10]s: reach your entry point or be thrown out.")
		cyber_title("CARRIER LOST", "THE WEB IS FOLDING", CYBER_COLOR_BREACHED, 30)
		system_voice("carrier", TRUE)
		purge_flash()
		cyber_shake(4, 10)
		sound_to(src, sound('sound/ambience/bsd_alarm.ogg', volume = 35))
		return
	if (world.time >= net_lost_at)
		jack_out(CYBER_EXIT_EMERGENCY, "NTNet is gone. The Web folds up around you and spits you out.")
		return
	if (world.time >= net_beep)   // каждую секунду сильнее рвёт картинку
		net_beep = world.time + 1 SECOND
		cyber_shake(2 + round((CYBER_NET_GRACE - (net_lost_at - world.time)) / 20), 4)
		command_flash()
		sound_to(src, sound('sound/machines/sensors/contact_lost.ogg', volume = 25))

/mob/observer/cyberspace/refresh_cyber_hud()
	. = ..()
	if (net_lost_at && hud_alert)
		hud_alert.set_alert("!! NTNET CARRIER LOST - EJECT IN [max(0, round((net_lost_at - world.time) / 10))]s !!")


// ---------------------------------------------------------------------------
// НЕТ-СТАНЦИЯ: чемоданчик и развёрнутое реле
// ---------------------------------------------------------------------------
/obj/item/device/cyber_netstation
	name = "portable NET station"
	desc = "A folded field relay. Unfold it on the floor and the whole sector around it gets NTNet - and with it, the Web. A netrunner can jack straight into it."
	icon = CYBER_ICON
	icon_state = "station_item"
	w_class = ITEM_SIZE_LARGE
	origin_tech = list(TECH_DATA = 4, TECH_BLUESPACE = 2, TECH_ENGINEERING = 3)
	matter = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 1000)
	var/obj/item/cell/cell

/obj/item/device/cyber_netstation/Initialize()
	. = ..()
	if (!cell)
		cell = new /obj/item/cell/high(src)

/obj/item/device/cyber_netstation/Destroy()
	QDEL_NULL(cell)
	return ..()

/obj/item/device/cyber_netstation/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("[cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."] Use it in hand to unfold it."))

/obj/item/device/cyber_netstation/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (istype(tool, /obj/item/cell) && !istype(tool, /obj/item/cell/device))
		if (cell)
			to_chat(user, SPAN_WARNING("There is a battery inside. Unfold the station and pull it out first."))
		else if (user.unEquip(tool, src))
			cell = tool
			to_chat(user, SPAN_NOTICE("You slot \the [tool] into \the [src]."))
		return TRUE
	return ..()

/obj/item/device/cyber_netstation/attack_self(mob/living/user)
	var/turf/T = get_turf(user)
	if (!istype(T, /turf/simulated/floor) || (locate(/obj/machinery/ntnet_relay) in T))
		to_chat(user, SPAN_WARNING("There is no room to unfold it here."))
		return
	user.visible_message(SPAN_NOTICE("[user] starts unfolding \the [src]."), SPAN_NOTICE("You start unfolding \the [src]."))
	if (!do_after(user, 4 SECONDS, src) || QDELETED(src) || loc != user || get_turf(user) != T)
		return
	if (!user.unEquip(src, T))
		return
	var/obj/machinery/ntnet_relay/portable/P = new (T)
	P.cell = cell
	if (cell)
		cell.forceMove(P)
		cell = null
	P.boot()
	user.visible_message(SPAN_NOTICE("\The [P] unfolds its antennas and hums to life."))
	qdel(src)


/obj/machinery/ntnet_relay/portable
	name = "portable NET station"
	desc = "An unfolded field relay. While its battery lasts, the whole sector has NTNet and the Web."
	icon = CYBER_ICON
	icon_state = "station"
	density = FALSE
	use_power = POWER_USE_OFF
	active_power_usage = 0
	idle_power_usage = 0
	construct_state = null
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT | MACHINE_STAT_NOPOWER
	dos_capacity = 200
	machine_name = "portable NET station"
	machine_desc = "A battery-powered field relay."
	var/obj/item/cell/cell
	var/was_up = FALSE
	var/warned_low = FALSE

/obj/machinery/ntnet_relay/portable/Destroy()
	QDEL_NULL(cell)
	return ..()

/// В отсеке есть ток: станция работает от него и заряжает батарею.
/obj/machinery/ntnet_relay/portable/proc/on_grid()
	var/area/A = get_area(src)
	return A && A.apc && A.powered(EQUIP)

/obj/machinery/ntnet_relay/portable/operable()
	if (!enabled || dos_failure || QDELETED(src) || MACHINE_IS_BROKEN(src) || GET_FLAGS(stat, MACHINE_STAT_EMPED))
		return FALSE
	return on_grid() || (cell && cell.charge > 0)

/obj/machinery/ntnet_relay/portable/proc/boot()
	playsound(src, 'sound/effects/phasein.ogg', 35, FALSE)
	announce_state()

/obj/machinery/ntnet_relay/portable/proc/announce_state()
	var/up = operable()
	if (up == was_up)
		return
	was_up = up
	if (up)
		warned_low = FALSE
		set_light(3, 0.6, CYBER_COLOR_NODE)
		visible_message(SPAN_NOTICE("\The [src] chirps: \"CARRIER UP.\""))
		playsound(src, 'sound/machines/triple_beep.ogg', 35, FALSE)
	else
		set_light(0)
		visible_message(SPAN_WARNING("\The [src] whines down: \"CARRIER LOST.\""))
		playsound(src, 'sound/machines/buzz-two.ogg', 40, FALSE)
	update_icon()

/obj/machinery/ntnet_relay/portable/Process()
	if (dos_overload)
		dos_overload = max(0, dos_overload - dos_dissipate)
	if (dos_failure)
		if (!dos_overload)
			dos_failure = FALSE
	else if (dos_overload > dos_capacity)
		dos_failure = TRUE
	if (enabled && cell)
		if (on_grid())
			if (!cell.fully_charged())
				cell.give(CYBER_STATION_DRAIN * 4)
				use_power_oneoff(2000)
		else
			cell.use(min(cell.charge, CYBER_STATION_DRAIN))
			if (!warned_low && cell.percent() < 15)
				warned_low = TRUE
				visible_message(SPAN_WARNING("\The [src] beeps: \"BATTERY LOW.\""))
				playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
	announce_state()

/obj/machinery/ntnet_relay/portable/on_update_icon()
	ClearOverlays()
	icon_state = "station"
	if (operable())
		var/image/L = image(icon, "station_lights")
		L.color = CYBER_COLOR_NODE
		AddOverlays(list(L, emissive_appearance(icon, "station_lights")))

/obj/machinery/ntnet_relay/portable/examine(mob/user, distance)
	. = ..()
	if (distance <= 2)
		to_chat(user, SPAN_NOTICE("[operable() ? "The carrier is up." : "The carrier is down."] [on_grid() ? "Running on area power." : "Running on battery."] [cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."]"))
		to_chat(user, SPAN_NOTICE("Plug a datajack into it to enter the Web."))

/obj/machinery/ntnet_relay/portable/interface_interact(mob/living/user)
	var/list/options = list(enabled ? "Switch off" : "Switch on", "Fold up")
	if (cell)
		options += "Remove battery"
	var/choice = input(user, "[cell ? "Battery: [round(cell.percent())]%" : "No battery"].", name) as null | anything in options
	if (!choice || QDELETED(src) || user.incapacitated() || !Adjacent(user))
		return TRUE
	switch (choice)
		if ("Switch off", "Switch on")
			enabled = !enabled
			announce_state()
		if ("Remove battery")
			if (cell)
				user.put_in_hands(cell)
				cell = null
				announce_state()
		if ("Fold up")
			if (do_after(user, 3 SECONDS, src) && !QDELETED(src))
				var/obj/item/device/cyber_netstation/I = new (loc)
				QDEL_NULL(I.cell)
				if (cell)
					I.cell = cell
					cell.forceMove(I)
					cell = null
				user.put_in_hands(I)
				qdel(src)
	return TRUE

/obj/machinery/ntnet_relay/portable/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (istype(tool, /obj/item/cell) && !istype(tool, /obj/item/cell/device))
		if (cell)
			to_chat(user, SPAN_WARNING("There is already a battery inside."))
		else if (user.unEquip(tool, src))
			cell = tool
			to_chat(user, SPAN_NOTICE("You slot \the [tool] into \the [src]."))
			announce_state()
		return TRUE
	return ..()

/// Датаджек втыкается и в нет-станцию: дальше всё как с APC.
/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (istype(A, /obj/machinery/ntnet_relay/portable))
		try_jack_in(A, user)
		return TRUE
	return ..()

/datum/design/item/cyber_netstation
	name = "portable NET station"
	id = "cyber_netstation"
	req_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 1000)
	build_path = /obj/item/device/cyber_netstation

/// Чертёж открывается вместе с реле NTNet (ветка DAIS).
/datum/technology/telecommunications/New()
	..()
	if (id == "ntnet_relay_communications_dais")
		unlocks_designs = unlocks_designs + "cyber_netstation"

/singleton/hierarchy/supply_pack/engineering/cyber_netstation
	name = "Equipment - Portable NET station"
	contains = list(/obj/item/device/cyber_netstation)
	cost = 60
	containername = "portable NET station crate"

#undef CYBER_NET_GRACE
#undef CYBER_VOID_COLOR
#undef CYBER_STATION_DRAIN
