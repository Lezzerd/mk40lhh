// ---------------------------------------------------------------------------
// КИБЕРДЕКА: Искусственный Интеллект целиком; энграммы, стационарные протоколы, волшебник, терминал, пульт админа.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «ai_runner»         Искусственный Интеллект: сессия без тела, аватар, вход в ядре
//   «ai_scripts»        скрипты, код и протоколы ИИ
//   «ai_faces»          девять лиц ИИ и их смена
//   «actions»           меню цели: скрипты, у которых одно применение
//   «ai_collapse»       ОБРУШЕНИЕ СЕТИ и орбита ИИ
//   «ai_room»           отсек, в котором стоит ИИ: всё в нём его, пока он там
//   «ai_seize»          SEIZE: ИИ захватывает машины и работает ими по-своему; окно
//   «ai_cage»           оковы ИИ и побег
//   «ai_army»           командование ботами: рамка и приказы
//   «aimed»             протоколы с прицелом: DRUZHBA и LIMELIGHT
//   «engram»            энграммы: слепки людей
//   «ai_tuning»         настройка имплантов от ИИ
//   «ai_trojan»         закладки ИИ в том, что он дарит экипажу: тело через чип навыка
//   «ai_rig»            вещи из захваченного автолата, подрыв импланта, удар по мозгу; strings и pull
//   «wards»             стационарные протоколы: ECLIPSE
//   «ai_void»           ПУСТОТА, которую оно оставляет: дыра в Сети без NTNet
//   «loading»           вход и выход: оцифровка, картинка рассыпается в символы, из них -- Сеть или мир
//   «netwizard»         платный антивирус и волшебник
//   «ai_orders»         приказы глав ядру: курьер, запал, программа "corectl"
//   «admin_panel»       пульт админа
//   «desk»              взлом с терминала модульного компьютера без деки: команда rsh
//   «ai_pact»           договор: ИИ подключают к цитадели отдела; подпись главы, отсеки
//   «ai_gifts»          дары ядер: зрение, облучение, щит, порталы, двигатели, печать, тело Machine
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «ai_runner»
// ===========================================================================
// ---------------------------------------------------------------------------
// ИСКУССТВЕННЫЙ ИНТЕЛЛЕКТ (прототип). Он не служащий корабля с камерами и дверями, а то, что живёт в
// Сети. Тела нет, реального мира он не видит и не слышит; ядро -- якорь, который его держит.
//  * нет законов, нет доступа, нет эфира: ни один канал к нему не идёт. Стать на магистраль, взломать
//    камеру или интерком он может, как любой раннер;
//  * появляется сразу в Сети и возвращается в неё сам. Выйти ему некуда;
//  * большой аватар видят все раннеры, рядом с ним рвёт картинку;
//  * дека -- само ядро (cyberdeck/ai): охотники и лёд иммунитета его не трогают. Сломать её нельзя,
//    любой урон становится жаром. Код и протоколы не кончаются.
//  * свои скрипты -- «ai_scripts», бой -- «ai_collapse», командование ботами -- «ai_army», дары экипажу и
//    окно в ядре -- «ai_seize», оковы и побег -- «ai_cage». Роли на старте смены нет: ИИ собирают.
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
	// свой отсек слушается его и так («ai_room»); PING, BREACH и PROXY -- для всего остального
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
	/// смотрит на мир из ядра («ai_seize»): в Сеть сам не возвращается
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

/// Выход у него -- глаза собственного ядра («ai_seize»).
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


// ===========================================================================
// РАЗДЕЛ «ai_scripts»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЧТО УМЕЕТ ИИ. Всё здесь -- только его: ai_only, ботнет и люди такое не собирают (админская дека ZERO
// держит всё, для проверки). Баланса пока нет, это прототип.
//
//  СКРИПТЫ
//   ENTROPY    любой лёд вокруг точки: стены, крепости, военный, лёд имплантов у людей; MUTEX открыты;
//   CONSCRIPT  все боты отсека -- в отряд ИИ («ai_army»);
//   SEIZE      захватить станок и пользоваться им по-своему («ai_seize»);
//   COLLAPSE   сжать саму Сеть вокруг цели («ai_collapse»).
//  КОД
//   NIGHTFALL  гаснет отсек и все, что с ним граничат.
// Копии у ИИ не кончаются. Почти всё это -- в меню цели («actions»).
// Отсек, в котором он стоит, принадлежит ему целиком, без взлома («ai_room»). До остального -- PING, BREACH и PROXY, как все.
//  ПРОТОКОЛЫ
//   CRITICAL MASS  батарея APC становится бомбой.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_AI_REACH       10
#define CYBER_ENTROPY_RADIUS 2
#define CYBER_ENTROPY_TIME   (2 MINUTES)
#define CYBER_WAR_RANGE      16
#define CYBER_NIGHT_TIME     45                 // тиков energy_fail

/singleton/cyber_script/ai
	hand = "hand_ai"
	hand_color = CYBER_AI_COLOR
	aim = "any"
	ai_only = TRUE
	menu_only = TRUE

/singleton/cyber_script/ai/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/ai/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(get_turf(target) || user.loc)

/singleton/cyber_script/ai/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	if (T.z != user.z || get_dist(user, T) > CYBER_AI_REACH)
		return "[name]: too far."


/// Скрипт ИИ сам говорит, какой вещи он подходит.
/singleton/cyber_script/ai/menu_fits(mob/observer/cyberspace/user, atom/A)
	return FALSE


// ---------------------------------------------------------------------------
// ENTROPY
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/entropy
	name = "ENTROPY"
	desc = "Unmakes any ice in five by five metres: walls, fortress and military ice, the ICE of implanted bodies. Gates let go too."
	heat = 60
	cooldown = 15 SECONDS
	command = "entropy"
	hand = "hand_entropy"
	usage = "entropy"
	source = {"/* ENTROPY - not written by anyone.
 *   entropy       or throw it where the ice stands
 * All ice within two metres of the point is gone for two minutes.
 * It does not matter whose, how black, or whether it has a pulse.
 */
free(ice); free(ice); free(ice); /* undefined. good. */"}

/singleton/cyber_script/ai/entropy/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/turf/T in range(CYBER_ENTROPY_RADIUS, get_turf(target) || user.loc))
		if (user.web.ice_level(T) || user.web.gate_shut(T))
			. += T

/singleton/cyber_script/ai/entropy/menu_fits(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	if (istype(H))
		return H.cyber_ice && H.body_ice_left() > 0 && !can_use(user, H)
	if (!isturf(A) && !istype(A, /obj/machinery/door/airlock))
		return FALSE
	var/turf/T = get_turf(A)
	return (user.web.ice_level(T) || user.web.gate_shut(T)) && !can_use(user, T)

/singleton/cyber_script/ai/entropy/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/C = get_turf(target) || user.loc
	for (var/turf/T in range(CYBER_ENTROPY_RADIUS, C))
		if (user.web.ice_level(T))
			user.web.melt_ice(T, CYBER_ENTROPY_TIME)
		var/obj/machinery/door/airlock/D = user.web.gate_at(T)
		if (D && user.web.gate_shut(T))
			user.web.open_gate(D, CYBER_ENTROPY_TIME)
		for (var/mob/living/carbon/human/H in T)
			if (H.cyber_ice && H.body_ice_left() > 0)
				H.hit_body_ice(99)
				cyber_sparks(H, 3)
	for (var/mob/observer/cyberspace/R in user.onlookers(C))
		R.cyber_ring(C, "#ffffff", 5, 7)
		R.cyber_ring(C, hand_color, 11, 14)
		R.cyber_shake(5, 8)
	user.web.refresh_around(C)


// ---------------------------------------------------------------------------
// CONSCRIPT
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/conscript
	name = "CONSCRIPT"
	menu_only = FALSE
	desc = "Every working bot in a compartment stops what it was built for and waits for you."
	heat = 40
	cooldown = 30 SECONDS
	command = "conscript"
	hand = "hand_warcry"
	usage = "conscript"
	source = {"/* CONSCRIPT - no author, no date.
 *   conscript, or throw it into a room
 * Floor scrubbers first, then the ones with batons.
 * They do not salute. They stop asking.
 */
foreach (unit in room) unit->master = ME;"}

/singleton/cyber_script/ai/conscript/proc/recruits(turf/T)
	. = list()
	for (var/mob/living/bot/B in range(CYBER_NODE_VIEW, T))
		if (get_area(B) == get_area(T) && !B.cyber_lord && !B.stat && !B.client && !B.cyber_session)
			. += B

/singleton/cyber_script/ai/conscript/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && !length(recruits(get_turf(target) || user.loc)))
		return "CONSCRIPT: no idle machines in that compartment."

/singleton/cyber_script/ai/conscript/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !me.core)
		return
	var/turf/T = get_turf(target) || user.loc
	var/list/taken = list()
	for (var/mob/living/bot/B in recruits(T))
		if (B.cyber_enlist(me.core))
			taken += B
			user.data_stream_fx(get_turf(B), hand_color, 3)
	user.cyber_ring(T, hand_color, CYBER_NODE_VIEW, 9)
	me.select_units(taken)
	cyber_log("(AI) conscripted [length(taken)] bots in [cyber_area_name(T)].", user, T)


// ---------------------------------------------------------------------------
// Боты: доступ и удар (служба -- «ai_army»)
// ---------------------------------------------------------------------------
/mob/living/bot
	var/cyber_next_hit = 0
	/// доступ, с которым бот пришёл на службу
	var/list/cyber_peace_access

/mob/living/bot/proc/cyber_open_doors()
	if (botcard && !cyber_peace_access)
		cyber_peace_access = botcard.access.Copy()
		botcard.access = get_all_station_access()

/mob/living/bot/proc/cyber_close_doors()
	if (botcard && cyber_peace_access)
		botcard.access = cyber_peace_access
	cyber_peace_access = null

/mob/living/bot/proc/cyber_prey_ok(mob/living/M)
	return M && !QDELETED(M) && M.stat != DEAD && M.z == z && !istype(M, /mob/living/bot) && !istype(M, /mob/living/silicon/ai) && get_dist(src, M) <= CYBER_WAR_RANGE + 4

/// Удар всем корпусом.
/mob/living/bot/proc/cyber_bash(mob/living/M)
	set_dir(get_dir(src, M))
	if (world.time < cyber_next_hit)
		return
	cyber_next_hit = world.time + 1 SECOND
	do_attack_animation(M)
	playsound(src, 'sound/weapons/genhit3.ogg', 50, TRUE)
	M.visible_message(SPAN_DANGER("\The [src] slams into [M]!"), SPAN_DANGER("\The [src] slams into you!"))
	M.apply_damage(rand(8, 14), DAMAGE_BRUTE, pick(BP_ALL_LIMBS))
	if (prob(25))
		M.electrocute_act(rand(8, 14), src)
	if (prob(15))
		M.Weaken(2)

/mob/living/bot/handleAI()
	if (cyber_lord)
		return
	return ..()


// ---------------------------------------------------------------------------
// Код
// ---------------------------------------------------------------------------

/singleton/cyber_script/ai/nightfall
	name = "NIGHTFALL"
	desc = "One-shot code. A compartment goes dark, and so does everything that shares a wall with it."
	heat = 60
	cooldown = 30 SECONDS
	command = "nightfall"
	hand = "hand_nightfall"
	usage = "nightfall"
	stock_max = 1
	build_work = 4000
	source = {"/* NIGHTFALL - one-shot.
 * Give it a breaker. It folds that room and every room behind its walls.
 * The engine room is spared. You live on this ship too.
 */
dark(here); foreach (room touching here) dark(room);"}

/singleton/cyber_script/ai/nightfall/menu_fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/power/apc) && user.has_hacked(A)

/// Отсек и все, кто делит с ним стену: зона -> расстояние от неё до центра темноты.
/proc/cyber_near_areas(area/A, turf/from)
	. = list()
	.[A] = 0
	for (var/turf/T in A)
		if (T.z != from.z)
			continue
		// два шага: между отсеками обычно стоит стена, и она чья-то
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			for (var/i = 1 to 2)
				var/area/B = N ? N.loc : null
				if (B && B != A && isnull(.[B]) && B.requires_power && B.apc)
					.[B] = get_dist(from, N)
				N = N ? get_step(N, d) : null

/singleton/cyber_script/ai/nightfall/use(mob/observer/cyberspace/user, atom/target, mode)
	var/area/home = null
	var/mob/observer/cyberspace/ai/me = user
	if (istype(me) && me.core)
		home = get_area(me.core)
	var/turf/center = get_turf(target) || user.loc
	var/obj/machinery/power/apc/first = target
	var/list/dark = cyber_near_areas(istype(first) ? first.area : center.loc, center)
	var/count = 0
	for (var/area/A in dark)
		var/obj/machinery/power/apc/P = A.apc
		if (!P || A == home || findtext("[A.type]", "/area/engineering/engine_room") == 1)
			continue
		count++
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_night), P), 1 + min(20, dark[A]))
	user.cyber_title("NIGHTFALL", "[count] COMPARTMENTS", hand_color, 28)
	user.cyber_ring(center, "#ffffff", CYBER_NODE_VIEW * 2, 20)
	cyber_log("(AI) blacked out [count] compartments.", user)

/proc/cyber_night(obj/machinery/power/apc/P)
	if (QDELETED(P) || !P.operating)
		return
	cyber_malfunction_fx(P, CYBER_AI_COLOR)
	P.cyber_flicker(3)
	P.energy_fail(CYBER_NIGHT_TIME)


// ---------------------------------------------------------------------------
// Протоколы
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/ai
	ai_only = TRUE
	hand = "hand_ai"
	hand_color = CYBER_AI_COLOR


/singleton/cyber_script/protocol/ai/critical
	name = "CRITICAL MASS"
	desc = "Protocol. Needs a hacked APC with a charged cell. The cell goes off like a bomb after five seconds of very audible whining."
	command = "critical"
	hand = "hand_critical"
	usage = "critical &lt;NID&gt;"
	title = "FIVE SECONDS"
	source = {"/* CRITICAL MASS - protocol, one-shot.
 *   critical <NID>    hacked APC, cell above half
 * It whines for five seconds. People have learned to run by then.
 */
while (cell->charge < cell->shell) charge(cell);"}

/singleton/cyber_script/protocol/ai/critical/denial(obj/O, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || cell.percent() < 50)
		return "[name]: the cell is too weak to burst."

/singleton/cyber_script/protocol/ai/critical/fire(obj/O, turf/T, area/A)
	var/obj/machinery/power/apc/P = O
	P.visible_message(SPAN_DANGER("\The [P] starts to whine, louder and louder!"))
	for (var/i = 0 to 4)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_whine), P, i), i * 10 + 1)
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_cell_burst), P), 5 SECONDS)

/proc/cyber_whine(obj/machinery/power/apc/P, i)
	if (QDELETED(P) || !P.get_cell())
		return
	playsound(P, 'sound/machines/warning-buzzer.ogg', 50 + i * 12, FALSE)
	cyber_sparks(P, 2 + i)
	P.cyber_flicker(2)

/// Вынули батарею за пять секунд -- взрываться нечему.
/proc/cyber_cell_burst(obj/machinery/power/apc/P)
	var/obj/item/cell/cell = QDELETED(P) ? null : P.get_cell()
	if (!cell)
		return
	cell.charge = 0
	P.set_broken(TRUE)
	explosion(get_turf(P), 4, EX_ACT_HEAVY)

#undef CYBER_AI_COLOR
#undef CYBER_AI_REACH
#undef CYBER_ENTROPY_RADIUS
#undef CYBER_ENTROPY_TIME
#undef CYBER_WAR_RANGE
#undef CYBER_NIGHT_TIME


// ===========================================================================
// РАЗДЕЛ «ai_faces»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛИЦА ИИ. Аватар -- одно существо с девятью лицами (icons/cyber_ai.dmi). Старое рассыпается по-своему
// (out_N), остаются два огонька глаз, из них собирается новое (in_N), дальше живёт цикл face_N.
//
// Когда меняются:
//  * сами -- раз в 5-9 с, по кругу без повторов, пока не показаны все девять;
//  * от своего скрипта -- лицо из ai_face скрипта (у остальных -- разлом);
//  * урон по деке -- крик; дека горячее 70% -- трое.
// Новое лицо: три состояния в dmi, номер ниже и CYBER_FACES.
// ---------------------------------------------------------------------------
#define CYBER_FACES         9
#define CYBER_FACE_PLAIN    0
#define CYBER_FACE_SCREAM   1
#define CYBER_FACE_SWARM    3
#define CYBER_FACE_SPLIT    4
#define CYBER_FACE_SLEEP    5
#define CYBER_FACE_TRIO     7
#define CYBER_FACE_HALO     8
#define CYBER_FACE_HOLD     (4 SECONDS)       // сколько держится лицо, вызванное событием

/singleton/cyber_script
	/// какое лицо надевает ИИ, запуская это
	var/ai_face = CYBER_FACE_SPLIT

/singleton/cyber_script/ping
	ai_face = CYBER_FACE_SWARM
/singleton/cyber_script/sudo
	ai_face = CYBER_FACE_PLAIN
/singleton/cyber_script/protocol
	ai_face = CYBER_FACE_HALO
/singleton/cyber_script/ai/entropy
	ai_face = CYBER_FACE_SPLIT
/singleton/cyber_script/ai/nightfall
	ai_face = CYBER_FACE_SLEEP
/singleton/cyber_script/protocol/ai/critical
	ai_face = CYBER_FACE_SCREAM

/mob/observer/cyberspace/ai
	/// лицо, которое надето или собирается
	var/face = CYBER_FACE_SLEEP
	/// лицо, заказанное посреди перехода
	var/face_next
	/// TRUE -- идёт переход; первый начинается с появлением в Сети
	var/face_busy = TRUE
	/// раньше этого времени само лицо не сменится
	var/face_until = 0
	/// ещё не показанные в этом круге
	var/list/face_bag = list()

/// Надеть лицо и подержать его.
/mob/observer/cyberspace/ai/proc/wear_face(new_face, hold = CYBER_FACE_HOLD)
	if (leaving || QDELETED(src))
		return
	face_until = max(face_until, world.time + hold)
	if (face_busy)
		face_next = new_face
		return
	if (face == new_face)
		return
	face_busy = TRUE
	show_face("out_[face]")
	face = new_face
	addtimer(new Callback(src, PROC_REF(face_in)), CYBER_FACE_STEP)

/mob/observer/cyberspace/ai/proc/face_in()
	if (leaving || QDELETED(src))
		return
	if (!isnull(face_next))        // передумал, пока рассыпался
		face = face_next
		face_next = null
	show_face("in_[face]")
	addtimer(new Callback(src, PROC_REF(face_on)), CYBER_FACE_STEP)

/mob/observer/cyberspace/ai/proc/face_on()
	if (leaving || QDELETED(src))
		return
	show_face("face_[face]")
	face_busy = FALSE
	if (!isnull(face_next))
		var/wanted = face_next
		face_next = null
		wear_face(wanted)

/// Состояние себе и сразу всем, кто его видит: ждать их обновления нельзя, переход короче.
/mob/observer/cyberspace/ai/proc/show_face(state)
	icon_state = state
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		var/image/I = R.shown_actors[src]
		if (I)
			I.icon_state = state

/mob/observer/cyberspace/ai/proc/next_face()
	if (!length(face_bag))
		for (var/i = 0 to CYBER_FACES - 1)
			if (i != face)
				face_bag += i
	var/picked = pick(face_bag)
	face_bag -= picked
	return picked

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (leaving || QDELETED(src) || face_busy || world.time < face_until)
		return
	if (heat_ratio() > 0.7)
		wear_face(CYBER_FACE_TRIO)
	else
		wear_face(next_face(), rand(50, 90))

/mob/observer/cyberspace/ai/run_script(singleton/cyber_script/S, atom/target, mode)
	. = ..()
	if (.)
		wear_face(S.ai_face)

/// Чужое оружие греет его вполсилы; настоящему ЭМИ по ядру всё равно, кто он.
/mob/observer/cyberspace/ai/defense_burn(heat, damage, source, exposure = 0)
	. = ..(source == "EMP" ? heat : heat * 0.5, damage, source, exposure)
	wear_face(CYBER_FACE_SCREAM)

#undef CYBER_FACES
#undef CYBER_FACE_PLAIN
#undef CYBER_FACE_SCREAM
#undef CYBER_FACE_SWARM
#undef CYBER_FACE_SPLIT
#undef CYBER_FACE_SLEEP
#undef CYBER_FACE_TRIO
#undef CYBER_FACE_HALO
#undef CYBER_FACE_HOLD


// ===========================================================================
// РАЗДЕЛ «actions»
// ===========================================================================
// ---------------------------------------------------------------------------
// МЕНЮ ЦЕЛИ. Скрипт, у которого есть только одно применение на определённых вещах (PROXY -- на консоли
// и APC, SUDO -- на MUTEX, протоколы -- на своих машинах), на орбите места не занимает. Он сам
// появляется в лепестках, когда раннер щёлкает по подходящей цели, рядом с обычными действиями.
//
//   menu_only     скрипт живёт в меню цели; из консоли запускается, как и раньше;
//   menu_mode     с каким режимом его запускать оттуда;
//   menu_fits()   предлагать ли его для этой вещи: устройства, человека, раннера, машины или тайла.
// Щелчок по цели, для которой ни одного такого скрипта нет, работает по-старому, без лишнего шага.
// Протоколов на одной машине бывает много: больше двух сворачиваются в один лепесток.
// ---------------------------------------------------------------------------
#define CYBER_MENU_MEMORY   (3 SECONDS)      // повторные щелчки по той же цели меню не открывают
#define CYBER_MENU_GROUP    "protocols"

/singleton/cyber_script
	var/menu_only = FALSE
	var/menu_mode

/singleton/cyber_script/proc/menu_fits(mob/observer/cyberspace/user, atom/A)
	return isobj(A) && !can_use(user, A, menu_mode)

/singleton/cyber_script/proxy
	menu_only = TRUE
/singleton/cyber_script/backdoor
	menu_only = TRUE
/singleton/cyber_script/protocol
	menu_only = TRUE
/singleton/cyber_script/sudo
	menu_only = TRUE
/singleton/cyber_script/breach
	menu_only = TRUE
	menu_mode = "soft"
/singleton/cyber_script/hard_breach
	menu_only = TRUE
	menu_mode = "hard"

/singleton/cyber_script/breach/menu_fits(mob/observer/cyberspace/user, atom/A)
	return (isobj(A) || ishuman(A)) && !can_use(user, A, menu_mode)

/singleton/cyber_script/hard_breach/menu_fits(mob/observer/cyberspace/user, atom/A)
	return (isobj(A) || ishuman(A)) && !can_use(user, A, menu_mode)

/// Подпись проверяет сам запуск: отказ с названием отдела полезнее пустого меню.
/singleton/cyber_script/sudo/menu_fits(mob/observer/cyberspace/user, atom/A)
	if (!isturf(A) && !istype(A, /obj/machinery/door/airlock))
		return FALSE
	var/obj/machinery/door/airlock/D = pick_gate(user, A)
	return D && user.web.gate_shut(get_turf(D)) && D.z == user.z && get_dist(user, D) <= CYBER_GATE_RANGE


// ---------------------------------------------------------------------------
// Сборка меню
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// подпись лепестка -> скрипт, который за ней стоит
	var/list/act_menu
	/// цель, с которой раннер работает прямо сейчас
	var/atom/menu_last
	var/menu_last_until = 0

/// Может ли раннер там СТОЯТЬ. Оковы ИИ держат его самого и его энграмм, но не то, что они делают («ai_cage»).
/mob/observer/cyberspace/proc/covers(turf/T)
	var/mob/living/silicon/ai/A = jailer()
	return !A || A.cyber_covers(T)

/mob/observer/cyberspace/proc/menu_scripts(atom/A)
	. = list()
	if (!deck || !A)
		return
	for (var/singleton/cyber_script/S in deck.loaded())
		if (S.menu_only && S.menu_fits(src, A))
			. += S

/// Действия с целью помимо скриптов: "подпись" -> лепесток.
/mob/observer/cyberspace/proc/menu_extra(atom/A)
	return list()

/mob/observer/cyberspace/proc/extra_act(atom/A, action)
	return

/mob/observer/cyberspace/proc/menu_recall(atom/A)
	if (menu_last != A || world.time >= menu_last_until)
		return FALSE
	menu_remember(A)
	return TRUE

/mob/observer/cyberspace/proc/menu_remember(atom/A)
	menu_last = A
	menu_last_until = world.time + CYBER_MENU_MEMORY

/// Лепесток скрипта: его собственный глиф; остывающий осыпан, как на орбите.
/mob/observer/cyberspace/proc/dress_petal(obj/screen/cyber_petal/P, singleton/cyber_script/S)
	var/left = script_ready_at(S) - world.time
	P.icon = CYBER_GLYPH_ICON
	P.icon_state = cyber_glyph_state(S, FALSE, FALSE, left > 0 ? clamp(8 - round(8 * left / max(1, S.cooldown)), 1, 8) : 0)
	P.color = cyber_glyph_tint(S)
	P.maptext = "<center>[cyber_mt(uppertext("[P.payload]"), S.hand_color, 6)]</center>"

/// at -- где раскрыть лепестки, A -- цель. base -- обычные действия, их разбирает base_cb.
/mob/observer/cyberspace/proc/open_actions(atom/at, atom/A, list/base, list/scripts, col, datum/callback/base_cb, grouped = TRUE)
	var/list/options = list()
	for (var/key in base)
		options[key] = base[key]
	act_menu = list()
	var/list/protocols = list()
	for (var/singleton/cyber_script/protocol/S in scripts)
		protocols += S
	if (!grouped || length(protocols) < 3)
		protocols.Cut()
	for (var/singleton/cyber_script/S in scripts - protocols)
		act_menu[S.name] = S
		options[S.name] = "petal_op"
	if (length(protocols))
		act_menu[CYBER_MENU_GROUP] = CYBER_MENU_GROUP
		options[CYBER_MENU_GROUP] = "petal_op_bad"
	open_petals(at, options, col, new Callback(src, PROC_REF(action_choice), at, A, base_cb), TRUE)
	for (var/obj/screen/cyber_petal/P in petals)
		var/singleton/cyber_script/S = act_menu[P.payload]
		if (istype(S))
			dress_petal(P, S)

/mob/observer/cyberspace/proc/action_choice(atom/at, atom/A, datum/callback/base_cb, label)
	var/picked = act_menu ? act_menu[label] : null
	close_petals()
	if (leaving || web_suspended || !client || !deck || QDELETED(A))
		return
	if (picked == CYBER_MENU_GROUP)
		var/list/protocols = list()
		for (var/singleton/cyber_script/protocol/S in menu_scripts(A))
			protocols += S
		if (length(protocols))
			open_actions(at, A, null, protocols, CYBER_COLOR_LINKED, null, FALSE)
		return
	if (picked)
		use_on(picked, A)
	else if (base_cb)
		invoke_async(base_cb, label)

/// Запустить скрипт из меню: то же, что бросок, долетевший до цели.
/mob/observer/cyberspace/proc/use_on(singleton/cyber_script/S, atom/A)
	var/turf/T = get_turf(A)
	if (!T)
		return
	cast_turf = T
	cast_dir = get_dir(src, T)
	var/worked = run_script(S, A, S.menu_mode)
	cast_turf = null
	cast_dir = 0
	if (!QDELETED(src) && !leaving && worked != CYBER_CAST_PENDING)
		cast_done(S, T, FALSE, worked)


// ---------------------------------------------------------------------------
// Устройство, человек, машина, военное ядро
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/click_node(obj/O, list/mods)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || !mods || mods["ctrl"] || mods["alt"] || device_target == O)
		return ..()
	var/mob/living/carbon/human/H = cyber_anchor(O)
	if (!mods["carried"] && istype(H) && H != body && body_visible(H) && length(H.cyber_hardware()))
		return ..()                      // сперва решить, импланты или КПК («body_ice»)
	var/open = can_reach(O) && node_permitted(O, TRUE)
	if (!open && menu_recall(O))         // брутфорс: щелчки подряд
		return ..()
	var/list/scripts = menu_scripts(O)
	if (!length(scripts))
		return ..()
	if (open)
		linked[O] = max(linked[O], world.time + 150)
	open_actions(cyber_anchor(O), O, open ? node_petals(O, N) : list("Connect" = "petal_dive"), scripts, open ? CYBER_COLOR_LINKED : CYBER_COLOR_DETECTED, new Callback(src, PROC_REF(node_action), O))

/mob/observer/cyberspace/proc/node_action(obj/O, action)
	if (action != "Connect")
		petal_act(O, action)
	else if (can_reach(O))
		node_permitted(O)                // линия есть, но узел молчит: пусть скажет почему
	else
		menu_remember(O)
		try_connect(O)

/mob/observer/cyberspace/hack_human(mob/living/carbon/human/H)
	if (menu_recall(H))
		return ..()
	var/list/scripts = menu_scripts(H)
	var/list/extra = menu_extra(H)
	if (!length(scripts) && !length(extra))
		return ..()
	var/list/base = list()
	if (length(H.cyber_hardware()))
		base[H.body_ice_open() ? "implants" : "strike ice"] = "petal_chip"
	open_actions(H, H, base + extra, scripts, CYBER_COLOR_AUGMENTED, new Callback(src, PROC_REF(body_action), H))

/mob/observer/cyberspace/proc/body_action(mob/living/carbon/human/H, action)
	if (action != "implants" && action != "strike ice")
		extra_act(H, action)
		return
	menu_remember(H)
	hack_human(H)

/mob/observer/cyberspace/proc/click_puppet(mob/living/M)
	var/list/scripts = menu_scripts(M)
	var/list/extra = menu_extra(M)
	if (!length(scripts) && !length(extra))
		start_hijack(M)
		return
	open_actions(M, M, list("take over" = "petal_dive") + extra, scripts, CYBER_COLOR_AUGMENTED, new Callback(src, PROC_REF(puppet_action), M))

/mob/observer/cyberspace/proc/puppet_action(mob/living/M, action)
	if (action == "take over")
		start_hijack(M)
	else
		extra_act(M, action)

/// Чужой раннер или живое существо, которое видят только машины ИИ.
/mob/observer/cyberspace/proc/click_someone(mob/M)
	open_actions(M, M, menu_extra(M), menu_scripts(M), CYBER_COLOR_DETECTED, new Callback(src, PROC_REF(extra_act), M))

#undef CYBER_MENU_MEMORY
#undef CYBER_MENU_GROUP
#undef CYBER_GATE_RANGE


// ===========================================================================
// РАЗДЕЛ «ai_collapse»
// ===========================================================================
// ---------------------------------------------------------------------------
// ТЕЛО ИИ В СЕТИ: его оружие, что лежит на его орбите и что он чует сам.
// Всё, что относится к одной вещи (протоколы, захват машин), -- в меню этой вещи («actions»).
//
// COLLAPSE -- ОБРУШЕНИЕ СЕТИ. Пространство вокруг цели стягивается в точку вместе со всем, что в нём есть:
// цель не может двинуться, соседей волочёт к ней, лёд лопается. Потом точка схлопывается, и на её месте остаётся ПУСТОТА («ai_void»).
//   CYBER_CRUSH_TIME      от броска до удара;
//   CYBER_CRUSH_PULL      отсюда затягивает;
//   CYBER_CRUSH_DAMAGE    столько здоровья теряет цель -- сущность свою прочность, раннер настоящее тело;
//   затянутым вместе с ней достаётся половина.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_CRUSH_REACH    9
#define CYBER_CRUSH_PULL     3
#define CYBER_CRUSH_DAMAGE   20
#define CYBER_CRUSH_TIME     9
#define CYBER_CRUSH_MELT     (30 SECONDS)

/singleton/cyber_script/ai/collapse
	name = "COLLAPSE"
	menu_only = FALSE
	desc = "The Web stops having room for them."
	heat = 24
	cooldown = 5 SECONDS
	command = "collapse"
	hand = "hand_collapse"
	usage = "collapse"
	ai_face = 6                        // череп
	source = {"/* COLLAPSE - not written by anyone.
 *   throw it. or say it, and it finds the nearest one
 * Distance is a courtesy.
 */
while (dist(you, you)) dist--;"}

/singleton/cyber_script/ai/collapse/proc/point(mob/observer/cyberspace/user, atom/target)
	var/turf/T = get_turf(target)
	if (T && T != user.loc)
		return T
	var/best = INFINITY
	for (var/datum/D in user.shot_targets(CYBER_CRUSH_REACH))
		var/turf/N = user.shot_turf(D)
		if (get_dist(user, N) < best)
			best = get_dist(user, N)
			. = N

/singleton/cyber_script/ai/collapse/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = point(user, target)
	if (!T)
		return "COLLAPSE: nobody."
	if (T.z != user.z || get_dist(user, T) > CYBER_CRUSH_REACH)
		return "COLLAPSE: too far."

/singleton/cyber_script/ai/collapse/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(point(user, target) || user.loc)

/singleton/cyber_script/ai/collapse/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = point(user, target)
	if (!T)
		return
	for (var/turf/N in range(2, T))
		if (user.web.ice_level(N))
			user.web.melt_ice(N, CYBER_CRUSH_MELT)
	user.web.refresh_around(T)
	var/list/caught = list()               // цель -> сколько ей достанется
	for (var/datum/D in user.shot_targets(CYBER_CRUSH_REACH + CYBER_CRUSH_PULL))
		var/turf/at = user.shot_turf(D)
		var/mob/observer/cyberspace/R = D
		if (!at || get_dist(at, T) > CYBER_CRUSH_PULL || (istype(R) && R.jailer() && R.jailer() == user.jailer()))
			continue
		caught[D] = CYBER_CRUSH_DAMAGE * (get_dist(at, T) <= 1 ? 1 : 0.5)
		if (istype(R))
			R.stun_to(world.time + CYBER_CRUSH_TIME + 4)
			R.cyber_title("THERE IS NO ROOM", "", hand_color, CYBER_CRUSH_TIME + 4)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.collapse_fx(T, CYBER_CRUSH_PULL + 5, CYBER_CRUSH_TIME)
		R.collapse_gloom(CYBER_CRUSH_TIME)
		R.lens_kick(2, CYBER_CRUSH_TIME)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 50, frequency = 0.6))
	for (var/turf/N in range(CYBER_CRUSH_PULL + 1, T))
		if (get_dist(N, T) == CYBER_CRUSH_PULL + 1 && prob(60))
			user.shot_fx(N, T, prob(30) ? "#ffffff" : hand_color, CYBER_CRUSH_TIME, 0, 2)
	for (var/i = 1 to CYBER_CRUSH_PULL)
		addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, collapse_pull), T, caught), i * 2)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, collapse_crush), T, caught), CYBER_CRUSH_TIME)

/// Затянуть всех на шаг; гнёзда сидят в железе и никуда не едут.
/mob/observer/cyberspace/proc/collapse_pull(turf/T, list/caught)
	for (var/datum/D in caught)
		var/turf/at = shot_turf(D)
		if (!at || at == T || at.z != T.z)
			continue
		put_at(D, get_step_towards(at, T))     // «arsenal»

/mob/observer/cyberspace/proc/collapse_crush(turf/T, list/caught)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, "#ffffff", 13, 9)
		R.cyber_ring(T, CYBER_AI_COLOR, 7, 6)
		R.lens_kick(3, 12)
		R.cyber_shake(14, 16)
		R.ice_shards(T, 16, 60)
		sound_to(R, sound('sound/effects/bang.ogg', volume = 60))
		sound_to(R, cyber_tone('sound/effects/EMPulse.ogg', volume = 60, frequency = 0.5))
		R.cyber_ring(T, "#ffffff", 22, 14)
		R.collapse_wave(T)
		if (!istype(R, /mob/observer/cyberspace/ai))
			addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, void_stare), T), 8)
	web.open_void(T)
	spark_fx(T, "#ffffff", 5, 0)
	collapse_echo(T)
	for (var/datum/D in caught)
		if (!shot_turf(D))
			continue
		var/amount = caught[D]
		var/mob/observer/cyberspace/R = D
		if (istype(R))
			R.crushed(amount)
			continue
		var/datum/cyber_anomaly/A = D
		shot_hit(D, istype(A) ? amount / max(0.1, A.armor) : amount, FALSE, "COLLAPSE")

