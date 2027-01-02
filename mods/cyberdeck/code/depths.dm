// ---------------------------------------------------------------------------
// КИБЕРДЕКА: цифровой разум, оружие раннеров, глубина, Morpheus и Rubicon, охотники, заброшенные крепости, тёмная сеть.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «intellect»         учёные: цифровой интеллект
//   «vulcan»            пулемёт сисопа
//   «arsenal»           оружие раннеров: VSESOZHZHENIE, BUCKSHOT, HALBERD, HEATSINK, STACCATO, ROLLBACK
//   «deepdive»          глубина: точка входа пропала, вытащить может только другой человек
//   «aicore»            машина внутри ИИ: своя NTOS и бот на 640 TFLOPS
//   «core002»           Morpheus 002: дека, в которой живёт второй раннер
//   «rubicon»           Rubicon Фонда Кухулин: сущность в настоящем мире
//   «hunters»           как дерутся стражи, трассировщики, демоны и летальный лёд
//   «guardians»         сторожа тёмной сети: ESCROW, CONTRACT, RANSOM, ONION
//   «den»               сеть выездных карт: заброшенная крепость, её добыча и ловушки
//   «darkweb»           тёмная сеть руин: скрытые сервисы, заказы, вид
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «intellect»
// ===========================================================================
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
	cyber_trade_places(H)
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
	cyber_trade_places(H)
	if (H.stat != DEAD && world.time < out_until)   // он всё это время был без сознания
		H.Paralyse(max(2, round((out_until - world.time) / (2 SECONDS))))
	out_until = 0
	gaze()
	to_chat(H, "<span style='color: [CYBER_MIND_COLOR];'><b>You are yourself again.</b></span>")
	to_chat(src, "<span style='color: [CYBER_MIND_COLOR];'><b>You are the suit again.</b></span>")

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


// ===========================================================================
// РАЗДЕЛ «vulcan»
// ===========================================================================
// ---------------------------------------------------------------------------
// VULCAN -- ПУЛЕМЁТ СИСОПА. Не скрипт «применил -- попал», а оружие в руках: взял в ладонь, зажал ЛКМ,
// стволы раскрутились, дальше бьёт туда, куда смотрит курсор, пока держишь или пока не перегрелся.
//  * Стволы тяжёлые: за курсором доворачиваются не сразу (CYBER_GUN_TURN градусов за тик).
//  * Чем дольше очередь, тем шире разброс.
//  * Пуля летит по прямой и достаётся первому на пути. Лёд и закрытый шлюз её держат.
//  * Самонаведения нет: мимо -- значит мимо.
// Куда повёрнуты стволы, видят все раннеры рядом.
// ---------------------------------------------------------------------------
#define CYBER_GUN_RANGE      9
#define CYBER_GUN_COLOR      "#8affdc"
#define CYBER_GUN_SPIN       6               // тиков раскрутки до первого выстрела
#define CYBER_GUN_TURN       13
#define CYBER_GUN_HEAT       1.2             // жар выстрела
#define CYBER_GUN_BLOOM_MIN  1.5             // разброс, градусов в каждую сторону
#define CYBER_GUN_BLOOM_MAX  7
#define CYBER_GUN_BLOOM_STEP 0.15
#define CYBER_GUN_PACKET     5               // столько попаданий за очередь прожигают чужую деку

/singleton/cyber_script/tech/vulcan
	name = "VULCAN"
	desc = "Sysop only. Six rotating threads. Take it in hand, hold the button and point: it fires where the barrels look, not where you wish. They turn slowly, scatter when they run long, and the ice stops every round."
	heat = 4
	cooldown = 1 SECOND
	command = "vulcan"
	usage = "vulcan"
	hand = "hand_vulcan"
	aim = "any"
	stays = TRUE
	source = {"#pragma warden
while (held): spin(6)
  turn(barrels, cursor); fire(barrels + scatter); scatter++; heat++
// no lock-on. point it. it chews on runners too"}

/// Команда и бросок только дают пулемёт в руки.
/singleton/cyber_script/tech/vulcan/console(mob/observer/cyberspace/user, list/args_list)
	user.take_in_hand(src)

/singleton/cyber_script/tech/vulcan/cast(mob/observer/cyberspace/user, turf/T, charged)
	user.take_in_hand(src)
	return CYBER_CAST_PENDING

/singleton/cyber_script/tech/vulcan/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.gun_on)
		return "VULCAN is still firing."

/singleton/cyber_script/tech/vulcan/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // очередь рисует себя сама

/singleton/cyber_script/tech/vulcan/use(mob/observer/cyberspace/user, atom/target, mode)
	user.spin_up()


/mob/observer/cyberspace
	var/gun_on = FALSE
	/// куда показывает курсор и куда смотрят стволы: градусы против часовой от востока
	var/gun_aim = 0
	var/gun_angle = 0
	var/gun_spin = 0
	var/gun_bloom = 0
	var/gun_shots = 0
	/// в кого попали этой очередью -> сколько раз
	var/list/gun_struck
	var/image/gun_ring
	var/image/gun_barrel


// ---------------------------------------------------------------------------
// Спуск
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/gun_point(list/off)
	if (off && (off[1] || off[2]))
		gun_aim = round(arctan(off[1], off[2]), 1)

/mob/observer/cyberspace/grip_down(object, params)
	if (!istype(hand_entry, /singleton/cyber_script/tech/vulcan) || !client || leaving || web_suspended)
		return ..()
	if (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher))
		return ..()
	var/list/mods = params2list(params)
	if ((mods["button"] && mods["button"] != "left") || mods["shift"] || mods["ctrl"] || mods["alt"])
		return ..()
	var/list/off = cursor_offset(mods)
	if (!off)
		return ..()
	no_click_until = world.time + 2
	if (gun_on)                              // отпускание потерялось
		cease_fire()
		return TRUE
	gun_point(off)
	gun_angle = gun_aim
	grip = "gun"
	grip_since = world.time
	if (!run_script(hand_entry) || !gun_on)
		grip = null
	return TRUE

/mob/observer/cyberspace/grip_drag(params)
	if (grip != "gun")
		return ..()
	gun_point(cursor_offset(params))

/mob/observer/cyberspace/grip_up(params)
	if (grip != "gun")
		return ..()
	no_click_until = world.time + 2
	drop_grip()
	return TRUE

/// Сюда сходятся и отпущенная кнопка, и «0», и уход из Сети.
/mob/observer/cyberspace/drop_grip()
	if (gun_on)
		cease_fire()
	return ..()


// ---------------------------------------------------------------------------
// Очередь
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/spin_up()
	gun_on = TRUE
	gun_spin = 0
	gun_shots = 0
	gun_bloom = CYBER_GUN_BLOOM_MIN
	gun_struck = list()
	// блок стволов: кольцо засечек вокруг аватара крутится, пока жмут на спуск
	gun_ring = image(CYBER_HALO_ICON, src, "halo_in")
	gun_ring.plane = CYBER_PLANE_WEB
	gun_ring.layer = CYBER_LAYER_AVATAR + 0.3
	gun_ring.color = CYBER_GUN_COLOR
	gun_ring.pixel_x = -32
	gun_ring.pixel_y = -32
	center_on(gun_ring, src)
	gun_ring.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	gun_ring.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	var/matrix/M = matrix(0.55, 0, 0, 0, 0.55, 0)
	gun_ring.transform = M
	// куда смотрят стволы
	gun_barrel = image(CYBER_CORE_ICON, src, "shot")
	gun_barrel.plane = CYBER_PLANE_WEB
	gun_barrel.layer = CYBER_LAYER_AVATAR + 0.31
	gun_barrel.color = CYBER_GUN_COLOR
	gun_barrel.alpha = 150
	center_on(gun_barrel, src)
	gun_barrel.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	gun_barrel.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	aim_barrel()
	share_gun()
	animate(gun_ring, transform = turn(M, 120), time = 2, loop = -1)
	animate(transform = turn(M, 240), time = 2)
	animate(transform = M, time = 2)
	sound_to(src, cyber_tone('sound/weapons/revolver_spin.ogg', volume = 30, frequency = 1.4))
	addtimer(new Callback(src, PROC_REF(gun_tick)), 1)

/mob/observer/cyberspace/proc/share_gun()
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		R.client?.images |= gun_ring
		R.client?.images |= gun_barrel

/mob/observer/cyberspace/proc/aim_barrel()
	var/matrix/M = matrix()
	M.Scale(1, 0.8)
	M.Translate(26, 0)
	M.Turn(-gun_angle)
	gun_barrel.transform = M

/mob/observer/cyberspace/proc/gun_tick()
	if (!gun_on)
		return
	if (!client || leaving || web_suspended || !deck || grip != "gun")
		cease_fire()
		return
	// стволы доворачиваются за курсором кратчайшим путём
	var/off = (gun_aim - gun_angle + 1080) % 360
	if (off > 180)
		off -= 360
	gun_angle = (gun_angle + clamp(off, -CYBER_GUN_TURN, CYBER_GUN_TURN) + 720) % 360
	aim_barrel()
	if (gun_spin < CYBER_GUN_SPIN)
		gun_spin++
		addtimer(new Callback(src, PROC_REF(gun_tick)), 1)
		return
	if (!deck.can_take(CYBER_GUN_HEAT))
		console_error("VULCAN: barrels overheated.")
		drop_grip()
		return
	addtimer(new Callback(src, PROC_REF(gun_tick)), 1)
	deck.add_heat(CYBER_GUN_HEAT)
	gun_shots++
	if (gun_shots % 5 == 1)
		share_gun()
		refresh_cyber_hud()
	fire_round()

/mob/observer/cyberspace/proc/fire_round()
	var/angle = gun_angle + rand(-gun_bloom * 10, gun_bloom * 10) / 10
	gun_bloom = min(CYBER_GUN_BLOOM_MAX, gun_bloom + CYBER_GUN_BLOOM_STEP)
	var/list/marks = list()
	for (var/datum/D in shot_targets(CYBER_GUN_RANGE))
		var/turf/at = shot_turf(D)
		if (at && !marks[at])
			marks[at] = D
	// первый на линии получает пулю; лёд и закрытый шлюз её ловят
	var/datum/struck
	var/turf/goal = loc
	var/wall = FALSE
	var/far = CYBER_GUN_RANGE
	for (var/i = 1 to CYBER_GUN_RANGE * 2)
		var/turf/T = locate(round(x + cos(angle) * i / 2, 1), round(y + sin(angle) * i / 2, 1), z)
		if (!T)
			far = i / 2
			break
		if (T == goal || T == loc)
			continue
		goal = T
		struck = marks[T]
		wall = !struck && (web.ice_level(T) || web.gate_shut(T))
		if (struck || wall)
			far = i / 2
			break
	tracer_fx(angle, far * 32, (gun_shots % 2) ? 5 : -5)
	shell_fx()
	if (goal != loc)
		set_dir(get_dir(src, goal))
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (gun_shots % 2 || R == src)
			sound_to(R, cyber_tone('sound/weapons/laser3.ogg', volume = R == src ? 16 : 9, frequency = rand(150, 190) / 100))
	// отдача: картинку отбрасывает назад
	animate(client, pixel_x = round(-cos(angle) * 2) + rand(-1, 1), pixel_y = round(-sin(angle) * 2) + rand(-1, 1), time = 0)
	animate(pixel_x = 0, pixel_y = 0, time = 1)
	if (struck)
		addtimer(new Callback(src, PROC_REF(round_lands), struck, goal), 2)
	else if (wall)
		spark_fx(goal, "#ffffff", 0.7, 8)

/mob/observer/cyberspace/proc/round_lands(datum/D, turf/T)
	if (leaving || QDELETED(src) || !deck)
		return
	spark_fx(T, CYBER_GUN_COLOR, 0.9)
	if (!shot_turf(D))
		return
	shot_hit(D, 1, TRUE, "VULCAN", loc)
	if (!gun_struck)
		return
	gun_struck[D] = gun_struck[D] + 1
	var/datum/cyber_anomaly/A = D
	if (istype(A) && shot_turf(A) && gun_struck[D] % 5 == 1)
		A.redraw()
		A.provoke(src)

/// Трассер идёт точно по углу ствола, а не от тайла к тайлу.
/mob/observer/cyberspace/proc/tracer_fx(angle, len, side)
	var/image/I = image(CYBER_CORE_ICON, loc, "shot")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.2
	I.color = prob(25) ? "#ffffff" : CYBER_GUN_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	var/matrix/M = matrix()
	M.Scale(1.3, 1)
	M.Turn(-angle)
	I.transform = M
	I.pixel_x = round(cos(angle) * 16 - sin(angle) * side)
	I.pixel_y = round(sin(angle) * 16 + cos(angle) * side)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 3)
	animate(I, pixel_x = round(cos(angle) * len), pixel_y = round(sin(angle) * len), time = 2)

/// Стреляная гильза -- обрывок кода.
/mob/observer/cyberspace/proc/shell_fx()
	var/image/P = image(CYBER_ICON, loc, "dust")
	P.plane = CYBER_PLANE_WEB
	P.layer = CYBER_LAYER_FX
	P.color = "#e6bc46"
	P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.client.images += P
		addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 9)
	var/side = pick(-1, 1)
	animate(P, pixel_x = side * rand(8, 14), pixel_y = rand(8, 14), time = 3, easing = QUAD_EASING | EASE_OUT)
	animate(pixel_x = side * rand(16, 24), pixel_y = -14, alpha = 0, time = 5, easing = QUAD_EASING | EASE_IN)

/mob/observer/cyberspace/proc/cease_fire()
	gun_on = FALSE
	if (grip == "gun")
		grip = null
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers + src)
		R.client?.images -= gun_ring
		R.client?.images -= gun_barrel
	gun_ring = null
	gun_barrel = null
	var/list/struck = gun_struck
	gun_struck = null
	if (leaving || QDELETED(src) || !deck)
		return
	if (gun_shots)
		sound_to(src, sound('sound/weapons/smg_empty_alarm.ogg', volume = 18))
	refresh_cyber_hud()
	for (var/datum/D in struck)
		if (!shot_turf(D))
			continue
		var/datum/cyber_anomaly/A = D
		var/mob/observer/cyberspace/R = D
		if (istype(A))
			A.redraw()
		else if (istype(R))
			console_print("VULCAN: [struck[D]] hit\s on [R.runner_tag()].", CYBER_GUN_COLOR)
			if (struck[D] >= CYBER_GUN_PACKET)
				R.defense_burn(3, 3, "VULCAN")

#undef CYBER_GUN_RANGE
#undef CYBER_GUN_COLOR
#undef CYBER_GUN_SPIN
#undef CYBER_GUN_TURN
#undef CYBER_GUN_HEAT
#undef CYBER_GUN_BLOOM_MIN
#undef CYBER_GUN_BLOOM_MAX
#undef CYBER_GUN_BLOOM_STEP
#undef CYBER_GUN_PACKET


// ===========================================================================
// РАЗДЕЛ «arsenal»
// ===========================================================================
// ---------------------------------------------------------------------------
// АРСЕНАЛ. Оружие для драк в Сети: раннер на раннера и раннер на сущность. Чертежи плавают в Сети, как прочие.
//  VSESOZHZHENIE  огнемёт: конус, который держится на одном курсе, пока владелец ходит; за ним остаётся огонь.
//  BUCKSHOT  дробовик: шесть дробин веером, вплотную ложатся все и отбрасывают.
//  HALBERD   алебарда: замах, потом дуга. Бьёт остриём -- на втором тайле; вплотную только отпихивает древком.
//  HEATSINK  огненный шар из собственного жара деки: чем горячее дека, тем он злее. Холодной декой не бросить.
//  STACCATO  пистолет-пулемёт: короткие очереди на ходу, магазин, перезарядка.
//  ROLLBACK  откат: запоминает, где цель стоит; через три секунды возвращает её туда и бьёт за каждый пройденный
//            тайл. Стоишь на месте -- ничего не будет. На себя -- просто вернёт.
// Огонь жжёт всех, хозяина тоже. Всё летящее держат лёд, закрытый шлюз, PARRY и AEGIS.
// ---------------------------------------------------------------------------
#define CYBER_ARMS_REACH      7
#define CYBER_FIRE_TIME       (4 SECONDS)
#define CYBER_FIRE_STEP       5
#define CYBER_FIRE_BURN       0.8             // сущности за шаг
#define CYBER_FIRE_HEAT       4               // деке за шаг
#define CYBER_FIRE_COLOR      "#ff8a2a"
#define CYBER_SCORCH_REACH    4
#define CYBER_SCORCH_HALF     26              // половина угла конуса
#define CYBER_SCORCH_PULSES   8
#define CYBER_SCORCH_PACE     3
#define CYBER_SCORCH_DAMAGE   0.8
#define CYBER_BUCK_PELLETS    6
#define CYBER_BUCK_DAMAGE     1.4
#define CYBER_HALBERD_WINDUP  4
#define CYBER_HALBERD_HALF    75
#define CYBER_HALBERD_DAMAGE  7
#define CYBER_SINK_MIN        30
#define CYBER_SINK_VENT       25
#define CYBER_SMG_MAG         30
#define CYBER_SMG_BURST       5
#define CYBER_SMG_DAMAGE      0.5
#define CYBER_SMG_RELOAD      (4 SECONDS)
#define CYBER_ROLL_TIME       (3 SECONDS)
#define CYBER_ROLL_PER_TILE   1.5
#define CYBER_ROLL_MAX        9

/// Угол от a к b, градусы против часовой от востока.
/proc/cyber_angle(turf/a, turf/b)
	return arctan(b.x - a.x, b.y - a.y)

/// Насколько разошлись два угла, 0..180.
/proc/cyber_angle_gap(a, b)
	return abs((round(a - b) % 360 + 540) % 360 - 180)

/// Общее у всего арсенала: бросок -- это направление, из консоли -- в ближайшую цель.
/singleton/cyber_script/arms
	aim = "any"
	direct = TRUE
	strikes = TRUE

/singleton/cyber_script/arms/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/arms/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.shot_turf(user.shot_target(CYBER_ARMS_REACH)) || get_step(user, user.dir))

/singleton/cyber_script/arms/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isturf(target) || target.z != user.z || target == user.loc)
		return "[name]: pick a direction."

/singleton/cyber_script/arms/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // оружие рисует себя само

/// Отпихнуть от себя: сущность, стража или раннера.
/mob/observer/cyberspace/proc/push_off(datum/D, steps = 1)
	for (var/i = 1 to steps)
		var/turf/T = shot_turf(D)
		var/turf/N = T ? get_step_away(T, src) : null
		if (!N || N == T || web.gate_shut(N) || !web.can_enter(N))
			return
		put_at(D, N)

/// Переставить цель на тайл. FALSE -- туда нельзя или её не сдвинуть.
/mob/observer/cyberspace/proc/put_at(datum/D, turf/N)
	if (!N || !web.can_enter(N))
		return FALSE
	var/datum/cyber_anomaly/A = D
	var/datum/cyber_entity/sentry/S = D
	var/mob/observer/cyberspace/R = D
	if (istype(A))
		if (!web.anomaly_turf_ok(N) || (web.guards[N] && N != A.spot))
			return FALSE
		A.hop_to(web, N, 2)
	else if (istype(S))
		S.glide(N)
	else if (istype(R))
		R.shoved(N)
		R.refresh_view(TRUE)
		return R.loc == N
	else
		return FALSE
	return TRUE


// ---------------------------------------------------------------------------
// Пуля: достаётся первому на своём пути
// ---------------------------------------------------------------------------
/datum/cyber_shot/round
	size = 0.7
	var/mob/observer/cyberspace/owner
	var/weapon = "SHOT"
	/// общий на залп список: кому от него уже досталось
	var/list/struck
	/// отбрасывает, если цель стояла вплотную
	var/knock = FALSE
	/// слабая: деку раннера греет, но не ломает, пока та не на пределе
	var/soft = FALSE

/datum/cyber_shot/round/Destroy()
	owner = null
	struck = null
	return ..()

/// Выстрелить под углом, а не в тайл.
/datum/cyber_shot/round/proc/fire(turf/from, angle)
	spot = from
	fx = from.x
	fy = from.y
	var/far = max(abs(cos(angle)), abs(sin(angle)))
	vx = cos(angle) / far
	vy = sin(angle) / far
	show_body()
	addtimer(new Callback(src, PROC_REF(fly)), pace)

