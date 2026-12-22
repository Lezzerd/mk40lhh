// ---------------------------------------------------------------------------
// ОПЕРАЦИИ КОРНЕВОГО ДОСТУПА.
//
// После ACCESS у ядра раннер на CYBER_ROOT_TIME получает корень крепости и
// запускает операции командой RUN <op> [аргументы]. Операции двух видов:
//  * чтение баз (sabotage = FALSE): досье охраны, медкарты, трудовые дела; тихо, без
//    отдельной тревоги. Их же читает сисоп из кресла (кроме hacker_only -- компромата);
//  * саботаж (sabotage = TRUE) -- только раннеру. Запускает ивенты билда, закреплённые за
//    отделом крепости; каждый запуск поднимает тревогу, идёт инфотехнику и админам.
// Новая операция = подтип /singleton/cyber_root_op.
// ---------------------------------------------------------------------------

#define CYBER_ROOT_TIME (90 SECONDS)
#define CYBER_MELTDOWN_STEPS 5   // по 2 секунды до взрыва пролата

/singleton/cyber_root_op
	var/id
	var/name
	var/desc
	/// "ENG"/"MED"/"SEC"/"CMD"/"SCI"; null -- есть у любой крепости
	var/dept
	var/sabotage = FALSE
	/// не саботаж, но сисопу недоступно (компромат)
	var/hacker_only = FALSE
	var/heat = 5
	var/cooldown = 30 SECONDS
	var/usage

/// Выполнить. Вернуть FALSE, если не вышло (тогда ни нагрева, ни кулдауна).
/singleton/cyber_root_op/proc/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	return TRUE


// ---------------------------------------------------------------------------
// Крепость: операции и их кулдауны
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	/// id операции -> world.time готовности
	var/list/op_ready = list()

/datum/cyber_fortress/proc/ops()
	. = list()
	for (var/singleton/cyber_root_op/O in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_root_op))
		if (O.id && (!O.dept || O.dept == dept))
			. += O

/datum/cyber_fortress/operations()
	. = list()
	for (var/singleton/cyber_root_op/O in ops())
		. += "[O.sabotage ? "!" : " "] [O.usage ? O.usage : O.id] -- [O.desc]"

/datum/cyber_fortress/proc/find_op(id)
	for (var/singleton/cyber_root_op/O in ops())
		if (O.id == id)
			return O


// ---------------------------------------------------------------------------
// Раннер: корень и команда RUN
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_fortress/root_fortress
	var/root_until = 0

/mob/observer/cyberspace/console_access()
	if (sysop)
		sysop_access()
		return
	. = ..()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core && F.core.z == z && get_dist(src, F.core) <= CYBER_ACCESS_RANGE && F.contains(src))
			root_fortress = F
			root_until = world.time + CYBER_ROOT_TIME
			console_print("Root session open for [CYBER_ROOT_TIME / 10]s. RUN &lt;op&gt; while inside the fortress. ! marks sabotage.", F.color)
			return

