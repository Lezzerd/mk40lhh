// ---------------------------------------------------------------------------
// СБРОС. АОЕ-атака антивируса, исходящая от устройства, на котором его запустили.
// Сброс обрывает соединение нетраннеров в зоне и уничтожает сетевые сущности в ней:
// прокси, соединения с устройствами, раскрытия пингом и магистрали. Новые сущности
// Веба (демоны, ICE-конструкты...) добавлять в purge_entities().
//
// Кто запускает:
//  - программа NTOS NTcleaner: стоит на каждом компьютере с завода; зона = радиус, который консоль даёт
//    для прокси-соединения (CYBER_PROXY_RADIUS). Платный NetWizard -- netwizard.dm;
//  - кнопка на APC, взломанном нетраннером (на нём стоит прокси), нажатая другим
//    игроком: зона = весь отсек (area) этого APC.
//
// Перед сбросом CYBER_PURGE_WARNING (или сколько задаст запуск) предупреждения -- только в Вебе: пульсирующая красная зона, мигающая
// плашка с отсчётом и вспышка экрана у тех, кого накроет.
// ---------------------------------------------------------------------------
/datum/cyber_purge
	var/atom/source
	/// turf -> TRUE
	var/list/turfs = list()
	var/fire_at = 0
	var/label = "antivirus"
	/// сколько раннеров предупреждают до удара
	var/warning = CYBER_PURGE_WARNING
	/// оставляет за собой волшебника (netwizard.dm)
	var/wizard = FALSE

/datum/cyber_purge/New(atom/new_source, list/zone, new_label, time)
	..()
	source = new_source
	if (new_label)
		label = new_label
	for (var/turf/T in zone)
		turfs[T] = TRUE
	if (time)
		warning = time
	fire_at = world.time + warning

/datum/cyber_purge/Destroy()
	source = null
	turfs = null
	return ..()


/datum/cyber_purge/proc/has_turf(atom/A)
	var/turf/T = get_turf(A)
	return T && turfs && turfs[T]


/// Заденет ли сброс раннера: аватар в зоне или его точка входа (APC с датаджеком) в зоне.
/datum/cyber_purge/proc/threatens(mob/observer/cyberspace/C)
	if (!C || C.leaving || !turfs)
		return FALSE
	if (has_turf(C))
		return TRUE
	return C.entry_apc && (C.entry_apc == source || has_turf(C.entry_apc))


/// Предупреждение перед сбросом.
/datum/cyber_purge/proc/warn(singleton/cyber_web/web)
	for (var/mob/observer/cyberspace/C in web.runners)
		if (C.leaving)
			continue
		if (threatens(C))
			to_chat(C, SPAN_DANGER("<b>ANTIVIRUS PURGE INCOMING</b> from [source ? "\the [source]" : "the network"]: [warning / 10] seconds until the sweep. Get out of the red zone[(C.entry_apc && (C.entry_apc == source || has_turf(C.entry_apc))) ? " - it is sweeping your own entry point, too" : ""]!"))
			C.purge_flash()
			C.cyber_shake(2, 8)
			sound_to(C, sound('sound/machines/warning-buzzer.ogg', volume = 40))
			C.system_voice("purge", TRUE)
		C.refresh_view(TRUE)   // красная зона появляется сразу, а не на следующем тике


// ---------------------------------------------------------------------------
// Ядро: запуск, срабатывание, кулдауны, кнопка на APC
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/purge_cooldown_left(atom/source)
	return max(0, purge_cooldowns["\ref[source]"] - world.time)


/// Ближайший по времени сброс, который заденет раннера, или null.
/singleton/cyber_web/proc/purge_threat(mob/observer/cyberspace/C)
	var/datum/cyber_purge/best
	for (var/datum/cyber_purge/P as anything in purges)
		if (P.threatens(C) && (!best || P.fire_at < best.fire_at))
			best = P
	return best


/singleton/cyber_web/proc/start_purge(atom/source, list/zone, label, time)
	if (!source || !length(zone))
		return null
	var/datum/cyber_purge/P = new (source, zone, label, time)
	purges += P
	purge_cooldowns["\ref[source]"] = world.time + CYBER_PURGE_COOLDOWN
	P.warn(src)
	addtimer(new Callback(src, PROC_REF(fire_purge), P), P.warning)
	return P


