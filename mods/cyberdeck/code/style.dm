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
					I.DrawBox(rgb(0, 0, 0, round(235 * (d ** 1.3))), x, y)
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
	color = "#7fe9ff"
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
// CYBER_BG_ICON (и размер кадра в CYBER_BG_W/H): он растянется на весь экран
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
		R.icon_state = "ping"
		R.color = CYBER_COLOR_AVATAR
		R.layer = HUD_BASE_LAYER
		R.appearance_flags = NO_CLIENT_COLOR
		R.alpha = 0
		R.transform = matrix(26, 0, 0, 0, 26, 0)
		animate(R, time = 4 + i * 2)
		animate(alpha = 190, time = 1)
		animate(transform = matrix(0.2, 0, 0, 0, 0.2, 0), alpha = 0, time = 7, easing = QUAD_EASING | EASE_IN)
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
	var/obj/screen/cyber_cutaway/hud_cutaway  // фоновая картинка под полом
	var/next_cutaway = 0
	var/list/loading_fx                       // объекты экрана загрузки
	var/obj/screen/cyber_fx/text/loading_text
	var/obj/screen/cyber_fx/text/loading_log
	var/obj/screen/cyber_fx/loading_poster
	var/obj/screen/cyber_fx/loading_red
	var/obj/screen/cyber_fx/loading_cyan
	var/obj/screen/cyber_fx/loading_glitch
	var/list/loading_lines


/mob/observer/cyberspace/proc/setup_style()
	if (!client)
		return
	if (CYBER_BG_ICON)
		hud_bg = new
		hud_bg.fit(client)
		client.screen += hud_bg
	hud_cutaway = new
	hud_cutaway.fit(client)
	client.screen += hud_cutaway
	next_cutaway = world.time + CYBER_LOADING_TIME + rand(CYBER_CUTAWAY_MIN, CYBER_CUTAWAY_MAX)
	animate(hud_cutaway, pixel_x = 10, time = 90, loop = -1, easing = SINE_EASING)   // медленный дрейф
	animate(pixel_x = -10, time = 90, easing = SINE_EASING)
	hud_glitchfx = new
	hud_glitchfx.icon = CYBER_GLITCH_FX_ICON
	hud_glitchfx.icon_state = "g1"
	hud_glitchfx.layer = HUD_BASE_LAYER + 0.2
	hud_glitchfx.blend_mode = BLEND_ADD
	hud_glitchfx.alpha = 0
	cyber_cover(hud_glitchfx, client, CYBER_CUTAWAY_W, CYBER_CUTAWAY_H)
	client.screen += hud_glitchfx
	hud_crt = list()
	if (CYBER_CRT)
		hud_crt += new /obj/screen/cyber_crt/vignette
		hud_crt += new /obj/screen/cyber_crt/scanlines
		hud_crt += new /obj/screen/cyber_crt/band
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
		client.screen -= hud_cutaway
		client.screen -= hud_glitchfx
		sound_to(src, sound(null, channel = GLOB.cyber_sound_channel))
	QDEL_NULL_LIST(hud_crt)
	QDEL_NULL(hud_bg)
	QDEL_NULL(hud_cutaway)
	QDEL_NULL(hud_glitchfx)


/mob/observer/cyberspace/proc/refresh_style()
	if (!client)
		return
	for (var/obj/screen/cyber_crt/S in hud_crt)
		S.fit(client)
	if (hud_bg)
		hud_bg.fit(client)
	if (hud_cutaway)
		hud_cutaway.fit(client)
	if (hud_glitchfx)
		cyber_cover(hud_glitchfx, client, CYBER_CUTAWAY_W, CYBER_CUTAWAY_H)


// ---------------------------------------------------------------------------
// Рендереры Веба: пустота, содержимое (bloom + хроматические кромки), текст (чёткий)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/add_web_renderers()
	AddRenderer(/atom/movable/renderer/cyber_void)
	AddRenderer(/atom/movable/renderer/cyber_web)
	AddRenderer(/atom/movable/renderer/cyber_text)
	if (CYBER_CHROMA)
		var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
		if (R)
			R.filters = list(
				filter(type = "drop_shadow", x = 1, y = 0, size = 0, offset = 0, color = "#ff1f5a60"),
				filter(type = "drop_shadow", x = -1, y = 0, size = 0, offset = 0, color = "#00e5ff60"),
				filter(type = "bloom", size = 2, offset = 1, alpha = 150))

