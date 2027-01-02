// ---------------------------------------------------------------------------
// СЕТЬ РУИН. Её давно никто не чинил, и в ней живёт тёмная сеть (darkweb.dm). Карты, где появляются игроки, не трогаем.
//
//  ЗАБРОШЕННАЯ ДАТА-КРЕПОСТЬ (den). Одна на руину. Устроена как военный сегмент (milbase.dm): лёд по периметру,
//    минное поле над ядром, файлы. Но не стирается по времени, лёд крепче, зарядов больше, права на ошибку меньше, снаружи
//    ходят сторожа, а внутри сидит ONION (guardians.dm): пока он жив, ядро не отвечает.
//    СПИТ, пока на карте нет живых игроков: ни одного сторожа и ни одного такта. Ушли все -- засыпает снова, раны
//    сторожей остаются.
//    В хранилище -- снаряжение антагонистов: одна вещь из главных (псионический усилитель, Morpheus 002, Rubicon),
//    одно оружие и два аугмента.
//  МУСОР. Вся сеть руины в ловушках: мины, архивные бомбы, скиммеры, приманки, смола, чёрный лёд на полу, стенах
//    и шлюзах. Права инфотехника здесь ничего не значат.
//      ZIP BOMB   видна; подошёл на два тайла -- распаковывается. Бьёт всех, сторожей тоже.
//      SKIMMER    скрыт (PING проявит); списывает с деки один готовый скрипт на полминуты.
//      ПРИМАНКА   выглядит обрывком исходника, но PING о ней молчит. Тронул -- клетка из льда и бомба внутри.
// ---------------------------------------------------------------------------
#define CYBER_DEN_RADIUS     4
#define CYBER_DEN_KILLERS    3
#define CYBER_DEN_CHECK      5               // раз в столько тактов сущностей (по 2 с) ищем людей
#define CYBER_DEN_DOZE       (1 MINUTE)      // столько ждёт после ухода последнего
#define CYBER_TRAP_PER       14              // тайлов пола на ловушку
#define CYBER_TRAP_MIN       10
#define CYBER_TRAP_MAX       90
#define CYBER_SPIKE_PER      28              // тайлов пола на глыбу чёрного льда
#define CYBER_SPIKE_MAX      50
#define CYBER_ZIP_FUSE       13
#define CYBER_SKIM_TIME      (30 SECONDS)
#define CYBER_BAIT_CAGE      (12 SECONDS)

// ---------------------------------------------------------------------------
// Где выездные карты
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// группы уровней, которые занимает каждая выездная карта
	var/list/away_sites = list()
	var/list/dens = list()
	/// "z" -> TRUE: уровни с ловушками
	var/list/wild_z = list()
	/// главные вещи, которые уже где-то лежат
	var/list/dealt_prizes = list()
	var/den_beat = 0

/datum/map_template/ruin/away_site/load_new_z(no_changeturf = TRUE)
	var/first = world.maxz + 1
	. = ..()
	if (!.)
		return
	var/list/zs = list()
	for (var/z = first to world.maxz)
		zs += z
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.away_sites += list(zs)
	if (GAME_STATE >= RUNLEVEL_GAME)         // поставили посреди раунда: начало раунда её уже не подхватит
		addtimer(new Callback(web, TYPE_PROC_REF(/singleton/cyber_web, settle_site), zs), 2 SECONDS)

/hook/roundstart/proc/cyber_start_dens()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/delay = 20 SECONDS
	for (var/list/zs in web.away_sites)
		addtimer(new Callback(web, TYPE_PROC_REF(/singleton/cyber_web, settle_site), zs), delay)
		delay += 10 SECONDS
	return TRUE

