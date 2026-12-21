// ---------------------------------------------------------------------------
// ОПЕРАЦИИ КОРНЕВОГО ДОСТУПА.
//
// После ACCESS у ядра раннер на CYBER_ROOT_TIME получает корень крепости и
// запускает операции командой RUN <op> [аргументы]. Операции двух видов:
//  * служебные (sabotage = FALSE) -- отчёты и диагностика, нужны и самому
//    инфотехнику: он запускает их из кресла сисопа без тревоги и без нагрева;
//  * саботаж (sabotage = TRUE) -- только раннеру; всё временное и само
//    откатывается, каждый запуск поднимает тревогу и пишется инфотехнику.
// Новая операция = подтип /singleton/cyber_root_op.
// ---------------------------------------------------------------------------

#define CYBER_ROOT_TIME (90 SECONDS)

/singleton/cyber_root_op
	var/id
	var/name
	var/desc
	/// "ENG"/"MED"/"SEC"/"CMD"/"SCI"; null -- есть у любой крепости
	var/dept
	var/sabotage = FALSE
	var/heat = 5
	var/cooldown = 30 SECONDS
	var/usage

/// Выполнить. Вернуть FALSE, если не вышло (тогда ни нагрева, ни кулдауна).
/singleton/cyber_root_op/proc/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	return TRUE


// ---------------------------------------------------------------------------
// Крепость: отсеки отдела и кулдауны операций
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	var/list/dept_areas
	/// id операции -> world.time готовности
	var/list/op_ready = list()

/datum/cyber_fortress/proc/channel_path()
	switch (dept)
		if ("ENG")
			return /singleton/cyber_channel/engineering
		if ("MED")
			return /singleton/cyber_channel/medical
		if ("SEC")
			return /singleton/cyber_channel/security
		if ("CMD")
			return /singleton/cyber_channel/command
		if ("SCI")
			return /singleton/cyber_channel/science

/// Отсеки отдела (по префиксам канала отдела) на палубах станции.
/datum/cyber_fortress/proc/areas()
	if (dept_areas)
		return dept_areas
	dept_areas = list()
	var/singleton/cyber_channel/ch = GET_SINGLETON(channel_path())
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/area/A in world)
		if (web.channel_for(A) == ch)
			dept_areas += A
	if (area && !(area in dept_areas))
		dept_areas += area
	return dept_areas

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
			if (!O.sabotage)
				names += O.usage ? O.usage : O.id
		console_print("[F.dept]: [jointext(names, " | ")]", F.color)
	console_print("Usage: RUN &lt;op&gt; &lt;dept&gt; [args] (e.g. run audit med).", CYBER_COLOR_DEAD)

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
	if (O.sabotage && sysop)
		console_error("Sysop credentials cannot run sabotage payloads.")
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
/proc/cyber_areas_airlocks(list/areas)
	. = list()
	for (var/area/A in areas)
		for (var/obj/machinery/door/airlock/D in A)
			. += D

/proc/cyber_restore_bolts(list/doors)
	for (var/obj/machinery/door/airlock/D in doors)
		if (!QDELETED(D))
			D.unlock(TRUE)

/proc/cyber_restore_cameras(list/cams)
	for (var/obj/machinery/camera/K in cams)
		if (!QDELETED(K) && !K.status)
			K.set_status(TRUE)

/proc/cyber_restore_breakers(list/apcs)
	for (var/obj/machinery/power/apc/P in apcs)
		if (!QDELETED(P) && !P.operating)
			P.toggle_breaker()

/proc/cyber_restore_sensors(list/modes)
	for (var/obj/item/clothing/under/U in modes)
		if (!QDELETED(U))
			U.sensor_mode = modes[U]

/proc/cyber_restore_borg(mob/living/silicon/robot/R)
	if (!QDELETED(R))
		R.SetLockdown(FALSE)


