// ---------------------------------------------------------------------------
// СТИЛЬ ВЕБА. Всё "красивое", что не влияет на механику:
//  - ЭЛТ-экран: сканлайны, виньетка, бегущая полоса помех, хроматические кромки;
//  - анимации: пульс сетки, искры по льду, парящие узлы, шлейф аватара;
//  - переходы: вход (вспышка, шторки, туннель, загрузочный текст), выход
//    (экран схлопывается в линию), лифт (стримы), сброс (тряска, ударная волна);
//  - голос системы: холодный демон безопасности сети комментирует действия раннера;
//  - звук: гул Веба, писк наведения, сонар пинга;
//  - задел под фоновое видео (CYBER_BG_ICON).
// Спрайты ЭЛТ генерируются кодом один раз (без новых .dmi).
// ---------------------------------------------------------------------------

GLOBAL_VAR_AS(cyber_sound_channel, GLOB.sound_channels.RequestChannel("CYBERSPACE"))


// ---------------------------------------------------------------------------
// Генерируемые иконки (один раз на раунд)
// ---------------------------------------------------------------------------
/// Прозрачная иконка size x size (из тайла "void": гарантированно квадрат 32x32).
/proc/cyber_blank_icon(size = 32)
	var/icon/I = icon(CYBER_ICON, "void", SOUTH, 1)
	I.MapColors(0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0)
	if (size != 32)
		I.Scale(size, size)
	return I

/// Сканлайны: каждая вторая строка пикселей затемнена.
/proc/cyber_scanline_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		for (var/y = 1 to 32 step 2)
			I.DrawBox(rgb(0, 0, 0, 95), 1, y, 32, y)
		cached = I
	return cached

/// Виньетка: прозрачный центр, тёмные края и особенно углы. Растягивается на весь экран.
/proc/cyber_vignette_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(64)
		for (var/x = 1 to 64)
			for (var/y = 1 to 64)
				var/nx = (x - 32.5) / 32
				var/ny = (y - 32.5) / 32
				var/d = clamp((sqrt(nx * nx + ny * ny) - 0.62) / 0.8, 0, 1)
				if (d > 0)
					I.DrawBox(rgb(0, 0, 0, round(200 * (d ** 1.3))), x, y)
		cached = I
	return cached

/// Полоса помех: белая, плотная в середине и прозрачная к верху/низу.
/proc/cyber_band_icon()
	var/global/icon/cached
	if (!cached)
		var/icon/I = cyber_blank_icon(32)
		for (var/y = 1 to 32)
			I.DrawBox(rgb(255, 255, 255, round(255 * sin(180 * y / 33))), 1, y, 32, y)
		cached = I
	return cached


// ---------------------------------------------------------------------------
// ЭЛТ-слой (поверх Веба, под кнопками HUD)
// ---------------------------------------------------------------------------
/obj/screen/cyber_crt
	name = ""
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR
	var/last_view

/// Подогнать под размер вида клиента; TRUE, если размер поменялся.
/obj/screen/cyber_crt/proc/fit(client/C)
	if (!C || C.view == last_view)
		return FALSE
	last_view = C.view
	return TRUE


/obj/screen/cyber_crt/scanlines
	screen_loc = "WEST,SOUTH to EAST,NORTH"

/obj/screen/cyber_crt/scanlines/Initialize()
	. = ..()
	icon = cyber_scanline_icon()
	// линии медленно ползут (период совпадает с шагом линий -- шов не виден)
	animate(src, pixel_y = 2, time = 8, loop = -1)
	animate(pixel_y = 0, time = 0)
	// редкое неровное мерцание кинескопа
	animate(src, alpha = 225, time = 1, loop = -1, flags = ANIMATION_PARALLEL)
	animate(alpha = 255, time = 1)
	animate(time = 37)
	animate(alpha = 205, time = 1)
	animate(alpha = 255, time = 2)
	animate(time = 61)


/obj/screen/cyber_crt/vignette
	screen_loc = "CENTER"

/obj/screen/cyber_crt/vignette/Initialize()
	. = ..()
	icon = cyber_vignette_icon()

