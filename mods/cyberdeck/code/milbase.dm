// ---------------------------------------------------------------------------
// ВОЕННЫЕ СЕГМЕНТЫ. "Сьерра" -- бывший военный корабль, и в её сети ещё всплывают
// архивы флота ЦПСС и "Гефеста". Сегмент возникает сам, в случайном месте палубы, где
// есть раннеры, и живёт CYBER_MIL_LIFE. Потом он стирает себя вместе с добычей.
//
//  1. ПЕРИМЕТР -- квадрат 7x7 из военного льда (уровень 4, крепче чёрного). FIRE его
//     пробивает, но поднимает охотников. DECRYPT кибертехника открывает проход тихо.
//  2. ОХОТНИКИ -- летальный лёд: удар жжёт деку и мозг.
//  3. ШИФР -- ACCESS у ядра, затем CRACK <4 цифры 1-6>. Ответ как в "быках и коровах":
//     LOCKED -- верная цифра на своём месте, SHIFTED -- верная, но не там. Попытки общие
//     для всех; кончились -- сегмент стирает себя. DECRYPT у ядра раскрывает одну цифру.
//  4. ХРАНИЛИЩЕ -- TAKE <n>: стоять у ядра CYBER_MIL_TAKE_TIME. На каждую кражу -- охотник.
//  5. ВЫНОС -- файлы лежат в деке. Чистый выход их сохраняет, разрыв связи портит.
//     Дальше команда "Write Stolen Data" пишет их на дискету или кристалл в руке,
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
#define CYBER_MIL_ATTEMPTS    8
#define CYBER_MIL_CODE_LEN    4
#define CYBER_MIL_CODE_MAX    6
#define CYBER_MIL_TAKE_TIME   (8 SECONDS)
#define CYBER_MIL_FILE_SIZE   8              // GQ: на обычный кристалл влезает два чертежа
#define CYBER_MIL_LOOT_MAX    3
#define CYBER_MIL_OPEN_TIME   (45 SECONDS)   // сколько держится проход от DECRYPT

// ---------------------------------------------------------------------------
// Чертежи. Создаются на лету, а не подтипами /datum/design: иначе они попали бы в
// общий список RnD и в случайные диски выездных карт.
// ---------------------------------------------------------------------------
/singleton/cyber_mil_file
	var/name
	var/faction            // "FLEET" или "HEPH"
	var/build_path
	var/list/materials
	/// шанс попасть в хранилище; чем меньше, тем ценнее
	var/weight = 10
	var/datum/design/design

/singleton/cyber_mil_file/proc/get_design()
	if (design)
		return design
	var/datum/design/D = new
	D.name = name
	D.shortname = name
	var/obj/item/I = build_path
	D.item_name = initial(I.name)
	D.desc = "Recovered [faction == "FLEET" ? "SCG Fleet" : "Hephaestus Industries"] military blueprint. [initial(I.desc)]"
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
// Сегмент. Подтип крепости: тогда ракета, стражи и ловушки понимают его сами.
// В списке web.fortresses его нет (без area_type build() возвращает FALSE).
// ---------------------------------------------------------------------------
/datum/cyber_fortress/military
	name = "MILITARY SEGMENT"
	dept = "MIL"
	color = CYBER_COLOR_MIL
	var/faction = "FLEET"
	var/expire = 0
	var/warned = 0
	/// turf -> TRUE: пространство внутри периметра
	var/list/interior = list()
	var/list/ring = list()
	var/list/files = list()
	var/list/code = list()
	/// позиция -> цифра, раскрытая DECRYPT
	var/list/known = list()
	var/attempts = CYBER_MIL_ATTEMPTS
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
	expire = world.time + CYBER_MIL_LIFE
	faction = pick("FLEET", "HEPH")
	name = (faction == "FLEET") ? "SCG FLEET ARCHIVE" : "HEPHAESTUS WEAPONS VAULT"
	for (var/turf/T in ring)
		web.guards[T] = 4
		web.fortress_turfs[T] = src
		web.ice_melted -= T
		web.ice_damage -= T
	web.fortress_turfs[core] = src
	for (var/i = 1 to CYBER_MIL_CODE_LEN)
		code += rand(1, CYBER_MIL_CODE_MAX)
		known += 0
	// добыча: два-три разных чертежа этой фракции
	var/list/pool = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction == faction)
			pool[M] = M.weight
	for (var/i = 1 to rand(2, 3))
		if (!length(pool))
			break
		var/singleton/cyber_mil_file/M = pickweight(pool)
		pool -= M
		files += M
	// мины внутри
	var/list/free = list()
	for (var/turf/T in interior)
		if (T != core && web.can_enter(T) && get_dist(T, core) >= 1)
			free += T
	for (var/i = 1 to 2)
		if (length(free))
			web.add_defense(/datum/cyber_defense/mine, pick_n_take(free), src)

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
		if (web.guards[T] == 4)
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
		if (R.z == core.z)
			for (var/turf/T in ring)
				if (R.shown_ice[T])
					R.ice_shatter_fx(T)
			R.cyber_ring(core, CYBER_COLOR_MIL, 12, 14)
			R.cyber_ring(core, "#ffffff", 7, 8)
			R.console_print("[name]: [reason]", CYBER_COLOR_MIL)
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

