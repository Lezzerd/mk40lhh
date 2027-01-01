// ---------------------------------------------------------------------------
// НЕСКОЛЬКО ВЕЩЕЙ НА ОДНОМ ТАЙЛЕ. Шлюз и створка, консоль и человек перед ней, бот под
// магистралью: если щелчок или брошенный скрипт может достаться нескольким целям, сначала
// раскрываются лепестки с их названиями. Цель одна -- лишнего шага нет.
//
// Щелчки собирает tile_targets(), броски -- /singleton/cyber_script/proc/targets_at().
// ---------------------------------------------------------------------------
#define CYBER_PICK_MEMORY  (3 SECONDS)      // пока соединения нет, повторные щелчки идут той же цели (брутфорс)

/mob/observer/cyberspace
	/// подпись лепестка -> цель: list("kind", вещь) у щелчка, сам объект у броска
	var/list/target_menu
	var/turf/picked_turf
	var/obj/picked_node
	var/picked_until = 0

/// Все раскрытые узлы тайла, включая те, что кто-то несёт.
/mob/observer/cyberspace/proc/nodes_at(turf/T)
	. = list()
	for (var/obj/O in T)
		if (shown_nodes[O] || shown_labels[O])
			. += O
	for (var/list/store in list(shown_nodes, shown_labels))
		for (var/obj/O in store)
			var/atom/movable/A = cyber_anchor(O)
			if (A && A != O && A.loc == T)
				. |= O

/// Короткое имя: у шлюза и створки узел один и тот же, а на лепестке их надо различить.
/mob/observer/cyberspace/proc/target_name(atom/A)
	if (istype(A, /obj/machinery/door/blast/shutters))
		return "shutter"
	if (istype(A, /obj/machinery/door/blast))
		return "blast door"
	if (istype(A, /obj/machinery/door/airlock))
		return "airlock"
	if (ishuman(A))
		return "implants"
	var/singleton/cyber_node/N = isobj(A) ? web.node_for(A) : null
	return N ? N.name : copytext(A.name, 1, 16)

/mob/observer/cyberspace/proc/target_icon(atom/A)
	if (ishuman(A))
		return "petal_chip"
	var/singleton/cyber_node/N = isobj(A) ? web.node_for(A) : null
	return N ? N.status_state(A) : "node_generic"

/// Имя, которого в меню ещё нет: сначала добавляется NID, затем номер.
/mob/observer/cyberspace/proc/menu_label(atom/A, text)
	. = text
	if (target_menu[.] && isobj(A))
		. = "[text] [web.nid_of(A)]"
	var/n = 2
	while (target_menu[.])
		. = "[text] [n++]"


// ---------------------------------------------------------------------------
// Щелчок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/tile_targets(turf/T)
	. = list()
	for (var/obj/O in nodes_at(T))
		. += list(list("node", O))
	var/mob/living/carbon/human/H = aug_at(T)
	if (H && H != body && body_visible(H) && length(H.cyber_hardware()))
		. += list(list("body", H))
	for (var/mob/living/M in T)
		if (cyber_puppet_kind(M) && sees_puppet(M))
			. += list(list("puppet", M))
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R != src && !R.leaving && get_turf(R) == T && length(menu_scripts(R)))
			. += list(list("runner", R))
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core == T)
			. += list(list("core", F))
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot == T)
			. += list(list("source", S))
	if (web.elevator_links(T) && get_dist(src, T) <= 1)
		. += list(list("lift", T))
	if (web.stream_index[T] && get_dist(src, T) <= CYBER_INTERACT_RANGE)
		. += list(list("traffic", T))
	if (at_entry(T))
		. += list(list("exit", T))

/// TRUE -- на тайле несколько целей, щелчок забрало меню выбора.
/mob/observer/cyberspace/proc/choose_target(atom/A, params)
	if (!client || leaving || web_suspended || !A)
		return FALSE
	var/turf/T = get_turf(A)
	if (!T || T.z != z || (petal_anchor && get_turf(petal_anchor) == T))
		return FALSE
	// у военного ядра свои щелчки: поле и дискеты
	var/datum/cyber_fortress/military/M = web.milbase
	if (M && M.core && M.core.z == z && get_dist(T, M.core) <= 1)
		return FALSE
	var/list/mods = params2list(params)
	var/list/found = tile_targets(T)
	if (mods["shift"] || mods["ctrl"] || mods["alt"])       // выход -- только простым щелчком
		for (var/list/entry in found.Copy())
			if (entry[1] == "exit")
				found -= list(entry)
	if (!length(found) || found[1][1] == "traffic" || found[1][1] == "lift")
		if (!mods["shift"] && !mods["ctrl"] && !mods["alt"] && !web.defense_at(T))
			for (var/singleton/cyber_script/S in menu_scripts(T))      // MUTEX, лёд, пустой пол
				found += list(list("script", S))
	if (!length(found))
		return FALSE
	if (length(found) == 1)
		if (!(found[1][1] in list("runner", "contact", "script")))
			return FALSE                 // дальше щелчок разберут обычные обработчики
		if (found[1][1] != "script")
			pick_target(T, mods, found[1])
			return TRUE
	if (T == picked_turf && world.time < picked_until && !QDELETED(picked_node) && !can_reach(picked_node))
		pick_target(T, mods, list("node", picked_node))
		return TRUE
	target_menu = list()
	var/list/options = list()
	var/list/colors = list()
	for (var/list/entry in found)
		var/text = entry[1]
		var/state = "petal_op"
		var/col = CYBER_COLOR_DETECTED
		switch (entry[1])
			if ("node")
				text = target_name(entry[2])
				state = target_icon(entry[2])
				if (linked[entry[2]] > world.time)
					col = CYBER_COLOR_LINKED
			if ("body")
				text = target_name(entry[2])
				state = target_icon(entry[2])
				col = CYBER_COLOR_AUGMENTED
			if ("puppet")
				var/kind = cyber_puppet_kind(entry[2])
				text = (kind == "mech") ? "exosuit" : kind
				state = "puppet_[kind]"
				col = CYBER_COLOR_AUGMENTED
			if ("runner", "contact")
				var/mob/who = entry[2]
				text = (entry[1] == "runner") ? "runner" : copytext(who.name, 1, 16)
				state = "petal_chip"
				col = CYBER_COLOR_AUGMENTED
			if ("script")
				var/singleton/cyber_script/S = entry[2]
				text = S.name
			if ("source")
				state = "schematic"
			if ("lift")
				state = "petal_up"
				col = CYBER_COLOR_PAD
			if ("traffic")
				state = "node_comms"
			if ("exit")
				state = "petal_dive"
				col = CYBER_COLOR_ENTRY
		var/label = menu_label((entry[1] == "node") ? entry[2] : null, text)
		target_menu[label] = entry
		options[label] = state
		colors[label] = col
	open_petals(T, options, CYBER_COLOR_DETECTED, new Callback(src, PROC_REF(target_choice), T, mods), TRUE)
	for (var/obj/screen/cyber_petal/P in petals)
		P.color = colors[P.payload]
		var/list/entry = target_menu[P.payload]
		if (entry[1] == "script")
			dress_petal(P, entry[2])
	return TRUE