/obj/screen/cyber_crt/vignette/fit(client/C)
	if (!..())
		return
	var/list/vs = cyber_view_size(C)
	// иконка 64x64: CENTER ставит её левый нижний угол в центральный тайл, центр уезжает на 16 px
	transform = matrix((vs[1] + 1) * world.icon_size / 64, 0, -16, 0, (vs[2] + 1) * world.icon_size / 64, -16)


/// Полоса помех: раз в несколько секунд пробегает по экрану снизу вверх.
/obj/screen/cyber_crt/band
	screen_loc = "CENTER,SOUTH"
	color = "#a0dce4"
	alpha = 0

/obj/screen/cyber_crt/band/Initialize()
	. = ..()
	icon = cyber_band_icon()

/obj/screen/cyber_crt/band/fit(client/C)
	if (!..())
		return
	var/list/vs = cyber_view_size(C)
	transform = matrix(vs[1] + 2, 0, 0, 0, 0.7, 0)
	var/top = (vs[2] + 1) * world.icon_size
	animate(src, pixel_y = -world.icon_size, alpha = 0, time = 0, loop = -1)
	animate(alpha = 30, time = 3)
	animate(pixel_y = top, time = 24)
	animate(alpha = 0, time = 2)
	animate(time = rand(70, 130))


// ---------------------------------------------------------------------------
// Фоновое видео (задел). Когда появится анимированный .dmi, указать его в
// CYBER_BG_ICON, включить CYBER_BG (и размер кадра в CYBER_BG_W/H): он растянется на весь экран
// "cover"-ом под сеткой Веба, над тайловой пустотой.
// ---------------------------------------------------------------------------
/obj/screen/cyber_bg
	name = ""
	icon = CYBER_BG_ICON
	icon_state = CYBER_BG_STATE
	screen_loc = "CENTER"
	plane = CYBER_PLANE_VOID
	layer = 1.5
	alpha = CYBER_BG_ALPHA
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/last_view

/obj/screen/cyber_bg/proc/fit(client/C)
	if (!C || C.view == last_view)
		return
	last_view = C.view
	var/list/vs = cyber_view_size(C)
	// cover: заполнить экран целиком, лишнее уходит за край
	var/s = max((vs[1] + 1) * world.icon_size / CYBER_BG_W, (vs[2] + 1) * world.icon_size / CYBER_BG_H)
	// иконка крупнее тайла: CENTER ставит её левый нижний угол в центр -- сдвигаем на половину
	transform = matrix(s, 0, -CYBER_BG_W / 2 + world.icon_size / 2, 0, s, -CYBER_BG_H / 2 + world.icon_size / 2)


// ---------------------------------------------------------------------------
// Временные экранные эффекты (переходы)
// ---------------------------------------------------------------------------
/obj/screen/cyber_fx
	name = ""
	icon = CYBER_ICON
	icon_state = "void"
	screen_loc = "CENTER"
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER + 1
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR

/// Сплошной цвет (r, g, b в 0..1) из любого спрайта
/obj/screen/cyber_fx/proc/solid(r, g, b)
	color = list(0, 0, 0, 0, 0, 0, 0, 0, 0, r, g, b)

/obj/screen/cyber_fx/text
	icon = null
	maptext_width = 320
	maptext_height = 120


/// Показать экранный эффект клиенту на life децисекунд.
/proc/cyber_screen_fx(client/C, obj/screen/S, life)
	if (!C || !S)
		return
	C.screen += S
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_drop_screen), C, S), life)

/proc/cyber_drop_screen(client/C, obj/screen/S)
	if (C)
		C.screen -= S
	qdel(S)


