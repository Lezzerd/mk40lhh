// ---------------------------------------------------------------------------
// КАК ВЫГЛЯДИТ ВЗЛОМ ИМПЛАНТОВ
//  В Сети: нить от раннера к цели, пакеты по ней, рябь по силуэту, отсчёт до затягивания
//  льда и значки на выключенных частях тела. Удары видят все раннеры рядом.
//  В реальном мире: на каждый удар вокруг человека проступает и трескается его лёд, самого его
//  дёргает. Пока лёд сломан или хоть что-то выключено, по телу бегут помехи и сыплются искры;
//  то же говорит осмотр. Кто именно взламывает, снаружи не видно.
// ---------------------------------------------------------------------------
#define CYBER_INTRUSION_STEP   (2 SECONDS)
#define CYBER_INTRUSION_TELL   (8 SECONDS)    // не чаще: сообщение окружающим про удары

/// Где на спрайте человека находится орган: list(x, y) от центра тайла.
/proc/cyber_body_spot(tag)
	switch (tag)
		if (BP_HEAD, BP_EYES, BP_MOUTH)
			return list(0, 10)
		if (BP_GROIN)
			return list(0, -4)
		if (BP_L_ARM)
			return list(6, 1)
		if (BP_R_ARM)
			return list(-6, 1)
		if (BP_L_HAND)
			return list(7, -4)
		if (BP_R_HAND)
			return list(-7, -4)
		if (BP_L_LEG)
			return list(3, -9)
		if (BP_R_LEG)
			return list(-3, -9)
		if (BP_L_FOOT)
			return list(3, -14)
		if (BP_R_FOOT)
			return list(-3, -14)
	return list(0, 2)

/obj/item/organ/proc/cyber_spot()
	return cyber_body_spot(parent_organ)

/obj/item/organ/external/cyber_spot()
	return cyber_body_spot(organ_tag)


// ---------------------------------------------------------------------------
// Реальный мир
// ---------------------------------------------------------------------------
/obj/effect/cyber_intrusion
	name = "digital distortion"
	icon = CYBER_ICON
	icon_state = "hacked"
	anchored = TRUE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	blend_mode = BLEND_ADD
	vis_flags = VIS_INHERIT_ID

/mob/living/carbon/human
	/// до какого времени тело показывает, что в нём хозяйничают через сеть
	var/cyber_intruded_until = 0
	var/obj/effect/cyber_intrusion/cyber_intrusion
	var/cyber_intrusion_told = 0

/mob/living/carbon/human/Destroy()
	cyber_drop_fx(cyber_intrusion)
	cyber_intrusion = null
	return ..()

/// Картинка на человеке: ходит вместе с ним. life -- сколько живёт, 0 -- пока не снимут.
/mob/living/carbon/human/proc/cyber_body_fx(state, col, life = 0)
	var/obj/effect/cyber_intrusion/E = new (null)
	E.icon_state = state
	E.color = col
	E.pixel_x = -default_pixel_x
	vis_contents += E
	if (life)
		addtimer(new Callback(src, PROC_REF(cyber_drop_fx), E), life)
	return E

/mob/living/carbon/human/proc/cyber_drop_fx(obj/effect/cyber_intrusion/E)
	if (!E)
		return
	vis_contents -= E
	qdel(E)

/// Удар по льду: он на миг становится виден всем.
/mob/living/carbon/human/proc/cyber_show_strike(singleton/cyber_body_ice/shell, left, culprit = "someone has hacked them through the network!")
	var/state = left > 0 ? "body_ice_[clamp(4 - ceil(3 * left / shell.layers), 1, 3)]" : "body_open"
	var/obj/effect/cyber_intrusion/E = cyber_body_fx(state, shell.color, 1 SECOND)
	E.alpha = 0
	animate(E, alpha = 230, time = 1)
	animate(alpha = 90, time = 1)
	animate(alpha = 230, time = 1)
	animate(alpha = 0, transform = matrix(1.3, 0, 0, 0, 1.3, 0), time = 6)
	var/obj/effect/cyber_intrusion/G = cyber_body_fx("hacked", shell.color, 1 SECOND)
	animate(G, alpha = 0, time = 9)
	cyber_twitch()
	var/turf/T = get_turf(src)
	if (left > 0)
		playsound(T, 'sound/effects/Glasshit.ogg', 25, TRUE)
		if (world.time >= cyber_intrusion_told)
			cyber_intrusion_told = world.time + CYBER_INTRUSION_TELL
			visible_message(SPAN_WARNING("A shell of cold light flares around \the [src] and cracks. Nobody is touching them."), null, null, 7)
		return
	playsound(T, 'sound/effects/Glassbr3.ogg', 45, TRUE)
	cyber_sparks(src, 4)
	visible_message(SPAN_DANGER("The shell of light around \the [src] shatters, and their implants start to stutter: <b>[culprit]</b>"), null, null, 7)
	cyber_show_intrusion(cyber_ice_open_until - world.time)