// ---------------------------------------------------------------------------
// ОБЩИЕ
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/audit
	id = "audit"
	name = "door & power audit"
	desc = "bolted, welded and dead airlocks; APCs low on charge or switched off"
	heat = 5
	cooldown = 20 SECONDS

/singleton/cyber_root_op/audit/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/out = list()
	for (var/obj/machinery/door/airlock/D in cyber_areas_airlocks(F.areas()))
		var/list/flags = list()
		if (D.locked)
			flags += "BOLTED"
		if (D.welded)
			flags += "WELDED"
		if (D.inoperable())
			flags += "DEAD"
		if (length(flags))
			out += "  [D.name] ([get_area_name(D)]): [jointext(flags, " ")]"
	for (var/area/A in F.areas())
		var/obj/machinery/power/apc/P = A.apc
		if (!P)
			continue
		var/obj/item/cell/cell = P.get_cell()
		if (!P.operating)
			out += "  APC [A.name]: BREAKER OFF"
		else if (!cell || cell.percent() < 25)
			out += "  APC [A.name]: CELL [cell ? round(cell.percent()) : 0]%"
	C.console_print(length(out) ? "Audit, [length(out)] finding\s:" : "Audit clean: no faults in the department.", CYBER_COLOR_LINKED)
	for (var/line in out)
		C.console_print(line, "#9ff3ff")
	return TRUE

/singleton/cyber_root_op/bolt
	id = "doors"
	name = "door lockdown"
	desc = "bolt every airlock of the department for 30s"
	sabotage = TRUE
	heat = 25
	cooldown = 3 MINUTES

/singleton/cyber_root_op/bolt/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/done = list()
	for (var/obj/machinery/door/airlock/D in cyber_areas_airlocks(F.areas()))
		if (!D.locked && !(D.inoperable()))
			D.lock(TRUE)
			done += D
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_bolts), done), 30 SECONDS)
	C.console_print("[length(done)] airlock\s bolted for 30s.", CYBER_COLOR_BREACHED)
	return TRUE

/singleton/cyber_root_op/lights
	id = "lights"
	name = "light storm"
	desc = "make every light of the department flicker"
	sabotage = TRUE
	heat = 10
	cooldown = 60 SECONDS

/singleton/cyber_root_op/lights/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/n = 0
	for (var/area/A in F.areas())
		for (var/obj/machinery/light/L in A)
			L.flicker(rand(15, 30))
			n++
	C.console_print("[n] light\s set to flicker.", CYBER_COLOR_BREACHED)
	return TRUE


// ---------------------------------------------------------------------------
// ИНЖЕНЕРИЯ
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/power
	id = "power"
	dept = "ENG"
	name = "grid report"
	desc = "charge of every SMES and the count of starving APCs on your deck"
	heat = 5
	cooldown = 20 SECONDS

/singleton/cyber_root_op/power/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zs = GetConnectedZlevels(C.z)
	for (var/obj/machinery/power/smes/S in SSmachines.get_machinery_of_type(/obj/machinery/power/smes))
		if (S.z in zs)
			C.console_print("  SMES [get_area_name(S)]: [round(S.Percentage())]%", "#ffb347")
	var/starving = 0
	var/off = 0
	for (var/obj/machinery/power/apc/P in SSmachines.get_machinery_of_type(/obj/machinery/power/apc))
		if (!(P.z in zs))
			continue
		if (!P.operating)
			off++
			continue
		var/obj/item/cell/cell = P.get_cell()
		if (!cell || cell.percent() < 20)
			starving++
	C.console_print("APCs below 20%: [starving]. Breakers off: [off].", CYBER_COLOR_LINKED)
	return TRUE

/singleton/cyber_root_op/blackout
	id = "blackout"
	dept = "ENG"
	name = "breaker flip"
	desc = "trip the breakers of the department's APCs for 20s"
	sabotage = TRUE
	heat = 30
	cooldown = 4 MINUTES