/// Цвет пола, если тайл особенный (внутри военного сегмента).
/singleton/cyber_web/proc/floor_tint(turf/T)
	return (milbase && milbase.interior[T]) ? "#8a1a14" : null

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
	var/mob/observer/cyberspace/lucky = pick(runners)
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
	// инфотехники в реальности: спокойное уведомление, без сирены
	for (var/mob/M2 in GLOB.player_list)
		if (M2.mind && M2.mind.assigned_role == CYBER_DEFENDER_JOB && !istype(M2, /mob/observer/cyberspace))
			to_chat(M2, "<span style='font-size: 115%; color: [CYBER_COLOR_MIL];'><b>NETWORK WATCH:</b> an unregistered military segment has surfaced in the ship's network near [cyber_area_name(center)]. It will erase itself in [CYBER_MIL_LIFE / (1 MINUTE)] minutes.</span>")
			sound_to(M2, sound('sound/ambience/signal.ogg', volume = 25))
	log_and_message_admins("A military data segment surfaced in cyberspace ([M.name]).", null, center)
	return M

/// Подходит ли место. list("inside", "ring") или null. force -- не придираться к тесноте.
/singleton/cyber_web/proc/milbase_site(turf/C, force = FALSE)
	if (!can_enter(C))
		return null
	var/area/A = C.loc
	if (!A || istype(A, /area/space) || (!force && (istype(A, /area/shuttle) || findtext("[A.name]", "shuttle"))))   // шаттлы улетают
		return null
	var/list/inside = list()
	var/list/edge = list()
	for (var/turf/T in range(CYBER_MIL_RADIUS, C))
		if (guards[T] || fortress_turfs[T] || istype(T, /turf/space) || istype(T, /turf/simulated/open))
			return null
		if (get_dist(T, C) == CYBER_MIL_RADIUS)
			edge += T
		else
			inside[T] = TRUE
	if (length(edge) + length(inside) < (CYBER_MIL_RADIUS * 2 + 1) ** 2)
		return null   // край карты
	for (var/mob/observer/cyberspace/R in runners)
		if (R.z == C.z && (get_dist(R, C) <= CYBER_MIL_RADIUS + 1 || (R.entry_turf && get_dist(R.entry_turf, C) <= CYBER_MIL_RADIUS + 1)))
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
// Охотник: страж, который бьёт и по телу
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/killer/start()
	. = ..()
	if (!.)
		return
	body.icon_state = "killer"
	body.color = CYBER_COLOR_MIL
	// выходит из периметра, а не из ядра: у раннера есть секунда на гусара или SEVER
	var/datum/cyber_fortress/military/M = fortress
	if (istype(M) && length(M.ring))
		spot = pick(M.ring)
		body.loc = spot

