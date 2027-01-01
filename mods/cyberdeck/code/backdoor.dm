// ---------------------------------------------------------------------------
// БЭКДОРЫ. В Сети: INSTALL BACKDOOR <NID> на уже взломанное устройство -- с живым
// соединением, со снятым файрволом или под прокси. Потом в РЕАЛЬНОМ мире хозяин деки
// вызывает бэкдор (Trigger Backdoor): над устройством у него одного
// загорается знак с меню действий. Работает CYBER_BACKDOOR_TIME, затем сгорает.
//
// Нужны NTNet и устройство в CYBER_BACKDOOR_RANGE тайлах. Стирают бэкдоры сброс
// антивируса и SCRUB сисопа. Поддержать новое устройство = переопределить
// backdoor_options() и backdoor_act() у его /singleton/cyber_node.
// Бэкдор в чужом протезе и передача бэкдора другой деке -- backdoor_flesh.dm.
// ---------------------------------------------------------------------------
#define CYBER_BACKDOOR_TIME   (10 SECONDS)
#define CYBER_BACKDOOR_RANGE  9
#define CYBER_BACKDOOR_MAX    4              // на одну деку; пятый вытесняет самый старый
#define CYBER_BACKDOOR_COLOR  "#e6bc46"

/singleton/cyber_script/backdoor
	name = "TRAINER"
	desc = "Plants a one-shot backdoor in a device you have already hacked. Later, in the flesh and within nine tiles, you can trigger it and control the device for ten seconds."
	heat = 20
	cooldown = 12 SECONDS
	command = "install"
	usage = "trainer &lt;NID&gt;"
	schematic_weight = 10
	schematic_power = 30

/singleton/cyber_script/backdoor/accepts(list/args_list)
	return length(args_list) && lowertext(args_list[1]) == "backdoor"

/singleton/cyber_script/backdoor/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/backdoor/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	var/singleton/cyber_node/N = istype(O) ? user.web.node_for(O) : null
	if (!N)
		return "TRAINER needs a device as its target."
	if (!length(N.backdoor_options(O)))
		return "The [N.name] has nothing a backdoor could hold on to."
	if (!user.has_hacked(O))
		return "The [N.name] is not hacked. CONNECT to it, CRACK it or cover it with a SEED first."
	if (user.deck.backdoor_on(O))
		return "Your backdoor is already in there."
	var/turf/OT = get_turf(O)
	if (!OT || OT.z != user.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	return null

/singleton/cyber_script/backdoor/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = user.deck
	if (length(deck.backdoors) >= deck.backdoor_max)
		qdel(deck.backdoors[1])
	var/datum/cyber_backdoor/B = new
	B.target = target
	B.deck = deck
	deck.backdoors += B
	user.web.backdoors += B
	user.console_print("TRAINER planted in [user.web.nid_of(target)], [cyber_area_name(target)] ([length(deck.backdoors)]/[deck.backdoor_max]). Back in the flesh, get close and use \"Trigger Backdoor\".", CYBER_BACKDOOR_COLOR)
	user.cyber_ring(get_turf(target), CYBER_BACKDOOR_COLOR, 3, 7)
	user.data_stream_fx(get_turf(target), CYBER_BACKDOOR_COLOR, 4)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 30))
	var/mob/living/carbon/human/H = user.body
	if (istype(H))
		H.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor

/// Взломано ли устройство: живое соединение, снятый файрвол или прокси на нём самом.
/mob/observer/cyberspace/proc/has_hacked(obj/O)
	return linked[O] > world.time || web.is_breached(O) || (web.proxy_on(O) ? TRUE : FALSE)


/datum/cyber_backdoor
	var/obj/target
	var/obj/item/organ/internal/augment/active/cyberdeck/deck
	/// сколько раз ещё сработает
	var/uses = 1
	/// когда погаснет; 0 -- ещё не вызван
	var/active_until = 0
	var/obj/effect/cyber_backdoor/sign

/datum/cyber_backdoor/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.backdoors -= src
	if (deck)
		deck.backdoors -= src
	QDEL_NULL(sign)
	target = null
	deck = null
	return ..()

/// Как он называется в списках.
/datum/cyber_backdoor/proc/label()
	return target.name

/datum/cyber_backdoor/proc/wiped(reason)
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, SPAN_WARNING("Your deck twitches: the backdoor in \the [label()] is gone ([reason])."))
	qdel(src)

/singleton/cyber_web
	var/list/backdoors = list()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		if (P.has_turf(B.target))
			B.wiped("antivirus")

/obj/item/organ/internal/augment/active/cyberdeck
	var/list/backdoors = list()
	var/backdoor_max = CYBER_BACKDOOR_MAX

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		qdel(B)
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/backdoor_on(obj/O)
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		if (QDELETED(B.target))
			qdel(B)
		else if (B.target == O)
			return B

/// Чья это дека сейчас: хозяин импланта или человек в кресле сисопа.
/obj/item/organ/internal/augment/active/cyberdeck/proc/wearer()
	if (istype(owner))
		return owner
	var/obj/structure/bed/chair/office/netrunner/N = loc
	if (istype(N))
		return N.buckled_mob