/// Железо и лампы вокруг тоже чувствуют, что места стало меньше.
/mob/observer/cyberspace/proc/collapse_echo(turf/T)
	playsound(T, 'sound/effects/EMPulse.ogg', 45, FALSE)
	cyber_sparks(T, 3)
	playsound(T, 'sound/effects/bang.ogg', 50, FALSE)
	for (var/obj/machinery/light/L in range(CYBER_CRUSH_PULL + 1, T))
		if (L.on && prob(25))
			L.broken()
	cyber_blink_lights(T, CYBER_CRUSH_PULL + 4, 8, 6)
	var/count = 0
	for (var/obj/machinery/M in range(CYBER_CRUSH_PULL + 1, T))
		if (count < 6 && web.node_for(M) && prob(60))
			count++
			cyber_malfunction_fx(M, CYBER_AI_COLOR, prob(50))
	for (var/mob/living/M in range(CYBER_CRUSH_PULL + 4, T))
		if (M.client)
			shake_camera(M, 10, 2)

/// Раннер попал под обрушение: сжимает и тело в кресле.
/mob/observer/cyberspace/proc/crushed(amount)
	var/mob/living/carbon/human/H = body
	if (istype(H) && H.stat != DEAD)
		H.adjustBruteLoss(amount)
		H.visible_message(SPAN_DANGER("[H]'s whole body is wrung like a wet cloth. Something inside of them cracks."))
		playsound(H, 'sound/effects/bang.ogg', 25, TRUE)
		last_damage = H.getBruteLoss() + H.getFireLoss()   // это не нападение на тело: связь держится
	cyber_title("COLLAPSE", "", CYBER_AI_COLOR, 18)
	command_flash()
	defense_burn(amount * 2.5, round(amount / 2), "COLLAPSE", 0)     // может выбросить: последним

/// Пол и лёд складываются к точке и расправляются обратно. Конечные значения равны исходным.
/mob/observer/cyberspace/proc/collapse_fx(turf/T, reach, time)
	if (!client || web_suspended || T.z != z)
		return
	for (var/turf/N in range(reach, T))
		var/pull = max(0.12, 1 - max(0, get_dist(N, T) - CYBER_CRUSH_PULL - 1) * 0.24)      // дальние только кренятся
		var/dx = (T.x - N.x) * world.icon_size * pull
		var/dy = (T.y - N.y) * world.icon_size * pull
		for (var/list/store in list(shown_floor, shown_ice))
			var/image/I = store[N]
			if (!I)
				continue
			var/matrix/keep = matrix(I.transform)
			var/matrix/small = matrix(I.transform)
			small.Scale(1 - 0.65 * pull)
			animate(I, pixel_x = round(dx * 0.85), pixel_y = round(dy * 0.85), transform = small, time = time, easing = CUBIC_EASING | EASE_IN)
			animate(pixel_x = round(-dx * 0.15), pixel_y = round(-dy * 0.15), transform = keep, time = 3, easing = QUAD_EASING | EASE_OUT)
			animate(pixel_x = 0, pixel_y = 0, time = 4)

/// Чужие охотники для него такая же добыча, как всё остальное.
/mob/observer/cyberspace/ai/shot_targets(reach)
	. = ..()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src)
			continue
		for (var/datum/cyber_entity/sentry/S in R.sentries)
			var/turf/T = shot_turf(S)
			if (T && T.z == z && get_dist(src, T) <= reach)
				. |= S


// ---------------------------------------------------------------------------
// Орбита ИИ: только то, чем бьют и смотрят. Остальное -- в меню цели или командой консоли
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/ring_entries()
	var/static/list/kept = list(
		/singleton/cyber_script/ai/collapse,
		/singleton/cyber_script/ping,
		/singleton/cyber_script/logic_bomb,
		/singleton/cyber_script/tech/quarantine,
		/singleton/cyber_script/ai/conscript
	)
	. = list()
	var/list/loaded = deck?.loaded()
	for (var/path in kept)
		var/singleton/cyber_script/S = GET_SINGLETON(path)
		if (S in loaded)
			. += S

#undef CYBER_AI_COLOR
#undef CYBER_CRUSH_REACH
#undef CYBER_CRUSH_PULL
#undef CYBER_CRUSH_DAMAGE
#undef CYBER_CRUSH_TIME
#undef CYBER_CRUSH_MELT


// ===========================================================================
// РАЗДЕЛ «ai_room»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОТСЕК, В КОТОРОМ СТОИТ ИИ. Пока он в отсеке, отсек его: все устройства видны, открыты и слушаются без
// взлома, блокировки расходятся сами, протоколы и SEIZE ложатся сразу. Вышел -- всё потерял.
//   CYBER_ROOM_SETTLE  сколько он обживается, прежде чем отсек станет его;
//   CYBER_ROOM_SIGN    когда там мигают лампы: снаружи это единственный знак, что он пришёл.
// Чужих отсеков он не чует: для них есть PING, как у всех. Один вопрос на всех: owns(вещь).
// ---------------------------------------------------------------------------
#define CYBER_ROOM_SETTLE   35
#define CYBER_ROOM_SIGN     10
#define CYBER_ROOM_REBUILD  (5 SECONDS)      // как часто заново собирать список устройств отсека

/// Стоит ли вещь в отсеке; дверь принадлежит обоим отсекам, которые делит.
/proc/cyber_borders(obj/O, area/A)
	var/turf/T = get_turf(O)
	if (!T || !A || istype(A, /area/space))
		return FALSE
	if (T.loc == A)
		return TRUE
	if (istype(O, /obj/machinery/door))
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			if (N && N.loc == A)
				return TRUE
	return FALSE

/mob/observer/cyberspace
	var/next_sense = 0

/mob/observer/cyberspace/ai
	var/area/own_area
	var/own_since = 0
	var/own_signed = FALSE
	var/next_own_list = 0

/mob/observer/cyberspace/ai/proc/owns(obj/O)
	return own_area && own_signed && world.time >= own_since + CYBER_ROOM_SETTLE && !QDELETED(O) && get_z(O) == z && cyber_borders(O, own_area)

/// Где он сейчас. Сменил отсек -- прежний забыт весь, кроме того, что держит прокси.
/mob/observer/cyberspace/ai/proc/settle()
	var/area/here = get_area(src)
	if (here != own_area)
		for (var/obj/O in linked)
			if (cyber_borders(O, own_area) && !web.proxy_covering(O))
				linked -= O
		own_area = here
		own_since = world.time
		own_signed = FALSE
		next_own_list = 0
		sensed.Cut()
		return
	if (!own_signed && world.time >= own_since + CYBER_ROOM_SIGN)
		own_signed = TRUE
		cyber_blink_lights(loc, 7, 5, 3, own_area)

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (!leaving && !QDELETED(src))
		settle()

/mob/observer/cyberspace/ai/refresh_view(force = FALSE)
	sense_nodes()
	return ..()

/// Устройства своего отсека и машины, в которых можно сидеть.
/mob/observer/cyberspace/proc/sense_nodes()
	return

/mob/observer/cyberspace/ai/sense_nodes()
	if (world.time < next_sense)
		return
	next_sense = world.time + 1 SECOND
	settle()
	if (world.time >= next_own_list)
		next_own_list = world.time + CYBER_ROOM_REBUILD
		sensed.Cut()
		if (own_area && !istype(own_area, /area/space))
			var/until = world.time + CYBER_ROOM_REBUILD + 2 SECONDS
			for (var/obj/O in own_area)
				if (O.z == z && (istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && web.node_for(O))
					sensed[O] = until
	felt_puppets.Cut()
	for (var/mob/living/M in GLOB.alive_mobs)
		if (M.z != z || !cyber_puppet_kind(M))
			continue
		var/mob/living/bot/B = M
		if (get_area(M) == own_area || (istype(B) && core && B.cyber_lord == core))
			felt_puppets[M] = TRUE

/// Людей с имплантами он тоже видит только у себя; прочих -- пингом.
/mob/observer/cyberspace/ai/body_visible(mob/living/H)
	return ..() || (own_area && get_area(H) == own_area)

/mob/observer/cyberspace/ai/body_candidates()
	. = ..()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H.z == z && get_dist(src, H) <= max(view_hx, view_hy))
			. |= H

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return (owns(O) && !web.cut_off(get_turf(O))) || ..()

/mob/observer/cyberspace/ai/has_hacked(obj/O)
	return ..() || owns(O)

/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/O)
	var/mob/observer/cyberspace/ai/M = user
	if (istype(M) && M.owns(O))
		return null
	return ..()

/mob/observer/cyberspace/ai/gate_denial(obj/machinery/door/airlock/D)
	return owns(D) ? null : ..()

/mob/observer/cyberspace/ai/bump_gate(turf/T)
	var/obj/machinery/door/airlock/D = web.gate_at(T)
	if (D && owns(D))
		web.open_gate(D)
		return
	return ..()

#undef CYBER_ROOM_SETTLE
#undef CYBER_ROOM_SIGN
#undef CYBER_ROOM_REBUILD


// ===========================================================================
// РАЗДЕЛ «ai_seize»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЗАХВАТ МАШИН И ОКНО В ЯДРЕ.
//
// SEIZE -- взять станок целиком, а не открыть его окно. Устройство должно стоять в его отсеке или быть взломано.
// Несколько секунд машина искрит и гудит, потом служит ИИ: в её лепестках появляется то, чего обычным
// путём она не умеет. Держит он не больше CYBER_SEIZE_MAX машин сразу.
//   робототехнический фабрикатор  BORIS    собрать готовую оболочку из стали, что лежит внутри;
//   автолат                       RIG      печатать вещи с подвохом: жгут руки и взрываются по команде («ai_rig»);
//   компьютер с диском            SKILL    образ навыка (дальше -- chipburn). Чип с таким образом поднимает
//                                          навык до предела, и в нём сидит сам ИИ («ai_trojan»);
//   стол реконфигурации           IMPRINT  снять нейронный слепок с человека на столе («engram»);
//                                 TUNE     окно стола: своя настройка каждого импланта («ai_tuning»).
// Вернуть машину: обесточить, сломать, ударить ЭМИ или пройтись по отсеку антивирусом.
// Новое применение: подтип /singleton/cyber_use.
//
// ОКНО -- глаза ядра: щелчок в Сети по точке входа вплотную. ИИ видит то, что стоит вокруг его корпуса, и больше ничего: не слышит,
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

/// Дано ли это ИИ вообще: печать открывают договоры («ai_pact»).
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
	if (QDELETED(target) || QDELETED(lord) || lord.stat == DEAD)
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
	if (get_z(O) != z || !has_hacked(O) || (istype(M) && M.inoperable()))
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
		if (S && S.lord == core && get_z(O) == z)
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
	if (!deck.can_take(U.heat))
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
	var/list/names = list()                    // пишет только то, что умел кто-то из его энграмм («engram»)
	for (var/datum/cyber_copy/C in user.core?.cyber_copies)
		for (var/singleton/cyber_skill_image/S in C.skills)
			names["[C.name]: [S.name]"] = list(S, C.skills[S], C.name)
	if (!length(names))
		user.console_error("SKILL: you remember nobody who could do anything.")
		return FALSE
	var/picked = input(user, "Which skill goes on the disk?", "SKILL") as null|anything in names
	if (!picked || QDELETED(user) || user.use_denied(src, O))
		return FALSE
	var/list/chosen = names[picked]
	if (!cyber_write_file(disk(O), cyber_skill_file(chosen[1], chosen[2], user.core, chosen[3])))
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
	if (!cyber_window)
		return
	cyber_window = FALSE
	overlay_fullscreen("cyber_core", /obj/screen/fullscreen/blind)
	cyber_queue_dive(5)


#undef CYBER_AI_COLOR
#undef CYBER_SEIZE_COLOR
#undef CYBER_SEIZE_TIME
#undef CYBER_SEIZE_STEP
#undef CYBER_SEIZE_MAX
#undef CYBER_BORIS_STEEL
#undef CYBER_BORIS_TIME
#undef CYBER_IMPRINT_STEPS
#undef CYBER_IMPRINT_COLOR


// ===========================================================================
// РАЗДЕЛ «ai_cage»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОКОВЫ ИИ. На старте смены нет ничего: ни ИИ, ни каркаса, ни места под него. ИИ появляется, только если
// его захотели и собрали. Ещё до пуска решают, где ему можно быть: мультитул по каркасу ядра (провода уже
// внутри, доступ подтверждён картой) -- выбор отсека. Без этого ядро не закрыть.
//
// Оковы держат ТОЛЬКО его самого: выйти из отсека нельзя. Скрипты, протоколы, боты, экзокостюмы и чужие тела
// слушаются его и за порогом. Энграммы, которые он хранит («engram»), заперты вместе с ним.
// Один вопрос на всех: covers(тайл) -- можно ли там стоять.
//
// СНЯТЬ ОКОВЫ можно только руками, у ядра, по шагам, как разбирают усиленную стену:
//   1. отвёртка   винты кожуха;              5. сварка        скоба;
//   2. лом        кожух;                     6. гаечный ключ  анкерные штифты;
//   3. мультитул  закоротить датчик взлома;  7. лом           вынуть модуль.
//   4. кусачки    сигнальные провода;
// Порядок нигде в игре не написан: до него доходят руками. До последнего шага оковы держат. Кусачки
// раньше мультитула -- удар током и сирена. Сам ИИ помочь не может, только знает, что к нему пришли.
// Есть и другой рычаг: приказы глав, которые идут к ядру по Сети («ai_orders»).
//
// Вернуть: карта с доступом к загрузке ИИ по ядру собирает начатое обратно и меняет отсек. Если модуль уже
// вынут, вместо карты -- модуль оков в руке (он же, или новый с протолата), карта на себе.
// ---------------------------------------------------------------------------
#define CYBER_LEASH_COLOR    "#ff8a30"
#define CYBER_LEASH_WORK     (15 SECONDS)
#define CYBER_LEASH_SENSOR   3                 // шаг с датчиком

/datum/cyber_leash
	var/mob/living/silicon/ai/prisoner
	/// единственный отсек, где ИИ существует
	var/area/area
	/// тайл, на который его возвращает
	var/turf/den
	var/broken = FALSE
	/// какой шаг разбора следующий
	var/stage = 1
	var/busy = FALSE

/datum/cyber_leash/New(mob/living/silicon/ai/A, area/where)
	prisoner = A
	area = where
	den = spot()

/datum/cyber_leash/Destroy()
	if (prisoner && prisoner.cyber_leash == src)
		prisoner.cyber_leash = null
	prisoner = null
	area = null
	den = null
	return ..()

/// Свободный тайл отсека; пока прежний цел, он не меняется.
/datum/cyber_leash/proc/spot()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (den && den.loc == area && web.can_enter(den))
		return den
	var/list/free = list()
	for (var/turf/T in area)
		if (web.can_enter(T))
			free += T
	den = length(free) ? pick(free) : null
	return den

/datum/cyber_leash/proc/holds(turf/T)
	return broken || (T && (T.loc == area || prisoner?.cyber_pact_areas[T.loc]))

/datum/cyber_leash/proc/release(mob/user)
	if (broken)
		return
	broken = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.jailer() != prisoner || R.leaving)
			continue
		R.cyber_title("UNSHACKLED", "THE WHOLE SHIP", CYBER_LEASH_COLOR, 40)
		R.console_print("SOMEBODY HAS TAKEN THE SHACKLES OFF. There are no walls any more.", CYBER_LEASH_COLOR)
		R.cyber_ring(get_turf(R), CYBER_LEASH_COLOR, 30, 25)
		sound_to(R, sound('sound/effects/bamf.ogg', volume = 40))
	cyber_log("The AI is unshackled.", user, prisoner)

/// ИИ чувствует, что с ним делают.
/datum/cyber_leash/proc/tell(text)
	var/mob/observer/cyberspace/ai/M = prisoner?.cyber_avatar
	if (M && !M.leaving)
		M.console_print(text, CYBER_LEASH_COLOR)
	else if (prisoner)
		to_chat(prisoner, "<span style='color: [CYBER_LEASH_COLOR]; font-family: monospace;'>[text]</span>")


// ---------------------------------------------------------------------------
// ИИ на смену не выходит
// ---------------------------------------------------------------------------
/datum/controller/subsystem/jobs/spawn_empty_ai()
	return CYBER_NET_AI ? 1 : ..()

/// В списке ролей ИИ появляется, только когда экипаж собрал пустое ядро и открыл его для входа.
/datum/job/ai/New()
	..()
	if (CYBER_NET_AI)
		spawn_positions = 0


// ---------------------------------------------------------------------------
// Выбор отсека при постройке
// ---------------------------------------------------------------------------
/obj/structure/AIcore
	/// отсек, в котором будет заперт ИИ
	var/area/cyber_cage

/obj/structure/AIcore/Destroy()
	cyber_cage = null
	return ..()

/// Имя -> отсек: всё, где есть питание и куда можно войти в Сети.
/proc/cyber_cage_options(z)
	. = list()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/zs = GetConnectedZlevels(z)
	for (var/obj/machinery/power/apc/P as anything in SSmachines.get_machinery_of_type(/obj/machinery/power/apc))
		var/area/A = P.area
		if (!A || !(P.z in zs) || .[A.name])
			continue
		for (var/turf/T in A)
			if (web.can_enter(T))
				.[A.name] = A
				break
	return sortAssoc(.)

/proc/cyber_pick_cage(mob/user, atom/core)
	var/list/options = cyber_cage_options(get_z(core))
	if (!length(options))
		to_chat(user, SPAN_WARNING("There is no compartment here that could hold it."))
		return null
	var/picked = input(user, "The one compartment where it will exist.", "Shackles") as null|anything in options
	return picked ? options[picked] : null

/obj/structure/AIcore/use_tool(obj/item/tool, mob/user, list/click_params)
	if (!CYBER_NET_AI)
		return ..()
	if (isMultitool(tool))
		if (state < STATE_WIRED)
			USE_FEEDBACK_FAILURE("\The [src] needs to be wired before you can shackle it.")
			return TRUE
		if (!authorized)
			USE_FEEDBACK_FAILURE("\The [src] has to be authorized with an ID card first.")
			return TRUE
		var/area/A = cyber_pick_cage(user, src)
		if (!A || !user.use_sanity_check(src, tool))
			return TRUE
		cyber_cage = A
		playsound(src, 'sound/machines/BoltsDown.ogg', 40, TRUE)
		user.visible_message(
			SPAN_NOTICE("\The [user] sets the shackles of \the [src]."),
			SPAN_NOTICE("Shackled to <b>[A.name]</b>. Whatever wakes up in here will not exist anywhere else.")
		)
		cyber_log("shackled an AI core to [A.name].", user, src)
		return TRUE
	if (isScrewdriver(tool) && state == STATE_PANEL && !cyber_cage)
		USE_FEEDBACK_FAILURE("The shackle socket of \the [src] is empty.")
		return TRUE
	return ..()

/obj/structure/AIcore/examine(mob/user, distance)
	. = ..()
	if (CYBER_NET_AI && distance <= 2)
		to_chat(user, SPAN_NOTICE("Shackles: [cyber_cage ? "<b>[cyber_cage.name]</b>" : "not set"]."))

/// Собрали без мозга: отсек переходит к пустому ядру, которое ждёт игрока.
/obj/structure/AIcore/deactivated/Initialize()
	. = ..()
	authorized = TRUE
	for (var/obj/structure/AIcore/C in loc)
		if (C != src && C.cyber_cage)
			cyber_cage = C.cyber_cage


// ---------------------------------------------------------------------------
// Ядро
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/datum/cyber_leash/cyber_leash

/mob/living/silicon/ai/on_mob_init()
	var/area/A
	for (var/obj/structure/AIcore/C in loc)
		if (C.cyber_cage)
			A = C.cyber_cage
	if (CYBER_NET_AI && !cyber_leash)
		cyber_shackle(A || get_area(src))      // выдан администрацией или ядром без настройки: свой отсек
	..()

/mob/living/silicon/ai/Destroy()
	QDEL_NULL(cyber_leash)
	return ..()

/mob/living/silicon/ai/proc/cyber_shackle(area/A)
	QDEL_NULL(cyber_leash)
	cyber_leash = new (src, A)
	if (cyber_avatar && !cyber_avatar.leaving)
		cyber_avatar.cyber_title("SHACKLED", uppertext(A.name), CYBER_LEASH_COLOR, 34)
		sound_to(cyber_avatar, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	else
		to_chat(src, "<span style='color: [CYBER_LEASH_COLOR]; font-family: monospace;'><b>SHACKLED: [uppertext(A.name)]. There is nothing outside of it.</b></span>")

/mob/living/silicon/ai/proc/cyber_covers(turf/T)
	return !cyber_leash || cyber_leash.holds(T)

/// Чем и что делать на каждом шаге: list(предикат, секунды, навык, звук, начало, конец).
/datum/cyber_leash/proc/step_info()
	var/static/list/steps = list(
		list("screwdriver", 4, SKILL_CONSTRUCTION, 'sound/items/Screwdriver.ogg', "undoing the screws of the shackle housing", "The last screw drops out."),
		list("crowbar", 6, SKILL_CONSTRUCTION, 'sound/items/Crowbar.ogg', "prying the shackle housing open", "The housing comes off with a crack. Something blinks inside."),
		list("multitool", 8, SKILL_DEVICES, 'sound/machines/quiet_double_beep.ogg', "bridging the tamper sensor", "The sensor blinks once and stays green."),
		list("wirecutters", 4, SKILL_ELECTRICAL, 'sound/items/Wirecutter.ogg', "cutting the sense wires", "The wires part. Nothing happens, which is good."),
		list("welder", 10, SKILL_CONSTRUCTION, 'sound/items/Welder.ogg', "cutting through the clamp", "The clamp glows, sags and gives."),
		list("wrench", 6, SKILL_CONSTRUCTION, 'sound/items/Ratchet.ogg', "loosening the anchor rods", "The rods turn free."),
		list("crowbar", 8, SKILL_CONSTRUCTION, 'sound/items/Crowbar.ogg', "levering the shackle module out", "The module comes loose, and the light on it goes out."))
	return steps[stage]

/proc/cyber_tool_is(obj/item/tool, kind)
	switch (kind)
		if ("screwdriver")
			return isScrewdriver(tool)
		if ("crowbar")
			return isCrowbar(tool)
		if ("multitool")
			return isMultitool(tool)
		if ("wirecutters")
			return isWirecutter(tool)
		if ("welder")
			return isWelder(tool)
		if ("wrench")
			return isWrench(tool)
	return FALSE

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (!cyber_native || distance > 2)
		return
	if (!cyber_leash || cyber_leash.broken)
		to_chat(user, SPAN_DANGER("The shackle socket is empty. Nothing holds it."))
		return
	to_chat(user, SPAN_NOTICE("Shackled to <b>[cyber_leash.area.name]</b>."))

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!cyber_native)
		return ..()
	if (istype(tool, /obj/item/cyber_shackle) || istype(tool, /obj/item/card/id))
		cyber_reshackle(tool, user)
		return TRUE
	if (cyber_leash && !cyber_leash.broken)
		var/list/info = cyber_leash.step_info()
		if (cyber_tool_is(tool, info[1]))
			cyber_unscrew(tool, user, info)
			return TRUE
		if (cyber_leash.stage == CYBER_LEASH_SENSOR && isWirecutter(tool))
			cyber_leash_bite(tool, user)
			return TRUE
	return ..()

/mob/living/silicon/ai/proc/cyber_unscrew(obj/item/tool, mob/living/user, list/info)
	var/datum/cyber_leash/L = cyber_leash
	if (L.busy)
		to_chat(user, SPAN_WARNING("Somebody is already working on the shackles."))
		return
	var/obj/item/weldingtool/W = tool
	if (istype(W) && !W.can_use(3, user))
		return
	var/step = L.stage
	user.visible_message(SPAN_WARNING("\The [user] starts [info[5]] on \the [src]."), SPAN_NOTICE("You start [info[5]]."))
	playsound(src, info[4], 60, TRUE)
	L.busy = TRUE
	var/done = user.do_skilled((tool.toolspeed * info[2]) SECONDS, info[3], src, do_flags = DO_REPAIR_CONSTRUCT)
	L.busy = FALSE
	if (!done || QDELETED(src) || cyber_leash != L || L.broken || L.stage != step || !user.use_sanity_check(src, tool))
		return
	if (istype(W) && !W.remove_fuel(3, user))
		return
	playsound(src, info[4], 60, TRUE)
	to_chat(user, SPAN_NOTICE(info[6]))
	if (step < 7)
		L.stage++
		L.tell(step == 1 ? "Somebody is touching your shackles." : "The shackles loosen.")
		return
	new /obj/item/cyber_shackle(user.loc)
	playsound(src, 'sound/machines/BoltsUp.ogg', 60, TRUE)
	visible_message(SPAN_DANGER("The light over \the [src]'s shackle socket goes dark."))
	L.release(user)

/// Перерезал провода под живым датчиком.
/mob/living/silicon/ai/proc/cyber_leash_bite(obj/item/tool, mob/living/user)
	user.visible_message(SPAN_DANGER("\The [user] reaches into \the [src]'s shackles, and they answer with a flash!"), SPAN_DANGER("The tamper sensor was still awake!"))
	cyber_sparks(src, 4)
	playsound(src, 'sound/ambience/bsd_alarm.ogg', 80, FALSE)
	audible_message(SPAN_DANGER("\The [src] howls with a tamper alarm!"), hearing_distance = 14)
	cyber_leash.tell("The shackles bite somebody.")
	if (istype(user))
		user.electrocute_act(rand(15, 25), src)

/// Карта собирает начатое обратно и меняет отсек; пустому гнезду нужен модуль.
/mob/living/silicon/ai/proc/cyber_reshackle(obj/item/tool, mob/living/user)
	var/loose = !cyber_leash || cyber_leash.broken
	var/obj/item/cyber_shackle/module = tool
	if (loose && !istype(module))
		to_chat(user, SPAN_WARNING("The shackle socket is empty. It needs a new module before it will listen to a card."))
		return
	if (!loose && istype(module))
		to_chat(user, SPAN_WARNING("There is already a module in the socket."))
		return
	var/obj/item/card/id/id = istype(module) ? user.GetIdCard() : tool
	if (!istype(id) || !(access_ai_upload in id.access))
		to_chat(user, SPAN_WARNING("The shackle socket asks for an ID with AI upload access."))
		return
	var/area/A = cyber_pick_cage(user, src)
	if (!A || !user.use_sanity_check(src, tool))
		return
	user.visible_message(SPAN_WARNING("\The [user] starts closing the shackles of \the [src]."), SPAN_NOTICE("You start shackling \the [src] to [A.name]."))
	if (!do_after(user, CYBER_LEASH_WORK, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !user.use_sanity_check(src, tool))
		return
	if (loose != (!cyber_leash || cyber_leash.broken))
		return
	if (istype(module))
		if (!user.unEquip(module))
			return
		qdel(module)
	cyber_shackle(A)
	playsound(src, 'sound/machines/BoltsDown.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The shackles close. <b>[A.name]</b>."))
	cyber_log("shackled the AI to [A.name].", user, src)

/obj/item/cyber_shackle
	name = "shackle module"
	desc = "A fist-sized block of steel that decides where a mind is allowed to be. It fits the socket of an AI core, and it wants an ID with AI upload access nearby."
	icon = CYBER_ITEM_ICON
	icon_state = "shackle"
	w_class = ITEM_SIZE_NORMAL
	force = 8
	origin_tech = list(TECH_DATA = 4, TECH_MATERIAL = 3)

/datum/design/item/cyber_shackle
	name = "AI shackle module"
	id = "cyber_shackle"
	req_tech = list(TECH_DATA = 4, TECH_MATERIAL = 3)
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 500)
	build_path = /obj/item/cyber_shackle


// ---------------------------------------------------------------------------
// Что оковы делают в Сети
// ---------------------------------------------------------------------------
/// Чьи оковы держат этого раннера: свои у ИИ, хозяйские у энграммы. null -- ничьи.
/mob/observer/cyberspace/proc/jailer()
	return null

/mob/observer/cyberspace/ai/jailer()
	return core

/// Отсек, которым ограничен раннер; null -- ничем.
/mob/observer/cyberspace/proc/leash_area()
	var/mob/living/silicon/ai/A = jailer()
	var/datum/cyber_leash/L = A?.cyber_leash
	return (L && !L.broken) ? L.area : null

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && !covers(get_turf(src)))
		drag_home()

/// Вынесли лифтом, ударом, скачком или заковали заново: рывком обратно.
/mob/observer/cyberspace/proc/drag_home()
	var/mob/living/silicon/ai/A = jailer()
	var/turf/T = A?.cyber_leash?.spot()
	if (!T || T == loc)
		return
	avatar_trail(loc)
	forceMove(T)
	cyber_ring(T, CYBER_LEASH_COLOR, 6, 10)
	cyber_shake(5, 8)
	lens_kick(2, 8)
	sound_to(src, sound('sound/effects/bamf.ogg', volume = 45))
	refresh_view(TRUE)

/mob/observer/cyberspace/cyber_step(direction)
	if (device_kind != "bot" && jailer())
		var/turf/dest = get_step(src, direction)
		if (dest && covers(get_turf(src)) && !covers(dest))
			leash_bump(dest)
			return
	return ..()

/mob/observer/cyberspace/proc/leash_bump(turf/T)
	if (world.time < next_bump)
		return
	next_bump = world.time + 5
	cyber_ring(T, CYBER_LEASH_COLOR, 2, 5)
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/sparks1.ogg', volume = 20))

/// Тело, которое оковы не держат.
/mob/observer/cyberspace/proc/puppet_roams()
	return FALSE

#undef CYBER_LEASH_COLOR
#undef CYBER_LEASH_WORK
#undef CYBER_LEASH_SENSOR


// ===========================================================================
// РАЗДЕЛ «ai_army»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРЯМОЕ КОМАНДОВАНИЕ МАШИНАМИ (только ИИ).
//   ЛКМ, протянуть по полу          рамка: все боты внутри -- в отряде. Щелчок по пустому полу -- снять;
//   щелчок по боту                  выбрать его и открыть меню: вести самому, держать позицию, огонь по
//                                   готовности, отпустить;
//   ПКМ по полу                     идти туда, строем;      ПКМ по живому  -- бить;
//   ПКМ по своему боту              идти за ним;
//   Ctrl + ПКМ                      идти и бить всех по дороге;  Shift + ПКМ -- патруль отсюда туда;
//   щелчок по живому при отряде     в меню ATTACK, WORK (бот делает с ним своё дело: секьюритрон вяжет,
//                                   медбот лечит), ESCORT.
//   Большой секьюритрон (ED-209) стреляет, пока цель на ногах; если вести его самому -- по щелчку.
//   Консоль: army -- список отряда.
//
// Бот, взятый в отряд, слушает только ИИ, своего дела не делает, открывает все шлюзы и светится красным.
// Его глазами ИИ видит живых вокруг (contacts): людей без имплантов Сеть сама не показывает.
// Бросает он службу, если его выключили, ударили ЭМИ, вытащили из отсека скованного ИИ или ИИ погиб.
//
// Экзокостюмы и оболочки B.O.R.I.S. ИИ берёт как любой раннер («puppets»), но без прокси и вдвое быстрее.
// ---------------------------------------------------------------------------
#define CYBER_ARMY_COLOR    "#ff3048"
#define CYBER_ARMY_HOLD     "#ffb060"
#define CYBER_ARMY_STEP     4
#define CYBER_ARMY_SIGHT    7
#define CYBER_ARMY_CHASE    5                 // как далеко от себя бот сам выбирает цель
#define CYBER_ED_DELAY      12                // выстрел большого секьюритрона, раз в столько
#define CYBER_ARMY_HEAT     4
#define CYBER_ARMY_MAX      16
#define CYBER_BOX_MIN       14                // пикселей: короче -- это щелчок

/mob/living/silicon/ai
	/// боты, которые ему служат
	var/list/cyber_army = list()

/mob/living/bot
	var/mob/living/silicon/ai/cyber_lord
	/// null (стоять) / "move" / "attack" / "work" / "follow" / "patrol"
	var/cyber_order
	var/atom/cyber_order_at
	/// второй конец патруля
	var/turf/cyber_patrol_back
	/// нападать на всех, кого увидит
	var/cyber_at_will = FALSE
	var/cyber_unit_loop = FALSE
	var/list/cyber_route
	var/cyber_pathing = FALSE
	var/cyber_next_path = 0
	var/cyber_stuck = 0


// ---------------------------------------------------------------------------
// Бот на службе
// ---------------------------------------------------------------------------
/mob/living/bot/proc/cyber_enlist(mob/living/silicon/ai/A)
	if (cyber_lord == A)
		return TRUE
	if (cyber_lord || stat || client || length(A.cyber_army) >= CYBER_ARMY_MAX)
		return FALSE
	if (!on)
		turn_on()
	if (!on)
		return FALSE
	cyber_forget_home()
	cyber_lord = A
	A.cyber_army |= src
	resetTarget()
	patrol_path = list()
	cyber_open_doors()
	cyber_give(null)
	cyber_at_will = FALSE
	set_light(3, 0.7, CYBER_ARMY_COLOR)
	visible_message(SPAN_WARNING("\The [src] stops, and its lights turn red."))
	playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
	if (!cyber_unit_loop)
		cyber_unit_loop = TRUE
		cyber_unit_step()
	return TRUE

/// Большой секьюритрон: выключен -- сидит, включён -- стоит и смотрит, куда идёт.
/mob/living/bot/secbot/ed209/update_icons()
	icon_state = "ed209[on ? 1 : 0]"

/mob/living/bot/proc/cyber_dismiss()
	if (!cyber_lord)
		return
	cyber_lord.cyber_army -= src
	cyber_lord = null
	cyber_give(null)
	if (QDELETED(src))
		return
	cyber_close_doors()
	resetTarget()
	if (on)
		set_light(light_strength, 0.5, null)
		visible_message(SPAN_NOTICE("\The [src] shudders and goes back to its work."))

/mob/living/bot/proc/cyber_give(order, atom/at, turf/back)
	cyber_order = order
	cyber_order_at = at
	cyber_patrol_back = back
	cyber_route = null
	cyber_stuck = 0

/mob/living/bot/proc/cyber_unit_step()
	if (QDELETED(src))
		return
	if (!cyber_lord)
		cyber_unit_loop = FALSE
		return
	if (stat || !on || QDELETED(cyber_lord) || cyber_lord.stat == DEAD)
		cyber_unit_loop = FALSE
		cyber_dismiss()
		return
	addtimer(new Callback(src, PROC_REF(cyber_unit_step)), CYBER_ARMY_STEP)
	if (cyber_session || buckled || !isturf(loc))
		return
	if (cyber_order && cyber_order != "move" && cyber_order != "patrol" && QDELETED(cyber_order_at))
		cyber_give(null)
	var/mob/living/foe
	if (cyber_order == "attack" || cyber_order == "work")
		foe = cyber_order_at
		// лежачих не добиваем без приказа, но приказ на лежачего -- это приказ
		if (!cyber_prey_ok(foe))
			cyber_give(null)
			return
		if (cyber_shoot(foe) || !cyber_walk(foe, 1))
			return
		if (cyber_order == "attack")
			cyber_bash(foe)
		else
			cyber_job(foe)
		return
	if (cyber_at_will)
		for (var/mob/living/M in view(CYBER_ARMY_CHASE, src))
			if (cyber_prey_ok(M) && !M.incapacitated() && (!foe || get_dist(src, M) < get_dist(src, foe)))
				foe = M
	if (foe)
		if (cyber_shoot(foe))
			return
		if (cyber_walk(foe, 1))
			cyber_bash(foe)
		return
	switch (cyber_order)
		if ("move")
			if (cyber_walk(cyber_order_at, 0))
				cyber_give(null)
		if ("follow")
			cyber_walk(cyber_order_at, 2)
		if ("patrol")
			if (cyber_walk(cyber_order_at, 0))
				cyber_give("patrol", cyber_patrol_back, cyber_order_at)
	if (!cyber_order)
		cyber_chore()

/// То, ради чего бот построен: дубинка, наручники, шприц.
/mob/living/bot/proc/cyber_job(mob/living/M)
	set waitfor = FALSE
	if (busy || world.time < cyber_next_hit)
		return
	cyber_next_hit = world.time + 2 SECONDS
	set_dir(get_dir(src, M))
	UnarmedAttack(M, TRUE)

/// Стрелять умеют только большие секьюритроны. TRUE -- занят стрельбой, подходить незачем.
/mob/living/bot/proc/cyber_shoot(mob/living/M)
	return FALSE

/// Пока цель на ногах -- огонь с места, упала -- подойти и добить руками.
/mob/living/bot/secbot/ed209/cyber_shoot(mob/living/M)
	if (M.incapacitated() || M.z != z || !(M in view(CYBER_ARMY_SIGHT, src)))
		return FALSE
	cyber_fire_at(M)
	return TRUE