/datum/cyber_entity/sentry/killer/strike()
	var/mob/observer/cyberspace/C = runner
	..()
	if (C.deck)
		C.deck.heat = min(C.deck.max_heat, C.deck.heat + 10)
		C.deck.take_internal_damage(4)
	var/mob/living/carbon/human/H = C.body
	if (istype(H))
		H.adjustBrainLoss(4)
	sound_to(C, sound('sound/effects/screech.ogg', volume = 30))
	C.console_error("LETHAL ICE: neural feedback. You taste blood.")

/mob/observer/cyberspace/proc/spawn_killer(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/killer/K = new (src)
	K.fortress = F
	if (!K.start())
		qdel(K)
		return
	sentries += K


// ---------------------------------------------------------------------------
// Раннер: вид, вход, шифр, кража
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// украденные чертежи (/singleton/cyber_mil_file), ещё не записанные на носитель
	var/list/loot = list()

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
	var/datum/cyber_fortress/military/M = web.milbase
	if (M && M.core && M.core.z == z && visible[M.core])
		var/key = "[M.unlocked ? "open" : "shut"][length(M.files)]"   // вид меняется -- картинка строится заново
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
	I.color = M.unlocked ? "#ffd23f" : CYBER_COLOR_MIL
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/label = image(loc = M.core)
	label.plane = CYBER_PLANE_TEXT
	label.color = I.color
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, M.faction == "FLEET" ? "FLEET" : "HEPHAESTUS", 34)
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
	var/now = web.milbase ? web.milbase.contains(src) : FALSE
	if (now && !mil_inside)
		cyber_title("RESTRICTED", web.milbase.name, CYBER_COLOR_MIL, 16)
		sound_to(src, sound(pick('sound/ambience/ominous1.ogg', 'sound/ambience/ominous2.ogg', 'sound/ambience/ominous3.ogg'), volume = 45))
		console_print("You are inside. ACCESS at the core.", CYBER_COLOR_MIL)
	mil_inside = now