/singleton/cyber_web/proc/fire_purge(datum/cyber_purge/P)
	purges -= P
	if (!P || QDELETED(P))
		return
	for (var/mob/observer/cyberspace/C in runners.Copy())
		if (P.threatens(C))
			C.web_kick(CYBER_EXIT_FORCED, "An antivirus purge sweeps through the Web - your link is torn apart!", TRUE)
	purge_entities(P)
	var/turf/ST = get_turf(P.source)
	var/radius = clamp(round(sqrt(length(P.turfs)) / 1.2), 3, 14)
	for (var/mob/observer/cyberspace/C in runners)
		C.purge_wave(ST, radius)
	var/atom/S = P.source
	if (S && !QDELETED(S))
		cyber_sparks(S, 4)
	for (var/mob/observer/cyberspace/C in runners)
		C.refresh_view(TRUE)   // снять красную зону у оставшихся
	qdel(P)


/// Уничтожение сетевых сущностей в зоне сброса. Точка расширения для новых сущностей Веба.
/singleton/cyber_web/proc/purge_entities(datum/cyber_purge/P)
	// прокси (APC при этом снова выглядит целым)
	for (var/datum/cyber_proxy/X in proxies.Copy())
		if (P.has_turf(X.target))
			if (X.owner)
				X.owner.web_tell(SPAN_WARNING("Your proxy on \the [X.target] was wiped by an antivirus purge."))
			remove_proxy(X)
	// соединения раннеров с устройствами в зоне
	for (var/mob/observer/cyberspace/C in runners)
		for (var/obj/O in C.linked.Copy())
			if (P.has_turf(O))
				C.linked[O] = world.time - 1   // снимется на следующем тике обычной очисткой
	// снятые файрволы восстанавливаются
	for (var/turf/T in P.turfs)
		for (var/obj/O in T)
			if (breached["\ref[O]"])
				breached -= "\ref[O]"
	for (var/obj/item/modular_computer/H in GLOB.cyber_handhelds)   // и в карманах
		if (P.has_turf(H))
			breached -= "\ref[H]"
	// раскрытия пингом
	for (var/obj/O in revealed.Copy())
		if (P.has_turf(O))
			revealed -= O
	// магистрали, задевающие зону
	for (var/datum/cyber_stream/S in streams.Copy())
		for (var/turf/T in S.tiles)
			if (P.turfs[T])
				drop_stream(S)
				break


/// Скомпрометирован ли APC: на нём стоит прокси нетраннера (иконка apcemag).
/singleton/cyber_web/proc/apc_compromised(obj/machinery/power/apc/A)
	return A && proxy_on(A) ? TRUE : FALSE


/// Показать/спрятать кнопку антивируса (verb) на APC.
/singleton/cyber_web/proc/refresh_apc_button(obj/machinery/power/apc/A)
	if (!istype(A) || QDELETED(A))
		return
	if (apc_compromised(A))
		A.verbs |= /obj/machinery/power/apc/proc/cyber_antivirus_button
	else
		A.verbs -= /obj/machinery/power/apc/proc/cyber_antivirus_button


// ---------------------------------------------------------------------------
// Аватар: вспышка экрана при угрозе сброса
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/purge_flash()
	if (hud_void)
		animate(hud_void, color = "#ff4040", time = 2)
		animate(color = "#ffffff", time = 4)
		animate(color = "#ff4040", time = 2)
		animate(color = "#ffffff", time = 6)


// ---------------------------------------------------------------------------
// Предупреждение в реальном мире: мигающий красный маяк на устройстве-источнике
// ---------------------------------------------------------------------------
/obj/effect/cyber_purge_warning
	name = "antivirus sweep"
	desc = "A pulsing red warning light. An antivirus purge is about to sweep the local network."
	icon = CYBER_ICON
	icon_state = "beacon"
	anchored = TRUE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/effect/cyber_purge_warning/Initialize()
	. = ..()
	pixel_y = 6
	transform = matrix(1.6, 0, 0, 0, 1.6, 0)
	set_light(5, 1, CYBER_COLOR_PURGE)
	// мигание целиком на клиенте, без таймеров
	animate(src, alpha = 60, time = 3, loop = -1)
	animate(alpha = 255, time = 3)