/// Засорить сеть выездной карты и поставить в ней крепость.
/singleton/cyber_web/proc/settle_site(list/zs)
	set waitfor = FALSE
	var/list/floors = list()
	var/list/walls = list()
	var/list/doors = list()
	for (var/area/A in world)
		if (!A.apc || QDELETED(A.apc) || !(A.apc.z in zs))
			continue
		for (var/turf/T in A)
			if (locate(/obj/machinery/door/airlock) in T)
				doors += T
			else if (istype(T, /turf/simulated/wall))
				walls += T
			else if (istype(T, /turf/simulated/floor) && can_enter(T))
				floors += T
			CHECK_TICK
	if (length(floors) < 40)                 // сети здесь нет
		return
	for (var/z in zs)
		wild_z["[z]"] = TRUE
	place_den(zs, floors)
	litter(floors, walls, doors)

/// Найти крепости место: большую, не вышло -- поменьше.
/singleton/cyber_web/proc/place_den(list/zs, list/floors)
	for (var/list/try_it in list(list(CYBER_DEN_RADIUS, FALSE, 250), list(CYBER_DEN_RADIUS - 1, FALSE, 250), list(CYBER_DEN_RADIUS - 1, TRUE, 150)))
		for (var/i = 1 to try_it[3])
			var/turf/T = pick(floors)
			if (raise_den(T, zs, try_it[1], try_it[2]))
				return TRUE
			CHECK_TICK
	log_debug("CYBERSPACE: no room for a data fortress on z [jointext(zs, ", ")].")
	return FALSE

/singleton/cyber_web/proc/raise_den(turf/T, list/zs, radius = CYBER_DEN_RADIUS, force = FALSE)
	if (!force && ((locate(/obj/machinery/power/apc) in range(radius, T)) || istype(T.loc, /area/shuttle)))   // войти в Сеть сразу внутри нельзя
		return null
	var/list/site = milbase_site(T, force, radius)
	if (!site)
		return null
	var/datum/cyber_fortress/military/den/D = new
	D.zs = zs
	D.radius = radius
	D.setup(src, T, site)
	dens += D
	for (var/mob/observer/cyberspace/R in runners)
		R.refresh_view(TRUE)
	cyber_log("An abandoned data fortress stands here.", null, T)
	return D


// ---------------------------------------------------------------------------
// Крепость
// ---------------------------------------------------------------------------
/datum/cyber_fortress/military/den
	name = "ABANDONED DATA FORTRESS"
	label = "NO OWNER"
	dept = "DARK"
	color = CYBER_COLOR_DARK
	faction = "DARK"
	ice = 5
	life = INFINITY
	traps = 4
	field_mines = 14
	field_strikes = 2
	var/list/zs = list()
	var/radius = CYBER_DEN_RADIUS
	var/awake = FALSE
	var/doze_at = 0
	/// кто ещё жив: тип -> прочность (0 -- цел)
	var/list/garrison
	/// они же, пока крепость не спит
	var/list/guardians = list()

/datum/cyber_fortress/military/den/New()
	..()
	garrison = initial_garrison()

/datum/cyber_fortress/military/den/proc/initial_garrison()
	return list(
		/datum/cyber_anomaly/guardian/onion = 0,
		/datum/cyber_anomaly/guardian/escrow = 0,
		/datum/cyber_anomaly/guardian/contract = 0,
		/datum/cyber_anomaly/guardian/ransom = 0)

/datum/cyber_fortress/military/den/deal_files(singleton/cyber_web/web)
	var/list/prizes = list()
	var/list/spare = list()
	var/list/arms = list()
	var/list/augments = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction != faction || !M.build_path)      // сам тип dark -- заготовка
			continue
		if (M.arms)
			arms[M] = M.weight
		else if (!M.prize)
			augments[M] = M.weight
		else if (M in web.dealt_prizes)
			spare[M] = M.weight
		else
			prizes[M] = M.weight
	var/singleton/cyber_mil_file/P = pickweight(length(prizes) ? prizes : spare)
	files += P
	web.dealt_prizes |= P
	files += pickweight(arms)
	for (var/i = 1 to 2)
		var/singleton/cyber_mil_file/M = pickweight(augments)
		augments -= M
		files += M

