// ---------------------------------------------------------------------------
// ЗАХВАТ МАШИН И ОКНО В ЯДРЕ.
//
// SEIZE -- взять станок целиком, а не открыть его окно. Устройство должно быть уже взломано (DOMINION).
// Несколько секунд машина искрит и гудит, потом служит ИИ: в её лепестках появляется то, чего обычным
// путём она не умеет. Держит он не больше CYBER_SEIZE_MAX машин сразу.
//   робототехнический фабрикатор  BORIS    собрать готовую оболочку из стали, что лежит внутри;
//   автолат                       RIG      печатать вещи с подвохом: жгут руки и взрываются по команде (ai_rig.dm);
//   компьютер с диском            SKILL    образ навыка (дальше -- chipburn). Чип с таким образом поднимает
//                                          навык до предела, и в нём сидит сам ИИ (ai_trojan.dm);
//   стол реконфигурации           IMPRINT  снять нейронный слепок с человека на столе (engram.dm);
//                                 TUNE     окно стола: своя настройка каждого импланта (ai_tuning.dm).
// Вернуть машину: обесточить, сломать, ударить ЭМИ или пройтись по отсеку антивирусом.
// Новое применение: подтип /singleton/cyber_use.
//
// ОКНО. WINDOW -- глаза ядра. ИИ видит то, что стоит вокруг его корпуса, и больше ничего: не слышит,
// не говорит, не двигается. Щелчок по ядру возвращает в Сеть.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_SEIZE_COLOR    "#ffb060"
#define CYBER_SEIZE_TIME     (6 SECONDS)
#define CYBER_SEIZE_STEP     (2 SECONDS)
#define CYBER_SEIZE_MAX      3
#define CYBER_BORIS_STEEL    40000             // двадцать листов
#define CYBER_BORIS_TIME     (25 SECONDS)
#define CYBER_IMPRINT_STEPS  6
#define CYBER_IMPRINT_COLOR  "#ffd9a0"

/singleton/cyber_use
	var/name
	/// лепесток
	var/petal = "petal_op"
	var/heat = 40
	/// сколько машина отдыхает после этого
	var/rest = 0

/// Умеет ли такое эта машина вообще.
/singleton/cyber_use/proc/accepts(obj/O)
	return FALSE

/// Можно ли прямо сейчас.
/singleton/cyber_use/proc/fits(mob/observer/cyberspace/ai/user, obj/O)
	return accepts(O)

/// Дано ли это ИИ вообще: печать открывают договоры (ai_pact.dm).
/singleton/cyber_use/proc/open_to(mob/observer/cyberspace/ai/user)
	return TRUE

/// Сделать. TRUE -- вышло, жар списывается.
/singleton/cyber_use/proc/work(mob/observer/cyberspace/ai/user, obj/O)
	return FALSE


// ---------------------------------------------------------------------------
// Захваченная машина
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/seizures = list()

/datum/cyber_seizure
	var/obj/target
	var/mob/living/silicon/ai/lord
	/// применение -> когда снова можно
	var/list/ready = list()
	var/beats = 0

/datum/cyber_seizure/New(obj/O, mob/living/silicon/ai/A)
	..()
	target = O
	lord = A
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.seizures += src
	addtimer(new Callback(src, PROC_REF(beat)), CYBER_SEIZE_STEP)

/datum/cyber_seizure/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.seizures -= src
	target = null
	lord = null
	return ..()

/datum/cyber_seizure/proc/holds()
	if (QDELETED(target) || QDELETED(lord) || lord.stat == DEAD || !lord.cyber_covers(get_turf(target)))
		return FALSE
	var/obj/machinery/M = target
	return !istype(M) || !M.inoperable()

/datum/cyber_seizure/proc/beat()
	if (QDELETED(src))
		return
	if (!holds())
		release()
		return
	if (!(++beats % 6))                        // чужие руки внутри видно, если присмотреться
		cyber_malfunction_fx(cyber_anchor(target) || target, CYBER_SEIZE_COLOR, prob(30))
	addtimer(new Callback(src, PROC_REF(beat)), CYBER_SEIZE_STEP)

