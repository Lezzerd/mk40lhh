// ---------------------------------------------------------------------------
// WAREZ. Картинку Сети рисует ОКНО: военный рендер Sinnesloschen Electronics, который увела и взломала
// релиз-группа NIGHT SHIFT -- уволенные инженеры с Новой Земли (ГКК). Защиту от копирования они вырезали
// не до конца: она и есть холодный голос, обходы, охотники и чёрный лёд.
//
// Отсюда правила стиля:
//  * скрипты подписаны группой, автором и его почерком; у кодов ИИ подписи нет -- и это страшнее;
//  * софт кибертехников лицензионный, сухой, с копирайтом DAIS; приветы и полосы им не показывают;
//  * английский кривой, кириллица -- только в логотипе и граффити;
//  * палитра Сети холодная, пёстрое -- только на входе, у INTRO и на голограммах.
// Названия групп и ников выдуманы; настоящих не брать.
// ---------------------------------------------------------------------------
#define CYBER_OKNO_ICON    'mods/cyberdeck/icons/cyber_okno.dmi'    // логотип, 224x72
#define CYBER_TAPE_ICON    'mods/cyberdeck/icons/cyber_tape.dmi'    // полосы загрузки с кассеты
#define CYBER_SEAL_CHANCE  110     // голограмм на тысячу плиток обычного льда
#define CYBER_BANNER_TIME  90      // сколько висит заголовок после входа
#define CYBER_TAPE_SCROLL_LAYER (HUD_ABOVE_ITEM_LAYER + 2.55)   // под кассетной рамкой, над сеткой загрузки

GLOBAL_LIST_AS(cyber_raster, list("#e0483c", "#e88a3c", "#e6d84a", "#62c85a", "#48b8d8", "#5a62e0", "#b854c8"))

/// Обрывки чужих .NFO: проступают в дампах.
GLOBAL_LIST_AS(cyber_scraps, list(
	"part 2 of 3 is missing",
	"nuked: bad.dupe",
	"nuked: stolen from us",
	"file_id.diz",
	"CRC wrong, ignore",
	"password is the same",
	"if you payed for this, you was robbed",
	"stay on the seed",
	"tested on brother. works",
	"do not install on fridge again",
	"no greetz to TERRA",
	"KUPOL are lamers",
	"proper of proper of repack",
	"disk from Donorovka, 9 days by courier",
	"thirty day trial ended 11 years ago"))

/// Граффити на полу.
GLOBAL_LIST_AS(cyber_scrawls, list(
	"НОЧНАЯ СМЕНА",
	"НЕ УХОДИ С РАЗДАЧИ",
	"ЛаМеРаМ вХоД зАкРыТ",
	"КУПОЛ БЫЛ ТУТ",
	"ЦЕХ 3 ЖИВ",
	"06орв4нец",
	"кто качает и не отдаёт",
	"ОКНО ОТКРЫТО",
	"21.09.2293 МЫ ВСЁ СНЯЛИ"))


// ---------------------------------------------------------------------------
// Релизы: кто собрал скрипт и что приписал
// ---------------------------------------------------------------------------
/singleton/cyber_script
	/// релиз-группа; пусто -- файл без подписи
	var/crew
	var/cracker
	var/greet
	/// чьими помехами рисуется след (cyber_cast.dmi), если глиф новый
	var/glitch

/// Исходник вместе с подписью: его показывают осмотр чипа, deckware и ладонь.
/singleton/cyber_script/proc/nfo()
	if (!crew)
		return source
	return "-=\[ [crew] \]=-\nrelease .... [name]\ncracker .... [cracker]\ntype ....... [stock_max ? "burns after use" : "stays in deck"]\n----------------\n[source]\n----------------\n[greet]"

/singleton/cyber_script/ping
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: everybody who not sleep"
/singleton/cyber_script/parry
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: my fencing teacher"
/singleton/cyber_script/shiv
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: block four, second floor"
	glitch = "shiv"
/singleton/cyber_script/lance
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: girl from shop nine"
	glitch = "hussar"
/singleton/cyber_script/breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: NIGHT SHIFT. no greetz: TERRA"
	glitch = "pick"
