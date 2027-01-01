// ---------------------------------------------------------------------------
// MORPHEUS 002. Дека, в которой вместо гнёзд под скрипты -- портативное ядро гиперинтеллекта: свой раннер в голове.
//  * Ядро играет призрак, который согласился (как у позитронного мозга). Никто не пришёл -- ядро спит, дека пустая.
//    Позвать ещё раз -- глагол "Wake the Core" у владельца.
//  * Дома оно сидит за глазами владельца (моб пассажира из engram.dm): видит и слышит всё, что рядом, говорит только с ним.
//    Тела ему не отдают: этим оно отличается от энграммы.
//  * В Сеть выходит само, через APC рядом с владельцем: ни датаджека, ни кабеля. Дальше CYBER_CORE_LEASH тайлов
//    от этого места владельцу не уйти -- утащит ядро за собой.
//  * Сожгли ядро в Сети -- достаётся мозгу владельца. Умер владелец или дека вынута -- темно.
//  * Единственное гнездо занято скриптом 002: владелец в Сети ставит ядро туда, куда показал.
// Вдохновлено Capricorn.
// ---------------------------------------------------------------------------
#define CYBER_CORE_COLOR    "#b9a6ff"
#define CYBER_CORE_REACH    2                 // как близко к владельцу должен быть APC
#define CYBER_CORE_LEASH    9
#define CYBER_CORE_REBUILD  (45 SECONDS)
#define CYBER_CORE_CALL     (60 SECONDS)

/obj/item/organ/internal/augment/active/cyberdeck/core002
	name = "Morpheus 002 cyberdeck"
	desc = "A cranial cyberdeck without script bays. Where they should be there is one sealed housing, warm to the touch, with a serial number: 002."
	sealed = TRUE
	script_bays = 1
	default_scripts = list(/singleton/cyber_script/core002)
	max_heat = 120
	var/obj/item/cyber_chip/engram/core/cell

/obj/item/organ/internal/augment/active/cyberdeck/core002/Initialize()
	. = ..()
	cell = new (src)
	new /datum/cyber_copy/core(null, null, cell)

/obj/item/organ/internal/augment/active/cyberdeck/core002/Destroy()
	QDEL_NULL(cell)
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/core002/onInstall()
	..()
	owner.verbs |= /mob/living/carbon/human/proc/cyber_wake_core
	resident()?.call_player()

/obj/item/organ/internal/augment/active/cyberdeck/core002/onRemove()
	owner?.verbs -= /mob/living/carbon/human/proc/cyber_wake_core
	var/datum/cyber_copy/core/C = resident()
	C?.avatar?.jack_out(CYBER_EXIT_FORCED, "The skull opens. There is nobody behind you.")
	C?.rider?.detach()
	..()

/obj/item/organ/internal/augment/active/cyberdeck/core002/proc/resident()
	RETURN_TYPE(/datum/cyber_copy/core)
	return cell?.copy

/mob/living/carbon/human/proc/cyber_wake_core()
	set name = "Wake the Core"
	set category = "002"
	set desc = "Knock on the inside of your own head."
	var/obj/item/organ/internal/augment/active/cyberdeck/core002/D = get_cyberdeck()
	var/datum/cyber_copy/core/C = istype(D) ? D.resident() : null
	if (!C || stat != CONSCIOUS)
		return
	if (C.played())
		to_chat(src, "<span style='color: [CYBER_CORE_COLOR];'><i>It is already awake.</i></span>")
	else if (C.next_call > world.time)
		to_chat(src, "<span style='color: [CYBER_CORE_COLOR];'><i>Something in there is turning over. Wait.</i></span>")
	else
		C.call_player()


// ---------------------------------------------------------------------------
// Ядро: живёт в деке, а не на чипе
// ---------------------------------------------------------------------------
/obj/item/cyber_chip/engram/core
	name = "hyperintellect core"
	desc = "Serial number 002. It is not a chip, and it was never anybody."
	seated = TRUE

/obj/item/cyber_chip/engram/core/hold(datum/cyber_copy/C)
	copy = C

