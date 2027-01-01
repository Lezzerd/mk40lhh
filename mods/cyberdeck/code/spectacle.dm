// ---------------------------------------------------------------------------
// ЗРЕЛИЩА: общие эффекты крупных событий Веба (саботаж крепостей, военные базы,
// сетевые сущности). Только картинки клиента раннера, сервер ничего не тикает.
// ---------------------------------------------------------------------------

/// Крупная надпись через весь экран: рвётся помехами, держится и гаснет.
/mob/observer/cyberspace/proc/cyber_title(title, subtitle, col = "#ffffff", hold = 22)
	if (!client || web_suspended)
		return
	// тёмная полоса под текстом во всю ширину экрана
	var/obj/screen/cyber_fx/band = new
	band.screen_loc = "WEST,CENTER to EAST,CENTER+1"
	band.solid(0, 0, 0)
	band.alpha = 0
	animate(band, alpha = 150, time = 2)
	animate(time = hold)
	animate(alpha = 0, time = 5)
	cyber_screen_fx(client, band, hold + 9)
	// три слоя: два цветных "отслоения" и основной
	var/list/tint = list("#6fd0dc", "#d0358a", col)
	for (var/i = 1 to 3)
		var/obj/screen/cyber_fx/text/S = new
		S.layer += 0.1 * i
		S.screen_loc = "CENTER-7,CENTER"
		S.maptext_width = 15 * world.icon_size
		S.maptext_height = 64
		S.maptext = "<center>[cyber_mt(i == 3 ? title : cyber_glitch_text(title, 30), tint[i], 18)]<br>[i == 3 ? cyber_mt(subtitle, "#d0ccd8", 7) : ""]</center>"
		S.alpha = 0
		var/shift = (i == 1) ? -14 : ((i == 2) ? 14 : 0)
		S.pixel_x = shift
		animate(S, alpha = i == 3 ? 255 : 170, time = 1)
		animate(pixel_x = -shift, time = 2)
		animate(pixel_x = round(shift / 4), time = 2)
		if (i < 3)
			animate(alpha = 0, time = 4)
		else
			animate(time = hold - 6)
			animate(alpha = 90, time = 1)
			animate(alpha = 255, time = 1)
			animate(alpha = 0, time = 5)
		cyber_screen_fx(client, S, hold + 9)

/// Расходящееся кольцо размером size тайлов.
/mob/observer/cyberspace/proc/cyber_ring(turf/T, col, size, time_val = 10)
	if (!client || web_suspended || !T || T.z != z || get_dist(src, T) > size + max(view_hx, view_hy))
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.2)
	client.images += I
	animate(I, transform = CYBER_RING_SCALE(size), alpha = 0, time = time_val, easing = QUAD_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), time_val + 1)

/// Поток данных: частицы летят из точки к раннеру.
/mob/observer/cyberspace/proc/data_stream_fx(turf/from, col, count = 5)
	if (!client || web_suspended || !from || from.z != z)
		return
	var/dx = (x - from.x) * world.icon_size
	var/dy = (y - from.y) * world.icon_size
	for (var/i = 1 to count)
		var/image/P = image(CYBER_ICON, from, "mote")
		P.plane = CYBER_PLANE_WEB
		P.layer = CYBER_LAYER_FX
		P.color = prob(40) ? "#ffffff" : col
		P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		P.pixel_x = rand(-10, 10)
		P.pixel_y = rand(-10, 10)
		P.alpha = 0
		client.images += P
		animate(P, time = i)
		animate(alpha = 255, time = 1)
		animate(pixel_x = dx, pixel_y = dy, time = 5, easing = QUAD_EASING | EASE_IN)
		animate(alpha = 0, time = 1)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), P), i + 9)

/// Сбой в реальном мире: по устройству бежит цветной глитч и летят искры.
/obj/effect/cyber_malfunction
	name = "digital distortion"
	desc = "The air over the machine tears into coloured static."
	icon = CYBER_ICON
	icon_state = "glitch"
	anchored = TRUE
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	blend_mode = BLEND_ADD

/proc/cyber_malfunction_fx(atom/target, col, spark = TRUE)
	var/turf/T = get_turf(target)
	if (!T)
		return
	var/obj/effect/cyber_malfunction/E = new (T)
	E.pixel_x = target.pixel_x
	E.pixel_y = target.pixel_y
	E.color = col
	E.alpha = 0
	animate(E, alpha = 220, time = 1)
	animate(alpha = 60, pixel_x = E.pixel_x + 3, time = 2)
	animate(alpha = 230, pixel_x = E.pixel_x - 3, time = 2)
	animate(alpha = 0, transform = matrix(1.5, 0, 0, 0, 0.3, 0), time = 6)
	QDEL_IN(E, 12)
	if (spark)
		cyber_sparks(target, 2)

/// Название отсека, где стоит объект. (get_area_name() ядра делает обратное: ищет отсек по имени.)
/proc/cyber_area_name(atom/A)
	var/area/R = get_area(A)
	return R ? "[R.name]" : "an unknown compartment"

/// "12m north" или "right here".
/proc/cyber_bearing(atom/origin, atom/goal)
	var/d = get_dist(origin, goal)
	return d ? "[d]m [dir2text(get_dir(origin, goal))]" : "right here"

/// Звук с другой скоростью. sound() в BYOND такого аргумента не знает и роняет вызвавший код: частоту ставят после.
/proc/cyber_tone(sample, volume = 100, frequency = 1)
	var/sound/S = sound(sample, volume = volume)
	S.frequency = frequency
	return S
