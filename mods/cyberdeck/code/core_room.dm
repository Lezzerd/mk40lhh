// ---------------------------------------------------------------------------
// ВНУТРИ КРЕПОСТИ.
//  КЛЮЧ. Дека кибертехника -- ключ от ядер: чёрный лёд крепостей его пропускает, мины, смола и
//    ложное ядро не трогают, у ядра открывается корень без тревоги. Служебные операции доступны,
//    саботаж -- нет: ключ подписан именем владельца. Сисоп в кресле умеет то же издалека.
//  УБРАНСТВО. Пол цвета отдела, вдоль стен стойки, к ядру сходятся шины данных, между ними
//    голограммы отдела; над самим ядром вращается нимб. Чистый декор, ничего не хранится.
//  ОБЕСТОЧИТЬ ОТДЕЛ. RUN BLACKOUT в любом ядре гасит APC этого отдела волной от ядра. Любой
//    инженер поднимет щиток вручную.
// ---------------------------------------------------------------------------
#define CYBER_KEY_ROOT_TIME   (5 MINUTES)
#define CYBER_BLACKOUT_TICKS  60              // тактов машин по 2 с
#define CYBER_BLACKOUT_WAVE   3               // тайлов в тик проходит темнота

// ---------------------------------------------------------------------------
// Ключ
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/core_key()
	return sysop || istype(deck, /obj/item/organ/internal/augment/active/cyberdeck/tech)

/// Корень по ключу: тихо и надолго.
/mob/observer/cyberspace/proc/key_access()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || get_dist(src, F.core) > CYBER_ACCESS_RANGE || !F.contains(src))
			continue
		root_fortress = F
		root_until = world.time + CYBER_KEY_ROOT_TIME
		cyber_title("KEY ACCEPTED", F.name, F.color, 14)
		cyber_ring(F.core, F.color, 7, 9)
		sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 30))
		console_print("CORE KEY :: [F.name]. Maintenance root for [CYBER_KEY_ROOT_TIME / 600] min, no alarm raised.", F.color)
		for (var/singleton/cyber_root_op/O in F.ops())
			if (!O.sabotage && !O.hacker_only)
				console_print("  [O.usage ? O.usage : O.id] -- [O.desc]", "#a0dce4")
		return
	console_error("No core within reach of the key.")

/datum/cyber_fortress/alarm(mob/observer/cyberspace/runner)
	if (runner && runner.core_key())
		return
	return ..()


// ---------------------------------------------------------------------------
// Убранство
// ---------------------------------------------------------------------------
/datum/cyber_fortress
	/// голограмма отдела в cyber_core.dmi
	var/prop = "cmd"
	/// что бормочут стойки
	var/list/chatter = list()

/datum/cyber_fortress/engineering
	prop = "eng"
	chatter = list("GRID 49.98 HZ", "SMES LOAD 71%", "COOLANT NOMINAL", "BREAKER MAP R7", "HULL STRESS OK")

/datum/cyber_fortress/medical
	prop = "med"
	chatter = list("BLOOD BANK O- LOW", "CLONE LOG EMPTY", "PATIENT 0 SEALED", "MORGUE 4/12", "TRIAGE QUEUE")

/datum/cyber_fortress/security
	prop = "sec"
	chatter = list("WARRANTS 3 OPEN", "BRIG LOG", "ARMORY SEAL OK", "WATCHLIST", "CAMERA BUS 14")

/datum/cyber_fortress/command
	prop = "cmd"
	chatter = list("COURSE LOCKED", "FLEET CIPHER", "CREW MANIFEST", "SELF-DESTRUCT: ARMABLE", "BOARD MEMO")

/datum/cyber_fortress/science
	prop = "sci"
	chatter = list("SAMPLE 0413 ALIVE", "TOXINS MIX #7", "ANOMALY INDEX", "PROTOTYPE QUEUE", "XENO TANKS OK")

/singleton/cyber_web
	/// отсек -> крепость, которая в нём стоит
	var/list/fortress_areas = list()

