// ---------------------------------------------------------------------------
// ОЦИФРОВКА. Копию человека умеет снять только ИИ, и только так:
//   1. человек в сознании лежит на столе нейрореконфигурации, до которого ИИ дотягивается;
//   2. ИИ дарит столу DIGITIZE (ai_gifts.dm), человек соглашается;
//   3. двенадцать секунд никто не встаёт и не отключает стол.
//
// Что это даёт:
//   * "Leave the Flesh" -- уйти в Сеть когда угодно и откуда угодно под NTNet: без кабеля, APC, деки и
//     срока. Тело оседает и ждёт. Шнур или портал возвращают в него;
//   * смерть перестаёт быть концом: через несколько секунд человек просыпается в Сети. Тело оживили --
//     можно вернуться. Не оживили -- остаются боты, экзокостюмы и оболочка B.O.R.I.S., а с ней и жизнь.
// Цена: копия живёт в решётке того ИИ, который её снял. Погибнет он -- погаснут все его копии разом.
// Выжгли копию из Сети -- она собирается заново за CYBER_COPY_REBUILD.
//
// Отпустить себя насовсем: EMERGENCY DISCONNECT при мёртвом теле, дважды.
// ---------------------------------------------------------------------------
#define CYBER_COPY_COLOR     "#ffd9a0"
#define CYBER_COPY_REBUILD   (60 SECONDS)
#define CYBER_COPY_RETRY     (10 SECONDS)
#define CYBER_COPY_STEPS     6

/obj/item/organ/internal/augment/active/cyberdeck/digital
	name = "remembered deck"
	desc = "There is no metal in it. Somebody remembers having one."
	max_damage = 200
	max_heat = 120

/// Железа нет, ломать нечего: урон становится жаром.
/obj/item/organ/internal/augment/active/cyberdeck/digital/take_internal_damage(amount, silent = 0)
	heat = max(heat, min(max_heat - 1, heat + amount))

/obj/item/organ/internal/augment/active/cyberdeck/digital/bruise()
	return

/obj/item/organ/internal/augment/active/cyberdeck/digital/die()
	return

/obj/item/organ/internal/augment/active/cyberdeck/digital/is_broken()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/digital/emp_act(severity)
	return


// ---------------------------------------------------------------------------
// Копия
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/list/cyber_copies = list()

/mob/living/carbon/human
	var/datum/cyber_copy/cyber_copy

/datum/cyber_copy
	var/name
	var/who                                    // ckey
	var/datum/mind/mind
	var/mob/living/carbon/human/flesh
	var/mob/living/silicon/ai/keeper
	var/obj/item/organ/internal/augment/active/cyberdeck/digital/deck
	var/mob/observer/cyberspace/digital/avatar
	var/ready_at = 0
	var/waiting = FALSE
	var/told

/datum/cyber_copy/New(mob/living/carbon/human/H, mob/living/silicon/ai/A)
	name = H.real_name
	who = H.ckey
	mind = H.mind
	flesh = H
	keeper = A
	H.cyber_copy = src
	A.cyber_copies += src
	deck = new (A)
	var/obj/item/organ/internal/augment/active/cyberdeck/own = H.get_cyberdeck()
	if (own)                                    // помнит то, что было в настоящей
		deck.script_bays = own.script_bays
		deck.scripts = own.scripts.Copy()
	H.verbs |= /mob/living/carbon/human/proc/cyber_leave_flesh

/datum/cyber_copy/Destroy()
	if (avatar)
		avatar.jack_out(CYBER_EXIT_FORCED, "THE MIND THAT REMEMBERED YOU IS GONE.")
	if (keeper)
		keeper.cyber_copies -= src
	if (flesh)
		flesh.verbs -= /mob/living/carbon/human/proc/cyber_leave_flesh
		flesh.cyber_copy = null
	QDEL_NULL(deck)
	mind = null
	flesh = null
	keeper = null
	avatar = null
	return ..()

/datum/cyber_copy/proc/flesh_alive()
	return flesh && !QDELETED(flesh) && flesh.stat != DEAD