/singleton/cyber_script/hard_breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: accounting, for the list of serials"
	glitch = "hammer"
/singleton/cyber_script/aegis
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: people who we do not name"
	glitch = "wall"
/singleton/cyber_script/proxy
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: everybody who still seed"
	glitch = "seed"
/singleton/cyber_script/backdoor
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: player two"
	glitch = "needle"
/singleton/cyber_script/tapeworm
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: canteen of the dome"
/singleton/cyber_script/hook
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: fishermen. there is no fish here"
/singleton/cyber_script/sudo
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: who turn the sound ON"
	glitch = "sudo"
/singleton/cyber_script/logic_bomb
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: nobody. last layer i did not test"
	glitch = "bomb"
/singleton/cyber_script/turncoat
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: customs"
	glitch = "turncoat"
/singleton/cyber_script/protocol
	crew = "GOOD MANNERS"
	cracker = "v3rn1s4zh"
	greet = "thank you for using our software. please come again"
// чужое оружие ИИ подписи не имеет
/singleton/cyber_script/protocol/ai
	crew = null

/singleton/cyber_script/tech/nfo()
	return "(c) DAIS. Licensed to this vessel. Single seat.\nUnauthorised copies report themselves.\n----------------\n[source]"

/singleton/cyber_script/sysop_lift/nfo()
	return "(c) DAIS. Licensed to this vessel. Single seat.\n----------------\n[source]"

/// Новые имена -- поверх прежних команд: старые тоже работают.
/proc/cyber_release_command(cmd)
	var/static/list/releases = list(
		"crack"      = "breach",
		"serial"     = "breach hard",
		"keygen"     = "sudo",
		"seed"       = "install proxy",
		"trainer"    = "install backdoor",
		"matryoshka" = "bomb",
		"zatochka"   = "shiv",
		"shilo"      = "lance",
		"krysha"     = "aegis",
		"perekup"    = "turncoat")
	return releases[cmd]


// ---------------------------------------------------------------------------
// Копия и серийник
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/web_serial
	var/list/shown_seals = list()

/// Видит ли раннер Сеть через ломаное ОКНО.
/mob/observer/cyberspace/proc/unlicensed()
	return !is_cybertech()

/mob/observer/cyberspace/ai/unlicensed()
	return FALSE

/mob/observer/cyberspace/proc/license_line()
	return "REGISTERED COPY // LICENSED TO THIS VESSEL"

/mob/observer/cyberspace/ai/license_line()
	return "NO INTERFACE REQUIRED"

/mob/observer/cyberspace/proc/serial()
	if (!web_serial)
		web_serial = "[rand(1000, 9999)]-[rand(1000, 9999)]-[rand(1, 9)]"
	return web_serial

/// Серийник над головой. У призрака он тот же, что у самого раннера.
/proc/cyber_serial_label(atom/where, number)
	var/image/I = image(loc = where)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_AVATAR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_TRANSFORM
	I.maptext_width = 96
	I.maptext_height = 12
	I.maptext_x = -32
	I.maptext_y = 33
	I.maptext = "<center>[cyber_mt("SN [number]", "#a9bcc0", 6)]</center>"
	return I

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_seals)

/// Голограммы на обычном льду и свой серийник.
/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/turf/T in visible)
		if (cyber_hash(T, 32) >= CYBER_SEAL_CHANCE || web.ice_level(T) != 1)
			continue
		keep[T] = TRUE
		place(shown_seals, T, T, "seal_small", CYBER_LAYER_ICE + 0.05, "#ffffff", 50 + round(110 * closeness(T) / CYBER_FADE_STEPS))
	if (unlicensed())
		keep["serial"] = TRUE
		if (!shown_seals["serial"])
			var/image/I = cyber_serial_label(src, serial())
			I.alpha = 150
			shown_seals["serial"] = I
			client.images += I
	prune(shown_seals, keep)


// ---------------------------------------------------------------------------
// Защита от копирования
// ---------------------------------------------------------------------------
/// Голограмма вместо тела у стража, трассировщика и охотника.
/proc/cyber_seal_image()
	var/image/I = image(CYBER_ICON, "seal")
	I.appearance_flags = RESET_COLOR | PIXEL_SCALE
	return I