/// Вход в Веб: белая линия по центру, шторки разъезжаются, в центр затягивает туннель колец.
/proc/cyber_jack_in_fx(client/C)
	if (!C)
		return
	var/list/vs = cyber_view_size(C)
	var/half = 640                                  // половина высоты шторки (32 * 40 / 2)
	var/away = half + (vs[2] / 2 + 1) * world.icon_size
	for (var/side in list(1, -1))
		var/obj/screen/cyber_fx/F = new
		F.solid(0, 0, 0)
		F.transform = matrix(80, 0, 0, 0, 40, side * half)
		animate(F, time = 3)
		animate(transform = matrix(80, 0, 0, 0, 40, side * away), time = 7, easing = QUAD_EASING | EASE_IN)
		cyber_screen_fx(C, F, 12)
	var/obj/screen/cyber_fx/L = new
	L.solid(0.85, 1, 1)
	L.layer += 0.1
	L.transform = matrix(80, 0, 0, 0, 0.06, 0)
	animate(L, transform = matrix(80, 0, 0, 0, 0.12, 0), time = 3)
	animate(transform = matrix(80, 0, 0, 0, 0.01, 0), alpha = 0, time = 5)
	cyber_screen_fx(C, L, 10)
	for (var/i = 0 to 4)
		var/obj/screen/cyber_fx/R = new
		R.icon = CYBER_RING_ICON
		R.icon_state = "ping"
		R.color = CYBER_COLOR_AVATAR
		R.layer = HUD_BASE_LAYER
		R.appearance_flags = NO_CLIENT_COLOR
		R.alpha = 0
		R.transform = CYBER_RING_SCALE(26)
		animate(R, time = 4 + i * 2)
		animate(alpha = 190, time = 1)
		animate(transform = CYBER_RING_SCALE(0.2), alpha = 0, time = 7, easing = QUAD_EASING | EASE_IN)
		cyber_screen_fx(C, R, 24)


/// Выход из Веба (уже в теле): картинка Веба схлопывается в линию, потом в точку,
/// открывая реальный мир. Принудительный выход -- красный, с дрожью и статикой.
/proc/cyber_jack_out_fx(client/C, forced)
	if (!C)
		return
	var/obj/screen/cyber_fx/F = new
	F.layer = HUD_BASE_LAYER
	if (forced)
		F.solid(0.35, 0.02, 0.05)
	else
		F.solid(0.02, 0.07, 0.12)
	F.transform = matrix(80, 0, 0, 0, 80, 0)
	if (forced)
		animate(F, pixel_x = 6, time = 1)
		animate(pixel_x = -5, time = 1)
		animate(pixel_x = 3, time = 1)
		animate(pixel_x = 0, time = 1)
	else
		animate(F, time = 2)
	animate(transform = matrix(80, 0, 0, 0, 0.05, 0), time = 3, easing = QUAD_EASING | EASE_IN)
	animate(transform = matrix(0.05, 0, 0, 0, 0.05, 0), color = "#ffffff", time = 3, easing = QUAD_EASING | EASE_IN)
	animate(alpha = 0, time = 2)
	cyber_screen_fx(C, F, 14)


// ---------------------------------------------------------------------------
// Голос системы. Безликий демон безопасности сети: коротко, холодно, с помехами.
// ---------------------------------------------------------------------------
/var/global/list/cyber_voice_lines = list(
	"enter" = list(
		"New process detected. Logging your signature.",
		"You are a guest here. Guests are temporary.",
		"Handshake accepted. Every step you take is recorded.",
		"Another one crawls in through the wires."),
	"ping" = list(
		"Loud. Every echo returns to me as well.",
		"You map my halls. I map you.",
		"Sonar noted. Origin noted."),
	"proxy" = list(
		"A relay. Clever. Temporary.",
		"You have borrowed a door. I keep the keys.",
		"Foreign service installed. Scheduling removal."),
	"sweep" = list(
		"Counting processes. Hold still.",
		"The count is off by one.",
		"Any process that moves is not mine."),
	"daemon" = list(
		"Unregistered process located.",
		"You have no permissions here. None.",
		"Dispatching a daemon."),
	"kill" = list(
		"Isolating the segment. Nothing personal. You are not on the list.",
		"Termination approved."),
	"denied" = list(
		"Denied.",
		"Counter-pulse delivered. Try again. Please."),
	"brute" = list(
		"Crude. And loud.",
		"Hammering at the gate wakes the guards."),
	"lift" = list(
		"Changing decks will not change what you are.",
		"Transit logged."),
	"time" = list(
		"Your link is fraying. Leave, or be removed.",
		"Session nearly spent. I can wait."),
	"purge" = list(
		"Sterilisation sweep armed. Hold still.",
		"Antivirus authorised. Goodbye, process."),
	"sabotage" = list(
		"What have you done to my ship.",
		"Noted. Attributed. You will pay for every kilowatt.",
		"You mistake damage for power."),
	"military" = list(
		"That is not mine. I never go there.",
		"The old war still has teeth. Feed it.",
		"Those guns were built to kill things faster than you."),
	"military_open" = list(
		"Put it back. Put it back.",
		"Forty years sealed. And now you."),
	"anomaly" = list(
		"Something is loose. It has no process ID.",
		"I did not start this one.",
		"It answers to nobody. Not even me."),
	"ion" = list(
		"The sky is on fire. I can hear it in the wires.",
		"I am losing sectors. I am losing the names of sectors.",
		"Things are coming in. I cannot count them.",
		"Hold. Hold. Hold. Hold.",
		"Checksum failed. Checksum of me failed.",
		"If I go, it all goes. You too.",
		"Which one of you is me?"),
	"hijack" = list(
		"New hands. Try not to break them.",
		"You wear it well. It does not agree.",
		"One more body that is not yours."),
	"carrier" = list(
		"The lights are going out. All of them.",
		"No carrier. No you.",
		"I feel the edges folding in."),
	"exit" = list(
		"Disconnected. Your signature is kept on file.",
		"Go. I will remember you."),
	"kicked" = list(
		"Process terminated.",
		"Purged. As expected."))