/datum/cyber_shot/round/enter(turf/T, turf/old)
	if (QDELETED(owner) || owner.leaving || !owner.deck)
		qdel(src)
		return TRUE
	for (var/datum/D in owner.shot_targets(world.maxx))
		if (owner.shot_turf(D) != T)
			continue
		// первая пуля залпа бьёт громко, остальные -- очередью: иначе одна дробь жгла бы деку шесть раз
		var/first = struck && !struck[D]
		if (struck)
			struck[D] = TRUE
		owner.spark_fx(T, color, 0.9)
		var/mob/observer/cyberspace/hit = D
		if (soft && istype(hit))
			first = first && hit.deck.heat >= hit.deck.max_heat - 1
		var/mob/observer/cyberspace/shooter = owner
		shooter.shot_hit(D, power, !first, weapon, old)
		if (first && knock && !QDELETED(shooter) && !shooter.leaving && get_dist(shooter, T) <= 2)
			shooter.push_off(D, 1)
		if (!QDELETED(src))
			qdel(src)
		return TRUE
	return FALSE

/datum/cyber_shot/round/hit_wall(turf/T)
	if (owner && !QDELETED(owner))
		owner.spark_fx(spot, "#ffffff", 0.6, 8)
	return ..()


// ---------------------------------------------------------------------------
// Огонь на полу
// ---------------------------------------------------------------------------
/datum/cyber_fire
	var/turf/spot
	var/until = 0
	var/weakref/owner
	var/image/body

/singleton/cyber_web
	/// тайл -> /datum/cyber_fire
	var/list/fires = list()
	var/fires_on = FALSE

/singleton/cyber_web/proc/ignite(turf/T, mob/observer/cyberspace/by, time = CYBER_FIRE_TIME)
	if (!T || !can_enter(T) || gate_shut(T))
		return
	var/datum/cyber_fire/F = fires[T]
	if (!F)
		F = new
		F.spot = T
		F.body = image(CYBER_CORE_ICON, T, "fire")
		F.body.plane = CYBER_PLANE_WEB
		F.body.layer = CYBER_LAYER_FX - 0.1
		F.body.color = CYBER_FIRE_COLOR
		F.body.alpha = 200
		F.body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		F.body.appearance_flags = RESET_COLOR | RESET_ALPHA
		fires[T] = F
		show_fire(F)
	F.until = max(F.until, world.time + time)
	F.owner = by ? weakref(by) : null
	if (!fires_on)
		fires_on = TRUE
		addtimer(new Callback(src, PROC_REF(fire_step)), CYBER_FIRE_STEP)

/singleton/cyber_web/proc/show_fire(datum/cyber_fire/F)
	for (var/mob/observer/cyberspace/R in runners + watchers)
		if (R.client && !R.leaving && !R.web_suspended && R.z == F.spot.z && get_dist(R, F.spot) <= max(R.view_hx, R.view_hy))
			R.client.images |= F.body

/singleton/cyber_web/proc/quench(datum/cyber_fire/F)
	for (var/mob/observer/cyberspace/R in runners + watchers)
		R.drop_fx_image(F.body)
	fires -= F.spot
	qdel(F)

/singleton/cyber_web/proc/fire_step()
	for (var/turf/T in fires.Copy())
		var/datum/cyber_fire/F = fires[T]
		if (world.time >= F.until || !can_enter(T))
			quench(F)
		else
			show_fire(F)
	if (!length(fires))
		fires_on = FALSE
		return
	addtimer(new Callback(src, PROC_REF(fire_step)), CYBER_FIRE_STEP)
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		var/datum/cyber_fire/F = A.dead ? null : fires[A.spot]
		if (F)
			A.graze(CYBER_FIRE_BURN, F.owner?.resolve())
	for (var/mob/observer/cyberspace/R in runners.Copy())
		if (QDELETED(R) || R.leaving || R.web_suspended || !R.deck)
			continue
		if (fires[R.loc])
			sound_to(R, sound('sound/effects/sparks1.ogg', volume = 15))
			R.defense_burn(CYBER_FIRE_HEAT, 0, "FIRE", 0)


// ---------------------------------------------------------------------------
// VSESOZHZHENIE
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/scorch
	name = "VSESOZHZHENIE"
	desc = "A cone of burning garbage for as long as two breaths. You can walk while it runs, but not turn it. What it touches keeps burning, and the fire has no idea whose it is."
	heat = 22
	cooldown = 8 SECONDS
	command = "vsesozhzhenie"
	usage = "vsesozhzhenie"
	hand = "hand_scorch"
	hand_color = CYBER_FIRE_COLOR
	schematic_weight = 7
	schematic_power = 35
	source = {"on "vsesozhzhenie" or release(DIRECTION):
  for (2.4s): write(random(), everything in the cone)
  wherever it lands: leave it burning
// tested indoors. no more indoors"}

/singleton/cyber_script/arms/scorch/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.scorching)
		return "VSESOZHZHENIE is still burning."

/singleton/cyber_script/arms/scorch/use(mob/observer/cyberspace/user, atom/target, mode)
	user.scorching = TRUE
	user.set_dir(get_dir(user, target))
	user.scorch_pulse(cyber_angle(user.loc, target), CYBER_SCORCH_PULSES, list(), name)

/mob/observer/cyberspace
	var/scorching = FALSE

/mob/observer/cyberspace/proc/scorch_pulse(angle, left, list/struck, weapon)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc) || stun_until > world.time)
		scorching = FALSE
		return
	var/list/cone = list()
	for (var/turf/T in orange(CYBER_SCORCH_REACH, loc))
		if (T.z == z && cyber_angle_gap(cyber_angle(loc, T), angle) <= (get_dist(src, T) <= 1 ? 45 : CYBER_SCORCH_HALF) && web.clear_shot(loc, T))
			cone += T
	var/list/open = list()
	for (var/turf/T in cone)
		if (web.ice_level(T))
			if (left % 2 && prob(40) && web.ice_hit(T, 1))      // лёд тает, но нехотя
				web.shatter_at(T)
		else if (!web.gate_shut(T))
			open += T
	flame_fx(open)
	for (var/datum/D in shot_targets(CYBER_SCORCH_REACH))
		if (!(shot_turf(D) in open))
			continue
		var/first = !struck[D]
		struck[D] = TRUE
		shot_hit(D, CYBER_SCORCH_DAMAGE, !first, weapon, loc)
		if (leaving || QDELETED(src))
			return
	for (var/turf/T in open)
		if (get_dist(src, T) >= 2 && prob(18))
			web.ignite(T, src)
	if (left <= 1)
		scorching = FALSE
		return
	addtimer(new Callback(src, PROC_REF(scorch_pulse), angle, left - 1, struck, weapon), CYBER_SCORCH_PACE)

/mob/observer/cyberspace/proc/flame_fx(list/tiles)
	var/list/seen = onlookers(loc) | src
	for (var/mob/observer/cyberspace/R in seen)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 14, frequency = rand(50, 70) / 100))
	for (var/turf/T in tiles)
		var/image/I = image(CYBER_CORE_ICON, loc, "fire")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX + 0.2
		I.color = pick("#ffe27a", "#ff8a2a", "#ff5a2a")
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		I.transform = matrix(0.3, 0, 0, 0, 0.3, 0)
		for (var/mob/observer/cyberspace/R in seen)
			if (R.client)
				R.client.images += I
				addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 6)
		animate(I, pixel_x = (T.x - x) * 32 + rand(-6, 6), pixel_y = (T.y - y) * 32 + rand(-6, 6), transform = matrix(1.2, 0, 0, 0, 1.2, 0), time = 3)
		animate(alpha = 0, time = 2)


// ---------------------------------------------------------------------------
// BUCKSHOT
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/buckshot
	name = "BUCKSHOT"
	desc = "Six malformed packets at once. Across a room it is an insult. At arm's length it is an argument, and the other side leaves the conversation by a step."
	heat = 14
	cooldown = 3 SECONDS
	command = "buckshot"
	usage = "buckshot"
	hand = "hand_buckshot"
	hand_color = "#ffd25a"
	stays = TRUE
	schematic_weight = 8
	schematic_power = 25
	source = {"on "buckshot" or release(DIRECTION):
  for (i in 6): send(garbage, DIRECTION + random(-20, 20))
  if (close): push(them)
// checksum fails six times out of six. good"}

/singleton/cyber_script/arms/buckshot/use(mob/observer/cyberspace/user, atom/target, mode)
	var/angle = cyber_angle(user.loc, target)
	var/list/struck = list()
	user.set_dir(get_dir(user, target))
	for (var/i = 1 to CYBER_BUCK_PELLETS)
		var/datum/cyber_shot/round/P = new
		P.owner = user
		P.weapon = name
		P.power = CYBER_BUCK_DAMAGE
		P.color = hand_color
		P.left = 5
		P.struck = struck
		P.knock = TRUE
		P.fire(user.loc, angle + (i - (CYBER_BUCK_PELLETS + 1) / 2) * 7 + rand(-2, 2))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		R.cyber_shake(2, 2)
		sound_to(R, cyber_tone('sound/weapons/gunshot/shotgun.ogg', volume = 30, frequency = 1.2))
	user.spark_fx(get_step(user, user.dir) || user.loc, hand_color, 1.8, 2)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, rack_sound)), 8)

/mob/observer/cyberspace/proc/rack_sound()
	sound_to(src, sound('sound/weapons/shotgunpump.ogg', volume = 25))


// ---------------------------------------------------------------------------
// HALBERD
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/halberd
	name = "HALBERD"
	desc = "A long pole with the edge at the far end. It needs a moment and it needs room: two tiles away it cuts, one tile away it only shoves."
	heat = 12
	cooldown = 25
	command = "halberd"
	usage = "halberd"
	hand = "hand_halberd"
	hand_color = "#c8d8ff"
	stays = TRUE
	schematic_weight = 7
	schematic_power = 30
	source = {"on "halberd" or release(DIRECTION):
  feet.lock(); wait(0.4); sweep(150 deg)
  dist == 2: cut.  dist == 1: shaft, sorry
// eight hundred years old. nobody patched it"}

/singleton/cyber_script/arms/halberd/use(mob/observer/cyberspace/user, atom/target, mode)
	var/angle = cyber_angle(user.loc, target)
	var/list/arc = user.halberd_tiles(angle)
	user.stun_until = max(user.stun_until, world.time + CYBER_HALBERD_WINDUP)
	user.set_dir(get_dir(user, target))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		R.tile_warning(arc, hand_color, CYBER_HALBERD_WINDUP)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, halberd_sweep), angle, src), CYBER_HALBERD_WINDUP)

/mob/observer/cyberspace/proc/halberd_tiles(angle)
	. = list()
	for (var/turf/T in orange(2, loc))
		if (cyber_angle_gap(cyber_angle(loc, T), angle) <= CYBER_HALBERD_HALF && web.clear_shot(loc, T))
			. += T

/mob/observer/cyberspace/proc/halberd_sweep(angle, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc))
		return
	var/list/arc = halberd_tiles(angle)
	halberd_fx(angle, S.hand_color)
	for (var/datum/D in shot_targets(2))
		var/turf/T = shot_turf(D)
		if (!(T in arc))
			continue
		if (get_dist(src, T) >= 2)
			spark_fx(T, "#ffffff", 1.8)
			shot_hit(D, CYBER_HALBERD_DAMAGE, FALSE, S.name, loc)
		else
			spark_fx(T, S.hand_color, 1)
			shot_hit(D, 2, FALSE, S.name, loc)
			if (!leaving && !QDELETED(src))
				push_off(D, 1)
		if (leaving || QDELETED(src))
			return
	for (var/turf/T in arc)
		if (get_dist(src, T) != 2 || !web.ice_level(T))
			continue
		if (web.ice_hit(T, 1))
			web.shatter_at(T)
		for (var/mob/observer/cyberspace/R in onlookers(T))
			R.ice_shards(T, 2, 12)

/// Клинок проходит дугу: само древко -- знак скрипта, вытянутый вдоль радиуса.
/mob/observer/cyberspace/proc/halberd_fx(angle, col)
	var/image/I = image(CYBER_GLYPH_ICON, loc, "halberd")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.3
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (!R.client)
			continue
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 6)
		sound_to(R, cyber_tone('sound/weapons/slashmiss.ogg', volume = 30, frequency = 0.7))
	for (var/i = 0 to 4)
		var/a = angle + CYBER_HALBERD_HALF - i * CYBER_HALBERD_HALF / 2
		var/matrix/M = matrix()
		M.Turn(45)                           // знак нарисован остриём на северо-восток
		M.Scale(2, 1.6)
		M.Translate(38, 0)
		M.Turn(-a)
		if (!i)
			I.transform = M
			animate(I, transform = M, time = 0)
		else
			animate(transform = M, time = 1)
	animate(alpha = 0, time = 1)


// ---------------------------------------------------------------------------
// HEATSINK
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/heatsink
	name = "HEATSINK"
	desc = "Rolls the heat of your own deck into a ball and throws it at somebody. The closer you are to burning, the better it gets. A cold deck has nothing to throw."
	heat = 0
	cooldown = 8 SECONDS
	command = "heatsink"
	usage = "heatsink"
	hand = "hand_heatsink"
	hand_color = "#ff5a2a"
	schematic_weight = 6
	schematic_power = 40
	source = {"on "heatsink" or release(PLACE):
  ball = deck.heat; deck.heat -= 25
  throw(ball, PLACE); within 1 tile: their problem now
// thermal engineering is moving the problem to other people"}

/singleton/cyber_script/arms/heatsink/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && (!user.deck || user.deck.heat < CYBER_SINK_MIN))
		return "HEATSINK: the deck is too cold."

/singleton/cyber_script/arms/heatsink/use(mob/observer/cyberspace/user, atom/target, mode)
	var/share = clamp(user.deck.heat / max(1, user.deck.max_heat), 0, 1)
	user.deck.heat = max(0, user.deck.heat - CYBER_SINK_VENT)
	user.refresh_cyber_hud()
	user.set_dir(get_dir(user, target))
	var/datum/cyber_shot/round/ember/B = new
	B.owner = user
	B.weapon = name
	B.power = 3 + share * 6
	B.size = 0.8 + share * 0.8
	B.left = min(CYBER_ARMS_REACH, get_dist(user, target))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 30, frequency = 0.7))
	B.launch(user.loc, target)

/datum/cyber_shot/round/ember
	icon_from = CYBER_ICON
	state = "fireball"
	color = "#ff8a2a"
	pace = 2
	spin = 40

/datum/cyber_shot/round/ember/enter(turf/T, turf/old)
	if (QDELETED(owner) || owner.leaving || !owner.deck)
		qdel(src)
		return TRUE
	for (var/datum/D in owner.shot_targets(world.maxx))
		if (owner.shot_turf(D) != T)
			continue
		var/mob/observer/cyberspace/R = D
		if (istype(R) && R.parry_until > world.time)      // отбитый шар летит обратно
			var/mob/observer/cyberspace/thrower = owner
			R.deflects(old, FALSE)
			owner = R
			left = CYBER_ARMS_REACH
			if (!aim_at(get_turf(thrower)))
				spent()
				return TRUE
			return FALSE
		spent()
		return TRUE
	return FALSE

/datum/cyber_shot/round/ember/hit_wall(turf/T)
	spent()
	return FALSE

/datum/cyber_shot/round/ember/spent()
	var/mob/observer/cyberspace/by = owner
	var/turf/T = spot
	var/force = power
	var/called = weapon
	qdel(src)
	if (by && !QDELETED(by) && !by.leaving && by.deck && T)
		by.ember_burst(T, force, called)

/mob/observer/cyberspace/proc/ember_burst(turf/T, power, weapon)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, CYBER_FIRE_COLOR, 3, 5)
		R.ice_shards(T, 10, 40, CYBER_FIRE_COLOR)
		R.cyber_shake(3, 4)
		sound_to(R, cyber_tone('sound/effects/bamf.ogg', volume = 35, frequency = 0.9))
	for (var/turf/N in range(1, T))
		if (web.ice_level(N))
			if (web.ice_hit(N, 1))
				web.shatter_at(N)
		else if (N == T || prob(50))
			web.ignite(N, src)
	for (var/datum/D in shot_targets(world.maxx))
		var/turf/at = shot_turf(D)
		if (!at || get_dist(at, T) > 1 || !web.clear_shot(T, at))
			continue
		shot_hit(D, at == T ? power : power * 0.6, FALSE, weapon, T)
		if (leaving || QDELETED(src))
			return
	if (z == T.z && get_dist(src, T) <= 1)      // свой жар тоже жжётся
		defense_burn(CYBER_SINK_VENT, 2, weapon, 0)


// ---------------------------------------------------------------------------
// STACCATO
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/smg_left = CYBER_SMG_MAG
	var/smg_ready = 0

/singleton/cyber_script/arms/staccato
	name = "STACCATO"
	desc = "Five small lies per click, thirty in the magazine. Nobody ever aimed one of these. You fire it while you run, and then you run some more while it reloads."
	heat = 4
	cooldown = 7
	command = "staccato"
	usage = "staccato"
	hand = "hand_staccato"
	hand_color = "#8affdc"
	stays = TRUE
	schematic_weight = 8
	schematic_power = 25
	source = {"on "staccato" or release(DIRECTION):
  repeat(5): send(1 byte, DIRECTION + random(-9, 9))
  if (!magazine): wait(4)
// fits under a coat. so does your whole career"}

/singleton/cyber_script/arms/staccato/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.smg_ready > world.time)
		return "STACCATO: reloading."

/singleton/cyber_script/arms/staccato/use(mob/observer/cyberspace/user, atom/target, mode)
	user.set_dir(get_dir(user, target))
	user.smg_round(cyber_angle(user.loc, target), CYBER_SMG_BURST, list(), src)

/mob/observer/cyberspace/proc/smg_round(angle, left, list/struck, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc) || smg_ready > world.time)
		return
	var/datum/cyber_shot/round/P = new
	P.owner = src
	P.weapon = S.name
	P.power = CYBER_SMG_DAMAGE
	P.color = prob(30) ? "#ffffff" : S.hand_color
	P.size = 0.5
	P.left = 6
	P.struck = struck
	P.soft = TRUE
	P.fire(loc, angle + rand(-9, 9))
	shell_fx()                               // «vulcan»
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		sound_to(R, cyber_tone('sound/weapons/laser3.ogg', volume = R == src ? 15 : 9, frequency = rand(210, 240) / 100))
	if (--smg_left <= 0)
		smg_left = CYBER_SMG_MAG
		smg_ready = world.time + CYBER_SMG_RELOAD
		sound_to(src, sound('sound/weapons/smg_empty_alarm.ogg', volume = 25))
		cyber_float_text("RELOAD", S.hand_color)
		return
	if (left > 1)
		addtimer(new Callback(src, PROC_REF(smg_round), angle, left - 1, struck, S), 1)


// ---------------------------------------------------------------------------
// ROLLBACK
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/rollback
	name = "ROLLBACK"
	desc = "Remembers where somebody is standing. Three seconds later the Web agrees with you and disagrees with them, and every tile they have walked since comes out of their hide. Works on yourself, if you would rather be where you were."
	heat = 16
	cooldown = 10 SECONDS
	command = "rollback"
	usage = "rollback"
	hand = "hand_rollback"
	hand_color = "#c78aff"
	schematic_weight = 6
	schematic_power = 45
	source = {"on "rollback" or release(SOMEBODY):
  save(SOMEBODY.pos); wait(3)
  SOMEBODY.pos = saved; hurt += distance
// they were never there. i have logs"}

/singleton/cyber_script/arms/rollback/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, length(args_list) && lowertext(args_list[1]) == "me" ? user.loc : user.shot_turf(user.shot_target(CYBER_ARMS_REACH)))

/singleton/cyber_script/arms/rollback/proc/quarry(mob/observer/cyberspace/user, turf/T)
	if (!isturf(T) || T.z != user.z)
		return null
	if (T == user.loc)
		return user
	var/best = 2
	for (var/datum/D in user.shot_targets(CYBER_ARMS_REACH))
		if (!ismob(D) && !istype(D, /datum/cyber_anomaly) && !istype(D, /datum/cyber_entity/sentry))
			continue
		var/d = get_dist(user.shot_turf(D), T)
		if (d < best)
			best = d
			. = D

/singleton/cyber_script/arms/rollback/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!quarry(user, target))
		return "ROLLBACK: nobody to remember there."

/singleton/cyber_script/arms/rollback/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/D = quarry(user, target)
	var/turf/T = D == user ? user.loc : user.shot_turf(D)
	if (!T)
		return
	var/mob/observer/cyberspace/R = D
	if (D != user && istype(R) && R.deflects(user.loc))
		return
	user.saved_spot_fx(D, T, hand_color)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, roll_back), D, T, src), CYBER_ROLL_TIME)