/datum/cyber_fortress/military/den/alarm(mob/observer/cyberspace/runner)
	if (collapsed || !runner)
		return
	for (var/datum/cyber_anomaly/guardian/G in guardians)
		G.provoke(runner)
	var/key = "\ref[runner]"
	if (alarmed[key] > world.time)
		return
	alarmed[key] = world.time + 40 SECONDS
	runner.console_error("[name]: somebody is still home.")
	sound_to(runner, sound('sound/effects/siren.ogg', volume = 25))
	runner.purge_flash()
	for (var/i = 1 to CYBER_DEN_KILLERS)
		runner.spawn_killer(src)

/datum/cyber_fortress/military/den/sealed_by()
	for (var/datum/cyber_anomaly/guardian/onion/O in guardians)
		if (!O.dead)
			return "The core does not answer. Something in here answers for it."

/// Себя крепость не стирает: поле раскладывается заново, а все сторожа, и убитые тоже, возвращаются.
/datum/cyber_fortress/military/den/lockout(mob/observer/cyberspace/runner)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	strikes = 0
	cells = null
	charges = null
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.petal_anchor == core)
			R.close_petals()
		if (R.z == core.z && get_dist(R, core) <= 14)
			R.cyber_title("LOCKOUT", "STARTING OVER", color)
			R.cyber_ring(core, color, 12, 14)
			sound_to(R, sound('sound/effects/cascade.ogg', volume = 35))
	garrison = initial_garrison()
	muster(web)
	alarmed -= "\ref[runner]"
	alarm(runner)
	runner.defense_burn(16, 4, "CHARGE", 0)

/datum/cyber_fortress/military/den/collapse(reason, backlash = TRUE)
	if (collapsed)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.dens -= src
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		G.vanish()
	return ..()

/datum/cyber_fortress/military/den/proc/wake(singleton/cyber_web/web)
	if (awake || collapsed)
		return
	awake = TRUE
	muster(web)

/// Вывести всех, кто в списке живых, но ещё не стоит на месте.
/datum/cyber_fortress/military/den/proc/muster(singleton/cyber_web/web)
	var/list/missing = garrison.Copy()
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		if (G.dead)                          // ещё гаснет: чтобы не вычеркнул нового
			guardians -= G
			G.den = null
		else
			missing -= G.type
	for (var/path in missing)
		var/turf/T = post_for(web, path)
		if (!T)
			continue
		var/datum/cyber_anomaly/guardian/G = web.spawn_anomaly(path, T, TRUE)
		if (!G)
			continue
		G.den = src
		guardians += G
		if (garrison[path])
			G.hp = garrison[path]
			var/datum/cyber_anomaly/guardian/onion/O = G
			if (istype(O))
				O.set_layer()

/datum/cyber_fortress/military/den/proc/doze()
	awake = FALSE
	for (var/datum/cyber_anomaly/guardian/G in guardians.Copy())
		if (!G.dead)
			garrison[G.type] = G.hp
			qdel(G)

/// Хозяин -- внутри, остальные -- вокруг.
/datum/cyber_fortress/military/den/proc/post_for(singleton/cyber_web/web, path)
	var/list/spots = list()
	var/inside = ispath(path, /datum/cyber_anomaly/guardian/onion)
	for (var/turf/T in range(radius + 5, core))
		if (inside ? (!interior[T] || T == core) : get_dist(T, core) < radius + 2)
			continue
		if (web.anomaly_turf_ok(T) && web.can_enter(T) && !web.guards[T])
			spots += T
	return length(spots) ? pick(spots) : null

/datum/cyber_fortress/military/den/proc/den_tick(singleton/cyber_web/web, list/peopled)
	if (world.time >= expire)
		collapse("nothing left to guard.")
		return
	if (!peopled)
		return
	for (var/z in zs)
		if (peopled["[z]"])
			doze_at = world.time + CYBER_DEN_DOZE
			wake(web)
			return
	if (awake && world.time >= doze_at)
		doze()

/// "z" -> TRUE: где сейчас есть живые игроки. Раннер -- там, где его тело.
/singleton/cyber_web/proc/peopled_levels()
	. = list()
	for (var/mob/living/M in GLOB.living_players)
		if (M.client && M.stat != DEAD)
			.["[get_z(M)]"] = TRUE
	for (var/mob/observer/cyberspace/R in runners)
		.["[R.z]"] = TRUE
		if (R.body)
			.["[get_z(R.body)]"] = TRUE