/singleton/cyber_root_op/blackout/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/done = list()
	for (var/area/A in F.areas())
		var/obj/machinery/power/apc/P = A.apc
		if (P && P.operating && A != F.area)
			P.toggle_breaker()
			done += P
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_breakers), done), 20 SECONDS)
	C.console_print("[length(done)] breaker\s tripped for 20s.", CYBER_COLOR_BREACHED)
	return TRUE


// ---------------------------------------------------------------------------
// МЕДИЦИНА
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/vitals
	id = "vitals"
	dept = "MED"
	name = "triage feed"
	desc = "crew in critical condition or dead, by suit sensors"
	heat = 5
	cooldown = 20 SECONDS

/singleton/cyber_root_op/vitals/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/n = 0
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		var/obj/item/clothing/under/U = H.w_uniform
		if (!istype(U) || U.sensor_mode < SUIT_SENSOR_VITAL || H.stat == CONSCIOUS)
			continue
		var/where = (U.sensor_mode >= SUIT_SENSOR_TRACKING) ? get_area_name(H) : "position hidden"
		C.console_print("  [H.real_name]: [H.stat == DEAD ? "DEAD" : "CRITICAL"] -- [where]", H.stat == DEAD ? CYBER_COLOR_BREACHED : "#ffd23f")
		n++
	if (!n)
		C.console_print("Triage feed: nobody in critical condition.", CYBER_COLOR_LINKED)
	return TRUE

/singleton/cyber_root_op/sensors
	id = "sensors"
	dept = "MED"
	name = "sensor blackout"
	desc = "switch off every suit sensor for 2 minutes"
	sabotage = TRUE
	heat = 30
	cooldown = 6 MINUTES

/singleton/cyber_root_op/sensors/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/modes = list()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		var/obj/item/clothing/under/U = H.w_uniform
		if (istype(U) && U.sensor_mode != SUIT_SENSOR_OFF)
			modes[U] = U.sensor_mode
			U.sensor_mode = SUIT_SENSOR_OFF
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_sensors), modes), 2 MINUTES)
	C.console_print("[length(modes)] suit sensor\s silenced for 2 minutes.", CYBER_COLOR_BREACHED)
	return TRUE


// ---------------------------------------------------------------------------
// ОХРАНА
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/cameras
	id = "cameras"
	dept = "SEC"
	name = "camera health"
	desc = "every disabled camera on your deck, by compartment"
	heat = 5
	cooldown = 20 SECONDS

/singleton/cyber_root_op/cameras/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/zs = GetConnectedZlevels(C.z)
	var/list/where = list()
	for (var/obj/machinery/camera/K in SSmachines.get_machinery_of_type(/obj/machinery/camera))
		if ((K.z in zs) && !K.can_use())
			var/a = get_area_name(K)
			where[a] = (where[a] || 0) + 1
	if (!length(where))
		C.console_print("All cameras on the deck are online.", CYBER_COLOR_LINKED)
	for (var/a in where)
		C.console_print("  [a]: [where[a]] offline", "#ffd23f")
	return TRUE

/singleton/cyber_root_op/loop
	id = "loop"
	dept = "SEC"
	name = "camera loop"
	usage = "loop &lt;area word&gt;"
	desc = "blind the cameras of compartments matching a word for 2 minutes"
	sabotage = TRUE
	heat = 25
	cooldown = 3 MINUTES

/singleton/cyber_root_op/loop/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	if (!length(args_list))
		C.console_error("Usage: run loop &lt;word from the compartment name&gt;")
		return FALSE
	var/word = lowertext(jointext(args_list, " "))
	var/list/zs = GetConnectedZlevels(C.z)
	var/list/done = list()
	for (var/obj/machinery/camera/K in SSmachines.get_machinery_of_type(/obj/machinery/camera))
		if ((K.z in zs) && K.status && findtext(lowertext(get_area_name(K)), word))
			K.set_status(FALSE)
			done += K
	if (!length(done))
		C.console_error("No live cameras in compartments matching '[word]'.")
		return FALSE
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_cameras), done), 2 MINUTES)
	C.console_print("[length(done)] camera\s looped for 2 minutes.", CYBER_COLOR_BREACHED)
	return TRUE