/// Где сейчас сидит игрок: в теле или призраком. Начал другую жизнь -- null.
/datum/cyber_copy/proc/holder()
	if (flesh && flesh.ckey == who)
		return flesh
	var/client/C = GLOB.ckey_directory[who]
	return (C && isghost(C.mob)) ? C.mob : null

/datum/cyber_copy/proc/denial()
	if (!keeper || keeper.stat == DEAD)
		return "NOTHING REMEMBERS YOU."
	if (ready_at > world.time)
		return "YOU ARE BEING PUT BACK TOGETHER: [cyber_clock(ready_at - world.time)]."
	var/turf/T = entry()
	if (!T)
		return "THERE IS NO WEB AROUND YOU."
	return null

/// Просыпается там, где тело; нет тела -- у ядра того, кто его помнит.
/datum/cyber_copy/proc/entry()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/atom/A in list(flesh, keeper))
		var/turf/T = get_turf(A)
		if (T && web.ntnet_on(T.z))
			T = web.nearest_enterable(T)
			if (T)
				return T

/// Мёртвого поднимает само и не сдаётся, пока игрок ждёт. Живой уходит в Сеть только сам.
/datum/cyber_copy/proc/wake(by_hand = FALSE)
	waiting = FALSE
	if (QDELETED(src) || avatar || (!by_hand && flesh_alive()))
		return
	var/mob/M = holder()
	if (!M)
		if (!GLOB.ckey_directory[who])          // вышел из игры: дождёмся
			wake_in(CYBER_COPY_REBUILD)
		return
	var/reason = denial()
	if (!reason)
		var/mob/observer/cyberspace/digital/D = new (entry())
		if (D.begin_copy(src, M))
			told = null
			return
		qdel(D)
		reason = "THE WEB DOES NOT ANSWER."
	var/kind = copytext(reason, 1, 12)
	if (by_hand || told != kind)
		told = kind
		to_chat(M, "<span style='color: [CYBER_COPY_COLOR]; font-family: monospace;'><b>[reason]</b></span>")
	if (!by_hand)
		wake_in(CYBER_COPY_RETRY)

/datum/cyber_copy/proc/wake_in(time)
	if (waiting)
		return
	waiting = TRUE
	addtimer(new Callback(src, PROC_REF(wake)), time)

/mob/living/carbon/human/proc/cyber_leave_flesh()
	set name = "Leave the Flesh"
	set category = "Web"
	set desc = "Step out of your body and into the Web."
	if (!cyber_copy)
		verbs -= /mob/living/carbon/human/proc/cyber_leave_flesh
		return
	if (stat != CONSCIOUS)
		return
	cyber_copy.wake(TRUE)

/mob/living/carbon/human/death(gibbed, deathmessage = "seizes up and falls limp...", show_dead_message = "You have died.")
	. = ..()
	if (!cyber_copy || stat != DEAD)
		return
	if (cyber_copy.avatar)
		cyber_copy.avatar.cyber_title("THE FLESH IS GONE", "you are not", CYBER_COPY_COLOR, 34)
	else
		cyber_copy.wake_in(5 SECONDS)

/mob/living/carbon/human/Destroy()
	if (cyber_copy)
		cyber_copy.flesh = null
		cyber_copy = null
	return ..()

/mob/living/silicon/ai/proc/cyber_forget()
	for (var/datum/cyber_copy/C in cyber_copies.Copy())
		qdel(C)
	cyber_copies.Cut()

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	cyber_forget()
	return ..()

/mob/living/silicon/ai/Destroy()
	cyber_forget()
	return ..()


// ---------------------------------------------------------------------------
// Сессия без тела
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/digital
	var/datum/cyber_copy/copy
	var/flesh_was_alive