/// Отпечаток на месте, куда вернут: часы из точек, которые гаснут.
/mob/observer/cyberspace/proc/saved_spot_fx(datum/D, turf/T, col)
	var/mob/observer/cyberspace/V = D
	var/datum/cyber_anomaly/A = D
	var/image/I = image(CYBER_ICON, T, istype(V) ? "avatar" : istype(A) ? A.state : "sentry")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.1
	I.color = col
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	for (var/mob/observer/cyberspace/R in onlookers(T) | src)
		if (!R.client)
			continue
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), CYBER_ROLL_TIME + 1)
		R.cyber_ring(T, col, 2, 5)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 25, frequency = 1.8))
	animate(I, alpha = 50, time = 5, loop = CYBER_ROLL_TIME / 10)
	animate(alpha = 170, time = 5)

/mob/observer/cyberspace/proc/roll_back(datum/D, turf/T, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || QDELETED(D))
		return
	var/turf/now = D == src ? loc : shot_turf(D)
	if (!isturf(now) || now == T || now.z != T.z)
		return
	var/far = get_dist(now, T)
	if (!put_at(D, T))
		return
	shot_fx(now, T, S.hand_color, 2, 0, 1.6)
	for (var/mob/observer/cyberspace/R in onlookers(T) | src)
		R.cyber_ring(T, S.hand_color, 2, 4)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 35, frequency = 0.6))
	if (D == src)
		return
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		A.stagger(6)
	shot_hit(D, min(CYBER_ROLL_MAX, far * CYBER_ROLL_PER_TILE), FALSE, S.name, T)


#undef CYBER_ARMS_REACH
#undef CYBER_FIRE_TIME
#undef CYBER_FIRE_STEP
#undef CYBER_FIRE_BURN
#undef CYBER_FIRE_HEAT
#undef CYBER_FIRE_COLOR
#undef CYBER_SCORCH_REACH
#undef CYBER_SCORCH_HALF
#undef CYBER_SCORCH_PULSES
#undef CYBER_SCORCH_PACE
#undef CYBER_SCORCH_DAMAGE
#undef CYBER_BUCK_PELLETS
#undef CYBER_BUCK_DAMAGE
#undef CYBER_HALBERD_WINDUP
#undef CYBER_HALBERD_HALF
#undef CYBER_HALBERD_DAMAGE
#undef CYBER_SINK_MIN
#undef CYBER_SINK_VENT
#undef CYBER_SMG_MAG
#undef CYBER_SMG_BURST
#undef CYBER_SMG_DAMAGE
#undef CYBER_SMG_RELOAD
#undef CYBER_ROLL_TIME
#undef CYBER_ROLL_PER_TILE
#undef CYBER_ROLL_MAX


// ===========================================================================
// РАЗДЕЛ «deepdive»
// ===========================================================================
// ---------------------------------------------------------------------------
// ГЛУБИНА. Точка входа пропадает, и сам раннер из Сети уже не выйдет: его вытаскивает только другой человек.
// Как туда попадают:
//   * кончилось время связи (раньше просто выбрасывало);
//   * деку дожгли до конца или накрыла чистка: с шансом CYBER_DEEP_SLIP шнур лопается вместо выброса.
// Там:
//   * не работают ни выход, ни шнур, ни аварийный выход; перегрев и чистки калечат, но не выбрасывают;
//   * деке холодно: остывает вдвое быстрее; изредка рядом всплывает чужой код -- за этим ныряют нарочно, с напарником;
//   * мозг потихоньку сдаёт.
// Как вытащить:
//   * датаджеком или мультитулом в тело -- чисто, но не быстро;
//   * оторвать тело от кабеля (или разбить кресло) -- сразу, с травмой;
//   * в Сети: другой раннер встаёт рядом у СВОЕЙ точки входа и выходит -- ныряльщик уходит с ним.
// Просить о помощи -- чем есть: интеркомы, голос через динамики, другие раннеры. Тонет только живой человек:
// у ИИ, интеллектов, энграмм и консольщиков тела на том конце нет.
// ---------------------------------------------------------------------------
#define CYBER_DEEP_SLIP       25              // процент
#define CYBER_DEEP_GRACE      (3 MINUTES)
#define CYBER_DEEP_ROT        (40 SECONDS)    // столько стоит единица мозга после отсрочки
#define CYBER_DEEP_HURT_GAP   (6 SECONDS)     // не чаще этого калечит вместо выброса
#define CYBER_DEEP_FIND       (4 MINUTES)
#define CYBER_DEEP_FINDS      3
#define CYBER_DEEP_JACK       (8 SECONDS)
#define CYBER_DEEP_MULTITOOL  (25 SECONDS)
#define CYBER_DEEP_COLOR      "#5a7aff"

/mob/observer/cyberspace
	/// точки входа больше нет
	var/deep = FALSE
	var/next_rot = 0
	var/next_deep_hurt = 0
	var/next_find = 0
	var/finds_left = CYBER_DEEP_FINDS

/// Может ли этот раннер утонуть: нужно живое тело на том конце.
/mob/observer/cyberspace/proc/can_sink()
	return type == /mob/observer/cyberspace && !deep && !leaving && !remote && istype(body) && !QDELETED(body) && body.stat != DEAD && deck

/// Утопить. FALSE -- не вышло, пусть выбрасывает как обычно.
/mob/observer/cyberspace/proc/sink()
	if (!can_sink() || !link_ok())
		return FALSE
	deep = TRUE
	next_rot = world.time + CYBER_DEEP_GRACE
	next_find = world.time + CYBER_DEEP_FIND / 2
	session_end = world.time
	session_warned = TRUE
	net_lost_at = 0
	deck.heat = min(deck.heat, deck.max_heat * 0.5)
	var/turf/was = entry_turf
	entry_turf = null
	close_petals()
	for (var/mob/observer/cyberspace/R in onlookers(was) | src)
		R.ice_shards(was, 14, 40, CYBER_COLOR_ENTRY)
		R.cyber_ring(was, CYBER_COLOR_ENTRY, 4, 12)
	command_flash()
	cyber_shake(5, 14)
	lens_kick(3, 16)
	cyber_title("NO SURFACE", "", CYBER_DEEP_COLOR, 40)
	sound_to(src, cyber_tone('sound/effects/phasein.ogg', volume = 45, frequency = 0.4))
	to_chat(src, "<span style='color: [CYBER_DEEP_COLOR];'><b>The line goes slack.</b> Where the entry point was there is only floor. You cannot feel your hands, and nobody up there knows.</span>")
	if (body)
		body.visible_message(SPAN_WARNING("[body]'s breathing slows down, and the lights on their datajack go out one by one."))
	color = CYBER_DEEP_COLOR
	refresh_view(TRUE)
	cyber_log("lost their entry point: deep dive.", src)
	return TRUE

/// Сеть выбрасывает раннера. Утонувшему некуда: его калечит на месте.
/mob/observer/cyberspace/proc/web_kick(mode, reason, slippery = FALSE)
	if (leaving)
		return
	if (!deep && slippery && prob(CYBER_DEEP_SLIP) && sink())
		return
	if (!deep)
		jack_out(mode, reason)
		return
	if (deck)
		deck.heat = min(deck.heat, deck.max_heat * 0.6)
	if (world.time < next_deep_hurt)
		return
	next_deep_hurt = world.time + CYBER_DEEP_HURT_GAP
	if (deck && deck.integrity_percent() > 55)              // дотла не жжём: без деки его было бы не достать
		deck.take_internal_damage(rand(4, 9))
	body?.adjustBrainLoss(rand(2, 4))
	stun_to(world.time + 15)
	command_flash()
	cyber_shake(5, 10)
	sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
	to_chat(src, SPAN_DANGER("The Web tries to throw you out. There is nowhere to throw you."))

/// Вытащили.
/mob/observer/cyberspace/proc/surface(mob/by)
	if (!deep || leaving)
		return
	cyber_log("was pulled out of a deep dive[by ? " by [key_name(by)]" : ""].", src)
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && deep && mode != CYBER_EXIT_NORMAL && istype(body) && !QDELETED(body) && body.stat != DEAD)
		body.adjustBrainLoss(rand(10, 18))             // с такой глубины рывком не поднимают
		to_chat(body, SPAN_DANGER("You come up too fast."))
	return ..()

/mob/observer/cyberspace/body_holds()
	if (!deep)
		return ..()
	if (!body || QDELETED(body) || body.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "Your body has flatlined.")
		return FALSE
	var/obj/item/organ/internal/augment/active/cyberdeck/D = body.get_cyberdeck()
	if (D)
		deck = D
	else if (!sysop && (QDELETED(deck) || deck.owner != body))   // сломанная дека держит, вынутая -- нет
		jack_out(CYBER_EXIT_FORCED, "Your cyberdeck is gone.")
		return FALSE
	if (QDELETED(deck) || !link_ok())
		jack_out(CYBER_EXIT_FORCED, "Somebody tears you loose.")
		return FALSE
	last_damage = body.getBruteLoss() + body.getFireLoss()
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (!deep || leaving || QDELETED(src))
		return
	if (!ckey && !remote)                                  // игрок ушёл в другое тело
		jack_out(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")
		return
	deck.heat = max(0, deck.heat - 1)
	if (world.time >= next_rot)
		next_rot = world.time + CYBER_DEEP_ROT
		body.adjustBrainLoss(1)
		if (prob(30))
			to_chat(src, "<span style='color: [CYBER_DEEP_COLOR];'><i>[pick("What was the name of the ship?", "You try to remember which hand the cable is in.", "It is quiet here. It would be easy to stay.", "Somebody is breathing for you.", "You were going to ask somebody for something.")]</i></span>")
	if (finds_left && world.time >= next_find)
		next_find = world.time + CYBER_DEEP_FIND
		finds_left--
		for (var/turf/T in shuffle(orange(4, loc)))
			if (istype(T, /turf/simulated/floor) && web.can_enter(T) && !web.fortress_turfs[T])
				web.spawn_schematic(z, T)
				break

/mob/observer/cyberspace/status_lines()
	. = ..()
	if (deep && length(.))
		.[1] = "LINK  --:--"

/mob/observer/cyberspace/request_exit()
	if (deep && !leaving)
		to_chat(src, SPAN_WARNING("Up is not a direction here."))
		return
	// выходит один -- уходят все утонувшие, кто держится рядом. Рука должна быть человеческой.
	if (!leaving && istype(body) && at_entry(entry_turf))
		for (var/mob/observer/cyberspace/R in web.runners.Copy())
			if (R != src && R.deep && R.z == z && get_dist(src, R) <= 1)
				R.surface(src)
	return ..()

/// Переподключился клиент: интерфейс строится заново.
/mob/observer/cyberspace/Login()
	if (deep)
		teardown_view()
	return ..()


// ---------------------------------------------------------------------------
// С этой стороны
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_diver()
	RETURN_TYPE(/mob/observer/cyberspace)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.body == src && R.deep && !R.leaving)
			return R

/mob/living/carbon/human/examine(mob/user, distance)
	. = ..()
	if (distance <= 2 && cyber_diver())
		to_chat(user, SPAN_WARNING("One breath every ten seconds. The eyes are moving behind the lids, and the cable in the arm is cold."))

/// Поднять ныряльщика: TRUE -- это был он.
/mob/living/carbon/human/proc/cyber_haul(mob/living/user, obj/item/tool, time)
	var/mob/observer/cyberspace/R = cyber_diver()
	if (!R || user == src)
		return FALSE
	user.visible_message(
		SPAN_NOTICE("[user] holds \the [tool] to the port in [src]'s arm and starts reeling something in."),
		SPAN_NOTICE("You find the line in [src]'s arm. There is weight on it. You start to pull."))
	to_chat(R, "<span style='color: [CYBER_DEEP_COLOR];'><b>Something takes up the slack.</b></span>")
	if (!do_after(user, time, src))
		if (!QDELETED(R) && !R.leaving)
			to_chat(R, "<span style='color: [CYBER_DEEP_COLOR];'>The line goes slack again.</span>")
		return TRUE
	if (!QDELETED(R) && R.deep && !R.leaving)
		to_chat(user, SPAN_NOTICE("[src] takes a breath, a real one."))
		R.surface(user)
	return TRUE

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	var/mob/living/carbon/human/H = A
	if (istype(H) && H != user && !session && H.cyber_haul(user, src, CYBER_DEEP_JACK))
		return TRUE
	return ..()

/obj/item/device/multitool/resolve_attackby(atom/A, mob/living/user, click_params)
	var/mob/living/carbon/human/H = A
	if (istype(H) && H != user && H.cyber_haul(user, src, CYBER_DEEP_MULTITOOL))
		return TRUE
	return ..()


#undef CYBER_DEEP_SLIP
#undef CYBER_DEEP_GRACE
#undef CYBER_DEEP_ROT
#undef CYBER_DEEP_HURT_GAP
#undef CYBER_DEEP_FIND
#undef CYBER_DEEP_FINDS
#undef CYBER_DEEP_JACK
#undef CYBER_DEEP_MULTITOOL
#undef CYBER_DEEP_COLOR


// ===========================================================================
// РАЗДЕЛ «aicore»
// ===========================================================================
// ---------------------------------------------------------------------------
// МАШИНА ВНУТРИ ИИ. Ядро -- само по себе компьютер: настоящая NTOS на CYBER_CORE_POWER терафлопс.
//  * Открывается глифом CORE на орбите или командой "core": обычная рабочая среда, в ней же deckware и botctl.
//  * Считается ботом решётки (/datum/cyber_bot/core): собирает код и находки, расшифровывает, майнит, дерётся в raid,
//    следит вокруг ядра. Не изнашивается и не сгорает, но от ударов ИИ собой не закрывает.
//  * Снаружи её нет: ни узла, ни NID, ни в списке устройств NTNet. Взломать нечего. Гаснет вместе с ядром.
//  * Скрипты, которые ИИ собрал сам, садятся в решётку новыми гнёздами и появляются на орбите.
// ---------------------------------------------------------------------------
#define CYBER_CORE_POWER  640

/mob/living/silicon/ai
	var/obj/item/modular_computer/telescreen/preset/ai/core/cyber_console

/obj/item/modular_computer/telescreen/preset/ai/core
	name = "core logic"
	desc = "You have always been this."
	anchored = TRUE

/obj/item/modular_computer/telescreen/preset/ai/core/Initialize()
	. = ..()
	GLOB.cyber_handhelds -= src
	SetName("core logic")

/obj/item/modular_computer/telescreen/preset/ai/core/install_default_hardware()
	..()
	portable_drive = new /obj/item/stock_parts/computer/hard_drive/portable/cyber(src)
	portable_drive.SetName("core scratch space")

/obj/item/modular_computer/telescreen/preset/ai/core/install_default_programs()
	..()
	var/datum/extension/interactive/ntos/os = get_extension(src, /datum/extension/interactive/ntos)
	if (!os)
		return
	os.create_file(new /datum/computer_file/program/cyber_deckware)
	os.create_file(new /datum/computer_file/program/cyber_botctl)
	os.set_autorun("")

/obj/item/modular_computer/telescreen/preset/ai/core/proc/alive()
	var/mob/living/silicon/ai/A = loc
	return istype(A) && A.stat != DEAD && !A.self_shutdown && A.has_power()

/// Ток у неё тот же, что у ядра.
/obj/item/modular_computer/telescreen/preset/ai/core/apc_power(power_usage = 0)
	apc_powered = TRUE
	return alive()

/obj/item/modular_computer/telescreen/preset/ai/core/update_name()
	return

/// В NTNet она не представляется: ни netscan, ни ssh её не найдут.
/datum/ntnet/register(NID, datum/extension/interactive/ntos/os)
	if (istype(os?.holder, /obj/item/modular_computer/telescreen/preset/ai/core))
		return
	return ..()

/mob/living/silicon/ai/proc/cyber_core_computer()
	if (QDELETED(cyber_console))
		cyber_console = new (src)
	return cyber_console

/mob/living/silicon/ai/Destroy()
	QDEL_NULL(cyber_console)
	return ..()


// ---------------------------------------------------------------------------
// Как ИИ ею пользуется
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/mainframe
	name = "CORE"
	menu_only = FALSE
	desc = "The machine you are. It answers nobody else."
	heat = 0
	cooldown = 1 SECOND
	command = "core"
	usage = "core"
	hand = "hand_mainframe"
	hand_color = "#ff3048"
	aim = "self"
	source = {"/* CORE - not written. grown.
 *   say it, or touch it
 * 640 TFLOPS. nobody else has the address. there is no address.
 */
while (me) think();"}

/singleton/cyber_script/ai/mainframe/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, user.loc)

/singleton/cyber_script/ai/mainframe/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.loc)

/singleton/cyber_script/ai/mainframe/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null

/singleton/cyber_script/ai/mainframe/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/A = user
	if (!istype(A) || !A.core)
		return "CORE: ..."

/singleton/cyber_script/ai/mainframe/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/A = user
	cyber_open_ntos(A, A.core.cyber_core_computer())

/mob/observer/cyberspace/ai/begin_ai(mob/living/silicon/ai/A)
	. = ..()
	if (!.)
		return
	A.cyber_core_computer()
	A.cyber_lattice.cyber_seat(GET_SINGLETON(/singleton/cyber_script/ai/mainframe))

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return (O && core && O == core.cyber_console) || ..()

/mob/observer/cyberspace/ai/proc/cyber_data_disk(atom/host)
	return core?.cyber_console?.portable_drive

/datum/nano_module/program/cyber_deckware/get_deck(mob/living/carbon/human/H)
	var/mob/observer/cyberspace/ai/A = H
	if (!istype(A))
		return ..()
	return (A.core && !A.leaving && get_host() == A.core.cyber_console) ? A.deck : null


// ---------------------------------------------------------------------------
// Бот, которого нет
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ai
	var/datum/cyber_bot/core/core_bot
	/// собранное самим ИИ: идёт на орбиту
	var/list/grown = list()

/// В общий список не встаёт, поэтому чужие его не видят, не бьют и не переписывают.
/datum/cyber_bot/core/New(obj/T, obj/item/organ/internal/augment/active/cyberdeck/D)
	target = T
	deck = D

/datum/cyber_bot/core/power()
	var/obj/item/modular_computer/telescreen/preset/ai/core/C = target
	return (istype(C) && C.alive()) ? CYBER_CORE_POWER : 0

/datum/cyber_bot/core/wear(time)
	return

/datum/cyber_bot/core/struck(amount, mob/observer/cyberspace/by, weapon)
	return

/datum/cyber_bot/core/burn(mob/observer/cyberspace/by, how, recoil = TRUE)
	return

/datum/cyber_bot/core/turn_over(obj/item/organ/internal/augment/active/cyberdeck/D, mob/observer/cyberspace/by)
	return FALSE

/singleton/cyber_web/bots_of(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = ..()
	var/obj/item/organ/internal/augment/active/cyberdeck/ai/L = D
	if (!istype(L) || QDELETED(L))
		return
	var/mob/living/silicon/ai/A = L.loc
	if (!istype(A) || QDELETED(A.cyber_console))
		return
	if (QDELETED(L.core_bot) || L.core_bot.target != A.cyber_console)
		L.core_bot = new (A.cyber_console, L)
	. += L.core_bot

/obj/item/organ/internal/augment/active/cyberdeck/ai/Destroy()
	QDEL_NULL(core_bot)
	return ..()


// ---------------------------------------------------------------------------
// Решётка растёт
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ai/bot_denial(obj/O)
	if (istype(O, /obj/item/modular_computer/telescreen/preset/ai/core))
		return "That machine is you."
	return ..()

/// Примет ли дека новый скрипт: есть ли куда и не опечатана ли.
/obj/item/organ/internal/augment/active/cyberdeck/proc/takes_files()
	return !sealed

/obj/item/organ/internal/augment/active/cyberdeck/proc/spare_bay()
	return !sealed && scripts.Find(null)

/obj/item/organ/internal/augment/active/cyberdeck/ai/takes_files()
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/ai/spare_bay()
	return TRUE

/// Куда пишет сборка, если деку никто не носит.
/obj/item/organ/internal/augment/active/cyberdeck/proc/own_disk()
	return null

/obj/item/organ/internal/augment/active/cyberdeck/ai/own_disk()
	var/mob/living/silicon/ai/A = loc
	return istype(A) ? A.cyber_console?.portable_drive : null

/obj/item/organ/internal/augment/active/cyberdeck/ai/proc/cyber_seat(singleton/cyber_script/S)
	if (S in scripts)
		return
	var/slot = scripts.Find(null)
	if (slot)
		scripts[slot] = S
	else
		scripts += S
	script_bays = length(scripts)

/obj/item/organ/internal/augment/active/cyberdeck/ai/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S)
		return "The image is empty."
	if (S.stock_max)
		return ..()
	if (has_version(S))
		return "[S.name] is already part of you."
	if (!drive.remove_file(F))
		return "The image will not move."
	qdel(F)
	cyber_seat(S)
	grown += S
	return null