/obj/item/cyber_chip/engram/core/wipe()
	copy = null

/obj/item/cyber_chip/engram/core/host()
	var/obj/item/organ/internal/augment/active/cyberdeck/core002/D = loc
	var/mob/living/carbon/human/H = istype(D) ? D.owner : null
	if (istype(H) && !QDELETED(H) && H.stat != DEAD && !D.is_broken())
		return H

/datum/cyber_copy/core
	name = "002"
	var/next_call = 0

/datum/cyber_copy/core/New(mob/living/carbon/human/H, mob/living/silicon/ai/A, obj/item/cyber_chip/engram/core/C)
	chip = C
	C.hold(src)
	deck = new /obj/item/organ/internal/augment/active/cyberdeck/digital/core002 (null)
	var/image/I = image(CYBER_ICON, "avatar_tech")
	looks = I.appearance
	rider = new /mob/living/cyber_engram/core (C, src)

/datum/cyber_copy/core/proc/played()
	return !!(rider?.ckey || avatar)

/datum/cyber_copy/core/proc/call_player()
	if (played() || next_call > world.time || !rider || !chip?.host())
		return
	next_call = world.time + CYBER_CORE_CALL
	var/datum/ghosttrap/G = get_ghost_trap("hyperintellect core")
	G.request_player(rider, "Somebody has put a Morpheus 002 in their head, and the core in it is looking for a mind.", CYBER_CORE_CALL)
	addtimer(new Callback(src, PROC_REF(nobody_came)), CYBER_CORE_CALL)

/datum/cyber_copy/core/proc/nobody_came()
	var/mob/living/carbon/human/H = chip?.host()
	if (H && !played())
		to_chat(H, "<span style='color: [CYBER_CORE_COLOR];'><i>The thing in your head turns over and goes back to sleep.</i></span>")

/// Ни умирать, ни просыпаться заново ему не надо: оно не человек.
/datum/cyber_copy/core/wake()
	return

/datum/cyber_copy/core/go_home()
	return FALSE

/datum/cyber_copy/core/drop_rider()
	var/mob/living/cyber_engram/R = rider
	if (!R)
		return
	R.detach()
	rider = null
	if (R.ckey)
		R.ghostize(CORPSE_CAN_REENTER)
	R.copy = null
	qdel(R)

/datum/ghosttrap/cyber_core
	object = "hyperintellect core"
	ban_checks = list("AI")
	ghost_trap_message = "They are the core of a Morpheus 002 now."
	ghost_trap_role = "Hyperintellect Core"

/datum/ghosttrap/cyber_core/assess_candidate(mob/observer/ghost/candidate, mob/target, feedback = TRUE, no_target = FALSE)
	var/mob/living/cyber_engram/core/E = target
	if (istype(E) && E.played())
		if (feedback)
			to_chat(candidate, "The target is already occupied.")
		return FALSE
	return ..()

/datum/ghosttrap/cyber_core/welcome_candidate(mob/target)
	var/mob/living/cyber_engram/core/E = target
	if (!istype(E) || !E.copy)
		return
	E.copy.mind = E.mind
	to_chat(E, "<span style='color: [CYBER_CORE_COLOR];'><b>You are 002.</b> Somebody made you out of several people who knew networks better than anyone, and then put you in the head of somebody who does not. That head is the only place you can live, so you are on its side. Say speaks to your carrier and nobody else. \"Enter the Web\" in the 002 tab works when there is an APC within reach of their arm.</span>")
	E.settle()

/datum/ghosttrap/cyber_core/set_new_name(mob/target)
	. = ..()
	var/mob/living/cyber_engram/core/E = target
	if (. && istype(E) && E.copy)
		E.copy.name = E.real_name


// ---------------------------------------------------------------------------
// За глазами владельца
// ---------------------------------------------------------------------------
/mob/living/cyber_engram/core
	name = "002"