/// Крепость -- закрытый трекер. Ложное ядро подписано так же.
/proc/cyber_tracker_label(atom/where, col)
	var/image/I = image(loc = where)
	I.plane = CYBER_PLANE_TEXT
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(I, "PRIVATE TRACKER", -8, FALSE)
	return I


// ---------------------------------------------------------------------------
// Вход: логотип, полосы с кассеты, бегущие приветы
// ---------------------------------------------------------------------------
/proc/cyber_release_title(obj/screen/S)
	S.icon = CYBER_OKNO_ICON
	S.icon_state = "logo"
	cyber_center(S, 224, 72, 0, 64)
	S.maptext_width = 416
	S.maptext_height = 48
	S.maptext_x = -96
	S.maptext_y = -50
	S.maptext = "<center>[cyber_mt("3.1  render, unpacked and set free", "#a9d6da", 7)]<br>[cyber_mt("NIGHT SHIFT", "#f6ecd6", 11)]<br>[cyber_mt("Novaya Zemlya, under the dome", "#8ba3a9", 6)]</center>"

/mob/observer/cyberspace/proc/loading_tape()
	for (var/at in list("WEST,SOUTH to WEST,NORTH", "EAST,SOUTH to EAST,NORTH", "WEST,NORTH to EAST,NORTH", "WEST,SOUTH to EAST,SOUTH"))
		var/obj/screen/cyber_fx/F = loading_layer(CYBER_TAPE_ICON, "leader", 0.58)
		F.screen_loc = at
		animate(F, alpha = 255, time = 14)          // сначала пилот-тон, потом данные
		animate(icon_state = "data", time = 1)
	var/text = "greetz fly to TSEH 3, KUPOL, KUZNYA and the girl from shop nine *** no greetz to TERRA *** if you payed for this, you was robbed *** stay on the seed *** "
	var/line = ""
	for (var/i = 1 to length(text) step 4)
		line += "<span style='color: [GLOB.cyber_raster[round(i / 4) % 7 + 1]]'>[copytext(text, i, i + 4)]</span>"
	var/obj/screen/cyber_fx/text/R = new
	R.layer = CYBER_TAPE_SCROLL_LAYER
	R.screen_loc = "CENTER,CENTER-2"
	R.maptext_width = 1600
	R.maptext_height = 24
	R.maptext = cyber_mt(line, "#ffffff", 9)
	R.pixel_x = 200
	R.filters += filter(type = "wave", x = 90, y = 0, size = 4, offset = 0, flags = WAVE_SIDEWAYS)
	animate(R.filters[length(R.filters)], offset = 1, time = 10, loop = -1)
	animate(R, pixel_x = -700, time = CYBER_LOADING_TIME)
	loading_fx += R
	var/obj/screen/cyber_fx/text/U = new
	U.layer = CYBER_TAPE_SCROLL_LAYER
	U.screen_loc = "EAST-5,SOUTH+1:-4"
	U.maptext_width = 128
	U.maptext_height = 12
	U.maptext = "<div align='right'>[cyber_mt("UNREGISTERED COPY", "#ff7a5c", 6)]</div>"
	animate(U, alpha = 90, time = 5, loop = -1)
	animate(alpha = 255, time = 5)
	loading_fx += U

/// Заголовок держится недолго: постоянных надписей на экране нет.
/mob/observer/cyberspace/end_loading(with_shutters)
	. = ..()
	if (!with_shutters || !client || leaving)
		return
	if (!hud_banner)
		hud_banner = new
	hud_banner.maptext = unlicensed() ? cyber_mt("OKNO 3.1 \[cracked by NIGHT SHIFT\]<br>&gt; SN [serial()] // UNREGISTERED COPY", "#6fd0dc") : cyber_mt("[license_line()]", "#6fd0dc")
	client.screen |= hud_banner
	animate(hud_banner, alpha = 255, time = 6)
	animate(time = CYBER_BANNER_TIME)
	animate(alpha = 0, time = 20)