/// Сисоп: корень всех крепостей сразу, без тревоги; только служебные операции.
/mob/observer/cyberspace/proc/sysop_access()
	console_print("SYSOP ROOT :: maintenance operations available on every fortress.", CYBER_COLOR_LINKED)
	for (var/datum/cyber_fortress/F in web.fortresses)
		var/list/names = list()
		for (var/singleton/cyber_root_op/O in F.ops())
			if (!O.sabotage && !O.hacker_only)
				names += O.usage ? O.usage : O.id
		console_print("[F.dept]: [jointext(names, " | ")]", F.color)
	console_print("Usage: RUN &lt;op&gt; &lt;dept&gt; [args] (e.g. run patients).", CYBER_COLOR_DEAD)

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "run")
		console_run(args_list)
		return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_run(list/args_list)
	if (!length(args_list))
		console_error("Usage: run &lt;op&gt; [args]")
		return
	var/id = lowertext(args_list[1])
	var/list/rest = args_list.Copy(2)
	var/datum/cyber_fortress/F
	if (sysop)
		// крепость -- по отделу во втором слове или по отделу самой операции
		if (length(rest))
			for (var/datum/cyber_fortress/X in web.fortresses)
				if (lowertext(X.dept) == lowertext(rest[1]))
					F = X
					rest.Cut(1, 2)
					break
		if (!F)
			for (var/datum/cyber_fortress/X in web.fortresses)
				var/singleton/cyber_root_op/O = X.find_op(id)
				if (O && O.dept)
					F = X
					break
		if (!F)
			console_error("Name the department: run [id] eng|med|sec|cmd|sci")
			return
	else
		if (!root_fortress || world.time > root_until)
			root_fortress = null
			console_error("No root session. ACCESS a fortress core first.")
			return
		if (!root_fortress.contains(src))
			console_error("Root session dropped: you left the [root_fortress.name].")
			root_fortress = null
			return
		F = root_fortress
	var/singleton/cyber_root_op/O = F.find_op(id)
	if (!O)
		console_error("[F.name] has no '[id]' operation.")
		return
	if ((O.sabotage || O.hacker_only) && sysop)
		console_error("Sysop credentials cannot run that payload.")
		return
	if (F.op_ready[O.id] > world.time)
		console_error("[uppertext(O.id)] is cooling down: [cyber_clock(F.op_ready[O.id] - world.time)].")
		return
	if (!sysop && deck && deck.heat + O.heat > deck.max_heat)
		console_error("Deck is too hot to run [uppertext(O.id)].")
		return
	console_print("RUN [uppertext(O.id)] @ [F.name]", F.color)
	if (!O.run_op(src, F, rest))
		return
	F.op_ready[O.id] = world.time + O.cooldown
	if (!sysop && deck)
		deck.heat += O.heat
	if (O.sabotage)
		F.alarm(src)
		F.warn_technicians("SABOTAGE IN THE [F.name]", "Root payload '[O.name]' was executed from inside the [lowertext(F.name)].", TRUE)


// ---------------------------------------------------------------------------
// Помощники
// ---------------------------------------------------------------------------
/// Запустить ивент билда один раз: в очередь случайных ивентов он не вернётся.
/proc/cyber_launch_event(path, severity, name)
	return new path(new /datum/event_meta(severity, name, path, 0, null, 1, 0, 0, 0))

/// Саботаж виден всем раннерам: удар по ядру, волна цвета крепости и надпись на весь экран.
/mob/observer/cyberspace/proc/sabotage_fx(datum/cyber_fortress/F, title, subtitle)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(F.core, F.color, 14, 12)
		R.cyber_ring(F.core, "#ffffff", 8, 7)
		R.cyber_title(title, subtitle, F.color)
		R.cyber_shake(5, 9)
		R.command_flash()
		sound_to(R, sound('sound/ambience/bsd_alarm.ogg', volume = 30))
	system_voice("sabotage", TRUE)


// ---------------------------------------------------------------------------
// ИНЖЕНЕРНЫЙ: обесточивание, метеоры, отключение связи
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/blackout
	id = "blackout"
	dept = "ENG"
	name = "grid collapse"
	desc = "drop every APC and SMES on the ship for a few minutes"
	sabotage = TRUE
	heat = 45
	cooldown = 15 MINUTES

