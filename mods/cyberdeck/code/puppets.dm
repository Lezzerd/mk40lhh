// ---------------------------------------------------------------------------
// ПЕРЕХВАТ МАШИН. Раннер вселяется в машину прямо из Сети и возвращается обратно в
// аватар. Цели раскрывает PING (NID в скобках), перехват -- HIJACK <NID> или клик.
//
//  * БОТЫ (секьюритроны, клинботы...). Клиент остаётся в аватаре, глаз -- на боте.
//    Можно только ездить и проигрывать фразы, которые бот говорит сам
//    (cyber_phrases()). Его ИИ на это время молчит. Отпущенный стоит CYBER_BOT_DAZE,
//    потом едет туда, откуда его увели, и берётся за прежнее.
//  * БОРГ-ОБОЛОЧКА: каркас борга с платой B.O.R.I.S. (сборка и плата -- mods/ai).
//    Первый взлом записывает оболочку за декой: ИИ и чужие раннеры в неё больше не
//    войдут, а хозяин входит командой SHELL откуда угодно. Обычных боргов не трогаем.
//    Стереть запись -- мультитулом по открытой панели; гибель деки стирает её сама.
//  * ЭКЗОКОСТЮМЫ, пустые и с пилотом. Внутрь садится /mob/living/cyber_pilot; живой
//    пилот заперт, его приборы погашены, клики и рычаги не работают. Он может вырвать
//    линк (Cut Remote Link), а до конца взлома -- просто выключить питание.
//
// Связь рвут: ЭМИ, сброс антивируса, гибель/обесточивание машины, пропажа NTNet,
// перегрев деки, беда с телом раннера. Сам аватар всё это время стоит в Сети.
// ---------------------------------------------------------------------------
#define CYBER_HIJACK_RANGE       8
#define CYBER_HIJACK_BOT         (4 SECONDS)
#define CYBER_HIJACK_SHELL       (10 SECONDS)
#define CYBER_HIJACK_MECH        (10 SECONDS)
#define CYBER_HIJACK_PILOTED     (18 SECONDS)
#define CYBER_CUT_LINK_TIME      (15 SECONDS)
#define CYBER_REWIRE_TIME        (8 SECONDS)
#define CYBER_PUPPET_COLOR       "#dc6cc0"
#define CYBER_BOT_SPEAK_DELAY    (3 SECONDS)
#define CYBER_BOT_DAZE           (20 SECONDS)   // столько бот стоит, когда раннер его отпустил

/mob/living
	/// раннер, который сейчас управляет этой машиной
	var/mob/observer/cyberspace/cyber_session

/mob/living/silicon/robot
	/// дека, за которой записана оболочка
	var/obj/item/organ/internal/augment/active/cyberdeck/cyber_owner

/mob/living/exosuit
	/// "пилот", в котором сидит раннер
	var/mob/living/cyber_pilot/cyber_link
	/// орудие, которое раннер выбрал под левую кнопку; под правой -- парное ему
	var/cyber_main

/obj/item/organ/internal/augment/active/cyberdeck
	var/list/shells = list()

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	for (var/mob/living/silicon/robot/R in shells.Copy())
		R.cyber_unbind()
	return ..()


// ---------------------------------------------------------------------------
// Цели
// ---------------------------------------------------------------------------
/// "bot" / "shell" / "mech" или null, если машину нельзя перехватить в принципе.
/proc/cyber_puppet_kind(mob/living/M)
	if (istype(M, /mob/living/bot))
		return "bot"
	if (istype(M, /mob/living/exosuit))
		return "mech"
	var/mob/living/silicon/robot/R = M
	if (istype(R) && R.shell)
		return "shell"

/singleton/cyber_web
	/// машина -> до какого времени она раскрыта пингом (для всех)
	var/list/puppets_seen = list()
	var/list/puppet_nids = list()

/singleton/cyber_web/proc/puppet_nid(mob/living/M)
	var/key = "\ref[M]"
	. = puppet_nids[key]
	if (!.)
		var/prefix = "BT"
		switch (cyber_puppet_kind(M))
			if ("shell")
				prefix = "SH"
			if ("mech")
				prefix = "EX"
		do
			. = "[prefix][rand(1000, 9999)]"
		while (used_nids[.])
		used_nids[.] = TRUE
		puppet_nids[key] = .

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/mob/observer/cyberspace/R in runners.Copy())
		if (R.puppet && P.has_turf(R.puppet))
			R.release_puppet("an antivirus purge burned the uplink")


/mob/observer/cyberspace
	/// перехваченная машина
	var/mob/living/puppet
	/// моб, в котором сидит клиент (оболочка или /mob/living/cyber_pilot); у ботов -- null
	var/mob/living/remote
	var/puppet_mind_name
	var/fast_return = FALSE
	var/puppet_hot = FALSE
	var/puppet_net_warned = FALSE
	var/list/known_puppets = list()
	var/list/shown_puppets = list()
	var/mob/living/hijack_target
	var/hijack_until = 0
	var/next_phrase = 0
	var/obj/screen/cyber_button/speak/hud_speak
	var/obj/screen/cyber_button/to_web/hud_to_web

/obj/screen/cyber_button/speak
	name = "voice"
	action_id = "speak"
	screen_loc = "CENTER,CENTER+1"
	maptext_width = 128
	maptext_x = -48

/obj/screen/cyber_button/speak/Initialize()
	. = ..()
	set_look("petal_voice", CYBER_PUPPET_COLOR)

/// Шнур возврата: висит на экране оболочки и экзокостюма.
/obj/screen/cyber_button/to_web
	name = "cord"
	screen_loc = "EAST-1,CENTER"
	var/mob/observer/cyberspace/session

/obj/screen/cyber_button/to_web/Initialize()
	. = ..()
	set_look("hand_cord", CYBER_PUPPET_COLOR)

/obj/screen/cyber_button/to_web/Click()
	if (session && usr == session.remote)
		session.release_puppet()
	return TRUE

/obj/screen/cyber_button/to_web/Destroy()
	session = null
	return ..()

/mob/living/proc/cyber_return_to_web()
	set name = "Return to the Web"
	set category = "Web"
	var/mob/observer/cyberspace/C = cyber_session
	if (C && C.remote == src)
		C.release_puppet()


