// ---------------------------------------------------------------------------
// ПУЛЬТ СЕТИ: админский глагол "Cyberspace Panel" во вкладке Fun.
//  * СМОТРЕТЬ: из призрака -- в Сеть наблюдателем. Он видит всё (узлы, лёд насквозь, людей, раннеров,
//    чужие замахи), его не видит и не задевает никто. Выход -- глагол или кнопка пульта, призрак ждёт на
//    том же месте. Летает сквозь лёд, между палубами -- «+» и «-»;
//  * ВЫПУСТИТЬ сущность, обрывок, военный сегмент, сброс, бурю -- там, где админ сейчас находится;
//  * СЕССИИ: каждого раннера можно выбросить, остудить, поджарить, перенести, натравить на него
//    охотников, написать ему, стереть его след.
// Действия пишутся в отладочный лог, как и всё остальное в Сети.
// ---------------------------------------------------------------------------
/client
	var/datum/cyber_panel/cyber_panel

/client/add_admin_verbs()
	. = ..()
	if (holder && (holder.rights & R_FUN))
		verbs += /client/proc/open_cyber_panel

/client/remove_admin_verbs()
	. = ..()
	verbs -= /client/proc/open_cyber_panel

/client/proc/open_cyber_panel()
	set name = "Cyberspace Panel"
	set category = "Fun"
	set desc = "Watch the Web, spawn things in it and handle netrunner sessions."
	if (!check_rights(R_FUN))
		return
	if (!cyber_panel)
		cyber_panel = new(src)
	cyber_panel.show()

/client/Destroy()
	QDEL_NULL(cyber_panel)
	return ..()

/datum/cyber_panel
	var/client/owner

/datum/cyber_panel/New(client/C)
	..()
	owner = C

/datum/cyber_panel/Destroy()
	owner = null
	return ..()

/datum/cyber_panel/proc/act_link(text, action, datum/target)
	return "<a href='byond://?src=\ref[src];act=[action][target ? ";target=\ref[target]" : ""]'>[text]</a>"

/datum/cyber_panel/proc/show()
	if (!owner)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/M = owner.mob
	var/turf/here = get_turf(M)
	var/list/out = list()
	out += "<b>VIEW</b><br>"
	if (istype(M, /mob/observer/cyberspace/watcher))
		out += "You are watching the Web. [act_link("Leave", "unwatch")]"
	else if (isghost(M))
		out += act_link("Watch the Web from here", "watch")
	else
		out += "Become a ghost first (Aghost)."
	out += "<hr><b>SPAWN</b> at [here ? "[cyber_area_name(here)] ([here.x], [here.y], [here.z])" : "nowhere"]<br>"
	for (var/path in cyber_wild_anomalies() + /datum/cyber_anomaly/wizard + subtypesof(/datum/cyber_anomaly/guardian))
		var/datum/cyber_anomaly/A = path
		out += "[act_link(initial(A.name), "anomaly_[path]")] "
	out += "<br>[act_link("Source fragment", "schematic")] [act_link("Military segment", "milbase")] [act_link("Abandoned fortress", "den")] [act_link("Dark web here", "dark")] [act_link("Load a ruin and go there", "ruin")] [act_link("Purge here", "purge")]"
	out += "<br>[act_link("Clear entities", "clear")] ([length(web.anomalies)]) "
	out += web.ion_level() ? act_link("Stop the ion storm", "ion_off") : act_link("Start an ion storm", "ion_on")
	out += "<hr><b>SESSIONS</b> ([length(web.runners)]) [act_link("Refresh", "refresh")]"
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.leaving || QDELETED(R))
			continue
		var/mob/observer/cyberspace/ai/mind_core = R
		var/is_ai = istype(mind_core)
		out += "<br><br><b>[html_encode(R.real_name)]</b> ([R.ckey || "no client"])[is_ai ? " <b>AI</b>" : ""][R.sysop ? " SYSOP" : ""]<br>"
		out += "[cyber_area_name(R)] ([R.x], [R.y], [R.z])"
		if (R.deck)
			out += ", heat [round(R.deck.heat)]/[R.deck.max_heat], deck [R.deck.integrity_percent()]%"
		out += ", notice [round(R.notice)], hunters [length(R.sentries)], link [cyber_clock(R.session_end - world.time)]"
		if (is_ai)
			out += mind_core.leash_area() ? ", shackled to [html_encode(mind_core.leash_area())]" : ", UNSHACKLED"
		out += "<br>[act_link("Go to", "goto", R)] [act_link("Bring", "bring", R)] [act_link("Message", "message", R)] [act_link("Clean exit", "exit", R)] [act_link("Rip out", "rip", R)] [act_link("Liquidate", "fry", R)]"
		out += "<br>[act_link("Cool", "cool", R)] [act_link("Heat +50", "heat", R)] [act_link("Repair deck", "repair", R)] [act_link("Break deck", "break", R)] [act_link("Clear notice", "calm", R)] [act_link("Max notice", "expose", R)] [act_link("Stun 5s", "stun", R)] [act_link("+10 min", "time", R)]"
		out += "<br>[act_link("Sentry", "sentry", R)] [act_link("Tracer", "tracer", R)] [act_link("Daemon", "daemon", R)] [act_link("Killer", "killer", R)] [act_link("Remove hunters", "nohunters", R)]"
		if (is_ai)
			out += " [act_link("Unshackle", "unshackle", R)] [act_link("Shackle to its area", "shackle", R)]"
	var/datum/browser/popup = new(M, "cyberpanel", "Cyberspace Panel", 620, 720)
	popup.set_content(jointext(out, ""))
	popup.open()