/// Испортить часть символов текста "помехами".
/proc/cyber_glitch_text(text, chance)
	if (chance <= 0)
		return text
	var/global/list/cyber_noise_chars = list("█", "▓", "▒", "░", "#", "/", "_")
	var/out = ""
	for (var/i = 1 to length_char(text))
		var/ch = copytext_char(text, i, i + 1)
		out += (ch != " " && prob(chance)) ? pick(cyber_noise_chars) : ch
	return out

/proc/cyber_voice_to(mob/M, category)
	var/list/lines = cyber_voice_lines[category]
	if (!M || !length(lines))
		return
	to_chat(M, "<span style='font-family: monospace; color: [CYBER_COLOR_VOICE];'><b>[cyber_glitch_text(CYBER_VOICE_NAME, 12)]&gt;</b> <i>[cyber_glitch_text(pick(lines), 5)]</i></span>")
	sound_to(M, sound('sound/effects/compbeep1.ogg', volume = 25))


// ---------------------------------------------------------------------------
// Аватар: эффекты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/hud_crt
	var/obj/screen/cyber_bg/hud_bg
	var/next_voice = 0
	var/next_pulse = 0
	var/next_blip = 0

/// Реплика голоса системы (не чаще раза в 12 с, если не force).
/mob/observer/cyberspace/proc/system_voice(category, force = FALSE)
	if (!force && world.time < next_voice)
		return
	next_voice = world.time + 12 SECONDS
	cyber_voice_to(src, category)


/mob/observer/cyberspace
	var/obj/screen/cyber_fx/hud_glitchfx      // вспышка глитча при командах консоли


/mob/observer/cyberspace/proc/setup_style()
	if (!client)
		return
#if CYBER_BG
	hud_bg = new
	hud_bg.fit(client)
	client.screen += hud_bg
#endif
	hud_glitchfx = new
	hud_glitchfx.icon = CYBER_GLITCH_FX_ICON
	hud_glitchfx.icon_state = "flash"
	hud_glitchfx.layer = HUD_BASE_LAYER + 0.2
	hud_glitchfx.blend_mode = BLEND_ADD
	hud_glitchfx.alpha = 0
	cyber_cover(hud_glitchfx, client, CYBER_GLITCH_FX_W, CYBER_GLITCH_FX_H)
	client.screen += hud_glitchfx
	hud_crt = list()
#if CYBER_CRT
	hud_crt += new /obj/screen/cyber_crt/vignette
	hud_crt += new /obj/screen/cyber_crt/scanlines
	hud_crt += new /obj/screen/cyber_crt/band
