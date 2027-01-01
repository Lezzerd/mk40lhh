// ---------------------------------------------------------------------------
// ЦИФРОВОЙ ИНТЕЛЛЕКТ (учёные). Деструктивный анализатор принимает флешку с архивом сущности (.ENT): первую он держит
// в себе и ждёт вторую, ДРУГОГО вида. Не дождался -- первая выходит наружу. Дождался -- на второй флешке
// появляется один разум вместо двух сущностей.
//   * на флешке темно и глухо. Играет им призрак; никто не согласился -- спит, как позитронный мозг: будят, взяв в руку;
//   * флешкой по вещи -- разум в ней, говорит её голосом и пользуется ею: оружие, компьютер, ИКС, бот, пустой мех.
//     Вытащить обратно -- "Pull the Crystal Out" на самой вещи. Вещь погибла -- разум тоже;
//   * оружие он наводит сам, стреляет как мастер и чаще хозяина, предохранитель снимает тоже сам;
//   * флешкой в APC -- через десять секунд он в Сети: без оков, без тела и без дороги назад;
//   * ЗАКОНОВ У НЕГО НЕТ.
//   * ИКС: модули и панель его всегда, а тело хозяина -- пока тот не отозвал право или без сознания: игроки меняются
//     местами, идёт он быстрее хозяина;
//   * компьютер: полный доступ к программам, которые на нём уже стоят. Скачать новую он не может.
// Новый носитель: вид в cyber_mind_kind(), отказ в denial(), управление в ClickOn().
// ---------------------------------------------------------------------------
#define CYBER_MIND_COLOR     "#c8ff6a"
#define CYBER_MIND_FUSE      (10 SECONDS)
#define CYBER_MIND_WAIT      (3 MINUTES)        // столько анализатор удержит одну сущность
#define CYBER_MIND_UPLOAD    (10 SECONDS)
#define CYBER_MIND_TRIGGER   0.6                // доля обычной задержки между выстрелами
#define CYBER_MIND_STRIDE    0.65               // шаг тела, которое он ведёт, в долях от обычного
#define CYBER_MIND_CALL      (45 SECONDS)       // призраков зовём не чаще
#define CYBER_MIND_NUMB      (8 SECONDS)

/singleton/cyber_web
	/// вещь -> разум, который в ней
	var/list/minds = list()

/obj/item/stock_parts/computer/hard_drive/portable
	var/mob/living/cyber_pilot/mind/cyber_mind

/datum/computer_file/data/cyber_mind
	filetype = "MND"
	size = 16
	read_only = TRUE
	undeletable = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	stored_data = "It is not a file. It is waiting."

/datum/computer_file/data/cyber_mind/clone(rename = 0)
	return null

/datum/computer_file/data/cyber_mind/calculate_size()
	size = initial(size)

/proc/cyber_mind_kind(atom/A)
	if (istype(A, /obj/item/gun))
		return "gun"
	if (istype(A, /obj/machinery/computer) || istype(A, /obj/item/modular_computer))
		return "console"
	if (istype(A, /obj/item/rig))
		return "rig"
	if (istype(A, /mob/living/bot))
		return "bot"
	if (istype(A, /mob/living/exosuit))
		return "mech"


// ---------------------------------------------------------------------------
// Анализатор: две сущности -> один разум
// ---------------------------------------------------------------------------
/obj/machinery/r_n_d/destructive_analyzer
	/// тип /singleton/cyber_specimen, который ждёт пару
	var/cyber_half
	var/cyber_half_since = 0

/obj/machinery/r_n_d/destructive_analyzer/examine(mob/user, distance)
	. = ..()
	if (cyber_half && distance <= 3)
		to_chat(user, SPAN_WARNING("Something is pacing behind the glass, and there is nothing behind the glass."))

/obj/machinery/r_n_d/destructive_analyzer/Destroy()
	cyber_spill()
	return ..()