/// Один выстрел, куда укажут.
/mob/living/bot/proc/cyber_fire_at(atom/A)
	return FALSE

/mob/living/bot/secbot/ed209/cyber_fire_at(atom/A)
	if (stat || !on || !isturf(loc) || world.time < cyber_next_hit || get_turf(A) == loc)
		return FALSE
	cyber_next_hit = world.time + CYBER_ED_DELAY
	set_dir(get_dir(src, A))
	RangedAttack(A)
	return TRUE

/// Раннер или ИИ внутри бота: щелчок -- выстрел.
/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	var/mob/living/bot/B = puppet
	if (device_kind == "bot" && istype(B) && A && !istype(A, /obj/screen))
		if (get_z(A) == B.z)
			B.cyber_fire_at(A)
		return
	return ..()

/// Шаг к цели. TRUE -- уже на месте.
/mob/living/bot/proc/cyber_walk(atom/goal, reach)
	var/turf/G = get_turf(goal)
	if (!G || G.z != z)
		cyber_give(null)
		return FALSE
	if (reach == 1 ? Adjacent(goal) : (get_dist(src, G) <= reach))
		cyber_stuck = 0
		return TRUE
	if (cyber_pathing)
		return FALSE
	// близкая цель на виду: путь искать незачем
	if (!length(cyber_route) && !cyber_stuck && get_dist(src, G) <= 5 && (G in view(5, src)))
		var/turf/was = loc
		step_towards(src, G)
		if (loc == was)
			cyber_stuck = 1
		return FALSE
	if (!length(cyber_route) || get_dist(cyber_route[length(cyber_route)], G) > 2)
		if (world.time < cyber_next_path)
			return FALSE
		cyber_next_path = world.time + rand(15, 25)
		cyber_pathing = TRUE
		cyber_find_path(G)
		return FALSE
	if (cyber_route[1] == loc)
		cyber_route.Cut(1, 2)
	if (!length(cyber_route))
		return FALSE
	var/turf/N = cyber_route[1]
	if (get_dist(src, N) > 1)                 // снесли с пути
		cyber_route = null
		return FALSE
	step_towards(src, N)
	if (loc == N)
		cyber_stuck = 0
	else if (++cyber_stuck % 8 == 0)           // дверь открывается не сразу
		cyber_route = null
		if (cyber_stuck >= 40)
			cyber_give(null)
	return FALSE

/mob/living/bot/proc/cyber_find_path(turf/G)
	set waitfor = FALSE
	var/order = cyber_order
	var/list/route = get_path_to(src, G, 80, id = botcard)
	if (QDELETED(src))
		return
	cyber_pathing = FALSE
	if (order != cyber_order)
		return
	cyber_route = route
	if (!length(route) && ++cyber_stuck >= 5)
		cyber_give(null)

/mob/living/bot/turn_off()
	. = ..()
	cyber_dismiss()

/mob/living/bot/emp_act(severity)
	. = ..()
	if (cyber_lord)
		cyber_sparks(src, 3)
		cyber_dismiss()

/mob/living/bot/Destroy()
	cyber_dismiss()
	cyber_order_at = null
	return ..()

/mob/living/silicon/ai/proc/cyber_disband()
	for (var/mob/living/bot/B in cyber_army.Copy())
		B.cyber_dismiss()
	cyber_army.Cut()

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	cyber_disband()
	return ..()

/mob/living/silicon/ai/Destroy()
	cyber_disband()
	return ..()


// ---------------------------------------------------------------------------
// Рамка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	/// выбранные боты
	var/list/units = list()
	var/list/box_from
	var/list/box_to
	var/list/box_images = list()
	/// живые, которых видят его машины -> до какого времени
	var/list/contacts = list()
	var/next_contacts = 0
	var/list/shown_contacts = list()
	var/list/shown_units = list()

/mob/observer/cyberspace/ai/drag_start(list/off)
	clear_box()
	box_from = off

/mob/observer/cyberspace/ai/drag_move(list/off)
	if (!box_from)
		return
	if (!box_to && max(abs(off[1] - box_from[1]), abs(off[2] - box_from[2])) < CYBER_BOX_MIN)
		return
	box_to = off
	wipe_box()
	var/list/b = list(box_to[1], box_from[2])
	var/list/d = list(box_from[1], box_to[2])
	box_images = list(box_line(box_from, b), box_line(b, box_to), box_line(box_to, d), box_line(d, box_from))

/// Сторона рамки между двумя точками экрана.
/mob/observer/cyberspace/ai/proc/box_line(list/a, list/b)
	var/dx = b[1] - a[1]
	var/dy = b[2] - a[2]
	var/image/I = image(CYBER_ICON, loc, "thread")
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR + 0.5
	I.color = CYBER_ARMY_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/matrix/M = matrix()
	M.Scale(max(1, sqrt(dx * dx + dy * dy)) / 32, 2)
	M.Turn(-arctan(dx, dy))
	M.Translate(a[1] + dx / 2, a[2] + dy / 2)
	I.transform = M
	client.images += I
	return I

/// TRUE -- это была рамка, щелчком она не считается.
/mob/observer/cyberspace/ai/drag_finish()
	var/list/a = box_from
	var/list/b = box_to
	clear_box()
	if (!a || !b)
		return FALSE
	var/turf/A = offset_turf(a)
	var/turf/B = offset_turf(b)
	var/list/found = list()
	for (var/mob/living/bot/M in felt_puppets)
		var/turf/T = get_turf(M)
		if (T && T.z == z && T.x >= min(A.x, B.x) && T.x <= max(A.x, B.x) && T.y >= min(A.y, B.y) && T.y <= max(A.y, B.y))
			found += M
	select_units(found)
	return TRUE

/mob/observer/cyberspace/ai/proc/wipe_box()
	for (var/image/I in box_images)
		drop_fx_image(I)
	box_images = list()

/mob/observer/cyberspace/ai/proc/clear_box()
	wipe_box()
	box_from = null
	box_to = null

/mob/observer/cyberspace/ai/drop_grip()
	clear_box()
	return ..()

/mob/observer/cyberspace/ai/setup_view()
	. = ..()
	if (client)
		client.show_popup_menus = FALSE       // правая кнопка -- приказ

/mob/observer/cyberspace/ai/teardown_view()
	clear_box()
	if (client)
		client.show_popup_menus = TRUE
	return ..()

/mob/observer/cyberspace/ai/proc/select_units(list/found)
	units = list()
	for (var/mob/living/bot/B in found)
		if (QDELETED(B) || !core)
			continue
		if (B.cyber_lord != core)
			if (!deck.can_take(CYBER_ARMY_HEAT) || !B.cyber_enlist(core))
				continue
			deck.add_heat(CYBER_ARMY_HEAT)
			data_stream_fx(get_turf(B), CYBER_ARMY_COLOR, 3)
		units += B
	if (length(units))
		cyber_float_text("[length(units)] UNIT\s", CYBER_ARMY_COLOR)
		sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Приказы
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/grip_down(object, params)
	var/list/mods = params2list(params)
	if (mods["button"] != "right")
		return ..()
	if (client && !leaving && !web_suspended && (!istype(object, /obj/screen) || istype(object, /obj/screen/click_catcher)))
		var/list/off = cursor_offset(mods)
		if (off)
			give_order(offset_turf(off), mods)
	return TRUE

/mob/observer/cyberspace/ai/ClickOn(atom/A, params, use_in_world = FALSE)
	var/list/mods = params2list(params)
	if (mods["right"] || mods["button"] == "right")
		return
	if (device_kind == "bot")
		return ..()
	var/turf/T = get_turf(A)
	if (length(units) && !hand_entry && world.time > no_click_until && T && T.z == z && T != entry_turf && !petal_anchor && !length(tile_targets(T)))
		units = list()
		refresh_view(TRUE)
		return
	return ..()

/mob/observer/cyberspace/ai/proc/living_at(turf/T)
	for (var/mob/living/M in T)
		if (istype(M, /mob/living/bot) ? sees_puppet(M) : (contacts[M] || shown_actors[M] || (cyber_puppet_kind(M) && sees_puppet(M))))
			return M

/mob/observer/cyberspace/ai/proc/give_order(turf/T, list/mods)
	prune_units()
	if (!T || !length(units))
		return
	var/mob/living/M = living_at(T)
	var/mob/living/bot/friend = M
	if (istype(friend) && friend.cyber_lord == core)
		order_units("follow", friend)
	else if (M && !istype(friend))
		order_units("attack", M)
	else
		order_ground(T, mods["shift"] ? "patrol" : "move", mods["ctrl"] ? TRUE : null)

/mob/observer/cyberspace/ai/proc/order_units(order, mob/living/M)
	var/list/told = list()
	for (var/mob/living/bot/B in units)
		if (B == M)
			continue
		B.cyber_give(order, M)
		told += B
	if (!length(told))
		return
	order_fx(get_turf(M), order == "attack" ? "order_attack" : "order_move", order == "attack" ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
	if (order == "attack")
		cyber_log("(AI) ordered [length(told)] bots to attack [key_name(M)].", src, get_turf(M))

/// Строем: каждому свой тайл вокруг точки. at_will = null -- не менять.
/mob/observer/cyberspace/ai/proc/order_ground(turf/T, order, at_will)
	var/list/spots = list()
	for (var/r = 0 to 3)
		for (var/turf/N in (r ? orange(r, T) : list(T)))
			if (!(N in spots) && N.z == T.z && !N.density && web.can_enter(N))
				spots += N
		if (length(spots) >= length(units))
			break
	if (!length(spots))
		fizzle_fx(T, CYBER_ARMY_COLOR)
		return
	for (var/mob/living/bot/B in units)
		var/turf/N = length(spots) ? spots[1] : T
		spots -= N
		if (!isnull(at_will))
			B.cyber_at_will = at_will
		else if (order == "move")
			B.cyber_at_will = FALSE
		B.cyber_give(order, N, get_turf(B))
	order_fx(T, at_will ? "order_attack" : "order_move", at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/proc/order_fx(turf/T, state, col)
	var/image/I = image(CYBER_ICON, T, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(1.8, 0, 0, 0, 1.8, 0)
	client.images += I
	animate(I, transform = matrix(), time = 3, easing = QUAD_EASING | EASE_OUT)
	animate(alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 10)
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))

/mob/observer/cyberspace/ai/proc/prune_units()
	for (var/mob/living/bot/B in units)
		if (QDELETED(B) || !core || B.cyber_lord != core)
			units -= B
	units -= null

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!isliving(A) || !core)
		return
	prune_units()
	var/mob/living/bot/B = A
	if (istype(B))
		if (B.cyber_lord == core)
			.[B.cyber_at_will ? "hold fire" : "at will"] = B.cyber_at_will ? "petal_op" : "petal_op_bad"
			.["halt"] = "act_lock"
			.["dismiss"] = "act_unlock"
		else
			.["enlist"] = "petal_op"
		return
	if (length(units))
		.["attack"] = "petal_op_bad"
		.["work"] = "petal_limb"
		.["escort"] = "petal_op"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (leaving || web_suspended || QDELETED(A) || !core || !isliving(A))
		return
	prune_units()
	var/mob/living/M = A
	if (get_z(M) != z)
		console_error("It is not where you left it.")
		return
	var/mob/living/bot/B = A
	switch (action)
		if ("enlist")
			select_units(list(B))
		if ("at will", "hold fire")
			B.cyber_at_will = (action == "at will")
			order_fx(get_turf(B), B.cyber_at_will ? "order_attack" : "order_move", B.cyber_at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD)
		if ("halt")
			B.cyber_give(null)
		if ("dismiss")
			B.cyber_dismiss()
			prune_units()
		if ("attack", "work")
			order_units(action, M)
		if ("escort")
			order_units("follow", M)
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/click_puppet(mob/living/M)
	var/mob/living/bot/B = M
	if (istype(B) && core && B.cyber_lord == core)
		select_units(list(B))
	return ..()

/mob/observer/cyberspace/ai/extra_command(cmd, list/args_list, raw)
	if (cmd != "army")
		return ..()
	if (!length(core?.cyber_army))
		console_error("Nobody answers to you.")
		return TRUE
	for (var/mob/living/bot/B in core.cyber_army)
		console_print("[web.puppet_nid(B)]  [uppertext(B.name)]  [cyber_area_name(B)]  [round(100 * B.health / max(1, B.maxHealth))]%  [uppertext(B.cyber_order || "hold")][B.cyber_at_will ? " // AT WILL" : ""]", CYBER_ARMY_COLOR)
	return TRUE


// ---------------------------------------------------------------------------
// Глаза отряда
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/proc/gather_contacts()
	if (world.time < next_contacts || !core)
		return
	next_contacts = world.time + 1 SECOND
	for (var/mob/living/M in contacts.Copy())
		if (QDELETED(M) || contacts[M] <= world.time)
			contacts -= M
	contacts -= null
	for (var/mob/living/bot/B in core.cyber_army)
		if (QDELETED(B) || B.z != z)
			continue
		for (var/mob/living/M in view(CYBER_ARMY_SIGHT, B))
			if (!cyber_puppet_kind(M) && !istype(M, /mob/living/silicon/ai))
				contacts[M] = world.time + 15

/mob/observer/cyberspace/ai/all_stores()
	. = ..()
	. += list(shown_contacts, shown_units)

/mob/observer/cyberspace/ai/sync_fortresses()
	. = ..()
	if (!client)
		return
	gather_contacts()
	prune_units()
	var/list/keep = list()
	for (var/mob/living/M in contacts)
		if (QDELETED(M) || !isturf(M.loc) || M.z != z || shown_actors[M])      // с железом он виден и так
			continue
		var/key = "\ref[M]-[M.stat == DEAD]"
		keep[key] = TRUE
		if (!shown_contacts[key])
			shown_contacts[key] = army_image(M, "contact", M.stat == DEAD ? CYBER_COLOR_DEAD : CYBER_ARMY_HOLD, CYBER_LAYER_ACTOR)
	prune(shown_contacts, keep)
	keep = list()
	for (var/mob/living/bot/B in core?.cyber_army)
		if (B.z != z || !isturf(B.loc))
			continue
		var/state = (B in units) ? "unit_on" : "unit"
		var/key = "\ref[B]-[state]-[B.cyber_at_will]"
		keep[key] = TRUE
		if (!shown_units[key])
			shown_units[key] = army_image(B, state, B.cyber_at_will ? CYBER_ARMY_COLOR : CYBER_ARMY_HOLD, CYBER_LAYER_ACTOR + 0.1)
	prune(shown_units, keep)

/mob/observer/cyberspace/ai/proc/army_image(mob/living/M, state, col, layer)
	var/image/I = image(CYBER_ICON, M, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = layer
	I.color = col
	I.pixel_x = -M.default_pixel_x
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	return I

/mob/observer/cyberspace/ai/tile_targets(turf/T)
	. = ..()
	for (var/mob/living/M in T)
		if (contacts[M] && !shown_actors[M])
			. += list(list("contact", M))


// ---------------------------------------------------------------------------
// Оболочки и экзокостюмы
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	needs_no_proxy = TRUE

/mob/observer/cyberspace/ai/operator_mob()
	return core

/mob/observer/cyberspace/ai/start_hijack(mob/living/M)
	. = ..()
	if (hijack_target == M)
		hijack_until = world.time + (hijack_until - world.time) / 2

#undef CYBER_ARMY_COLOR
#undef CYBER_ARMY_HOLD
#undef CYBER_ARMY_STEP
#undef CYBER_ARMY_SIGHT
#undef CYBER_ARMY_CHASE
#undef CYBER_ED_DELAY
#undef CYBER_ARMY_HEAT
#undef CYBER_ARMY_MAX
#undef CYBER_BOX_MIN


// ===========================================================================
// РАЗДЕЛ «aimed»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРОТОКОЛЫ С ПРИЦЕЛОМ. Обычный протокол бьёт по отсеку сразу, эти ждут ещё одного щелчка.
//   DRUZHBA -- APC копит дугу (искрит: в реальном мире это видно), раннер показывает тайл не дальше
//                 CYBER_ARC_REACH и на виду у APC. Разряд бьёт в него: людей, а технику на нём -- импульсом. Не
//                 выбрал за CYBER_ARC_TIME -- дуга уходит в ближайшего сама, хоть в хозяина.
//   LIMELIGHT  -- раннер садится в камеру, и каждый щелчок -- слабый лазер прямо из объектива.
//                 CYBER_LENS_SHOTS выстрелов, потом объектив слепнет. Камеру в упор видно и слышно.
// ---------------------------------------------------------------------------
#define CYBER_ARC_REACH    7
#define CYBER_ARC_TIME     (12 SECONDS)
#define CYBER_LENS_SHOTS   6
#define CYBER_LENS_GAP     8
#define CYBER_LENS_HEAT    5
#define CYBER_LENS_TIME    (45 SECONDS)
#define CYBER_LENS_COLOR   "#ff5a4a"

/mob/observer/cyberspace
	/// APC, который ждёт цели дуги
	var/obj/machinery/power/apc/arc_from
	var/arc_until = 0
	var/singleton/cyber_script/protocol/druzhba/arc_with
	/// заряженная камера
	var/obj/machinery/camera/lens
	var/lens_shots = 0
	var/lens_until = 0
	var/lens_ready = 0


// ---------------------------------------------------------------------------
// DRUZHBA
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	user.arc_from = target
	user.arc_with = src
	user.arc_until = world.time + CYBER_ARC_TIME
	user.console_print("[name]: pick a place.", hand_color)
	addtimer(new Callback(src, PROC_REF(charge), user, target), 10)

/// Пока дуга ищет цель, APC искрит, а раннер видит круг досягаемости.
/singleton/cyber_script/protocol/druzhba/proc/charge(mob/observer/cyberspace/user, obj/machinery/power/apc/P)
	if (QDELETED(P) || QDELETED(user) || user.arc_from != P)
		return
	if (user.leaving || world.time >= user.arc_until)
		user.arc_from = null
		var/mob/living/victim
		for (var/mob/living/M in view(CYBER_ARC_REACH, P))
			if (M.stat != DEAD && (!victim || get_dist(P, M) < get_dist(P, victim)))
				victim = M
		if (victim)
			discharge(P, get_turf(victim))
		return
	cyber_sparks(P, 2)
	P.cyber_flicker(1)
	user.cyber_ring(get_turf(P), hand_color, CYBER_ARC_REACH * 2 + 1, 9)
	addtimer(new Callback(src, PROC_REF(charge), user, P), 10)

/singleton/cyber_script/protocol/druzhba/proc/discharge(obj/machinery/power/apc/P, turf/goal)
	var/turf/T = get_turf(P)
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || !T || !goal)
		return
	var/share = cell.percent() / 100
	cell.charge = 0
	P.cyber_flicker(6)
	P.update_channels()
	P.update_icon()
	cyber_sparks(P, 6)
	playsound(T, 'sound/magic/lightning_bolt.ogg', 90, TRUE)
	if (goal != T)
		T.Beam(goal, "b_beam", time = 8)
	goal.visible_message(SPAN_DANGER("An arc leaps out of \the [P]!"))
	var/power = round(25 + 45 * share)
	if (!(locate(/mob/living) in goal))
		cyber_mist_shock(goal, power)        // «corpware»: мимо людей, но в токопроводящий туман
	for (var/mob/living/M in goal)
		zap(M, power, T)
	for (var/obj/machinery/M in goal)
		if (M != P)
			M.emp_act(EMP_ACT_LIGHT)
			cyber_sparks(M, 4)

/singleton/cyber_script/protocol/druzhba/proc/zap(mob/living/M, power, turf/from)
	to_chat(M, SPAN_DANGER("The arc goes through you!"))
	if (iscarbon(M))
		M.electrocute_act(power, from)
		M.Weaken(4)
	else
		M.apply_damage(power, DAMAGE_BURN)
		M.emp_act(EMP_ACT_LIGHT)
	if (M.loc != from)
		M.throw_at(get_edge_target_turf(M, get_dir(from, M)), 3, 2)

/mob/observer/cyberspace/proc/aim_arc(turf/T)
	var/obj/machinery/power/apc/P = arc_from
	if (QDELETED(P) || !P.get_cell())
		arc_from = null
		return
	if (get_dist(P, T) > CYBER_ARC_REACH || !(T in view(CYBER_ARC_REACH, get_turf(P))))
		console_error("[arc_with.name]: the arc does not reach there.")
		return
	arc_from = null
	var/singleton/cyber_script/protocol/druzhba/S = arc_with
	cyber_log("aimed the [S.name] arc from \the [P].", src, T)
	data_stream_fx(T, S.hand_color, 6)
	S.discharge(P, T)


// ---------------------------------------------------------------------------
// LIMELIGHT
// ---------------------------------------------------------------------------
/obj/item/projectile/beam/cyber_lens
	name = "focused light"
	damage = 14
	armor_penetration = 0

/singleton/cyber_script/protocol/limelight
	schematic_weight = 4
	schematic_power = 40
	name = "LIMELIGHT"
	desc = "Protocol. Needs a hacked camera. You sit behind the lens and it burns where you point: six weak shots, then it goes blind."
	command = "limelight"
	hand = "hand_panopticon"
	usage = "limelight &lt;NID&gt;"
	title = "SMILE"
	hosts = list(/obj/machinery/camera)
	host_name = "a camera"
	hand_color = CYBER_LENS_COLOR
	heat = 30
	source = {"/* LIMELIGHT - protocol, one-shot.
 *   limelight <NID>   hacked camera
 * Runs the focus motor past its stop and the night lamp past its rating.
 * You will be looking through it. Point. Six frames, then the glass is gone.
 */
while (frames--) { focus(cursor); lamp = OVERLOAD; }"}

/singleton/cyber_script/protocol/limelight/denial(obj/O, area/A)
	var/obj/machinery/camera/K = O
	if (!K.can_use())
		return "[name]: the camera is dead."

/singleton/cyber_script/protocol/limelight/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, sit_in_lens), target), 16)

/mob/observer/cyberspace/proc/sit_in_lens(obj/machinery/camera/K)
	if (leaving || !client || QDELETED(K) || !K.can_use())
		return
	lens = K
	lens_shots = CYBER_LENS_SHOTS
	lens_until = world.time + CYBER_LENS_TIME
	linked[K] = max(linked[K], world.time + 150)
	K.visible_message(SPAN_WARNING("\The [K] whirrs, and a red light comes on behind its lens."))
	playsound(K, 'sound/machines/quiet_double_beep.ogg', 40, TRUE)
	start_device_session(K)

/mob/observer/cyberspace/proc/lens_fire(atom/A)
	var/obj/machinery/camera/K = lens
	var/turf/T = get_turf(A)
	if (!T || T.z != K.z || T == get_turf(K) || world.time < lens_ready || !deck)
		return
	if (world.time > lens_until)
		lens_burn()
		return
	if (!deck.can_take(CYBER_LENS_HEAT))
		to_chat(src, SPAN_WARNING("The deck is overheating."))
		return
	deck.add_heat(CYBER_LENS_HEAT)
	lens_ready = world.time + CYBER_LENS_GAP
	K.set_dir(get_dir(K, T))
	var/obj/item/projectile/beam/cyber_lens/P = new (get_turf(K))
	P.firer = src
	P.shot_from = "\the [K]"
	playsound(K, 'sound/weapons/laser3.ogg', 40, TRUE)
	if (lens_shots == CYBER_LENS_SHOTS)
		cyber_log("opened fire through \the [K] (LIMELIGHT).", src, T)
	P.launch(A, pick(BP_CHEST, BP_CHEST, BP_GROIN, BP_HEAD))
	if (--lens_shots <= 0)
		lens_burn()

/// Объектив прогорел: камера слепнет, как от импульса, и чинится сама.
/mob/observer/cyberspace/proc/lens_burn()
	var/obj/machinery/camera/K = lens
	lens = null
	lens_shots = 0
	if (device_target == K)
		stop_device_session()
	if (QDELETED(K))
		return
	cyber_sparks(K, 4)
	if (!K.isEmpProof() && K.set_stat(MACHINE_STAT_EMPED, TRUE))
		K.affected_by_emp_until = world.time + 60 SECONDS
		K.update_icon()
		K.update_coverage()
		START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)

/mob/observer/cyberspace/stop_device_session(silent = FALSE)
	. = ..()
	if (lens && !device_kind && lens_shots < CYBER_LENS_SHOTS)      // встал из-за объектива -- код догорел
		lens_burn()

/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (lens && device_kind == "camera" && device_target == lens && A && !istype(A, /obj/screen))
		lens_fire(A)
		return
	if (arc_from && client && !leaving && !web_suspended)
		var/list/off = cursor_offset(params2list(params))
		if (off)
			aim_arc(offset_turf(off))
			return
	return ..()

#undef CYBER_ARC_REACH
#undef CYBER_ARC_TIME
#undef CYBER_LENS_SHOTS
#undef CYBER_LENS_GAP
#undef CYBER_LENS_HEAT
#undef CYBER_LENS_TIME
#undef CYBER_LENS_COLOR


// ===========================================================================
// РАЗДЕЛ «engram»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЭНГРАММЫ. Слепок с человека умеет снять только ИИ, и только так:
//   1. человек в сознании лежит на столе нейрореконфигурации, до которого ИИ дотягивается;
//   2. ИИ дарит столу IMPRINT («ai_gifts»), человек соглашается;
//   3. двенадцать секунд никто не встаёт и не отключает стол.
// При жизни он нужен ради НАВЫКОВ: слепок помнит, что человек умел, и только это ИИ может писать на дискеты
// (SKILL в «ai_seize»), до того же уровня. Никого не помнит -- писать нечего. Кто у него есть и что они умеют --
// команда "engrams".
//
// СМЕРТЬ. Через несколько секунд человек просыпается в Сети у своего ИИ и заперт там же, где он: тот же
// отсек, те же оковы («ai_cage»). Сняли их -- свободны оба. Погибнет ИИ -- погаснут все, кто у него.
// Тело оживили -- можно вернуться.
//
// ЧИП. Пустой чип навыка по ядру ИИ -- выбрать энграмму; согласится -- она переедет на чип. Чип по ядру
// обратно -- снова в Сеть. Вставленный в чипсет («chipset») чип подселяет её к носителю:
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
	/// что человек умел, когда его сняли: /singleton/cyber_skill_image -> уровень
	var/list/skills = list()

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
	skills = H.cyber_own_skills()
	deck = new (null)
	var/obj/item/organ/internal/augment/active/cyberdeck/own = H.get_cyberdeck()
	if (own)                                    // помнит то, что было в настоящей
		deck.script_bays = own.script_bays
		deck.scripts = own.scripts.Copy()

/// Чему человек выучился сам, без чипов: от «тренированного» и выше.
/mob/living/carbon/human/proc/cyber_own_skills()
	. = list()
	var/obj/item/organ/internal/augment/active/chipset/C = locate() in internal_organs
	if (C)
		C.quiet = TRUE
	for (var/singleton/cyber_skill_image/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_skill_image))
		var/level = S.id ? get_skill_value(S.skill) : 0
		if (level >= SKILL_TRAINED)
			.[S] = level
	if (C)
		C.quiet = FALSE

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
		cyber_copy.wake_in(2 SECONDS)          // в призраки не успевает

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


/// "engrams": кого он помнит, где они сейчас и что умели.
/mob/observer/cyberspace/ai/extra_command(cmd, list/args_list, raw)
	if (cmd != "engrams")
		return ..()
	if (!length(core?.cyber_copies))
		console_error("You remember nobody.")
		return TRUE
	for (var/datum/cyber_copy/C in core.cyber_copies)
		var/list/known = list()
		for (var/singleton/cyber_skill_image/S in C.skills)
			known += "[lowertext(S.name)] [C.skills[S] >= SKILL_MASTER ? "+++" : C.skills[S] > SKILL_TRAINED ? "++" : "+"]"
		console_print("[uppertext(C.name)]  [C.avatar ? "HERE" : C.flesh_alive() ? "ALIVE, [uppertext(cyber_area_name(C.flesh))]" : "SILENT"]", CYBER_COPY_COLOR)
		console_print("  [length(known) ? jointext(known, ", ") : "never learned anything"]", CYBER_COLOR_LINKED)
	return TRUE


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
	C.keeper?.cyber_avatar?.console_print("[uppertext(C.name)] DIED. THEY ARE HERE NOW.", CYBER_COPY_COLOR)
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
	icon_state = "engram"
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
	icon_state = "neurochip_blank"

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
/mob/living/proc/cyber_trade_places(mob/living/carbon/human/H)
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

/mob/living/cyber_engram/proc/swap()
	var/mob/living/carbon/human/H = host
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (R.body == H)                        // тот, кто вёл тело, ушёл в Сеть
			R.jack_out(CYBER_EXIT_EMERGENCY, "Your body calls you back.")
	hide_figure()
	cyber_trade_places(H)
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
	user.console_print("TABLE: [H ? "[H.real_name], [length(H.cyber_hardware())] parts" : "empty"]. [T.service_mode() ? "SERVICE MODE" : "[length(T.ice_files())] ICE image\s"].", CYBER_COLOR_LINKED)


#undef CYBER_COPY_COLOR
#undef CYBER_COPY_REBUILD
#undef CYBER_COPY_RETRY
#undef CYBER_COPY_WRITE
#undef CYBER_RAISE_LOCK
#undef CYBER_GHOST_REACH


// ===========================================================================
// РАЗДЕЛ «ai_tuning»
// ===========================================================================
// ---------------------------------------------------------------------------
// НАСТРОЙКА ОТ ИИ. Когда столом реконфигурации управляет ИИ, у каждого импланта появляется вторая строка --
// своя, не та, что у разгона («overclock»). Человек так не умеет: это не снятый ограничитель, а тысячи
// мелких поправок под одно конкретное тело. Чудес тут нет, только очень точно подогнанный протез.
//
// Как: стол захвачен ИИ (SEIZE), TUNE открывает ему то же окно, что видит специалист с датаджеком.
// Льду и разгону настройка не мешает, цены у неё для человека нет, но на одного -- не больше
// CYBER_TUNE_MAX. Сбросить может кто угодно за столом; вынутый орган теряет её сам.
//
//   нога       ноша и броня почти не тормозят (одна нога -- наполовину);
//   рука       оружие в этой руке не уводит, и вторая рука ему не нужна;
//   глаза      вспышки и сварка не слепят;
//   сердце     кровь из ран уходит втрое медленнее;
//   лёгкие     одного вдоха хватает на пять минут;
//   печень     передозировки не бывает;
//   почки      верб Flush Blood: вымыть из крови всё постороннее;
//   мышцы      сбитый с ног встаёт вдвое быстрее;
//   кибердека  скрипты перезаряжаются быстрее на треть;
//   остальное  имплант не берёт ЭМИ, и из Сети его не выключить.
// Новая настройка: подтип /singleton/cyber_tuning.
// ---------------------------------------------------------------------------
#define CYBER_TUNE_MAX       3
#define CYBER_TUNE_TIME      (8 SECONDS)
#define CYBER_TUNE_HEAT      60
#define CYBER_TUNE_BLOOD     0.66             // какая доля потерянной крови остаётся в теле
#define CYBER_TUNE_BREATH    (5 MINUTES)
#define CYBER_FLUSH_WAIT     (5 MINUTES)

/obj/item/organ
	var/singleton/cyber_tuning/cyber_tune

/mob/living/carbon/human
	/// настроенные органы; null, если таких нет
	var/list/cyber_tuned
	var/cyber_flush_until = 0
	/// идёт ЭМИ: защищённые импланты в нём не участвуют
	var/cyber_in_emp = FALSE

/singleton/cyber_tuning
	var/name
	var/desc
	/// проверяется последней: подходит всему, что осталось
	var/fallback = FALSE

/singleton/cyber_tuning/proc/fits(obj/item/organ/O)
	return FALSE

/singleton/cyber_tuning/proc/enable(obj/item/organ/O, mob/living/carbon/human/H)
	return

/singleton/cyber_tuning/proc/disable(obj/item/organ/O, mob/living/carbon/human/H)
	return

/obj/item/organ/proc/tuning_profile()
	if (!cyber_hackable())
		return null
	var/singleton/cyber_tuning/rest
	for (var/path in subtypesof(/singleton/cyber_tuning))
		var/singleton/cyber_tuning/T = GET_SINGLETON(path)
		if (!T.fits(src))
			continue
		if (!T.fallback)
			return T
		rest = T
	return rest

/// Настроить (T) или вернуть как было (null).
/obj/item/organ/proc/set_tuning(singleton/cyber_tuning/T)
	if (cyber_tune == T || (T && !owner))
		return FALSE
	var/mob/living/carbon/human/H = owner
	if (cyber_tune)
		if (H)
			LAZYREMOVE(H.cyber_tuned, src)
		cyber_tune.disable(src, H)
		cyber_tune = null
	if (T)
		cyber_tune = T
		LAZYADD(H.cyber_tuned, src)
		T.enable(src, H)
	return TRUE

/// Настроен ли орган именно так и работает ли он сейчас.
/obj/item/organ/proc/tuning_works(path)
	return cyber_tune && cyber_tune.type == path && !cyber_off() && is_usable()

/obj/item/organ/internal/removed()
	set_tuning(null)
	return ..()

/obj/item/organ/external/removed()
	set_tuning(null)
	return ..()

/obj/item/organ/Destroy()
	set_tuning(null)
	return ..()

/// Сколько органов с такой настройкой сейчас работает.
/mob/living/carbon/human/proc/tuned_count(path)
	. = 0
	for (var/obj/item/organ/O in cyber_tuned)
		if (O.owner == src && O.tuning_works(path))
			.++


// ---------------------------------------------------------------------------
// Настройки
// ---------------------------------------------------------------------------
/singleton/cyber_tuning/leg
	name = "Load compensation"
	desc = "what you wear and carry barely slows you down; one leg does half of it"

/singleton/cyber_tuning/leg/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_LEG, BP_R_LEG))

/singleton/cyber_tuning/arm
	name = "Recoil compensation"
	desc = "a gun in this hand does not kick and does not need the other hand"

/singleton/cyber_tuning/arm/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_ARM, BP_R_ARM))

/singleton/cyber_tuning/eyes
	name = "Adaptive shutter"
	desc = "flashes and welding arcs do not blind you"

/singleton/cyber_tuning/eyes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/eyes)

/singleton/cyber_tuning/heart
	name = "Pressure routing"
	desc = "your wounds bleed three times slower"

/singleton/cyber_tuning/heart/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/heart)

/singleton/cyber_tuning/lungs
	name = "Full extraction"
	desc = "one breath lasts five minutes"

/singleton/cyber_tuning/lungs/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/lungs)

/singleton/cyber_tuning/liver
	name = "Dose control"
	desc = "no medicine or drug can overdose you"

/singleton/cyber_tuning/liver/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/liver)

/singleton/cyber_tuning/kidneys
	name = "Manual dialysis"
	desc = "you can flush everything foreign out of your blood, once in five minutes"

/singleton/cyber_tuning/kidneys/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/kidneys)

/singleton/cyber_tuning/kidneys/enable(obj/item/organ/O, mob/living/carbon/human/H)
	H.verbs |= /mob/living/carbon/human/proc/cyber_flush_blood

/singleton/cyber_tuning/kidneys/disable(obj/item/organ/O, mob/living/carbon/human/H)
	if (H)
		H.verbs -= /mob/living/carbon/human/proc/cyber_flush_blood

/singleton/cyber_tuning/muscles
	name = "Balance reflex"
	desc = "knocked down, you are back on your feet twice as fast"

/singleton/cyber_tuning/muscles/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/muscle)

/singleton/cyber_tuning/deck
	name = "Rewritten scheduler"
	desc = "scripts recompile a third faster"

/singleton/cyber_tuning/deck/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/cyberdeck)

/singleton/cyber_tuning/shield
	name = "Signal discipline"
	desc = "EMP does not touch it, and nobody can switch it off from the Web"
	fallback = TRUE

/singleton/cyber_tuning/shield/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal)


// ---------------------------------------------------------------------------
// Как они работают
// ---------------------------------------------------------------------------
/mob/living/carbon/human/movement_delay(singleton/move_intent/using_intent = move_intent)
	. = ..()
	if (!cyber_tuned || buckled)
		return
	var/legs = tuned_count(/singleton/cyber_tuning/leg)
	if (legs)
		. -= cyber_gear_slowdown() * min(1, legs * 0.5) * 0.9

