// ---------------------------------------------------------------------------
// СКРИПТЫ КИБЕРДЕКИ. Три слота; каждый слот хранит /singleton/cyber_script.
// Новый скрипт = новый подтип + (опционально) чип /obj/item/cyber_script_chip.
// Нагрев (heat) -- ресурс деки: растёт от скриптов, остывает со временем.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/name = "script"
	var/desc = "Does something."
	/// Иконка кнопки (btn_*)
	var/glyph = "btn_script"
	var/heat = 10
	var/cooldown = 5 SECONDS
	/// Требует клика по цели после "взвода" кнопки
	var/targeted = FALSE

/// null -- можно; текст -- отказ
/singleton/cyber_script/proc/can_use(mob/observer/cyberspace/user, atom/target)
	return null

/singleton/cyber_script/proc/use(mob/observer/cyberspace/user, atom/target)
	return


// PING: расходящаяся волна, выявляющая устройства вокруг -- в том числе за ICE.
/singleton/cyber_script/ping
	name = "PING"
	desc = "Emits a sweep that reveals nearby devices, even behind ICE, for a short time."
	glyph = "btn_ping"
	heat = 8
	cooldown = 8 SECONDS

/singleton/cyber_script/ping/use(mob/observer/cyberspace/user, atom/target)
	user.do_ping()


// BREACH: агрессивное подключение к обнаруженному устройству. Шумно: искры и
// маячки в реальном мире, запись в журнал IDS, риск для деки при провале.
/singleton/cyber_script/breach
	name = "BREACH"
	desc = "Aggressively forces a connection to a detected device. Loud: sparks and beacons appear on the real device."
	glyph = "btn_breach"
	heat = 25
	cooldown = 20 SECONDS
	targeted = TRUE

/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target)
	var/obj/machinery/M = target
	if (!istype(M) || !user.shown_nodes[M])
		return "BREACH needs a visible or detected device as its target."
	if (user.breach_target)
		return "A breach is already in progress."
	if (user.breached[M] > world.time)
		return "That device is already breached."
	if (get_dist(user, M) > CYBER_BREACH_RANGE)
		return "Target is out of range."
	return null

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target)
	user.begin_breach(target)


// ---------------------------------------------------------------------------
// PING (аватар)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/do_ping()
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/obj/machinery/M in range(CYBER_PING_RANGE, T))
		if (!isturf(M.loc) || !web.node_for(M))
			continue
		detected[M] = world.time + CYBER_DETECT_TIME
		found++
	// кольцо-волна (клиентский эффект)
	if (client)
		var/image/I = image(CYBER_ICON, T, "ping")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX
		I.color = CYBER_COLOR_PING
		I.alpha = 220
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
		client.images += I
		store_fx += I
		animate(I, transform = matrix(CYBER_PING_RANGE * 2, 0, 0, 0, CYBER_PING_RANGE * 2, 0), alpha = 0, time = 14, easing = SINE_EASING)
		addtimer(new Callback(src, PROC_REF(drop_fx), I), 16)
	to_chat(src, SPAN_NOTICE("PING: [found] device\s answered."))
	refresh_view(TRUE)


/mob/observer/cyberspace/proc/drop_fx(image/I)
	if (client)
		client.images -= I
	store_fx -= I


// ---------------------------------------------------------------------------
// BREACH (аватар)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin_breach(obj/machinery/M)
	var/singleton/cyber_node/N = web.node_for(M)
	if (!N)
		return
	breach_target = M
	breach_steps = 0
	var/obj/effect/cyber_beacon/B = new (get_turf(M), M)
	beacons[M] = B
	M.visible_message(SPAN_WARNING("\The [M] flickers as something probes it!"))
	cyber_sparks(M, 2)
	if (ntnet_global)
		ntnet_global.add_log_with_ids_check("Unauthorized low-level handshake attempt on [M.name].")
	to_chat(src, SPAN_NOTICE("<b>BREACH</b> started on [N.name] \"[M.name]\". Stay within range."))


