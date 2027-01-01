// ---------------------------------------------------------------------------
// ПУСТОТА -- то, что COLLAPSE (ai_collapse.dm) оставляет на месте удара. CYBER_VOID_TIME в Сети там дыра: ни пола,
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
		jack_out(CYBER_EXIT_EMERGENCY, "NO CARRIER.")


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