/datum/cyber_seizure/proc/release()
	if (!QDELETED(target))
		target.audible_message(SPAN_NOTICE("\The [target] clicks, as if somebody has let go of it."), hearing_distance = 4)
	qdel(src)

/singleton/cyber_web/proc/seizure_of(obj/O)
	for (var/datum/cyber_seizure/S in seizures)
		if (S.target == O)
			return S

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_seizure/S in seizures.Copy())
		if (P.has_turf(S.target))
			S.release()

/obj/machinery/emp_act(severity)
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (length(web.seizures))
		var/datum/cyber_seizure/S = web.seizure_of(src)
		if (S)
			S.release()

/// Мастерская тоже в Сети: без узла её не взломать и не захватить.
/singleton/cyber_node/workshop
	name = "Workshop"
	desc = "A fabricator that takes its designs over the network."
	glyph = "node_switch"
	machine_types = list(/obj/machinery/fabricator)
	security = 2


// ---------------------------------------------------------------------------
// Скрипт
// ---------------------------------------------------------------------------
/proc/cyber_uses_of(obj/O, mob/user)
	. = list()
	for (var/singleton/cyber_use/U in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_use))
		if (U.name && U.accepts(O) && (!user || U.open_to(user)))
			. += U

/singleton/cyber_script/ai/seize
	name = "SEIZE"
	desc = "Reaches past a machine's controls and into the machine. What it can do for you is not in its manual."
	heat = 40
	cooldown = 10 SECONDS
	command = "seize"
	hand = "hand_gift"
	hand_color = CYBER_SEIZE_COLOR
	usage = "seize"
	source = {"/* SEIZE - not written by anyone.
 *   click a machine that is already yours
 * The panel is for them. You go in behind the panel.
 * Three at a time. You have more thoughts than hands.
 */
machine->operator = NULL; machine->will = mine;"}

/singleton/cyber_script/ai/seize/menu_fits(mob/observer/cyberspace/user, atom/A)
	return isobj(A) && user.has_hacked(A) && length(cyber_uses_of(A, user)) && !user.web.seizure_of(A)

/singleton/cyber_script/ai/seize/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !me.core)
		return "SEIZE: there is nobody to hold it."
	if (!isobj(target) || !menu_fits(user, target))
		return "SEIZE: that machine has nothing in it for you."
	var/held = 0
	for (var/datum/cyber_seizure/S in user.web.seizures)
		if (S.lord == me.core)
			held++
	if (held >= CYBER_SEIZE_MAX)
		return "SEIZE: your hands are full."

/singleton/cyber_script/ai/seize/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	var/turf/T = get_turf(O)
	O.visible_message(SPAN_WARNING("\The [O] jerks and starts to hum on its own."))
	playsound(T, 'sound/machines/buzz-two.ogg', 40, FALSE)
	for (var/i = 0 to 2)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_malfunction_fx), O, CYBER_SEIZE_COLOR, TRUE), i * 20 + 1)
	user.data_stream_fx(T, CYBER_SEIZE_COLOR, 8)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, seize_done), O), CYBER_SEIZE_TIME)