/mob/observer/cyberspace/proc/abort_breach(reason)
	var/obj/machinery/M = breach_target
	breach_target = null
	breach_steps = 0
	if (reason)
		to_chat(src, SPAN_WARNING(reason))
	if (M)
		end_beacon(M, 5 SECONDS)


/mob/observer/cyberspace/proc/process_breach()
	var/obj/machinery/M = breach_target
	if (!M)
		return
	if (QDELETED(M) || M.z != z || get_dist(src, M) > CYBER_BREACH_RANGE)
		abort_breach("Breach aborted: the link to the device was lost.")
		return
	breach_steps++
	if (!(breach_steps % 2))
		cyber_sparks(M, 2)
	if (breach_steps >= CYBER_BREACH_STEPS)
		finish_breach()


/mob/observer/cyberspace/proc/finish_breach()
	var/obj/machinery/M = breach_target
	breach_target = null
	breach_steps = 0
	var/singleton/cyber_node/N = web.node_for(M)
	if (!N)
		end_beacon(M, 3 SECONDS)
		return
	var/chance = 80 - N.security * 12 - round(deck.heat / 5)
	chance = clamp(round(chance * deck.hack_power), 15, 92)
	if (prob(chance))
		breached[M] = world.time + CYBER_BREACH_HOLD
		N.on_breach(M)
		cyber_sparks(M, 4)
		to_chat(src, SPAN_NOTICE("<b>BREACH SUCCESSFUL.</b> You have full access to \"[M.name]\" for [CYBER_BREACH_HOLD / 10] seconds."))
	else
		deck.take_internal_damage(rand(3, 8))
		deck.heat = min(deck.max_heat, deck.heat + 10)
		cyber_sparks(M, 5)
		to_chat(src, SPAN_DANGER("<b>BREACH FAILED.</b> Counter-pulse scorches your deck."))
		end_beacon(M, 15 SECONDS)


/// Убрать маячок (с задержкой, чтобы след взлома оставался заметен).
/mob/observer/cyberspace/proc/end_beacon(obj/machinery/M, delay)
	var/obj/effect/cyber_beacon/B = beacons[M]
	beacons -= M
	if (B && !QDELETED(B))
		QDEL_IN(B, delay)


/// Снять истёкшие взломы.
/mob/observer/cyberspace/proc/expire_breaches(force = FALSE)
	for (var/obj/machinery/M in breached.Copy())
		if (force || breached[M] < world.time)
			breached -= M
			var/singleton/cyber_node/N = web.node_for(M)
			if (N && !QDELETED(M))
				N.on_breach_end(M)
			end_beacon(M, force ? 8 SECONDS : 3 SECONDS)
			if (!force)
				to_chat(src, SPAN_WARNING("Connection to \"[M.name]\" has timed out."))


// ---------------------------------------------------------------------------
// ЭФФЕКТЫ В РЕАЛЬНОМ МИРЕ: искры и маячок на взламываемом устройстве.
// ---------------------------------------------------------------------------
/proc/cyber_sparks(atom/target, amount = 3)
	if (QDELETED(target))
		return
	sparks(amount, 1, get_turf(target))


/obj/effect/cyber_beacon
	name = "intrusion beacon"
	desc = "A flickering red light. Something is breaking into this device."
	icon = CYBER_ICON
	icon_state = "beacon"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/obj/machinery/target

/obj/effect/cyber_beacon/Initialize(mapload, obj/machinery/M)
	. = ..()
	target = M
	pixel_y = 6
	set_light(3, 0.7, "#ff2a2a")
	pulse()

/obj/effect/cyber_beacon/Destroy()
	target = null
	return ..()

/obj/effect/cyber_beacon/proc/pulse()
	if (QDELETED(src))
		return
	animate(src, alpha = 90, time = 4)
	animate(alpha = 255, time = 4)
	addtimer(new Callback(src, PROC_REF(pulse)), 8)