// ---------------------------------------------------------------------------
// Показ в Сети
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/do_ping()
	. = ..()
	var/found = 0
	for (var/mob/living/M in get_area(src))
		if (!ping_covers(M.loc) || !cyber_puppet_kind(M))
			continue
		web.puppets_seen[M] = world.time + CYBER_DETECT_TIME
		found++
	if (found)
		console_print("PING: [found] machine\s with an open uplink. HIJACK &lt;NID&gt; to take one over.", CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_puppets)

/mob/observer/cyberspace
	/// машины, которые раннер чует сам, без пинга (ИИ)
	var/list/felt_puppets = list()

/// Своя оболочка видна хозяину всегда.
/mob/observer/cyberspace/proc/sees_puppet(mob/living/M)
	if (QDELETED(M))
		return FALSE
	var/mob/living/silicon/robot/R = M
	return web.puppets_seen[M] > world.time || felt_puppets[M] || hijack_target == M || (istype(R) && deck && R.cyber_owner == deck)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	var/list/cands = web.puppets_seen.Copy()
	cands |= felt_puppets
	if (deck)
		cands |= deck.shells
	if (hijack_target)
		cands |= hijack_target
	for (var/mob/living/M in cands)
		if (QDELETED(M))
			web.puppets_seen -= M
			continue
		if (!sees_puppet(M) || M.z != z || !isturf(M.loc) || get_dist(src, M) > CYBER_NODE_VIEW)
			continue
		known_puppets[M] = world.time + CYBER_KNOWN_TIME
		var/mob/living/silicon/robot/R = M
		var/mine = istype(R) && R.cyber_owner && R.cyber_owner == deck
		var/col = mine ? CYBER_COLOR_LINKED : (M.cyber_session ? CYBER_COLOR_BREACHED : CYBER_PUPPET_COLOR)
		var/key = "\ref[M]-[col]"
		keep[key] = TRUE
		if (shown_puppets[key])
			continue
		var/image/I = image(CYBER_ICON, M, "puppet_[cyber_puppet_kind(M)]")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_ACTOR
		I.color = col
		I.pixel_x = -M.default_pixel_x
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		var/image/label = image(loc = M)
		label.plane = CYBER_PLANE_TEXT
		label.color = col
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, web.puppet_nid(M), 30)
		I.overlays += label
		shown_puppets[key] = I
		client.images += I
		I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
		animate(I, transform = matrix(), time = 4, easing = BACK_EASING | EASE_OUT)
	prune(shown_puppets, keep)

/mob/observer/cyberspace/proc/puppet_at(turf/T)
	for (var/mob/living/M in T)
		if (cyber_puppet_kind(M) && sees_puppet(M))
			return M

/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (client && !leaving && !web_suspended && A)
		var/turf/T = get_turf(A)
		var/mob/living/M = (T && T.z == z) ? puppet_at(T) : null
		if (M)
			var/list/mods = params2list(params)
			if (mods["shift"])
				to_chat(src, SPAN_NOTICE(describe_puppet(M)))
			else
				click_puppet(M)
			return
	return ..()

/mob/observer/cyberspace/proc/describe_puppet(mob/living/M)
	var/mob/living/silicon/robot/R = M
	. = "[web.puppet_nid(M)]  [uppertext(M.name)]  [cyber_bearing(src, M)]"
	if (istype(R) && R.cyber_owner)
		. += (R.cyber_owner == deck) ? "  YOURS" : "  BOUND TO ANOTHER DECK"
	if (M.cyber_session)
		. += "  UNDER REMOTE CONTROL"
	var/mob/living/exosuit/E = M
	if (istype(E))
		. += LAZYLEN(E.pilots) ? "  PILOTED" : "  EMPTY"
		. += web.proxy_covering(E) ? "  IN SEED REACH" : "  OUT OF SEED REACH"