/mob/living/cyber_engram/core/Initialize(mapload, datum/cyber_copy/C)
	. = ..()
	universal_speak = TRUE
	universal_understand = TRUE
	verbs -= list(
		/mob/living/cyber_engram/proc/raise_body,
		/mob/living/cyber_engram/proc/take_back,
		/mob/living/cyber_engram/proc/go_home,
		/mob/living/cyber_engram/proc/let_go
	)
	verbs += /mob/living/cyber_engram/core/proc/enter_web
	verbs += /mob/living/cyber_engram/core/proc/leave_core

/mob/living/cyber_engram/core/proc/played()
	var/datum/cyber_copy/core/C = copy
	return istype(C) ? C.played() : !!ckey

/// Пока никто не согласился, за глазами пусто.
/mob/living/cyber_engram/core/settle()
	if (played())
		return ..()
	if (host)
		detach()

/mob/living/cyber_engram/core/attach(mob/living/carbon/human/H)
	host = H
	H.cyber_passenger = src
	H.verbs |= /mob/living/carbon/human/proc/cyber_speak_in
	gaze()
	step_figure()
	to_chat(src, "<span style='color: [CYBER_CORE_COLOR];'><b>Light.</b> [H.real_name]. This is your carrier.</span>")
	to_chat(H, "<span style='color: [CYBER_CORE_COLOR];'><b>[copy.name]</b> is awake, and standing next to you. \"Speak Inwardly\" is in the Engram tab.</span>")

/// Ушло в Сеть -- у плеча никого.
/mob/living/cyber_engram/core/step_figure(direction)
	if (copy?.avatar)
		hide_figure()
		return
	..()
	if (figure)
		figure.color = CYBER_CORE_COLOR

/// Слышно обоим, где бы каждый ни был: в голове, в теле или в Сети.
/mob/living/cyber_engram/core/inner(name, text)
	var/line = "<span style='color: [CYBER_CORE_COLOR];'><i><b>[name]</b> [text]</i></span>"
	var/list/ears = list(src, host, copy?.avatar)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (host && R.body == host)
			ears |= R
	for (var/mob/M in ears)
		to_chat(M, line)

/mob/living/cyber_engram/core/proc/enter_denial()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!host)
		return "It is dark. There is nobody to go through."
	if (copy.ready_at > world.time)
		return "You are still putting yourself back together: [cyber_clock(copy.ready_at - world.time)]."
	var/turf/T = get_turf(host)
	if (!T || !web.ntnet_on(T.z))
		return "There is no Web around you."

/mob/living/cyber_engram/core/proc/enter_web()
	set name = "Enter the Web"
	set category = "002"
	set desc = "Go in through the nearest APC your carrier can reach."
	if (!ckey || !copy || copy.avatar)
		return
	var/reason = enter_denial()
	if (reason)
		to_chat(src, SPAN_WARNING(reason))
		return
	var/obj/machinery/power/apc/near
	for (var/obj/machinery/power/apc/A in range(CYBER_CORE_REACH, get_turf(host)))
		if (A.operable() && (!near || get_dist(A, host) < get_dist(near, host)))
			near = A
	if (!near)
		to_chat(src, SPAN_WARNING("Nothing within reach of their arm goes anywhere. You need an APC."))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = web.nearest_enterable(get_turf(near))
	if (T && dive(T, T))
		near.visible_message(SPAN_NOTICE("The lights on \the [near] ripple, left to right, as if somebody ran a finger along them."))

/// Войти в Сеть в точке at; entry -- место, к которому привязан поводок.
/mob/living/cyber_engram/core/proc/dive(turf/at, turf/entry)
	if (!ckey || !copy || copy.avatar || enter_denial())
		return FALSE
	var/mob/observer/cyberspace/digital/core/D = new (at)
	if (D.begin_core(copy, src, entry))
		return TRUE
	qdel(D)
	return FALSE

/mob/living/cyber_engram/core/proc/leave_core()
	set name = "Go Quiet"
	set category = "002"
	set desc = "Stop being 002. Somebody else may be found for it."
	if (alert(src, "The core will stay where it is, without you.", "Go Quiet", "Go quiet", "Stay") != "Go quiet" || !ckey || copy?.avatar)
		return
	ghostize(CORPSE_CAN_REENTER)
	if (copy)
		copy.mind = null
	mind = null
	settle()


