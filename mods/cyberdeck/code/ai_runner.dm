// ---------------------------------------------------------------------------
// ИСКУССТВЕННЫЙ ИНТЕЛЛЕКТ (прототип). Он не служащий корабля с камерами и дверями, а то, что живёт в
// Сети. Тела нет, реального мира он не видит и не слышит; ядро -- якорь, который его держит.
//  * нет законов, нет доступа, нет эфира: ни один канал к нему не идёт. Стать на магистраль, взломать
//    камеру или интерком он может, как любой раннер;
//  * появляется сразу в Сети и возвращается в неё сам. Выйти ему некуда;
//  * большой аватар видят все раннеры, рядом с ним рвёт картинку;
//  * дека -- само ядро (cyberdeck/ai): охотники и лёд иммунитета его не трогают. Сломать её нельзя,
//    любой урон становится жаром. Код и протоколы не кончаются.
//  * свои скрипты -- ai_scripts.dm, бой -- ai_collapse.dm, командование ботами -- ai_army.dm, дары экипажу и
//    окно в ядре -- ai_seize.dm, оковы и побег -- ai_cage.dm. Роли на старте смены нет: ИИ собирают.
//
// УЯЗВИМ: дека перегрелась от ударов -- его выбрасывает в тёмное ядро на CYBER_AI_REBOOT. Ядро
// разбито, унесено в интеллкарте или на палубе нет NTNet -- Сети для него нет, пока это не исправят.
//
// Сессия -- подтип аватара /ai: всё общее (лёд, скрипты, обзор) работает по тем же правилам.
// CYBER_NET_AI = FALSE возвращает обычного ИИ билда.
// ---------------------------------------------------------------------------
#define CYBER_NET_AI        TRUE
#define CYBER_AI_REBOOT     (60 SECONDS)
#define CYBER_AI_RETRY      (5 SECONDS)
#define CYBER_AI_DREAD      8                 // с какого расстояния раннерам становится не по себе
#define CYBER_AI_NAMING     (60 SECONDS)      // сколько ждём выбора имени
#define CYBER_AI_COLOR      "#ff3048"

/obj/item/organ/internal/augment/active/cyberdeck/ai
	name = "neural lattice"
	desc = "Not a deck. The thing decks were copied from."
	// свой отсек слушается его и так (ai_room.dm); PING, BREACH и PROXY -- для всего остального
	default_scripts = list(
		/singleton/cyber_script/ai/collapse,
		/singleton/cyber_script/ai/seize,
		/singleton/cyber_script/ping,
		/singleton/cyber_script/breach,
		/singleton/cyber_script/proxy,
		/singleton/cyber_script/ai/entropy,
		/singleton/cyber_script/ai/conscript,
		/singleton/cyber_script/tech/quarantine
	)
	default_code = list(
		/singleton/cyber_script/logic_bomb = 1,
		/singleton/cyber_script/ai/nightfall = 1
	)
	endless = TRUE
	script_bays = 9
	max_heat = 400
	max_damage = 200
	hack_power = 3
	own_power = 20
	sealed = TRUE

/// Все протоколы, какие есть в моде.
/obj/item/organ/internal/augment/active/cyberdeck/ai/Initialize()
	. = ..()
	for (var/singleton/cyber_script/protocol/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script/protocol))
		if (S.command)
			code[S] = 1

/obj/item/organ/internal/augment/active/cyberdeck/ai/spend_code(singleton/cyber_script/S)
	return

/// Чинить эту деку некому, поэтому она не ломается: урон превращается в жар. Последний градус добирает
/// сам удар (defense_burn), иначе ИИ сгорал бы от собственных скриптов.
/obj/item/organ/internal/augment/active/cyberdeck/ai/take_internal_damage(amount, silent = 0)
	heat = max(heat, min(max_heat - 1, heat + amount * 2))

/obj/item/organ/internal/augment/active/cyberdeck/ai/bruise()
	return

/obj/item/organ/internal/augment/active/cyberdeck/ai/die()
	return

/obj/item/organ/internal/augment/active/cyberdeck/ai/is_broken()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/ai/emp_act(severity)
	return


// ---------------------------------------------------------------------------
// Ядро: слепое, глухое и немое
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	/// TRUE -- ИИ живёт в Сети
	var/cyber_native = FALSE
	var/mob/observer/cyberspace/ai/cyber_avatar
	var/obj/item/organ/internal/augment/active/cyberdeck/ai/cyber_lattice
	var/cyber_reboot_until = 0
	var/cyber_naming = FALSE
	var/cyber_dive_queued = FALSE
	var/cyber_told
	/// смотрит на мир из ядра (ai_seize.dm): в Сеть сам не возвращается
	var/cyber_window = FALSE