// ---------------------------------------------------------------------------
// КОМАНДОВАНИЕ
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/roster
	id = "roster"
	dept = "CMD"
	name = "crew roster"
	desc = "crew aboard by department, and where the heads of staff are"
	heat = 5
	cooldown = 30 SECONDS

/singleton/cyber_root_op/roster/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/count = list()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (!H.mind || !H.mind.assigned_role || H.stat == DEAD)
			continue
		var/datum/job/J = SSjobs.get_by_title(H.mind.assigned_role)
		if (J && (J.head_position || (J.title in list("Captain", "Commanding Officer", "Executive Officer"))))
			C.console_print("  [J.title]: [H.real_name] -- [get_area_name(H)]", "#5aa7ff")
		count[H.mind.assigned_role] = (count[H.mind.assigned_role] || 0) + 1
	var/list/parts = list()
	for (var/role in count)
		parts += "[role] x[count[role]]"
	C.console_print("Crew aboard: [jointext(parts, ", ")]", CYBER_COLOR_LINKED)
	return TRUE

/singleton/cyber_root_op/announce
	id = "announce"
	dept = "CMD"
	name = "forged announcement"
	usage = "announce &lt;text&gt;"
	desc = "broadcast a priority announcement in the bridge's name"
	sabotage = TRUE
	heat = 35
	cooldown = 5 MINUTES

/singleton/cyber_root_op/announce/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/text = sanitize(jointext(args_list, " "), 300)
	if (!text)
		C.console_error("Usage: run announce &lt;text&gt;")
		return FALSE
	priority_announcement.Announce(text, "Priority Announcement")
	log_and_message_admins("forged a priority announcement via cyberdeck: [text]", C)
	C.console_print("Announcement broadcast.", CYBER_COLOR_BREACHED)
	return TRUE


// ---------------------------------------------------------------------------
// НАУКА
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/borgs
	id = "borgs"
	dept = "SCI"
	name = "synthetic status"
	desc = "every cyborg: module, cell charge, location, lockdown"
	heat = 5
	cooldown = 20 SECONDS

/singleton/cyber_root_op/borgs/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/n = 0
	for (var/mob/living/silicon/robot/R in GLOB.silicon_mobs)
		if (R.stat == DEAD)
			continue
		var/obj/item/cell/cell = R.get_cell()
		C.console_print("  [R.name] [R.module ? "([R.module.name])" : ""]: cell [cell ? round(cell.percent()) : 0]%, [get_area_name(R)][R.lockcharge ? ", LOCKED DOWN" : ""]", "#c45cff")
		n++
	if (!n)
		C.console_print("No active synthetics.", CYBER_COLOR_LINKED)
	return TRUE

/singleton/cyber_root_op/lockdown
	id = "lockdown"
	dept = "SCI"
	name = "synthetic lockdown"
	usage = "lockdown &lt;name&gt;"
	desc = "freeze a cyborg for 30s"
	sabotage = TRUE
	heat = 30
	cooldown = 3 MINUTES

/singleton/cyber_root_op/lockdown/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/word = lowertext(jointext(args_list, " "))
	if (!word)
		C.console_error("Usage: run lockdown &lt;cyborg name&gt;")
		return FALSE
	for (var/mob/living/silicon/robot/R in GLOB.silicon_mobs)
		if (R.stat != DEAD && !R.lockcharge && findtext(lowertext(R.name), word))
			R.SetLockdown(TRUE)
			to_chat(R, SPAN_DANGER("Foreign root override: motor functions locked."))
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_borg), R), 30 SECONDS)
			C.console_print("[R.name] locked down for 30s.", CYBER_COLOR_BREACHED)
			return TRUE
	C.console_error("No active cyborg matching '[word]'.")
	return FALSE

#undef CYBER_ROOT_TIME