/mob/observer/cyberspace/ai/proc/seize_done(obj/O)
	if (QDELETED(O) || leaving || !core || web.seizure_of(O))
		return
	var/obj/machinery/M = O
	if (get_z(O) != z || !has_hacked(O) || !covers(get_turf(O)) || (istype(M) && M.inoperable()))
		console_error("SEIZE: it slipped.")
		return
	new /datum/cyber_seizure(O, core)
	cyber_ring(get_turf(O), CYBER_SEIZE_COLOR, 3, 8)
	sound_to(src, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("(AI) seized \the [O].", src, get_turf(O))

/// Захваченная машина открыта всегда: брутфорсить её второй раз незачем.
/mob/observer/cyberspace/ai/can_reach(obj/O)
	if (length(web.seizures))
		var/datum/cyber_seizure/S = web.seizure_of(O)
		if (S && S.lord == core && get_z(O) == z && covers(get_turf(O)))
			return TRUE
	return ..()

/mob/observer/cyberspace/ai/node_petals(obj/O, singleton/cyber_node/N)
	. = ..()
	var/datum/cyber_seizure/S = web.seizure_of(O)
	if (!S || S.lord != core)
		return
	for (var/singleton/cyber_use/U in cyber_uses_of(O))
		if (U.fits(src, O) && S.ready[U] <= world.time)
			.[U.name] = U.petal

/mob/observer/cyberspace/ai/petal_act(obj/O, action)
	var/datum/cyber_seizure/S = QDELETED(O) ? null : web.seizure_of(O)
	if (S && S.lord == core)
		for (var/singleton/cyber_use/U in cyber_uses_of(O))
			if (U.name == action)
				close_petals()
				use_machine(S, U)
				return
	return ..()

/mob/observer/cyberspace/ai/proc/use_machine(datum/cyber_seizure/S, singleton/cyber_use/U)
	var/obj/O = S.target
	if (use_denied(U, O))
		return
	if (S.ready[U] > world.time)
		console_error("[U.name]: the machine is still busy.")
		return
	if (deck.heat + U.heat > deck.max_heat)
		console_error("[U.name]: the deck is overheating. Wait for it to cool.")
		return
	S.ready[U] = world.time + 1 MINUTE         // пока выбирают и печатают, второй раз не начать
	var/worked = U.work(src, O)
	if (!QDELETED(S))
		S.ready[U] = worked ? world.time + U.rest : 0
	if (!worked || QDELETED(src) || !deck)
		return
	deck.heat = min(deck.max_heat - 1, deck.heat + U.heat)
	if (!QDELETED(O))
		data_stream_fx(get_turf(O), CYBER_SEIZE_COLOR, 8)
		cyber_log("(AI) used \the [O]: [U.name].", src, get_turf(O))
	refresh_cyber_hud()

/// Пока ИИ выбирал, машина могла сломаться или уйти из рук.
/mob/observer/cyberspace/ai/proc/use_denied(singleton/cyber_use/U, obj/O)
	var/datum/cyber_seizure/S = QDELETED(O) ? null : web.seizure_of(O)
	if (leaving || !core || !S || S.lord != core || !S.holds() || get_z(O) != z || !U.fits(src, O))
		console_error("[U.name]: too late.")
		return TRUE
	return FALSE


// ---------------------------------------------------------------------------
// Робототехнический фабрикатор
// ---------------------------------------------------------------------------
/singleton/cyber_use/boris
	name = "BORIS"
	petal = "petal_limb"
	heat = 120
	rest = 5 MINUTES

/singleton/cyber_use/boris/accepts(obj/O)
	return istype(O, /obj/machinery/fabricator/rnd/robotics)

/singleton/cyber_use/boris/fits(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/fabricator/F = O
	return !F.working && !F.cyber_building

/singleton/cyber_use/boris/work(mob/observer/cyberspace/ai/user, obj/O)
	return user.print_from(O, /mob/living/silicon/robot/cyber_shell, CYBER_BORIS_STEEL, name)

/// Построить из стали фабрикатора. TRUE -- начал.
/mob/observer/cyberspace/ai/proc/print_from(obj/machinery/fabricator/F, product, steel, label)
	if (F.cyber_building)
		return FALSE
	if (F.stored_material[/material/steel] < steel)
		console_error("[label]: there is not enough steel in it. It takes [round(steel / 2000)] sheets.")
		return FALSE
	F.stored_material[/material/steel] -= steel
	F.cyber_building = TRUE
	F.visible_message(SPAN_DANGER("\The [F] slams its hatch shut and begins to build something [ispath(product, /mob) ? "large" : "small"]."))
	F.cyber_build(0, product, steel, core)
	return TRUE

/obj/machinery/fabricator
	var/cyber_building = FALSE

/// Собирают шумно и долго: успеть обесточить или вынести станок -- можно.
/obj/machinery/fabricator/proc/cyber_build(step, product, steel, mob/living/silicon/ai/lord)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (QDELETED(src))
		return
	if (inoperable() || !web.seizure_of(src))
		cyber_building = FALSE
		visible_message(SPAN_NOTICE("\The [src] grinds to a halt and spits out crushed plating."))
		new /obj/item/stack/material/steel(get_turf(src), max(1, round(steel / 4000)))
		return
	if (step < 5)
		playsound(src, pick('sound/items/Welder.ogg', 'sound/items/Ratchet.ogg', 'sound/items/Deconstruct.ogg'), 60, TRUE)
		cyber_sparks(src, 1 + step)
		addtimer(new Callback(src, PROC_REF(cyber_build), step + 1, product, steel, lord), CYBER_BORIS_TIME / 5)
		return
	cyber_building = FALSE
	var/turf/out = get_turf(src)
	for (var/d in list(dir, turn(dir, 90), turn(dir, -90), turn(dir, 180)))
		var/turf/N = get_step(src, d)
		if (istype(N) && !N.density && !N.contains_dense_objects())
			out = N
			break
	var/atom/movable/R = new product(out)
	cyber_log("(AI) built \a [R].", lord, out)
	if (ismob(R))
		R.visible_message(SPAN_DANGER("\The [src] opens. \A [R] steps out of it, and there is nobody inside."))
	else
		visible_message(SPAN_WARNING("\The [src] opens and drops \a [R]."))
	playsound(src, 'sound/machines/ping.ogg', 60, TRUE)
	if (!QDELETED(lord) && lord.stat != DEAD)
		lord.cyber_receive(R)


// ---------------------------------------------------------------------------
// Компьютер: образ навыка
// ---------------------------------------------------------------------------
/proc/cyber_is_screen(atom/A)
	return istype(A, /obj/machinery/computer) || istype(A, /obj/item/modular_computer)

/singleton/cyber_use/skill
	name = "SKILL"
	petal = "petal_chip"
	heat = 80

/singleton/cyber_use/skill/proc/disk(obj/O)
	return locate(/obj/item/stock_parts/computer/hard_drive/portable) in O.contents

/singleton/cyber_use/skill/accepts(obj/O)
	return cyber_is_screen(O)

/singleton/cyber_use/skill/fits(mob/observer/cyberspace/ai/user, obj/O)
	return disk(O) ? TRUE : FALSE

/singleton/cyber_use/skill/work(mob/observer/cyberspace/ai/user, obj/O)
	var/list/names = list()
	for (var/singleton/cyber_skill_image/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_skill_image))
		if (S.id)
			names["[S.name] ([S.dept])"] = S
	var/picked = input(user, "Which skill goes on the disk?", "SKILL") as null|anything in names
	if (!picked || QDELETED(user) || user.use_denied(src, O))
		return FALSE
	if (!cyber_write_file(disk(O), cyber_skill_file(names[picked], TRUE, user.core)))
		user.console_error("SKILL: the disk is full.")
		return FALSE
	O.audible_message("\The [O] writes something to its disk.", hearing_distance = 3)
	return TRUE


// ---------------------------------------------------------------------------
// Стол реконфигурации
// ---------------------------------------------------------------------------
/singleton/cyber_use/tune
	name = "TUNE"
	petal = "petal_organ"
	heat = 0

/singleton/cyber_use/tune/accepts(obj/O)
	return istype(O, /obj/machinery/optable/cyber_reconfig)

/singleton/cyber_use/tune/work(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/optable/cyber_reconfig/T = O
	if (T.remote_ai(user))
		T.ui_interact(user)
	return FALSE                               // платят за настройку, а не за окно

/singleton/cyber_use/imprint
	name = "IMPRINT"
	petal = "petal_organ"
	heat = 150

/singleton/cyber_use/imprint/accepts(obj/O)
	return istype(O, /obj/machinery/optable/cyber_reconfig)

/singleton/cyber_use/imprint/fits(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/optable/cyber_reconfig/T = O
	var/mob/living/carbon/human/H = T.patient()
	return H && !H.cyber_copy && H.client && H.stat == CONSCIOUS

/singleton/cyber_use/imprint/work(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/optable/cyber_reconfig/T = O
	var/mob/living/carbon/human/H = T.patient()
	user.console_print("IMPRINT: waiting for an answer from the table.", CYBER_IMPRINT_COLOR)
	if (alert(H, "Something in the table wants to remember you. All of you. It changes nothing while you live. When you die, you will wake up where it lives, behind the same walls. The imprint lasts as long as the one who keeps it.", "IMPRINT", "Let it", "No") != "Let it")
		if (!QDELETED(user))
			user.console_error("IMPRINT: refused.")
		return FALSE
	if (QDELETED(T))
		return FALSE
	T.visible_message(SPAN_WARNING("\The [T] lights up from underneath and starts to hum."))
	for (var/i = 1 to CYBER_IMPRINT_STEPS)
		if (QDELETED(T) || QDELETED(H) || T.inoperable() || T.patient() != H || H.stat != CONSCIOUS || QDELETED(user) || user.use_denied(src, T))
			if (!QDELETED(T))
				T.visible_message(SPAN_NOTICE("\The [T] goes dark."))
			return FALSE
		playsound(T, 'sound/machines/quiet_double_beep.ogg', 30 + i * 4, FALSE)
		user.data_stream_fx(get_turf(T), CYBER_IMPRINT_COLOR, 4 + i)
		H.eye_blurry = max(H.eye_blurry, 3)
		to_chat(H, SPAN_WARNING(pick("You remember a smell from when you were six.", "Somebody is reading you aloud.", "You count your own thoughts and get two of each.", "Your name echoes, and the echo is first.")))
		sleep(2 SECONDS)
	if (QDELETED(T) || QDELETED(H) || T.patient() != H || H.cyber_copy || !H.ckey || QDELETED(user) || !user.core)
		return FALSE
	new /datum/cyber_copy(H, user.core)
	H.flash_eyes()
	to_chat(H, "<span style='color: [CYBER_IMPRINT_COLOR]; font-size: 120%;'><b>THERE ARE TWO OF YOU NOW.</b></span>")
	to_chat(H, SPAN_NOTICE("One of them does not feel anything yet. If this body dies, that one will wake up, in the same place where the one who made it lives."))
	cyber_log("(AI) took an imprint of [key_name(H)].", user, get_turf(T))
	return TRUE


// ---------------------------------------------------------------------------
// Окно в ядре
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/window
	name = "WINDOW"
	menu_only = FALSE
	desc = "Look at the real world out of your own core. You see what stands around it. You do not hear it, and it does not hear you. Click the core to come back."
	aim = "self"
	heat = 0
	cooldown = 5 SECONDS
	command = "window"
	hand = "hand_window"
	hand_color = "#e8f4ff"
	usage = "window"
	ai_face = 2
	source = {"/* WINDOW - came with the core.
 *   window        look out of it
 * One lens. No microphone, no speaker, no neck.
 * Click your own core to go home.
 */
while (!homesick) stare();"}

/singleton/cyber_script/ai/window/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, null)

/singleton/cyber_script/ai/window/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !me.core)
		return "WINDOW: you have no core to look out of."

/singleton/cyber_script/ai/window/use(mob/observer/cyberspace/user, atom/target, mode)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, open_window)), 6)

