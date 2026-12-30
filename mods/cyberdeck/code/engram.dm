// ---------------------------------------------------------------------------
// ЭНГРАММЫ. Слепок с человека умеет снять только ИИ, и только так:
//   1. человек в сознании лежит на столе нейрореконфигурации, до которого ИИ дотягивается;
//   2. ИИ дарит столу IMPRINT (ai_gifts.dm), человек соглашается;
//   3. двенадцать секунд никто не встаёт и не отключает стол.
// При жизни слепок не даёт ничего и просто лежит у ИИ.
//
// СМЕРТЬ. Через несколько секунд человек просыпается в Сети у своего ИИ и заперт там же, где он: тот же
// отсек, те же оковы (ai_cage.dm). Сняли их -- свободны оба. Погибнет ИИ -- погаснут все, кто у него.
// Тело оживили -- можно вернуться.
//
// ЧИП. Пустой чип навыка по ядру ИИ -- выбрать энграмму; согласится -- она переедет на чип. Чип по ядру
// обратно -- снова в Сеть. Вставленный в чипсет (chipset.dm) чип подселяет её к носителю:
//   * она видит и слышит всё, что рядом с ним; её саму видит и слышит только он;
//   * говорит обычным Say, носитель отвечает вслух или про себя (Speak Inwardly);
//   * носитель может отдать ей тело (Give Over the Body) и забрать его, когда захочет;
//   * носитель без сознания -- она может поднять его сама (Raise the Body). Забрать тело он сможет через
//     минуту. Мёртвое тело не поднять.
// Вне чипсета, в мёртвом или сломанном -- темно и тихо.
//
// Тело берётся перестановкой ckey и разума между носителем и мобом-пассажиром (swap). Перед смертью,
// извлечением чипа и любой другой бедой всё возвращается на места (detach).
// Отпустить себя насовсем: Let Go на чипе, EMERGENCY DISCONNECT дважды в Сети.
// ---------------------------------------------------------------------------
#define CYBER_COPY_COLOR     "#ffd9a0"
#define CYBER_COPY_REBUILD   (60 SECONDS)
#define CYBER_COPY_RETRY     (10 SECONDS)
#define CYBER_COPY_STEPS     6
#define CYBER_COPY_WRITE     (6 SECONDS)
#define CYBER_RAISE_LOCK     (60 SECONDS)     // столько носитель не может забрать поднятое тело
#define CYBER_GHOST_REACH    3                // как далеко фигура отходит от носителя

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
// Энграмма
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/list/cyber_copies = list()

/mob/living/carbon/human
	var/datum/cyber_copy/cyber_copy
	/// моб, в котором сидит пассажир с чипа
	var/mob/living/cyber_engram/cyber_passenger

/datum/cyber_copy
	var/name
	var/who                                    // ckey
	var/datum/mind/mind
	/// каким он себя помнит
	var/looks
	var/list/languages
	var/mob/living/carbon/human/flesh
	/// где лежит: у ИИ или на чипе
	var/mob/living/silicon/ai/keeper
	var/obj/item/cyber_chip/engram/chip
	var/obj/item/organ/internal/augment/active/cyberdeck/digital/deck
	/// кем сейчас играет: аватар в Сети или пассажир на чипе
	var/mob/observer/cyberspace/digital/avatar
	var/mob/living/cyber_engram/rider
	var/ready_at = 0
	var/waiting = FALSE
	var/told

/datum/cyber_copy/New(mob/living/carbon/human/H, mob/living/silicon/ai/A)
	name = H.real_name
	who = H.ckey
	mind = H.mind
	flesh = H
	keeper = A
	looks = H.appearance
	languages = H.languages?.Copy()
	H.cyber_copy = src
	A.cyber_copies += src
	deck = new (null)
	var/obj/item/organ/internal/augment/active/cyberdeck/own = H.get_cyberdeck()
	if (own)                                    // помнит то, что было в настоящей
		deck.script_bays = own.script_bays
		deck.scripts = own.scripts.Copy()

