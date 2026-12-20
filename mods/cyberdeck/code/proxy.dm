// ---------------------------------------------------------------------------
// ПРОКСИ. Взлом в Вебе устроен так:
//   1. PING раскрывает устройства (на 10 с, видно всем раннерам);
//   2. скрипт PROXY ставит прокси на КОНСОЛЬ или APC;
//   3. прокси даёт право устанавливать соединения с устройствами в его зоне:
//      консоль -- радиус CYBER_PROXY_RADIUS, APC -- весь отсек этого APC;
//   4. соединение (клик по раскрытому устройству, небольшой кулдаун) открывает
//      работу с ним; быстрые повторные клики запускают брутфорс -- он обходит
//      кулдаун, но сыплет искрами в реальном мире.
// ---------------------------------------------------------------------------
/datum/cyber_proxy
	var/obj/target
	var/mob/observer/cyberspace/owner
	/// Отсек APC (null для консоли)
	var/area/area
	var/expire = 0
	var/saved_emagged = FALSE

/datum/cyber_proxy/New(obj/T, mob/observer/cyberspace/who)
	..()
	target = T
	owner = who
	expire = world.time + CYBER_PROXY_TIME
	var/obj/machinery/power/apc/A = T
	if (istype(A))
		// Взломанный APC выглядит взломанным: штатная иконка apcemag (через emagged).
		// emagged заодно снимает замок панели. По снятии прокси всё возвращается.
		area = A.area
		saved_emagged = A.emagged
		A.emagged = TRUE
		A.update_icon()
	else
		var/obj/machinery/computer/C = T
		if (istype(C))
			LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - relay service installed by a remote session, user: [who.ckey]")

/datum/cyber_proxy/Destroy()
	var/obj/machinery/power/apc/A = target
	if (istype(A) && !QDELETED(A))
		A.emagged = saved_emagged
		A.update_icon()
	target = null
	owner = null
	area = null
	return ..()

/datum/cyber_proxy/proc/covers(obj/O)
	if (QDELETED(target) || QDELETED(O) || O.z != target.z)
		return FALSE
	if (area)
		return get_area(O) == area
	return get_dist(O, target) <= CYBER_PROXY_RADIUS


// Журнал консоли: никнейм раннера остаётся в системе. Видит тот, кто разбирается в компьютерах.
/obj/machinery/computer
	var/list/cyber_proxy_log

/obj/machinery/computer/examine(mob/user)
	. = ..()
	if (length(cyber_proxy_log) && get_dist(user, src) <= 1 && user.skill_check(SKILL_COMPUTER, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("The system log shows unauthorised remote sessions:"))
		var/shown = 0
		for (var/i = length(cyber_proxy_log), i >= 1 && shown < 5, i--)
			to_chat(user, SPAN_WARNING("  [cyber_proxy_log[i]]"))
			shown++


// ---------------------------------------------------------------------------
// Установка прокси (аватар)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin_proxy(obj/O)
	job_target = O
	job_steps = 0
	to_chat(src, SPAN_NOTICE("<b>PROXY:</b> injecting a relay into \the [O]. Stay within range."))

/mob/observer/cyberspace/proc/abort_job(reason)
	job_target = null
	job_steps = 0
	if (reason)
		to_chat(src, SPAN_WARNING(reason))

/mob/observer/cyberspace/proc/process_job()
	var/obj/O = job_target
	if (!O)
		return
	if (QDELETED(O) || O.z != z || get_dist(src, O) > CYBER_PROXY_RANGE)
		abort_job("The proxy injection failed: the link to the target was lost.")
		return
	job_steps++
	if (job_steps >= CYBER_PROXY_STEPS)
		finish_proxy()

/mob/observer/cyberspace/proc/finish_proxy()
	var/obj/O = job_target
	job_target = null
	job_steps = 0
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || !N.proxy_host || web.proxy_on(O))
		return
	var/chance = clamp(round((92 - N.security * 8 - deck.heat / 6) * deck.hack_power), 20, 95)
	if (prob(chance))
		web.add_proxy(new /datum/cyber_proxy(O, src))
		if (ntnet_global)
			var/id = N.label(O)
			ntnet_global.add_log_with_ids_check("Unauthorized relay service detected on [O.name][id ? " ([id])" : ""].")
		cyber_sparks_hud_flash()
		to_chat(src, SPAN_NOTICE("<b>PROXY ONLINE</b> on the [N.name]. [istype(O, /obj/machinery/power/apc) ? "The whole compartment is now in reach." : "Devices within [CYBER_PROXY_RADIUS] tiles are now in reach."]"))
		system_voice("proxy", TRUE)
	else
		deck.take_internal_damage(rand(3, 8))
		deck.heat = min(deck.max_heat, deck.heat + 10)
		cyber_sparks(O, 4)
		to_chat(src, SPAN_DANGER("<b>PROXY FAILED.</b> A counter-pulse scorches your deck."))
		system_voice("denied", TRUE)