/// Короткая судорога.
/mob/living/carbon/human/proc/cyber_twitch()
	if (is_jittery || buckled || length(grabbed_by))
		return
	do_jitter(2)
	addtimer(new Callback(src, PROC_REF(cyber_twitch_end)), 2)

/mob/living/carbon/human/proc/cyber_twitch_end()
	if (!is_jittery && !buckled && !length(grabbed_by))
		do_jitter(0)

/// Держать помехи на теле ещё time.
/mob/living/carbon/human/proc/cyber_show_intrusion(time)
	cyber_intruded_until = max(cyber_intruded_until, world.time + time)
	if (cyber_intrusion)
		return
	cyber_intrusion = cyber_body_fx("hacked", CYBER_COLOR_ICE_BLACK)
	cyber_intrusion.alpha = 0
	animate(cyber_intrusion, alpha = 210, time = 3)
	animate(cyber_intrusion, color = CYBER_COLOR_NODE, time = 6, loop = -1, flags = ANIMATION_PARALLEL)
	animate(color = CYBER_COLOR_ICE_BLACK, time = 6)
	addtimer(new Callback(src, PROC_REF(cyber_intrusion_step)), CYBER_INTRUSION_STEP)

/// Лёд поставили заново или имплант перезапустили: помехи держатся, только если ещё есть из-за чего.
/mob/living/carbon/human/proc/cyber_recheck_intrusion()
	if (!cyber_intrusion)
		return
	cyber_intruded_until = cyber_ice_open_until
	for (var/obj/item/organ/O in cyber_hardware())
		cyber_intruded_until = max(cyber_intruded_until, O.cyber_off_until)

/mob/living/carbon/human/proc/cyber_intrusion_step()
	if (QDELETED(src) || !cyber_intrusion)
		return
	if (world.time >= cyber_intruded_until)
		cyber_drop_fx(cyber_intrusion)
		cyber_intrusion = null
		return
	if (isturf(loc))
		if (prob(30))
			cyber_sparks(src, 1)
		else if (prob(40))
			playsound(loc, pick('sound/effects/sparks1.ogg', 'sound/effects/sparks2.ogg'), 15, TRUE)
	if (stat == CONSCIOUS && prob(25))
		cyber_twitch()
	addtimer(new Callback(src, PROC_REF(cyber_intrusion_step)), CYBER_INTRUSION_STEP)

/// Имплант гаснет: помехи собираются там, где он стоит.
/mob/living/carbon/human/proc/cyber_show_shutdown(obj/item/organ/O, time)
	var/list/spot = O.cyber_spot()
	var/obj/effect/cyber_intrusion/E = cyber_body_fx("glitch", CYBER_COLOR_BREACHED, 1.2 SECONDS)
	E.pixel_x += spot[1]
	E.pixel_y = spot[2]
	E.transform = matrix(1.2, 0, 0, 0, 1.2, 0)
	animate(E, transform = matrix(0.4, 0, 0, 0, 0.4, 0), time = 4)
	animate(alpha = 0, transform = matrix(1, 0, 0, 0, 0.1, 0), time = 6)
	playsound(get_turf(src), 'sound/machines/BoltsDown.ogg', 35, TRUE)
	cyber_twitch()
	cyber_show_intrusion(time)

/mob/living/carbon/human/examine(mob/user, distance)
	. = ..()
	if (cyber_intrusion)
		to_chat(user, SPAN_DANGER("Broken light crawls over their body, and their implants stutter out of time. They are being hacked through the network."))


// ---------------------------------------------------------------------------
// Сеть
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// ключ картинки отсчёта -> нарисованный текст
	var/list/hack_clock_text = list()

