// ---------------------------------------------------------------------------
// СТАЦИОНАРНЫЕ ПРОТОКОЛЫ (закладки). Обычный протокол бьёт один раз, этот остаётся жить в отсеке на
// взломанном устройстве и меняет его, пока его не уберут:
//   * хозяин снял (команда withdraw);
//   * устройство обесточили или сломали: рубильник APC лечит всё;
//   * сброс антивируса накрыл устройство (на APC отсека горит кнопка), SCRUB, волшебник (netwizard.dm).
//
//   ECLIPSE      в семи метрах вокруг нет ни радио, ни NTNet, ни Сети;
//
// Новая закладка: подтип /datum/cyber_ward (tick, begun, ended) и подтип протокола с ward = этот тип.
// ---------------------------------------------------------------------------
#define CYBER_WARD_LIMIT     2
#define CYBER_WARD_MANY      6              // у ИИ и админской деки
#define CYBER_WARD_TICK      (2 SECONDS)
#define CYBER_WARD_WINDUP    15             // чуть позже вспышки обычного протокола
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
	for (var/mob/observer/cyberspace/R in web.runners)
		R.refresh_view(TRUE)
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
		if (W.spot && W.spot.z == T.z && get_dist(W.spot, T) <= CYBER_ECLIPSE_RANGE)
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
		jack_out(CYBER_EXIT_EMERGENCY, "The light goes out from the edges in.")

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
	return !web.in_dark(get_turf(O)) && ..()

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	if (web.in_dark(loc) || web.in_dark(get_turf(target)))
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

#undef CYBER_WARD_LIMIT
#undef CYBER_WARD_MANY
#undef CYBER_WARD_TICK
#undef CYBER_WARD_WINDUP
#undef CYBER_ECLIPSE_RANGE
#undef CYBER_ECLIPSE_LOSS