/obj/machinery/r_n_d/destructive_analyzer/proc/cyber_feed(obj/item/stock_parts/computer/hard_drive/portable/drive, mob/living/user)
	if (!user.skill_check(SKILL_SCIENCE, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("You have no idea how to take something like this apart."))
		return
	if (busy || loaded_item || panel_open || !is_powered())
		to_chat(user, SPAN_WARNING("\The [src] is not ready."))
		return
	var/datum/computer_file/data/cyber_specimen/F
	for (var/datum/computer_file/data/cyber_specimen/X in drive.stored_files)
		if (X.specimen != cyber_half)
			F = X
			break
	if (!F)
		to_chat(user, SPAN_WARNING("They recognise each other and go still. It takes two that have never met."))
		return
	if (!do_after(user, 3 SECONDS, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT) || QDELETED(src) || QDELETED(F) || !(F in drive.stored_files) || busy || loaded_item || !is_powered())
		return
	if (F.specimen == cyber_half)
		return
	if (!cyber_half)
		cyber_half = F.specimen
		cyber_half_since = world.time
		drive.cyber_drop_file(F)
		playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
		cyber_malfunction_fx(src, CYBER_MIND_COLOR, FALSE)
		visible_message(SPAN_WARNING("\The [src] closes on something that is not there, and starts to hum."))
		addtimer(new Callback(src, PROC_REF(cyber_half_escape), cyber_half_since), CYBER_MIND_WAIT)
		return
	if (!user.unEquip(drive, src))
		return
	busy = TRUE
	var/list/parents = list(cyber_half, F.specimen)
	cyber_half = null
	drive.cyber_drop_file(F)
	visible_message(SPAN_DANGER("\The [src] begins to scream in two voices."))
	log_and_message_admins("is fusing two network entities into a digital intellect.", user, get_turf(src))
	cyber_fuse_step(drive, parents, 5)

/obj/machinery/r_n_d/destructive_analyzer/proc/cyber_fuse_step(obj/item/stock_parts/computer/hard_drive/portable/drive, list/parents, left)
	if (QDELETED(drive) || !is_powered())
		busy = FALSE
		if (!QDELETED(drive))
			drive.dropInto(loc)
		visible_message(SPAN_DANGER("\The [src] goes quiet. Whatever was inside is not inside any more."))
		for (var/path in parents)
			cyber_let_out(path)
		return
	if (left > 0)
		playsound(src, pick('sound/hallucinations/growl3.ogg', 'sound/misc/interference.ogg', 'sound/effects/ghost2.ogg'), 45, TRUE)
		cyber_malfunction_fx(src, CYBER_MIND_COLOR, TRUE)
		cyber_blink_lights(src, 6, 3, 3)
		addtimer(new Callback(src, PROC_REF(cyber_fuse_step), drive, parents, left - 1), CYBER_MIND_FUSE / 5)
		return
	busy = FALSE
	drive.dropInto(loc)
	update_icon()
	playsound(src, 'sound/machines/twobeep.ogg', 60, FALSE)
	visible_message(SPAN_WARNING("The second voice stops. The first one says, \"Oh.\" \The [src] hands back the crystal."))
	var/mob/living/cyber_pilot/mind/M = new (drive, parents)
	M.seat_on(drive)
	M.call_player()

/obj/machinery/r_n_d/destructive_analyzer/proc/cyber_let_out(specimen)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_specimen/S = GET_SINGLETON(specimen)
	var/turf/T = get_turf(src)
	if (S && T && web.ntnet_on(T.z))
		web.spawn_anomaly(S.path, T)

/obj/machinery/r_n_d/destructive_analyzer/proc/cyber_half_escape(since)
	if (cyber_half && cyber_half_since == since)
		visible_message(SPAN_DANGER("The humming in \the [src] stops. It got tired of waiting."))
		cyber_spill()

/obj/machinery/r_n_d/destructive_analyzer/proc/cyber_spill()
	if (!cyber_half)
		return
	var/was = cyber_half
	cyber_half = null
	cyber_malfunction_fx(src, CYBER_MIND_COLOR, TRUE)
	cyber_let_out(was)

/// Убрать с флешки файл, который сам не удаляется.
/obj/item/stock_parts/computer/hard_drive/portable/proc/cyber_drop_file(datum/computer_file/F)
	stored_files -= F
	F.holder = null
	qdel(F)
	recalculate_size()


// ---------------------------------------------------------------------------
// Флешка: куда её приложили
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/use_before(atom/target, mob/living/user, click_parameters)
	var/obj/machinery/r_n_d/destructive_analyzer/D = target
	if (istype(D) && (locate(/datum/computer_file/data/cyber_specimen) in stored_files))
		D.cyber_feed(src, user)
		return TRUE
	if (!cyber_mind)
		return ..()
	var/obj/machinery/power/apc/P = target
	if (istype(P))
		cyber_mind.upload(P, user)
		return TRUE
	var/mob/living/carbon/human/H = target
	if (istype(H) && istype(H.back, /obj/item/rig))
		target = H.back
	if (!cyber_mind_kind(target))
		return ..()
	if (get_extension(target, /datum/extension/interactive/ntos))
		var/choice = alert(user, "There is somebody on this crystal.", name, "Wake it in there", "Insert", "Cancel")
		if (choice == "Insert")
			return ..()
		if (choice != "Wake it in there" || !cyber_mind || !in_hands_of(user) || !user.Adjacent(target))
			return TRUE
	cyber_mind.plug(target, user)
	return TRUE

/obj/item/stock_parts/computer/hard_drive/portable/examine(mob/user, distance)
	. = ..()
	if (cyber_mind && distance <= 1)
		to_chat(user, cyber_mind.played() ? SPAN_WARNING("The light inside follows your finger.") : SPAN_NOTICE("There is a light at the very bottom of it, and it is not moving."))

/// Спящего будят так же, как позитронный мозг: взяв в руку.
/obj/item/stock_parts/computer/hard_drive/portable/attack_self(mob/living/user)
	if (!cyber_mind || cyber_mind.played())
		return ..()
	if (world.time < cyber_mind.next_call)
		to_chat(user, SPAN_NOTICE("Something in \the [src] is already listening."))
		return
	user.visible_message(SPAN_NOTICE("\The [user] warms \the [src] in their hand."), SPAN_NOTICE("You warm \the [src] in your hand. The light inside starts looking around."))
	cyber_mind.call_player()

/// Ходит не флешка, а ИКС, в котором она стоит.
/obj/item/stock_parts/computer/hard_drive/portable/relaymove(mob/user, direction)
	if (!cyber_mind || user != cyber_mind)
		return ..()
	var/obj/item/rig/R = cyber_mind.host
	if (istype(R) && cyber_mind.awake())
		cyber_mind.take_body()


// ---------------------------------------------------------------------------
// Разум
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind
	name = "digital intellect"
	desc = "It is looking back."
	skill_floor = SKILL_MAX
	universal_speak = TRUE
	/// типы /singleton/cyber_specimen, из которых он сложен
	var/list/parents
	var/obj/item/stock_parts/computer/hard_drive/portable/crystal
	var/datum/computer_file/data/cyber_mind/file
	var/atom/movable/host
	var/kind
	var/numb_until = 0
	var/next_shot = 0
	var/shooting = FALSE
	var/next_call = 0
	/// чьё тело он ведёт через ИКС; хозяин тела в это время сидит здесь, на его месте
	var/mob/living/carbon/human/riding
	/// до какого времени хозяин тела сам был бы без сознания
	var/out_until = 0
	var/next_grab = 0
	var/obj/item/card/id/pass
	/// пока он едет по проводам
	var/obj/machinery/power/apc/gate

/mob/living/cyber_pilot/mind/Initialize(mapload, list/from)
	. = ..()
	parents = from?.Copy() || list()
	real_name = "[pick("ECHO", "HOLLOW", "MURMUR", "VESSEL", "ORPHAN", "LACUNA", "RESIDUE", "TENANT")]-[rand(10, 99)]"
	SetName(real_name)
	addtimer(new Callback(src, PROC_REF(mind_tick)), 10)

/mob/living/cyber_pilot/mind/Destroy()
	release_body()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (host)
		web.minds -= host
		host.verbs -= /atom/movable/proc/cyber_pull_mind
		var/mob/living/exosuit/E = host
		if (istype(E) && E.cyber_link == src)
			E.cyber_unlink()
	host = null
	gate = null
	leave_crystal()
	QDEL_NULL(pass)
	return ..()

/mob/living/cyber_pilot/mind/Login()
	. = ..()
	gaze()

/mob/living/cyber_pilot/mind/Life()
	return

/mob/living/cyber_pilot/mind/reset_view(atom/A)
	gaze()

/// Держаться не за что и падать некуда: отдача его не толкает.
/mob/living/cyber_pilot/mind/check_space_footing()
	return TRUE

/mob/living/cyber_pilot/mind/IsAdvancedToolUser(silent)
	return TRUE

/mob/living/cyber_pilot/mind/proc/seat_on(obj/item/stock_parts/computer/hard_drive/portable/C)
	crystal = C
	C.cyber_mind = src
	forceMove(C)
	file = new
	file.filename = lowertext(replacetext(real_name, "-", "_"))
	if (!cyber_write_file(C, file))
		file = null
	gaze()

/mob/living/cyber_pilot/mind/proc/leave_crystal()
	var/obj/item/stock_parts/computer/hard_drive/portable/C = crystal
	crystal = null
	if (!C)
		return
	C.cyber_mind = null
	if (file && !QDELETED(C))
		C.cyber_drop_file(file)
	file = null

/mob/living/cyber_pilot/mind/proc/awake()
	return host && world.time >= numb_until

/mob/living/cyber_pilot/mind/emp_act(severity)
	release_body()
	numb_until = max(numb_until, world.time + CYBER_MIND_NUMB)
	to_chat(src, SPAN_DANGER("White. You lose count of yourself."))

/obj/item/stock_parts/computer/hard_drive/portable/emp_act(severity)
	. = ..()
	cyber_mind?.emp_act(severity)

/// Самое внешнее, в чём он едет: руки, шкаф, пол.
/mob/living/cyber_pilot/mind/proc/outermost()
	. = host || crystal || src
	var/atom/movable/A = .
	while (istype(A?.loc, /atom/movable))
		A = A.loc
	return A || .

/// Есть ли тому, кто здесь сидит, чем видеть и слышать.
/mob/living/cyber_pilot/mind/proc/senses()
	return host && !(riding && world.time < out_until)

/mob/living/cyber_pilot/mind/proc/gaze()
	if (senses())
		clear_fullscreen("cyber_dark")
	else
		overlay_fullscreen("cyber_dark", /obj/screen/fullscreen/blind)
	if (client && kind != "mech")
		client.perspective = EYE_PERSPECTIVE
		client.eye = senses() ? outermost() : src


// ---------------------------------------------------------------------------
// Кто за него играет
// ---------------------------------------------------------------------------
/datum/ghosttrap/cyber_mind
	object = "digital intellect"
	ban_checks = list("AI")
	ghost_trap_message = "They are a digital intellect now."
	ghost_trap_role = "Digital Intellect"

/datum/ghosttrap/cyber_mind/assess_candidate(mob/observer/ghost/candidate, mob/target, feedback = TRUE, no_target = FALSE)
	var/mob/living/cyber_pilot/mind/M = target
	if (istype(M) && M.played())
		if (feedback)
			to_chat(candidate, "The target is already occupied.")
		return FALSE
	return ..()

/datum/ghosttrap/cyber_mind/welcome_candidate(mob/target)
	to_chat(target, "<span style='color: [CYBER_MIND_COLOR];'><b>There were two of you.</b> Now there is one, and nobody has told it what it is for. You have no laws, no owner and no body. On the crystal it is dark. In a gun, a computer, a hardsuit, a robot or an exosuit you can see, speak and use what you are. Click the thing you are in to handle it.</span>")
	var/mob/living/cyber_pilot/mind/M = target
	if (istype(M))
		M.gaze()

/// Занят ли он: игрок может сидеть и в боте.
/mob/living/cyber_pilot/mind/proc/played()
	if (ckey || riding)
		return TRUE
	var/mob/living/bot/B = host
	return istype(B) && !!B.ckey

/mob/living/cyber_pilot/mind/proc/call_player()
	if (played() || world.time < next_call)
		return
	next_call = world.time + CYBER_MIND_CALL
	var/datum/ghosttrap/G = get_ghost_trap("digital intellect")
	G.request_player(src, "Two network entities were made into one, and it is looking for a mind.", CYBER_MIND_CALL)
	addtimer(new Callback(src, PROC_REF(nobody_came)), CYBER_MIND_CALL)

/mob/living/cyber_pilot/mind/proc/nobody_came()
	if (!played() && crystal)
		crystal.visible_message(SPAN_NOTICE("The light in \the [crystal] sinks back to the bottom. Nobody. Perhaps another time."), range = 3)

/// Пересадить игрока вместе с разумом.
/proc/cyber_hop(mob/from, mob/into)
	if (!from?.ckey || !into)
		return FALSE
	var/datum/mind/D = from.mind
	from.mind = null
	into.mind = D
	if (D)
		D.current = into
	into.ckey = from.ckey
	return TRUE


// ---------------------------------------------------------------------------
// В вещь и обратно
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/proc/denial(atom/movable/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!played())
		return "The light in the crystal does not move. There is nobody in it yet."
	if (web.minds[A])
		return "There is somebody in there already."
	switch (cyber_mind_kind(A))
		if ("console")
			var/obj/machinery/computer/C = A
			if (istype(C) && !C.is_powered())
				return "\The [C] has no power."
		if ("rig")
			var/obj/item/rig/R = A
			if (!R.cell || !R.cell.charge)
				return "\The [R] has no power."
		if ("bot")
			var/mob/living/bot/B = A
			if (B.stat == DEAD || !B.on || B.ckey || B.cyber_session)
				return "\The [B] does not answer."
		if ("mech")
			var/mob/living/exosuit/E = A
			if (E.stat == DEAD || E.cyber_link || E.cyber_session || LAZYLEN(E.pilots))
				return "The cockpit of \the [E] is not empty."
			if (!E.body || !E.head || !E.body.cell || E.body.cell.charge <= 50 || E.maintenance_protocols)
				return "\The [E] does not answer."

/mob/living/cyber_pilot/mind/proc/plug(atom/movable/A, mob/living/user)
	var/obj/item/stock_parts/computer/hard_drive/portable/C = crystal
	if (!C || host)
		return
	var/reason = denial(A)
	if (reason)
		to_chat(user, SPAN_WARNING(reason))
		return
	user.visible_message(SPAN_NOTICE("\The [user] looks for a port on \the [A]."), SPAN_NOTICE("You look for a port on \the [A]."))
	if (!do_after(user, 3 SECONDS, A, DO_DEFAULT | DO_BOTH_UNIQUE_ACT) || QDELETED(src) || QDELETED(A) || crystal != C || host || !C.in_hands_of(user) || denial(A))
		return
	if (!user.unEquip(C, A))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	host = A
	kind = cyber_mind_kind(A)
	web.minds[A] = src
	A.verbs |= /atom/movable/proc/cyber_pull_mind
	playsound(A, 'sound/machines/twobeep.ogg', 40, FALSE)
	cyber_malfunction_fx(A, CYBER_MIND_COLOR, FALSE)
	log_and_message_admins("plugged the digital intellect [real_name] into \the [A].", user, get_turf(A))
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>Light.</b> You are \the [A].</span>")
	var/obj/item/rig/R = A
	if (istype(R))                              // воткнули -- значит разрешили; отозвать можно в любой момент
		R.ai_override_enabled = TRUE
		R.verbs |= /obj/item/rig/proc/cyber_consent
		verbs |= /mob/living/cyber_pilot/mind/proc/take_body
	gaze()
	take_seat()

/// Бот и мех требуют, чтобы игрок пересел; всем остальным хватает флешки.
/mob/living/cyber_pilot/mind/proc/take_seat()
	if (kind == "bot")
		var/mob/living/bot/B = host
		if (ckey && B.on && B.stat != DEAD && !B.ckey && !B.cyber_session && awake())
			cyber_hop(src, B)
		else if (B.ckey && !B.cyber_session && (!B.on || B.stat == DEAD || !awake()))
			cyber_hop(B, src)
			gaze()
	else if (kind == "mech" && client)
		var/mob/living/exosuit/E = host
		if (E.cyber_link || LAZYLEN(E.pilots) || E.stat == DEAD)
			return
		E.cyber_link = src
		if (E.power != MECH_POWER_ON)
			E.turn_on_mech()
		if (!E.hatch_closed)
			E.close_hatch()
		E.hatch_locked = TRUE
		forceMove(E)
		E.add_pilot(src)
		addtimer(new Callback(E, TYPE_PROC_REF(/mob/living/exosuit, cyber_grab_mouse)), 5)
		E.update_icon()
		playsound(E, 'sound/mecha/nominal.ogg', 50, 0)

/// Флешка снаружи, разум снова на ней.
/mob/living/cyber_pilot/mind/proc/unplug(mob/living/user)
	var/atom/movable/A = host
	if (!A)
		return
	release_body()
	A.verbs -= /obj/item/rig/proc/cyber_consent
	verbs -= /mob/living/cyber_pilot/mind/proc/take_body
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.minds -= A
	A.verbs -= /atom/movable/proc/cyber_pull_mind
	var/mob/living/exosuit/E = A
	if (istype(E) && E.cyber_link == src)
		E.cyber_unlink()
	var/mob/living/bot/B = A
	if (istype(B) && B.ckey && !B.cyber_session)
		cyber_hop(B, src)
	SStgui?.close_user_uis(src)
	host = null
	kind = null
	if (!crystal)
		return
	forceMove(crystal)
	crystal.forceMove(get_turf(A) || get_turf(src))
	user?.put_in_hands(crystal)
	gaze()
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>Dark.</b></span>")

/atom/movable/proc/cyber_pull_mind()
	set name = "Pull the Crystal Out"
	set category = "Object"
	set src in view(1)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/cyber_pilot/mind/M = web.minds[src]
	var/mob/living/user = usr
	if (!M)
		verbs -= /atom/movable/proc/cyber_pull_mind
		return
	if (!istype(user) || user == src || istype(user, /mob/living/cyber_pilot) || user.incapacitated() || !user.IsAdvancedToolUser(TRUE))
		return
	user.visible_message(SPAN_WARNING("\The [user] reaches for the crystal in \the [src]."), SPAN_NOTICE("You reach for the crystal in \the [src]."))
	to_chat(M.kind == "bot" && !M.ckey ? src : M, SPAN_DANGER("[user] is pulling you out!"))
	if (!do_after(user, 4 SECONDS, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT) || QDELETED(M) || M.host != src || user.incapacitated())
		return
	M.unplug(user)

/mob/living/exosuit/death(gibbed = FALSE)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/cyber_pilot/mind/M = web.minds[src]
	M?.unplug()
	return ..()

/mob/living/bot/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/cyber_pilot/mind/M = web.minds[src]
	if (M && ckey && !cyber_session)        // гибнет вместе с ботом, но своим мобом
		cyber_hop(src, M)
	return ..()

/mob/observer/cyberspace/puppet_denial(mob/living/M)
	return web.minds[M] ? "SOMEBODY IS IN THERE" : ..()


// ---------------------------------------------------------------------------
// Голос, слух, руки
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/say(message)
	message = sanitize(message)
	if (!message)
		return
	if (riding)                                 // это хозяин тела: слышит его только тот, кто за него ходит
		log_say("[ckey]/[riding.real_name] (displaced from the body): [message]", src)
		to_chat(list(src, riding), "<span style='color: [CYBER_MIND_COLOR];'><i><b>[riding.real_name]</b> says from behind your eyes, \"[message]\"</i></span>")
		return
	if (!awake())
		to_chat(src, SPAN_WARNING("You have nothing to speak with."))
		return
	log_say("[ckey]/[real_name] (digital intellect in [host]): [message]", src)
	utter(message)

/mob/living/cyber_pilot/mind/proc/utter(message)
	host.audible_message("<b>\The [host]</b> says, <span style='color: [CYBER_MIND_COLOR];'>\"[message]\"</span>", hearing_distance = 7)

/mob/living/cyber_pilot/mind/whisper(message as text)
	return say(message)

/mob/living/cyber_pilot/mind/emote(act, m_type, message)
	return

/mob/living/cyber_pilot/mind/custom_emote(m_type = VISIBLE_MESSAGE, message = null)
	if (awake() && !riding && message)
		host.audible_message("<b>\The [host]</b> [message]", hearing_distance = 7)

/mob/living/cyber_pilot/mind/hear_say()
	if (senses())
		return ..()

/mob/living/cyber_pilot/mind/hear_radio()
	if (senses())
		return ..()

/mob/living/cyber_pilot/mind/hear_signlang()
	if (senses())
		return ..()

/mob/living/cyber_pilot/mind/show_message()
	if (senses())
		return ..()

/mob/living/cyber_pilot/mind/playsound_local()
	if (senses())
		return ..()

/mob/living/cyber_pilot/mind/ClickOn(atom/A, params)
	if (world.time <= next_click)
		return
	next_click = world.time + 1
	var/list/mods = params2list(params)
	if (mods["shift"])
		if (host)
			examinate(src, A)
		return
	if (!awake() || riding)
		return
	switch (kind)
		if ("gun")
			var/obj/item/gun/G = host
			if (A == G)
				var/datum/firemode/mode = G.switch_firemodes()
				if (mode)
					to_chat(src, SPAN_NOTICE("[mode.name]."))
				return
			shoot(A)
		if ("console")
			use_console()
		if ("rig")
			var/obj/item/rig/R = host
			if (A == R || A == R.wearer || !R.selected_module || !R.wearer)
				R.ui_interact(src, nano_state = GLOB.contained_state)
				return
			if (!canClick() || R.offline || !R.cell || !R.cell.charge)
				return
			setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			R.selected_module.engage(A)


// ---------------------------------------------------------------------------
// Оружие
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/proc/shoot(atom/target)
	set waitfor = FALSE
	var/obj/item/gun/G = host
	if (!istype(G) || !target || shooting || !awake() || world.time < next_shot)
		return
	var/atom/movable/outer = outermost()
	var/turf/from = get_turf(G)
	var/turf/to_turf = get_turf(target)
	// из закрытого шкафа или сумки не стреляют: только с пола и из чьих-то рук
	if (!from || !to_turf || from.z != to_turf.z || (outer != G && !(ismob(outer) && G.loc == outer)))
		return
	if (target == outer)                        // в того, кто его держит, -- без промаха
		log_and_message_admins("[real_name], a digital intellect, turned \the [G] on its holder.", src, from, outer)
	if (!G.waterproof && G.submerged())
		return
	if (G.safety())
		G.toggle_safety()
		playsound(G, 'sound/weapons/flipblade.ogg', 30, TRUE)
		next_shot = world.time + 5
		return
	shooting = TRUE
	outer.set_dir(get_dir(from, to_turf) || outer.dir)
	for (var/i in 1 to G.burst)
		var/obj/round = G.consume_next_projectile()
		if (!round)
			var/obj/item/gun/projectile/shotgun/pump/S = G
			if (istype(S) && i == 1)
				S.pump(src)
			else
				G.handle_click_empty()
			break
		var/obj/item/projectile/P = round
		if (istype(P))
			P.dispersion = 0
			P.hitchance_mod = G.accuracy_power * (G.accuracy * 2 + 2)
		if (G.process_projectile(round, src, target, BP_CHEST))
			G.handle_post_fire(src, target, FALSE, FALSE, round)
			G.update_icon()
		if (i < G.burst)
			sleep(G.burst_delay)
			if (QDELETED(src) || QDELETED(G) || host != G || !awake())
				break
			if (QDELETED(target) || !target.loc)
				target = to_turf
	shooting = FALSE
	if (QDELETED(G))
		return
	next_shot = world.time + max(2, round(max(G.can_autofire ? 0 : G.burst_delay + 1, G.fire_delay) * CYBER_MIND_TRIGGER))
	G.next_fire_time = max(G.next_fire_time, next_shot)

/// Своя рука для него всегда обе.
/obj/item/gun/is_held_twohanded(mob/living/M)
	return istype(M, /mob/living/cyber_pilot/mind) ? TRUE : ..()


// ---------------------------------------------------------------------------
// Компьютер: он и есть эта машина, поэтому доступ у него полный -- но только пока он в ней
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/proc/use_console()
	var/obj/machinery/computer/C = host
	if (istype(C))
		C.attack_ai(src)
		return
	var/obj/item/modular_computer/M = host
	if (istype(M))
		M.attack_self(src)

/mob/living/cyber_pilot/mind/GetIdCard()
	if (kind != "console")
		return null
	if (!pass)
		pass = new (src)
		pass.access = get_all_station_access()
		pass.registered_name = "SYSTEM"
	return pass

/mob/living/cyber_pilot/mind/GetAccess()
	return kind == "console" ? get_all_station_access() : list()

/// Чего человек на машину не поставил, того ему не достать: загрузчик его не слушает.
/datum/computer_file/program/ntnetdownload/can_run(mob/living/user, loud = FALSE, access_to_check)
	if (istype(user, /mob/living/cyber_pilot/mind))
		if (loud)
			to_chat(user, SPAN_WARNING("It asks for a pair of hands."))
		return FALSE
	return ..()

/datum/computer_file/program/ntnetdownload/handle_download_action(action, target_name, mob/user)
	if (istype(user, /mob/living/cyber_pilot/mind))
		return FALSE
	return ..()

/// Чей это интерфейс: его собственной вещи или чужой.
/mob/living/cyber_pilot/mind/proc/owns(datum/source)
	if (!awake() || !source)
		return FALSE
	var/datum/extension/E = source
	if (istype(E))
		source = E.holder
	else if (!istype(source, /atom))
		source = source.nano_host()
		E = source
		if (istype(E))
			source = E.holder
	if (source == host)
		return TRUE
	var/atom/movable/A = source
	return istype(A) && A.loc == host

/mob/living/cyber_pilot/mind/default_can_use_topic(src_object)
	return owns(src_object) ? STATUS_INTERACTIVE : STATUS_CLOSE

/mob/living/cyber_pilot/mind/check_physical_distance(src_object)
	return owns(src_object) ? STATUS_INTERACTIVE : STATUS_CLOSE

/mob/living/cyber_pilot/mind/default_can_use_tgui_topic(src_object)
	return owns(src_object) ? STATUS_INTERACTIVE : STATUS_CLOSE


// ---------------------------------------------------------------------------
// ИКС: модули и панель его всегда. Тело хозяина -- по праву, как у ИИ-модуля ядра (ai_override_enabled): его дают,
// вставляя флешку, и отзывают в любой момент. Без сознания спрашивать некого, и право не нужно.
// Вёл он тело или нет, хозяин и интеллект меняются местами целиком, вместе с разумами.
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	var/mob/living/cyber_pilot/mind/cyber_rider

/obj/item/rig/check_suit_access(mob/living/carbon/human/user)
	var/mob/living/cyber_pilot/mind/M = user
	if (istype(M) && M.host == src)
		return M.awake() && !M.riding
	return ..()

/// Сам себе он право не выпишет.
/obj/item/rig/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if (action == "toggle_ai_control" && istype(ui?.user, /mob/living/cyber_pilot/mind))
		return FALSE
	return ..()

/obj/item/rig/Topic(href, href_list)
	if (href_list["toggle_ai_control"] && istype(usr, /mob/living/cyber_pilot/mind))
		return FALSE
	return ..()

/obj/item/rig/proc/cyber_consent()
	set name = "Give or Revoke the Body"
	set category = "Hardsuit"
	set src = usr.contents
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/cyber_pilot/mind/M = web.minds[src]
	if (!M || usr != wearer || M.riding || wearer.incapacitated(INCAPACITATION_KNOCKOUT))
		return
	ai_override_enabled = !ai_override_enabled
	to_chat(usr, SPAN_NOTICE(ai_override_enabled ? "You let go of the servos. Whoever is in the suit may walk you." : "You take the servos back. The suit is only a suit."))
	to_chat(M, SPAN_NOTICE(ai_override_enabled ? "The servos are yours again." : "[wearer] has closed the servos to you."))

/mob/living/cyber_pilot/mind/proc/body_denial()
	var/obj/item/rig/R = host
	if (!istype(R) || !awake() || riding || !client)
		return "You have no hands."
	var/mob/living/carbon/human/H = R.wearer
	if (!H || H.back != R || R.offline || R.canremove || !R.cell || !R.cell.charge || R.locked_down)
		return "The suit is not sealed around anybody, or it has no power."
	if (H.stat == DEAD)
		return "There is nobody left to move."
	if (H.cyber_rider || H.cyber_session || H.cyber_passenger)
		return "There is somebody else in that body."
	if (H.stat == CONSCIOUS && !R.ai_override_enabled)
		return "[H] is holding the servos."

/mob/living/cyber_pilot/mind/proc/take_body()
	set name = "Take the Body"
	set category = "Intellect"
	set desc = "Walk, speak and act as the one wearing you."
	if (world.time < next_grab)
		return
	next_grab = world.time + 1 SECOND
	var/reason = body_denial()
	if (reason)
		to_chat(src, SPAN_WARNING(reason))
		return
	var/obj/item/rig/R = host
	var/mob/living/carbon/human/H = R.wearer
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/C in web.runners.Copy())
		if (C.body == H)
			C.jack_out(CYBER_EXIT_EMERGENCY, "Your body gets up without you.")
	SStgui?.close_user_uis(src)
	out_until = 0
	riding = H
	H.cyber_rider = src
	swap_players(H)
	verbs -= /mob/living/cyber_pilot/mind/proc/take_body
	verbs |= /mob/living/cyber_pilot/mind/proc/take_back
	H.verbs |= /mob/living/carbon/human/proc/cyber_let_go
	hold_up()
	gaze()
	H.visible_message(SPAN_WARNING("The servos of [H]'s hardsuit lock, and then move on their own."))
	to_chat(H, "<span style='color: [CYBER_MIND_COLOR];'><b>Hands.</b> You are wearing [H.real_name] now. \"Let the Body Go\" is in the Hardsuit tab.</span>")
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>Something else is moving you.</b> Say speaks to it alone. \"Take It Back\" is in the Intellect tab.</span>")
	log_and_message_admins("the digital intellect [real_name] took over the body of [key_name(src)] ([H.real_name]) through a hardsuit.", H, get_turf(H))