/mob/observer/cyberspace/ai/ring_entries()
	. = ..()
	var/obj/item/organ/internal/augment/active/cyberdeck/ai/L = deck
	if (!istype(L))
		return
	for (var/singleton/cyber_script/S in L.grown)
		if (!S.menu_only)
			. |= S
	. += GET_SINGLETON(/singleton/cyber_script/ai/mainframe)

#undef CYBER_CORE_POWER


// ===========================================================================
// РАЗДЕЛ «core002»
// ===========================================================================
// ---------------------------------------------------------------------------
// MORPHEUS 002. Дека, в которой вместо гнёзд под скрипты -- портативное ядро гиперинтеллекта: свой раннер в голове.
//  * Ядро играет призрак, который согласился (как у позитронного мозга). Никто не пришёл -- ядро спит, дека пустая.
//    Позвать ещё раз -- глагол "Wake the Core" у владельца.
//  * Дома оно сидит за глазами владельца (моб пассажира из «engram»): видит и слышит всё, что рядом, говорит только с ним.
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

#undef CYBER_CORE_COLOR
#undef CYBER_CORE_REACH
#undef CYBER_CORE_LEASH
#undef CYBER_CORE_REBUILD
#undef CYBER_CORE_CALL


// ===========================================================================
// РАЗДЕЛ «rubicon»
// ===========================================================================
// ---------------------------------------------------------------------------
// RUBICON, дека Фонда Кухулин. Гнёзда опечатаны, в них только PING, BREACH и обряд.
//
// PROPHET'S RITE выпускает одну из сетевых сущностей в настоящий мир, на пол под указанным местом, на CYBER_RITE_LIFE.
//  * Идёт она на человека с псионическим даром -- любого, включая самого раннера. Остальных не трогает, даже если бьют.
//  * Стены её не держат: потеряла из виду -- через CYBER_RITE_BLINK выходит из воздуха рядом с ним.
//  * Рядом с одарённым никого -- просто бродит. Отказа нет: раннер узнаёт это, только если сам посмотрит.
//  * Лежачих не добивает. Убить её можно обычным оружием.
// ---------------------------------------------------------------------------
#define CYBER_RITE_LIFE     (30 SECONDS)
#define CYBER_RITE_SCENT    20               // на каком расстоянии чует дар
#define CYBER_RITE_BLINK    (6 SECONDS)
#define CYBER_RITE_WARNING  (1 SECOND)
#define CYBER_RITE_REACH    9
#define CYBER_RITE_COLOR    "#b48aff"

/obj/item/organ/internal/augment/active/cyberdeck/rubicon
	name = "Rubicon cyberdeck"
	desc = "A cranial cyberdeck of the Cuchulain Foundation. The bays are sealed with lead, and the lead is stamped with a raven."
	sealed = TRUE
	script_bays = 3
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/rite)
	max_heat = 130

/singleton/cyber_script/rite
	name = "PROPHET'S RITE"
	maker = "Cuchulain Foundation"
	desc = "Lets one of them out. It will know whom it came for."
	heat = 70
	cooldown = 90 SECONDS
	command = "rite"
	usage = "rite"
	hand = "hand_rite"
	hand_color = CYBER_RITE_COLOR
	aim = "any"
	source = {"(c) Cuchulain Foundation. Not for copying, reading aloud or reading twice.
----------------
name(it);            // any name. it is used to being called wrong
open(floor);
it.seek(the_one_who_hears);
count(30);           // do not stop counting"}

/singleton/cyber_script/rite/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/rite/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, get_step(user, user.dir))

/singleton/cyber_script/rite/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = target
	if (!isturf(T) || T.z != user.z || get_dist(user, T) > CYBER_RITE_REACH)
		return "RITE: too far."
	if (T.density || !user.web.anomaly_turf_ok(T) || user.web.cut_off(T))
		return "RITE: there is no floor there to open."

/singleton/cyber_script/rite/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = target
	var/path = pick(cyber_wild_anomalies())
	for (var/mob/observer/cyberspace/R in user.onlookers(T) | user)
		R.cyber_ring(T, hand_color, 5, 14)
	playsound(T, 'sound/effects/phasein.ogg', 40, TRUE)
	T.visible_message(SPAN_WARNING("The floor goes grainy, like a bad picture."))
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_rite_arrive), T, path), 2 SECONDS)
	cyber_log("(PROPHET'S RITE) let an entity into the real world.", user, T)
	message_admins("[key_name_admin(user)] summoned a network entity with PROPHET'S RITE.", T)

/proc/cyber_rite_arrive(turf/T, path)
	if (!T || T.density)
		return
	new /mob/living/simple_animal/hostile/cyber_rite (T, path)


// ---------------------------------------------------------------------------
// Сущность во плоти
// ---------------------------------------------------------------------------
/obj/item/natural_weapon/cyber_rite
	name = "static"
	attack_verb = list("overwrote", "corrupted", "skipped through", "truncated")
	hitsound = 'sound/effects/sparks2.ogg'
	damtype = DAMAGE_BURN
	force = 11

/datum/ai_holder/simple_animal/melee/cyber_rite
	cooperative = FALSE
	can_flee = FALSE
	base_wander_delay = 2
	vision_range = 9
	lose_target_timeout = 2 SECONDS

/// Только те, у кого есть дар. Бьёт кто-то другой -- ей всё равно.
/datum/ai_holder/simple_animal/melee/cyber_rite/can_pursue(atom/movable/target)
	var/mob/living/carbon/human/H = target
	return istype(H) && H.psi && ..()

/datum/ai_holder/simple_animal/melee/cyber_rite/react_to_attack(atom/movable/attacker)
	return can_pursue(attacker) && ..()

/mob/living/simple_animal/hostile/cyber_rite
	name = "something"
	desc = "It has the wrong number of colours."
	icon = CYBER_ICON
	icon_state = "ent_polter"
	maxHealth = 130
	health = 130
	faction = "cyber_rite"
	natural_weapon = /obj/item/natural_weapon/cyber_rite
	ai_holder = /datum/ai_holder/simple_animal/melee/cyber_rite
	movement_cooldown = 2
	min_gas = null
	max_gas = null
	minbodytemp = 0
	maxbodytemp = 10000
	poison_resist = 1
	shock_resist = 1
	can_escape = TRUE
	meat_type = null
	meat_amount = 0
	bone_amount = 0
	skin_amount = 0
	response_help = "puts a hand through"
	response_disarm = "waves at"
	response_harm = "swings at"
	var/expire = 0
	var/next_blink = 0
	var/cry
	var/gone = FALSE

/mob/living/simple_animal/hostile/cyber_rite/Initialize(mapload, path)
	. = ..()
	var/datum/cyber_anomaly/A = path || /datum/cyber_anomaly/polter
	SetName(initial(A.name))
	real_name = name
	icon_state = initial(A.state)
	icon_living = icon_state
	icon_dead = icon_state
	color = initial(A.color)
	cry = initial(A.cry)
	alpha = 0
	animate(src, alpha = 230, time = 6)
	set_light(3, 0.7, color)
	expire = world.time + CYBER_RITE_LIFE
	next_blink = world.time + CYBER_RITE_BLINK
	visible_message(SPAN_DANGER("\The [src] climbs out of the floor."))
	if (cry)
		playsound(src, cry, 50, TRUE)
	addtimer(new Callback(src, PROC_REF(rite_tick)), 1 SECOND)

/mob/living/simple_animal/hostile/cyber_rite/proc/quarry()
	RETURN_TYPE(/mob/living/carbon/human)
	var/turf/here = get_turf(src)
	var/best = CYBER_RITE_SCENT + 1
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (!H.psi || H.stat || (H.status_flags & NOTARGET))
			continue
		var/turf/T = get_turf(H)
		if (T && here && T.z == here.z && get_dist(here, T) < best)
			best = get_dist(here, T)
			. = H

/mob/living/simple_animal/hostile/cyber_rite/proc/rite_tick()
	if (gone || QDELETED(src))
		return
	if (world.time >= expire)
		rite_end()
		return
	addtimer(new Callback(src, PROC_REF(rite_tick)), 1 SECOND)
	if (prob(25))
		cyber_sparks(src, 1)
	var/mob/living/carbon/human/H = quarry()
	if (!H || world.time < next_blink || get_dist(src, H) <= 2)
		return
	if (get_dist(src, H) <= 7 && can_see(src, H, 7))
		return
	next_blink = world.time + CYBER_RITE_BLINK
	var/list/spots = list()
	for (var/turf/simulated/floor/T in orange(2, get_turf(H)))
		if (!T.density && !T.contains_dense_objects() && can_see(H, T, 3))
			spots += T
	if (!length(spots))
		return
	var/turf/T = pick(spots)
	cyber_sparks(T, 2)
	T.visible_message(SPAN_WARNING("The air goes grainy."))
	addtimer(new Callback(src, PROC_REF(blink_to), T), CYBER_RITE_WARNING)

/mob/living/simple_animal/hostile/cyber_rite/proc/blink_to(turf/T)
	if (gone || QDELETED(src) || stat == DEAD)
		return
	cyber_sparks(src, 2)
	forceMove(T)
	playsound(src, 'sound/effects/phasein.ogg', 35, TRUE)

/mob/living/simple_animal/hostile/cyber_rite/proc/rite_end()
	if (gone)
		return
	gone = TRUE
	visible_message(SPAN_WARNING("\The [src] skips, repeats itself twice and is not there any more."))
	cyber_sparks(get_turf(src), 4)
	qdel(src)

/mob/living/simple_animal/hostile/cyber_rite/death(gibbed, deathmessage, show_dead_message)
	..(gibbed, "comes apart into squares.", show_dead_message)
	if (!gone)
		gone = TRUE
		cyber_sparks(get_turf(src), 4)
		QDEL_IN(src, 1)

/mob/living/simple_animal/hostile/cyber_rite/gib()
	rite_end()


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/item/device/augment_implanter/cyberdeck/rubicon
	augment = /obj/item/organ/internal/augment/active/cyberdeck/rubicon

#undef CYBER_RITE_LIFE
#undef CYBER_RITE_SCENT
#undef CYBER_RITE_BLINK
#undef CYBER_RITE_WARNING
#undef CYBER_RITE_REACH
#undef CYBER_RITE_COLOR


// ===========================================================================
// РАЗДЕЛ «hunters»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОХОТНИКИ: стражи крепостей, трассировщики, демоны Сети и военный летальный лёд.
// Устроены как NetWizard: у каждого свои приёмы, каждый приём виден заранее и у каждого есть ответ.
// Сделал несколько -- выдохся и стоит: тогда его и бить. Раненый дерётся злее. Одним касанием больше не убивают
// ни они, ни их: у охотника есть прочность (toughness), а попав сколько положено (hits_left), он уходит сам.
//
//  СТРАЖ         рывок по прямой (уйти с черты), вплотную -- удар вокруг себя (отойти). Раненый рвётся дважды подряд.
//  ТРАССИРОВЩИК  держится поодаль и светит лучом: три засечки -- тело раскрыто. Лёд между вами луч держит.
//  ДЕМОН         ныряет в пол и выходит там, где раннер стоял. Раненый раздваивается.
//  ЛЕТАЛЬНЫЙ ЛЁД три разрыва подряд по месту, где стоит раннер, или широкая полоса: она бьёт и по мозгу.
//
// Охотника видит только тот, за кем он пришёл. Новый охотник: cast() и, если надо, reach / keep.
// ---------------------------------------------------------------------------
#define CYBER_HUNTER_BREAK  5                // урон, который срывает замах
#define CYBER_HUNTER_PARRY  6

/datum/cyber_entity/sentry
	var/toughness = 12
	/// с какого расстояния бьёт и ближе какого сам не подходит
	var/reach = 6
	var/keep = 1
	/// приёмов до передышки, её длина и промежуток между приёмами
	var/max_mana = 3
	var/mana = 3
	var/rest = 22
	var/cast_gap = 12
	var/next_cast = 0
	var/tired_until = 0
	var/winding = FALSE
	var/spell_id = 0
	/// столько раз попадёт и уйдёт
	var/hits_left = 2

/datum/cyber_entity/sentry/proc/wounded()
	return wounds >= toughness / 2

/// Может ли ещё драться: замах могли сорвать, раннер -- уйти.
/datum/cyber_entity/sentry/proc/able()
	return !finished && !QDELETED(src) && !turned_until && !freed && spot && runner?.client && !runner.leaving && !runner.web_suspended && runner.z == spot.z

/datum/cyber_entity/sentry/proc/idle_pose()
	animate(body, transform = matrix(1.3, 0, 0, 0, 1.3, 7), alpha = 255, time = 8, loop = -1, easing = SINE_EASING)
	animate(transform = matrix(1.3, 0, 0, 0, 1.3, 4), time = 8, easing = SINE_EASING)

/// Один такт боя.
/datum/cyber_entity/sentry/proc/fight(turf/R)
	if (winding)
		return
	if (tired_until)
		if (world.time < tired_until)
			return
		tired_until = 0
		idle_pose()
	var/d = get_dist(spot, R)
	if (mana <= 0)
		mana = max_mana
		tire(rest)
		return
	if (world.time >= next_cast && d <= reach && runner.web.clear_shot(spot, R))
		mana--
		next_cast = world.time + cast_gap
		cast(R, d)
		return
	manoeuvre(R, d)

/datum/cyber_entity/sentry/proc/manoeuvre(turf/R, d)
	if (d > keep || !runner.web.clear_shot(spot, R))
		walk_to_turf(R)
	else if (d < keep)
		var/turf/back = get_step_away(spot, R)
		if (back && back != spot && (runner.web.can_enter(back) || runner.web.fortress_of(back)))
			glide(back)

/// Выдохся или оглушён.
/datum/cyber_entity/sentry/proc/tire(time)
	if (finished)
		return
	winding = FALSE
	spell_id++
	tired_until = max(tired_until, world.time + time)
	animate(body, transform = matrix(1.3, 0, 0, 0, 0.9, -4), alpha = 130, time = 2)
	if (runner?.client)
		sound_to(runner, cyber_tone('sound/weapons/smg_empty_alarm.ogg', volume = 20, frequency = 0.6))

/// Замах: тайлы загораются, через time -- удар.
/datum/cyber_entity/sentry/proc/wind(list/tiles, time, datum/callback/cb)
	winding = TRUE
	spell_id++
	if (length(tiles))
		runner.tile_warning(tiles, fortress ? fortress.color : CYBER_COLOR_PURGE, time)
	sound_to(runner, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(unwind), spell_id, cb), time)

/datum/cyber_entity/sentry/proc/unwind(id, datum/callback/cb)
	if (QDELETED(src) || !winding || id != spell_id)
		return
	winding = FALSE
	if (able())
		invoke_async(cb)
	else if (!finished)
		idle_pose()

/// Получил. TRUE -- срублен.
/datum/cyber_entity/sentry/proc/take(amount)
	if (finished)
		return TRUE
	wounds += amount
	if (wounds >= toughness)
		cut_down()
		return TRUE
	runner.spark_fx(spot, "#ffffff", 1.2)
	if (winding && amount >= CYBER_HUNTER_BREAK)
		tire(12)
	return FALSE

/// Прошёл ли удар. Отбитый возвращается в того, кто бил.
/datum/cyber_entity/sentry/proc/lands(turf/from)
	switch (runner.deflects(from || spot))
		if ("parry")
			runner.shot_fx(runner.loc, spot, "#ffffff", 2, 0, 2)
			if (!take(CYBER_HUNTER_PARRY))
				tire(16)
			return FALSE
		if ("aegis")
			return FALSE
	return TRUE

/// Урон раннеру. После него может не быть ни раннера, ни охотника: вызывать последним.
/datum/cyber_entity/sentry/proc/harm(heat, damage, title, exposure = 0)
	var/mob/observer/cyberspace/C = runner
	C.command_flash()
	C.purge_flash()
	sound_to(C, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
	if (--hits_left <= 0)
		fade()
	C.defense_burn(heat, damage, title, exposure)

/// Приём по тайлу R, до него d.
/datum/cyber_entity/sentry/proc/cast(turf/R, d)
	if (d <= 1)
		wind(range(1, spot), 7, new Callback(src, PROC_REF(stomp)))
		return
	var/list/line = runner.web.ray(spot, R, reach, 99)
	wind(line, 8, new Callback(src, PROC_REF(dash), line))

/datum/cyber_entity/sentry/proc/stomp()
	runner.cyber_ring(spot, fortress.color, 3, 5)
	if (get_dist(spot, runner) > 1 || !lands())
		return
	runner.stun_to(world.time + 3)
	harm(9, 2, "KEY CHECK", 6)

/// Летит до конца черты, сквозь всех.
/datum/cyber_entity/sentry/proc/dash(list/line)
	var/turf/start = spot
	var/turf/last
	var/caught = FALSE
	for (var/turf/T in line)
		if (!runner.web.can_enter(T) && !runner.web.fortress_of(T))
			break
		last = T
		if (runner.loc == T)
			caught = TRUE
	if (!last)
		tire(12)
		return
	glide(last)
	runner.shot_fx(start, last, fortress.color, 3, 0, 2)
	if (caught)
		if (lands(start))
			harm(12, 3, "KEY CHECK", 10)
		return
	if (wounded() && mana > 0)               // раненый бросается сразу ещё раз
		next_cast = world.time


// ---------------------------------------------------------------------------
// ТРАССИРОВЩИК: не бьёт. Три засечки -- местоположение ТЕЛА уходит инфотехнику
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/tracer
	toughness = 8
	reach = 8
	keep = 5
	cast_gap = 16
	rest = 26
	hits_left = 3
	var/slow_toggle = FALSE

/datum/cyber_entity/sentry/tracer/start()
	. = ..()
	if (!.)
		return
	body.color = "#e6bc46"
	body.icon_state = "tracer"
	expire = world.time + CYBER_SENTRY_LIFE * 2

/datum/cyber_entity/sentry/tracer/tick()
	slow_toggle = !slow_toggle
	if (slow_toggle && !finished && world.time <= expire)
		return   // ходит через тик
	return ..()

/datum/cyber_entity/sentry/tracer/cast(turf/R, d)
	var/list/line = runner.web.ray(spot, R, reach + 2)
	if (length(line))
		wind(line, 9, new Callback(src, PROC_REF(beam), line))

/datum/cyber_entity/sentry/tracer/proc/beam(list/line)
	runner.shot_fx(spot, line[length(line)], "#e6bc46", 3, 0, 1)
	if (!(runner.loc in line) || !lands())
		return
	hits_left--
	runner.cyber_ring(runner.loc, "#e6bc46", 1 + hits_left * 2, 6)
	runner.command_flash()
	if (hits_left > 0)
		runner.console_error("TRACE: [hits_left] of 3 coordinates missing.")
		runner.expose(8)
		return
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = matrix(3, 0, 0, 0, 3, 0), alpha = 0, time = 5)
	C.console_error("TRACE COMPLETE: your physical location was reported to the system operator.")
	sound_to(C, sound('sound/machines/sensors/newcontact.ogg', volume = 50))
	C.traced_until = world.time + 5 MINUTES
	C.expose(30)
	if (fortress)
		var/where = C.body ? cyber_area_name(C.body) : "unknown"
		fortress.warn_technicians("TRACE COMPLETE", "Tracer from the [lowertext(fortress.name)] caught a runner. Their BODY is in: [where] (jacked into the APC there).", TRUE)
	QDEL_IN(src, 6)


// ---------------------------------------------------------------------------
// ДЕМОН: ныряет и выходит под ногами. Одно попадание -- и Сеть на время отстаёт
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/daemon
	toughness = 10
	reach = 9
	cast_gap = 14
	hits_left = 1
	var/forked = FALSE

/datum/cyber_entity/sentry/daemon/cast(turf/R, d)
	wind(range(1, R), 10, new Callback(src, PROC_REF(emerge), R))
	runner.ice_shards(spot, 5, 16, fortress.color)
	animate(body, alpha = 0, transform = matrix(1.3, 0, 0, 0, 0.1, -10), time = 4)

/datum/cyber_entity/sentry/daemon/proc/emerge(turf/T)
	spot = T
	body.loc = T
	body.pixel_x = 0
	body.pixel_y = 0
	idle_pose()
	runner.cyber_ring(T, fortress.color, 4, 6)
	runner.ice_shards(T, 10, 30, fortress.color)
	sound_to(runner, sound('sound/effects/bamf.ogg', volume = 30))
	if (get_dist(T, runner) > 1 || !lands())
		return
	runner.stun_to(world.time + 5)
	runner.lose_notice(30)
	harm(14, 5, "PAGE FAULT", 0)