// ---------------------------------------------------------------------------
// Соединение с устройством через прокси; брутфорс при быстрых повторных кликах
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/try_connect(obj/O)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N)
		return
	if (!web.proxy_covering(O))
		to_chat(src, SPAN_WARNING("No proxy covers that device. Install a PROXY on a console or APC nearby."))
		return
	if (N.is_dead(O))
		to_chat(src, SPAN_WARNING("The [N.name] is dark: no signal."))
		return
	if (world.time >= next_connect)
		establish_link(O, N)
		return
	// кулдаун: быстрые клики подряд = брутфорс
	if (world.time - last_connect_click > CYBER_BRUTE_WINDOW)
		connect_spam = 0
	last_connect_click = world.time
	connect_spam++
	if (connect_spam >= CYBER_BRUTE_CLICKS)
		brute_force(O, N)
	else
		to_chat(src, SPAN_WARNING("The handshake is still cooling down ([round((next_connect - world.time) / 10, 0.1)]s). Hammering it might force it."))

/mob/observer/cyberspace/proc/establish_link(obj/O, singleton/cyber_node/N)
	linked[O] = world.time + CYBER_LINK_TIME
	next_connect = world.time + CYBER_CONNECT_COOLDOWN
	connect_spam = 0
	deck.heat = min(deck.max_heat, deck.heat + 2)
	var/id = N.label(O)
	to_chat(src, SPAN_NOTICE("Link established with the [N.name][id ? " [id]" : ""]. Click it again to use it."))
	refresh_view(TRUE)

/mob/observer/cyberspace/proc/brute_force(obj/O, singleton/cyber_node/N)
	connect_spam = 0
	if (deck.heat + 8 > deck.max_heat)
		to_chat(src, SPAN_WARNING("The deck is too hot to brute-force anything."))
		return
	deck.heat += 8
	cyber_sparks(O, 3)
	O.visible_message(SPAN_WARNING("\The [O] sparks and chatters as something hammers at it!"))
	var/obj/effect/cyber_beacon/B = new (get_turf(O))
	QDEL_IN(B, 3 SECONDS)
	if (ntnet_global)
		ntnet_global.add_log_with_ids_check("Brute-force handshake flood against [O.name].")
	cyber_sparks_hud_flash()
	establish_link(O, N)
	to_chat(src, SPAN_DANGER("<b>BRUTE FORCE:</b> the handshake is forced - and every sensor nearby has noticed."))
	system_voice("brute")

/// Снять истёкшие или потерявшие прокси соединения.
/mob/observer/cyberspace/proc/expire_links()
	for (var/obj/O in linked.Copy())
		if (QDELETED(O) || linked[O] < world.time || !web.proxy_covering(O))
			if (device_target == O)
				stop_device_session()
			linked -= O
			if (!QDELETED(O))
				to_chat(src, SPAN_WARNING("The link to \the [O] has dropped."))