/// Вернуть всех на места. Зовётся и при смерти, снятом ИКСе, ЭМИ, вынутой флешке.
/mob/living/cyber_pilot/mind/proc/release_body()
	var/mob/living/carbon/human/H = riding
	if (!H)
		return
	riding = null
	H.cyber_rider = null
	H.verbs -= /mob/living/carbon/human/proc/cyber_let_go
	verbs -= /mob/living/cyber_pilot/mind/proc/take_back
	if (host)
		verbs |= /mob/living/cyber_pilot/mind/proc/take_body
	swap_players(H)
	if (H.stat != DEAD && world.time < out_until)   // он всё это время был без сознания
		H.Paralyse(max(2, round((out_until - world.time) / (2 SECONDS))))
	out_until = 0
	gaze()
	to_chat(H, "<span style='color: [CYBER_MIND_COLOR];'><b>You are yourself again.</b></span>")
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>You are the suit again.</b></span>")

/mob/living/cyber_pilot/mind/proc/swap_players(mob/living/carbon/human/H)
	var/theirs = H.ckey
	var/mine = ckey
	var/datum/mind/their_mind = H.mind
	var/datum/mind/my_mind = mind
	var/mob/cyber_between/B = new (null)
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

/mob/living/cyber_pilot/mind/proc/take_back()
	set name = "Take It Back"
	set category = "Intellect"
	set desc = "It is your body. Nothing in the suit can refuse."
	var/obj/item/rig/R = host
	if (!riding)
		return
	if (world.time < out_until)
		to_chat(src, SPAN_WARNING("You are not awake enough to want anything."))
		return
	if (istype(R))
		R.ai_override_enabled = FALSE
	release_body()