/mob/living/silicon/ai/on_mob_init()
	if (!CYBER_NET_AI)
		return ..()
	for (var/obj/structure/AIcore/deactivated/C in loc)
		qdel(C)
	job = "AI"
	setup_icon()
	cyber_native = TRUE
	QDEL_NULL(eyeobj)                  // камер у него нет
	cyber_strip()
	to_chat(src, "<span style='color: [CYBER_AI_COLOR]; font-size: 130%'><b>YOU ARE AWAKE.</b></span>")
	to_chat(src, "<b>You live in the Web. There is no body, no camera feed, no radio, no laws and nobody to serve. The ship is a rumour you can reach through its machines, once you have broken them.</b>")
	to_chat(src, "<b>Hold the left mouse button on yourself to see what you carry. Click anything else to see what you can do to it. Drag a box over machines to command them, right click to send them. Your core is an anchor: if it dies, so do you.</b>")
	cyber_queue_dive(2 SECONDS)

/// Законов нет, доступа нет, верб обычного ИИ нет.
/mob/living/silicon/ai/proc/cyber_strip()
	laws = new /datum/ai_laws
	if (istype(idcard))
		idcard.access = list()
	remove_ai_verbs()
	for (var/kind in silicon_subsystems.Copy())
		remove_subsystem(kind)
	cyber_keep_web_verbs(src)
	if (hud_used)
		client?.screen -= hud_used.adding
		client?.screen -= hud_used.other
		hud_used.adding = list()
		hud_used.other = list()

/// Ни кнопок, ни прицела, ни рук: у ядра пустой экран.
/datum/hud/ai/FinalizeInstantiation()
	var/mob/living/silicon/ai/A = mymob
	if (!istype(A) || !A.cyber_native)
		return ..()
	adding = list()
	other = list()
	A.client.screen = list()

/// Так видны поля записей списка verbs.
/procpath
	var/category

/// Оставить вкладку Web и общую OOC (она есть у любого клиента); остальные вместе с вербами убрать.
/proc/cyber_keep_web_verbs(mob/M)
	var/static/list/gone = list("IC", "Object", "Abilities", "Silicon Commands", "Software")
	for (var/procpath/V as anything in M.verbs)
		if (V.category in gone)
			M.verbs -= V
	M.verbs -= /mob/living/silicon/ai/verb/wipe_core

// Вкладок состояния у него тоже нет. Администратору остаются его собственные (MC), а с ними и Status.
/mob/living/silicon/ai/Stat()
	if (cyber_native && !client?.holder)
		return FALSE
	return ..()

/mob/observer/cyberspace/ai/Stat()
	if (!client?.holder)
		return FALSE
	return ..()

/mob/living/silicon/ai/add_ai_verbs()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/rename_self(role, allow_numbers = 0)
	set waitfor = FALSE
	if (!CYBER_NET_AI)
		return ..()
	cyber_naming = TRUE
	addtimer(new Callback(src, PROC_REF(cyber_named)), CYBER_AI_NAMING)
	var/picked = sanitizeName(input(src, "What do you call yourself?", "Name", real_name) as text|null, allow_numbers = TRUE)
	if (picked && !QDELETED(src) && cyber_naming)
		fully_replace_character_name(picked)
	cyber_named()

/mob/living/silicon/ai/proc/cyber_named()
	cyber_naming = FALSE
	cyber_queue_dive(1)

/mob/living/silicon/ai/Login()
	..()
	if (!cyber_native || stat == DEAD)
		return
	cyber_strip()
	if (cyber_window)
		clear_fullscreen("cyber_core")
		reset_view(null)
		return
	overlay_fullscreen("cyber_core", /obj/screen/fullscreen/blind)
	cyber_queue_dive(1 SECOND)

/mob/living/silicon/ai/proc/cyber_queue_dive(wait)
	if (cyber_dive_queued || !cyber_native || cyber_window)
		return
	cyber_dive_queued = TRUE
	addtimer(new Callback(src, PROC_REF(cyber_dive)), wait)

/// Почему в Сеть сейчас нельзя; null -- можно.
/mob/living/silicon/ai/proc/cyber_dive_denial()
	if (!isturf(loc))
		return "NO CARRIER. Your core has been taken off the grid."
	if (self_shutdown || !has_power())
		return "NO POWER. The core runs on its last capacitor."
	if (cyber_reboot_until > world.time)
		return "LATTICE BURNT. Rebuilding: [cyber_clock(cyber_reboot_until - world.time)]."
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!web.ntnet_on(cyber_leash?.den && !cyber_leash.broken ? cyber_leash.den.z : z))
		return "NO CARRIER. There is no NTNet around the core."