/datum/cyber_entity/sentry/daemon/take(amount)
	. = ..()
	if (. || forked || !wounded())
		return
	forked = TRUE
	var/datum/cyber_entity/sentry/daemon/W = new (runner)
	W.from = get_step_away(spot, runner) || spot
	W.forked = TRUE
	W.toughness = 5
	if (!W.start())
		qdel(W)
		return
	runner.sentries += W
	runner.cyber_float_text("FORK()", fortress.color)


// ---------------------------------------------------------------------------
// ЛЕТАЛЬНЫЙ ЛЁД: бьёт и по телу
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/killer
	toughness = 14
	reach = 9
	keep = 4
	max_mana = 4
	mana = 4
	cast_gap = 16
	rest = 24
	hits_left = 3

/datum/cyber_entity/sentry/killer/cast(turf/R, d)
	if (prob(wounded() ? 60 : 35))
		var/list/band = list()
		for (var/turf/T in runner.web.ray(spot, R, reach + 2))
			band |= T
			for (var/dir in GLOB.cardinal)
				var/turf/N = get_step(T, dir)
				if (N && N != spot)
					band |= N
		wind(band, 11, new Callback(src, PROC_REF(execute), band, R))
		return
	winding = TRUE
	spell_id++
	volley(3, spell_id)

/// Разрыв там, где раннер стоит сейчас; потом ещё.
/datum/cyber_entity/sentry/killer/proc/volley(left, id)
	if (QDELETED(src) || !winding || id != spell_id)
		return
	if (!able() || left <= 0)
		winding = FALSE
		return
	var/turf/T = get_turf(runner)
	var/list/cross = list(T)
	for (var/dir in GLOB.cardinal)
		cross += get_step(T, dir)
	runner.tile_warning(cross, CYBER_COLOR_MIL, 8)
	sound_to(runner, sound('sound/machines/quiet_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(blast), cross, T), 8)
	addtimer(new Callback(src, PROC_REF(volley), left - 1, id), 6)

/datum/cyber_entity/sentry/killer/proc/blast(list/cross, turf/T)
	if (!able())
		return
	runner.cyber_ring(T, CYBER_COLOR_MIL, 2, 4)
	runner.ice_shards(T, 5, 20, "#ff5a3a")
	if ((runner.loc in cross) && lands())
		harm(10, 3, "LICENSE CHECK", 0)

/datum/cyber_entity/sentry/killer/proc/execute(list/band, turf/R)
	for (var/side in list(-10, 0, 10))
		runner.shot_fx(spot, R, side ? CYBER_COLOR_MIL : "#ffffff", 2, side, 3)
	sound_to(runner, sound('sound/weapons/lasercannonfire.ogg', volume = 30))
	if (!(runner.loc in band) || !lands())
		return
	var/mob/living/carbon/human/H = runner.body
	if (istype(H))
		H.adjustBrainLoss(4)
	sound_to(runner, sound('sound/effects/screech.ogg', volume = 30))
	runner.console_error("LETHAL ICE: neural feedback. You taste blood.")
	harm(20, 6, "EXECUTION", 0)

#undef CYBER_HUNTER_BREAK
#undef CYBER_HUNTER_PARRY


// ===========================================================================
// РАЗДЕЛ «guardians»
// ===========================================================================
// ---------------------------------------------------------------------------
// СТОРОЖА ТЁМНОЙ СЕТИ. Живут у заброшенных дата-крепостей («den»), общие для всех раннеров. Своей стороны у них нет:
// бьют любого, кто в деке, и инфотехника тоже. Каждый приём виден заранее, у каждого есть ответ, после нескольких --
// передышка. Устроены по образцу NetWizard.
//
//  ESCROW    посредник. Монета забирает у раннера один готовый скрипт "на хранение"; пока держит чужое, бьётся
//            вполсилы больнее: урон по нему режется. Сбей замах или убей -- всё вернёт. УСЛОВИЯ: горит та половина
//            круга, где стоит раннер, -- перебегай на другую, мимо него.
//  CONTRACT  наёмник. Почти невидим, стреляет издалека по черте и тут же меняет место. Раненый ведёт двумя стволами:
//            второй -- туда, куда раннер бежит. Вплотную -- нож. Отстрелялся -- перезаряжается на виду.
//  RANSOM    замок. Шифрует пол: помеченные плитки становятся льдом. Цепь подтягивает к себе. Раненый ставит срок:
//            не сорвёшь уроном -- платят все, кого он видит.
//  ONION     хозяин крепости, сидит внутри. Три слоя; каждый надо снять отдельно, и каждый следующий злее. Его
//            выстрел идёт через два узла, и щит надо держать к последнему. Второй приём -- разрывы на опережение.
// Новый сторож: подтип guardian с cast(), потом -- в garrison у крепости.
// ---------------------------------------------------------------------------
#define CYBER_GUARD_LEASH   17               // дальше от ядра за раннером не ходят
#define CYBER_GUARD_MEMORY  (20 SECONDS)
#define CYBER_GUARD_PURGE   8                // сброс антивируса их только ранит
#define CYBER_ESCROW_HOLD   (30 SECONDS)
#define CYBER_RANSOM_LOCK   (8 SECONDS)
#define CYBER_RANSOM_DUE    40
#define CYBER_ONION_LAYER   20

/datum/cyber_anomaly
	/// приписана к месту: в счёт гуляющих по Сети не идёт
	var/garrison = FALSE

/// Сколько сущностей гуляет само по себе.
/singleton/cyber_web/proc/loose_anomalies()
	. = 0
	for (var/datum/cyber_anomaly/A in anomalies)
		if (!A.garrison)
			.++

/datum/cyber_anomaly/guardian
	wild = FALSE
	broods = 0
	bursts = FALSE
	garrison = TRUE
	cry = 'sound/effects/screech.ogg'
	var/greeting = ""
	var/datum/cyber_fortress/military/den/den
	var/turf/post
	var/mob/observer/cyberspace/grudge
	var/grudge_until = 0
	/// "\ref раннера" -> когда его снова можно поприветствовать
	var/list/greeted = list()
	/// вид между приёмами
	var/rest_state
	var/see = 9
	var/cast_range = 8
	var/pace = 6
	var/max_mana = 3
	var/mana = 3
	var/cast_gap = 16
	var/tired = 28
	var/next_cast = 0
	var/next_blink = 0
	var/spell_id = 0
	var/wind_hurt = 0
	/// столько урона за замах его срывает
	var/wind_break = 5

/datum/cyber_anomaly/guardian/settled()
	expire = INFINITY
	rest_state = state
	if (!post)
		post = spot
	next_cast = world.time + 1 SECOND
	addtimer(new Callback(src, PROC_REF(think)), rand(5, 15))

/datum/cyber_anomaly/guardian/Destroy()
	if (den)
		den.guardians -= src
		if (dead)
			den.garrison -= type
	den = null
	grudge = null
	post = null
	return ..()

/// Общий такт только следит за сроком и клеткой.
/datum/cyber_anomaly/guardian/tick()
	on_hold()

/datum/cyber_anomaly/guardian/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/guardian/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/guardian/provoke(mob/observer/cyberspace/R, called = FALSE)
	if (dead || !istype(R) || !fair(R))
		return
	if (grudge != R)
		greet(R)
	grudge = R
	grudge_until = world.time + CYBER_GUARD_MEMORY

/datum/cyber_anomaly/guardian/proc/greet(mob/observer/cyberspace/R)
	if (!greeting || R.z != spot.z || get_dist(R, spot) > 14 || greeted["\ref[R]"] > world.time)
		return
	greeted["\ref[R]"] = world.time + 1 MINUTE
	R.cyber_title(name, greeting, CYBER_COLOR_DARK, 18)
	R.cyber_ring(spot, CYBER_COLOR_DARK, 5, 8)
	sound_to(R, cyber_tone(cry, volume = 35, frequency = 0.7))

/datum/cyber_anomaly/guardian/proc/fair(mob/observer/cyberspace/R)
	return !QDELETED(R) && !R.leaving && R.client && R.deck && !R.web_suspended && !length(R.loading_fx) && isturf(R.loc)

/datum/cyber_anomaly/guardian/proc/reachable(mob/observer/cyberspace/R)
	return fair(R) && R.z == spot.z && get_dist(R, den ? den.core : spot) <= CYBER_GUARD_LEASH

/datum/cyber_anomaly/guardian/proc/choose(singleton/cyber_web/web)
	if (grudge && world.time < grudge_until && reachable(grudge))
		return grudge
	grudge = null
	var/best = see + 1
	for (var/mob/observer/cyberspace/R in web.runners)
		if (!reachable(R) || get_dist(R, spot) >= best || !web.clear_shot(spot, get_turf(R)))
			continue
		best = get_dist(R, spot)
		. = R
	if (.)
		provoke(.)

/datum/cyber_anomaly/guardian/proc/think()
	if (QDELETED(src) || dead || !spot)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/R = choose(web)
	addtimer(new Callback(src, PROC_REF(think)), R ? pace : 2 SECONDS)
	if (caged_until > world.time || winding || staggered_until > world.time)
		return
	if (!R)
		mana = max_mana
		if (post && post.z == spot.z && spot != post)
			sidle(web, get_dir(spot, post))
		return
	var/turf/T = get_turf(R)
	var/d = get_dist(spot, T)
	if (d <= see && web.clear_shot(spot, T))
		grudge_until = world.time + CYBER_GUARD_MEMORY
	else
		if (world.time < next_blink || !blink(web, T))
			sidle(web, get_dir(spot, T))
		return
	if (world.time >= next_cast)
		if (mana <= 0)
			exhale()
			return
		if (d <= cast_range)
			mana--
			next_cast = world.time + cast_gap
			cast(web, R, T, d)
			return
	if (d < keep_away && prob(60))
		sidle(web, get_dir(T, spot))
	else if (d > max(1, keep_away))
		sidle(web, get_dir(spot, T))
	else if (prob(40))
		sidle(web, turn(get_dir(spot, T), pick(90, -90)))

/datum/cyber_anomaly/guardian/proc/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	return

/// Выдохся: стоит и молчит.
/datum/cyber_anomaly/guardian/proc/exhale()
	mana = max_mana
	next_cast = world.time + tired + 6
	sound_near('sound/weapons/smg_empty_alarm.ogg', 25, 0.5)
	stagger(tired)

/// Переставиться. TRUE, если получилось.
/datum/cyber_anomaly/guardian/proc/blink(singleton/cyber_web/web, turf/T)
	return FALSE

/// Свободный тайл не ближе near и не дальше far от T, откуда его видно.
/datum/cyber_anomaly/guardian/proc/perch(singleton/cyber_web/web, turf/T, near, far)
	var/list/around = list()
	for (var/turf/N in range(far, T))
		if (get_dist(N, T) >= near)
			around += N
	for (var/i = 1 to 40)
		if (!length(around))
			return null
		var/turf/N = pick_n_take(around)
		if (web.anomaly_turf_ok(N) && !web.guards[N] && !web.ice_level(N) && !web.gate_shut(N) && web.clear_shot(N, T))
			return N


// --- замах и удар ---
/datum/cyber_anomaly/guardian/proc/wind(time, datum/callback/cb, new_state)
	winding = TRUE
	wind_hurt = 0
	spell_id++
	if (new_state)
		state = new_state
	redraw()
	addtimer(new Callback(src, PROC_REF(unwind), spell_id, cb), time)

/datum/cyber_anomaly/guardian/proc/unwind(id, datum/callback/cb)
	if (QDELETED(src) || dead || !winding || id != spell_id)
		return
	winding = FALSE
	state = rest_state
	redraw()
	if (caged_until <= world.time)
		invoke_async(cb)

/datum/cyber_anomaly/guardian/stagger(time)
	spell_id++
	state = rest_state
	return ..()

/datum/cyber_anomaly/guardian/proc/hit_by(before)
	if (dead || !winding)
		return
	wind_hurt += before - hp
	if (wind_hurt >= wind_break)
		stagger(24)

/datum/cyber_anomaly/guardian/hurt(amount, mob/observer/cyberspace/source)
	if (!source)
		amount = min(amount, CYBER_GUARD_PURGE)
	var/before = hp
	. = ..()
	hit_by(before)

/datum/cyber_anomaly/guardian/graze(amount, mob/observer/cyberspace/source)
	var/before = hp
	. = ..()
	hit_by(before)
	provoke(source)

/datum/cyber_anomaly/guardian/proc/sound_near(what, volume = 30, frequency = 1)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == spot.z && get_dist(V, spot) <= 14)
			sound_to(V, cyber_tone(what, volume = volume, frequency = frequency))

/datum/cyber_anomaly/guardian/proc/warn(list/tiles, col, time)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == spot.z && get_dist(V, spot) <= 18)
			V.tile_warning(tiles, col, time)

/datum/cyber_anomaly/guardian/proc/ring(turf/T, col, size, time = 7)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == T.z && get_dist(V, T) <= 16)
			V.cyber_ring(T, col, size, time)

/// Росчерк рисует любой раннер уровня: увидят его все, кто рядом.
/datum/cyber_anomaly/guardian/proc/beam(turf/from, turf/goal, col, time = 2)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners)
		if (V.z != spot.z)
			continue
		for (var/side in list(-3, 0, 3))
			V.shot_fx(from, goal, side ? col : "#ffffff", time, side, 2)
		return

/// Достать всех раннеров на тайлах. from -- откуда пришёл удар: для щитов.
/datum/cyber_anomaly/guardian/proc/smite(list/tiles, heat, damage, title, stun = 0, turf/from)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())
		if (dead || QDELETED(src) || !spot)
			return
		if (!fair(V) || !(V.loc in tiles) || answered(V, from || spot))
			continue
		if (stun)
			V.stun_to(world.time + stun)
		V.spark_fx(V.loc, color, 2)
		V.defense_burn(heat, damage, title, 0)

/// Разрыв 3x3 через time.
/datum/cyber_anomaly/guardian/proc/shellburst(turf/T, time, heat, damage, title)
	if (!T)
		return
	warn(range(1, T), "#ff5ad0", time)
	addtimer(new Callback(src, PROC_REF(burst_at), T, heat, damage, title), time)

/datum/cyber_anomaly/guardian/proc/burst_at(turf/T, heat, damage, title)
	if (QDELETED(src) || dead || !spot)
		return
	ring(T, "#ff5ad0", 4, 6)
	sound_near('sound/effects/bamf.ogg', 30)
	smite(range(1, T), heat, damage, title, 2, T)


// ---------------------------------------------------------------------------
// ESCROW
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/escrow
	name = "ESCROW"
	state = "ent_escrow"
	color = "#c9a23c"
	desc = "Neutral third party. Nobody has ever been refunded."
	greeting = "NEUTRAL THIRD PARTY"
	hp = 32
	max_hp = 32
	keep_away = 4
	max_mana = 4
	mana = 4
	/// что держит: list(раннер, ключ перезарядки)
	var/list/held = list()
	var/exhaling = FALSE

/datum/cyber_anomaly/guardian/escrow/Destroy()
	give_back()
	return ..()

/datum/cyber_anomaly/guardian/escrow/exhale()
	exhaling = TRUE
	..()
	exhaling = FALSE

/datum/cyber_anomaly/guardian/escrow/stagger(time)
	if (!exhaling)
		give_back()
	return ..()

/datum/cyber_anomaly/guardian/escrow/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 5 && prob(45))
		// та половина круга, где сейчас раннер
		var/dx = T.x - spot.x
		var/dy = T.y - spot.y
		var/list/pan = list()
		for (var/turf/N in range(5, spot))
			if (N != spot && (N.x - spot.x) * dx + (N.y - spot.y) * dy > 0 && !web.ice_level(N))
				pan += N
		warn(pan, "#ffb43a", 17)
		sound_near('sound/effects/EMPulse.ogg', 20, 0.8)
		wind(17, new Callback(src, PROC_REF(terms), pan))
		return
	var/sx = clamp(T.x - spot.x, -1, 1)
	var/sy = clamp(T.y - spot.y, -1, 1)
	for (var/off in list(-2, 0, 2))
		var/turf/G = locate(T.x - sy * off, T.y + sx * off, T.z)
		if (!G || G == spot)
			continue
		var/datum/cyber_shot/coin/C = new
		C.broker = src
		C.launch(spot, G)
	sound_near('sound/machines/ping.ogg', 25, 0.8)

/datum/cyber_anomaly/guardian/escrow/proc/terms(list/pan)
	ring(spot, "#ffb43a", 10, 6)
	sound_near('sound/effects/bamf.ogg', 35, 0.7)
	smite(pan, 18, 3, "TERMS OF SERVICE", 3)

/datum/cyber_anomaly/guardian/escrow/proc/hold(mob/observer/cyberspace/R)
	var/list/ready = list()
	for (var/singleton/cyber_script/S in R.deck.scripts)
		if (R.script_ready_at(S) <= world.time)
			ready += S
	if (!length(ready))
		return
	var/singleton/cyber_script/S = pick(ready)
	var/key = "[S.type]"
	R.cooldowns[key] = world.time + CYBER_ESCROW_HOLD
	held += list(list(R, key))
	armor = 0.6
	R.console_error("[S.name]: held in ESCROW.")
	sound_to(R, sound('sound/machines/buzz-sigh.ogg', volume = 30))

/datum/cyber_anomaly/guardian/escrow/proc/give_back()
	for (var/list/entry in held)
		var/mob/observer/cyberspace/R = entry[1]
		if (QDELETED(R) || R.leaving)
			continue
		R.cooldowns[entry[2]] = min(R.cooldowns[entry[2]], world.time)
		R.console_print("ESCROW: released.", CYBER_COLOR_LINKED)
	held.Cut()
	armor = 1

/datum/cyber_shot/coin
	pace = 2
	left = 11
	icon_from = CYBER_ICON
	state = "coin"
	color = "#c9a23c"
	size = 0.9
	var/datum/cyber_anomaly/guardian/escrow/broker

/datum/cyber_shot/coin/Destroy()
	broker = null
	return ..()

/datum/cyber_shot/coin/enter(turf/T, turf/old)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (QDELETED(broker) || broker.dead)
		qdel(src)
		return TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.loc != T || !broker.fair(R))
			continue
		if (!broker.answered(R, old))
			broker.hold(R)
			R.defense_burn(6, 1, "DEPOSIT", 0)
		qdel(src)
		return TRUE
	return FALSE


// ---------------------------------------------------------------------------
// CONTRACT
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/contract
	name = "CONTRACT"
	state = "ent_contract"
	color = "#b9c4c8"
	desc = "Paid in advance, by somebody who is not here any more."
	greeting = "NOTHING PERSONAL"
	hp = 24
	max_hp = 24
	see = 13
	cast_range = 13
	keep_away = 6
	cast_gap = 18
	tired = 34

/datum/cyber_anomaly/guardian/contract/proc/cloaked()
	return !winding && !dead && staggered_until <= world.time && caged_until <= world.time

/mob/observer/cyberspace/anomaly_image(datum/cyber_anomaly/A)
	. = ..()
	var/datum/cyber_anomaly/guardian/contract/C = A
	if (!istype(C) || !C.cloaked())
		return
	var/image/I = .
	if (!I)
		return
	I.overlays.Cut()                         // и подписи не видно
	animate(I, transform = matrix(1.4, 0, 0, 0, 1.4, 0), alpha = 38, time = 4)

/datum/cyber_anomaly/guardian/contract/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 2)
		warn(range(1, spot), "#ff2a2a", 7)
		wind(7, new Callback(src, PROC_REF(stab)))
		return
	var/list/lines = list(web.ray(spot, T, 15))
	if (hp <= max_hp / 2)
		var/turf/lead = T
		for (var/i = 1 to 3)
			lead = get_step(lead, R.dir) || lead
		if (lead != spot)
			lines += list(web.ray(spot, lead, 15))
	for (var/list/line in lines)
		if (length(line))
			warn(line, "#ff2a2a", 11)
	sound_near('sound/machines/quiet_double_beep.ogg', 35)
	wind(11, new Callback(src, PROC_REF(shoot), lines), "ent_contract_aim")

/datum/cyber_anomaly/guardian/contract/proc/shoot(list/lines)
	sound_near('sound/weapons/lasercannonfire.ogg', 35, 1.3)
	var/list/tiles = list()
	for (var/list/line in lines)
		if (!length(line))
			continue
		beam(spot, line[length(line)], "#ff2a2a")
		tiles |= line
	smite(tiles, 20, 4, "CONTRACT", 3)
	slip()