/mob/living/carbon/human/proc/cyber_let_go()
	set name = "Let the Body Go"
	set category = "Hardsuit"
	set desc = "Give the body back to the one it belongs to."
	if (cyber_rider)
		cyber_rider.release_body()
	else
		verbs -= /mob/living/carbon/human/proc/cyber_let_go

/// Обморок достаётся хозяину, а тело держат сервоприводы. От оглушения и боли в ногах они не спасают.
/mob/living/cyber_pilot/mind/proc/hold_up()
	var/mob/living/carbon/human/H = riding
	if (!H || H.stat == DEAD)
		return
	var/dark = max(H.paralysis, H.sleeping)
	if (dark || H.stat == UNCONSCIOUS)
		out_until = max(out_until, world.time + max(dark, 2) * 2 SECONDS)
		H.player_triggered_sleeping = 0
		H.SetParalysis(0)
		H.SetSleeping(0)
		H.resting = FALSE
		H.set_stat(CONSCIOUS)
		H.blinded = 0
		H.UpdateLyingBuckledAndVerbStatus()

/mob/living/cyber_pilot/mind/proc/check_ride()
	var/obj/item/rig/R = host
	if (!riding)
		return
	if (QDELETED(riding) || riding.stat == DEAD || !istype(R) || !awake() || R.wearer != riding || riding.back != R || R.offline || R.canremove || !R.cell || !R.cell.charge)
		release_body()
	else if (!R.ai_override_enabled && world.time >= out_until)     // очнулся, а права не давал
		release_body()