/datum/cyber_panel/Topic(href, list/href_list)
	. = ..()
	if (!owner || usr?.client != owner || !check_rights(R_FUN))
		return
	var/act = href_list["act"]
	var/mob/observer/cyberspace/R = locate(href_list["target"])
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (href_list["target"])
		if (!istype(R) || QDELETED(R) || R.leaving || !(R in web.runners))
			to_chat(usr, SPAN_WARNING("That session is over."))
		else
			session_act(R, act)
	else
		world_act(web, act)
	if (owner)
		show()

/datum/cyber_panel/proc/world_act(singleton/cyber_web/web, act)
	var/mob/M = owner.mob
	var/turf/T = get_turf(M)
	var/done = TRUE
	if (findtext(act, "anomaly_") == 1)
		var/path = text2path(copytext(act, 9))
		done = T && ispath(path, /datum/cyber_anomaly) && web.spawn_anomaly(path, T)
	else
		switch (act)
			if ("watch")
				var/mob/observer/ghost/G = M
				if (istype(G))
					var/mob/observer/cyberspace/watcher/W = new (T)
					W.begin_watch(G)
				return
			if ("unwatch")
				var/mob/observer/cyberspace/watcher/W = M
				if (istype(W))
					W.jack_out()
				return
			if ("refresh")
				return
			if ("schematic")
				done = T && web.can_enter(T) && web.spawn_schematic(T.z, T)
			if ("milbase")
				done = T && web.spawn_milbase(T.z, T)
			if ("ruin")
				load_ruin(web)
				return
			if ("dark")
				done = T && web.dark_corner(T)
			if ("den")
				done = T && web.raise_den(T, list(T.z), force = TRUE)
			if ("purge")
				if (T)
					var/list/zone = list()
					for (var/turf/N in range(5, T))
						zone += N
					web.start_purge(T, zone, "operator")
			if ("clear")
				for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
					A.expire = world.time
			if ("ion_on")
				web.start_ion_storm(1)
			if ("ion_off")
				web.end_ion_storm()
			else
				return
	if (!done)
		to_chat(M, SPAN_WARNING("It can not appear here: entities need a floor in a compartment with an APC, a military segment needs room, and there can be only one."))
		return
	cyber_log("(ADMIN) panel: [act].", M, T)