/mob/observer/cyberspace/console_access()
	var/datum/cyber_fortress/military/M = web.milbase
	if (!M || M.core.z != z || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		return ..()
	if (!M.contains(src))
		console_error("[M.name]: you are outside the perimeter.")
		return
	console_print("===== [M.name] // CLEARANCE BLACK =====", CYBER_COLOR_MIL)
	console_print("Self-erase in [cyber_clock(M.expire - world.time)].", CYBER_COLOR_MIL)
	if (M.unlocked)
		milbase_list(M)
		return
	console_print("CIPHER LOCK: [CYBER_MIL_CODE_LEN] digits, 1-[CYBER_MIL_CODE_MAX]. Attempts left: [M.attempts]. Recovered: [M.cipher_mask()]", "#ffd23f")
	console_print("CRACK &lt;code&gt;. LOCKED = right digit, right place. SHIFTED = right digit, wrong place.", "#ffd23f")
	sound_to(src, sound('sound/machines/defib_charge.ogg', volume = 25))

/datum/cyber_fortress/military/proc/cipher_mask()
	var/list/out = list()
	for (var/i = 1 to CYBER_MIL_CODE_LEN)
		out += known[i] ? "[known[i]]" : "_"
	return jointext(out, " ")

/mob/observer/cyberspace/proc/milbase_list(datum/cyber_fortress/military/M)
	console_print("VAULT OPEN. TAKE &lt;n&gt; and hold still for [CYBER_MIL_TAKE_TIME / 10]s. Deck cache [length(deck?.loot)]/[CYBER_MIL_LOOT_MAX].", "#ffd23f")
	for (var/i = 1 to length(M.files))
		var/singleton/cyber_mil_file/F = M.files[i]
		console_print("  [i]. [F.name]", "#ffffff")

/// Ядро рядом, раннер внутри, сегмент жив. Иначе -- ошибка в консоль и null.
/mob/observer/cyberspace/proc/at_milbase()
	var/datum/cyber_fortress/military/M = web.milbase
	if (!M || !M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		console_error("No military core within reach.")
		return null
	return M

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("crack")
			console_crack(jointext(args_list, ""))
			return TRUE
		if ("take")
			console_take(length(args_list) ? text2num(args_list[1]) : 0)
			return TRUE
	return ..()

/mob/observer/cyberspace/proc/console_crack(guess)
	var/datum/cyber_fortress/military/M = at_milbase()
	if (!M)
		return
	if (M.unlocked)
		milbase_list(M)
		return
	var/list/digits = list()
	for (var/i = 1 to length(guess))
		var/n = text2num(copytext(guess, i, i + 1))
		if (isnum(n) && n >= 1 && n <= CYBER_MIL_CODE_MAX)
			digits += n
	if (length(digits) != CYBER_MIL_CODE_LEN || length(guess) != CYBER_MIL_CODE_LEN)
		console_error("Usage: crack &lt;[CYBER_MIL_CODE_LEN] digits, 1-[CYBER_MIL_CODE_MAX]&gt;")
		return
	// быки и коровы: сначала точные, потом общие без точных
	var/locked = 0
	var/common = 0
	for (var/i = 1 to CYBER_MIL_CODE_LEN)
		if (digits[i] == M.code[i])
			locked++
	for (var/n = 1 to CYBER_MIL_CODE_MAX)
		var/a = 0
		var/b = 0
		for (var/i = 1 to CYBER_MIL_CODE_LEN)
			a += (digits[i] == n)
			b += (M.code[i] == n)
		common += min(a, b)
	if (locked == CYBER_MIL_CODE_LEN)
		milbase_unlock(M)
		return
	M.attempts--
	if (deck)
		deck.heat = min(deck.max_heat, deck.heat + 6)
	console_print("[jointext(digits, " ")]  ::  [locked] LOCKED  [common - locked] SHIFTED  ::  attempts left [M.attempts]", "#ffd23f")
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 25))
	cyber_ring(M.core, CYBER_COLOR_MIL, 4, 5)
	if (M.attempts <= 0)
		console_error("CIPHER LOCKOUT.")
		cyber_title("LOCKOUT", "INTRUDER CONFIRMED // ERASING", CYBER_COLOR_MIL)
		M.collapse("LOCKOUT. ERASING.")
		return
	if (!(M.attempts % 3))   // каждая третья ошибка будит охотников
		M.alarmed -= "\ref[src]"
		M.alarm(src)

/mob/observer/cyberspace/proc/milbase_unlock(datum/cyber_fortress/military/M)
	M.unlocked = TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(M.core, "#ffd23f", 9, 10)
		if (R.z == z && get_dist(R, M.core) <= 10)
			R.cyber_title("VAULT OPEN", M.name, "#ffd23f")
			sound_to(R, sound('sound/machines/BoltsUp.ogg', volume = 45))
		R.refresh_view(TRUE)
	system_voice("military_open", TRUE)
	milbase_list(M)
	log_and_message_admins("cracked a military data segment ([M.name]) in cyberspace.", src)