/singleton/cyber_root_op/blackout/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/grid_check, EVENT_LEVEL_MODERATE, "Netrunner: Grid Check")
	C.sabotage_fx(F, "GRID COLLAPSE", "ALL COMPARTMENTS // 0 kW")
	C.console_print("Breaker network folded. The ship goes dark.", CYBER_COLOR_BREACHED)
	log_and_message_admins("collapsed the power grid via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/meteors
	id = "meteors"
	dept = "ENG"
	name = "debris vectoring"
	desc = "blind the deflection grid and pull a meteor wave onto the hull"
	sabotage = TRUE
	heat = 60
	cooldown = 30 MINUTES

/singleton/cyber_root_op/meteors/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/meteor_wave, EVENT_LEVEL_MODERATE, "Netrunner: Meteor Wave")
	C.sabotage_fx(F, "COLLISION COURSE", "IMPACT IN ~60 SECONDS")
	C.console_print("Course correction denied. Debris field inbound in about a minute. Your body is on this ship too.", CYBER_COLOR_BREACHED)
	log_and_message_admins("called a meteor wave via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/silence
	id = "silence"
	dept = "ENG"
	name = "comms blackout"
	desc = "overload the telecommunications core"
	sabotage = TRUE
	heat = 40
	cooldown = 15 MINUTES

/singleton/cyber_root_op/silence/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/communications_blackout, EVENT_LEVEL_MODERATE, "Netrunner: Communications Blackout")
	C.sabotage_fx(F, "SILENCE", "NO CARRIER // NO CARRIER // NO CARRIER")
	C.console_print("Telecommunications overloaded. Nobody can call for help.", CYBER_COLOR_BREACHED)
	log_and_message_admins("blacked out telecommunications via cyberdeck.", C)
	return TRUE


// ---------------------------------------------------------------------------
// Досье: общая основа. Без имени -- список, с именем -- полная запись.
// Чтение баз тихое: тревогу поднимает уже сам вход в ядро.
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/records
	heat = 8
	cooldown = 3 SECONDS

/// Есть ли у человека запись в этой базе.
/singleton/cyber_root_op/records/proc/has_entry(datum/computer_file/report/crew_record/R)
	return TRUE

/// Приписка к строке списка.
/singleton/cyber_root_op/records/proc/summary(datum/computer_file/report/crew_record/R)
	return ""

/// Поля полной записи: list("Подпись" = значение).
/singleton/cyber_root_op/records/proc/fields(datum/computer_file/report/crew_record/R)
	return list()