/datum/cyber_copy/Destroy()
	if (avatar)
		avatar.jack_out(CYBER_EXIT_FORCED, "THE MIND THAT REMEMBERED YOU IS GONE.")
	drop_rider()
	if (keeper)
		keeper.cyber_copies -= src
	if (chip)
		chip.wipe()
	if (flesh)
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
	if (chip)
		return null
	if (!keeper || keeper.stat == DEAD)
		return "NOTHING REMEMBERS YOU."
	if (ready_at > world.time)
		return "YOU ARE BEING PUT BACK TOGETHER: [cyber_clock(ready_at - world.time)]."
	if (!entry())
		return "THERE IS NO WEB AROUND YOU."
	return null

/// Просыпается там же, где заперт ИИ.
/datum/cyber_copy/proc/entry()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/cyber_leash/L = keeper?.cyber_leash
	var/turf/T = (L && !L.broken) ? L.spot() : get_turf(keeper)
	if (T && web.ntnet_on(T.z))
		return web.nearest_enterable(T)

/// Мёртвого поднимает само и не сдаётся, пока игрок ждёт.
/datum/cyber_copy/proc/wake()
	waiting = FALSE
	if (QDELETED(src) || avatar || rider || flesh_alive())
		return
	var/mob/M = holder()
	if (!M)
		if (!GLOB.ckey_directory[who])          // вышел из игры: дождёмся
			wake_in(CYBER_COPY_REBUILD)
		return
	var/reason = denial()
	if (!reason)
		if (chip)
			rider = new (chip, src)
			rider.mind = mind
			rider.ckey = M.ckey
			rider.settle()
			return
		var/mob/observer/cyberspace/digital/D = new (entry())
		if (D.begin_copy(src, M))
			told = null
			return
		qdel(D)
		reason = "THE WEB DOES NOT ANSWER."
	var/kind = copytext(reason, 1, 12)
	if (told != kind)
		told = kind
		to_chat(M, "<span style='color: [CYBER_COPY_COLOR]; font-family: monospace;'><b>[reason]</b></span>")
	wake_in(CYBER_COPY_RETRY)

/datum/cyber_copy/proc/wake_in(time)
	if (waiting)
		return
	waiting = TRUE
	addtimer(new Callback(src, PROC_REF(wake)), time)

/// Убрать пассажира: игрок остаётся призраком.
/datum/cyber_copy/proc/drop_rider()
	var/mob/living/cyber_engram/R = rider
	if (!R)
		return
	R.detach()
	rider = null
	if (R.ckey)
		var/mob/observer/ghost/G = R.ghostize(CORPSE_CAN_REENTER)
		if (G && mind)
			G.mind = mind
	if (mind)
		mind.current = flesh
	R.mind = null
	R.copy = null
	qdel(R)

/// Сменить место хранения и проснуться уже там.
/datum/cyber_copy/proc/move_to(mob/living/silicon/ai/A, obj/item/cyber_chip/engram/C)
	if (avatar)
		avatar.jack_out(CYBER_EXIT_NORMAL, "The room folds up around you.")
	drop_rider()
	if (keeper)
		keeper.cyber_copies -= src
	if (chip)
		chip.wipe()
	keeper = A
	chip = C
	if (A)
		A.cyber_copies |= src
	if (C)
		C.hold(src)
	ready_at = 0
	told = null
	wake()

/// Вернуться в ожившее тело.
/datum/cyber_copy/proc/go_home()
	if (!flesh_alive() || (flesh.ckey && flesh.ckey != who))
		return FALSE
	var/mob/M = rider
	if (!M?.ckey)
		return FALSE
	rider.detach()
	flesh.resting = FALSE
	flesh.mind = mind
	M.mind = null
	flesh.ckey = M.ckey
	rider = null
	qdel(M)
	to_chat(flesh, "<span style='color: [CYBER_COPY_COLOR]; font-family: monospace;'><b>You are heavy again.</b></span>")
	return TRUE