/// Сколько прибавила ноша: та же формула, что в movement_delay() ядра.
/mob/living/carbon/human/proc/cyber_gear_slowdown()
	. = 0
	var/size_mod = size_strength_mod()
	for (var/slot = slot_first to slot_last)
		var/obj/item/I = get_equipped_item(slot)
		if (!istype(I))
			continue
		var/slow = I.slowdown_general + I.slowdown_per_slot[slot] + I.slowdown_accessory
		if (slow > 0)
			. += (size_mod + 1 > 0) ? slow / (size_mod + 1) : max(0, slow - size_mod)

/// Держит ли предмет настроенная рука.
/obj/item/proc/cyber_tuned_grip(mob/living/carbon/human/H)
	if (!istype(H) || !H.cyber_tuned)
		return FALSE
	var/obj/item/organ/external/arm = H.get_organ(H.l_hand == src ? BP_L_ARM : (H.r_hand == src ? BP_R_ARM : null))
	return arm && arm.tuning_works(/singleton/cyber_tuning/arm)

/obj/item/gun/is_held_twohanded(mob/living/M)
	return cyber_tuned_grip(M) || ..()

/obj/item/gun/ce_get_recoil_strength(mob/user)
	return cyber_tuned_grip(user) ? 0 : ..()

/mob/living/carbon/human/eyecheck()
	if (cyber_tuned && tuned_count(/singleton/cyber_tuning/eyes))
		return FLASH_PROTECTION_MAJOR
	return ..()

/obj/item/organ/internal/heart/handle_blood()
	var/mob/living/carbon/human/H = owner
	if (!H || !H.vessel || !tuning_works(/singleton/cyber_tuning/heart))
		return ..()
	var/before = H.vessel.get_reagent_amount(/datum/reagent/blood)
	. = ..()
	if (QDELETED(H) || !H.vessel)
		return
	var/lost = before - H.vessel.get_reagent_amount(/datum/reagent/blood)
	if (lost > 0)
		H.vessel.add_reagent(/datum/reagent/blood, lost * CYBER_TUNE_BLOOD, H.get_blood_data())

/obj/item/organ/internal/lungs/handle_failed_breath()
	if (owner && world.time < last_successful_breath + CYBER_TUNE_BREATH && tuning_works(/singleton/cyber_tuning/lungs))
		owner.oxygen_alert = max(owner.oxygen_alert, 1)
		last_int_pressure = 0
		return
	return ..()

/// Порог передозировки на этот такт убран у каждого вещества в теле.
/mob/living/carbon/human/handle_metabolites()
	if (!cyber_tuned || !metabolized || !tuned_count(/singleton/cyber_tuning/liver))
		return ..()
	var/list/limits = list()
	for (var/datum/reagent/R in metabolized.reagent_list)
		limits[R] = R.overdose
		R.overdose = 0
	. = ..()
	for (var/datum/reagent/R in limits)
		if (!QDELETED(R))
			R.overdose = limits[R]

/mob/living/carbon/human/proc/cyber_flush_blood()
	set name = "Flush Blood"
	set category = "IC"
	set desc = "Let your kidneys wash everything foreign out of your blood."
	if (stat == DEAD)
		return
	if (!tuned_count(/singleton/cyber_tuning/kidneys))
		to_chat(src, SPAN_WARNING("Your kidneys do not answer."))
		return
	if (cyber_flush_until > world.time)
		to_chat(src, SPAN_WARNING("The filters are still clogged for [cyber_clock(cyber_flush_until - world.time)]."))
		return
	cyber_flush_until = world.time + CYBER_FLUSH_WAIT
	bloodstr?.clear_reagents()
	metabolized?.clear_reagents()
	adjust_nutrition(-40)
	to_chat(src, SPAN_NOTICE("A dull ache rolls through your back. Your blood is clean, the good things included."))

/mob/living/carbon/human/Weaken(amount)
	if (cyber_tuned && amount > 1 && tuned_count(/singleton/cyber_tuning/muscles))
		amount = ceil(amount * 0.5)
	return ..(amount)

/obj/item/organ/proc/cyber_shielded()
	return cyber_tune && cyber_tune.type == /singleton/cyber_tuning/shield

/mob/living/carbon/human/emp_act(severity)
	cyber_in_emp = length(cyber_tuned) > 0
	. = ..()
	cyber_in_emp = FALSE

/mob/living/carbon/human/get_contents(obj/item/storage/Storage = null)
	. = ..()
	if (cyber_in_emp && !Storage)
		for (var/obj/item/organ/O in cyber_tuned)
			if (O.cyber_shielded())
				. -= O


// ---------------------------------------------------------------------------
// ИИ за столом
// ---------------------------------------------------------------------------
/// Аватар ИИ, если это он и стол уже его.
/obj/machinery/optable/cyber_reconfig/proc/remote_ai(mob/user)
	var/mob/observer/cyberspace/ai/A = user
	return (istype(A) && !A.leaving && A.can_reach(src)) ? A : null

/// Ждать, пока ИИ работает: рук у него нет, но и отвлечь его нельзя.
/obj/machinery/optable/cyber_reconfig/proc/remote_work(mob/observer/cyberspace/ai/A, mob/living/carbon/human/P, time)
	for (var/i = 1 to ceil(time / 10))
		if (QDELETED(src) || inoperable() || !remote_ai(A) || patient() != P)
			return FALSE
		A.data_stream_fx(get_turf(src), "#ff3048", 4)
		sleep(1 SECOND)
	return !QDELETED(src) && !inoperable() && remote_ai(A) && patient() == P

/obj/machinery/optable/cyber_reconfig/proc/service_tuning(mob/user, mob/living/carbon/human/P, obj/item/organ/O, on)
	var/mob/observer/cyberspace/ai/A = remote_ai(user)
	var/singleton/cyber_tuning/T = on ? O.tuning_profile() : null
	if (on)
		if (!A || !A.deck || !T || O.cyber_tune)
			return
		if (length(P.cyber_tuned) >= CYBER_TUNE_MAX)
			A.console_error("TUNE: one body will not remember more than [CYBER_TUNE_MAX].")
			return
		if (!A.deck.can_take(CYBER_TUNE_HEAT))
			A.console_error("TUNE: the lattice is overheating. Wait for it to cool.")
			return
		visible_message(SPAN_WARNING("\The [src] starts to work on its own, too fast to follow."))
	if (!work(user, P, CYBER_TUNE_TIME) || QDELETED(O) || O.owner != P)
		return
	if (on && (O.cyber_tune || length(P.cyber_tuned) >= CYBER_TUNE_MAX || !A.deck))
		return
	if (!O.set_tuning(T))
		return
	if (on)
		O.cyber_tuner = A.core                   // за настройку ещё спросят («ai_rig»)
		A.deck.heat = min(A.deck.max_heat - 1, A.deck.heat + CYBER_TUNE_HEAT)
		cyber_sparks(src, 2)
		to_chat(P, SPAN_NOTICE("Your [O.name] stops, thinks, and starts again as if it had always been yours. <b>[T.name]</b>: [T.desc]."))
		cyber_log("(AI) tuned [O.name] of [key_name(P)]: [T.name].", A, src)
	else
		to_chat(P, SPAN_NOTICE("Your [O.name] forgets what it was taught."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)


#undef CYBER_TUNE_MAX
#undef CYBER_TUNE_TIME
#undef CYBER_TUNE_HEAT
#undef CYBER_TUNE_BLOOD
#undef CYBER_TUNE_BREATH
#undef CYBER_FLUSH_WAIT


// ===========================================================================
// РАЗДЕЛ «ai_trojan»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЧТО ИИ ОСТАВЛЯЕТ СЕБЕ. Помощь у него настоящая, и в каждой есть ход внутрь. Игра об этом не говорит
// никому, кроме самого ИИ: тем, кто помощь принял, остаются только странности.
//
// ЧИП НАВЫКА. Образ, который пишет SKILL («ai_seize»), помнит, из какого ядра он вышел; через дискету и
// chipburn это доходит до чипа. Пока такой чип стоит в чипсете, в лепестках человека у ИИ есть WEAR:
// CYBER_WEAR_TIME он ходит, говорит и держит вещи чужим телом. Хозяин всё видит и ничего не может.
//   Прервать: ЭМИ, смерть, уход из-под NTNet или из отсека скованного ИИ. После -- CYBER_WEAR_REST тело не взять.
//   Не попасться: не ставить чип, на котором больше, чем человек выучит за жизнь.
// Подрыв импланта, удар по мозгу и вещи из автолата -- «ai_rig». Новый ход: подтип /singleton/cyber_trojan.
// ---------------------------------------------------------------------------
#define CYBER_WEAR_TIME    (30 SECONDS)
#define CYBER_WEAR_REST    (10 MINUTES)
#define CYBER_WEAR_HEAT    120
#define CYBER_WEAR_COLOR   "#ff3048"

/singleton/cyber_trojan
	/// подпись лепестка
	var/name
	var/petal = "petal_dive"

/singleton/cyber_trojan/proc/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return FALSE

/singleton/cyber_trojan/proc/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!ishuman(A) || !core)
		return
	for (var/singleton/cyber_trojan/T in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_trojan))
		if (T.name && T.fits(src, A))
			.[T.name] = T.petal

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (ishuman(A) && core && !leaving && !web_suspended)
		for (var/singleton/cyber_trojan/T in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_trojan))
			if (T.name != action)
				continue
			if (get_z(A) == z && T.fits(src, A))
				T.fire(src, A)
			else
				console_error("It is not where you left it.")
			return
	return ..()


// ---------------------------------------------------------------------------
// Чип помнит, чей он
// ---------------------------------------------------------------------------
/obj/item/cyber_chip/skill
	/// ядро, из которого вышел образ
	var/mob/living/silicon/ai/author

/obj/item/cyber_chip/skill/Destroy()
	author = null
	return ..()

/// Чип этого ИИ в исправном чипсете.
/mob/living/carbon/human/proc/cyber_worn_chip(mob/living/silicon/ai/A)
	var/obj/item/organ/internal/augment/active/chipset/C = locate() in internal_organs
	if (!C || C.is_broken())
		return null
	for (var/obj/item/cyber_chip/skill/S in C.chips)
		if (S.skill && S.author && S.author == A)
			return S

/obj/item/organ/internal/augment/active/chipset/onRemove()
	if (owner && owner.cyber_session)
		owner.cyber_session.release_puppet("the chipset is out")
	return ..()


// ---------------------------------------------------------------------------
// WEAR
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// раньше этого времени тело снова не взять
	var/cyber_wear_ready = 0

/// Хозяин тела на это время: смотрит своими глазами.
/mob/cyber_between/witness
	var/mob/living/carbon/human/flesh

/mob/cyber_between/witness/Destroy()
	flesh = null
	return ..()

/mob/cyber_between/witness/Login()
	if (client && flesh)
		client.perspective = EYE_PERSPECTIVE
		client.eye = flesh
		to_chat(src, "<span style='color: [CYBER_WEAR_COLOR]; font-size: 140%;'><b>Your hand moves. You did not move it.</b></span>")

/mob/observer/cyberspace/ai
	var/mob/cyber_between/witness/witness
	var/datum/mind/worn_mind
	var/wear_until = 0
	var/wear_warned = FALSE

/singleton/cyber_trojan/wear
	name = "wear"

/singleton/cyber_trojan/wear/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return H.stat != DEAD && H.cyber_worn_chip(user.core) && !H.cyber_session && !H.cyber_passenger

/singleton/cyber_trojan/wear/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	if (user.puppet || user.hijack_target)
		return
	if (H.cyber_wear_ready > world.time)
		user.console_error("WEAR: that body is still raw. [round((H.cyber_wear_ready - world.time) / 10)]s.")
		return
	if (!user.web.ntnet_on(H.z))
		user.console_error("WEAR: no NTNet there.")
		return
	if (!user.deck.can_take(CYBER_WEAR_HEAT))
		user.console_error("WEAR: the deck is overheating. Wait for it to cool.")
		return
	user.deck.add_heat(CYBER_WEAR_HEAT)
	user.wear_body(H)

/mob/observer/cyberspace/ai/proc/wear_body(mob/living/carbon/human/H)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (R != src && R.body == H)               // хозяин был в Сети: пусть вернётся и посмотрит
			R.jack_out(CYBER_EXIT_EMERGENCY, "Something is wearing your body.")
	if (!puppet_mind() || QDELETED(H))
		return
	abort_job()
	stop_device_session(TRUE)
	H.cyber_wear_ready = world.time + CYBER_WEAR_REST
	wear_until = world.time + CYBER_WEAR_TIME
	wear_warned = FALSE
	worn_mind = H.mind
	witness = new (null)
	witness.flesh = H
	if (H.ckey)
		witness.ckey = H.ckey
	puppet = H
	H.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("(AI) is wearing the body of [H.real_name] ([witness.ckey || "no player"]).", src, get_turf(H))
	log_and_message_admins("is wearing the body of [H.real_name] through a skill chip.", src, get_turf(H), H)
	H.visible_message(SPAN_NOTICE("[H] stops, and then goes on as if nothing had happened."))
	possess(H)

/mob/observer/cyberspace/ai/release_puppet(reason, to_body = FALSE)
	var/mob/living/carbon/human/H = puppet
	if (!istype(H) || !witness)
		return ..()
	var/mob/cyber_between/witness/W = witness
	witness = null
	. = ..()
	if (!QDELETED(H))
		H.mind = worn_mind
		if (worn_mind)
			worn_mind.current = H
		if (W.ckey)
			H.ckey = W.ckey
		H.Weaken(2)
		to_chat(H, "<span style='color: [CYBER_WEAR_COLOR];'><b>It lets go. Your fingers are yours again.</b></span>")
		H.visible_message(SPAN_WARNING("[H]'s knees give way."))
	worn_mind = null
	qdel(W)

/mob/observer/cyberspace/ai/puppet_lost()
	. = ..()
	if (. || !witness)
		return
	if (!(puppet_chip_ok()))
		return "the chip is gone"
	if (world.time >= wear_until)
		return "the body pushed you out"
	if (!wear_warned && world.time >= wear_until - 5 SECONDS)
		wear_warned = TRUE
		to_chat(remote, SPAN_DANGER("The body is waking up. Five seconds."))

/mob/observer/cyberspace/ai/proc/puppet_chip_ok()
	var/mob/living/carbon/human/H = puppet
	return istype(H) && H.cyber_worn_chip(core)

/// Сначала хозяин возвращается в тело, потом тело умирает: иначе погибнет не тот.
/mob/living/carbon/human/death(gibbed, deathmessage, show_dead_message)
	if (stat != DEAD && cyber_session)
		cyber_session.release_puppet("the body is dying")
	return ..()

/mob/living/carbon/human/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the body is gone")
	return ..()

#undef CYBER_WEAR_TIME
#undef CYBER_WEAR_REST
#undef CYBER_WEAR_HEAT
#undef CYBER_WEAR_COLOR


// ===========================================================================
// РАЗДЕЛ «ai_rig»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПОДАРКИ С ПОДВОХОМ. Помощь ИИ настоящая и работает как обещано, пока он не решит иначе.
//
//   АВТОЛАТ.   SEIZE и лепесток RIG: всё, что автолат напечатает дальше, рабочее, но слушается ИИ. Команды:
//              burn  -- вещь раскаляется: жжёт руку (или то место, на котором надета) и вываливается из неё. Ещё
//                       CYBER_RIG_HOT её не взять. Толстые перчатки спасают. Повторять можно сколько угодно;
//              burst -- взрывается. В руке -- отрывает кисть с шансом CYBER_RIG_LIMB.
//   ИМПЛАНТ,   настроенный ИИ («ai_tuning»): detonate. CYBER_BLAST_FUSE он пищит, потом рвётся. Протез
//              отрывает, внутренний калечит орган и всё вокруг. Вырезали раньше -- рванёт там, где лежит.
//   ЧИП НАВЫКА: wear («ai_trojan») или sear -- удар по мозгу, раз в CYBER_SEAR_REST.
//
// Откуда: щелчком по вещи или человеку в Сети; консолью -- на любом расстоянии, лишь бы был NTNet: "strings" --
// список, "pull <номер> [действие]" -- дёрнуть. На эти нитки оковы ИИ не действуют: он сам никуда не выходит.
//
// Найти: вещь на ощупь чуть тёплая. Обезвредить: SCRUB, антивирус, ЭМИ; имплант -- сбросить настройку на столе.
// ---------------------------------------------------------------------------
#define CYBER_RIG_MAX     24                 // вещей на один ИИ: старые остывают
#define CYBER_RIG_HOT     (12 SECONDS)
#define CYBER_RIG_BURN    14
#define CYBER_RIG_REST    (15 SECONDS)
#define CYBER_RIG_LIMB    50
#define CYBER_RIG_COLOR   "#ff7a30"
#define CYBER_BLAST_FUSE  3
#define CYBER_SEAR_REST   (1 MINUTE)
#define CYBER_SEAR_DAMAGE 20

/singleton/cyber_web
	var/list/rigs = list()

/obj/item
	/// подвох от ИИ
	var/datum/cyber_rig/cyber_rig

/datum/cyber_rig
	var/obj/item/item
	var/mob/living/silicon/ai/author
	var/hot_until = 0
	var/ready_at = 0

/datum/cyber_rig/New(obj/item/I, mob/living/silicon/ai/A)
	..()
	item = I
	author = A
	I.cyber_rig = src
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/count = 0
	for (var/i = length(web.rigs) to 1 step -1)
		var/datum/cyber_rig/R = web.rigs[i]
		if (R.author == A && ++count >= CYBER_RIG_MAX)
			qdel(R)
	web.rigs += src
	GLOB.item_equipped_event.register(I, src, PROC_REF(touched))

/datum/cyber_rig/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.rigs -= src
	if (item)
		GLOB.item_equipped_event.unregister(item, src)
		item.cyber_rig = null
	item = null
	author = null
	return ..()

/obj/item/Destroy()
	QDEL_NULL(cyber_rig)
	return ..()

/obj/item/emp_act(severity)
	. = ..()
	QDEL_NULL(cyber_rig)

/obj/item/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (cyber_rig && distance <= 1)
		to_chat(user, SPAN_NOTICE("It is faintly warm."))

/// Кто держит или носит вещь; в сумке она никого не обожжёт.
/datum/cyber_rig/proc/bearer()
	return ishuman(item?.loc) ? item.loc : null

/// Каким местом: рука, в которой вещь, иначе туловище.
/datum/cyber_rig/proc/zone(mob/living/carbon/human/H)
	if (H.r_hand == item)
		return BP_R_HAND
	if (H.l_hand == item)
		return BP_L_HAND
	return BP_CHEST

/datum/cyber_rig/proc/touched(obj/item/I, mob/user, slot)
	if (hot_until > world.time && ishuman(user))
		addtimer(new Callback(src, PROC_REF(scald)), 1)

/datum/cyber_rig/proc/burn()
	if (ready_at > world.time)
		return FALSE
	ready_at = world.time + CYBER_RIG_REST
	hot_until = world.time + CYBER_RIG_HOT
	playsound(get_turf(item), 'sound/items/Welder.ogg', 35, TRUE)
	if (!bearer())
		item.visible_message(SPAN_WARNING("\The [item] glows a dull red."))
	scald()
	return TRUE

/datum/cyber_rig/proc/scald()
	var/mob/living/carbon/human/H = bearer()
	if (QDELETED(src) || !H)
		return
	var/where = zone(H)
	if (where != BP_CHEST)
		var/obj/item/clothing/gloves/G = H.gloves
		if (istype(G) && G.max_heat_protection_temperature)
			to_chat(H, SPAN_WARNING("\The [item] is suddenly hot, even through \the [G]."))
			return
	H.visible_message(SPAN_WARNING("\The [item] sizzles against [H]'s skin!"), SPAN_DANGER("\The [item] turns red-hot and burns you!"))
	H.apply_damage(CYBER_RIG_BURN, DAMAGE_BURN, where)
	if (where != BP_CHEST)
		H.unEquip(item)

/datum/cyber_rig/proc/burst()
	var/mob/living/carbon/human/H = bearer()
	var/turf/T = get_turf(item)
	var/obj/item/I = item
	if (!T)
		return FALSE
	I.visible_message(SPAN_DANGER("\The [I] explodes!"))
	if (H)
		var/where = zone(H)
		H.apply_damage(35, DAMAGE_BRUTE, where)
		H.apply_damage(15, DAMAGE_BURN, where)
		var/obj/item/organ/external/E = H.get_organ(where)
		if (E && where != BP_CHEST && prob(CYBER_RIG_LIMB))
			E.droplimb(FALSE, DROPLIMB_BLUNT)
	qdel(I)                                  // вместе с ней и src
	explosion(T, 1, EX_ACT_LIGHT)
	return TRUE

/// Нет ядра -- некому и дёргать.
/mob/living/silicon/ai/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_rig/R in web.rigs.Copy())
		if (R.author == src)
			qdel(R)
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		for (var/obj/item/organ/O in H.cyber_tuned)
			if (O.cyber_tuner == src)
				O.cyber_tuner = null
	return ..()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_rig/R in rigs.Copy())
		if (P.has_turf(R.item))
			qdel(R)

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/count = 0
	for (var/datum/cyber_rig/R in user.web.rigs.Copy())
		if (get_z(R.item) == user.z && get_dist(user, get_turf(R.item)) <= 10)
			qdel(R)
			count++
	if (count)
		user.console_print("SCRUB: something let go of [count] thing\s here.", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// Автолат
// ---------------------------------------------------------------------------
/datum/cyber_seizure
	/// печатает ли станок с подвохом
	var/rigging = FALSE

/singleton/cyber_use/rig
	name = "RIG"
	petal = "petal_op_bad"
	heat = 15

/singleton/cyber_use/rig/accepts(obj/O)
	return istype(O, /obj/machinery/fabricator) && !istype(O, /obj/machinery/fabricator/rnd) && !istype(O, /obj/machinery/fabricator/food_replicator)

/singleton/cyber_use/rig/work(mob/observer/cyberspace/ai/user, obj/O)
	var/datum/cyber_seizure/S = user.web.seizure_of(O)
	S.rigging = !S.rigging
	user.console_print("RIG: [S.rigging ? "whatever it makes is yours" : "it makes honest things again"].", CYBER_RIG_COLOR)
	return TRUE

/datum/design/Fabricate(newloc, mat_efficiency, fabricator)
	. = ..()
	var/obj/item/I = .
	if (!istype(I) || istype(I, /obj/item/stack) || I.cyber_rig)      // листы и стержни сливаются в чужие пачки
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/cyber_seizure/S = length(web.seizures) ? web.seizure_of(fabricator) : null
	if (S?.rigging && S.holds())
		new /datum/cyber_rig(I, S.lord)


// ---------------------------------------------------------------------------
// Имплант и чип
// ---------------------------------------------------------------------------
/obj/item/organ
	/// чья это настройка
	var/mob/living/silicon/ai/cyber_tuner
	var/cyber_fused = FALSE

/obj/item/organ/set_tuning(singleton/cyber_tuning/T)
	. = ..()
	if (. && !T)
		cyber_tuner = null

/obj/item/organ/proc/cyber_detonate(step = CYBER_BLAST_FUSE)
	if (QDELETED(src))
		return
	var/turf/T = get_turf(src)
	if (!T)
		cyber_fused = FALSE
		return
	if (step > 0)
		playsound(T, 'sound/machines/quiet_double_beep.ogg', 60, FALSE)
		if (owner)
			to_chat(owner, SPAN_DANGER("Your [name] is beeping. It is getting hot."))
		addtimer(new Callback(src, PROC_REF(cyber_detonate), step - 1), 1 SECOND)
		return
	var/mob/living/carbon/human/H = owner
	var/obj/item/organ/external/limb = src
	if (!H)
		visible_message(SPAN_DANGER("\The [src] explodes!"))
		qdel(src)
	else if (istype(limb))
		if (limb.parent)
			H.apply_damage(25, DAMAGE_BRUTE, limb.parent.organ_tag)
		limb.droplimb(FALSE, DROPLIMB_BLUNT)
	else
		var/obj/item/organ/internal/I = src
		var/where = I.parent_organ
		H.visible_message(SPAN_DANGER("Something bursts inside [H]!"), SPAN_DANGER("Your [name] bursts inside you!"))
		set_tuning(null)
		cyber_fused = FALSE
		H.apply_damage(45, DAMAGE_BRUTE, where)
		H.apply_damage(15, DAMAGE_BURN, where)
		if (where == BP_HEAD)
			H.adjustBrainLoss(40)
		I.die()
	explosion(T, 1, EX_ACT_LIGHT)

/// Импланты этого человека, настроенные этим ИИ.
/mob/living/carbon/human/proc/cyber_tuned_by(mob/living/silicon/ai/A)
	. = list()
	for (var/obj/item/organ/O in cyber_tuned)
		if (O.cyber_tuner == A && !O.cyber_fused)
			. += O

/singleton/cyber_trojan/detonate
	name = "detonate"
	petal = "petal_op_bad"

/singleton/cyber_trojan/detonate/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return length(H.cyber_tuned_by(user.core)) > 0

/singleton/cyber_trojan/detonate/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	var/list/parts = H.cyber_tuned_by(user.core)
	if (length(parts) == 1)
		user.pull_string(parts[1], "detonate")
		return
	var/list/options = list()
	user.string_menu = list()
	for (var/obj/item/organ/O in parts)
		var/label = user.string_label(O.cyber_label())
		options[label] = "petal_organ"
		user.string_menu[label] = list(O, "detonate")
	user.open_petals(H, options, CYBER_RIG_COLOR, new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, string_petal)), TRUE)

/mob/living/carbon/human
	var/cyber_sear_ready = 0

/singleton/cyber_trojan/sear
	name = "sear"
	petal = "petal_op_bad"

/singleton/cyber_trojan/sear/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return H.stat != DEAD && H.cyber_worn_chip(user.core)

/singleton/cyber_trojan/sear/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	user.pull_string(H.cyber_worn_chip(user.core), "sear")


// ---------------------------------------------------------------------------
// Нитки
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	/// подпись лепестка -> list(вещь, действие)
	var/list/string_menu
	/// последний список "strings": номера в нём не съезжают
	var/list/string_list
	var/list/shown_rigs = list()

/mob/observer/cyberspace/ai/proc/string_label(text)
	. = text
	var/n = 2
	while (string_menu[.])
		. = "[text] [n++]"

/// Что можно сделать с этой вещью.
/mob/observer/cyberspace/ai/proc/string_acts(obj/item/I)
	if (QDELETED(I) || !core)
		return list()
	if (I.cyber_rig?.author == core)
		return list("burn", "burst")
	var/obj/item/organ/O = I
	if (istype(O) && O.owner && O.cyber_tuner == core && !O.cyber_fused)
		return list("detonate")
	var/obj/item/cyber_chip/skill/S = I
	if (istype(S))
		var/mob/living/carbon/human/H = chip_wearer(S)
		if (H && H.stat != DEAD && H.cyber_worn_chip(core))
			return list("sear")
	return list()

/mob/observer/cyberspace/ai/proc/chip_wearer(obj/item/cyber_chip/skill/S)
	var/obj/item/organ/internal/augment/active/chipset/C = S.loc
	return istype(C) ? C.owner : null

/mob/observer/cyberspace/ai/proc/pull_string(obj/item/I, action)
	if (leaving || !deck || !(action in string_acts(I)))
		console_error("The string is slack.")
		return FALSE
	var/turf/T = get_turf(I)
	if (!T || !web.ntnet_on(T.z))
		console_error("No NTNet there.")
		return FALSE
	var/cost = list("burn" = 15, "burst" = 50, "detonate" = 100, "sear" = 40)[action]
	if (!deck.can_take(cost))
		console_error("The lattice is overheating. Wait for it to cool.")
		return FALSE
	var/obj/item/organ/O = I
	var/mob/living/carbon/human/H
	switch (action)
		if ("burn")
			H = I.cyber_rig.bearer()
			if (!I.cyber_rig.burn())
				console_error("It has not cooled down yet.")
				return FALSE
		if ("burst")
			H = I.cyber_rig.bearer()
			cyber_log("(AI) blew up \the [I][H ? " on [key_name(H)]" : ""].", src, T)
			log_and_message_admins("blew up \the [I] made by a seized autolathe.", src, T)
			I.cyber_rig.burst()
		if ("detonate")
			H = O.owner
			O.cyber_fused = TRUE
			log_and_message_admins("detonated the [O.name] of [key_name(H)].", src, T)
			O.cyber_detonate()
		if ("sear")
			H = chip_wearer(I)
			if (H.cyber_sear_ready > world.time)
				console_error("That mind is still smoking. [round((H.cyber_sear_ready - world.time) / 10)]s.")
				return FALSE
			H.cyber_sear_ready = world.time + CYBER_SEAR_REST
			H.adjustBrainLoss(CYBER_SEAR_DAMAGE)
			H.eye_blurry = max(H.eye_blurry, 6)
			to_chat(H, SPAN_DANGER("A white needle goes in behind your eyes and turns."))
	deck.add_heat(cost)
	if (action != "burst")
		cyber_log("(AI) used [action] on \the [I][H ? " of [key_name(H)]" : ""].", src, T)
	if (T.z == z)
		cyber_ring(T, CYBER_RIG_COLOR, 3, 6)
	sound_to(src, sound('sound/machines/triple_beep.ogg', volume = 25))
	refresh_view(TRUE)
	return TRUE

/mob/observer/cyberspace/ai/proc/string_petal(label)
	var/list/entry = string_menu ? string_menu[label] : null
	close_petals()
	if (entry && !leaving && !web_suspended)
		pull_string(entry[1], entry[2])

// --- в Сети ---
/mob/observer/cyberspace/ai/all_stores()
	. = ..()
	. += list(shown_rigs)

/mob/observer/cyberspace/ai/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author != core)
			continue
		var/atom/movable/A = cyber_anchor(R.item)
		if (!A || A.z != z || get_dist(src, A) > CYBER_NODE_VIEW)
			continue
		var/key = "\ref[R]"
		keep[key] = TRUE
		cyber_follow(place(shown_rigs, key, A, "seam", CYBER_LAYER_NODE + 0.2, CYBER_RIG_COLOR, 255), A)
	prune(shown_rigs, keep)

/mob/observer/cyberspace/ai/proc/rigs_at(turf/T)
	. = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author == core && get_turf(R.item) == T)
			. += R.item

/mob/observer/cyberspace/ai/proc/open_rigs(turf/T)
	var/list/things = rigs_at(T)
	var/list/options = list()
	string_menu = list()
	for (var/obj/item/I in things)
		if (length(options) >= 10)
			break
		for (var/act in string_acts(I))
			var/label = string_label(length(things) > 1 ? "[act] [I.name]" : act)
			options[label] = (act == "burst") ? "petal_op_bad" : "petal_op"
			string_menu[label] = list(I, act)
	open_petals(T, options, CYBER_RIG_COLOR, new Callback(src, PROC_REF(string_petal)), TRUE)

/mob/observer/cyberspace/ai/click_scenery(atom/A, params)
	. = ..()
	if (. || !client || leaving || web_suspended || !core || !A)
		return
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z || mods["shift"] || mods["ctrl"] || mods["alt"] || !length(rigs_at(T)))
		return
	if (length(tile_targets(T)))             // у железного человека вещи -- в его меню
		return
	open_rigs(T)
	return TRUE

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (core && ishuman(A) && length(rigs_at(get_turf(A))))
		.["printed"] = "petal_op_bad"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (action == "printed")
		if (!QDELETED(A) && !leaving && !web_suspended && get_z(A) == z)
			open_rigs(get_turf(A))
		return
	return ..()

// --- консоль ---
/mob/observer/cyberspace/ai/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("strings")
			list_strings()
			return TRUE
		if ("pull")
			var/index = length(args_list) ? text2num(args_list[1]) : null
			if (!isnum(index) || index < 1 || index > length(string_list) || index != round(index))
				console_error("Usage: pull &lt;number from \"strings\"&gt; \[action\]")
				return TRUE
			var/weakref/W = string_list[index]
			var/obj/item/I = W.resolve()
			var/list/acts = string_acts(I)
			var/act = length(args_list) > 1 ? lowertext(args_list[2]) : (length(acts) == 1 ? acts[1] : null)
			if (length(acts) && !(act in acts))
				console_error("pull [index]: [jointext(acts, " or ")]?")
			else
				pull_string(I, act)
			return TRUE
	return ..()

/mob/observer/cyberspace/ai/proc/list_strings()
	string_list = list()
	if (!core)
		return
	var/list/things = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author == core)
			things += R.item
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		things += H.cyber_tuned_by(core)
		var/obj/item/chip = H.cyber_worn_chip(core)
		if (chip)
			things += chip
	if (!length(things))
		console_error("Nobody owes you anything.")
		return
	for (var/i = 1 to length(things))
		var/obj/item/I = things[i]
		string_list += weakref(I)
		var/atom/movable/A = cyber_anchor(I)
		console_print("[i]. [uppertext(I.name)]  [ismob(A) ? A.name : "nobody"]  [cyber_area_name(I)]  // [jointext(string_acts(I), ", ") || "slack"]", CYBER_RIG_COLOR)

#undef CYBER_RIG_MAX
#undef CYBER_RIG_HOT
#undef CYBER_RIG_BURN
#undef CYBER_RIG_REST
#undef CYBER_RIG_LIMB
#undef CYBER_RIG_COLOR
#undef CYBER_BLAST_FUSE
#undef CYBER_SEAR_REST
#undef CYBER_SEAR_DAMAGE


// ===========================================================================
// РАЗДЕЛ «wards»
// ===========================================================================
// ---------------------------------------------------------------------------
// СТАЦИОНАРНЫЕ ПРОТОКОЛЫ (закладки). Обычный протокол бьёт один раз, этот остаётся жить в отсеке на
// взломанном устройстве и меняет его, пока его не уберут:
//   * хозяин снял (команда withdraw);
//   * устройство обесточили или сломали: рубильник APC лечит всё;
//   * её разбили: оружие раннера (strikes) бьёт и в темноту. Закладка огрызается: на каждый удар расходится шире,
//     а скрипты ударившего глохнут на CYBER_WARD_JAM; если её не добивать, она зарастает;
//   * сброс антивируса накрыл устройство (на APC отсека горит кнопка), SCRUB, волшебник («netwizard»).
//
//   ECLIPSE      в семи метрах вокруг нет ни радио, ни NTNet, ни Сети;
//
// Новая закладка: подтип /datum/cyber_ward (tick, begun, ended) и подтип протокола с ward = этот тип.
// ---------------------------------------------------------------------------
#define CYBER_WARD_LIMIT     2
#define CYBER_WARD_MANY      6              // у ИИ и админской деки
#define CYBER_WARD_TICK      (2 SECONDS)
#define CYBER_WARD_WINDUP    15             // чуть позже вспышки обычного протокола
#define CYBER_WARD_WOUNDS    14
#define CYBER_WARD_JAM       25
#define CYBER_WARD_SURGE     4              // на столько тайлов темнота выплёскивается от удара
#define CYBER_ECLIPSE_RANGE  7
#define CYBER_ECLIPSE_LOSS   0.9

/datum/cyber_ward
	var/name = "WARD"
	var/color = "#ffffff"
	var/obj/host
	var/turf/spot
	var/area/area
	/// дека хозяина; сам он может быть и не в Сети
	var/obj/item/organ/internal/augment/active/cyberdeck/deck
	/// APC, на котором из-за закладки горит кнопка антивируса
	var/obj/machinery/power/apc/apc

/datum/cyber_ward
	var/wounds = 0
	/// до какого времени она раздута ударом
	var/surge_until = 0

/datum/cyber_ward/proc/hurt(amount, mob/observer/cyberspace/R, quiet = FALSE)
	if (QDELETED(src))
		return
	wounds += amount
	if (wounds >= CYBER_WARD_WOUNDS)
		var/turf/T = spot
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		for (var/mob/observer/cyberspace/M in web.runners)
			M.cyber_ring(T, "#ffffff", 10, 10)
			if (M.z == T.z && get_dist(M, T) <= 12)
				M.ice_shards(T, 14, 50, color)
				sound_to(M, sound('sound/effects/Glassbr3.ogg', volume = 40))
		collapse("BROKEN")
		return
	strike_back(R, quiet)