/mob/observer/cyberspace/proc/console_take(index)
	var/datum/cyber_fortress/military/M = at_milbase()
	if (!M)
		return
	if (!M.unlocked)
		console_error("The vault is sealed. CRACK the cipher first.")
		return
	if (mil_taking)
		console_error("A transfer is already running.")
		return
	if (!deck || length(deck.loot) >= CYBER_MIL_LOOT_MAX)
		console_error("The deck cache is full ([CYBER_MIL_LOOT_MAX]). Write it to a drive first.")
		return
	if (!isnum(index) || index < 1 || index > length(M.files) || index != round(index))
		console_error("Usage: take &lt;1-[length(M.files)]&gt;")
		return
	mil_taking = M.files[index]
	mil_base = M
	mil_take_until = world.time + CYBER_MIL_TAKE_TIME
	console_print("EXFILTRATING [uppertext(mil_taking.name)]... stay near the core for [CYBER_MIL_TAKE_TIME / 10]s.", "#ffd23f")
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
		data_stream_fx(M.core, "#ffd23f")
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
		addtimer(new Callback(src, PROC_REF(mil_take_step)), 1 SECOND)
		return
	var/singleton/cyber_mil_file/F = mil_taking
	mil_taking = null
	mil_base = null
	M.files -= F
	deck.loot += F
	deck.offer_loot_verb()
	cyber_title("ACQUIRED", uppertext(F.name), "#ffd23f")
	command_flash()
	sound_to(src, sound('sound/machines/synth_yes.ogg', volume = 40))
	console_print("[F.name] is in your deck cache. Leave CLEANLY: a torn link corrupts it. Then take a data disk or crystal in hand and use \"Write Stolen Data\" (Object tab).", CYBER_COLOR_LINKED)
	log_and_message_admins("stole the military blueprint '[F.name]' from cyberspace.", src)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.refresh_view(TRUE)
	if (!length(M.files))
		M.expire = min(M.expire, world.time + 20 SECONDS)   // хранилище пусто: пора бежать

/// Сегмент схлопнулся вместе с раннером.
/mob/observer/cyberspace/proc/mil_backlash()
	cyber_title("BACKLASH", "SEGMENT ERASED WITH YOU INSIDE", "#ffffff")
	purge_flash()
	cyber_shake(8, 14)
	sound_to(src, sound('sound/effects/EMPulse.ogg', volume = 50))
	if (deck)
		deck.heat = min(deck.max_heat, deck.heat + 50)
		deck.take_internal_damage(15)
	var/mob/living/carbon/human/H = body
	if (istype(H))
		H.adjustBrainLoss(10)
	console_error("BACKLASH: the segment burned out around you.")

/mob/observer/cyberspace/console_help()
	. = ..()
	if (web.milbase)
		console_print("MILITARY SEGMENT: access | crack &lt;code&gt; | take &lt;n&gt;", CYBER_COLOR_MIL)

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
		for (var/singleton/cyber_mil_file/F in deck.loot.Copy())
			if (prob(50))
				deck.loot -= F
				if (body)
					to_chat(body, SPAN_DANGER("The torn link shreds a stolen file in your deck: [F.name]."))
	return ..()

/// Дать хозяину деки действие записи (дека -- имплант или в кресле сисопа).
/obj/item/organ/internal/augment/active/cyberdeck/proc/offer_loot_verb()
	var/mob/living/carbon/human/H = owner
	if (!istype(H))
		var/obj/structure/bed/chair/office/netrunner/N = loc
		if (istype(N))
			H = N.buckled_mob
	if (istype(H))
		H.verbs |= /mob/living/carbon/human/proc/cyber_write_loot

/mob/living/carbon/human/proc/cyber_write_loot()
	set name = "Write Stolen Data"
	set category = "Object"
	set desc = "Write blueprints from your deck cache to a data disk or crystal in your hand."

	var/obj/item/organ/internal/augment/active/cyberdeck/deck = get_cyberdeck()
	if (!deck || !length(deck.loot))
		to_chat(src, SPAN_NOTICE("Your deck cache is empty."))
		if (deck)
			verbs -= /mob/living/carbon/human/proc/cyber_write_loot
		return
	if (incapacitated())
		return
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = get_active_hand()
	if (!istype(drive))
		drive = get_inactive_hand()
	if (!istype(drive))
		to_chat(src, SPAN_WARNING("Hold a data disk or a data crystal."))
		return
	visible_message(SPAN_NOTICE("[src] presses \the [drive] to their temple. Something behind the skin clicks."), SPAN_NOTICE("You press \the [drive] to your temple and start the transfer."))
	playsound(src, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	if (!do_after(src, 4 SECONDS, drive) || QDELETED(drive) || QDELETED(deck) || drive.loc != src)
		return
	var/written = 0
	for (var/singleton/cyber_mil_file/F in deck.loot.Copy())
		var/datum/design/D = F.get_design()
		var/datum/computer_file/binary/design/copy = D.file.clone()
		if (!drive.save_file(copy))
			qdel(copy)
			to_chat(src, SPAN_WARNING("\The [drive] refuses [F.name]: no space ([CYBER_MIL_FILE_SIZE] GQ needed) or write protection."))
			continue
		deck.loot -= F
		written++
		to_chat(src, SPAN_NOTICE("Written: <b>[F.name]</b>."))
	if (written)
		playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)
		log_and_message_admins("wrote [written] stolen military blueprint\s to \the [drive].", src)
	if (!length(deck.loot))
		verbs -= /mob/living/carbon/human/proc/cyber_write_loot