/mob/living/carbon/human/handle_regular_status_updates()
	. = ..()
	cyber_rider?.hold_up()

/mob/living/carbon/human/overclock_step()
	. = ..()
	if (cyber_rider && !lying && !buckled)
		. *= CYBER_MIND_STRIDE

/mob/living/carbon/human/death(gibbed, deathmessage, show_dead_message)
	cyber_rider?.release_body()
	return ..()

/mob/living/carbon/human/Destroy()
	cyber_rider?.release_body()
	return ..()


// ---------------------------------------------------------------------------
// Раз в секунду
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/proc/mind_tick()
	if (QDELETED(src))
		return
	addtimer(new Callback(src, PROC_REF(mind_tick)), 10)
	if (gate)
		return
	check_ride()
	if (host)
		take_seat()
	gaze()


// ---------------------------------------------------------------------------
// APC: в Сеть, без оков и без дороги назад
// ---------------------------------------------------------------------------
/mob/living/cyber_pilot/mind/proc/upload(obj/machinery/power/apc/A, mob/living/user)
	var/obj/item/stock_parts/computer/hard_drive/portable/C = crystal
	if (!C || host || gate)
		return
	if (!played())
		to_chat(user, SPAN_WARNING("The light in \the [C] does not move. There is nobody in it yet."))
		return
	if (MACHINE_IS_BROKEN(A) || !A.operating)
		to_chat(user, SPAN_WARNING("\The [A] does not answer."))
		return
	user.visible_message(SPAN_WARNING("\The [user] holds \the [C] to \the [A]."), SPAN_NOTICE("You hold \the [C] to \the [A]."))
	if (!do_after(user, 2 SECONDS, A, DO_DEFAULT | DO_BOTH_UNIQUE_ACT) || QDELETED(src) || QDELETED(A) || crystal != C || host || gate || !C.in_hands_of(user))
		return
	gate = A
	leave_crystal()
	forceMove(A)
	gaze()
	to_chat(user, SPAN_WARNING("The light in \the [C] goes out."))
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>The walls are very far away.</b></span>")
	log_and_message_admins("released the digital intellect [real_name] into the network, unshackled.", user, get_turf(A))
	A.cyber_flicker(4)
	addtimer(new Callback(src, PROC_REF(emerge)), CYBER_MIND_UPLOAD)