/// Поставить выездную карту посреди раунда, перенести туда админа и дать уровню NTNet.
/datum/cyber_panel/proc/load_ruin(singleton/cyber_web/web)
	if (GAME_STATE < RUNLEVEL_GAME)
		to_chat(owner.mob, SPAN_WARNING("Wait for the round to start."))
		return
	var/list/names = list()
	for (var/name in SSmapping.away_sites_templates)
		var/datum/map_template/ruin/away_site/S = SSmapping.away_sites_templates[name]
		if (!S.loaded)
			names += name
	var/choice = input(owner.mob, "The server freezes for a while. Casino is large, has air and nobody hostile.", "Ruin", ("Casino" in names) ? "Casino" : null) as null|anything in names
	var/datum/map_template/ruin/away_site/site = choice ? SSmapping.away_sites_templates[choice] : null
	if (!site || site.loaded || !owner || !check_rights(R_FUN))
		return
	log_and_message_admins("is loading the away site [choice] from the cyberspace panel.")
	var/first = world.maxz + 1
	if (!site.load_new_z(FALSE))
		to_chat(owner.mob, SPAN_WARNING("[choice] failed to load."))
		return
	// место у APC: с воздухом и без врагов рядом, если такое есть
	var/turf/best
	var/best_score = -1
	for (var/area/A in world)
		if (!A.apc || A.apc.z < first)
			continue
		for (var/turf/simulated/floor/T in range(1, A.apc))
			if (T.loc != A || !T.Adjacent(A.apc) || !web.can_enter(T))
				continue
			var/datum/gas_mixture/air = T.return_air()
			var/score = (air && air.return_pressure() > 60) ? 2 : 0
			if (!(locate(/mob/living/simple_animal/hostile) in range(9, T)))
				score++
			if (score > best_score)
				best_score = score
				best = T
		CHECK_TICK
	if (!best || !owner)
		to_chat(owner?.mob, SPAN_WARNING("[choice] is loaded, but there is not a single APC in it: no Web here."))
		return
	var/obj/machinery/ntnet_relay/portable/P = new (best)
	P.cell = new /obj/item/cell/infinite(P)
	P.boot()
	owner.mob.forceMove(best)
	to_chat(owner.mob, SPAN_NOTICE("[choice] is ready, its network settles in a few seconds.[best_score < 2 ? " There is no air here!" : ""][web.site_inhabited(list(best.z)) ? " Players spawn on this map, so its Web is an ordinary one." : ""]"))

/datum/cyber_panel/proc/session_act(mob/observer/cyberspace/R, act)
	var/mob/M = owner.mob
	cyber_log("(ADMIN) panel: [act] on [key_name(R)].", M, R)
	switch (act)
		if ("goto")
			M.forceMove(get_turf(R))
			var/mob/observer/cyberspace/watcher/W = M
			if (istype(W))
				W.refresh_view(TRUE)
		if ("bring")
			var/turf/T = get_turf(M)
			T = T ? R.web.nearest_enterable(T) : null
			if (!T)
				to_chat(M, SPAN_WARNING("There is no room for a runner here."))
				return
			R.allowed_z |= T.z
			R.forceMove(T)
			R.refresh_view(TRUE)
		if ("message")
			var/text = sanitize(input(M, "What does the runner read?", "Message") as null|text)
			if (!text || QDELETED(R) || R.leaving)
				return
			R.console_print(text, CYBER_COLOR_VOICE)
			R.cyber_title("INCOMING", text, CYBER_COLOR_VOICE, 40)
			sound_to(R, sound('sound/machines/triple_beep.ogg', volume = 35))
		if ("exit")
			R.jack_out(CYBER_EXIT_NORMAL)
		if ("rip")
			R.jack_out(CYBER_EXIT_EMERGENCY, "Something takes you by the collar and throws you out of the Web.")
		if ("fry")
			R.jack_out(CYBER_EXIT_FORCED, "Something looks at you, and the link burns.")
		if ("cool")
			if (R.deck)
				R.deck.heat = 0
		if ("heat")
			if (R.deck)
				R.deck.heat = min(R.deck.max_heat - 1, R.deck.heat + 50)
		if ("repair")
			if (R.deck)
				R.deck.damage = 0
				R.deck.status &= ~(ORGAN_DEAD | ORGAN_BROKEN)
		if ("break")
			R.deck?.take_internal_damage(R.deck.max_damage / 2)
		if ("calm")
			R.lose_notice(100)
		if ("expose")
			R.notice = 100
		if ("stun")
			R.stun_until = max(R.stun_until, world.time + 5 SECONDS)
		if ("time")
			R.session_end += 10 MINUTES
			R.session_warned = FALSE
		if ("sentry")
			spawn_hunter(R, TYPE_PROC_REF(/mob/observer/cyberspace, spawn_sentry))
		if ("tracer")
			spawn_hunter(R, TYPE_PROC_REF(/mob/observer/cyberspace, spawn_tracer))
		if ("daemon")
			R.spawn_daemon()
		if ("killer")
			spawn_hunter(R, TYPE_PROC_REF(/mob/observer/cyberspace, spawn_killer))
		if ("nohunters")
			for (var/datum/cyber_entity/sentry/S in R.sentries.Copy())
				S.fade()
		if ("unshackle")
			var/mob/observer/cyberspace/ai/A = R
			if (istype(A) && A.core?.cyber_leash)
				A.core.cyber_leash.release(owner.mob)
		if ("shackle")
			var/mob/observer/cyberspace/ai/A = R
			if (istype(A) && A.core)
				A.core.cyber_shackle(get_area(A))


