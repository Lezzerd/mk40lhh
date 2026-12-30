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
/singleton/cyber_script/rosetta
	menu_only = TRUE
/singleton/cyber_script/tech/decrypt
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

/singleton/cyber_script/rosetta/menu_fits(mob/observer/cyberspace/user, atom/A)
	var/datum/cyber_fortress/military/M = user.web.milbase
	return M && A == M.core && !can_use(user, A)

/singleton/cyber_script/tech/decrypt/menu_fits(mob/observer/cyberspace/user, atom/A)
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (!M || !isturf(A))
		return FALSE
	if (A != M.core)
		// военный лёд берётся вплотную, лицом к нему
		if (!user.web.ice_level(A) || get_dist(user, A) != 1 || !(get_dir(user, A) in GLOB.cardinal))
			return FALSE
		user.set_dir(get_dir(user, A))
	return !can_use(user, A)


// ---------------------------------------------------------------------------
// Сборка меню
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// подпись лепестка -> скрипт, который за ней стоит
	var/list/act_menu
	/// цель, с которой раннер работает прямо сейчас
	var/atom/menu_last
	var/menu_last_until = 0

/// Дотягивается ли раннер до этого места вообще. Скованный ИИ и его энграммы -- только до своего отсека (ai_cage.dm).
/mob/observer/cyberspace/proc/covers(turf/T)
	var/mob/living/silicon/ai/A = jailer()
	return !A || A.cyber_covers(T)

/mob/observer/cyberspace/proc/menu_scripts(atom/A)
	. = list()
	if (!deck || !A || !covers(get_turf(A)))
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
	P.color = null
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
	if (QDELETED(src) || leaving)
		return
	cast_done(S, T, FALSE, worked)
	var/datum/cyber_fortress/military/M = web.milbase
	if (worked && M && T == M.core && !M.unlocked && !leaving)
		open_dial(M)


// ---------------------------------------------------------------------------
// Устройство, человек, машина, военное ядро
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/click_node(obj/O, list/mods)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || !mods || mods["ctrl"] || mods["alt"] || device_target == O)
		return ..()
	var/mob/living/carbon/human/H = cyber_anchor(O)
	if (!mods["carried"] && istype(H) && H != body && body_visible(H) && length(H.cyber_hardware()))
		return ..()                      // сперва решить, импланты или КПК (body_ice.dm)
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

/mob/observer/cyberspace/click_milcore(datum/cyber_fortress/military/M)
	var/list/scripts = M.unlocked ? null : menu_scripts(M.core)
	if (!length(scripts) || !M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		return ..()
	open_actions(M.core, M.core, list("cipher" = "hand_key"), scripts, "#e6bc46", new Callback(src, PROC_REF(milcore_action), M))

/mob/observer/cyberspace/proc/milcore_action(datum/cyber_fortress/military/M, action)
	if (M == web.milbase && !M.unlocked && !M.collapsed)
		open_dial(M)

/// Чужой раннер или живое существо, которое видят только машины ИИ.
/mob/observer/cyberspace/proc/click_someone(mob/M)
	open_actions(M, M, menu_extra(M), menu_scripts(M), CYBER_COLOR_DETECTED, new Callback(src, PROC_REF(extra_act), M))

#undef CYBER_MENU_MEMORY
#undef CYBER_MENU_GROUP
#undef CYBER_GATE_RANGE