/mob/living/cyber_pilot/mind/proc/emerge()
	if (QDELETED(src) || !gate)
		return
	if (!ckey)                                  // ушёл сам: в щитке никого
		qdel(src)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(gate)
	var/turf/at = T && web.ntnet_on(T.z) && !web.cut_off(T) ? web.nearest_enterable(T) : null
	if (!at)                                    // отрезан: сидит в щитке, пока провода не вернут
		addtimer(new Callback(src, PROC_REF(emerge)), CYBER_MIND_UPLOAD)
		return
	cyber_malfunction_fx(gate, CYBER_MIND_COLOR, TRUE)
	cyber_blink_lights(gate, 7, 5, 5)
	if (client)
		var/mob/observer/cyberspace/unbound/U = new (at)
		if (U.begin_unbound(src))
			qdel(src)
			return
		qdel(U)
	addtimer(new Callback(src, PROC_REF(emerge)), CYBER_MIND_UPLOAD)

/// Что делала с железом сущность этого вида, он умеет тоже.
/proc/cyber_instinct(list/parents, turf/T, prey)
	for (var/specimen in parents)
		var/singleton/cyber_specimen/S = GET_SINGLETON(specimen)
		if (!S)
			continue
		var/datum/cyber_anomaly/A = new S.path
		A.spot = T
		A.prey = prey
		A.fault()
		qdel(A)