/mob/observer/cyberspace/digital/proc/begin_copy(datum/cyber_copy/C, mob/M)
	entry_turf = get_turf(src)
	if (!entry_turf || !M.ckey)
		return FALSE
	copy = C
	deck = C.deck
	deck.heat = 0
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = "[C.name] (copy)"
	SetName(real_name)
	languages = C.flesh?.languages?.Copy()
	session_end = world.time + CYBER_SESSION_LIMIT
	C.avatar = src
	web.register_runner(src)
	ckey = M.ckey
	if (!client)
		web.unregister_runner(src)
		C.avatar = null
		copy = null
		return FALSE
	flesh_was_alive = C.flesh_alive()
	if (flesh_was_alive)
		C.flesh.visible_message(SPAN_WARNING("[C.flesh] goes slack, eyes open, and nobody is behind them."))
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("(copy of [C.name]) woke up in the Web.", src)
	return TRUE

/mob/observer/cyberspace/digital/Destroy()
	if (!leaving && copy)
		jack_out(CYBER_EXIT_FORCED)
	copy = null
	return ..()

/mob/observer/cyberspace/digital/body_holds()
	if (!copy || !copy.keeper || QDELETED(copy.keeper) || copy.keeper.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "THE MIND THAT REMEMBERED YOU IS GONE.")
		return FALSE
	session_end = world.time + CYBER_SESSION_LIMIT
	var/alive = copy.flesh_alive()
	if (alive)
		copy.flesh.resting = TRUE
		copy.flesh.Paralyse(3)
	if (alive && !flesh_was_alive)
		cyber_title("A HEARTBEAT", "your body is alive again", CYBER_COPY_COLOR, 30)
	flesh_was_alive = alive
	return TRUE

/mob/observer/cyberspace/digital/link_ok()
	return TRUE

/mob/observer/cyberspace/digital/operator_mob()
	return copy?.flesh

/mob/observer/cyberspace/digital/puppet_mind()
	return copy?.mind

/// Возвращаться можно отовсюду: канала, который надо беречь, нет.
/mob/observer/cyberspace/digital/request_exit()
	if (leaving)
		return
	if (copy?.flesh_alive())
		jack_out(CYBER_EXIT_NORMAL)
	else
		console_error("There is nothing left to go back to. Wear a machine.")

/mob/observer/cyberspace/digital/throw_cord(turf/T, charged)
	request_exit()

/mob/observer/cyberspace/digital/portal_tick()
	return

/mob/observer/cyberspace/digital/emergency_exit()
	if (leaving)
		return
	if (copy?.flesh_alive())
		jack_out(CYBER_EXIT_EMERGENCY, "You fall back into yourself.")
		return
	if (world.time > emergency_until)
		emergency_until = world.time + 5 SECONDS
		console_error("You will not wake up from this. Say it again.")
		return
	var/datum/cyber_copy/C = copy
	jack_out(CYBER_EXIT_NORMAL, "You let go.")
	qdel(C)

/mob/observer/cyberspace/digital/leave_bodiless(mode, reason)
	var/datum/cyber_copy/C = copy
	copy = null
	if (!C)
		return
	C.avatar = null
	if (mode == CYBER_EXIT_FORCED)
		C.ready_at = world.time + CYBER_COPY_REBUILD
	if (!ckey)
		return
	var/mob/M
	if (C.flesh_alive())
		C.flesh.resting = FALSE
		C.flesh.ckey = ckey
		M = C.flesh
	else
		var/mob/observer/ghost/G = new (C.flesh && !QDELETED(C.flesh) ? C.flesh : get_turf(src))
		G.can_reenter_corpse = CORPSE_CAN_REENTER
		G.ckey = ckey
		if (G.mind != C.mind)
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_ghost_mind), G, C.mind, C.name), 15)
		M = G
		if (!QDELETED(C) && mode != CYBER_EXIT_NORMAL)
			C.wake_in(CYBER_COPY_REBUILD + 10)
	if (M.client)
		cyber_jack_out_fx(M.client, mode != CYBER_EXIT_NORMAL)
	to_chat(M, "<span style='color: [CYBER_COPY_COLOR]; font-family: monospace;'><b>[reason || "You are heavy again."]</b></span>")