// ---------------------------------------------------------------------------
// DECRYPT: инструмент кибертехника против военных сегментов
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/decrypt
	name = "DECRYPT"
	desc = "Cybertech only. Next to military ICE it opens one block without raising the alarm. At a military core it recovers one digit of the cipher."
	heat = 30
	cooldown = 25 SECONDS
	command = "decrypt"
	usage = "decrypt"

/// Блок военного льда вплотную: сначала прямо по взгляду, потом любой соседний по стороне.
/singleton/cyber_script/tech/decrypt/proc/ice_block(mob/observer/cyberspace/user)
	for (var/d in list(user.dir) + GLOB.cardinal)
		var/turf/T = get_step(user, d)
		if (T && user.web.ice_level(T) == 4)
			return T

/singleton/cyber_script/tech/decrypt/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (!M)
		return "DECRYPT: no military segment in the Web."
	if (M.contains(user) && get_dist(user, M.core) <= CYBER_ACCESS_RANGE)
		if (M.unlocked)
			return "The cipher is already broken."
		if (!(0 in M.known))
			return "Every digit is recovered: CRACK [jointext(M.known, "")]."
		return null
	return ice_block(user) ? null : "DECRYPT: stand next to military ICE or at the core."

/singleton/cyber_script/tech/decrypt/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (M.contains(user) && get_dist(user, M.core) <= CYBER_ACCESS_RANGE)
		var/list/blank = list()
		for (var/i = 1 to CYBER_MIL_CODE_LEN)
			if (!M.known[i])
				blank += i
		var/slot = pick(blank)
		M.known[slot] = M.code[slot]
		user.data_stream_fx(M.core, "#5affc8", 8)
		sound_to(user, sound('sound/machines/triple_beep.ogg', volume = 30))
		user.console_print("DECRYPT: cipher [M.cipher_mask()]", "#5affc8")
		return
	var/turf/T = ice_block(user)
	user.web.ice_damage -= T
	user.web.melt_ice(T, CYBER_MIL_OPEN_TIME)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.ice_shatter_fx(T)
		R.refresh_view(TRUE)
	sound_to(user, sound('sound/effects/phasein.ogg', volume = 25))
	user.console_print("DECRYPT: a silent gap in the ICE for [CYBER_MIL_OPEN_TIME / 10]s. Nobody heard it.", "#5affc8")

#undef CYBER_MIL_FIRST_MIN
#undef CYBER_MIL_FIRST_MAX
#undef CYBER_MIL_GAP_MIN
#undef CYBER_MIL_GAP_MAX
#undef CYBER_MIL_LIFE
#undef CYBER_MIL_RADIUS
#undef CYBER_MIL_KILLERS
#undef CYBER_MIL_ALARM_GAP
#undef CYBER_MIL_ATTEMPTS
#undef CYBER_MIL_CODE_LEN
#undef CYBER_MIL_CODE_MAX
#undef CYBER_MIL_TAKE_TIME
#undef CYBER_MIL_FILE_SIZE
#undef CYBER_MIL_LOOT_MAX
#undef CYBER_MIL_OPEN_TIME