/mob/living/carbon/human/death(gibbed, deathmessage = "seizes up and falls limp...", show_dead_message = "You have died.")
	cyber_passenger?.detach()                   // тело возвращается хозяину раньше, чем умрёт
	. = ..()
	if (cyber_copy && stat == DEAD)
		cyber_copy.wake_in(5 SECONDS)

/mob/living/carbon/human/Destroy()
	cyber_passenger?.detach()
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
	real_name = "[C.name] (engram)"
	SetName(real_name)
	languages = C.languages?.Copy()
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
	to_chat(src, "<span style='color: [CYBER_COPY_COLOR];'><b>You died. Somebody remembered you.</b> This is where it lives, and you can go no further than it can. A blank neural chip held to its core could carry you out.</span>")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("(engram of [C.name]) woke up in the Web.", src)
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
	if (alive && !flesh_was_alive)
		cyber_title("A HEARTBEAT", "your body is alive again. The cord leads back", CYBER_COPY_COLOR, 30)
	flesh_was_alive = alive
	return TRUE

/// Заперт вместе с тем, кто его помнит.
/mob/observer/cyberspace/digital/jailer()
	return copy?.keeper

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
		C.flesh.mind = C.mind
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
// Чип
// ---------------------------------------------------------------------------
/obj/item/cyber_chip/engram
	name = "engram chip"
	desc = "The chip is warm, and it should not be. Somebody is on it. A cranial chipset would let them out as far as your own head."
	color = CYBER_COPY_COLOR
	var/datum/cyber_copy/copy
	/// стоит в гнезде чипсета
	var/seated = FALSE

/obj/item/cyber_chip/engram/proc/hold(datum/cyber_copy/C)
	copy = C
	SetName("engram chip ([C.name])")

/obj/item/cyber_chip/engram/proc/wipe()
	copy = null
	SetName("wiped neural chip")
	desc = "There was somebody on it. An AI core could write to it again."
	color = null

/obj/item/cyber_chip/engram/Destroy()
	var/datum/cyber_copy/C = copy
	if (C)
		C.chip = null
		copy = null
		qdel(C)
	return ..()

/obj/item/cyber_chip/engram/on_insert(mob/living/carbon/human/H)
	seated = TRUE
	if (copy)
		copy.rider?.settle()
	else
		to_chat(H, SPAN_WARNING("The chip is blank."))

/obj/item/cyber_chip/engram/on_eject(mob/living/carbon/human/H)
	seated = FALSE
	copy?.rider?.settle()

/// Чья это сейчас голова; null -- ничья.
/obj/item/cyber_chip/engram/proc/host()
	var/obj/item/organ/internal/augment/active/chipset/C = loc
	var/mob/living/carbon/human/H = istype(C) ? C.owner : null
	if (seated && istype(H) && H.stat != DEAD && !QDELETED(H) && !C.is_broken())
		return H

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/obj/item/cyber_chip/engram/E = tool
	var/obj/item/cyber_chip/skill/S = tool
	if (!cyber_native || stat == DEAD || !(istype(E) || (istype(S) && !S.skill)))
		return ..()
	if (istype(E) && E.copy)
		cyber_upload(E, user)
	else
		cyber_download(tool, user)
	return TRUE

/mob/living/silicon/ai/proc/cyber_upload(obj/item/cyber_chip/engram/E, mob/living/user)
	user.visible_message(SPAN_NOTICE("\The [user] holds \a [E] to \the [src]."), SPAN_NOTICE("You hold \the [E] to \the [src]."))
	if (!do_after(user, CYBER_COPY_WRITE, src) || !E.copy || stat == DEAD || !user.use_sanity_check(src, E))
		return
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("The chip goes cold."))
	E.copy.move_to(src, null)