/mob/observer/cyberspace/console_scan()
	. = ..()
	for (var/mob/living/M in known_puppets.Copy())
		if (QDELETED(M) || known_puppets[M] < world.time)
			known_puppets -= M
		else if (M.z == z && get_dist(src, M) <= CYBER_NODE_VIEW)
			console_print(describe_puppet(M), CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("hijack")
			var/mob/living/M = puppet_by_nid(args_list)
			if (M)
				start_hijack(M)
			return TRUE
		if ("shell", "shells")
			console_shell(args_list)
			return TRUE
		if ("speak")
			bot_speak(length(args_list) ? text2num(args_list[1]) : null)
			return TRUE
	return ..()

/mob/observer/cyberspace/proc/puppet_by_nid(list/args_list)
	if (!length(args_list))
		console_error("Usage: hijack &lt;NID&gt;")
		return null
	var/id = uppertext(args_list[1])
	for (var/mob/living/M in known_puppets | deck.shells)
		if (!QDELETED(M) && (known_puppets[M] > world.time || (M in deck.shells)) && web.puppet_nid(M) == id)
			return M
	console_error("Unknown machine '[html_encode(id)]'. PING to discover bots, shells and exosuits.")
	return null

/// SHELL: список своих оболочек; с NID или при единственной оболочке -- вход.
/mob/observer/cyberspace/proc/console_shell(list/args_list)
	var/list/mine = list()
	for (var/mob/living/silicon/robot/R in deck.shells)
		if (!QDELETED(R))
			mine += R
	if (!length(mine))
		console_error("No shell is bound to your deck. HIJACK a cyborg shell with a B.O.R.I.S. module first.")
		return
	if (!length(args_list) && length(mine) > 1)
		for (var/mob/living/silicon/robot/R in mine)
			console_print("[web.puppet_nid(R)]  [R.name]  [cyber_area_name(R)]  [puppet_denial(R) || "READY"]", CYBER_COLOR_LINKED)
		return
	var/mob/living/silicon/robot/R = length(args_list) ? puppet_by_nid(args_list) : mine[1]
	if (!R)
		return
	if (!(R in mine))
		console_error("That machine is not yours. HIJACK it.")
		return
	start_hijack(R)


// ---------------------------------------------------------------------------
// Взлом
// ---------------------------------------------------------------------------
/// Почему машину сейчас нельзя занять; null -- можно.
/mob/observer/cyberspace/proc/puppet_denial(mob/living/M)
	if (QDELETED(M) || M.stat == DEAD)
		return "NO SIGNAL"
	if (M.cyber_session)
		return "ANOTHER RUNNER IS INSIDE"
	if (!web.ntnet_on(get_z(M)))
		return "NO NTNET THERE"
	switch (cyber_puppet_kind(M))
		if ("bot")
			var/mob/living/bot/B = M
			if (!B.on)
				return "SWITCHED OFF"
			if (B.client)
				return "OCCUPIED"
		if ("shell")
			var/mob/living/silicon/robot/R = M
			if (R.cyber_owner && R.cyber_owner != deck)
				return "BOUND TO ANOTHER DECK"
			if (R.lockcharge)
				return "LOCKED DOWN"
			if (!R.cell || R.cell.charge <= 0 || !R.has_power)
				return "NO POWER"
		if ("mech")
			var/mob/living/exosuit/E = M
			if (!E.body || !E.head || !E.body.cell || E.body.cell.charge <= 50)
				return "NO POWER"
			if (E.maintenance_protocols)
				return "MAINTENANCE PROTOCOLS ACTIVE"
			if (LAZYLEN(E.pilots) && E.power != MECH_POWER_ON)
				return "THE PILOT HAS CUT THE POWER"
		else
			return "NOT A REMOTE MACHINE"
	return null

/mob/observer/cyberspace/proc/start_hijack(mob/living/M)
	if (web_suspended)
		console_error("Stop the device session first.")
		return
	if (hijack_target)
		console_error("A hijack is already running.")
		return
	var/denial = puppet_denial(M)
	if (denial)
		console_error("HIJACK refused: [denial].")
		return
	var/mob/living/silicon/robot/R = M
	if (istype(R) && R.cyber_owner == deck)   // своя оболочка: сразу и с любого места
		enter_puppet(M)
		return
	if (M.z != z || get_dist(src, M) > CYBER_HIJACK_RANGE)
		console_error("The machine is out of range ([CYBER_HIJACK_RANGE] tiles).")
		return
	var/mob/living/exosuit/E = M
	if (istype(E) && !needs_no_proxy && !web.proxy_covering(E))
		console_error("HIJACK refused: no proxy covers that exosuit. Lure it into one, or plant it closer.")
		return
	var/duration = CYBER_HIJACK_BOT
	var/heat = 15
	if (istype(R))
		duration = CYBER_HIJACK_SHELL
		heat = 25
	else if (istype(E))
		duration = LAZYLEN(E.pilots) ? CYBER_HIJACK_PILOTED : CYBER_HIJACK_MECH
		heat = 30
	if (!deck.can_take(heat))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(heat)
	hijack_target = M
	hijack_until = world.time + duration
	console_print("HIJACKING [web.puppet_nid(M)] ([M.name]): [duration / 10]s. Stay within [CYBER_HIJACK_RANGE] tiles.", CYBER_PUPPET_COLOR)
	sound_to(src, sound('sound/machines/dotprinter.ogg', volume = 25))
	refresh_view(TRUE)
	hijack_step()

/mob/observer/cyberspace/proc/hijack_step()
	if (QDELETED(src) || leaving || !hijack_target)
		return
	var/mob/living/M = hijack_target
	var/denial = puppet_denial(M)
	if (!denial && web_suspended)
		denial = "INTERRUPTED"
	if (!denial && (M.z != z || get_dist(src, M) > CYBER_HIJACK_RANGE))
		denial = "OUT OF RANGE"
	if (!denial && istype(M, /mob/living/exosuit) && !needs_no_proxy && !web.proxy_covering(M))
		denial = "OUT OF SEED REACH"
	if (denial)
		hijack_target = null
		console_error("HIJACK broken: [denial].")
		return
	if (world.time < hijack_until)
		if (!istype(M, /mob/living/exosuit))
			cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, prob(35))
		data_stream_fx(get_turf(M), CYBER_PUPPET_COLOR, 4)
		addtimer(new Callback(src, PROC_REF(hijack_step)), 1 SECOND)
		return
	hijack_target = null
	system_voice("hijack", TRUE)
	enter_puppet(M)