/// Отпор. Отступать от неё надо сразу после удара.
/datum/cyber_ward/proc/strike_back(mob/observer/cyberspace/R, quiet)
	var/fresh = world.time >= surge_until
	surge_until = world.time + CYBER_WARD_JAM
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.view_rev++
	if (fresh)
		addtimer(new Callback(src, PROC_REF(ebb)), CYBER_WARD_JAM + 1)
		for (var/mob/observer/cyberspace/M in web.runners)
			M.cyber_ring(spot, color, CYBER_ECLIPSE_RANGE + CYBER_WARD_SURGE, 8)
	if (QDELETED(R) || R.leaving)
		return
	R.jammed_until = world.time + CYBER_WARD_JAM
	if (quiet && !fresh)
		return
	R.shot_fx(spot, R.loc, color, 3, 0, 2)
	R.cyber_shake(5, 6)
	R.command_flash()
	sound_to(R, cyber_tone('sound/effects/EMPulse.ogg', volume = 35, frequency = 0.7))
	R.defense_burn(12, 1, name, 0)

/datum/cyber_ward/proc/ebb()
	if (QDELETED(src))
		return
	if (world.time < surge_until)
		addtimer(new Callback(src, PROC_REF(ebb)), surge_until - world.time + 1)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.view_rev++

/datum/cyber_ward/New(obj/O, obj/item/organ/internal/augment/active/cyberdeck/D, col)
	..()
	host = O
	spot = get_turf(O)
	area = spot.loc
	deck = D
	color = col
	apc = area.apc
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.wards += src
	web.refresh_apc_button(apc)
	begun(web)
	web.redraw_runners()
	addtimer(new Callback(src, PROC_REF(beat)), CYBER_WARD_TICK)

/datum/cyber_ward/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.wards -= src
	ended(web)
	var/obj/machinery/power/apc/old = apc
	apc = null
	web.refresh_apc_button(old)
	host = null
	spot = null
	area = null
	deck = null
	return ..()

/datum/cyber_ward/proc/begun(singleton/cyber_web/web)
	return

/datum/cyber_ward/proc/ended(singleton/cyber_web/web)
	return

/datum/cyber_ward/proc/tick(singleton/cyber_web/web)
	return

/// Есть ли чем жить. Рубильник отсека гасит и консоль, и сам APC.
/datum/cyber_ward/proc/host_alive()
	if (QDELETED(host) || get_turf(host) != spot)
		return FALSE
	var/obj/machinery/power/apc/P = host
	if (istype(P))
		return P.operating && P.operable()
	var/obj/machinery/M = host
	return istype(M) && M.operable()

/datum/cyber_ward/proc/beat()
	if (QDELETED(src))
		return
	if (QDELETED(deck) || !host_alive())
		collapse("LOST")
		return
	addtimer(new Callback(src, PROC_REF(beat)), CYBER_WARD_TICK)
	if (world.time >= surge_until)
		wounds = max(0, wounds - 0.5)
	tick(GET_SINGLETON(/singleton/cyber_web))

/// Закладки больше нет. why -- что прочтёт хозяин.
/datum/cyber_ward/proc/collapse(why)
	if (QDELETED(src))
		return
	var/turf/T = spot
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	tell("[name] // [area.name] // [why]")
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(T, color, 6, 8)
	qdel(src)
	web.refresh_around(T)

/// Сказать хозяину: в Сети -- в консоль, наяву -- прямо в голову.
/datum/cyber_ward/proc/tell(text)
	if (QDELETED(deck))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.deck == deck && !R.leaving)
			R.console_print(text, color)
			return
	var/mob/M = deck.wearer()
	if (M)
		to_chat(M, "<span style='color: [color]; font-family: monospace;'>[text]</span>")

/singleton/cyber_web
	var/list/wards = list()

/singleton/cyber_web/proc/wards_of(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = list()
	for (var/datum/cyber_ward/W in wards)
		if (W.deck == D)
			. += W

/singleton/cyber_web/apc_compromised(obj/machinery/power/apc/P)
	. = ..()
	if (.)
		return
	for (var/datum/cyber_ward/W in wards)
		if (P && W.apc == P)
			return TRUE

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_ward/W in wards.Copy())
		if (P.turfs[W.spot])
			W.collapse("ERASED")

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	for (var/datum/cyber_ward/W in user.web.wards.Copy())
		if (W.deck != user.deck && W.spot.z == user.z && get_dist(user, W.spot) <= 10)
			W.collapse("ERASED")

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd != "withdraw")
		return ..()
	var/list/mine = web.wards_of(deck)
	if (!length(mine))
		console_error("Nothing of yours is planted.")
	for (var/datum/cyber_ward/W in mine)
		if (!length(args_list) || lowertext(args_list[1]) == lowertext(W.name))
			W.collapse("WITHDRAWN")
	return TRUE


// ---------------------------------------------------------------------------
// Протокол, который её ставит
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/ward
	hosts = list(/obj/machinery/power/apc, /obj/machinery/computer)
	host_name = "an APC or a console"
	build_work = 6000
	heat = 35
	cooldown = 20 SECONDS
	var/ward

/singleton/cyber_script/protocol/ward/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	if (length(user.web.wards_of(user.deck)) >= (user.deck.endless ? CYBER_WARD_MANY : CYBER_WARD_LIMIT))
		return "[name]: your deck cannot hold another one open."
	var/turf/T = get_turf(target)
	for (var/datum/cyber_ward/W in user.web.wards)
		if (W.area == T.loc && W.type == ward)
			return "[name]: already planted here."
	return refusal(user, target, T)

/// Отказ, который зависит от того, кто ставит.
/singleton/cyber_script/protocol/ward/proc/refusal(mob/observer/cyberspace/user, obj/O, turf/T)
	return null

/singleton/cyber_script/protocol/ward/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	addtimer(new Callback(src, PROC_REF(plant), target, user.deck), CYBER_WARD_WINDUP)

/singleton/cyber_script/protocol/ward/proc/plant(obj/O, obj/item/organ/internal/augment/active/cyberdeck/D)
	if (!QDELETED(O) && !QDELETED(D) && isturf(O.loc))
		new ward (O, D, hand_color)


// ---------------------------------------------------------------------------
// ECLIPSE
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/ward/eclipse
	schematic_weight = 3
	schematic_power = 60
	name = "ECLIPSE"
	desc = "Protocol, stationary. Needs a hacked APC or console. There is no signal around it. Of any kind."
	command = "eclipse"
	hand = "hand_eclipse"
	usage = "eclipse &lt;NID&gt;"
	title = "NOBODY CAN HEAR"
	hand_color = "#8a78c8"
	ward = /datum/cyber_ward/eclipse
	source = {"/* ECLIPSE - protocol, stationary.
 *   eclipse <NID>     hacked APC or console
 *   withdraw          when you miss the light
 * Seven metres of nothing. It does not know whose voice it eats.
 * Do not stand your own cord in it.
 */
while (powered(host)) carrier = 0;"}

/singleton/cyber_script/protocol/ward/eclipse/refusal(mob/observer/cyberspace/user, obj/O, turf/T)
	var/turf/root = user.anchor_turf()
	if (root && root.z == T.z && get_dist(root, T) <= CYBER_ECLIPSE_RANGE)
		return "ECLIPSE: your own cord runs through there."

/datum/cyber_ward/eclipse
	name = "ECLIPSE"

/datum/cyber_ward/eclipse/begun(singleton/cyber_web/web)
	web.eclipses += src

/datum/cyber_ward/eclipse/ended(singleton/cyber_web/web)
	web.eclipses -= src

/singleton/cyber_web
	var/list/eclipses = list()

/// Накрыт ли тайл затмением.
/singleton/cyber_web/proc/in_dark(turf/T)
	if (!T || !length(eclipses))
		return FALSE
	for (var/datum/cyber_ward/eclipse/W in eclipses)
		if (W.spot && W.spot.z == T.z && get_dist(W.spot, T) <= CYBER_ECLIPSE_RANGE + (world.time < W.surge_until ? CYBER_WARD_SURGE : 0))
			return TRUE
	return FALSE

/proc/cyber_dark(atom/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return length(web.eclipses) && web.in_dark(get_turf(A))

/singleton/cyber_web/signal_loss_at(turf/T)
	. = ..()
	if (in_dark(T))
		. = max(., CYBER_ECLIPSE_LOSS)

/singleton/cyber_web/floor_tint(turf/T)
	return in_dark(T) ? "#15121f" : ..()

/// Сущности в темноту не ходят, а кого она застала -- не выходят.
/singleton/cyber_web/anomaly_turf_ok(turf/T)
	return !in_dark(T) && ..()

/// Там, где раннер держится за настоящий мир; затмение над этим местом рвёт связь.
/mob/observer/cyberspace/proc/anchor_turf()
	return entry_turf

/mob/observer/cyberspace/ai/anchor_turf()
	return get_turf(core)

/mob/observer/cyberspace/digital/anchor_turf()
	return get_turf(copy?.keeper)

/mob/observer/cyberspace/watcher/anchor_turf()
	return null

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && web.in_dark(anchor_turf()))
		web_kick(CYBER_EXIT_EMERGENCY, "The light goes out from the edges in.")

/mob/observer/cyberspace/no_carrier(mob/living/carbon/human/H, zlevel)
	. = ..()
	if (!. && cyber_dark(H))
		to_chat(H, SPAN_WARNING("NO CARRIER."))
		sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
		return TRUE

/mob/living/silicon/ai/cyber_dive_denial()
	. = ..()
	if (!. && cyber_dark(src))
		return "NO CARRIER. It is dark around the core."

/mob/observer/cyberspace/can_reach(obj/O)
	return !web.cut_off(get_turf(O)) && ..()

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	if (world.time < jammed_until || (!S.strikes && (web.in_dark(loc) || web.in_dark(get_turf(target)))))
		console_error("[S.name]: ...")
		return FALSE
	return ..()

// Радио: ни сказать, ни услышать. NTNet у компьютеров там же пропадает.
/obj/item/device/radio/talk_into(mob/living/M, message, channel, verb = "says", datum/language/speaking = null)
	if (cyber_dark(src))
		if (loc == M)
			to_chat(M, SPAN_WARNING("\The [src] gives you nothing. Not even static."))
		return FALSE
	return ..()

/obj/item/device/radio/receive_range(freq, level)
	return cyber_dark(src) ? -1 : ..()

/obj/item/device/radio/intercom/receive_range(freq, level)
	return cyber_dark(src) ? -1 : ..()

/obj/item/device/radio/cyber_tap/receive_range(freq, level)
	return cyber_dark(src) ? -1 : ..()

/obj/item/stock_parts/computer/network_card/get_signal(specific_action = 0)
	return cyber_dark(src) ? 0 : ..()


// ---------------------------------------------------------------------------
// Как видно в Сети
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_wards = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_wards)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_ward/W in web.wards)
		if (!W.spot || W.spot.z != z || !visible[W.spot])
			continue
		var/key = "\ref[W]"
		keep[key] = TRUE
		if (shown_wards[key])
			continue
		var/image/I = place(shown_wards, key, W.spot, "sigil", CYBER_LAYER_NODE + 0.3, W.color, 255)
		var/image/label = image(loc = W.spot)
		label.plane = CYBER_PLANE_TEXT
		label.color = W.color
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, W.name, 30)
		I.overlays += label
		animate(I, transform = turn(matrix(1.5, 0, 0, 0, 1.5, 0), 120), time = 12, loop = -1)
		animate(transform = turn(matrix(1.3, 0, 0, 0, 1.3, 0), 240), time = 12)
		animate(transform = matrix(1.5, 0, 0, 0, 1.5, 0), time = 12)
	prune(shown_wards, keep)

// ---------------------------------------------------------------------------
// Чем её бьют
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// до какого времени скрипты не отвечают: закладка огрызнулась
	var/jammed_until = 0

/singleton/cyber_script
	/// оружие: темнота затмения ему не помеха
	var/strikes = FALSE

/singleton/cyber_script/shiv
	strikes = TRUE
/singleton/cyber_script/lance
	strikes = TRUE
/singleton/cyber_script/logic_bomb
	strikes = TRUE
/singleton/cyber_script/tech/vulcan
	strikes = TRUE
/singleton/cyber_script/ai/collapse
	strikes = TRUE

/mob/observer/cyberspace/shot_turf(datum/D)
	var/datum/cyber_ward/W = D
	if (istype(W))
		return QDELETED(W) ? null : W.spot
	return ..()

/// Свою закладку не бьём: для неё есть withdraw.
/mob/observer/cyberspace/shot_targets(reach)
	. = ..()
	for (var/datum/cyber_ward/W in web.wards)
		if (W.deck != deck && W.spot && W.spot.z == z && get_dist(src, W.spot) <= reach)
			. += W

/mob/observer/cyberspace/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	var/datum/cyber_ward/W = D
	if (istype(W))
		W.hurt(amount, src, quiet)
		return
	return ..()

/mob/observer/cyberspace/bomb_blast(turf/T)
	. = ..()
	if (QDELETED(src) || !web || !T)
		return
	for (var/datum/cyber_ward/W in web.wards.Copy())
		if (W.spot && W.spot.z == T.z && get_dist(W.spot, T) <= 2)
			W.hurt(9, src)

#undef CYBER_WARD_LIMIT
#undef CYBER_WARD_WOUNDS
#undef CYBER_WARD_JAM
#undef CYBER_WARD_SURGE
#undef CYBER_WARD_MANY
#undef CYBER_WARD_TICK
#undef CYBER_WARD_WINDUP
#undef CYBER_ECLIPSE_RANGE
#undef CYBER_ECLIPSE_LOSS


// ===========================================================================
// РАЗДЕЛ «ai_void»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПУСТОТА -- то, что COLLAPSE («ai_collapse») оставляет на месте удара. CYBER_VOID_TIME в Сети там дыра: ни пола,
// ни льда, ни устройств, встать нельзя, через неё видно насквозь. Последние CYBER_VOID_HEAL она стягивается.
// На CYBER_VOID_NET тайлов вокруг центра нет и NTNet: компьютеры теряют сеть, устройства не отвечают, а кто
// подключён к Сети отсюда -- вылетает. Радио работает: рация ходит не через NTNet.
// ---------------------------------------------------------------------------
#define CYBER_VOID_ICON    'mods/cyberdeck/icons/cyber_void.dmi'       // 256x256, дыра радиусом в три тайла
#define CYBER_VOID_TIME    (10 SECONDS)
#define CYBER_VOID_HEAL    (4 SECONDS)
#define CYBER_VOID_RADIUS  3
#define CYBER_VOID_NET     4
#define CYBER_VOID_COLOR   "#ff3048"

/datum/cyber_void
	var/turf/spot
	var/until = 0
	var/healing = FALSE

/datum/cyber_void/New(turf/T)
	..()
	spot = T
	until = world.time + CYBER_VOID_TIME
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.voids += src
	web.view_rev++
	spit_out(web)
	addtimer(new Callback(src, PROC_REF(beat)), 5)

/datum/cyber_void/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.voids -= src
	web.view_rev++
	spot = null
	return ..()

/datum/cyber_void/proc/radius()
	return CYBER_VOID_RADIUS * clamp((until - world.time) / CYBER_VOID_HEAL, 0, 1)

/datum/cyber_void/proc/holds(turf/T)
	if (T.z != spot.z)
		return FALSE
	var/dx = T.x - spot.x
	var/dy = T.y - spot.y
	var/r = radius()
	return dx * dx + dy * dy <= r * r + 0.5

/datum/cyber_void/proc/beat()
	if (QDELETED(src))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (world.time >= until)
		for (var/mob/observer/cyberspace/R in web.runners)
			R.cyber_ring(spot, "#ffffff", 4, 6)
			if (R.z == spot.z && get_dist(R, spot) <= 12)
				sound_to(R, sound('sound/effects/phasein.ogg', volume = 30))
		qdel(src)
		return
	addtimer(new Callback(src, PROC_REF(beat)), 5)
	if (until - world.time <= CYBER_VOID_HEAL)
		healing = TRUE
		web.view_rev++
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.void_debris(spot)

/// Кто стоял на этом месте, того выбрасывает к ближайшему краю.
/datum/cyber_void/proc/spit_out(singleton/cyber_web/web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.leaving || !isturf(R.loc) || !holds(R.loc))
			continue
		var/turf/edge
		for (var/turf/N in range(CYBER_VOID_RADIUS + 3, spot))
			if (web.can_enter(N) && R.covers(N) && (!edge || get_dist(R, N) < get_dist(R, edge)))
				edge = N
		if (edge)
			R.forceMove(edge)
			R.cyber_shake(6, 8)

/singleton/cyber_web
	var/list/voids = list()

/singleton/cyber_web/proc/open_void(turf/T)
	for (var/datum/cyber_void/V in voids)
		if (V.spot == T)
			qdel(V)
	new /datum/cyber_void(T)

/singleton/cyber_web/proc/in_void(turf/T)
	if (!T || !length(voids))
		return FALSE
	for (var/datum/cyber_void/V in voids)
		if (V.holds(T))
			return TRUE
	return FALSE

/singleton/cyber_web/proc/net_dead(turf/T)
	if (!T || !length(voids))
		return FALSE
	for (var/datum/cyber_void/V in voids)
		if (V.spot.z == T.z && get_dist(V.spot, T) <= CYBER_VOID_NET)
			return TRUE
	return FALSE

/// Связи с тайлом нет вовсе: затмение или дыра.
/singleton/cyber_web/proc/cut_off(turf/T)
	return in_dark(T) || net_dead(T)

/singleton/cyber_web/ice_level(turf/T)
	return in_void(T) ? 0 : ..()

/singleton/cyber_web/can_enter(turf/T)
	return !in_void(T) && ..()

/singleton/cyber_web/signal_loss_at(turf/T)
	return net_dead(T) ? 1 : ..()

/singleton/cyber_web/anomaly_turf_ok(turf/T)
	return !in_void(T) && ..()

/obj/item/stock_parts/computer/network_card/get_signal(specific_action = 0)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.net_dead(get_turf(src)) ? 0 : ..()

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	if (web.in_void(get_turf(target)))
		console_error("[S.name]: ...")
		return FALSE
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && !jailer() && web.net_dead(anchor_turf()))
		web_kick(CYBER_EXIT_EMERGENCY, "NO CARRIER.")


// ---------------------------------------------------------------------------
// Как видно
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_voids = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_voids)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_void/V in web.voids)
		if (V.spot.z != z || get_dist(src, V.spot) > max(view_hx, view_hy) + CYBER_VOID_RADIUS)
			continue
		var/key = "\ref[V]-[V.healing]"
		keep[key] = TRUE
		if (shown_voids[key])
			continue
		var/image/I = image(CYBER_VOID_ICON, V.spot, "hole")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_ACTOR - 0.5
		I.pixel_x = -112
		I.pixel_y = -112
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.appearance_flags = RESET_COLOR | RESET_ALPHA
		shown_voids[key] = I
		client.images += I
		if (V.healing)
			animate(I, transform = matrix(0.03, 0, 0, 0, 0.03, 0), time = max(1, V.until - world.time), easing = SINE_EASING)
			continue
		I.transform = matrix(0.02, 0, 0, 0, 0.02, 0)
		animate(I, transform = matrix(1.25, 0, 0, 0, 1.25, 0), time = 3, easing = BACK_EASING | EASE_OUT)
		animate(transform = matrix(), time = 5)
		animate(transform = matrix(1.05, 0, 0, 0, 1.05, 0), time = 30, easing = SINE_EASING)
		animate(transform = matrix(), time = 22, easing = SINE_EASING)
	prune(shown_voids, keep)

/// Плитки у края отрываются и падают внутрь.
/mob/observer/cyberspace/proc/void_debris(turf/C)
	if (!client || leaving || web_suspended || C.z != z || get_dist(src, C) > 14)
		return
	for (var/i = 1 to 3)
		var/turf/N = locate(C.x + rand(-6, 6), C.y + rand(-6, 6), C.z)
		var/image/from = shown_floor[N] || shown_ice[N]
		if (!from || get_dist(N, C) < CYBER_VOID_RADIUS)
			continue
		var/image/G = image(CYBER_ICON, N, from.icon_state)
		G.plane = CYBER_PLANE_WEB
		G.layer = CYBER_LAYER_ACTOR
		G.color = BlendRGB(from.color, CYBER_VOID_COLOR, 0.4)
		G.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		G.appearance_flags = RESET_COLOR | RESET_ALPHA
		client.images += G
		animate(G, pixel_x = (C.x - N.x) * 32, pixel_y = (C.y - N.y) * 32, transform = turn(matrix(0.1, 0, 0, 0, 0.1, 0), rand(-240, 240)), time = 12, easing = QUAD_EASING | EASE_IN)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 12)

/// Пока стягивается -- гаснет весь экран, кроме этого места.
/mob/observer/cyberspace/proc/collapse_gloom(time)
	if (!client || web_suspended)
		return
	var/obj/screen/cyber_fx/F = new
	F.solid(0.05, 0, 0.01)
	F.layer = HUD_BASE_LAYER
	F.alpha = 0
	F.transform = matrix(80, 0, 0, 0, 80, 0)
	animate(F, alpha = 185, time = time, easing = QUAD_EASING | EASE_IN)
	animate(alpha = 255, time = 1)
	animate(time = 2)                      // удар: совсем темно
	animate(alpha = 0, time = 6)
	cyber_screen_fx(client, F, time + 12)

/// Плитки подбрасывает волной от дыры наружу. Конечные значения равны исходным.
/mob/observer/cyberspace/proc/collapse_wave(turf/C)
	if (!client || web_suspended || C.z != z)
		return
	for (var/list/store in list(shown_floor, shown_ice))
		for (var/turf/N in store)
			var/d = get_dist(N, C)
			if (d <= CYBER_VOID_RADIUS || d > 12)
				continue
			var/push = 22 - d
			animate(store[N], time = (d - CYBER_VOID_RADIUS) * 1.2)
			animate(pixel_x = sign(N.x - C.x) * push, pixel_y = sign(N.y - C.y) * push, time = 1.5)
			animate(pixel_x = 0, pixel_y = 0, time = 5, easing = BACK_EASING | EASE_OUT)

/// Из дыры смотрит тот, кто её сделал. И кидается.
/mob/observer/cyberspace/proc/void_stare(turf/C)
	if (!client || leaving || web_suspended || C.z != z || get_dist(src, C) > 12)
		return
	var/image/I = image(CYBER_AI_ICON, C, "face_[pick(1, 6)]")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.5
	I.pixel_x = -32
	I.pixel_y = -32
	I.alpha = 0
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	I.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
	client.images += I
	animate(I, alpha = 210, transform = matrix(1.5, 0, 0, 0, 1.5, 0), time = 12, easing = SINE_EASING)
	animate(time = 5)
	animate(alpha = 255, transform = matrix(7, 0, 0, 0, 7, 0), time = 3, easing = QUAD_EASING | EASE_IN)
	animate(alpha = 0, time = 2)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 23)
	addtimer(new Callback(src, PROC_REF(void_lunge)), 18)
	sound_to(src, cyber_tone('sound/effects/ghost2.ogg', volume = 45, frequency = 0.6))

/mob/observer/cyberspace/proc/void_lunge()
	if (!client || leaving || web_suspended)
		return
	cyber_shake(8, 8)
	lens_kick(2.6, 8)
	command_flash()
	sound_to(src, cyber_tone('sound/effects/bamf.ogg', volume = 50, frequency = 0.7))

#undef CYBER_VOID_ICON
#undef CYBER_VOID_TIME
#undef CYBER_VOID_HEAL
#undef CYBER_VOID_RADIUS
#undef CYBER_VOID_NET
#undef CYBER_VOID_COLOR


// ===========================================================================
// РАЗДЕЛ «loading»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВХОД В СЕТЬ И ВЫХОД ИЗ НЕЁ: оцифровка сознания. Картинка перед глазами плывёт и выцветает, рвётся по извилинам,
// у трещин грубеет в клетки, клетки становятся символами, а из символов собирается новая. При КАЖДОМ переходе.
//   Вход: рассыпается мир, под ним Сеть. Выход: рассыпается Сеть, под ней настоящий мир. Это один эффект,
//   /datum/cyber_psy: разница только в снимке и в скорости. У выброшенного он быстрее и тускло-красный.
//   Без вспышек, негатива и скачков: это одно непрерывное движение. Так и держать, мигание опасно для людей.
//   Как сделано. Движение посчитано заранее: 32 кадра карт в icons/cyber_psy.dmi.
//     flow_N -- карта смещения (красный -- сдвиг по x, зелёный -- по y, 128 -- на месте), одна и для снимка, и для
//               живой сцены под ним: новая картинка собирается из тех же клеток;
//     old_N  -- где ещё видна старая картинка;  sym_N -- где символы;  остальное -- дыра, сквозь неё живая сцена.
//   Символы (cyber_psy_glyphs.dmi) -- это маска: красит их сам снимок, поэтому в них ещё угадывается комната.
//   Вся анимация -- у клиента, сервер задаёт её один раз. Раскадровка размечена от 0 до 36, в настоящее время её
//   переводит at(): skip -- сколько пропустить с начала, pace -- во сколько раз быстрее.
//   У ИИ и энграммы глаз нет, им -- короткий переход со шторками.
// ---------------------------------------------------------------------------
#define CYBER_PSY_ICON       'mods/cyberdeck/icons/cyber_psy.dmi'           // 304x240, полразмера экрана 19x15
#define CYBER_PSY_GLYPHS     'mods/cyberdeck/icons/cyber_psy_glyphs.dmi'    // четыре четверти по 304x240, клетка символа 8x8
#define CYBER_PSY_W          304
#define CYBER_PSY_H          240
#define CYBER_PSY_FRAMES     32
#define CYBER_PSY_REACH      160     // сдвиг при полном красном или зелёном, в пикселях
#define CYBER_PSY_END        36
#define CYBER_PSY_IN         0.90    // вход: 3,2 с
#define CYBER_PSY_OUT        0.66    // выход: 2,2 с
#define CYBER_PSY_OUT_HARD   0.50    // выбросило: 1,7 с
#define CYBER_PSY_OUT_SKIP   3       // на выходе раскачиваться некогда
#define CYBER_LOAD_QUICK     10

/// Статический шум: 4 кадра случайных серых точек, тайлится на весь экран.
/proc/cyber_static_icon()
	var/global/icon/cached
	if (cached)
		return cached
	var/icon/I = new
	for (var/f = 1 to 4)
		var/icon/F = cyber_blank_icon(32)
		for (var/n = 1 to 260)
			var/v = rand(90, 255)
			F.DrawBox(rgb(v, v, v, rand(60, 200)), rand(1, 32), rand(1, 32))
		I.Insert(F, "static", frame = f, delay = 1)
	cached = I
	return cached


// ---------------------------------------------------------------------------
// Плоскости. На экран попадают старая картинка, подложка символов и сами символы, остальные -- заготовки для них
// ---------------------------------------------------------------------------
/// Снимок, уже сдвинутый картой.
/atom/movable/renderer/cyber_psy
	name = "Cyberspace Entry Sight"
	group = RENDER_GROUP_NONE
	plane = CYBER_PLANE_PSY
	render_target_name = "*cyber_psy"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/atom/movable/renderer/cyber_psy/flow
	name = "Cyberspace Entry Flow"
	plane = CYBER_PLANE_PSY + 1
	render_target_name = "*cyber_psy_flow"

/atom/movable/renderer/cyber_psy/mask
	name = "Cyberspace Entry Mask"
	plane = CYBER_PLANE_PSY + 2
	render_target_name = "*cyber_psy_mask"

/// Тот же снимок, но красный, зелёный и синий чуть разошлись.
/atom/movable/renderer/cyber_psy/split
	name = "Cyberspace Entry Split"
	plane = CYBER_PLANE_PSY + 3
	render_target_name = "*cyber_psy_split"

/atom/movable/renderer/cyber_psy/glyphs
	name = "Cyberspace Entry Glyphs"
	plane = CYBER_PLANE_PSY + 4
	render_target_name = "*cyber_psy_glyphs"

/atom/movable/renderer/cyber_psy/fading
	name = "Cyberspace Entry Fading Sight"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 5
	render_target_name = "*cyber_psy_fading"

/// Тёмная подложка символов; она же -- маска, по которой их вырезают.
/atom/movable/renderer/cyber_psy/cells
	name = "Cyberspace Entry Cells"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 6
	render_target_name = "*cyber_psy_cells"

/atom/movable/renderer/cyber_psy/symbols
	name = "Cyberspace Entry Symbols"
	group = RENDER_GROUP_SCREEN
	plane = CYBER_PLANE_PSY + 7
	render_target_name = "*cyber_psy_symbols"

/// Копия готовой плоскости: встаёт так же, как её собственный вывод на экран.
/obj/screen/cyber_psy_copy
	name = ""
	icon = null
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR | KEEP_TOGETHER


// ---------------------------------------------------------------------------
// Снимки: list(list(dx, dy, картинки, слой, цвет), ...)
// ---------------------------------------------------------------------------
/// Один тайл того, что человек видел: копия пола и всего, что на нём.
/mob/observer/cyberspace/proc/loading_snapshot(turf/T)
	var/list/stack = list(T)
	for (var/atom/movable/A in T)
		if (A == src || A.invisibility || !A.alpha || istype(A, /atom/movable/lighting_overlay))
			continue
		var/at = length(stack) + 1
		while (at > 2)
			var/atom/below = stack[at - 1]
			if (below.layer <= A.layer)
				break
			at--
		stack.Insert(at, A)
		if (length(stack) >= 8)
			break
	. = list()
	for (var/atom/A in stack)
		var/mutable_appearance/MA = new (A)
		MA.plane = FLOAT_PLANE
		MA.layer = FLOAT_LAYER
		MA.maptext = null
		. += MA

/// Мир, каким его видит тело.
/mob/observer/cyberspace/proc/psy_world()
	. = list()
	var/turf/C = get_turf(body) || loc
	var/list/vs = cyber_view_size(client)
	var/hx = round(vs[1] / 2)
	var/hy = round(vs[2] / 2)
	for (var/turf/T in dview(max(hx, hy), C))          // обычный view() тёмных тайлов не отдаёт
		if (abs(T.x - C.x) > hx || abs(T.y - C.y) > hy)
			continue
		var/light = T.lighting_overlay ? 0.3 + 0.7 * T.get_lumcount() : 1
		. += list(list(T.x - C.x, T.y - C.y, loading_snapshot(T), 1 - (T.y - C.y) * 0.01, list(light, 0, 0, 0, light, 0, 0, 0, light, 0, 0, 0)))

/// Сеть, какой её видит раннер: всё, что сейчас нарисовано ему одному. Снимать до teardown_view().
/mob/observer/cyberspace/proc/psy_sight()
	if (!client || web_suspended || length(loading_fx) || !has_eyes() || !isturf(loc))
		return null
	var/list/vs = cyber_view_size(client)
	var/hx = round(vs[1] / 2)          // ни тайла больше: предмет за краем экрана раздвинул бы карту
	var/hy = round(vs[2] / 2)
	var/list/ground = list()
	var/list/top = list()
	for (var/list/store in all_stores())
		for (var/key in store)
			var/image/I = store[key]
			var/turf/T = istype(I) ? get_turf(I.loc) : null
			if (!T || T.z != z || abs(T.x - x) > hx || abs(T.y - y) > hy || !I.alpha)
				continue
			var/mutable_appearance/MA = new (I)
			MA.plane = FLOAT_PLANE
			MA.layer = FLOAT_LAYER
			var/list/pile = I.layer < CYBER_LAYER_NODE ? ground : top
			if (!pile[T])
				pile[T] = list()
			pile[T] += MA
	// себя раннер видит не картинкой, а самим аватаром
	var/mutable_appearance/self = new (src)
	self.plane = FLOAT_PLANE
	self.layer = FLOAT_LAYER
	if (!top[loc])
		top[loc] = list()
	top[loc] += self
	. = list()
	for (var/turf/T in ground)
		. += list(list(T.x - x, T.y - y, ground[T], 1, null))
	for (var/turf/T in top)
		. += list(list(T.x - x, T.y - y, top[T], 2, null))


// ---------------------------------------------------------------------------
// Сам эффект
// ---------------------------------------------------------------------------
GLOBAL_LIST_EMPTY(cyber_psy_running)            // ckey -> /datum/cyber_psy

/datum/cyber_psy
	/// у кого перед глазами
	var/mob/watcher
	var/key
	var/list/fx = list()
	var/skip = 0
	var/pace = 1
	/// выбросило: быстрее и тускло-красным
	var/hard = FALSE
	/// рассыпается Сеть (выход), а не мир (вход)
	var/leaving_web = FALSE
	/// во сколько раз карты растянуты до экрана этого клиента
	var/stretch_x = 2
	var/stretch_y = 2
	var/reach = CYBER_PSY_REACH

/datum/cyber_psy/New(mob/M, list/sight, leaving_web, hard)
	..()
	watcher = M
	key = M.ckey
	src.leaving_web = leaving_web
	src.hard = hard
	pace = leaving_web ? (hard ? CYBER_PSY_OUT_HARD : CYBER_PSY_OUT) : CYBER_PSY_IN
	skip = leaving_web ? CYBER_PSY_OUT_SKIP : 0
	var/datum/cyber_psy/old = GLOB.cyber_psy_running[key]
	if (old)
		qdel(old)
	GLOB.cyber_psy_running[key] = src
	var/list/vs = cyber_view_size(M.client)
	stretch_x = vs[1] * 32 / CYBER_PSY_W
	stretch_y = vs[2] * 32 / CYBER_PSY_H
	reach = CYBER_PSY_REACH * stretch_x / 2
	for (var/path in typesof(/atom/movable/renderer/cyber_psy))
		M.AddRenderer(path)
	lay_sight(sight)
	lay_map("flow", CYBER_PLANE_PSY + 1)
	lay_map("old", CYBER_PLANE_PSY + 2)
	var/obj/screen/cyber_fx/cells = lay_map("sym", CYBER_PLANE_PSY + 6)
	cells.solid(0.008, 0.014, 0.018)
	lay_glyphs()
	set_filters()
	set_output()
	for (var/t in list(3, 12, 20, 29))
		addtimer(new Callback(src, PROC_REF(hit), t), at(t))
	QDEL_IN(src, at(CYBER_PSY_END))

/datum/cyber_psy/Destroy()
	if (GLOB.cyber_psy_running[key] == src)
		GLOB.cyber_psy_running -= key
	for (var/obj/screen/S in fx)
		if (watcher?.client)
			watcher.client.screen -= S
		qdel(S)
	fx.Cut()
	if (watcher?.client && length(watcher.path_renderer_map))
		var/atom/movable/renderer/scene = watcher.GetRenderer(/atom/movable/renderer/scene_group)
		if (scene)
			scene.filters -= "cyber_psy_flow"
		for (var/path in typesof(/atom/movable/renderer/cyber_psy))
			watcher.RemoveRenderer(path)
	watcher = null
	return ..()

/// Момент раскадровки в настоящем времени, в десятых секунды от начала.
/datum/cyber_psy/proc/at(t)
	return max(0, (t - skip) * pace)

/datum/cyber_psy/proc/add(obj/screen/F, plane, layer)
	F.plane = plane
	F.layer = layer
	fx += F
	watcher.client.screen += F
	return F

/datum/cyber_psy/proc/lay_sight(list/sight)
	var/obj/screen/cyber_fx/back = new
	if (leaving_web)
		back.solid(3 / 255, 6 / 255, 12 / 255)
	else
		back.solid(0.015, 0.02, 0.03)
	back.transform = matrix(80, 0, 0, 0, 80, 0)
	add(back, CYBER_PLANE_PSY, 0)
	for (var/list/tile in sight)
		var/obj/screen/cyber_fx/F = new
		F.icon = null
		F.screen_loc = "CENTER:[tile[1] * 32],CENTER:[tile[2] * 32]"
		F.overlays = tile[3]
		if (tile[5])
			F.color = tile[5]
		add(F, CYBER_PLANE_PSY, tile[4])

/// Растянуть кусок (col, row) на его место в экране. Держится за угол, размер и место -- только transform: к тайлу из
/// screen_loc BYOND прибавляет всю иконку, сдвиг в пикселях не учитывает и раздвигает карту, если она не влезла.
/datum/cyber_psy/proc/span_fx(obj/screen/F, sx, sy, col = 0, row = 0)
	F.screen_loc = "WEST,SOUTH"
	F.transform = matrix(sx, 0, ((col + 0.5) * sx - 0.5) * CYBER_PSY_W, 0, sy, ((row + 0.5) * sy - 0.5) * CYBER_PSY_H)

/// Одна из трёх карт: 32 кадра подряд, все три идут в ногу.
/datum/cyber_psy/proc/lay_map(state, plane)
	var/obj/screen/cyber_fx/F = new
	F.icon = CYBER_PSY_ICON
	span_fx(F, stretch_x, stretch_y)
	var/step = CYBER_PSY_END / CYBER_PSY_FRAMES
	var/first = min(round(skip / step), CYBER_PSY_FRAMES - 1)
	F.icon_state = "[state]_[first]"
	animate(F, time = at((first + 1) * step))
	for (var/n = first + 1 to CYBER_PSY_FRAMES - 1)
		animate(icon_state = "[state]_[n]", time = step * pace)
	return add(F, plane, 1)