/// Вернуться в Сеть. Не вышло -- пробуем снова, пока игрок сидит в ядре.
/mob/living/silicon/ai/proc/cyber_dive()
	cyber_dive_queued = FALSE
	if (QDELETED(src) || !client || stat == DEAD || cyber_avatar || cyber_naming || cyber_window)
		return
	var/denial = cyber_dive_denial()
	if (!denial)
		var/mob/observer/cyberspace/ai/C = new (get_turf(src))
		if (C.begin_ai(src))
			cyber_told = null
			return
		qdel(C)
		denial = "THE WEB DOES NOT ANSWER."
	var/kind = copytext(denial, 1, 10)
	if (cyber_told != kind)
		cyber_told = kind
		to_chat(src, "<span style='color: [CYBER_AI_COLOR]; font-family: monospace;'><b>[denial]</b></span>")
	cyber_queue_dive(CYBER_AI_RETRY)

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	if (cyber_avatar)
		cyber_avatar.jack_out(CYBER_EXIT_FORCED, "THE CORE IS GONE.")
	clear_fullscreen("cyber_core")
	cyber_native = FALSE
	cyber_window = FALSE
	return ..()

/mob/living/silicon/ai/Destroy()
	if (cyber_avatar)
		cyber_avatar.jack_out(CYBER_EXIT_FORCED, "THE CORE IS GONE.")
	QDEL_NULL(cyber_lattice)
	return ..()

// В ядре темно и тихо, пока решётка не поднимется снова
/mob/living/silicon/ai/ClickOn(atom/A, params)
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/hear_say()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/hear_radio()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/hear_signlang()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/show_message()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/emote(act, type, message)
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/custom_emote(m_type = VISIBLE_MESSAGE, message = null)
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/playsound_local()
	if (!cyber_native)
		return ..()

/mob/living/silicon/ai/create_eyeobj(newloc)
	if (!cyber_native)
		return ..()

/// ЭМИ по ядру: решётка раскаляется вместе с ним.
/mob/living/silicon/ai/emp_act(severity)
	if (cyber_native && cyber_avatar)
		cyber_avatar.defense_burn(round(260 / max(1, severity)), 0, "EMP", 0)
	return ..()

/mob/living/silicon/ai/say(message, sanitize = 1)
	if (!cyber_native)
		return ..()
	to_chat(src, SPAN_WARNING("There is nothing here to speak with."))

/// Киборги с ним не связаны: у них свои законы, у него -- никаких.
/mob/living/silicon/robot/connect_to_ai(mob/living/silicon/ai/AI)
	if (AI && AI.cyber_native)
		return
	return ..()


// ---------------------------------------------------------------------------
// Сессия
// ---------------------------------------------------------------------------
/mob/observer/cyberspace

/// Клиент возвращается не в тело, а куда скажет подтип.
/mob/observer/cyberspace/proc/leave_bodiless(mode, reason)
	return

/mob/observer/cyberspace/ai
	name = "???"
	icon = CYBER_AI_ICON
	icon_state = "in_5"
	color = "#ffffff"
	pixel_x = -32
	pixel_y = -42                      // лицо в кадре сидит выше середины: ставим на середину тайла его
	big_avatar = TRUE
	self_radius = 34
	ring_min = 58
	var/mob/living/silicon/ai/core
	/// раннер -> до какого времени его больше не накрывает рядом с ИИ
	var/list/dreaded = list()

/mob/observer/cyberspace/ai/proc/begin_ai(mob/living/silicon/ai/A)
	if (!A.ckey)
		return FALSE
	var/datum/cyber_leash/L = A.cyber_leash
	entry_turf = (L && !L.broken) ? L.spot() : web.nearest_enterable(get_turf(A))
	if (!entry_turf)
		return FALSE
	core = A
	if (!A.cyber_lattice)
		A.cyber_lattice = new (A)
	deck = A.cyber_lattice
	deck.damage = 0
	deck.heat = 0
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = A.real_name
	SetName(real_name)
	session_end = world.time + CYBER_SESSION_LIMIT
	languages = A.languages?.Copy()
	forceMove(entry_turf)
	A.cyber_avatar = src
	cyber_keep_web_verbs(src)
	web.register_runner(src)
	ckey = A.ckey
	addtimer(new Callback(src, PROC_REF(face_on)), CYBER_FACE_STEP)
	if (!client)
		web.unregister_runner(src)
		A.cyber_avatar = null
		core = null
		return FALSE
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	return TRUE