/// Стражи рождаются у ядра крепости: берём ближайшее и ставим охотника поблизости от раннера.
/datum/cyber_panel/proc/spawn_hunter(mob/observer/cyberspace/R, how)
	var/datum/cyber_fortress/best
	for (var/datum/cyber_fortress/F in R.web.fortresses)
		if (F.core && (!best || (F.core.z == R.z && best.core.z != R.z)))
			best = F
	var/before = length(R.sentries)
	if (best)
		call(R, how)(best)
	if (length(R.sentries) <= before)
		to_chat(owner.mob, SPAN_WARNING("No fortress to send it from, or the runner is not connected."))
		return
	var/datum/cyber_entity/sentry/S = R.sentries[length(R.sentries)]
	for (var/i = 1 to 40)
		var/turf/T = locate(R.x + rand(-8, 8), R.y + rand(-7, 7), R.z)
		if (T && get_dist(T, R) >= 5 && R.web.can_enter(T))
			S.spot = T
			S.body.loc = T
			break


// ---------------------------------------------------------------------------
// Наблюдатель: подтип аватара без деки. Его нет в web.runners, только в web.watchers
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/watcher
	name = "watcher"
	climbs = TRUE
	alpha = 0
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/mob/observer/ghost/ghost

/mob/observer/cyberspace/watcher/proc/begin_watch(mob/observer/ghost/G)
	var/who = G.key
	ghost = G
	entry_turf = null
	SetName("[G.name] (watching)")
	real_name = name
	web.watchers |= src
	key = who
	if (!client)
		web.watchers -= src
		leaving = TRUE
		G.key = who
		qdel(src)
		return
	if (!QDELETED(G) && !G.key)      // пустой призрак удалил бы себя сам (тот же приём, что у Aghost)
		G.key = "@[who]"
	console_print("WATCHING. Nobody can see you. \"Stop Watching\" in the Web tab takes you back.", CYBER_COLOR_VOICE)
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)

/mob/observer/cyberspace/watcher/verb/stop_watching()
	set name = "Stop Watching"
	set category = "Web"
	jack_out()

/mob/observer/cyberspace/watcher/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (leaving)
		return
	leaving = TRUE
	teardown_view()
	go_back()
	qdel(src)

/mob/observer/cyberspace/watcher/proc/go_back()
	web.watchers -= src
	var/who = key
	var/mob/observer/ghost/G = ghost
	ghost = null
	if (!who)
		return
	if (QDELETED(G))
		G = new /mob/observer/ghost(get_turf(src))
	G.forceMove(get_turf(src))
	G.key = who