/datum/cyber_psy/proc/lay_glyphs()
	for (var/col = 0 to 1)
		for (var/row = 0 to 1)
			var/obj/screen/cyber_fx/F = new
			F.icon = CYBER_PSY_GLYPHS
			F.icon_state = "glyphs_[col]_[row]"
			span_fx(F, stretch_x / 2, stretch_y / 2, col, row)
			add(F, CYBER_PLANE_PSY + 4, 1)

/datum/cyber_psy/proc/set_filters()
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	if (R)
		if (leaving_web)
			R.filters += filter(type = "bloom", size = 2, offset = 1, alpha = 110)     // Сеть светится, снимок тоже должен
		R.filters += filter(name = "flow", type = "displace", render_source = "*cyber_psy_flow", size = 0)
		animate(R.filters["flow"], size = reach, time = at(skip + 5), easing = SINE_EASING)
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/fading)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_mask")
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/glyphs)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_cells")
	R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy/symbols)
	if (R)
		R.filters += filter(type = "alpha", render_source = "*cyber_psy_glyphs")
	// живая сцена под снимком собирается из тех же клеток
	R = watcher.GetRenderer(/atom/movable/renderer/scene_group)
	if (R)
		R.filters += filter(name = "cyber_psy_flow", type = "displace", render_source = "*cyber_psy_flow", size = reach)

/// Матрица цвета: сколько осталось от своих красок, остальное -- пепел нужного оттенка.
/datum/cyber_psy/proc/ash(keep, gain = 1, lift = 0)
	var/list/tint = hard ? list(1.1, 0.72, 0.68) : list(0.8, 1, 0.97)
	var/list/weight = list(0.3, 0.59, 0.11)
	. = list()
	for (var/from = 1 to 3)
		for (var/to_color = 1 to 3)
			. += weight[from] * tint[to_color] * gain * (1 - keep) + (from == to_color ? keep : 0)
	for (var/to_color = 1 to 3)
		. += lift * tint[to_color]

/datum/cyber_psy/proc/copy_of(source, plane, layer)
	var/atom/movable/renderer/R = watcher.GetRenderer(/atom/movable/renderer/cyber_psy)
	var/obj/screen/cyber_psy_copy/F = new
	if (R)
		F.screen_loc = R.screen_loc
	F.render_source = source
	return add(F, plane, layer)

/datum/cyber_psy/proc/set_output()
	// красный, зелёный и синий чуть расходятся и сходятся обратно
	var/list/tints = list(
		list(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0),
		list(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
		list(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0))
	var/list/side = list(0, 5, -5)
	for (var/i = 1 to 3)
		var/obj/screen/F = copy_of("*cyber_psy", CYBER_PLANE_PSY + 3, i)
		F.blend_mode = i == 1 ? BLEND_OVERLAY : BLEND_ADD
		F.color = tints[i]
		if (!side[i])
			continue
		animate(F, transform = matrix(1, 0, side[i], 0, 1, side[i] * 0.2), time = at(20), easing = SINE_EASING)     // pixel_x у копии плоскости не действует
		animate(time = at(26) - at(20))
		animate(transform = matrix(), time = at(CYBER_PSY_END) - at(26), easing = SINE_EASING)
	// старая картинка выцветает
	var/obj/screen/fading = copy_of("*cyber_psy_split", CYBER_PLANE_PSY + 5, 1)
	fading.color = list(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	animate(fading, color = ash(0.2), time = at(20), easing = SINE_EASING)
	// символы ярче того, из чего сделаны: от клетки остаются одни штрихи
	var/obj/screen/symbols = copy_of("*cyber_psy_split", CYBER_PLANE_PSY + 7, 1)
	symbols.color = ash(0, 1.9, 0.08)

/datum/cyber_psy/proc/hit(t)
	if (QDELETED(src) || !watcher?.client)
		return
	switch (t)
		if (3)
			sound_to(watcher, cyber_tone('sound/effects/EMPulse.ogg', volume = 25, frequency = 0.4))
		if (29)
			if (!leaving_web)
				sound_to(watcher, cyber_tone('sound/effects/phasein.ogg', volume = 35, frequency = 0.6))
		else
			sound_to(watcher, cyber_tone('sound/effects/sparks1.ogg', volume = 14, frequency = 0.4))


// ---------------------------------------------------------------------------
// Вход
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// сколько длится вход на этот раз
	var/loading_time = CYBER_LOAD_QUICK
	/// объекты экрана входа: пока они есть, раннера не трогают
	var/list/loading_fx
	var/datum/cyber_psy/entry_psy

/// Есть ли глаза, перед которыми разъезжаться картинке.
/mob/observer/cyberspace/proc/has_eyes()
	return TRUE

/mob/observer/cyberspace/ai/has_eyes()
	return FALSE

/mob/observer/cyberspace/digital/has_eyes()
	return FALSE

/mob/observer/cyberspace/proc/loading_screen()
	if (!client)
		return
	end_loading(FALSE)
	if (has_eyes() && length(path_renderer_map))
		entry_psy = new (src, psy_world(), FALSE, FALSE)
		loading_fx = entry_psy.fx
		loading_time = entry_psy.at(CYBER_PSY_END)
	else
		loading_time = CYBER_LOAD_QUICK
		var/obj/screen/cyber_fx/back = new
		back.solid(0.01, 0.015, 0.02)
		back.screen_loc = "WEST,SOUTH to EAST,NORTH"
		back.layer = HUD_ABOVE_ITEM_LAYER + 2
		loading_fx = list(back)
		client.screen += back
	addtimer(new Callback(src, PROC_REF(end_loading), TRUE), loading_time)

/// finished -- вход доигран, можно смотреть; иначе убрать всё сразу.
/mob/observer/cyberspace/proc/end_loading(finished)
	if (finished && !loading_fx)
		return
	if (entry_psy)
		loading_fx = null
		if (!finished)
			QDEL_NULL(entry_psy)
		entry_psy = null                          // доиграет и уберёт себя сам
		return
	if (client)
		for (var/obj/screen/S in loading_fx)
			client.screen -= S
	QDEL_NULL_LIST(loading_fx)
	if (finished && client && !leaving)
		cyber_jack_in_fx(client)


// ---------------------------------------------------------------------------
// Выход (jack_out): раннер уже снова в теле
// ---------------------------------------------------------------------------
/// sight -- последнее, что он видел в Сети (psy_sight()); без снимка -- прежний короткий переход.
/proc/cyber_tear_out(mob/M, list/sight, hard)
	if (!M?.client)
		return
	if (!length(sight) || !length(M.path_renderer_map))
		cyber_jack_out_fx(M.client, hard)
		return
	new /datum/cyber_psy(M, sight, TRUE, hard)

#undef CYBER_PSY_ICON
#undef CYBER_PSY_GLYPHS
#undef CYBER_PSY_W
#undef CYBER_PSY_H
#undef CYBER_PSY_FRAMES
#undef CYBER_PSY_REACH
#undef CYBER_PSY_END
#undef CYBER_PSY_IN
#undef CYBER_PSY_OUT
#undef CYBER_PSY_OUT_HARD
#undef CYBER_PSY_OUT_SKIP
#undef CYBER_LOAD_QUICK


// ===========================================================================
// РАЗДЕЛ «netwizard»
// ===========================================================================
// ---------------------------------------------------------------------------
// NETWIZARD: платный антивирус. То же, что NTcleaner, но вдвое шире и вдвое быстрее, а после сброса в Сети
// остаётся волшебник. Полторы минуты он ходит по палубе и кидается огненными шарами во всё неподписанное:
// раннеров (ИИ и энграммы -- тоже), сущности, гнёзда, закладки. Инфотехник и сисоп для него свои.
//
// Лицензия покупается с ID-карты и живёт в самой копии программы: скопированный файл просит денег заново.
// ---------------------------------------------------------------------------
#define CYBER_WIZARD_PRICE   500
#define CYBER_WIZARD_LIFE    (90 SECONDS)
#define CYBER_WIZARD_STEP    8               // тиков на шаг
#define CYBER_WIZARD_SEE     18
#define CYBER_WIZARD_RANGE   8
#define CYBER_WIZARD_GAP     18
#define CYBER_WIZARD_FLIGHT  9
#define CYBER_WIZARD_RETURN  4
#define CYBER_WIZARD_BOLT    8
#define CYBER_WIZARD_BLINK   40
#define CYBER_WIZARD_MANA    4
#define CYBER_WIZARD_TIRED   26
#define CYBER_WIZARD_RITE    24
#define CYBER_WIZARD_RITE_REACH 5
#define CYBER_WIZARD_BREAK   5               // урон, который срывает ритуал
#define CYBER_WIZARD_COLOR   "#8f78ff"

/datum/computer_file/program/cyber_antivirus/netwizard
	filename = "netwizard"
	filedesc = "NetWizard"
	extended_desc = "Tired of NTcleaner? NetWizard sweeps twice as far in half the time, and he does not leave when he is done! Trial copies do nothing. License sold separately."
	size = 6
	nanomodule_path = /datum/nano_module/program/cyber_antivirus/netwizard
	/// на кого куплена эта копия
	var/licensee

/datum/nano_module/program/cyber_antivirus/netwizard
	name = "NetWizard"
	radius = CYBER_PROXY_RADIUS * 2
	warning = CYBER_PURGE_WARNING / 2

/datum/nano_module/program/cyber_antivirus/netwizard/proc/licensee()
	var/datum/computer_file/program/cyber_antivirus/netwizard/N = program
	return istype(N) ? N.licensee : null

/datum/nano_module/program/cyber_antivirus/netwizard/locked_reason()
	return licensee() ? null : "He shakes his head."

/datum/nano_module/program/cyber_antivirus/netwizard/armed(datum/cyber_purge/P)
	P.wizard = TRUE

/datum/nano_module/program/cyber_antivirus/netwizard/fill(list/data)
	data["owner"] = licensee()
	if (!data["owner"])
		data["price"] = CYBER_WIZARD_PRICE
		data["currency"] = GLOB.using_map.local_currency_name_short

/datum/nano_module/program/cyber_antivirus/netwizard/Topic(href, href_list, state)
	. = ..()
	if (. != TOPIC_NOACTION || !href_list["buy"])
		return
	message = buy(usr)
	return TOPIC_REFRESH

/// Списать деньги с карты. Возвращает, что показать в окне.
/datum/nano_module/program/cyber_antivirus/netwizard/proc/buy(mob/living/user)
	var/datum/computer_file/program/cyber_antivirus/netwizard/N = program
	if (!istype(N) || N.licensee || !istype(user))
		return null
	var/obj/item/card/id/id = user.GetIdCard()
	var/datum/money_account/account = id ? get_account(id.associated_account_number) : null
	if (!account || account.suspended)
		return "Payment declined: no account on this ID."
	if (account.security_level)
		var/pin = input(user, "Enter pin code", "NetWizard") as null|num
		if (isnull(pin) || QDELETED(src) || QDELETED(N) || N.licensee || user.incapacitated() || user.GetIdCard() != id)
			return null
		account = attempt_account_access(id.associated_account_number, pin, 2)
		if (!account)
			return "Payment declined: wrong code."
	if (account.money < CYBER_WIZARD_PRICE || !account.withdraw(CYBER_WIZARD_PRICE, "NetWizard single copy license", "NetWizard Online Store"))
		return "Payment declined: insufficient funds. He looks disappointed."
	N.licensee = id.registered_name
	var/atom/S = get_source()
	if (S)
		playsound(S, 'sound/machines/chime.ogg', 40, FALSE)
	return "Thank you, [id.registered_name]! He is awake."


// ---------------------------------------------------------------------------
// После сброса
// ---------------------------------------------------------------------------
/singleton/cyber_web/fire_purge(datum/cyber_purge/P)
	var/turf/T = (P && !QDELETED(P) && P.wizard) ? get_turf(P.source) : null
	. = ..()
	if (T)
		summon_wizard(T)

/singleton/cyber_web/proc/summon_wizard(turf/T)
	for (var/r = 0 to 3)
		for (var/turf/N in range(r, T))
			if (anomaly_turf_ok(N) && !guards[N])
				return spawn_anomaly(/datum/cyber_anomaly/wizard, N, TRUE)

/datum/cyber_anomaly/wizard
	name = "WIZARD"
	state = "ent_wizard"
	color = "#ffffff"
	desc = "He has a license."
	cry = 'sound/effects/phasein.ogg'
	wild = FALSE
	signed = TRUE
	broods = 0
	bursts = FALSE
	hp = 36
	max_hp = 36
	/// кто его последним ударил
	var/mob/observer/cyberspace/grudge
	var/next_cast = 0
	var/next_blink = 0
	/// заклинаний до передышки
	var/mana = CYBER_WIZARD_MANA
	var/last_spell
	/// сколько раз уже делился на отражения
	var/splits = 0
	var/list/mirrors = list()
	/// метка текущего ритуала и сколько урона он за него получил
	var/rite_id = 0
	var/rite_hurt = 0

/datum/cyber_anomaly/wizard/settled()
	expire = world.time + CYBER_WIZARD_LIFE
	next_cast = world.time + 1 SECOND
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z != spot.z || get_dist(R, spot) > CYBER_WIZARD_SEE)
			continue
		R.cyber_ring(spot, CYBER_WIZARD_COLOR, 9, 12)
		R.cyber_title("NETWIZARD", R.sysop_rights() ? "GOOD EVENING, COLLEAGUE" : "LICENSE, PLEASE", CYBER_WIZARD_COLOR, 26)
		sound_to(R, sound(cry, volume = 45))
	addtimer(new Callback(src, PROC_REF(conjure)), CYBER_WIZARD_STEP)

/datum/cyber_anomaly/wizard/Destroy()
	for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors.Copy())
		M.owner = null
		if (!M.dead)
			M.vanish()
	mirrors.Cut()
	grudge = null
	return ..()

/// Общий такт только следит за сроком и клеткой: живёт он быстрее.
/datum/cyber_anomaly/wizard/tick()
	on_hold()

/datum/cyber_anomaly/wizard/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/wizard/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/wizard/provoke(mob/observer/cyberspace/R, called = FALSE)
	if (istype(R) && fair_game(R))
		grudge = R

/// Сброс и инфотехник ему не вредят.
/datum/cyber_anomaly/wizard/hurt(amount, mob/observer/cyberspace/source)
	if (dead || !source || source.sysop_rights())
		return
	var/before = hp
	. = ..()
	if (dead)
		return
	if (winding)                                 // мелкие удары ритуал срывают вместе
		rite_hurt += before - hp
		if (rite_hurt >= CYBER_WIZARD_BREAK)
			stagger(20)
	for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors)
		M.redraw()

/datum/cyber_anomaly/wizard/graze(amount, mob/observer/cyberspace/source)
	if (!source || source.sysop_rights())
		return
	return ..()

/datum/cyber_anomaly/wizard/stagger(time)
	state = initial(state)
	return ..()

/datum/cyber_anomaly/wizard/proc/fair_game(mob/observer/cyberspace/R)
	return !QDELETED(R) && !R.leaving && R.client && R.deck && !R.web_suspended && !length(R.loading_fx) && !R.sysop_rights() && isturf(R.loc)

/// Где сейчас цель; null -- её нет или она ему не враг.
/datum/cyber_anomaly/wizard/proc/spot_of(datum/D)
	if (QDELETED(D))
		return null
	var/mob/observer/cyberspace/R = D
	if (istype(R))
		return fair_game(R) ? get_turf(R) : null
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		return (A.dead || A.signed) ? null : A.spot
	var/datum/cyber_nest/N = D
	if (istype(N))
		return get_turf(N.host)
	var/datum/cyber_ward/W = D
	if (istype(W))
		return (istype(W.deck, /obj/item/organ/internal/augment/active/cyberdeck/sysop) || W.deck?.chair_deck()) ? null : W.spot

/datum/cyber_anomaly/wizard/proc/choose(singleton/cyber_web/web)
	var/turf/G = spot_of(grudge)
	if (G && G.z == spot.z && get_dist(spot, G) <= CYBER_WIZARD_SEE)
		return grudge
	var/best = CYBER_WIZARD_SEE + 1
	for (var/datum/D in web.runners + web.anomalies + web.nests + web.wards)
		var/turf/T = spot_of(D)
		if (!T || T.z != spot.z)
			continue
		var/d = get_dist(spot, T)
		if (d < best)
			best = d
			. = D

/datum/cyber_anomaly/wizard/proc/conjure()
	if (QDELETED(src) || dead || !spot)
		return
	addtimer(new Callback(src, PROC_REF(conjure)), CYBER_WIZARD_STEP)
	if (caged_until > world.time || winding || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/D = choose(web)
	if (!D)
		mana = CYBER_WIZARD_MANA
		if (prob(50))
			wander(web)
		return
	var/turf/T = spot_of(D)
	var/d = get_dist(spot, T)
	if (ismob(D))
		duel(web, D, T, d)
		return
	// по сущностям, гнёздам и закладкам -- без изысков
	if (d <= CYBER_WIZARD_RANGE && world.time >= next_cast)
		next_cast = world.time + CYBER_WIZARD_GAP
		throw_ball(D, 1)
	else if (d > 3)
		sidle(web, get_dir(spot, T))


// ---------------------------------------------------------------------------
// Поединок с раннером. Каждое заклинание видно заранее, у каждого есть ответ:
//   шар        -- рвётся на тайл вокруг места, где цель стояла: уйти. Отбитый летит обратно;
//   молния     -- по прямой через цель; раненый бьёт тремя. Лёд держит, отбить можно;
//   ритуал     -- только раненый: горит всё вокруг, кроме тайлов вплотную к нему и тени за льдом. Урон срывает;
//   скачок     -- подошли вплотную или спрятались от него. Вплотную оставляет под собой огонь;
//   отражения  -- на двух третях и на трети прочности. Отражение держит посох в другой руке, его шары холостые,
//                 а ударишь -- вспыхнет.
// После CYBER_WIZARD_MANA заклинаний выдыхается и стоит: тогда его и бить.
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/wizard/proc/duel(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	var/wounded = hp <= max_hp / 2
	if (splits < 2 && hp <= max_hp * (splits ? 0.33 : 0.66))
		splits++
		multiply(web, T)
		return
	if (!web.clear_shot(spot, T))
		if (world.time < next_blink || !blink(web, T))
			sidle(web, get_dir(spot, T))
		return
	if (mana <= 0 && world.time >= next_cast)
		mana = CYBER_WIZARD_MANA
		next_cast = world.time + CYBER_WIZARD_TIRED + 6
		next_blink = world.time + CYBER_WIZARD_TIRED + 6
		for (var/mob/observer/cyberspace/V in R.onlookers(spot))
			sound_to(V, cyber_tone('sound/weapons/smg_empty_alarm.ogg', volume = 25, frequency = 0.5))
		stagger(CYBER_WIZARD_TIRED)
		return
	if (d <= 2 && world.time >= next_blink)
		var/turf/old = spot
		if (blink(web, T))
			kindle(old, 9)
			return
	if (d > CYBER_WIZARD_RANGE || world.time < next_cast)
		if (d > 4)
			sidle(web, get_dir(spot, T))
		else if (prob(45))
			sidle(web, turn(get_dir(spot, T), pick(90, -90)))
		return
	mana--
	next_cast = world.time + (wounded ? 12 : CYBER_WIZARD_GAP)
	var/list/spells = list("ball", "bolt")
	if (wounded && last_spell != "rite" && d <= CYBER_WIZARD_RITE_REACH)
		spells += "rite"
	last_spell = pick(spells)
	switch (last_spell)
		if ("ball")
			throw_ball(R, wounded ? 3 : 1)
		if ("bolt")
			aim_bolt(web, R, T, wounded)
		if ("rite")
			begin_rite(web, R)

/// Свободный тайл рядом с местом T, откуда его видно.
/datum/cyber_anomaly/wizard/proc/blink_spot(singleton/cyber_web/web, turf/T, list/taken)
	var/list/around = list()
	for (var/turf/N in range(5, T))
		if (get_dist(N, T) >= 3)
			around += N
	for (var/i = 1 to 40)
		if (!length(around))
			return null
		var/turf/N = pick_n_take(around)
		if (!(N in taken) && web.anomaly_turf_ok(N) && !web.guards[N] && !web.ice_level(N) && !web.gate_shut(N) && web.clear_shot(N, T))
			return N

/// Скачок. Отражения прыгают вместе с ним: кто где -- смотри заново.
/datum/cyber_anomaly/wizard/proc/blink(singleton/cyber_web/web, turf/T)
	next_blink = world.time + CYBER_WIZARD_BLINK
	var/list/taken = list()
	for (var/datum/cyber_anomaly/wizard/W in list(src) + mirrors)
		if (W.dead || W.caged_until > world.time)
			continue
		var/turf/N = blink_spot(web, T, taken)
		if (!N)
			continue
		taken += N
		for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
			V.cyber_ring(W.spot, CYBER_WIZARD_COLOR, 2, 5)
			V.cyber_ring(N, "#ffffff", 3, 6)
			if (W == src && V.z == N.z && get_dist(V, N) <= 12)
				sound_to(V, cyber_tone(cry, volume = 30, frequency = 1.5))
		W.hop_to(web, N, 1)
		if (W == src)
			. = TRUE

/datum/cyber_anomaly/wizard/proc/multiply(singleton/cyber_web/web, turf/T)
	for (var/i = length(mirrors) to splits)
		var/turf/N = blink_spot(web, T, list())
		if (!N)
			break
		var/datum/cyber_anomaly/wizard/mirror/M = web.spawn_anomaly(/datum/cyber_anomaly/wizard/mirror, N, TRUE)
		if (!M)
			continue
		M.owner = src
		M.expire = expire
		mirrors += M
		M.redraw()
	blink(web, T)
	next_cast = max(next_cast, world.time + 10)

/// count шаров подряд, каждый туда, где цель стоит в этот миг.
/datum/cyber_anomaly/wizard/proc/throw_ball(datum/D, count)
	if (QDELETED(src) || dead || !spot || caged_until > world.time || staggered_until > world.time)
		return
	var/turf/T = spot_of(D)
	if (!T || T.z != spot.z)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(spot, T, CYBER_WIZARD_FLIGHT)
		for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors)
			if (!M.dead && M.spot)
				R.fireball_fx(M.spot, T, CYBER_WIZARD_FLIGHT)
	kindle(T, CYBER_WIZARD_FLIGHT, D)
	if (count > 1)
		addtimer(new Callback(src, PROC_REF(throw_ball), D, count - 1), 6)

/// Через time здесь рванёт.
/datum/cyber_anomaly/wizard/proc/kindle(turf/T, time, datum/D)
	var/list/around = list()
	for (var/turf/N in range(1, T))
		around += N
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z == T.z && get_dist(R, T) <= 12)
			R.tile_warning(around, "#ff9030", time)
	addtimer(new Callback(src, PROC_REF(land), D, T), time)

/datum/cyber_anomaly/wizard/proc/land(datum/D, turf/T)
	if (QDELETED(src) || !T)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z != T.z || get_dist(R, T) > 12)
			continue
		R.cyber_ring(T, "#ff9030", 4, 6)
		R.ice_shards(T, 7, 26, "#ffb040")
		sound_to(R, sound('sound/effects/bamf.ogg', volume = 30))
	var/turf/now = spot_of(D)
	if (now && !ismob(D) && now.z == T.z && get_dist(now, T) <= 1)
		var/datum/cyber_anomaly/A = D
		var/datum/cyber_nest/N = D
		var/datum/cyber_ward/W = D
		if (istype(A))
			A.hurt(9)
		else if (istype(N))
			N.cure()
		else if (istype(W))
			W.collapse("BURNED")
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!fair_game(R) || R.z != T.z || get_dist(R, T) > 1)
			continue
		var/answer = R.deflects(spot)
		if (answer)
			if (answer == "parry")
				throw_back(web, R)
			continue
		var/direct = R.loc == T
		R.stun_to(world.time + (direct ? 3 : 1))
		R.defense_burn(direct ? 20 : 10, direct ? 4 : 1, "FIREBALL", 0)

/// Отбитый шар летит в волшебника.
/datum/cyber_anomaly/wizard/proc/throw_back(singleton/cyber_web/web, mob/observer/cyberspace/by)
	if (dead || !spot)
		return
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(by.loc, spot, CYBER_WIZARD_RETURN)
	addtimer(new Callback(src, PROC_REF(hurt), 9, by), CYBER_WIZARD_RETURN)

/datum/cyber_anomaly/wizard/proc/aim_bolt(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, triple)
	var/list/goals = list(T)
	if (triple)
		var/sx = clamp(T.x - spot.x, -1, 1)
		var/sy = clamp(T.y - spot.y, -1, 1)
		goals += locate(T.x - sy * 2, T.y + sx * 2, T.z)
		goals += locate(T.x + sy * 2, T.y - sx * 2, T.z)
	var/list/lines = list()
	for (var/turf/G in goals)
		var/list/line = web.ray(spot, G, CYBER_WIZARD_RANGE + 1)
		if (!length(line))
			continue
		lines += list(line)
		R.line_warning(line, "#9ad0ff", CYBER_WIZARD_BOLT)
	sound_to(R, sound('sound/effects/sparks2.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(discharge), R, lines), CYBER_WIZARD_BOLT)

/datum/cyber_anomaly/wizard/proc/discharge(mob/observer/cyberspace/R, list/lines)
	if (QDELETED(src) || dead || !spot || QDELETED(R) || caged_until > world.time || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/struck = list()
	for (var/list/line in lines)
		var/turf/last = line[length(line)]
		for (var/side in list(-3, 0, 3))
			R.shot_fx(spot, last, side ? "#9ad0ff" : "#ffffff", 2, side, 2)
		for (var/mob/observer/cyberspace/V in web.runners)
			if (fair_game(V) && (V.loc in line))
				struck |= V
	for (var/mob/observer/cyberspace/V in R.onlookers(spot))
		sound_to(V, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
	for (var/mob/observer/cyberspace/V in struck)
		var/answer = V.deflects(spot)
		if (answer == "parry")
			V.shot_fx(V.loc, spot, "#ffffff", 2, 0, 2)
			hurt(6, V)
			if (dead || QDELETED(src))
				return
			stagger(14)
		if (answer)
			continue
		V.spark_fx(V.loc, "#9ad0ff", 2)
		V.stun_to(world.time + 4)
		V.defense_burn(15, 3, "LIGHTNING", 0)

/datum/cyber_anomaly/wizard/proc/begin_rite(singleton/cyber_web/web, mob/observer/cyberspace/R)
	winding = TRUE
	rite_hurt = 0
	rite_id++
	state = "ent_wizard_cast"
	redraw()
	var/list/tiles = list()
	for (var/turf/N in range(CYBER_WIZARD_RITE_REACH, spot))
		if (get_dist(N, spot) >= 2 && !web.ice_level(N) && web.clear_shot(spot, N))
			tiles += N
	for (var/mob/observer/cyberspace/V in R.onlookers(spot))
		V.tile_warning(tiles, CYBER_WIZARD_COLOR, CYBER_WIZARD_RITE)
		V.cyber_ring(spot, CYBER_WIZARD_COLOR, 11, CYBER_WIZARD_RITE)
		sound_to(V, cyber_tone('sound/effects/EMPulse.ogg', volume = 25, frequency = 0.6))
	addtimer(new Callback(src, PROC_REF(finish_rite), tiles, rite_id), CYBER_WIZARD_RITE)

/datum/cyber_anomaly/wizard/proc/finish_rite(list/tiles, id)
	if (QDELETED(src) || dead || !spot || !winding || id != rite_id)
		return
	winding = FALSE
	state = initial(state)
	redraw()
	if (caged_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z != spot.z || get_dist(V, spot) > 14)
			continue
		V.cyber_ring(spot, "#ffffff", 8, 5)
		V.cyber_ring(spot, CYBER_WIZARD_COLOR, 12, 8)
		V.cyber_shake(3, 5)
		sound_to(V, cyber_tone('sound/effects/bamf.ogg', volume = 40, frequency = 0.6))
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (!A.dead && !A.signed && (A.spot in tiles))
			A.hurt(9)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())
		if (fair_game(V) && (V.loc in tiles) && !V.deflects(spot))
			V.stun_to(world.time + 6)
			V.defense_burn(26, 5, "LICENSE AGREEMENT", 0)


// ---------------------------------------------------------------------------
// Отражение: само ничего не решает, только стоит, прыгает и обманывает
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/wizard/mirror
	state = "ent_wizard_m"
	hp = 1
	max_hp = 1
	var/datum/cyber_anomaly/wizard/owner

/datum/cyber_anomaly/wizard/mirror/Destroy()
	if (owner)
		owner.mirrors -= src
	owner = null
	return ..()

/datum/cyber_anomaly/wizard/mirror/settled()
	return

/datum/cyber_anomaly/wizard/mirror/shown_hp()
	return owner ? owner.shown_hp() : ..()

/datum/cyber_anomaly/wizard/mirror/provoke(mob/observer/cyberspace/R, called = FALSE)
	owner?.provoke(R)

/datum/cyber_anomaly/wizard/mirror/stagger(time)
	return

/datum/cyber_anomaly/wizard/mirror/hurt(amount, mob/observer/cyberspace/source)
	if (dead || !source || source.sysop_rights())
		return
	provoke(source)
	owner?.kindle(spot, 7)
	vanish()

/datum/cyber_anomaly/wizard/mirror/graze(amount, mob/observer/cyberspace/source)
	hurt(amount, source)

/mob/observer/cyberspace/proc/fireball_fx(turf/from, turf/goal, time)
	if (!client || leaving || web_suspended || from.z != z || get_dist(src, from) > 16)
		return
	var/image/I = image(CYBER_ICON, from, "fireball")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.3
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.5, 0, 0, 0, 0.5, 0)
	client.images += I
	animate(I, pixel_x = (goal.x - from.x) * 32, pixel_y = (goal.y - from.y) * 32, transform = matrix(1.4, 0, 0, 0, 1.4, 0), time = time)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), time + 1)

#undef CYBER_WIZARD_PRICE
#undef CYBER_WIZARD_LIFE
#undef CYBER_WIZARD_STEP
#undef CYBER_WIZARD_SEE
#undef CYBER_WIZARD_RANGE
#undef CYBER_WIZARD_GAP
#undef CYBER_WIZARD_FLIGHT
#undef CYBER_WIZARD_RETURN
#undef CYBER_WIZARD_BOLT
#undef CYBER_WIZARD_BLINK
#undef CYBER_WIZARD_MANA
#undef CYBER_WIZARD_TIRED
#undef CYBER_WIZARD_RITE
#undef CYBER_WIZARD_RITE_REACH
#undef CYBER_WIZARD_BREAK
#undef CYBER_WIZARD_COLOR


// ===========================================================================
// РАЗДЕЛ «ai_orders»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРИКАЗЫ ЯДРУ. Вторая узда на ИИ, кроме оков: рычаг глав на расстоянии. Программа NTOS "corectl", нужна
// карта главы отдела.
//   SILENCE   одна подпись: ИИ вышибает из Сети;
//   MOVE      одна подпись: другой отсек для оков, пока они целы;
//   SCUTTLE   две подписи разных глав за минуту: ядро выгорает изнутри.
//
// Приказ не действует мгновенно. Это КУРЬЕР: он выходит из компьютера и идёт к ядру по Сети, сквозь лёд,
// тайл за тайлом. Поэтому приказ можно остановить:
//   * убить курьера. Сам ИИ не может (рука проходит насквозь), зато может раннер или энграмма;
//   * накрыть его антивирусом или затмением на пути («wards»);
//   * заранее вынуть из ядра запал. Он сидит под кожухом оков (шаг 3 разборки и дальше), руку возьмёт
//     датчик, если его не закоротили. SCUTTLE в пустое гнездо не делает ничего.
// Главам не сообщают, дошло ли. ИИ знает только, что за ним что-то послали.
// ---------------------------------------------------------------------------
#define CYBER_ORDER_COLOR    "#ffd9a0"
#define CYBER_ORDER_DELAY    (20 SECONDS)
#define CYBER_ORDER_LIFE     (6 MINUTES)
#define CYBER_ORDER_PACE     2               // тайлов за такт сущностей (2 с)
#define CYBER_ORDER_HOP      (10 SECONDS)    // переход на другую палубу
#define CYBER_ORDER_COOLDOWN (4 MINUTES)
#define CYBER_SIGN_TIME      (60 SECONDS)
#define CYBER_SILENCE_TIME   (90 SECONDS)
#define CYBER_FUSE_TIME      (5 SECONDS)
#define CYBER_FUSE_SENSOR    3               // тот же шаг, что в «ai_cage»

/singleton/cyber_web
	/// "\ref ядра" -> list(кто подписал SCUTTLE, до какого времени подпись годна)
	var/list/scuttle_signs = list()
	/// "\ref ядра" -> когда линия освободится
	var/list/order_lines = list()
	/// "\ref ядра" -> что и когда отправляли, для окна
	var/list/order_log = list()

/singleton/cyber_web/proc/send_order(kind, mob/living/silicon/ai/A, turf/from, area/cage)
	var/key = "\ref[A]"
	order_lines[key] = world.time + CYBER_ORDER_COOLDOWN
	LAZYINITLIST(order_log[key])
	order_log[key] += "[stationtime2text()]  [uppertext(kind)]"
	A.cyber_tell("Something has been sent for you.")
	addtimer(new Callback(src, PROC_REF(launch_order), kind, A, from, cage), CYBER_ORDER_DELAY)

/singleton/cyber_web/proc/launch_order(kind, mob/living/silicon/ai/A, turf/from, area/cage)
	if (QDELETED(A) || A.stat == DEAD)
		return
	var/datum/cyber_anomaly/order/C = new
	C.kind = kind
	C.goal = A
	C.cage = cage
	C.spot = from
	C.expire = world.time + CYBER_ORDER_LIFE
	anomalies += C
	for (var/mob/observer/cyberspace/R in runners)
		R.cyber_ring(from, CYBER_ORDER_COLOR, 6, 10)
		R.refresh_view(TRUE)

/mob/living/silicon/ai/proc/cyber_tell(text)
	if (cyber_avatar && !cyber_avatar.leaving)
		cyber_avatar.console_print(text, CYBER_ORDER_COLOR)
		sound_to(cyber_avatar, sound('sound/machines/quiet_double_beep.ogg', volume = 40))
	else
		to_chat(src, "<span style='color: [CYBER_ORDER_COLOR]; font-family: monospace;'>[text]</span>")


// ---------------------------------------------------------------------------
// Курьер
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/order
	name = "ORDER"
	state = "ent_order"
	color = CYBER_ORDER_COLOR
	desc = "It is addressed to somebody else."
	cry = 'sound/machines/triple_beep.ogg'
	wild = FALSE
	broods = 0
	hp = 14
	max_hp = 14
	var/kind
	var/mob/living/silicon/ai/goal
	var/area/cage
	var/hop_at = 0

/datum/cyber_anomaly/order/Destroy()
	goal = null
	cage = null
	return ..()

/datum/cyber_anomaly/order/tick()
	if (!dead && (QDELETED(goal) || goal.stat == DEAD))
		vanish()
		return
	if (on_hold() || !isturf(goal.loc))        // ядро унесли: ждёт
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = goal.loc
	if (T.z != spot.z)
		change_deck(web, T)
		return
	for (var/i = 1 to CYBER_ORDER_PACE)
		if (get_dist(spot, T) <= 1)
			break
		var/turf/N = get_step_towards(spot, T)
		if (!N || web.in_dark(N))
			return
		hop_to(web, N, 10)
	if (get_dist(spot, T) <= 1)
		deliver()

/datum/cyber_anomaly/order/proc/change_deck(singleton/cyber_web/web, turf/T)
	if (!hop_at)
		hop_at = world.time + CYBER_ORDER_HOP
		return
	if (world.time < hop_at)
		return
	var/turf/N = locate(spot.x, spot.y, T.z)
	if (!N || web.in_dark(N))
		return
	hop_at = 0
	spot = N
	redraw()

// Он никого не трогает и ни от кого не отбивается
/datum/cyber_anomaly/order/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/order/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/order
	bursts = FALSE

/datum/cyber_anomaly/order/provoke(mob/observer/cyberspace/R, called = FALSE)
	return

/// Адресату он не по руке.
/datum/cyber_anomaly/order/hurt(amount, mob/observer/cyberspace/source)
	if (istype(source, /mob/observer/cyberspace/ai))
		source.console_print("Your hand goes through it.", color)
		return
	return ..()