/singleton/cyber_web/anomaly_tick()
	. = ..()
	if (!length(dens))
		return
	var/list/peopled
	if (++den_beat >= CYBER_DEN_CHECK)
		den_beat = 0
		peopled = peopled_levels()
	for (var/datum/cyber_fortress/military/den/D in dens.Copy())
		D.den_tick(src, peopled)


// ---------------------------------------------------------------------------
// Что лежит в хранилище
// ---------------------------------------------------------------------------
/singleton/cyber_mil_file
	/// главная вещь заброшенной крепости: такая там ровно одна
	var/prize = FALSE
	/// оружие: тоже ровно одно
	var/arms = FALSE

/singleton/cyber_mil_file/dark
	faction = "DARK"

/singleton/cyber_mil_file/dark/psi_amp
	name = "Psionic amplifier"
	build_path = /obj/item/clothing/head/helmet/space/psi_amp/lesser
	materials = list(MATERIAL_STEEL = 10000, MATERIAL_SILVER = 6000, MATERIAL_DIAMOND = 5000, MATERIAL_PHORON = 6000)
	prize = TRUE

/singleton/cyber_mil_file/dark/core002
	name = "Morpheus 002 cyberdeck"
	build_path = /obj/item/device/augment_implanter/cyberdeck/core002
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 6000, MATERIAL_GOLD = 8000, MATERIAL_DIAMOND = 5000)
	prize = TRUE

/singleton/cyber_mil_file/dark/rubicon
	name = "Rubicon cyberdeck"
	build_path = /obj/item/device/augment_implanter/cyberdeck/rubicon
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 6000, MATERIAL_SILVER = 8000, MATERIAL_PHORON = 5000)
	prize = TRUE

/singleton/cyber_mil_file/dark/energy_sword
	name = "Energy sword"
	build_path = /obj/item/melee/energy/sword
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GOLD = 3000, MATERIAL_DIAMOND = 4000, MATERIAL_PHORON = 2000)
	arms = TRUE

/singleton/cyber_mil_file/dark/crossbow
	name = "Energy crossbow"
	build_path = /obj/item/gun/energy/crossbow
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 4000, MATERIAL_URANIUM = 2000)
	arms = TRUE

/singleton/cyber_mil_file/dark/nuclear_gun
	name = "Self-charging energy gun"
	build_path = /obj/item/gun/energy/gun/nuclear
	materials = list(MATERIAL_STEEL = 14000, MATERIAL_GLASS = 3000, MATERIAL_GOLD = 4000, MATERIAL_URANIUM = 6000)
	arms = TRUE
	weight = 7

/singleton/cyber_mil_file/dark/incendiary
	name = "Incendiary laser"
	build_path = /obj/item/gun/energy/incendiary_laser
	materials = list(MATERIAL_STEEL = 12000, MATERIAL_GLASS = 4000, MATERIAL_DIAMOND = 2000, MATERIAL_PHORON = 5000)
	arms = TRUE
	weight = 7

/singleton/cyber_mil_file/dark/flechette
	name = "Flechette gauss gun"
	build_path = /obj/item/gun/magnetic/railgun/flechette
	materials = list(MATERIAL_STEEL = 20000, MATERIAL_PLASTEEL = 6000, MATERIAL_SILVER = 5000, MATERIAL_DIAMOND = 4000)
	arms = TRUE
	weight = 4

/singleton/cyber_mil_file/dark/wrist_blade
	name = "Wrist blade CBM"
	build_path = /obj/item/device/augment_implanter/wrist_blade
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_SILVER = 2000, MATERIAL_DIAMOND = 1000)

/singleton/cyber_mil_file/dark/shotgun
	name = "Pop-out shotgun CBM"
	build_path = /obj/item/device/augment_implanter/popout_shotgun
	materials = list(MATERIAL_STEEL = 9000, MATERIAL_PLASTEEL = 2000, MATERIAL_SILVER = 1500)
	weight = 7