/mob/observer/cyberspace/proc/remove_web_renderers()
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
// Вспышка глитча при командах консоли: случайный фрагмент (~0.7 с) поверх экрана
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/command_flash()
	if (!hud_glitchfx)
		return
	hud_glitchfx.icon_state = "g[rand(1, 6)]"
	animate(hud_glitchfx, alpha = 170, time = 1)
	animate(time = 5)
	animate(alpha = 0, time = 2)


// ---------------------------------------------------------------------------
// Фон Веба: кадры чужих экранов (диск загрузки, бегущий код) изредка проступают
// под полом на 2-3 с -- перебивкой раз в 40-90 с, потом гаснут.
// ---------------------------------------------------------------------------
/obj/screen/cyber_cutaway
	name = ""
	icon = CYBER_CUTAWAY_ICON
	icon_state = "bg_code1"
	plane = CYBER_PLANE_VOID
	layer = 1.5                      // над пустотой, под пылью и всем Вебом
	alpha = 0
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	appearance_flags = NO_CLIENT_COLOR
	var/last_view

/obj/screen/cyber_cutaway/Initialize()
	. = ..()
	icon_state = pick("bg_disc1", "bg_disc2", "bg_code1", "bg_code2")

/obj/screen/cyber_cutaway/proc/fit(client/C)
	if (!C || C.view == last_view)
		return
	last_view = C.view
	cyber_cover(src, C, CYBER_CUTAWAY_W, CYBER_CUTAWAY_H)

/// После экрана загрузки фон пуст: кадры проступают только перебивками.
/obj/screen/cyber_cutaway/proc/reveal()
	alpha = 0

/// Перебивка: рывок помех, кадр проступает на 2-3 с и гаснет.
/obj/screen/cyber_cutaway/proc/flash(state)
	if (QDELETED(src))
		return
	icon_state = state
	var/hold = rand(15, 30)
	animate(src, alpha = CYBER_CUTAWAY_ALPHA * 2, time = 1, flags = ANIMATION_PARALLEL)
	animate(alpha = 20, time = 1)
	animate(alpha = CYBER_CUTAWAY_ALPHA, time = 3)
	animate(time = hold)
	animate(alpha = 40, time = 1)
	animate(alpha = CYBER_CUTAWAY_ALPHA, time = 1)
	animate(alpha = 0, time = 6)

/mob/observer/cyberspace/proc/cutaway_tick()
	if (!hud_cutaway || world.time < next_cutaway)
		return
	next_cutaway = world.time + rand(CYBER_CUTAWAY_MIN, CYBER_CUTAWAY_MAX)
	hud_cutaway.flash(pick(list("bg_disc1", "bg_disc2", "bg_code1", "bg_code2") - hud_cutaway.icon_state))


// ---------------------------------------------------------------------------
// ЭКРАН ЗАГРУЗКИ. Постер в центре (в натуральную величину, без масштабирования),
// поверх -- запечённые глитч-кадры, разъезд каналов, разрывы строк, вспышки помех,
// статический шум и сканлайны. Внизу -- журнал и прогресс. В конце постер
// схлопывается в линию, и шторки открывают Веб.
// ---------------------------------------------------------------------------
#define CYBER_LOADING_LAYER (HUD_ABOVE_ITEM_LAYER + 2)
#define CYBER_POSTER_LILAC  "#dccff0"
#define CYBER_POSTER_CORAL  "#f28c6b"
#define CYBER_POSTER_FILL   1.02        // постер по высоте экрана (чуть с запасом)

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

/mob/observer/cyberspace
	var/obj/screen/cyber_fx/loading_poster_glitch
	var/obj/screen/cyber_fx/loading_static
	var/list/loading_tears
	var/loading_scale = 1

/mob/observer/cyberspace/proc/loading_poster_part(state, layer_add)
	var/obj/screen/cyber_fx/P = new
	P.icon = CYBER_LOADING_ICON
	P.icon_state = state
	P.layer = CYBER_LOADING_LAYER + layer_add
	cyber_center(P, CYBER_LOADING_W, CYBER_LOADING_H)
	P.transform = matrix(loading_scale, 0, 0, 0, loading_scale, 0)
	loading_fx += P
	return P