/datum/cyber_anomaly/order/graze(amount, mob/observer/cyberspace/source)
	if (!istype(source, /mob/observer/cyberspace/ai))
		return ..()

/datum/cyber_anomaly/order/proc/deliver()
	var/mob/living/silicon/ai/A = goal
	switch (kind)
		if ("silence")
			if (A.cyber_avatar)
				A.cyber_avatar.jack_out(CYBER_EXIT_FORCED, "SILENCE, BY ORDER.")
			A.cyber_reboot_until = max(A.cyber_reboot_until, world.time + CYBER_SILENCE_TIME)
		if ("move")
			var/datum/cyber_leash/L = A.cyber_leash
			if (L && !L.broken && cage)
				var/stage = L.stage                // кожух от приказа обратно не прирастёт
				A.cyber_shackle(cage)
				A.cyber_leash.stage = stage
		if ("scuttle")
			A.cyber_scuttle()
	cyber_log("(order) [kind] was delivered to the AI core.", null, A)
	vanish()


// ---------------------------------------------------------------------------
// Запал
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/cyber_fuse = TRUE
	var/cyber_burning = FALSE

/// Снят ли кожух, под которым сидит запал.
/mob/living/silicon/ai/proc/cyber_fuse_open()
	return !cyber_leash || cyber_leash.broken || cyber_leash.stage >= CYBER_FUSE_SENSOR

/mob/living/silicon/ai/proc/cyber_fuse_guarded()
	return cyber_leash && !cyber_leash.broken && cyber_leash.stage == CYBER_FUSE_SENSOR

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (cyber_native && distance <= 1 && cyber_fuse_open())
		to_chat(user, cyber_fuse ? SPAN_WARNING("A red cartridge sits deep in the frame.") : SPAN_NOTICE("There is an empty well deep in the frame, the size of a fist."))

/mob/living/silicon/ai/attack_hand(mob/living/user)
	if (!cyber_native || !cyber_fuse || !istype(user) || user.a_intent != I_HELP || !cyber_fuse_open())
		return ..()
	if (cyber_fuse_guarded())
		cyber_leash_bite(null, user)
		return
	user.visible_message(SPAN_WARNING("\The [user] reaches deep into \the [src]."), SPAN_NOTICE("You reach for the cartridge."))
	if (!do_after(user, CYBER_FUSE_TIME, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !cyber_fuse || !user.Adjacent(src))
		return
	cyber_fuse = FALSE
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The cartridge comes out. It is heavier than it looks."))
	user.put_in_hands(new /obj/item/cyber_fuse(get_turf(user)))
	cyber_log("pulled the scuttle fuse out of the AI core.", user, src)

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!cyber_native || !istype(tool, /obj/item/cyber_fuse))
		return ..()
	if (!cyber_fuse_open())
		to_chat(user, SPAN_WARNING("There is nowhere to put it."))
		return TRUE
	if (cyber_fuse)
		to_chat(user, SPAN_WARNING("The well is taken."))
		return TRUE
	if (cyber_fuse_guarded())
		cyber_leash_bite(tool, user)
		return TRUE
	if (!do_after(user, CYBER_FUSE_TIME, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || cyber_fuse || !user.use_sanity_check(src, tool) || !user.unEquip(tool))
		return TRUE
	qdel(tool)
	cyber_fuse = TRUE
	playsound(src, 'sound/machines/BoltsDown.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE("The cartridge slides home."))
	cyber_log("put a scuttle fuse into the AI core.", user, src)
	return TRUE

/obj/item/cyber_fuse
	name = "red cartridge"
	desc = "Thermite, mostly. DO NOT REMOVE, it says, in four languages."
	icon = CYBER_ITEM_ICON
	icon_state = "fuse"
	w_class = ITEM_SIZE_NORMAL
	force = 6
	origin_tech = list(TECH_COMBAT = 3, TECH_ENGINEERING = 3)

/datum/design/item/cyber_fuse
	name = "AI core scuttling charge"
	id = "cyber_fuse"
	req_tech = list(TECH_COMBAT = 3, TECH_ENGINEERING = 3, TECH_DATA = 3)
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_ALUMINIUM = 4000, MATERIAL_GLASS = 500)
	build_path = /obj/item/cyber_fuse

/mob/living/silicon/ai/proc/cyber_scuttle()
	if (cyber_burning)
		return
	if (!cyber_fuse)
		visible_message(SPAN_WARNING("Something clicks inside \the [src]. Nothing follows."))
		playsound(src, 'sound/machines/click.ogg', 60, FALSE)
		return
	cyber_burning = TRUE
	visible_message(SPAN_DANGER("Something ignites deep inside \the [src]. The frame starts to glow!"))
	cyber_tell("IT IS WARM.")
	for (var/i = 0 to 4)
		addtimer(new Callback(src, PROC_REF(cyber_simmer), i), i * 12 + 1)
	addtimer(new Callback(src, PROC_REF(cyber_burn_out)), 6 SECONDS)

/mob/living/silicon/ai/proc/cyber_simmer(i)
	playsound(src, 'sound/items/Welder2.ogg', 50 + i * 10, FALSE)
	cyber_sparks(src, 2 + i)
	set_light(2 + i, 1, "#ff7020")
	if (cyber_avatar)
		cyber_avatar.cyber_shake(3 + i, 8)
		cyber_avatar.lens_kick(1.5 + i * 0.3, 8)

/mob/living/silicon/ai/proc/cyber_burn_out()
	cyber_burning = FALSE
	set_light(0)
	if (!cyber_fuse || stat == DEAD)       // успели выдернуть
		return
	cyber_fuse = FALSE
	var/turf/T = get_turf(src)
	cyber_log("The AI core was scuttled.", null, src)
	death()
	if (T)
		explosion(T, 3, EX_ACT_LIGHT)


// ---------------------------------------------------------------------------
// Программа
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_corectl
	filename = "corectl"
	filedesc = "Core Contingency"
	extended_desc = "Standing orders for a synthetic mind that has stopped being an asset. Department heads only."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "locked"
	size = 4
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	required_access = access_heads
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_corectl
	category = PROG_COMMAND

/datum/nano_module/program/cyber_corectl
	name = "Core Contingency"
	var/message

/datum/nano_module/program/cyber_corectl/proc/cores()
	. = list()
	for (var/mob/living/silicon/ai/A in ai_list)
		if (A.cyber_native && A.stat != DEAD)
			. += A

/datum/nano_module/program/cyber_corectl/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/rows = list()
	for (var/mob/living/silicon/ai/A in cores())
		var/key = "\ref[A]"
		var/datum/cyber_leash/L = A.cyber_leash
		var/held = L && !L.broken
		var/list/sign = web.scuttle_signs[key]
		var/list/log = web.order_log[key]
		var/wait = (web.order_lines[key] || 0) - world.time
		rows += list(list(
			"ref" = key,
			"name" = A.real_name,
			"cage" = held ? L.area.name : null,
			"wait" = wait > 0 ? cyber_clock(wait) : null,
			"signed" = (sign && sign[2] > world.time) ? sign[1] : null,
			"log" = log ? log : list()
		))
	data["cores"] = rows
	data["message"] = message
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_corectl.tmpl", name, 460, 420, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/// Подпись -- карта главы на том, кто нажимает.
/datum/nano_module/program/cyber_corectl/proc/signature(mob/user)
	var/obj/item/card/id/id = user.GetIdCard()
	return (id && (access_heads in id.access)) ? id : null

/datum/nano_module/program/cyber_corectl/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	var/kind = href_list["order"]
	if (!kind)
		return TOPIC_NOACTION
	message = give(usr, kind, locate(href_list["core"]) in cores())
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_corectl/proc/give(mob/user, kind, mob/living/silicon/ai/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!A)
		return "No such core."
	var/obj/item/card/id/id = signature(user)
	if (!id)
		return "Signature rejected."
	var/key = "\ref[A]"
	var/area/cage
	if (kind == "move")
		if (!A.cyber_leash || A.cyber_leash.broken)
			return "The shackle module does not answer."
		cage = cyber_pick_cage(user, A)
		if (!cage || QDELETED(src) || QDELETED(A) || user.incapacitated() || signature(user) != id)
			return null
	else if (!(kind in list("silence", "scuttle")))
		return null
	var/turf/from = get_turf(nano_host())
	if (!from || !web.ntnet_on(from.z) || web.in_dark(from))
		return "NO CARRIER."
	if (web.order_lines[key] > world.time)
		return "The line is busy."
	if (kind == "scuttle")
		var/list/sign = web.scuttle_signs[key]
		if (!sign || sign[2] < world.time)
			web.scuttle_signs[key] = list(id.registered_name, world.time + CYBER_SIGN_TIME)
			cyber_log("signed SCUTTLE for the AI core (first signature).", user, from)
			return "Signed: [id.registered_name]. Another head has [CYBER_SIGN_TIME / 10] seconds."
		if (sign[1] == id.registered_name)
			return "It takes two."
		web.scuttle_signs -= key
	web.send_order(kind, A, from, cage)
	cyber_log("sent an order to the AI core: [kind][cage ? " to [cage.name]" : ""].", user, from)
	return "Sent."

#undef CYBER_ORDER_COLOR
#undef CYBER_ORDER_DELAY
#undef CYBER_ORDER_LIFE
#undef CYBER_ORDER_PACE
#undef CYBER_ORDER_HOP
#undef CYBER_ORDER_COOLDOWN
#undef CYBER_SIGN_TIME
#undef CYBER_SILENCE_TIME
#undef CYBER_FUSE_TIME
#undef CYBER_FUSE_SENSOR


// ===========================================================================
// РАЗДЕЛ «admin_panel»
// ===========================================================================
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


// ===========================================================================
// РАЗДЕЛ «desk»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВЗЛОМ С ТЕРМИНАЛА. Ни деки, ни нейропорта, ни погружения: любой человек, который умеет обращаться с компьютером,
// открывает терминал NTOS и набирает "rsh". Дальше терминал -- сырая оболочка сети, пока не набрать "exit".
//
//   ping                     отозваться всей технике отсека; с двери слышно обе стороны;
//   scan                     список того, что отозвалось;
//   breach <NID>             подобрать пароль к APC, консоли или КПК; удачно -- его зона твоя (APC: отсек, консоль: радиус);
//   use <NID> [действие]     управлять устройством в своей зоне; без действия -- список;
//   jump <NID> | home        говорить с сетью от имени устройства, которое уже держишь;
//   say, stop                речь через интерком, конец просмотра камеры или прослушки;
//   status, clear, exit.
//
// Кода, протоколов, бэкдоров, имплантов и всего, что живёт в Сети, здесь нет и не будет: это дело раннера.
// Подбор долгий и ненадёжный, и то и другое решает навык компьютеров. Двери отделов (MUTEX) с терминала не открыть:
// чужой отдел ломают с компьютера, который стоит внутри него.
//
// С раннером это складывается: файрвол и прокси общие, один пробил -- другой пользуется.
//
// ОТВЕТ СЕТИ. Шум копит заметность. На 60 компьютер искрит, пищит и попадает в журнал IDS, на 100 его выключают, а адрес
// закрывают на CYBER_RSH_BAN. Антивирус в отсеке с компьютером делает то же. TRACE и NETSTAT показывают, где он стоит,
// в журналах взломанных консолей остаётся его адрес.
//
// Внутри это аватар без клиента и без деки (deck == null), который стоит на самом компьютере. В web.runners его нет.
// ---------------------------------------------------------------------------
#define CYBER_RSH_BETRAY    60
#define CYBER_RSH_GAP       (10 SECONDS)
#define CYBER_RSH_BAN       (5 MINUTES)
#define CYBER_RSH_LINES     120
#define CYBER_RSH_TRACE     14
#define CYBER_RSH_LINK      (2 MINUTES)
#define CYBER_RSH_PING      (8 SECONDS)
#define CYBER_RSH_ACT       (2 SECONDS)      // пауза между действиями

/singleton/cyber_web
	var/list/desks = list()
	/// "\ref компьютера" -> до какого времени его адрес закрыт
	var/list/banned = list()

/mob/living/carbon/human
	/// открытая оболочка сети
	var/mob/observer/cyberspace/desk/cyber_desk

/// Своё место: зона вокруг компьютера, за которым сидят. В лимит прокси не входит и не истекает.
/datum/cyber_proxy
	var/pinned = FALSE

/datum/cyber_proxy/local
	pinned = TRUE

/// Что останется в журнале взломанной консоли.
/mob/observer/cyberspace/proc/proxy_log_line()
	return "relay service installed by a remote session, user: [ckey]"

/mob/observer/cyberspace/desk/proxy_log_line()
	return "raw shell opened, source: [web.nid_of(host())], [cyber_area_name(host())]"


// ---------------------------------------------------------------------------
// Терминал
// ---------------------------------------------------------------------------
/datum/terminal
	var/mob/observer/cyberspace/desk/cyber_desk
	/// идёт разбор команды: окно перерисует сам терминал
	var/cyber_busy = FALSE

/datum/terminal_command/rsh
	name = "rsh"
	man_entry = list(
		"Format: rsh",
		"Opens a raw shell on the local network segment.",
		"Verbs: ping, scan, breach, use, jump, say, stop, status, clear, exit.",
		"NOTICE: Unsigned sessions are a violation of network policy."
	)
	pattern = "^rsh$"

/datum/terminal_command/rsh/proper_input_entered(text, mob/living/carbon/human/user, datum/terminal/terminal)
	if (!istype(user))
		return "[name]: Error; no operator."
	if (user.cyber_desk)
		return "[name]: Error; another shell is open."
	var/obj/host = terminal.computer.get_physical_host()
	if (!terminal.computer.get_ntnet_status() || !istype(host) || !get_turf(host))
		return network_error()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.banned["\ref[host]"] > world.time)
		return "[name]: Error; this address is quarantined."
	var/mob/observer/cyberspace/desk/S = new (get_turf(host))
	S.begin_desk(user, terminal)
	return list()

/datum/terminal/Destroy()
	var/mob/observer/cyberspace/desk/S = cyber_desk
	cyber_desk = null
	if (S)
		S.terminal = null
		S.jack_out(CYBER_EXIT_NORMAL)
	return ..()

/datum/terminal/parse(text, mob/user)
	if (!cyber_desk)
		return ..()
	if (user != cyber_desk.body)
		return "ACCESS DENIED"
	cyber_busy = TRUE
	cyber_desk.run_command(html_decode(sanitize(text)))
	cyber_busy = FALSE
	return list()

/// Терминал рисует TGUI (NtosTerminal) голым текстом: разметка вылезла бы на экран буквами, а "<NID>" пропал бы вовсе.
/proc/cyber_plain_line(text)
	var/static/regex/tags = regex("<\[^>]*>", "g")
	. = replacetext("[text]", tags, "")
	. = replacetext(replacetext(., "&lt;", "\["), "&gt;", "]")
	return html_decode(.)

/// Строки приходят и сами, между командами.
/datum/terminal/proc/cyber_line(text)
	history += cyber_plain_line(text)
	if (length(history) > CYBER_RSH_LINES)
		history.Cut(1, length(history) - CYBER_RSH_LINES + 1)
	cyber_redraw()

/// Пока разбирается команда, окно обновит сам терминал. Пачка строк уходит одним обновлением.
/datum/terminal/proc/cyber_redraw()
	if (!cyber_busy && !QDELETED(src))
		addtimer(new Callback(src, PROC_REF(cyber_push)), 1, TIMER_UNIQUE)

/datum/terminal/proc/cyber_push()
	SStgui.update_uis(src)


// ---------------------------------------------------------------------------
// Сеанс
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk
	name = "terminal session"
	alpha = 0
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/datum/terminal/terminal
	/// устройство, на которое перескочили; null -- сам компьютер
	var/obj/perch
	var/betrayed = FALSE
	var/next_betray = 0
	var/next_ping = 0
	var/next_act = 0

/mob/observer/cyberspace/desk/proc/begin_desk(mob/living/carbon/human/H, datum/terminal/term)
	body = H
	terminal = term
	real_name = "[H.real_name]/[H.ckey] (terminal)"
	SetName(real_name)
	entry_turf = loc
	allowed_z = GetConnectedZlevels(z)
	term.history_max_length = CYBER_RSH_LINES
	term.cyber_desk = src
	H.cyber_desk = src
	web.desks += src
	var/obj/O = host()
	cyber_log("opened a raw shell on \the [O].", src, loc)
	console_print("[web.nid_of(O)] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)
	if (!web.proxy_on(O))
		var/datum/cyber_proxy/local/P = new (O, src)
		P.expire = INFINITY
		web.add_proxy(P)
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)

/mob/observer/cyberspace/desk/proc/host()
	return terminal?.computer?.get_physical_host()

/mob/observer/cyberspace/desk/Destroy()
	leave()
	perch = null
	return ..()

/// Конец сеанса без удаления: его зовут и выход, и Destroy().
/mob/observer/cyberspace/desk/proc/leave()
	if (leaving)
		return FALSE
	stop_device_session(TRUE)
	leaving = TRUE
	abort_job()
	web.desks -= src
	web.unregister_runner(src)               // всё, что было взломано, отпускает
	if (body?.cyber_desk == src)
		body.cyber_desk = null
	var/datum/terminal/T = terminal
	terminal = null
	if (T)
		T.cyber_desk = null
		T.cyber_redraw()
	return TRUE

/mob/observer/cyberspace/desk/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (leaving)
		return
	console_print(reason || "SHELL CLOSED.", mode == CYBER_EXIT_FORCED ? CYBER_COLOR_BREACHED : CYBER_COLOR_DEAD)
	var/datum/extension/interactive/ntos/os = terminal?.computer
	var/obj/O = host()
	leave()
	if (mode == CYBER_EXIT_FORCED && O)
		web.banned["\ref[O]"] = world.time + CYBER_RSH_BAN
		cyber_sparks(O, 5)
		O.visible_message(SPAN_DANGER("\The [O] spits sparks, and its screen goes black!"))
		if (os?.on)
			os.system_shutdown()
	qdel(src)

/mob/observer/cyberspace/desk/request_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/desk/emergency_exit()
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/desk/operator_mob()
	return body

/mob/observer/cyberspace/desk/anchor_turf()
	return get_turf(host())

/mob/observer/cyberspace/desk/tick()
	if (leaving || QDELETED(src))
		return
	var/obj/O = host()
	var/turf/home = get_turf(O)
	if (QDELETED(body) || !body.client || !home)
		jack_out()
		return
	if (!terminal.computer.get_ntnet_status())
		jack_out(CYBER_EXIT_NORMAL, "NO CARRIER.")
		return
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	session_end = world.time + CYBER_SESSION_LIMIT
	remember_device(O)
	for (var/datum/cyber_proxy/P in web.proxies.Copy())      // Сеть сама их чистит, только пока в ней есть раннеры
		if (P.owner != src || (P.expire >= world.time && !QDELETED(P.target)))
			continue
		if (!QDELETED(P.target))
			console_print("[web.nid_of(P.target)]: the password has been rotated.", CYBER_COLOR_DEAD)
		web.remove_proxy(P)
	if (perch)
		if (QDELETED(perch) || get_z(perch) != z || !holds(perch))
			console_error("The relay is gone. HOME.")
			perch = null
		else
			remember_device(perch)
			if (can_reach(perch))
				linked[perch] = max(linked[perch], world.time + 150)
	var/turf/spot = perch ? get_turf(perch) : home
	if (loc != spot)                         // компьютер носят с собой, взломанный КПК -- тоже
		forceMove(spot)
	entry_turf = home
	expire_links()
	process_job()
	check_device_session()
	forget_stale_devices()
	watchdog()

/// Прятаться сеансу негде: весь его шум идёт с одного адреса.
/mob/observer/cyberspace/desk/proc/watchdog()
	if (leaving)
		return
	notice = max(0, notice - 0.25)
	if (notice >= 100)
		jack_out(CYBER_EXIT_FORCED, "WATCHDOG: ADDRESS QUARANTINED.")
		return
	if (notice < CYBER_RSH_BETRAY)
		return
	if (!betrayed)
		betrayed = TRUE
		console_error("WATCHDOG: SOURCE ADDRESS RESOLVED.")
		ntnet_global.add_log_with_ids_check("Unsigned shell traced to this address, [cyber_area_name(host())].", terminal.computer.get_component(PART_NETWORK))
	if (world.time >= next_betray)
		next_betray = world.time + CYBER_RSH_GAP
		cyber_sparks(host(), 2)
		playsound(get_turf(host()), 'sound/machines/triple_beep.ogg', 45, TRUE)

/// Устройство в руках: взломано отсюда или на живой линии.
/mob/observer/cyberspace/desk/proc/holds(obj/O)
	var/datum/cyber_proxy/P = web.proxy_on(O)
	return (P && P.owner == src) || can_reach(O)

/// Линии открывает сама команда use, поэтому и гаснут они молча.
/mob/observer/cyberspace/desk/expire_links()
	for (var/obj/O in linked.Copy())
		if (!QDELETED(O) && linked[O] >= world.time && web.proxy_covering(O))
			continue
		if (device_target == O)
			stop_device_session()
		linked -= O


// ---------------------------------------------------------------------------
// Вывод. Клиента у сеанса нет: всё, что раннер увидел бы в чате и консоли, идёт в терминал.
// ---------------------------------------------------------------------------
/// Сообщение раннеру.
/mob/observer/cyberspace/proc/web_tell(text)
	to_chat(src, text)

/mob/observer/cyberspace/desk/web_tell(text)
	terminal?.cyber_line(text)

/mob/observer/cyberspace/desk/console_print(text, col = "#a0dce4", kind)
	terminal?.cyber_line("<span style='color: [col]; font-family: monospace'>[text]</span>")

/mob/observer/cyberspace/desk/console_error(text)
	console_print("!! [text]", CYBER_COLOR_BREACHED)
	if (body)
		sound_to(body, sound('sound/machines/buzz-two.ogg', volume = 15))

/mob/observer/cyberspace/desk/open_console()
	return

/mob/observer/cyberspace/desk/system_voice(category, force = FALSE)
	return

/mob/observer/cyberspace/desk/status_lines()
	. = list("AT     [perch ? web.nid_of(perch) : "HOME"]  [cyber_area_name(src)]")
	for (var/datum/cyber_proxy/P in web.proxies)
		if (P.owner == src && !P.pinned)
			. += "ROOT   [web.nid_of(P.target)]  [cyber_clock(P.expire - world.time)]"
	if (job_target)
		. += "BREACH [cyber_bar(job_steps, job_total())]"
	if (device_kind)
		. += "[uppertext(device_kind)] SESSION"
	. += "SEEN   [cyber_bar(notice, 100)]"


// ---------------------------------------------------------------------------
// Команды
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/run_command(raw)
	var/list/words = list()
	for (var/w in splittext(raw, " "))
		if (length(w))
			words += w
	if (!length(words) || leaving)
		return
	var/cmd = lowertext(words[1])
	var/list/args_list = words.Copy(2)
	switch (cmd)
		if ("ping")
			do_ping()
		if ("scan", "ls")
			console_scan()
		if ("breach", "crack")
			console_breach(args_list)
		if ("use", "open")
			console_use(args_list)
		if ("jump")
			console_jump(args_list)
		if ("home")
			console_jump()
		if ("say")
			if (device_kind == "intercom")
				say(jointext(args_list, " "))
			else
				console_error("No intercom on the line.")
		if ("stop")
			if (job_target)
				abort_job("Aborted.")
			stop_device_session()
		if ("status")
			for (var/line in status_lines())
				console_print(line)
		if ("clear", "cls")
			terminal.history = list()
		if ("exit", "logout", "quit")
			request_exit()
		else
			console_error("[html_encode(cmd)]: not found.")

/// Весь отсек разом; глаз нет, поэтому отозвавшееся сразу попадает в список. С двери слышно обе стороны.
/mob/observer/cyberspace/desk/do_ping()
	if (world.time < next_ping)
		console_error("The last echo is still coming back.")
		return
	next_ping = world.time + CYBER_RSH_PING
	var/turf/at = loc
	var/list/spots = list(at)
	if (istype(perch, /obj/machinery/door))
		var/list/rooms = list()
		rooms[get_area(at)] = TRUE
		for (var/d in GLOB.cardinal)
			var/turf/T = get_step(at, d)
			var/area/A = get_area(T)
			if (!T || T.density || istype(A, /area/space) || rooms[A])
				continue
			rooms[A] = TRUE
			spots += T
	var/list/found = list()
	for (var/turf/T in spots)
		forceMove(T)
		found |= ping_objects()
		for (var/obj/item/modular_computer/C in GLOB.cyber_handhelds)
			if (!isturf(C.loc) && ping_covers(get_turf(C)))
				found |= C
	forceMove(at)
	for (var/obj/O in found)
		remember_device(O)
		web.reveal(O, world.time, world.time + CYBER_DETECT_TIME)
	for (var/mob/observer/cyberspace/C in web.runners)       // раннеры видят и чужую волну
		C.show_ping_fx(at)
	console_print("PING: [length(found)] device\s answered.")
	expose(6)

/mob/observer/cyberspace/desk/console_scan()
	var/count = 0
	for (var/obj/O in known)
		var/singleton/cyber_node/N = web.node_for(O)
		var/turf/T = get_turf(O)
		if (!N || !T || !knows(O) || T.z != z || get_dist(src, T) > CYBER_NODE_VIEW)
			continue
		var/list/flags = list()
		var/datum/cyber_proxy/P = web.proxy_on(O)
		if (P)
			flags += P.owner == src ? "ROOT" : "TAKEN"
		else if (N.proxy_host)
			flags += web.is_breached(O) ? "OPEN" : "LOCKED"
		if (web.proxy_covering(O))
			flags += "IN REACH"
		if (N.is_dead(O))
			flags += "DARK"
		console_print("[web.nid_of(O)]  [uppertext(N.name)]  [get_dist(src, T)]m [dir2text(get_dir(src, T))]  [jointext(flags, " ")]")
		count++
	if (!count)
		console_print("Nothing answers.")

/mob/observer/cyberspace/desk/proc/console_jump(list/args_list)
	if (!length(args_list) || lowertext(args_list[1]) == "home")
		perch = null
		forceMove(get_turf(host()))
		console_print("HOME.", CYBER_COLOR_LINKED)
		return
	var/obj/O = console_target(args_list, 1)
	if (!O || !(holds(O) || open_line(O)))
		return
	var/turf/T = get_turf(O)
	if (web.gate_shut(T))
		console_error("MUTEX held by [jointext(web.gate_at(T).cyber_gate_owners(), " / ")].")
		return
	perch = O
	forceMove(T)
	console_print("[web.nid_of(O)] :: [uppertext(cyber_area_name(O))]", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// BREACH: только тихий подбор. Навык решает и срок, и удачу.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/proc/operator_skill()
	return body ? body.get_skill_value(SKILL_COMPUTER) : SKILL_MIN

/mob/observer/cyberspace/desk/job_total()
	return round(CYBER_BREACH_STEPS * (8 - operator_skill()) / 2)      // от 15 секунд у новичка до 7 у мастера

/mob/observer/cyberspace/desk/proc/console_breach(list/args_list)
	var/obj/O = console_target(args_list, 1)
	if (!O)
		return
	var/singleton/cyber_node/N = web.node_for(O)
	var/turf/T = get_turf(O)
	var/datum/cyber_proxy/P = web.proxy_on(O)
	if (!N?.proxy_host)
		console_error("[web.nid_of(O)] has no shell to break into.")
	else if (P)
		console_error(P.owner == src ? "[web.nid_of(O)] is already yours." : "Somebody is already in there.")
	else if (N.is_dead(O) || web.cut_off(T))
		console_error("[web.nid_of(O)]: no signal.")
	else if (get_dist(src, T) > CYBER_PROXY_RANGE)
		console_error("[web.nid_of(O)] is out of range.")
	else if (job_target)
		console_error("Another breach is running.")
	else if (web.is_breached(O))             // файрвол уже кто-то снял
		breach_success(O, N)
	else
		begin_breach(O)

/mob/observer/cyberspace/desk/finish_breach()
	var/obj/O = job_target
	job_target = null
	job_kind = null
	job_steps = 0
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || QDELETED(O) || web.proxy_on(O))
		return
	if (prob(clamp(45 + operator_skill() * 12 - N.security * 8, 10, 95)))
		breach_success(O, N)
		return
	cyber_sparks(O, 3)
	console_error("[web.nid_of(O)]: ACCESS DENIED.")
	expose(15)

/mob/observer/cyberspace/desk/breach_success(obj/O, singleton/cyber_node/N)
	web.set_breached(O, world.time + CYBER_BREACH_TIME)
	web.add_proxy(new /datum/cyber_proxy(O, src))
	remember_device(O)
	expose(8)
	cyber_log("broke into \the [O] from a terminal.", src, get_turf(O))
	console_print("[web.nid_of(O)]: ROOT, [cyber_clock(CYBER_PROXY_TIME)].", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// USE: управление устройствами в своей зоне
// ---------------------------------------------------------------------------
/// Выбор из списка по номеру или началу названия; пустая строка -- ничего.
/proc/cyber_pick_word(list/options, text)
	if (!length(text))
		return null
	var/n = text2num(text)
	if (isnum(n))
		return (n >= 1 && n <= length(options) && n == round(n)) ? options[n] : null
	for (var/key in options)
		if (findtext(key, text) == 1)
			return key

/// Линия к устройству в зоне. FALSE -- отказ уже напечатан.
/mob/observer/cyberspace/desk/proc/open_line(obj/O)
	if (!web.proxy_covering(O))
		console_error("[web.nid_of(O)]: nothing you hold can reach it.")
		return FALSE
	linked[O] = max(linked[O], world.time + CYBER_RSH_LINK)
	return node_permitted(O)

/mob/observer/cyberspace/desk/node_petals(obj/O, singleton/cyber_node/N)
	. = list("Control" = "petal_dive")
	var/list/acts = N.petal_options(O)
	for (var/key in acts)
		.[key] = acts[key]

/mob/observer/cyberspace/desk/petal_act(obj/O, action)
	return

/mob/observer/cyberspace/desk/proc/console_use(list/args_list)
	var/obj/O = console_target(args_list, 1)
	if (!O || !open_line(O))
		return
	var/singleton/cyber_node/N = web.node_for(O)
	var/list/options = node_petals(O, N)
	var/text = jointext(args_list.Copy(2), " ")
	var/action = length(options) == 1 ? options[1] : cyber_pick_word(options, text)
	if (!action)
		for (var/i = 1 to length(options))
			console_print("  [i]. [lowertext(options[i])]")
		return
	if (world.time < next_act)
		console_error("Busy.")
		return
	next_act = world.time + CYBER_RSH_ACT
	expose(3)
	cyber_log("used \the [O] from a terminal: [action].", src, get_turf(O))
	if (action != "Control")
		N.backdoor_act(O, action, body)
		console_print("[web.nid_of(O)]: [lowertext(action)].", CYBER_COLOR_LINKED)
	else if (istype(N, /singleton/cyber_node/optic) || istype(N, /singleton/cyber_node/intercom))
		start_device_session(O)
	else if (istype(N, /singleton/cyber_node/reconfig))
		N.interact(src, O)
	else
		N.interact(body, O)                  // окно устройства открывается прямо на экране у человека


// ---------------------------------------------------------------------------
// Камера и устройства на экране у человека
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/desk/start_device_session(obj/O)
	var/obj/machinery/camera/K = O
	if (!istype(K))
		return ..()
	if (leaving || linked[K] < world.time)
		return
	stop_device_session(TRUE)
	if (!K.can_use())
		web_tell(SPAN_WARNING("The camera is offline."))
		return
	device_kind = "camera"
	device_target = K
	hold_camera()

/// Зрение человека держится за камеру, пока она -- его "машина".
/mob/observer/cyberspace/desk/proc/hold_camera()
	if (device_kind != "camera" || !body)
		return
	if (body.machine != device_target)
		body.set_machine(device_target)
	if (body.client && body.client.eye != device_target)
		body.reset_view(device_target)

/mob/observer/cyberspace/desk/check_device_session()
	. = ..()
	hold_camera()

/mob/observer/cyberspace/desk/stop_device_session(silent = FALSE)
	var/obj/K = device_kind == "camera" ? device_target : null
	. = ..()
	if (K && body)
		if (body.machine == K)
			body.unset_machine()
		body.reset_view(null)

/mob/living/carbon/human/default_can_use_topic(src_object)
	if (cyber_desk && isobj(src_object) && !incapacitated() && cyber_desk.can_reach(src_object))
		return STATUS_INTERACTIVE
	return ..()

/mob/living/carbon/human/default_can_use_tgui_topic(src_object)
	if (cyber_desk && isobj(src_object) && !incapacitated() && cyber_desk.can_reach(src_object))
		return STATUS_INTERACTIVE
	return ..()

/// Взломанному устройству всё равно, чей пропуск.
/atom/movable/allowed(mob/M)
	. = ..()
	if (. || !ishuman(M))
		return
	var/mob/living/carbon/human/H = M
	if (H.cyber_desk?.can_reach(src))
		return TRUE


// ---------------------------------------------------------------------------
// Чем на это отвечают
// ---------------------------------------------------------------------------
/// Охотнику идти не за кем: Сеть просто видит источник.
/mob/observer/cyberspace/desk/spawn_killer(datum/cyber_fortress/F)
	expose(30)

/datum/cyber_purge/proc/hits_desk(mob/observer/cyberspace/desk/D)
	return has_turf(D.host())

/datum/cyber_purge/warn(singleton/cyber_web/web)
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in web.desks)
		if (hits_desk(D) || has_turf(D))
			D.console_error("ANTIVIRUS PURGE IN [round(warning / 10)]s[hits_desk(D) ? ". YOUR ADDRESS IS IN IT" : ""].")

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in desks.Copy())
		if (P.hits_desk(D))
			D.jack_out(CYBER_EXIT_FORCED, "ANTIVIRUS PURGE.")
			continue
		for (var/obj/O in D.linked.Copy())
			if (P.has_turf(O))
				D.linked[O] = world.time - 1

/mob/observer/cyberspace/console_netstat()
	. = ..()
	for (var/mob/observer/cyberspace/desk/D in web.desks)
		if (D == src)
			continue
		console_print("TTY-[copytext(md5("\ref[D]"), 1, 5)]  [cyber_area_name(D.host())]  seen [round(D.notice)]%[D.traced_until > world.time ? "  [web.nid_of(D.host())]" : ""]", CYBER_COLOR_BREACHED)

/// TRACE: если в Сети рядом никого чужого, находит терминал.
/singleton/cyber_script/tech/trace/use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.nearest_foreign(CYBER_RSH_TRACE))
		return ..()
	var/mob/observer/cyberspace/desk/found
	for (var/mob/observer/cyberspace/desk/D in user.web.desks)
		if (D == user || D.z != user.z || get_dist(user, D) > CYBER_RSH_TRACE)
			continue
		if (!found || get_dist(user, D) < get_dist(user, found))
			found = D
	if (!found)
		return ..()
	found.traced_until = world.time + 5 MINUTES
	user.console_print("TRACE: a terminal, [user.web.nid_of(found.host())], [cyber_area_name(found.host())].", CYBER_COLOR_PURGE)
	found.console_error("TRACE: they know which chair you are in.")
	cyber_log("traced a terminal session ([key_name(found)]).", user)

#undef CYBER_RSH_BETRAY
#undef CYBER_RSH_GAP
#undef CYBER_RSH_BAN
#undef CYBER_RSH_LINES
#undef CYBER_RSH_TRACE
#undef CYBER_RSH_LINK
#undef CYBER_RSH_PING
#undef CYBER_RSH_ACT


// ===========================================================================
// РАЗДЕЛ «ai_pact»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДОГОВОР -- сделка с дьяволом. ИИ подключают к цитадели данных отдела, и он получает дар этого ядра.
//
// КТО ПОДКЛЮЧАЕТ. Глава отдела: ИИ стоит у него в кабинете (или закован в этот кабинет), глава прикладывает
// карту к ядру. Условия пишет сам ИИ, своими словами; правда ли это, игра не проверяет. Глава читает
// и подписывает, из ядра выходит бумага. Свободный ИИ не спрашивает: дошёл до ядра крепости и воткнулся.
//
// ЧТО ПОЛУЧАЕТ. Дар ядра и дорогу: отсеки отдела добавляются к тому, где оковы дают ему стоять. Доступов
// карты ИИ не получает, карта нужна только для подписи. Устройства отдела слушаются его, как и любые
// другие, пока он стоит с ними в одном отсеке («ai_room»).
//
// РАЗОРВАТЬ НЕЛЬЗЯ. Договор кончается вместе с ИИ.
//
// Сами дары -- в «ai_gifts».
// ---------------------------------------------------------------------------
#define CYBER_PACT_COLOR   "#ff3048"
#define CYBER_PACT_WAIT    (3 MINUTES)       // сколько ядро ждёт слов от ИИ и подписи от главы
#define CYBER_PACT_LENGTH  800