/singleton/cyber_mil_file/dark/powerfist
	name = "Concealed powerfist CBM"
	build_path = /obj/item/device/augment_implanter/powerfist
	materials = list(MATERIAL_STEEL = 10000, MATERIAL_PLASTEEL = 3000, MATERIAL_GOLD = 1500)
	weight = 7

/singleton/cyber_mil_file/dark/knuckles
	name = "Cyberknuckles CBM"
	build_path = /obj/item/device/augment_implanter/knuckles
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_SILVER = 1000)

/singleton/cyber_mil_file/dark/binoculars
	name = "Adaptive binoculars CBM"
	build_path = /obj/item/device/augment_implanter/adaptive_binoculars
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 1000)

/singleton/cyber_mil_file/dark/air_system
	name = "Internal air system CBM"
	build_path = /obj/item/device/augment_implanter/internal_air_system
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1000)


// ---------------------------------------------------------------------------
// Мусор
// ---------------------------------------------------------------------------
/singleton/cyber_web/proc/litter(list/floors, list/walls, list/doors)
	var/list/free = list()
	for (var/turf/T in floors)
		// у APC входят в Сеть: первые шаги должны быть чистыми
		if (!guards[T] && !fortress_turfs[T] && !(locate(/obj/machinery/power/apc) in range(2, T)))
			free += T
		CHECK_TICK
	var/static/list/kinds = list(
		/datum/cyber_defense/mine = 38,
		/datum/cyber_defense/zip = 24,
		/datum/cyber_defense/skimmer = 16,
		/datum/cyber_defense/tar = 12,
		/datum/cyber_defense/bait = 10)
	for (var/i = 1 to clamp(round(length(free) / CYBER_TRAP_PER), CYBER_TRAP_MIN, CYBER_TRAP_MAX))
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		var/path = pickweight(kinds)
		add_defense(path, T)
		if (ispath(path, /datum/cyber_defense/tar))
			for (var/turf/N in orange(1, T))
				if ((N in free) && prob(70))
					add_defense(path, N)
					free -= N
		CHECK_TICK
	// глыбы: стоят особняком, поэтому дороги не перекрывают
	for (var/i = 1 to min(round(length(free) / CYBER_SPIKE_PER), CYBER_SPIKE_MAX))
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		var/alone = !defenses[T] && ice_fits(T)
		for (var/turf/N in orange(1, T))
			if (!can_enter(N) || guards[N])
				alone = FALSE
				break
		if (alone)
			guards[T] = 3
		CHECK_TICK
	for (var/turf/T in walls)
		if (!guards[T] && prob(30))
			guards[T] = 3
	for (var/turf/T in doors)
		if (!guards[T] && !fortress_turfs[T] && prob(12) && !(locate(/obj/machinery/power/apc) in range(3, T)))
			guards[T] = 3
	view_rev++

/// Раннер оказался в двух тайлах.
/datum/cyber_defense/proc/approached(mob/observer/cyberspace/C)
	return

/// Щелчок вплотную. TRUE -- больше щелчок никому не нужен.
/datum/cyber_defense/proc/touched(mob/observer/cyberspace/C)
	return FALSE

// --- ZIP BOMB ---
/datum/cyber_defense/zip
	name = "zip bomb"
	kind = "zip"
	var/armed = FALSE

/datum/cyber_defense/zip/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "trap_bomb")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = "#c9772c"
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
	return I

/datum/cyber_defense/zip/stepped(mob/observer/cyberspace/C)
	approached(C)

/datum/cyber_defense/zip/approached(mob/observer/cyberspace/C)
	if (armed || !spot)
		return
	armed = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z != spot.z || get_dist(R, spot) > 14)
			continue
		R.tile_warning(range(2, spot), "#c9772c", CYBER_ZIP_FUSE)
		sound_to(R, sound('sound/machines/defib_charge.ogg', volume = 30))
		var/image/I = R.shown_defenses[src]
		if (I)
			animate(I, transform = matrix(1.8, 0, 0, 0, 1.8, 0), color = "#ffffff", time = CYBER_ZIP_FUSE)
	addtimer(new Callback(src, PROC_REF(unpack)), CYBER_ZIP_FUSE)