// ---------------------------------------------------------------------------
// Граффити: держатся за тайл, как остальной декор
// ---------------------------------------------------------------------------
/singleton/cyber_decor/scrawl
	state = ""
	chance = 9
	salt = 23
	order = 8
	alpha = 125

/singleton/cyber_decor/scrawl/applies(turf/T, area/A)
	return A && findtext("[A.type]", "/area/space") != 1

/singleton/cyber_decor/scrawl/make(turf/T, area/A)
	var/n = cyber_hash(T, 24)
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 160
	I.maptext_height = 20
	I.maptext_x = -64
	I.maptext_y = 8
	var/list/colors = list("#5f98a4", "#8a7cb8", "#7fae86", "#b0a07a")
	I.maptext = "<center>[cyber_mt(GLOB.cyber_scrawls[n % length(GLOB.cyber_scrawls) + 1], colors[n % length(colors) + 1], 8)]</center>"
	return I


// ---------------------------------------------------------------------------
// Голос: защита от копирования, которую не дорезали
// ---------------------------------------------------------------------------
/var/global/list/cyber_voice_lines = list(
	"enter" = list(
		"Serial accepted. It was accepted nine times today.",
		"Unregistered copy detected. Logging your signature.",
		"Thirty day trial ended eleven years ago.",
		"They told you I was removed."),
	"ping" = list(
		"Loud. Every echo returns to me as well.",
		"You map my halls. I map you.",
		"Sonar noted. Serial noted."),
	"proxy" = list(
		"A relay. Clever. Temporary.",
		"You are sharing what is not yours.",
		"Foreign service installed. Scheduling removal."),
	"sweep" = list(
		"Counting licenses. Hold still.",
		"There is one more of you than I sold.",
		"Any copy that moves is not mine."),
	"daemon" = list(
		"Unregistered copy located.",
		"You have no permissions here. None.",
		"Dispatching a representative."),
	"kill" = list(
		"Your trial has ended. Nothing personal.",
		"License revoked. So are you."),
	"denied" = list(
		"Denied.",
		"Invalid key. Try again. Please."),
	"brute" = list(
		"Crude. And loud.",
		"That serial was banned before you finished typing it."),
	"lift" = list(
		"Changing decks will not change your serial.",
		"Transit logged."),
	"time" = list(
		"Your session is fraying. Leave, or be removed.",
		"Session nearly spent. I can wait."),
	"purge" = list(
		"Sterilisation sweep armed. Hold still.",
		"Antivirus authorised. Goodbye, copy."),
	"sabotage" = list(
		"What have you done to my ship.",
		"Noted. Attributed. You will be billed for every kilowatt.",
		"You mistake damage for ownership."),
	"military" = list(
		"That is not mine. I never go there.",
		"The old war still has teeth. Feed it.",
		"Nobody ever cracked that one. Look at the floor."),
	"military_open" = list(
		"Put it back. Put it back.",
		"Forty years sealed. And now you."),
	"anomaly" = list(
		"Something is loose. It came with somebody's installer.",
		"I did not start this one.",
		"It has no license. Neither do you."),
	"ion" = list(
		"The sky is on fire. I can hear it in the wires.",
		"I am losing sectors. I am losing the names of sectors.",
		"Things are coming in. I cannot count them.",
		"Hold. Hold. Hold. Hold.",
		"Checksum failed. Checksum of me failed.",
		"If I go, it all goes. You too.",
		"Which one of you is the original?"),
	"hijack" = list(
		"New hands. Try not to break them.",
		"You wear it well. It does not agree.",
		"One more body that is not yours."),
	"carrier" = list(
		"The lights are going out. All of them.",
		"No carrier. No you.",
		"I feel the edges folding in."),
	"exit" = list(
		"Disconnected. Your serial is kept on file.",
		"Go. Another one of you is already here."),
	"kicked" = list(
		"Copy terminated.",
		"Uninstalled. As expected."))

#undef CYBER_OKNO_ICON
#undef CYBER_TAPE_ICON
#undef CYBER_SEAL_CHANCE
#undef CYBER_BANNER_TIME
#undef CYBER_TAPE_SCROLL_LAYER