/datum/cyber_anomaly/guardian/contract/proc/stab()
	ring(spot, "#ff2a2a", 3, 4)
	smite(range(1, spot), 12, 4, "CONTRACT", 4)
	slip()

/// Сделал дело -- ушёл на другую точку.
/datum/cyber_anomaly/guardian/contract/proc/slip()
	if (dead || QDELETED(src) || !spot || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/R = choose(web)
	if (R)
		blink(web, get_turf(R))

/datum/cyber_anomaly/guardian/contract/blink(singleton/cyber_web/web, turf/T)
	next_blink = world.time + 30
	var/turf/N = perch(web, T, 5, 9)
	if (!N)
		return FALSE
	ring(spot, "#8a5a6a", 2, 5)
	hop_to(web, N, 2)
	redraw()
	return TRUE


// ---------------------------------------------------------------------------
// RANSOM
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/ransom
	name = "RANSOM"
	state = "ent_ransom"
	color = "#e0352a"
	desc = "All your files. It says please, in eleven languages."
	greeting = "YOUR FILES ARE SAFE WITH US"
	hp = 46
	max_hp = 46
	armor = 0.85
	pace = 9
	keep_away = 2
	wind_break = 7
	var/last_due = 0

/datum/cyber_anomaly/guardian/ransom/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (hp <= max_hp * 0.6 && world.time > last_due + 20 SECONDS)
		last_due = world.time
		ring(spot, "#ff3a2a", 12, CYBER_RANSOM_DUE)
		for (var/mob/observer/cyberspace/V in R.onlookers(spot))
			V.cyber_title("PAYMENT DUE", "4 SECONDS", "#ff3a2a", 20)
		sound_near('sound/machines/warning-buzzer.ogg', 35)
		wind(CYBER_RANSOM_DUE, new Callback(src, PROC_REF(collect)), "ent_ransom_due")
		return
	if (d > 2 && prob(50))
		var/list/line = web.ray(spot, T, 9)
		if (length(line))
			warn(line, "#c0c6d2", 9)
			wind(9, new Callback(src, PROC_REF(chain), line))
			return
	var/list/tiles = list(T)
	var/list/around = list()
	for (var/turf/N in orange(2, T))
		if (N != spot && web.can_enter(N))
			around += N
	for (var/i = 1 to 7)
		if (length(around))
			tiles += pick_n_take(around)
	warn(tiles, "#ff3a2a", 13)
	wind(13, new Callback(src, PROC_REF(encrypt), tiles))

/datum/cyber_anomaly/guardian/ransom/proc/encrypt(list/tiles)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	sound_near('sound/machines/BoltsDown.ogg', 40)
	smite(tiles, 14, 3, "ENCRYPTED", 3)
	for (var/turf/N in tiles)
		var/spare = FALSE                    // ничью точку входа не замуровываем
		for (var/mob/observer/cyberspace/V in web.runners)
			if (V.entry_turf && V.entry_turf.z == N.z && get_dist(V.entry_turf, N) <= 1)
				spare = TRUE
		if (!spare)
			web.raise_temp_ice(N, CYBER_RANSOM_LOCK)
	web.redraw_runners()

/datum/cyber_anomaly/guardian/ransom/proc/chain(list/line)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	beam(spot, line[length(line)], "#9aa0ac", 3)
	sound_near('sound/weapons/blade1.ogg', 35, 0.6)
	for (var/turf/N in line)
		for (var/mob/observer/cyberspace/V in web.runners.Copy())
			if (V.loc != N || !fair(V))
				continue
			if (answered(V))
				return
			for (var/i = 1 to 7)
				var/turf/next = get_step_towards(V, spot)
				if (!next || get_dist(V, spot) <= 1 || !web.can_enter(next))
					break
				V.shoved(next)
			V.refresh_view(TRUE)
			V.stun_to(world.time + 5)
			V.defense_burn(9, 2, "CHAIN", 0)
			return

/datum/cyber_anomaly/guardian/ransom/proc/collect()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	ring(spot, "#ffffff", 14, 8)
	sound_near('sound/effects/cascade.ogg', 40)
	var/list/seen = list()
	for (var/mob/observer/cyberspace/V in web.runners)
		if (fair(V) && V.z == spot.z && get_dist(V, spot) <= 12 && web.clear_shot(spot, get_turf(V)))
			seen |= V.loc
	smite(seen, 26, 6, "PAYMENT", 6)


// ---------------------------------------------------------------------------
// ONION: хозяин крепости
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/onion
	name = "ONION"
	state = "ent_onion_3"
	color = "#c0508a"
	desc = "Peel it. There is somebody underneath."
	greeting = "YOU WERE NOT INVITED"
	cry = 'sound/hallucinations/growl1.ogg'
	hp = CYBER_ONION_LAYER * 3
	max_hp = CYBER_ONION_LAYER * 3
	keep_away = 3
	max_mana = 4
	mana = 4
	tired = 30
	var/layer = 3
	var/peeling = 0

/// Слой по прочности: после сна крепости он остаётся снятым.
/datum/cyber_anomaly/guardian/onion/settled()
	..()
	set_layer()

/datum/cyber_anomaly/guardian/onion/proc/set_layer()
	layer = clamp(ceil(hp / CYBER_ONION_LAYER), 1, 3)
	rest_state = "ent_onion_[layer]"
	state = rest_state

/// Один удар больше одного слоя не снимет.
/datum/cyber_anomaly/guardian/onion/proc/layer_holds(amount, mob/observer/cyberspace/source)
	if (dead || peeling > world.time)
		return TRUE
	var/bottom = (layer - 1) * CYBER_ONION_LAYER
	if (layer == 1 || hp - soften(amount) * (caged_until > world.time ? 2 : 1) > bottom)
		return FALSE
	hp = bottom
	peel()
	provoke(source)
	return TRUE

/datum/cyber_anomaly/guardian/onion/hurt(amount, mob/observer/cyberspace/source)
	if (!source)
		amount = min(amount, CYBER_GUARD_PURGE)
	if (!layer_holds(amount, source))
		return ..()

/datum/cyber_anomaly/guardian/onion/graze(amount, mob/observer/cyberspace/source)
	if (!layer_holds(amount, source))
		return ..()

/// Слой сошёл: волна отбрасывает всех, кто рядом, и он сразу снова полон сил.
/datum/cyber_anomaly/guardian/onion/proc/peel()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	winding = FALSE
	spell_id++
	staggered_until = 0
	peeling = world.time + 14
	set_layer()
	mana = max_mana
	next_cast = world.time + 14
	ring(spot, CYBER_COLOR_DARK, 9, 8)
	ring(spot, "#ffffff", 5, 5)
	sound_near('sound/effects/Glassbr3.ogg', 45, 0.5)
	for (var/mob/observer/cyberspace/V in web.runners)
		if (V.z != spot.z || get_dist(V, spot) > 12)
			continue
		V.ice_shards(spot, 14, 44, "#b98cff")
		V.cyber_shake(4, 6)
		if (get_dist(V, spot) > 3 || !fair(V))
			continue
		for (var/i = 1 to 2)
			var/turf/N = get_step_away(V, spot)
			if (N && web.can_enter(N))
				V.shoved(N)
		V.refresh_view(TRUE)
	redraw()

/// За порог крепости не выходит, даже если лёд пробит.
/datum/cyber_anomaly/guardian/onion/hop_to(singleton/cyber_web/web, turf/N, time)
	if (den && !den.contains(N))
		return
	return ..()

/datum/cyber_anomaly/guardian/onion/blink(singleton/cyber_web/web, turf/T)
	if (den && !den.contains(T))             // из крепости не выходит
		return FALSE
	next_blink = world.time + 35
	var/turf/N = perch(web, T, 3, 5)
	if (!N || (den && !den.contains(N)))
		return FALSE
	ring(spot, CYBER_COLOR_DARK, 3, 5)
	hop_to(web, N, 1)
	ring(N, "#ffffff", 3, 5)
	return TRUE

/datum/cyber_anomaly/guardian/onion/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 1 && world.time >= next_blink)
		var/turf/old = spot
		if (blink(web, T))
			shellburst(old, 9, 12, 2, "EXIT NODE")
			return
	if (prob(layer == 3 ? 30 : 45))
		var/turf/lead = T
		for (var/i = 1 to 3)
			lead = get_step(lead, R.dir) || lead
		shellburst(T, 9, 13, 3, "EXIT NODE")
		shellburst(lead, 13, 13, 3, "EXIT NODE")
		if (layer == 1)
			shellburst(locate(T.x + rand(-3, 3), T.y + rand(-3, 3), T.z), 17, 13, 3, "EXIT NODE")
		next_cast = world.time + 20
		return
	// цепь узлов: выстрел выходит из последнего
	var/list/legs = list()
	var/list/tiles = list()
	for (var/n = 1 to 4 - layer)
		var/turf/first = perch(web, spot, 2, 4)
		var/turf/second = perch(web, T, 2, 4)
		if (!first || !second || !web.clear_shot(first, second))
			first = second
		if (!second)
			continue
		legs += list(list(spot, first), list(first, second), list(second, T))
		tiles |= getline(spot, first) + getline(first, second) + getline(second, T)
		ring(first, CYBER_COLOR_DARK, 2, 12)
		ring(second, CYBER_COLOR_DARK, 2, 12)
	if (!length(legs))
		next_cast = world.time + 5
		return
	tiles -= spot
	warn(tiles, CYBER_COLOR_DARK, 13)
	sound_near('sound/effects/phasein.ogg', 25, 1.4)
	wind(13, new Callback(src, PROC_REF(circuit), legs, tiles))

/datum/cyber_anomaly/guardian/onion/proc/circuit(list/legs, list/tiles)
	sound_near('sound/effects/bsd_zap_1.ogg', 35)
	var/turf/from
	for (var/list/leg in legs)
		if (leg[1] == leg[2])
			continue
		beam(leg[1], leg[2], CYBER_COLOR_DARK)
		from = leg[1]
	smite(tiles, 16, 4, "CIRCUIT", 3, from)

#undef CYBER_GUARD_LEASH
#undef CYBER_GUARD_MEMORY
#undef CYBER_GUARD_PURGE
#undef CYBER_ESCROW_HOLD
#undef CYBER_RANSOM_LOCK
#undef CYBER_RANSOM_DUE
#undef CYBER_ONION_LAYER


// ===========================================================================
// РАЗДЕЛ «den»
// ===========================================================================
// ---------------------------------------------------------------------------
// СЕТЬ РУИН. Её давно никто не чинил, и в ней живёт тёмная сеть («darkweb»). Карты, где появляются игроки, не трогаем.
//
//  ЗАБРОШЕННАЯ ДАТА-КРЕПОСТЬ (den). Одна на руину. Устроена как военный сегмент («milbase»): лёд по периметру,
//    минное поле над ядром, файлы. Но не стирается по времени, лёд крепче, зарядов больше, права на ошибку меньше, снаружи
//    ходят сторожа, а внутри сидит ONION («guardians»): пока он жив, ядро не отвечает.
//    СПИТ, пока на карте нет живых игроков: ни одного сторожа и ни одного такта. Ушли все -- засыпает снова, раны
//    сторожей остаются.
//    В хранилище -- снаряжение антагонистов: одна вещь из главных (псионический усилитель, Morpheus 002, Rubicon),
//    одно оружие и два аугмента.
//  МУСОР. Вся сеть руины в ловушках: мины, архивные бомбы, скиммеры, приманки, смола, чёрный лёд на полу, стенах
//    и шлюзах. Права инфотехника здесь ничего не значат.
//      ZIP BOMB   видна; подошёл на два тайла -- распаковывается. Бьёт всех, сторожей тоже.
//      SKIMMER    скрыт (PING проявит); списывает с деки один готовый скрипт на полминуты.
//      ПРИМАНКА   выглядит обрывком исходника, но PING о ней молчит. Тронул -- клетка из льда и бомба внутри.
// ---------------------------------------------------------------------------
#define CYBER_DEN_RADIUS     4
#define CYBER_DEN_KILLERS    3
#define CYBER_DEN_CHECK      5               // раз в столько тактов сущностей (по 2 с) ищем людей
#define CYBER_DEN_DOZE       (1 MINUTE)      // столько ждёт после ухода последнего
#define CYBER_TRAP_PER       14              // тайлов пола на ловушку
#define CYBER_TRAP_MIN       10
#define CYBER_TRAP_MAX       90
#define CYBER_SPIKE_PER      28              // тайлов пола на глыбу чёрного льда
#define CYBER_SPIKE_MAX      50
#define CYBER_ZIP_FUSE       13
#define CYBER_SKIM_TIME      (30 SECONDS)
#define CYBER_BAIT_CAGE      (12 SECONDS)

// ---------------------------------------------------------------------------
// Где выездные карты
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// группы уровней, которые занимает каждая выездная карта
	var/list/away_sites = list()
	var/list/dens = list()
	/// "z" -> TRUE: уровни с ловушками
	var/list/wild_z = list()
	/// главные вещи, которые уже где-то лежат
	var/list/dealt_prizes = list()
	var/den_beat = 0

/datum/map_template/ruin/away_site/load_new_z(no_changeturf = TRUE)
	var/first = world.maxz + 1
	. = ..()
	if (!.)
		return
	var/list/zs = list()
	for (var/z = first to world.maxz)
		zs += z
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.away_sites += list(zs)
	if (GAME_STATE >= RUNLEVEL_GAME)         // поставили посреди раунда: начало раунда её уже не подхватит
		addtimer(new Callback(web, TYPE_PROC_REF(/singleton/cyber_web, settle_site), zs), 2 SECONDS)

/hook/roundstart/proc/cyber_start_dens()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/delay = 20 SECONDS
	for (var/list/zs in web.away_sites)
		addtimer(new Callback(web, TYPE_PROC_REF(/singleton/cyber_web, settle_site), zs), delay)
		delay += 10 SECONDS
	return TRUE

/// Засорить сеть выездной карты и поставить в ней крепость.
/singleton/cyber_web/proc/settle_site(list/zs)
	set waitfor = FALSE
	var/list/floors = list()
	var/list/walls = list()
	var/list/doors = list()
	for (var/area/A in world)
		if (!A.apc || QDELETED(A.apc) || !(A.apc.z in zs))
			continue
		for (var/turf/T in A)
			if (locate(/obj/machinery/door/airlock) in T)
				doors += T
			else if (istype(T, /turf/simulated/wall))
				walls += T
			else if (istype(T, /turf/simulated/floor) && can_enter(T))
				floors += T
			CHECK_TICK
	if (length(floors) < 40)                 // сети здесь нет
		return
	for (var/z in zs)
		wild_z["[z]"] = TRUE
	place_den(zs, floors)
	litter(floors, walls, doors)

/// Найти крепости место: большую, не вышло -- поменьше.
/singleton/cyber_web/proc/place_den(list/zs, list/floors)
	for (var/list/try_it in list(list(CYBER_DEN_RADIUS, FALSE, 250), list(CYBER_DEN_RADIUS - 1, FALSE, 250), list(CYBER_DEN_RADIUS - 1, TRUE, 150)))
		for (var/i = 1 to try_it[3])
			var/turf/T = pick(floors)
			if (raise_den(T, zs, try_it[1], try_it[2]))
				return TRUE
			CHECK_TICK
	log_debug("CYBERSPACE: no room for a data fortress on z [jointext(zs, ", ")].")
	return FALSE

/singleton/cyber_web/proc/raise_den(turf/T, list/zs, radius = CYBER_DEN_RADIUS, force = FALSE)
	if (!force && ((locate(/obj/machinery/power/apc) in range(radius, T)) || istype(T.loc, /area/shuttle)))   // войти в Сеть сразу внутри нельзя
		return null
	var/list/site = milbase_site(T, force, radius)
	if (!site)
		return null
	var/datum/cyber_fortress/military/den/D = new
	D.zs = zs
	D.radius = radius
	D.setup(src, T, site)
	dens += D
	redraw_runners()
	cyber_log("An abandoned data fortress stands here.", null, T)
	return D


// ---------------------------------------------------------------------------
// Крепость
// ---------------------------------------------------------------------------
/datum/cyber_fortress/military/den
	name = "ABANDONED DATA FORTRESS"
	label = "NO OWNER"
	dept = "DARK"
	color = CYBER_COLOR_DARK
	faction = "DARK"
	ice = 5
	life = INFINITY
	traps = 4
	field_mines = 14
	field_strikes = 2
	var/list/zs = list()
	var/radius = CYBER_DEN_RADIUS
	var/awake = FALSE
	var/doze_at = 0
	/// кто ещё жив: тип -> прочность (0 -- цел)
	var/list/garrison
	/// они же, пока крепость не спит
	var/list/guardians = list()

/datum/cyber_fortress/military/den/New()
	..()
	garrison = initial_garrison()

/datum/cyber_fortress/military/den/proc/initial_garrison()
	return list(
		/datum/cyber_anomaly/guardian/onion = 0,
		/datum/cyber_anomaly/guardian/escrow = 0,
		/datum/cyber_anomaly/guardian/contract = 0,
		/datum/cyber_anomaly/guardian/ransom = 0)

/datum/cyber_fortress/military/den/deal_files(singleton/cyber_web/web)
	var/list/prizes = list()
	var/list/spare = list()
	var/list/arms = list()
	var/list/augments = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction != faction || !M.build_path)      // сам тип dark -- заготовка
			continue
		if (M.arms)
			arms[M] = M.weight
		else if (!M.prize)
			augments[M] = M.weight
		else if (M in web.dealt_prizes)
			spare[M] = M.weight
		else
			prizes[M] = M.weight
	var/singleton/cyber_mil_file/P = pickweight(length(prizes) ? prizes : spare)
	files += P
	web.dealt_prizes |= P
	files += pickweight(arms)
	for (var/i = 1 to 2)
		var/singleton/cyber_mil_file/M = pickweight(augments)
		augments -= M
		files += M

/datum/cyber_fortress/military/den/alarm(mob/observer/cyberspace/runner)
	if (collapsed || !runner)
		return
	for (var/datum/cyber_anomaly/guardian/G in guardians)
		G.provoke(runner)
	var/key = "\ref[runner]"
	if (alarmed[key] > world.time)
		return
	alarmed[key] = world.time + 40 SECONDS
	runner.console_error("[name]: somebody is still home.")
	sound_to(runner, sound('sound/effects/siren.ogg', volume = 25))
	runner.purge_flash()
	for (var/i = 1 to CYBER_DEN_KILLERS)
		runner.spawn_killer(src)

/datum/cyber_fortress/military/den/sealed_by()
	for (var/datum/cyber_anomaly/guardian/onion/O in guardians)
		if (!O.dead)
			return "The core does not answer. Something in here answers for it."

/// Себя крепость не стирает: поле раскладывается заново, а все сторожа, и убитые тоже, возвращаются.
/datum/cyber_fortress/military/den/lockout(mob/observer/cyberspace/runner)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	strikes = 0
	cells = null
	charges = null
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.petal_anchor == core)
			R.close_petals()
		if (R.z == core.z && get_dist(R, core) <= 14)
			R.cyber_title("LOCKOUT", "STARTING OVER", color)
			R.cyber_ring(core, color, 12, 14)
			sound_to(R, sound('sound/effects/cascade.ogg', volume = 35))
	garrison = initial_garrison()
	muster(web)
	alarmed -= "\ref[runner]"
	alarm(runner)
	runner.defense_burn(16, 4, "CHARGE", 0)

/datum/cyber_fortress/military/den/collapse(reason, backlash = TRUE)
	if (collapsed)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.dens -= src
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		G.vanish()
	return ..()

/datum/cyber_fortress/military/den/proc/wake(singleton/cyber_web/web)
	if (awake || collapsed)
		return
	awake = TRUE
	muster(web)

/// Вывести всех, кто в списке живых, но ещё не стоит на месте.
/datum/cyber_fortress/military/den/proc/muster(singleton/cyber_web/web)
	var/list/missing = garrison.Copy()
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		if (G.dead)                          // ещё гаснет: чтобы не вычеркнул нового
			guardians -= G
			G.den = null
		else
			missing -= G.type
	for (var/path in missing)
		var/turf/T = post_for(web, path)
		if (!T)
			continue
		var/datum/cyber_anomaly/guardian/G = web.spawn_anomaly(path, T, TRUE)
		if (!G)
			continue
		G.den = src
		guardians += G
		if (garrison[path])
			G.hp = garrison[path]
			var/datum/cyber_anomaly/guardian/onion/O = G
			if (istype(O))
				O.set_layer()