/datum/cyber_fortress/build(singleton/cyber_web/web)
	. = ..()
	if (. && area)
		web.fortress_areas[area] = src

/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (.)
		return
	var/datum/cyber_fortress/F = fortress_areas[T.loc]
	if (F)
		return BlendRGB("#0a1420", F.color, 0.55)

/singleton/cyber_decor/core
	state = ""
	chance = 1001                  // стоит на каждом тайле крепости
	salt = 23
	order = 1

/singleton/cyber_decor/core/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.fortress_areas[A] ? TRUE : FALSE

/singleton/cyber_decor/core/proc/piece(turf/T, piece_state, col, piece_alpha, layer_add = 0)
	var/image/I = image(CYBER_CORE_ICON, T, piece_state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR + layer_add
	I.color = col
	I.alpha = piece_alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	return I

/singleton/cyber_decor/core/make(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/cyber_fortress/F = web.fortress_areas[A]
	var/d = get_dist(T, F.core)
	var/roll = cyber_hash(T, 31)
	// стойки -- вдоль чёрного льда
	var/wall = 0
	for (var/dir in GLOB.cardinal)
		var/turf/N = get_step(T, dir)
		if (N && web.guards[N])
			wall = dir
			break
	if (wall && d > 1)
		var/tall = roll % 3 == 0
		var/image/R = piece(T, tall ? "tower" : "rack", tall ? BlendRGB(F.color, "#ffffff", 0.35) : F.color, 215, 0.3)
		R.pixel_x = (wall & EAST) ? 5 : ((wall & WEST) ? -5 : 0)
		R.pixel_y = (wall & NORTH) ? 8 : ((wall & SOUTH) ? -4 : 2)
		R.underlays += under(F.color, 70)
		if (roll < 380 && length(F.chatter))
			mutter(R, T, F, roll)
		return R
	// шины: прямые линии от ядра
	if (d > 0 && (T.x == F.core.x || T.y == F.core.y))
		var/image/C = piece(T, "conduit", F.color, 190)
		if (T.x == F.core.x)
			C.transform = turn(matrix(), T.y > F.core.y ? 90 : -90)
		else if (T.x > F.core.x)
			C.transform = turn(matrix(), 180)
		return C
	// вокруг ядра -- помост, дальше голограммы отдела вперемежку с плитами
	if (d >= 2 && (T.x + T.y) % 2)
		var/image/H = piece(T, F.prop, BlendRGB(F.color, "#ffffff", 0.2), 200, 0.3)
		H.underlays += under(F.color, 90)
		animate(H, alpha = 120, time = 14 + roll % 9, loop = -1, easing = SINE_EASING)
		animate(alpha = 210, time = 14 + roll % 9, easing = SINE_EASING)
		return H
	var/image/P = piece(T, "plate", F.color, 60)
	// свет расходится от ядра кругами
	var/late = 1 + min(d, 12) * 3
	animate(P, alpha = 60, time = late, loop = -1)
	animate(alpha = 200, time = 4)
	animate(alpha = 60, time = 14)
	animate(alpha = 60, time = 40 - late)
	return P

/singleton/cyber_decor/core/proc/under(col, under_alpha)
	var/image/U = image(CYBER_CORE_ICON, "plate")
	U.color = col
	U.alpha = under_alpha
	U.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	return U

/// Строчка над стойкой, время от времени гаснет.
/singleton/cyber_decor/core/proc/mutter(image/R, turf/T, datum/cyber_fortress/F, roll)
	var/image/M = image(loc = T)
	M.plane = CYBER_PLANE_TEXT
	M.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	M.alpha = 170
	M.maptext_width = 96
	M.maptext_height = 12
	M.maptext_x = -32
	M.maptext_y = 26
	M.maptext = "<center>[cyber_mt(F.chatter[roll % length(F.chatter) + 1], F.color, 6)]</center>"
	R.overlays += M


/mob/observer/cyberspace
	var/list/shown_halos = list()
	var/datum/cyber_fortress/inside_of

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_halos)

/// Нимб над ядром: два кольца крутятся навстречу.
/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || !visible[F.core])
			continue
		for (var/ring in list("halo", "halo_in"))
			var/key = "\ref[F]-[ring]"
			keep[key] = TRUE
			if (shown_halos[key])
				continue
			var/spin = (ring == "halo") ? 120 : -120
			var/image/I = image(CYBER_HALO_ICON, F.core, ring)
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_NODE - 0.1
			I.color = (ring == "halo") ? F.color : BlendRGB(F.color, "#ffffff", 0.5)
			I.pixel_x = -32
			I.pixel_y = -32
			I.alpha = 170
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			shown_halos[key] = I
			client.images += I
			var/time = (ring == "halo") ? 50 : 24
			animate(I, transform = turn(matrix(), spin), time = time, loop = -1)
			animate(transform = turn(matrix(), spin * 2), time = time)
			animate(transform = matrix(), time = time)
	prune(shown_halos, keep)