/mob/living/silicon/ai/proc/cyber_download(obj/item/cyber_chip/blank, mob/living/user)
	var/list/options = list()
	for (var/datum/cyber_copy/C in cyber_copies)
		if (C.avatar && !C.avatar.leaving && C.avatar.client)
			options["[C.name][options[C.name] ? " ([length(options)])" : ""]"] = C
	if (!length(options))
		to_chat(user, SPAN_WARNING("There is nobody in there who could fit on a chip."))
		return
	var/picked = input(user, "Somebody in there used to be a person.", "Engrams") as null|anything in options
	var/datum/cyber_copy/C = picked ? options[picked] : null
	if (!C?.avatar || !user.use_sanity_check(src, blank))
		return
	to_chat(user, SPAN_NOTICE("You hold \the [blank] to \the [src] and wait for an answer."))
	if (alert(C.avatar, "Somebody at the core wants to put you on a neural chip. You would live in the head of whoever wears it.", "Engram", "Go", "Stay") != "Go")
		to_chat(user, SPAN_WARNING("Whoever is in there does not want to leave."))
		return
	if (QDELETED(src) || QDELETED(C) || !C.avatar || C.keeper != src || !user.use_sanity_check(src, blank))
		return
	if (!do_after(user, CYBER_COPY_WRITE, src) || QDELETED(C) || !C.avatar || C.keeper != src || !user.use_sanity_check(src, blank))
		return
	if (!user.unEquip(blank))
		return
	qdel(blank)
	var/obj/item/cyber_chip/engram/E = new (user.loc)
	user.put_in_hands(E)
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("The chip is warm. <b>[C.name]</b>."))
	cyber_log("moved the engram of [C.name] to a chip.", user, src)
	C.move_to(null, E)


// ---------------------------------------------------------------------------
// Пассажир. Сидит внутри чипа, смотрит глазами из головы носителя.
// Когда тело отдано (swapped), в этом мобе сидит уже сам носитель.
// ---------------------------------------------------------------------------
/datum/movement_handler/mob/cyber_engram
	var/next_step = 0

/datum/movement_handler/mob/cyber_engram/DoMove(direction, mob/mover, is_external)
	var/mob/living/cyber_engram/E = mover
	if (!is_external && istype(E) && world.time >= next_step)
		next_step = world.time + 3
		E.walk_figure(direction)
	return MOVEMENT_HANDLED

/// Пересадочная станция: ничего не делает, пока ckey лежит в ней.
/mob/cyber_between
	simulated = FALSE

/mob/cyber_between/Login()
	return

/mob/living/cyber_engram
	name = "engram"
	icon = null
	density = FALSE
	simulated = FALSE
	status_flags = GODMODE
	movement_handlers = list(/datum/movement_handler/mob/cyber_engram)
	var/datum/cyber_copy/copy
	var/mob/living/carbon/human/host
	/// телом управляет энграмма
	var/swapped = FALSE
	/// подняла сама: до какого времени носитель не заберёт тело
	var/raised_until = 0
	var/image/figure
	var/turf/spot

/mob/living/cyber_engram/Initialize(mapload, datum/cyber_copy/C)
	. = ..()
	copy = C
	real_name = C.name
	SetName(C.name)
	languages = C.languages?.Copy() || list()
	verbs += /mob/living/cyber_engram/proc/raise_body
	verbs += /mob/living/cyber_engram/proc/take_back
	verbs += /mob/living/cyber_engram/proc/go_home
	verbs += /mob/living/cyber_engram/proc/let_go
	addtimer(new Callback(src, PROC_REF(ride_tick)), 5)

/mob/living/cyber_engram/Destroy()
	detach()
	if (copy)
		copy.rider = null
		copy = null
	figure = null
	spot = null
	return ..()

/mob/living/cyber_engram/Login()
	. = ..()
	gaze()

/mob/living/cyber_engram/Life()
	return

/mob/living/cyber_engram/reset_view(atom/A)
	gaze()

/mob/living/cyber_engram/proc/gaze()
	if (host)
		clear_fullscreen("cyber_dark")
	else
		overlay_fullscreen("cyber_dark", /obj/screen/fullscreen/blind)
	if (client)
		client.perspective = EYE_PERSPECTIVE
		client.eye = host || src

/// Сверить, в чьей он голове.
/mob/living/cyber_engram/proc/settle()
	var/mob/living/carbon/human/H = copy?.chip?.host()
	if (H != host)
		detach()
		if (H && !H.cyber_passenger)            // в одной голове двоим тесно
			attach(H)
			return
		gaze()