/datum/cyber_fortress/military/den/proc/doze()
	awake = FALSE
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		if (!G.dead)
			garrison[G.type] = G.hp
			qdel(G)

/// Хозяин -- внутри, остальные -- вокруг.
/datum/cyber_fortress/military/den/proc/post_for(singleton/cyber_web/web, path)
	var/list/spots = list()
	var/inside = ispath(path, /datum/cyber_anomaly/guardian/onion)
	for (var/turf/T in range(radius + 5, core))
		if (inside ? (!interior[T] || T == core) : get_dist(T, core) < radius + 2)
			continue
		if (web.anomaly_turf_ok(T) && web.can_enter(T) && !web.guards[T])
			spots += T
	return length(spots) ? pick(spots) : null

/datum/cyber_fortress/military/den/proc/den_tick(singleton/cyber_web/web, list/peopled)
	if (world.time >= expire)
		collapse("nothing left to guard.")
		return
	if (!peopled)
		return
	for (var/z in zs)
		if (peopled["[z]"])
			doze_at = world.time + CYBER_DEN_DOZE
			wake(web)
			return
	if (awake && world.time >= doze_at)
		doze()

/// "z" -> TRUE: где сейчас есть живые игроки. Раннер -- там, где его тело.
/singleton/cyber_web/proc/peopled_levels()
	. = list()
	for (var/mob/living/M in GLOB.living_players)
		if (M.client && M.stat != DEAD)
			.["[get_z(M)]"] = TRUE
	for (var/mob/observer/cyberspace/R in runners)
		.["[R.z]"] = TRUE
		if (R.body)
			.["[get_z(R.body)]"] = TRUE

/singleton/cyber_web/anomaly_tick()
	. = ..()
	if (!length(dens))
		return
	var/list/peopled
	if (++den_beat >= CYBER_DEN_CHECK)
		den_beat = 0
		peopled = peopled_levels()
	for (var/datum/cyber_fortress/military/den/D in dens.Copy())
		D.den_tick(src, peopled)


// ---------------------------------------------------------------------------
// Что лежит в хранилище
// ---------------------------------------------------------------------------
/singleton/cyber_mil_file
	/// главная вещь заброшенной крепости: такая там ровно одна
	var/prize = FALSE
	/// оружие: тоже ровно одно
	var/arms = FALSE

/singleton/cyber_mil_file/dark
	faction = "DARK"

/singleton/cyber_mil_file/dark/psi_amp
	name = "Psionic amplifier"
	build_path = /obj/item/clothing/head/helmet/space/psi_amp/lesser
	materials = list(MATERIAL_STEEL = 10000, MATERIAL_SILVER = 6000, MATERIAL_DIAMOND = 5000, MATERIAL_PHORON = 6000)
	prize = TRUE

/singleton/cyber_mil_file/dark/core002
	name = "Morpheus 002 cyberdeck"
	build_path = /obj/item/device/augment_implanter/cyberdeck/core002
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 6000, MATERIAL_GOLD = 8000, MATERIAL_DIAMOND = 5000)
	prize = TRUE

/singleton/cyber_mil_file/dark/rubicon
	name = "Rubicon cyberdeck"
	build_path = /obj/item/device/augment_implanter/cyberdeck/rubicon
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 6000, MATERIAL_SILVER = 8000, MATERIAL_PHORON = 5000)
	prize = TRUE

/singleton/cyber_mil_file/dark/energy_sword
	name = "Energy sword"
	build_path = /obj/item/melee/energy/sword
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GOLD = 3000, MATERIAL_DIAMOND = 4000, MATERIAL_PHORON = 2000)
	arms = TRUE

/singleton/cyber_mil_file/dark/crossbow
	name = "Energy crossbow"
	build_path = /obj/item/gun/energy/crossbow
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 4000, MATERIAL_URANIUM = 2000)
	arms = TRUE

/singleton/cyber_mil_file/dark/nuclear_gun
	name = "Self-charging energy gun"
	build_path = /obj/item/gun/energy/gun/nuclear
	materials = list(MATERIAL_STEEL = 14000, MATERIAL_GLASS = 3000, MATERIAL_GOLD = 4000, MATERIAL_URANIUM = 6000)
	arms = TRUE
	weight = 7

/singleton/cyber_mil_file/dark/incendiary
	name = "Incendiary laser"
	build_path = /obj/item/gun/energy/incendiary_laser
	materials = list(MATERIAL_STEEL = 12000, MATERIAL_GLASS = 4000, MATERIAL_DIAMOND = 2000, MATERIAL_PHORON = 5000)
	arms = TRUE
	weight = 7

/singleton/cyber_mil_file/dark/flechette
	name = "Flechette gauss gun"
	build_path = /obj/item/gun/magnetic/railgun/flechette
	materials = list(MATERIAL_STEEL = 20000, MATERIAL_PLASTEEL = 6000, MATERIAL_SILVER = 5000, MATERIAL_DIAMOND = 4000)
	arms = TRUE
	weight = 4

/singleton/cyber_mil_file/dark/wrist_blade
	name = "Wrist blade CBM"
	build_path = /obj/item/device/augment_implanter/wrist_blade
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_SILVER = 2000, MATERIAL_DIAMOND = 1000)

/singleton/cyber_mil_file/dark/shotgun
	name = "Pop-out shotgun CBM"
	build_path = /obj/item/device/augment_implanter/popout_shotgun
	materials = list(MATERIAL_STEEL = 9000, MATERIAL_PLASTEEL = 2000, MATERIAL_SILVER = 1500)
	weight = 7

/singleton/cyber_mil_file/dark/powerfist
	name = "Concealed powerfist CBM"
	build_path = /obj/item/device/augment_implanter/powerfist
	materials = list(MATERIAL_STEEL = 10000, MATERIAL_PLASTEEL = 3000, MATERIAL_GOLD = 1500)
	weight = 7

/singleton/cyber_mil_file/dark/knuckles
	name = "Cyberknuckles CBM"
	build_path = /obj/item/device/augment_implanter/knuckles
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_SILVER = 1000)

/singleton/cyber_mil_file/dark/binoculars
	name = "Adaptive binoculars CBM"
	build_path = /obj/item/device/augment_implanter/adaptive_binoculars
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 1000)

/singleton/cyber_mil_file/dark/air_system
	name = "Internal air system CBM"
	build_path = /obj/item/device/augment_implanter/internal_air_system
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1000)


// ---------------------------------------------------------------------------
// Мусор
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/litter(list/floors, list/walls, list/doors)
	var/list/free = list()
	for (var/turf/T in floors)
		// у APC входят в Сеть: первые шаги должны быть чистыми
		if (!guards[T] && !fortress_turfs[T] && !(locate(/obj/machinery/power/apc) in range(2, T)))
			free += T
		CHECK_TICK
	var/static/list/kinds = list(
		/datum/cyber_defense/mine = 38,
		/datum/cyber_defense/zip = 24,
		/datum/cyber_defense/skimmer = 16,
		/datum/cyber_defense/tar = 12,
		/datum/cyber_defense/bait = 10)
	for (var/i = 1 to clamp(round(length(free) / CYBER_TRAP_PER), CYBER_TRAP_MIN, CYBER_TRAP_MAX))
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		var/path = pickweight(kinds)
		add_defense(path, T)
		if (ispath(path, /datum/cyber_defense/tar))
			for (var/turf/N in orange(1, T))
				if ((N in free) && prob(70))
					add_defense(path, N)
					free -= N
		CHECK_TICK
	// глыбы: стоят особняком, поэтому дороги не перекрывают
	for (var/i = 1 to min(round(length(free) / CYBER_SPIKE_PER), CYBER_SPIKE_MAX))
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		var/alone = !defenses[T] && ice_fits(T)
		for (var/turf/N in orange(1, T))
			if (!can_enter(N) || guards[N])
				alone = FALSE
				break
		if (alone)
			guards[T] = 3
		CHECK_TICK
	for (var/turf/T in walls)
		if (!guards[T] && prob(30))
			guards[T] = 3
	for (var/turf/T in doors)
		if (!guards[T] && !fortress_turfs[T] && prob(12) && !(locate(/obj/machinery/power/apc) in range(3, T)))
			guards[T] = 3
	view_rev++

/// Раннер оказался в двух тайлах.
/datum/cyber_defense/proc/approached(mob/observer/cyberspace/C)
	return

/// Щелчок вплотную. TRUE -- больше щелчок никому не нужен.
/datum/cyber_defense/proc/touched(mob/observer/cyberspace/C)
	return FALSE

// --- ZIP BOMB ---
/datum/cyber_defense/zip
	name = "zip bomb"
	kind = "zip"
	var/armed = FALSE

/datum/cyber_defense/zip/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "trap_bomb")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = "#c9772c"
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
	return I

/datum/cyber_defense/zip/stepped(mob/observer/cyberspace/C)
	approached(C)

/datum/cyber_defense/zip/approached(mob/observer/cyberspace/C)
	if (armed || !spot)
		return
	armed = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z != spot.z || get_dist(R, spot) > 14)
			continue
		R.tile_warning(range(2, spot), "#c9772c", CYBER_ZIP_FUSE)
		sound_to(R, sound('sound/machines/defib_charge.ogg', volume = 30))
		var/image/I = R.shown_defenses[src]
		if (I)
			animate(I, transform = matrix(1.8, 0, 0, 0, 1.8, 0), color = "#ffffff", time = CYBER_ZIP_FUSE)
	addtimer(new Callback(src, PROC_REF(unpack)), CYBER_ZIP_FUSE)

/datum/cyber_defense/zip/proc/unpack()
	if (QDELETED(src) || !spot)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = spot
	qdel(src)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.mine_blast_fx(T)
		if (R.z == T.z && get_dist(R, T) <= 12)
			sound_to(R, cyber_tone('sound/effects/Explosion1.ogg', volume = 35, frequency = 1.3))
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (!A.dead && A.spot && A.spot.z == T.z && get_dist(A.spot, T) <= 2)
			A.hurt(8 / A.armor)
	// содержимое липнет к полу
	for (var/turf/N in range(1, T))
		if (web.can_enter(N) && prob(60))
			web.add_defense(/datum/cyber_defense/tar, N, null, null, 20 SECONDS)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!R.leaving && !R.web_suspended && !length(R.loading_fx) && R.z == T.z && get_dist(R, T) <= 2 && !R.deflects(T))
			R.stun_to(world.time + 4)
			R.defense_burn(get_dist(R, T) ? 16 : 24, 5, "ZIP BOMB", 8)
		if (!QDELETED(R) && !R.leaving)
			R.refresh_view(TRUE)

// --- SKIMMER ---
/datum/cyber_defense/skimmer
	name = "skimmer"
	kind = "skimmer"
	hidden = TRUE

/datum/cyber_defense/skimmer/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "mine")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = "#5ad0ff"
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(1, 0, 0, 0, 0.35, 0)
	return I

/datum/cyber_defense/skimmer/stepped(mob/observer/cyberspace/C)
	qdel(src)
	C.command_flash()
	sound_to(C, sound('sound/machines/buzz-two.ogg', volume = 35))
	var/list/ready = list()
	for (var/singleton/cyber_script/S in C.deck?.scripts)
		if (C.script_ready_at(S) <= world.time)
			ready += S
	if (length(ready))
		var/singleton/cyber_script/S = pick(ready)
		C.cooldowns["[S.type]"] = world.time + CYBER_SKIM_TIME
		C.console_error("SKIMMER: [S.name] has been charged to this deck.")
	C.defense_burn(8, 1, "SKIMMER", 6)

// --- ПРИМАНКА ---
/datum/cyber_defense/bait
	name = "bait"
	kind = "bait"

/datum/cyber_defense/bait/make_image(mob/observer/cyberspace/C)
	return C.schematic_image(spot)

/datum/cyber_defense/bait/stepped(mob/observer/cyberspace/C)
	snap(C)

/datum/cyber_defense/bait/touched(mob/observer/cyberspace/C)
	snap(C)
	return TRUE

/datum/cyber_defense/bait/proc/snap(mob/observer/cyberspace/C)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = spot
	qdel(src)
	for (var/turf/N in range(4, T))
		if (get_dist(N, T) == 4)
			web.raise_temp_ice(N, CYBER_BAIT_CAGE)
	var/datum/cyber_defense/zip/Z = web.add_defense(/datum/cyber_defense/zip, T)
	Z?.approached(C)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z == T.z && get_dist(R, T) <= 14)
			sound_to(R, sound('sound/machines/BoltsDown.ogg', volume = 45))
			R.refresh_view(TRUE)
	C.console_error("404: THERE WAS NEVER ANYTHING HERE.")
	C.expose(10)

/// Всё, что шевелится рядом с раннером на выездной карте.
/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src) || !web.wild_z["[z]"])
		return
	for (var/turf/T in range(2, src))
		var/datum/cyber_defense/D = web.defenses[T]
		D?.approached(src)

#undef CYBER_DEN_RADIUS
#undef CYBER_DEN_KILLERS
#undef CYBER_DEN_CHECK
#undef CYBER_DEN_DOZE
#undef CYBER_TRAP_PER
#undef CYBER_TRAP_MIN
#undef CYBER_TRAP_MAX
#undef CYBER_SPIKE_PER
#undef CYBER_SPIKE_MAX
#undef CYBER_ZIP_FUSE
#undef CYBER_SKIM_TIME
#undef CYBER_BAIT_CAGE


// ===========================================================================
// РАЗДЕЛ «darkweb»
// ===========================================================================
// ---------------------------------------------------------------------------
// ТЁМНАЯ СЕТЬ РУИН. Только там, где игроки не появляются: обжитые корабли и колонии живут в обычной Сети.
//
//  ВИД. Пол почти чёрный, вместо названий отсеков -- обрывки чужих объявлений и сырой памяти. Из темноты смотрят:
//    подойдёшь -- отвернутся.
//  СКРЫТЫЕ СЕРВИСЫ. Стоят на полу, подписаны только адресом. Что это, узнаёшь, открыв (щелчок вплотную).
//      РЫНОК     торгует за монеты («botwar») и скупает файлы из кэша деки. Купить напрямую дешевле, но могут кинуть:
//                рынок закрывается и оставляет вместо себя бомбу. Через ESCROW -- в полтора раза дороже и честно, пока
//                в здешней крепости жив сам ESCROW («guardians»).
//      ТАЙНИК    один файл, общий для всех тайников всех руин. Положенное может забрать другой раннер -- или неизвестно кто.
//      УТЕЧКА    чужая запись в обмен на свою: паспортные данные и счёт с PIN. По одной на человека.
//      ЗАКАЗЫ    имя любого, кто уже бывал в Сети. Заплати -- и за ним придёт CONTRACT, где бы он ни вошёл.
//      УЗЕЛ      луковая цепочка: каждый узел бросает в следующий, назад дороги нет, но по кругу вернёшься.
//      ПОДСТАВА  выглядит любым из них. В настоящем адресе цифры только от 2 до 7; здесь затесалась чужая.
// ---------------------------------------------------------------------------
#define CYBER_SVC_GAP        6               // тайлов между сервисами
#define CYBER_SCAM_CHANCE    30
#define CYBER_PRICE_CODE     40
#define CYBER_PRICE_PASS     20
#define CYBER_PRICE_GEAR     120
#define CYBER_PRICE_HIT      30
#define CYBER_HIT_TIME       (3 MINUTES)
#define CYBER_MENU_MAX       8

/singleton/cyber_web
	/// файл, который сейчас лежит во всех тайниках
	var/datum/drop_item
	var/drop_stocked = FALSE
	/// weakref тела -> имя: кто бывал в Сети за раунд
	var/list/handles = list()
	/// weakref тела -> FALSE (ждёт жертву) или сам исполнитель
	var/list/contracts = list()
	/// weakref тел, чьи записи уже в утечке
	var/list/leaked = list()

/// Появляются ли на этих уровнях игроки.
/singleton/cyber_web/proc/site_inhabited(list/zs)
	for (var/datum/submap/S in SSmapping.submaps)
		if (S.associated_z && length(GetConnectedZlevels(S.associated_z) & zs))
			return TRUE
	return FALSE

/singleton/cyber_web/settle_site(list/zs)
	set waitfor = FALSE
	if (!site_inhabited(zs))
		..()

/singleton/cyber_web/proc/is_dark(turf/T)
	return T && wild_z["[T.z]"]


// ---------------------------------------------------------------------------
// Вид
// ---------------------------------------------------------------------------
/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (!. && is_dark(T) && !proxied_areas[T.loc])
		return (cyber_hash(T, 41) % 5) ? "#33243f" : "#43203a"

/singleton/cyber_decor/tag/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return !web.is_dark(T) && ..()

/singleton/cyber_decor/pillar/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return !web.is_dark(T) && ..()

/singleton/cyber_decor/dark
	color = "#8a6a90"
	alpha = 150
	/// гаснет, когда подходят
	var/shy = FALSE

/singleton/cyber_decor/dark/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.is_dark(T) && !web.defenses[T]

/singleton/cyber_decor/dark/eye
	state = "dark_eye"
	chance = 16
	salt = 43
	order = 7
	shy = TRUE

/singleton/cyber_decor/dark/man
	state = "dark_man"
	color = "#b0a8a0"
	chance = 5
	salt = 47
	order = 6
	alpha = 120
	shy = TRUE

/singleton/cyber_decor/dark/text
	state = ""
	color = "#7a5a72"
	chance = 1001                  // по сетке
	salt = 53
	order = 4

/singleton/cyber_decor/dark/text/applies(turf/T, area/A)
	return (T.x % 8) == 0 && (T.y % 5) == 0 && ..()

/singleton/cyber_decor/dark/text/make(turf/T, area/A)
	var/static/list/lines = list(
		"NO LOGS. NO NAMES. NO REFUNDS.",
		"vendor last seen: 1904 days ago",
		"mirror 3 of 9 - unreachable",
		"FULLZ / fresh / bulk discount",
		"is anyone still reading this",
		"PGP BLOCK TRUNCATED",
		"escrow only. do not ask.",
		"they know which node you came from",
		"looking for: a key that fits",
		"[CYBER_SCAM_CHANCE]% of reviews are written by the dead",
		"circuit broken, rebuilding",
		"thread locked by nobody",
		"do not open the last one",
		"selling my seat. not returning.")
	var/n = cyber_hash(T, 59)
	var/text = (n % 3) ? lines[1 + n % length(lines)] : uppertext(copytext(md5("[T.x]/[T.y]/[T.z]"), 1, 21))
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 192
	I.maptext_height = 16
	I.maptext_x = -64
	I.maptext_y = 10
	I.maptext = cyber_mt(text, color, 6)
	return I

/// Те, кто смотрит, гаснут в трёх тайлах.
/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src) || !client || !web.is_dark(loc))
		return
	for (var/turf/T in range(3, src))
		var/singleton/cyber_decor/dark/D = decor_roll[T]
		if (!istype(D) || !D.shy)
			continue
		decor_roll[T] = FALSE
		var/image/I = shown_decor[T]
		if (!I)
			continue
		shown_decor -= T                     // дальше картинку гасим сами
		animate(I, alpha = 0, time = 3)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 4)


// ---------------------------------------------------------------------------
// Расстановка
// ---------------------------------------------------------------------------
/singleton/cyber_web/litter(list/floors, list/walls, list/doors)
	settle_services(floors)
	return ..()

/singleton/cyber_web/proc/settle_services(list/floors)
	var/list/free = list()
	for (var/turf/T in floors)
		if (!defenses[T] && !guards[T] && !fortress_turfs[T] && !(locate(/obj/machinery/power/apc) in range(3, T)))
			free += T
		CHECK_TICK
	var/list/wanted = list(/datum/cyber_defense/service/drop)
	for (var/path in list(/datum/cyber_defense/service/market, /datum/cyber_defense/service/leak, /datum/cyber_defense/service/board))
		if (prob(65))
			wanted += path
	var/big = length(free) >= 250
	for (var/i = 1 to (big ? 4 : 3))
		wanted += /datum/cyber_defense/service/relay
	for (var/i = 1 to (big ? 2 : 1))
		wanted += /datum/cyber_defense/service/seized
	place_services(wanted, free, CYBER_SVC_GAP)

/singleton/cyber_web/proc/place_services(list/wanted, list/free, gap)
	var/list/taken = list()
	var/list/ring = list()
	for (var/path in wanted)
		for (var/i = 1 to 60)
			if (!length(free))
				break
			var/turf/T = pick_n_take(free)
			var/crowded = FALSE
			for (var/turf/N in taken)
				if (N.z == T.z && get_dist(N, T) < gap)
					crowded = TRUE
					break
			if (crowded)
				continue
			var/datum/cyber_defense/service/S = add_defense(path, T)
			if (!S)
				continue
			taken += T
			var/datum/cyber_defense/service/relay/R = S
			if (istype(R))
				ring += R
				R.ring = ring
			break
		CHECK_TICK