/// Вошёл в крепость -- её имя на весь экран.
/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	if (leaving || QDELETED(src) || !client)
		return
	var/turf/T = loc
	var/datum/cyber_fortress/F = isturf(T) ? web.fortress_areas[T.loc] : null
	if (F == inside_of)
		return
	inside_of = F
	if (F)
		cyber_title(F.name, core_key() ? "CORE KEY PRESENT" : "[F.dept]-CORE // UNAUTHORISED PROCESS", F.color, 16)
		sound_to(src, sound('sound/ambience/ambiservers.ogg', volume = 20))


// ---------------------------------------------------------------------------
// Саботаж: обесточить отдел
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/blackout
	id = "blackout"
	name = "department blackout"
	desc = "cut the power to every compartment of this department for two minutes"
	sabotage = TRUE
	heat = 35
	cooldown = 10 MINUTES

/// Отсеки отдела по началу пути.
/datum/cyber_fortress/proc/power_paths()
	switch (dept)
		if ("ENG")
			return list("/area/engineering")
		if ("MED")
			return list("/area/medical")
		if ("SEC")
			return list("/area/security")
		if ("CMD")
			return list("/area/bridge", "/area/command", "/area/crew_quarters/heads/captain")
		if ("SCI")
			return list("/area/rnd", "/area/science", "/area/research")
	return list()

/datum/cyber_fortress/proc/power_areas()
	. = list()
	var/list/paths = power_paths()
	for (var/area/A in world)
		if (!A.apc || !(A.apc.z in GLOB.using_map.station_levels))
			continue
		// камеру реактора не трогаем: потушить её -- уже не блэкаут, а взрыв
		if (findtext("[A.type]", "/area/engineering/engine_room") == 1)
			continue
		if (A == area)
			. += A
			continue
		for (var/path in paths)
			if (findtext("[A.type]", path) == 1)
				. += A
				break

/singleton/cyber_root_op/blackout/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/areas = F.power_areas()
	if (!length(areas))
		C.console_error("No breakers of this department answer.")
		return FALSE
	for (var/area/A in areas)
		var/obj/machinery/power/apc/P = A.apc
		var/wait = (P.z == F.core.z) ? round(get_dist(P, F.core) / CYBER_BLACKOUT_WAVE) : rand(10, 25)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_cut_power), P, F.color), wait + 1)
	C.sabotage_fx(F, "[F.dept] BLACKOUT", "[length(areas)] COMPARTMENTS // 0 kW")
	C.console_print("[length(areas)] breaker\s folded. The department goes dark, room by room.", CYBER_COLOR_BREACHED)
	log_and_message_admins("blacked out [F.dept] ([length(areas)] areas) via cyberdeck.", C)
	return TRUE

/proc/cyber_cut_power(obj/machinery/power/apc/P, col)
	if (QDELETED(P) || !P.operating)
		return
	cyber_malfunction_fx(P, col)
	P.flicker_lighting(3)
	P.energy_fail(CYBER_BLACKOUT_TICKS)

#undef CYBER_KEY_ROOT_TIME
#undef CYBER_BLACKOUT_TICKS
#undef CYBER_BLACKOUT_WAVE