/mob/living/cyber_engram/proc/attach(mob/living/carbon/human/H)
	host = H
	H.cyber_passenger = src
	H.verbs |= /mob/living/carbon/human/proc/cyber_speak_in
	H.verbs |= /mob/living/carbon/human/proc/cyber_give_over
	gaze()
	step_figure()
	to_chat(src, "<span style='color: [CYBER_COPY_COLOR];'><b>Light.</b> You are looking out of [H.real_name]. Nobody else can see or hear you. Move to walk around them; Say speaks to them alone.</span>")
	to_chat(H, "<span style='color: [CYBER_COPY_COLOR];'><b>[copy.name]</b> is standing next to you. Nobody else is looking. \"Speak Inwardly\" and \"Give Over the Body\" are in the Engram tab.</span>")

/// Вернуть всем их тела и погасить свет.
/mob/living/cyber_engram/proc/detach()
	var/mob/living/carbon/human/H = host
	if (!H)
		return
	if (swapped)
		swap()
	hide_figure()
	H.verbs -= /mob/living/carbon/human/proc/cyber_speak_in
	H.verbs -= /mob/living/carbon/human/proc/cyber_give_over
	H.cyber_passenger = null
	host = null
	gaze()
	to_chat(src, "<span style='color: [CYBER_COPY_COLOR];'><b>Dark.</b></span>")

/// Поменять игроков местами. Разум переходит вместе с игроком.
/mob/living/cyber_engram/proc/swap()
	var/mob/living/carbon/human/H = host
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (R.body == H)                        // тот, кто вёл тело, ушёл в Сеть
			R.jack_out(CYBER_EXIT_EMERGENCY, "Your body calls you back.")
	var/theirs = H.ckey
	var/mine = ckey
	var/datum/mind/their_mind = H.mind
	var/datum/mind/my_mind = mind
	var/mob/cyber_between/B = new (null)
	hide_figure()
	if (theirs)
		B.ckey = theirs
	H.mind = my_mind
	if (mine)
		H.ckey = mine
	mind = their_mind
	if (theirs)
		ckey = theirs
	if (my_mind)
		my_mind.current = H
	if (their_mind)
		their_mind.current = src
	qdel(B)
	swapped = !swapped
	raised_until = 0
	gaze()
	step_figure()
	log_and_message_admins("[swapped ? "gave the body to" : "took the body back from"] the engram [copy?.name].", null, get_turf(H), H)

/mob/living/cyber_engram/proc/who_inside()
	return swapped ? host.real_name : copy.name

/mob/living/cyber_engram/proc/ride_tick()
	if (QDELETED(src) || !copy)
		return
	settle()
	if (host)
		step_figure()
	addtimer(new Callback(src, PROC_REF(ride_tick)), 5)


// Фигура: картинка, которую видят только двое.
/mob/living/cyber_engram/proc/hide_figure()
	if (!figure)
		return
	client?.images -= figure
	host?.client?.images -= figure
	figure = null

/mob/living/cyber_engram/proc/walk_figure(direction)
	if (!host || !spot)
		return
	var/turf/T = get_step(spot, direction)
	if (T && !T.density && T.z == host.z && get_dist(T, host) <= CYBER_GHOST_REACH)
		spot = T
		step_figure(direction)

/mob/living/cyber_engram/proc/step_figure(direction)
	var/turf/T = get_turf(host)
	if (!T || !copy)
		return
	if (!spot || spot.z != T.z || get_dist(spot, T) > CYBER_GHOST_REACH)
		spot = T                                // отстал: появляется у плеча
		for (var/d in list(turn(host.dir, 180), turn(host.dir, 90), turn(host.dir, -90)))
			var/turf/N = get_step(T, d)
			if (N && !N.density)
				spot = N
				break
	if (!figure)
		figure = image(loc = spot)
		figure.appearance = swapped ? host.appearance : copy.looks
		figure.transform = matrix()
		figure.pixel_x = 0
		figure.pixel_y = 0
		figure.pixel_z = 0
		figure.plane = DEFAULT_PLANE
		figure.layer = MOB_LAYER
		figure.color = CYBER_COPY_COLOR
		figure.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	figure.loc = spot
	figure.dir = direction || get_dir(spot, T) || host.dir
	figure.alpha = prob(6) ? 60 : 150
	client?.images |= figure
	host.client?.images |= figure