/// Для админов: по одному сервису каждого вида вокруг точки и тёмный вид на весь уровень.
/singleton/cyber_web/proc/dark_corner(turf/T)
	var/list/free = list()
	for (var/turf/N in range(8, T))
		if (can_enter(N) && !cyber_is_void(N) && !defenses[N] && !guards[N])
			free += N
	if (!length(free))
		return FALSE
	wild_z["[T.z]"] = TRUE
	place_services(list(
		/datum/cyber_defense/service/drop,
		/datum/cyber_defense/service/market,
		/datum/cyber_defense/service/leak,
		/datum/cyber_defense/service/board,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/seized), free, 2)
	redraw_runners()
	return TRUE


// ---------------------------------------------------------------------------
// Сервис
// ---------------------------------------------------------------------------
/datum/cyber_defense/service
	name = "hidden service"
	kind = "service"
	var/sprite = "svc_drop"
	var/tint = "#8a6a90"
	var/address

/datum/cyber_defense/service/New()
	..()
	address = make_address()

/// Настоящий адрес: буквы и цифры от 2 до 7.
/datum/cyber_defense/service/proc/make_address()
	. = ""
	for (var/i = 1 to 8)
		. += prob(25) ? "[rand(2, 7)]" : ascii2text(rand(97, 122))

/datum/cyber_defense/service/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, sprite)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = tint
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/N = new
	N.plane = CYBER_PLANE_TEXT
	N.layer = CYBER_LAYER_DECOR
	N.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	N.maptext_width = 128
	N.maptext_height = 16
	N.maptext_x = -48
	N.maptext_y = -12
	N.maptext = "<center>[cyber_mt("[address].onion", "#a89ab0", 6)]</center>"
	I.overlays += N
	return I

/datum/cyber_defense/service/proc/redraw()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (!R.shown_defenses[src])
			continue
		if (R.client)
			R.client.images -= R.shown_defenses[src]
		R.shown_defenses -= src
		R.refresh_view(TRUE)

/datum/cyber_defense/service/proc/near(mob/observer/cyberspace/C)
	return !QDELETED(src) && spot && !QDELETED(C) && !C.leaving && !C.web_suspended && C.client && C.deck && C.z == spot.z && get_dist(C, spot) <= 1

/datum/cyber_defense/service/touched(mob/observer/cyberspace/C)
	if (near(C))
		sound_to(C, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
		open(C)
	return TRUE

/datum/cyber_defense/service/proc/open(mob/observer/cyberspace/C)
	return

/datum/cyber_defense/service/proc/say(mob/observer/cyberspace/C, text, col)
	C.console_print("[address]: [text]", col || "#a89ab0")

/datum/cyber_defense/service/proc/room(mob/observer/cyberspace/C)
	if (length(C.deck.loot) < C.deck.loot_max)
		return TRUE
	C.console_error("The deck cache is full. Write it to a drive first.")
	return FALSE

/datum/cyber_defense/service/proc/charge(mob/observer/cyberspace/C, price)
	if (C.deck.coins < price)
		C.console_error("[price] coins. The wallet holds [round(C.deck.coins, 0.01)].")
		return FALSE
	C.deck.coins -= price
	sound_to(C, sound('sound/machines/ping.ogg', volume = 30))
	return TRUE

/// Выбор файла из кэша: список в консоль, номера -- на лепестки.
/datum/cyber_defense/service/proc/ask_file(mob/observer/cyberspace/C, datum/callback/cb, priced = FALSE)
	if (!length(C.deck.loot))
		C.console_error("The deck cache is empty.")
		return
	var/list/options = list()
	for (var/i = 1 to min(CYBER_MENU_MAX, length(C.deck.loot)))
		var/datum/L = C.deck.loot[i]
		options["[i]"] = "petal_op"
		say(C, "[i]  [cyber_loot_name(L)][priced ? "  +[round(cyber_dark_price(L) / 2)]" : ""]")
	C.open_petals(spot, options, tint, cb, TRUE)

/proc/cyber_dark_price(datum/L)
	if (istype(L, /singleton/cyber_mil_file))
		return CYBER_PRICE_GEAR
	if (istype(L, /datum/cyber_cipher))
		return CYBER_PRICE_CODE
	return CYBER_PRICE_PASS

/singleton/cyber_web/proc/dark_cipher()
	var/list/pool = loose_code()
	if (!length(pool))
		return null
	var/singleton/cyber_script/S = pickweight(pool)
	taken_code |= S
	return new /datum/cyber_cipher (S)


// ---------------------------------------------------------------------------
// РЫНОК
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/market
	sprite = "svc_market"
	tint = "#c9a23c"
	var/title
	var/list/stock

/datum/cyber_defense/service/market/New()
	..()
	title = pick("LOW TIDE", "GREY HARBOR", "THIRD SHIFT", "EVERGREEN", "QUIET ROOM", "PAPER MOON")

/datum/cyber_defense/service/market/proc/fill_stock(singleton/cyber_web/web)
	stock = list()
	for (var/i = 1 to 2)
		var/datum/cyber_cipher/X = web.dark_cipher()
		if (X)
			stock += X
	var/list/crew = list()
	for (var/mob/living/carbon/human/H in GLOB.living_players)
		if ((H.z in GLOB.using_map.station_levels) && length(H.GetAccess()))
			crew += H
	if (length(crew))
		var/mob/living/carbon/human/H = pick(crew)
		var/list/access = H.GetAccess()
		var/datum/cyber_imprint/P = new
		P.access = access.Copy()
		P.owner = H.real_name
		stock += P
	var/list/gear = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction == "DARK" && M.build_path && !M.prize && !M.arms)
			gear[M] = M.weight
	if (length(gear))
		stock += pickweight(gear)

/// Жив ли здешний ESCROW.
/datum/cyber_defense/service/market/proc/escrow_alive(singleton/cyber_web/web)
	for (var/datum/cyber_fortress/military/den/D in web.dens)
		if (spot.z in D.zs)
			return !isnull(D.garrison[/datum/cyber_anomaly/guardian/escrow])
	return TRUE

/datum/cyber_defense/service/market/open(mob/observer/cyberspace/C)
	if (!stock)
		fill_stock(C.web)
	say(C, "[title]. Wallet: [round(C.deck.coins, 0.01)].", tint)
	var/list/options = list()
	for (var/i = 1 to min(CYBER_MENU_MAX - 1, length(stock)))
		options["[i]"] = "petal_op"
		say(C, "[i]  [cyber_loot_name(stock[i])]  [cyber_dark_price(stock[i])]")
	options["sell"] = "petal_op_bad"
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(picked), C), TRUE)

/datum/cyber_defense/service/market/proc/picked(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	if (what == "sell")
		ask_file(C, new Callback(src, PROC_REF(sell), C), TRUE)
		return
	var/index = text2num(what)
	if (!index || index > length(stock))
		return
	var/datum/L = stock[index]
	var/price = cyber_dark_price(L)
	var/list/options = list("direct [price]" = "petal_op")
	if (escrow_alive(C.web))
		options["escrow [round(price * 1.5)]"] = "petal_op"
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(buy), C, L), TRUE)

/datum/cyber_defense/service/market/proc/buy(mob/observer/cyberspace/C, datum/L, how)
	if (!near(C))
		return
	C.close_petals()
	if (!(L in stock))
		say(C, "sold.")
		return
	var/safe = copytext(how, 1, 7) == "escrow"
	if (safe && !escrow_alive(C.web))
		say(C, "ESCROW does not answer.")
		return
	var/price = cyber_dark_price(L)
	if (!room(C) || !charge(C, safe ? round(price * 1.5) : price))
		return
	if (!safe && prob(CYBER_SCAM_CHANCE))
		shut_down(C)
		return
	stock -= L
	C.deck.loot += L
	say(C, "[cyber_loot_name(L)]. Pleasure.", CYBER_COLOR_LINKED)
	C.data_stream_fx(spot, tint, 6)
	cyber_log("bought [cyber_loot_name(L)] on a dark market for [safe ? round(price * 1.5) : price] coins.", C.body, spot)

/// Деньги взяли и закрылись.
/datum/cyber_defense/service/market/proc/shut_down(mob/observer/cyberspace/C)
	var/singleton/cyber_web/web = C.web
	var/turf/T = spot
	C.cyber_title(title, "HAS CLOSED. THANK YOU FOR YOUR TRUST.", tint, 20)
	qdel(src)
	var/datum/cyber_defense/zip/Z = web.add_defense(/datum/cyber_defense/zip, T)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z == T.z)
			R.refresh_view(TRUE)
	Z?.approached(C)

/datum/cyber_defense/service/market/proc/sell(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(C.deck.loot))
		return
	var/datum/L = C.deck.loot[index]
	C.deck.loot.Cut(index, index + 1)
	stock += L                               // теперь это купит кто-то другой
	var/sum = round(cyber_dark_price(L) / 2)
	C.deck.coins += sum
	sound_to(C, sound('sound/machines/ping.ogg', volume = 30))
	say(C, "+[sum].", CYBER_COLOR_LINKED)
	cyber_log("sold [cyber_loot_name(L)] on a dark market for [sum] coins.", C.body, spot)

/// У посредника оседают чужие деньги.
/datum/cyber_anomaly/guardian/escrow/hurt(amount, mob/observer/cyberspace/source)
	var/was = dead
	. = ..()
	if (was || !dead || !istype(source) || !source.deck)
		return
	var/sum = rand(25, 45)
	source.deck.coins += sum
	source.console_print("ESCROW: unclaimed deposits, [sum] coins.", color)


// ---------------------------------------------------------------------------
// ТАЙНИК
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/drop
	sprite = "svc_drop"
	tint = "#7f9a8c"

/datum/cyber_defense/service/drop/open(mob/observer/cyberspace/C)
	if (!C.web.drop_stocked)
		C.web.drop_stocked = TRUE
		if (!C.web.drop_item && prob(60))
			C.web.drop_item = C.web.dark_cipher()
	say(C, C.web.drop_item ? "[cyber_loot_name(C.web.drop_item)]." : "empty.", tint)
	C.open_petals(spot, C.web.drop_item ? list("take" = "petal_op") : list("leave" = "petal_op"), tint, new Callback(src, PROC_REF(picked), C), TRUE)

/datum/cyber_defense/service/drop/proc/picked(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	if (what == "leave")
		ask_file(C, new Callback(src, PROC_REF(leave), C))
		return
	C.close_petals()
	if (!C.web.drop_item)
		say(C, "empty.")
		return
	if (!room(C))
		return
	var/datum/L = C.web.drop_item
	C.web.drop_item = null
	C.deck.loot += L
	C.data_stream_fx(spot, tint, 6)
	sound_to(C, sound('sound/machines/twobeep.ogg', volume = 30))
	cyber_log("took [cyber_loot_name(L)] from a dead drop.", C.body, spot)

/datum/cyber_defense/service/drop/proc/leave(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(C.deck.loot))
		return
	if (C.web.drop_item)                     // кто-то успел раньше с другого конца
		say(C, "occupied.")
		return
	var/datum/L = C.deck.loot[index]
	C.deck.loot.Cut(index, index + 1)
	C.web.drop_item = L
	sound_to(C, sound('sound/machines/BoltsUp.ogg', volume = 25))
	cyber_log("left [cyber_loot_name(L)] in a dead drop.", C.body, spot)
	addtimer(new Callback(C.web, TYPE_PROC_REF(/singleton/cyber_web, drop_trade), L), rand(8, 15) MINUTES)

/// Тайником пользуются не только игроки: долго пролежавшее могут и подменить.
/singleton/cyber_web/proc/drop_trade(datum/L)
	if (drop_item != L || prob(50))
		return
	var/datum/cyber_cipher/X = dark_cipher()
	if (X)
		drop_item = X


// ---------------------------------------------------------------------------
// УТЕЧКА
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/leak
	sprite = "svc_leak"
	tint = "#6f8fa8"
	/// weakref тел, которые своё уже получили
	var/list/served = list()

/datum/cyber_defense/service/leak/open(mob/observer/cyberspace/C)
	if (!ishuman(C.body))
		say(C, "no record of you. Nothing to trade.")
		return
	if (weakref(C.body) in served)
		say(C, "we already have yours.")
		return
	say(C, "yours for somebody else's.", tint)
	C.open_petals(spot, list("trade" = "petal_op_bad"), tint, new Callback(src, PROC_REF(trade), C), TRUE)

/datum/cyber_defense/service/leak/proc/trade(mob/observer/cyberspace/C)
	if (!near(C) || !ishuman(C.body) || (weakref(C.body) in served))
		return
	C.close_petals()
	var/list/pool = list()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H != C.body && H.mind?.initial_account)
			pool[H] = (weakref(H) in C.web.leaked) ? 4 : 1     // кто торговал собой, всплывает чаще
	served += weakref(C.body)
	C.web.leaked |= weakref(C.body)
	if (!length(pool))
		say(C, "nobody left to trade.")
		return
	var/mob/living/carbon/human/H = pickweight(pool)
	var/datum/money_account/A = H.mind.initial_account
	say(C, "NAME     [html_encode(H.real_name)]", "#c8d4dc")
	say(C, "AGE      [H.age]   [html_encode(H.mind.assigned_role || "UNKNOWN")]", "#c8d4dc")
	say(C, "ACCOUNT  [A.account_number]   PIN [A.remote_access_pin]", "#c8d4dc")
	C.data_stream_fx(spot, tint, 6)
	cyber_log("pulled the leaked record of [key_name(H)] (account and PIN) from the dark web.", C.body, spot)


// ---------------------------------------------------------------------------
// ЗАКАЗЫ
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/board
	sprite = "svc_board"
	tint = "#a83a32"

/datum/cyber_defense/service/board/open(mob/observer/cyberspace/C)
	var/list/names = list()
	var/list/options = list()
	for (var/weakref/W in C.web.handles)
		if (W.resolve() == C.body || !W.resolve())
			continue
		if (length(names) >= CYBER_MENU_MAX)
			break
		names += W
		var/n = length(names)
		say(C, "[n]  [html_encode(C.web.handles[W])]  [isnull(C.web.contracts[W]) ? CYBER_PRICE_HIT : "TAKEN"]")
		if (isnull(C.web.contracts[W]))
			options["[n]"] = "petal_op_bad"
	if (weakref(C.body) in C.web.contracts)
		say(C, "you are on this list.", tint)
	if (!length(options))
		say(C, "no open work.")
		return
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(order), C, names), TRUE)

/datum/cyber_defense/service/board/proc/order(mob/observer/cyberspace/C, list/names, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(names))
		return
	var/weakref/W = names[index]
	if (!isnull(C.web.contracts[W]) || !charge(C, CYBER_PRICE_HIT))
		return
	C.web.contracts[W] = FALSE
	say(C, "accepted. Nothing personal.", tint)
	cyber_log("put a contract on [C.web.handles[W]] in the dark web.", C.body, spot)

/singleton/cyber_web/anomaly_tick()
	. = ..()
	for (var/mob/observer/cyberspace/R in runners)
		if (ishuman(R.body))
			handles[weakref(R.body)] = R.body.real_name
	for (var/weakref/W in contracts.Copy())
		var/mob/target = W.resolve()
		if (!target)
			contracts -= W
			continue
		if (contracts[W] || !prob(5))
			continue
		for (var/mob/observer/cyberspace/R in runners)
			if (R.body == target)
				send_contract(R, W)
				break

/singleton/cyber_web/proc/send_contract(mob/observer/cyberspace/R, weakref/W)
	if (contracts[W])                        // уже идут
		return
	if (R.leaving || R.web_suspended || !R.deck || !R.client || length(R.loading_fx))
		return
	var/list/spots = list()
	for (var/turf/T in range(10, R))
		if (get_dist(T, R) >= 6 && can_enter(T) && anomaly_turf_ok(T) && !guards[T])
			spots += T
	if (!length(spots))
		return
	var/datum/cyber_anomaly/guardian/contract/hired/H = spawn_anomaly(/datum/cyber_anomaly/guardian/contract/hired, pick(spots), TRUE)
	if (!H)
		return
	H.mark = W
	H.until = world.time + CYBER_HIT_TIME
	contracts[W] = H
	H.provoke(R)

/// Наёмник: знает одного человека и уходит, когда тот ушёл или вышло время.
/datum/cyber_anomaly/guardian/contract/hired
	var/weakref/mark
	var/until = 0
	var/misses = 0

/datum/cyber_anomaly/guardian/contract/hired/choose(singleton/cyber_web/web)
	if (!mark)
		return ..()
	if (world.time < until)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.body == mark.resolve() && reachable(R))
				misses = 0
				if (grudge != R)
					provoke(R)
				return R
		if (++misses < 5)
			return null
	vanish()
	return null

/datum/cyber_anomaly/guardian/contract/hired/Destroy()
	if (mark)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		web.contracts -= mark
	mark = null
	return ..()


// ---------------------------------------------------------------------------
// УЗЕЛ
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/relay
	sprite = "svc_relay"
	tint = "#8a4dff"
	/// вся цепочка места, общий список
	var/list/ring

/datum/cyber_defense/service/relay/Destroy()
	if (ring)
		ring -= src
	ring = null
	return ..()

/datum/cyber_defense/service/relay/open(mob/observer/cyberspace/C)
	var/n = length(ring)
	var/at = ring.Find(src)
	for (var/i = 1 to n - 1)
		var/datum/cyber_defense/service/relay/R = ring[(at + i - 1) % n + 1]
		if (!R.spot || !(R.spot.z in C.allowed_z) || !C.web.can_enter(R.spot))
			continue
		C.close_petals()
		C.forceMove(R.spot)
		C.lift_fx(FALSE)
		C.refresh_view(TRUE)
		C.expose(4)
		sound_to(C, cyber_tone('sound/effects/EMPulse.ogg', volume = 20, frequency = 1.4))
		R.say(C, "hop.", tint)
		return
	say(C, "circuit broken.")


// ---------------------------------------------------------------------------
// ПОДСТАВА
// ---------------------------------------------------------------------------
/// Охотникам нужен хозяин; крепости за ним нет (без area_type она не строится).
/datum/cyber_fortress/seizure
	name = "SEIZED SERVICE"
	color = "#3f7bd0"

/datum/cyber_defense/service/seized
	var/sprung = FALSE
	var/datum/cyber_fortress/seizure/warrant

/datum/cyber_defense/service/seized/Destroy()
	warrant = null
	return ..()

/datum/cyber_defense/service/seized/New()
	..()
	var/static/list/masks = list("svc_market" = "#c9a23c", "svc_drop" = "#7f9a8c", "svc_leak" = "#6f8fa8", "svc_board" = "#a83a32", "svc_relay" = "#8a4dff")
	sprite = pick(masks)
	tint = masks[sprite]

/datum/cyber_defense/service/seized/make_address()
	. = ..()
	var/at = rand(1, 8)
	return "[copytext(., 1, at)][pick("0", "1", "8", "9")][copytext(., at + 1)]"

/datum/cyber_defense/service/seized/open(mob/observer/cyberspace/C)
	if (sprung)
		say(C, "THIS HIDDEN SERVICE HAS BEEN SEIZED.")
		return
	sprung = TRUE
	sprite = "svc_seized"
	tint = "#3f7bd0"
	redraw()
	C.cyber_title("THIS HIDDEN SERVICE", "HAS BEEN SEIZED", tint, 24)
	C.command_flash()
	sound_to(C, sound('sound/effects/siren.ogg', volume = 25))
	C.expose(20)
	warrant = new
	warrant.core = spot
	var/list/gates = list()                  // приходят со стороны, а не из самого сервиса
	for (var/turf/T in range(8, C))
		if (get_dist(T, C) >= 6 && C.web.can_enter(T))
			gates += T
	for (var/i = 1 to 2)
		var/before = length(C.sentries)
		C.spawn_killer(warrant)
		if (length(C.sentries) <= before || !length(gates))
			continue
		var/datum/cyber_entity/sentry/K = C.sentries[length(C.sentries)]
		K.spot = pick(gates)
		K.body.loc = K.spot

#undef CYBER_SVC_GAP
#undef CYBER_SCAM_CHANCE
#undef CYBER_PRICE_CODE
#undef CYBER_PRICE_PASS
#undef CYBER_PRICE_GEAR
#undef CYBER_PRICE_HIT
#undef CYBER_HIT_TIME
#undef CYBER_MENU_MAX