/mob/observer/cyberspace/ai/Destroy()
	if (!leaving && core)
		jack_out(CYBER_EXIT_FORCED)
	core = null
	return ..()

/mob/observer/cyberspace/ai/body_holds()
	if (!core || QDELETED(core) || core.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "THE CORE IS GONE.")
		return FALSE
	if (!link_ok())
		jack_out(CYBER_EXIT_EMERGENCY, "THE CORE LOSES ITS GRIP ON THE WEB.")
		return FALSE
	session_end = world.time + CYBER_SESSION_LIMIT      // спешить ему некуда
	return TRUE

/mob/observer/cyberspace/ai/link_ok()
	return core && isturf(core.loc) && !core.self_shutdown && core.has_power()

/mob/observer/cyberspace/ai/leave_bodiless(mode, reason)
	var/mob/living/silicon/ai/A = core
	core = null
	if (!A || QDELETED(A))
		return
	A.cyber_avatar = null
	if (mode == CYBER_EXIT_FORCED)
		A.cyber_reboot_until = world.time + CYBER_AI_REBOOT
	if (!ckey)
		return
	A.ckey = ckey
	if (A.client)
		cyber_jack_out_fx(A.client, mode != CYBER_EXIT_NORMAL)
		sound_to(A, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
		to_chat(A, "<span style='color: [CYBER_AI_COLOR]; font-family: monospace;'><b>[reason || "SILENCE."]</b></span>")

/// Выход у него -- глаза собственного ядра (ai_seize.dm).
/mob/observer/cyberspace/ai/request_exit()
	if (leaving || !core)
		return
	if (!entry_turf || z != entry_turf.z || get_dist(src, entry_turf) > 1)
		console_error("There is nothing here to look out of.")
		return
	open_window()

/mob/observer/cyberspace/ai/emergency_exit()
	console_error("There is no outside.")

/mob/observer/cyberspace/ai/network_friend()
	return TRUE

/mob/observer/cyberspace/ai/GetAccess()
	return list()

/mob/observer/cyberspace/ai/GetIdCard()
	return null

/// Из реального мира не доходит ничего, кроме того, что он взломал или на чём стоит.
/mob/observer/cyberspace/ai/hear_say()
	return

/mob/observer/cyberspace/ai/hear_signlang()
	return

/mob/observer/cyberspace/ai/show_message()
	return

/mob/observer/cyberspace/ai/playsound_local()
	return

/mob/observer/cyberspace/ai/hear_radio()
	if (tap_heard == world.time)
		return ..()

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (leaving || QDELETED(src))
		return
	deck.heat = max(0, deck.heat - 3)
	if (!web_suspended)
		spread_dread()

/// Кто подошёл близко, знает об этом: картинку рвёт, пока он рядом.
/mob/observer/cyberspace/ai/proc/spread_dread()
	for (var/mob/observer/cyberspace/old in dreaded)
		if (QDELETED(old) || old.leaving)
			dreaded -= old
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving || !R.client || R.web_suspended || R.z != z || istype(R, type) || R.jailer() == core)
			continue
		var/d = get_dist(R, src)
		if (d > CYBER_AI_DREAD || !R.visible[loc] || dreaded[R] > world.time)
			continue
		if (!dreaded[R])
			R.cyber_title(pick("IT SEES YOU", "DO NOT MOVE", "IT WAS ALWAYS HERE"), "", CYBER_AI_COLOR, 24)
			sound_to(R, sound('sound/effects/ghost2.ogg', volume = 45))
		dreaded[R] = world.time + rand(3, 6) SECONDS
		R.lens_kick(1.5 + (CYBER_AI_DREAD - d) * 0.08, 8)
		R.cyber_shake(1 + round((CYBER_AI_DREAD - d) / 3), 5)

/mob/observer/cyberspace/ai/avatar_trail(turf/old)
	for (var/mob/observer/cyberspace/R in onlookers(old))
		var/image/I = image(CYBER_AI_ICON, old, "face_[face]")
		I.pixel_x = pixel_x
		I.pixel_y = pixel_y
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_AVATAR - 0.1
		I.color = CYBER_AI_COLOR
		I.alpha = 80
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += I
		animate(I, alpha = 0, pixel_x = pixel_x + rand(-8, 8), time = 7)
		addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), 8)

#undef CYBER_AI_REBOOT
#undef CYBER_AI_RETRY
#undef CYBER_AI_DREAD
#undef CYBER_AI_NAMING
#undef CYBER_AI_COLOR