/mob/observer/cyberspace/proc/target_choice(turf/T, list/mods, label)
	var/list/entry = target_menu ? target_menu[label] : null
	close_petals()
	if (entry && !leaving && client && !web_suspended)
		pick_target(T, mods.Copy(), entry)

/mob/observer/cyberspace/proc/pick_target(turf/T, list/mods, list/entry)
	switch (entry[1])
		if ("node")
			var/obj/O = entry[2]
			if (QDELETED(O))
				return
			if (mods["shift"])
				if (!node_permitted(O, TRUE) || !cyber_call(O, "AIShiftClick"))
					web_examine(T, O, null)
				return
			picked_turf = T
			picked_node = O
			picked_until = world.time + CYBER_PICK_MEMORY
			mods["carried"] = "1"            // «импланты или КПК» уже решено
			click_node(O, mods)
		if ("body")
			var/mob/living/carbon/human/H = entry[2]
			if (QDELETED(H))
				return
			if (mods["shift"])
				web_examine(T, null, H)
			else
				hack_human(H)
		if ("puppet")
			var/mob/living/M = entry[2]
			if (QDELETED(M))
				return
			if (mods["shift"])
				to_chat(src, SPAN_NOTICE(describe_puppet(M)))
			else
				click_puppet(M)
		if ("runner", "contact")
			var/mob/who = entry[2]
			if (!QDELETED(who) && !mods["shift"])
				click_someone(who)
		if ("script")
			use_on(entry[2], T)
		if ("core")
			if (entry[2] in web.fortresses)
				click_core(entry[2])
		if ("source")
			if (entry[2] in web.schematics)
				console_grab()
		if ("lift")
			click_pad(T)
		if ("traffic")
			click_line(T, mods)
		if ("exit")
			leave_by_entry()


// ---------------------------------------------------------------------------
// Бросок
// ---------------------------------------------------------------------------
/// Во что скрипт может попасть на этом тайле.
/singleton/cyber_script/proc/targets_at(mob/observer/cyberspace/user, turf/T)
	return user.nodes_at(T)

/// BREACH берёт и людей.
/singleton/cyber_script/breach/targets_at(mob/observer/cyberspace/user, turf/T)
	. = ..()
	var/mob/living/carbon/human/H = user.aug_at(T)
	if (H)
		. += H

/// Применить скрипт к устройству на тайле. Подходящих целей несколько -- спросить, к какой.
/mob/observer/cyberspace/proc/cast_on_device(singleton/cyber_script/S, turf/T, mode, charged)
	var/list/all = S.targets_at(src, T)
	if (!length(all))
		return FALSE
	var/list/fit = list()
	for (var/atom/A in all)
		if (!S.can_use(src, A, mode))
			fit += A
	if (length(fit) < 2)
		return run_script(S, length(fit) ? fit[1] : all[1], mode)
	target_menu = list()
	var/list/options = list()
	for (var/atom/A in fit)
		var/label = menu_label(A, target_name(A))
		target_menu[label] = A
		options[label] = target_icon(A)
	open_petals(T, options, S.hand_color, new Callback(src, PROC_REF(cast_choice), S, T, mode, charged), TRUE)
	return CYBER_CAST_PENDING

/mob/observer/cyberspace/proc/cast_choice(singleton/cyber_script/S, turf/T, mode, charged, label)
	var/atom/A = target_menu ? target_menu[label] : null
	close_petals()
	if (leaving || web_suspended || !deck || QDELETED(A))
		return
	var/worked = run_script(S, A, mode)
	if (worked != CYBER_CAST_PENDING)
		cast_done(S, T, charged, worked)

#undef CYBER_PICK_MEMORY