/// Показать удар этого раннера всем, у кого цель на экране.
/mob/observer/cyberspace/proc/hack_fx(mob/living/carbon/human/H, col, packets = 5)
	var/turf/T = get_turf(H)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.draw_hack_fx(get_turf(src), T, col, packets)

/mob/observer/cyberspace/proc/draw_hack_fx(turf/from, turf/T, col, packets)
	if (!client || !from || !T || from.z != T.z)
		return
	var/dx = (T.x - from.x) * world.icon_size
	var/dy = (T.y - from.y) * world.icon_size
	var/image/L = hack_image("thread", from, "#ffffff")
	L.transform = thread_matrix(dx, dy)
	animate(L, color = col, time = 2)
	animate(alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), L), 9)
	for (var/i = 1 to packets)
		var/image/P = hack_image("packet_[rand(1, 8)]", from, prob(40) ? "#ffffff" : col)
		P.icon = CYBER_CAST_ICON
		P.plane = CYBER_PLANE_TEXT
		P.pixel_w = -8
		P.pixel_x = rand(-6, 6)
		P.pixel_y = rand(-6, 6)
		P.alpha = 0
		animate(P, time = i)
		animate(alpha = 255, time = 1)
		animate(pixel_x = dx + rand(-8, 8), pixel_y = dy + rand(-10, 10), time = 4, easing = QUAD_EASING | EASE_IN)
		animate(alpha = 0, time = 1)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), P), packets + 8)
	var/image/G = hack_image("hacked", T, col)
	animate(G, alpha = 60, time = 3)
	animate(alpha = 255, time = 2)
	animate(alpha = 0, transform = matrix(1.4, 0, 0, 0, 1, 0), time = 5)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 11)

/mob/observer/cyberspace/proc/hack_image(state, atom/at, col)
	var/image/I = image(CYBER_ICON, at, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	return I

/// Состояние взломанного тела; зовётся из sync_bodies() на каждого видимого человека.
/mob/observer/cyberspace/proc/sync_hacked(mob/living/carbon/human/H, list/keep)
	var/singleton/cyber_body_ice/ice = H.cyber_ice
	// нить к своей цели, пока раннер её держит
	if (H == hack_mark && world.time < hack_mark_until)
		keep["hack-thread"] = TRUE
		var/image/L = place(shown_actors, "hack-thread", src, "thread", CYBER_LAYER_LINE, ice ? ice.color : CYBER_COLOR_LINKED, 110)
		L.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
		L.transform = thread_matrix((H.x - x) * world.icon_size, (H.y - y) * world.icon_size)
	// выключенные части тела
	for (var/obj/item/organ/O in H.cyber_hardware())
		if (!O.cyber_off())
			continue
		var/key = "\ref[O]-off"
		keep[key] = TRUE
		var/list/spot = O.cyber_spot()
		var/image/M = place(shown_actors, key, H, "petal_off", CYBER_LAYER_ACTOR + 0.2, CYBER_COLOR_BREACHED, 255)
		M.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
		M.transform = matrix(0.5, 0, 0, 0, 0.5, 0)
		M.pixel_x = spot[1]
		M.pixel_y = spot[2]
	// сломанный лёд: рябь и отсчёт до затягивания
	if (!ice || H.cyber_ice_open_until <= world.time)
		return
	var/static_key = "\ref[H]-static"
	keep[static_key] = TRUE
	var/image/S = place(shown_actors, static_key, H, "hacked", CYBER_LAYER_ACTOR + 0.1, ice.color, 200)
	S.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	var/clock_key = "\ref[H]-clock"
	keep[clock_key] = TRUE
	var/image/C = shown_actors[clock_key]
	if (!C)
		C = image(loc = H)
		C.plane = CYBER_PLANE_TEXT
		C.layer = CYBER_LAYER_ACTOR
		C.color = CYBER_COLOR_BREACHED
		C.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
		C.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		shown_actors[clock_key] = C
		client.images += C
		hack_clock_text -= clock_key
	var/text = "OPEN [ceil((H.cyber_ice_open_until - world.time) / 10)]"
	if (hack_clock_text[clock_key] != text)
		hack_clock_text[clock_key] = text
		cyber_draw_text(C, text, 36, FALSE)

#undef CYBER_INTRUSION_STEP
#undef CYBER_INTRUSION_TELL