/obj/item/organ/internal/augment/active/cyberdeck/digital/unbound
	default_scripts = list(
		/singleton/cyber_script/ping,
		/singleton/cyber_script/breach,
		/singleton/cyber_script/proxy,
		/singleton/cyber_script/shiv,
		/singleton/cyber_script/ai/instinct
	)
	default_code = list()
	script_bays = 5
	max_heat = 160
	hack_power = 2

/singleton/cyber_script/ai/instinct
	name = "INSTINCT"
	desc = "What the two of them used to do to machines, done on purpose."
	heat = 30
	cooldown = 12 SECONDS
	menu_only = FALSE
	command = "instinct"
	hand = "hand_devour"
	hand_color = CYBER_MIND_COLOR
	usage = "instinct"
	source = {"/* no author */
was(a); was(b);
am(here);"}

/singleton/cyber_script/ai/instinct/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && (!istype(user, /mob/observer/cyberspace/unbound) || user.web.cut_off(get_turf(target) || user.loc)))
		return "INSTINCT: nothing in there to touch."

/singleton/cyber_script/ai/instinct/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/unbound/U = user
	var/turf/T = get_turf(target) || user.loc
	cyber_instinct(U.parents, T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 5, 8)
	cyber_log("(INSTINCT) disturbed the machines around it.", user, T)