/// Призрак без тела через секунду заводит себе новый разум: вернуть прежний.
/proc/cyber_ghost_mind(mob/observer/ghost/G, datum/mind/D, called)
	if (!QDELETED(G) && G.ckey && D)
		G.mind = D
		G.SetName(called)
		G.real_name = called


// ---------------------------------------------------------------------------
// Как снимают копию
// ---------------------------------------------------------------------------
/singleton/cyber_node/reconfig
	name = "Reconfiguration table"
	desc = "It reads whoever lies on it."
	glyph = "node_medical"
	machine_types = list(/obj/machinery/optable/cyber_reconfig)
	security = 2

/singleton/cyber_node/reconfig/interact(mob/observer/cyberspace/user, obj/O)
	var/obj/machinery/optable/cyber_reconfig/T = O
	var/mob/living/carbon/human/H = T.patient()
	user.console_print("TABLE: [H ? "[H.real_name], [length(H.cyber_hardware())] parts" : "empty"]. [T.tuner ? "Tuning disk" : "[length(T.disks)] disk\s"] in the slots.", CYBER_COLOR_LINKED)

/singleton/cyber_gift/digitize
	name = "DIGITIZE"
	petal = "petal_organ"
	heat = 150

/singleton/cyber_gift/digitize/fits(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/optable/cyber_reconfig/T = A
	if (!istype(T) || !istype(user, /mob/observer/cyberspace/ai))
		return FALSE
	var/mob/living/carbon/human/H = T.patient()
	return H && !H.cyber_copy && H.client && H.stat == CONSCIOUS

/singleton/cyber_gift/digitize/give(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/optable/cyber_reconfig/T = A
	var/mob/observer/cyberspace/ai/me = user
	var/mob/living/carbon/human/H = T.patient()
	user.console_print("DIGITIZE: waiting for an answer from the table.", CYBER_COPY_COLOR)
	if (alert(H, "Something in the table wants to remember you. All of you. You would be able to leave your body, and you would wake up in the network when it dies. The copy lives as long as the one who made it.", "DIGITIZE", "Let it", "No") != "Let it")
		if (!QDELETED(user))
			user.console_error("DIGITIZE: refused.")
		return FALSE
	T.visible_message(SPAN_WARNING("\The [T] lights up from underneath and starts to hum."))
	for (var/i = 1 to CYBER_COPY_STEPS)
		if (QDELETED(T) || QDELETED(H) || T.inoperable() || T.patient() != H || H.stat != CONSCIOUS || QDELETED(user) || user.gift_denied(src, T))
			if (!QDELETED(T))
				T.visible_message(SPAN_NOTICE("\The [T] goes dark."))
			return FALSE
		playsound(T, 'sound/machines/quiet_double_beep.ogg', 30 + i * 4, FALSE)
		user.data_stream_fx(get_turf(T), CYBER_COPY_COLOR, 4 + i)
		H.eye_blurry = max(H.eye_blurry, 3)
		to_chat(H, SPAN_WARNING(pick("You remember a smell from when you were six.", "Somebody is reading you aloud.", "You count your own thoughts and get two of each.", "Your name echoes, and the echo is first.")))
		sleep(2 SECONDS)
	if (QDELETED(T) || QDELETED(H) || T.patient() != H || H.cyber_copy || !H.ckey || QDELETED(user) || !me.core)
		return FALSE
	new /datum/cyber_copy(H, me.core)
	H.flash_eyes()
	to_chat(H, "<span style='color: [CYBER_COPY_COLOR]; font-size: 120%;'><b>THERE ARE TWO OF YOU NOW.</b></span>")
	to_chat(H, SPAN_NOTICE("\"Leave the Flesh\" in the Web tab lets you step out of your body. If it dies, you will wake up in the Web. All of it lasts as long as the one who remembers you."))
	cyber_log("(AI) digitized [key_name(H)].", user, get_turf(T))
	return TRUE

#undef CYBER_COPY_COLOR
#undef CYBER_COPY_REBUILD
#undef CYBER_COPY_RETRY
#undef CYBER_COPY_STEPS