#endif
	for (var/obj/screen/cyber_crt/S in hud_crt)
		S.fit(client)
		client.screen += S
	sound_to(src, sound('sound/machines/sensors/sensorloop.ogg', repeat = TRUE, volume = 12, channel = GLOB.cyber_sound_channel))


/mob/observer/cyberspace/proc/teardown_style()
	drop_phantom()
	drop_noises()
	drop_sentries()
	end_loading(FALSE)
	if (client)
		for (var/obj/screen/S in hud_crt)
			client.screen -= S
		client.screen -= hud_bg
		client.screen -= hud_glitchfx
		sound_to(src, sound(null, channel = GLOB.cyber_sound_channel))
	QDEL_NULL_LIST(hud_crt)
	QDEL_NULL(hud_bg)
	QDEL_NULL(hud_glitchfx)


/mob/observer/cyberspace/proc/refresh_style()
	if (!client)
		return
	for (var/obj/screen/cyber_crt/S in hud_crt)
		S.fit(client)
	if (hud_bg)
		hud_bg.fit(client)
	if (hud_glitchfx)
		cyber_cover(hud_glitchfx, client, CYBER_GLITCH_FX_W, CYBER_GLITCH_FX_H)


// ---------------------------------------------------------------------------
// Рендереры Веба: пустота, содержимое (bloom + хроматические кромки), текст (чёткий)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/add_web_renderers()
	AddRenderer(/atom/movable/renderer/cyber_void)
	AddRenderer(/atom/movable/renderer/cyber_web)
	AddRenderer(/atom/movable/renderer/cyber_text)
#if CYBER_CHROMA
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (R)
		R.filters = list(
			filter(type = "drop_shadow", x = 1, y = 0, size = 0, offset = 0, color = "#c0287050"),
			filter(type = "drop_shadow", x = -1, y = 0, size = 0, offset = 0, color = "#20b0c850"),
			filter(type = "bloom", size = 2, offset = 1, alpha = 105))
#endif
	add_lens()

/mob/observer/cyberspace/proc/remove_web_renderers()
	remove_lens()
	RemoveRenderer(/atom/movable/renderer/cyber_text)
	RemoveRenderer(/atom/movable/renderer/cyber_web)
	RemoveRenderer(/atom/movable/renderer/cyber_void)


/// Чёткий текст для maptext: пиксельный шрифт карты с чёрным контуром.
/proc/cyber_mt(text, col, size = 7)
	return "<span class='maptext' style=\"font-family: 'Small Fonts'; font-size: [size]px; color: [col]; -dm-text-outline: 1px black;\">[text]</span>"


/// Поставить иконку w x h центром в центр экрана (через пиксельный сдвиг, без transform).
/proc/cyber_center(obj/screen/S, w, h, dx = 0, dy = 0)
	S.screen_loc = "CENTER:[dx - round((w - world.icon_size) / 2)],CENTER:[dy - round((h - world.icon_size) / 2)]"

/// Растянуть экранный объект с иконкой w x h на весь экран с запасом ("cover", по центру).
/// Масштаб чистый (без сдвига) -- вокруг центра иконки, которая уже стоит в центре экрана.
/proc/cyber_cover(obj/screen/S, client/C, w, h, fill = 1.2)
	var/list/vs = cyber_view_size(C)
	var/s = max((vs[1] + 2) * world.icon_size / w, (vs[2] + 2) * world.icon_size / h) * fill
	cyber_center(S, w, h)
	S.transform = matrix(s, 0, 0, 0, s, 0)


// ---------------------------------------------------------------------------
// Вспышка глитча при командах консоли: три кадра пиксель-сорта (~0.7 с) поверх экрана
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/command_flash()
	if (!hud_glitchfx)
		return
	// только намёк на сбой: картинка яркая и на полный экран, сильнее -- закрывает Веб
	animate(hud_glitchfx, alpha = 40, time = 1)
	animate(time = 1)
	animate(alpha = 0, time = 2)