/mob/observer/cyberspace/proc/loading_screen()
	if (!client)
		return
	end_loading(FALSE)
	loading_fx = list()
	loading_lines = list()
	// чёрная подложка
	var/obj/screen/cyber_fx/back = new
	back.solid(0, 0, 0)
	back.layer = CYBER_LOADING_LAYER
	back.transform = matrix(80, 0, 0, 0, 80, 0)
	loading_fx += back
	// статический шум
	loading_static = new
	loading_static.icon = cyber_static_icon()
	loading_static.icon_state = "static"
	loading_static.screen_loc = "WEST,SOUTH to EAST,NORTH"
	loading_static.layer = CYBER_LOADING_LAYER + 0.05
	loading_static.alpha = 120
	animate(loading_static, alpha = 25, time = 12)
	loading_fx += loading_static
	// постер на всю высоту экрана; поля по бокам -- его же размытая затемнённая копия
	var/list/vs = cyber_view_size(client)
	loading_scale = (vs[2] + 1) * world.icon_size * CYBER_POSTER_FILL / CYBER_LOADING_H
	var/obj/screen/cyber_fx/fill = new
	fill.icon = CYBER_LOADING_ICON
	fill.icon_state = "poster"
	fill.layer = CYBER_LOADING_LAYER + 0.1
	fill.color = list(0.45, 0, 0, 0, 0.4, 0, 0, 0, 0.5, 0, 0, 0)
	fill.filters = filter(type = "blur", size = 3)
	cyber_cover(fill, client, CYBER_LOADING_W, CYBER_LOADING_H, 1.15)
	loading_fx += fill
	animate(fill, pixel_y = 6, time = 30, loop = -1, easing = SINE_EASING)
	animate(pixel_y = -6, time = 30, easing = SINE_EASING)
	// постер: чистый, глитч-кадры поверх, цветовые копии для разъезда каналов
	loading_poster = loading_poster_part("poster", 0.2)
	loading_poster.alpha = 0
	animate(loading_poster, alpha = 200, time = 2)
	animate(alpha = 30, time = 1)
	animate(alpha = 255, time = 1)
	animate(alpha = 90, time = 1)
	animate(alpha = 255, time = 3)
	loading_poster_glitch = loading_poster_part("poster_glitch", 0.25)
	loading_poster_glitch.alpha = 255
	animate(loading_poster_glitch, time = 5)
	animate(alpha = 0, time = 1)
	loading_red = loading_poster_part("poster", 0.3)
	loading_red.blend_mode = BLEND_ADD
	loading_red.color = list(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
	loading_red.alpha = 0
	loading_cyan = loading_poster_part("poster", 0.3)
	loading_cyan.blend_mode = BLEND_ADD
	loading_cyan.color = list(0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)
	loading_cyan.alpha = 0
	// кадры видео-помех на весь экран
	loading_glitch = new
	loading_glitch.icon = CYBER_GLITCH_FX_ICON
	loading_glitch.icon_state = "g1"
	loading_glitch.layer = CYBER_LOADING_LAYER + 0.4
	loading_glitch.blend_mode = BLEND_ADD
	loading_glitch.alpha = 0
	cyber_cover(loading_glitch, client, CYBER_CUTAWAY_W, CYBER_CUTAWAY_H)
	loading_fx += loading_glitch
	// разрывы: тонкие яркие полосы через весь экран
	loading_tears = list()
	for (var/col in list("#ffffff", "#00e5ff", "#ff2fa0"))
		var/obj/screen/cyber_fx/T = new
		T.solid(hex2num(copytext(col, 2, 4)) / 255, hex2num(copytext(col, 4, 6)) / 255, hex2num(copytext(col, 6, 8)) / 255)
		T.layer = CYBER_LOADING_LAYER + 0.45
		T.blend_mode = BLEND_ADD
		T.alpha = 0
		T.transform = matrix(60, 0, 0, 0, 0.1, 0)
		loading_tears += T
		loading_fx += T
	// сканлайны
	var/obj/screen/cyber_fx/scan = new
	scan.icon = cyber_scanline_icon()
	scan.icon_state = null
	scan.screen_loc = "WEST,SOUTH to EAST,NORTH"
	scan.layer = CYBER_LOADING_LAYER + 0.5
	animate(scan, pixel_y = 2, time = 6, loop = -1)
	animate(pixel_y = 0, time = 0)
	loading_fx += scan
	// журнал (одна-две строки) и прогресс под постером
	loading_log = new
	loading_log.layer = CYBER_LOADING_LAYER + 0.6
	loading_log.screen_loc = "CENTER-6,SOUTH:30"
	loading_log.maptext_width = 416
	loading_log.maptext_height = 24
	loading_fx += loading_log
	loading_text = new
	loading_text.layer = CYBER_LOADING_LAYER + 0.6
	loading_text.screen_loc = "CENTER-6,SOUTH:4"
	loading_text.maptext_width = 416
	loading_text.maptext_height = 26
	loading_fx += loading_text
	for (var/obj/screen/S in loading_fx)
		client.screen += S

	// расписание: прогресс, журнал, удары глитча (к концу чаще), схлопывание
	var/total = CYBER_LOADING_TIME
	var/span = total - 12
	for (var/t = 4 to span step 3)
		addtimer(new Callback(src, PROC_REF(loading_progress), round(100 * (t - 4) / (span - 4)) + rand(-3, 3)), t)
	var/list/log_lines = list(
		"IHARA-GRUBB NEURAL INTERFACE // BUILD [rand(100, 999)].[rand(10, 99)]",
		"DATAJACK ............ OK",
		"HANDSHAKE ........... OK",
		"DECK [deck ? deck.integrity_percent() : 0]% // HEAT [deck ? round(deck.heat) : 0]",
		"MAPPING ICE ......... OK",
		"SIGNAL [uppertext(num2text(rand(4096, 65535), 4, 16))]:[uppertext(num2text(rand(4096, 65535), 4, 16))] // CARRIER LOCK",
		"AD ASTRA // EX ABYSSO")
	for (var/i = 1 to length(log_lines))
		addtimer(new Callback(src, PROC_REF(loading_line), log_lines[i]), 4 + round(span * (i - 1) / length(log_lines)))
	var/t = 7
	while (t < total - 8)
		addtimer(new Callback(src, PROC_REF(loading_glitch_hit), t > total * 0.6), t)
		t += rand(2, 7)
	addtimer(new Callback(src, PROC_REF(loading_collapse)), total - 7)
	addtimer(new Callback(src, PROC_REF(end_loading), TRUE), total)
	sound_to(src, sound('sound/machines/sensors/newcontact.ogg', volume = 25))


/mob/observer/cyberspace/proc/loading_progress(pct)
	if (!loading_text)
		return
	pct = clamp(pct, 0, 99)
	var/filled = round(pct / 4)
	var/bar = ""
	for (var/i = 1 to 25)
		bar += (i <= filled) ? "|" : "."
	var/label = "ESTABLISHING NEURAL LINK ... [pct]%"
	if (prob(20))
		label = cyber_glitch_text(label, 30)
	loading_text.maptext = "<center>[cyber_mt(label, CYBER_POSTER_LILAC)]<br>[cyber_mt("\[[bar]\]", CYBER_POSTER_CORAL)]</center>"

/mob/observer/cyberspace/proc/loading_line(line)
	if (!loading_log)
		return
	loading_lines += line
	var/prev = length(loading_lines) > 1 ? cyber_mt(loading_lines[length(loading_lines) - 1], "#5d5a6e", 6) : ""
	loading_log.maptext = "<center>[prev]<br>[cyber_mt("&gt; [line]", CYBER_POSTER_LILAC, 6)]</center>"
	sound_to(src, sound(pick('sound/machines/keyboard/keystroke1.ogg', 'sound/machines/keyboard/keystroke2.ogg', 'sound/machines/keyboard/keystroke3.ogg'), volume = 20))

/// Удар глитча: случайный набор эффектов; heavy -- ближе к концу, сильнее.
/mob/observer/cyberspace/proc/loading_glitch_hit(heavy)
	if (!loading_poster)
		return
	var/kinds = heavy ? rand(3, 5) : rand(1, 3)
	var/list/pool = list("frames", "split", "tear", "video", "jump", "blackout", "static")
	for (var/k = 1 to kinds)
		var/kind = pick_n_take(pool)
		switch (kind)
			if ("frames")   // запечённые глитч-кадры постера
				animate(loading_poster_glitch, alpha = 255, time = 0.5)
				animate(time = heavy ? rand(3, 6) : rand(1, 3))
				animate(alpha = 0, time = 0.5)
			if ("split")    // разъезд красного и голубого каналов
				var/shift = rand(3, heavy ? 14 : 8)
				animate(loading_red, pixel_x = shift, pixel_y = rand(-3, 3), alpha = 180, time = 0.5)
				animate(pixel_x = 0, pixel_y = 0, alpha = 0, time = 3)
				animate(loading_cyan, pixel_x = -shift, pixel_y = rand(-3, 3), alpha = 180, time = 0.5)
				animate(pixel_x = 0, pixel_y = 0, alpha = 0, time = 3)
			if ("tear")     // яркие полосы через экран
				for (var/obj/screen/cyber_fx/T in loading_tears)
					if (prob(60))
						T.screen_loc = "CENTER,CENTER:[rand(-200, 220)]"
						animate(T, alpha = rand(120, 230), time = 0.5)
						animate(alpha = 0, time = rand(1, 3))
			if ("video")    // кадры видео-помех
				loading_glitch.icon_state = "g[rand(1, 6)]"
				animate(loading_glitch, alpha = heavy ? 220 : 150, time = 0.5)
				animate(time = rand(2, 4))
				animate(alpha = 0, time = 2)
			if ("jump")     // постер дёргается
				animate(loading_poster, pixel_x = rand(-12, 12), pixel_y = rand(-4, 4), time = 0.5)
				animate(pixel_x = rand(-4, 4), pixel_y = 0, time = 0.5)
				animate(pixel_x = 0, time = 1)
			if ("blackout") // провал сигнала
				animate(loading_poster, alpha = 0, time = 0.5)
				animate(time = 1)
				animate(alpha = 255, time = 0.5)
			if ("static")   // всплеск шума
				animate(loading_static, alpha = heavy ? 170 : 110, time = 0.5)
				animate(alpha = 25, time = 4)
	sound_to(src, sound(pick('sound/effects/sparks1.ogg', 'sound/effects/sparks2.ogg', 'sound/effects/bsd_zap_2.ogg'), volume = heavy ? 30 : 18))

/// Конец загрузки: вспышка, постер схлопывается в светящуюся линию.
/mob/observer/cyberspace/proc/loading_collapse()
	if (!loading_poster || !client)
		return
	if (loading_text)
		loading_text.maptext = "<center>[cyber_mt("LINK ESTABLISHED", "#ffffff", 8)]<br>[cyber_mt("\[|||||||||||||||||||||||||\]", CYBER_POSTER_CORAL)]</center>"
	loading_glitch_hit(TRUE)
	for (var/obj/screen/cyber_fx/F in list(loading_poster, loading_poster_glitch, loading_red, loading_cyan))
		animate(F, color = "#ffffff", time = 2)
		animate(transform = matrix(loading_scale * 1.05, 0, 0, 0, 0.02, 0), time = 3, easing = QUAD_EASING | EASE_IN)
		animate(transform = matrix(0.01, 0, 0, 0, 0.02, 0), alpha = 0, time = 2)
	animate(loading_static, alpha = 200, time = 4)
	animate(alpha = 0, time = 3)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 30))

