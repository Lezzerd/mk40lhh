// ---------------------------------------------------------------------------
// КИБЕРДЕКА: жизнь раннера: сущности, военные сегменты, бэкдоры, руки и лепестки, импланты, заметность, сигнал.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «milbase»           военные сегменты: охотники, кража чертежей
//   «anomaly»           сетевые сущности и QUARANTINE
//   «network»           покрытие NTNet, полёт над пустотой, портативная нет-станция
//   «tapeworm»          червь: тихая дыра во льду и шрам с подписью деки
//   «backdoor»          бэкдоры: управление устройством из реального мира
//   «schematics»        схематики скриптов, ботнет, сборка
//   «puppets»           перехват машин: боты, борги-оболочки, экзокостюмы
//   «hands»             орбита скриптов, бросок, скрипт в ладони, шнур выхода
//   «quirks»            эксперименты: причуда заряда (жребий раунда)
//   «petals»            лепестки действий на устройствах, лифтах, ядрах; портал
//   «minefield»         сапёр на ядре военного сегмента
//   «presence»          состояние раннера на его аватаре и ход взлома на целях
//   «cipher»            неизвестный код и его расшифровка в deckware
//   «deckware»          дека за компьютером: гнёзда, дискеты, сборка; программа NTOS и кабель нейропорта
//   «body_ice»          лёд имплантов: виды, ответы раннеру, дискеты, лёд при появлении
//   «hackfx»            как взлом имплантов выглядит в Сети и в реальном мире
//   «infestation»       повадки сущностей: охота, гнёзда, укусы имплантов
//   «overclock»         разгон органов и протезов: бонусы и расплата
//   «reconfig_table»    стол реконфигурации, сервисный датаджек, расстановка
//   «sources»           исходники скриптов -- единственная справка по командам
//   «countersec»        против охраны баз данных: TURNCOAT
//   «admin_deck»        админская дека: неуязвимая, со всеми скриптами
//   «perception»        рыбий глаз, перегрузка восприятия, обрывки чужой памяти
//   «immune»            иммунитет Сети: заметность, обход, демоны, ликвидация
//   «targets»           выбор цели, если на тайле их несколько
//   «castfx»            маленький глитч там, где скрипт сработал
//   «signal»            плохой сигнал и ионная аномалия
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «milbase»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВОЕННЫЕ СЕГМЕНТЫ. "Сьерра" -- бывший военный корабль, и в её сети ещё всплывают
// архивы флота ЦПСС: только на палубах корабля, на выездах их нет. Хранилища "Гефеста"
// (faction = "HEPH") сами пока не появляются. Сегмент возникает в случайном месте палубы,
// где есть раннеры, и живёт CYBER_MIL_LIFE. Потом он стирает себя вместе с добычей.
//
//  1. ПЕРИМЕТР -- квадрат 7x7 из военного льда (уровень 4, крепче чёрного). TAPEWORM
//     прогрызает его долго.
//  2. ОХОТНИКИ -- летальный лёд: удар жжёт деку и мозг.
//  3. ЗАМОК -- минное поле над ядром («minefield»), одно на всех. Три подрыва -- сегмент стирает себя.
//  4. ХРАНИЛИЩЕ -- TAKE <n>: стоять у ядра CYBER_MIL_TAKE_TIME. На каждую кражу -- охотник.
//  5. ВЫНОС -- файлы лежат в деке. Чистый выход их сохраняет, разрыв связи портит.
//     Дальше программа deckware («deckware») пишет их на дискету или кристалл,
//     а с дискеты их печатает автолат.
//
// Оказался внутри, когда сегмент схлопнулся, -- тяжёлый ожог деки и мозга.
// ---------------------------------------------------------------------------
#define CYBER_MIL_LIFE        (7 MINUTES)
#define CYBER_MIL_FIRST_MIN   (2 MINUTES)    // от первого входа раннера в Сеть
#define CYBER_MIL_FIRST_MAX   (5 MINUTES)
#define CYBER_MIL_GAP_MIN     (8 MINUTES)    // между сегментами
#define CYBER_MIL_GAP_MAX     (15 MINUTES)
#define CYBER_MIL_RADIUS      3
#define CYBER_MIL_KILLERS     2              // охотников на тревогу
#define CYBER_MIL_ALARM_GAP   (25 SECONDS)
#define CYBER_MIL_TAKE_TIME   (8 SECONDS)
#define CYBER_MIL_FILE_SIZE   8              // GQ: на обычный кристалл влезает два чертежа

// ---------------------------------------------------------------------------
// Чертежи. Создаются на лету, а не подтипами /datum/design: иначе они попали бы в
// общий список RnD и в случайные диски выездных карт.
// ---------------------------------------------------------------------------
/singleton/cyber_mil_file
	var/name
	var/faction            // "FLEET" или "HEPH"
	var/build_path
	var/list/materials
	/// вместо чертежа в хранилище лежит исходник: тип /singleton/cyber_script, его надо собирать
	var/source
	/// шанс попасть в хранилище; чем меньше, тем ценнее
	var/weight = 10
	var/datum/design/design

/// Код в хранилище лежит шифровкой («cipher»), чертежи подписаны.
/singleton/cyber_mil_file/proc/label()
	return source ? "Encrypted archive" : name

/singleton/cyber_mil_file/proc/get_design()
	if (design)
		return design
	var/datum/design/D = new
	D.name = name
	D.shortname = name
	var/obj/item/I = build_path
	D.item_name = initial(I.name)
	D.desc = "[faction == "DARK" ? "Blueprint of no known origin" : "Recovered [faction == "FLEET" ? "SCG Fleet" : "Hephaestus Industries"] military blueprint"]. [initial(I.desc)]"
	D.id = "mil_[ckey(name)]"
	D.build_path = build_path
	D.build_type = PROTOLATHE
	D.materials = materials
	D.category = list("Military")
	D.time = 40
	D.AssembleDesignUIData()
	var/datum/computer_file/binary/design/F = new
	F.design = D
	F.on_design_set()
	F.size = CYBER_MIL_FILE_SIZE
	D.file = F
	design = D
	return D

/singleton/cyber_mil_file/pulse_pistol
	name = "Pulse pistol M-20"
	faction = "FLEET"
	build_path = /obj/item/gun/energy/pulse_rifle/pistol
	materials = list(MATERIAL_STEEL = 12000, MATERIAL_GOLD = 4000, MATERIAL_DIAMOND = 3000, MATERIAL_URANIUM = 2000)
	weight = 6

/singleton/cyber_mil_file/pulse_carbine
	name = "Pulse carbine M-22"
	faction = "FLEET"
	build_path = /obj/item/gun/energy/pulse_rifle/carbine
	materials = list(MATERIAL_STEEL = 20000, MATERIAL_PLASTEEL = 6000, MATERIAL_GOLD = 6000, MATERIAL_DIAMOND = 6000, MATERIAL_URANIUM = 4000)
	weight = 2

/singleton/cyber_mil_file/marksman
	name = "Marksman laser LR-9"
	faction = "FLEET"
	build_path = /obj/item/gun/energy/sniperrifle
	materials = list(MATERIAL_STEEL = 16000, MATERIAL_GLASS = 6000, MATERIAL_DIAMOND = 6000, MATERIAL_URANIUM = 4500)
	weight = 6

/singleton/cyber_mil_file/xray
	name = "X-ray carbine XR-4"
	faction = "FLEET"
	build_path = /obj/item/gun/energy/xray
	materials = list(MATERIAL_STEEL = 14000, MATERIAL_GLASS = 4000, MATERIAL_SILVER = 3000, MATERIAL_URANIUM = 4000)
	weight = 8

/singleton/cyber_mil_file/reflex
	name = "Reflex booster, marine issue"
	faction = "FLEET"
	build_path = /obj/item/organ/internal/augment/boost/reflex
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 2000, MATERIAL_GOLD = 1000)

/singleton/cyber_mil_file/gunlink
	name = "Gunnery link, marine issue"
	faction = "FLEET"
	build_path = /obj/item/organ/internal/augment/boost/shooting
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 2000, MATERIAL_GOLD = 1000)

/singleton/cyber_mil_file/armor
	name = "Subdermal plating, boarding issue"
	faction = "FLEET"
	build_path = /obj/item/organ/internal/augment/armor
	materials = list(MATERIAL_STEEL = 10000, MATERIAL_PLASTEEL = 5000, MATERIAL_SILVER = 1500)

/singleton/cyber_mil_file/sandevistan
	name = "Sandevistan prototype"
	faction = "HEPH"
	build_path = /obj/item/organ/internal/augment/active/sandevistan
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GOLD = 5000, MATERIAL_DIAMOND = 4000, MATERIAL_PHORON = 3000)
	weight = 3

/singleton/cyber_mil_file/monowire
	name = "Monowire forearm"
	faction = "HEPH"
	build_path = /obj/item/organ/internal/augment/active/item/monowire
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_SILVER = 3000, MATERIAL_DIAMOND = 2000)
	weight = 7

/singleton/cyber_mil_file/popout_shotgun
	name = "Forearm shotgun HI-12"
	faction = "HEPH"
	build_path = /obj/item/organ/internal/augment/active/item/popout_shotgun
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_PLASTEEL = 2000, MATERIAL_SILVER = 1500)

/singleton/cyber_mil_file/nanounit
	name = "Combat nanounit swarm"
	faction = "HEPH"
	build_path = /obj/item/organ/internal/augment/active/nanounit
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 4000, MATERIAL_URANIUM = 2000)
	weight = 5

/singleton/cyber_mil_file/railgun
	name = "Railgun HI-88"
	faction = "HEPH"
	build_path = /obj/item/gun/magnetic/railgun
	materials = list(MATERIAL_STEEL = 20000, MATERIAL_PLASTEEL = 6000, MATERIAL_GOLD = 6000, MATERIAL_SILVER = 6000, MATERIAL_DIAMOND = 5000)
	weight = 4

/singleton/cyber_mil_file/lasercannon
	name = "Laser cannon HI-LC"
	faction = "HEPH"
	build_path = /obj/item/gun/energy/lasercannon
	materials = list(MATERIAL_STEEL = 18000, MATERIAL_GLASS = 6000, MATERIAL_DIAMOND = 4000, MATERIAL_PHORON = 2000)
	weight = 6


// ---------------------------------------------------------------------------
// Сегмент. Подтип крепости: тогда стражи и ловушки понимают его сами.
// В списке web.fortresses его нет (без area_type build() возвращает FALSE).
// ---------------------------------------------------------------------------
/datum/cyber_fortress/military
	name = "SCG FLEET ARCHIVE"
	dept = "MIL"
	color = CYBER_COLOR_MIL
	var/faction = "FLEET"
	/// подпись над ядром
	var/label = "FLEET"
	/// уровень льда периметра
	var/ice = 4
	/// сколько живёт; INFINITY -- пока не обчистят
	var/life = CYBER_MIL_LIFE
	/// мин внутри
	var/traps = 2
	var/expire = 0
	var/warned = 0
	/// turf -> TRUE: пространство внутри периметра
	var/list/interior = list()
	var/list/ring = list()
	var/list/files = list()
	var/unlocked = FALSE
	var/collapsed = FALSE

/datum/cyber_fortress/military/contains(atom/A)
	return interior[get_turf(A)] ? TRUE : FALSE

/datum/cyber_fortress/military/operations()
	return list()

/datum/cyber_fortress/military/proc/setup(singleton/cyber_web/web, turf/center, list/site)
	core = center
	area = center.loc
	interior = site["inside"]
	ring = site["ring"]
	expire = world.time + life
	for (var/turf/T in ring)
		web.guards[T] = ice
		web.fortress_turfs[T] = src
		web.ice_melted -= T
		web.ice_damage -= T
	web.fortress_turfs[core] = src
	deal_files(web)
	// мины внутри
	var/list/free = list()
	for (var/turf/T in interior)
		if (T != core && web.can_enter(T) && get_dist(T, core) >= 1)
			free += T
	for (var/i = 1 to traps)
		if (length(free))
			web.add_defense(/datum/cyber_defense/mine, pick_n_take(free), src)

/// Добыча: два-три разных чертежа этой фракции. "Гефест" (faction = "HEPH") ждёт своего места.
/datum/cyber_fortress/military/proc/deal_files(singleton/cyber_web/web)
	var/list/pool = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction == faction && !(M.source && (GET_SINGLETON(M.source) in web.taken_code)))
			pool[M] = M.weight
	for (var/i = 1 to rand(2, 3))
		if (!length(pool))
			break
		var/singleton/cyber_mil_file/M = pickweight(pool)
		pool -= M
		files += M

/// Почему ядро сейчас не отвечает; null -- отвечает.
/datum/cyber_fortress/military/proc/sealed_by()
	return null

/// Тревога: охотники против нарушителя, кем бы он ни был. Экипаж корабля о ней не знает.
/datum/cyber_fortress/military/alarm(mob/observer/cyberspace/runner)
	if (collapsed || !runner)
		return
	var/key = "\ref[runner]"
	if (alarmed[key] > world.time)
		return
	alarmed[key] = world.time + CYBER_MIL_ALARM_GAP
	runner.console_error("[name]: HOSTILE SIGNATURE. LETHAL RESPONSE AUTHORIZED.")
	runner.system_voice("military", TRUE)
	sound_to(runner, sound('sound/effects/siren.ogg', volume = 35))
	runner.purge_flash()
	for (var/i = 1 to CYBER_MIL_KILLERS)
		runner.spawn_killer(src)

/// Мины и приманки внутри не должны звать инфотехников: сегмент -- не их сеть.
/datum/cyber_fortress/military/warn_technicians(headline, details, force = FALSE)
	return

/// Сегмент стирает себя. backlash -- бьёт всех, кто остался внутри.
/datum/cyber_fortress/military/proc/collapse(reason, backlash = TRUE)
	if (collapsed)
		return
	collapsed = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.milbase == src)
		web.milbase = null
		web.next_milbase = world.time + rand(CYBER_MIL_GAP_MIN, CYBER_MIL_GAP_MAX)
	for (var/turf/T in ring)
		if (web.guards[T] == ice)
			web.guards -= T
		web.fortress_turfs -= T
		web.ice_melted -= T
		web.ice_damage -= T
	web.fortress_turfs -= core
	for (var/turf/T in interior)
		var/datum/cyber_defense/D = web.defense_at(T)
		if (D && D.fortress == src)
			qdel(D)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		for (var/datum/cyber_entity/sentry/killer/K in R.sentries.Copy())
			if (K.fortress == src)
				K.fade()
		if (R.mil_taking && R.mil_base == src)
			R.mil_taking = null
			R.mil_base = null
		if (R.petal_anchor == core)      // ядро -- тайл, он не исчезнет: поле закрыть самим
			R.close_petals()
		if (R.z == core.z)
			for (var/turf/T in ring)
				if (R.shown_ice[T])
					R.ice_shatter_fx(T)
			R.cyber_ring(core, color, 12, 14)
			R.cyber_ring(core, "#ffffff", 7, 8)
			R.console_print("[name]: [reason]", color)
			sound_to(R, sound('sound/effects/cascade.ogg', volume = 35))
		if (contains(R) && backlash)
			R.mil_backlash()
		R.refresh_view(TRUE)
	interior.Cut()
	ring.Cut()
	QDEL_IN(src, 5 SECONDS)   // охотники ещё гаснут и держат ссылку


// ---------------------------------------------------------------------------
// Появление. Едет на такте Веба: пока раннеров нет, ничего не происходит.
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/datum/cyber_fortress/military/milbase
	var/next_milbase = 0

/// Все хранилища, что сейчас стоят: военный сегмент и заброшенные крепости («den»).
/singleton/cyber_web/proc/vaults()
	. = dens.Copy()
	if (milbase)
		. += milbase

/// Хранилище, внутри которого стоит A.
/singleton/cyber_web/proc/vault_holding(atom/A)
	if (milbase?.contains(A))
		return milbase
	for (var/datum/cyber_fortress/military/M in dens)
		if (M.contains(A))
			return M

/// Хранилище, чьё ядро не дальше reach от тайла.
/singleton/cyber_web/proc/vault_near(turf/T, reach)
	for (var/datum/cyber_fortress/military/M in vaults())
		if (M.core && T && M.core.z == T.z && get_dist(T, M.core) <= reach)
			return M

/// Цвет пола, если тайл особенный (внутри хранилища).
/singleton/cyber_web/proc/floor_tint(turf/T)
	if (milbase?.interior[T])
		return "#8a1a14"
	for (var/datum/cyber_fortress/military/M in dens)
		if (M.interior[T])
			return "#34135e"
	return null

/singleton/cyber_web/stream_tick()
	. = ..()
	milbase_tick()

/singleton/cyber_web/proc/milbase_tick()
	if (!length(runners))
		if (milbase)
			milbase.collapse("signal lost.", FALSE)
		return
	if (milbase)
		var/left = milbase.expire - world.time
		if (left <= 0)
			milbase.collapse("SELF-ERASE COMPLETE.")
			return
		var/stage = (left < 20 SECONDS) ? 2 : ((left < 1 MINUTES) ? 1 : 0)
		if (stage > milbase.warned)
			milbase.warned = stage
			for (var/mob/observer/cyberspace/R in runners)
				if (R.z != milbase.core.z)
					continue
				R.console_print("[milbase.name]: self-erase in [round(left / 10)]s.[milbase.contains(R) ? " GET OUT." : ""]", CYBER_COLOR_MIL)
				if (milbase.contains(R))
					R.cyber_title("SELF-ERASE", "[round(left / 10)] SECONDS", CYBER_COLOR_MIL, 14)
					sound_to(R, sound('sound/machines/warning-buzzer.ogg', volume = 40))
		return
	if (!next_milbase)
		next_milbase = world.time + rand(CYBER_MIL_FIRST_MIN, CYBER_MIL_FIRST_MAX)
		return
	if (world.time < next_milbase)
		return
	// архивы лежат в сети самого корабля: раннер на выезде их не разбудит
	var/list/aboard = list()
	for (var/mob/observer/cyberspace/R in runners)
		if (aboard(R.z))
			aboard += R
	if (!length(aboard))
		return
	var/mob/observer/cyberspace/lucky = pick(aboard)
	if (!spawn_milbase(lucky.z))
		next_milbase = world.time + 1 MINUTES   // места не нашлось -- попробуем позже

/// Развернуть сегмент на палубе z. at -- точное место (для проверки), иначе случайное.
/singleton/cyber_web/proc/spawn_milbase(z, turf/at)
	if (milbase)
		return null
	var/turf/center
	var/list/site
	if (at)
		site = milbase_site(at, TRUE)
		center = at
	else
		for (var/i = 1 to 120)
			var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), z)
			if (!istype(T, /turf/simulated/floor))
				continue
			site = milbase_site(T)
			if (site)
				center = T
				break
	if (!site)
		return null
	var/datum/cyber_fortress/military/M = new
	M.setup(src, center, site)
	milbase = M
	for (var/mob/observer/cyberspace/R in runners)
		R.milbase_reveal(M)
	cyber_log("A military data segment surfaced in cyberspace ([M.name]).", null, center)
	return M

/// Подходит ли место. list("inside", "ring") или null. force -- не придираться к тесноте.
/singleton/cyber_web/proc/milbase_site(turf/C, force = FALSE, radius = CYBER_MIL_RADIUS)
	if (!can_enter(C))
		return null
	var/area/A = C.loc
	if (!A || istype(A, /area/space) || (!force && (istype(A, /area/shuttle) || findtext("[A.name]", "shuttle"))))   // шаттлы улетают
		return null
	var/list/inside = list()
	var/list/edge = list()
	for (var/turf/T in range(radius, C))
		if (guards[T] || fortress_turfs[T] || istype(T, /turf/space) || istype(T, /turf/simulated/open))
			return null
		if (get_dist(T, C) == radius)
			edge += T
		else
			inside[T] = TRUE
	if (length(edge) + length(inside) < (radius * 2 + 1) ** 2)
		return null   // край карты
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z == C.z && (get_dist(R, C) <= radius + 1 || (R.entry_turf && get_dist(R.entry_turf, C) <= radius + 1)))
			return null   // не замуровываем раннера и его выход
	// от ядра изнутри должен быть путь к тайлам периметра, за которыми открытый Веб
	var/list/reach = list(C)
	for (var/i = 1; i <= length(reach); i++)
		var/turf/T = reach[i]
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(T, d)
			if (inside[N] && !(N in reach) && can_enter(N))
				reach += N
	if (!force && length(reach) < 12)
		return null
	var/gates = 0
	for (var/turf/T in edge)
		if (!can_enter(T))
			continue
		for (var/d in GLOB.cardinal)
			var/turf/IN = get_step(T, d)
			var/turf/OUT = get_step(T, turn(d, 180))
			if ((IN in reach) && OUT && !inside[OUT] && !(OUT in edge) && can_enter(OUT))
				gates++
				break
	if (gates < (force ? 1 : 2))
		return null
	return list("inside" = inside, "ring" = edge)


// ---------------------------------------------------------------------------
// Охотник: страж, который бьёт и по телу («hunters»)
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/killer/start()
	. = ..()
	if (!.)
		return
	body.icon_state = "killer"
	body.color = CYBER_COLOR_MIL
	// выходит из периметра, а не из ядра: у раннера есть секунда подготовиться
	var/datum/cyber_fortress/military/M = fortress
	if (istype(M) && length(M.ring))
		spot = pick(M.ring)
		body.loc = spot

/mob/observer/cyberspace/proc/spawn_killer(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/killer/K = new (src)
	K.fortress = F
	if (!K.start())
		qdel(K)
		return
	sentries += K


// ---------------------------------------------------------------------------
// Раннер: вид, вход, кража
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// украденные чертежи (/singleton/cyber_mil_file), ещё не записанные на носитель
	var/list/loot = list()
	var/loot_max = CYBER_LOOT_MAX

/mob/observer/cyberspace
	var/list/shown_mil = list()
	var/singleton/cyber_mil_file/mil_taking
	var/datum/cyber_fortress/military/mil_base
	var/mil_take_until = 0
	var/mil_inside = FALSE

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_mil)

/mob/observer/cyberspace/proc/milbase_reveal(datum/cyber_fortress/military/M)
	cyber_title("DORMANT SEGMENT", "[M.name] // UNREGISTERED // ARMED", CYBER_COLOR_MIL, 30)
	sound_to(src, sound('sound/ambience/signal.ogg', volume = 40))
	command_flash()
	console_print("A military segment has surfaced: [M.name], near [cyber_area_name(M.core)] ([M.core.z == z ? "[cyber_bearing(src, M.core)]" : "another deck"]). It erases itself in [CYBER_MIL_LIFE / (1 MINUTE)] minutes.", CYBER_COLOR_MIL)
	refresh_view(TRUE)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/military/M in web.vaults())
		if (!M.core || M.core.z != z || !visible[M.core])
			continue
		var/key = "\ref[M][M.unlocked ? "open" : "shut"][length(M.files)]"   // вид меняется -- картинка строится заново
		keep[key] = TRUE
		if (!shown_mil[key])
			var/image/I = milbase_image(M)
			shown_mil[key] = I
			client.images += I
	prune(shown_mil, keep)

/mob/observer/cyberspace/proc/milbase_image(datum/cyber_fortress/military/M)
	var/image/I = image(CYBER_ICON, M.core, "mil_core")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_NODE
	I.color = M.unlocked ? "#e6bc46" : M.color
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/label = image(loc = M.core)
	label.plane = CYBER_PLANE_TEXT
	label.color = I.color
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, M.label, 34)
	I.overlays += label
	if (M.unlocked)   // дискеты оставшихся чертежей висят над ядром
		for (var/i = 1 to length(M.files))
			var/image/D = image(CYBER_ICON, "floppy")
			D.color = "#ffffff"
			D.appearance_flags = RESET_COLOR
			D.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
			D.pixel_x = (i - (length(M.files) + 1) / 2) * 16
			D.pixel_y = -18
			I.overlays += D
	animate(I, transform = matrix(1.6, 0, 0, 0, 1.6, 0), alpha = 255, time = 7, loop = -1, easing = SINE_EASING)
	animate(transform = matrix(1.3, 0, 0, 0, 1.3, 0), alpha = 190, time = 7, easing = SINE_EASING)
	return I

/// Первый шаг внутрь: надпись и тяжёлый гул.
/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	if (QDELETED(src) || leaving)
		return
	var/datum/cyber_fortress/military/now = web.vault_holding(src)
	if (now && !mil_inside)
		cyber_title("RESTRICTED", now.name, now.color, 16)
		sound_to(src, sound(pick('sound/ambience/ominous1.ogg', 'sound/ambience/ominous2.ogg', 'sound/ambience/ominous3.ogg'), volume = 45))
		console_print("You are inside.", now.color)
	mil_inside = !!now

/mob/observer/cyberspace/console_access()
	var/datum/cyber_fortress/military/M = web.vault_near(get_turf(src), CYBER_ACCESS_RANGE)
	if (!M)
		return ..()
	if (!M.contains(src))
		console_error("[M.name]: you are outside the perimeter.")
		return
	console_print("===== [M.name] // [M.life == INFINITY ? M.label : "CLEARANCE BLACK"] =====", M.color)
	if (M.expire < INFINITY)
		console_print("Self-erase in [cyber_clock(M.expire - world.time)].", M.color)
	if (M.unlocked)
		milbase_list(M)
		return
	open_field(M)

/mob/observer/cyberspace/proc/milbase_list(datum/cyber_fortress/military/M)
	console_print("VAULT OPEN. TAKE &lt;n&gt; and hold still for [CYBER_MIL_TAKE_TIME / 10]s. Deck cache [length(deck?.loot)]/[deck?.loot_max].", "#e6bc46")
	for (var/i = 1 to length(M.files))
		var/singleton/cyber_mil_file/F = M.files[i]
		console_print("  [i]. [F.label()]", "#ffffff")

/// Ядро рядом, раннер внутри, сегмент жив. Иначе -- ошибка в консоль и null.
/mob/observer/cyberspace/proc/at_milbase()
	var/datum/cyber_fortress/military/M = web.vault_holding(src)
	if (!M || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		console_error("No military core within reach.")
		return null
	return M

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("crack")
			open_field(at_milbase())
			return TRUE
		if ("take")
			console_take(length(args_list) ? text2num(args_list[1]) : 0)
			return TRUE
	return ..()

/mob/observer/cyberspace/proc/milbase_unlock(datum/cyber_fortress/military/M)
	M.unlocked = TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(M.core, "#e6bc46", 9, 10)
		if (R.z == z && get_dist(R, M.core) <= 10)
			R.cyber_title("VAULT OPEN", M.name, "#e6bc46")
			sound_to(R, sound('sound/machines/BoltsUp.ogg', volume = 45))
		R.refresh_view(TRUE)
	system_voice("military_open", TRUE)
	milbase_list(M)
	cyber_log("cracked a military data segment ([M.name]) in cyberspace.", src)

/mob/observer/cyberspace/proc/console_take(index)
	var/datum/cyber_fortress/military/M = at_milbase()
	if (!M)
		return
	if (!M.unlocked)
		console_error("The vault is sealed. Clear the field first.")
		return
	if (mil_taking)
		console_error("A transfer is already running.")
		return
	if (!deck || length(deck.loot) >= deck.loot_max)
		console_error("The deck cache is full ([deck?.loot_max]). Write it to a drive first.")
		return
	if (!isnum(index) || index < 1 || index > length(M.files) || index != round(index))
		console_error("Usage: take &lt;1-[length(M.files)]&gt;")
		return
	mil_taking = M.files[index]
	mil_base = M
	mil_take_until = world.time + CYBER_MIL_TAKE_TIME
	console_print("EXFILTRATING [uppertext(mil_taking.label())]... stay near the core for [CYBER_MIL_TAKE_TIME / 10]s.", "#e6bc46")
	sound_to(src, sound('sound/machines/defib_charge.ogg', volume = 35))
	spawn_killer(M)
	mil_take_step()

/mob/observer/cyberspace/proc/mil_take_step()
	if (QDELETED(src) || leaving || !mil_taking)
		return
	var/datum/cyber_fortress/military/M = mil_base
	if (!M || M.collapsed || !deck || !(mil_taking in M.files) || web_suspended || !M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		console_error("TRANSFER BROKEN: [M && (mil_taking in M.files) ? "the core lost your signal" : "the file is gone"].")
		mil_taking = null
		mil_base = null
		return
	var/left = mil_take_until - world.time
	if (left > 0)
		data_stream_fx(M.core, "#e6bc46")
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
		addtimer(new Callback(src, PROC_REF(mil_take_step)), 1 SECOND)
		return
	var/singleton/cyber_mil_file/F = mil_taking
	mil_taking = null
	mil_base = null
	M.files -= F
	var/datum/cyber_cipher/C = F.source ? new /datum/cyber_cipher(GET_SINGLETON(F.source)) : null
	if (C)
		web.taken_code |= C.script
	deck.loot += (C || F)
	cyber_title("ACQUIRED", C ? C.mark : uppertext(F.name), "#e6bc46")
	command_flash()
	sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 40))
	console_print("[cyber_loot_name(C || F)] is in your deck cache.", CYBER_COLOR_LINKED)
	cyber_log("stole the military blueprint '[F.name]' from cyberspace.", src)
	web.redraw_runners()
	if (!length(M.files))
		M.expire = min(M.expire, world.time + 20 SECONDS)   // хранилище пусто: пора бежать

/// Сегмент схлопнулся вместе с раннером.
/mob/observer/cyberspace/proc/mil_backlash()
	cyber_title("BACKLASH", "SEGMENT ERASED WITH YOU INSIDE", "#ffffff")
	purge_flash()
	cyber_shake(8, 14)
	sound_to(src, sound('sound/effects/EMPulse.ogg', volume = 50))
	if (deck)
		deck.add_heat(50)
		deck.take_internal_damage(15)
	var/mob/living/carbon/human/H = body
	if (istype(H))
		H.adjustBrainLoss(10)
	console_error("BACKLASH: the segment burned out around you.")

/mob/observer/cyberspace/console_scan()
	. = ..()
	var/datum/cyber_fortress/military/M = web.milbase
	if (M)
		console_print("MIL-CORE  [M.name]  [M.core.z == z ? "[cyber_bearing(src, M.core)]" : "another deck, near [cyber_area_name(M.core)]"]  [M.contains(src) ? "INSIDE" : "MILITARY ICE"]  erase in [cyber_clock(M.expire - world.time)]", CYBER_COLOR_MIL)


// ---------------------------------------------------------------------------
// Вынос: из деки на носитель
// ---------------------------------------------------------------------------
/// Разрыв связи портит каждый украденный файл с шансом 50%.
/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && mode != CYBER_EXIT_NORMAL && deck && length(deck.loot))
		for (var/datum/F in deck.loot.Copy())
			if (prob(50))
				deck.loot -= F
				if (body)
					to_chat(body, SPAN_DANGER("The torn link shreds a stolen file in your deck: [cyber_loot_name(F)]."))
	return ..()


#undef CYBER_MIL_FIRST_MIN
#undef CYBER_MIL_FIRST_MAX
#undef CYBER_MIL_GAP_MIN
#undef CYBER_MIL_GAP_MAX
#undef CYBER_MIL_LIFE
#undef CYBER_MIL_RADIUS
#undef CYBER_MIL_KILLERS
#undef CYBER_MIL_ALARM_GAP
#undef CYBER_MIL_TAKE_TIME
#undef CYBER_MIL_FILE_SIZE


// ===========================================================================
// РАЗДЕЛ «anomaly»
// ===========================================================================
// ---------------------------------------------------------------------------
// СЕТЕВЫЕ СУЩНОСТИ. Общие для всех раннеров и живут сами по себе, даже когда в Сети
// никого: заводятся в технических туннелях, бродят сквозь стены и ломают технику
// вокруг себя -- временно, всё восстанавливается. Экипаж узнаёт о них по сбоям и по радио.
//
// Охотятся на устройства своего вида и на людей со слабым льдом, размножаются: «infestation».
//
//  * ПОЛТЕРГЕЙСТ -- хлопает шлюзами и клинит их, мигает светом;
//  * ПИЯВКА      -- пьёт заряд APC и крепнет от него, иногда роняет питание отсека;
//  * КРИКУН      -- говорит голосами интеркомов, автоматов и пожарных датчиков;
//  * ЧЕРВЬ       -- гасит консоли и ослепляет камеры.
//
// Как убрать: сброс антивируса рядом (программа NTOS или кнопка, загорающаяся на APC
// отсека), QUARANTINE, VULCAN сисопа, оружие раннера («duel») и LOGIC BOMB. Прикоснуться к
// сущности в Сети -- ожог деки, а подойдёшь близко -- бросится сама («combat»). Убивший сущность раннер остужает деку.
// ---------------------------------------------------------------------------
#define CYBER_ANOM_FIRST_MIN  (25 MINUTES)   // от начала раунда
#define CYBER_ANOM_FIRST_MAX  (40 MINUTES)
#define CYBER_ANOM_GAP_MIN    (25 MINUTES)
#define CYBER_ANOM_GAP_MAX    (40 MINUTES)
#define CYBER_ANOM_LIFE       (6 MINUTES)
#define CYBER_ANOM_MAX        2
#define CYBER_ANOM_TICK       (2 SECONDS)
#define CYBER_ANOM_AUDIENCE   16             // дальше от живых игроков сбоев не устраивает
#define CYBER_ANOM_RADIUS     4              // в этом радиусе ломается техника
#define CYBER_ANOM_FAULT_GAP  (6 SECONDS)
#define CYBER_ANOM_GRACE      (20 SECONDS)   // тишина после появления
#define CYBER_ANOM_HP         20
#define CYBER_ANOM_CAGE_TIME  (20 SECONDS)
#define CYBER_ANOM_CAGE_RANGE 6
#define CYBER_ANOM_WALL_TIME  (90 SECONDS)   // сколько стоит лёд у чужой точки входа

/datum/cyber_anomaly
	var/name = "ANOMALY"
	var/state = "ent_polter"
	var/color = "#ffffff"
	var/desc = ""
	var/cry
	var/turf/spot
	var/heading
	var/hp = CYBER_ANOM_HP
	var/expire = 0
	var/caged_until = 0
	var/was_caged = FALSE
	var/next_fault = 0
	var/next_report = 0
	var/dead = FALSE
	/// FALSE -- сама в Сети не заводится: её кто-то присылает
	var/wild = TRUE
	/// подписана антивирусом: ни сброс, ни инфотехник её не тронут
	var/signed = FALSE
	/// "\ref раннера" -> когда его снова можно обжечь
	var/list/burned = list()
	/// APC отсека, на котором сейчас горит кнопка антивируса
	var/obj/machinery/power/apc/lit_apc

/datum/cyber_anomaly/polter
	name = "SETUP"
	state = "ent_polter"
	color = "#a48ad8"
	desc = "It says Next, Next, Next. Doors and lights agree."
	cry = 'sound/effects/ghost.ogg'

/datum/cyber_anomaly/leech
	name = "LEECHER"
	state = "ent_leech"
	color = "#86dc7c"
	desc = "It takes from the power grid and gives nothing back. 99%."
	cry = 'sound/hallucinations/growl1.ogg'

/datum/cyber_anomaly/screamer
	name = "INTRO"
	state = "ent_screamer"
	color = "#dc6080"
	desc = "It sends greetings through every speaker it can reach. It cannot be skipped."
	cry = 'sound/hallucinations/wail.ogg'

/datum/cyber_anomaly/worm
	name = "AUTORUN"
	state = "ent_worm"
	color = "#cf9f5c"
	desc = "Somebody put in the wrong disk. Consoles go dark along its path."
	cry = 'sound/effects/screech.ogg'

/datum/cyber_anomaly/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.anomalies -= src
	light_apc(null)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.drop_anomaly_image(src)
	spot = null
	return ..()


// ---------------------------------------------------------------------------
// Жизнь сущности
// ---------------------------------------------------------------------------
/// Срок и клетка. TRUE -- на этом такте сущность ничего не делает.
/datum/cyber_anomaly/proc/on_hold()
	if (dead)
		return TRUE
	if (world.time >= expire)
		vanish()
		return TRUE
	. = caged_until > world.time
	if (. != was_caged)
		was_caged = .
		redraw()

/datum/cyber_anomaly/proc/tick()
	if (on_hold())
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	prowl(web)
	touch_runners(web)
	if (world.time >= next_fault)
		next_fault = world.time + CYBER_ANOM_FAULT_GAP + rand(0, 30)
		if (watched())
			fault()
		fed()
		if (world.time >= next_report)
			next_report = world.time + 100 SECONDS
			report()

/// Шаг: в основном прямо, сквозь стены, но не в космос и не в отсек без APC.
/datum/cyber_anomaly/proc/wander(singleton/cyber_web/web)
	if (!heading || prob(20))
		heading = pick(GLOB.cardinal)
	for (var/i = 1 to 4)
		var/turf/N = get_step(spot, heading)
		if (web.anomaly_turf_ok(N) && !web.guards[N])
			var/turf/old = spot
			spot = N
			moved(web, old)
			return
		heading = turn(heading, 90)

/datum/cyber_anomaly/proc/moved(singleton/cyber_web/web, turf/old, time = 12)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.glide_anomaly(src, old, time)
	var/area/A = spot.loc
	light_apc(A.apc)

/// Кнопка антивируса загорается на APC того отсека, где сейчас сущность.
/datum/cyber_anomaly/proc/light_apc(obj/machinery/power/apc/A)
	if (lit_apc == A)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/machinery/power/apc/old = lit_apc
	lit_apc = A
	web.refresh_apc_button(old)
	web.refresh_apc_button(A)

/datum/cyber_anomaly/proc/touch_runners(singleton/cyber_web/web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.loc == spot)
			burn(R)

/datum/cyber_anomaly/proc/burn(mob/observer/cyberspace/R)
	var/key = "\ref[R]"
	if (dead || caged_until > world.time || burned[key] > world.time || R.leaving)
		return
	burned[key] = world.time + 5 SECONDS
	if (R.deck)
		R.deck.add_heat(15)
		R.deck.take_internal_damage(R.sysop_rights() ? 2 : 4)
	R.stun_to(world.time + 8)
	R.console_error("[name] passes through you. [desc]")
	R.cyber_shake(6, 8)
	R.command_flash()
	R.purge_flash()
	sound_to(R, sound(cry, volume = 45))

/// Защитники узнают о сущности, только если сами в Сети: экипажу корабля Веб ничего не сообщает.
/datum/cyber_anomaly/proc/report()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (!R.leaving && R.sysop_rights() && R.same_net(spot))
			R.console_print("NETWORK WATCH: [name] in [cyber_area_name(spot)]. [desc]", color)
			sound_to(R, sound('sound/misc/notice1.ogg', volume = 40))

/datum/cyber_anomaly/proc/vanish()
	dead = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.fade_anomaly(src)
	QDEL_IN(src, 8)

/// Урон. В карантине -- двойной. source -- раннер, если бил он.
/datum/cyber_anomaly/proc/hurt(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	if (caged_until > world.time)
		amount *= 2
	hp -= amount
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, color, 3, 5)
		if (R.z == spot.z && get_dist(R, spot) <= 12)
			R.ice_shards(spot, 8, 28)
			sound_to(R, sound('sound/effects/bsd_zap_2.ogg', volume = 30))
	if (hp > 0)
		redraw()
		return
	dead = TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, "#ffffff", 9, 9)
		R.cyber_ring(spot, color, 14, 14)
		R.fade_anomaly(src)
		if (R.z == spot.z && get_dist(R, spot) <= 14)
			R.cyber_title("[name] DELETED", cyber_area_name(spot), color)
			R.cyber_shake(4, 7)
			sound_to(R, sound(cry, volume = 50))
			sound_to(R, sound('sound/effects/cascade.ogg', volume = 25))
	cyber_malfunction_fx(spot, color)
	playsound(spot, 'sound/effects/EMPulse.ogg', 40, FALSE)
	if (source)
		if (source.deck)
			source.deck.heat = max(0, source.deck.heat - 40)
		source.console_print("[name] erased.", CYBER_COLOR_LINKED)
	QDEL_IN(src, 8)


// ---------------------------------------------------------------------------
// Сбои. Всё временное: ничего не ломается насовсем.
// ---------------------------------------------------------------------------
/// До count работающих машин типа path рядом с сущностью. Добыча -- первой, заражённые не трогает:
/// погасить их значило бы убить своё гнездо.
/datum/cyber_anomaly/proc/machines(path, count)
	. = list()
	var/list/all = list()
	for (var/obj/machinery/M in range(CYBER_ANOM_RADIUS, spot))
		if (!istype(M, path) || M.cyber_nest || !M.operable())
			continue
		if (M == prey)
			. += M
		else
			all += M
	while (length(all) && length(.) < count)
		. += pick_n_take(all)

/datum/cyber_anomaly/proc/fault()
	return

/// Есть ли рядом живой игрок: без зрителей железо не мучаем, это только нагрузка на сервер.
/datum/cyber_anomaly/proc/watched()
	for (var/mob/M in GLOB.player_list)
		var/turf/T = get_turf(M)
		if (T && T.z == spot.z && get_dist(T, spot) <= CYBER_ANOM_AUDIENCE && !isghost(M))
			return TRUE
	return FALSE

/// Мигнуть несколькими лампами. Каждое мигание -- пересчёт освещения, поэтому отсек целиком не трогаем никогда.
/proc/cyber_blink_lights(atom/center, radius, count, times, area/only)
	var/turf/T = get_turf(center)
	if (!T)
		return
	var/list/lamps = list()
	for (var/obj/machinery/light/L in range(radius, T))
		if (L.on && !L.flickering && (!only || get_area(L) == only))
			lamps += L
	while (length(lamps) && count-- > 0)
		var/obj/machinery/light/L = pick_n_take(lamps)
		L.flicker(times)

/obj/machinery/power/apc/proc/cyber_flicker(times = 4)
	cyber_blink_lights(src, 7, 5, min(times, 6), area)

/datum/cyber_anomaly/polter/fault()
	cyber_blink_lights(spot, CYBER_ANOM_RADIUS, 3, 4)
	for (var/obj/machinery/door/airlock/D in machines(/obj/machinery/door/airlock, 2))
		if (istype(D, /obj/machinery/door/window) || D.locked || D.welded || !D.arePowerSystemsOn())
			continue
		cyber_malfunction_fx(D, color)
		if (D.density && prob(70))
			D.open()
		else if (!D.density)
			D.close()
		if (prob(30))
			D.lock()
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_unjam_door), D), 10 SECONDS)
	playsound(spot, 'sound/effects/ghost2.ogg', 15, TRUE)

/proc/cyber_unjam_door(obj/machinery/door/airlock/D)
	if (!QDELETED(D) && D.locked)
		D.unlock()

/datum/cyber_anomaly/leech/fault()
	var/area/A = spot.loc
	var/obj/machinery/power/apc/P = A.apc
	if (istype(prey, /obj/machinery/power/apc) && get_dist(spot, prey) <= 1)
		P = prey
	if (!P || !P.operating || P.cyber_nest)
		return
	var/obj/item/cell/cell = P.get_cell()
	if (cell && cell.charge > 0)
		cell.use(min(cell.charge, cell.maxcharge * 0.06))
		if (prob(25) && hp < max_hp * 1.5)
			hp += 2
			redraw()
	cyber_malfunction_fx(P, color)
	playsound(P, 'sound/effects/sparks2.ogg', 30, TRUE)
	P.cyber_flicker(4)
	if (prob(5))
		P.energy_fail(8)

/datum/cyber_anomaly/screamer/fault()
	var/list/mouths = list()
	for (var/obj/item/device/radio/intercom/I in range(CYBER_ANOM_RADIUS, spot))
		if (I.on)
			mouths += I
	mouths += machines(/obj/machinery/vending, 2)
	if (length(mouths))
		var/obj/M = pick(mouths)
		cyber_malfunction_fx(M, color, FALSE)
		playsound(M, pick('sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/over_here1.ogg', 'sound/hallucinations/turn_around1.ogg', 'sound/misc/interference.ogg'), 45, TRUE)
	for (var/obj/machinery/vending/V in machines(/obj/machinery/vending, 1))
		if (prob(30))
			V.throw_item()
	if (prob(12))
		for (var/obj/machinery/firealarm/F in machines(/obj/machinery/firealarm, 1))
			F.alarm()
			cyber_malfunction_fx(F, color)
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_reset_firealarm), F), 20 SECONDS)

/proc/cyber_reset_firealarm(obj/machinery/firealarm/F)
	if (!QDELETED(F))
		F.reset()

/datum/cyber_anomaly/worm/fault()
	for (var/obj/machinery/computer/C in machines(/obj/machinery/computer, 2))
		if (!C.set_stat(MACHINE_STAT_NOPOWER, TRUE))
			continue
		C.queue_icon_update()
		cyber_malfunction_fx(C, color)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_power), C), rand(15, 25) SECONDS)
	for (var/obj/machinery/camera/K in machines(/obj/machinery/camera, 1))
		if (K.isEmpProof() || !K.set_stat(MACHINE_STAT_EMPED, TRUE))
			continue
		K.affected_by_emp_until = world.time + 30 SECONDS   // снимет сама камера
		K.update_icon()
		K.update_coverage()
		START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)
		cyber_malfunction_fx(K, color)

/// Питание консоли пересчитывается по отсеку: если его и правда нет, она останется тёмной.
/proc/cyber_restore_power(obj/machinery/M)
	if (!QDELETED(M))
		M.power_change()
		M.queue_icon_update()


// ---------------------------------------------------------------------------
// Веб: реестр, появление, антивирус
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/anomalies = list()
	var/next_anomaly = 0

/hook/roundstart/proc/cyber_start_anomalies()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.next_anomaly = world.time + rand(CYBER_ANOM_FIRST_MIN, CYBER_ANOM_FIRST_MAX)
	web.anomaly_tick()
	return TRUE

/singleton/cyber_web/proc/anomaly_tick()
	addtimer(new Callback(src, PROC_REF(anomaly_tick)), CYBER_ANOM_TICK)   // первым: ошибка в сущности не остановит цикл
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		A.tick()
	if (world.time >= next_anomaly && loose_anomalies() < CYBER_ANOM_MAX)
		next_anomaly = world.time + rand(CYBER_ANOM_GAP_MIN, CYBER_ANOM_GAP_MAX)
		spawn_anomaly()

/singleton/cyber_web/proc/anomaly_turf_ok(turf/T)
	if (!T || istype(T, /turf/space) || istype(T, /turf/simulated/open))
		return FALSE
	var/area/A = T.loc
	return A && !istype(A, /area/space) && A.apc

/// Сами сущности заводятся только в технических туннелях: там, где давно никто не чистил.
/singleton/cyber_web/proc/anomaly_den_ok(turf/T)
	return istype(T, /turf/simulated/floor) && istype(T.loc, /area/maintenance) && anomaly_turf_ok(T) && !guards[T]

/// Виды, которые заводятся сами.
/proc/cyber_wild_anomalies()
	. = list()
	for (var/path in subtypesof(/datum/cyber_anomaly))
		var/datum/cyber_anomaly/A = path
		if (initial(A.wild))
			. += path

/// Сущность встала на место.
/datum/cyber_anomaly/proc/settled()
	return

/singleton/cyber_web
	/// технические туннели корабля
	var/list/tunnels

/// Случайное место в туннелях корабля.
/singleton/cyber_web/proc/tunnel_spot()
	if (!tunnels)
		tunnels = list()
		for (var/area/maintenance/A in world)
			if (A.apc && aboard(A.apc.z))
				tunnels += A
	for (var/i = 1 to 8)
		if (!length(tunnels))
			return null
		var/list/spots = list()
		for (var/turf/simulated/floor/T in pick(tunnels))
			if (aboard(T.z) && anomaly_den_ok(T))
				spots += T
		if (length(spots))
			return pick(spots)
	return null

/// Выпустить сущность. Без места -- случайный техтуннель, без типа -- случайный вид. quiet -- без
/// объявлений: в ионную бурю их слишком много («signal»).
/singleton/cyber_web/proc/spawn_anomaly(path, turf/at, quiet = FALSE)
	if (!at)
		at = tunnel_spot()
	if (!at || !anomaly_turf_ok(at))
		return null
	if (!path)
		path = pick(cyber_wild_anomalies())
	var/datum/cyber_anomaly/A = new path
	A.spot = at
	A.expire = world.time + CYBER_ANOM_LIFE
	A.next_fault = world.time + CYBER_ANOM_GRACE
	anomalies += A
	var/area/AR = at.loc
	A.light_apc(AR.apc)
	A.settled()
	refresh_around(at)
	if (quiet)
		return A
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.same_net(at))
			continue
		R.console_print("Something without a signature has entered the Web near [cyber_area_name(at)].", A.color)
		R.system_voice("anomaly", TRUE)
		if (R.z == at.z)
			sound_to(R, sound(A.cry, volume = 25))
	cyber_log("A network entity ([A.name]) appeared in cyberspace.", null, at)
	return A

/singleton/cyber_web/proc/nearest_anomaly(turf/T, reach)
	var/best = reach + 1
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.dead || !A.spot || A.spot.z != T.z)
			continue
		var/d = get_dist(T, A.spot)
		if (d < best)
			best = d
			. = A

/// На APC горит кнопка антивируса, пока в отсеке сущность, а не только при чужом прокси.
/singleton/cyber_web/apc_compromised(obj/machinery/power/apc/P)
	. = ..()
	if (.)
		return
	for (var/datum/cyber_anomaly/A in anomalies)
		if (P && !A.dead && A.lit_apc == P)
			return TRUE

/// Сброс убивает сущность, если его зона подошла к ней на три тайла.
/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		if (A.dead)
			continue
		for (var/turf/T in range(3, A.spot))
			if (P.turfs[T])
				A.hurt(100)
				break


// ---------------------------------------------------------------------------
// Раннер: вид, касание, поиск
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_anomalies = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_anomalies)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.dead || !A.spot || A.spot.z != z || !visible[A.spot])
			continue
		keep[A] = TRUE
		if (!shown_anomalies[A])
			var/image/I = anomaly_image(A)
			shown_anomalies[A] = I
			client.images += I
	prune(shown_anomalies, keep)

/mob/observer/cyberspace/proc/anomaly_image(datum/cyber_anomaly/A)
	var/image/I = image(CYBER_ICON, A.spot, A.state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX - 0.2
	I.color = A.color
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/label = image(loc = A.spot)
	label.plane = CYBER_PLANE_TEXT
	label.color = A.color
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, "[A.name][A.generation ? " SPAWN" : ""] [ceil(A.shown_hp())]", 34)
	I.overlays += label
	if (A.caged_until > world.time)
		var/image/K = image(CYBER_ICON, "cage")
		K.color = "#6cd8b8"
		K.appearance_flags = RESET_COLOR
		K.transform = matrix(1.2, 0, 0, 0, 1.2, 0)
		I.overlays += K
		I.alpha = 160
		return I
	// дышит и рвётся по горизонтали, как плохой сигнал
	var/k = A.generation ? 0.6 : 1   // отродье мельче
	animate(I, transform = matrix(1.5 * k, 0, 0, 0, 1.5 * k, 0), alpha = 255, time = 6, loop = -1, easing = SINE_EASING)
	animate(transform = matrix(1.9 * k, 0, 0, 0, 1.2 * k, 0), alpha = 150, time = 1)
	animate(transform = matrix(1.25 * k, 0, 0, 0, 1.25 * k, 0), alpha = 220, time = 6, easing = SINE_EASING)
	return I

/// Прочность в подписи.
/datum/cyber_anomaly/proc/shown_hp()
	return hp

/datum/cyber_anomaly/proc/redraw()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.drop_anomaly_image(src)
	web.refresh_around(spot)

/mob/observer/cyberspace/proc/drop_anomaly_image(datum/cyber_anomaly/A)
	var/image/I = shown_anomalies[A]
	if (I && client)
		client.images -= I
	shown_anomalies -= A

/mob/observer/cyberspace/proc/glide_anomaly(datum/cyber_anomaly/A, turf/old, time = 12)
	var/image/I = shown_anomalies[A]
	if (!I)
		return
	I.loc = A.spot
	I.pixel_x = (old.x - A.spot.x) * world.icon_size
	I.pixel_y = (old.y - A.spot.y) * world.icon_size
	animate(I, pixel_x = 0, pixel_y = 0, time = time, easing = SINE_EASING, flags = ANIMATION_PARALLEL)

/mob/observer/cyberspace/proc/fade_anomaly(datum/cyber_anomaly/A)
	var/image/I = shown_anomalies[A]
	if (!I)
		return
	shown_anomalies -= A
	animate(I, transform = matrix(3.5, 0, 0, 0, 0.1, 0), color = "#ffffff", alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 7)

/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.spot == loc)
			A.burn(src)

/mob/observer/cyberspace/proc/anomaly_bearings(reach)
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.dead || !A.spot)
			continue
		var/same = A.spot.z == z
		if (reach && (!same || get_dist(src, A.spot) > reach))
			continue
		console_print("[A.name]  [same ? "[cyber_bearing(src, A.spot)]" : "another deck, [cyber_area_name(A.spot)]"][A.caged_until > world.time ? "  QUARANTINED" : ""]", A.color)

/mob/observer/cyberspace/do_ping()
	. = ..()
	anomaly_bearings(CYBER_PING_RANGE * 2)

/mob/observer/cyberspace/console_scan()
	. = ..()
	anomaly_bearings(sysop_rights() ? 0 : CYBER_PING_RANGE)   // сисоп видит все палубы


// ---------------------------------------------------------------------------
// QUARANTINE (сисоп и ИИ)
//   сущность           клетка: замирает, перестаёт ломать технику, получает двойной урон;
//   сущность в клетке  ещё раз -- архив: она уходит в кэш деки файлом. Файл пишется на дискету, как любая добыча,
//                      и выпускается с любого компьютера (deckware, Release) -- живой и злой;
//   чужой раннер       лёд вокруг его точки входа: обратно в тело дорога закрыта, пока лёд не разбит.
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/quarantine
	name = "QUARANTINE"
	desc = "Cages a network entity for twenty seconds: it stops moving and breaking equipment, and takes double damage. Cast it on a caged entity to archive it in the deck. On a foreign runner, it walls up the place they came in through."
	heat = 15
	cooldown = 12 SECONDS
	command = "quarantine"
	usage = "quarantine"

/singleton/cyber_script/tech/quarantine/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	var/datum/cyber_anomaly/A = user.web.nearest_anomaly(at || user.loc, at ? 1 : CYBER_ANOM_CAGE_RANGE)
	if (A && get_dist(user, A.spot) <= CYBER_ANOM_CAGE_RANGE + 3)
		return A
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.leaving && R.entry_turf && !R.sysop_rights() && R.z == user.z && get_dist(user, R) <= CYBER_ANOM_CAGE_RANGE + 3 && (!at || get_dist(R, at) <= 1))
			return R

/singleton/cyber_script/tech/quarantine/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!istype(user, /mob/observer/cyberspace/ai))
		. = ..()
	if (.)
		return
	var/datum/cyber_anomaly/A = prey(user)
	if (!A)
		return "QUARANTINE: nothing there to lock up."
	if (istype(A) && A.caged_until > world.time)
		if (!A.file_type)
			return "QUARANTINE: [A.name] does not fit into a file."
		if (length(user.deck.loot) >= user.deck.loot_max)
			return "QUARANTINE: the deck cache is full."

/singleton/cyber_script/tech/quarantine/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_anomaly/A = prey(user)
	if (!istype(A))
		if (A)
			wall_up(user, A)
		return
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.cyber_ring(A.spot, "#6cd8b8", 4, 7)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 40))
	if (A.caged_until > world.time)
		A.archive(user)
		return
	A.caged_until = world.time + CYBER_ANOM_CAGE_TIME
	A.was_caged = TRUE
	A.redraw()
	user.console_print("QUARANTINE: [A.name] caged.", "#6cd8b8")

/singleton/cyber_script/tech/quarantine/proc/wall_up(mob/observer/cyberspace/user, mob/observer/cyberspace/R)
	var/count = 0
	for (var/turf/T in range(1, R.entry_turf))
		if (user.web.raise_temp_ice(T, CYBER_ANOM_WALL_TIME))
			count++
	user.console_print("QUARANTINE: [R.runner_tag()], entry in [cyber_area_name(R.entry_turf)], [count] block\s of ICE.", "#6cd8b8")
	user.data_stream_fx(R.loc, "#6cd8b8", 6)
	R.console_error("Something heavy closes over the way you came in.")
	sound_to(R, sound('sound/machines/BoltsDown.ogg', volume = 45))
	user.web.redraw_runners()

/datum/cyber_anomaly
	/// каким файлом она становится в архиве; null -- в файл не лезет
	var/file_type

/datum/cyber_anomaly/polter
	file_type = /singleton/cyber_specimen/polter
/datum/cyber_anomaly/leech
	file_type = /singleton/cyber_specimen/leech
/datum/cyber_anomaly/screamer
	file_type = /singleton/cyber_specimen/screamer
/datum/cyber_anomaly/worm
	file_type = /singleton/cyber_specimen/worm

/datum/cyber_anomaly/proc/archive(mob/observer/cyberspace/user)
	user.deck.loot += GET_SINGLETON(file_type)
	cyber_log("archived a network entity ([name]).", user, spot)
	user.console_print("[name] archived. It is still moving in there.", color)
	sound_to(user, sound(cry, volume = 30))
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.ice_shards(spot, 10, 24, color)
	vanish()

/// Пойманная сущность в кэше деки и на дискете.
/singleton/cyber_specimen
	var/name
	var/id
	var/path

/singleton/cyber_specimen/polter
	name = "SETUP"
	id = "poltergeist"
	path = /datum/cyber_anomaly/polter
/singleton/cyber_specimen/leech
	name = "LEECHER"
	id = "leech"
	path = /datum/cyber_anomaly/leech
/singleton/cyber_specimen/screamer
	name = "INTRO"
	id = "screamer"
	path = /datum/cyber_anomaly/screamer
/singleton/cyber_specimen/worm
	name = "AUTORUN"
	id = "worm"
	path = /datum/cyber_anomaly/worm

/datum/computer_file/data/cyber_specimen
	filetype = "ENT"
	size = 16
	read_only = TRUE
	do_not_edit = TRUE
	var/specimen

/// Одна сущность -- один файл: копия пуста.
/datum/computer_file/data/cyber_specimen/clone(rename = 0)
	return null

/datum/computer_file/data/cyber_specimen/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_specimen/proc/setup(singleton/cyber_specimen/S)
	specimen = S.type
	filename = "[S.id]_[rand(100, 999)]"
	stored_data = "\[b\]ARCHIVE\[/b\]\[br\]The contents change every time you look."

/// Выпустить с этого компьютера. Текст отказа или null.
/datum/computer_file/data/cyber_specimen/proc/release(atom/host, mob/user)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_specimen/S = GET_SINGLETON(specimen)
	var/turf/T = get_turf(host)
	if (!S || !T || !web.ntnet_on(T.z))
		return "No NTNet: there is nowhere to let it out."
	if (!web.anomaly_turf_ok(T))
		return "This compartment has no power grid to live in."
	if (!web.spawn_anomaly(S.path, T))
		return "It does not want to come out."
	cyber_malfunction_fx(host, CYBER_COLOR_BREACHED)
	playsound(host, 'sound/machines/buzz-two.ogg', 50, FALSE)
	host.visible_message(SPAN_WARNING("The screen of \the [host] goes black, and something moves across it."))
	cyber_log("released an archived entity ([S.name]).", user, T)


// ---------------------------------------------------------------------------
// Маяк для проверки: в руке открывает меню и вызывает событие прямо здесь
// ---------------------------------------------------------------------------
/obj/item/device/cyber_test_beacon
	name = "network test beacon"
	desc = "A debugging tool. Summons network entities and military segments where you stand."
	icon = CYBER_ITEM_ICON
	icon_state = "beacon"
	w_class = ITEM_SIZE_TINY

/obj/item/device/cyber_test_beacon/attack_self(mob/user)
	var/list/options = list("Military segment" = "mil", "Script schematic" = "schem", "Ion storm" = "ion")
	for (var/path in cyber_wild_anomalies())
		var/datum/cyber_anomaly/A = path
		options["Entity: [initial(A.name)]"] = path
	var/choice = input(user, "Summon what?", name) as null | anything in options
	if (!choice || QDELETED(src) || user.incapacitated() || loc != user)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(user)
	if (options[choice] == "ion")
		web.start_ion_storm(1)
		to_chat(user, SPAN_NOTICE("The Web is tearing for three minutes."))
		return
	if (options[choice] == "schem")
		web.spawn_schematic(T.z, T)
		to_chat(user, SPAN_NOTICE("Summoned."))
		return
	if (options[choice] != "mil")
		var/done = web.spawn_anomaly(options[choice], T)
		to_chat(user, done ? SPAN_NOTICE("Summoned.") : SPAN_WARNING("This compartment has no APC."))
		return
	if (!length(web.runners))
		to_chat(user, SPAN_WARNING("Nobody is in the Web: a segment erases itself at once. Have a runner jack in first."))
		return
	var/built = web.spawn_milbase(T.z, T)
	to_chat(user, built ? SPAN_NOTICE("Summoned.") : SPAN_WARNING("No room here (7x7 without fortresses, space or runners nearby), or a segment already exists."))

#undef CYBER_ANOM_WALL_TIME
#undef CYBER_ANOM_FIRST_MIN
#undef CYBER_ANOM_FIRST_MAX
#undef CYBER_ANOM_GAP_MIN
#undef CYBER_ANOM_GAP_MAX
#undef CYBER_ANOM_LIFE
#undef CYBER_ANOM_MAX
#undef CYBER_ANOM_TICK
#undef CYBER_ANOM_RADIUS
#undef CYBER_ANOM_FAULT_GAP
#undef CYBER_ANOM_GRACE
#undef CYBER_ANOM_HP
#undef CYBER_ANOM_CAGE_TIME
#undef CYBER_ANOM_CAGE_RANGE


// ===========================================================================
// РАЗДЕЛ «network»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПОКРЫТИЕ. Веб живёт только там, где есть NTNet: правила те же, что у сетевых карт
// (палубы станции -- пока работает хоть одно реле; прочие уровни -- если рабочее реле
// стоит на этом же уровне или связанной с ним палубе).
//
//  * Есть покрытие -- раннер летает и над пустотой: космос вокруг корпуса и проёмы между
//    палубами. У самого края карты Сеть обрывается.
//  * Покрытие пропало -- всех раннеров уровня предупреждают и через CYBER_NET_GRACE
//    выбрасывают, как при аварийном выходе. Успел дойти до точки входа -- вышел чисто.
//  * НЕТ-СТАНЦИЯ -- портативное реле: ставится на пол, даёт NTNet своему уровню (и
//    компьютерам тоже), работает от батареи или от сети отсека. В неё саму можно
//    воткнуть датаджек, если на месте нет ни одного APC.
// ---------------------------------------------------------------------------
#define CYBER_NET_GRACE      (10 SECONDS)
#define CYBER_VOID_COLOR     "#1d2f7a"
#define CYBER_STATION_DRAIN  1.1             // Вт*ч за такт машины (2 с): батарея на 1000 -- около 30 минут

/// Пустота: космос или проём между палубами.
/proc/cyber_is_void(turf/T)
	return istype(T, /turf/space) || istype(T, /turf/simulated/open)

/// Есть ли NTNet на уровне.
/singleton/cyber_web/proc/ntnet_on(zlevel)
	if (!ntnet_global || !ntnet_global.check_function())
		return FALSE
	if (aboard(zlevel) || (zlevel in GLOB.using_map.contact_levels))
		return TRUE
	var/list/connected = GetConnectedZlevels(zlevel)
	for (var/obj/machinery/ntnet_relay/R in ntnet_global.relays)
		if ((R.z in connected) && R.operable())
			return TRUE
	return FALSE

/// Пустота проходима, кроме полосы у края карты: там мир перебрасывает на другой уровень.
/singleton/cyber_web/can_enter(turf/T)
	if (!cyber_is_void(T))
		return ..()
	if (T.x <= TRANSITIONEDGE + 1 || T.y <= TRANSITIONEDGE + 1 || T.x >= world.maxx - TRANSITIONEDGE || T.y >= world.maxy - TRANSITIONEDGE)
		return FALSE
	return !ice_level(T)

/// Точку входа по возможности не ставим в космосе за обшивкой.
/singleton/cyber_web/nearest_enterable(turf/T)
	if (!cyber_is_void(T) && can_enter(T))
		return T
	for (var/r = 1 to 3)
		for (var/turf/N in orange(r, T))
			if (N.z == T.z && !cyber_is_void(N) && can_enter(N))
				return N
	return ..()

/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (!. && cyber_is_void(T))
		return CYBER_VOID_COLOR


// ---------------------------------------------------------------------------
// Раннер: вход только при покрытии, выброс при его потере
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// когда раннера выбросит из-за потери NTNet (0 -- связь есть)
	var/net_lost_at = 0
	var/net_beep = 0

/mob/observer/cyberspace/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	if (!no_carrier(H, get_z(A)))
		return ..()
	return FALSE

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	if (!no_carrier(H, get_z(chair)))
		return ..()
	return FALSE

/mob/observer/cyberspace/proc/no_carrier(mob/living/carbon/human/H, zlevel)
	if (web.ntnet_on(zlevel))
		return FALSE
	to_chat(H, SPAN_WARNING("NO CARRIER."))
	sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src))
		return
	network_tick()

/// Есть ли под раннером связь.
/mob/observer/cyberspace/proc/carrier()
	return web.ntnet_on(z)

/mob/observer/cyberspace/proc/network_tick()
	if (carrier())
		if (net_lost_at)
			net_lost_at = 0
			console_print("CARRIER RESTORED.", CYBER_COLOR_LINKED)
			cyber_title("CARRIER RESTORED", "", CYBER_COLOR_LINKED, 12)
		return
	if (!net_lost_at)
		net_lost_at = world.time + CYBER_NET_GRACE
		console_error("NTNET CARRIER LOST.")
		cyber_title("CARRIER LOST", "THE WEB IS FOLDING", CYBER_COLOR_BREACHED, 30)
		system_voice("carrier", TRUE)
		purge_flash()
		cyber_shake(4, 10)
		sound_to(src, sound('sound/ambience/bsd_alarm.ogg', volume = 35))
		return
	if (world.time >= net_lost_at)
		web_kick(CYBER_EXIT_EMERGENCY, "NTNet is gone. The Web folds up around you and spits you out.")
		return
	if (world.time >= net_beep)   // каждую секунду сильнее рвёт картинку
		net_beep = world.time + 1 SECOND
		cyber_shake(2 + round((CYBER_NET_GRACE - (net_lost_at - world.time)) / 20), 4)
		command_flash()
		sound_to(src, sound('sound/machines/sensors/contact_lost.ogg', volume = 25))

/mob/observer/cyberspace/danger_seconds()
	return net_lost_at ? (net_lost_at - world.time) / 10 : ..()


// ---------------------------------------------------------------------------
// НЕТ-СТАНЦИЯ: чемоданчик и развёрнутое реле
// ---------------------------------------------------------------------------
/obj/item/device/cyber_netstation
	name = "portable NET station"
	desc = "A folded field relay. Unfold it on the floor and the whole sector around it gets NTNet - and with it, the Web. A netrunner can jack straight into it."
	icon = CYBER_ITEM_ICON
	icon_state = "station_item"
	w_class = ITEM_SIZE_LARGE
	origin_tech = list(TECH_DATA = 4, TECH_BLUESPACE = 2, TECH_ENGINEERING = 3)
	matter = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 1000)
	var/obj/item/cell/cell

/obj/item/device/cyber_netstation/Initialize()
	. = ..()
	if (!cell)
		cell = new /obj/item/cell/high(src)

/obj/item/device/cyber_netstation/Destroy()
	QDEL_NULL(cell)
	return ..()

/obj/item/device/cyber_netstation/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("[cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."]"))

/obj/item/device/cyber_netstation/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (istype(tool, /obj/item/cell) && !istype(tool, /obj/item/cell/device))
		if (cell)
			to_chat(user, SPAN_WARNING("There is a battery inside. Unfold the station and pull it out first."))
		else if (user.unEquip(tool, src))
			cell = tool
			to_chat(user, SPAN_NOTICE("You slot \the [tool] into \the [src]."))
		return TRUE
	return ..()

/obj/item/device/cyber_netstation/attack_self(mob/living/user)
	var/turf/T = get_turf(user)
	if (!istype(T, /turf/simulated/floor) || (locate(/obj/machinery/ntnet_relay) in T))
		to_chat(user, SPAN_WARNING("There is no room to unfold it here."))
		return
	user.visible_message(SPAN_NOTICE("[user] starts unfolding \the [src]."), SPAN_NOTICE("You start unfolding \the [src]."))
	if (!do_after(user, 4 SECONDS, src) || QDELETED(src) || loc != user || get_turf(user) != T)
		return
	if (!user.unEquip(src, T))
		return
	var/obj/machinery/ntnet_relay/portable/P = new (T)
	P.cell = cell
	if (cell)
		cell.forceMove(P)
		cell = null
	P.boot()
	user.visible_message(SPAN_NOTICE("\The [P] unfolds its antennas and hums to life."))
	qdel(src)


/obj/machinery/ntnet_relay/portable
	name = "portable NET station"
	desc = "An unfolded field relay. While its battery lasts, the whole sector has NTNet and the Web."
	icon = CYBER_ITEM_ICON
	icon_state = "station"
	density = FALSE
	use_power = POWER_USE_OFF
	active_power_usage = 0
	idle_power_usage = 0
	construct_state = null
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT | MACHINE_STAT_NOPOWER
	dos_capacity = 200
	machine_name = "portable NET station"
	machine_desc = "A battery-powered field relay."
	var/obj/item/cell/cell
	var/was_up = FALSE
	var/warned_low = FALSE

/obj/machinery/ntnet_relay/portable/Destroy()
	QDEL_NULL(cell)
	return ..()

/// В отсеке есть ток: станция работает от него и заряжает батарею.
/obj/machinery/ntnet_relay/portable/proc/on_grid()
	var/area/A = get_area(src)
	return A && A.apc && A.powered(EQUIP)

/obj/machinery/ntnet_relay/portable/operable()
	if (!enabled || dos_failure || QDELETED(src) || MACHINE_IS_BROKEN(src) || GET_FLAGS(stat, MACHINE_STAT_EMPED))
		return FALSE
	return on_grid() || (cell && cell.charge > 0)

/obj/machinery/ntnet_relay/portable/proc/boot()
	playsound(src, 'sound/effects/phasein.ogg', 35, FALSE)
	announce_state()

/obj/machinery/ntnet_relay/portable/proc/announce_state()
	var/up = operable()
	if (up == was_up)
		return
	was_up = up
	if (up)
		warned_low = FALSE
		set_light(3, 0.6, CYBER_COLOR_NODE)
		visible_message(SPAN_NOTICE("\The [src] chirps: \"CARRIER UP.\""))
		playsound(src, 'sound/machines/triple_beep.ogg', 35, FALSE)
	else
		set_light(0)
		visible_message(SPAN_WARNING("\The [src] whines down: \"CARRIER LOST.\""))
		playsound(src, 'sound/machines/buzz-two.ogg', 40, FALSE)
	update_icon()

/obj/machinery/ntnet_relay/portable/Process()
	if (dos_overload)
		dos_overload = max(0, dos_overload - dos_dissipate)
	if (dos_failure)
		if (!dos_overload)
			dos_failure = FALSE
	else if (dos_overload > dos_capacity)
		dos_failure = TRUE
	if (enabled && cell)
		if (on_grid())
			if (!cell.fully_charged())
				cell.give(CYBER_STATION_DRAIN * 4)
				use_power_oneoff(2000)
		else
			cell.use(min(cell.charge, CYBER_STATION_DRAIN))
			if (!warned_low && cell.percent() < 15)
				warned_low = TRUE
				visible_message(SPAN_WARNING("\The [src] beeps: \"BATTERY LOW.\""))
				playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
	announce_state()

/obj/machinery/ntnet_relay/portable/on_update_icon()
	ClearOverlays()
	icon_state = "station"
	if (operable())
		var/image/L = image(icon, "station_lights")
		L.color = CYBER_COLOR_NODE
		AddOverlays(list(L, emissive_appearance(icon, "station_lights")))

/obj/machinery/ntnet_relay/portable/examine(mob/user, distance)
	. = ..()
	if (distance <= 2)
		to_chat(user, SPAN_NOTICE("[operable() ? "The carrier is up." : "The carrier is down."] [on_grid() ? "Running on area power." : "Running on battery."] [cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."]"))

/obj/machinery/ntnet_relay/portable/interface_interact(mob/living/user)
	var/list/options = list()
	options[enabled ? "Switch off" : "Switch on"] = image(CYBER_ICON, "act_power")
	options["Fold up"] = image(CYBER_ITEM_ICON, "station_item")
	if (cell)
		options["Remove battery"] = image(cell.icon, cell.icon_state)
	var/choice = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	if (!choice || QDELETED(src) || user.incapacitated() || !Adjacent(user))
		return TRUE
	switch (choice)
		if ("Switch off", "Switch on")
			enabled = !enabled
			announce_state()
		if ("Remove battery")
			if (cell)
				user.put_in_hands(cell)
				cell = null
				announce_state()
		if ("Fold up")
			if (do_after(user, 3 SECONDS, src) && !QDELETED(src))
				var/obj/item/device/cyber_netstation/I = new (loc)
				QDEL_NULL(I.cell)
				if (cell)
					I.cell = cell
					cell.forceMove(I)
					cell = null
				user.put_in_hands(I)
				qdel(src)
	return TRUE

/obj/machinery/ntnet_relay/portable/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (istype(tool, /obj/item/cell) && !istype(tool, /obj/item/cell/device))
		if (cell)
			to_chat(user, SPAN_WARNING("There is already a battery inside."))
		else if (user.unEquip(tool, src))
			cell = tool
			to_chat(user, SPAN_NOTICE("You slot \the [tool] into \the [src]."))
			announce_state()
		return TRUE
	return ..()

/// Датаджек втыкается и в нет-станцию: дальше всё как с APC.
/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (istype(A, /obj/machinery/ntnet_relay/portable))
		try_jack_in(A, user)
		return TRUE
	return ..()

/datum/design/item/cyber_netstation
	name = "portable NET station"
	id = "cyber_netstation"
	req_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)
	materials = list(MATERIAL_STEEL = 8000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 1000)
	build_path = /obj/item/device/cyber_netstation

/// Чертёж открывается вместе с реле NTNet (ветка DAIS).
/datum/technology/telecommunications/New()
	..()
	if (id == "ntnet_relay_communications_dais")
		unlocks_designs = unlocks_designs + "cyber_netstation"

/singleton/hierarchy/supply_pack/engineering/cyber_netstation
	name = "Equipment - Portable NET station"
	contains = list(/obj/item/device/cyber_netstation)
	cost = 60
	containername = "portable NET station crate"

#undef CYBER_NET_GRACE
#undef CYBER_VOID_COLOR
#undef CYBER_STATION_DRAIN


// ===========================================================================
// РАЗДЕЛ «tapeworm»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЧЕРВЬ (скрипт TAPEWORM, команда WORM). Прогрызает один блок льда БЕЗ тревоги.
// Цена тишины:
//  * медленно: CYBER_WORM_BITE на каждую единицу прочности (обычный лёд -- 12 с,
//    чёрный -- 36 с, военный -- 56 с);
//  * один червь на раннера, один блок, только вплотную; дальше CYBER_WORM_LEASH
//    тайлов от хозяина он умирает и прогресс теряется;
//  * всё время работы греет деку -- на чёрный лёд уходит почти весь запас;
//  * дыра затягивается за CYBER_WORM_HOLE;
//  * его видно всем в Сети, а MEND, сброс антивируса и тревога крепости его убивают.
//
// СЛЕД. Дыра затянется, а шрам на льду останется до конца смены. Щёлкнув по нему, сисоп читает
// подпись деки, которая кормила червя. С чем сравнить: подпись стоит на самой деке (осмотр вынутой деки, строка
// деки на столе реконфигурации). Шрам убирает только MEND, брошенный точно в него.
// ---------------------------------------------------------------------------
#define CYBER_WORM_BITE   (4 SECONDS)
#define CYBER_WORM_LEASH  4
#define CYBER_WORM_HEAT   1.7                // за CYBER_TICK; дека за это время остывает на 1
#define CYBER_WORM_HOLE   (40 SECONDS)
#define CYBER_WORM_COLOR  "#acd850"
#define CYBER_SCAR_MAX    60

/singleton/cyber_script/tapeworm
	name = "TAPEWORM"
	desc = "A patient parasite that gnaws through one block of ICE without raising an alarm. Slow, keeps the deck hot, dies if you wander off, and the hole closes quickly. Anyone in the Web can see it feeding."
	heat = 8
	cooldown = 10 SECONDS
	command = "worm"
	usage = "worm \[north|south|east|west\]"
	schematic_weight = 10
	schematic_power = 40

/singleton/cyber_script/tapeworm/console(mob/observer/cyberspace/user, list/args_list)
	var/direction = user.dir
	if (length(args_list))
		direction = text2dir(lowertext(args_list[1]))
	if (!(direction in GLOB.cardinal))
		user.console_error("Usage: worm \[north|south|east|west\]")
		return
	user.run_script(src, get_step(user, direction))

/singleton/cyber_script/tapeworm/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isturf(target) || get_dist(user, target) > 1)
		return "TAPEWORM: stand right next to the ICE."
	if (user.tapeworm)
		return "A worm is already feeding. It must finish or die first."
	if (!user.web.ice_level(target))
		return "TAPEWORM: there is no ICE that way. Stand right next to a block and face it."
	for (var/datum/cyber_tapeworm/W in user.web.tapeworms)
		if (W.spot == target)
			return "Another worm is already in that block."
	return null

/singleton/cyber_script/tapeworm/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_tapeworm/W = new
	W.runner = user
	W.spot = target
	W.need = user.web.ice_hp(user.web.ice_level(target)) * CYBER_WORM_BITE / CYBER_TICK
	W.kind = src
	W.need = max(1, round(W.need * pace))
	user.tapeworm = W
	user.web.tapeworms += W
	user.set_dir(get_dir(user, target))
	user.console_print("TAPEWORM: feeding. [round(W.need * CYBER_TICK / 10)]s to breach. Stay within [CYBER_WORM_LEASH] tiles.", CYBER_WORM_COLOR)
	sound_to(user, sound('sound/hallucinations/growl2.ogg', volume = 25))
	W.redraw()


/singleton/cyber_script/tapeworm
	/// множитель времени на блок
	var/pace = 1

/// Блок прогрызен.
/singleton/cyber_script/tapeworm/proc/fed(mob/observer/cyberspace/user, turf/T)
	return

/datum/cyber_tapeworm
	var/singleton/cyber_script/tapeworm/kind
	var/mob/observer/cyberspace/runner
	var/turf/spot
	var/progress = 0
	var/need = 1
	var/stage = 0

/datum/cyber_tapeworm/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.tapeworms -= src
	if (runner && runner.tapeworm == src)
		runner.tapeworm = null
	redraw()
	runner = null
	spot = null
	return ..()

/datum/cyber_tapeworm/proc/redraw()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (spot && R.z == spot.z)
			R.refresh_view(TRUE)

/datum/cyber_tapeworm/proc/die(reason)
	if (runner && !runner.leaving)
		runner.console_error("TAPEWORM died: [reason]")
		runner.ice_shards(spot, 6, 20)
		sound_to(runner, sound('sound/hallucinations/growl3.ogg', volume = 25))
	qdel(src)

/datum/cyber_tapeworm/proc/tick()
	var/singleton/cyber_web/web = runner.web
	if (!web.ice_level(spot))   // лёд исчез сам
		qdel(src)
		return
	if (runner.z != spot.z || get_dist(runner, spot) > CYBER_WORM_LEASH)
		die("you left it behind.")
		return
	var/datum/cyber_fortress/F = web.fortress_of(spot)
	if (F && F.alarmed["\ref[runner]"] > world.time)
		die("the fortress is awake and hunting for it.")
		return
	runner.deck.add_heat(CYBER_WORM_HEAT)
	if (!runner.deck.can_take(CYBER_WORM_HEAT))
		runner.deck.heat = runner.deck.max_heat
		die("the deck is overheated.")
		return
	progress++
	if (progress >= need)
		web.ice_damage -= spot
		web.melt_ice(spot, CYBER_WORM_HOLE)
		web.leave_scar(spot, runner.deck)
		runner.console_print("TAPEWORM: through. The hole closes in [CYBER_WORM_HOLE / 10]s.", CYBER_COLOR_LINKED)
		for (var/mob/observer/cyberspace/R in web.runners)
			R.ice_shatter_fx(spot)
		sound_to(runner, sound('sound/effects/phasein.ogg', volume = 25))
		var/mob/observer/cyberspace/host = runner
		var/turf/T = spot
		var/singleton/cyber_script/tapeworm/K = kind
		qdel(src)
		K?.fed(host, T)
		return
	var/now = round(progress / need * 10)
	if (now != stage)
		stage = now
		redraw()
		if (now % 2)
			sound_to(runner, sound('sound/items/eatfood.ogg', volume = 12))

/singleton/cyber_web
	var/list/tapeworms = list()

/mob/observer/cyberspace
	var/datum/cyber_tapeworm/tapeworm
	var/list/shown_worms = list()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && tapeworm)
		tapeworm.tick()

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving)
		QDEL_NULL(tapeworm)
	return ..()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_worms)

/// Червь поверх блока: хвост торчит изо льда, под ним растёт дыра.
/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_tapeworm/W in web.tapeworms)
		if (!W.spot || W.spot.z != z || !visible[W.spot])
			continue
		var/key = "\ref[W]-[W.stage]"
		keep[key] = TRUE
		if (shown_worms[key])
			continue
		var/image/I = image(CYBER_ICON, W.spot, "tapeworm")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_NODE
		I.color = CYBER_WORM_COLOR
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		// выеденная дыра растёт под червём
		var/image/hole = image(CYBER_ICON, "wormhole")
		hole.color = "#02060a"
		hole.appearance_flags = RESET_COLOR
		var/gone = 0.25 + W.stage * 0.09
		hole.transform = matrix(gone, 0, 0, 0, gone, 0)
		I.underlays += hole
		shown_worms[key] = I
		client.images += I
	prune(shown_worms, keep)

// ---------------------------------------------------------------------------
// Шрам
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	var/deck_mark

/// Подпись деки: одна на всю её жизнь.
/obj/item/organ/internal/augment/active/cyberdeck/proc/signature()
	if (!deck_mark)
		deck_mark = uppertext("[copytext(md5("\ref[src][world.time][rand(1, 99999)]"), 1, 4)]-[rand(10, 99)]")
	return deck_mark

/obj/item/organ/internal/augment/active/cyberdeck/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("A line of tiny characters is etched next to the contacts: <b>[signature()]</b>."))

/datum/cyber_scar
	var/turf/spot
	var/mark
	var/when

/singleton/cyber_web
	var/list/scars = list()

/singleton/cyber_web/proc/leave_scar(turf/T, obj/item/organ/internal/augment/active/cyberdeck/D)
	if (!T || !D)
		return
	heal_scar(T)
	var/datum/cyber_scar/S = new
	S.spot = T
	S.mark = D.signature()
	S.when = stationtime2text()
	scars += S
	if (length(scars) > CYBER_SCAR_MAX)
		scars.Cut(1, 2)

/singleton/cyber_web/proc/scar_at(turf/T)
	for (var/datum/cyber_scar/S in scars)
		if (S.spot == T)
			return S

/singleton/cyber_web/proc/heal_scar(turf/T)
	var/datum/cyber_scar/S = scar_at(T)
	if (!S)
		return FALSE
	scars -= S
	return TRUE

/mob/observer/cyberspace
	var/list/shown_scars = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_scars)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_scar/S in web.scars)
		if (S.spot.z != z || !visible[S.spot])
			continue
		var/key = "\ref[S]"
		keep[key] = TRUE
		if (shown_scars[key])
			continue
		var/image/I = image(CYBER_ICON, S.spot, "wormhole")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_ICE + 0.5
		I.color = CYBER_WORM_COLOR
		I.alpha = 170
		I.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		shown_scars[key] = I
		client.images += I
	prune(shown_scars, keep)

/mob/observer/cyberspace/click_scenery(atom/A, params)
	. = ..()
	if (. || !client || leaving || web_suspended || !A)
		return
	var/turf/T = get_turf(A)
	var/datum/cyber_scar/S = (T && T.z == z) ? web.scar_at(T) : null
	if (!S || get_dist(src, T) > 2)
		return
	if (sysop_rights())
		console_print("Gnawed from the outside, [S.when]. Saliva: <b>[S.mark]</b>.", CYBER_WORM_COLOR)
	else
		console_print("Something ate its way through here.", CYBER_WORM_COLOR)
	cyber_ring(T, CYBER_WORM_COLOR, 2, 5)
	return TRUE

/// MEND заращивает лёд вместе с червём. Брошенный точно в шрам -- убирает и его.
/singleton/cyber_script/tech/mend/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = isturf(target) ? target : null
	for (var/datum/cyber_tapeworm/W in user.web.tapeworms.Copy())
		if (T ? (W.spot == T) : (W.spot.z == user.z && get_dist(user, W.spot) <= 6))
			W.die("the ICE closed on it.")
			user.console_print("MEND: something was crushed in the ICE.", CYBER_COLOR_LINKED)
	return ..()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	for (var/datum/cyber_tapeworm/W in tapeworms.Copy())
		if (P.has_turf(W.spot))
			W.die("an antivirus purge burned it.")
	return ..()

#undef CYBER_WORM_BITE
#undef CYBER_WORM_LEASH
#undef CYBER_WORM_HEAT
#undef CYBER_WORM_HOLE
#undef CYBER_WORM_COLOR
#undef CYBER_SCAR_MAX


// ===========================================================================
// РАЗДЕЛ «backdoor»
// ===========================================================================
// ---------------------------------------------------------------------------
// БЭКДОРЫ. В Сети: INSTALL BACKDOOR <NID> на уже взломанное устройство -- с живым
// соединением, со снятым файрволом или под прокси. Потом в РЕАЛЬНОМ мире хозяин деки
// вызывает бэкдор (Trigger Backdoor): над устройством у него одного
// загорается знак с меню действий. Работает CYBER_BACKDOOR_TIME, затем сгорает.
//
// Нужны NTNet и устройство в CYBER_BACKDOOR_RANGE тайлах. Стирают бэкдоры сброс
// антивируса и SCRUB сисопа. Поддержать новое устройство = переопределить
// backdoor_options() и backdoor_act() у его /singleton/cyber_node.
// Бэкдор в чужом протезе и передача бэкдора другой деке -- «backdoor_flesh».
// ---------------------------------------------------------------------------
#define CYBER_BACKDOOR_TIME   (10 SECONDS)
#define CYBER_BACKDOOR_RANGE  9
#define CYBER_BACKDOOR_MAX    4              // на одну деку; пятый вытесняет самый старый
#define CYBER_BACKDOOR_COLOR  "#e6bc46"

/singleton/cyber_script/backdoor
	name = "TRAINER"
	desc = "Plants a one-shot backdoor in a device you have already hacked. Later, in the flesh and within nine tiles, you can trigger it and control the device for ten seconds."
	heat = 20
	cooldown = 12 SECONDS
	command = "install"
	usage = "trainer &lt;NID&gt;"
	schematic_weight = 10
	schematic_power = 30

/singleton/cyber_script/backdoor/accepts(list/args_list)
	return length(args_list) && lowertext(args_list[1]) == "backdoor"

/singleton/cyber_script/backdoor/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/backdoor/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/O = target
	var/singleton/cyber_node/N = istype(O) ? user.web.node_for(O) : null
	if (!N)
		return "TRAINER needs a device as its target."
	if (!length(N.backdoor_options(O)))
		return "The [N.name] has nothing a backdoor could hold on to."
	if (!user.has_hacked(O))
		return "The [N.name] is not hacked. CONNECT to it, CRACK it or cover it with a SEED first."
	if (user.deck.backdoor_on(O))
		return "Your backdoor is already in there."
	var/turf/OT = get_turf(O)
	if (!OT || OT.z != user.z || get_dist(user, OT) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	return null

/singleton/cyber_script/backdoor/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = user.deck
	if (length(deck.backdoors) >= deck.backdoor_max)
		qdel(deck.backdoors[1])
	var/datum/cyber_backdoor/B = new
	B.target = target
	B.deck = deck
	deck.backdoors += B
	user.web.backdoors += B
	user.console_print("TRAINER planted in [user.web.nid_of(target)], [cyber_area_name(target)] ([length(deck.backdoors)]/[deck.backdoor_max]). Back in the flesh, get close and use \"Trigger Backdoor\".", CYBER_BACKDOOR_COLOR)
	user.cyber_ring(get_turf(target), CYBER_BACKDOOR_COLOR, 3, 7)
	user.data_stream_fx(get_turf(target), CYBER_BACKDOOR_COLOR, 4)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 30))
	var/mob/living/carbon/human/H = user.body
	if (istype(H))
		H.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor

/// Взломано ли устройство: живое соединение, снятый файрвол или прокси на нём самом.
/mob/observer/cyberspace/proc/has_hacked(obj/O)
	return linked[O] > world.time || web.is_breached(O) || (web.proxy_on(O) ? TRUE : FALSE)


/datum/cyber_backdoor
	var/obj/target
	var/obj/item/organ/internal/augment/active/cyberdeck/deck
	/// сколько раз ещё сработает
	var/uses = 1
	/// когда погаснет; 0 -- ещё не вызван
	var/active_until = 0
	var/obj/effect/cyber_backdoor/sign

/datum/cyber_backdoor/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.backdoors -= src
	if (deck)
		deck.backdoors -= src
	QDEL_NULL(sign)
	target = null
	deck = null
	return ..()

/// Как он называется в списках.
/datum/cyber_backdoor/proc/label()
	return target.name

/datum/cyber_backdoor/proc/wiped(reason)
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, SPAN_WARNING("Your deck twitches: the backdoor in \the [label()] is gone ([reason])."))
	qdel(src)

/singleton/cyber_web
	var/list/backdoors = list()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		if (P.has_turf(B.target))
			B.wiped("antivirus")

/obj/item/organ/internal/augment/active/cyberdeck
	var/list/backdoors = list()
	var/backdoor_max = CYBER_BACKDOOR_MAX

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		qdel(B)
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/backdoor_on(obj/O)
	for (var/datum/cyber_backdoor/B in backdoors.Copy())
		if (QDELETED(B.target))
			qdel(B)
		else if (B.target == O)
			return B

/// Чья это дека сейчас: хозяин импланта или человек в кресле сисопа.
/obj/item/organ/internal/augment/active/cyberdeck/proc/wearer()
	if (istype(owner))
		return owner
	var/obj/structure/bed/chair/office/netrunner/N = loc
	if (istype(N))
		return N.buckled_mob


// ---------------------------------------------------------------------------
// Реальный мир: вызов
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_trigger_backdoor()
	set name = "Trigger Backdoor"
	set category = "Object"
	set desc = "Wake a backdoor you planted in a nearby device."

	if (incapacitated())
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_cyberdeck()
	if (!deck || !length(deck.backdoors))
		to_chat(src, SPAN_NOTICE("You have no backdoors planted."))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/options = list()
	for (var/datum/cyber_backdoor/B in deck.backdoors.Copy())
		if (QDELETED(B.target))
			qdel(B)
			continue
		var/turf/T = get_turf(B.target)
		if (!T || T.z != z || get_dist(src, T) > CYBER_BACKDOOR_RANGE)
			continue
		if (B.active_until > world.time)
			B.open_menu(src)      // уже вызван -- снова показать меню
			return
		options["[B.label()] ([cyber_bearing(src, T)])"] = B
	if (!length(options))
		to_chat(src, SPAN_WARNING("None of your backdoors is within [CYBER_BACKDOOR_RANGE] tiles."))
		return
	if (!web.ntnet_on(z))
		to_chat(src, SPAN_WARNING("NO CARRIER. A backdoor needs NTNet."))
		return
	var/choice = options[1]
	if (length(options) > 1)
		choice = input(src, "Which backdoor?", "Trigger Backdoor") as null|anything in options
		if (!choice)
			return
	var/datum/cyber_backdoor/B = options[choice]
	if (QDELETED(B) || incapacitated() || get_cyberdeck() != deck || get_dist(src, get_turf(B.target)) > CYBER_BACKDOOR_RANGE)
		return
	B.activate(src)

/datum/cyber_backdoor/proc/activate(mob/living/carbon/human/H)
	var/turf/T = get_turf(target)
	if (!T || active_until)
		return
	active_until = world.time + CYBER_BACKDOOR_TIME
	deck.add_heat(5)
	sign = new (T, src, H)
	sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 35))
	to_chat(H, "<span style='color: [CYBER_BACKDOOR_COLOR]; font-family: monospace;'><b>TRAINER ON</b> :: [target.name] :: [CYBER_BACKDOOR_TIME / 10]s</span>")
	addtimer(new Callback(src, PROC_REF(burn_out)), CYBER_BACKDOOR_TIME)
	open_menu(H)

/datum/cyber_backdoor/proc/burn_out()
	if (QDELETED(src))
		return
	if (--uses > 0)
		active_until = 0
		QDEL_NULL(sign)
		return
	if (target)
		cyber_sparks(target, 1)
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, SPAN_NOTICE("The backdoor burns out."))
		sound_to(H, sound('sound/machines/sensors/contact_lost.ogg', volume = 20))
	qdel(src)

/datum/cyber_backdoor/proc/still_open(mob/living/carbon/human/H)
	return !QDELETED(src) && !QDELETED(target) && !QDELETED(H) && active_until > world.time && !H.incapacitated() && deck && deck.wearer() == H && H.z == get_z(target) && get_dist(H, get_turf(target)) <= CYBER_BACKDOOR_RANGE

/// Радиальное меню на устройстве. Остаётся открытым, пока бэкдор жив.
/datum/cyber_backdoor/proc/open_menu(mob/living/carbon/human/H)
	set waitfor = FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	while (still_open(H) && sign)
		var/singleton/cyber_node/N = web.node_for(target)
		var/list/options = N ? N.backdoor_options(target) : null
		if (!length(options))
			return
		var/list/choices = list()
		for (var/key in options)
			var/image/I = image(CYBER_ICON, options[key])
			I.color = CYBER_BACKDOOR_COLOR
			I.name = key
			choices[key] = I
		var/choice = show_radial_menu(H, sign, choices, "cyber_backdoor_\ref[src]", 36, new Callback(src, PROC_REF(still_open), H), FALSE, TRUE)
		if (!choice || !still_open(H))
			return
		cyber_malfunction_fx(target, CYBER_BACKDOOR_COLOR, FALSE)
		sound_to(H, sound('sound/machines/quiet_double_beep.ogg', volume = 30))
		N.backdoor_act(target, choice, H)
		cyber_log("used a cyberdeck backdoor on \the [target]: [choice].", H, get_turf(target))
		sleep(5)


/// Знак над устройством. Картинку видит только хозяин; щелчок по ней снова открывает меню.
/obj/effect/cyber_backdoor
	name = "backdoor"
	desc = "Your way in."
	icon = null
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/datum/cyber_backdoor/link
	var/mob/living/carbon/human/viewer
	var/image/picture

/obj/effect/cyber_backdoor/Initialize(mapload, datum/cyber_backdoor/B, mob/living/carbon/human/H)
	. = ..()
	if (!B || !H)
		return INITIALIZE_HINT_QDEL
	link = B
	viewer = H
	picture = image(CYBER_ICON, src, "backdoor")
	picture.plane = EFFECTS_ABOVE_LIGHTING_PLANE
	picture.color = CYBER_BACKDOOR_COLOR
	picture.mouse_opacity = 2
	picture.pixel_x = B.target.pixel_x
	picture.pixel_y = B.target.pixel_y
	var/image/frame = image(CYBER_ICON, "cage")
	frame.alpha = 150
	picture.overlays += frame
	if (H.client)
		H.client.images += picture
	picture.transform = matrix(2.5, 0, 0, 0, 2.5, 0)
	picture.alpha = 0
	animate(picture, transform = matrix(), alpha = 255, time = 3, easing = BACK_EASING | EASE_OUT)
	animate(alpha = 120, time = CYBER_BACKDOOR_TIME - 25)
	animate(alpha = 255, time = 2)   // последние секунды мигает
	animate(alpha = 30, time = 5)
	animate(alpha = 255, time = 5)
	animate(alpha = 0, time = 10)

/obj/effect/cyber_backdoor/Destroy()
	if (viewer && viewer.client)
		viewer.client.images -= picture
	viewer = null
	link = null
	picture = null
	return ..()

/obj/effect/cyber_backdoor/Click()
	if (usr == viewer && link)
		link.open_menu(viewer)


// ---------------------------------------------------------------------------
// Что умеет бэкдор на каждом виде устройств: "действие" -> состояние иконки
// ---------------------------------------------------------------------------
/singleton/cyber_node/proc/backdoor_options(obj/O)
	return null

/singleton/cyber_node/proc/backdoor_act(obj/O, action, mob/living/user)
	return

/singleton/cyber_node/gateway/backdoor_options(obj/O)
	var/obj/machinery/door/D = O
	var/obj/machinery/door/airlock/A = O
	. = list()
	if (D.density)
		.["Open"] = "act_open"
	else
		.["Close"] = "act_close"
	if (istype(A))
		if (A.locked)
			.["Raise bolts"] = "act_unlock"
		else
			.["Drop bolts"] = "act_lock"

/singleton/cyber_node/gateway/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/door/D = O
	var/obj/machinery/door/airlock/A = O
	switch (action)
		if ("Open")
			if (istype(A) && A.locked)
				A.unlock()
			D.open()
		if ("Close")
			if (istype(A) && A.locked)
				A.unlock()
			D.close()
		if ("Drop bolts")
			A.lock()
		if ("Raise bolts")
			A.unlock()

/singleton/cyber_node/apc/backdoor_options(obj/O)
	var/obj/machinery/power/apc/A = O
	. = list()
	.[A.operating ? "Cut power" : "Restore power"] = "act_power"
	.["Flicker lights"] = "act_light"
	if (A.locked)
		.["Unlock panel"] = "act_unlock"

/singleton/cyber_node/apc/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/power/apc/A = O
	switch (action)
		if ("Cut power", "Restore power")
			A.toggle_breaker()
		if ("Flicker lights")
			A.cyber_flicker(10)
		if ("Unlock panel")
			A.locked = FALSE
			A.update_icon()

/singleton/cyber_node/optic/backdoor_options(obj/O)
	return list("Blind for 60s" = "act_blind")

/singleton/cyber_node/optic/backdoor_act(obj/O, action, mob/living/user)
	cyber_blind_camera(O, 60 SECONDS)

/singleton/cyber_node/sentry/backdoor_options(obj/O)
	return list("Stand down / rearm" = "act_power")

/singleton/cyber_node/sentry/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/turretid/C = O
	if (istype(C))
		C.enabled = !C.enabled
		C.updateTurrets()
		return
	var/obj/machinery/porta_turret/T = O
	T.enabled = !T.enabled

/singleton/cyber_node/terminal/backdoor_options(obj/O)
	return list("Black out for 20s" = "act_blind")

/singleton/cyber_node/terminal/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/M = O
	if (M.set_stat(MACHINE_STAT_NOPOWER, TRUE))
		M.queue_icon_update()
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_power), M), 20 SECONDS)

/singleton/cyber_node/environment/backdoor_options(obj/O)
	if (istype(O, /obj/machinery/firealarm))
		return list("Fire alarm" = "act_light", "Reset alarm" = "act_unlock")

/singleton/cyber_node/environment/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/firealarm/F = O
	if (action == "Fire alarm")
		F.alarm()
	else
		F.reset()

/singleton/cyber_node/switch_node/backdoor_options(obj/O)
	return list("Press" = "act_power")

/singleton/cyber_node/switch_node/backdoor_act(obj/O, action, mob/living/user)
	var/obj/machinery/light_switch/L = O
	if (istype(L))
		L.set_state(!L.on)
		return
	var/obj/machinery/button/B = O
	B.activate(user)

/// Ослепить камеру на время; в строй она возвращается сама.
/proc/cyber_blind_camera(obj/machinery/camera/K, duration)
	if (!istype(K) || !K.set_stat(MACHINE_STAT_EMPED, TRUE))
		return FALSE
	K.affected_by_emp_until = world.time + duration
	K.update_icon()
	K.update_coverage()
	START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)
	return TRUE

#undef CYBER_BACKDOOR_TIME
#undef CYBER_BACKDOOR_RANGE
#undef CYBER_BACKDOOR_MAX
#undef CYBER_BACKDOOR_COLOR


// ===========================================================================
// РАЗДЕЛ «schematics»
// ===========================================================================
// ---------------------------------------------------------------------------
// СХЕМАТИКИ СКРИПТОВ И БОТНЕТ.
//  1. НАЙТИ. Обрывки исходников сами всплывают в Сети, пока в ней есть раннеры. Видны
//     вблизи; PING и SCAN показывают направление. За пределами станции (через
//     нет-станцию) они попадаются вдвое чаще.
//  2. ЗАБРАТЬ. GRAB вплотную, CYBER_SCHEM_GRAB_TIME не отходить. Схематика ложится в кэш
//     деки (общий с военными чертежами); разрыв связи портит её с шансом 50%.
//  3. ВЫНЕСТИ. Программа deckware пишет её на дискету. Осмотр дискеты показывает, сколько
//     вычислительной мощности просит сборка.
//     Найденный код неизвестен, пока его не расшифруют в той же программе («cipher»).
//  4. БОТНЕТ. INSTALL BOTNET <NID> на взломанную консоль (10 TFLOPS) или КПК (5). Боты
//     живут и после выхода из Сети. Их убивают антивирус, SCRUB и поломка консоли,
//     а внимательный техник видит их в журнале консоли.
//  5. СОБРАТЬ. Там же, в deckware, с дискеты или прямо из кэша: считает ботнет любой
//     силы: труд = schematic_power x CYBER_COMPILE_TIME, время = труд / мощность. Ботнет
//     погас -- сборка ждёт. Итог -- файл скрипта на дискете, а без неё чип; треть ботов сгорает.
//
// Скрипт попадает в находки, если у него задан schematic_weight. Каждый -- ОДИН на раунд: забрали -- больше не
// всплывёт (taken_code, сюда же исходники с военных баз), истлел нетронутым -- вернулся в общую кучу.
// ---------------------------------------------------------------------------
#define CYBER_SCHEM_MAX        3
#define CYBER_SCHEM_HOME       80            // %, что обрывок с родным отделом всплывёт там
#define CYBER_SCHEM_LIFE       (6 MINUTES)
#define CYBER_SCHEM_FIRST      (3 MINUTES)
#define CYBER_SCHEM_GAP_MIN    (3 MINUTES)
#define CYBER_SCHEM_GAP_MAX    (6 MINUTES)
#define CYBER_SCHEM_GRAB_TIME  (5 SECONDS)
#define CYBER_SCHEM_FILE_SIZE  4
#define CYBER_SCHEM_COLOR      "#6cd8b8"
#define CYBER_BOT_CONSOLE      10            // TFLOPS с обычного процессора
#define CYBER_BOT_CPU          5             // TFLOPS на единицу processing_power: 5 КПК, 10 консоль, 20 фотонный
#define CYBER_CPU_WEAR         (1 MINUTE)    // работы под нагрузкой на единицу износа; отказ на 50
#define CYBER_COMPILE_TIME     90            // секунд, если мощность ботнета равна schematic_power
#define CYBER_COMPILE_STEP     (3 SECONDS)

/singleton/cyber_script
	/// вес находки в Сети; 0 -- схематики не бывает
	var/schematic_weight = 0
	/// сколько TFLOPS нужно, чтобы собрать скрипт
	var/schematic_power = 30
	/// начала путей отсеков, где этот обрывок обычно всплывает; пусто -- где угодно
	var/list/schematic_home

/// Что выдаёт сборка.
/singleton/cyber_script/proc/compiled_file()
	return cyber_script_file(src)


// ---------------------------------------------------------------------------
// Скрипты, которые можно получить только сборкой (вместе с TAPEWORM и BACKDOOR)
// ---------------------------------------------------------------------------


// Лёд для имплантов тоже пишут из исходников: сборка выдаёт файл .ICE для
// стола реконфигурации. Команды нет, в деку такое не ставится. Уровни льда -- «body_ice».
/singleton/cyber_script/ice_image
	/// какой лёд собирается
	var/ice_type

/singleton/cyber_script/ice_image/compiled_file()
	return cyber_ice_file(ice_type)

/singleton/cyber_script/ice_image/black
	name = "BLACK ICE"
	desc = "Lethal ICE for implants. Compiles into an image for a neural reconfiguration table."
	hand_color = CYBER_COLOR_ICE_BLACK
	schematic_weight = 5
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/black

/singleton/cyber_script/ice_image/military
	name = "MILITARY ICE"
	desc = "Fleet ICE for implants. Compiles into an image for a neural reconfiguration table."
	hand_color = CYBER_COLOR_MIL
	schematic_weight = 2
	schematic_power = 90
	ice_type = /singleton/cyber_body_ice/black/military


// ---------------------------------------------------------------------------
// Обрывок в Сети
// ---------------------------------------------------------------------------
/datum/cyber_schematic
	var/turf/spot
	var/singleton/cyber_script/script
	var/expire = 0

/datum/cyber_schematic/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.schematics -= src
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.grab_target == src)
			R.grab_target = null
			R.console_error("GRAB: the fragment has decayed.")
	web.refresh_around(spot)
	spot = null
	return ..()

/singleton/cyber_web
	var/list/schematics = list()
	/// исходники, которые кто-то уже унёс
	var/list/taken_code = list()
	var/next_schematic = 0
	var/list/botnet = list()

/singleton/cyber_web/register_runner(mob/observer/cyberspace/C)
	. = ..()
	if (!next_schematic)
		next_schematic = world.time + CYBER_SCHEM_FIRST

/singleton/cyber_web/stream_tick()
	. = ..()
	for (var/datum/cyber_schematic/S in schematics.Copy())
		if (S.expire <= world.time)
			qdel(S)
	if (!length(runners) || world.time < next_schematic || length(schematics) >= CYBER_SCHEM_MAX)
		return
	var/mob/observer/cyberspace/lucky = pick(runners)
	if (!aboard(lucky.z))                  // на выезде свои находки: «den», «darkweb»
		return
	next_schematic = world.time + rand(CYBER_SCHEM_GAP_MIN, CYBER_SCHEM_GAP_MAX)
	spawn_schematic(lucky.z)

/// Исходники, которых ещё никто не забрал и которые сейчас нигде не лежат.
/singleton/cyber_web/proc/loose_code()
	. = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.schematic_weight && !(S in taken_code))
			.[S] = S.schematic_weight
	for (var/datum/cyber_schematic/F in schematics)
		. -= F.script

/// Пол станции в отсеке, путь которого начинается с одного из prefixes.
/singleton/cyber_web/proc/home_turf(list/prefixes)
	for (var/i = 1 to 2000)
		var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), pick(GLOB.using_map.station_levels))
		if (!istype(T, /turf/simulated/floor))
			continue
		var/where = "[T.loc.type]"
		for (var/prefix in prefixes)
			if (findtext(where, prefix) == 1 && can_enter(T) && !fortress_turfs[T])
				return T
	return null

/// Выбросить обрывок на уровень z (или точно на тайл at).
/singleton/cyber_web/proc/spawn_schematic(zlevel, turf/at)
	var/list/pool = loose_code()
	if (!length(pool))                     // всё уже разобрали
		return null
	var/singleton/cyber_script/what = pickweight(pool)
	if (!at && length(what.schematic_home) && prob(CYBER_SCHEM_HOME))
		at = home_turf(what.schematic_home)
	if (!at)
		for (var/i = 1 to 300)
			var/turf/T = locate(rand(8, world.maxx - 8), rand(8, world.maxy - 8), zlevel)
			if (istype(T, /turf/simulated/floor) && can_enter(T) && !fortress_turfs[T])
				at = T
				break
	if (!at)
		return null
	var/datum/cyber_schematic/F = new
	F.spot = at
	F.script = what
	F.expire = world.time + CYBER_SCHEM_LIFE
	schematics += F
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z == at.z && get_dist(R, at) <= CYBER_PING_RANGE * 2)
			R.console_print("Your deck catches a stray checksum: unsigned source code is drifting nearby.", CYBER_SCHEM_COLOR)
			sound_to(R, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
	refresh_around(at)
	return F


/mob/observer/cyberspace
	var/list/shown_schematics = list()
	var/datum/cyber_schematic/grab_target
	var/grab_until = 0

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_schematics)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_schematic/S in web.schematics)
		if (!S.spot || S.spot.z != z || !visible[S.spot])
			continue
		keep[S] = TRUE
		if (shown_schematics[S])
			continue
		var/image/I = schematic_image(S.spot)
		shown_schematics[S] = I
		client.images += I
	prune(shown_schematics, keep)

/mob/observer/cyberspace/proc/schematic_image(turf/T)
	var/image/I = image(CYBER_ICON, T, "schematic")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_NODE
	I.color = CYBER_CIPHER_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/image/label = image(loc = T)
	label.plane = CYBER_PLANE_TEXT
	label.color = CYBER_CIPHER_COLOR
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, "UNKNOWN", 30)
	I.overlays += label
	animate(I, pixel_y = 5, time = 12, loop = -1, easing = SINE_EASING)
	animate(pixel_y = -2, time = 12, easing = SINE_EASING)
	return I

/mob/observer/cyberspace/proc/schematic_bearings()
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot && S.spot.z == z && get_dist(src, S.spot) <= CYBER_PING_RANGE * 2)
			console_print("SOURCE FRAGMENT  [cyber_bearing(src, S.spot)]  decays in [cyber_clock(S.expire - world.time)]", CYBER_SCHEM_COLOR)

/mob/observer/cyberspace/do_ping()
	. = ..()
	schematic_bearings()

/mob/observer/cyberspace/console_scan()
	. = ..()
	schematic_bearings()

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("grab")
			console_grab()
			return TRUE
		if ("botnet")
			console_botnet()
			return TRUE
		if ("install")
			if (length(args_list) && lowertext(args_list[1]) == "backdoor")
				console_error("The TRAINER script is not loaded in your deck.")
				return TRUE
			if (length(args_list) && lowertext(args_list[1]) == "botnet")
				var/obj/O = console_target(args_list, 2)
				if (O)
					install_bot(O)
				return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_grab()
	var/datum/cyber_schematic/S
	for (var/datum/cyber_schematic/X in web.schematics)
		if (X.spot && X.spot.z == z && get_dist(src, X.spot) <= 1)
			S = X
			break
	if (!S)
		for (var/turf/T in range(1, src))
			var/datum/cyber_defense/D = web.defense_at(T)
			if (D?.touched(src))
				return
		console_error("Nothing to grab. Stand right next to a source fragment.")
		return
	if (grab_target)
		console_error("Already copying.")
		return
	if (length(deck.loot) >= deck.loot_max)
		console_error("The deck cache is full ([deck.loot_max]). Write it to a drive first.")
		return
	grab_target = S
	grab_until = world.time + CYBER_SCHEM_GRAB_TIME
	console_print("COPYING the fragment... do not move away for [CYBER_SCHEM_GRAB_TIME / 10]s.", CYBER_SCHEM_COLOR)
	sound_to(src, sound('sound/machines/dotprinter.ogg', volume = 25))
	grab_step()

/mob/observer/cyberspace/proc/grab_step()
	if (QDELETED(src) || leaving || !grab_target)
		return
	var/datum/cyber_schematic/S = grab_target
	if (!S.spot || S.spot.z != z || get_dist(src, S.spot) > 1 || !deck)
		grab_target = null
		console_error("GRAB: copy broken, you moved away.")
		return
	if (world.time < grab_until)
		data_stream_fx(S.spot, CYBER_SCHEM_COLOR, 4)
		addtimer(new Callback(src, PROC_REF(grab_step)), 1 SECOND)
		return
	grab_target = null
	var/datum/cyber_cipher/C = new (S.script)
	web.taken_code |= S.script
	deck.loot += C
	cyber_ring(S.spot, CYBER_SCHEM_COLOR, 6, 8)
	cyber_title("UNKNOWN CODE", C.mark, CYBER_CIPHER_COLOR)
	command_flash()
	sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 35))
	console_print("[C.label()] is in your deck cache.", CYBER_COLOR_LINKED)
	cyber_log("grabbed an encrypted schematic ([S.script.name]).", src)
	qdel(S)


// ---------------------------------------------------------------------------
// Файл на носителе. Кэш деки общий: военные чертежи и схематики (синглтоны)
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_schematic
	filetype = "NSC"
	size = CYBER_SCHEM_FILE_SIZE
	read_only = TRUE
	unsendable = TRUE   // по сети не переслать: только из рук в руки
	do_not_edit = TRUE
	var/script_type

/datum/computer_file/data/cyber_schematic/clone(rename = 0)
	var/datum/computer_file/data/cyber_schematic/F = ..()
	F.script_type = script_type
	return F

/datum/computer_file/data/cyber_schematic/calculate_size()
	size = CYBER_SCHEM_FILE_SIZE

/datum/computer_file/data/cyber_schematic/proc/setup(singleton/cyber_script/S)
	script_type = S.type
	filename = "[cyber_file_name(S)]_src"
	stored_data = "\[b\][S.name]\[/b\]\[br\][replacetext(html_encode(S.nfo()), "\n", "\[br\]")]\[br\]\[br\]Work to compile: \[b\][cyber_compile_work(S)] TFLOPS*s\[/b\]."

/// Сколько очков обработки просит сборка, TFLOPS x секунды.
/proc/cyber_compile_work(singleton/cyber_script/S)
	return S.schematic_power * CYBER_COMPILE_TIME


/proc/cyber_loot_name(datum/L)
	var/datum/cyber_cipher/C = L
	if (istype(C))
		return C.label()
	var/datum/cyber_imprint/P = L
	if (istype(P))
		return "pass of [P.owner]"
	var/singleton/cyber_mil_file/M = L
	if (istype(M))
		return M.name
	var/singleton/cyber_skill_image/I = L
	if (istype(I))
		return "[I.name] skill image"
	var/singleton/cyber_specimen/E = L
	if (istype(E))
		return "[E.name] archive"
	var/singleton/cyber_script/S = L
	return istype(S) ? "[S.title()] schematic" : "unknown file"

/// Новый файл для носителя из добычи в кэше деки.
/proc/cyber_loot_file(datum/L)
	var/datum/cyber_cipher/C = L
	if (istype(C))
		var/datum/computer_file/data/cyber_schematic/X = new
		X.lock(C)
		return X
	var/datum/cyber_imprint/P = L
	if (istype(P))
		return P.as_file()
	var/singleton/cyber_mil_file/M = L
	if (istype(M) && !M.source)
		var/datum/design/D = M.get_design()
		return D.file.clone()
	if (istype(L, /singleton/cyber_skill_image))
		return cyber_skill_file(L)
	if (istype(L, /singleton/cyber_specimen))
		var/datum/computer_file/data/cyber_specimen/E = new
		E.setup(L)
		return E
	var/singleton/cyber_script/S = istype(M) ? GET_SINGLETON(M.source) : L
	if (!istype(S))
		return null
	var/datum/computer_file/data/cyber_schematic/F = new
	F.setup(S)
	return F

/obj/item/stock_parts/computer/hard_drive/portable/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	for (var/datum/computer_file/data/cyber_schematic/F in stored_files)
		var/singleton/cyber_script/S = F.get_script()
		if (!S)
			continue
		to_chat(user, SPAN_NOTICE("Its label glows: <b>[S.title()]</b> source code. Work to compile: <b>[cyber_compile_work(S)] TFLOPS*s</b>."))


// ---------------------------------------------------------------------------
// Ботнет
// ---------------------------------------------------------------------------
/datum/cyber_bot
	var/obj/target
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/datum/cyber_bot/New(obj/T, obj/item/organ/internal/augment/active/cyberdeck/D)
	..()
	target = T
	deck = D
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.botnet += src

/datum/cyber_bot/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.botnet -= src
	target = null
	deck = null
	return ..()

/// TFLOPS этого бота сейчас: без питания, без NTNet или с мёртвым процессором -- ноль.
/datum/cyber_bot/proc/power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(target)
	if (!N || N.is_dead(target) || !web.ntnet_on(get_z(target)))
		return 0
	if (!istype(target, /obj/machinery/computer/modular) && !istype(target, /obj/item/modular_computer))
		return CYBER_BOT_CONSOLE                     // у старой консоли процессора-детали нет
	var/obj/item/stock_parts/computer/processor_unit/CPU = locate(PART_CPU) in target
	if (!CPU || !CPU.enabled || CPU.is_failing())
		return 0
	// до порога сбоев считает в полную силу, дальше слабеет: перед отказом остаётся меньше половины
	var/worn = max(0, CPU.get_damage_value() - CPU.damage_malfunction) / max(1, CPU.damage_failure - CPU.damage_malfunction)
	return max(1, round(CPU.processing_power * CYBER_BOT_CPU * (1 - 0.6 * worn), 1))

/datum/cyber_bot
	/// сколько процессор отработал с последней отметины
	var/strain = 0

/// Машина считала time: процессор изнашивается.
/datum/cyber_bot/proc/wear(time)
	strain += time
	if (strain < CYBER_CPU_WEAR || QDELETED(target))
		return
	strain -= CYBER_CPU_WEAR
	var/obj/item/stock_parts/computer/processor_unit/CPU = locate(PART_CPU) in target
	if (!CPU || CPU.is_failing())
		return
	CPU.damage_health(1)
	if (!CPU.is_failing())
		return
	note("processor failure")
	cyber_sparks(target, 3)
	if (!QDELETED(deck))
		deck.tell("PROCESSOR FAILURE: [cyber_area_name(target)].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')

/// Ботнет отработал time на деку.
/obj/item/organ/internal/augment/active/cyberdeck/proc/wear_bots(time)
	if (bot_mode != "compute" || mode_until > world.time)
		return
	for (var/datum/cyber_bot/B in bots())
		if (B.power())
			B.wear(time)

/singleton/cyber_web/proc/bots_of(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = list()
	for (var/datum/cyber_bot/B in botnet.Copy())
		if (QDELETED(B.target) || QDELETED(B.deck))
			qdel(B)
		else if (B.deck == D)
			. += B

/singleton/cyber_web/proc/bot_power(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = 0
	for (var/datum/cyber_bot/B in bots_of(D))
		. += B.power()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_bot/B in botnet.Copy())
		if (!QDELETED(B) && P.has_turf(B.target))
			B.burn(null, "antivirus")

/// SCRUB вычищает ботов и бэкдоры вокруг.
/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/count = 0
	for (var/datum/cyber_bot/B in user.web.botnet.Copy())
		if (!QDELETED(B) && B.deck != user.deck && B.deck != user.sysop_chair?.deck && get_z(B.target) == user.z && get_dist(user, get_turf(B.target)) <= 10)
			B.burn(user, "SCRUB")
			count++
	for (var/datum/cyber_backdoor/D in user.web.backdoors.Copy())
		if (D.deck != user.deck && get_z(D.target) == user.z && get_dist(user, get_turf(D.target)) <= 10)
			D.wiped("scrubbed by the sysop")
			count++
	if (count)
		user.console_print("SCRUB: [count] bot\s and backdoors erased.", CYBER_COLOR_LINKED)

/mob/observer/cyberspace/proc/install_bot(obj/O)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!istype(O, /obj/machinery/computer) && !istype(O, /obj/item/modular_computer))
		console_error("BOTNET runs on consoles and handhelds only.")
		return
	if (!has_hacked(O))
		console_error("The [N.name] is not hacked.")
		return
	var/turf/OT = get_turf(O)
	if (!OT || OT.z != z || get_dist(src, OT) > CYBER_PROXY_RANGE)
		console_error("The target is out of range.")
		return
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		if (B.target == O)
			console_error("That machine already works for you.")
			return
	if (!deck.can_take(CYBER_BOT_HEAT))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(CYBER_BOT_HEAT)
	var/datum/cyber_bot/B = deck.plant_bot(O)          // «botnet_hands»
	console_print("BOT online on [web.nid_of(O)]: +[B.power()] TFLOPS. Botnet total: [web.bot_power(deck)] TFLOPS.", CYBER_COLOR_LINKED)
	cyber_ring(OT, CYBER_SCHEM_COLOR, 4, 7)
	data_stream_fx(OT, CYBER_SCHEM_COLOR, 5)
	sound_to(src, sound('sound/machines/twobeep.ogg', volume = 30))

/mob/observer/cyberspace/proc/console_botnet()
	var/list/bots = web.bots_of(deck)
	console_print("BOTNET: [length(bots)] machine\s, [deck.raw_power()] TFLOPS, [deck.mode_until > world.time ? "restarting" : lowertext(cyber_bot_modes()[deck.bot_mode])].", CYBER_SCHEM_COLOR)
	for (var/datum/cyber_bot/B in bots)
		console_print("  [web.nid_of(B.target)]  [cyber_area_name(B.target)]  [B.power() ? "[B.power()] TFLOPS" : "OFFLINE"]", CYBER_SCHEM_COLOR)


// ---------------------------------------------------------------------------
// Сборка в реальном мире
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// собираемый скрипт и сколько труда осталось, TFLOPS x секунды
	var/singleton/cyber_script/compiling
	var/compile_left = 0
	var/compile_stalled = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_bot/B in web.botnet.Copy())
		if (B.deck == src)
			qdel(B)
	return ..()

/// Почему сборку нельзя начать; null -- можно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/compile_denial(singleton/cyber_script/S)
	if (!istype(S))
		return "The source is unreadable."
	if (compiling)
		return "The deck is already compiling [compiling.name]."
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.bot_power(src) <= 0)
		return "Compilation runs on a botnet, and none of your machines is online."
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/start_compile(singleton/cyber_script/S)
	compiling = S
	compile_left = cyber_compile_work(S)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	compile_stalled = FALSE
	var/mob/living/carbon/human/H = wearer()
	if (H)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace;'><b>COMPILING [S.name]</b> :: [compile_left] TFLOPS*s :: [cyber_clock(compile_left / max(1, web.bot_power(src)) * 10)]</span>")
		playsound(H, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/bots()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.bots_of(src)

/obj/item/organ/internal/augment/active/cyberdeck/proc/compile_step()
	if (QDELETED(src) || !compiling)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/living/carbon/human/H = wearer()
	var/power = web.bot_power(src)
	if (power <= 0)
		if (!compile_stalled)
			compile_stalled = TRUE
			if (H)
				to_chat(H, SPAN_WARNING("Compilation stalled: the botnet is not computing."))
				sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
		addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)
		return
	compile_stalled = FALSE
	compile_left -= power * CYBER_COMPILE_STEP / 10
	wear_bots(CYBER_COMPILE_STEP)
	var/list/bots = bots()
	// нагруженные машины видно: экран рвёт, корпус трещит
	var/datum/cyber_bot/busy = pick(bots)
	cyber_malfunction_fx(cyber_anchor(busy.target) || busy.target, CYBER_SCHEM_COLOR, prob(25))
	if (prob(40))
		playsound(get_turf(busy.target), 'sound/machines/dotprinter.ogg', 20, TRUE)
	if (compile_left > 0)
		addtimer(new Callback(src, PROC_REF(compile_step)), CYBER_COMPILE_STEP)
		return
	var/singleton/cyber_script/S = compiling
	compiling = null
	var/burned = 0
	for (var/i = 1 to max(1, round(length(bots) / 3)))
		var/datum/cyber_bot/B = pick_n_take(bots)
		if (!B)
			break
		if (istype(B, /datum/cyber_bot/core))      // «aicore»
			continue
		cyber_sparks(B.target, 3)
		qdel(B)
		burned++
	if (H)
		playsound(H, 'sound/machines/synth_yes.ogg', 35, FALSE)
		to_chat(H, "<span style='color: [CYBER_SCHEM_COLOR]; font-family: monospace; font-size: 120%;'><b>[S.name] COMPILED.</b></span>")
	// есть куда писать -- файл ложится туда, иначе дека выплёвывает новую флешку
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H ? H.cyber_data_disk() : own_disk()
	if (drive && cyber_write_file(drive, S.compiled_file()))
		if (!H)
			tell("[S.name] COMPILED. It is in your scratch space.", CYBER_SCHEM_COLOR, 'sound/machines/synth_yes.ogg')
			return
		to_chat(H, SPAN_NOTICE("The image is written to \the [drive]. [burned] bot\s burned out."))
		cyber_log("compiled [S.name] (to \the [drive]).", H)
		return
	if (!H && own_disk())                              // на пол рядом с ядром не плюём
		tell("No room in the scratch space for [S.name]. Delete something and compile it again.", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
		loot += S
		return
	var/obj/item/product = new /obj/item/stock_parts/computer/hard_drive/portable/cyber(get_turf(H || src), S.type)
	if (H)
		H.put_in_hands(product)
		to_chat(H, SPAN_NOTICE("Your deck ejects \a [product]. [burned] bot\s burned out."))
		cyber_log("compiled [S.name] (\the [product]).", H)

#undef CYBER_SCHEM_MAX
#undef CYBER_SCHEM_LIFE
#undef CYBER_SCHEM_FIRST
#undef CYBER_SCHEM_GAP_MIN
#undef CYBER_SCHEM_GAP_MAX
#undef CYBER_SCHEM_GRAB_TIME
#undef CYBER_SCHEM_FILE_SIZE
#undef CYBER_SCHEM_COLOR
#undef CYBER_BOT_CONSOLE
#undef CYBER_BOT_CPU
#undef CYBER_CPU_WEAR
#undef CYBER_COMPILE_TIME
#undef CYBER_COMPILE_STEP


// ===========================================================================
// РАЗДЕЛ «puppets»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПЕРЕХВАТ МАШИН. Раннер вселяется в машину прямо из Сети и возвращается обратно в
// аватар. Цели раскрывает PING (NID в скобках), перехват -- HIJACK <NID> или клик.
//
//  * БОТЫ (секьюритроны, клинботы...). Клиент остаётся в аватаре, глаз -- на боте.
//    Можно только ездить и проигрывать фразы, которые бот говорит сам
//    (cyber_phrases()). Его ИИ на это время молчит. Отпущенный стоит CYBER_BOT_DAZE,
//    потом едет туда, откуда его увели, и берётся за прежнее.
//  * БОРГ-ОБОЛОЧКА: каркас борга с платой B.O.R.I.S. (сборка и плата -- mods/ai).
//    Первый взлом записывает оболочку за декой: ИИ и чужие раннеры в неё больше не
//    войдут, а хозяин входит командой SHELL откуда угодно. Обычных боргов не трогаем.
//    Стереть запись -- мультитулом по открытой панели; гибель деки стирает её сама.
//  * ЭКЗОКОСТЮМЫ, пустые и с пилотом. Внутрь садится /mob/living/cyber_pilot; живой
//    пилот заперт, его приборы погашены, клики и рычаги не работают. Он может вырвать
//    линк (Cut Remote Link), а до конца взлома -- просто выключить питание.
//
// Связь рвут: ЭМИ, сброс антивируса, гибель/обесточивание машины, пропажа NTNet,
// перегрев деки, беда с телом раннера. Сам аватар всё это время стоит в Сети.
// ---------------------------------------------------------------------------
#define CYBER_HIJACK_RANGE       8
#define CYBER_HIJACK_BOT         (4 SECONDS)
#define CYBER_HIJACK_SHELL       (10 SECONDS)
#define CYBER_HIJACK_MECH        (10 SECONDS)
#define CYBER_HIJACK_PILOTED     (18 SECONDS)
#define CYBER_CUT_LINK_TIME      (15 SECONDS)
#define CYBER_REWIRE_TIME        (8 SECONDS)
#define CYBER_PUPPET_COLOR       "#dc6cc0"
#define CYBER_BOT_SPEAK_DELAY    (3 SECONDS)
#define CYBER_BOT_DAZE           (20 SECONDS)   // столько бот стоит, когда раннер его отпустил

/mob/living
	/// раннер, который сейчас управляет этой машиной
	var/mob/observer/cyberspace/cyber_session

/mob/living/silicon/robot
	/// дека, за которой записана оболочка
	var/obj/item/organ/internal/augment/active/cyberdeck/cyber_owner

/mob/living/exosuit
	/// "пилот", в котором сидит раннер
	var/mob/living/cyber_pilot/cyber_link
	/// орудие, которое раннер выбрал под левую кнопку; под правой -- парное ему
	var/cyber_main

/obj/item/organ/internal/augment/active/cyberdeck
	var/list/shells = list()

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	for (var/mob/living/silicon/robot/R in shells.Copy())
		R.cyber_unbind()
	return ..()


// ---------------------------------------------------------------------------
// Цели
// ---------------------------------------------------------------------------
/// "bot" / "shell" / "mech" или null, если машину нельзя перехватить в принципе.
/proc/cyber_puppet_kind(mob/living/M)
	if (istype(M, /mob/living/bot))
		return "bot"
	if (istype(M, /mob/living/exosuit))
		return "mech"
	var/mob/living/silicon/robot/R = M
	if (istype(R) && R.shell)
		return "shell"

/singleton/cyber_web
	/// машина -> до какого времени она раскрыта пингом (для всех)
	var/list/puppets_seen = list()
	var/list/puppet_nids = list()

/singleton/cyber_web/proc/puppet_nid(mob/living/M)
	var/key = "\ref[M]"
	. = puppet_nids[key]
	if (!.)
		var/prefix = "BT"
		switch (cyber_puppet_kind(M))
			if ("shell")
				prefix = "SH"
			if ("mech")
				prefix = "EX"
		do
			. = "[prefix][rand(1000, 9999)]"
		while (used_nids[.])
		used_nids[.] = TRUE
		puppet_nids[key] = .

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/mob/observer/cyberspace/R in runners.Copy())
		if (R.puppet && P.has_turf(R.puppet))
			R.release_puppet("an antivirus purge burned the uplink")


/mob/observer/cyberspace
	/// перехваченная машина
	var/mob/living/puppet
	/// моб, в котором сидит клиент (оболочка или /mob/living/cyber_pilot); у ботов -- null
	var/mob/living/remote
	var/puppet_mind_name
	var/fast_return = FALSE
	var/puppet_hot = FALSE
	var/puppet_net_warned = FALSE
	var/list/known_puppets = list()
	var/list/shown_puppets = list()
	var/mob/living/hijack_target
	var/hijack_until = 0
	var/next_phrase = 0
	var/obj/screen/cyber_button/speak/hud_speak
	var/obj/screen/cyber_button/to_web/hud_to_web

/obj/screen/cyber_button/speak
	name = "voice"
	action_id = "speak"
	screen_loc = "CENTER,CENTER+1"
	maptext_width = 128
	maptext_x = -48

/obj/screen/cyber_button/speak/Initialize()
	. = ..()
	set_look("petal_voice", CYBER_PUPPET_COLOR)

/// Шнур возврата: висит на экране оболочки и экзокостюма.
/obj/screen/cyber_button/to_web
	name = "cord"
	screen_loc = "EAST-1,CENTER"
	var/mob/observer/cyberspace/session

/obj/screen/cyber_button/to_web/Initialize()
	. = ..()
	set_look("hand_cord", CYBER_PUPPET_COLOR)

/obj/screen/cyber_button/to_web/Click()
	if (session && usr == session.remote)
		session.release_puppet()
	return TRUE

/obj/screen/cyber_button/to_web/Destroy()
	session = null
	return ..()

/mob/living/proc/cyber_return_to_web()
	set name = "Return to the Web"
	set category = "Web"
	var/mob/observer/cyberspace/C = cyber_session
	if (C && C.remote == src)
		C.release_puppet()


// ---------------------------------------------------------------------------
// Показ в Сети
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/do_ping()
	. = ..()
	var/found = 0
	for (var/mob/living/M in get_area(src))
		if (!ping_covers(M.loc) || !cyber_puppet_kind(M))
			continue
		web.puppets_seen[M] = world.time + CYBER_DETECT_TIME
		found++
	if (found)
		console_print("PING: [found] machine\s with an open uplink. HIJACK &lt;NID&gt; to take one over.", CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_puppets)

/mob/observer/cyberspace
	/// машины, которые раннер чует сам, без пинга (ИИ)
	var/list/felt_puppets = list()

/// Своя оболочка видна хозяину всегда.
/mob/observer/cyberspace/proc/sees_puppet(mob/living/M)
	if (QDELETED(M))
		return FALSE
	var/mob/living/silicon/robot/R = M
	return web.puppets_seen[M] > world.time || felt_puppets[M] || hijack_target == M || (istype(R) && deck && R.cyber_owner == deck)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	var/list/cands = web.puppets_seen.Copy()
	cands |= felt_puppets
	if (deck)
		cands |= deck.shells
	if (hijack_target)
		cands |= hijack_target
	for (var/mob/living/M in cands)
		if (QDELETED(M))
			web.puppets_seen -= M
			continue
		if (!sees_puppet(M) || M.z != z || !isturf(M.loc) || get_dist(src, M) > CYBER_NODE_VIEW)
			continue
		known_puppets[M] = world.time + CYBER_KNOWN_TIME
		var/mob/living/silicon/robot/R = M
		var/mine = istype(R) && R.cyber_owner && R.cyber_owner == deck
		var/col = mine ? CYBER_COLOR_LINKED : (M.cyber_session ? CYBER_COLOR_BREACHED : CYBER_PUPPET_COLOR)
		var/key = "\ref[M]-[col]"
		keep[key] = TRUE
		if (shown_puppets[key])
			continue
		var/image/I = image(CYBER_ICON, M, "puppet_[cyber_puppet_kind(M)]")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_ACTOR
		I.color = col
		I.pixel_x = -M.default_pixel_x
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		var/image/label = image(loc = M)
		label.plane = CYBER_PLANE_TEXT
		label.color = col
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, web.puppet_nid(M), 30)
		I.overlays += label
		shown_puppets[key] = I
		client.images += I
		I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
		animate(I, transform = matrix(), time = 4, easing = BACK_EASING | EASE_OUT)
	prune(shown_puppets, keep)

/mob/observer/cyberspace/proc/puppet_at(turf/T)
	for (var/mob/living/M in T)
		if (cyber_puppet_kind(M) && sees_puppet(M))
			return M

/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (client && !leaving && !web_suspended && A)
		var/turf/T = get_turf(A)
		var/mob/living/M = (T && T.z == z) ? puppet_at(T) : null
		if (M)
			var/list/mods = params2list(params)
			if (mods["shift"])
				to_chat(src, SPAN_NOTICE(describe_puppet(M)))
			else
				click_puppet(M)
			return
	return ..()

/mob/observer/cyberspace/proc/describe_puppet(mob/living/M)
	var/mob/living/silicon/robot/R = M
	. = "[web.puppet_nid(M)]  [uppertext(M.name)]  [cyber_bearing(src, M)]"
	if (istype(R) && R.cyber_owner)
		. += (R.cyber_owner == deck) ? "  YOURS" : "  BOUND TO ANOTHER DECK"
	if (M.cyber_session)
		. += "  UNDER REMOTE CONTROL"
	var/mob/living/exosuit/E = M
	if (istype(E))
		. += LAZYLEN(E.pilots) ? "  PILOTED" : "  EMPTY"
		. += web.proxy_covering(E) ? "  IN SEED REACH" : "  OUT OF SEED REACH"

/mob/observer/cyberspace/console_scan()
	. = ..()
	for (var/mob/living/M in known_puppets.Copy())
		if (QDELETED(M) || known_puppets[M] < world.time)
			known_puppets -= M
		else if (M.z == z && get_dist(src, M) <= CYBER_NODE_VIEW)
			console_print(describe_puppet(M), CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("hijack")
			var/mob/living/M = puppet_by_nid(args_list)
			if (M)
				start_hijack(M)
			return TRUE
		if ("shell", "shells")
			console_shell(args_list)
			return TRUE
		if ("speak")
			bot_speak(length(args_list) ? text2num(args_list[1]) : null)
			return TRUE
	return ..()

/mob/observer/cyberspace/proc/puppet_by_nid(list/args_list)
	if (!length(args_list))
		console_error("Usage: hijack &lt;NID&gt;")
		return null
	var/id = uppertext(args_list[1])
	for (var/mob/living/M in known_puppets | deck.shells)
		if (!QDELETED(M) && (known_puppets[M] > world.time || (M in deck.shells)) && web.puppet_nid(M) == id)
			return M
	console_error("Unknown machine '[html_encode(id)]'. PING to discover bots, shells and exosuits.")
	return null

/// SHELL: список своих оболочек; с NID или при единственной оболочке -- вход.
/mob/observer/cyberspace/proc/console_shell(list/args_list)
	var/list/mine = list()
	for (var/mob/living/silicon/robot/R in deck.shells)
		if (!QDELETED(R))
			mine += R
	if (!length(mine))
		console_error("No shell is bound to your deck. HIJACK a cyborg shell with a B.O.R.I.S. module first.")
		return
	if (!length(args_list) && length(mine) > 1)
		for (var/mob/living/silicon/robot/R in mine)
			console_print("[web.puppet_nid(R)]  [R.name]  [cyber_area_name(R)]  [puppet_denial(R) || "READY"]", CYBER_COLOR_LINKED)
		return
	var/mob/living/silicon/robot/R = length(args_list) ? puppet_by_nid(args_list) : mine[1]
	if (!R)
		return
	if (!(R in mine))
		console_error("That machine is not yours. HIJACK it.")
		return
	start_hijack(R)


// ---------------------------------------------------------------------------
// Взлом
// ---------------------------------------------------------------------------
/// Почему машину сейчас нельзя занять; null -- можно.
/mob/observer/cyberspace/proc/puppet_denial(mob/living/M)
	if (QDELETED(M) || M.stat == DEAD)
		return "NO SIGNAL"
	if (M.cyber_session)
		return "ANOTHER RUNNER IS INSIDE"
	if (!web.ntnet_on(get_z(M)))
		return "NO NTNET THERE"
	switch (cyber_puppet_kind(M))
		if ("bot")
			var/mob/living/bot/B = M
			if (!B.on)
				return "SWITCHED OFF"
			if (B.client)
				return "OCCUPIED"
		if ("shell")
			var/mob/living/silicon/robot/R = M
			if (R.cyber_owner && R.cyber_owner != deck)
				return "BOUND TO ANOTHER DECK"
			if (R.lockcharge)
				return "LOCKED DOWN"
			if (!R.cell || R.cell.charge <= 0 || !R.has_power)
				return "NO POWER"
		if ("mech")
			var/mob/living/exosuit/E = M
			if (!E.body || !E.head || !E.body.cell || E.body.cell.charge <= 50)
				return "NO POWER"
			if (E.maintenance_protocols)
				return "MAINTENANCE PROTOCOLS ACTIVE"
			if (LAZYLEN(E.pilots) && E.power != MECH_POWER_ON)
				return "THE PILOT HAS CUT THE POWER"
		else
			return "NOT A REMOTE MACHINE"
	return null

/mob/observer/cyberspace/proc/start_hijack(mob/living/M)
	if (web_suspended)
		console_error("Stop the device session first.")
		return
	if (hijack_target)
		console_error("A hijack is already running.")
		return
	var/denial = puppet_denial(M)
	if (denial)
		console_error("HIJACK refused: [denial].")
		return
	var/mob/living/silicon/robot/R = M
	if (istype(R) && R.cyber_owner == deck)   // своя оболочка: сразу и с любого места
		enter_puppet(M)
		return
	if (M.z != z || get_dist(src, M) > CYBER_HIJACK_RANGE)
		console_error("The machine is out of range ([CYBER_HIJACK_RANGE] tiles).")
		return
	var/mob/living/exosuit/E = M
	if (istype(E) && !needs_no_proxy && !web.proxy_covering(E))
		console_error("HIJACK refused: no proxy covers that exosuit. Lure it into one, or plant it closer.")
		return
	var/duration = CYBER_HIJACK_BOT
	var/heat = 15
	if (istype(R))
		duration = CYBER_HIJACK_SHELL
		heat = 25
	else if (istype(E))
		duration = LAZYLEN(E.pilots) ? CYBER_HIJACK_PILOTED : CYBER_HIJACK_MECH
		heat = 30
	if (!deck.can_take(heat))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(heat)
	hijack_target = M
	hijack_until = world.time + duration
	console_print("HIJACKING [web.puppet_nid(M)] ([M.name]): [duration / 10]s. Stay within [CYBER_HIJACK_RANGE] tiles.", CYBER_PUPPET_COLOR)
	sound_to(src, sound('sound/machines/dotprinter.ogg', volume = 25))
	refresh_view(TRUE)
	hijack_step()

/mob/observer/cyberspace/proc/hijack_step()
	if (QDELETED(src) || leaving || !hijack_target)
		return
	var/mob/living/M = hijack_target
	var/denial = puppet_denial(M)
	if (!denial && web_suspended)
		denial = "INTERRUPTED"
	if (!denial && (M.z != z || get_dist(src, M) > CYBER_HIJACK_RANGE))
		denial = "OUT OF RANGE"
	if (!denial && istype(M, /mob/living/exosuit) && !needs_no_proxy && !web.proxy_covering(M))
		denial = "OUT OF SEED REACH"
	if (denial)
		hijack_target = null
		console_error("HIJACK broken: [denial].")
		return
	if (world.time < hijack_until)
		if (!istype(M, /mob/living/exosuit))
			cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, prob(35))
		data_stream_fx(get_turf(M), CYBER_PUPPET_COLOR, 4)
		addtimer(new Callback(src, PROC_REF(hijack_step)), 1 SECOND)
		return
	hijack_target = null
	system_voice("hijack", TRUE)
	enter_puppet(M)


// ---------------------------------------------------------------------------
// Вселение и возврат
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/enter_puppet(mob/living/M)
	if (leaving || puppet || !puppet_mind() || puppet_denial(M))
		return FALSE
	abort_job()
	stop_device_session(TRUE)
	puppet = M
	M.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("took remote control of \the [M] from cyberspace.", operator_mob() || src, get_turf(M))
	if (!istype(M, /mob/living/exosuit))   // взлом экзокостюма снаружи не виден
		cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, TRUE)
	playsound(get_turf(M), 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	switch (cyber_puppet_kind(M))
		if ("bot")
			enter_bot(M)
		if ("shell")
			enter_shell(M)
		if ("mech")
			enter_mech(M)
	return TRUE

/mob/observer/cyberspace
	/// экзокостюм берётся и без прокси (ИИ)
	var/needs_no_proxy = FALSE

/// Чьими руками ведётся машина: тело раннера, ядро ИИ.
/mob/observer/cyberspace/proc/operator_mob()
	return body

/// Разум, который машина берёт взаймы. Тела у него может уже и не быть («engram»).
/mob/observer/cyberspace/proc/puppet_mind()
	var/mob/living/who = operator_mob()
	return who ? who.mind : null

/// Пересадить клиента из аватара. Разум остаётся разумом тела: машина берёт его взаймы.
/mob/observer/cyberspace/proc/possess(mob/living/T)
	close_console_window()
	teardown_view()
	web_suspended = TRUE
	remote = T
	var/datum/mind/D = puppet_mind()
	puppet_mind_name = D ? D.name : null
	T.mind = D
	T.ckey = ckey
	T.verbs |= /mob/living/proc/cyber_return_to_web
	hud_to_web = new
	hud_to_web.session = src
	if (T.client)
		T.client.screen |= hud_to_web
		cyber_jack_out_fx(T.client, FALSE)
		sound_to(T, sound('sound/effects/phasein.ogg', volume = 35))
	to_chat(T, "<span style='color: [CYBER_PUPPET_COLOR]; font-family: monospace; font-size: 120%;'><b>UPLINK ESTABLISHED</b> :: [puppet.name]</span>")

/// Вернуть раннера из машины: в аватар или (to_body) сразу в тело.
/mob/observer/cyberspace/proc/release_puppet(reason, to_body = FALSE)
	if (!puppet)
		return
	var/mob/living/M = puppet
	var/mob/living/T = remote
	puppet = null
	if (!QDELETED(M) && !istype(M, /mob/living/exosuit))
		cyber_malfunction_fx(M, CYBER_PUPPET_COLOR, reason ? TRUE : FALSE)
	M.cyber_session = null
	if (!T)
		leave_bot(M, to_body)
	else
		if (T.client && hud_to_web)
			T.client.screen -= hud_to_web
		QDEL_NULL(hud_to_web)
		T.verbs -= /mob/living/proc/cyber_return_to_web
		var/mob/living/exosuit/E = M
		if (istype(E))
			E.cyber_unlink()          // пока клиент ещё внутри: мех убирает с экрана свои приборы
		var/datum/mind/D = T.mind
		T.mind = null
		if (D)
			if (puppet_mind_name)
				D.name = puppet_mind_name   // борг переименовывает разум вместе с собой
			if (D == puppet_mind())
				D.current = operator_mob()
				D.active = FALSE
			else
				SSticker.minds -= D
		web_suspended = FALSE
		remote = null
		var/mob/home = (to_body && body) ? body : src
		if (T.ckey)
			fast_return = TRUE
			home.ckey = T.ckey
			fast_return = FALSE
		if (istype(T, /mob/living/cyber_pilot))
			qdel(T)
	if (reason)
		var/mob/listener = (to_body && body) || src
		to_chat(listener, SPAN_DANGER("UPLINK LOST: [reason]."))
		sound_to(listener, sound('sound/machines/sensors/contact_lost.ogg', volume = 35))
	if (!leaving && !to_body)
		console_print("UPLINK CLOSED. You are back in the Web.", CYBER_PUPPET_COLOR)

/// Возврат из машины -- без заставки: Веб уже загружен.
/mob/observer/cyberspace/loading_screen()
	if (!fast_return)
		return ..()
	command_flash()
	cyber_shake(3, 5)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving)
		hijack_target = null
		if (puppet)
			release_puppet(null, TRUE)
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && puppet)
		puppet_tick()

/// Нагрев за CYBER_TICK (дека за это время остывает на 1).
/mob/observer/cyberspace/proc/puppet_heat()
	var/mob/living/exosuit/E = puppet
	if (istype(E))
		return LAZYLEN(E.pilots) > 1 ? 1.6 : 1.3   // живой пилот сопротивляется
	return 0.5

/mob/observer/cyberspace/proc/puppet_tick()
	if (remote && !remote.client)
		web_kick(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")
		return
	var/lost = puppet_lost()
	if (lost)
		release_puppet(lost)
		return
	deck.add_heat(puppet_heat())
	if (deck.heat >= deck.max_heat)
		deck.heat = deck.max_heat
		release_puppet("your deck has overheated")
		return
	var/mob/listener = remote || src
	if (!puppet_hot && deck.heat > deck.max_heat * 0.8)
		puppet_hot = TRUE
		to_chat(listener, SPAN_DANGER("Your deck is close to overheating. The uplink will drop soon."))
		sound_to(listener, sound('sound/machines/twobeep.ogg', volume = 35))
	if (remote && net_lost_at && !puppet_net_warned)
		puppet_net_warned = TRUE
		to_chat(remote, SPAN_DANGER("<font size=3>NTNET CARRIER LOST at your avatar.</font> The Web is about to fold and throw you out."))
		sound_to(remote, sound('sound/ambience/bsd_alarm.ogg', volume = 35))
	if (remote && hud_to_web)
		hud_to_web.set_look("hand_cord", BlendRGB(CYBER_PUPPET_COLOR, "#ff3b30", clamp(deck.heat / deck.max_heat, 0, 1)))   // шнур раскаляется вместе с декой
		remote.client.screen |= hud_to_web

/mob/observer/cyberspace/proc/puppet_lost()
	if (QDELETED(puppet) || puppet.stat == DEAD)
		return "the machine is destroyed"
	if (!web.ntnet_on(get_z(puppet)))
		return "the machine left NTNet coverage"
	var/mob/living/bot/B = puppet
	if (istype(B) && !B.on)
		return "the bot was switched off"
	var/mob/living/silicon/robot/R = puppet
	if (istype(R))
		if (R.lockcharge)
			return "the shell was locked down"
		if (!R.has_power)
			return "the shell has no power"
	var/mob/living/exosuit/E = puppet
	if (istype(E) && (!E.body || !E.body.cell || E.body.cell.charge <= 0))
		return "the exosuit has no power"
	return null

/mob/living/emp_act(severity)
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("an electromagnetic pulse tore the uplink")


// ---------------------------------------------------------------------------
// Знак в реальном мире: перехваченных ботов видно
// ---------------------------------------------------------------------------
/obj/effect/cyber_hijack
	name = "remote uplink"
	icon = CYBER_ICON
	icon_state = "hijack"
	color = CYBER_PUPPET_COLOR
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	anchored = TRUE
	pixel_y = 14
	vis_flags = VIS_INHERIT_ID

/mob/living
	var/obj/effect/cyber_hijack/cyber_mark

/mob/living/proc/cyber_set_mark(on)
	if (on && !cyber_mark)
		cyber_mark = new (null)
		cyber_mark.pixel_x = -default_pixel_x
		vis_contents += cyber_mark
	else if (!on && cyber_mark)
		vis_contents -= cyber_mark
		QDEL_NULL(cyber_mark)


// ---------------------------------------------------------------------------
// БОТЫ
// ---------------------------------------------------------------------------
/// Слышит то, что говорят рядом с ботом.
/obj/effect/cyber_ear/bot
	name = "bot microphone"

/obj/effect/cyber_ear/bot/hear_talk(mob/M, msg, verb = "says", datum/language/speaking = null)
	if (!owner || M == owner || M == owner.puppet || get_dist(src, M) > hear_range)
		return
	var/mob/living/L = M
	var/voice = istype(L) ? L.GetVoice() : M.name
	to_chat(owner, "<span class='radio'>\[BOT\] <b>[voice]</b> [verb], \"[msg]\"</span>")

/mob/observer/cyberspace/proc/enter_bot(mob/living/bot/B)
	device_kind = "bot"
	if (istype(src, /mob/observer/cyberspace/ai))      // у ИИ свои приказы («ai_army»)
		B.cyber_forget_home()
	else if (!B.cyber_home && !B.cyber_lord)
		B.cyber_home = get_turf(B)
	B.resetTarget()
	B.patrol_path = list()
	B.cyber_set_mark(TRUE)
	suspend_web()
	ear = new /obj/effect/cyber_ear/bot (get_turf(B), src, 5)
	if (client)
		client.perspective = EYE_PERSPECTIVE
		client.eye = B
		if (!hud_speak)
			hud_speak = new
		client.screen |= hud_stop
		client.screen |= hud_speak
		cycle_phrase(0)
	console_print("You are \the [B].", CYBER_PUPPET_COLOR)

/mob/observer/cyberspace/proc/leave_bot(mob/living/bot/B, to_body)
	if (!QDELETED(B))
		B.cyber_set_mark(FALSE)
		if (B.cyber_home)
			B.resetTarget()
			B.patrol_path = list()
			B.cyber_daze_until = world.time + CYBER_BOT_DAZE
	device_kind = null
	QDEL_NULL(ear)
	if (client)
		client.screen -= hud_stop
		client.screen -= hud_speak
		client.perspective = MOB_PERSPECTIVE
		client.eye = src
	QDEL_NULL(hud_speak)
	if (to_body)
		web_suspended = FALSE
	else
		resume_web()

/mob/observer/cyberspace/stop_device_session(silent = FALSE)
	if (device_kind == "bot")
		release_puppet()
		return
	return ..()

/mob/observer/cyberspace/check_device_session()
	if (device_kind == "bot")   // за ботом следит puppet_tick()
		return
	return ..()

/mob/observer/cyberspace/hud_press(action, slot)
	if (action == "speak" && !leaving)
		bot_speak()
		return
	return ..()

/mob/observer/cyberspace/step_delay()
	if (device_kind == "bot")
		return 4
	return ..()

/mob/observer/cyberspace/cyber_step(direction)
	if (device_kind != "bot")
		return ..()
	var/mob/living/bot/B = puppet
	if (leaving || !istype(B) || B.buckled || !isturf(B.loc))
		return
	if (direction & (direction - 1))   // бот ездит только по прямой
		direction &= (EAST | WEST)
	step(B, direction)
	if (ear && !QDELETED(B))
		ear.forceMove(get_turf(B))

/mob/observer/cyberspace/proc/bot_speak(number)
	var/mob/living/bot/B = puppet
	if (!istype(B))
		console_error("You are not in a bot.")
		return
	var/list/phrases = B.cyber_phrases()
	if (isnull(number))
		number = min(phrase_index, length(phrases))   // выбрано колесом («petals»)
	if (!number || number < 1 || number > length(phrases) || puppet != B || leaving)
		return
	if (world.time < next_phrase)
		to_chat(src, SPAN_WARNING("The speaker is still busy."))
		return
	next_phrase = world.time + CYBER_BOT_SPEAK_DELAY
	var/list/P = phrases[phrases[round(number)]]
	if (P["say"])
		B.say(P["say"])
	if (P["emote"])
		B.custom_emote(2, P["emote"])
	if (P["sound"])
		playsound(B.loc, P["sound"], 50, FALSE)
	log_say("[ckey]/[real_name] (via web, bot [B] at [cyber_area_name(B)]): [phrases[round(number)]]", src)

/mob/living/bot
	/// где он стоял, когда его увёл раннер, и до какого времени приходит в себя
	var/turf/cyber_home
	var/cyber_daze_until = 0
	var/cyber_lost = 0

/mob/living/bot/proc/cyber_forget_home()
	cyber_home = null
	cyber_daze_until = 0
	cyber_lost = 0

/mob/living/bot/handleAI()
	if (cyber_session || cyber_daze_until > world.time)
		return
	if (!cyber_home)
		return ..()
	if (cyber_daze_until)
		cyber_daze_until = 0
		visible_message(SPAN_NOTICE("\The [src] shudders and looks around."))
	if (target || loc == cyber_home || z != cyber_home.z || cyber_lost >= 5)   // дома, занят делом или дороги нет
		cyber_forget_home()
		return ..()
	cyber_go_home()

/// Назад на свой пост: там он и возьмётся за прежнее.
/mob/living/bot/proc/cyber_go_home()
	if (!length(patrol_path) || patrol_path[length(patrol_path)] != cyber_home)
		patrol_path = get_path_to(src, cyber_home, max_patrol_dist, id = botcard) || list()
		if (!length(patrol_path))
			cyber_lost++
			return
	var/turf/was = loc
	for (var/i = 1 to 3)
		if (QDELETED(src) || cyber_session || cyber_lord || !cyber_home || loc == cyber_home)
			return
		makeStep(patrol_path)
		sleep(5)
	if (loc == was)                              // упёрся: другой дорогой
		patrol_path = list()
		cyber_lost++
	else
		cyber_lost = 0

/mob/living/bot/makeStep(list/path)
	if (cyber_session)
		return 0
	return ..()

/mob/living/bot/turn_off()
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("the bot was switched off")

/mob/living/bot/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the bot is destroyed")
	cyber_set_mark(FALSE)
	return ..()

/// Что бот умеет произносить: "название" -> list("say" / "emote" / "sound"). Только его собственные фразы.
/mob/living/bot/proc/cyber_phrases()
	return list(
		"Beep" = list("emote" = "beeps.", "sound" = 'sound/machines/twobeep.ogg'),
		"Buzz" = list("emote" = "buzzes.", "sound" = 'sound/machines/buzz-sigh.ogg'))

/mob/living/bot/secbot/cyber_phrases()
	return list(
		"Infraction alert" = list("say" = "Level [rand(4, 9)] infraction alert!"),
		"Down on the floor!" = list("say" = "Down on the floor! You have 5 seconds to comply.", "sound" = 'sound/voice/bfreeze.ogg'),
		"Criminal detected" = list("sound" = 'sound/voice/bcriminal.ogg'),
		"Justice" = list("sound" = 'sound/voice/bjustice.ogg'),
		"Freeze" = list("sound" = 'sound/voice/bfreeze.ogg'))

/mob/living/bot/medbot/cyber_phrases()
	. = list()
	for (var/line in list("I want to help!", "You appear to be injured!", "Hold on, I'm coming.", "All patched up!", "An apple a day keeps me away.", "Feel better soon!", "No! NO!", "Live, damnit! LIVE!", "Radar, put a mask on!", "There's always a catch, and it's the best there is.", "I knew it, I should've been a plastic surgeon.", "What kind of infirmary is this? Everyone's dropping like dead flies.", "Delicious!"))
		.[line] = list("say" = line)

/mob/living/bot/cleanbot/cyber_phrases()
	return list(
		"Boop" = list("sound" = 'sound/machines/boop1.ogg'),
		"Boop, lower" = list("sound" = 'sound/machines/boop2.ogg'))

/mob/living/bot/floorbot/cyber_phrases()
	return list("Excited booping" = list("emote" = "makes an excited booping beeping sound!"))

/mob/living/bot/mulebot/cyber_phrases()
	return list(
		"Chime" = list("emote" = "makes a chiming sound.", "sound" = 'sound/machines/chime.ogg'),
		"Sighing buzz" = list("emote" = "makes a sighing buzz.", "sound" = 'sound/machines/buzz-sigh.ogg'))


// ---------------------------------------------------------------------------
// БОРГ-ОБОЛОЧКА
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/enter_shell(mob/living/silicon/robot/R)
	var/fresh = (R.cyber_owner != deck)
	if (fresh)
		R.cyber_bind(deck)
	possess(R)
	if (fresh)
		to_chat(R, SPAN_NOTICE("<b>This shell is yours now.</b> Nobody else can enter it. Type SHELL in the Web console to come back from anywhere under NTNet."))
	to_chat(R, SPAN_NOTICE("The laws in its memory were written for an AI. They do not bind you."))

/mob/living/silicon/robot/proc/cyber_bind(obj/item/organ/internal/augment/active/cyberdeck/D)
	if (AiHolder && AiHolder.MyAI)
		var/mob/living/silicon/ai/A = AiHolder.MyAI
		to_chat(src, SPAN_DANGER("Something is inside the shell with you. It is faster."))
		dropAiBack()
		A.Controlling = null
	for (var/mob/living/silicon/ai/A in GLOB.silicon_mobs)   // иначе ИИ при гибели утащит чужого игрока
		if (A.Controlling == src)
			A.Controlling = null
	verbs -= /mob/proc/ExitMobHolder
	unregisterShell()
	shell_link = null
	lawupdate = FALSE
	disconnect_from_ai()
	cyber_owner = D
	D.shells |= src

/mob/living/silicon/robot/proc/cyber_unbind()
	if (!cyber_owner)
		return
	cyber_owner.shells -= src
	cyber_owner = null
	if (cyber_session)
		cyber_session.release_puppet("the shell's memory was wiped")
	if (!QDELETED(src) && stat != DEAD)
		registerShell()

/mob/living/silicon/robot/attack_ai(mob/living/silicon/ai/ai)
	if (shell && cyber_owner)
		to_chat(ai, SPAN_WARNING("Access denied. The shell answers to someone else."))
		return
	return ..()

/mob/living/silicon/robot/assume_AI_control(mob/living/silicon/ai/ai)
	if (cyber_owner)
		return
	return ..()

/mob/living/silicon/robot/death(gibbed, deathmessage, show_dead_message)
	if (cyber_session)
		cyber_session.release_puppet("the shell is destroyed")
	return ..()

/mob/living/silicon/robot/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the shell is destroyed")
	if (cyber_owner)
		cyber_owner.shells -= src
		cyber_owner = null
	return ..()

/mob/living/silicon/robot/use_tool(obj/item/tool, mob/user, list/click_params)
	if (shell && cyber_owner && opened && isMultitool(tool))
		user.visible_message(SPAN_NOTICE("\The [user] starts wiping \the [src]'s uplink memory with \the [tool]."), SPAN_NOTICE("You start wiping \the [src]'s uplink memory."))
		if (do_after(user, CYBER_REWIRE_TIME, src) && cyber_owner && opened && user.use_sanity_check(src, tool))
			cyber_unbind()
			to_chat(user, SPAN_NOTICE("The uplink diode goes dark."))
		return TRUE
	return ..()

/mob/living/silicon/robot/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (shell && cyber_owner && distance <= 2)
		to_chat(user, SPAN_WARNING("The uplink diode glows magenta."))

// Оболочка -- только руки. Доступа у неё нет ни к чему, а навыки приносит тот, кто внутри: у ИИ свои,
// у раннера -- его собственные, вместе с чипами.
/mob/living/silicon/robot/GetAccess()
	return shell ? list() : ..()

/mob/living/silicon/robot/GetIdCard()
	return shell ? null : ..()

/datum/skillset/silicon/robot/get_value(skill_path)
	var/mob/living/silicon/robot/R = owner
	if (!istype(R) || !R.shell || !R.cyber_owner)
		return ..()
	if (istype(R.cyber_owner, /obj/item/organ/internal/augment/active/cyberdeck/ai))
		return max(SKILL_EXPERIENCED, ..())
	var/mob/living/who = R.cyber_session?.operator_mob() || R.cyber_owner.wearer()
	return who ? who.get_skill_value(skill_path) : SKILL_MIN

/// ИИ знает всё не хуже эксперта.
/datum/skillset/silicon/get_value(skill_path)
	. = ..()
	if (istype(owner, /mob/living/silicon/ai))
		return max(., SKILL_EXPERIENCED)

/mob/observer/cyberspace/ai/get_skill_value(skill_path)
	return SKILL_EXPERIENCED

/// Обычный борг говорит с машинами по радио и пропуска не предъявляет. Оболочка -- как человек без карты:
/// вплотную и только с тем, что не просит доступа.
/mob/living/silicon/robot/ClickOn(atom/A, params)
	if (!shell || !istype(A, /obj/machinery))
		return ..()
	var/list/mods = params2list(params)
	if (mods[MOUSE_SHIFT] && !mods[MOUSE_CTRL] && !mods[MOUSE_ALT])
		examinate(src, A)
		return
	if (mods[MOUSE_SHIFT] || mods[MOUSE_CTRL] || mods[MOUSE_ALT])
		return
	if (mods[MOUSE_3] || get_active_hand())
		return ..()
	if (world.time <= next_click || incapacitated() || !A.Adjacent(src))
		return
	next_click = world.time + 5
	face_atom(A)
	var/obj/machinery/M = A
	if (!M.allowed(src))
		to_chat(src, SPAN_WARNING("\The [M] does not know this shell. Access denied."))
		playsound(M, 'sound/machines/buzz-sigh.ogg', 20, TRUE)
		return
	if (istype(M, /obj/machinery/door))
		M.attack_hand(src)
	else
		M.attack_robot(src)

/// Готовая оболочка для проверки и карт.
/mob/living/silicon/robot/cyber_shell
	name = "cyborg shell"

/mob/living/silicon/robot/cyber_shell/Initialize()
	. = ..()
	mmi = new /obj/item/device/mmi/digital/robot/ai/boris(src)
	shell = TRUE
	registerShell()


// ---------------------------------------------------------------------------
// ЭКЗОКОСТЮМЫ
// ---------------------------------------------------------------------------
/// Невидимый "пилот" на другом конце линка.
/mob/living/cyber_pilot
	name = "remote uplink"
	desc = "There is nobody in the seat."
	icon = null
	density = FALSE
	status_flags = GODMODE
	mob_size = MOB_MEDIUM
	a_intent = I_HURT
	simulated = FALSE
	universal_understand = TRUE
	var/mob/living/carbon/human/operator
	/// ниже этого навыки не опускаются
	var/skill_floor = SKILL_TRAINED

/mob/living/cyber_pilot/Destroy()
	operator = null
	return ..()

/// Дека знает, как водить мех; сильнее -- только если это умеет сам раннер.
/mob/living/cyber_pilot/get_skill_value(skill_path)
	return max(skill_floor, operator ? operator.get_skill_value(skill_path) : 0)

/mob/living/cyber_pilot/GetAccess()
	return list()

/mob/living/cyber_pilot/ClickOn(atom/A, params)
	return

/mob/living/cyber_pilot/say(message)
	message = sanitize(message)
	var/mob/living/exosuit/E = loc
	if (!message || !istype(E))
		return
	log_say("[ckey]/[real_name] (via web, exosuit [E]): [message]", src)
	E.audible_message("<b>\The [E]</b> crackles, \"[message]\"", hearing_distance = 7)

/mob/observer/cyberspace/proc/enter_mech(mob/living/exosuit/E)
	var/mob/living/cyber_pilot/P = new (E)
	var/mob/living/who = operator_mob()
	P.operator = ishuman(who) ? who : null
	if (istype(who, /mob/living/silicon/ai))
		P.skill_floor = SKILL_EXPERIENCED
	P.real_name = who ? who.real_name : real_name
	P.name = "remote uplink"
	E.cyber_link = P
	if (E.power != MECH_POWER_ON)
		E.turn_on_mech()
	if (!E.hatch_closed)
		E.close_hatch()
	E.hatch_locked = TRUE
	possess(P)
	if (P.client)
		E.add_pilot(P)     // приборы меха требуют клиента внутри
		addtimer(new Callback(E, TYPE_PROC_REF(/mob/living/exosuit, cyber_grab_mouse)), 5)
	E.update_icon()
	playsound(E, 'sound/mecha/nominal.ogg', 50, 0)
	for (var/mob/M in E.pilots)
		if (M == P)
			continue
		E.cyber_strip_hud(M)
		M.verbs |= /mob/proc/cyber_cut_link
		shake_camera(M, 5, 1)

/// Правая кнопка -- вторая рука, а не меню: повторяем, когда клиент уже точно пересел.
/mob/living/exosuit/proc/cyber_grab_mouse()
	if (cyber_link && cyber_link.client)
		add_right_click(cyber_link)

/// Заперт ли этот пилот: машину ведёт раннер.
/mob/living/exosuit/proc/cyber_locked(mob/M)
	return cyber_link && M && M != cyber_link && M != src && LAZYISIN(pilots, M)

/mob/living/exosuit/proc/cyber_unlink()
	var/mob/living/cyber_pilot/P = cyber_link
	if (!P)
		return
	cyber_link = null
	cyber_main = null
	hatch_locked = FALSE
	if (LAZYISIN(pilots, P))
		var/menu = show_right_click_menu
		if (!P.client)
			show_right_click_menu = TRUE   // remove_pilot() иначе полезет в client вышедшего игрока
		var/glitch = have_emp_effect    // под ЭМИ clear_sensors_effects() падает: помехи снимаем сами
		have_emp_effect = FALSE
		P.clear_fullscreen("sensoremp")
		remove_pilot(P)
		have_emp_effect = glitch
		show_right_click_menu = menu
	for (var/mob/M in pilots)
		M.verbs -= /mob/proc/cyber_cut_link
		cyber_restore_hud(M)
	if (!QDELETED(src))
		update_icon()

/mob/living/exosuit/proc/cyber_strip_hud(mob/M)
	if (!M.client)
		return
	M.client.screen -= hud_elements
	M.client.screen -= menu_hud_elements
	M.client.screen -= downside_menu_elements
	for (var/key in hardpoint_hud_elements)
		var/obj/screen/movable/exosuit/hardpoint/S = hardpoint_hud_elements[key]
		M.client.screen -= S
		if (S && S.holding)
			M.client.screen -= S.holding

/mob/living/exosuit/proc/cyber_restore_hud(mob/M)
	if (!M.client)
		return
	M.client.screen |= hud_elements
	if (menu_status)
		M.client.screen |= menu_hud_elements
	if (downside_menu_status)
		M.client.screen |= downside_menu_elements
	if (hardpoints_menu_status)
		for (var/key in hardpoint_hud_elements)
			var/obj/screen/movable/exosuit/hardpoint/S = hardpoint_hud_elements[key]
			M.client.screen |= S
			if (S && S.holding)
				M.client.screen |= S.holding

/mob/living/exosuit/proc/cyber_strip_locked()
	if (!cyber_link)
		return
	for (var/mob/M in pilots)
		if (M != cyber_link)
			cyber_strip_hud(M)

/mob/living/exosuit/refresh_hud()
	. = ..()
	cyber_strip_locked()

/mob/living/exosuit/refresh_menu_hud()
	. = ..()
	cyber_strip_locked()

/mob/living/exosuit/ClickOn(atom/A, params, mob/user)
	if (cyber_locked(user))
		to_chat(user, SPAN_WARNING("The controls do not respond. (Use the \"Cut Remote Link\" verb.)"))
		return
	if (user && user == cyber_link && !cyber_aim_hand(A, params2list(params)))
		return
	return ..()

/// Мех сам решает, какой рукой стрелять: левая кнопка -- всегда левая, даже если на экране выбрана
/// правая. У раннера левая кнопка стреляет выбранным орудием, правая -- парным ему.
/// FALSE -- стрелять нечем, щелчок пропал.
/mob/living/exosuit/proc/cyber_aim_hand(atom/A, list/mods)
	if (!selected_hardpoint || istype(A, /obj/item/mech_equipment) || mods["shift"] || mods["ctrl"] || mods["alt"] || mods["middle"])
		return TRUE
	var/static/list/pairs = list(
		HARDPOINT_LEFT_HAND = HARDPOINT_RIGHT_HAND,
		HARDPOINT_RIGHT_HAND = HARDPOINT_LEFT_HAND,
		HARDPOINT_LEFT_SHOULDER = HARDPOINT_RIGHT_SHOULDER,
		HARDPOINT_RIGHT_SHOULDER = HARDPOINT_LEFT_SHOULDER)
	var/other = pairs[selected_hardpoint]
	if (!other)
		return TRUE
	if (cyber_main != selected_hardpoint && cyber_main != other)
		cyber_main = selected_hardpoint
	var/want = (mods["right"] || mods["button"] == "right") ? pairs[cyber_main] : cyber_main
	if (want == selected_hardpoint)
		return TRUE
	if (!hardpoints[want])
		to_chat(cyber_link, SPAN_WARNING("There is nothing on the [want] hardpoint."))
		return FALSE
	var/obj/screen/before = hardpoint_hud_elements[selected_hardpoint]
	set_hardpoint(want)
	update_selected_hardpoint(FALSE, hardpoint_hud_elements[want], before)
	return TRUE

/// Руку за раннера уже выбрала cyber_aim_hand().
/mob/living/exosuit/handle_right_and_left_click(mouse_type)
	if (cyber_link)
		return
	return ..()

/// Выбор на экране -- это выбор орудия под левую кнопку.
/obj/screen/movable/exosuit/hardpoint/Click(location, control, params)
	if (!owner || !usr || usr != owner.cyber_link)
		return ..()
	var/list/mods = params2list(params)
	if (!mods["ctrl"] && owner.selected_hardpoint == hardpoint_tag && owner.cyber_main && owner.cyber_main != hardpoint_tag)
		owner.cyber_main = hardpoint_tag      // после выстрела правой кнопкой оно уже выбрано: не снимать
		return
	. = ..()
	owner.cyber_main = owner.selected_hardpoint

/mob/living/exosuit/OnMouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params, mob/user)
	if (cyber_locked(user))
		return FALSE
	return ..()

/mob/living/exosuit/on_pilot_turn(mob/user, direction)
	if (cyber_locked(user))
		return 0
	return ..()

/mob/living/exosuit/eject(mob/user, silent)
	if (user && user == cyber_link)     // вытащить некого: рвётся сам линк
		if (cyber_session)
			cyber_session.release_puppet("the uplink was closed from the cockpit")
		return TRUE
	return ..()

/datum/keybinding/mech/can_use(client/user)
	. = ..()
	if (.)
		var/mob/living/exosuit/E = user.mob.loc
		if (istype(E) && E.cyber_locked(user.mob))
			return FALSE

/datum/movement_handler/mob/exosuit/MayMove(mob/mover, is_external)
	var/mob/living/exosuit/E = host
	if (E.cyber_locked(mover))
		return MOVEMENT_STOP
	return ..()

/mob/living/exosuit/emp_act(severity)
	. = ..()
	if (cyber_session)
		cyber_session.release_puppet("an electromagnetic pulse tore the uplink")

/mob/living/exosuit/death(gibbed = FALSE)
	if (cyber_session)
		cyber_session.release_puppet("the exosuit is destroyed")
	return ..()

/mob/living/exosuit/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the exosuit is destroyed")
	return ..()

/mob/proc/cyber_cut_link()
	set name = "Cut Remote Link"
	set category = "Object"
	set desc = "Rip the intruder's uplink out of the exosuit."
	var/mob/living/exosuit/E = loc
	if (!istype(E) || !E.cyber_locked(src))
		verbs -= /mob/proc/cyber_cut_link
		return
	if (incapacitated())
		return
	to_chat(src, SPAN_NOTICE("You tear the panel open and start pulling out the uplink board ([CYBER_CUT_LINK_TIME / 10]s)."))
	if (E.cyber_link)
		to_chat(E.cyber_link, SPAN_WARNING("The pilot is ripping out the uplink board!"))
	if (!do_after(src, CYBER_CUT_LINK_TIME, null, DO_DEFAULT | DO_USER_CAN_TURN) || loc != E || !E.cyber_locked(src) || !E.cyber_session)
		return
	var/mob/observer/cyberspace/C = E.cyber_session
	cyber_sparks(E, 3)
	if (C.deck)
		C.deck.add_heat(30)
	C.release_puppet("the pilot ripped out the uplink")

#undef CYBER_HIJACK_RANGE
#undef CYBER_HIJACK_BOT
#undef CYBER_HIJACK_SHELL
#undef CYBER_HIJACK_MECH
#undef CYBER_HIJACK_PILOTED
#undef CYBER_CUT_LINK_TIME
#undef CYBER_REWIRE_TIME
#undef CYBER_PUPPET_COLOR
#undef CYBER_BOT_SPEAK_DELAY
#undef CYBER_BOT_DAZE


// ===========================================================================
// РАЗДЕЛ «hands»
// ===========================================================================
// ---------------------------------------------------------------------------
// РУКИ РАННЕРА: скрипты применяются мышью, без кнопок и окон.
//
//  ГЛИФЫ. Каждый скрипт -- мелкий знак в помехах (cyber_glyphs.dmi). Выбранный разгорается и рвётся,
//  остывающий осыпан и собирается снизу вверх.
//  ОРБИТА. Зажать ЛКМ на своём аватаре: из него вылетают знаки скриптов деки и
//  шнур (выход). Пустых мест нет: орбита сама раздвигается и смыкается по составу деки.
//  Отпустил кнопку -- орбита закрылась. Короткий щелчок её не показывает. В покое на экране нет ничего.
//  БРОСОК. Потянуть глиф за пределы орбиты и отпустить над целью. Между аватаром и
//  глифом тянется нить; замах видят ВСЕ раннеры рядом. Удержать глиф над одним местом
//  -- он заряжается (charged), см. «quirks».
//  РУКА. Отпустить ЛКМ над глифом орбиты, колесо мыши или цифры 1-9 кладут скрипт в ладонь,
//  следующий щелчок по Вебу бросает его. 0, средняя кнопка или пустое деление колеса -- убрать.
//  ШНУР. Отпустить над точкой входа -- чистый выход; оттянуть далеко, дождаться
//  заряда и отпустить -- аварийный разрыв.
//  МЕНЮ ЦЕЛИ. Скрипты, которые годятся только для определённых вещей, на орбиту не ложатся: они
//  в лепестках той вещи, по которой щёлкнули («actions»).
//  РОСЧЕРК. Провести ЛКМ по пустому полу -- начертить знак («quirks»).
//
// Как скрипт ложится на цель, решает /singleton/cyber_script/proc/cast().
// ---------------------------------------------------------------------------
#define CYBER_RING_RADIUS    32      // пикселей от аватара до глифов, пока их немного
#define CYBER_RING_PITCH     23      // меньше этого между глифами нельзя: орбита растёт
#define CYBER_RING_ONE       10      // больше глифов -- второе кольцо
#define CYBER_HAND_X         24      // где висит глиф взятого скрипта: рядом с аватаром, не на нём
#define CYBER_HAND_Y         14
#define CYBER_RING_GRAB      24      // оттянул на столько за орбиту -- глиф сорван
#define CYBER_RING_DELAY     2       // щелчок короче орбиту не раскрывает
#define CYBER_SELF_RADIUS    17
#define CYBER_CHARGE_TIME    12      // сколько держать над одним местом
#define CYBER_CORD           "cord"
#define CYBER_CORD_COLOR     "#ff5a4a"

/singleton/cyber_script
	/// состояние глифа в руке (hand_*) и его цвет
	var/hand = "hand_script"
	var/hand_color = CYBER_COLOR_NODE
	/// "self" -- отпустить на себе; "device" -- на узле; "dir" -- по направлению; "any" -- на любой тайл
	var/aim = "self"

/singleton/cyber_script/ping
	hand = "hand_ping"
	hand_color = CYBER_COLOR_PING
/singleton/cyber_script/proxy
	hand = "hand_seed"
	hand_color = CYBER_COLOR_PROXY
	aim = "device"
/singleton/cyber_script/breach
	hand = "hand_pick"
	hand_color = "#ff7a5a"
	aim = "device"
/singleton/cyber_script/tapeworm
	hand = "hand_worm"
	hand_color = "#acd850"
	aim = "dir"
/singleton/cyber_script/backdoor
	hand = "hand_needle"
	hand_color = "#e6bc46"
	aim = "device"
/singleton/cyber_script/tech
	hand_color = "#6cd8b8"
/singleton/cyber_script/tech/mend
	hand = "hand_mend"
/singleton/cyber_script/tech/scrub
	hand = "hand_scrub"
/singleton/cyber_script/tech/trace
	hand = "hand_trace"
	aim = "any"
/singleton/cyber_script/tech/quarantine
	hand = "hand_cage"
	aim = "any"
/singleton/cyber_script/sysop_lift
	hand = "hand_lift"
	hand_color = CYBER_COLOR_PAD

/// Скрипт долетел до тайла T. charged -- глиф был заряжен. TRUE, если сработал.
/singleton/cyber_script/proc/cast(mob/observer/cyberspace/user, turf/T, charged)
	switch (aim)
		if ("self")
			return T == user.loc && user.run_script(src, null, null)
		if ("device")
			return user.cast_on_device(src, T, null, charged)
		if ("dir")
			return user.run_script(src, null, user.cast_dir)
	return user.run_script(src, null, null)

/singleton/cyber_script/breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.cast_on_device(src, T, "soft", charged)

/singleton/cyber_script/tapeworm/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, get_step(user, user.cast_dir))


/// Брошенный скрипт берёт только того, кто стоит на тайле: замах видно, от него можно уйти.
/mob/observer/cyberspace/foreign_runners(range)
	. = ..()
	if (!cast_turf)
		return
	var/list/all = .
	for (var/mob/observer/cyberspace/R in all.Copy())
		if (get_dist(R, cast_turf) > (range > 5 ? 1 : 0))   // TRACE прощает промах на тайл
			. -= R


// ---------------------------------------------------------------------------
// Состояние
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// null / "press" (зажат аватар) / "drag" (глиф сорван) / "box" (рамка ИИ)
	var/grip
	var/grip_since = 0
	/// что выбрано на орбите или тянется: /singleton/cyber_script или CYBER_CORD
	var/grip_entry
	/// скрипт в ладони
	var/singleton/cyber_script/hand_entry
	var/turf/hold_turf
	var/hold_since = 0
	var/grip_charged = FALSE
	var/no_click_until = 0
	/// пока cast() выполняется: куда и в какую сторону бросали
	var/turf/cast_turf
	var/cast_dir = 0

	/// раскрытая орбита: запись -> image; null -- закрыта
	var/list/ring_glyphs
	/// запись -> что для неё уже нарисовано
	var/list/ring_looks
	var/image/ring_name
	var/ring_named
	var/image/wind_image
	/// аватар крупнее тайла: своя иконка со смещением, орбита шире
	var/big_avatar = FALSE
	/// внутри этого радиуса ЛКМ держит сам аватар
	var/self_radius = CYBER_SELF_RADIUS
	/// ближе этого к аватару глифы не встают
	var/ring_min = CYBER_RING_RADIUS
	var/image/thread_image
	/// клиенты, которые видят замах
	var/list/wind_viewers = list()

/// Смещение курсора от аватара в пикселях: list(px, py). Аватар всегда в центре экрана.
/mob/observer/cyberspace/proc/cursor_offset(params)
	if (!client || !params)
		return null
	var/list/mods = islist(params) ? params : params2list(params)
	var/list/parts = splittext("[mods["screen-loc"]]", ",")
	if (length(parts) < 2)
		return null
	var/list/a = splittext(parts[1], ":")
	var/list/b = splittext(parts[2], ":")
	if (length(a) < 2 || length(b) < 2)
		return null
	var/tx = text2num(a[length(a) - 1])
	var/ty = text2num(b[length(b) - 1])
	if (isnull(tx) || isnull(ty))
		return null
	var/list/vs = cyber_view_size(client)
	return lens_to_web((tx - 1) * 32 + text2num(a[length(a)]) - vs[1] * 16, (ty - 1) * 32 + text2num(b[length(b)]) - vs[2] * 16)

/mob/observer/cyberspace/proc/offset_turf(list/off)
	return locate(clamp(x + round(off[1] / 32, 1), 1, world.maxx), clamp(y + round(off[2] / 32, 1), 1, world.maxy), z)

/mob/observer/cyberspace/proc/ring_entries()
	. = list()
	for (var/singleton/cyber_script/S in deck?.loaded())
		if (!S.menu_only)                       // остальным место в меню цели («actions»)
			. += S
	. += CYBER_CORD

/// Места глифов: запись -> list(px, py). Мест ровно столько, сколько глифов. Больше CYBER_RING_ONE --
/// два кольца в шахматном порядке: у каждого глифа по-прежнему своё направление от аватара.
/mob/observer/cyberspace/proc/ring_layout(list/entries)
	. = list()
	var/n = length(entries)
	var/twin = n > CYBER_RING_ONE
	var/radius = max(ring_min, round((twin ? n / 2 : n) * CYBER_RING_PITCH / 6.28))
	for (var/i = 1 to n)
		var/r = radius
		if (twin && !(i % 2))
			r += CYBER_RING_PITCH
		else if (twin && i == n)               // нечётный последний: рядом с первым ему тесно
			r += CYBER_RING_PITCH * 1.5
		var/angle = (i - 1) * 360 / n
		.[entries[i]] = list(round(sin(angle) * r), round(cos(angle) * r))

/// До какого расстояния от аватара тянется орбита.
/mob/observer/cyberspace/proc/ring_radius()
	. = ring_min
	var/list/spots = ring_layout(ring_entries())
	for (var/entry in spots)
		var/list/spot = spots[entry]
		. = max(., round(sqrt(spot[1] * spot[1] + spot[2] * spot[2])))

/// Какой глиф орбиты ближе всего к направлению на курсор.
/mob/observer/cyberspace/proc/ring_pick(list/off)
	var/list/entries = ring_entries()
	var/n = length(entries)
	var/angle = 450 - arctan(off[1], off[2])   // по часовой от севера
	return entries[round(angle / (360 / n), 1) % n + 1]

/// Имя глифа без приставки hand_: под ним лежат состояния в cyber_glyphs.dmi и cyber_cast.dmi.
/proc/cyber_glyph_name(entry, charged = FALSE)
	if (entry == CYBER_CORD)
		return "cord"
	var/singleton/cyber_script/S = entry
	return copytext(S.hand, 6)

/// Состояние глифа: в покое, выбранный (active) или остывающий (stage 1..8). Скрипту без своего
/// глифа достаётся безымянный.
/proc/cyber_glyph_state(entry, active = FALSE, charged = FALSE, stage = 0)
	var/static/list/known = icon_states(CYBER_GLYPH_ICON)
	. = cyber_glyph_name(entry, charged)
	if (!(. in known))
		. = "script"
	if (stage)
		return "[.]_[stage]"
	if (active)
		. += "_on"

/proc/cyber_hand_color(entry)
	var/singleton/cyber_script/S = entry
	return istype(S) ? S.hand_color : CYBER_CORD_COLOR


// ---------------------------------------------------------------------------
// Орбита (видит только хозяин). Каждый глиф -- своя картинка: состав деки сменился или глиф
// сорвали -- остальные сами съезжаются или раздвигаются
// ---------------------------------------------------------------------------
/// Орбита раскрывается не сразу: короткий щелчок по себе ничего не рисует.
/mob/observer/cyberspace/proc/open_ring(since)
	if (grip == "press" && grip_since == since && !ring_glyphs && !leaving && !web_suspended)
		draw_ring()

/// Привести орбиту к нынешнему составу. Глиф, у которого ничего не изменилось, не трогаем.
/mob/observer/cyberspace/proc/draw_ring()
	if (!client)
		return
	var/list/entries = ring_entries()
	var/torn = (grip == "drag")
	if (torn)
		entries -= grip_entry                  // он уже в руке: остальные смыкаются
	var/list/spots = ring_layout(entries)
	var/opening = !ring_glyphs
	if (opening)
		ring_glyphs = list()
		ring_looks = list()
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 18))
	for (var/entry in ring_glyphs.Copy())
		if (!(entry in spots))
			drop_ring_glyph(entry, torn && entry == grip_entry)
	var/i = 0
	for (var/entry in spots)
		i++
		var/list/spot = spots[entry]
		var/singleton/cyber_script/S = entry
		// ступени остывания: 0 -- готов, 1..8 -- собирается
		var/left = istype(S) ? script_ready_at(S) - world.time : 0
		var/stage = left > 0 ? clamp(8 - round(8 * left / max(1, S.cooldown)), 1, 8) : 0
		var/chosen = (entry == grip_entry && !torn)
		var/state = cyber_glyph_state(entry, chosen, FALSE, stage)
		var/px = spot[1]
		var/py = spot[2]
		if (chosen)                            // выбранный подаётся наружу; масштаб сломал бы пиксели
			var/reach = sqrt(px * px + py * py)
			px = round(px * (reach + 5) / reach, 1)
			py = round(py * (reach + 5) / reach, 1)
		var/fade = torn ? 120 : 255
		var/look = "[state]|[px]|[py]|[fade]"
		if (ring_looks[entry] == look)
			continue
		var/image/G = ring_glyphs[entry]
		var/time = 2
		if (!G)                                // новый глиф вылетает из аватара, на открытии -- по очереди
			G = image(CYBER_GLYPH_ICON, src, state)
			G.color = cyber_glyph_tint(entry)
			G.plane = CYBER_PLANE_TEXT         // без свечения: мелкий знак должен быть чётким
			G.layer = CYBER_LAYER_FX + 0.2
			G.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			G.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
			G.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
			G.alpha = 0
			center_on(G, src)
			ring_glyphs[entry] = G
			client.images += G
			time = opening ? min(2 + i * 0.4, 5) : 4
		ring_looks[entry] = look
		// место -- в transform; прерванная анимация продолжается с того места, где застали
		animate(G, icon_state = state, transform = matrix(1, 0, px, 0, 1, py), alpha = fade, time = time, easing = QUAD_EASING | EASE_OUT)
	name_ring(torn ? null : grip_entry)

/// Имя выбранного скрипта -- одна строка под всей орбитой.
/mob/observer/cyberspace/proc/name_ring(entry)
	var/singleton/cyber_script/S = entry
	var/text = istype(S) ? S.name : (entry == CYBER_CORD ? "EXIT" : null)
	if (istype(S) && S.stock_max && !deck?.endless)   // у кода виден остаток
		text += " X[deck?.copies(S)]"
	if (!text)
		if (ring_name)
			drop_fx_image(ring_name)
			ring_name = null
		ring_named = null
		return
	if (ring_name && ring_named == entry)
		return
	if (!ring_name)
		ring_name = image(loc = src)
		center_on(ring_name, src)
		ring_name.plane = CYBER_PLANE_TEXT
		ring_name.layer = CYBER_LAYER_FX + 0.3
		ring_name.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		ring_name.appearance_flags = RESET_COLOR | RESET_ALPHA
		client.images += ring_name
	ring_named = entry
	ring_name.color = cyber_hand_color(entry)
	cyber_draw_text(ring_name, text, -(ring_radius() + 7), FALSE)

/// Убрать один глиф: сорванный исчезает сразу, вынутый из деки гаснет на месте.
/mob/observer/cyberspace/proc/drop_ring_glyph(entry, at_once = FALSE)
	var/image/G = ring_glyphs[entry]
	ring_glyphs -= entry
	ring_looks -= entry
	if (at_once || !client)
		drop_fx_image(G)
		return
	animate(G, icon_state = cyber_glyph_state(entry, FALSE, FALSE, entry == CYBER_CORD ? 0 : 1), alpha = 0, time = 4)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 5)

/mob/observer/cyberspace/proc/drop_ring()
	name_ring(null)
	if (!ring_glyphs)
		return
	for (var/entry in ring_glyphs)
		var/image/G = ring_glyphs[entry]
		if (client)
			animate(G, transform = matrix(0.2, 0, 0, 0, 0.2, 0), alpha = 0, time = 2, easing = QUAD_EASING | EASE_IN)
			addtimer(new Callback(src, PROC_REF(drop_fx_image), G), 3)
	ring_glyphs = null
	ring_looks = null


// ---------------------------------------------------------------------------
// Замах: глиф и нить. Одни и те же картинки у хозяина и у всех раннеров рядом
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_windup(entry, px, py, with_thread = TRUE)
	hide_windup()
	wind_image = image(CYBER_GLYPH_ICON, src, cyber_glyph_state(entry, TRUE))
	wind_image.color = cyber_glyph_tint(entry)
	wind_image.plane = CYBER_PLANE_TEXT
	wind_image.layer = CYBER_LAYER_FX + 0.3
	wind_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	wind_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	wind_image.pixel_x = px
	wind_image.pixel_y = py
	center_on(wind_image, src)
	if (with_thread)
		thread_image = image(CYBER_ICON, src, "thread")
		thread_image.plane = CYBER_PLANE_WEB
		thread_image.layer = CYBER_LAYER_FX + 0.1
		thread_image.color = cyber_hand_color(entry)
		thread_image.alpha = 170
		thread_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		thread_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		thread_image.transform = thread_matrix(px, py)
		center_on(thread_image, src)
	share_windup()

/mob/observer/cyberspace/proc/thread_matrix(px, py)
	var/matrix/M = matrix()
	M.Scale(max(1, sqrt(px * px + py * py)) / 32, 1)
	M.Turn(-arctan(px, py))
	M.Translate(px / 2, py / 2)
	return M

/// Раннеры, у которых на экране этот тайл.
/mob/observer/cyberspace/proc/onlookers(turf/T)
	. = list()
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.client && !R.leaving && !R.web_suspended && T && R.z == T.z && get_dist(R, T) <= max(R.view_hx, R.view_hy))
			. += R

/mob/observer/cyberspace/proc/share_windup()
	if (!wind_image)
		return
	for (var/mob/observer/cyberspace/R in onlookers(get_turf(src)) | src)
		if (!R.client || (R.client in wind_viewers))
			continue
		wind_viewers += R.client
		R.client.images += wind_image
		if (thread_image)
			R.client.images += thread_image
		if (R != src)   // чужой замах слышно
			sound_to(R, sound('sound/machines/quiet_double_beep.ogg', volume = 15))

/mob/observer/cyberspace/proc/hide_windup()
	for (var/client/C in wind_viewers)
		C.images -= wind_image
		C.images -= thread_image
	wind_viewers.Cut()
	wind_image = null
	thread_image = null

/mob/observer/cyberspace/proc/move_windup(list/off)
	if (!wind_image)
		return
	// без animate: между двумя поворотами матрица сминается, и нить отрывается от аватара
	wind_image.pixel_x = off[1]
	wind_image.pixel_y = off[2]
	center_on(wind_image, src)
	if (thread_image)
		thread_image.transform = thread_matrix(off[1], off[2])
	var/turf/T = offset_turf(off)
	if (T != hold_turf)
		hold_turf = T
		hold_since = world.time
		if (grip_charged)
			grip_charged = FALSE
			wind_image.icon_state = cyber_glyph_state(grip_entry, TRUE)
			wind_image.transform = matrix()

/// Глиф зарядился: дрожит.
/mob/observer/cyberspace/proc/charge_windup()
	grip_charged = TRUE
	if (!wind_image)
		return
	wind_image.icon_state = cyber_glyph_state(grip_entry, TRUE, TRUE)
	animate(wind_image, transform = turn(matrix(1.4, 0, 0, 0, 1.4, 0), 4), time = 1, loop = -1)
	animate(transform = turn(matrix(1.25, 0, 0, 0, 1.25, 0), -4), time = 1)
	for (var/client/C in wind_viewers)
		sound_to(C, sound('sound/machines/defib_charge.ogg', volume = 20))
	if (grip_entry == CYBER_CORD)
		cyber_shake(4, 6)


// ---------------------------------------------------------------------------
// Ввод
// ---------------------------------------------------------------------------
/client/MouseDown(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && C.grip_down(object, params))
		return
	return ..()

/client/MouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.grip_drag(params)
		return
	return ..()

/client/MouseUp(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && C.grip_up(params))
		return
	return ..()

/client/MouseWheel(object, delta_x, delta_y, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C))
		C.grip_wheel(object, delta_y > 0 ? 1 : -1)
		return
	return ..()

/mob/observer/cyberspace/proc/grip_down(object, params)
	if (!client || leaving || web_suspended || (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher)))
		return FALSE
	var/list/mods = params2list(params)
	if (mods["button"] == "middle")
		drop_grip()
		put_away()
		no_click_until = world.time + 2
		return TRUE
	if ((mods["button"] && mods["button"] != "left") || mods["shift"] || mods["ctrl"] || mods["alt"])
		return FALSE
	var/list/off = cursor_offset(mods)
	if (!off || hand_entry)
		return FALSE
	var/d = sqrt(off[1] * off[1] + off[2] * off[2])
	grip_since = world.time
	if (grip)                  // отпускание потерялось (кнопку отжали вне окна)
		drop_grip()
	if (d <= self_radius)
		grip = "press"
		grip_entry = null
		addtimer(new Callback(src, PROC_REF(open_ring), grip_since), CYBER_RING_DELAY)
		return TRUE
	grip = "box"
	drag_start(off)
	return FALSE

/// Кнопку потянули по полу. У ИИ это рамка («ai_army»), раннеру тянуть нечего.
/mob/observer/cyberspace/proc/drag_start(list/off)
	return

/mob/observer/cyberspace/proc/drag_move(list/off)
	return

/// TRUE -- это была рамка, щелчком она не считается.
/mob/observer/cyberspace/proc/drag_finish()
	return FALSE

/mob/observer/cyberspace/proc/tear_off(entry, list/off)
	grip = "drag"
	grip_entry = entry
	hold_turf = null
	grip_charged = FALSE
	draw_ring()
	show_windup(entry, off[1], off[2])
	move_windup(off)
	sound_to(src, sound('sound/machines/click.ogg', volume = 25))

/mob/observer/cyberspace/proc/grip_drag(params)
	if (!grip || leaving || web_suspended)
		return
	var/list/off = cursor_offset(params)
	if (!off)
		return
	if (grip == "box")
		drag_move(off)
		return
	if (grip == "drag")
		move_windup(off)
		return
	var/d = sqrt(off[1] * off[1] + off[2] * off[2])
	var/entry = d > self_radius ? ring_pick(off) : null
	if (entry && d > ring_radius() + CYBER_RING_GRAB)
		tear_off(entry, off)
	else if (entry != grip_entry)
		grip_entry = entry
		draw_ring()

/mob/observer/cyberspace/proc/grip_up(params)
	if (!grip || leaving)
		return FALSE
	var/list/off = cursor_offset(params)
	if (grip == "box")
		grip = null
		if (drag_finish())
			no_click_until = world.time + 2
		return FALSE
	no_click_until = world.time + 2
	if (grip == "press")
		var/entry = grip_entry
		drop_grip()
		if (entry)
			take_in_hand(entry)
		else if (world.time - grip_since < 4 && self_click_matters())
			no_click_until = 0        // на тайле есть что нажать: щелчок достанется ему
		return TRUE
	// drag
	var/entry = grip_entry
	var/charged = grip_charged
	if (!off)
		drop_grip()
		return TRUE
	drop_grip()
	throw_entry(entry, off, charged)
	return TRUE

/mob/observer/cyberspace/proc/self_click_matters()
	var/turf/T = loc
	return T == entry_turf || node_at(T) || web.elevator_links(T) || web.stream_index[T]

/mob/observer/cyberspace/proc/drop_grip()
	grip = null
	grip_entry = null
	grip_charged = FALSE
	hold_turf = null
	hide_windup()
	drop_ring()
	if (hand_entry)
		show_windup(hand_entry, CYBER_HAND_X, CYBER_HAND_Y, FALSE)

/// Раз в CYBER_TICK: заряд, остывание глифов, новые зрители замаха.
/mob/observer/cyberspace/proc/grip_tick()
	if (web_suspended)
		return
	if (ring_glyphs)
		draw_ring()
	if (grip == "drag" && !grip_charged && hold_turf && world.time - hold_since >= CYBER_CHARGE_TIME)
		charge_windup()
	share_windup()

/// Пока орбита раскрыта, время вязнет.
/mob/observer/cyberspace/step_delay()
	. = ..()
	if (grip && grip != "box" && !web_suspended)
		. += 1


// ---------------------------------------------------------------------------
// Ладонь
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/take_in_hand(entry)
	var/singleton/cyber_script/S = entry
	if (!istype(S))              // шнур в ладонь не положишь
		sound_to(src, sound('sound/machines/click.ogg', volume = 15))
		return
	drop_grip()
	hand_entry = S
	show_windup(S, CYBER_HAND_X, CYBER_HAND_Y, FALSE)
	cyber_float_text(S.name, S.hand_color)
	sound_to(src, sound('sound/machines/click.ogg', volume = 25))

/mob/observer/cyberspace/proc/put_away()
	if (!hand_entry)
		return
	hand_entry = null
	hide_windup()

/mob/observer/cyberspace/proc/grip_wheel(object, step)
	if (!client || leaving)
		return
	if (device_kind == "bot")
		cycle_phrase(step)
		return
	if (web_suspended || grip)
		return
	var/list/order = list(null)
	for (var/singleton/cyber_script/S in ring_entries())
		order += S
	var/i = hand_entry ? order.Find(hand_entry) : 1
	i = (i - 1 - step + length(order)) % length(order) + 1
	if (order[i])
		take_in_hand(order[i])
	else
		drop_grip()
		put_away()

/mob/observer/cyberspace/key_down(key, client/user)
	. = ..()
	if (web_suspended || leaving || !deck)
		return
	if (key == "0")
		drop_grip()
		put_away()
		return
	// цифра -- номер глифа на орбите, пустые гнёзда деки не считаются
	var/list/order = ring_entries() - CYBER_CORD
	var/n = (length(key) == 1) ? text2num(key) : null
	if (!n || n > length(order))
		return
	if (hand_entry == order[n])
		put_away()
	else
		take_in_hand(order[n])

/// Короткое слово над аватаром.
/mob/observer/cyberspace/proc/cyber_float_text(text, col)
	if (!client)
		return
	var/image/I = image(loc = src)
	center_on(I, src)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(I, text, 38, FALSE)
	client.images += I
	animate(I, pixel_y = I.pixel_y + 6, time = 6)
	animate(alpha = 0, time = 5)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 12)


// ---------------------------------------------------------------------------
// Бросок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/throw_entry(entry, list/off, charged)
	var/singleton/cyber_script/aimed = entry
	var/turf/T = (istype(aimed) && aimed.aim == "device") ? snap_turf(off) : offset_turf(off)
	if (!T || leaving || web_suspended)
		return
	if (entry == CYBER_CORD)
		throw_cord(T, charged)
		return
	var/singleton/cyber_script/S = entry
	if (!istype(S) || !deck || !(S in deck.loaded()))
		return
	var/direction = 0
	if (max(abs(off[1]), abs(off[2])) > CYBER_SELF_RADIUS)
		direction = (abs(off[1]) > abs(off[2])) ? (off[1] > 0 ? EAST : WEST) : (off[2] > 0 ? NORTH : SOUTH)
	if (S.aim == "dir")
		if (!direction)
			fizzle_fx(T, S.hand_color)
			return
		land_script(S, T, charged, direction)
		return
	if (T == loc || S.direct)
		land_script(S, T, charged, direction)
		return
	var/flight = clamp(round(get_dist(src, T) / 2), 1, 5)
	var/image/I = image(CYBER_GLYPH_ICON, src.loc, cyber_glyph_state(S, TRUE, charged))
	I.color = cyber_glyph_tint(S)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX + 0.3
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(T) | onlookers(loc))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), flight + 1)
	// знак ныряет в цель
	animate(I, pixel_x = (T.x - x) * 32, pixel_y = (T.y - y) * 32, transform = matrix(0.6, 0, 0, 0, 0.6, 0), time = flight, easing = QUAD_EASING | EASE_IN)
	sound_to(src, sound('sound/weapons/punchmiss.ogg', volume = 20))
	addtimer(new Callback(src, PROC_REF(land_script), S, T, charged, direction), flight)

/mob/observer/cyberspace/proc/land_script(singleton/cyber_script/S, turf/T, charged, direction)
	if (leaving || QDELETED(src) || web_suspended || !deck)
		return
	cast_turf = T
	cast_dir = direction
	var/worked = S.cast(src, T, charged)
	cast_turf = null
	cast_dir = 0
	if (worked != CYBER_CAST_PENDING)       // иначе раннер ещё выбирает цель («targets»)
		cast_done(S, T, charged, worked)

/mob/observer/cyberspace/proc/cast_done(singleton/cyber_script/S, turf/T, charged, worked)
	if (!worked)
		fizzle_fx(T, S.hand_color)
		return
	after_cast(S, T, charged)

/// Скрипт рассыпался, не найдя цели.
/mob/observer/cyberspace/proc/fizzle_fx(turf/T, col)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		for (var/i = 1 to 6)
			var/image/P = image(CYBER_ICON, T, "mote")
			P.plane = CYBER_PLANE_WEB
			P.layer = CYBER_LAYER_FX
			P.color = col
			P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			R.client.images += P
			animate(P, pixel_x = rand(-22, 22), pixel_y = rand(-26, 4), alpha = 0, time = rand(5, 9), easing = QUAD_EASING | EASE_OUT)
			addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 10)
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 12))

/// Шнур: чистый выход у портала, разрыв -- если рвануть далеко и с силой.
/mob/observer/cyberspace/proc/throw_cord(turf/T, charged)
	if ((sysop && !deep) || (entry_turf && T == entry_turf && get_dist(src, entry_turf) <= 1))
		request_exit()
		return
	if (charged && get_dist(src, T) >= 3)
		web_kick(CYBER_EXIT_EMERGENCY, "You rip yourself out of the Web!")
		return
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/snap.ogg', volume = 25))


// ---------------------------------------------------------------------------
// Щелчки: скрипт из ладони летит туда, куда щёлкнули
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (world.time <= no_click_until)
		no_click_until = 0
		return
	if (hand_entry && client && !leaving && !web_suspended)
		var/list/mods = params2list(params)
		if (mods["shift"])
			read_script(hand_entry)
			return
		var/list/off = cursor_offset(mods)
		if (off && !mods["ctrl"] && !mods["alt"])
			var/singleton/cyber_script/S = hand_entry
			if (!S.stays)
				put_away()
			throw_entry(S, off, FALSE)
			return
	if (choose_target(A, params))
		return
	if (click_entry(A, params))
		return
	if (click_scenery(A, params))
		return
	return ..()

/mob/observer/cyberspace/suspend_web()
	put_away()
	drop_grip()
	return ..()

/mob/observer/cyberspace/teardown_view()
	put_away()
	drop_grip()
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client)
		grip_tick()

#undef CYBER_RING_RADIUS
#undef CYBER_RING_GRAB
#undef CYBER_SELF_RADIUS
#undef CYBER_CHARGE_TIME
#undef CYBER_RING_PITCH
#undef CYBER_RING_ONE
#undef CYBER_HAND_X
#undef CYBER_HAND_Y
#undef CYBER_RING_DELAY
#undef CYBER_CORD
#undef CYBER_CORD_COLOR


// ===========================================================================
// РАЗДЕЛ «quirks»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЭКСПЕРИМЕНТЫ. Недокументированное поведение Сети: каждый раунд разное, внутри раунда
// постоянное -- поэтому его можно открыть, запомнить и продать.
//
//  ЗАРЯД.   Заряженный скрипт (глиф удержан над целью) кроме своей работы вызывает причуду,
//           закреплённую за ним на этот раунд. Стоит нагрева.
//
// Игроку ничего не объясняется: только сам эффект. Новая причуда = подтип
// /singleton/cyber_quirk.
// ---------------------------------------------------------------------------
#define CYBER_CHARGE_HEAT      12
#define CYBER_QUIRK_COLOR      "#e09cd0"

/singleton/cyber_quirk/proc/fire(mob/observer/cyberspace/user, turf/T)
	return

/singleton/cyber_quirk/chill/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.heat = max(0, user.deck.heat - 30)
	user.cyber_ring(user.loc, "#a0dce4", 5, 8)

/singleton/cyber_quirk/flare/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.add_heat(20)
	user.cyber_ring(T, "#ff7a2a", 5, 6)
	user.cyber_shake(4, 6)

/singleton/cyber_quirk/echo/fire(mob/observer/cyberspace/user, turf/T)
	user.do_ping()

/// Раннера швыряет в случайное место рядом (не внутрь крепостей).
/singleton/cyber_quirk/rift/fire(mob/observer/cyberspace/user, turf/T)
	var/list/spots = list()
	for (var/turf/N in range(7, user))
		if (get_dist(N, user) >= 3 && user.web.can_enter(N) && !user.web.ice_level(N) && !user.web.inside_fortress(N))
			spots += N
	if (!length(spots))
		return
	user.cyber_ring(user.loc, "#b072d8", 3, 6)
	user.forceMove(pick(spots))
	user.cyber_ring(user.loc, "#b072d8", 4, 8)
	user.command_flash()
	user.refresh_view(TRUE)

/// Лёд вырастает крестом вокруг точки.
/singleton/cyber_quirk/frost/fire(mob/observer/cyberspace/user, turf/T)
	for (var/d in GLOB.cardinal)
		user.web.raise_temp_ice(get_step(T, d), 12 SECONDS)
	user.web.redraw_runners()

/singleton/cyber_quirk/thaw/fire(mob/observer/cyberspace/user, turf/T)
	for (var/turf/N in range(1, T))
		var/level = user.web.ice_level(N)
		if (level && level <= 2)
			user.web.melt_ice(N, 15 SECONDS)
			for (var/mob/observer/cyberspace/R in user.onlookers(N))
				R.ice_shatter_fx(N)
	user.web.redraw_runners()

/singleton/cyber_quirk/haste/fire(mob/observer/cyberspace/user, turf/T)
	user.haste_until = world.time + 10 SECONDS

/singleton/cyber_quirk/mire/fire(mob/observer/cyberspace/user, turf/T)
	user.mire_until = world.time + 6 SECONDS

/// Ложные аватары разбегаются в стороны.
/singleton/cyber_quirk/mirage/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc))
		for (var/i = 1 to 4)
			var/image/I = image(CYBER_ICON, user.loc, user.icon_state)
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_AVATAR
			I.color = user.color
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			R.client.images += I
			var/angle = i * 90 + 45
			animate(I, pixel_x = sin(angle) * 150, pixel_y = cos(angle) * 150, time = 25)
			animate(alpha = 0, time = 5)
			addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), 31)

/// В реальном отсеке мигает свет.
/singleton/cyber_quirk/flicker/fire(mob/observer/cyberspace/user, turf/T)
	var/area/A = get_area(T)
	if (A && A.apc)
		A.apc.cyber_flicker(6)
	cyber_malfunction_fx(T, CYBER_QUIRK_COLOR, TRUE)

/singleton/cyber_quirk/recompile/fire(mob/observer/cyberspace/user, turf/T)
	user.cooldowns.Cut()
	user.data_stream_fx(T, CYBER_COLOR_LINKED, 8)

/singleton/cyber_quirk/jam/fire(mob/observer/cyberspace/user, turf/T)
	var/list/loaded = list()
	for (var/singleton/cyber_script/S in user.deck.scripts)
		loaded += S
	if (length(loaded))
		var/singleton/cyber_script/S = pick(loaded)
		user.cooldowns["[S.type]"] = world.time + 15 SECONDS
	user.command_flash()

/// Всех, кто рядом с точкой, стягивает к ней.
/singleton/cyber_quirk/gravity/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R.leaving || R.web_suspended || R.z != T.z || get_dist(R, T) > 5 || R.loc == T)
			continue
		for (var/i = 1 to 2)
			var/turf/N = get_step_towards(R, T)
			if (N && user.web.can_enter(N) && !user.web.ice_level(N) && !user.web.inside_fortress(N))
				R.shoved(N)
		R.cyber_shake(3, 4)
		R.refresh_view(TRUE)

/singleton/cyber_quirk/static_burst/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.command_flash()
		R.cyber_shake(3, 6)

/// Что-то поёт в реальном мире.
/singleton/cyber_quirk/song/fire(mob/observer/cyberspace/user, turf/T)
	playsound(T, pick('sound/machines/chime.ogg', 'sound/machines/synth_yes.ogg', 'sound/machines/boop1.ogg'), 35, TRUE)
	cyber_malfunction_fx(T, CYBER_QUIRK_COLOR, FALSE)


// ---------------------------------------------------------------------------
// Жребий раунда
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// "тип скрипта" -> причуда заряда
	var/list/charge_quirks = list()

/singleton/cyber_web/proc/charge_quirk(singleton/cyber_script/S)
	. = charge_quirks["[S.type]"]
	if (!.)
		. = pick(GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_quirk))
		charge_quirks["[S.type]"] = .

/singleton/cyber_web/proc/inside_fortress(turf/T)
	for (var/datum/cyber_fortress/F in fortresses)
		if (F.contains(T))
			return TRUE
	return vault_holding(T) ? TRUE : FALSE

// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/haste_until = 0
	var/mire_until = 0

/mob/observer/cyberspace/step_delay()
	. = ..()
	if (web_suspended)
		return
	if (world.time < haste_until)
		. = max(1, . - 1)
	if (world.time < mire_until)
		. *= 2

/mob/observer/cyberspace/proc/quirk_fx(turf/T)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, CYBER_QUIRK_COLOR, 3, 6)
		sound_to(R, sound('sound/effects/phasein.ogg', volume = 18))

/// Заряженный скрипт сработал на тайле T.
/mob/observer/cyberspace/proc/after_cast(singleton/cyber_script/S, turf/T, charged)
	if (!charged || leaving || !deck || !T)
		return
	deck.add_heat(CYBER_CHARGE_HEAT)
	var/singleton/cyber_quirk/Q = web.charge_quirk(S)
	quirk_fx(T)
	Q.fire(src, T)

#undef CYBER_CHARGE_HEAT
#undef CYBER_QUIRK_COLOR


// ===========================================================================
// РАЗДЕЛ «petals»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛЕПЕСТКИ: выбор действия прямо на предмете вместо окна. Держатель -- клиентская
// картинка на цели, в её vis_contents лежат обычные экранные кнопки, поэтому видит и
// нажимает их только хозяин (тот же приём, что у радиального меню ядра).
//
// Здесь же всё, что раннер трогает в Сети руками: узлы, лифты, ядра, замок военного
// сегмента, дискеты, мины, обрывки исходников -- и шнур возврата из машин.
// ---------------------------------------------------------------------------
#define CYBER_PETAL_LIFE  (8 SECONDS)

/obj/screen/cyber_petal
	name = ""
	icon = CYBER_ICON
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER
	mouse_opacity = 2
	maptext_width = 96
	maptext_x = -32
	maptext_y = -12
	var/mob/user
	var/payload
	var/datum/callback/on_click
	/// вырастает ли под курсором
	var/swells = TRUE

/obj/screen/cyber_petal/Destroy()
	user = null
	payload = null
	on_click = null
	return ..()

/obj/screen/cyber_petal/Click(location, control, params)
	if (usr != user)
		return TRUE
	if (on_click)
		invoke_async(on_click, payload, params2list(params))
	return TRUE

/obj/screen/cyber_petal/MouseEntered(location, control, params)
	if (!swells)
		alpha = 255
		return
	animate(src, transform = matrix(1.25, 0, 0, 0, 1.25, 0), time = 1)

/obj/screen/cyber_petal/MouseExited(location, control, params)
	if (!swells)
		alpha = 235
		return
	animate(src, transform = matrix(), time = 1)

/obj/screen/cyber_petal/proc/fly_to(px, py, delay = 0)
	alpha = 0
	pixel_x = round(px / 3)
	pixel_y = round(py / 3)
	animate(src, alpha = 0, time = delay)
	animate(pixel_x = px, pixel_y = py, alpha = 255, time = 3, easing = BACK_EASING | EASE_OUT)


/mob/observer/cyberspace
	var/image/petal_holder
	var/list/petals = list()
	var/atom/petal_anchor
	var/petals_until = 0

/mob/observer/cyberspace/proc/close_petals()
	if (client && petal_holder)
		client.images -= petal_holder
	if (petal_holder)
		petal_holder.vis_contents.Cut()
	petal_holder = null
	petal_anchor = null
	QDEL_NULL_LIST(petals)
	petals = list()

/mob/observer/cyberspace/proc/begin_petals(atom/at)
	close_petals()
	if (!client || !at)
		return FALSE
	petal_anchor = at
	petals_until = world.time + CYBER_PETAL_LIFE
	petal_holder = image(loc = at)
	petal_holder.plane = HUD_PLANE
	petal_holder.layer = HUD_ABOVE_ITEM_LAYER
	petal_holder.appearance_flags = KEEP_APART | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	pin(petal_holder, at)
	client.images += petal_holder
	return TRUE

/mob/observer/cyberspace/proc/add_petal(state, col, payload, datum/callback/cb, px, py, label)
	var/obj/screen/cyber_petal/P = new
	P.user = src
	P.icon_state = state
	P.color = col
	P.payload = payload
	P.on_click = cb
	if (label)
		P.maptext = "<center>[cyber_mt(label, col, 6)]</center>"
		if (py > 20)
			P.maptext_y = 27   // верхний лепесток: подпись над ним, снизу уже подпись узла
	petals += P
	petal_holder.vis_contents += P
	P.fly_to(px, py, length(petals) / 2)
	return P

/// options: "действие" -> состояние иконки. cb получает выбранное действие.
/mob/observer/cyberspace/proc/open_petals(atom/at, list/options, col, datum/callback/cb, labels = FALSE)
	if (!length(options) || !begin_petals(at))
		return
	var/n = length(options)
	var/radius = 34 + max(0, n - 5) * (labels ? 12 : 7)
	for (var/i = 1 to n)
		var/angle = (i - 1) * 360 / n
		var/key = options[i]
		add_petal(options[key], col, key, cb, round(sin(angle) * radius), round(cos(angle) * radius), labels ? uppertext(key) : null)
	sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 20))

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !petal_anchor)
		return
	if (world.time > petals_until || web_suspended || QDELETED(petal_anchor) || get_z(petal_anchor) != z || get_dist(src, get_turf(petal_anchor)) > CYBER_NODE_VIEW)
		close_petals()

/mob/observer/cyberspace/suspend_web()
	close_petals()
	return ..()

/mob/observer/cyberspace/teardown_view()
	close_petals()
	return ..()


// ---------------------------------------------------------------------------
// Узлы
// ---------------------------------------------------------------------------
/// Частые действия узла: то же, что умеет бэкдор, но по живому соединению.
/singleton/cyber_node/proc/petal_options(obj/O)
	return backdoor_options(O)

// Ослепить камеру и погасить консоль может только BACKDOOR.
/singleton/cyber_node/optic/petal_options(obj/O)
	return null

/singleton/cyber_node/terminal/petal_options(obj/O)
	return null

/mob/observer/cyberspace/click_node(obj/O, list/mods)
	if (device_kind == "intercom" && device_target == O)
		stop_device_session()
		return
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || mods["ctrl"] || mods["alt"] || !can_reach(O))
		return ..()
	if (!node_permitted(O))
		return
	var/list/options = node_petals(O, N)
	if (length(options) < 2)
		return ..()
	linked[O] = max(linked[O], world.time + 150)
	open_petals(cyber_anchor(O), options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(petal_act), O))

/mob/observer/cyberspace/proc/node_petals(obj/O, singleton/cyber_node/N)
	. = list("Dive" = "petal_dive")
	var/list/acts = N.petal_options(O)
	for (var/key in acts)
		.[key] = acts[key]
	if (istype(O, /obj/machinery/computer) || istype(O, /obj/item/modular_computer))
		.["Infect"] = "petal_infect"

/mob/observer/cyberspace/proc/petal_act(obj/O, action)
	close_petals()
	if (leaving || QDELETED(O) || !node_permitted(O))
		return
	var/singleton/cyber_node/N = web.node_for(O)
	switch (action)
		if ("Dive")
			N.interact(src, O)
			return
		if ("Infect")
			install_bot(O)
			return
	if (!(action in N.petal_options(O)))
		return
	if (!deck.can_take(2))
		fizzle_fx(get_turf(O), CYBER_COLOR_LINKED)
		return
	deck.add_heat(2)
	cyber_ring(get_turf(O), CYBER_COLOR_LINKED, 2, 5)
	sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	N.backdoor_act(O, action, src)
	cyber_log("used \the [O] from cyberspace: [action].", src, get_turf(O))


// ---------------------------------------------------------------------------
// Лифт
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/use_lift(turf/T, direction)
	var/list/links = web.elevator_links(T)
	if (!direction && links && links["up"] && links["down"] && get_dist(src, T) <= 1)
		open_petals(T, list("up" = "petal_up", "down" = "petal_down"), CYBER_COLOR_PAD, new Callback(src, PROC_REF(lift_petal), T))
		return
	return ..()

/mob/observer/cyberspace/proc/lift_petal(turf/T, direction)
	close_petals()
	if (!leaving && client)
		use_lift(T, direction)


// ---------------------------------------------------------------------------
// Ядра, мины, обрывки
// ---------------------------------------------------------------------------
/// TRUE -- щелчок пришёлся на что-то из обстановки Веба.
/mob/observer/cyberspace/proc/click_scenery(atom/A, params)
	if (!client || leaving || web_suspended || !A)
		return FALSE
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z || mods["shift"] || mods["ctrl"] || mods["alt"])
		return FALSE
	if (petal_anchor && get_turf(petal_anchor) == T)
		close_petals()
		return TRUE
	var/datum/cyber_fortress/military/M = web.vault_near(T, 1)
	if (M && (M.unlocked || T == M.core))
		var/index = M.unlocked ? floppy_at(M, params) : 0
		if (index)
			console_take(index)
			return TRUE
		if (T == M.core)
			click_milcore(M)
			return TRUE
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core == T)
			click_core(F)
			return TRUE
	var/datum/cyber_defense/D = web.defense_at(T)
	if (D && D.visible_to(src))
		if (istype(D, /datum/cyber_defense/mine) && get_dist(src, T) <= 1)
			console_defuse()
			return TRUE
		if (get_dist(src, T) <= 1 && D.touched(src))
			return TRUE
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot == T)
			console_grab()
			return TRUE
	return FALSE

/mob/observer/cyberspace/proc/click_core(datum/cyber_fortress/F)
	if (get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return
	if (!sysop && (root_fortress != F || world.time > root_until))
		console_access()
		if (root_fortress != F)
			return
	var/list/options = list()
	for (var/singleton/cyber_root_op/O in F.ops())
		if (!core_key() || (!O.sabotage && !O.hacker_only))
			options[O.id] = O.sabotage ? "petal_op_bad" : "petal_op"
	open_petals(F.core, options, F.color, new Callback(src, PROC_REF(core_petal), F), TRUE)

/mob/observer/cyberspace/proc/core_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (!leaving)
		console_run(sysop ? list(id, F.dept) : list(id))


// ---------------------------------------------------------------------------
// Военное ядро: минное поле («minefield»), затем дискеты
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/click_milcore(datum/cyber_fortress/military/M)
	if (!M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		return
	if (M.unlocked)
		console_access()
		return
	open_field(M)

/// Номер дискеты под курсором (висят в ряд под ядром, картинка ядра слегка дышит).
/mob/observer/cyberspace/proc/floppy_at(datum/cyber_fortress/military/M, params)
	var/list/off = cursor_offset(params)
	if (!off || !length(M.files))
		return 0
	var/px = off[1] - (M.core.x - x) * 32
	var/py = off[2] - (M.core.y - y) * 32
	if (py > -12 || py < -42)
		return 0
	var/n = length(M.files)
	var/i = round(px / 23 + (n + 1) / 2, 1)
	return (i >= 1 && i <= n) ? i : 0


// ---------------------------------------------------------------------------
// Точка входа: щелчок вплотную -- выход. Если на том же тайле есть что ещё нажать (обычно это APC,
// через который вошли), выход -- один из лепестков выбора цели («targets»)
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/at_entry(turf/T)
	return entry_turf && T == entry_turf && z == entry_turf.z && get_dist(src, entry_turf) <= 1

/mob/observer/cyberspace/proc/leave_by_entry()
	if (!at_entry(entry_turf))
		return
	cyber_ring(entry_turf, CYBER_COLOR_ENTRY, 3, 5)
	request_exit()

/mob/observer/cyberspace/proc/click_entry(atom/A, params)
	if (!client || leaving || web_suspended || !at_entry(get_turf(A)))
		return FALSE
	if (petal_anchor && get_turf(petal_anchor) == entry_turf)   // меню уже раскрыто: щелчок его закроет
		return FALSE
	var/list/mods = params2list(params)
	if (mods["shift"] || mods["ctrl"] || mods["alt"])
		return FALSE
	leave_by_entry()
	return TRUE


// ---------------------------------------------------------------------------
// Бот: колесо выбирает фразу, щелчок по значку у него над головой её произносит
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/phrase_index = 1

/mob/observer/cyberspace/proc/cycle_phrase(step)
	var/mob/living/bot/B = puppet
	if (!istype(B) || !hud_speak)
		return
	var/list/phrases = B.cyber_phrases()
	phrase_index = (phrase_index - 1 - step + length(phrases)) % length(phrases) + 1
	hud_speak.maptext = "<center>[cyber_mt(phrases[phrase_index], "#dc6cc0", 7)]</center>"

#undef CYBER_PETAL_LIFE


// ===========================================================================
// РАЗДЕЛ «minefield»
// ===========================================================================
// ---------------------------------------------------------------------------
// МИННОЕ ПОЛЕ ВОЕННОГО ЯДРА: сапёр. Замок ядра -- квадрат CYBER_FIELD_SIDE x CYBER_FIELD_SIDE ячеек,
// под CYBER_FIELD_MINES из них заряды. Висит над ядром; поле у сегмента одно на всех, и каждый раннер внутри
// видит и чужие ходы.
//
//   щелчок            -- вскрыть ячейку; цифра -- сколько зарядов вокруг;
//   правый, Shift, Ctrl -- флажок;
//   щелчок по цифре, вокруг которой флажков сколько надо, -- вскрыть остальных её соседей.
// Первая ячейка всегда чиста: заряды раскладываются вокруг неё. Подрыв жжёт деку и будит охотников,
// CYBER_FIELD_STRIKES подрывов -- сегмент стирает себя (заброшенная крепость начинает заново: lockout() в «den»). Вскрыты все чистые ячейки или помечены ровно все заряды --
// хранилище открыто. Скриптов, которые решают поле за игрока, нет и быть не должно.
// ---------------------------------------------------------------------------
#define CYBER_FIELD_SIDE     9
#define CYBER_FIELD_MINES    10
#define CYBER_FIELD_STRIKES  3
#define CYBER_FIELD_PITCH    18
#define CYBER_FIELD_ICON     'mods/cyberdeck/icons/cyber_field.dmi'
#define CYBER_FIELD_CLOSED   0
#define CYBER_FIELD_OPEN     1
#define CYBER_FIELD_FLAG     2
#define CYBER_FIELD_HIT      3               // подорванный заряд: он уже на виду

/datum/cyber_fortress/military
	/// по ячейке: состояние
	var/list/cells
	/// номера ячеек с зарядами; null -- ещё не разложены
	var/list/charges
	var/strikes = 0
	var/field_mines = CYBER_FIELD_MINES
	var/field_strikes = CYBER_FIELD_STRIKES

/datum/cyber_fortress/military/proc/field_near(i)
	. = list()
	var/col = (i - 1) % CYBER_FIELD_SIDE
	var/row = round((i - 1) / CYBER_FIELD_SIDE)
	for (var/dx = -1 to 1)
		for (var/dy = -1 to 1)
			if (!dx && !dy)
				continue
			if (col + dx < 0 || col + dx >= CYBER_FIELD_SIDE || row + dy < 0 || row + dy >= CYBER_FIELD_SIDE)
				continue
			. += (row + dy) * CYBER_FIELD_SIDE + col + dx + 1

/datum/cyber_fortress/military/proc/field_count(i)
	return length(field_near(i) & charges)

/datum/cyber_fortress/military/proc/field_start()
	if (!cells)
		cells = new /list(CYBER_FIELD_SIDE * CYBER_FIELD_SIDE)
		for (var/i = 1 to length(cells))
			cells[i] = CYBER_FIELD_CLOSED

/datum/cyber_fortress/military/proc/field_lay(first)
	charges = list()
	var/list/free = list()
	for (var/i = 1 to length(cells))
		free += i
	free -= first
	free -= field_near(first)
	for (var/i = 1 to field_mines)
		charges += pick_n_take(free)

/// Вскрыть ячейку и всё пустое вокруг. Номер заряда, если нарвались, иначе 0.
/datum/cyber_fortress/military/proc/field_open(i)
	if (cells[i] != CYBER_FIELD_CLOSED)
		return 0
	if (!charges)
		field_lay(i)
	if (i in charges)
		cells[i] = CYBER_FIELD_HIT
		return i
	var/list/todo = list(i)
	for (var/n = 1; n <= length(todo); n++)
		var/c = todo[n]
		cells[c] = CYBER_FIELD_OPEN
		if (field_count(c))
			continue
		for (var/k in field_near(c))
			if (cells[k] == CYBER_FIELD_CLOSED && !(k in todo))
				todo += k
	return 0

/datum/cyber_fortress/military/proc/field_done()
	if (!charges)
		return FALSE
	var/shut = 0
	var/right = 0
	var/wrong = 0
	for (var/i = 1 to length(cells))
		if (cells[i] == CYBER_FIELD_FLAG)
			if (i in charges)
				right++
			else
				wrong++
		if (cells[i] != CYBER_FIELD_OPEN && !(i in charges))
			shut++
		if (cells[i] == CYBER_FIELD_HIT)
			right++
	return !shut || (!wrong && right == length(charges))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// раскрытое поле: номер ячейки -> лепесток
	var/list/field_view

/mob/observer/cyberspace/close_petals()
	field_view = null
	return ..()

/mob/observer/cyberspace/proc/open_field(datum/cyber_fortress/military/M)
	if (leaving || web_suspended || !M || M.unlocked || M.collapsed)
		return
	var/shut = M.sealed_by()
	if (shut)
		console_error("[M.name]: [shut]")
		return
	if (!begin_petals(M.core))
		return
	M.field_start()
	petals_until = M.expire
	field_view = list()
	var/datum/callback/cb = new Callback(src, PROC_REF(field_click), M)
	var/half = (CYBER_FIELD_SIDE - 1) / 2
	// поле висит над ядром, а у верхнего края экрана -- под ним
	var/base = (M.core.y - y) * 32 + 40 + CYBER_FIELD_SIDE * CYBER_FIELD_PITCH > view_hy * 32 + 16 ? -36 - (CYBER_FIELD_SIDE - 1) * CYBER_FIELD_PITCH : 40
	for (var/i = 1 to length(M.cells))
		var/obj/screen/cyber_petal/P = new
		P.icon = CYBER_FIELD_ICON
		P.user = src
		P.payload = i
		P.on_click = cb
		P.swells = FALSE
		P.pixel_x = round(((i - 1) % CYBER_FIELD_SIDE - half) * CYBER_FIELD_PITCH)
		P.pixel_y = base + round((i - 1) / CYBER_FIELD_SIDE) * CYBER_FIELD_PITCH
		P.alpha = 0
		animate(P, alpha = 235, time = 3 + (i % CYBER_FIELD_SIDE) / 2)
		petals += P
		petal_holder.vis_contents += P
		field_view["[i]"] = P
		draw_cell(M, i)
	sound_to(src, sound('sound/machines/defib_charge.ogg', volume = 25))

/mob/observer/cyberspace/proc/draw_cell(datum/cyber_fortress/military/M, i)
	var/obj/screen/cyber_petal/P = field_view?["[i]"]
	if (!P)
		return
	var/static/list/heat = list("#6cd8b8", "#9ad27a", "#e6bc46", "#f09048", "#ff6a4a", "#ff4a5a", "#ff5ad0", "#ffffff")
	P.overlays.Cut()
	switch (M.cells[i])
		if (CYBER_FIELD_CLOSED)
			P.icon_state = "shut"
			P.color = "#c0483a"
		if (CYBER_FIELD_FLAG)
			P.icon_state = "flag"
			P.color = "#e6bc46"
		if (CYBER_FIELD_HIT)
			P.icon_state = "mine"
			P.color = "#ff3030"
		if (CYBER_FIELD_OPEN)
			P.icon_state = "open"
			P.color = "#8a5048"
			var/n = M.field_count(i)
			if (n)
				var/image/D = image(cyber_font_icon(), "[n]")
				D.color = heat[n]
				D.appearance_flags = RESET_COLOR
				D.pixel_x = 12               // глиф лежит в левом нижнем углу иконки, ячейка -- посередине
				D.pixel_y = 11
				P.overlays += D

/mob/observer/cyberspace/proc/field_click(datum/cyber_fortress/military/M, i, list/mods)
	if (leaving || QDELETED(M) || M.unlocked || M.collapsed || !M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		close_petals()
		return
	var/hit = 0
	if (mods["right"] || mods["shift"] || mods["ctrl"] || mods["button"] == "right")
		if (M.cells[i] == CYBER_FIELD_CLOSED)
			M.cells[i] = CYBER_FIELD_FLAG
		else if (M.cells[i] == CYBER_FIELD_FLAG)
			M.cells[i] = CYBER_FIELD_CLOSED
		else
			return
		sound_to(src, sound('sound/machines/click.ogg', volume = 25))
	else if (M.cells[i] == CYBER_FIELD_CLOSED)
		hit = M.field_open(i)
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
	else if (M.cells[i] == CYBER_FIELD_OPEN)
		var/list/near = M.field_near(i)
		var/marked = 0
		for (var/k in near)
			marked += (M.cells[k] == CYBER_FIELD_FLAG || M.cells[k] == CYBER_FIELD_HIT)
		if (!marked || marked != M.field_count(i))
			return
		for (var/k in near)
			hit = max(hit, M.field_open(k))
	else
		return
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.field_view && R.petal_anchor == M.core)
			for (var/k = 1 to length(M.cells))
				R.draw_cell(M, k)
	if (hit)
		field_blast(M)
	else if (M.field_done())
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.petal_anchor == M.core)
				R.close_petals()
		milbase_unlock(M)

/// Ошибок больше, чем прощают. Может выбросить раннера: вызывать последним.
/datum/cyber_fortress/military/proc/lockout(mob/observer/cyberspace/runner)
	runner.cyber_title("LOCKOUT", "INTRUDER CONFIRMED // ERASING", CYBER_COLOR_MIL)
	collapse("LOCKOUT. ERASING.")

/mob/observer/cyberspace/proc/field_blast(datum/cyber_fortress/military/M)
	M.strikes++
	for (var/mob/observer/cyberspace/R in onlookers(M.core) | src)
		R.cyber_ring(M.core, CYBER_COLOR_MIL, 5, 6)
		R.ice_shards(M.core, 10, 40, "#ff5a3a")
		sound_to(R, cyber_tone('sound/effects/bamf.ogg', volume = 40, frequency = 0.7))
	if (M.strikes >= M.field_strikes)
		M.lockout(src)
		return
	console_error("CHARGE DETONATED ([M.strikes]/[M.field_strikes]).")
	M.alarmed -= "\ref[src]"
	M.alarm(src)
	defense_burn(16, 4, "CHARGE", 0)

#undef CYBER_FIELD_SIDE
#undef CYBER_FIELD_MINES
#undef CYBER_FIELD_STRIKES
#undef CYBER_FIELD_PITCH
#undef CYBER_FIELD_ICON
#undef CYBER_FIELD_CLOSED
#undef CYBER_FIELD_OPEN
#undef CYBER_FIELD_FLAG
#undef CYBER_FIELD_HIT


// ===========================================================================
// РАЗДЕЛ «presence»
// ===========================================================================
// ---------------------------------------------------------------------------
// СОСТОЯНИЕ НА АВАТАРЕ вместо цифр на экране. Всё это видят и другие раннеры.
//   нагрев        -- аватар раскаляется, искрит и дымит, гул Веба растёт;
//   поломка деки  -- битые пиксели в силуэте;
//   конец сессии  -- силуэт расползается по строкам;
//   добыча        -- кристаллы летят следом; мигают, если связь вот-вот порвётся;
//   погоня        -- пол идёт рябью со стороны преследователя;
//   сброс, обрыв  -- отсчёт под ногами.
// Ход взлома нарисован на самой цели: замок, корни прокси, шов бэкдора.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_wear = list()
	var/list/shown_jobs = list()
	var/heat_stage = -1
	var/base_color
	var/next_ripple = 0
	var/list/cooling = list()
	var/image/danger_image
	var/danger_text

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_wear, shown_jobs)

/// Насколько близко конец связи: 0..3.
/mob/observer/cyberspace/proc/fray_stage()
	if (net_lost_at)
		return 3
	var/left = session_end - world.time
	return left < 1 MINUTES ? 3 : (left < 3 MINUTES ? 2 : (left < 6 MINUTES ? 1 : 0))

/mob/observer/cyberspace/proc/dead_stage()
	var/ok = deck ? deck.integrity_percent() : 100
	return ok < 62 ? 3 : (ok < 78 ? 2 : (ok < 92 ? 1 : 0))   // на 50% дека отключается

/mob/observer/cyberspace/sync_actors(turf/T0)
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (QDELETED(R) || R.leaving || !isturf(R.loc) || R.z != z || (R != src && !shown_actors[R]))
			continue
		var/dead = R.dead_stage()
		var/fray = R.fray_stage()
		var/files = R.deck ? min(3, length(R.deck.loot)) : 0
		if (!dead && !fray && !files)
			continue
		var/key = "\ref[R]-[dead][fray][files]"
		keep[key] = TRUE
		if (shown_wear[key])
			continue
		var/image/I = image(loc = R)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_AVATAR + 0.1
		I.appearance_flags = RESET_COLOR | RESET_ALPHA
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		if (dead)
			var/image/D = image(CYBER_ICON, "deadpix_[dead]")
			D.color = "#04070d"
			I.overlays += D
		if (fray)
			var/image/F = image(CYBER_ICON, "fray_[fray]")
			F.color = "#04070d"
			I.overlays += F
		var/list/spots = list(list(-19, 9), list(-23, -5), list(-14, -16))
		for (var/i = 1 to files)
			var/image/C = image(CYBER_ICON, fray == 3 ? "crystal_bad" : "crystal")
			C.color = "#e6bc46"
			C.pixel_x = spots[i][1]
			C.pixel_y = spots[i][2]
			I.overlays += C
		shown_wear[key] = I
		client.images += I
		if (files)
			animate(I, pixel_y = 2, time = 9, loop = -1, easing = SINE_EASING)
			animate(pixel_y = -1, time = 9, easing = SINE_EASING)
	prune(shown_wear, keep)


// ---------------------------------------------------------------------------
// Ход работы на целях
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/mark_target(list/keep, obj/O, state, col, layer_val)
	var/atom/movable/AN = QDELETED(O) ? null : cyber_anchor(O)
	if (!AN || AN.z != z || get_dist(src, AN) > CYBER_NODE_VIEW)
		return
	var/key = "\ref[O]-[state]"
	keep[key] = TRUE
	cyber_follow(place(shown_jobs, key, AN, state, layer_val, col, 255), AN)

/// Помехи на цели, пока идёт работа (cyber_cast.dmi).
/mob/observer/cyberspace/proc/mark_work(list/keep, obj/O, state)
	var/atom/movable/AN = QDELETED(O) ? null : cyber_anchor(O)
	if (!AN || AN.z != z || get_dist(src, AN) > CYBER_NODE_VIEW)
		return
	var/key = "\ref[O]-work"
	keep[key] = TRUE
	var/image/I = cyber_follow(place(shown_jobs, key, AN, state, CYBER_LAYER_FX, "#ffffff", 255), AN)
	I.icon = CYBER_CAST_ICON

/mob/observer/cyberspace/sync_nodes()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/mob/observer/cyberspace/R in web.runners + web.desks)
		if (!R.job_target)
			continue
		// чем ближе к концу, тем гуще помехи
		var/stage = clamp(round(R.job_steps / max(1, R.job_total()) * 4), 0, 3)
		mark_work(keep, R.job_target, "[R.job_kind == "breach" ? "brute" : "upload"]_[stage]")
	for (var/datum/cyber_proxy/P in web.proxies)
		mark_target(keep, P.target, "root_3", CYBER_COLOR_PROXY, CYBER_LAYER_LINE)
	if (deck)
		for (var/datum/cyber_backdoor/B in deck.backdoors)
			mark_target(keep, B.target, "seam", "#e6bc46", CYBER_LAYER_NODE + 0.1)
	prune(shown_jobs, keep)

/// Молот: на полу остаются трещины.
/mob/observer/cyberspace/hard_breach(obj/O)
	var/turf/T = get_turf(O)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		var/image/C = image(CYBER_ICON, T, "crack")
		C.plane = CYBER_PLANE_WEB
		C.layer = CYBER_LAYER_DECOR
		C.color = "#ff7a5a"
		C.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += C
		C.transform = matrix(2, 0, 0, 0, 2, 0)
		animate(C, time = 60)
		animate(alpha = 0, time = 30)
		addtimer(new Callback(R, PROC_REF(drop_fx_image), C), 91)
	return ..()


// ---------------------------------------------------------------------------
// Жар, звон остывших скриптов, рябь погони
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/heat_ratio()
	return (deck && deck.max_heat) ? clamp(deck.heat / deck.max_heat, 0, 1) : 0

/mob/observer/cyberspace/proc/presence_tick()
	if (isnull(base_color))
		base_color = color || CYBER_COLOR_AVATAR
	var/ratio = heat_ratio()
	var/stage = round(ratio * 8)
	if (stage != heat_stage)
		heat_stage = stage
		var/hot = ratio > 0.6 ? BlendRGB("#ff8a3a", "#ffffff", (ratio - 0.6) / 0.4) : BlendRGB(base_color, "#ff8a3a", ratio / 0.6)
		animate(src, color = hot, time = 5)
		var/sound/hum = sound('sound/machines/sensors/sensorloop.ogg', repeat = TRUE, volume = 10 + stage * 4, channel = GLOB.cyber_sound_channel)
		hum.status = SOUND_UPDATE
		sound_to(src, hum)
	if (web_suspended)
		return
	if (ratio > 0.55 && prob(40 + ratio * 50))
		heat_spark(ratio)
	for (var/key in cooling)
		if (cooldowns[key] <= world.time)
			cooling -= key
			sound_to(src, sound('sound/machines/ping.ogg', volume = 14))
	for (var/key in cooldowns)
		if (cooldowns[key] > world.time)
			cooling[key] = TRUE
	if (world.time >= next_ripple)
		next_ripple = world.time + 2 SECONDS
		for (var/datum/cyber_entity/sentry/S in sentries)
			if (S.turned_until || !S.spot || S.spot.z != z || get_dist(src, S.spot) < 5)
				continue
			var/turf/T = loc
			for (var/i = 1 to 4)
				T = get_step_towards(T, S.spot) || T
			cyber_ring(T, CYBER_COLOR_BREACHED, 3, 12)

/mob/observer/cyberspace/proc/heat_spark(ratio)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		var/image/P = image(CYBER_ICON, loc, "mote")
		P.plane = CYBER_PLANE_WEB
		P.layer = CYBER_LAYER_FX
		P.color = ratio > 0.8 ? "#ffffff" : "#ffa24a"
		P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += P
		animate(P, pixel_x = rand(-14, 14), pixel_y = rand(14, 32), alpha = 0, time = rand(6, 11))
		addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 12)

/mob/observer/cyberspace/avatar_trail(turf/old)
	. = ..()
	if (!client || !old || heat_ratio() < 0.6)
		return
	var/image/I = image(CYBER_ICON, old, "dust")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.2
	I.color = "#7a6a66"
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	animate(I, pixel_y = 14, transform = matrix(4, 0, 0, 0, 4, 0), alpha = 0, time = 12)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 13)

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client)
		presence_tick()


// ---------------------------------------------------------------------------
// Отсчёт под ногами: сброс антивируса и потеря NTNet
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_danger(seconds)
	var/text = isnull(seconds) ? null : "[max(0, round(seconds))]"
	if (text == danger_text)
		return
	danger_text = text
	if (client && danger_image)
		client.images -= danger_image
	danger_image = null
	if (!client || !text)
		return
	danger_image = image(loc = src)
	center_on(danger_image, src)
	danger_image.plane = CYBER_PLANE_TEXT
	danger_image.layer = CYBER_LAYER_PAD
	danger_image.color = CYBER_COLOR_PURGE
	danger_image.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	danger_image.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(danger_image, text, 16, FALSE)
	danger_image.transform = matrix(5, 0, 0, 0, 5, -46)
	client.images += danger_image
	animate(danger_image, transform = matrix(3, 0, 0, 0, 3, -46), time = 3, easing = QUAD_EASING | EASE_OUT)

/mob/observer/cyberspace/teardown_view()
	show_danger(null)
	return ..()

/mob/observer/cyberspace/suspend_web()
	show_danger(null)
	return ..()


// ===========================================================================
// РАЗДЕЛ «cipher»
// ===========================================================================
// ---------------------------------------------------------------------------
// НЕИЗВЕСТНЫЙ КОД. Всё, что подобрано в Сети исходником (обрывки, код из военных
// хранилищ, лёд), -- шифровка: ни имени, ни вида, ни нужной мощности. Читает её только
// программа deckware («deckware»): Decode, труд CYBER_CIPHER_WORK на мощность деки и ботнета,
// без потолка скорости. Кабель нужен, чтобы начать. Потом это обычная схематика.
//  Шифровка одна на находку: все копии файла прочтутся разом.
// ---------------------------------------------------------------------------
#define CYBER_CIPHER_WORK   1200              // TFLOPS x секунды: десять минут голой деке, минута на двух консолях
#define CYBER_CIPHER_STEP   (3 SECONDS)

/datum/cyber_cipher
	var/singleton/cyber_script/script
	var/mark
	var/known = FALSE

/datum/cyber_cipher/New(singleton/cyber_script/S)
	..()
	script = S
	mark = uppertext(copytext(md5("\ref[src][world.time][rand(1, 99999)]"), 1, 5))

/datum/cyber_cipher/proc/label()
	return "UNKNOWN CODE [mark]"

/// Что видно, если открыть файл как текст.
/datum/cyber_cipher/proc/dump()
	var/list/lines = list()
	var/seed_text = "[mark][script.type]"
	for (var/i = 1 to 6)
		seed_text = md5(seed_text)
		lines += uppertext(seed_text)
	return jointext(lines, "\n")


// ---------------------------------------------------------------------------
// Файл на носителе
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_schematic
	/// ещё не расшифровано; script_type тогда пуст
	var/datum/cyber_cipher/cipher

/datum/computer_file/data/cyber_schematic/clone(rename = 0)
	var/datum/computer_file/data/cyber_schematic/F = ..()
	F.cipher = cipher
	return F

/datum/computer_file/data/cyber_schematic/proc/lock(datum/cyber_cipher/C)
	cipher = C
	script_type = null
	filename = "unknown_[lowertext(C.mark)]"
	stored_data = replacetext(C.dump(), "\n", "\[br\]")

/// Исходник внутри; null, пока не прочитан. Заодно подхватывает расшифровку, сделанную с другой копии.
/datum/computer_file/data/cyber_schematic/proc/get_script()
	if (cipher && cipher.known)
		var/suffix = lowertext(cipher.mark)
		setup(cipher.script)
		filename = "[filename]_[suffix]"
		cipher = null
	return script_type ? GET_SINGLETON(script_type) : null


// ---------------------------------------------------------------------------
// Расшифровка
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	var/datum/cyber_cipher/decoding
	var/decode_done = 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_denial(datum/cyber_cipher/C)
	if (!istype(C) || C.known)
		return "There is nothing to decode."
	if (decoding)
		return "The deck is already decoding [decoding.mark]."
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/start_decode(datum/cyber_cipher/C)
	decoding = C
	decode_done = 0
	var/mob/living/carbon/human/H = wearer()
	if (H)
		playsound(H, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	addtimer(new Callback(src, PROC_REF(decode_step)), CYBER_CIPHER_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_step()
	if (QDELETED(src) || !decoding)
		return
	if (is_broken())
		decoding = null
		return
	if (!decoding.known)
		decode_done += total_power() * CYBER_CIPHER_STEP / 10
		wear_bots(CYBER_CIPHER_STEP)
		if (decode_done < CYBER_CIPHER_WORK)
			addtimer(new Callback(src, PROC_REF(decode_step)), CYBER_CIPHER_STEP)
			return
	var/datum/cyber_cipher/C = decoding
	decoding = null
	C.known = TRUE
	read_ciphers()
	var/mob/living/carbon/human/H = wearer()
	if (H)
		playsound(H, 'sound/machines/synth_yes.ogg', 35, FALSE)
		to_chat(H, "<span style='color: [CYBER_CIPHER_COLOR]; font-family: monospace; font-size: 120%;'><b>[C.mark] DECODED: [C.script.title()]</b></span>")
	cyber_log("decoded [C.script.name].", H)

/// Прочитанные шифровки в кэше становятся обычными схематиками.
/obj/item/organ/internal/augment/active/cyberdeck/proc/read_ciphers()
	for (var/i = 1 to length(loot))
		var/datum/cyber_cipher/C = loot[i]
		if (istype(C) && C.known)
			loot[i] = C.script

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_progress()
	return decoding ? clamp(round(100 * decode_done / CYBER_CIPHER_WORK), 0, 100) : 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_eta()
	return cyber_clock(max(0, CYBER_CIPHER_WORK - decode_done) / max(1, total_power()) * 10)

#undef CYBER_CIPHER_WORK
#undef CYBER_CIPHER_STEP


// ===========================================================================
// РАЗДЕЛ «deckware»
// ===========================================================================
// ---------------------------------------------------------------------------
// НАСТРОЙКА ДЕКИ в реальном мире. Своего меню у деки нет: это скучная работа за компьютером.
//  1. Скачать с NTNet программу "deckware" (доступна всем, любой модульный компьютер).
//  2. Выпустить датаджек из нейропорта и щёлкнуть им по этому компьютеру.
//  3. В программе: гнёзда (сохранить скрипт на флешку, прочесть исходник),
//     флешка (расшифровать находку, собрать исходник, поставить готовый скрипт), кэш деки (выписать
//     добычу или сразу собрать), ход сборки, ботнет и бэкдоры. Вкладка Signatures -- коды отделов («gates»).
// Дискета -- в другой руке или в гнезде самого компьютера. Кабель держится, пока датаджек в
// руке, а компьютер вплотную. Сидящему в кресле сисопа без кабеля открывается дека кресла, с кабелем -- своя.
// ---------------------------------------------------------------------------
#define CYBER_PLUG_DELAY   (2 SECONDS)
#define CYBER_PLUG_CHECK   (1 SECOND)

/obj/item/cyber_datajack
	/// компьютер, в который воткнут кабель
	var/obj/plugged

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (isobj(A) && get_extension(A, /datum/extension/interactive/ntos))
		plug_into(A, user)
		return TRUE
	return ..()

/obj/item/cyber_datajack/Destroy()
	plugged = null
	return ..()

/obj/item/cyber_datajack/proc/plug_into(obj/O, mob/living/carbon/human/H)
	if (!istype(H) || loc != H || session)
		return
	if (plugged == O)
		unplug("You pull the datajack out of \the [O].")
		return
	var/datum/extension/interactive/ntos/os = get_extension(O, /datum/extension/interactive/ntos)
	if (!os.on)
		to_chat(H, SPAN_WARNING("\The [O] is off."))
		return
	if (!H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	H.visible_message(SPAN_NOTICE("[H] plugs a datajack into \the [O]."), SPAN_NOTICE("You plug the datajack into \the [O]."))
	if (!do_after(H, CYBER_PLUG_DELAY, O) || QDELETED(src) || QDELETED(O) || loc != H || session)
		return
	plugged = O
	playsound(O, 'sound/machines/click.ogg', 30, TRUE)
	addtimer(new Callback(src, PROC_REF(plug_watch)), CYBER_PLUG_CHECK)
	os.ui_interact(H)

/obj/item/cyber_datajack/proc/plug_holds()
	return plugged && !QDELETED(plugged) && ishuman(loc) && !session && get_dist(get_turf(loc), get_turf(plugged)) <= 1

/obj/item/cyber_datajack/proc/plug_watch()
	if (QDELETED(src) || !plugged)
		return
	if (!plug_holds())
		unplug("The datajack comes loose.")
		return
	addtimer(new Callback(src, PROC_REF(plug_watch)), CYBER_PLUG_CHECK, TIMER_UNIQUE)

/obj/item/cyber_datajack/proc/unplug(text)
	plugged = null
	if (ismob(loc) && text)
		to_chat(loc, SPAN_NOTICE(text))

/// Дека человека, чей датаджек воткнут в этот компьютер.
/mob/living/carbon/human/proc/deck_plugged_into(atom/host)
	for (var/obj/item/cyber_datajack/J in list(get_active_hand(), get_inactive_hand()))
		if (J.plugged == host && J.plug_holds())
			return get_cyberdeck()
	var/obj/structure/bed/chair/office/netrunner/N = buckled
	if (istype(N) && host && N.deck && !N.deck.is_broken() && get_dist(src, get_turf(host)) <= 1)
		return N.deck


// ---------------------------------------------------------------------------
// Дискеты. Скрипт на дискете -- файл .NSX: его пишет сборка или кнопка Save, обратно в деку
// ставит Install. Файл перемещается, а не копируется: копия через файловый менеджер пуста.
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_script_file
	filetype = "NSX"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/script_type

/datum/computer_file/data/cyber_script_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_script_file/F = ..()
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_script_file/calculate_size()
	size = initial(size)

/// Имя скрипта, пригодное для файла: диск не принимает пробелов.
/proc/cyber_file_name(singleton/cyber_script/S)
	return replacetext(lowertext(S.name), " ", "_")

/proc/cyber_script_file(singleton/cyber_script/S)
	var/datum/computer_file/data/cyber_script_file/F = new
	F.script_type = S.type
	F.filename = cyber_file_name(S)
	F.stored_data = "\[b\][S.name]\[/b\]\[br\][replacetext(html_encode(S.nfo()), "\n", "\[br\]")]"
	return F

/// Записать файл, не затирая тёзку. Не поместился -- файл удаляется, FALSE.
/proc/cyber_write_file(obj/item/stock_parts/computer/hard_drive/drive, datum/computer_file/F)
	if (!drive || !F)
		return FALSE
	var/base = F.filename
	var/n = 2
	while (drive.find_file_by_name(F.filename))
		F.filename = "[base]_[n++]"
	if (drive.create_file(F))
		return TRUE
	qdel(F)
	return FALSE

/// Носитель под рукой: дискета или кристалл в руке, иначе в гнезде компьютера, куда воткнут кабель.
/mob/living/carbon/human/proc/cyber_data_disk(atom/host)
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in list(get_active_hand(), get_inactive_hand()))
		return D
	if (!host)
		for (var/obj/item/cyber_datajack/J in list(get_active_hand(), get_inactive_hand()))
			if (J.plug_holds())
				host = J.plugged
	return host ? (locate(/obj/item/stock_parts/computer/hard_drive/portable) in host.contents) : null

/obj/item/organ/internal/augment/active/cyberdeck
	/// гнёзда опечатаны: скрипты не поставить и не снять (дека ИИ)
	var/sealed = FALSE

/// Скрипт ушёл из гнезда на дискету.
/obj/item/organ/internal/augment/active/cyberdeck/proc/drop_script(slot)
	scripts[slot] = null

/// Все эти действия возвращают текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/save_script(slot, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = scripts[slot]
	if (!S)
		return "That bay is empty."
	if (!cyber_write_file(drive, cyber_script_file(S)))
		return "The crystal refuses the file: no space or write protection."
	drop_script(slot)
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S)
		return "The image is empty."
	for (var/singleton/cyber_script/old in scripts)
		if (old.same_line(S))
			return old == S ? "[S.name] is already installed." : "[S.name] and [old.name] are the same program. The deck will not hold both."
	var/slot = scripts.Find(null)
	if (!slot)
		return "Every script bay is taken."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the script cannot be moved."
	qdel(F)
	scripts[slot] = S
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_loot(index, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/datum/L = loot[index]
	if (!cyber_write_file(drive, cyber_loot_file(L)))
		return "The crystal refuses [cyber_loot_name(L)]: no space or write protection."
	loot.Cut(index, index + 1)
	return null

/// Исходник в кэше деки: сама схематика или военный файл с кодом внутри.
/proc/cyber_loot_script(singleton/L)
	var/singleton/cyber_mil_file/M = L
	if (istype(M))
		return M.source ? GET_SINGLETON(M.source) : null
	return istype(L, /singleton/cyber_script) ? L : null


// ---------------------------------------------------------------------------
// Программа
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_deckware
	filename = "deckware"
	filedesc = "Neural Deck Configurator"
	extended_desc = "Service utility for cranial cyberdecks: script bays, data crystals, compiler. Requires a wired neuroport connection."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "wrench"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware
	name = "Neural Deck Configurator"
	var/template = "mods-cyber_deckware.tmpl"
	var/ui_height = 720
	/// FALSE -- программа работает и без деки: fill_deck() и deck_topic() получают null
	var/needs_deck = TRUE
	/// открытая вкладка: deck или sign
	var/tab = "deck"

/datum/nano_module/program/cyber_deckware/proc/get_host()
	var/datum/extension/interactive/ntos/os = (program && program.computer) ? program.computer : get_extension(nano_host(), /datum/extension/interactive/ntos)
	return os ? os.get_physical_host() : null

/datum/nano_module/program/cyber_deckware/proc/get_deck(mob/living/carbon/human/H)
	if (!istype(H) || H.incapacitated())
		return null
	return H.deck_plugged_into(get_host())

/datum/nano_module/program/cyber_deckware/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(user)
	data["linked"] = deck ? TRUE : FALSE
	if (deck || !needs_deck)
		fill_deck(data, deck, user)

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, template, name, 620, ui_height, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/datum/nano_module/program/cyber_deckware/proc/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	var/power = web.bot_power(deck)
	data["deck"] = deck.name
	data["tab"] = tab
	if (tab == "sign")
		fill_signatures(data, deck)
	data["integrity"] = deck.integrity_percent()
	data["heat"] = round(deck.heat)
	data["max_heat"] = deck.max_heat
	data["sealed"] = deck.sealed
	data["power"] = power

	var/list/bays = list()
	for (var/i = 1 to deck.script_bays)
		var/singleton/cyber_script/S = deck.scripts[i]
		bays += list(list(
			"slot" = i,
			"name" = S ? S.title() : null,
			"heat" = S ? S.heat : 0,
			"cooldown" = S ? round(S.cooldown / 10) : 0
		))
	data["bays"] = bays

	data["compiling"] = deck.compiling ? deck.compiling.title() : null
	if (deck.compiling)
		data["progress"] = round(100 - deck.compile_left * 100 / cyber_compile_work(deck.compiling))
		data["left"] = cyber_clock(max(0, deck.compile_left) / max(1, power) * 10)
		data["stalled"] = power <= 0

	data["decoding"] = deck.decoding ? deck.decoding.label() : null
	data["decoded"] = deck.decode_progress()
	data["decode_left"] = deck.decode_eta()
	deck.read_ciphers()
	var/list/cache = list()
	for (var/i = 1 to length(deck.loot))
		var/singleton/cyber_script/S = cyber_loot_script(deck.loot[i])
		cache += list(list(
			"index" = i,
			"name" = cyber_loot_name(deck.loot[i]),
			"source" = S ? TRUE : FALSE,
			"cipher" = istype(deck.loot[i], /datum/cyber_cipher),
			"need" = S ? cyber_compile_work(S) : 0,
			"can" = S && !deck.compiling && power > 0
		))
	data["cache"] = cache
	data["cache_max"] = deck.loot_max

	data["disk"] = drive ? drive.name : null
	if (drive)
		data["disk_used"] = drive.used_capacity
		data["disk_max"] = drive.max_capacity
		var/has_bay = deck.spare_bay()                     // «aicore»
		var/list/files = list()
		for (var/datum/computer_file/F in drive.stored_files)
			var/datum/computer_file/data/cyber_schematic/C = F
			var/datum/computer_file/data/cyber_script_file/X = F
			var/singleton/cyber_script/S
			if (istype(C))
				S = C.get_script()
				if (!S && C.cipher)
					files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "cipher" = TRUE, "need" = 0, "can" = !deck.decoding))
					continue
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = TRUE, "script" = FALSE, "need" = S ? cyber_compile_work(S) : 0, "can" = S && !deck.compiling && power > 0))
			else if (istype(X))
				S = GET_SINGLETON(X.script_type)
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = TRUE, "need" = 0, "can" = S && (S.stock_max ? (deck.takes_files() && deck.code[S] < S.stock_max) : (has_bay && !deck.has_version(S)))))
			else if (istype(F, /datum/computer_file/data/cyber_key))
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "need" = 0, "can" = TRUE))
			else if (istype(F, /datum/computer_file/data/cyber_specimen))
				files += list(list("uid" = F.uid, "name" = "[F.filename].[F.filetype]", "source" = FALSE, "script" = FALSE, "alive" = TRUE, "need" = 0, "can" = TRUE))
		data["files"] = files

	var/list/net = list()
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		var/tflops = B.power()
		net += list(list("kind" = "bot", "id" = web.nid_of(B.target), "area" = cyber_area_name(B.target), "state" = tflops ? "[tflops] TFLOPS" : "OFFLINE"))
	for (var/datum/cyber_backdoor/B in deck.backdoors)
		if (!QDELETED(B.target))
			net += list(list("kind" = "backdoor", "key" = "\ref[B]", "id" = istype(B, /datum/cyber_backdoor/flesh) ? B.label() : web.nid_of(B.target), "area" = cyber_area_name(B.target), "state" = B.active_until ? "OPEN" : "SLEEPING"))
	data["net"] = net

/datum/nano_module/program/cyber_deckware/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	var/mob/living/carbon/human/H = usr
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_deck(H)
	return (deck || !needs_deck) ? deck_topic(href_list, deck, H) : TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/proc/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/act = href_list["act"]
	if (act == "tab")
		tab = href_list["tab"] == "sign" ? "sign" : "deck"
		return TOPIC_REFRESH
	if (act == "code")
		enter_signature(deck, H)           // «gates»
		return TOPIC_REFRESH
	var/denial
	if (href_list["slot"])
		var/slot = text2num(href_list["slot"])
		if (!isnum(slot) || slot != round(slot) || slot < 1 || slot > deck.script_bays)
			return TOPIC_HANDLED
		denial = bay_act(act, slot, deck, H)
	else if (href_list["cache"])
		var/index = text2num(href_list["cache"])
		if (!isnum(index) || index != round(index) || index < 1 || index > length(deck.loot))
			return TOPIC_REFRESH
		denial = cache_act(act, index, deck, H)
	else if (href_list["file"])
		denial = file_act(act, text2num(href_list["file"]), deck, H)
	else if (act == "key")
		denial = write_key(locate(href_list["door"]) in deck.backdoors, H)
	if (denial)
		to_chat(H, SPAN_WARNING(denial))
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/proc/write_key(datum/cyber_backdoor/B, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	if (!drive)
		return "No data crystal."
	if (!istype(B) || QDELETED(B.target))
		return "That backdoor is gone."
	var/datum/computer_file/data/cyber_key/F = new
	F.door = B
	F.filename = "door_[rand(1000, 9999)]"
	F.stored_data = "[B.label()]"
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the key: no space or write protection."
	playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)

/datum/nano_module/program/cyber_deckware/proc/bay_act(act, slot, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (act)
		if ("source")
			var/singleton/cyber_script/S = deck.scripts[slot]
			if (S)
				to_chat(H, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))
	if (deck.sealed)
		return
	switch (act)
		if ("save")
			var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
			return drive ? deck.save_script(slot, drive) : "No data crystal."

/datum/nano_module/program/cyber_deckware/proc/cache_act(act, index, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (act)
		if ("write")
			var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
			if (!drive)
				return "No data crystal."
			var/what = cyber_loot_name(deck.loot[index])
			. = deck.write_loot(index, drive)
			if (!.)
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
				cyber_log("wrote a stolen file ([what]) to \the [drive].", H)
		if ("decode")
			var/datum/cyber_cipher/C = deck.loot[index]
			. = deck.decode_denial(C)
			if (!.)
				deck.start_decode(C)
		if ("compile")
			var/singleton/cyber_script/S = cyber_loot_script(deck.loot[index])
			. = deck.compile_denial(S)
			if (!.)
				deck.loot.Cut(index, index + 1)
				deck.start_compile(S)

/datum/nano_module/program/cyber_deckware/proc/file_act(act, uid, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(get_host())
	if (!drive)
		return "No data crystal."
	for (var/datum/computer_file/F in drive.stored_files)
		if (F.uid != uid)
			continue
		if (act == "decode" && istype(F, /datum/computer_file/data/cyber_schematic))
			var/datum/computer_file/data/cyber_schematic/X = F
			X.get_script()
			. = deck.decode_denial(X.cipher)
			if (!.)
				deck.start_decode(X.cipher)
		else if (act == "compile" && istype(F, /datum/computer_file/data/cyber_schematic))
			var/datum/computer_file/data/cyber_schematic/C = F
			var/singleton/cyber_script/S = C.get_script()
			. = deck.compile_denial(S)
			if (.)
				return
			if (!drive.remove_file(C))
				return "The crystal is write-protected: the source cannot be moved."
			qdel(C)
			deck.start_compile(S)
		else if (act == "install" && deck.takes_files() && istype(F, /datum/computer_file/data/cyber_script_file))
			return deck.install_file(F, drive)
		else if (act == "install" && istype(F, /datum/computer_file/data/cyber_key))
			return deck.install_key(F, drive)
		else if (act == "release" && istype(F, /datum/computer_file/data/cyber_specimen))
			var/datum/computer_file/data/cyber_specimen/E = F
			. = E.release(get_host(), H)
			if (!. && drive.remove_file(E))
				qdel(E)
		return

#undef CYBER_PLUG_DELAY
#undef CYBER_PLUG_CHECK


// ===========================================================================
// РАЗДЕЛ «body_ice»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛЁД ИМПЛАНТОВ: один на человека, закрывает всё его железо сразу.
//  Ставится при появлении на смене (уровень -- по должности) или на столе реконфигурации
//  с дискеты («reconfig_table»). Разогнанный человек льда не держит («overclock»).
//  Разбитый лёд нарастает целиком через open_time. Лёд разных фирм -- «ice_brands».
//  В СЕТИ тот же лёд держит удары за деку: слой стоит soak нагрева. Кончился --
//  всё идёт в деку, а импланты открыты взлому: пора отступать.
// ---------------------------------------------------------------------------
#define CYBER_BODY_WARN_GAP    (8 SECONDS)

/mob/living/carbon/human
	var/singleton/cyber_body_ice/cyber_ice
	var/cyber_ice_damage = 0
	var/cyber_ice_hit_at = 0
	var/cyber_ice_open_until = 0
	var/cyber_ice_warned = 0
	var/cyber_ice_hunter = 0

/// Импланты сейчас ничем не закрыты.
/mob/living/carbon/human/proc/body_ice_open()
	return !cyber_ice || cyber_ice_open_until > world.time

/mob/living/carbon/human/proc/body_ice_left()
	if (body_ice_open())
		return 0
	if (cyber_ice_damage && world.time > cyber_ice_hit_at + cyber_ice.regrow)
		cyber_ice_damage = 0
	return cyber_ice.layers - cyber_ice_damage

/mob/living/carbon/human/proc/hit_body_ice(power)
	var/left = body_ice_left()
	if (power < 50)                         // больше -- лёд не бьют, а снимают целиком
		power = cyber_ice.soften(src, power)
	. = left - power
	cyber_ice_damage += power
	cyber_ice_hit_at = world.time
	if (. <= 0)
		cyber_ice_damage = 0
		cyber_ice_open_until = world.time + cyber_ice.open_time
		to_chat(src, SPAN_DANGER("<b>[cyber_ice.name] BREACHED.</b> Your implants are open to the network."))
		sound_to(src, sound('sound/machines/warning-buzzer.ogg', volume = 40))
		cyber_ice.broken(src)

/// path -- тип льда или null (снять).
/mob/living/carbon/human/proc/set_body_ice(path)
	cyber_ice = path ? GET_SINGLETON(path) : null
	cyber_ice_damage = 0
	cyber_ice_open_until = 0
	cyber_recheck_intrusion()


// ---------------------------------------------------------------------------
// Виды льда
// ---------------------------------------------------------------------------
/singleton/cyber_body_ice
	var/name = "STANDARD ICE"
	var/desc = "Consumer-grade. Slows an intruder down and heats their deck."
	var/color = CYBER_COLOR_ICE
	var/layers = 2
	var/heat = 4
	var/maker
	/// столько нагрева удара держит один слой в Сети
	var/soak = 20
	/// сколько импланты открыты после пролома
	var/open_time = 45 SECONDS
	/// через сколько без ударов недобитый лёд цел
	var/regrow = 40 SECONDS
	/// лишние тики на шаг аватара хозяина
	var/slow = 0

/singleton/cyber_body_ice/proc/soften(mob/living/carbon/human/H, power)
	return power

/singleton/cyber_body_ice/proc/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	return

/singleton/cyber_body_ice/proc/broken(mob/living/carbon/human/H)
	return

/// Ответ льда на каждый удар.
/singleton/cyber_body_ice/proc/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	runner.deck.add_heat(heat)
	bite(runner, H)

/// Лёд заметил взлом. Носитель об этом не узнаёт.
/singleton/cyber_body_ice/proc/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	return

/// Корпоративный: пеленгует раннера -- его тело видно в NETSTAT, как после TRACE.
/singleton/cyber_body_ice/corporate
	name = "CORPORATE ICE"
	desc = "Traces the intrusion back to where the intruder is plugged in and leaves the address in NETSTAT."
	color = CYBER_COLOR_ICE_HARD
	layers = 3
	heat = 6

/singleton/cyber_body_ice/corporate/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	if (world.time < H.cyber_ice_warned)
		return
	H.cyber_ice_warned = world.time + CYBER_BODY_WARN_GAP
	runner.traced_until = max(runner.traced_until, world.time + 5 MINUTES)
	runner.console_error("CORPORATE ICE: trace complete. Your body shows up in NETSTAT for five minutes.")

/// Чёрный: жжёт деку и мозг.
/singleton/cyber_body_ice/black
	name = "BLACK ICE"
	desc = "Illegal. Every blow burns the intruder's deck and brain."
	color = CYBER_COLOR_ICE_BLACK
	layers = 4
	heat = 8

/singleton/cyber_body_ice/black/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	..()
	runner.deck.take_internal_damage(rand(2, 4))
	if (istype(runner.body))
		runner.body.adjustBrainLoss(rand(1, 3))
	runner.cyber_shake(3, 4)
	sound_to(runner, sound('sound/effects/screech.ogg', volume = 25))
	runner.console_error("[name]: neural feedback. You taste blood.")

/// Военный: то же и охотник по следу раннера, раз на цель в полминуты.
/singleton/cyber_body_ice/black/military
	name = "MILITARY ICE"
	desc = "Fleet issue. Burns the intruder and releases a hunter that follows them through the Web."
	color = CYBER_COLOR_MIL
	layers = 6
	heat = 10

/singleton/cyber_body_ice/black/military/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	..()
	if (world.time < H.cyber_ice_hunter)
		return
	H.cyber_ice_hunter = world.time + 30 SECONDS
	// охотнику нужна крепость-хозяин: заводим безымянную с ядром поодаль от раннера
	var/list/spots = list()
	for (var/turf/T in range(7, runner))
		if (get_dist(T, runner) >= 5 && runner.web.can_enter(T))
			spots += T
	if (!length(spots))
		return
	var/datum/cyber_fortress/F = new
	F.name = name
	F.color = color
	F.core = pick(spots)
	runner.spawn_killer(F)
	runner.console_error("MILITARY ICE: a hunter has your scent.")


// ---------------------------------------------------------------------------
// Удары в Сети
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// лёд раннера разбит, он ещё не знает, что тот нарос
	var/ice_was_down = FALSE

/// Лёд принял удар на себя. Последний слой гибнет, но и этот удар до деки не доходит.
/// quiet -- пуля из очереди. У ИИ и энграмм тела нет, льда тоже.
/mob/observer/cyberspace/proc/ice_soak(heat, source, quiet = FALSE)
	var/mob/living/carbon/human/H = body
	if (!istype(H) || heat <= 0 || H.body_ice_open())
		return FALSE
	var/singleton/cyber_body_ice/ice = H.cyber_ice
	var/left = H.hit_body_ice(heat / ice.soak)
	if (!quiet && struck_by && !QDELETED(struck_by) && !struck_by.leaving && struck_by.deck)
		ice.bite(struck_by, H)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.ice_shards(loc, quiet ? 2 : 6, 22, ice.color)
	if (left > 0)
		if (!quiet)
			cyber_ring(loc, ice.color, 1, 5)
			cyber_shake(2, 3)
			H.cyber_show_strike(ice, left)
		sound_to(src, sound('sound/effects/Glasshit.ogg', volume = quiet ? 15 : 35))
		return TRUE
	ice_was_down = TRUE
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.ice_shards(loc, 14, 30, ice.color)
		R.cyber_ring(loc, "#ffffff", 3, 7)
	H.cyber_show_strike(ice, left)
	cyber_title("ICE DOWN", source, CYBER_COLOR_PURGE)
	cyber_shake(4, 6)
	sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 50))
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (!ice_was_down || leaving || QDELETED(src))
		return
	var/mob/living/carbon/human/H = body
	if (!istype(H) || !H.cyber_ice)
		ice_was_down = FALSE
	else if (!H.body_ice_open())
		ice_was_down = FALSE
		cyber_ring(loc, H.cyber_ice.color, 2, 6)
		console_print("[H.cyber_ice.name]: SEALED.", H.cyber_ice.color)
		sound_to(src, sound('sound/effects/phasein.ogg', volume = 25))

/mob/observer/cyberspace/status_lines()
	. = ..()
	var/mob/living/carbon/human/H = body
	if (istype(H))
		. += "ICE   [H.cyber_ice ? cyber_bar(H.body_ice_left(), H.cyber_ice.layers) : "NONE"]"


// BREACH берёт и людей: мягкий снимает два слоя, жёсткий -- три.
/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return ..()
	if (H.body_ice_open())
		return "There is no ICE on that signature."
	if (mode == "hard" && !user.deck.can_take(CYBER_BREACH_HARD_HEAT))
		return "The deck is too hot for a hard breach."
	return user.body_denial(H)

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target, mode)
	if (!ishuman(target))
		return ..()
	if (mode == "hard")
		user.deck.add_heat(CYBER_BREACH_HARD_HEAT)
		cyber_hard_echo(target)
	user.strike_body_ice(target, mode == "hard" ? 3 : 2)


/// КПК в кармане и железо под кожей -- на одном тайле: сначала выбрать, что из них.
/mob/observer/cyberspace/click_node(obj/O, list/mods)
	var/mob/living/carbon/human/H = cyber_anchor(O)
	if (!length(mods) || mods["carried"] || !istype(H) || H == body || mods["ctrl"] || mods["alt"] || !body_visible(H) || !length(H.cyber_hardware()))
		return ..()
	open_petals(H, list("implants" = "petal_chip", "device" = "petal_dive"), CYBER_COLOR_AUGMENTED, new Callback(src, PROC_REF(carrier_choice), H, O, mods), TRUE)

/mob/observer/cyberspace/proc/carrier_choice(mob/living/carbon/human/H, obj/O, list/mods, label)
	close_petals()
	if (leaving || QDELETED(H))
		return
	if (label == "implants")
		hack_human(H)
	else if (!QDELETED(O))
		mods["carried"] = "1"
		click_node(O, mods)


// ---------------------------------------------------------------------------
// Лёд при появлении на смене
// ---------------------------------------------------------------------------
/datum/controller/subsystem/jobs/equip_rank(mob/living/carbon/human/H, rank, joined_late = 0)
	. = ..()
	var/mob/living/carbon/human/crew = ishuman(.) ? . : H
	if (!istype(crew) || QDELETED(crew) || crew.cyber_ice || !cyber_is_augmented(crew))
		return
	var/datum/job/job = get_by_title(rank)
	var/corporate = job && (job.head_position || (job.department_flag & (COM|SEC)))
	crew.set_body_ice(corporate ? /singleton/cyber_body_ice/corporate : /singleton/cyber_body_ice)
	to_chat(crew, SPAN_NOTICE("Your implants are covered by [crew.cyber_ice.name]."))


/datum/uplink_item/item/augment/cyber_black_ice
	name = "Black ICE crystal"
	desc = "A data crystal with lethal ICE for implants. Whoever tries to hack you pays with their deck and their brain. Needs a neural reconfiguration table to install."
	item_cost = 16
	path = /obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_black

/singleton/cyber_mil_file/black_ice
	name = "Black ICE source code"
	faction = "HEPH"
	source = /singleton/cyber_script/ice_image/black

/singleton/cyber_mil_file/military_ice
	name = "Military ICE source code"
	faction = "FLEET"
	source = /singleton/cyber_script/ice_image/military
	weight = 6

#undef CYBER_BODY_WARN_GAP


// ===========================================================================
// РАЗДЕЛ «hackfx»
// ===========================================================================
// ---------------------------------------------------------------------------
// КАК ВЫГЛЯДИТ ВЗЛОМ ИМПЛАНТОВ
//  В Сети: нить от раннера к цели, пакеты по ней, рябь по силуэту, отсчёт до затягивания
//  льда и значки на выключенных частях тела. Удары видят все раннеры рядом.
//  В реальном мире: на каждый удар вокруг человека проступает и трескается его лёд, самого его
//  дёргает. Пока лёд сломан или хоть что-то выключено, сыплются искры и тело подёргивается;
//  то же говорит осмотр. Кто именно взламывает, снаружи не видно.
// ---------------------------------------------------------------------------
#define CYBER_INTRUSION_STEP   (2 SECONDS)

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
	/// идёт цикл искр и судорог
	var/cyber_intruded = FALSE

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
/mob/living/carbon/human/proc/cyber_show_strike(singleton/cyber_body_ice/shell, left)
	var/state = left > 0 ? "body_ice_[clamp(4 - ceil(3 * left / shell.layers), 1, 3)]" : "body_open"
	var/obj/effect/cyber_intrusion/E = cyber_body_fx(state, shell.color, 1 SECOND)
	E.alpha = 0
	animate(E, alpha = 230, time = 1)
	animate(alpha = 90, time = 1)
	animate(alpha = 230, time = 1)
	animate(alpha = 0, transform = matrix(1.3, 0, 0, 0, 1.3, 0), time = 6)
	cyber_twitch()
	var/turf/T = get_turf(src)
	if (left > 0)
		playsound(T, 'sound/effects/Glasshit.ogg', 25, TRUE)
		return
	playsound(T, 'sound/effects/Glassbr3.ogg', 45, TRUE)
	cyber_sparks(src, 4)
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

/// Держать искры и судороги ещё time.
/mob/living/carbon/human/proc/cyber_show_intrusion(time)
	cyber_intruded_until = max(cyber_intruded_until, world.time + time)
	if (cyber_intruded)
		return
	cyber_intruded = TRUE
	addtimer(new Callback(src, PROC_REF(cyber_intrusion_step)), CYBER_INTRUSION_STEP)

/// Лёд поставили заново или имплант перезапустили: искры держатся, только если ещё есть из-за чего.
/mob/living/carbon/human/proc/cyber_recheck_intrusion()
	if (!cyber_intruded)
		return
	cyber_intruded_until = cyber_ice_open_until
	for (var/obj/item/organ/O in cyber_hardware())
		cyber_intruded_until = max(cyber_intruded_until, O.cyber_off_until)

/mob/living/carbon/human/proc/cyber_intrusion_step()
	if (QDELETED(src) || !cyber_intruded)
		return
	if (world.time >= cyber_intruded_until)
		cyber_intruded = FALSE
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
		var/image/P = hack_image("mote", from, prob(40) ? "#ffffff" : col)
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
	pin(I, at)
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


// ===========================================================================
// РАЗДЕЛ «infestation»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПОВАДКИ СУЩНОСТЕЙ: охота, размножение, импланты.
//  ОХОТА. Сущность выбирает добычу и идёт к ней сквозь стены. Сначала -- человек с железом, у
//    которого льда нет, он сломан или в нём не больше CYBER_WEAK_ICE слоёв (разогнанные всегда
//    без льда). Нет таких -- ближайшее устройство своего вида (wants()): полтергейсту шлюзы,
//    пиявке APC, крикуну всё, что говорит, червю консоли и камеры. Наевшись, ищет следующее.
//  ГНЕЗДО. Сытая сущность заражает устройство или человека. Через CYBER_NEST_TIME из гнезда
//    выходит отродье: слабее, живёт меньше, но заражает и само. Число поколений, гнёзд и
//    сущностей ограничено, поэтому вспышка затухает и без экипажа.
//  УКУСЫ. Лёд скалывается по слою, потом страдает железо: у каждой сущности свой gnaw().
//    Сердце, лёгкие и батарею сущности не выключают.
//  ЛЕЧЕНИЕ. Гнездо убивают антивирус, SCRUB, оружие, обесточка или поломка
//    устройства, а у человека -- ещё и лёд, записанный на столе реконфигурации.
// Новая сущность: подтип с wants(), fault() и gnaw().
// ---------------------------------------------------------------------------
#define CYBER_WEAK_ICE        2
#define CYBER_HUNT_HUMAN      10             // с какого расстояния чует импланты
#define CYBER_HUNT_MACHINE    12
#define CYBER_HUNT_LOSE       16             // дальше этого добыча потеряна
#define CYBER_HUNT_GAP        (10 SECONDS)   // как часто пересматривает выбор
#define CYBER_HUNT_WARN       (6 SECONDS)    // от предупреждения до первого укуса
#define CYBER_BITE_GAP        (8 SECONDS)
#define CYBER_BITES_MAX       6              // потом отстаёт на CYBER_SATED_TIME
#define CYBER_BITES_NEST      3
#define CYBER_MEALS_MAX       5              // сбоев у одного устройства
#define CYBER_SATED_TIME      (2 MINUTES)
#define CYBER_GROWTH_ADULT    5              // сбоев и укусов до гнезда
#define CYBER_GROWTH_SPAWN    8
#define CYBER_SWARM_MAX       6
#define CYBER_NEST_MAX        4
#define CYBER_NEST_TIME       (45 SECONDS)
#define CYBER_NEST_TICK       (5 SECONDS)
#define CYBER_NEST_STARVE     7              // тактов без питания до гибели гнезда (затмение червя короче)
#define CYBER_SPAWN_LIFE      (4 MINUTES)
#define CYBER_SPAWN_HP        8

/atom/movable
	/// гнездо сетевой сущности в этом устройстве или человеке
	var/datum/cyber_nest/cyber_nest

/datum/cyber_anomaly
	/// устройство или человек, за которым сущность идёт
	var/atom/movable/prey
	var/next_hunt = 0
	var/next_bite = 0
	/// сбоев у текущего устройства / укусов текущего человека
	var/meals = 0
	/// "\ref" -> до какого времени эта добыча не интересна
	var/list/sated = list()
	var/growth = 0
	/// 0 -- пришла сама, 1 -- отродье, 2 -- отродье отродья (бесплодно)
	var/generation = 0
	/// сколько гнёзд ещё может отложить
	var/broods = 2
	var/max_hp = 20

/datum/cyber_anomaly/Destroy()
	prey = null
	return ..()


// ---------------------------------------------------------------------------
// Охота
// ---------------------------------------------------------------------------
/// Интересно ли сущности это устройство.
/datum/cyber_anomaly/proc/wants(obj/O)
	return FALSE

/datum/cyber_anomaly/polter/wants(obj/O)
	var/obj/machinery/door/airlock/D = O
	return istype(D) && !istype(D, /obj/machinery/door/window) && D.operable() && D.arePowerSystemsOn()

/datum/cyber_anomaly/leech/wants(obj/O)
	var/obj/machinery/power/apc/P = O
	if (!istype(P) || !P.operating)
		return FALSE
	var/obj/item/cell/cell = P.get_cell()
	return cell && cell.charge > 0

/datum/cyber_anomaly/screamer/wants(obj/O)
	var/obj/item/device/radio/intercom/I = O
	if (istype(I))
		return I.on
	var/obj/machinery/M = O
	return (istype(M, /obj/machinery/vending) || istype(M, /obj/machinery/firealarm)) && M.operable()

/datum/cyber_anomaly/worm/wants(obj/O)
	var/obj/machinery/M = O
	return (istype(M, /obj/machinery/computer) || istype(M, /obj/machinery/camera)) && M.operable()

/// Насколько лакомы импланты человека; 0 -- не по зубам. Отключившихся игроков не трогаем.
/datum/cyber_anomaly/proc/meat_score(mob/living/carbon/human/H)
	if (QDELETED(H) || H.stat == DEAD || !isturf(H.loc) || (H.mind && !H.client))
		return 0
	var/metal = H.cyber_metal()
	if (!metal || !length(H.cyber_hardware()))
		return 0
	var/shell = H.body_ice_left()
	if (shell > CYBER_WEAK_ICE)
		return 0
	return min(metal, 10) + (shell ? 0 : 10)

/datum/cyber_anomaly/proc/is_sated(atom/A)
	return sated["\ref[A]"] > world.time

/datum/cyber_anomaly/proc/leave_prey()
	if (prey)
		sated["\ref[prey]"] = world.time + CYBER_SATED_TIME
	prey = null
	meals = 0
	next_hunt = 0

/datum/cyber_anomaly/proc/prey_holds()
	if (QDELETED(prey))
		return FALSE
	var/turf/T = get_turf(prey)
	if (!T || T.z != spot.z || get_dist(T, spot) > CYBER_HUNT_LOSE)
		return FALSE
	return !ishuman(prey) || meat_score(prey)

/datum/cyber_anomaly/proc/hunt()
	next_hunt = world.time + CYBER_HUNT_GAP
	if (ishuman(prey))
		return   // выбранного человека не меняет, иначе металась бы между двумя
	var/atom/movable/found
	var/best = -INFINITY
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H.z != spot.z || get_dist(H, spot) > CYBER_HUNT_HUMAN || is_sated(H))
			continue
		var/score = meat_score(H)
		if (!score)
			continue
		score -= get_dist(H, spot) / 2
		if (score > best)
			best = score
			found = H
	// начатое устройство доедает, ради человека бросает
	if (!found && prey)
		return
	if (!found)
		for (var/obj/O in range(CYBER_HUNT_MACHINE, spot))
			if (O.cyber_nest || !wants(O) || is_sated(O))
				continue
			var/score = rand(0, 3) - get_dist(O, spot)
			if (score > best)
				best = score
				found = O
	if (!found)
		return
	prey = found
	meals = 0
	var/mob/living/carbon/human/victim = found
	if (istype(victim))
		next_bite = max(next_bite, world.time + CYBER_HUNT_WARN)
		victim.cyber_twitch()

/// Ход сущности; зовётся из tick() раз в такт.
/datum/cyber_anomaly/proc/prowl(singleton/cyber_web/web)
	if (prey && !prey_holds())
		prey = null
		meals = 0
		next_hunt = 0
	if (world.time >= next_hunt)
		hunt()
	if (!prey)
		if (prob(65))
			wander(web)
		return
	// за человеком -- вдвое быстрее, но бегущего не догнать
	var/turf/start = spot
	for (var/i = 1 to (ishuman(prey) ? 2 : 1))
		if (get_dist(spot, prey) > 1 && !stalk(web))
			break
	if (spot != start)
		moved(web, start)
	if (ishuman(prey) && get_dist(spot, prey) <= 1 && world.time >= next_bite)
		next_bite = world.time + CYBER_BITE_GAP
		bite(prey)

/// Шаг к добыче. Упёрлась -- шаг вбок, упёрлась со всех сторон -- бросает её.
/datum/cyber_anomaly/proc/stalk(singleton/cyber_web/web)
	var/dir_to = get_dir(spot, get_turf(prey))
	var/list/tries = list(dir_to, turn(dir_to, 45), turn(dir_to, -45), turn(dir_to, 90), turn(dir_to, -90))
	for (var/d in tries)
		var/turf/N = get_step(spot, d)
		if (web.anomaly_turf_ok(N) && !web.guards[N])
			spot = N
			return TRUE
	leave_prey()
	return FALSE


// ---------------------------------------------------------------------------
// Укусы
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/proc/bite(mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, color, 2, 5)
	meals++
	if (H.body_ice_left() > 0)
		var/singleton/cyber_body_ice/shell = H.cyber_ice
		var/left = H.hit_body_ice(1)
		H.cyber_show_strike(shell, left)
	else
		var/list/parts = list()
		for (var/obj/item/organ/O in H.cyber_hardware())
			if (istype(O, /obj/item/organ/internal/heart) || istype(O, /obj/item/organ/internal/lungs) || istype(O, /obj/item/organ/internal/cell))
				continue
			if (!O.cyber_off())
				parts += O
		cyber_malfunction_fx(H, color, TRUE)
		H.cyber_show_intrusion(CYBER_BITE_GAP)
		gnaw(H, length(parts) ? pick(parts) : null)
		growth++
		if (QDELETED(H) || H.stat == DEAD)
			prey = null
			return
		if (meals >= CYBER_BITES_NEST && lay_nest(H))
			leave_prey()
			return
	if (meals >= CYBER_BITES_MAX)
		leave_prey()

/// Что сущность делает с открытым железом. part может быть null: остались только жизненно важные органы.
/datum/cyber_anomaly/proc/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	part?.cyber_shutdown(10 SECONDS)

/// Полтергейст: чужая рука роняет вещи, нога подламывается.
/datum/cyber_anomaly/polter/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	var/list/limbs = list()
	for (var/obj/item/organ/external/E in H.cyber_hardware())
		if (!E.cyber_off())
			limbs += E
	if (length(limbs))
		part = pick(limbs)
	part?.cyber_shutdown(10 SECONDS)
	H.make_jittery(60)

/// Пиявка: пьёт батарею или силы и крепнет.
/datum/cyber_anomaly/leech/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	var/obj/item/organ/internal/cell/C = H.internal_organs_by_name[BP_CELL]
	if (istype(C) && C.cell)
		C.cell.use(min(C.cell.charge, C.cell.maxcharge * 0.06))
	else
		H.adjust_nutrition(-25)
	H.adjust_stamina(-40)
	if (hp < max_hp * 1.5)
		hp += 2
		redraw()

/// Крикун: кричит через импланты хозяина.
/datum/cyber_anomaly/screamer/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	playsound(H, pick('sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/over_here1.ogg', 'sound/hallucinations/turn_around1.ogg'), 50, TRUE)
	H.adjustEarDamage(2, 4)
	H.eye_blurry = max(H.eye_blurry, 6)
	H.set_confused(4)

/// Червь: грызёт сам имплант, повреждения остаются.
/datum/cyber_anomaly/worm/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	if (!part)
		return
	if (isorgan(part))
		var/obj/item/organ/external/E = part
		E.take_external_damage(0, 6)
	else
		part.take_general_damage(4)
	if (!QDELETED(part) && part.owner == H && prob(50))
		part.cyber_shutdown(8 SECONDS)


// ---------------------------------------------------------------------------
// Гнездо
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/nests = list()

/// Сбой устроен; рядом с добычей сущность ещё и растёт.
/datum/cyber_anomaly/proc/fed()
	if (!prey || ishuman(prey) || get_dist(spot, prey) > 1)
		return
	growth++
	meals++
	if (growth >= (generation ? CYBER_GROWTH_SPAWN : CYBER_GROWTH_ADULT))
		// саму добычу червь мог только что погасить: годится любое живое устройство рядом
		var/list/hosts = list()
		for (var/obj/O in range(2, spot))
			if (!O.cyber_nest && wants(O))
				hosts += O
		if (length(hosts) && lay_nest((prey in hosts) ? prey : pick(hosts)))
			leave_prey()
			return
	if (meals >= CYBER_MEALS_MAX)
		leave_prey()

/datum/cyber_anomaly/proc/lay_nest(atom/movable/host)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (dead || broods <= 0 || host.cyber_nest || length(web.nests) >= CYBER_NEST_MAX || web.loose_anomalies() + length(web.nests) >= CYBER_SWARM_MAX)
		return FALSE
	if (growth < (generation ? CYBER_GROWTH_SPAWN : CYBER_GROWTH_ADULT))
		return FALSE
	broods--
	growth = 0
	new /datum/cyber_nest (host, src)
	return TRUE

/datum/cyber_nest
	var/atom/movable/host
	/// вид сущности, которая отсюда выйдет
	var/species
	var/name
	var/color
	var/generation = 1
	var/hatch_at = 0
	var/starving = 0
	var/obj/machinery/power/apc/apc

/datum/cyber_nest/New(atom/movable/new_host, datum/cyber_anomaly/parent)
	..()
	host = new_host
	host.cyber_nest = src
	species = parent.type
	name = parent.name
	color = parent.color
	generation = parent.generation + 1
	hatch_at = world.time + CYBER_NEST_TIME
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.nests += src
	mark_apc()
	cyber_malfunction_fx(host, color)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(get_turf(host), color, 4, 8)
		R.refresh_view(TRUE)
	cyber_log("A network entity ([name]) infected \the [host].", null, get_turf(host))
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_NEST_TICK)

/datum/cyber_nest/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.nests -= src
	if (host)
		host.cyber_nest = null
	host = null
	var/obj/machinery/power/apc/old = apc
	apc = null
	web.refresh_apc_button(old)
	return ..()

/// На APC отсека с гнездом тоже горит кнопка антивируса.
/datum/cyber_nest/proc/mark_apc()
	var/area/A = get_area(host)
	var/obj/machinery/power/apc/now = A ? A.apc : null
	if (now == apc)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/machinery/power/apc/old = apc
	apc = now
	web.refresh_apc_button(old)
	web.refresh_apc_button(apc)

/// Есть ли гнезду чем питаться.
/datum/cyber_nest/proc/host_alive()
	var/mob/living/carbon/human/H = host
	if (istype(H))
		return H.stat != DEAD && length(H.cyber_hardware())
	var/obj/machinery/power/apc/P = host
	if (istype(P))
		return P.operating && P.operable()
	var/obj/item/device/radio/intercom/I = host
	if (istype(I))
		return I.on
	var/obj/machinery/M = host
	return istype(M) && M.operable()

/datum/cyber_nest/proc/tick()
	if (QDELETED(src))
		return
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_NEST_TICK)   // первым: ошибка ниже не оставит вечное гнездо
	if (QDELETED(host) || !get_turf(host))
		qdel(src)
		return
	if (host_alive())
		starving = 0
	else if (ishuman(host) || ++starving >= CYBER_NEST_STARVE)
		cure()
		return
	mark_apc()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (world.time >= hatch_at && !starving && web.anomaly_turf_ok(get_turf(host)))
		hatch()
		return
	if (prob(60))
		cyber_malfunction_fx(host, color, prob(25))
	var/mob/living/carbon/human/H = host
	if (istype(H))
		H.cyber_show_intrusion(CYBER_NEST_TICK + 1 SECOND)

/datum/cyber_nest/proc/hatch()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(host)
	var/mob/living/carbon/human/H = host
	if (istype(H))
		H.adjustHalLoss(20)
		H.cyber_twitch()
	playsound(T, 'sound/effects/EMPulse.ogg', 30, TRUE)
	cyber_sparks(host, 4)
	var/atom/movable/old_host = host
	var/species_path = species
	var/gen = generation
	qdel(src)
	var/datum/cyber_anomaly/A = web.spawn_offspring(species_path, T, gen)
	if (A)
		A.sated["\ref[old_host]"] = world.time + CYBER_SATED_TIME

/// Гнездо уничтожено. source -- раннер, если это он.
/datum/cyber_nest/proc/cure(mob/observer/cyberspace/source)
	var/turf/T = get_turf(host)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(T, "#ffffff", 5, 7)
	if (source)
		source.console_print("[name] nest burned out of \the [host].", CYBER_COLOR_LINKED)
	qdel(src)

/singleton/cyber_web/proc/spawn_offspring(path, turf/at, gen)
	var/datum/cyber_anomaly/A = new path
	A.spot = at
	A.generation = gen
	A.broods = gen >= 2 ? 0 : 1
	A.hp = CYBER_SPAWN_HP
	A.max_hp = CYBER_SPAWN_HP
	A.expire = world.time + CYBER_SPAWN_LIFE
	A.next_fault = world.time + 5 SECONDS
	A.next_bite = world.time + 5 SECONDS
	A.next_report = world.time + 60 SECONDS
	anomalies += A
	var/area/AR = at.loc
	A.light_apc(AR.apc)
	for (var/mob/observer/cyberspace/R in runners)
		if (R.same_net(at))
			R.console_print("[A.name] has hatched near [cyber_area_name(at)].", A.color)
		if (R.z == at.z)
			R.cyber_ring(at, A.color, 7, 9)
			sound_to(R, sound(A.cry, volume = 25))
	refresh_around(at)
	return A

// ---------------------------------------------------------------------------
// Чем лечат
// ---------------------------------------------------------------------------
/singleton/cyber_web/apc_compromised(obj/machinery/power/apc/P)
	. = ..()
	if (.)
		return
	for (var/datum/cyber_nest/N in nests)
		if (P && N.apc == P)
			return TRUE

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_nest/N in nests.Copy())
		if (P.turfs[get_turf(N.host)])
			N.cure()

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	for (var/datum/cyber_nest/N in user.web.nests.Copy())
		var/turf/T = get_turf(N.host)
		if (T && T.z == user.z && get_dist(user, T) <= 10)
			N.cure(user)

/// Свежий лёд со стола выжигает гнездо.
/mob/living/carbon/human/set_body_ice(path)
	. = ..()
	if (path && cyber_nest)
		cyber_nest.cure()


// ---------------------------------------------------------------------------
// Как видно
// ---------------------------------------------------------------------------
/obj/examine(mob/user)
	. = ..()
	if (cyber_nest)
		to_chat(user, SPAN_DANGER("Coloured static crawls under its casing, as if something were growing in there."))

/mob/living/carbon/human/examine(mob/user, distance)
	. = ..()
	if (cyber_nest)
		to_chat(user, SPAN_DANGER("Something bright pulses under their skin, out of step with their heartbeat."))

/mob/observer/cyberspace
	var/list/shown_nests = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_nests)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_nest/N in web.nests)
		var/turf/T = get_turf(N.host)
		if (!T || T.z != z || !visible[T])
			continue
		var/key = "\ref[N]"
		keep[key] = TRUE
		if (shown_nests[key])
			continue
		var/image/I = cyber_follow(place(shown_nests, key, isturf(N.host.loc) ? N.host : T, "hacked", CYBER_LAYER_NODE + 0.2, N.color, 255), N.host)
		var/image/label = image(loc = I.loc)
		label.plane = CYBER_PLANE_TEXT
		label.color = N.color
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, N.name == "AUTORUN" ? "NEW FOLDER 2" : "PREINSTALLED", 30)
		I.overlays += label
		animate(I, transform = matrix(1.25, 0, 0, 0, 1.25, 0), time = 5, loop = -1, easing = SINE_EASING)
		animate(transform = matrix(0.9, 0, 0, 0, 0.9, 0), time = 5, easing = SINE_EASING)
	prune(shown_nests, keep)

/mob/observer/cyberspace/anomaly_bearings(reach)
	. = ..()
	for (var/datum/cyber_nest/N in web.nests)
		var/turf/T = get_turf(N.host)
		if (!T || (reach && (T.z != z || get_dist(src, T) > reach)))
			continue
		console_print("[N.name] NEST  \the [N.host]  [T.z == z ? "[cyber_bearing(src, T)]" : "another deck, [cyber_area_name(T)]"]", N.color)

#undef CYBER_WEAK_ICE
#undef CYBER_HUNT_HUMAN
#undef CYBER_HUNT_MACHINE
#undef CYBER_HUNT_LOSE
#undef CYBER_HUNT_GAP
#undef CYBER_HUNT_WARN
#undef CYBER_BITE_GAP
#undef CYBER_BITES_MAX
#undef CYBER_BITES_NEST
#undef CYBER_MEALS_MAX
#undef CYBER_SATED_TIME
#undef CYBER_GROWTH_ADULT
#undef CYBER_GROWTH_SPAWN
#undef CYBER_SWARM_MAX
#undef CYBER_NEST_MAX
#undef CYBER_NEST_TIME
#undef CYBER_NEST_TICK
#undef CYBER_NEST_STARVE
#undef CYBER_SPAWN_LIFE
#undef CYBER_SPAWN_HP


// ===========================================================================
// РАЗДЕЛ «overclock»
// ===========================================================================
// ---------------------------------------------------------------------------
// РАЗГОН. На столе реконфигурации с железа снимают ограничители: каждый орган даёт свой бонус.
// Цена общая и растёт с каждым разогнанным органом:
//   - льда на человеке больше нет, и поставить его нельзя, пока разогнан хоть один орган;
//   - тело хуже держит удары (+CYBER_OC_FRAGILE за орган, до CYBER_OC_FRAGILE_MAX);
//   - голод (у синтетиков -- расход батареи), редкие сбои: дрожь, рябь в глазах, износ органа;
//   - удалённое отключение разогнанного органа длится в полтора раза дольше.
// Новый профиль -- новый подтип /singleton/cyber_overclock.
// ---------------------------------------------------------------------------
#define CYBER_OC_FRAGILE       0.06
#define CYBER_OC_FRAGILE_MAX   0.3

/obj/item/organ
	var/singleton/cyber_overclock/cyber_oc
	/// заводские значения того, что поменял разгон
	var/list/cyber_stock

/mob/living/carbon/human
	/// разогнанные органы; null, если таких нет
	var/list/cyber_oc_parts

/singleton/cyber_overclock
	var/name
	var/desc

/singleton/cyber_overclock/proc/fits(obj/item/organ/O)
	return FALSE

/singleton/cyber_overclock/proc/enable(obj/item/organ/O)
	return

/singleton/cyber_overclock/proc/disable(obj/item/organ/O)
	return

/// Каждый такт Life() владельца, пока орган работает.
/singleton/cyber_overclock/proc/tick(obj/item/organ/O, mob/living/carbon/human/H)
	return

/obj/item/organ/proc/overclock_profile()
	if (!cyber_hackable())
		return null
	for (var/path in subtypesof(/singleton/cyber_overclock))
		var/singleton/cyber_overclock/P = GET_SINGLETON(path)
		if (P.fits(src))
			return P

/obj/item/organ/proc/set_overclock(on)
	if (on)
		var/singleton/cyber_overclock/P = overclock_profile()
		if (!P || cyber_oc || !owner)
			return FALSE
		cyber_oc = P
		cyber_stock = list()
		P.enable(src)
		LAZYADD(owner.cyber_oc_parts, src)
		owner.set_body_ice(null)
		return TRUE
	if (!cyber_oc)
		return FALSE
	cyber_oc.disable(src)
	cyber_oc = null
	cyber_stock = null
	if (owner)
		LAZYREMOVE(owner.cyber_oc_parts, src)
	return TRUE

/// Вынутый или оторванный орган теряет разгон.
/obj/item/organ/internal/removed(mob/living/user, drop_organ = 1, detach = 1)
	set_overclock(FALSE)
	return ..()

/// Сколько органов с этим профилем сейчас работает.
/mob/living/carbon/human/proc/oc_count(path)
	. = 0
	for (var/obj/item/organ/O in cyber_oc_parts)
		if (O.owner == src && O.cyber_oc && O.cyber_oc.type == path && !O.cyber_off() && O.is_usable())
			.++


// ---------------------------------------------------------------------------
// Профили
// ---------------------------------------------------------------------------
/singleton/cyber_overclock/muscles
	name = "Limiter removed"
	desc = "leaps have no cooldown and no wind-up"

/singleton/cyber_overclock/muscles/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/muscle)

/singleton/cyber_overclock/lungs
	name = "Forced exchange"
	desc = "stamina drains twice as slowly and returns twice as fast"

/singleton/cyber_overclock/lungs/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/lungs)

/singleton/cyber_overclock/heart
	name = "High-pressure pump"
	desc = "you move 10% faster and pain slows you down half as much"

/singleton/cyber_overclock/heart/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/heart)

/singleton/cyber_overclock/eyes
	name = "Open aperture"
	desc = "you see in the dark"

/singleton/cyber_overclock/eyes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/eyes)

/singleton/cyber_overclock/eyes/enable(obj/item/organ/internal/eyes/O)
	O.cyber_stock["range"] = O.darksight_range
	O.darksight_range = max(7, O.darksight_range)

/singleton/cyber_overclock/eyes/disable(obj/item/organ/internal/eyes/O)
	O.darksight_range = O.cyber_stock["range"]

/singleton/cyber_overclock/filter
	name = "Hard filtration"
	desc = "flushes toxins and radiation out of the body"

/singleton/cyber_overclock/filter/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/liver) || istype(O, /obj/item/organ/internal/kidneys)

/singleton/cyber_overclock/cell
	name = "Undervolted servos"
	desc = "the body draws half the power"

/singleton/cyber_overclock/cell/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/cell)

/singleton/cyber_overclock/cell/enable(obj/item/organ/internal/cell/O)
	O.cyber_stock["cost"] = O.servo_cost
	O.servo_cost *= 0.5

/singleton/cyber_overclock/cell/disable(obj/item/organ/internal/cell/O)
	O.servo_cost = O.cyber_stock["cost"]

/singleton/cyber_overclock/leg
	name = "Servo overdrive"
	desc = "every step takes 20% less time, running included; both legs add up"

/singleton/cyber_overclock/leg/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_LEG, BP_R_LEG))

/singleton/cyber_overclock/arm
	name = "Piston overdrive"
	desc = "your punches hit harder; both arms add up"

/singleton/cyber_overclock/arm/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_ARM, BP_R_ARM))

/singleton/cyber_overclock/deck
	name = "Bypassed thermal guard"
	desc = "the deck takes 40 more heat"

/singleton/cyber_overclock/deck/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/cyberdeck)

/singleton/cyber_overclock/deck/enable(obj/item/organ/internal/augment/active/cyberdeck/O)
	O.max_heat += 40

/singleton/cyber_overclock/deck/disable(obj/item/organ/internal/augment/active/cyberdeck/O)
	O.max_heat -= 40

/singleton/cyber_overclock/sandevistan
	name = "Cooling bypass"
	desc = "the implant recovers much faster"

/singleton/cyber_overclock/sandevistan/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/sandevistan)

/singleton/cyber_overclock/sandevistan/enable(obj/item/organ/internal/augment/active/sandevistan/O)
	O.cyber_stock["mult"] = O.aug_cooldown_multiplier
	O.aug_cooldown_multiplier *= 0.6

/singleton/cyber_overclock/sandevistan/disable(obj/item/organ/internal/augment/active/sandevistan/O)
	O.aug_cooldown_multiplier = O.cyber_stock["mult"]

/singleton/cyber_overclock/booster
	name = "Unfiltered signal"
	desc = "the skill bonus is one level higher"

/singleton/cyber_overclock/booster/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/reflex) || istype(O, /obj/item/organ/internal/augment/boost/shooting)

/singleton/cyber_overclock/booster/enable(obj/item/organ/internal/augment/boost/O)
	O.cyber_stock["buffs"] = O.buffs.Copy()
	var/list/better = list()
	for (var/skill in O.buffs)
		better[skill] = O.buffs[skill] + 1
	rebuff(O, better)

/singleton/cyber_overclock/booster/disable(obj/item/organ/internal/augment/boost/O)
	rebuff(O, O.cyber_stock["buffs"])

/// Снять бонус и выдать заново: штатный recalculate() считает потолок навыка вместе со старым
/// бонусом и урезает новый.
/singleton/cyber_overclock/booster/proc/rebuff(obj/item/organ/internal/augment/boost/O, list/buffs)
	if (O.owner)
		O.onRemove()
	O.active = FALSE
	O.buffs = buffs
	if (O.owner)
		O.onInstall()


/singleton/cyber_overclock/stomach
	name = "Forced digestion"
	desc = "whatever you swallow works twice as fast"

/singleton/cyber_overclock/stomach/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/stomach)

/singleton/cyber_overclock/cooling
	name = "Open coolant loop"
	desc = "the body heats up half as much"

/singleton/cyber_overclock/cooling/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/cooling_system)

/singleton/cyber_overclock/armor
	name = "Reactive mesh"
	desc = "blows, blades and bullets hurt 20% less"

/singleton/cyber_overclock/armor/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/armor)

/singleton/cyber_overclock/nerves
	name = "Bypassed fuse"
	desc = "numbness lasts twice as long"

/singleton/cyber_overclock/nerves/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/nerve_dampeners)

/singleton/cyber_overclock/hud
	name = "Forged credentials"
	desc = "the display works without the right ID"

/singleton/cyber_overclock/hud/fits(obj/item/organ/internal/augment/active/hud/O)
	return istype(O) && (O.hud_type in list(HUD_MEDICAL, HUD_SECURITY))

/// Живая ткань затягивается, пока выращиватель включён.
/singleton/cyber_overclock/leukocytes
	name = "Runaway culture"
	desc = "while it is on, wounds in living flesh slowly close"

/singleton/cyber_overclock/leukocytes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/leukocyte_breeder)

/singleton/cyber_overclock/leukocytes/tick(obj/item/organ/internal/augment/active/leukocyte_breeder/O, mob/living/carbon/human/H)
	if (O.active)
		H.heal_organ_damage(0.3, 0.3)

/singleton/cyber_overclock/air
	name = "Oxygen synthesis"
	desc = "the sac refills itself, even in vacuum"

/singleton/cyber_overclock/air/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/internal_air_system)

/singleton/cyber_overclock/air/tick(obj/item/organ/internal/augment/active/internal_air_system/O, mob/living/carbon/human/H)
	var/datum/gas_mixture/air = O.sac ? O.sac.air_contents : null
	if (air && H.species && H.species.breath_type && air.return_pressure() < 1013)
		air.adjust_gas(H.species.breath_type, STD_BREATH_VOLUME * air.volume / (R_IDEAL_GAS_EQUATION * T20C))

/singleton/cyber_overclock/nanites
	name = "Self-replication"
	desc = "the swarm regrows one charge a minute"

/singleton/cyber_overclock/nanites/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/nanounit)

/singleton/cyber_overclock/nanites/tick(obj/item/organ/internal/augment/active/nanounit/O, mob/living/carbon/human/H)
	if (!O.aura || O.charges >= initial(O.charges))
		O.cyber_stock["regrow"] = world.time + 1 MINUTE
	else if (world.time >= O.cyber_stock["regrow"])
		O.cyber_stock["regrow"] = world.time + 1 MINUTE
		O.charges++
		O.refresh_action_button()

/singleton/cyber_overclock/laser
	name = "Overcharged capacitor"
	desc = "the laser recharges twice as fast"

/singleton/cyber_overclock/laser/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/clicker/bale_eye)

/singleton/cyber_overclock/laser/enable(obj/item/organ/internal/augment/active/clicker/bale_eye/O)
	O.cyber_stock["time"] = O.recharge_time
	O.recharge_time = round(O.recharge_time * 0.5)

/singleton/cyber_overclock/laser/disable(obj/item/organ/internal/augment/active/clicker/bale_eye/O)
	O.recharge_time = O.cyber_stock["time"]

/singleton/cyber_overclock/battery
	name = "Trickle generator"
	desc = "slowly charges the battery of a synthetic body"

/singleton/cyber_overclock/battery/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/emergency_battery) && O.owner && O.owner.internal_organs_by_name[BP_CELL]

/singleton/cyber_overclock/battery/tick(obj/item/organ/O, mob/living/carbon/human/H)
	var/obj/item/organ/internal/cell/C = H.internal_organs_by_name[BP_CELL]
	if (istype(C) && C.cell)
		C.cell.give(0.4)

/singleton/cyber_overclock/recycler
	name = "Closed cycle"
	desc = "feeds you slowly out of your own waste"

/singleton/cyber_overclock/recycler/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/recycler_suite)

/singleton/cyber_overclock/recycler/tick(obj/item/organ/O, mob/living/carbon/human/H)
	if (H.nutrition < 350)
		H.adjust_nutrition(0.15)

// Выдвижное оружие: меняется сам предмет, прежние числа лежат в cyber_stock.
/singleton/cyber_overclock/blade
	name = "Resonant edge"
	desc = "the built-in weapon hits 35% harder"

/singleton/cyber_overclock/blade/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/material)

/singleton/cyber_overclock/blade/enable(obj/item/organ/internal/augment/active/item/O)
	O.cyber_stock["item"] = O.item
	O.cyber_stock["force"] = O.item.force
	O.item.force = round(O.item.force * 1.35)

/singleton/cyber_overclock/blade/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/I = O.cyber_stock["item"]
	if (!QDELETED(I))
		I.force = O.cyber_stock["force"]

/singleton/cyber_overclock/powerfist
	name = "Rapid valves"
	desc = "the gauntlet is ready for the next blow much sooner"

/singleton/cyber_overclock/powerfist/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/powerfist)

/singleton/cyber_overclock/powerfist/enable(obj/item/organ/internal/augment/active/item/O)
	O.cyber_stock["item"] = O.item
	O.cyber_stock["cooldown"] = O.item.attack_cooldown
	O.item.attack_cooldown *= 0.5

/singleton/cyber_overclock/powerfist/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/I = O.cyber_stock["item"]
	if (!QDELETED(I))
		I.attack_cooldown = O.cyber_stock["cooldown"]

/singleton/cyber_overclock/shotgun
	name = "Second chamber"
	desc = "the shotgun holds one more shell"

/singleton/cyber_overclock/shotgun/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/gun/projectile/shotgun/popout)

/singleton/cyber_overclock/shotgun/enable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/gun/projectile/shotgun/popout/G = O.item
	O.cyber_stock["item"] = G
	G.max_shells++

/singleton/cyber_overclock/shotgun/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/gun/projectile/shotgun/popout/G = O.cyber_stock["item"]
	if (!QDELETED(G))
		G.max_shells--


// ---------------------------------------------------------------------------
// Бонусы, которым нужен человек целиком
// ---------------------------------------------------------------------------
/singleton/maneuver/leap/perform(mob/living/user, atom/target, strength, reflexively = FALSE)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || !H.cyber_oc_parts || !H.oc_count(/singleton/cyber_overclock/muscles))
		return ..()
	// приготовление к прыжку живёт в общем синглтоне: убрать его только на время проверки нельзя
	// (внутри do_after могли бы оказаться чужие прыжки), поэтому прыгаем как по рефлексу
	if (H.throwing)
		return FALSE            // уже в воздухе
	H.last_special = 0
	. = ..(user, target, reflexively ? strength : strength / reflexive_modifier, TRUE)
	H.last_special = 0

/mob/living/carbon/human/adjust_stamina(amt)
	if (cyber_oc_parts && oc_count(/singleton/cyber_overclock/lungs))
		amt *= amt < 0 ? 0.5 : 2
	return ..(amt)

/mob/living/carbon/human/movement_delay(singleton/move_intent/using_intent = move_intent)
	. = ..()
	if (!cyber_oc_parts)
		return
	if (oc_count(/singleton/cyber_overclock/heart))
		. -= 0.5 * get_pain_slowdown()

// Скорость ног и сердца нельзя вычитать в movement_delay(): ядро не пускает задержку шага ниже 1,
// а бег и так даёт ровно 1 -- прибавка пропадала. Поэтому множитель стоит после этого порога.
/mob/living/carbon/human/proc/overclock_step()
	if (!cyber_oc_parts || lying || buckled)
		return 1
	. = 0.8 ** oc_count(/singleton/cyber_overclock/leg)
	if (oc_count(/singleton/cyber_overclock/heart))
		. *= 0.9

/datum/movement_handler/mob/delay/proc/overclocked(add_delay)
	var/mob/living/carbon/human/H = mob
	return istype(H) ? max(world.tick_lag, add_delay * H.overclock_step()) : add_delay

/datum/movement_handler/mob/delay/BeginStep(add_delay, is_diagonal)
	return ..(overclocked(add_delay), is_diagonal)

/datum/movement_handler/mob/delay/FinishStep(add_delay, extra_delay)
	return ..(overclocked(add_delay), extra_delay)

/datum/unarmed_attack/get_unarmed_damage(mob/living/carbon/human/user)
	. = ..()
	if (istype(user) && user.cyber_oc_parts && !istype(src, /datum/unarmed_attack/bite))
		. += 3 * user.oc_count(/singleton/cyber_overclock/arm)

/obj/item/organ/internal/stomach/metabolize()
	..()
	if (cyber_oc && !cyber_off())
		..()

/obj/item/organ/internal/cooling_system/get_tempgain()
	. = ..()
	if (cyber_oc && !cyber_off() && . > 0)
		. *= 0.5

/obj/item/organ/internal/augment/active/nerve_dampeners/activate()
	var/before = ticks_remaining
	. = ..()
	if (cyber_oc && !before)
		ticks_remaining *= 2

/obj/item/organ/internal/augment/active/hud/allowed(mob/M)
	return cyber_oc ? TRUE : ..()


// ---------------------------------------------------------------------------
// Расплата
// ---------------------------------------------------------------------------
/mob/living/carbon/human/apply_damage(damage = 0, damagetype = DAMAGE_BRUTE, def_zone, damage_flags = FLAGS_OFF, obj/used_weapon, armor_pen, silent = FALSE, obj/item/organ/external/given_organ)
	if (cyber_oc_parts && damage > 0 && (damagetype == DAMAGE_BRUTE || damagetype == DAMAGE_BURN))
		damage *= 1 + min(CYBER_OC_FRAGILE_MAX, CYBER_OC_FRAGILE * length(cyber_oc_parts))
		if (damagetype == DAMAGE_BRUTE && oc_count(/singleton/cyber_overclock/armor))
			damage *= 0.8
	. = ..(damage, damagetype, def_zone, damage_flags, used_weapon, armor_pen, silent, given_organ)
	if (cyber_stalled && damage > 0 && damagetype == DAMAGE_BRUTE && (def_zone == BP_HEAD || given_organ?.organ_tag == BP_HEAD))
		cyber_stalled.restart(TRUE)          // «decks»

/mob/living/carbon/human/Life()
	. = ..()
	if (cyber_oc_parts && !QDELETED(src) && stat != DEAD)
		overclock_strain()

/mob/living/carbon/human/proc/overclock_strain()
	for (var/obj/item/organ/O in cyber_oc_parts.Copy())
		if (QDELETED(O) || O.owner != src)
			LAZYREMOVE(cyber_oc_parts, O)
			if (!QDELETED(O))
				O.set_overclock(FALSE)
	var/load = length(cyber_oc_parts)
	if (!load)
		return
	for (var/obj/item/organ/O in cyber_oc_parts)
		if (!O.cyber_off() && O.is_usable())
			O.cyber_oc.tick(O, src)
	var/filters = oc_count(/singleton/cyber_overclock/filter)
	if (filters)
		adjustToxLoss(-0.4 * filters)
		if (radiation > 0)
			radiation = max(0, radiation - filters)
	if (isSynthetic())
		var/obj/item/organ/internal/cell/C = internal_organs_by_name[BP_CELL]
		if (istype(C))
			C.use(0.1 * load)
	else
		adjust_nutrition(-0.05 * load)
	if (!prob(load))
		return
	var/obj/item/organ/victim = pick(cyber_oc_parts)
	to_chat(src, SPAN_WARNING("Your overclocked [victim.name] stutters, and for a moment so do you."))
	make_jittery(20)
	eye_blurry = max(eye_blurry, 4)
	if (isorgan(victim))
		var/obj/item/organ/external/E = victim
		E.take_external_damage(0, 2)
	else
		victim.take_general_damage(1.5)

#undef CYBER_OC_FRAGILE
#undef CYBER_OC_FRAGILE_MAX


// ===========================================================================
// РАЗДЕЛ «reconfig_table»
// ===========================================================================
// ---------------------------------------------------------------------------
// СТОЛ НЕЙРОРЕКОНФИГУРАЦИИ (робототехник и биомеханик).
//  1. Пациент ложится на стол.
//  2. Специалист (SKILL_DEVICES не ниже TRAINED) щёлкает по столу датаджеком -- своим из
//     нейропорта или сервисным, который лежит у стола.
//  3. В окне: состояние имплантов и льда, запись льда с флешки, перезапуск.
//  4. Разгон открывается, только пока в столе стоит флешка с файлом точной настройки (.SVC, «flash»).
//     В игре его нет, выдаёт администрация. Вернуть заводской режим можно и без него.
// Когда столом управляет ИИ, у имплантов появляются свои настройки -- «ai_tuning».
// Протезы кистей и стоп стол не показывает, а импланты внутри них -- показывает.
// Железо, которое нельзя разогнать, стол не показывает, пока оно не выключено (тогда его надо запустить).
// Флешки вставляются в стол (щелчок флешкой), файлы .ICE при записи не расходуются.
// ---------------------------------------------------------------------------
#define CYBER_TABLE_DISKS   4
#define CYBER_TABLE_WRITE   (6 SECONDS)
#define CYBER_TABLE_TUNE    (8 SECONDS)
#define CYBER_TABLE_BOOT    (3 SECONDS)

/obj/item/cyber_datajack/service
	name = "service datajack"
	icon_state = "datajack_service"
	// не имплант: обычный кабель в кулаке
	item_state_slots = list(
		slot_l_hand_str = "datajack_service_l",
		slot_r_hand_str = "datajack_service_r")
	desc = "A workshop datajack on a long lead, for people who service implants without having any. It fits reconfiguration tables; with no neuroport behind it, it opens nothing else."

/obj/item/cyber_datajack/service/needs_neuroport()
	return FALSE

/obj/item/cyber_datajack/proc/needs_neuroport()
	return TRUE

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	var/obj/machinery/optable/cyber_reconfig/T = A
	if (istype(T))
		T.jack_in(src, user)
		return TRUE
	return ..()

/obj/item/stock_parts/circuitboard/optable/cyber_reconfig
	name = "circuit board (neural reconfiguration table)"
	build_path = /obj/machinery/optable/cyber_reconfig

/obj/machinery/optable/cyber_reconfig
	name = "neural reconfiguration table"
	desc = "An operating table rebuilt around a spinal bus. It reads whatever hardware is lying on it, writes ICE to it, and takes the limiters off."
	icon = 'mods/cyberdeck/icons/reconfig_table.dmi'
	machine_name = "neural reconfiguration table"
	machine_desc = "Services implants, prosthetics and synthetic bodies: diagnostics, implant ICE, overclocking. Operated with a datajack."
	/// вставленные флешки
	var/list/disks = list()
	var/busy = FALSE

/obj/machinery/optable/cyber_reconfig/Destroy()
	for (var/obj/item/D in disks)
		D.dropInto(loc)
	disks.Cut()
	return ..()

/// Все образы льда на вставленных флешках.
/obj/machinery/optable/cyber_reconfig/proc/ice_files()
	. = list()
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in disks)
		for (var/datum/computer_file/data/cyber_ice_file/F in D.stored_files)
			if (F.ice_type)
				. += F

/// Файл точной настройки открывает разгон.
/obj/machinery/optable/cyber_reconfig/proc/service_mode()
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in disks)
		for (var/datum/computer_file/data/cyber_service_key/F in D.stored_files)
			if (F.live)
				return TRUE
	return FALSE

/obj/machinery/optable/cyber_reconfig/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("[length(disks)] of [CYBER_TABLE_DISKS] disk slots are taken."))
	if (service_mode())
		to_chat(user, SPAN_WARNING("The lights are amber: the limiters can be taken off."))

/obj/machinery/optable/cyber_reconfig/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!istype(tool, /obj/item/stock_parts/computer/hard_drive/portable))
		return ..()
	if (length(disks) >= CYBER_TABLE_DISKS)
		to_chat(user, SPAN_WARNING("Every disk slot is taken."))
	else if (user.unEquip(tool, src))
		var/unlocked = service_mode()
		disks += tool
		to_chat(user, SPAN_NOTICE("You slide \the [tool] into \the [src]."))
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
		if (!unlocked && service_mode())
			visible_message(SPAN_WARNING("\The [src] clunks, and its lights go amber."))
			playsound(src, 'sound/machines/twobeep.ogg', 40, TRUE)
		SSnano.update_uis(src)
	return TRUE

/obj/machinery/optable/cyber_reconfig/proc/jack_in(obj/item/cyber_datajack/J, mob/living/carbon/human/H)
	if (!istype(H) || J.loc != H || J.session)
		return
	if (inoperable())
		to_chat(H, SPAN_WARNING("\The [src] has no power."))
		return
	if (J.plugged == src)
		ui_interact(H)
		return
	if (J.needs_neuroport() && !H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	if (!H.skill_check(SKILL_DEVICES, SKILL_TRAINED))
		to_chat(H, SPAN_WARNING("You plug in, and a wall of raw telemetry looks back. You have no idea what any of it means."))
		return
	H.visible_message(SPAN_NOTICE("[H] plugs a datajack into \the [src]."), SPAN_NOTICE("You plug the datajack into \the [src]."))
	if (!do_after(H, 1 SECOND, src) || QDELETED(J) || J.loc != H || J.session)
		return
	J.plugged = src
	J.plug_watch()
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	ui_interact(H)

/obj/machinery/optable/cyber_reconfig/proc/jack_of(mob/living/carbon/human/H)
	if (!istype(H) || H.incapacitated())
		return null
	for (var/obj/item/cyber_datajack/J in list(H.get_active_hand(), H.get_inactive_hand()))
		if (J.plugged == src && J.plug_holds())
			return J

/obj/machinery/optable/cyber_reconfig/proc/patient()
	return check_victim() ? victim : null

/// Железо пациента, которое видит стол. Скрытые от сканеров импланты он тоже не видит.
/obj/machinery/optable/cyber_reconfig/proc/patient_parts(mob/living/carbon/human/P)
	. = P.cyber_hardware()
	for (var/obj/item/organ/external/E in .)
		if (E.organ_tag in list(BP_L_HAND, BP_R_HAND, BP_L_FOOT, BP_R_FOOT))
			. -= E
	for (var/obj/item/organ/internal/augment/A in .)
		if (!(A.augment_flags & AUGMENT_SCANNABLE))
			. -= A

/// Экран и клавиатура столу не нужны, всё идёт через датаджек: без этого окно не открылось бы.
/obj/machinery/optable/cyber_reconfig/CanUseTopic(mob/user, datum/topic_state/state = GLOB.default_state)
	if (inoperable())
		return STATUS_CLOSE
	return state.can_use_topic(src, user)

/obj/machinery/optable/cyber_reconfig/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = list()
	data["remote"] = remote_ai(user) ? TRUE : FALSE
	data["jacked"] = (jack_of(user) || data["remote"]) ? TRUE : FALSE
	data["busy"] = busy
	var/unlocked = service_mode()
	data["tuning"] = unlocked
	var/list/slots = list()
	for (var/i = 1 to length(disks))
		var/obj/item/stock_parts/computer/hard_drive/portable/D = disks[i]
		slots += list(list("slot" = i, "name" = D.name))
	data["disks"] = slots
	var/list/images = list()
	for (var/datum/computer_file/data/cyber_ice_file/F in ice_files())
		var/singleton/cyber_body_ice/I = GET_SINGLETON(F.ice_type)
		images += list(list("uid" = F.uid, "name" = I.name, "layers" = I.layers, "desc" = I.desc))
	data["images"] = images
	var/mob/living/carbon/human/P = data["jacked"] ? patient() : null
	data["patient"] = P ? P.name : null
	if (P)
		var/list/rows = list()
		for (var/obj/item/organ/O in patient_parts(P))
			var/singleton/cyber_overclock/oc = O.cyber_oc || O.overclock_profile()
			var/singleton/cyber_tuning/tune = O.cyber_tune || O.tuning_profile()
			var/obj/item/organ/internal/augment/active/cyberdeck/D = O
			var/mark = istype(D) ? D.signature() : null
			var/foreign = P.cyber_foreign_code(O)
			if (!oc && !mark && !foreign && !O.cyber_off() && !O.cyber_tune && !(data["remote"] && tune))
				continue
			rows += list(list(
				"ref" = "\ref[O]",
				"name" = O.cyber_place(),
				"health" = O.cyber_integrity(),
				"off" = O.cyber_off(),
				"mark" = mark,
				"foreign" = foreign ? TRUE : FALSE,
				"oc" = O.cyber_oc ? TRUE : FALSE,
				"profile" = oc ? oc.name : null,
				"gain" = oc ? oc.desc : null,
				"tuned" = O.cyber_tune ? TRUE : FALSE,
				"tune" = tune ? tune.name : null,
				"tune_desc" = tune ? tune.desc : null
			))
		data["parts"] = rows
		data["tunes"] = length(P.cyber_tuned)
		data["load"] = length(P.cyber_oc_parts)
		data["ice"] = P.cyber_ice ? P.cyber_ice.name : null
		data["ice_max"] = P.cyber_ice ? P.cyber_ice.layers : 0
		data["ice_left"] = ceil(P.body_ice_left())

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_reconfig.tmpl", name, 860, 600, state = state)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/item/organ/proc/cyber_integrity()
	return max_damage ? clamp(round(100 * (1 - damage / max_damage)), 0, 100) : 100

/obj/item/organ/external/cyber_integrity()
	return max_damage ? clamp(round(100 * (1 - get_damage() / max_damage)), 0, 100) : 100

/obj/machinery/optable/cyber_reconfig/OnTopic(mob/user, list/href_list)
	if ((!jack_of(user) && !remote_ai(user)) || inoperable())
		return TOPIC_REFRESH
	var/act = href_list["act"]
	if (act == "eject")
		if (busy)
			return TOPIC_HANDLED
		var/obj/item/D = disk_in(href_list["slot"])
		if (D)
			disks -= D
			hand_out(D, user)
		return TOPIC_REFRESH
	if (busy)
		return TOPIC_HANDLED
	var/mob/living/carbon/human/P = patient()
	if (!P)
		return TOPIC_REFRESH
	switch (act)
		if ("write", "wipe")
			invoke_async(src, PROC_REF(service_ice), user, P, act == "write" ? image_by_uid(text2num(href_list["image"])) : null, act == "wipe")
		if ("overclock", "stock", "boot")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O && (service_mode() || act != "overclock"))
				invoke_async(src, PROC_REF(service_part), user, P, O, act)
		if ("purge")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O)
				invoke_async(src, PROC_REF(service_foreign), user, P, O)
		if ("tune", "untune")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O)
				invoke_async(src, PROC_REF(service_tuning), user, P, O, act == "tune")
	return TOPIC_REFRESH

/obj/machinery/optable/cyber_reconfig/proc/disk_in(slot)
	slot = text2num(slot)
	return (isnum(slot) && slot == round(slot) && slot >= 1 && slot <= length(disks)) ? disks[slot] : null

/obj/machinery/optable/cyber_reconfig/proc/image_by_uid(uid)
	for (var/datum/computer_file/F in ice_files())
		if (F.uid == uid)
			return F

/// ИИ флешку взять нечем: она выпадает рядом.
/obj/machinery/optable/cyber_reconfig/proc/hand_out(obj/item/I, mob/user)
	if (isliving(user))
		user.put_in_hands(I)
	else
		I.dropInto(loc)

/// Подождать, не выпуская кабель и пациента.
/obj/machinery/optable/cyber_reconfig/proc/work(mob/user, mob/living/carbon/human/P, time)
	busy = TRUE
	playsound(src, 'sound/machines/quiet_double_beep.ogg', 30, TRUE)
	var/mob/observer/cyberspace/ai/A = remote_ai(user)
	if (A)
		. = remote_work(A, P, time)
		busy = FALSE
		return
	. = do_after(user, time, src, DO_PUBLIC_UNIQUE)
	busy = FALSE
	return . && !QDELETED(src) && !inoperable() && jack_of(user) && patient() == P

/obj/machinery/optable/cyber_reconfig/proc/service_ice(mob/user, mob/living/carbon/human/P, datum/computer_file/data/cyber_ice_file/F, wipe)
	if (!F && !wipe)
		return
	var/singleton/cyber_body_ice/I = F ? GET_SINGLETON(F.ice_type) : null
	if (I && length(P.cyber_oc_parts))
		to_chat(user, SPAN_WARNING("ICE will not hold on overclocked hardware. Restore the limiters first."))
		return
	if (!work(user, P, CYBER_TABLE_WRITE) || (I && (length(P.cyber_oc_parts) || !(F in ice_files()))))
		return
	P.set_body_ice(I ? I.type : null)
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(P, I ? SPAN_NOTICE("A cold shell closes around your implants: [I.name].") : SPAN_WARNING("The cold shell around your implants melts away."))
	to_chat(user, SPAN_NOTICE(I ? "[I.name] written." : "ICE wiped."))
	SSnano.update_uis(src)

/obj/machinery/optable/cyber_reconfig/proc/service_part(mob/user, mob/living/carbon/human/P, obj/item/organ/O, act)
	if (!work(user, P, act == "boot" ? CYBER_TABLE_BOOT : CYBER_TABLE_TUNE) || QDELETED(O) || O.owner != P)
		return
	if (act == "overclock" && !service_mode())
		to_chat(user, SPAN_WARNING("The table has dropped out of service mode."))
		return
	switch (act)
		if ("boot")
			O.cyber_reboot(TRUE)
		if ("overclock")
			if (!O.set_overclock(TRUE))
				return
			cyber_sparks(src, 2)
			to_chat(P, SPAN_WARNING("Your [O.name] whines as its limiters come off: [O.cyber_oc.desc]. Whatever ICE you had is gone."))
			admin_attack_log(user, P, "Overclocked [O.name]", "Had [O.name] overclocked", "overclocked the [O.name] of")
		if ("stock")
			if (!O.set_overclock(FALSE))
				return
			to_chat(P, SPAN_NOTICE("Your [O.name] settles back to its factory rhythm."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)


// ---------------------------------------------------------------------------
// Расстановка: рядом с операционными столами робототехника и биомеханика. Карту не трогаем.
// ---------------------------------------------------------------------------
/hook/roundstart/proc/cyber_place_reconfig_tables()
	if (locate(/obj/machinery/optable/cyber_reconfig) in world)
		return TRUE
	// мастерская робототехника; кабинет биомеханика, а если там тесно -- его операционная
	cyber_place_reconfig_table(list("/area/assembly/robotics"))
	cyber_place_reconfig_table(list("/area/assembly/robotics/office", "/area/assembly/robotics/surgery"))
	return TRUE

/proc/cyber_place_reconfig_table(list/rooms)
	for (var/room in rooms)
		var/path = text2path(room)   // строкой: комнаты есть не на каждой карте
		if (!path)
			continue
		for (var/area/A in world)
			if (A.type != path)
				continue
			var/turf/best
			var/best_score = -INFINITY
			for (var/turf/T in A)
				if (!cyber_chair_spot_ok(T))
					continue
				// у стены или мебели, но не поперёк прохода и не у двери
				var/score = 0
				var/blocked = FALSE
				for (var/d in GLOB.alldirs)
					var/turf/N = get_step(T, d)
					if (!N)
						continue
					if (locate(/obj/machinery/door) in N)
						blocked = TRUE
						break
					if (d in GLOB.cardinal)
						score += N.density ? 3 : 0
						score += cyber_chair_spot_ok(N) ? 1 : 0
				if (!blocked && score > best_score && cyber_table_keeps_path(T))
					best = T
					best_score = score
			if (!best)
				continue
			var/obj/machinery/optable/cyber_reconfig/R = new (best)
			R.disks += new /obj/item/stock_parts/computer/hard_drive/portable/cyber/ice(R)
			new /obj/item/cyber_datajack/service(best)
			log_debug("Reconfiguration table placed at [best.x],[best.y],[best.z] ([A.name]).")
			return R
	log_debug("Reconfiguration table: no free spot in [jointext(rooms, ", ")].")

/// Стол не должен перекрыть проход: свободные соседи остаются связаны друг с другом в обход T.
/proc/cyber_table_keeps_path(turf/T)
	var/list/around = list()
	for (var/d in GLOB.cardinal)
		var/turf/N = get_step(T, d)
		if (cyber_chair_spot_ok(N))
			around += N
	if (!length(around))
		return FALSE              // к нему не подойти
	var/list/reach = list(around[1])
	for (var/i = 1; i <= length(reach); i++)
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(reach[i], d)
			if (N != T && !(N in reach) && get_dist(N, T) <= 2 && cyber_chair_spot_ok(N))
				reach += N
	for (var/turf/N in around)
		if (!(N in reach))
			return FALSE
	return TRUE

#undef CYBER_TABLE_DISKS
#undef CYBER_TABLE_WRITE
#undef CYBER_TABLE_TUNE
#undef CYBER_TABLE_BOOT


// ===========================================================================
// РАЗДЕЛ «sources»
// ===========================================================================
// ---------------------------------------------------------------------------
// ИСХОДНИКИ СКРИПТОВ -- единственная справка в моде. Команды консоли HELP нет: игрок узнаёт
// команды и повадки скриптов, читая их код (файлы на флешке; программа deckware;
// Shift-щелчок со скриптом в ладони). Код намекает, а не объясняет.
// ПРАВИЛО: у каждого нового скрипта должен быть свой source с его командой.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/source = "// source stripped"

/proc/cyber_listing(title, text, col)
	return "<div style='font-family: monospace; color: [col]; border-left: 2px solid [col]; padding-left: 6px; margin: 4px 0; white-space: pre-wrap;'><b>[title]</b><br>[replacetext(text, "\n", "<br>")]</div>"

/mob/observer/cyberspace/proc/read_script(singleton/cyber_script/S)
	to_chat(src, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))

/singleton/cyber_script/ping
	source = {"on "ping" or release(SELF):
  shout(whole room); echoes live 45s
  tty "scan" repeats what the deck still remembers
  loose paper on the wind? tty "grab"
// everyone hears the shout. everyone sees the echo"}

/singleton/cyber_script/proxy
	source = {"on "seed" NID or release(DEVICE):
  assert firewall(DEVICE) == down
  grow roots; console: 5 tiles. power node: the whole room
  then "connect" NID, "open" NID, "stop"
  "install botnet" NID: teach it to think for you. "botnet": roll call. it understands one more word after that. "mining" is a word
  no dive needed: "botctl" does it over the cable, or puts it on a flash for a friend to carry
// one copy, one seed. who takes and leaves is a leech. you seen them
// three impatient handshakes in a row are a knock with a boot"}

/singleton/cyber_script/breach
	source = {"on "crack" NID or release(DEVICE):
  find the one check that matters. jump over it. quiet
  no patience? somebody sells serials
  things that walk have no wall: "hijack" NID, "shell", "speak"
  the ones with a cockpit answer only inside your roots
// 7 bytes changed, two nights. if it shrug you off, again, not harder
// only consoles, handhelds and power nodes have a wall worth it"}

/singleton/cyber_script/tapeworm
	source = {"on "worm" n|s|e|w or release(DIRECTION):
  assert ICE is adjacent
  eat(one block); leash = 4 tiles; deck gets hot
  hole closes in 40s. the scar does not
// makes no sound. can be seen. hates antivirus
// five black rooms. inside: a heart. tty "access", then "run"
// tty "defuse" exists for a reason. watch your feet"}

/singleton/cyber_script/backdoor
	source = {"on "trainer" NID or release(DEVICE):
  assert DEVICE is already yours
  sew(); max 4, the oldest unravels
  in the flesh, within 9 tiles: "Trigger Backdoor". you are the rules
  implants(OPEN BODY): sew there too. let it choose the moment
  a door is also a file: deckware, key, somebody else's pocket
// +1 life +1 door +1 friend. ten seconds, then ash
// flesh holds three stitches"}

/singleton/cyber_script/tech/mend
	source = {"#pragma warden
on "mend" or release(SELF):
  regrow(ICE, 6 tiles); crush(whatever is chewing on it)
on release(PLACE):
  grow(ICE, PLACE); lives 60s, five at a time
// put it between you and the thing that spits"}

/singleton/cyber_script/tech/scrub
	source = {"#pragma warden
on "scrub" or release(SELF):
  wipe(foreign roots, seams, bots; 10 tiles); firewalls up"}

/singleton/cyber_script/tech/trace
	source = {"#pragma warden
on "trace" or release(RUNNER):
  follow the wire back to the meat; tell Security
  tty "netstat" keeps the address for 5 min"}

/singleton/cyber_script/tech/quarantine
	source = {"#pragma warden
on "quarantine" or release(ENTITY):
  cage(20s, 6 tiles); while caged: it bleeds twice
  again, while caged: fold(ENTITY) -> file
on release(RUNNER):
  wall_up(their way home, 90s)
// a file with teeth is still a file. somebody will open it"}

/singleton/cyber_script/sysop_lift
	source = {"#pragma sysop
on "uplift" or release(SELF):
  pad here, 2 min; tty "lift up|down""}

/singleton/cyber_script/ice_image/black
	source = {"// not for the deck. for the meat
target: implants(WEARER), 4 layers
on touch(INTRUDER):
  burn(deck); burn(whoever is holding it)
build: a disk. write it on the table that reads spines, as often as you like
// will not stay on hardware that runs hot"}

/singleton/cyber_script/ice_image/military
	source = {"#pragma fleet
target: implants(WEARER), 6 layers
on touch(INTRUDER):
  burn(deck); burn(whoever is holding it)
  every 30s: release(hunter, scent = INTRUDER)
build: a disk. write it on the table that reads spines
// found aboard. nobody signed for it"}


// ===========================================================================
// РАЗДЕЛ «countersec»
// ===========================================================================
// ---------------------------------------------------------------------------
// СКРИПТ ПРОТИВ ОХРАНЫ БАЗ ДАННЫХ. Добывается только сборкой из схематики.
//
//  TURNCOAT -- бросить в стража, охотника или трассировщика: CYBER_TURN_TIME он рубит
//    остальных за раннера. Потом приходит в себя и идёт за раннером.
//    Промах тратит нагрев. Больше одного предателя не бывает.
// ---------------------------------------------------------------------------
#define CYBER_TURN_TIME      (20 SECONDS)
#define CYBER_TURN_RANGE     8
#define CYBER_TURN_GAP       (2 SECONDS)     // передышка предателя между ударами
#define CYBER_TURN_LEASH     2
#define CYBER_TURN_GRUDGE    (30 SECONDS)    // сколько он ещё охотится, очнувшись
#define CYBER_TURN_COLOR     "#86dc7c"

// ---------------------------------------------------------------------------
// TURNCOAT
// ---------------------------------------------------------------------------
/singleton/cyber_script/turncoat
	name = "PEREKUP"
	desc = "Rewrites the loyalty of one sentry, hunter or tracer. For twenty seconds it cuts down the others for you. Then it remembers who did this to it."
	heat = 22
	cooldown = 60 SECONDS
	command = "turncoat"
	usage = "perekup"
	hand = "hand_turncoat"
	hand_color = CYBER_TURN_COLOR
	aim = "any"
	schematic_weight = 5
	schematic_power = 50
	source = {"on "perekup" or release(HUNTER):
  offer(HUNTER, more); works for you 20s
  it will hunt its own pack
  miss: the heat stays, the hunter too
// everybody have a price. after, it remember the face. no refund"}

/singleton/cyber_script/turncoat/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/any = FALSE
	for (var/datum/cyber_entity/sentry/S in user.sentries)
		if (S.finished)
			continue
		if (S.freed)
			continue
		if (S.turned_until)
			return "One traitor at a time."
		any = TRUE
	return any ? null : "Nobody is hunting you."

/// target -- тайл, куда попал бросок; без него (из консоли) -- ближайший страж.
/singleton/cyber_script/turncoat/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : CYBER_TURN_RANGE)
	if (S)
		turn_it(S)
	else
		user.console_error("PEREKUP: missed.")

/singleton/cyber_script/turncoat/proc/turn_it(datum/cyber_entity/sentry/S)
	S.turn_coat()

/singleton/cyber_script/turncoat/cast(mob/observer/cyberspace/user, turf/T, charged)
	var/hit = user.sentry_near(T, 1)
	return user.run_script(src, T) && hit

/// Ближайший живой страж не дальше range от тайла.
/mob/observer/cyberspace/proc/sentry_near(turf/T, range)
	var/best = range + 1
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (S.finished || S.turned_until || !S.spot || S.spot.z != T.z)
			continue
		var/d = get_dist(T, S.spot)
		if (d < best)
			best = d
			. = S

/datum/cyber_entity/sentry
	/// до какого времени страж на стороне раннера; 0 -- враг
	var/turned_until = 0
	var/next_blow = 0
	/// отпущен насовсем: раннер ему больше не интересен
	var/freed = FALSE
	var/old_color

/datum/cyber_entity/sentry/proc/turn_coat()
	turned_until = world.time + CYBER_TURN_TIME
	expire = max(expire, turned_until + CYBER_TURN_GRUDGE)
	old_color = body.color
	animate(body, color = CYBER_TURN_COLOR, time = 3, flags = ANIMATION_PARALLEL)
	runner.cyber_ring(spot, CYBER_TURN_COLOR, 3, 6)
	runner.data_stream_fx(spot, CYBER_TURN_COLOR, 6)
	sound_to(runner, sound('sound/machines/synth_yes.ogg', volume = 30))
	runner.console_print("PEREKUP: it is yours for [CYBER_TURN_TIME / 10]s.", CYBER_TURN_COLOR)

/datum/cyber_entity/sentry/proc/come_to()
	turned_until = 0
	animate(body, color = old_color, time = 2, flags = ANIMATION_PARALLEL)
	runner.cyber_ring(spot, CYBER_COLOR_BREACHED, 4, 6)
	sound_to(runner, sound('sound/machines/warning-buzzer.ogg', volume = 30))
	runner.console_error("PEREKUP: it remembers you.")

/datum/cyber_entity/sentry/tick()
	if (freed)
		wander()
		return
	if (!turned_until || finished || !runner || !runner.client || runner.leaving || runner.web_suspended || runner.z != spot.z)
		return ..()
	if (world.time > turned_until)
		come_to()
		return
	var/datum/cyber_entity/sentry/prey
	var/best = INFINITY
	for (var/datum/cyber_entity/sentry/S in runner.sentries)
		if (S == src || S.finished || !S.spot || S.spot.z != spot.z)
			continue
		var/d = get_dist(spot, S.spot)
		if (d < best)
			best = d
			prey = S
	if (!prey)
		if (get_dist(spot, runner) > CYBER_TURN_LEASH)
			walk_to_turf(get_turf(runner))
		return
	if (best > 1)
		walk_to_turf(prey.spot)
		return
	if (world.time < next_blow)
		return
	next_blow = world.time + CYBER_TURN_GAP
	runner.cyber_ring(prey.spot, CYBER_TURN_COLOR, 2, 4)
	sound_to(runner, sound('sound/effects/bsd_zap_2.ogg', volume = 30))
	prey.take(6)


#undef CYBER_TURN_TIME
#undef CYBER_TURN_RANGE
#undef CYBER_TURN_GAP
#undef CYBER_TURN_LEASH
#undef CYBER_TURN_GRUDGE
#undef CYBER_TURN_COLOR


// ===========================================================================
// РАЗДЕЛ «admin_deck»
// ===========================================================================
// ---------------------------------------------------------------------------
// АДМИНСКАЯ ДЕКА: не ломается, практически не греется, держит сколько угодно файлов и
// бэкдоров и сама набирает ВСЕ скрипты мода -- новый подтип /singleton/cyber_script с
// командой попадёт в неё без правок здесь. Скрипты сисопа ей подчиняются.
// В игре не встречается: только спавн.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/admin
	name = "prototype cyberdeck ZERO"
	desc = "No maker's mark, no serial number, no seams. Whatever it is, it does not get warm."
	augment_flags = AUGMENT_MECHANICAL | AUGMENT_BIOLOGICAL | AUGMENT_CRYSTALINE
	icon_state = "deck_zero"
	origin_tech = null
	unacidable = TRUE
	max_heat = 999999
	hack_power = 100
	loot_max = 999
	backdoor_max = 999

/obj/item/organ/internal/augment/active/cyberdeck/admin/Initialize()
	default_scripts = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.command && !S.stock_max)   // без команды -- заготовка вроде /tech; код лежит отдельно («payloads»)
			default_scripts += S.type
	script_bays = length(default_scripts)
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/admin/take_internal_damage(amount, silent = 0)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/bruise()
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/die()
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/is_broken()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/admin/emp_act(severity)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/ex_act(severity)
	return

/obj/item/organ/internal/augment/active/cyberdeck/admin/fire_act(datum/gas_mixture/air, exposed_temperature, exposed_volume)
	return

/// Скрипт пишется на флешку копией: из деки он не пропадает.
/obj/item/organ/internal/augment/active/cyberdeck/admin/drop_script(slot)
	return

/obj/item/device/augment_implanter/cyberdeck_admin
	name = "augment implanter (ZERO)"
	augment = /obj/item/organ/internal/augment/active/cyberdeck/admin
	instant = TRUE

/mob/observer/cyberspace/proc/has_admin_deck()
	return istype(deck, /obj/item/organ/internal/augment/active/cyberdeck/admin)

/// Слушаются ли раннера скрипты сисопа.
/mob/observer/cyberspace/proc/sysop_rights()
	return sysop || has_admin_deck()


// ===========================================================================
// РАЗДЕЛ «perception»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВОСПРИЯТИЕ. Сеть не рисуют для человека: мозг кое-как собирает картинку из сырых данных.
//  РЫБИЙ ГЛАЗ. Карта искажения лежит на своей плоскости и правит разом всю сцену раннера
//    (HUD и ЭЛТ-слой не трогает). Гнёт только края экрана: до CYBER_LENS_FLAT всё стоит ровно там,
//    где его ловит мышь. У края щелчки и броски пересчитываются по той же формуле: lens_to_web(),
//    обратная -- web_to_lens().
//  ПРИЛИПАНИЕ. Щелчок мимо узла, но у самой его кромки, достаётся узлу: snap_turf().
//  ПЕРЕГРУЗКА (strain, 0..1). Растёт от нагрева, заметности и близости охотников и сбросов:
//    линза чуть выпячивается, появляется шум, подписи сбоят, дека пищит.
//  ДАМПЫ. Рядом проступают куски чужой памяти -- иногда о самом раннере.
// Формула: точка экрана r показывает точку сцены r * (1 - S * bend(|r|)); середина края = 1, угол = 1.41.
// ---------------------------------------------------------------------------
#define CYBER_LENS_TARGET  "*cyber_lens"
#define CYBER_LENS_FILTER  "cyber_lens"
#define CYBER_LENS_CORNER  1.4142
#define CYBER_SNAP_EDGE    7        // пикселей от центра тайла: дальше щелчок уже может достаться соседу
#define CYBER_LENS_COVER   1.2      // карта с запасом: клиент показывает неполные тайлы по краям

/atom/movable/renderer/cyber_lens
	name = "Cyberspace Lens"
	group = RENDER_GROUP_NONE
	plane = CYBER_PLANE_LENS
	render_target_name = CYBER_LENS_TARGET
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/// Насколько линза гнёт точку: 0 в рабочей области, плавно до 1 в углу экрана.
/proc/cyber_lens_bend(u, v)
	var/t = clamp((sqrt(u * u + v * v) - CYBER_LENS_FLAT) / (CYBER_LENS_CORNER - CYBER_LENS_FLAT), 0, 1)
	return t * t * (3 - 2 * t)

/// Карта искажения для экрана w x h: красный -- сдвиг по x, зелёный -- по y, 128 -- на месте.
/proc/cyber_lens_icon(w, h)
	var/static/list/cache = list()
	var/key = "[w]x[h]"
	if (!cache[key])
		var/icon/I = cyber_blank_icon(64)
		for (var/x = 1 to 64)
			for (var/y = 1 to 64)
				var/u = (x - 32.5) / 32 * CYBER_LENS_COVER
				var/v = (y - 32.5) / 32 * CYBER_LENS_COVER
				var/k = 127 * cyber_lens_bend(u, v)
				I.DrawBox(rgb(clamp(round(128 - u * k, 1), 0, 255), clamp(round(128 + v * k * h / w, 1), 0, 255), 128), x, y)
		cache[key] = I
	return cache[key]

/obj/screen/cyber_crt/lens
	screen_loc = "CENTER"
	plane = CYBER_PLANE_LENS
	layer = 1

/obj/screen/cyber_crt/lens/fit(client/C)
	if (!..())
		return FALSE
	var/list/vs = cyber_view_size(C)
	icon = cyber_lens_icon(vs[1], vs[2])
	transform = matrix(vs[1] * CYBER_LENS_COVER / 2, 0, -16, 0, vs[2] * CYBER_LENS_COVER / 2, -16)
	return TRUE

/// Шум перегруженного мозга.
/obj/screen/cyber_crt/strain
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	blend_mode = BLEND_ADD
	alpha = 0

/obj/screen/cyber_crt/strain/Initialize()
	. = ..()
	icon = cyber_static_icon()
	icon_state = "static"


/mob/observer/cyberspace
	var/strain = 0
	/// во сколько раз линза сейчас сильнее обычного
	var/lens_gain = 1
	var/lens_on = FALSE
	var/obj/screen/cyber_crt/lens/hud_lens
	var/obj/screen/cyber_crt/strain/hud_strain
	var/strain_alpha = 0
	var/next_beat = 0

/mob/observer/cyberspace/proc/lens_base()
	return CYBER_LENS * cyber_view_size(client)[1] * world.icon_size / 2

/mob/observer/cyberspace/proc/add_lens()
	if (!client || hud_strain)
		return
	hud_strain = new
	client.screen += hud_strain
	strain_alpha = 0
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	if (!CYBER_LENS || !scene)
		return
	AddRenderer(/atom/movable/renderer/cyber_lens)
	hud_lens = new
	hud_lens.fit(client)
	client.screen += hud_lens
	lens_gain = 1
	scene.filters += filter(name = CYBER_LENS_FILTER, type = "displace", render_source = CYBER_LENS_TARGET, size = lens_base())
	lens_on = TRUE

/mob/observer/cyberspace/proc/remove_lens()
	if (client)
		client.screen -= hud_strain
		client.screen -= hud_lens
	if (lens_on && client && length(path_renderer_map))
		var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
		if (scene)
			scene.filters -= CYBER_LENS_FILTER
		RemoveRenderer(/atom/movable/renderer/cyber_lens)
	lens_on = FALSE
	QDEL_NULL(hud_strain)
	QDEL_NULL(hud_lens)

/// Удар по глазам: линзу выпучивает в power раз, и она с дрожью возвращается.
/mob/observer/cyberspace/proc/lens_kick(power = 1.6, time = 6)
	if (!lens_on)
		return
	var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
	var/flt = scene?.filters[CYBER_LENS_FILTER]
	if (!flt)
		return
	var/base = lens_base()
	power = 1 + (power - 1) * 2        // гнутся только края: чтобы удар было видно, он сильнее
	animate(flt, size = base * lens_gain * power, time = 1)
	animate(size = base * lens_gain * 0.5, time = 2)
	animate(size = base * lens_gain * (1 + (power - 1) / 2), time = 2)
	animate(size = base * lens_gain, time = time, easing = SINE_EASING)

/mob/observer/cyberspace/refresh_style()
	. = ..()
	if (lens_on && hud_lens?.fit(client))
		var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
		var/flt = scene?.filters[CYBER_LENS_FILTER]
		if (flt)
			animate(flt, size = lens_base() * lens_gain, time = 0)


// ---------------------------------------------------------------------------
// Экран <-> сцена. Смещения -- в пикселях от центра экрана
// ---------------------------------------------------------------------------
/// Доля, на которую линза стягивает точку экрана к центру.
/mob/observer/cyberspace/proc/lens_factor(px, py)
	var/list/vs = cyber_view_size(client)
	return 1 - CYBER_LENS * lens_gain * cyber_lens_bend(px / (vs[1] * 16), py / (vs[2] * 16))

/// Что нарисовано под точкой экрана.
/mob/observer/cyberspace/proc/lens_to_web(px, py)
	if (!lens_on)
		return list(px, py)
	var/k = lens_factor(px, py)
	return list(round(px * k, 1), round(py * k, 1))

/// Где на экране видна точка сцены.
/mob/observer/cyberspace/proc/web_to_lens(px, py)
	if (!lens_on)
		return list(px, py)
	var/ox = px
	var/oy = py
	for (var/i = 1 to 12)
		var/k = max(0.3, lens_factor(ox, oy))
		ox = (ox + px / k) / 2
		oy = (oy + py / k) / 2
	return list(round(ox, 1), round(oy, 1))

/// Есть ли на тайле что нажать.
/mob/observer/cyberspace/proc/tile_busy(turf/T)
	return T == loc || length(tile_targets(T)) || web.defense_at(T) || web.vault_near(T, 1)

/// Тайл под курсором. На нём пусто, а курсор у самой кромки соседа с узлом -- значит, целились в узел.
/mob/observer/cyberspace/proc/snap_turf(list/off)
	var/turf/T = offset_turf(off)
	if (!T || tile_busy(T))
		return T
	var/fx = off[1] - round(off[1], 32)
	var/fy = off[2] - round(off[2], 32)
	var/turf/side = abs(fx) >= CYBER_SNAP_EDGE ? get_step(T, fx > 0 ? EAST : WEST) : null
	var/turf/above = abs(fy) >= CYBER_SNAP_EDGE ? get_step(T, fy > 0 ? NORTH : SOUTH) : null
	for (var/turf/N in (abs(fx) >= abs(fy) ? list(side, above) : list(above, side)))
		if (node_at(N) || aug_at(N))
			return N
	return T

/// Настоящая цель курсора. Кнопки HUD линза не искажает, они остаются собой.
/mob/observer/cyberspace/proc/lens_target(atom/object, params)
	if (leaving || web_suspended || !object || (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher)))
		return object
	var/list/off = cursor_offset(params)
	return off ? snap_turf(off) : object

/// Те же параметры щелчка, но пиксель внутри тайла -- настоящий.
/mob/observer/cyberspace/proc/lens_params(params)
	var/list/off = cursor_offset(params)
	if (!off)
		return params
	var/list/mods = params2list(params)
	mods["icon-x"] = "[(off[1] + 16 + 32 * 64) % 32 + 1]"
	mods["icon-y"] = "[(off[2] + 16 + 32 * 64) % 32 + 1]"
	return list2params(mods)

/client/Click(object, location, control, params)
	var/mob/observer/cyberspace/C = mob
	if (istype(C) && !C.web_suspended)
		var/turf/T = C.lens_target(object, params)
		if (istype(T))
			return ..(T, T, control, C.lens_params(params))
	return ..()

// Лепестки лежат на HUD, а их предмет -- под линзой: держим их там, где предмет виден.
/mob/observer/cyberspace/proc/petals_follow_lens()
	if (!petal_holder || !petal_anchor)
		return
	var/turf/T = get_turf(petal_anchor)
	if (!T)
		return
	var/dx = (T.x - x) * 32
	var/dy = (T.y - y) * 32
	var/list/seen = web_to_lens(dx, dy)
	petal_holder.pixel_x = seen[1] - dx
	petal_holder.pixel_y = seen[2] - dy

/mob/observer/cyberspace/begin_petals(atom/at)
	. = ..()
	petals_follow_lens()

/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	petals_follow_lens()


// ---------------------------------------------------------------------------
// Перегрузка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/strain_target()
	. = max(heat_ratio() * 0.5, notice / 100 * 0.7)
	if (web.purge_threat(src))
		. = max(., 0.9)
	if (session_end - world.time < 1 MINUTES)
		. = max(., 0.7)
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (!S.finished && !S.turned_until && S.spot && S.spot.z == z)
			. = max(., 0.95 - 0.07 * get_dist(src, S.spot))

/mob/observer/cyberspace/proc/strain_tick()
	strain += (strain_target() - strain) * 0.3
	if (lens_on)
		var/gain = 1 + round(strain * 0.15, 0.05)
		if (gain != lens_gain)
			lens_gain = gain
			var/atom/movable/renderer/scene = GetRenderer(/atom/movable/renderer/scene_group)
			var/flt = scene?.filters[CYBER_LENS_FILTER]
			if (flt)
				animate(flt, size = lens_base() * gain, time = 4)
		petals_follow_lens()
	var/a = round(3 + 24 * strain * strain, 3)
	if (hud_strain && a != strain_alpha)
		strain_alpha = a
		animate(hud_strain, alpha = a, color = BlendRGB("#7aa6c0", CYBER_COLOR_PURGE, strain * 0.6), time = 5)
	if (strain > 0.55 && world.time >= next_beat)   // дека предупреждает писком, чем хуже, тем чаще
		next_beat = world.time + round(45 - 25 * strain)
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = round(25 * strain)))
	if (strain > 0.8 && prob(2))   // мозг на миг теряет картинку
		lens_kick(1.3, 8)
		command_flash()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended)
		strain_tick()

/// Перегруженный глаз читает не то, что написано. Следующее обновление вернёт настоящее.
/mob/observer/cyberspace/place_label(key, obj/at, text, col, alpha_val)
	if (strain > 0.7 && prob(3))
		text = copytext(uppertext(md5("[text][world.time]")), 1, length(text) + 1)
	return ..(key, at, text, col, alpha_val)


// ---------------------------------------------------------------------------
// Дамп: блок сырой памяти
// ---------------------------------------------------------------------------
/// Строка о самом раннере: Сеть читает его так же, как он её.
/mob/observer/cyberspace/proc/dump_line()
	var/mob/living/carbon/human/H = body
	if (!istype(H))
		return "PID ???? NO PARENT"
	switch (rand(1, 7))
		if (1)
			return "SUBJ [uppertext(H.real_name)]"
		if (2)
			return "TYPE external"
		if (3)
			return "AGE [H.age] // UNVERIFIED"
		if (4)
			return "LOC [uppertext(cyber_area_name(H))]"
		if (5)
			return "DMG [round(H.getBruteLoss() + H.getFireLoss())] NEURO [round(H.getBrainLoss())]"
		if (6)
			return "ACCESS none"
	return "ACTION under review"

/mob/observer/cyberspace/proc/ambient_dump(turf/T)
	var/list/lines = list()
	for (var/i = 1 to rand(5, 9))
		var/hex = uppertext(md5("[rand()][i]"))
		var/line = ""
		for (var/k = 0 to rand(2, 6))
			line += "[copytext(hex, k * 2 + 1, k * 2 + 3)] "
		lines += line
	if (prob(30))
		lines[rand(1, length(lines))] = "<span style='color: #f6ecd6'>[dump_line()]</span>"
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 192
	I.maptext_height = 96
	I.maptext_x = rand(-60, 0)
	I.maptext = cyber_mt(jointext(lines, "<br>"), "#5f98a4", 6)
	I.alpha = 0
	client.images += I
	animate(I, alpha = 170, time = 1)
	animate(alpha = 60, pixel_x = rand(-5, 5), time = 1)
	animate(alpha = 150, pixel_x = 0, time = 1)
	animate(time = 11)
	animate(alpha = 0, pixel_x = rand(-24, 24), time = 4, easing = QUAD_EASING | EASE_IN)
	return list(I)

#undef CYBER_LENS_TARGET
#undef CYBER_LENS_FILTER
#undef CYBER_LENS_CORNER
#undef CYBER_SNAP_EDGE
#undef CYBER_LENS_COVER


// ===========================================================================
// РАЗДЕЛ «immune»
// ===========================================================================
// ---------------------------------------------------------------------------
// ИММУНИТЕТ СЕТИ. Раннер здесь -- инородное тело, и убить его может любая защитная программа,
// а не только антивирус.
//  * Все удары идут через defense_burn(): лёд, файрволы, мины, приманки, стражи, охотники,
//    демоны. Удар греет и ломает деку и отдаётся болью в теле. Дека раскалилась до предела
//    от удара -- раннера ЛИКВИДИРУЮТ (принудительный разрыв).
//  * Лёд жжётся: прикосновение к обычному выдаёт, к укреплённому греет, чёрный и военный калечат.
//  * ЗАМЕТНОСТЬ (notice, 0..100) копится от шума и медленно спадает:
//      30 -- обход WATCHDOG: по экрану идёт луч, пока он идёт, двигаться нельзя;
//      60 -- из льда выходит демон Сети, с 80 их двое;
//     100 -- сегмент вокруг раннера изолируют и чистят: восемь секунд, чтобы уйти.
// Своих (сисоп, админская дека) обход, демоны и лёд не трогают.
// ---------------------------------------------------------------------------
#define CYBER_NOTICE_FADE     0.25           // за CYBER_TICK, пока никто не гонится
#define CYBER_NOTICE_SWEEP    30
#define CYBER_NOTICE_DAEMON   60
#define CYBER_NOTICE_PACK     80
#define CYBER_SWEEP_MIN       (40 SECONDS)
#define CYBER_SWEEP_MAX       (70 SECONDS)
#define CYBER_SWEEP_WARNING   (1.5 SECONDS)
#define CYBER_SWEEP_TIME      (3 SECONDS)
#define CYBER_DAEMON_GAP      (45 SECONDS)
#define CYBER_KILL_RADIUS     4
#define CYBER_ICE_TOUCH_GAP   (1 SECOND)

/mob/observer/cyberspace
	/// насколько раннер заметен защите Сети, 0..100
	var/notice = 0
	var/next_sweep = 0
	var/sweep_from = 0
	var/sweep_until = 0
	var/next_daemon = 0
	var/next_ice_touch = 0

/// Сеть считает раннера своим.
/mob/observer/cyberspace/proc/network_friend()
	return sysop_rights() && (!web.wild_z["[z]"] || has_admin_deck())

/mob/observer/cyberspace/proc/expose(amount)
	if (leaving || network_friend())
		return
	if (amount > 0 && deck)
		amount *= deck.noise
	notice = clamp(notice + amount, 0, 100)

/mob/observer/cyberspace/proc/lose_notice(amount)
	notice = max(0, notice - amount)
	sweep_from = 0
	sweep_until = 0

/// Удар защитной программы. После него раннера может уже не быть: вызывать последним.
/mob/observer/cyberspace/proc/defense_burn(heat, damage, source, exposure = 0)
	if (leaving || QDELETED(src))
		return
	expose(exposure)
	if (!deck)
		return
	if (ice_soak(heat, source))             // «body_ice»
		lens_kick(1.3, 4)
		return
	deck.add_heat(heat)
	deck.take_internal_damage(damage)
	lens_kick(1.7, 6)
	cyber_shake(3, 5)
	if (istype(body))
		body.adjustHalLoss(round(heat * 0.4))
	deck.hit_taken(src)
	if (deck.heat >= deck.max_heat && !deck.overheat_saved(src, source))
		cyber_title("LIQUIDATED", source, CYBER_COLOR_PURGE)
		web_kick(CYBER_EXIT_FORCED, "[source] burns through the last of your deck and cuts the link for you.", TRUE)
		return
	console_error("[source]: deck [deck.integrity_percent()]%, heat [round(deck.heat)]/[deck.max_heat].")


// ---------------------------------------------------------------------------
// Лёд жжётся
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/bump(turf/dest)
	. = ..()
	var/ice = web.ice_level(dest)
	if (!ice || world.time < next_ice_touch || network_friend())
		return
	next_ice_touch = world.time + CYBER_ICE_TOUCH_GAP
	switch (ice)
		if (1)
			expose(1)
		if (2)
			expose(2)
			if (deck && deck.heat < deck.max_heat * 0.9)   // греет, но сам не убивает
				deck.add_heat(3)
			sound_to(src, sound('sound/effects/sparks1.ogg', volume = 15))
		if (3)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 25))
			defense_burn(8, 2, "BLACK ICE", 4)
		if (4)
			body?.adjustBrainLoss(1)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
			defense_burn(12, 3, "MILITARY ICE", 6)
		if (5)
			body?.adjustBrainLoss(2)
			sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
			defense_burn(16, 4, "ICE", 6)


// ---------------------------------------------------------------------------
// Что шумит
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/do_ping()
	. = ..()
	expose(6)

/mob/observer/cyberspace/finish_proxy()
	expose(8)
	return ..()

/mob/observer/cyberspace/breach_success(obj/O, singleton/cyber_node/N)
	. = ..()
	expose(5)

/mob/observer/cyberspace/hard_breach(obj/O)
	expose(22)
	return ..()

/mob/observer/cyberspace/brute_force(obj/O, singleton/cyber_node/N)
	expose(18)
	return ..()

/mob/observer/cyberspace/status_lines()
	. = ..()
	. += "SEEN  [cyber_bar(notice, 100)]"


// ---------------------------------------------------------------------------
// Такт
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended)
		immune_tick()

/mob/observer/cyberspace/proc/hunters()
	. = 0
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (!S.finished && !S.turned_until)
			.++

/mob/observer/cyberspace/proc/immune_tick()
	if (network_friend())
		notice = 0
		return
	var/chased = hunters()
	if (!chased)
		notice = max(0, notice - CYBER_NOTICE_FADE)
	if (length(loading_fx))
		return
	if (web.wild_z["[z]"])                 // в руинах сторожей нет: на шум приходит тот, кому за это платят
		if (notice >= 100)
			notice = 50
			web.send_contract(src, weakref(body))
		return
	if (notice >= 100)
		process_kill()
		return
	if (notice >= CYBER_NOTICE_DAEMON && world.time >= next_daemon && chased < (notice >= CYBER_NOTICE_PACK ? 2 : 1))
		next_daemon = world.time + CYBER_DAEMON_GAP
		spawn_daemon()
		return
	if (chased || world.time < sweep_until)   // замирать перед охотником -- нечестно
		return
	if (notice >= CYBER_NOTICE_SWEEP && world.time >= next_sweep)
		next_sweep = world.time + rand(CYBER_SWEEP_MIN, CYBER_SWEEP_MAX)
		begin_sweep()


// ---------------------------------------------------------------------------
// WATCHDOG: пока луч идёт по экрану -- не двигаться
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/begin_sweep()
	sweep_from = world.time + CYBER_SWEEP_WARNING
	sweep_until = sweep_from + CYBER_SWEEP_TIME
	console_error("WATCHDOG: PROCESS COUNT. HOLD STILL.")
	system_voice("sweep", TRUE)
	sound_to(src, sound('sound/effects/scanbeep.ogg', volume = 40))
	cyber_float_text("HOLD STILL", CYBER_COLOR_PURGE)
	addtimer(new Callback(src, PROC_REF(sweep_beam)), CYBER_SWEEP_WARNING)
	addtimer(new Callback(src, PROC_REF(end_sweep), sweep_until), CYBER_SWEEP_WARNING + CYBER_SWEEP_TIME)

/// Столб света проходит сцену слева направо. Он на плоскости Веба: линза гнёт и его.
/mob/observer/cyberspace/proc/sweep_beam()
	if (!client || web_suspended || !sweep_until)
		return
	var/edge = (cyber_view_size(client)[1] / 2 + 2) * world.icon_size
	var/obj/screen/cyber_fx/B = new
	B.icon = cyber_band_icon()
	B.icon_state = ""
	B.plane = CYBER_PLANE_WEB
	B.layer = CYBER_LAYER_FX + 0.5
	B.color = CYBER_COLOR_PURGE
	B.blend_mode = BLEND_ADD
	B.alpha = 190
	var/matrix/from = matrix()
	from.Scale(60, 3)
	from.Turn(90)
	var/matrix/goal = matrix(from)
	from.Translate(-edge, 0)
	goal.Translate(edge, 0)
	B.transform = from
	animate(B, transform = goal, time = CYBER_SWEEP_TIME)
	cyber_screen_fx(client, B, CYBER_SWEEP_TIME + 1)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 20))

/mob/observer/cyberspace/proc/end_sweep(stamp)
	if (leaving || QDELETED(src) || sweep_until != stamp)
		return   // пойман или сбросил обход
	sweep_from = 0
	sweep_until = 0
	lose_notice(15)
	console_print("WATCHDOG: count matches. It moves on.", CYBER_COLOR_DEAD)

/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (leaving || QDELETED(src) || loc == old || !sweep_until || world.time < sweep_from || world.time > sweep_until)
		return
	sweep_from = 0
	sweep_until = 0
	expose(25)
	console_error("WATCHDOG: UNREGISTERED PROCESS.")
	command_flash()
	purge_flash()
	lens_kick(1.8, 8)
	sound_to(src, sound('sound/machines/warning-buzzer.ogg', volume = 40))
	next_daemon = world.time + CYBER_DAEMON_GAP
	spawn_daemon()


// ---------------------------------------------------------------------------
// ДЕМОН: страж без крепости, выходит прямо из льда на краю обзора
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/daemon
	/// откуда вышел
	var/turf/from

/datum/cyber_entity/sentry/daemon/start()
	if (!runner || !runner.client || !from)
		return FALSE
	var/datum/cyber_fortress/stub = new      // стражу нужна крепость-хозяин
	stub.core = from
	stub.color = CYBER_COLOR_BREACHED
	stub.name = "NETWORK DAEMON"
	fortress = stub
	return ..()

/datum/cyber_entity/sentry/daemon/Destroy()
	var/datum/cyber_fortress/stub = fortress
	. = ..()
	if (stub && !stub.area)
		qdel(stub)

/mob/observer/cyberspace/proc/spawn_daemon()
	var/list/walls = list()
	var/list/open = list()
	for (var/turf/T in visible)
		var/d = get_dist(src, T)
		if (d < 5 || d > 9)
			continue
		if (web.ice_level(T))
			walls += T
		else if (web.can_enter(T))
			open += T
	var/turf/at = length(walls) ? pick(walls) : (length(open) ? pick(open) : null)
	if (!at)
		return
	var/datum/cyber_entity/sentry/daemon/W = new (src)
	W.from = at
	if (!W.start())
		qdel(W)
		return
	sentries += W
	cyber_ring(at, CYBER_COLOR_BREACHED, 4, 8)
	ice_shards(at, 8, 24)
	console_error("DAEMON [cyber_bearing(src, at)]. It has your signature.")
	system_voice("daemon", TRUE)
	sound_to(src, sound('sound/machines/sensors/newcontact.ogg', volume = 40))


// ---------------------------------------------------------------------------
// ЛИКВИДАЦИЯ: антивирус чистит место, где стоит раннер. Экипаж слышит сирену устройства.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/process_kill()
	notice = 50
	system_voice("kill", TRUE)
	var/turf/entry = get_turf(entry_apc)
	var/obj/machinery/source
	for (var/obj/machinery/M in range(CYBER_KILL_RADIUS, src))
		if (M == entry_apc || !M.operable() || istype(M, /obj/machinery/power/apc))
			continue
		source = M
		if (istype(M, /obj/machinery/computer) || istype(M, /obj/machinery/door/airlock))
			break
	if (!source)
		spawn_daemon()
		spawn_daemon()
		return
	// точку входа не трогаем: от такого сброса было бы не уйти
	var/list/zone = list()
	for (var/turf/T in range(CYBER_KILL_RADIUS, src))
		if (T != entry)
			zone += T
	web.start_purge(source, zone, "process liquidation")
	cyber_title("LIQUIDATION", "leave the red zone", CYBER_COLOR_PURGE)

#undef CYBER_NOTICE_FADE
#undef CYBER_NOTICE_SWEEP
#undef CYBER_NOTICE_DAEMON
#undef CYBER_NOTICE_PACK
#undef CYBER_SWEEP_MIN
#undef CYBER_SWEEP_MAX
#undef CYBER_SWEEP_WARNING
#undef CYBER_SWEEP_TIME
#undef CYBER_DAEMON_GAP
#undef CYBER_KILL_RADIUS
#undef CYBER_ICE_TOUCH_GAP


// ===========================================================================
// РАЗДЕЛ «targets»
// ===========================================================================
// ---------------------------------------------------------------------------
// НЕСКОЛЬКО ВЕЩЕЙ НА ОДНОМ ТАЙЛЕ. Шлюз и створка, консоль и человек перед ней, бот под
// магистралью: если щелчок или брошенный скрипт может достаться нескольким целям, сначала
// раскрываются лепестки с их названиями. Цель одна -- лишнего шага нет.
//
// Щелчки собирает tile_targets(), броски -- /singleton/cyber_script/proc/targets_at().
// ---------------------------------------------------------------------------
#define CYBER_PICK_MEMORY  (3 SECONDS)      // пока соединения нет, повторные щелчки идут той же цели (брутфорс)

/mob/observer/cyberspace
	/// подпись лепестка -> цель: list("kind", вещь) у щелчка, сам объект у броска
	var/list/target_menu
	var/turf/picked_turf
	var/obj/picked_node
	var/picked_until = 0

/// Все раскрытые узлы тайла, включая те, что кто-то несёт.
/mob/observer/cyberspace/proc/nodes_at(turf/T)
	. = list()
	for (var/obj/O in T)
		if (shown_nodes[O] || shown_labels[O])
			. += O
	for (var/list/store in list(shown_nodes, shown_labels))
		for (var/obj/O in store)
			var/atom/movable/A = cyber_anchor(O)
			if (A && A != O && A.loc == T)
				. |= O

/// Короткое имя: у шлюза и створки узел один и тот же, а на лепестке их надо различить.
/mob/observer/cyberspace/proc/target_name(atom/A)
	if (istype(A, /obj/machinery/door/blast/shutters))
		return "shutter"
	if (istype(A, /obj/machinery/door/blast))
		return "blast door"
	if (istype(A, /obj/machinery/door/airlock))
		return "airlock"
	if (ishuman(A))
		return "implants"
	var/singleton/cyber_node/N = isobj(A) ? web.node_for(A) : null
	return N ? N.name : copytext(A.name, 1, 16)

/mob/observer/cyberspace/proc/target_icon(atom/A)
	if (ishuman(A))
		return "petal_chip"
	var/singleton/cyber_node/N = isobj(A) ? web.node_for(A) : null
	return N ? N.status_state(A) : "node_generic"

/// Имя, которого в меню ещё нет: сначала добавляется NID, затем номер.
/mob/observer/cyberspace/proc/menu_label(atom/A, text)
	. = text
	if (target_menu[.] && isobj(A))
		. = "[text] [web.nid_of(A)]"
	var/n = 2
	while (target_menu[.])
		. = "[text] [n++]"


// ---------------------------------------------------------------------------
// Щелчок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/tile_targets(turf/T)
	. = list()
	for (var/obj/O in nodes_at(T))
		. += list(list("node", O))
	var/mob/living/carbon/human/H = aug_at(T)
	if (H && H != body && body_visible(H) && length(H.cyber_hardware()))
		. += list(list("body", H))
	for (var/mob/living/M in T)
		if (cyber_puppet_kind(M) && sees_puppet(M))
			. += list(list("puppet", M))
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R != src && !R.leaving && get_turf(R) == T && length(menu_scripts(R)))
			. += list(list("runner", R))
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core == T)
			. += list(list("core", F))
	for (var/datum/cyber_schematic/S in web.schematics)
		if (S.spot == T)
			. += list(list("source", S))
	if (web.elevator_links(T) && get_dist(src, T) <= 1)
		. += list(list("lift", T))
	if (web.stream_index[T] && get_dist(src, T) <= CYBER_INTERACT_RANGE)
		. += list(list("traffic", T))
	if (at_entry(T))
		. += list(list("exit", T))

/// TRUE -- на тайле несколько целей, щелчок забрало меню выбора.
/mob/observer/cyberspace/proc/choose_target(atom/A, params)
	if (!client || leaving || web_suspended || !A)
		return FALSE
	var/turf/T = get_turf(A)
	if (!T || T.z != z || (petal_anchor && get_turf(petal_anchor) == T))
		return FALSE
	// у военного ядра свои щелчки: поле и дискеты
	if (web.vault_near(T, 1))
		return FALSE
	var/list/mods = params2list(params)
	var/list/found = tile_targets(T)
	if (mods["shift"] || mods["ctrl"] || mods["alt"])       // выход -- только простым щелчком
		for (var/list/entry in found.Copy())
			if (entry[1] == "exit")
				found -= list(entry)
	if (!length(found) || found[1][1] == "traffic" || found[1][1] == "lift")
		if (!mods["shift"] && !mods["ctrl"] && !mods["alt"] && !web.defense_at(T))
			for (var/singleton/cyber_script/S in menu_scripts(T))      // MUTEX, лёд, пустой пол
				found += list(list("script", S))
	if (!length(found))
		return FALSE
	if (length(found) == 1)
		if (!(found[1][1] in list("runner", "contact", "script")))
			return FALSE                 // дальше щелчок разберут обычные обработчики
		if (found[1][1] != "script")
			pick_target(T, mods, found[1])
			return TRUE
	if (T == picked_turf && world.time < picked_until && !QDELETED(picked_node) && !can_reach(picked_node))
		pick_target(T, mods, list("node", picked_node))
		return TRUE
	target_menu = list()
	var/list/options = list()
	var/list/colors = list()
	for (var/list/entry in found)
		var/text = entry[1]
		var/state = "petal_op"
		var/col = CYBER_COLOR_DETECTED
		switch (entry[1])
			if ("node")
				text = target_name(entry[2])
				state = target_icon(entry[2])
				if (linked[entry[2]] > world.time)
					col = CYBER_COLOR_LINKED
			if ("body")
				text = target_name(entry[2])
				state = target_icon(entry[2])
				col = CYBER_COLOR_AUGMENTED
			if ("puppet")
				var/kind = cyber_puppet_kind(entry[2])
				text = (kind == "mech") ? "exosuit" : kind
				state = "puppet_[kind]"
				col = CYBER_COLOR_AUGMENTED
			if ("runner", "contact")
				var/mob/who = entry[2]
				text = (entry[1] == "runner") ? "runner" : copytext(who.name, 1, 16)
				state = "petal_chip"
				col = CYBER_COLOR_AUGMENTED
			if ("script")
				var/singleton/cyber_script/S = entry[2]
				text = S.name
			if ("source")
				state = "schematic"
			if ("lift")
				state = "petal_up"
				col = CYBER_COLOR_PAD
			if ("traffic")
				state = "node_comms"
			if ("exit")
				state = "petal_dive"
				col = CYBER_COLOR_ENTRY
		var/label = menu_label((entry[1] == "node") ? entry[2] : null, text)
		target_menu[label] = entry
		options[label] = state
		colors[label] = col
	open_petals(T, options, CYBER_COLOR_DETECTED, new Callback(src, PROC_REF(target_choice), T, mods), TRUE)
	for (var/obj/screen/cyber_petal/P in petals)
		P.color = colors[P.payload]
		var/list/entry = target_menu[P.payload]
		if (entry[1] == "script")
			dress_petal(P, entry[2])
	return TRUE

/mob/observer/cyberspace/proc/target_choice(turf/T, list/mods, label)
	var/list/entry = target_menu ? target_menu[label] : null
	close_petals()
	if (entry && !leaving && client && !web_suspended)
		pick_target(T, mods.Copy(), entry)

/mob/observer/cyberspace/proc/pick_target(turf/T, list/mods, list/entry)
	switch (entry[1])
		if ("node")
			var/obj/O = entry[2]
			if (QDELETED(O))
				return
			if (mods["shift"])
				if (!node_permitted(O, TRUE) || !cyber_call(O, "AIShiftClick"))
					web_examine(T, O, null)
				return
			picked_turf = T
			picked_node = O
			picked_until = world.time + CYBER_PICK_MEMORY
			mods["carried"] = "1"            // «импланты или КПК» уже решено
			click_node(O, mods)
		if ("body")
			var/mob/living/carbon/human/H = entry[2]
			if (QDELETED(H))
				return
			if (mods["shift"])
				web_examine(T, null, H)
			else
				hack_human(H)
		if ("puppet")
			var/mob/living/M = entry[2]
			if (QDELETED(M))
				return
			if (mods["shift"])
				to_chat(src, SPAN_NOTICE(describe_puppet(M)))
			else
				click_puppet(M)
		if ("runner", "contact")
			var/mob/who = entry[2]
			if (!QDELETED(who) && !mods["shift"])
				click_someone(who)
		if ("script")
			use_on(entry[2], T)
		if ("core")
			if (entry[2] in web.fortresses)
				click_core(entry[2])
		if ("source")
			if (entry[2] in web.schematics)
				console_grab()
		if ("lift")
			click_pad(T)
		if ("traffic")
			click_line(T, mods)
		if ("exit")
			leave_by_entry()


// ---------------------------------------------------------------------------
// Бросок
// ---------------------------------------------------------------------------
/// Во что скрипт может попасть на этом тайле.
/singleton/cyber_script/proc/targets_at(mob/observer/cyberspace/user, turf/T)
	return user.nodes_at(T)

/// BREACH берёт и людей.
/singleton/cyber_script/breach/targets_at(mob/observer/cyberspace/user, turf/T)
	. = ..()
	var/mob/living/carbon/human/H = user.aug_at(T)
	if (H)
		. += H

/// Применить скрипт к устройству на тайле. Подходящих целей несколько -- спросить, к какой.
/mob/observer/cyberspace/proc/cast_on_device(singleton/cyber_script/S, turf/T, mode, charged)
	var/list/all = S.targets_at(src, T)
	if (!length(all))
		return FALSE
	var/list/fit = list()
	for (var/atom/A in all)
		if (!S.can_use(src, A, mode))
			fit += A
	if (length(fit) < 2)
		return run_script(S, length(fit) ? fit[1] : all[1], mode)
	target_menu = list()
	var/list/options = list()
	for (var/atom/A in fit)
		var/label = menu_label(A, target_name(A))
		target_menu[label] = A
		options[label] = target_icon(A)
	open_petals(T, options, S.hand_color, new Callback(src, PROC_REF(cast_choice), S, T, mode, charged), TRUE)
	return CYBER_CAST_PENDING

/mob/observer/cyberspace/proc/cast_choice(singleton/cyber_script/S, turf/T, mode, charged, label)
	var/atom/A = target_menu ? target_menu[label] : null
	close_petals()
	if (leaving || web_suspended || !deck || QDELETED(A))
		return
	var/worked = run_script(S, A, mode)
	if (worked != CYBER_CAST_PENDING)
		cast_done(S, T, charged, worked)

#undef CYBER_PICK_MEMORY


// ===========================================================================
// РАЗДЕЛ «castfx»
// ===========================================================================
// ---------------------------------------------------------------------------
// СЛЕД СКРИПТА В СЕТИ. Там, где скрипт сработал, картинку на миг рвёт маленький глитч: полосы помех
// в пределах одного тайла. Ни символов, ни текста; скрипты различаются цветом и тем, как помехи
// движутся: PING проходит снизу вверх, BREACH рвёт в стороны.
//
// PING, SCRUB, MEND и другие задевают несколько целей -- глитч на каждой, волной от раннера.
// Пока идёт BREACH или PROXY, помехи на цели не гаснут и густеют (mark_work в «presence»).
//
// Кадры -- cyber_cast.dmi (32x32, цвет запечён): "<глиф>_1..8", "brute_0..3", "upload_0..3".
// Видят все раннеры рядом; запуск из консоли тоже считается.
// ---------------------------------------------------------------------------
#define CYBER_CAST_FRAMES   8
#define CYBER_CAST_TARGETS  14       // больше целей за раз не рисуем

/// Тайлы, которые скрипт сейчас заденет. Зовётся ДО use(): цель может не пережить применения.
/// null -- промах, не рисовать ничего; пустой список -- глитч на самом раннере.
/singleton/cyber_script/proc/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	if (aim == "self")
		return list(user.loc)
	return list(get_turf(target) || user.cast_turf || user.loc)

/singleton/cyber_script/ping/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/obj/O in user.ping_objects())
		. |= O.loc

/singleton/cyber_script/turncoat/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : 8)
	return S ? list(S.spot) : null


/singleton/cyber_script/tech/mend/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	if (isturf(target))
		return list(target)
	. = list()
	for (var/turf/T in range(6, user.loc))
		if (user.web.ice_damage[T] || user.web.ice_melted[T] > world.time)
			. += T

/singleton/cyber_script/tech/scrub/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/datum/cyber_proxy/P in user.web.proxies)
		if (P.owner == user || (P.owner && P.owner.sysop_rights()))
			continue
		var/turf/T = get_turf(P.target)
		if (T && T.z == user.z && get_dist(user, T) <= 10)
			. |= T

/singleton/cyber_script/tech/quarantine/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_anomaly/A = prey(user)
	if (istype(A))
		return list(A.spot)
	var/mob/observer/cyberspace/R = A
	return istype(R) ? list(R.loc) : ..()

/singleton/cyber_script/tech/trace/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(14)
	return R ? list(R.loc) : ..()


/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	// отказ проверяем заранее: искать цель у скрипта, который не сработает, незачем
	var/ready = S && deck && !web_suspended && !S.can_use(src, target, mode)
	var/list/spots = ready ? S.fx_spots(src, target, mode) : null
	. = ..()
	if (. && spots && !leaving && isturf(loc))
		script_fx(S, spots)

/// Глитч скрипта на каждой цели; дальние срабатывают чуть позже ближних.
/mob/observer/cyberspace/proc/script_fx(singleton/cyber_script/S, list/spots, hard = FALSE)
	if (!length(spots))
		spots = list(loc)
	if (job_target && spots[1] == get_turf(job_target))   // начатая работа рисует свои помехи, пока идёт
		return
	var/shown = 0
	for (var/turf/T in shuffle(spots))
		if (T.z != z)
			continue
		var/wait = length(spots) > 1 ? round(get_dist(src, T) / 2) : 0
		glitch_fx(T, cyber_glyph_name(S, hard), wait, cyber_glyph_tint(S))
		if (++shown >= CYBER_CAST_TARGETS)
			break

/mob/observer/cyberspace/proc/glitch_fx(turf/T, base, wait = 0, tint)
	var/static/list/known = icon_states(CYBER_CAST_ICON)
	if (!("[base]_1" in known))
		base = "script"
	var/image/I = image(CYBER_CAST_ICON, T, "[base]_1")
	I.color = tint
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.1
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), wait + CYBER_CAST_FRAMES + 1)
	if (wait)
		I.alpha = 0
		animate(I, alpha = 0, time = wait)
		animate(alpha = 255, icon_state = "[base]_1", time = 1)
	else
		animate(I, icon_state = "[base]_1", time = 1)
	for (var/i = 2 to CYBER_CAST_FRAMES)
		animate(icon_state = "[base]_[i]", time = 1)

/// Работа закончилась удачно: последний рывок помех.
/mob/observer/cyberspace/finish_breach()
	var/obj/O = job_target
	. = ..()
	if (!leaving && !web_suspended && !QDELETED(O) && web.is_breached(O))
		glitch_fx(get_turf(O), "pick")

/mob/observer/cyberspace/finish_proxy()
	var/obj/O = job_target
	. = ..()
	if (!leaving && !web_suspended && !QDELETED(O) && web.proxy_on(O))
		glitch_fx(get_turf(O), "seed")

#undef CYBER_CAST_FRAMES
#undef CYBER_CAST_TARGETS


// ===========================================================================
// РАЗДЕЛ «signal»
// ===========================================================================
// ---------------------------------------------------------------------------
// СИГНАЛ. Сеть держится на связи, и связь бывает плохой.
//  МЕСТО. Отсеки, экранированные от радиации, и пустота (космос, проёмы) глушат сигнал; вдали от
//    корабля он тает с расстоянием до портативной нет-станции. Картинка сереет и сыплется, шаги
//    вязнут и порой теряются, подписи врут.
//  ИОННАЯ АНОМАЛИЯ (штатный ивент communications_blackout, он же RUN SILENCE). Пока она идёт,
//    сущности лезут в Сеть одна за другой, а сама Сеть рвётся: строки уезжают, куски пола
//    проваливаются, гаснет свет. Экипажу Веб ничего не сообщает.
// Всё, что здесь рисуется, -- рывки уже нарисованных картинок: конечные значения анимаций равны
// исходным, поэтому обычная отрисовка ничего не замечает.
// ---------------------------------------------------------------------------
#define CYBER_ION_TIME       (3 MINUTES)     // при severity 1; дальше +1 минута за ступень
#define CYBER_ION_RAMP       (15 SECONDS)    // разгон и затухание
#define CYBER_ION_SWARM      14              // больше сущностей разом буря не держит
#define CYBER_ION_NEAR       60              // % -- родится рядом с раннером, а не где попало
#define CYBER_ION_LIFE_MIN   (70 SECONDS)
#define CYBER_ION_LIFE_MAX   (140 SECONDS)
#define CYBER_LOSS_SHIELDED  0.6
#define CYBER_LOSS_VOID      0.75
#define CYBER_STATION_CLEAR  12              // столько тайлов от нет-станции сигнал чистый
#define CYBER_STATION_FADE   45              // за столько следующих он пропадает
#define CYBER_ION_WAVE       "cyber_ion"

/datum/cyber_anomaly
	/// вынесло бурей: живёт недолго, гнёзд не вьёт и исчезает вместе с ней
	var/ion_born = FALSE

/singleton/cyber_web
	var/ion_from = 0
	var/ion_until = 0

/// Сила бури 0..1.
/singleton/cyber_web/proc/ion_level()
	if (world.time >= ion_until)
		return 0
	return clamp(min(world.time - ion_from, ion_until - world.time) / CYBER_ION_RAMP, 0.25, 1)

/// Буря там, где раннер: она бьёт по кораблю, до выездных карт не достаёт.
/mob/observer/cyberspace/proc/storm_level()
	return web.aboard(z) ? web.ion_level() : 0

/singleton/cyber_web
	/// "z" -> работающие реле. Спрашивают о каждом тайле экрана, поэтому список живёт один такт
	var/list/relay_cache = list()
	var/relay_cache_until = 0

/singleton/cyber_web/proc/relays_on(zlevel)
	if (world.time >= relay_cache_until)
		relay_cache_until = world.time + CYBER_TICK
		relay_cache.Cut()
	. = relay_cache["[zlevel]"]
	if (!.)
		. = list()
		for (var/obj/machinery/ntnet_relay/R in ntnet_global.relays)
			if (R.z == zlevel && R.operable())
				. += R
		relay_cache["[zlevel]"] = .

/// Насколько плох сигнал на тайле без бури: 0 -- чистый, 1 -- его нет.
/singleton/cyber_web/proc/signal_loss_at(turf/T)
	. = 0
	if (!T)
		return
	var/area/A = T.loc
	if (cyber_is_void(T))
		. = CYBER_LOSS_VOID
	else if (A.area_flags & AREA_FLAG_RAD_SHIELDED)
		. = CYBER_LOSS_SHIELDED
	if (aboard(T.z) || (T.z in GLOB.using_map.contact_levels) || !ntnet_global)
		return
	var/near = INFINITY
	for (var/obj/machinery/ntnet_relay/R in relays_on(T.z))
		near = min(near, get_dist(R, T))
	. = max(., clamp((near - CYBER_STATION_CLEAR) / CYBER_STATION_FADE, 0, 0.9))


// ---------------------------------------------------------------------------
// Буря
// ---------------------------------------------------------------------------
/datum/event/communications_blackout/start()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.start_ion_storm(severity)

/singleton/cyber_web/proc/start_ion_storm(severity = 1)
	var/time = CYBER_ION_TIME + (max(1, severity) - 1) MINUTES
	if (!ion_level())
		ion_from = world.time
		for (var/mob/observer/cyberspace/R in runners)
			if (aboard(R.z))
				R.ion_strike()
	ion_until = max(ion_until, world.time + time)
	cyber_log("An ion storm has hit cyberspace for [round((ion_until - world.time) / 600, 0.1)] min: network entities will swarm.")

/singleton/cyber_web/anomaly_tick()
	. = ..()
	ion_tick()

/singleton/cyber_web/proc/ion_tick()
	if (!ion_until)
		return
	if (world.time >= ion_until)
		end_ion_storm()
		return
	if (loose_anomalies() < CYBER_ION_SWARM && prob(40 + 45 * ion_level()))
		ion_spawn()

/singleton/cyber_web/proc/end_ion_storm()
	ion_until = 0
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.ion_born)
			A.expire = min(A.expire, world.time + rand(2, 20) SECONDS)
	for (var/mob/observer/cyberspace/R in runners)
		if (aboard(R.z))
			R.ion_calm()

/// Техтуннель поодаль от раннера, но на его экране.
/singleton/cyber_web/proc/ion_spot(mob/observer/cyberspace/R)
	if (R.leaving || !aboard(R.z))
		return null
	for (var/i = 1 to 25)
		var/turf/T = locate(R.x + rand(-11, 11), R.y + rand(-9, 9), R.z)
		if (T && get_dist(T, R) >= 5 && anomaly_den_ok(T))
			return T

/singleton/cyber_web/proc/ion_spawn()
	var/turf/at = (length(runners) && prob(CYBER_ION_NEAR)) ? ion_spot(pick(runners)) : null
	var/datum/cyber_anomaly/A = spawn_anomaly(pick(cyber_wild_anomalies()), at, TRUE)
	if (!A)
		return
	A.ion_born = TRUE
	A.broods = 0
	A.expire = world.time + rand(CYBER_ION_LIFE_MIN, CYBER_ION_LIFE_MAX)
	A.next_fault = world.time + rand(5, 12) SECONDS
	A.next_report = INFINITY                // о рое защитник знает и так
	if (prob(65))
		A.shrink()
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z != A.spot.z || get_dist(R, A.spot) > 14)
			continue
		R.cyber_ring(A.spot, A.color, 5, 7)
		R.glitch_fx(A.spot, "script")
		sound_to(R, sound(A.cry, volume = 14))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// насколько плох сигнал сейчас (плавно идёт к настоящему), 0..1
	var/signal_loss = 0
	var/obj/screen/cyber_crt/strain/hud_signal
	var/signal_alpha = 0
	/// ступень серости картинки, 0..10; -1 -- перекрасить заново
	var/signal_grey = 0
	var/ion_wave = FALSE
	var/next_tear = 0
	var/next_fall = 0
	var/next_quake = 0
	var/next_ion_voice = 0

/mob/observer/cyberspace/add_lens()
	. = ..()
	if (!client || hud_signal)
		return
	hud_signal = new
	client.screen += hud_signal
	signal_alpha = 0
	signal_grey = -1
	ion_wave = FALSE

/mob/observer/cyberspace/remove_lens()
	if (client)
		client.screen -= hud_signal
	QDEL_NULL(hud_signal)
	return ..()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && client && !web_suspended && !length(loading_fx))
		signal_tick()

/mob/observer/cyberspace/proc/signal_tick()
	var/storm = storm_level()
	var/goal = max(web.signal_loss_at(loc), storm * 0.8)
	signal_loss += (goal - signal_loss) * 0.25
	if (signal_loss < 0.02)
		signal_loss = 0
	var/a = round(signal_loss * 85 + (storm ? rand(0, 45) : 0), 5)
	if (hud_signal && a != signal_alpha)
		signal_alpha = a
		animate(hud_signal, alpha = a, color = storm ? pick("#7aa6c0", "#b072d8", "#ffffff") : "#8a9aa4", time = 3)
	grey_out(storm)
	set_ion_wave(storm)
	if (signal_loss > 0.15)
		tile_noise(round(signal_loss * (storm ? 16 : 9)))
	if (storm)
		ion_fx(storm)

/// Картинка сереет и тускнеет; в бурю цвета ещё и уплывают.
/mob/observer/cyberspace/proc/grey_out(storm)
	var/step = storm ? 10 : round(signal_loss * 10)
	if (step == signal_grey && !(storm && prob(12)))
		return
	signal_grey = step
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (!R)
		return
	if (storm)
		var/s = 0.35 * storm
		var/list/m = pick(
			list(1, s, 0, 0, 1 - s, s, s, 0, 1),
			list(1, 0, s, s, 1 - s, 0, 0, s, 1),
			list(1 - s, 0, s, 0, 1, 0, s, 0, 1))
		animate(R, color = m, time = 2)
		return
	if (!step)
		animate(R, color = null, time = 8)
		return
	var/g = step / 10
	var/dim = 1 - g * 0.35
	var/own = (1 - g * 0.8) * dim          // сколько остаётся своего цвета
	var/mix = g * 0.8 * dim / 3
	animate(R, color = list(own + mix, mix, mix, mix, own + mix, mix, mix, mix, own + mix), time = 5)

/// В бурю вся сцена идёт волной.
/mob/observer/cyberspace/proc/set_ion_wave(storm)
	var/atom/movable/renderer/R = GetRenderer(/atom/movable/renderer/cyber_web)
	if (!R)
		return
	if (!storm)
		if (ion_wave)
			ion_wave = FALSE
			R.filters -= CYBER_ION_WAVE
		return
	if (!ion_wave)
		ion_wave = TRUE
		R.filters += filter(name = CYBER_ION_WAVE, type = "wave", x = 0, y = 90, size = 0, offset = 0, flags = WAVE_SIDEWAYS)
	var/flt = R.filters[CYBER_ION_WAVE]
	if (!flt)
		return
	if (prob(20))                          // рывок
		animate(flt, size = rand(5, 14) * storm, offset = rand(), time = 1)
		animate(size = 1.5 * storm, time = 4)
	else
		animate(flt, size = rand(1, 3) * storm, offset = rand(), time = 5, easing = SINE_EASING)


// ---------------------------------------------------------------------------
// Рывки плиток
// ---------------------------------------------------------------------------
/// Плитка дёргается вбок и встаёт на место.
/proc/cyber_jolt(image/I, dx, dy = 0, hold = 1)
	if (!I)
		return
	animate(I, pixel_x = dx, pixel_y = dy, time = 1)
	animate(time = hold)
	animate(pixel_x = 0, pixel_y = 0, time = 1)

/// Плитка пропадает и возвращается. Падающая ещё и проваливается вниз.
/proc/cyber_dropout(image/I, hold = 4, fall = FALSE, wait = 0)
	if (!I)
		return
	var/keep = I.alpha
	animate(I, alpha = keep, time = max(wait, 0.1))      // пустой первый шаг BYOND отбрасывает, и цепочка рвётся
	if (fall)
		animate(pixel_y = -26, alpha = 0, time = 5, easing = QUAD_EASING | EASE_IN)
	else
		animate(alpha = 0, time = 1)
	animate(time = hold)
	animate(pixel_y = 0, time = 0)
	animate(alpha = keep, time = 4)

/mob/observer/cyberspace/proc/tile_noise(count)
	for (var/i = 1 to count)
		if (length(shown_floor))
			var/image/F = shown_floor[pick(shown_floor)]
			if (prob(60))
				cyber_dropout(F, rand(2, 10))
			else
				cyber_jolt(F, rand(-6, 6), rand(-3, 3), rand(1, 4))
		if (length(shown_ice) && prob(45))
			cyber_jolt(shown_ice[pick(shown_ice)], rand(-7, 7), 0, rand(1, 3))

/// Несколько соседних строк экрана уезжают вбок.
/mob/observer/cyberspace/proc/row_tear(power)
	var/base = y + rand(-view_hy, view_hy)
	var/rows = rand(1, 3)
	var/list/shift = list()
	for (var/i = 0 to rows - 1)
		shift["[base + i]"] = pick(-1, 1) * rand(8, 14 + 30 * power)
	for (var/list/store in list(shown_floor, shown_ice))
		for (var/turf/T in store)
			var/dx = shift["[T.y]"]
			if (dx)
				cyber_jolt(store[T], dx, 0, rand(1, 3))

/// Кусок сцены проваливается, под ним пустота. Для ног раннера ничего не меняется.
/mob/observer/cyberspace/proc/floor_fall(power)
	var/turf/C = locate(x + rand(-view_hx, view_hx), y + rand(-view_hy, view_hy), z)
	if (!C)
		return
	var/radius = rand(1, 2 + round(power))
	var/hold = rand(15, 40)
	for (var/turf/T in range(radius, C))
		if (T == loc || prob(15))
			continue
		var/wait = get_dist(T, C) * 2 + rand(0, 2)
		cyber_dropout(shown_floor[T], hold, TRUE, wait)
		cyber_dropout(shown_ice[T], hold, TRUE, wait)
	cyber_ring(C, "#b072d8", radius + 1, 6)
	sound_to(src, sound(pick('sound/effects/metalscrape1.ogg', 'sound/effects/metalscrape2.ogg', 'sound/effects/metalscrape3.ogg'), volume = 25))


// ---------------------------------------------------------------------------
// Буря на экране
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/ion_fx(storm)
	if (world.time >= next_tear)
		next_tear = world.time + rand(4, 16)
		row_tear(storm)
		if (prob(35))
			command_flash()
	if (world.time >= next_fall)
		next_fall = world.time + rand(12, 35)
		floor_fall(storm)
	if (world.time >= next_quake)
		next_quake = world.time + rand(45, 110)
		ion_quake(storm)
	if (world.time >= next_ion_voice)
		next_ion_voice = world.time + rand(18, 32) SECONDS
		system_voice("ion", TRUE)

/// Удар: Сеть на миг складывается целиком.
/mob/observer/cyberspace/proc/ion_quake(storm)
	cyber_shake(round(3 + 5 * storm), rand(6, 12))
	lens_kick(1.4 + 0.5 * storm, 10)
	purge_flash()
	for (var/i = 1 to 3)
		row_tear(1)
	sound_to(src, sound(pick('sound/misc/interference.ogg', 'sound/effects/EMPulse.ogg', 'sound/effects/meteorimpact.ogg', 'sound/effects/cascade.ogg'), volume = round(20 + 25 * storm)))
	if (prob(45 * storm))
		blackout_blink(rand(1, 4))
	if (prob(30))
		cyber_title(pick("SEGMENT LOST", "ROUTE FAILURE", "CHECKSUM MISMATCH", "NO MEMORY AT THIS ADDRESS", "CARRIER UNSTABLE"), cyber_glitch_text("THE WEB IS COMING APART", 20), pick(CYBER_COLOR_PURGE, "#b072d8", "#e6bc46"), 12)

/// Картинка пропадает совсем.
/mob/observer/cyberspace/proc/blackout_blink(time)
	var/obj/screen/cyber_fx/F = new
	F.solid(0, 0, 0)
	F.layer = HUD_BASE_LAYER
	F.transform = matrix(80, 0, 0, 0, 80, 0)
	animate(F, time = time)
	animate(alpha = 0, time = 1)
	animate(alpha = 200, time = 1)
	animate(alpha = 0, time = 2)
	cyber_screen_fx(client, F, time + 5)

/mob/observer/cyberspace/proc/ion_strike()
	next_ion_voice = world.time + 25 SECONDS
	if (!client || web_suspended)
		return
	blackout_blink(5)
	cyber_title("ION STORM", "THE CARRIER IS TEARING", CYBER_COLOR_PURGE, 34)
	console_error("IONOSPHERIC ANOMALY. Carrier integrity is falling. Signatures without owners are pouring in through the gaps.")
	cyber_shake(8, 16)
	system_voice("ion", TRUE)
	sound_to(src, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	sound_to(src, sound('sound/misc/interference.ogg', volume = 35))

/mob/observer/cyberspace/proc/ion_calm()
	if (!client || web_suspended)
		return
	cyber_title("CARRIER STABLE", "WHAT CAME THROUGH IS FADING", CYBER_COLOR_LINKED, 24)
	console_print("The storm has passed. The Web is stitching itself together.", CYBER_COLOR_LINKED)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 35))


// ---------------------------------------------------------------------------
// Что плохой сигнал делает с раннером
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/step_delay()
	. = ..()
	if (signal_loss > 0.4 && !web_suspended)
		. += 1

/// Потерянный пакет: шаг не дошёл.
/mob/observer/cyberspace/cyber_step(direction)
	if (signal_loss > 0.4 && !web_suspended && prob(signal_loss * 14))
		cyber_ring(loc, "#8a9aa4", 2, 4)
		return
	return ..()

/mob/observer/cyberspace/strain_target()
	. = ..()
	. = max(., storm_level() * 0.8)

/mob/observer/cyberspace/place_label(key, obj/at, text, col, alpha_val)
	if (signal_loss > 0.3 && prob(signal_loss * 12))
		text = cyber_glitch_label(text)
	return ..(key, at, text, col, alpha_val)

/// Часть знаков подписи подменена.
/proc/cyber_glitch_label(text)
	. = ""
	var/noise = uppertext(md5("[text][world.time]"))
	for (var/i = 1 to length(text))
		. += (i <= 32 && prob(45)) ? copytext(noise, i, i + 1) : copytext(text, i, i + 1)

/mob/observer/cyberspace/status_lines()
	. = ..()
	. += "SIGNAL [cyber_bar(round((1 - signal_loss) * 100), 100)]"

#undef CYBER_ION_TIME
#undef CYBER_ION_RAMP
#undef CYBER_ION_SWARM
#undef CYBER_ION_NEAR
#undef CYBER_ION_LIFE_MIN
#undef CYBER_ION_LIFE_MAX
#undef CYBER_LOSS_SHIELDED
#undef CYBER_LOSS_VOID
#undef CYBER_STATION_CLEAR
#undef CYBER_STATION_FADE
#undef CYBER_ION_WAVE