// ---------------------------------------------------------------------------
// Вселение и возврат
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/enter_puppet(mob/living/M)
	if (leaving || puppet || !puppet_mind() || puppet_denial(M))
		return FALSE
	abort_job()
	stop_device_session(TRUE)
	puppet = M
	M.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("took remote control of \the [M] from cyberspace.", operator_mob() || src, get_turf(M))
	if (!istype(M, /mob/living/exosuit))   // взлом экзокостюма снаружи не виден
		cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, TRUE)
	playsound(get_turf(M), 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	switch (cyber_puppet_kind(M))
		if ("bot")
			enter_bot(M)
		if ("shell")
			enter_shell(M)
		if ("mech")
			enter_mech(M)
	return TRUE

/mob/observer/cyberspace
	/// экзокостюм берётся и без прокси (ИИ)
	var/needs_no_proxy = FALSE

/// Чьими руками ведётся машина: тело раннера, ядро ИИ.
/mob/observer/cyberspace/proc/operator_mob()
	return body

/// Разум, который машина берёт взаймы. Тела у него может уже и не быть (engram.dm).
/mob/observer/cyberspace/proc/puppet_mind()
	var/mob/living/who = operator_mob()
	return who ? who.mind : null

/// Пересадить клиента из аватара. Разум остаётся разумом тела: машина берёт его взаймы.
/mob/observer/cyberspace/proc/possess(mob/living/T)
	close_console_window()
	teardown_view()
	web_suspended = TRUE
	remote = T
	var/datum/mind/D = puppet_mind()
	puppet_mind_name = D ? D.name : null
	T.mind = D
	T.ckey = ckey
	T.verbs |= /mob/living/proc/cyber_return_to_web
	hud_to_web = new
	hud_to_web.session = src
	if (T.client)
		T.client.screen |= hud_to_web
		cyber_jack_out_fx(T.client, FALSE)
		sound_to(T, sound('sound/effects/phasein.ogg', volume = 35))
	to_chat(T, "<span style='color: [CYBER_PUPPET_COLOR]; font-family: monospace; font-size: 120%;'><b>UPLINK ESTABLISHED</b> :: [puppet.name]</span>")

/// Вернуть раннера из машины: в аватар или (to_body) сразу в тело.
/mob/observer/cyberspace/proc/release_puppet(reason, to_body = FALSE)
	if (!puppet)
		return
	var/mob/living/M = puppet
	var/mob/living/T = remote
	puppet = null
	if (!QDELETED(M) && !istype(M, /mob/living/exosuit))
		cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, reason ? TRUE : FALSE)
	M.cyber_session = null
	if (!T)
		leave_bot(M, to_body)
	else
		if (T.client && hud_to_web)
			T.client.screen -= hud_to_web
		QDEL_NULL(hud_to_web)
		T.verbs -= /mob/living/proc/cyber_return_to_web
		var/mob/living/exosuit/E = M
		if (istype(E))
			E.cyber_unlink()          // пока клиент ещё внутри: мех убирает с экрана свои приборы
		var/datum/mind/D = T.mind
		T.mind = null
		if (D)
			if (puppet_mind_name)
				D.name = puppet_mind_name   // борг переименовывает разум вместе с собой
			if (D == puppet_mind())
				D.current = operator_mob()
				D.active = FALSE
			else
				SSticker.minds -= D
		web_suspended = FALSE
		remote = null
		var/mob/home = (to_body && body) ? body : src
		if (T.ckey)
			fast_return = TRUE
			home.ckey = T.ckey
			fast_return = FALSE
		if (istype(T, /mob/living/cyber_pilot))
			qdel(T)
	if (reason)
		var/mob/listener = (to_body && body) || src
		to_chat(listener, SPAN_DANGER("UPLINK LOST: [reason]."))
		sound_to(listener, sound('sound/machines/sensors/contact_lost.ogg', volume = 35))
	if (!leaving && !to_body)
		console_print("UPLINK CLOSED. You are back in the Web.", CYBER_PUPPET_COLOR)

/// Возврат из машины -- без заставки: Веб уже загружен.
/mob/observer/cyberspace/loading_screen()
	if (!fast_return)
		return ..()
	command_flash()
	cyber_shake(3, 5)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving)
		hijack_target = null
		if (puppet)
			release_puppet(null, TRUE)
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && puppet)
		puppet_tick()

/// Нагрев за CYBER_TICK (дека за это время остывает на 1).
/mob/observer/cyberspace/proc/puppet_heat()
	var/mob/living/exosuit/E = puppet
	if (istype(E))
		return LAZYLEN(E.pilots) > 1 ? 1.6 : 1.3   // живой пилот сопротивляется
	return 0.5