// Речь остаётся между двумя.
/mob/living/cyber_engram/proc/inner(name, text)
	var/line = "<span style='color: [CYBER_COPY_COLOR];'><i><b>[name]</b> [text]</i></span>"
	to_chat(src, line)
	to_chat(host, line)

/mob/living/cyber_engram/say(message)
	message = sanitize(message)
	if (!message)
		return
	if (!host)
		to_chat(src, SPAN_WARNING("There is nobody here to hear you."))
		return
	log_say("[ckey]/[who_inside()] (inside [host]): [message]", src)
	inner(who_inside(), "says, \"[message]\"")

/mob/living/cyber_engram/whisper()
	return

/mob/living/cyber_engram/emote(act, m_type, message)
	return

/mob/living/cyber_engram/custom_emote(m_type = VISIBLE_MESSAGE, message = null)
	if (host && message)
		inner(who_inside(), message)

// На столе, в кармане или в мёртвой голове чип глух.
/mob/living/cyber_engram/hear_say()
	if (host)
		return ..()

/mob/living/cyber_engram/hear_radio()
	if (host)
		return ..()

/mob/living/cyber_engram/hear_signlang()
	if (host)
		return ..()

/mob/living/cyber_engram/show_message()
	if (host)
		return ..()

/mob/living/cyber_engram/playsound_local()
	if (host)
		return ..()

/// Руками ничего не тронуть, только посмотреть.
/mob/living/cyber_engram/ClickOn(atom/A, params)
	var/list/mods = params2list(params)
	if (host && A && mods[MOUSE_SHIFT])
		examinate(src, A)

/mob/living/cyber_engram/GetAccess()
	return list()

/mob/living/cyber_engram/emp_act(severity)
	return

/mob/living/cyber_engram/ex_act(severity)
	return


// ---------------------------------------------------------------------------
// Чьё сейчас тело
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_speak_in()
	set name = "Speak Inwardly"
	set category = "Engram"
	set desc = "Say something only the one in your head will hear."
	if (!cyber_passenger || stat != CONSCIOUS)
		return
	var/text = sanitize(input(src, "Only they will hear it.", "Speak Inwardly") as text|null)
	var/mob/living/cyber_engram/E = cyber_passenger
	if (!text || !E || stat != CONSCIOUS)
		return
	log_say("[ckey]/[real_name] (inwardly, to [E.who_inside()]): [text]", src)
	E.inner(E.swapped ? E.copy.name : real_name, "thinks, \"[text]\"")

/// Отдать тело; если им уже управляет энграмма -- вернуть.
/mob/living/carbon/human/proc/cyber_give_over()
	set name = "Give Over the Body"
	set category = "Engram"
	set desc = "Trade places with the one in your head."
	var/mob/living/cyber_engram/E = cyber_passenger
	if (!E || stat != CONSCIOUS)
		return
	if (E.swapped)
		E.swap()
		return
	if (!E.client)
		to_chat(src, SPAN_WARNING("Nobody answers."))
		return
	if (alert(src, "[E.copy.name] will move your hands and speak with your mouth. You can take the body back at any moment.", "Give Over the Body", "Give it", "No") != "Give it")
		return
	if (cyber_passenger != E || E.swapped || !E.client || stat != CONSCIOUS)
		return
	E.swap()
	to_chat(E, "<span style='color: [CYBER_COPY_COLOR];'><b>You step aside.</b> \"Take the Body Back\" is in the Engram tab.</span>")
	to_chat(src, "<span style='color: [CYBER_COPY_COLOR];'><b>Hands. You have hands.</b> \"Give Over the Body\" returns them.</span>")