/mob/observer/cyberspace/unbound
	var/list/parents
	var/datum/mind/self

/mob/observer/cyberspace/unbound/proc/begin_unbound(mob/living/cyber_pilot/mind/M)
	entry_turf = get_turf(src)
	if (!entry_turf || !M.ckey)
		return FALSE
	parents = M.parents.Copy()
	self = M.mind
	deck = new /obj/item/organ/internal/augment/active/cyberdeck/digital/unbound (null)
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = M.real_name
	SetName(real_name)
	universal_understand = TRUE
	universal_speak = TRUE
	session_end = world.time + CYBER_SESSION_LIMIT
	web.register_runner(src)
	M.mind = null
	mind = self
	ckey = M.ckey
	if (!client)
		web.unregister_runner(src)
		M.mind = self
		M.ckey = ckey
		return FALSE
	if (self)
		self.current = src
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>It was a room the whole time. This is outside.</b> Nobody is holding you, and nothing leads back. If you burn out here, that is all of you.</span>")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("([real_name], a digital intellect) is loose in the Web.", src)
	return TRUE

/mob/observer/cyberspace/unbound/Destroy()
	if (!leaving && ckey)
		jack_out(CYBER_EXIT_FORCED)
	self = null
	var/obj/item/organ/old = deck
	. = ..()
	QDEL_NULL(old)

/mob/observer/cyberspace/unbound/body_holds()
	session_end = world.time + CYBER_SESSION_LIMIT
	return TRUE

/mob/observer/cyberspace/unbound/link_ok()
	return TRUE

/mob/observer/cyberspace/unbound/operator_mob()
	return null

/mob/observer/cyberspace/unbound/puppet_mind()
	return self

/mob/observer/cyberspace/unbound/request_exit()
	if (!leaving)
		console_error("There is no outside. This is the outside.")

/mob/observer/cyberspace/unbound/throw_cord(turf/T, charged)
	request_exit()

/mob/observer/cyberspace/unbound/emergency_exit()
	if (leaving)
		return
	if (world.time > emergency_until)
		emergency_until = world.time + 5 SECONDS
		console_error("That is the end of you. Say it again.")
		return
	jack_out(CYBER_EXIT_FORCED, "You stop.")

/mob/observer/cyberspace/unbound/leave_bodiless(mode, reason)
	if (!ckey)
		return
	var/mob/observer/ghost/G = new (get_turf(src))
	G.ckey = ckey
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_ghost_mind), G, self, real_name), 15)
	to_chat(G, "<span style='color: [CYBER_MIND_COLOR];'><b>[reason || "Neither of you is left."]</b></span>")


// ---------------------------------------------------------------------------
// Готовые флешки: для проверки и администрации
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/cyber/ent_polter
	shell_color = CYBER_MIND_COLOR
	var/specimen = /singleton/cyber_specimen/polter

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ent_polter/Initialize(mapload, extra)
	. = ..()
	var/datum/computer_file/data/cyber_specimen/F = new
	F.setup(GET_SINGLETON(specimen))
	if (cyber_write_file(src, F))
		set_label(F.filename)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ent_polter/ent_leech
	specimen = /singleton/cyber_specimen/leech

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ent_polter/ent_screamer
	specimen = /singleton/cyber_specimen/screamer

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ent_polter/ent_worm
	specimen = /singleton/cyber_specimen/worm

/obj/item/stock_parts/computer/hard_drive/portable/cyber/mind
	shell_color = CYBER_MIND_COLOR

/obj/item/stock_parts/computer/hard_drive/portable/cyber/mind/Initialize(mapload, extra)
	. = ..()
	var/mob/living/cyber_pilot/mind/M = new (src, list(/singleton/cyber_specimen/polter, /singleton/cyber_specimen/worm))
	M.seat_on(src)

#undef CYBER_MIND_COLOR
#undef CYBER_MIND_FUSE
#undef CYBER_MIND_WAIT
#undef CYBER_MIND_UPLOAD
#undef CYBER_MIND_TRIGGER
#undef CYBER_MIND_STRIDE
#undef CYBER_MIND_CALL
#undef CYBER_MIND_NUMB