/mob/observer/cyberspace/proc/puppet_tick()
	if (remote && !remote.client)
		web_kick(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")
		return
	var/lost = puppet_lost()
	if (lost)
		release_puppet(lost)
		return
	deck.add_heat(puppet_heat())
	if (deck.heat >= deck.max_heat)
		deck.heat = deck.max_heat
		release_puppet("your deck has overheated")
		return
	var/mob/listener = remote || src
	if (!puppet_hot && deck.heat > deck.max_heat * 0.8)
		puppet_hot = TRUE
		to_chat(listener, SPAN_DANGER("Your deck is close to overheating. The uplink will drop soon."))
		sound_to(listener, sound('sound/machines/twobeep.ogg', volume = 35))
	if (remote && net_lost_at && !puppet_net_warned)
		puppet_net_warned = TRUE
		to_chat(remote, SPAN_DANGER("<font size=3>NTNET CARRIER LOST at your avatar.</font> The Web is about to fold and throw you out."))
		sound_to(remote, sound('sound/ambience/bsd_alarm.ogg', volume = 35))
	if (remote && hud_to_web)
		hud_to_web.set_look("hand_cord", BlendRGB(CYBER_PUPPET_COLOR, "#ff3b30", clamp(deck.heat / deck.max_heat, 0, 1)))   // шнур раскаляется вместе с декой
		remote.client.screen |= hud_to_web

/mob/observer/cyberspace/proc/puppet_lost()
	if (QDELETED(puppet) || puppet.stat == DEAD)
		return "the machine is destroyed"
	if (!web.ntnet_on(get_z(puppet)))
		return "the machine left NTNet coverage"
	var/mob/living/bot/B = puppet
	if (istype(B) && !B.on)
		return "the bot was switched off"
	var/mob/living/silicon/robot/R = puppet
	if (istype(R))
		if (R.lockcharge)
			return "the shell was locked down"
		if (!R.has_power)
			return "the shell has no power"
	var/mob/living/exosuit/E = puppet
	if (istype(E) && (!E.body || !E.body.cell || E.body.cell.charge <= 0))
		return "the exosuit has no power"
	return null

/mob/living/emp_act(severity)
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("an electromagnetic pulse tore the uplink")


// ---------------------------------------------------------------------------
// Знак в реальном мире: перехваченных ботов видно
// ---------------------------------------------------------------------------
/obj/effect/cyber_hijack
	name = "remote uplink"
	icon = CYBER_ICON
	icon_state = "hijack"
	color = CYBER_PUPPET_COLOR
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	anchored = TRUE
	pixel_y = 14
	vis_flags = VIS_INHERIT_ID

/mob/living
	var/obj/effect/cyber_hijack/cyber_mark

/mob/living/proc/cyber_set_mark(on)
	if (on && !cyber_mark)
		cyber_mark = new (null)
		cyber_mark.pixel_x = -default_pixel_x
		vis_contents += cyber_mark
	else if (!on && cyber_mark)
		vis_contents -= cyber_mark
		QDEL_NULL(cyber_mark)


// ---------------------------------------------------------------------------
// БОТЫ
// ---------------------------------------------------------------------------
/// Слышит то, что говорят рядом с ботом.
/obj/effect/cyber_ear/bot
	name = "bot microphone"

/obj/effect/cyber_ear/bot/hear_talk(mob/M, msg, verb = "says", datum/language/speaking = null)
	if (!owner || M == owner || M == owner.puppet || get_dist(src, M) > hear_range)
		return
	var/mob/living/L = M
	var/voice = istype(L) ? L.GetVoice() : M.name
	to_chat(owner, "<span class='radio'>\[BOT\] <b>[voice]</b> [verb], \"[msg]\"</span>")

/mob/observer/cyberspace/proc/enter_bot(mob/living/bot/B)
	device_kind = "bot"
	if (istype(src, /mob/observer/cyberspace/ai))      // у ИИ свои приказы (ai_army.dm)
		B.cyber_forget_home()
	else if (!B.cyber_home && !B.cyber_lord)
		B.cyber_home = get_turf(B)
	B.resetTarget()
	B.patrol_path = list()
	B.cyber_set_mark(TRUE)
	suspend_web()
	ear = new /obj/effect/cyber_ear/bot (get_turf(B), src, 5)
	if (client)
		client.perspective = EYE_PERSPECTIVE
		client.eye = B
		if (!hud_speak)
			hud_speak = new
		client.screen |= hud_stop
		client.screen |= hud_speak
		cycle_phrase(0)
	console_print("You are \the [B].", CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/proc/leave_bot(mob/living/bot/B, to_body)
	if (!QDELETED(B))
		B.cyber_set_mark(FALSE)
		if (B.cyber_home)
			B.resetTarget()
			B.patrol_path = list()
			B.cyber_daze_until = world.time + CYBER_BOT_DAZE
	device_kind = null
	QDEL_NULL(ear)
	if (client)
		client.screen -= hud_stop
		client.screen -= hud_speak
		client.perspective = MOB_PERSPECTIVE
		client.eye = src
	QDEL_NULL(hud_speak)
	if (to_body)
		web_suspended = FALSE
	else
		resume_web()

/mob/observer/cyberspace/stop_device_session(silent = FALSE)
	if (device_kind == "bot")
		release_puppet()
		return
	return ..()

/mob/observer/cyberspace/check_device_session()
	if (device_kind == "bot")   // за ботом следит puppet_tick()
		return
	return ..()

/mob/observer/cyberspace/hud_press(action, slot)
	if (action == "speak" && !leaving)
		bot_speak()
		return
	return ..()

/mob/observer/cyberspace/step_delay()
	if (device_kind == "bot")
		return 4
	return ..()

/mob/observer/cyberspace/cyber_step(direction)
	if (device_kind != "bot")
		return ..()
	var/mob/living/bot/B = puppet
	if (leaving || !istype(B) || B.buckled || !isturf(B.loc))
		return
	if (direction & (direction - 1))   // бот ездит только по прямой
		direction &= (EAST | WEST)
	step(B, direction)
	if (ear && !QDELETED(B))
		ear.forceMove(get_turf(B))

/mob/observer/cyberspace/proc/bot_speak(number)
	var/mob/living/bot/B = puppet
	if (!istype(B))
		console_error("You are not in a bot.")
		return
	var/list/phrases = B.cyber_phrases()
	if (isnull(number))
		number = min(phrase_index, length(phrases))   // выбрано колесом (petals.dm)
	if (!number || number < 1 || number > length(phrases) || puppet != B || leaving)
		return
	if (world.time < next_phrase)
		to_chat(src, SPAN_WARNING("The speaker is still busy."))
		return
	next_phrase = world.time + CYBER_BOT_SPEAK_DELAY
	var/list/P = phrases[phrases[round(number)]]
	if (P["say"])
		B.say(P["say"])
	if (P["emote"])
		B.custom_emote(2, P["emote"])
	if (P["sound"])
		playsound(B.loc, P["sound"], 50, FALSE)
	log_say("[ckey]/[real_name] (via web, bot [B] at [cyber_area_name(B)]): [phrases[round(number)]]", src)

/mob/living/bot
	/// где он стоял, когда его увёл раннер, и до какого времени приходит в себя
	var/turf/cyber_home
	var/cyber_daze_until = 0
	var/cyber_lost = 0

/mob/living/bot/proc/cyber_forget_home()
	cyber_home = null
	cyber_daze_until = 0
	cyber_lost = 0

/mob/living/bot/handleAI()
	if (cyber_session || cyber_daze_until > world.time)
		return
	if (!cyber_home)
		return ..()
	if (cyber_daze_until)
		cyber_daze_until = 0
		visible_message(SPAN_NOTICE("\The [src] shudders and looks around."))
	if (target || loc == cyber_home || z != cyber_home.z || cyber_lost >= 5)   // дома, занят делом или дороги нет
		cyber_forget_home()
		return ..()
	cyber_go_home()

/// Назад на свой пост: там он и возьмётся за прежнее.
/mob/living/bot/proc/cyber_go_home()
	if (!length(patrol_path) || patrol_path[length(patrol_path)] != cyber_home)
		patrol_path = get_path_to(src, cyber_home, max_patrol_dist, id = botcard) || list()
		if (!length(patrol_path))
			cyber_lost++
			return
	var/turf/was = loc
	for (var/i = 1 to 3)
		if (QDELETED(src) || cyber_session || cyber_lord || !cyber_home || loc == cyber_home)
			return
		makeStep(patrol_path)
		sleep(5)
	if (loc == was)                              // упёрся: другой дорогой
		patrol_path = list()
		cyber_lost++
	else
		cyber_lost = 0

/mob/living/bot/makeStep(list/path)
	if (cyber_session)
		return 0
	return ..()

/mob/living/bot/turn_off()
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("the bot was switched off")

/mob/living/bot/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the bot is destroyed")
	cyber_set_mark(FALSE)
	return ..()

/// Что бот умеет произносить: "название" -> list("say" / "emote" / "sound"). Только его собственные фразы.
/mob/living/bot/proc/cyber_phrases()
	return list(
		"Beep" = list("emote" = "beeps.", "sound" = 'sound/machines/twobeep.ogg'),
		"Buzz" = list("emote" = "buzzes.", "sound" = 'sound/machines/buzz-sigh.ogg'))

/mob/living/bot/secbot/cyber_phrases()
	return list(
		"Infraction alert" = list("say" = "Level [rand(4, 9)] infraction alert!"),
		"Down on the floor!" = list("say" = "Down on the floor! You have 5 seconds to comply.", "sound" = 'sound/voice/bfreeze.ogg'),
		"Criminal detected" = list("sound" = 'sound/voice/bcriminal.ogg'),
		"Justice" = list("sound" = 'sound/voice/bjustice.ogg'),
		"Freeze" = list("sound" = 'sound/voice/bfreeze.ogg'))

/mob/living/bot/medbot/cyber_phrases()
	. = list()
	for (var/line in list("I want to help!", "You appear to be injured!", "Hold on, I'm coming.", "All patched up!", "An apple a day keeps me away.", "Feel better soon!", "No! NO!", "Live, damnit! LIVE!", "Radar, put a mask on!", "There's always a catch, and it's the best there is.", "I knew it, I should've been a plastic surgeon.", "What kind of infirmary is this? Everyone's dropping like dead flies.", "Delicious!"))
		.[line] = list("say" = line)

/mob/living/bot/cleanbot/cyber_phrases()
	return list(
		"Boop" = list("sound" = 'sound/machines/boop1.ogg'),
		"Boop, lower" = list("sound" = 'sound/machines/boop2.ogg'))

/mob/living/bot/floorbot/cyber_phrases()
	return list("Excited booping" = list("emote" = "makes an excited booping beeping sound!"))

/mob/living/bot/mulebot/cyber_phrases()
	return list(
		"Chime" = list("emote" = "makes a chiming sound.", "sound" = 'sound/machines/chime.ogg'),
		"Sighing buzz" = list("emote" = "makes a sighing buzz.", "sound" = 'sound/machines/buzz-sigh.ogg'))


// ---------------------------------------------------------------------------
// БОРГ-ОБОЛОЧКА
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/enter_shell(mob/living/silicon/robot/R)
	var/fresh = (R.cyber_owner != deck)
	if (fresh)
		R.cyber_bind(deck)
	possess(R)
	if (fresh)
		to_chat(R, SPAN_NOTICE("<b>This shell is yours now.</b> Nobody else can enter it. Type SHELL in the Web console to come back from anywhere under NTNet."))
	to_chat(R, SPAN_NOTICE("The laws in its memory were written for an AI. They do not bind you."))

/mob/living/silicon/robot/proc/cyber_bind(obj/item/organ/internal/augment/active/cyberdeck/D)
	if (AiHolder && AiHolder.MyAI)
		var/mob/living/silicon/ai/A = AiHolder.MyAI
		to_chat(src, SPAN_DANGER("Something is inside the shell with you. It is faster."))
		dropAiBack()
		A.Controlling = null
	for (var/mob/living/silicon/ai/A in GLOB.silicon_mobs)   // иначе ИИ при гибели утащит чужого игрока
		if (A.Controlling == src)
			A.Controlling = null
	verbs -= /mob/proc/ExitMobHolder
	unregisterShell()
	shell_link = null
	lawupdate = FALSE
	disconnect_from_ai()
	cyber_owner = D
	D.shells |= src

/mob/living/silicon/robot/proc/cyber_unbind()
	if (!cyber_owner)
		return
	cyber_owner.shells -= src
	cyber_owner = null
	if (cyber_session)
		cyber_session.release_puppet("the shell's memory was wiped")
	if (!QDELETED(src) && stat != DEAD)
		registerShell()

/mob/living/silicon/robot/attack_ai(mob/living/silicon/ai/ai)
	if (shell && cyber_owner)
		to_chat(ai, SPAN_WARNING("Access denied. The shell answers to someone else."))
		return
	return ..()

/mob/living/silicon/robot/assume_AI_control(mob/living/silicon/ai/ai)
	if (cyber_owner)
		return
	return ..()

/mob/living/silicon/robot/death(gibbed, deathmessage, show_dead_message)
	if (cyber_session)
		cyber_session.release_puppet("the shell is destroyed")
	return ..()

/mob/living/silicon/robot/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the shell is destroyed")
	if (cyber_owner)
		cyber_owner.shells -= src
		cyber_owner = null
	return ..()

/mob/living/silicon/robot/use_tool(obj/item/tool, mob/user, list/click_params)
	if (shell && cyber_owner && opened && isMultitool(tool))
		user.visible_message(SPAN_NOTICE("\The [user] starts wiping \the [src]'s uplink memory with \the [tool]."), SPAN_NOTICE("You start wiping \the [src]'s uplink memory."))
		if (do_after(user, CYBER_REWIRE_TIME, src) && cyber_owner && opened && user.use_sanity_check(src, tool))
			cyber_unbind()
			to_chat(user, SPAN_NOTICE("The uplink diode goes dark."))
		return TRUE
	return ..()

/mob/living/silicon/robot/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (shell && cyber_owner && distance <= 2)
		to_chat(user, SPAN_WARNING("The uplink diode glows magenta."))

// Оболочка -- только руки. Доступа у неё нет ни к чему, а навыки приносит тот, кто внутри: у ИИ свои,
// у раннера -- его собственные, вместе с чипами.
/mob/living/silicon/robot/GetAccess()
	return shell ? list() : ..()

/mob/living/silicon/robot/GetIdCard()
	return shell ? null : ..()

/datum/skillset/silicon/robot/get_value(skill_path)
	var/mob/living/silicon/robot/R = owner
	if (!istype(R) || !R.shell || !R.cyber_owner)
		return ..()
	if (istype(R.cyber_owner, /obj/item/organ/internal/augment/active/cyberdeck/ai))
		return max(SKILL_EXPERIENCED, ..())
	var/mob/living/who = R.cyber_session?.operator_mob() || R.cyber_owner.wearer()
	return who ? who.get_skill_value(skill_path) : SKILL_MIN

/// ИИ знает всё не хуже эксперта.
/datum/skillset/silicon/get_value(skill_path)
	. = ..()
	if (istype(owner, /mob/living/silicon/ai))
		return max(., SKILL_EXPERIENCED)

/mob/observer/cyberspace/ai/get_skill_value(skill_path)
	return SKILL_EXPERIENCED

/// Обычный борг говорит с машинами по радио и пропуска не предъявляет. Оболочка -- как человек без карты:
/// вплотную и только с тем, что не просит доступа.
/mob/living/silicon/robot/ClickOn(atom/A, params)
	if (!shell || !istype(A, /obj/machinery))
		return ..()
	var/list/mods = params2list(params)
	if (mods[MOUSE_SHIFT] && !mods[MOUSE_CTRL] && !mods[MOUSE_ALT])
		examinate(src, A)
		return
	if (mods[MOUSE_SHIFT] || mods[MOUSE_CTRL] || mods[MOUSE_ALT])
		return
	if (mods[MOUSE_3] || get_active_hand())
		return ..()
	if (world.time <= next_click || incapacitated() || !A.Adjacent(src))
		return
	next_click = world.time + 5
	face_atom(A)
	var/obj/machinery/M = A
	if (!M.allowed(src))
		to_chat(src, SPAN_WARNING("\The [M] does not know this shell. Access denied."))
		playsound(M, 'sound/machines/buzz-sigh.ogg', 20, TRUE)
		return
	if (istype(M, /obj/machinery/door))
		M.attack_hand(src)
	else
		M.attack_robot(src)

/// Готовая оболочка для проверки и карт.
/mob/living/silicon/robot/cyber_shell
	name = "cyborg shell"

/mob/living/silicon/robot/cyber_shell/Initialize()
	. = ..()
	mmi = new /obj/item/device/mmi/digital/robot/ai/boris(src)
	shell = TRUE
	registerShell()


// ---------------------------------------------------------------------------
// ЭКЗОКОСТЮМЫ
// ---------------------------------------------------------------------------
/// Невидимый "пилот" на другом конце линка.
/mob/living/cyber_pilot
	name = "remote uplink"
	desc = "There is nobody in the seat."
	icon = null
	density = FALSE
	status_flags = GODMODE
	mob_size = MOB_MEDIUM
	a_intent = I_HURT
	simulated = FALSE
	universal_understand = TRUE
	var/mob/living/carbon/human/operator
	/// ниже этого навыки не опускаются
	var/skill_floor = SKILL_TRAINED

/mob/living/cyber_pilot/Destroy()
	operator = null
	return ..()

/// Дека знает, как водить мех; сильнее -- только если это умеет сам раннер.
/mob/living/cyber_pilot/get_skill_value(skill_path)
	return max(skill_floor, operator ? operator.get_skill_value(skill_path) : 0)

/mob/living/cyber_pilot/GetAccess()
	return list()

/mob/living/cyber_pilot/ClickOn(atom/A, params)
	return

/mob/living/cyber_pilot/say(message)
	message = sanitize(message)
	var/mob/living/exosuit/E = loc
	if (!message || !istype(E))
		return
	log_say("[ckey]/[real_name] (via web, exosuit [E]): [message]", src)
	E.audible_message("<b>\The [E]</b> crackles, \"[message]\"", hearing_distance = 7)

/mob/observer/cyberspace/proc/enter_mech(mob/living/exosuit/E)
	var/mob/living/cyber_pilot/P = new (E)
	var/mob/living/who = operator_mob()
	P.operator = ishuman(who) ? who : null
	if (istype(who, /mob/living/silicon/ai))
		P.skill_floor = SKILL_EXPERIENCED
	P.real_name = who ? who.real_name : real_name
	P.name = "remote uplink"
	E.cyber_link = P
	if (E.power != MECH_POWER_ON)
		E.turn_on_mech()
	if (!E.hatch_closed)
		E.close_hatch()
	E.hatch_locked = TRUE
	possess(P)
	if (P.client)
		E.add_pilot(P)     // приборы меха требуют клиента внутри
		addtimer(new Callback(E, TYPE_PROC_REF(/mob/living/exosuit, cyber_grab_mouse)), 5)
	E.update_icon()
	playsound(E, 'sound/mecha/nominal.ogg', 50, 0)
	for (var/mob/M in E.pilots)
		if (M == P)
			continue
		E.cyber_strip_hud(M)
		M.verbs |= /mob/proc/cyber_cut_link
		shake_camera(M, 5, 1)

/// Правая кнопка -- вторая рука, а не меню: повторяем, когда клиент уже точно пересел.
/mob/living/exosuit/proc/cyber_grab_mouse()
	if (cyber_link && cyber_link.client)
		add_right_click(cyber_link)

/// Заперт ли этот пилот: машину ведёт раннер.
/mob/living/exosuit/proc/cyber_locked(mob/M)
	return cyber_link && M && M != cyber_link && M != src && LAZYISIN(pilots, M)

/mob/living/exosuit/proc/cyber_unlink()
	var/mob/living/cyber_pilot/P = cyber_link
	if (!P)
		return
	cyber_link = null
	cyber_main = null
	hatch_locked = FALSE
	if (LAZYISIN(pilots, P))
		var/menu = show_right_click_menu
		if (!P.client)
			show_right_click_menu = TRUE   // remove_pilot() иначе полезет в client вышедшего игрока
		var/glitch = have_emp_effect    // под ЭМИ clear_sensors_effects() падает: помехи снимаем сами
		have_emp_effect = FALSE
		P.clear_fullscreen("sensoremp")
		remove_pilot(P)
		have_emp_effect = glitch
		show_right_click_menu = menu
	for (var/mob/M in pilots)
		M.verbs -= /mob/proc/cyber_cut_link
		cyber_restore_hud(M)
	if (!QDELETED(src))
		update_icon()

/mob/living/exosuit/proc/cyber_strip_hud(mob/M)
	if (!M.client)
		return
	M.client.screen -= hud_elements
	M.client.screen -= menu_hud_elements
	M.client.screen -= downside_menu_elements
	for (var/key in hardpoint_hud_elements)
		var/obj/screen/movable/exosuit/hardpoint/S = hardpoint_hud_elements[key]
		M.client.screen -= S
		if (S && S.holding)
			M.client.screen -= S.holding

/mob/living/exosuit/proc/cyber_restore_hud(mob/M)
	if (!M.client)
		return
	M.client.screen |= hud_elements
	if (menu_status)
		M.client.screen |= menu_hud_elements
	if (downside_menu_status)
		M.client.screen |= downside_menu_elements
	if (hardpoints_menu_status)
		for (var/key in hardpoint_hud_elements)
			var/obj/screen/movable/exosuit/hardpoint/S = hardpoint_hud_elements[key]
			M.client.screen |= S
			if (S && S.holding)
				M.client.screen |= S.holding

/mob/living/exosuit/proc/cyber_strip_locked()
	if (!cyber_link)
		return
	for (var/mob/M in pilots)
		if (M != cyber_link)
			cyber_strip_hud(M)

/mob/living/exosuit/refresh_hud()
	. = ..()
	cyber_strip_locked()

/mob/living/exosuit/refresh_menu_hud()
	. = ..()
	cyber_strip_locked()

/mob/living/exosuit/ClickOn(atom/A, params, mob/user)
	if (cyber_locked(user))
		to_chat(user, SPAN_WARNING("The controls do not respond. (Use the \"Cut Remote Link\" verb.)"))
		return
	if (user && user == cyber_link && !cyber_aim_hand(A, params2list(params)))
		return
	return ..()

/// Мех сам решает, какой рукой стрелять: левая кнопка -- всегда левая, даже если на экране выбрана
/// правая. У раннера левая кнопка стреляет выбранным орудием, правая -- парным ему.
/// FALSE -- стрелять нечем, щелчок пропал.
/mob/living/exosuit/proc/cyber_aim_hand(atom/A, list/mods)
	if (!selected_hardpoint || istype(A, /obj/item/mech_equipment) || mods["shift"] || mods["ctrl"] || mods["alt"] || mods["middle"])
		return TRUE
	var/static/list/pairs = list(
		HARDPOINT_LEFT_HAND = HARDPOINT_RIGHT_HAND,
		HARDPOINT_RIGHT_HAND = HARDPOINT_LEFT_HAND,
		HARDPOINT_LEFT_SHOULDER = HARDPOINT_RIGHT_SHOULDER,
		HARDPOINT_RIGHT_SHOULDER = HARDPOINT_LEFT_SHOULDER)
	var/other = pairs[selected_hardpoint]
	if (!other)
		return TRUE
	if (cyber_main != selected_hardpoint && cyber_main != other)
		cyber_main = selected_hardpoint
	var/want = (mods["right"] || mods["button"] == "right") ? pairs[cyber_main] : cyber_main
	if (want == selected_hardpoint)
		return TRUE
	if (!hardpoints[want])
		to_chat(cyber_link, SPAN_WARNING("There is nothing on the [want] hardpoint."))
		return FALSE
	var/obj/screen/before = hardpoint_hud_elements[selected_hardpoint]
	set_hardpoint(want)
	update_selected_hardpoint(FALSE, hardpoint_hud_elements[want], before)
	return TRUE

/// Руку за раннера уже выбрала cyber_aim_hand().
/mob/living/exosuit/handle_right_and_left_click(mouse_type)
	if (cyber_link)
		return
	return ..()

/// Выбор на экране -- это выбор орудия под левую кнопку.
/obj/screen/movable/exosuit/hardpoint/Click(location, control, params)
	if (!owner || !usr || usr != owner.cyber_link)
		return ..()
	var/list/mods = params2list(params)
	if (!mods["ctrl"] && owner.selected_hardpoint == hardpoint_tag && owner.cyber_main && owner.cyber_main != hardpoint_tag)
		owner.cyber_main = hardpoint_tag      // после выстрела правой кнопкой оно уже выбрано: не снимать
		return
	. = ..()
	owner.cyber_main = owner.selected_hardpoint

/mob/living/exosuit/OnMouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params, mob/user)
	if (cyber_locked(user))
		return FALSE
	return ..()

/mob/living/exosuit/on_pilot_turn(mob/user, direction)
	if (cyber_locked(user))
		return 0
	return ..()

/mob/living/exosuit/eject(mob/user, silent)
	if (user && user == cyber_link)     // вытащить некого: рвётся сам линк
		if (cyber_session)
			cyber_session.release_puppet("the uplink was closed from the cockpit")
		return TRUE
	return ..()

/datum/keybinding/mech/can_use(client/user)
	. = ..()
	if (.)
		var/mob/living/exosuit/E = user.mob.loc
		if (istype(E) && E.cyber_locked(user.mob))
			return FALSE

/datum/movement_handler/mob/exosuit/MayMove(mob/mover, is_external)
	var/mob/living/exosuit/E = host
	if (E.cyber_locked(mover))
		return MOVEMENT_STOP
	return ..()

/mob/living/exosuit/emp_act(severity)
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("an electromagnetic pulse tore the uplink")

/mob/living/exosuit/death(gibbed = FALSE)
	if (cyber_session)
		cyber_session.release_puppet("the exosuit is destroyed")
	return ..()

/mob/living/exosuit/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the exosuit is destroyed")
	return ..()

/mob/proc/cyber_cut_link()
	set name = "Cut Remote Link"
	set category = "Object"
	set desc = "Rip the intruder's uplink out of the exosuit."
	var/mob/living/exosuit/E = loc
	if (!istype(E) || !E.cyber_locked(src))
		verbs -= /mob/proc/cyber_cut_link
		return
	if (incapacitated())
		return
	to_chat(src, SPAN_NOTICE("You tear the panel open and start pulling out the uplink board ([CYBER_CUT_LINK_TIME / 10]s)."))
	if (E.cyber_link)
		to_chat(E.cyber_link, SPAN_WARNING("The pilot is ripping out the uplink board!"))
	if (!do_after(src, CYBER_CUT_LINK_TIME, null, DO_DEFAULT | DO_USER_CAN_TURN) || loc != E || !E.cyber_locked(src) || !E.cyber_session)
		return
	var/mob/observer/cyberspace/C = E.cyber_session
	cyber_sparks(E, 3)
	if (C.deck)
		C.deck.add_heat(30)
	C.release_puppet("the pilot ripped out the uplink")

#undef CYBER_HIJACK_RANGE
#undef CYBER_HIJACK_BOT
#undef CYBER_HIJACK_SHELL
#undef CYBER_HIJACK_MECH
#undef CYBER_HIJACK_PILOTED
#undef CYBER_CUT_LINK_TIME
#undef CYBER_REWIRE_TIME
#undef CYBER_PUPPET_COLOR
#undef CYBER_BOT_SPEAK_DELAY
#undef CYBER_BOT_DAZE