// ---------------------------------------------------------------------------
// Реальный мир: вызов
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_trigger_backdoor()
	set name = "Trigger Backdoor"
	set category = "Object"
	set desc = "Wake a backdoor you planted in a nearby device."

	if (incapacitated())
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_cyberdeck()
	if (!deck || !length(deck.backdoors))
		to_chat(src, SPAN_NOTICE("You have no backdoors planted."))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/options = list()
	for (var/datum/cyber_backdoor/B in deck.backdoors.Copy())
		if (QDELETED(B.target))
			qdel(B)
			continue
		var/turf/T = get_turf(B.target)
		if (!T || T.z != z || get_dist(src, T) > CYBER_BACKDOOR_RANGE)
			continue
		if (B.active_until > world.time)
			B.open_menu(src)      // уже вызван -- снова показать меню
			return
		options["[B.label()] ([cyber_bearing(src, T)])"] = B
	if (!length(options))
		to_chat(src, SPAN_WARNING("None of your backdoors is within [CYBER_BACKDOOR_RANGE] tiles."))
		return
	if (!web.ntnet_on(z))
		to_chat(src, SPAN_WARNING("NO CARRIER. A backdoor needs NTNet."))
		return
	var/choice = options[1]
	if (length(options) > 1)
		choice = input(src, "Which backdoor?", "Trigger Backdoor") as null|anything in options
		if (!choice)
			return
	var/datum/cyber_backdoor/B = options[choice]
	if (QDELETED(B) || incapacitated() || get_cyberdeck() != deck || get_dist(src, get_turf(B.target)) > CYBER_BACKDOOR_RANGE)
		return
	B.activate(src)

/datum/cyber_backdoor/proc/activate(mob/living/carbon/human/H)
	var/turf/T = get_turf(target)
	if (!T || active_until)
		return
	active_until = world.time + CYBER_BACKDOOR_TIME
	deck.add_heat(5)
	sign = new (T, src, H)
	sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 35))
	to_chat(H, "<span style='color: [CYBER_BACKDOOR_COLOR]; font-family: monospace;'><b>TRAINER ON</b> :: [target.name] :: [CYBER_BACKDOOR_TIME / 10]s</span>")
	addtimer(new Callback(src, PROC_REF(burn_out)), CYBER_BACKDOOR_TIME)
	open_menu(H)

/datum/cyber_backdoor/proc/burn_out()
	if (QDELETED(src))
		return
	if (--uses > 0)
		active_until = 0
		QDEL_NULL(sign)
		return
	if (target)
		cyber_sparks(target, 1)
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, SPAN_NOTICE("The backdoor burns out."))
		sound_to(H, sound('sound/machines/sensors/contact_lost.ogg', volume = 20))
	qdel(src)

/datum/cyber_backdoor/proc/still_open(mob/living/carbon/human/H)
	return !QDELETED(src) && !QDELETED(target) && !QDELETED(H) && active_until > world.time && !H.incapacitated() && deck && deck.wearer() == H && H.z == get_z(target) && get_dist(H, get_turf(target)) <= CYBER_BACKDOOR_RANGE

/// Радиальное меню на устройстве. Остаётся открытым, пока бэкдор жив.
/datum/cyber_backdoor/proc/open_menu(mob/living/carbon/human/H)
	set waitfor = FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	while (still_open(H) && sign)
		var/singleton/cyber_node/N = web.node_for(target)
		var/list/options = N ? N.backdoor_options(target) : null
		if (!length(options))
			return
		var/list/choices = list()
		for (var/key in options)
			var/image/I = image(CYBER_ICON, options[key])
			I.color = CYBER_BACKDOOR_COLOR
			I.name = key
			choices[key] = I
		var/choice = show_radial_menu(H, sign, choices, "cyber_backdoor_\ref[src]", 36, new Callback(src, PROC_REF(still_open), H), FALSE, TRUE)
		if (!choice || !still_open(H))
			return
		cyber_malfunction_fx(target, CYBER_BACKDOOR_COLOR, FALSE)
		sound_to(H, sound('sound/machines/quiet_double_beep.ogg', volume = 30))
		N.backdoor_act(target, choice, H)
		cyber_residue(target, deck)
		cyber_log("used a cyberdeck backdoor on \the [target]: [choice].", H, get_turf(target))
		sleep(5)


/// Знак над устройством. Картинку видит только хозяин; щелчок по ней снова открывает меню.
/obj/effect/cyber_backdoor
	name = "backdoor"
	desc = "Your way in."
	icon = null
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/datum/cyber_backdoor/link
	var/mob/living/carbon/human/viewer
	var/image/picture