/// Убрать экран загрузки; with_shutters -- открыть Веб шторками и проявить фон.
/mob/observer/cyberspace/proc/end_loading(with_shutters)
	if (client)
		for (var/obj/screen/S in loading_fx)
			client.screen -= S
	QDEL_NULL_LIST(loading_fx)
	loading_poster = null
	loading_poster_glitch = null
	loading_red = null
	loading_cyan = null
	loading_glitch = null
	loading_static = null
	loading_tears = null
	loading_text = null
	loading_log = null
	loading_lines = null
	if (with_shutters && client && !leaving)
		cyber_jack_in_fx(client)
		if (hud_cutaway)
			hud_cutaway.reveal()

#undef CYBER_LOADING_LAYER
#undef CYBER_POSTER_LILAC
#undef CYBER_POSTER_CORAL
#undef CYBER_POSTER_FILL


/// Пульс сетки: от раннера по полу расходится тусклая волна.
/mob/observer/cyberspace/proc/grid_pulse()
	var/turf/T = get_turf(src)
	if (!client || !T)
		return
	var/image/I = image(CYBER_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FLOOR + 0.5
	I.color = CYBER_COLOR_FLOOR
	I.alpha = 90
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(0.3, 0, 0, 0, 0.3, 0)
	client.images += I
	store_fx += I
	var/s = max(view_hx, view_hy) * 2 + 2
	animate(I, transform = matrix(s, 0, 0, 0, s, 0), alpha = 0, time = 28, easing = SINE_EASING | EASE_OUT)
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
	var/image/I = image(CYBER_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PURGE
	I.alpha = 255
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(0.3, 0, 0, 0, 0.3, 0)
	client.images += I
	store_fx += I
	var/s = radius * 2 + 1
	animate(I, transform = matrix(s, 0, 0, 0, s, 0), alpha = 0, time = 9, easing = QUAD_EASING | EASE_OUT)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 11)
	cyber_shake(2, 4)


/// Писк при наведении на видимый узел.
/mob/observer/cyberspace/proc/hover_blip(turf/T)
	if (!T || world.time < next_blip || !node_at(T))
		return
	next_blip = world.time + 3
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 15))