/mob/living/cyber_engram/proc/take_back()
	set name = "Take the Body Back"
	set category = "Engram"
	if (!host || !swapped)
		to_chat(src, SPAN_WARNING("It is not yours to take."))
		return
	if (raised_until > world.time)
		to_chat(src, SPAN_WARNING("You are too deep. [cyber_clock(raised_until - world.time)] more."))
		return
	swap()

/mob/living/cyber_engram/proc/raise_body()
	set name = "Raise the Body"
	set category = "Engram"
	set desc = "Get up and walk while the owner of the body is out."
	if (!host || swapped)
		return
	if (host.stat != UNCONSCIOUS)
		to_chat(src, SPAN_WARNING("Somebody is already awake in there."))
		return
	if (host.is_asystole())
		to_chat(src, SPAN_WARNING("The heart is not beating. There is nothing to stand up with."))
		return
	for (var/mob/observer/cyberspace/R in GLOB.player_list)
		if (R.body == host)
			to_chat(src, SPAN_WARNING("The body is holding a line into the Web. It would not let go."))
			return
	var/mob/living/carbon/human/H = host
	swap()
	raised_until = world.time + CYBER_RAISE_LOCK
	H.cyber_raised = TRUE
	H.player_triggered_sleeping = 0
	H.SetParalysis(0)
	H.SetSleeping(0)
	H.SetWeakened(0)
	H.resting = FALSE
	H.set_stat(CONSCIOUS)
	H.UpdateLyingBuckledAndVerbStatus()
	H.visible_message(SPAN_WARNING("[H] opens their eyes and gets up, a little too evenly."), "<span style='color: [CYBER_COPY_COLOR];'><b>You stand up.</b> It does not hurt, and that is the worst part.</span>")
	to_chat(src, "<span style='color: [CYBER_COPY_COLOR];'><b>Somebody else is moving you.</b></span>")

/mob/living/cyber_engram/proc/go_home()
	set name = "Return to Your Own Body"
	set category = "Engram"
	if (swapped)
		return
	if (!copy?.go_home())
		to_chat(src, SPAN_WARNING("There is no body of yours to go back to."))

/mob/living/cyber_engram/proc/let_go()
	set name = "Let Go"
	set category = "Engram"
	set desc = "Stop being. For good."
	if (swapped || !copy)
		return
	if (alert(src, "You will not wake up from this.", "Let Go", "Let go", "Stay") == "Let go" && copy && !swapped)
		qdel(copy)

// Поднятое тело не засыпает и не отключается от боли: тот, кто его ведёт, её не чувствует.
/mob/living/carbon/human
	var/cyber_raised = FALSE

/mob/living/carbon/human/Paralyse(amount)
	if (!cyber_raised)
		return ..()

/mob/living/carbon/human/Sleeping(amount)
	if (!cyber_raised)
		return ..()

/mob/living/carbon/human/handle_regular_status_updates()
	if (cyber_raised)
		if (cyber_passenger?.swapped)
			paralysis = 0
			sleeping = 0
		else
			cyber_raised = FALSE
	return ..()


// ---------------------------------------------------------------------------
// Как снимают слепок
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
	name = "IMPRINT"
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
	user.console_print("IMPRINT: waiting for an answer from the table.", CYBER_COPY_COLOR)
	if (alert(H, "Something in the table wants to remember you. All of you. It changes nothing while you live. When you die, you will wake up where it lives, behind the same walls. The imprint lasts as long as the one who keeps it.", "IMPRINT", "Let it", "No") != "Let it")
		if (!QDELETED(user))
			user.console_error("IMPRINT: refused.")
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
	to_chat(H, SPAN_NOTICE("One of them does not feel anything yet. If this body dies, that one will wake up, in the same place where the one who made it lives."))
	cyber_log("(AI) took an imprint of [key_name(H)].", user, get_turf(T))
	return TRUE

#undef CYBER_COPY_COLOR
#undef CYBER_COPY_REBUILD
#undef CYBER_COPY_RETRY
#undef CYBER_COPY_STEPS
#undef CYBER_COPY_WRITE
#undef CYBER_RAISE_LOCK
#undef CYBER_GHOST_REACH