// ---------------------------------------------------------------------------
// В Сети
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/digital/core002
	default_scripts = list(
		/singleton/cyber_script/ping,
		/singleton/cyber_script/breach/twins,
		/singleton/cyber_script/proxy/beacon,
		/singleton/cyber_script/sudo,
		/singleton/cyber_script/tapeworm/alive,
		/singleton/cyber_script/hook/harpoon,
		/singleton/cyber_script/shiv/trio,
		/singleton/cyber_script/parry/warrant,
		/singleton/cyber_script/arms/rollback
	)
	default_code = list()
	script_bays = 9
	max_heat = 170
	hack_power = 2

/mob/observer/cyberspace/digital/core
	icon_state = "avatar_tech"

/mob/observer/cyberspace/digital/core/proc/begin_core(datum/cyber_copy/core/C, mob/living/cyber_engram/core/E, turf/entry)
	entry_turf = entry
	if (!entry_turf || !E.ckey)
		return FALSE
	copy = C
	deck = C.deck
	deck.heat = 0
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = "[C.name] (web)"
	SetName(real_name)
	universal_speak = TRUE
	universal_understand = TRUE
	session_end = world.time + CYBER_SESSION_LIMIT
	C.avatar = src
	web.register_runner(src)
	cyber_hop(E, src)
	if (!client)
		web.unregister_runner(src)
		C.avatar = null
		cyber_hop(src, E)
		copy = null
		return FALSE
	E.hide_figure()
	verbs += /mob/observer/cyberspace/digital/core/proc/speak_home
	to_chat(src, "<span style='color: [CYBER_CORE_COLOR];'><b>Out.</b> If your carrier goes further than [CYBER_CORE_LEASH] steps from here, you go with them. Whatever burns you burns them. \"Speak to the Carrier\" is in the 002 tab, or type: host &lt;words&gt;</span>")
	if (E.host)
		to_chat(E.host, "<span style='color: [CYBER_CORE_COLOR];'><i>There is suddenly more room in your head.</i></span>")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("(Morpheus 002 of [E.host]) entered the Web.", src)
	return TRUE

/mob/observer/cyberspace/digital/core/body_holds()
	var/mob/living/carbon/human/H = copy?.chip?.host()
	if (!H)
		jack_out(CYBER_EXIT_FORCED, "There is nobody left to be in.")
		return FALSE
	var/turf/T = get_turf(H)
	if (!T || !entry_turf || T.z != entry_turf.z || get_dist(T, entry_turf) > CYBER_CORE_LEASH)
		jack_out(CYBER_EXIT_NORMAL, "Your carrier walks away, and you go with them.")
		return FALSE
	session_end = world.time + CYBER_SESSION_LIMIT
	return TRUE

/mob/observer/cyberspace/digital/core/anchor_turf()
	return entry_turf

/mob/observer/cyberspace/digital/core/operator_mob()
	return null

