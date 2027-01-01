// ---------------------------------------------------------------------------
// ОТСЕК, В КОТОРОМ СТОИТ ИИ. Пока он в отсеке, отсек его: все устройства видны, открыты и слушаются без
// взлома, блокировки расходятся сами, протоколы и SEIZE ложатся сразу. Вышел -- всё потерял.
//   CYBER_ROOM_SETTLE  сколько он обживается, прежде чем отсек станет его;
//   CYBER_ROOM_SIGN    когда там мигают лампы: снаружи это единственный знак, что он пришёл.
// Чужих отсеков он не чует: для них есть PING, как у всех. Один вопрос на всех: owns(вещь).
// ---------------------------------------------------------------------------
#define CYBER_ROOM_SETTLE   35
#define CYBER_ROOM_SIGN     10
#define CYBER_ROOM_REBUILD  (5 SECONDS)      // как часто заново собирать список устройств отсека

/// Стоит ли вещь в отсеке; дверь принадлежит обоим отсекам, которые делит.
/proc/cyber_borders(obj/O, area/A)
	var/turf/T = get_turf(O)
	if (!T || !A || istype(A, /area/space))
		return FALSE
	if (T.loc == A)
		return TRUE
	if (istype(O, /obj/machinery/door))
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			if (N && N.loc == A)
				return TRUE
	return FALSE

/mob/observer/cyberspace
	var/next_sense = 0

/mob/observer/cyberspace/ai
	var/area/own_area
	var/own_since = 0
	var/own_signed = FALSE
	var/next_own_list = 0

/mob/observer/cyberspace/ai/proc/owns(obj/O)
	return own_area && own_signed && world.time >= own_since + CYBER_ROOM_SETTLE && !QDELETED(O) && get_z(O) == z && cyber_borders(O, own_area)

/// Где он сейчас. Сменил отсек -- прежний забыт весь, кроме того, что держит прокси.
/mob/observer/cyberspace/ai/proc/settle()
	var/area/here = get_area(src)
	if (here != own_area)
		for (var/obj/O in linked)
			if (cyber_borders(O, own_area) && !web.proxy_covering(O))
				linked -= O
		own_area = here
		own_since = world.time
		own_signed = FALSE
		next_own_list = 0
		sensed.Cut()
		return
	if (!own_signed && world.time >= own_since + CYBER_ROOM_SIGN)
		own_signed = TRUE
		cyber_blink_lights(loc, 7, 5, 3, own_area)

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (!leaving && !QDELETED(src))
		settle()

/mob/observer/cyberspace/ai/refresh_view(force = FALSE)
	sense_nodes()
	return ..()

/// Устройства своего отсека и машины, в которых можно сидеть.
/mob/observer/cyberspace/proc/sense_nodes()
	return

/mob/observer/cyberspace/ai/sense_nodes()
	if (world.time < next_sense)
		return
	next_sense = world.time + 1 SECOND
	settle()
	if (world.time >= next_own_list)
		next_own_list = world.time + CYBER_ROOM_REBUILD
		sensed.Cut()
		if (own_area && !istype(own_area, /area/space))
			var/until = world.time + CYBER_ROOM_REBUILD + 2 SECONDS
			for (var/obj/O in own_area)
				if (O.z == z && (istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && web.node_for(O))
					sensed[O] = until
	felt_puppets.Cut()
	for (var/mob/living/M in GLOB.alive_mobs)
		if (M.z != z || !cyber_puppet_kind(M))
			continue
		var/mob/living/bot/B = M
		if (get_area(M) == own_area || (istype(B) && core && B.cyber_lord == core))
			felt_puppets[M] = TRUE

/// Людей с имплантами он тоже видит только у себя; прочих -- пингом.
/mob/observer/cyberspace/ai/body_visible(mob/living/H)
	return ..() || (own_area && get_area(H) == own_area)

/mob/observer/cyberspace/ai/body_candidates()
	. = ..()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H.z == z && get_dist(src, H) <= max(view_hx, view_hy))
			. |= H

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return (owns(O) && !web.cut_off(get_turf(O))) || ..()

/mob/observer/cyberspace/ai/has_hacked(obj/O)
	return ..() || owns(O)

/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/O)
	var/mob/observer/cyberspace/ai/M = user
	if (istype(M) && M.owns(O))
		return null
	return ..()

/mob/observer/cyberspace/ai/gate_denial(obj/machinery/door/airlock/D)
	return owns(D) ? null : ..()

/mob/observer/cyberspace/ai/bump_gate(turf/T)
	var/obj/machinery/door/airlock/D = web.gate_at(T)
	if (D && owns(D))
		web.open_gate(D)
		return
	return ..()

#undef CYBER_ROOM_SETTLE
#undef CYBER_ROOM_SIGN
#undef CYBER_ROOM_REBUILD