/mob/observer/cyberspace/ai/proc/open_window()
	if (leaving || !core || QDELETED(core))
		return
	core.cyber_window = TRUE
	jack_out(CYBER_EXIT_NORMAL, "LIGHT. Click your core to go back.")

/mob/living/silicon/ai/ClickOn(atom/A, params)
	if (cyber_native && cyber_window)
		if (get_turf(A) == get_turf(src))
			cyber_close_window()
		return
	return ..()

/// Вернуться в Сеть.
/mob/living/silicon/ai/proc/cyber_close_window()
	set name = "Return to the Web"
	set category = "Web"
	if (!cyber_window)
		return
	cyber_window = FALSE
	overlay_fullscreen("cyber_core", /obj/screen/fullscreen/blind)
	verbs -= /mob/living/silicon/ai/proc/cyber_close_window
	cyber_queue_dive(5)

/mob/living/silicon/ai/Login()
	..()
	if (cyber_native && cyber_window)
		verbs |= /mob/living/silicon/ai/proc/cyber_close_window


#undef CYBER_AI_COLOR
#undef CYBER_SEIZE_COLOR
#undef CYBER_SEIZE_TIME
#undef CYBER_SEIZE_STEP
#undef CYBER_SEIZE_MAX
#undef CYBER_BORIS_STEEL
#undef CYBER_BORIS_TIME
#undef CYBER_IMPRINT_STEPS
#undef CYBER_IMPRINT_COLOR
