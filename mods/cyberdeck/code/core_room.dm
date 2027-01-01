// ---------------------------------------------------------------------------
// ВНУТРИ КРЕПОСТИ.
//  КЛЮЧ. Дека кибертехника -- ключ от ядер: чёрный лёд крепостей его пропускает, мины и
//    смола не трогают, у ядра открывается корень без тревоги. Служебные операции доступны,
//    саботаж -- нет: ключ подписан именем владельца. Сисоп в кресле умеет то же издалека.
//  УБРАНСТВО. Пол цвета отдела, редкие стойки вдоль стен, тусклые шины сходятся к ядру. Середина комнаты пустая:
//    видно должно быть ядро и то, что вокруг него ходит. Новых украшений сюда не добавлять.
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
	if (wall && d > 2 && roll % 4 == 0)
		var/image/R = piece(T, roll % 3 ? "rack" : "tower", F.color, 130, 0.3)
		R.pixel_x = (wall & EAST) ? 5 : ((wall & WEST) ? -5 : 0)
		R.pixel_y = (wall & NORTH) ? 8 : ((wall & SOUTH) ? -4 : 2)
		return R
	// шины: прямые линии от ядра
	if (d > 0 && (T.x == F.core.x || T.y == F.core.y))
		var/image/C = piece(T, "conduit", F.color, 90)
		if (T.x == F.core.x)
			C.transform = turn(matrix(), T.y > F.core.y ? 90 : -90)
		else if (T.x > F.core.x)
			C.transform = turn(matrix(), 180)
		return C
	return image(loc = T)                 // пусто, но место занято: обычный декор Сети сюда не лезет


/mob/observer/cyberspace
	var/list/shown_halos = list()
	var/datum/cyber_fortress/inside_of

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_halos)

/// Нимб над ядром: одно тусклое кольцо, медленно.
/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || !visible[F.core])
			continue
		for (var/ring in list("halo"))
			var/key = "\ref[F]-[ring]"
			keep[key] = TRUE
			if (shown_halos[key])
				continue
			var/image/I = image(CYBER_HALO_ICON, F.core, ring)
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_NODE - 0.1
			I.color = F.color
			I.pixel_x = -32
			I.pixel_y = -32
			I.alpha = 90
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			shown_halos[key] = I
			client.images += I
			var/time = 70
			animate(I, transform = turn(matrix(), 120), time = time, loop = -1)
			animate(transform = turn(matrix(), 240), time = time)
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
	cyber_log("blacked out [F.dept] ([length(areas)] areas) via cyberdeck.", C)
	return TRUE

/proc/cyber_cut_power(obj/machinery/power/apc/P, col)
	if (QDELETED(P) || !P.operating)
		return
	cyber_malfunction_fx(P, col)
	P.cyber_flicker(3)
	P.energy_fail(CYBER_BLACKOUT_TICKS)

#undef CYBER_KEY_ROOT_TIME
#undef CYBER_BLACKOUT_TICKS
#undef CYBER_BLACKOUT_WAVE