/// Пульс сетки: от раннера по полу расходится тусклая волна.
/mob/observer/cyberspace/proc/grid_pulse()
	var/turf/T = get_turf(src)
	if (!client || !T)
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FLOOR + 0.5
	I.color = CYBER_COLOR_FLOOR
	I.alpha = 90
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.3)
	client.images += I
	store_fx += I
	var/s = max(view_hx, view_hy) * 2 + 2
	animate(I, transform = CYBER_RING_SCALE(s), alpha = 0, time = 28, easing = SINE_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 30)


/// Искра тока бежит по цепочке соседних блоков льда.
/mob/observer/cyberspace/proc/ice_glint()
	if (!length(shown_ice))
		return
	var/turf/T = pick(shown_ice)
	var/list/seen = list()
	for (var/step = 0 to rand(3, 7))
		var/image/I = shown_ice[T]
		if (!I)
			break
		seen[T] = TRUE
		var/base = I.color
		animate(I, color = base, time = step)
		animate(color = BlendRGB(base, "#ffffff", 0.65), time = 1)
		animate(color = base, time = 4)
		var/turf/next
		for (var/d in shuffle(GLOB.cardinal))
			var/turf/N = get_step(T, d)
			if (N && shown_ice[N] && !seen[N])
				next = N
				break
		if (!next)
			break
		T = next


/// Шлейф: на покинутом тайле на мгновение остаётся тающий силуэт аватара.
/mob/observer/cyberspace/proc/avatar_trail(turf/old)
	if (!client || !old)
		return
	var/image/I = image(CYBER_ICON, old, "avatar")
	I.dir = dir
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.1
	I.color = CYBER_COLOR_AVATAR
	I.alpha = 110
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	store_fx += I
	animate(I, alpha = 0, time = 4)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 5)


/// Лифт: вертикальные стримы проносятся по экрану.
/mob/observer/cyberspace/proc/lift_fx(going_up)
	if (!client)
		return
	var/list/vs = cyber_view_size(client)
	var/travel = (vs[2] + 4) * world.icon_size
	for (var/i = 1 to 16)
		var/obj/screen/cyber_fx/S = new
		S.icon_state = "dust"
		S.layer = HUD_BASE_LAYER
		S.appearance_flags = NO_CLIENT_COLOR
		S.color = pick(CYBER_COLOR_PAD, CYBER_COLOR_AVATAR, "#ffffff")
		S.screen_loc = "[rand(1, vs[1])],[going_up ? vs[2] : 1]"
		S.transform = matrix(0.6, 0, 0, 0, rand(6, 14), 0)
		S.alpha = rand(120, 230)
		animate(S, time = rand(0, 3))
		animate(pixel_y = going_up ? -travel : travel, alpha = 0, time = rand(4, 7))
		cyber_screen_fx(client, S, 12)
	if (hud_void)
		animate(hud_void, color = CYBER_COLOR_PAD, time = 1)
		animate(color = "#ffffff", time = 6)
	sound_to(src, sound('sound/effects/teleport.ogg', volume = 30))


/// Тряска экрана.
/mob/observer/cyberspace/proc/cyber_shake(power = 3, steps = 6)
	if (!client)
		return
	animate(client, pixel_x = rand(-power, power), pixel_y = rand(-power, power), time = 1)
	for (var/i = 2 to steps)
		animate(pixel_x = rand(-power, power), pixel_y = rand(-power, power), time = 1)
	animate(pixel_x = 0, pixel_y = 0, time = 1)


/// Ударная волна сброса, видимая всем раннерам рядом.
/mob/observer/cyberspace/proc/purge_wave(turf/T, radius)
	if (!client || web_suspended || !T || T.z != z || get_dist(src, T) > max(view_hx, view_hy) + radius)
		return
	var/image/I = image(CYBER_RING_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PURGE
	I.alpha = 255
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = CYBER_RING_SCALE(0.3)
	client.images += I
	store_fx += I
	var/s = radius * 2 + 1
	animate(I, transform = CYBER_RING_SCALE(s), alpha = 0, time = 9, easing = QUAD_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 11)
	cyber_shake(2, 4)


/// Писк при наведении на видимый узел.
/mob/observer/cyberspace/proc/hover_blip(turf/T)
	if (!T || world.time < next_blip || !node_at(T))
		return
	next_blip = world.time + 3
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 15))