/mob/observer/cyberspace/digital/core/request_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/digital/core/emergency_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/digital/core/leave_bodiless(mode, reason)
	var/datum/cyber_copy/core/C = copy
	copy = null
	if (!C)
		return
	C.avatar = null
	var/mob/living/cyber_engram/core/E = C.rider
	var/mob/living/carbon/human/H = C.chip?.host()
	if (mode == CYBER_EXIT_FORCED)
		C.ready_at = world.time + CYBER_CORE_REBUILD
		if (H)
			H.adjustBrainLoss(rand(5, 9))
			H.eye_blurry = max(H.eye_blurry, 6)
			to_chat(H, SPAN_DANGER("Something inside your skull screams with somebody else's voice."))
	if (!ckey || QDELETED(E))
		return
	cyber_hop(src, E)
	C.mind = E.mind
	if (E.client)
		cyber_jack_out_fx(E.client, mode != CYBER_EXIT_NORMAL)
	E.settle()
	E.gaze()
	to_chat(E, "<span style='color: [CYBER_CORE_COLOR];'><b>[reason || "You are behind somebody's eyes again."]</b></span>")

/mob/observer/cyberspace/digital/core/proc/speak_home()
	set name = "Speak to the Carrier"
	set category = "002"
	tell_carrier(sanitize(input(src, "Only they will hear it.", "002") as text|null))

/mob/observer/cyberspace/digital/core/proc/tell_carrier(text)
	var/mob/living/cyber_engram/core/E = copy?.rider
	if (!text || leaving || !istype(E))
		return
	log_say("[ckey]/[copy.name] (from the Web, to [E.host]): [text]", src)
	E.inner(copy.name, "says, \"[text]\"")

/mob/observer/cyberspace/digital/core/extra_command(cmd, list/args_list, raw)
	if (cmd != "host")
		return ..()
	tell_carrier(html_encode(jointext(args_list, " ")))
	return TRUE

/// Владелец, который сам в Сети, отвечает так же: "host <слова>".
/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	var/mob/living/cyber_engram/core/E = (cmd == "host") ? body?.cyber_passenger : null
	if (!istype(E))
		return ..()
	var/text = html_encode(jointext(args_list, " "))
	if (text)
		log_say("[ckey]/[body.real_name] (inwardly, to [E.copy.name]): [text]", src)
		E.inner(body.real_name, "thinks, \"[text]\"")
	return TRUE


// ---------------------------------------------------------------------------
// 002: единственный скрипт деки. Ядро встаёт туда, куда показали.
// ---------------------------------------------------------------------------
/singleton/cyber_script/core002
	name = "002"
	maker = "Morpheus Cyberkinetics"
	desc = "There is no script in this bay. There is somebody."
	heat = 15
	cooldown = 8 SECONDS
	command = "002"
	usage = "002"
	hand = "hand_core002"
	hand_color = CYBER_CORE_COLOR
	aim = "any"
	source = {"(c) Morpheus Cyberkinetics. Housing sealed at the factory.
----------------
this file is empty.
you do not run it. you ask."}

/singleton/cyber_script/core002/proc/resident(mob/observer/cyberspace/user)
	RETURN_TYPE(/datum/cyber_copy/core)
	var/obj/item/organ/internal/augment/active/cyberdeck/core002/D = user.body?.get_cyberdeck()
	return istype(D) ? D.resident() : null

/singleton/cyber_script/core002/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/core002/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, get_step(user, user.dir))

/singleton/cyber_script/core002/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_copy/core/C = resident(user)
	if (!C || !C.played())
		return "002: nobody is awake in there."
	if (!isturf(target) || target.z != user.z || !user.web.can_enter(target) || user.web.gate_shut(target))
		return "002: not there."
	var/mob/living/cyber_engram/core/E = C.rider
	if (!C.avatar && (!E?.ckey || E.enter_denial() || !user.entry_turf))
		return "002: not yet."

/singleton/cyber_script/core002/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_copy/core/C = resident(user)
	var/mob/living/cyber_engram/core/E = C?.rider
	if (!C || !E)
		return
	if (C.avatar)
		user.put_at(C.avatar, target)
	else
		E.dive(target, user.entry_turf)
	for (var/mob/observer/cyberspace/R in user.onlookers(target) | user)
		R.cyber_ring(target, hand_color, 3, 6)


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/item/device/augment_implanter/cyberdeck/core002
	augment = /obj/item/organ/internal/augment/active/cyberdeck/core002

/datum/uplink_item/item/augment/cyber_deck_core002
	name = "Morpheus 002 Cyberdeck (head)"
	desc = "No script bays. One sealed hyperintellect core: a netrunner of your own, who lives in your head, talks to you and goes into the Web through any APC you stand next to. Somebody has to agree to be it."
	item_cost = 40
	path = /obj/item/device/augment_implanter/cyberdeck/core002

#undef CYBER_CORE_COLOR
#undef CYBER_CORE_REACH
#undef CYBER_CORE_LEASH
#undef CYBER_CORE_REBUILD
#undef CYBER_CORE_CALL