/datum/cyber_defense/zip/proc/unpack()
	if (QDELETED(src) || !spot)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = spot
	qdel(src)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.mine_blast_fx(T)
		if (R.z == T.z && get_dist(R, T) <= 12)
			sound_to(R, cyber_tone('sound/effects/Explosion1.ogg', volume = 35, frequency = 1.3))
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (!A.dead && A.spot && A.spot.z == T.z && get_dist(A.spot, T) <= 2)
			A.hurt(8 / A.armor)
	// содержимое липнет к полу
	for (var/turf/N in range(1, T))
		if (web.can_enter(N) && prob(60))
			web.add_defense(/datum/cyber_defense/tar, N, null, null, 20 SECONDS)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!R.leaving && !R.web_suspended && !length(R.loading_fx) && R.z == T.z && get_dist(R, T) <= 2 && !R.deflects(T))
			R.stun_to(world.time + 4)
			R.defense_burn(get_dist(R, T) ? 16 : 24, 5, "ZIP BOMB", 8)
		if (!QDELETED(R) && !R.leaving)
			R.refresh_view(TRUE)

// --- SKIMMER ---
/datum/cyber_defense/skimmer
	name = "skimmer"
	kind = "skimmer"
	hidden = TRUE

/datum/cyber_defense/skimmer/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "mine")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = "#5ad0ff"
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(1, 0, 0, 0, 0.35, 0)
	return I

/datum/cyber_defense/skimmer/stepped(mob/observer/cyberspace/C)
	qdel(src)
	C.command_flash()
	sound_to(C, sound('sound/machines/buzz-two.ogg', volume = 35))
	var/list/ready = list()
	for (var/singleton/cyber_script/S in C.deck?.scripts)
		if (C.script_ready_at(S) <= world.time)
			ready += S
	if (length(ready))
		var/singleton/cyber_script/S = pick(ready)
		C.cooldowns["[S.type]"] = world.time + CYBER_SKIM_TIME
		C.console_error("SKIMMER: [S.name] has been charged to this deck.")
	C.defense_burn(8, 1, "SKIMMER", 6)

// --- ПРИМАНКА ---
/datum/cyber_defense/bait
	name = "bait"
	kind = "bait"

/datum/cyber_defense/bait/make_image(mob/observer/cyberspace/C)
	return C.schematic_image(spot)

/datum/cyber_defense/bait/stepped(mob/observer/cyberspace/C)
	snap(C)

/datum/cyber_defense/bait/touched(mob/observer/cyberspace/C)
	snap(C)
	return TRUE

/datum/cyber_defense/bait/proc/snap(mob/observer/cyberspace/C)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = spot
	qdel(src)
	for (var/turf/N in range(4, T))
		if (get_dist(N, T) == 4)
			web.raise_temp_ice(N, CYBER_BAIT_CAGE)
	var/datum/cyber_defense/zip/Z = web.add_defense(/datum/cyber_defense/zip, T)
	Z?.approached(C)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z == T.z && get_dist(R, T) <= 14)
			sound_to(R, sound('sound/machines/BoltsDown.ogg', volume = 45))
			R.refresh_view(TRUE)
	C.console_error("404: THERE WAS NEVER ANYTHING HERE.")
	C.expose(10)

/// Всё, что шевелится рядом с раннером на выездной карте.
/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src) || !web.wild_z["[z]"])
		return
	for (var/turf/T in range(2, src))
		var/datum/cyber_defense/D = web.defenses[T]
		D?.approached(src)

#undef CYBER_DEN_RADIUS
#undef CYBER_DEN_KILLERS
#undef CYBER_DEN_CHECK
#undef CYBER_DEN_DOZE
#undef CYBER_TRAP_PER
#undef CYBER_TRAP_MIN
#undef CYBER_TRAP_MAX
#undef CYBER_SPIKE_PER
#undef CYBER_SPIKE_MAX
#undef CYBER_ZIP_FUSE
#undef CYBER_SKIM_TIME
#undef CYBER_BAIT_CAGE