/singleton/cyber_root_op/records/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/word = lowertext(jointext(args_list, " "))
	if (!word)
		var/n = 0
		for (var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
			if (!has_entry(R))
				continue
			C.console_print("  [R.get_name()] :: [R.get_job()][summary(R)]", F.color)
			n++
		C.console_print(n ? "[n] entr[n == 1 ? "y" : "ies"]. RUN [uppertext(id)] &lt;name&gt; opens the file." : "The database is empty.", CYBER_COLOR_LINKED)
		sound_to(C, sound('sound/machines/dotprinter.ogg', volume = 20))
		return TRUE
	for (var/datum/computer_file/report/crew_record/R in GLOB.all_crew_records)
		if (!has_entry(R) || !findtext(lowertext(html_decode("[R.get_name()]")), word))
			continue
		C.console_print("===== [uppertext("[R.get_name()]")] // [R.get_job()] =====", "#ffffff")
		var/list/data = fields(R)
		for (var/key in data)
			var/value = "[data[key]]"
			if (!length(value))
				value = "no data"
			C.console_print("[key]: [replacetext(value, "\n", "<br>")]", F.color)
		C.command_flash()
		sound_to(C, sound('sound/machines/dotprinter.ogg', volume = 25))
		return TRUE
	C.console_error("No file matching '[html_encode(word)]'.")
	return FALSE


// ---------------------------------------------------------------------------
// ОХРАННЫЙ: Gr3yT1d3, деавторизация оружия, база охраны
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/greytide
	id = "greytide"
	dept = "SEC"
	name = "Gr3yT1d3 virus"
	desc = "infect the brig: in two minutes every door there opens and bolts"
	sabotage = TRUE
	heat = 45
	cooldown = 20 MINUTES

/singleton/cyber_root_op/greytide/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/prison_break, EVENT_LEVEL_MODERATE, "Netrunner: Gr3yT1d3")
	C.sabotage_fx(F, "Gr3yT1d3", "TH3 D00RS B3L0NG T0 US N0W")
	C.console_print("Gr3yT1d3 seeded into the brig subroutines. Doors fold in about two minutes.", CYBER_COLOR_BREACHED)
	log_and_message_admins("released the Gr3yT1d3 virus into the brig via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/disarm
	id = "disarm"
	dept = "SEC"
	name = "firearms deauthorization"
	desc = "wipe the registration and fire authorization of every secured weapon aboard"
	sabotage = TRUE
	heat = 45
	cooldown = 20 MINUTES

/singleton/cyber_root_op/disarm/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zlevels = GetConnectedZlevels(F.core.z)
	var/n = 0
	for (var/obj/item/gun/G in GLOB.secure_weapons)
		if (!(get_z(G) in zlevels))
			continue
		// всегда разрешённые режимы не трогаем: без регистрации оружие всё равно не стреляет,
		// а программа Use of Force вернуть такой режим не умеет
		for (var/i = 1 to length(G.authorized_modes))
			if (G.authorized_modes[i] == AUTHORIZED)
				G.authorized_modes[i] = UNAUTHORIZED
		G.registered_owner = null
		G.verbs -= /obj/item/gun/proc/reset_registration
		var/mob/holder = get_holder_of_type(G, /mob)
		if (holder)
			to_chat(holder, SPAN_DANGER("\The [G]'s registration screen flashes red: \"AUTHORIZATION REVOKED\"."))
			playsound(get_turf(holder), 'sound/machines/buzz-sigh.ogg', 25, FALSE)
		n++
	if (!n)
		C.console_error("No secured weapons answer the network.")
		return FALSE
	C.sabotage_fx(F, "WEAPONS LOCKED", "[n] FIREARMS // AUTHORIZATION REVOKED")
	C.console_print("[n] secured weapon\s stripped of registration.", CYBER_COLOR_BREACHED)
	log_and_message_admins("deauthorized [n] secured weapons via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/records/crime
	id = "crime"
	dept = "SEC"
	name = "security records"
	usage = "crime \[name\]"
	desc = "security database: criminal status, records, DNA and prints"

/singleton/cyber_root_op/records/crime/summary(datum/computer_file/report/crew_record/R)
	var/status = R.get_criminalStatus()
	return (status && status != GLOB.default_security_status) ? " <b>\[[status]\]</b>" : ""

/singleton/cyber_root_op/records/crime/fields(datum/computer_file/report/crew_record/R)
	return list("CRIMINAL STATUS" = R.get_criminalStatus(), "RECORD" = R.get_secRecord(), "DNA" = R.get_dna(), "FINGERPRINT" = R.get_fingerprint())


// ---------------------------------------------------------------------------
// МЕДИЦИНСКИЙ: датчики костюмов, ложная биоугроза, медкарты
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/flatline
	id = "flatline"
	dept = "MED"
	name = "life-sign failure"
	desc = "scramble suit sensors across the crew for a few minutes"
	sabotage = TRUE
	heat = 35
	cooldown = 12 MINUTES

/singleton/cyber_root_op/flatline/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	cyber_launch_event(/datum/event/sensor_suit_jamming, EVENT_LEVEL_MAJOR, "Netrunner: Sensor Jamming")
	C.sabotage_fx(F, "FLATLINE", "ALL LIFE SIGNS LOST")
	sound_to(C, sound('sound/machines/flatline.ogg', volume = 25))
	C.console_print("Life-sign telemetry scrambled.", CYBER_COLOR_BREACHED)
	log_and_message_admins("jammed suit sensors via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/outbreak
	id = "outbreak"
	dept = "MED"
	name = "false biohazard"
	desc = "announce a level 5 biohazard that does not exist"
	sabotage = TRUE
	heat = 35
	cooldown = 20 MINUTES

/singleton/cyber_root_op/outbreak/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	GLOB.using_map.level_x_biohazard_announcement(5)
	C.sabotage_fx(F, "OUTBREAK", "BIOHAZARD LEVEL 5 // CONFIRMED BY NOBODY")
	C.console_print("Level 5 biohazard announced. Let them hunt shadows.", CYBER_COLOR_BREACHED)
	log_and_message_admins("faked a level 5 biohazard announcement via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/records/medical
	id = "patients"
	dept = "MED"
	name = "medical records"
	usage = "patients \[name\]"
	desc = "medical database: status, blood type, implants, allergies"

/singleton/cyber_root_op/records/medical/summary(datum/computer_file/report/crew_record/R)
	return " ([R.get_status()], [R.get_bloodtype()])"

/singleton/cyber_root_op/records/medical/fields(datum/computer_file/report/crew_record/R)
	return list("STATUS" = R.get_status(), "SPECIES" = R.get_species(), "BLOOD TYPE" = R.get_bloodtype(), "RECORD" = R.get_medRecord(), "IMPLANTS" = R.get_implants(), "ALLERGIES" = R.get_allergies())


// ---------------------------------------------------------------------------
// НАУЧНЫЙ: ложный псионический хор, подрыв пролатов
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/choir
	id = "choir"
	dept = "SCI"
	name = "false psionic choir"
	desc = "announce a psionic signal that nobody is singing"
	sabotage = TRUE
	heat = 35
	cooldown = 20 MINUTES

/singleton/cyber_root_op/choir/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	// тот же текст, что у настоящего ивента (mods/psionics, minispasm): отличить на слух нельзя
	priority_announcement.Announce("ПРИОРИТЕТНОЕ ОПОВЕЩЕНИЕ: Ф-[rand(50, 80)] ОБНАРУЖЕНА ЛОКАЛЬНАЯ ПЕРЕДАЧА ПСИОНИЧЕСКОГО СИГНАЛА ([rand(70, 100)]% СОВПАДЕНИЕ) (ИСТОЧНИК СИГНАЛА ТРИАНГУЛИРОВАН — СОСЕДНИЙ МЕСТНЫЙ УЧАСТОК): Всем сотрудникам рекомендуется избегать воздействия активного аудиопередающего оборудования, включая радиогарнитуры и переговорные устройства на время трансляции сигнала.", "Автоматическое сообщение массива датчиков Фонда Кухулин")
	C.sabotage_fx(F, "THE CHOIR", "SIGNAL SIGNAL SIGNAL SIGNAL")
	sound_to(C, sound('sound/hallucinations/wail.ogg', volume = 25))
	C.console_print("The Foundation array reports a choir. There is no choir.", CYBER_COLOR_BREACHED)
	log_and_message_admins("faked a psionic signal announcement via cyberdeck.", C)
	return TRUE

/singleton/cyber_root_op/meltdown
	id = "meltdown"
	dept = "SCI"
	name = "protolathe meltdown"
	desc = "overload every protolathe aboard until it explodes"
	sabotage = TRUE
	heat = 60
	cooldown = 30 MINUTES

/singleton/cyber_root_op/meltdown/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zlevels = GetConnectedZlevels(F.core.z)
	var/list/lathes = list()
	for (var/obj/machinery/fabricator/rnd/protolathe/P in SSmachines.get_machinery_of_type(/obj/machinery/fabricator/rnd/protolathe))
		if (P.z in zlevels)
			lathes += P
	if (!length(lathes))
		C.console_error("No protolathe answers the network.")
		return FALSE
	for (var/obj/machinery/fabricator/rnd/protolathe/P in lathes)
		cyber_lathe_meltdown(P, CYBER_MELTDOWN_STEPS)
	C.sabotage_fx(F, "MELTDOWN", "[length(lathes)] PROTOLATHE[length(lathes) == 1 ? "" : "S"] // CONTAINMENT RELEASED")
	C.console_print("[length(lathes)] protolathe\s past the safety limit. Detonation in [CYBER_MELTDOWN_STEPS * 2] seconds.", CYBER_COLOR_BREACHED)
	log_and_message_admins("is detonating [length(lathes)] protolathe\s via cyberdeck.", C, get_turf(lathes[1]))
	return TRUE

/// Пролат воет и искрит всё чаще -- время убежать есть, -- затем взрывается.
/proc/cyber_lathe_meltdown(obj/machinery/P, steps_left)
	if (QDELETED(P))
		return
	var/turf/T = get_turf(P)
	if (!T)
		return
	if (steps_left <= 0)
		P.visible_message(SPAN_DANGER("<b>\The [P] ruptures!</b>"))
		qdel(P)
		explosion(T, 6, EX_ACT_HEAVY)
		return
	if (steps_left == CYBER_MELTDOWN_STEPS)
		P.visible_message(SPAN_DANGER("<b>\The [P] screams as its containment field unlocks! GET AWAY FROM IT!</b>"))
		var/obj/effect/cyber_purge_warning/W = new (T)
		QDEL_IN(W, CYBER_MELTDOWN_STEPS * 2 SECONDS)
		playsound(T, 'sound/effects/siren.ogg', 60, FALSE)
	playsound(T, 'sound/machines/warning-buzzer.ogg', 70, FALSE)
	cyber_sparks(P, 6 - steps_left)
	P.shake_animation(4)
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_lathe_meltdown), P, steps_left - 1), 2 SECONDS)


// ---------------------------------------------------------------------------
// КОМАНДНЫЙ: взломанное оповещение, компромат, трудовые дела
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/hijack
	id = "hijack"
	dept = "CMD"
	name = "hijacked broadcast"
	usage = "hijack &lt;text&gt;"
	desc = "break into the announcement channel with your own words"
	sabotage = TRUE
	heat = 35
	cooldown = 5 MINUTES

/singleton/cyber_root_op/hijack/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/text = sanitize(jointext(args_list, " "), 300)
	if (!text)
		C.console_error("Usage: run hijack &lt;text&gt;")
		return FALSE
	// слова хакера не портим, помехи -- только вокруг них
	var/frame_a = cyber_glitch_text("ЗАЩИЩЁННЫЙ КАНАЛ КОМАНДОВАНИЯ", 45)
	var/frame_b = cyber_glitch_text("ПОДПИСЬ ОТПРАВИТЕЛЯ НЕ НАЙДЕНА", 35)
	priority_announcement.Announce("<span style='font-family: monospace'>[frame_a]<br><br><b>&gt; [text]</b><br><br>[frame_b]</span>", "▓▒░ К4НАЛ П3РЕХВ4ЧЕН ░▒▓", new_sound = sound('sound/misc/interference.ogg', volume = 55), msg_sanitized = 1)
	C.sabotage_fx(F, "ON AIR", "EVERYONE IS LISTENING")
	C.console_print("Broadcast hijacked. They all heard you.", CYBER_COLOR_BREACHED)
	log_and_message_admins("hijacked the announcement channel via cyberdeck: [text]", C)
	return TRUE

/singleton/cyber_root_op/records/leverage
	id = "leverage"
	dept = "CMD"
	name = "compromising material"
	usage = "leverage \[name\]"
	desc = "exploitable information, the kind syndicate uplinks sell"
	hacker_only = TRUE
	heat = 20
	cooldown = 10 SECONDS

/singleton/cyber_root_op/records/leverage/has_entry(datum/computer_file/report/crew_record/R)
	return length(R.get_antagRecord())

/singleton/cyber_root_op/records/leverage/fields(datum/computer_file/report/crew_record/R)
	return list("FACTION" = R.get_faction(), "EXPLOITABLE" = R.get_antagRecord())

/singleton/cyber_root_op/records/employment
	id = "employment"
	dept = "CMD"
	name = "employment records"
	usage = "employment \[name\]"
	desc = "employment database: home system, qualifications, history"

/singleton/cyber_root_op/records/employment/fields(datum/computer_file/report/crew_record/R)
	return list("RANK" = R.get_rank(), "BRANCH" = R.get_branch(), "HOME SYSTEM" = R.get_homeSystem(), "QUALIFICATIONS" = R.get_skillset(), "RECORD" = R.get_emplRecord())

#undef CYBER_ROOT_TIME
#undef CYBER_MELTDOWN_STEPS