/obj/effect/cyber_backdoor/Initialize(mapload, datum/cyber_backdoor/B, mob/living/carbon/human/H)
	. = ..()
	if (!B || !H)
		return INITIALIZE_HINT_QDEL
	link = B
	viewer = H
	picture = image(CYBER_ICON, src, "backdoor")
	picture.plane = EFFECTS_ABOVE_LIGHTING_PLANE
	picture.color = CYBER_BACKDOOR_COLOR
	picture.mouse_opacity = 2
	picture.pixel_x = B.target.pixel_x
	picture.pixel_y = B.target.pixel_y
	var/image/frame = image(CYBER_ICON, "cage")
	frame.alpha = 150
	picture.overlays += frame
	if (H.client)
		H.client.images += picture
	picture.transform = matrix(2.5, 0, 0, 0, 2.5, 0)
	picture.alpha = 0
	animate(picture, transform = matrix(), alpha = 255, time = 3, easing = BACK_EASING | EASE_OUT)
	animate(alpha = 120, time = CYBER_BACKDOOR_TIME - 25)
	animate(alpha = 255, time = 2)   // последние секунды мигает
	animate(alpha = 30, time = 5)
	animate(alpha = 255, time = 5)
	animate(alpha = 0, time = 10)

/obj/effect/cyber_backdoor/Destroy()
	if (viewer && viewer.client)
		viewer.client.images -= picture
	viewer = null
	link = null
	picture = null
	return ..()

/obj/effect/cyber_backdoor/Click()
	if (usr == viewer && link)
		link.open_menu(viewer)


// ---------------------------------------------------------------------------
// Что умеет бэкдор на каждом виде устройств: "действие" -> состояние иконки
// ---------------------------------------------------------------------------
/singleton/cyber_node/proc/backdoor_options(obj/O)
	return null

/singleton/cyber_node/proc/backdoor_act(obj/O, action, mob/living/user)
	return

/singleton/cyber_node/gateway/backdoor_options(obj/O)
	var/obj/machinery/door/D = O
	var/obj/machinery/door/airlock/A = O
	. = list()
	if (D.density)
		.["Open"] = "act_open"
	else
		.["Close"] = "act_close"
	if (istype(A))
		if (A.locked)
			.["Raise bolts"] = "act_unlock"
		else
			.["Drop bolts"] = "act_lock"

/singleton/cyber_node/gateway/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/door/D = O
	var/obj/machinery/door/airlock/A = O
	switch (action)
		if ("Open")
			if (istype(A) && A.locked)
				A.unlock()
			D.open()
		if ("Close")
			if (istype(A) && A.locked)
				A.unlock()
			D.close()
		if ("Drop bolts")
			A.lock()
		if ("Raise bolts")
			A.unlock()

/singleton/cyber_node/apc/backdoor_options(obj/O)
	var/obj/machinery/power/apc/A = O
	. = list()
	.[A.operating ? "Cut power" : "Restore power"] = "act_power"
	.["Flicker lights"] = "act_light"
	if (A.locked)
		.["Unlock panel"] = "act_unlock"

/singleton/cyber_node/apc/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/power/apc/A = O
	switch (action)
		if ("Cut power", "Restore power")
			A.toggle_breaker()
		if ("Flicker lights")
			A.cyber_flicker(10)
		if ("Unlock panel")
			A.locked = FALSE
			A.update_icon()

/singleton/cyber_node/optic/backdoor_options(obj/O)
	return list("Blind for 60s" = "act_blind")

/singleton/cyber_node/optic/backdoor_act(obj/O, action, mob/living/user)
	cyber_blind_camera(O, 60 SECONDS)

/singleton/cyber_node/sentry/backdoor_options(obj/O)
	return list("Stand down / rearm" = "act_power")

/singleton/cyber_node/sentry/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/turretid/C = O
	if (istype(C))
		C.enabled = !C.enabled
		C.updateTurrets()
		return
	var/obj/machinery/porta_turret/T = O
	T.enabled = !T.enabled

/singleton/cyber_node/terminal/backdoor_options(obj/O)
	return list("Black out for 20s" = "act_blind")

/singleton/cyber_node/terminal/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/M = O
	if (M.set_stat(MACHINE_STAT_NOPOWER, TRUE))
		M.queue_icon_update()
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_power), M), 20 SECONDS)

/singleton/cyber_node/environment/backdoor_options(obj/O)
	if (istype(O, /obj/machinery/firealarm))
		return list("Fire alarm" = "act_light", "Reset alarm" = "act_unlock")

/singleton/cyber_node/environment/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/firealarm/F = O
	if (action == "Fire alarm")
		F.alarm()
	else
		F.reset()

/singleton/cyber_node/switch_node/backdoor_options(obj/O)
	return list("Press" = "act_power")

/singleton/cyber_node/switch_node/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/light_switch/L = O
	if (istype(L))
		L.set_state(!L.on)
		return
	var/obj/machinery/button/B = O
	B.activate(user)

/// Ослепить камеру на время; в строй она возвращается сама.
/proc/cyber_blind_camera(obj/machinery/camera/K, duration)
	if (!istype(K) || !K.set_stat(MACHINE_STAT_EMPED, TRUE))
		return FALSE
	K.affected_by_emp_until = world.time + duration
	K.update_icon()
	K.update_coverage()
	START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)
	return TRUE

#undef CYBER_BACKDOOR_TIME
#undef CYBER_BACKDOOR_RANGE
#undef CYBER_BACKDOOR_MAX
#undef CYBER_BACKDOOR_COLOR