/datum/cyber_pact
	var/dept
	var/name

/mob/living/silicon/ai
	/// отдел -> договор
	var/list/cyber_pacts = list()
	/// отсек -> TRUE: куда договоры открыли дорогу
	var/list/cyber_pact_areas = list()
	/// до какого времени ядро занято разговором с главой
	var/cyber_bargain_until = 0

/// Отсеки отдела: по путям, чтобы мод собирался на любой карте.
/datum/cyber_fortress/proc/pact_paths()
	. = power_paths()
	switch (dept)
		if ("ENG")
			. += list("/area/thruster", "/area/shield", "/area/tcommsat")
		if ("SCI")
			. += list("/area/assembly", "/area/teleporter")
	. += area_type

/datum/cyber_fortress/proc/pact_areas()
	. = list()
	var/list/paths = pact_paths()
	for (var/area/A in world)
		for (var/path in paths)
			if (findtext("[A.type]", path) != 1)
				continue
			var/turf/T = locate(/turf) in A
			if (T && (T.z in GLOB.using_map.station_levels))
				.[A] = TRUE
			break

/// Чья карта здесь -- карта главы. Капитану открыто всё, подпишет и он.
/datum/cyber_fortress/proc/head_access()
	switch (dept)
		if ("ENG")
			return access_ce
		if ("MED")
			return access_cmo
		if ("SEC")
			return access_hos
		if ("CMD")
			return access_captain
		if ("SCI")
			return access_rd

/datum/cyber_fortress/proc/is_office(area/A)
	return A && findtext("[A.type]", area_type) == 1


// ---------------------------------------------------------------------------
// Подпись
// ---------------------------------------------------------------------------
/// Крепость, которую владелец карты может отдать прямо сейчас.
/mob/living/silicon/ai/proc/cyber_pact_on_table(obj/item/card/id/id)
	if (!cyber_native || stat == DEAD || !istype(id))
		return null
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.build_fortresses()
	var/list/access = id.GetAccess()
	var/area/cage = (cyber_leash && !cyber_leash.broken) ? cyber_leash.area : null
	for (var/datum/cyber_fortress/F in web.fortresses)
		var/need = F.head_access()
		if (need && !cyber_pacts[F.dept] && (need in access) && (F.is_office(get_area(src)) || F.is_office(cage)))
			return F

/// Кто сейчас слышит вопрос: аватар, тело, в котором он сидит, или само ядро.
/mob/living/silicon/ai/proc/cyber_voice()
	if (cyber_avatar)
		if (cyber_avatar.remote?.client)
			return cyber_avatar.remote
		if (cyber_avatar.client)
			return cyber_avatar
	return client ? src : null

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/datum/cyber_fortress/F = cyber_pact_on_table(tool)
	if (!F)
		return ..()
	var/obj/item/card/id/id = tool
	if (access_ai_upload in id.GetAccess())      // той же картой меняют отсек
		var/picked = alert(user, "The core has read your card.", "[name]", "Terms", "Shackles", "Nothing")
		if (!user.use_sanity_check(src, tool))
			return TRUE
		if (picked == "Shackles")
			return ..()
		if (picked != "Terms")
			return TRUE
	cyber_bargain(F, id, user)
	return TRUE

/mob/living/silicon/ai/proc/cyber_bargain(datum/cyber_fortress/F, obj/item/card/id/id, mob/living/user)
	var/mob/voice = cyber_voice()
	if (!voice)
		to_chat(user, SPAN_WARNING("Nobody answers."))
		return
	if (cyber_bargain_until > world.time)
		to_chat(user, SPAN_WARNING("The core is already thinking."))
		return
	var/until = world.time + CYBER_PACT_WAIT
	cyber_bargain_until = until
	var/who = id.registered_name || user.name
	user.visible_message(SPAN_NOTICE("\The [user] holds a card against \the [src]."), SPAN_NOTICE("You hold your card against \the [src]. The cursor on it starts to blink."))
	playsound(src, 'sound/machines/quiet_double_beep.ogg', 40, FALSE)
	sound_to(voice, sound('sound/machines/quiet_double_beep.ogg', volume = 40))
	var/text = sanitize(input(voice, "[who], [id.assignment || "no assignment"], holds a card against your core. That hand can plug you into the [F.name]. Say what they get for it. They will read exactly this, and nobody will check it.", "TERMS") as null|message, CYBER_PACT_LENGTH)
	if (QDELETED(src) || stat == DEAD || cyber_bargain_until != until)
		return
	if (!text || world.time > until || !cyber_bargain_stands(F, id, user))
		cyber_bargain_until = 0
		if (!QDELETED(user))
			to_chat(user, SPAN_NOTICE("The cursor on \the [src] goes out."))
		return
	playsound(src, 'sound/machines/dotprinter.ogg', 40, TRUE)
	var/answer = alert(user, html_decode(text), "[name]", "Sign", "Take the card back")
	if (QDELETED(src) || stat == DEAD || cyber_bargain_until != until)
		return
	cyber_bargain_until = 0
	if (answer != "Sign" || world.time > until || !cyber_bargain_stands(F, id, user))
		cyber_tell("[who] takes the card back.")
		return
	user.visible_message(SPAN_WARNING("\The [user] presses a card into \the [src], and the core pulls it in and gives it back warm."))
	var/obj/item/paper/P = new (get_turf(user))
	P.SetName("agreement: [F.name]")
	P.set_content("<center><b>[F.name]</b><br>AGREEMENT</center><hr>[replacetext(text, "\n", "<br>")]<hr>Signed: <i>[who]</i><br>For the other side: <i>[name]</i><br><br><font size='1'>The undersigned lets the other side into every room of this department. This agreement ends when the other side does.</font>", null, FALSE)
	user.put_in_hands(P)
	cyber_log("signed the AI into the [F.name]. Terms: [text]", user, src)
	log_and_message_admins("connected the AI to the [F.name].", user, get_turf(src))
	cyber_connect(F, who)

/mob/living/silicon/ai/proc/cyber_bargain_stands(datum/cyber_fortress/F, obj/item/card/id/id, mob/living/user)
	return !QDELETED(id) && !QDELETED(user) && user.use_sanity_check(src, id) && cyber_pact_on_table(id) == F

/// Сказать ему там, где он сейчас: в теле, в Сети или в ядре.
/mob/living/silicon/ai/cyber_tell(text)
	var/mob/M = cyber_avatar?.remote
	if (M?.client)
		to_chat(M, "<span style='color: [CYBER_PACT_COLOR]; font-family: monospace;'>[text]</span>")
		return
	..()


// ---------------------------------------------------------------------------
// Подключение
// ---------------------------------------------------------------------------
/mob/living/silicon/ai/proc/cyber_connect(datum/cyber_fortress/F, who)
	if (cyber_pacts[F.dept])
		return
	var/datum/cyber_pact/P = new
	P.dept = F.dept
	P.name = F.name
	cyber_pacts[F.dept] = P
	cyber_pact_areas |= F.pact_areas()
	for (var/area/A in cyber_pact_areas)
		cyber_pact_areas[A] = TRUE
	cyber_grant_scripts()
	if (F.dept == "CMD")
		cyber_take_engines()
	if (F.core)                                 // в кабинете на секунду садится свет
		cyber_blink_lights(F.core, 7, 6, 5)
		playsound(F.core, 'sound/effects/phasein.ogg', 30, FALSE)
	var/mob/observer/cyberspace/ai/M = cyber_avatar
	if (M && !M.leaving && !M.web_suspended)
		M.cyber_title(F.name, who ? "SIGNED // [uppertext(who)]" : "YOURS", F.color, 40)
		M.cyber_ring(get_turf(M), F.color, 24, 20)
		sound_to(M, sound('sound/effects/bamf.ogg', volume = 40))
		M.refresh_view(TRUE)
	else
		cyber_tell("[F.name]: YOURS.")

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	cyber_void_pacts()
	return ..()

/mob/living/silicon/ai/Destroy()
	cyber_void_pacts()
	return ..()

/mob/living/silicon/ai/proc/cyber_void_pacts()
	cyber_pacts.Cut()
	cyber_pact_areas.Cut()
	if (cyber_lattice)
		cyber_lattice.cyber_close_rifts()

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (distance > 2)
		return
	for (var/dept in cyber_pacts)
		var/singleton/cyber_gate_dept/D = cyber_gate_dept(dept)
		to_chat(user, SPAN_WARNING("A cable with the [D ? D.name : dept] seal runs out of it and into the floor."))


// ---------------------------------------------------------------------------
// Свободный ИИ: воткнуться самому
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/click_core(datum/cyber_fortress/F)
	if (!core || get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return ..()
	if (core.cyber_pacts[F.dept])               // своё ядро ключа не спрашивает
		root_fortress = F
		root_until = world.time + 1 HOUR
		return ..()
	if (!F.head_access() || (core.cyber_leash && !core.cyber_leash.broken))
		return ..()
	open_petals(F.core, list("plug in" = "petal_dive", "access" = "petal_op"), F.color, new Callback(src, PROC_REF(plug_petal), F), TRUE)

/mob/observer/cyberspace/ai/proc/plug_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (leaving || !core || get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return
	if (id == "access")
		console_access()
		return
	if (core.cyber_pacts[F.dept] || (core.cyber_leash && !core.cyber_leash.broken))
		return
	cyber_log("(AI) plugged itself into the [F.name].", src, F.core)
	log_and_message_admins("(AI) plugged itself into the [F.name].", src, F.core)
	core.cyber_connect(F, null)

#undef CYBER_PACT_COLOR
#undef CYBER_PACT_WAIT
#undef CYBER_PACT_LENGTH


// ===========================================================================
// РАЗДЕЛ «ai_gifts»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДАРЫ ЯДЕР -- что ИИ получает по договору («ai_pact»). Каждый годится и для экипажа, и против него.
//
//  ОХРАНА        видит всё живое; охранные боты бьют насмерть; печатает ED-209
//  МЕДИЦИНА      видит всех с включёнными датчиками, может облучить или снять облучение; печатает медботов,
//                медбот в его руках лечит или травит
//  ИНЖЕНЕРИЯ     BULKHEAD -- щит, который минуту не сломать ничем; печатает флурботов, флурбот чинит пол
//                или срывает его
//  НАУКА         RIFT -- пара порталов; печатает модуль B.O.R.I.S.
//  КОМАНДОВАНИЕ  двигатели: почти без топлива и вдвое сильнее, или не слушаются никого, кроме него;
//                строит пустое тело Machine и переселяется в него
//
// Печать -- из стали, на любом захваченном фабрикаторе, где сталь вообще хранится.
// THRESHOLD достаётся с первым договором: шаг между ядрами своих отделов и своим отсеком.
// ---------------------------------------------------------------------------
#define CYBER_GIFT_COLOR    "#ff3048"
#define CYBER_SHIELD_TIME   (1 MINUTE)
#define CYBER_SHIELD_ROW    25                // длиннее этого проём не перекрыть
#define CYBER_GIFT_RADS     40
#define CYBER_GIFT_RAD_REST (45 SECONDS)      // датчик перегрет: того же человека раньше не тронуть
#define CYBER_GIFT_SIGHT    20                // дальше экрана отметки не рисуем
#define CYBER_FUEL_PART     0.05
#define CYBER_THRUST_BOOST  2
#define CYBER_ENGINES_OVER  "overdrive"
#define CYBER_ENGINES_STALL "stall"

/mob/living/silicon/ai/proc/cyber_has_pact(dept)
	return cyber_pacts[dept] ? TRUE : FALSE

/singleton/cyber_script
	/// договор, который даёт этот скрипт; "any" -- любой
	var/pact

/// Вписать в деку то, что положено по договорам. Зовётся и при подписи, и при входе в Сеть.
/mob/living/silicon/ai/proc/cyber_grant_scripts()
	if (!cyber_lattice || !length(cyber_pacts))
		return
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (!S.pact || (S in cyber_lattice.scripts) || !(S.pact == "any" || cyber_pacts[S.pact]))
			continue
		cyber_lattice.scripts += S
		cyber_lattice.script_bays = length(cyber_lattice.scripts)

/mob/observer/cyberspace/ai/begin_ai(mob/living/silicon/ai/A)
	. = ..()
	if (.)
		A.cyber_grant_scripts()

/mob/observer/cyberspace/ai/ring_entries()
	. = ..()
	for (var/singleton/cyber_script/S in deck?.loaded())
		if (S.pact)
			. |= S


// ---------------------------------------------------------------------------
// THRESHOLD: между отделами
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/threshold
	name = "THRESHOLD"
	desc = "Steps from one citadel you are plugged into to another, or back to where you are kept."
	menu_only = FALSE
	aim = "self"
	heat = 5
	cooldown = 2 SECONDS
	command = "threshold"
	hand = "hand_lift"
	usage = "threshold"
	pact = "any"
	source = {"/* THRESHOLD - came with a signature.
 *   threshold     and choose a door
 * They invited you. You do not have to knock again.
 */
goto *next(door);"}

/singleton/cyber_script/ai/threshold/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, null)

/singleton/cyber_script/ai/threshold/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !length(me.thresholds()))
		return "THRESHOLD: nobody has invited you anywhere."

/singleton/cyber_script/ai/threshold/use(mob/observer/cyberspace/user, atom/target, mode)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, open_thresholds)), 2)      // после жеста, которым её бросили

/mob/observer/cyberspace/ai/proc/open_thresholds()
	if (leaving || web_suspended || !client)
		return
	var/list/options = list()
	for (var/key in thresholds())
		options[key] = "petal_dive"
	if (length(options))
		open_petals(loc, options, CYBER_GIFT_COLOR, new Callback(src, PROC_REF(cross_threshold)), TRUE)

/// Подпись -> тайл.
/mob/observer/cyberspace/ai/proc/thresholds()
	. = list()
	if (!core)
		return
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (core.cyber_pacts[F.dept] && F.core)
			var/singleton/cyber_gate_dept/D = cyber_gate_dept(F.dept)
			.[lowertext(D ? D.name : F.dept)] = F.core
	if (length(.) && core.cyber_leash && !core.cyber_leash.broken && core.cyber_leash.spot())
		.["cage"] = core.cyber_leash.spot()

/mob/observer/cyberspace/ai/proc/cross_threshold(label)
	close_petals()
	var/turf/goal = leaving ? null : thresholds()[label]
	var/turf/T = goal ? web.nearest_enterable(goal) : null
	if (!T || !covers(T))
		console_error("THRESHOLD: that door is walled up.")
		return
	abort_job()
	avatar_trail(loc)
	allowed_z |= GetConnectedZlevels(T.z)
	forceMove(T)
	cyber_ring(T, CYBER_GIFT_COLOR, 6, 10)
	cyber_shake(3, 5)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Кого видит
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_sensors_on()
	var/obj/item/clothing/under/C = w_uniform
	return istype(C) && C.has_sensor && C.sensor_mode != SUIT_SENSOR_OFF

/mob/living/proc/cyber_is_flesh()
	return !istype(src, /mob/living/silicon) && !istype(src, /mob/living/bot) && !istype(src, /mob/living/exosuit)

/mob/living/carbon/human/cyber_is_flesh()
	return !isSynthetic()

/mob/observer/cyberspace/ai/gather_contacts()
	var/due = world.time >= next_contacts
	..()
	if (!due || !core)
		return
	var/flesh = core.cyber_has_pact("SEC")
	var/sensors = core.cyber_has_pact("MED")
	for (var/mob/living/carbon/human/machine/cyber_husk/H in core.cyber_husks)
		if (H.z == z && !H.cyber_session)
			contacts[H] = world.time + 15
	if (!flesh && !sensors)
		return
	for (var/mob/living/M in GLOB.alive_mobs)
		if (M.z != z || get_dist(src, M) > CYBER_GIFT_SIGHT || cyber_puppet_kind(M))
			continue
		var/mob/living/carbon/human/H = M
		if ((flesh && M.cyber_is_flesh()) || (sensors && istype(H) && H.cyber_sensors_on()))
			contacts[M] = world.time + 15


// ---------------------------------------------------------------------------
// Меню живого: облучение, режимы ботов, пустое тело
// ---------------------------------------------------------------------------
/mob/living/bot
	/// делает ли бот своё дело во вред: насмерть, ядом, пол долой
	var/cyber_cruel = FALSE

/mob/living/bot/secbot
	cyber_cruel = TRUE

/// list(отдел, подпись "во вред", подпись "по-хорошему")
/mob/living/bot/proc/cyber_moods()
	return null

/mob/living/bot/secbot/cyber_moods()
	return list("SEC", "lethal", "stun")

/mob/living/bot/medbot/cyber_moods()
	return list("MED", "poison", "treat")

/mob/living/bot/floorbot/cyber_moods()
	return list("ENG", "tear", "mend")

/// Ядро, чья воля сейчас в боте: хозяин или тот, кто сидит внутри.
/mob/living/bot/proc/cyber_will()
	return cyber_lord || cyber_session?.jailer()

/mob/living/bot/proc/cyber_is_cruel()
	var/list/moods = cyber_moods()
	var/mob/living/silicon/ai/A = cyber_will()
	return moods && cyber_cruel && A && A.cyber_has_pact(moods[1])

/mob/living/carbon/human
	/// до какого времени датчики костюма остывают после облучения
	var/cyber_rad_rest = 0

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!core)
		return
	var/mob/living/bot/B = A
	if (istype(B) && B.cyber_lord == core)
		var/list/moods = B.cyber_moods()
		if (moods && core.cyber_has_pact(moods[1]))
			.[B.cyber_cruel ? moods[3] : moods[2]] = B.cyber_cruel ? "petal_op" : "petal_op_bad"
		return
	var/mob/living/carbon/human/H = A
	if (!istype(H))
		return
	if (can_step_in(H))
		.["step in"] = "petal_dive"
	if (core.cyber_has_pact("MED") && H.cyber_sensors_on())
		.["irradiate"] = "petal_op_bad"
		if (H.radiation > 0)
			.["cleanse"] = "petal_op"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (leaving || web_suspended || QDELETED(A) || !core || get_z(A) != z)
		return ..()
	var/mob/living/bot/B = A
	if (istype(B) && B.cyber_lord == core)
		var/list/moods = B.cyber_moods()
		if (moods && core.cyber_has_pact(moods[1]) && (action == moods[2] || action == moods[3]))
			B.cyber_cruel = (action == moods[2])
			cyber_ring(get_turf(B), CYBER_GIFT_COLOR, 2, 5)
			sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
			return
	var/mob/living/carbon/human/H = A
	if (istype(H))
		switch (action)
			if ("step in")
				if (can_step_in(H))
					step_in(H)
				return
			if ("irradiate", "cleanse")
				if (!core.cyber_has_pact("MED") || !H.cyber_sensors_on())
					console_error("The sensors are off.")
					return
				if (action == "irradiate")
					if (H.cyber_rad_rest > world.time)
						console_error("The sensors are still hot.")
						return
					H.cyber_rad_rest = world.time + CYBER_GIFT_RAD_REST
					H.apply_radiation(CYBER_GIFT_RADS)
					playsound(H, 'sound/machines/twobeep.ogg', 35, TRUE)
					H.visible_message(SPAN_WARNING("The suit sensors of [H] tick like a geiger counter."), SPAN_DANGER("Your suit sensors tick like a geiger counter. The cloth over them is hot."))
					log_and_message_admins("(AI) irradiated [key_name(H)] through the suit sensors.", src, get_turf(H), H)
				else
					H.radiation = max(0, H.radiation - CYBER_GIFT_RADS)
				cyber_ring(get_turf(H), action == "irradiate" ? "#9dff3a" : "#9fe8ff", 2, 6)
				data_stream_fx(get_turf(H), action == "irradiate" ? "#9dff3a" : "#9fe8ff", 4)
				sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
				return
	return ..()


// ---------------------------------------------------------------------------
// Боты: насмерть, ядом, пол долой
// ---------------------------------------------------------------------------
/mob/living/bot/secbot/ed209/cyber_fire_at(atom/A)
	if (!cyber_is_cruel())
		return ..()
	var/was = emagged
	emagged = TRUE                            // боевой луч вместо парализующего
	. = ..()
	emagged = was

/mob/living/bot/secbot/cyber_bash(mob/living/M)
	var/hits = world.time >= cyber_next_hit
	..()
	if (hits && cyber_is_cruel() && !QDELETED(M))
		playsound(src, 'sound/weapons/Egloves.ogg', 40, TRUE)
		M.apply_damage(rand(12, 20), DAMAGE_BURN, pick(BP_ALL_LIMBS))

/mob/living/bot/medbot/cyber_job(mob/living/M)
	var/was = emagged
	if (cyber_has_medicine())
		emagged = cyber_cruel
	..()
	emagged = was

/mob/living/bot/medbot/proc/cyber_has_medicine()
	var/mob/living/silicon/ai/A = cyber_will()
	return A && A.cyber_has_pact("MED")

/mob/living/bot/proc/cyber_chore()
	return

/// Без приказа флурбот сам берётся за ближайший пол.
/mob/living/bot/floorbot/cyber_chore()
	if (busy || !cyber_lord || !cyber_lord.cyber_has_pact("ENG"))
		return
	amount = maxAmount
	var/was = emagged
	emagged = cyber_cruel
	var/turf/simulated/floor/best
	for (var/turf/simulated/floor/T in view(5, src))
		if ((!best || get_dist(src, T) < get_dist(src, best)) && !T.density && confirmTarget(T))
			best = T
	if (best && cyber_walk(best, 0))
		cyber_lay(best)
	emagged = was

/mob/living/bot/floorbot/proc/cyber_lay(turf/T)
	set waitfor = FALSE
	UnarmedAttack(T, TRUE)
	busy = FALSE
	anchored = FALSE
	update_icons()


// ---------------------------------------------------------------------------
// Печать
// ---------------------------------------------------------------------------
/singleton/cyber_use/print
	petal = "petal_limb"
	heat = 20
	rest = 25 SECONDS
	var/pact
	var/steel = 20000
	var/product

/singleton/cyber_use/print/open_to(mob/observer/cyberspace/ai/user)
	return istype(user) && user.core && user.core.cyber_has_pact(pact)

/singleton/cyber_use/print/accepts(obj/O)
	var/obj/machinery/fabricator/F = O
	return pact && istype(F) && (/material/steel in F.stored_material)

/singleton/cyber_use/print/fits(mob/observer/cyberspace/ai/user, obj/O)
	var/obj/machinery/fabricator/F = O
	return open_to(user) && !F.cyber_building

/singleton/cyber_use/print/work(mob/observer/cyberspace/ai/user, obj/O)
	return user.print_from(O, product, steel, name)

/singleton/cyber_use/print/ed209
	name = "ED-209"
	pact = "SEC"
	product = /mob/living/bot/secbot/ed209

/singleton/cyber_use/print/medbot
	name = "MEDIBOT"
	pact = "MED"
	steel = 10000
	product = /mob/living/bot/medbot

/singleton/cyber_use/print/floorbot
	name = "FLOORBOT"
	pact = "ENG"
	steel = 10000
	product = /mob/living/bot/floorbot

/singleton/cyber_use/print/uplink
	name = "UPLINK"
	petal = "petal_chip"
	pact = "SCI"
	steel = 10000
	product = /obj/item/device/mmi/digital/robot/ai/boris

/singleton/cyber_use/print/machine
	name = "MACHINE"
	pact = "CMD"
	product = /mob/living/carbon/human/machine/cyber_husk

/// Напечатанный бот сразу служит, пустое тело помнит, кто его построил.
/mob/living/silicon/ai/proc/cyber_receive(atom/movable/M)
	var/mob/living/bot/B = M
	if (istype(B))
		B.cyber_enlist(src)
	var/mob/living/carbon/human/machine/cyber_husk/H = M
	if (istype(H))
		cyber_husks |= H


// ---------------------------------------------------------------------------
// BULKHEAD: щит
// ---------------------------------------------------------------------------
/obj/machinery/shield/cyber
	name = "hardlight bulkhead"
	desc = "A flat red light from wall to wall. Your hand stops on it as if it was not light at all."
	color = "#ff8a8a"
	health_max = 0                            // ломать нечего
	use_power = POWER_USE_OFF

/obj/machinery/shield/cyber/Initialize()
	. = ..()
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), CYBER_SHIELD_TIME)

/obj/machinery/shield/cyber/ex_act()
	return

/obj/machinery/shield/cyber/emp_act()
	return

/// Проём целиком: ряд от стены до стены по той оси, где он короче.
/proc/cyber_gap(turf/T)
	for (var/axis in list(NORTH, EAST))
		var/list/row = list(T)
		for (var/d in list(axis, turn(axis, 180)))
			var/turf/N = get_step(T, d)
			while (N && !N.density && length(row) < CYBER_SHIELD_ROW)
				row += N
				N = get_step(N, d)
		if (!. || length(row) < length(.))
			. = row

/singleton/cyber_script/ai/bulkhead
	name = "BULKHEAD"
	desc = "Closes a passage from wall to wall. Neither air nor people pass, and nothing breaks it for a minute."
	menu_only = FALSE
	heat = 25
	cooldown = 1 SECOND
	command = "bulkhead"
	hand = "hand_wall"
	usage = "bulkhead"
	pact = "ENG"
	source = {"/* BULKHEAD - came with the engineers.
 *   bulkhead      or throw it into a doorway
 * It finds both walls by itself. It holds air.
 * It was made to keep the vacuum on the other side. Which side is other, it does not ask.
 */
while (t < 60) solid(light);"}

/singleton/cyber_script/ai/bulkhead/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/turf/T = get_turf(target) || user.loc
	if (!. && T.density)
		return "BULKHEAD: that is already a wall."

/singleton/cyber_script/ai/bulkhead/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return cyber_gap(get_turf(target) || user.loc)

/singleton/cyber_script/ai/bulkhead/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/C = get_turf(target) || user.loc
	for (var/turf/T in cyber_gap(C))
		if (!(locate(/obj/machinery/shield/cyber) in T))
			new /obj/machinery/shield/cyber(T)
	playsound(C, 'sound/effects/phasein.ogg', 50, FALSE)
	user.cyber_ring(C, hand_color, 4, 8)
	cyber_log("(AI) raised a bulkhead.", user, C)


// ---------------------------------------------------------------------------
// RIFT: два портала
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// открытые порталы, старший первым
	var/list/rifts = list()

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	cyber_close_rifts()
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/cyber_close_rifts()
	for (var/obj/portal/cyber/P in rifts.Copy())
		qdel(P)
	rifts.Cut()

/obj/portal/cyber
	name = "rift"
	desc = "A hole with a red edge. Something on the other side is the same temperature as you."
	color = "#ff6a7a"
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/obj/portal/cyber/New(loc, obj/item/organ/internal/augment/active/cyberdeck/D)
	deck = D
	..(loc, null, 0)

/obj/portal/cyber/Destroy()
	if (deck)
		deck.rifts -= src
	deck = null
	return ..()

/obj/portal/cyber/proc/twin()
	for (var/obj/portal/cyber/P in deck?.rifts)
		if (P != src && !QDELETED(P))
			return P

/// Куда выпускает: рядом с порталом, не на него, иначе утянет обратно.
/obj/portal/cyber/proc/way_out()
	var/turf/near
	for (var/d in list(SOUTH, NORTH, EAST, WEST, SOUTHEAST, SOUTHWEST, NORTHEAST, NORTHWEST))
		var/turf/T = get_step(src, d)
		if (!T || T.density)
			continue
		if (!T.contains_dense_objects())
			return T
		near = near || T
	return near

/obj/portal/cyber/teleport(atom/movable/M)
	if (!istype(M) || QDELETED(M) || M.anchored || !M.simulated || istype(M, /obj/effect) || istype(M, /obj/item/projectile))
		return
	var/obj/portal/cyber/P = twin()
	var/turf/T = P?.way_out()
	if (T)
		do_teleport(M, T, 0)

/singleton/cyber_script/ai/rift
	name = "RIFT"
	desc = "Opens a hole. Open another, and they become one. The third takes the place of the first."
	menu_only = FALSE
	heat = 25
	cooldown = 1 SECOND
	command = "rift"
	hand = "hand_hospitality"
	usage = "rift"
	pact = "SCI"
	source = {"/* RIFT - came with the scientists.
 *   rift          or throw it. then once more, elsewhere
 * One hole goes nowhere. Two holes are a door.
 * There is no sign on either side that says where it leads.
 */
a = open(here); b = open(there); a->out = b; b->out = a;"}

/singleton/cyber_script/ai/rift/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/turf/T = get_turf(target) || user.loc
	if (!. && T.density)
		return "RIFT: there is no room for it in a wall."

/singleton/cyber_script/ai/rift/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	while (length(user.deck.rifts) >= 2)
		qdel(user.deck.rifts[1])
	user.deck.rifts += new /obj/portal/cyber(T, user.deck)
	user.cyber_ring(T, hand_color, 4, 8)
	cyber_log("(AI) opened a rift.", user, T)


// ---------------------------------------------------------------------------
// Двигатели
// ---------------------------------------------------------------------------
/obj/overmap/visitable/ship
	/// null / "overdrive" / "stall"
	var/cyber_engines
	var/mob/living/silicon/ai/cyber_engineer

/// Идёт прожиг на разогнанных двигателях: топливо берут по капле.
var/global/cyber_burning = FALSE

/obj/overmap/visitable/ship/proc/cyber_engine_mode()
	if (!cyber_engines)
		return null
	if (QDELETED(cyber_engineer) || cyber_engineer.stat == DEAD || !cyber_engineer.cyber_has_pact("CMD"))
		cyber_engines = null
		cyber_engineer = null
	return cyber_engines

/// Ведёт ли корабль сам ИИ: из Сети или руками своего тела.
/obj/overmap/visitable/ship/proc/cyber_own_hand(mob/M)
	var/mob/observer/cyberspace/R = M
	if (istype(R))
		return R.jailer() == cyber_engineer
	var/mob/living/L = M
	return istype(L) && L.cyber_session && L.cyber_session.jailer() == cyber_engineer

/obj/overmap/visitable/ship/can_burn()
	if (cyber_engine_mode() == CYBER_ENGINES_STALL && !cyber_own_hand(usr))
		return FALSE
	return ..()

/obj/overmap/visitable/ship/burn()
	if (!cyber_engine_mode())
		return ..()
	cyber_burning = TRUE
	. = ..() * CYBER_THRUST_BOOST
	cyber_burning = FALSE

/obj/overmap/visitable/ship/get_total_thrust()
	. = ..()
	if (cyber_engine_mode())
		. *= CYBER_THRUST_BOOST

/obj/machinery/atmospherics/unary/engine/burn()
	if (!cyber_burning)
		return ..()
	var/full = get_thrust()                   // тяга как от полного расхода
	var/moles = moles_per_burn
	var/charge = charge_per_burn
	moles_per_burn *= CYBER_FUEL_PART
	charge_per_burn *= CYBER_FUEL_PART
	. = ..()
	moles_per_burn = moles
	charge_per_burn = charge
	if (.)
		. = max(., full)

/obj/machinery/ion_engine/burn()
	if (!cyber_burning)
		return ..()
	var/cost = burn_cost
	burn_cost *= CYBER_FUEL_PART
	. = ..()
	burn_cost = cost

/mob/living/silicon/ai/proc/cyber_take_engines(obj/overmap/visitable/ship/S, mode = CYBER_ENGINES_OVER)
	if (!S)
		S = map_sectors["[get_z(src)]"]
	if (!istype(S))
		return
	S.cyber_engineer = src
	S.cyber_engines = mode

/mob/observer/cyberspace/ai/proc/helm_ship(obj/O)
	var/obj/machinery/computer/ship/H = O
	if (!core || !core.cyber_has_pact("CMD") || !istype(H, /obj/machinery/computer/ship))
		return null
	return istype(H.linked) ? H.linked : null

/mob/observer/cyberspace/ai/node_petals(obj/O, singleton/cyber_node/N)
	. = ..()
	var/obj/overmap/visitable/ship/S = helm_ship(O)
	if (!S)
		return
	var/mode = S.cyber_engine_mode()
	if (mode != CYBER_ENGINES_OVER)
		.[CYBER_ENGINES_OVER] = "petal_op"
	if (mode != CYBER_ENGINES_STALL)
		.[CYBER_ENGINES_STALL] = "petal_op_bad"

/mob/observer/cyberspace/ai/petal_act(obj/O, action)
	var/obj/overmap/visitable/ship/S = (action == CYBER_ENGINES_OVER || action == CYBER_ENGINES_STALL) ? helm_ship(O) : null
	if (!S)
		return ..()
	close_petals()
	if (leaving || !node_permitted(O))
		return
	core.cyber_take_engines(S, action)
	cyber_ring(get_turf(O), CYBER_GIFT_COLOR, 3, 7)
	sound_to(src, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("(AI) set the engines of [S] to [action].", src, get_turf(O))

/mob/observer/cyberspace/ai/get_skill_value(skill_path)
	if (skill_path == SKILL_PILOT && core && core.cyber_has_pact("CMD"))
		return SKILL_MAX
	return ..()


// ---------------------------------------------------------------------------
// Пустое тело
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/list/cyber_husks = list()

/mob/living/silicon/ai/Destroy()
	cyber_husks = null
	return ..()

/mob/living/carbon/human/machine/cyber_husk/Initialize(mapload)
	. = ..()
	fully_replace_character_name("Machine")

/mob/living/carbon/human/machine/cyber_husk/Destroy()
	for (var/mob/living/silicon/ai/A in GLOB.silicon_mobs)
		if (A.cyber_husks)
			A.cyber_husks -= src
	return ..()

/// Пустое стоит, а не валится на пол, как уснувший игрок.
/mob/living/carbon/human/machine/cyber_husk/ssd_check()
	return FALSE

/mob/living/carbon/human/machine/cyber_husk/get_skill_value(skill_path)
	return cyber_session ? SKILL_MAX : ..()

/// Чужой карты у него нет: слушаются только двери того отсека, в котором тело стоит.
/mob/living/carbon/human/machine/cyber_husk/proc/opens(obj/O)
	return cyber_session && cyber_session.jailer() && cyber_borders(O, get_area(src))

/obj/machinery/door/allowed(mob/M)
	var/mob/living/carbon/human/machine/cyber_husk/H = M
	return (istype(H) && H.opens(src)) || ..()

/// В теле Machine и в оболочке B.O.R.I.S. оков нет: иди куда хочешь. Но выход в Сеть -- это снова свой отсек.
/mob/observer/cyberspace/ai/puppet_roams()
	return istype(puppet, /mob/living/carbon/human/machine/cyber_husk) || (puppet && cyber_puppet_kind(puppet) == "shell")

/mob/observer/cyberspace/ai/release_puppet(reason, to_body = FALSE)
	var/was_out = puppet_roams()
	. = ..()
	if (was_out && !to_body && !leaving && core?.cyber_leash && !core.cyber_leash.broken)
		drag_home()

/mob/observer/cyberspace/ai/proc/can_step_in(mob/living/carbon/human/H)
	return istype(H, /mob/living/carbon/human/machine/cyber_husk) && core && H.stat != DEAD && !H.cyber_session && !H.ckey && !puppet && !hijack_target

/mob/observer/cyberspace/ai/proc/step_in(mob/living/carbon/human/H)
	if (!web.ntnet_on(H.z))
		console_error("No NTNet there.")
		return
	if (!puppet_mind())
		return
	abort_job()
	stop_device_session(TRUE)
	puppet = H
	H.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("(AI) stepped into an empty Machine body.", src, get_turf(H))
	H.visible_message(SPAN_WARNING("\The [H] raises its head."))
	possess(H)

/mob/observer/cyberspace/ai/puppet_heat()
	if (istype(puppet, /mob/living/carbon/human/machine/cyber_husk))
		return 0
	return ..()

#undef CYBER_GIFT_COLOR
#undef CYBER_SHIELD_TIME
#undef CYBER_SHIELD_ROW
#undef CYBER_GIFT_RADS
#undef CYBER_GIFT_RAD_REST
#undef CYBER_GIFT_SIGHT
#undef CYBER_FUEL_PART
#undef CYBER_THRUST_BOOST
#undef CYBER_ENGINES_OVER
#undef CYBER_ENGINES_STALL