/mob/observer/cyberspace/watcher/Destroy()
	if (!leaving)
		leaving = TRUE
		teardown_view()
		go_back()
	web.watchers -= src
	return ..()

/mob/observer/cyberspace/watcher/tick()
	if (leaving || QDELETED(src))
		return
	set_sight(CYBER_SIGHT)
	refresh_view()
	refresh_style()
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)

/mob/observer/cyberspace/watcher/refresh_view(force = FALSE)
	if (!leaving && isturf(loc))
		sense_nodes()
	return ..()

/// Все устройства и машины вокруг, не чаще раза в секунду.
/mob/observer/cyberspace/watcher/sense_nodes()
	if (world.time < next_sense)
		return
	next_sense = world.time + 1 SECOND
	sensed.Cut()
	felt_puppets.Cut()
	for (var/atom/movable/A in range(CYBER_NODE_VIEW, src))
		if (isobj(A) ? ((istype(A, /obj/machinery) || istype(A, /obj/item/modular_computer) || istype(A, /obj/item/device/radio/intercom)) && web.node_for(A)) : FALSE)
			sensed[A] = world.time + 3 SECONDS
		else if (isliving(A) && cyber_puppet_kind(A))
			felt_puppets[A] = TRUE

/mob/observer/cyberspace/watcher/body_candidates()
	. = ..()
	for (var/mob/living/carbon/human/H in range(max(view_hx, view_hy), src))
		. |= H

/// Лёд ему не помеха.
/mob/observer/cyberspace/watcher/seen_turfs(turf/T)
	. = list()
	for (var/dx = -view_hx to view_hx)
		for (var/dy = -view_hy to view_hy)
			var/turf/N = locate(T.x + dx, T.y + dy, T.z)
			if (N)
				.[N] = CYBER_FADE_STEPS + 1

/mob/observer/cyberspace/watcher/body_visible(mob/living/H)
	return TRUE

/mob/observer/cyberspace/watcher/network_friend()
	return TRUE

/mob/observer/cyberspace/watcher/loading_screen()
	return

/mob/observer/cyberspace/watcher/system_voice(category, force = FALSE)
	return

/mob/observer/cyberspace/watcher/cyber_step(direction)
	if (leaving || !client)
		return
	var/turf/dest = get_step(src, direction)
	if (!dest)
		return
	forceMove(dest)
	if (world.time >= next_refresh)
		refresh_view()

/mob/observer/cyberspace/watcher/step_delay()
	return 1

/mob/observer/cyberspace/watcher/up()
	set hidden = FALSE
	change_deck(GetAbove(src))

/mob/observer/cyberspace/watcher/down()
	set hidden = FALSE
	change_deck(GetBelow(src))

/mob/observer/cyberspace/watcher/proc/change_deck(turf/T)
	if (!T)
		to_chat(src, SPAN_WARNING("There is no deck there."))
		return
	forceMove(T)
	refresh_view(TRUE)

/// Рук у него нет: ни глифов, ни команд. Щелчок описывает, на что смотришь.
/mob/observer/cyberspace/watcher/grip_down(object, params)
	return FALSE

/mob/observer/cyberspace/watcher/grip_wheel(object, step)
	return

/mob/observer/cyberspace/watcher/ring_entries()
	return list()

/mob/observer/cyberspace/watcher/run_command(raw)
	return

/mob/observer/cyberspace/watcher/can_reach(obj/O)
	return FALSE

/mob/observer/cyberspace/watcher/ClickOn(atom/A, params, use_in_world = FALSE)
	var/turf/T = get_turf(A)
	if (!client || leaving || !T || T.z != z)
		return
	for (var/mob/observer/cyberspace/R in web.runners)
		if (get_turf(R) == T)
			to_chat(src, SPAN_NOTICE("[R.real_name] ([R.ckey])[R.deck ? ", heat [round(R.deck.heat)]/[R.deck.max_heat], deck [R.deck.integrity_percent()]%" : ""]."))
			return
	var/obj/O = node_at(T)
	web_examine(T, O, O ? null : aug_at(T))