// ---------------------------------------------------------------------------
// APC: кнопка антивируса. Появляется (действие в ПКМ-меню) только пока на APC
// стоит прокси нетраннера; при осмотре вблизи панель сигналит о вторжении.
// ---------------------------------------------------------------------------
/obj/machinery/power/apc/proc/cyber_antivirus_button()
	set name = "Press Antivirus Button"
	set category = "Object"
	set src in view(1)

	var/mob/living/user = usr
	if (!istype(user) || user.incapacitated() || !Adjacent(user))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!web.apc_compromised(src))
		to_chat(user, SPAN_NOTICE("The intrusion light on \the [src] is dark. There is nothing to purge."))
		web.refresh_apc_button(src)
		return
	var/left = web.purge_cooldown_left(src)
	if (left > 0)
		to_chat(user, SPAN_WARNING("The antivirus on \the [src] is still re-arming ([round(left / 10)] s)."))
		return
	if (!area)
		return
	user.visible_message(
		SPAN_WARNING("[user] slams the red antivirus button on \the [src]!"),
		SPAN_WARNING("You slam the antivirus button on \the [src]. The whole compartment will be purged."))
	cyber_log("triggered an APC antivirus purge of [area.name].", user, get_turf(src))
	web.start_purge(src, get_area_turfs(area), "APC antivirus")


/obj/machinery/power/apc/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.apc_compromised(src))
		to_chat(user, SPAN_DANGER("\"INTRUSION DETECTED\" flashes across the panel, and a red emergency ANTIVIRUS button is lit."))


// ---------------------------------------------------------------------------
// NTcleaner: стоит на каждом жёстком диске с завода. Зона = радиус прокси консоли.
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_antivirus
	filename = "ntcleaner"
	filedesc = "NTcleaner"
	extended_desc = "The antivirus that came with your computer. Sweeps everything unsigned out of the network around this device."
	program_icon_state = "comm_monitor"
	program_key_state = "generic_key"
	program_menu_icon = "alert"
	size = 2
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_antivirus
	category = PROG_UTIL

/obj/item/stock_parts/computer/hard_drive/install_default_programs()
	. = ..()
	create_file(new /datum/computer_file/program/cyber_antivirus)

/datum/nano_module/program/cyber_antivirus
	name = "NTcleaner"
	var/radius = CYBER_PROXY_RADIUS
	var/warning = CYBER_PURGE_WARNING
	var/message

/datum/nano_module/program/cyber_antivirus/proc/get_source()
	var/datum/extension/interactive/ntos/os = (program && program.computer) ? program.computer : get_extension(nano_host(), /datum/extension/interactive/ntos)
	return os ? os.get_physical_host() : null

/// Чего не хватает для запуска: текст или null.
/datum/nano_module/program/cyber_antivirus/proc/locked_reason()
	return null

/// Подтип дополняет данные окна и сам сброс.
/datum/nano_module/program/cyber_antivirus/proc/fill(list/data)
	return

/datum/nano_module/program/cyber_antivirus/proc/armed(datum/cyber_purge/P)
	return

/datum/nano_module/program/cyber_antivirus/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/atom/S = get_source()
	data["product"] = name
	data["radius"] = radius
	data["cooldown"] = S ? round(web.purge_cooldown_left(S) / 10) : 0
	var/active = FALSE
	for (var/datum/cyber_purge/P as anything in web.purges)
		if (P.source == S)
			active = round(max(0, P.fire_at - world.time) / 10) + 1
			break
	data["active"] = active
	data["message"] = message
	fill(data)

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_antivirus.tmpl", name, 440, 300, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/datum/nano_module/program/cyber_antivirus/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	if (href_list["purge"])
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		var/atom/S = get_source()
		var/turf/T = get_turf(S)
		if (!T)
			message = "Error: unable to locate the host device."
			return TOPIC_REFRESH
		message = locked_reason()
		if (message)
			return TOPIC_REFRESH
		var/left = web.purge_cooldown_left(S)
		if (left > 0)
			message = "Re-arming: [round(left / 10)] s."
			return TOPIC_REFRESH
		var/list/zone = list()
		for (var/turf/X in range(radius, T))
			zone += X
		var/datum/cyber_purge/P = web.start_purge(S, zone, name, warning)
		if (P)
			armed(P)
		cyber_log("triggered a console purge ([name]).", usr, T)
		return TOPIC_REFRESH
	return TOPIC_NOACTION
