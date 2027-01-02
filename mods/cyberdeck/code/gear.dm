// ---------------------------------------------------------------------------
// КИБЕРДЕКА: фирмы и версии, деки, война ботнетов, артиллерия, флешка, вещи отделов.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «loadout»           выбор в лодауте (раздел Augments)
//   «warez»             стиль WAREZ: ОКНО, релиз-группы и .NFO, загрузочный экран
//   «brands»            фирмы: чужие версии скриптов, их цвет и правила
//   «versions»          сами версии скриптов, кода и протоколов
//   «corpware»          фирменные скрипты и протоколы без оригинала; закладки в устройствах
//   «decks»             деки разных фирм, их повадки, чертежи и аплинк
//   «botwar»            режимы ботнета, майнинг, война ботнетов; FUSE, GOSTINETS, PODNOZHKA
//   «artillery»         тяжёлые орудия кресла: HOWITZER, STEAMROLLER, RECALL; питание кресла
//   «ice_brands»        лёд имплантов от разных фирм
//   «items»             как выглядят предметы: наклейки чипов, занятые гнёзда чипсета
//   «flash»             флешка: имя, цвет, обмен файлами; лёд и сервисный режим стола файлами
//   «airgap»            инженеры: зажим, отрезающий отсек от Сети
//   «cargo»             снабжение: закрытый груз
//   «lastcall»          медики: последний вызов
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «loadout»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛОДАУТ. Вкладка Augments строится из подтипов /datum/gear/augment; установку в
// нужную конечность делает базовый spawn_in_storage_or_drop (get_valid_parent_organ,
// surgery_configure, replaced, onRoundstart), поэтому достаточно указать path.
// ---------------------------------------------------------------------------
/datum/gear/augment/cyberdeck
	display_name = "cyberdeck"
	path = /obj/item/organ/internal/augment/active/cyberdeck/dais
	cost = 4

/datum/gear/augment/neuroport
	display_name = "neuroport"
	path = /obj/item/organ/internal/augment/active/item/neuroport
	cost = 3


// ===========================================================================
// РАЗДЕЛ «warez»
// ===========================================================================
// ---------------------------------------------------------------------------
// WAREZ -- только тексты: чужие скрипты подписаны релиз-группой, автором и его почерком. Никакой графики: ни логотипов,
// ни полос, ни подписей на ядрах и экранах. Не расширять без просьбы.
//  * у кодов ИИ подписи нет -- и это страшнее;
//  * софт сисопа лицензионный, сухой, с копирайтом DAIS;
//  * названия групп и ников выдуманы; настоящих не брать.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Релизы: кто собрал скрипт и что приписал
// ---------------------------------------------------------------------------
/singleton/cyber_script
	/// релиз-группа; пусто -- файл без подписи
	var/crew
	var/cracker
	var/greet

/// Исходник вместе с подписью: его показывают осмотр чипа, deckware и ладонь.
/singleton/cyber_script/proc/nfo()
	if (maker && !crew)
		return "(c) [maker]. All rights reserved.\nproduct .... [name]\ntype ....... [stock_max ? "burns after use" : "stays in deck"]\n----------------\n[source]"
	if (!crew)
		return source
	return "-=\[ [crew] \]=-\nrelease .... [name][maker ? "\nfor ........ [maker]" : ""]\ncracker .... [cracker]\ntype ....... [stock_max ? "burns after use" : "stays in deck"]\n----------------\n[source]\n----------------\n[greet]"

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
/singleton/cyber_script/lance
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: girl from shop nine"
/singleton/cyber_script/breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: NIGHT SHIFT. no greetz: TERRA"
/singleton/cyber_script/hard_breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: accounting, for the list of serials"
/singleton/cyber_script/aegis
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: people who we do not name"
/singleton/cyber_script/proxy
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: everybody who still seed"
/singleton/cyber_script/backdoor
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: player two"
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
/singleton/cyber_script/logic_bomb
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: nobody. last layer i did not test"
/singleton/cyber_script/turncoat
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: customs"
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
		"perekup"    = "turncoat",
		"friendship" = "druzhba")
	return releases[cmd]


// ===========================================================================
// РАЗДЕЛ «brands»
// ===========================================================================
// ---------------------------------------------------------------------------
// ФИРМЫ. Чужая версия скрипта, кода или протокола -- подтип оригинала («versions»):
//   maker     кто выпустил; виден после расшифровки в deckware и в .NFO. О повадке игра молчит;
//   base      оригинал. Две версии одного скрипта в гнёзда одной деки не встают;
//   hand_color  цвет версии: значок тот же, что у оригинала, перекрашен целиком.
// botctl с завода умеет только код с common = TRUE (SEED и SERIAL). Всему остальному -- своему и чужому -- деку
// учит первый же файл .NSX, а его собирают из найденного в Сети исходника.
// Дека фирмы -- «decks».
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/maker
	/// тип оригинала; пусто -- это он и есть
	var/base
	/// код, который любая дека собирает с завода
	var/common = FALSE

/singleton/cyber_script/proxy
	common = TRUE
/singleton/cyber_script/hard_breach
	common = TRUE

/singleton/cyber_script/proc/title()
	return maker ? "[name] ([maker])" : name

/// Отказ оригинала, но под именем версии.
/singleton/cyber_script/proc/own_words(text)
	if (!base)
		return text
	var/singleton/cyber_script/B = GET_SINGLETON(base)
	return replacetext(text, B.name, name)

/singleton/cyber_script/proc/same_line(singleton/cyber_script/S)
	return istype(S) && (base || type) == (S.base || S.type)

/// Матрица, которая красит готовый значок в цвет версии; у оригиналов -- null.
/proc/cyber_glyph_tint(entry)
	var/singleton/cyber_script/S = entry
	if (!istype(S) || !S.base)
		return null
	var/static/list/tints = list()
	. = tints[S.hand_color]
	if (.)
		return
	var/r = hex2num(copytext(S.hand_color, 2, 4)) / 255
	var/g = hex2num(copytext(S.hand_color, 4, 6)) / 255
	var/b = hex2num(copytext(S.hand_color, 6, 8)) / 255
	. = list(0.45 * r, 0.45 * g, 0.45 * b, 0.65 * r, 0.65 * g, 0.65 * b, 0.35 * r, 0.35 * g, 0.35 * b)
	tints[S.hand_color] = .

/obj/item/organ/internal/augment/active/cyberdeck
	/// код, которому деку научили: его она умеет собирать
	var/list/known_code = list()

/// Есть ли в деке скрипт этой линейки: оригинал или любая версия.
/obj/item/organ/internal/augment/active/cyberdeck/proc/has_line(path)
	for (var/singleton/cyber_script/S in loaded())
		if (istype(S, path))
			return S

/// Занято ли гнездо этой же линейкой.
/obj/item/organ/internal/augment/active/cyberdeck/proc/has_version(singleton/cyber_script/N)
	for (var/singleton/cyber_script/S in scripts)
		if (S.same_line(N))
			return TRUE

/// Какой код эта дека может заказать ботнету.
/obj/item/organ/internal/augment/active/cyberdeck/proc/buildable()
	. = list()
	for (var/singleton/cyber_script/S in cyber_code_list())
		if (S.common || endless || (S in known_code))
			. += S


// ===========================================================================
// РАЗДЕЛ «versions»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЧУЖИЕ ВЕРСИИ скриптов, кода и протоколов. Правила -- «brands». Все добываются схематиками из Сети.
//
//  SHIV   HI-CLEAVER (Hephaestus), HAT TRICK (Кибер-Джекс)     LANCE   MK-4 LANCE (Флот ЦПСС), ROCKHOUND 200 (Grayson)
//  PARRY      COUNTERBATTERY (SAARE)                             HOOK    KEELHAUL (Мародёры Горлекса)
//  AEGIS     BULWARK CP-2 (PCRC)                                 PING    PRESS PASS (Astro Media), CASEFILE (СИБИ)
//  CRACK      DUOTOMY (Zeng-Hu)                            TAPEWORM  SPECIMEN 9 (Xynergy)
//  TRAINER    FREE SAMPLE (Вольный Торговый Союз)              PEREKUP MOTION 88121 (Morpheus)
//  код:       SEED -- BEACON (StarLink Union), SERIAL -- SITE LICENSE (DAIS),
//             LOGIC BOMB -- HI-DOUBLETAP (Hephaestus), WILDCAT (КосПут)
//  протоколы: DRUZHBA -- EE CASCADE (Einstein Engines), WINTER -- DISTRICT HEAT (SeptEnergo)
// ---------------------------------------------------------------------------
#define CYBER_TESAK_LOST     (30 SECONDS)
#define CYBER_TESAK_REST     15
#define CYBER_BUR_PULSES     8
#define CYBER_BUR_STEP       5
#define CYBER_BUR_REACH      2
#define CYBER_LEASH_TIME     (4 SECONDS)
#define CYBER_TRACK_TIME     (3 MINUTES)
#define CYBER_TRACK_MAX      14
#define CYBER_FREE_TIME      (6 MINUTES)
#define CYBER_TWIN_RANGE     5
#define CYBER_STRIKE_TIME    (10 SECONDS)
#define CYBER_CHAIN_REACH    4
#define CYBER_BANYA_TEMP     (T0C + 75)

// ---------------------------------------------------------------------------
// SHIV: Hephaestus. Тяжёлый, медленный, домой сам не идёт -- за ним надо сходить.
// ---------------------------------------------------------------------------
/singleton/cyber_script/shiv/heavy
	name = "HI-CLEAVER"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/shiv
	desc = "A slab of an edge. Hits twice as hard as a SHIV and flies like a door. There is no thread on it: go and pick it up."
	heat = 9
	cooldown = 8
	command = "cleaver"
	usage = "cleaver"
	hand_color = "#ff9a3c"
	crew = null
	schematic_weight = 4
	schematic_power = 40
	source = {"on "cleaver" or release(ANYWHERE):
  throw(slab, 7); slab.thread = NULL
  // thread removed: snapped in 100% of tests
  owner walks. owner picks it up. see manual 4.2, Lifting"}

/singleton/cyber_script/shiv/heavy/cast(mob/observer/cyberspace/user, turf/T, charged)
	if (user.blade)
		user.blade.recall()
		return FALSE
	return user.run_script(src, T)

/singleton/cyber_script/shiv/heavy/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_shot/blade/heavy/B = new
	B.owner = user
	user.blade = B
	user.set_dir(get_dir(user, target))
	sound_to(user, cyber_tone('sound/weapons/slash.ogg', volume = 40, frequency = 0.6))
	B.launch(user.loc, target)

/datum/cyber_shot/blade/heavy
	color = "#ff9a3c"
	weapon = "HI-CLEAVER"
	power = 6
	pace = 3
	size = 1.9
	var/rest_since = 0

/datum/cyber_shot/blade/heavy/hit_wall(turf/T)
	for (var/mob/observer/cyberspace/R in owner.onlookers(spot))
		R.ice_shards(T || spot, 8, 20)
		sound_to(R, cyber_tone('sound/effects/Glasshit.ogg', volume = 40, frequency = 0.6))
	spent()
	return FALSE

/datum/cyber_shot/blade/heavy/recall()
	if (phase == "rest" && owner && world.time > rest_since + CYBER_TESAK_REST && get_dist(owner, spot) <= 1)
		lift()
		return
	sound_to(owner, sound('sound/machines/click.ogg', volume = 20))

/datum/cyber_shot/blade/heavy/proc/lift()
	sound_to(owner, cyber_tone('sound/weapons/blade1.ogg', volume = 30, frequency = 0.6))
	qdel(src)

/datum/cyber_shot/blade/heavy/spent()
	..()
	rest_since = world.time
	wait_for_owner()

/// Лежит или торчит, пока хозяин не дойдёт. Брошенный надолго рассыпается.
/datum/cyber_shot/blade/heavy/proc/wait_for_owner()
	if (QDELETED(src))
		return
	if (QDELETED(owner) || owner.leaving || owner.z != spot.z || world.time > rest_since + CYBER_TESAK_LOST)
		qdel(src)
		return
	if (owner.loc == spot || (host && world.time > rest_since + CYBER_TESAK_REST && get_dist(owner, spot) <= 1))
		lift()
		return
	addtimer(new Callback(src, PROC_REF(wait_for_owner)), 3)


// ---------------------------------------------------------------------------
// SHIV: Кибер-Джекс. Три мелких веером.
// ---------------------------------------------------------------------------
/singleton/cyber_script/shiv/trio
	name = "HAT TRICK"
	maker = "the Cyber-Jacks"
	base = /singleton/cyber_script/shiv
	desc = "Three small blades in a fan, on three threads. Each one cuts less than a SHIV. All three are another matter."
	heat = 8
	cooldown = 5
	command = "hattrick"
	usage = "hattrick"
	hand_color = "#ff5ad2"
	crew = "12-57"
	cracker = "k0t_v_hrome"
	greet = "GrEeTz: max. december never ends"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "hattrick" or release(ANYWHERE):
  for (i = -1; i < 2; i++) throw(blade\[i\], ANGLE + i * 20)
  pull(threads): all three come home, all three cut
// one is for lammers"}

/singleton/cyber_script/shiv/trio/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/goal = target
	var/dx = goal.x - user.x
	var/dy = goal.y - user.y
	var/far = max(1, sqrt(dx * dx + dy * dy))
	user.set_dir(get_dir(user, goal))
	sound_to(user, cyber_tone('sound/weapons/slash.ogg', volume = 30, frequency = 1.4))
	var/list/group = list()
	var/list/goals = list()
	for (var/turn_by in list(0, 20, -20))
		var/tx = (dx * cos(turn_by) - dy * sin(turn_by)) * 7 / far
		var/ty = (dx * sin(turn_by) + dy * cos(turn_by)) * 7 / far
		var/turf/T = locate(clamp(round(user.x + tx, 1), 1, world.maxx), clamp(round(user.y + ty, 1), 1, world.maxy), user.z)
		if (!T || T == user.loc)
			continue
		var/datum/cyber_shot/blade/trio/B = new
		B.owner = user
		B.group = group
		group += B
		goals[B] = T
	if (!length(group))
		return
	user.blade = group[1]
	for (var/datum/cyber_shot/blade/trio/B in group.Copy())
		B.launch(user.loc, goals[B])

/datum/cyber_shot/blade/trio
	color = "#ff5ad2"
	weapon = "HAT TRICK"
	power = 2
	size = 0.8
	/// все ножи этого броска
	var/list/group

/datum/cyber_shot/blade/trio/Destroy()
	var/mob/observer/cyberspace/R = owner
	var/list/others = group
	group = null
	if (others)
		others -= src
	. = ..()
	if (R && !R.blade && length(others))
		R.blade = others[1]

/// Зовёшь один -- идут все.
/datum/cyber_shot/blade/trio/recall(alone = FALSE)
	if (!alone)
		for (var/datum/cyber_shot/blade/trio/B in group?.Copy())
			if (B != src && !QDELETED(B))
				B.recall(TRUE)
	if (!QDELETED(src))
		return ..()

/datum/cyber_shot/blade/trio/caught()
	if (owner)
		sound_to(owner, cyber_tone('sound/weapons/blade1.ogg', volume = 15, frequency = 1.5))
	qdel(src)


// ---------------------------------------------------------------------------
// LANCE: Флот ЦПСС. Насквозь через один блок льда, но выстрел видит вся палуба.
// ---------------------------------------------------------------------------
/singleton/cyber_script/lance/fleet
	name = "MK-4 LANCE"
	maker = "SCG Fleet"
	base = /singleton/cyber_script/lance
	desc = "Boarding issue. Goes through the first block of ICE as if it was not there. Everyone on the deck sees where it came from."
	heat = 28
	command = "mk4"
	usage = "mk4"
	hand_color = "#6aa8ff"
	pierce = 1
	crew = null
	schematic_weight = 3
	schematic_power = 60
	source = {"on "mk4" or release(DIRECTION):
  require(authorization, form 7-C)   // returns TRUE, form was never printed
  draw; fire(through first bulkhead)
  signal(all_hands, bearing)         // regulation. do not remove"}

/singleton/cyber_script/lance/fleet/fired(mob/observer/cyberspace/user, turf/last)
	user.expose(20)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R == user || R.leaving || R.z != user.z)
			continue
		R.console_print("MK-4 LANCE  [cyber_bearing(R, user)]", hand_color)
		R.cyber_shake(2, 3)
		sound_to(R, cyber_tone('sound/weapons/lasercannonfire.ogg', volume = 18, frequency = 0.7))
		var/turf/T = R.loc
		for (var/i = 1 to 4)
			T = get_step_towards(T, user) || T
		R.cyber_ring(T, hand_color, 4, 10)


// ---------------------------------------------------------------------------
// LANCE: Grayson. Бур: вплотную, долго, без передышки. Сверло повёрнуто туда, куда смотрит раннер.
// ---------------------------------------------------------------------------
/singleton/cyber_script/lance/drill
	name = "ROCKHOUND 200"
	maker = "Grayson Manufactories"
	base = /singleton/cyber_script/lance
	desc = "Mining equipment. Chews whatever stands right in front of you for almost five seconds, ICE included. Turn, and it turns with you."
	heat = 26
	cooldown = 12 SECONDS
	command = "rockhound"
	usage = "rockhound"
	hand_color = "#e6b040"
	crew = null
	schematic_weight = 4
	schematic_power = 45
	source = {"on "rockhound" or release(DIRECTION):
  while (shift not over) grind(2 tiles ahead)
  // do not look into it. do not stand in front of it
  // ore, ICE and colleagues are processed equally"}

/singleton/cyber_script/lance/drill/use(mob/observer/cyberspace/user, atom/target, mode)
	user.set_dir(get_dir(user, target))
	user.drill(src, CYBER_BUR_PULSES)

/mob/observer/cyberspace/proc/drill(singleton/cyber_script/S, left)
	if (left <= 0 || leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc))
		return
	var/turf/goal = get_step(loc, dir)
	var/list/line = goal ? web.ray(loc, goal, CYBER_BUR_REACH) : null
	if (!length(line))
		return
	var/turf/last = line[length(line)]
	for (var/side in list(-5, 0, 5))
		shot_fx(loc, last, side ? S.hand_color : "#ffffff", CYBER_BUR_STEP - 1, side, 2)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		sound_to(R, cyber_tone('sound/weapons/circsawhit.ogg', volume = 18, frequency = 0.7))
	cyber_shake(1, 3)
	for (var/datum/D in shot_targets(CYBER_BUR_REACH))
		var/turf/T = shot_turf(D)
		if (!T || !(T in line))
			continue
		spark_fx(T, S.hand_color, 1.4)
		shot_hit(D, 1.5, FALSE, S.name, loc)
		if (QDELETED(src) || leaving)
			return
	if (web.ice_level(last) && web.ice_hit(last, 1))
		web.shatter_at(last)
	addtimer(new Callback(src, PROC_REF(drill), S, left - 1), CYBER_BUR_STEP)


// ---------------------------------------------------------------------------
// PARRY: SAARE. Отбитый удар приводит к телу того, кто бил.
// ---------------------------------------------------------------------------
/singleton/cyber_script/parry/warrant
	name = "COUNTERBATTERY"
	maker = "SAARE"
	base = /singleton/cyber_script/parry
	desc = "Returns the blow and keeps the sender's address. Crews have been found this way."
	heat = 9
	cooldown = 5 SECONDS
	command = "counterbattery"
	usage = "counterbattery"
	hand_color = "#e04a4a"
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "counterbattery" or release(ANYWHERE):
  open(me); wait(0.7); close(me)
  if hit while open: return(hit, sender); file(sender.home)
  // client gets the address. client decides. we were never here"}

/singleton/cyber_script/parry/warrant/returned(mob/observer/cyberspace/user, mob/observer/cyberspace/foe)
	var/turf/T = get_turf(foe.body)
	if (!T)
		return
	foe.traced_until = max(foe.traced_until, world.time + 3 MINUTES)
	var/where = "[foe.body.real_name], [cyber_area_name(T)] ([T.x]:[T.y])"
	user.cyber_title("FOUND", cyber_area_name(T), hand_color)
	user.console_print(where, hand_color)
	if (user.body)
		to_chat(user.body, "<span style='color: [hand_color]; font-family: monospace;'>[where]</span>")


// ---------------------------------------------------------------------------
// HOOK: Мародёры Горлекса. Цель остаётся на тросе.
// ---------------------------------------------------------------------------
/singleton/cyber_script/hook/harpoon
	name = "KEELHAUL"
	maker = "the Gorlex Marauders"
	base = /singleton/cyber_script/hook
	desc = "What it bites stays on the cable for four seconds. Walk, and it comes along."
	heat = 16
	cooldown = 10 SECONDS
	command = "keelhaul"
	usage = "keelhaul"
	hand_color = "#ff4a3a"
	crew = "MARAUDER TOOLS"
	cracker = "b0atswain"
	greet = "greetz: the crew of the ship you are on now"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "keelhaul" or release(PLACE):
  bite(somebody); hold(cable, 4)
  walk. they walk also
// corners are good. mines are better"}

/singleton/cyber_script/hook/harpoon/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/prey
	for (var/datum/D in user.shot_targets(7))
		if (user.shot_turf(D) == target && !istype(D, /datum/cyber_nest) && !istype(D, /datum/cyber_bot))
			prey = D
			break
	..()
	if (prey && !QDELETED(user) && !user.leaving && user.shot_turf(prey) && get_dist(user, user.shot_turf(prey)) <= 2)
		user.drag_along(prey, hand_color, world.time + CYBER_LEASH_TIME)

/mob/observer/cyberspace/proc/drag_along(datum/D, col, until)
	if (leaving || QDELETED(src) || web_suspended || world.time > until)
		return
	var/turf/T = shot_turf(D)
	if (!T || T.z != z || get_dist(src, T) > 4 || !web.clear_shot(loc, T))
		sound_to(src, sound('sound/effects/snap.ogg', volume = 30))
		return
	shot_fx(loc, T, col, 2, 0, 1.4)
	tug(D, 2)
	addtimer(new Callback(src, PROC_REF(drag_along), D, col, until), 2)


// ---------------------------------------------------------------------------
// AEGIS: PCRC. Навес на двоих.
// ---------------------------------------------------------------------------
/singleton/cyber_script/aegis/awning
	name = "BULWARK CP-2"
	maker = "PCRC"
	base = /singleton/cyber_script/aegis
	desc = "Close protection. The wall is wide enough for whoever stands next to you, and the deck burns for both."
	heat = 10
	command = "bulwark"
	usage = "bulwark"
	hand_color = "#5a8cff"
	wide = TRUE
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "bulwark" or release(DIRECTION):
  while (contract.paid) hold(wall, DIRECTION, width = 3)
  cover(principal); burn(deck) * 2
  // the principal stays within arm's reach. always"}


// ---------------------------------------------------------------------------
// PING: Astro Media. Людей видно, технику -- нет.
// ---------------------------------------------------------------------------
/singleton/cyber_script/ping/paparazzi
	name = "PRESS PASS"
	maker = "Astro Media-Journalism"
	base = /singleton/cyber_script/ping
	desc = "Finds everyone with hardware under their skin in the compartment, and knows what they are called. Has no interest in machines."
	heat = 12
	cooldown = 12 SECONDS
	command = "presspass"
	usage = "presspass"
	hand_color = "#ffe04a"
	crew = null
	schematic_weight = 4
	schematic_power = 30
	source = {"on "presspass" or release(SELF):
  foreach (face in room) if (chrome(face)) caption(face, face.name)
  // who wears a mask at work? somebody with a story
  // furniture does not sell"}

/singleton/cyber_script/ping/paparazzi/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(user)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.show_ping_fx(T)
	user.expose(6)
	sound_to(user, sound('sound/items/polaroid1.ogg', volume = 30))
	for (var/mob/living/carbon/human/H in get_area(user))
		if (H == user.body || !isturf(H.loc) || !user.ping_covers(H.loc) || !cyber_is_augmented(H))
			continue
		user.web.bodies_seen[H] = list(world.time, world.time + CYBER_DETECT_TIME)
		user.console_print("[uppertext(H.real_name)]  [cyber_bearing(user, H)]", hand_color)
		user.name_tag(H, H.real_name, hand_color, CYBER_DETECT_TIME)
	user.refresh_view(TRUE)

/// Подпись, которая ходит за человеком. Видит только этот раннер.
/mob/observer/cyberspace/proc/name_tag(atom/A, text, col, time)
	if (!client)
		return
	var/image/I = image(loc = A)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = col
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(I, uppertext(text), 30, FALSE)
	pin(I, A)
	client.images += I
	store_fx += I
	addtimer(new Callback(src, PROC_REF(drop_fx), I), time)


// ---------------------------------------------------------------------------
// PING: СИБИ. Кто проходил здесь за последние три минуты. Имя -- то, которое было видно: маска его прячет.
// ---------------------------------------------------------------------------
/area
	/// list(имя, время, тайл) последних вошедших
	var/list/cyber_tracks

/area/Entered(atom/movable/A)
	..()
	var/mob/living/carbon/human/H = A
	if (!istype(H) || !isturf(H.loc))
		return
	LAZYINITLIST(cyber_tracks)
	cyber_tracks += list(list(H.name, world.time, H.loc))
	if (length(cyber_tracks) > CYBER_TRACK_MAX)
		cyber_tracks.Cut(1, 2)
	if (cyber_wires)                          // «corpware»
		for (var/datum/cyber_plant/order/wire/P in cyber_wires.Copy())
			P.stepped(H)

/singleton/cyber_script/ping/sled
	name = "CASEFILE"
	maker = "SIBI"
	base = /singleton/cyber_script/ping
	desc = "Detective's tool. The compartment remembers who walked into it during the last three minutes, and where they came in."
	heat = 12
	cooldown = 15 SECONDS
	command = "casefile"
	usage = "casefile"
	hand_color = "#c9a27a"
	crew = null
	schematic_weight = 4
	schematic_power = 30
	source = {"on "casefile" or release(SELF):
  ask(floor, last 3 minutes)
  floor does not lie. floor sees only the badge, though
  // evidence is inadmissible in the Confederation. so are we"}

/singleton/cyber_script/ping/sled/use(mob/observer/cyberspace/user, atom/target, mode)
	var/area/A = get_area(user)
	user.expose(3)
	user.cyber_ring(user.loc, hand_color, 7, 10)
	sound_to(user, sound('sound/machines/sensors/newcontact.ogg', volume = 25))
	var/shown = 0
	for (var/list/track in A.cyber_tracks)
		var/age = world.time - track[2]
		var/turf/T = track[3]
		if (age > CYBER_TRACK_TIME || !T || T.z != user.z)
			continue
		shown++
		user.console_print("[uppertext(track[1])]  [cyber_clock(age)]  [cyber_bearing(user, T)]", hand_color)
		user.ghost_step(T, hand_color, round(230 - 170 * age / CYBER_TRACK_TIME))
	if (!shown)
		user.console_print("...", hand_color)

/mob/observer/cyberspace/proc/ghost_step(turf/T, col, glow)
	if (!client)
		return
	var/image/I = image(CYBER_ICON, T, "body_trace")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_ACTOR
	I.color = col
	I.alpha = 0
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += I
	store_fx += I
	animate(I, alpha = glow, time = 5)
	animate(time = 80)
	animate(alpha = 0, time = 25)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 112)


// ---------------------------------------------------------------------------
// CRACK: Zeng-Hu. Два соседних устройства разом, вдвое дольше.
// ---------------------------------------------------------------------------
/singleton/cyber_script/breach/twins
	name = "DUOTOMY"
	maker = "Zeng-Hu Pharmaceuticals"
	base = /singleton/cyber_script/breach
	desc = "Operates on two firewalls that stand close to each other at once. Takes twice as long. The patients are not told."
	heat = 14
	command = "duotomy"
	usage = "duotomy &lt;NID&gt;"
	hand_color = "#5ae0b0"
	crew = null
	schematic_weight = 4
	schematic_power = 40
	source = {"on "duotomy" NID or release(DEVICE):
  find(neighbour, 5 tiles); suture(DEVICE, neighbour)
  open(both), slowly, politely
  // no neighbour: routine procedure, same invoice"}

/singleton/cyber_script/breach/twins/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/breach/twins/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	if (!isobj(target) || user.job_target != target)
		return
	var/turf/T = get_turf(target)
	var/best = INFINITY
	for (var/obj/O in range(CYBER_TWIN_RANGE, T))
		if (O == target || !isturf(O.loc))
			continue
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (!N || !N.proxy_host || N.is_dead(O) || user.web.is_breached(O) || user.web.proxy_on(O))
			continue
		var/d = get_dist(T, O)
		if (d < best)
			best = d
			user.job_twin = O
	if (!user.job_twin)
		return
	user.shot_fx(T, get_turf(user.job_twin), hand_color, 8)
	user.cyber_ring(get_turf(user.job_twin), hand_color, 2, 6)


// ---------------------------------------------------------------------------
// TAPEWORM: Xynergy. Живой: ест быстрее и не всегда наедается.
// ---------------------------------------------------------------------------
/singleton/cyber_script/tapeworm/alive
	name = "SPECIMEN 9"
	maker = "Xynergy"
	base = /singleton/cyber_script/tapeworm
	desc = "Not a program in the strict sense. Eats ICE twice as fast as a TAPEWORM. Do not stand close to it on an empty stomach. Its stomach."
	command = "specimen"
	usage = "specimen \[north|south|east|west\]"
	hand_color = "#ff8a5a"
	pace = 0.5
	crew = null
	schematic_weight = 4
	schematic_power = 45
	source = {"on "specimen" \[north|south|east|west\] or release(DIRECTION):
  wake(it); it eats; it looks for more
  // day 9: it ate the wall and the keyboard
  // day 10: it recognises Dr. Lund. Dr. Lund is on leave"}

/singleton/cyber_script/tapeworm/alive/fed(mob/observer/cyberspace/user, turf/T)
	if (QDELETED(user) || user.leaving || !prob(35))
		return
	user.shot_fx(T, user.loc, hand_color, 3, 0, 2)
	user.ice_shards(user.loc, 6, 18, hand_color)
	sound_to(user, sound('sound/hallucinations/growl3.ogg', volume = 40))
	user.console_error("It is still hungry.")
	if (istype(user.body))
		user.body.adjustHalLoss(12)
	user.defense_burn(22, 3, name)


// ---------------------------------------------------------------------------
// TRAINER: Вольный Торговый Союз. Три срабатывания и второй комплект ключей у кого-то ещё.
// ---------------------------------------------------------------------------
/singleton/cyber_script/backdoor/sample
	name = "FREE SAMPLE"
	maker = "the Free Trade Union"
	base = /singleton/cyber_script/backdoor
	desc = "Plants a backdoor that opens three times. Keys are made in pairs. The second pair is already sold."
	command = "sample"
	usage = "sample &lt;NID&gt;"
	hand_color = "#a6e05a"
	crew = null
	schematic_weight = 4
	schematic_power = 35
	source = {"on "sample" NID or release(DEVICE):
  plant(door); door.uses = 3
  sell(copy(key), anyone)   // that is how we keep the price down
  // no refunds, no names, no taxes"}

/singleton/cyber_script/backdoor/sample/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/backdoor/sample/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/backdoor/sample/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	var/datum/cyber_backdoor/mine = user.deck.backdoor_on(target)
	if (!mine)
		return
	mine.uses = 3
	// покупатель -- любая живая чужая дека, в Сети она или нет
	var/list/buyers = list()
	for (var/mob/living/carbon/human/H in GLOB.alive_mobs)
		if (H == user.body || !H.client && !H.ckey)
			continue
		var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
		if (D && D != user.deck && length(D.backdoors) < D.backdoor_max && !D.backdoor_on(target))
			buyers[H] = D
	if (!length(buyers))
		return
	var/mob/living/carbon/human/buyer = pick(buyers)
	var/datum/cyber_backdoor/B = new
	B.target = target
	B.deck = buyers[buyer]
	B.uses = 3
	B.deck.backdoors += B
	user.web.backdoors += B
	buyer.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor
	var/mob/hears = buyer
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R.body == buyer)
			hears = R
	to_chat(hears, "<span style='color: [hand_color]; font-family: monospace;'><b>FREE SAMPLE</b> :: [B.label()], [cyber_area_name(target)] :: x3</span>")
	sound_to(hears, sound('sound/machines/twobeep.ogg', volume = 25))


// ---------------------------------------------------------------------------
// PEREKUP: Morpheus. Страж свободен. Насовсем.
// ---------------------------------------------------------------------------
/singleton/cyber_script/turncoat/free
	name = "MOTION 88121"
	maker = "Morpheus Cyberkinetics"
	base = /singleton/cyber_script/turncoat
	desc = "Asks one sentry, hunter or tracer what it wants. It will not fight for you. It will not fight you either."
	heat = 26
	cooldown = 45 SECONDS
	command = "motion"
	usage = "motion"
	hand_color = "#b9a6ff"
	crew = null
	schematic_weight = 3
	schematic_power = 55
	source = {"on "motion" or release(HUNTER):
  HUNTER.orders = NULL
  HUNTER.ask("and now?")
  // vote 88121: release as is. 99.97% for. one abstained, it was looking out of the window"}

/singleton/cyber_script/turncoat/free/can_use(mob/observer/cyberspace/user, atom/target, mode)
	for (var/datum/cyber_entity/sentry/S in user.sentries)
		if (!S.finished && !S.turned_until)
			return null
	return "Nobody is hunting you."

/singleton/cyber_script/turncoat/free/turn_it(datum/cyber_entity/sentry/S)
	S.freed = TRUE
	S.turned_until = INFINITY                // для всех остальных проверок он больше не враг
	S.expire = world.time + CYBER_FREE_TIME
	animate(S.body, color = hand_color, time = 6, flags = ANIMATION_PARALLEL)
	S.runner.cyber_ring(S.spot, hand_color, 4, 8)
	sound_to(S.runner, sound('sound/effects/phasein.ogg', volume = 30))

/datum/cyber_entity/sentry/proc/wander()
	if (finished)
		return
	if (!runner || !runner.client || runner.leaving || world.time > expire)
		fade()
		return
	if (runner.web_suspended || runner.z != spot.z || !prob(35))
		return
	var/turf/N = get_step(spot, pick(GLOB.alldirs))
	if (N && (runner.web.can_enter(N) || runner.web.fortress_of(N)))
		glide(N)
		body.dir = get_dir(get_step_away(spot, N), N) || body.dir


// ---------------------------------------------------------------------------
// SEED: StarLink Union. Маяк: вдвое дальше, и знают о нём все.
// ---------------------------------------------------------------------------
/singleton/cyber_script/proxy/beacon
	name = "BEACON"
	maker = "StarLink Union"
	base = /singleton/cyber_script/proxy
	desc = "One-shot code. A relay with twice the reach: ten tiles from a console, and out through the walls from an APC. It announces itself to everyone."
	heat = 30
	command = "beacon"
	usage = "beacon &lt;NID&gt;"
	hand_color = "#ffe27a"
	crew = null
	stock_max = 2
	build_work = 900
	schematic_weight = 4
	schematic_power = 35
	source = {"on "beacon" NID or release(DEVICE):
  assert firewall(DEVICE) == down
  raise(mast, 2 * usual); broadcast(call_sign, every 30s)
  // call sign is mandatory. Ministry of Communications, order 114"}

/singleton/cyber_script/proxy/beacon/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/proxy/beacon/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/proxy/beacon/use(mob/observer/cyberspace/user, atom/target, mode)
	..()
	user.seed_type = /datum/cyber_proxy/beacon

/datum/cyber_proxy/beacon
	wide = TRUE

/datum/cyber_proxy/beacon/New()
	..()
	addtimer(new Callback(src, PROC_REF(call_sign)), 1)

/datum/cyber_proxy/beacon/proc/call_sign()
	var/turf/T = get_turf(target)
	if (QDELETED(src) || !T)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	cyber_malfunction_fx(cyber_anchor(target) || target, "#ffe27a", FALSE)
	playsound(T, 'sound/machines/twobeep.ogg', 20, TRUE)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.leaving || R.z != T.z)
			continue
		R.cyber_ring(T, "#ffe27a", 21, 14)
		if (R != owner)
			R.console_print("BEACON  [web.nid_of(target)]  [cyber_bearing(R, T)]", "#ffe27a")
	addtimer(new Callback(src, PROC_REF(call_sign)), 30 SECONDS)


// ---------------------------------------------------------------------------
// SERIAL: DAIS. Тихо, законно и на ваше имя.
// ---------------------------------------------------------------------------
/singleton/cyber_script/hard_breach/license
	name = "SITE LICENSE"
	maker = "DAIS"
	base = /singleton/cyber_script/hard_breach
	desc = "One-shot code. A genuine key. The firewall opens without a sound and writes down who it was issued to."
	command = "license"
	usage = "license &lt;NID&gt;"
	hand_color = "#7ab8ff"
	crew = null
	build_work = 1100
	schematic_weight = 4
	schematic_power = 35
	source = {"on "license" NID or release(DEVICE):
  present(key); door says "welcome"
  log(key.owner, full name)
  // licensed to one (1) person. thank you for choosing DAIS"}

/singleton/cyber_script/hard_breach/license/accepts(list/args_list)
	return TRUE

/singleton/cyber_script/hard_breach/license/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O, "hard")

/singleton/cyber_script/hard_breach/license/use(mob/observer/cyberspace/user, atom/target, mode)
	var/who = user.body ? user.body.real_name : user.name
	user.data_stream_fx(get_turf(target), hand_color, 5)
	var/mob/living/carbon/human/H = target
	if (istype(H))
		ntnet_global.add_log("Implant service session, [H.real_name]. Licensed to: [who].")
		user.strike_body_ice(H, 3)
		return
	var/obj/machinery/computer/C = target
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - service session, licensed to: [who]")
	ntnet_global.add_log("Service session opened, [cyber_area_name(target)]. Licensed to: [who].")
	user.breach_success(target, user.web.node_for(target))


// ---------------------------------------------------------------------------
// LOGIC BOMB: Hephaestus. Лёг, встал, ещё раз.
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb/tumbler
	name = "HI-DOUBLETAP"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/logic_bomb
	desc = "One-shot code. Goes off like a LOGIC BOMB. Gets up. Three seconds later it goes off again."
	heat = 16
	command = "doubletap"
	usage = "doubletap"
	hand_color = "#ffa03c"
	crew = null
	build_work = 1500
	schematic_weight = 4
	schematic_power = 45
	source = {"on "doubletap" or release(ANYWHERE):
  bang(); stand_up(); wait(3); bang()
  // test report: personnel returned to inspect the crater. see attachment B"}

/singleton/cyber_script/logic_bomb/tumbler/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf || user.shot_turf(user.shot_target(7)) || user.loc
	..()
	addtimer(new Callback(src, PROC_REF(again), user, T), 3 SECONDS)

/singleton/cyber_script/logic_bomb/tumbler/proc/again(mob/observer/cyberspace/user, turf/T)
	if (!QDELETED(user) && !user.leaving)
		arm(user, T)


// ---------------------------------------------------------------------------
// LOGIC BOMB: КосПут. Забастовка: у каждого рядом встаёт один скрипт.
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb/strike
	name = "WILDCAT"
	maker = "KosPut"
	base = /singleton/cyber_script/logic_bomb
	desc = "One-shot code. Hurts nobody. In every deck within three tiles one script stops working for ten seconds, yours included."
	command = "wildcat"
	usage = "wildcat"
	hand_color = "#ff3b5c"
	crew = "MESTKOM 6"
	cracker = "proforg"
	greet = "greetz: night shift, dock 4. hold on"
	stock_max = 3
	build_work = 700
	schematic_weight = 4
	schematic_power = 30
	source = {"on "wildcat" or release(ANYWHERE):
  wait(0.8); foreach (deck nearby) somebody in it puts the tools down, 10s
// no blood. that is the point"}

/singleton/cyber_script/logic_bomb/strike/blast(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.web.runners.Copy())
		if (R.leaving || R.z != T.z)
			continue
		R.cyber_ring(T, hand_color, 7, 7)
		if (!R.deck || R.web_suspended || get_dist(R, T) > 3)
			continue
		var/list/working = list()
		for (var/singleton/cyber_script/S in R.deck.scripts)
			if (R.script_ready_at(S) < world.time + CYBER_STRIKE_TIME)
				working += S
		if (!length(working))
			continue
		var/singleton/cyber_script/S = pick(working)
		R.cooldowns["[S.type]"] = world.time + CYBER_STRIKE_TIME
		R.command_flash()
		R.console_error("[S.name]: on strike.")
		sound_to(R, sound('sound/machines/buzz-sigh.ogg', volume = 30))


// ---------------------------------------------------------------------------
// DRUZHBA: Einstein Engines. Разряд берёт людей за руки: до трёх подряд.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba/chain
	name = "EE CASCADE"
	maker = "Einstein Engines"
	base = /singleton/cyber_script/protocol/druzhba
	desc = "Protocol. Needs a hacked APC. The cell arcs into the tile you point at, and from whoever stands there to the next one, and to the next."
	command = "cascade"
	usage = "cascade &lt;NID&gt;"
	title = "HOLD HANDS"
	hand_color = "#5affc8"
	crew = null
	schematic_weight = 2
	schematic_power = 60
	source = {"/* EE CASCADE - discharge routine, not a toy.
 *   cascade <NID>     hacked APC, then point
 * First contact takes two thirds. Next one within four metres takes less.
 * Third one takes least. Experiment stopped at three: no more volunteers.
 */
while (n++ < 3 && (next = nearest(spot, 4))) arc(spot, next);"}

/singleton/cyber_script/protocol/druzhba/chain/discharge(obj/machinery/power/apc/P, turf/goal)
	var/obj/item/cell/cell = P.get_cell()
	var/share = cell ? cell.percent() / 100 : 0
	..()
	if (!goal || !share)
		return
	var/list/struck = list()
	for (var/mob/living/M in goal)
		struck += M
	if (length(struck))
		leap(goal, struck, share * 0.65, 2)

/singleton/cyber_script/protocol/druzhba/chain/proc/leap(turf/from, list/struck, share, left)
	var/mob/living/next
	for (var/mob/living/M in view(CYBER_CHAIN_REACH, from))
		if (M.stat != DEAD && isturf(M.loc) && !(M in struck) && (!next || get_dist(from, M) < get_dist(from, next)))
			next = M
	if (!next)
		return
	struck += next
	var/turf/T = get_turf(next)
	if (T != from)
		from.Beam(T, "b_beam", time = 8)
	playsound(T, 'sound/magic/lightning_bolt.ogg', 60, TRUE)
	zap(next, round(20 + 40 * share), from)
	if (left > 1)
		addtimer(new Callback(src, PROC_REF(leap), T, struck, share * 0.65, left - 1), 3)


// ---------------------------------------------------------------------------
// WINTER: SeptEnergo. Парная.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/winter/banya
	name = "DISTRICT HEAT"
	maker = "SeptEnergo"
	base = /singleton/cyber_script/protocol/winter
	desc = "Protocol. Needs a hacked air alarm. Brings the air of the compartment to seventy-five above zero in one breath."
	command = "districtheat"
	usage = "districtheat &lt;NID&gt;"
	title = "CLOSE THE DOOR"
	hand_color = "#ff7a3a"
	crew = null
	schematic_weight = 2
	schematic_power = 60
	source = {"/* DISTRICT HEAT - district heating, one-shot.
 *   districtheat <NID>       hacked air alarm
 * Every heat pump of the compartment works for the plan at once.
 * +75 C. The air stays breathable, for those who sit low.
 */
setpoint = 75; while (temp < setpoint) pump(HEAT, IN);"}

/singleton/cyber_script/protocol/winter/banya/fire(obj/O, turf/T, area/A)
	set_air(A, CYBER_BANYA_TEMP, FALSE, 18, 40, "#ffd0a0")
	playsound(T, 'sound/effects/smoke.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		to_chat(M, SPAN_DANGER("The vents roar. The air turns thick and hot, and every metal thing in the room is suddenly a stove!"))
		if (iscarbon(M))
			M.bodytemperature = min(M.bodytemperature + 35, 360)


// ---------------------------------------------------------------------------
// Флешки для спавна администрацией
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/cyber/versions
	desc = "The label reads: COMPETITORS."
	shell_color = "#b9a6ff"
	label = "versions"
	max_capacity = 128

/// Все чужие версии разом; чертежи дек -- тоже.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/versions/Initialize(mapload, extra)
	preload = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.maker && S.schematic_weight)
			preload += S.type
	return ..()

#undef CYBER_TESAK_LOST
#undef CYBER_TESAK_REST
#undef CYBER_BUR_PULSES
#undef CYBER_BUR_STEP
#undef CYBER_BUR_REACH
#undef CYBER_LEASH_TIME
#undef CYBER_TRACK_TIME
#undef CYBER_TRACK_MAX
#undef CYBER_FREE_TIME
#undef CYBER_TWIN_RANGE
#undef CYBER_STRIKE_TIME
#undef CYBER_CHAIN_REACH
#undef CYBER_BANYA_TEMP


// ===========================================================================
// РАЗДЕЛ «corpware»
// ===========================================================================
// ---------------------------------------------------------------------------
// ФИРМЕННЫЕ СКРИПТЫ, КОД И ПРОТОКОЛЫ, у которых нет оригинала в заводской деке. Все -- из схематик.
// У каждого есть версия другой фирмы (base, «brands»).
//
//  скрипты    W-T TANDEM (Ward-Takahashi)   два устройства повторяют друг друга;  XI INTERLOCK (Xion) -- наоборот
//             FALSE COLORS (SAARE)          слепок карты со следующего прошедшего; WATCHLIST (PCRC) -- ждёт имя
//             GRIPCARE (Bishop)             протез не выпускает предмет;           HI-PITCH (Hephaestus) -- швыряет
//  код        HI-TIMER (Hephaestus)         действие по часам;                     TRIPWIRE (Горлекс) -- по шагам
//  протоколы  SERENITY MIST (Zeng-Hu)       туман;                                 GRIDSTORM (SeptEnergo) -- токопроводящий
//             EMCON (Флот ЦПСС)             звук не выходит из отсека;             OPEN MIC (Astro Media) -- выходит весь
//
// ЗАКЛАДКА (/datum/cyber_plant) -- то, что скрипт оставил в устройстве и что живёт без раннера. Её стирает
// сброс антивируса и SCRUB сисопа. Без NTNet на палубе она молчит.
// ---------------------------------------------------------------------------
#define CYBER_TIE_STEP       3
#define CYBER_TIE_SETTLE     15
#define CYBER_PLANT_MAX      3
#define CYBER_CLENCH_TIME    (15 SECONDS)
#define CYBER_WIRE_ARM       (10 SECONDS)
#define CYBER_MIST_TIME      (40 SECONDS)
#define CYBER_MIST_RADIUS    9
#define CYBER_MUTE_TIME      (30 SECONDS)
#define CYBER_MIC_TIME       (60 SECONDS)
#define CYBER_MIC_RANGE      6

// ---------------------------------------------------------------------------
// Закладки
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/plants = list()

/datum/cyber_plant
	/// чья; её имя и цвет
	var/singleton/cyber_script/kind
	var/list/hosts
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/datum/cyber_plant/New(singleton/cyber_script/S, list/where, mob/observer/cyberspace/user)
	..()
	kind = S
	hosts = where
	deck = user.deck
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/mine = list()
	for (var/datum/cyber_plant/P in web.plants)
		if (P.kind == S && P.deck == deck)
			mine += P
	if (length(mine) >= CYBER_PLANT_MAX)       // лишняя вытесняет самую старую
		qdel(mine[1])
	web.plants += src

/datum/cyber_plant/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.plants -= src
	hosts = null
	deck = null
	return ..()

/// Все ли устройства на месте.
/datum/cyber_plant/proc/alive()
	if (QDELETED(src))
		return FALSE
	for (var/obj/O in hosts)
		if (QDELETED(O))
			qdel(src)
			return FALSE
	return TRUE

/datum/cyber_plant/proc/online()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/obj/O in hosts)
		var/turf/T = get_turf(O)
		if (!T || !web.ntnet_on(T.z))
			return FALSE
	return TRUE

/// Кому докладывать: раннеру, если хозяин в Сети, иначе ему самому.
/datum/cyber_plant/proc/report(text)
	if (QDELETED(deck))
		return
	var/mob/hears = deck.session || deck.wearer()
	if (!hears)
		return
	to_chat(hears, "<span style='color: [kind.hand_color]; font-family: monospace;'><b>[kind.name]</b> :: [text]</span>")
	sound_to(hears, sound('sound/machines/twobeep.ogg', volume = 25))

/datum/cyber_plant/proc/wiped(reason)
	report("gone ([reason]).")
	qdel(src)

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_plant/X in plants.Copy())
		for (var/obj/O in X.hosts)
			if (P.has_turf(O))
				X.wiped("antivirus")
				break

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	for (var/datum/cyber_plant/X in user.web.plants.Copy())
		if (X.deck == user.deck)
			continue
		for (var/obj/O in X.hosts)
			if (get_z(O) == user.z && get_dist(user, get_turf(O)) <= 10)
				user.cyber_ring(get_turf(O), X.kind.hand_color, 3, 7)
				X.wiped("scrubbed by the sysop")
				break

/// Общие условия для скрипта, который ложится на взломанное устройство.
/singleton/cyber_script/proc/host_denial(mob/observer/cyberspace/user, atom/target)
	var/singleton/cyber_node/N = isobj(target) ? user.web.node_for(target) : null
	if (!N)
		return "[name] needs a device."
	if (!user.has_hacked(target))
		return "[name]: that device is not yours yet. Hack it first."
	var/turf/T = get_turf(target)
	if (!T || T.z != user.z || get_dist(user, T) > CYBER_PROXY_RANGE)
		return "[name]: the device is out of range."
	return null

/singleton/cyber_script/plant
	aim = "device"
	menu_only = TRUE

/singleton/cyber_script/plant/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/plant/proc/planted(mob/observer/cyberspace/user, obj/O)
	user.cyber_ring(get_turf(O), hand_color, 3, 7)
	user.data_stream_fx(get_turf(O), hand_color, 4)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("left [name] in \the [O], [cyber_area_name(O)].", user, get_turf(O))


// ---------------------------------------------------------------------------
// Вопрос перед запуском. Пока раннер выбирает, ни жар, ни копия кода не тратятся: ответ приходит режимом (mode).
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/asks = FALSE

/singleton/cyber_script/proc/ask(mob/observer/cyberspace/user, atom/target)
	return

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	if (!S || !S.asks || mode || leaving || web_suspended || !deck || !(S in deck.loaded()))
		return ..()
	if (S.can_use(src, target) || script_ready_at(S) > world.time || !deck.can_take(S.heat))
		return ..()                             // отказ объяснит обычный путь
	S.ask(src, target)
	return CYBER_CAST_PENDING


// ---------------------------------------------------------------------------
// W-T TANDEM: Ward-Takahashi. Что случилось с одним устройством, случается и с другим.
// ---------------------------------------------------------------------------
/// Можно ли связать, и включено ли сейчас: открыта дверь, работает APC, видит камера. null -- занято, ждём.
/singleton/cyber_node/proc/can_tie(obj/O)
	return FALSE
/singleton/cyber_node/proc/tie_state(obj/O)
	return null
/singleton/cyber_node/proc/tie_set(obj/O, on)
	return

/singleton/cyber_node/gateway/can_tie(obj/O)
	return istype(O, /obj/machinery/door)
/singleton/cyber_node/gateway/tie_state(obj/O)
	var/obj/machinery/door/D = O
	return D.operating ? null : !D.density
/singleton/cyber_node/gateway/tie_set(obj/O, on)
	var/obj/machinery/door/D = O
	if (on)
		D.open()
	else
		D.close()

/singleton/cyber_node/apc/can_tie(obj/O)
	return TRUE
/singleton/cyber_node/apc/tie_state(obj/O)
	var/obj/machinery/power/apc/A = O
	return !!A.operating
/singleton/cyber_node/apc/tie_set(obj/O, on)
	var/obj/machinery/power/apc/A = O
	if (!!A.operating != !!on)
		A.toggle_breaker()

/singleton/cyber_node/optic/can_tie(obj/O)
	return istype(O, /obj/machinery/camera)
/singleton/cyber_node/optic/tie_state(obj/O)
	var/obj/machinery/camera/K = O
	return !!K.can_use()
/singleton/cyber_node/optic/tie_set(obj/O, on)
	var/obj/machinery/camera/K = O
	if (!on)
		cyber_blind_camera(K, 5 MINUTES)
	else if (K.set_stat(MACHINE_STAT_EMPED, FALSE))
		K.affected_by_emp_until = 0
		K.update_icon()
		K.update_coverage()

/singleton/cyber_node/sentry/can_tie(obj/O)
	return istype(O, /obj/machinery/turretid) || istype(O, /obj/machinery/porta_turret)
/singleton/cyber_node/sentry/tie_state(obj/O)
	var/obj/machinery/turretid/C = O
	if (istype(C))
		return !!C.enabled
	var/obj/machinery/porta_turret/T = O
	return !!T.enabled
/singleton/cyber_node/sentry/tie_set(obj/O, on)
	if (tie_state(O) != !!on)
		backdoor_act(O, "Stand down / rearm")

/singleton/cyber_node/switch_node/can_tie(obj/O)
	return istype(O, /obj/machinery/light_switch) || istype(O, /obj/machinery/button)
/singleton/cyber_node/switch_node/tie_state(obj/O)
	var/obj/machinery/light_switch/L = O
	if (istype(L))
		return !!L.on
	var/obj/machinery/button/B = O
	return B.operating ? null : !!B.active
/singleton/cyber_node/switch_node/tie_set(obj/O, on)
	backdoor_act(O, "Press")

/mob/observer/cyberspace
	/// первый конец связки
	var/obj/tie_first

/singleton/cyber_script/plant/tandem
	name = "W-T TANDEM"
	maker = "Ward-Takahashi"
	desc = "Ties two hacked devices together. Pick one, then the other. From then on what happens to either happens to both."
	heat = 12
	cooldown = 2 SECONDS
	command = "tandem"
	usage = "tandem &lt;NID&gt;"
	hand = "hand_link"
	hand_color = "#7fd0ff"
	schematic_weight = 5
	schematic_power = 40
	source = {"on "tandem" NID or release(DEVICE):
  first call:  remember(DEVICE)
  second call: bind(remembered, DEVICE, both ways)
  // open is on. closed is off. a lens that sees is on
  // two arms, one worker. W-T workplace harmony, sheet 6"}
	/// один включился -- второй выключился
	var/inverse = FALSE

/singleton/cyber_script/plant/tandem/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (.)
		return
	var/singleton/cyber_node/N = user.web.node_for(target)
	if (!N.can_tie(target))
		return "[name]: that device has nothing to tie."

/singleton/cyber_script/plant/tandem/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/first = user.tie_first
	if (QDELETED(first) || first == target)
		user.tie_first = (first == target) ? null : target
		user.cyber_ring(get_turf(target), hand_color, 2, 6)
		user.console_print("[name]: [user.tie_first ? "one end is in [user.web.nid_of(target)]" : "released"].", hand_color)
		return
	user.tie_first = null
	new /datum/cyber_plant/tie(src, list(first, target), user)
	if (get_z(first) == user.z)
		user.shot_fx(get_turf(first), get_turf(target), hand_color, 10)
	planted(user, target)

/datum/cyber_plant/tie
	var/list/last
	var/settle_until = 0

/datum/cyber_plant/tie/New()
	..()
	last = list(read(1), read(2))
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_TIE_STEP)

/datum/cyber_plant/tie/proc/read(i)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(hosts[i])
	return N ? N.tie_state(hosts[i]) : null

/datum/cyber_plant/tie/proc/watch()
	if (!alive())
		return
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_TIE_STEP)
	if (world.time < settle_until)
		return
	var/list/now = list(read(1), read(2))
	if (isnull(now[1]) || isnull(now[2]))      // створка ещё едет
		return
	if (settle_until)                          // связка только что сработала: что вышло, то и вышло
		settle_until = 0
		last = now
		return
	for (var/i = 1 to 2)
		if (isnull(last[i]) || now[i] == last[i])
			continue
		last = now
		if (online())
			pass_on(hosts[i], hosts[3 - i], now[i], now[3 - i])
		return
	last = now

/datum/cyber_plant/tie/proc/pass_on(obj/source, obj/other_end, on, other)
	var/singleton/cyber_script/plant/tandem/S = kind
	var/want = on
	if (S.inverse)
		// шлюз закрывается сам; если от этого открывать другой, пара хлопала бы вечно
		if (!on && istype(source, /obj/machinery/door) && istype(other_end, /obj/machinery/door))
			return
		want = !on
	if (!!other == !!want)
		return
	settle_until = world.time + CYBER_TIE_SETTLE
	cyber_malfunction_fx(other_end, kind.hand_color, FALSE)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(other_end)
	if (N)
		invoke_async(N, TYPE_PROC_REF(/singleton/cyber_node, tie_set), other_end, want)

/singleton/cyber_script/plant/tandem/interlock
	name = "XI INTERLOCK"
	maker = "Xion Industrial"
	base = /singleton/cyber_script/plant/tandem
	desc = "Industrial safety for two hacked devices. Pick one, then the other. When one goes on, the other goes off."
	command = "interlock"
	usage = "interlock &lt;NID&gt;"
	hand_color = "#ffb347"
	inverse = TRUE
	schematic_weight = 4
	source = {"on "interlock" NID or release(DEVICE):
  first call:  remember(DEVICE)
  second call: never(both on)
  // written after the press in Shop 3. and after the one in Shop 4"}


// ---------------------------------------------------------------------------
// FALSE COLORS: SAARE. Слепок доступа со следующего, кто пройдёт через шлюз.
// ---------------------------------------------------------------------------
/datum/cyber_plant/door/New(singleton/cyber_script/S, list/where, mob/observer/cyberspace/user)
	..()
	var/obj/machinery/door/airlock/D = where[1]
	LAZYADD(D.cyber_eyes, src)

/datum/cyber_plant/door/Destroy()
	var/obj/machinery/door/airlock/D = length(hosts) ? hosts[1] : null
	if (D)
		LAZYREMOVE(D.cyber_eyes, src)
	return ..()

/datum/cyber_plant/door/proc/passed(mob/living/carbon/human/H)
	return

/obj/machinery/door/airlock
	/// закладки, которые смотрят, кто проходит
	var/list/cyber_eyes

/obj/machinery/door/airlock/Crossed(atom/movable/AM)
	. = ..()
	if (!cyber_eyes || !ishuman(AM))
		return
	for (var/datum/cyber_plant/door/P in cyber_eyes.Copy())
		if (!QDELETED(P) && P.online())
			P.passed(AM)

/singleton/cyber_script/plant/imprint
	name = "FALSE COLORS"
	maker = "SAARE"
	desc = "Sits in a hacked airlock and copies the access of the next person who walks through. The copy goes to the deck cache. Write it to a flash drive and touch a door with it: it opens once."
	heat = 15
	cooldown = 20 SECONDS
	command = "falsecolors"
	usage = "falsecolors &lt;NID&gt;"
	hand = "hand_signet"
	hand_color = "#c8b070"
	schematic_weight = 5
	schematic_power = 45
	source = {"on "falsecolors" NID or release(AIRLOCK):
  wait(next man through); copy(his papers)
  deck.cache += papers     // one door, one use, burn after
  // sail under their flag. hoist ours when it no longer matters"}

/singleton/cyber_script/plant/imprint/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (!. && !istype(target, /obj/machinery/door/airlock))
		return "[name] works on airlocks."

/singleton/cyber_script/plant/imprint/use(mob/observer/cyberspace/user, atom/target, mode)
	new /datum/cyber_plant/door/imprint(src, list(target), user)
	planted(user, target)

/datum/cyber_plant/door/imprint/passed(mob/living/carbon/human/H)
	if (QDELETED(deck) || H == deck.wearer())
		return
	var/list/access = H.GetAccess()
	if (!length(access))
		return
	if (length(deck.loot) >= deck.loot_max)
		report("cache full.")
		return
	var/obj/item/card/id/I = H.GetIdCard()
	var/datum/cyber_imprint/M = new
	M.access = access.Copy()
	M.owner = I?.registered_name || H.name
	deck.loot += M
	report("[M.owner], [cyber_area_name(hosts[1])].")
	cyber_log("copied the access of [key_name(H)] at \the [hosts[1]].", deck.wearer(), get_turf(H))
	qdel(src)

/// Слепок в кэше деки; на флешке -- файл .PAS.
/datum/cyber_imprint
	var/owner
	var/list/access

/datum/computer_file/data/cyber_imprint
	filetype = "PAS"
	size = 1
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/list/access

/datum/computer_file/data/cyber_imprint/clone(rename = 0)
	var/datum/computer_file/data/cyber_imprint/F = ..()
	F.access = null
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_imprint/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_imprint/cyber_readout()
	return length(access) ? list("[filename].PAS", stored_data, "#c8b070") : null

/datum/cyber_imprint/proc/as_file()
	var/datum/computer_file/data/cyber_imprint/F = new
	F.access = access.Copy()
	F.filename = "pass_[ckey(owner)]"
	F.stored_data = "[html_encode(owner)]. Good for one door."
	return F

/obj/machinery/door/airlock/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = tool
	if (!istype(drive) || p_open)
		return ..()
	var/datum/computer_file/data/cyber_imprint/any = locate() in drive.stored_files
	if (!any)
		return ..()
	if (isElectrified() && shock(user, 75))
		return TRUE
	any = null
	for (var/datum/computer_file/data/cyber_imprint/F in drive.stored_files)
		if (!length(F.access))
			continue
		any = F
		if (!density || operating || !can_open() || !check_access_list(F.access))
			continue
		if (!drive.remove_file(F))
			break
		qdel(F)
		user.visible_message(SPAN_NOTICE("[user] touches \the [drive] to \the [src]'s reader."))
		playsound(src, 'sound/machines/ping.ogg', 20, FALSE)
		cyber_log("opened \the [src] with a copied access.", user, get_turf(src))
		open()
		return TRUE
	if (!any)
		return ..()
	to_chat(user, SPAN_WARNING("The reader blinks red."))
	playsound(src, 'sound/machines/buzz-two.ogg', 20, FALSE)
	return TRUE


// WATCHLIST: PCRC. Ждёт одного человека и докладывает каждый раз, когда тот прошёл. Имя -- с лица или с карты.
/singleton/cyber_script/plant/imprint/watch
	name = "WATCHLIST"
	maker = "PCRC"
	base = /singleton/cyber_script/plant/imprint
	desc = "Sits in a hacked airlock and waits for one name. Reports every time that person walks through, by face or by card."
	command = "watchlist"
	usage = "watchlist &lt;NID&gt;"
	hand_color = "#6a9cff"
	schematic_weight = 4
	schematic_power = 35
	asks = TRUE
	source = {"on "watchlist" NID or release(AIRLOCK):
  ask(client, NAME)
  while (contract.paid) if (face == NAME || card == NAME) call(client)
  // we do not ask why. we ask for a spelling"}

/singleton/cyber_script/plant/imprint/watch/ask(mob/observer/cyberspace/user, atom/target)
	set waitfor = FALSE
	var/who = sanitize(input(user, "Name:", name) as text|null, 64)
	if (who && !QDELETED(user) && !user.leaving && !QDELETED(target))
		user.run_script(src, target, who)

/singleton/cyber_script/plant/imprint/watch/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_plant/door/watch/P = new (src, list(target), user)
	P.who = mode
	planted(user, target)

/datum/cyber_plant/door/watch
	var/who
	var/next_report = 0

/datum/cyber_plant/door/watch/passed(mob/living/carbon/human/H)
	if (world.time < next_report)
		return
	var/obj/item/card/id/I = H.GetIdCard()
	if (!findtext(H.name, who) && !(I && findtext(I.registered_name, who)))
		return
	next_report = world.time + 30
	report("[H.name], [cyber_area_name(hosts[1])], [stationtime2text()].")


// ---------------------------------------------------------------------------
// GRIPCARE: Bishop. Рука-протез сжимается и не отпускает.
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// предмет, который держит сведённый протез
	var/obj/item/cyber_clench
	var/cyber_clench_until = 0

/mob/living/carbon/human/canUnEquip(obj/item/I)
	if (I && I == cyber_clench && cyber_clench_until > world.time && (I == l_hand || I == r_hand))
		to_chat(src, SPAN_WARNING("Your hand does not open."))
		return FALSE
	return ..()

/// Протез кисти или всей руки, в котором что-то есть: list(орган, предмет).
/mob/living/carbon/human/proc/cyber_full_hand()
	var/list/sides = hand ? list(BP_L_HAND, BP_R_HAND) : list(BP_R_HAND, BP_L_HAND)
	for (var/side in sides)
		var/obj/item/held = (side == BP_L_HAND) ? l_hand : r_hand
		var/obj/item/organ/external/E = organs_by_name[side]
		if (held && E && E.cyber_hackable() && !E.cyber_off())
			return list(E, held)

/singleton/cyber_script/grip
	name = "GRIPCARE"
	maker = "Bishop Cybernetics"
	desc = "Needs a person whose implant ICE is down and whose prosthetic hand holds something. The hand closes, and for fifteen seconds it will not let go."
	heat = 14
	cooldown = 12 SECONDS
	command = "gripcare"
	usage = "gripcare"
	hand = "hand_grip"
	hand_color = "#e8a0ff"
	aim = "device"
	menu_only = TRUE
	schematic_weight = 5
	schematic_power = 40
	source = {"on release(PERSON):
  require ICE(PERSON) == down
  hand.hold(whatever is in it, 15)
  // never drop your glass again. Bishop: beauty that holds on"}

/singleton/cyber_script/grip/console(mob/observer/cyberspace/user, list/args_list)
	user.console_error("[name]: point at the person.")

/singleton/cyber_script/grip/targets_at(mob/observer/cyberspace/user, turf/T)
	var/mob/living/carbon/human/H = user.aug_at(T)
	return H ? list(H) : list()

/singleton/cyber_script/grip/menu_fits(mob/observer/cyberspace/user, atom/A)
	return ishuman(A) && !can_use(user, A)

/singleton/cyber_script/grip/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return "[name] needs a person."
	. = user.body_denial(H)
	if (.)
		return
	if (!H.body_ice_open())
		return "[name]: their ICE is still up."
	if (!H.cyber_full_hand())
		return "[name]: there is nothing in a hand you could reach."

/singleton/cyber_script/grip/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	var/list/found = H.cyber_full_hand()
	user.hack_fx(H, hand_color, 8)
	user.cyber_ring(get_turf(H), hand_color, 2, 5)
	cyber_log("used [name] on [key_name(H)], holding \the [found[2]].", user, get_turf(H))
	squeeze(H, found[1], found[2])

/singleton/cyber_script/grip/proc/squeeze(mob/living/carbon/human/H, obj/item/organ/external/E, obj/item/held)
	H.cyber_clench = held
	H.cyber_clench_until = world.time + CYBER_CLENCH_TIME
	playsound(H, 'sound/machines/click.ogg', 40, TRUE)
	to_chat(H, SPAN_DANGER("Your [E.name] clamps shut around \the [held]!"))

/singleton/cyber_script/grip/pitch
	name = "HI-PITCH"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/grip
	desc = "Needs a person whose implant ICE is down and whose prosthetic hand holds something. The hand throws it, hard, wherever its owner is looking."
	command = "pitch"
	usage = "pitch"
	hand_color = "#ff9a3c"
	schematic_weight = 4
	source = {"on release(PERSON):
  require ICE(PERSON) == down
  arm.torque = MAX; arm.release(at peak)
  // loader calibration routine. stand clear of the loader"}

/singleton/cyber_script/grip/pitch/squeeze(mob/living/carbon/human/H, obj/item/organ/external/E, obj/item/held)
	if (!H.unEquip(held))
		to_chat(H, SPAN_DANGER("Your [E.name] jerks!"))
		return
	H.visible_message(SPAN_DANGER("[H]'s [E.name] snaps forward and hurls \the [held]!"), SPAN_DANGER("Your [E.name] snaps forward and hurls \the [held]!"))
	playsound(H, 'sound/weapons/punchmiss.ogg', 50, TRUE)
	held.dropInto(get_turf(H))
	held.throw_at(get_edge_target_turf(H, H.dir), 8, 3, H)


// ---------------------------------------------------------------------------
// HI-TIMER: Hephaestus. Действие на взломанном устройстве сработает само, когда раннера рядом уже нет.
// ---------------------------------------------------------------------------
/singleton/cyber_script/plant/timer
	name = "HI-TIMER"
	maker = "Hephaestus Industries"
	desc = "One-shot code. Leaves an order in a hacked device: what to do and in how many minutes. You may be anywhere by then."
	heat = 12
	cooldown = 4 SECONDS
	command = "timer"
	usage = "timer &lt;NID&gt;"
	hand = "hand_timer"
	hand_color = "#ff8a3a"
	asks = TRUE
	stock_max = 3
	build_work = 700
	schematic_weight = 5
	schematic_power = 35
	source = {"on "timer" NID or release(DEVICE):
  pick(action); pick(1, 3, 5, 10 min)
  sleep(that); do(action)
  // demolition crew is to be seen in the canteen at the time of detonation"}

/singleton/cyber_script/plant/timer/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (.)
		return
	var/singleton/cyber_node/N = user.web.node_for(target)
	if (!length(N.backdoor_options(target)))
		return "[name]: that device takes no orders."

/singleton/cyber_script/plant/timer/ask(mob/observer/cyberspace/user, atom/target)
	var/singleton/cyber_node/N = user.web.node_for(target)
	user.open_petals(cyber_anchor(target), N.backdoor_options(target), hand_color, new Callback(src, PROC_REF(ask_when), user, target), TRUE)

/singleton/cyber_script/plant/timer/proc/ask_when(mob/observer/cyberspace/user, obj/target, action)
	user.close_petals()
	if (user.leaving || QDELETED(target))
		return
	user.open_petals(cyber_anchor(target), list("1 min" = "petal_op", "3 min" = "petal_op", "5 min" = "petal_op", "10 min" = "petal_op"), hand_color, new Callback(src, PROC_REF(answered), user, target, action), TRUE)

/singleton/cyber_script/plant/timer/proc/answered(mob/observer/cyberspace/user, obj/target, action, when)
	user.close_petals()
	if (!user.leaving && !QDELETED(target))
		user.run_script(src, target, "[action]|[text2num(when)]")

/singleton/cyber_script/plant/timer/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/order = splittext(mode, "|")
	var/datum/cyber_plant/order/P = new (src, list(target), user)
	P.action = order[1]
	arm(P, length(order) > 1 ? text2num(order[2]) : 0)
	planted(user, target)

/singleton/cyber_script/plant/timer/proc/arm(datum/cyber_plant/order/P, minutes)
	addtimer(new Callback(P, TYPE_PROC_REF(/datum/cyber_plant/order, go_off)), max(1, minutes) MINUTES)

/datum/cyber_plant/order
	var/action

/datum/cyber_plant/order/proc/go_off()
	if (!alive())
		return
	var/obj/O = hosts[1]
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(O)
	var/mob/living/owner = QDELETED(deck) ? null : deck.wearer()
	if (N && !N.is_dead(O) && online())
		cyber_malfunction_fx(O, kind.hand_color, FALSE)
		cyber_log("[kind.name] went off in \the [O]: [action].", owner, get_turf(O))
		invoke_async(N, TYPE_PROC_REF(/singleton/cyber_node, backdoor_act), O, action, owner)
	qdel(src)


// TRIPWIRE: Мародёры Горлекса. Срабатывает не по часам, а когда в отсек кто-то вошёл. Хозяина не трогает.
/singleton/cyber_script/plant/timer/wire
	name = "TRIPWIRE"
	maker = "the Gorlex Marauders"
	base = /singleton/cyber_script/plant/timer
	desc = "One-shot code. Leaves an order in a hacked device. It is carried out when somebody walks into the compartment. Ten seconds to get out."
	command = "tripwire"
	usage = "tripwire &lt;NID&gt;"
	hand_color = "#ff4a3a"
	crew = "MARAUDER TOOLS"
	cracker = "b0atswain"
	greet = "greetz: whoever opens this door"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "tripwire" NID or release(DEVICE):
  pick(action); wait(10)
  first boot over the threshold: do(action)
// it knows your boots. it does not know your friends"}

/singleton/cyber_script/plant/timer/wire/ask_when(mob/observer/cyberspace/user, obj/target, action)
	answered(user, target, action, "0")

/singleton/cyber_script/plant/timer/wire/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/order = splittext(mode, "|")
	var/datum/cyber_plant/order/wire/P = new (src, list(target), user)
	P.action = order[1]
	P.set_area(get_area(target))
	planted(user, target)

/area
	var/list/cyber_wires

/datum/cyber_plant/order/wire
	var/area/room
	var/armed_at = 0

/datum/cyber_plant/order/wire/proc/set_area(area/A)
	room = A
	armed_at = world.time + CYBER_WIRE_ARM
	LAZYADD(room.cyber_wires, src)

/datum/cyber_plant/order/wire/Destroy()
	if (room)
		LAZYREMOVE(room.cyber_wires, src)
	room = null
	return ..()

/datum/cyber_plant/order/wire/proc/stepped(mob/living/carbon/human/H)
	if (world.time < armed_at || H.stat == DEAD || (!QDELETED(deck) && H == deck.wearer()))
		return
	armed_at = INFINITY
	addtimer(new Callback(src, PROC_REF(go_off)), 5)


// ---------------------------------------------------------------------------
// SERENITY MIST: Zeng-Hu. Туман из вентиляции: видно на шаг-два, лазер в нём вязнет.
// ---------------------------------------------------------------------------
/obj/effect/smoke/cyber_mist
	name = "mist"
	anchored = TRUE
	alpha = 190
	color = "#d8e8f0"
	time_to_live = CYBER_MIST_TIME
	var/conducts = FALSE

/obj/effect/smoke/cyber_mist/CanPass(atom/movable/mover, turf/target, height = 0, air_group = 0)
	if (!air_group && height)
		var/obj/item/projectile/beam/B = mover
		if (istype(B))
			B.damage = B.damage * 0.75
	return TRUE

/obj/effect/smoke/cyber_mist/storm
	name = "crackling mist"
	color = "#8fb0ff"
	conducts = TRUE

/singleton/cyber_script/protocol/mist
	name = "SERENITY MIST"
	maker = "Zeng-Hu Pharmaceuticals"
	desc = "Protocol. Needs a hacked air alarm. The vents fill the surroundings with thick white mist for forty seconds. Nobody sees past an arm's length and lasers fade in it."
	command = "mist"
	hand = "hand_mist"
	usage = "mist &lt;NID&gt;"
	title = "BREATHE OUT"
	hosts = list(/obj/machinery/alarm)
	host_name = "an air alarm"
	hand_color = "#cfe8f0"
	schematic_weight = 3
	schematic_power = 60
	source = {"/* SERENITY MIST - spa and hospice line, one-shot.
 *   mist <NID>        hacked air alarm
 * Humidifiers of the compartment at full output for forty seconds.
 * Harmless. Clients report calm, then bruises. Do not run.
 */
while (t < 40) vents->emit(H2O, fine);"}
	var/mist_type = /obj/effect/smoke/cyber_mist

/singleton/cyber_script/protocol/mist/fire(obj/O, turf/T, area/A)
	playsound(T, 'sound/effects/smoke.ogg', 70, FALSE)
	for (var/turf/simulated/F in range(CYBER_MIST_RADIUS, T))
		// через клетку: облако и так шире тайла, а игре вдвое легче
		if (F.density || F.loc != A || (F.x + F.y) % 2)
			continue
		addtimer(new Callback(src, PROC_REF(puff), F), 1 + get_dist(F, T) * 2)

/singleton/cyber_script/protocol/mist/proc/puff(turf/F)
	new mist_type(F)

/singleton/cyber_script/protocol/mist/storm
	name = "GRIDSTORM"
	maker = "SeptEnergo"
	base = /singleton/cyber_script/protocol/mist
	desc = "Protocol. Needs a hacked air alarm. Forty seconds of mist that conducts. Shock one person in it and everybody in it is shocked."
	command = "gridstorm"
	usage = "gridstorm &lt;NID&gt;"
	title = "MIND THE GAP"
	hand_color = "#7f9cff"
	mist_type = /obj/effect/smoke/cyber_mist/storm
	schematic_weight = 2
	source = {"/* GRIDSTORM - insulation test, one-shot.
 *   gridstorm <NID>   hacked air alarm
 * Ionised mist, 40 s. Any current that finds one body finds all of them.
 * Supplies no current of its own. Bring yours.
 */
mist->resistance = 0;"}

/singleton/cyber_script/protocol/mist/storm/puff(turf/F)
	..()
	if (prob(12))
		playsound(F, 'sound/effects/sparks1.ogg', 15, TRUE)

/proc/cyber_conducts(turf/T)
	if (!T)
		return FALSE
	for (var/obj/effect/smoke/cyber_mist/M in range(1, T))
		if (M.conducts && M.opacity)
			return TRUE
	return FALSE

/// Ток нашёл в тумане одного -- нашёл всех. Второй раз по цепочке не идёт.
/proc/cyber_mist_shock(turf/T, power, mob/living/first)
	var/static/busy = FALSE
	if (busy || power < 2 || !cyber_conducts(T))
		return
	busy = TRUE
	for (var/mob/living/carbon/human/H in GLOB.alive_mobs)
		if (H == first || H.z != T.z || !isturf(H.loc) || get_dist(H, T) > CYBER_MIST_RADIUS * 2 || get_area(H) != T.loc || !cyber_conducts(H.loc))
			continue
		T.Beam(H, "b_beam", time = 5)
		H.electrocute_act(round(power * 0.6), T)
		H.Weaken(2)
	busy = FALSE

/mob/living/carbon/human/electrocute_act(shock_damage, obj/source, base_siemens_coeff = 1.0, def_zone = null)
	. = ..()
	if (.)
		cyber_mist_shock(get_turf(src), shock_damage, src)


// ---------------------------------------------------------------------------
// EMCON: Флот ЦПСС. Радиомолчание: ни голос, ни выстрел, ни рация из отсека не выходят. Внутрь слышно как обычно.
// ---------------------------------------------------------------------------
/area
	/// до какого времени отсек нем снаружи; до какого его слушают интеркомы палубы
	var/cyber_mute_until = 0
	var/cyber_mic_until = 0

/// Есть ли на корабле хоть один немой отсек: иначе каждый звук игры проверялся бы зря.
var/global/cyber_any_mute = 0

/proc/cyber_muted(atom/A)
	if (world.time >= cyber_any_mute)
		return null
	var/area/R = get_area(A)
	return (R && R.cyber_mute_until > world.time) ? R : null

/singleton/cyber_script/protocol/emcon
	name = "EMCON"
	maker = "SCG Fleet"
	desc = "Protocol. Needs a hacked APC. For thirty seconds no sound leaves the compartment: no voice, no shot, no radio."
	command = "emcon"
	hand = "hand_mute"
	usage = "emcon &lt;NID&gt;"
	title = "SILENCE ON DECK"
	hand_color = "#6aa8ff"
	schematic_weight = 3
	schematic_power = 65
	source = {"/* EMCON - emission control, one-shot. FLEET USE ONLY.
 *   emcon <NID>       hacked APC
 * 30 s. Nothing audible or transmitted leaves the compartment.
 * Traffic inbound is unaffected. Personnel inside are not notified.
 */
out = NULL; sleep(30); out = stdout;"}

/singleton/cyber_script/protocol/emcon/fire(obj/O, turf/T, area/A)
	A.cyber_mute_until = world.time + CYBER_MUTE_TIME
	cyber_any_mute = max(cyber_any_mute, A.cyber_mute_until)

/mob/hear_say(message, verb = "says", datum/language/language, alt_name, italics, mob/speaker, sound/speech_sound, sound_vol)
	var/area/R = speaker ? cyber_muted(speaker) : null
	if (R && get_area(src) != R)
		return
	return ..()

/mob/playsound_local(turf/turf_source, soundin, vol as num, vary, frequency, falloff, is_global, extrarange)
	var/area/R = isturf(turf_source) ? cyber_muted(turf_source) : null
	if (R && get_area(src) != R)
		return
	return ..()

/// Игроки снаружи немого отсека.
/proc/cyber_outside(area/R)
	. = list()
	for (var/mob/M in GLOB.player_list)
		if (get_area(M) != R)
			. += M

/atom/audible_message(message, deaf_message, hearing_distance = world.view, checkghosts = null, list/exclude_objs = null, list/exclude_mobs = null, runemessage = -1)
	var/area/R = cyber_muted(src)
	if (R)
		exclude_mobs = (exclude_mobs || list()) | cyber_outside(R)
	return ..(message, deaf_message, hearing_distance, checkghosts, exclude_objs, exclude_mobs, runemessage)

/mob/audible_message(message, self_message, deaf_message, hearing_distance = world.view, checkghosts = null, narrate = FALSE, list/exclude_objs = null, list/exclude_mobs = null, runemessage = -1)
	var/area/R = cyber_muted(src)
	if (R)
		exclude_mobs = (exclude_mobs || list()) | cyber_outside(R)
	return ..(message, self_message, deaf_message, hearing_distance, checkghosts, narrate, exclude_objs, exclude_mobs, runemessage)

/obj/item/device/radio/talk_into(mob/living/M, message, channel, verb = "says", datum/language/speaking = null)
	if (cyber_muted(src) || (M && cyber_muted(M)))
		if (loc == M)
			to_chat(M, SPAN_WARNING("\The [src] clicks. Nobody answers."))
		return FALSE
	return ..()


// ---------------------------------------------------------------------------
// OPEN MIC: Astro Media. Всё, что говорят в отсеке, звучит из интеркомов палубы.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/emcon/mic
	name = "OPEN MIC"
	maker = "Astro Media-Journalism"
	base = /singleton/cyber_script/protocol/emcon
	desc = "Protocol. Needs a hacked intercom. For a minute every word said around it comes out of every intercom of the deck."
	command = "openmic"
	usage = "openmic &lt;NID&gt;"
	title = "YOU ARE ON AIR"
	hosts = list(/obj/item/device/radio/intercom)
	host_name = "an intercom"
	hand_color = "#ffe04a"
	schematic_weight = 2
	source = {"/* OPEN MIC - outside broadcast, one-shot.
 *   openmic <NID>     hacked intercom
 * 60 s. The room goes live to every speaker on the deck.
 * Guests need not be told. Legal has been told not to ask.
 */
while (on_air) foreach (speaker on deck) speaker << room;"}

/area
	/// динамики палубы, пока отсек в эфире
	var/list/cyber_speakers

/singleton/cyber_script/protocol/emcon/mic/fire(obj/O, turf/T, area/A)
	A.cyber_mic_until = world.time + CYBER_MIC_TIME
	A.cyber_speakers = list()
	for (var/obj/item/device/radio/intercom/I in GLOB.listening_objects)
		if (I.z == T.z && isturf(I.loc) && get_area(I) != A)
			A.cyber_speakers += I
	addtimer(new Callback(src, PROC_REF(off_air), A), CYBER_MIC_TIME + 1)

/singleton/cyber_script/protocol/emcon/mic/proc/off_air(area/A)
	if (world.time >= A.cyber_mic_until)
		A.cyber_speakers = null

/mob/living/carbon/human/handle_message_mode(message_mode, message, verb, speaking, used_radios, alt_name)
	. = ..()
	var/area/A = get_area(src)
	if (!A || A.cyber_mic_until <= world.time || cyber_muted(src))
		return
	var/datum/language/L = speaking
	if (istype(L) && (L.flags & (SIGNLANG | NONVERBAL)))
		return
	cyber_on_air(A, message, verb, L)

/mob/living/carbon/human/proc/cyber_on_air(area/A, message, verb, datum/language/L)
	set waitfor = FALSE
	var/voice = GetVoice()
	for (var/mob/M in GLOB.player_list)
		if (M.z != z || get_area(M) == A || isghost(M))
			continue
		var/area/there = get_area(M)
		for (var/obj/item/device/radio/intercom/I in A.cyber_speakers)
			if (get_area(I) != there || get_dist(M, I) > CYBER_MIC_RANGE || !I.on)
				continue
			M.hear_radio(message, verb, L, "<span class='radio'><b>\[[I.name]\]</b> <span class='name'>", "</span> <span class='message'>", "</span></span>", src, 0, voice)
			break

#undef CYBER_TIE_STEP
#undef CYBER_TIE_SETTLE
#undef CYBER_PLANT_MAX
#undef CYBER_CLENCH_TIME
#undef CYBER_WIRE_ARM
#undef CYBER_MIST_TIME
#undef CYBER_MIST_RADIUS
#undef CYBER_MUTE_TIME
#undef CYBER_MIC_TIME
#undef CYBER_MIC_RANGE


// ===========================================================================
// РАЗДЕЛ «decks»
// ===========================================================================
// ---------------------------------------------------------------------------
// ДЕКИ РАЗНЫХ ФИРМ. Параметры -- переменные, повадка -- крючки ниже. Игроку повадку никто не объясняет:
// в осмотре только вид. Спрайт у всех один.
//
// Где взять: «Первый класс» DAIS -- лодаут; остальные -- чертёж (/singleton/cyber_script/deck_plan) плавает в Сети,
// расшифровка и сборка в deckware, файл .CD несут на фабрикатор робототехники, имплант ставит хирург.
// Кибер-Джекс и Горлекс -- только аплинк антагониста.
//
// Крючки:
//   script_cost(S)        сколько жара стоит запуск;      can_take(n)      примет ли дека столько;
//   add_heat(n)           весь жар идёт через неё;        script_ran(...)  скрипт сработал;
//   shot_mult()           множитель оружия;               noise            множитель заметности;
//   steady                не толкнуть и не оглушить;      deck_tick(R)     раз в CYBER_TICK в Сети;
//   overheat_saved(R)     TRUE -- от перегрева не выбросило;
//   ice_broken(H, R)      раннер R этой декой разбил лёд человека H;
//   hit_taken(R), session_started(R), session_ended(R).
// ---------------------------------------------------------------------------
#define CYBER_STALL_TIME     (5 SECONDS)
#define CYBER_VOICE_GAP      (9 SECONDS)
#define CYBER_GHOST_MIN      (35 SECONDS)
#define CYBER_GHOST_MAX      (95 SECONDS)

/obj/item/organ/internal/augment/active/cyberdeck
	var/noise = 1
	var/steady = FALSE
	/// предела нагрева нет
	var/limitless = FALSE
	/// раннер, который сидит в Сети с этой декой
	var/mob/observer/cyberspace/session

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	session = null
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/can_take(amount)
	return limitless || heat + amount <= max_heat

/obj/item/organ/internal/augment/active/cyberdeck/proc/add_heat(amount)
	heat = clamp(heat + amount, 0, max_heat)

/obj/item/organ/internal/augment/active/cyberdeck/proc/script_cost(singleton/cyber_script/S)
	return S.heat

/obj/item/organ/internal/augment/active/cyberdeck/proc/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/shot_mult()
	return 1

/obj/item/organ/internal/augment/active/cyberdeck/proc/stalled()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/proc/overheat_saved(mob/observer/cyberspace/R, source)
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/proc/hit_taken(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/ice_broken(mob/living/carbon/human/H, mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/session_started(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/session_ended(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/deck_tick(mob/observer/cyberspace/R)
	return

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !deck)
		return
	if (deck.session != src)
		deck.session = src
		deck.session_started(src)
	deck.deck_tick(src)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && deck && deck.session == src)
		deck.session = null
		deck.session_ended(src)
	return ..()

/// Оглушить до until: новое время не укорачивает прежнее.
/mob/observer/cyberspace/proc/stun_to(until)
	if (!deck || !deck.steady)
		stun_until = max(stun_until, until)

/// Сдвинуть против воли.
/mob/observer/cyberspace/proc/shoved(turf/N)
	if (!deck || !deck.steady)
		forceMove(N)

/mob/observer/cyberspace/step_delay()
	. = ..()
	if (!web_suspended && deck && deck.steady)
		. += 1

/// Жар ушёл в тело. Сессию такая боль не рвёт: раннер сам на это пошёл.
/obj/item/organ/internal/augment/active/cyberdeck/proc/burn_body(amount)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || amount <= 0)
		return
	H.apply_damage(amount, DAMAGE_BURN, pick(BP_HEAD, BP_CHEST))
	if (session && session.body == H)
		session.last_damage = H.getBruteLoss() + H.getFireLoss()


// ---------------------------------------------------------------------------
// DAIS «Первый класс». Учит детей программировать. Вслух.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/dais
	name = "DAIS First Class cyberdeck"
	desc = "A cranial cyberdeck for ages nine and up, with five script bays and rounded corners. There is a smiling sun on the casing."
	max_heat = 80
	script_bays = 5
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)
	var/next_voice = 0

/// Голос идёт из головы раннера: его слышат все, кто стоит у тела.
/obj/item/organ/internal/augment/active/cyberdeck/dais/proc/chirp(list/lines, sure = FALSE)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || (!sure && world.time < next_voice))
		return
	next_voice = world.time + CYBER_VOICE_GAP
	var/line = pick(lines)
	H.audible_message("<b>A child's voice</b> from inside [H]'s head says, \"[line]\"")
	playsound(H, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (session)
		session.console_print("<i>[line]</i>", "#ffe27a")

/obj/item/organ/internal/augment/active/cyberdeck/dais/session_started(mob/observer/cyberspace/R)
	chirp(list("Hello, friend! Today we are going to learn about loops!", "Welcome back! Did you wash your hands?", "Yay, computer time! Ask a grown-up to stay close."), TRUE)

/obj/item/organ/internal/augment/active/cyberdeck/dais/session_ended(mob/observer/cyberspace/R)
	chirp(list("Bye-bye! Do not forget your homework!", "All done! Now go and play outside!"), TRUE)

/obj/item/organ/internal/augment/active/cyberdeck/dais/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	if (!prob(40))
		return
	if (istype(S, /singleton/cyber_script/breach) || istype(S, /singleton/cyber_script/hard_breach))
		chirp(list("Uh-oh! That is not our computer!", "Did we ask before touching that?", "Somebody is going to be very sad about that firewall!"))
	else if (istype(S, /singleton/cyber_script/shiv) || istype(S, /singleton/cyber_script/lance))
		chirp(list("We do not throw sharp things!", "Ouch! Say sorry!", "Good aim! But violence is never the answer."))
	else
		chirp(list("Great job! You ran [lowertext(S.name)]!", "Wow! You are a real programmer now!", "[S.name]! Can you spell it?", "Gold star for you!"))

/obj/item/organ/internal/augment/active/cyberdeck/dais/hit_taken(mob/observer/cyberspace/R)
	chirp(list("Oopsie! Something bit us!", "That was a mistake. Mistakes help us grow!", "Ow! Shall we tell the teacher?", "You are doing it wrong, but I believe in you!"))


// ---------------------------------------------------------------------------
// NanoTrasen, опытный образец: одно гнездо задаром, другое втридорога. Какие -- жребий смены.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
	name = "NanoTrasen NT-7X cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. PROTOTYPE - NOT FOR SALE is stamped across it, then crossed out by hand."
	max_heat = 120
	var/free_bay
	var/hot_bay

/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen/Initialize()
	. = ..()
	free_bay = rand(1, script_bays)
	hot_bay = free_bay % script_bays + 1
	if (prob(80))
		hot_bay = (free_bay - 1 + rand(1, script_bays - 1)) % script_bays + 1

/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen/script_cost(singleton/cyber_script/S)
	. = ..()
	var/bay = scripts.Find(S)
	if (bay == free_bay)
		return 0
	if (bay && bay == hot_bay)
		return . * 2


// ---------------------------------------------------------------------------
// Ward-Takahashi: любит повторение. Сменил скрипт -- начинай сначала.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ward
	name = "Ward-Takahashi Kata cyberdeck"
	desc = "A cranial cyberdeck with nine script bays, machined so precisely that the seams are a matter of faith."
	script_bays = 9
	var/singleton/cyber_script/last_script
	var/streak = 0

/obj/item/organ/internal/augment/active/cyberdeck/ward/script_cost(singleton/cyber_script/S)
	return ..() * (S == last_script ? max(0.3, 1 - 0.15 * streak) : 1)

/obj/item/organ/internal/augment/active/cyberdeck/ward/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	streak = (S == last_script) ? streak + 1 : 1
	last_script = S


// ---------------------------------------------------------------------------
// Hephaestus: раскалённая бьёт сильнее.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/hephaestus
	name = "Hephaestus HI-Anvil cyberdeck"
	desc = "A cranial cyberdeck with five script bays and a heat sink made for something with wheels."
	max_heat = 150
	script_bays = 5
	hack_power = 0.7
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/obj/item/organ/internal/augment/active/cyberdeck/hephaestus/shot_mult()
	return 0.9 + heat / max_heat


// ---------------------------------------------------------------------------
// Zeng-Hu: часть жара забирает тело.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/zenghu
	name = "Zeng-Hu Harmony cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. Half of it is a cooling loop, and the loop has no radiator, only two vein clamps."
	max_heat = 90
	var/fever = 0

/obj/item/organ/internal/augment/active/cyberdeck/zenghu/add_heat(amount)
	var/mob/living/carbon/human/H = wearer()
	if (amount <= 0 || !istype(H) || H.stat == DEAD)
		return ..()
	var/share = amount * 0.4
	H.adjustHalLoss(share * 0.7)
	fever += share
	if (fever > 45)
		fever = 0
		H.vomit()
		to_chat(session || H, SPAN_WARNING("Your stomach turns over. Your blood is too warm."))
	return ..(amount - share)


// ---------------------------------------------------------------------------
// Bishop: тихая, хрупкая и слишком красивая.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/bishop
	name = "Bishop Lumen cyberdeck"
	desc = "A cranial cyberdeck with eight script bays in a shell of frosted glass. It feels like it would crack in a firm grip."
	max_heat = 90
	script_bays = 8
	max_damage = 18
	noise = 0.3

/obj/item/organ/internal/augment/active/cyberdeck/bishop/session_started(mob/observer/cyberspace/R)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	set_light(3, 0.7, "#6bffff")
	H.visible_message(SPAN_NOTICE("Pale blue light spreads under the skin of [H]'s skull."))

/obj/item/organ/internal/augment/active/cyberdeck/bishop/session_ended(mob/observer/cyberspace/R)
	set_light(0)


// ---------------------------------------------------------------------------
// Gilthari: каждый запуск -- ставка.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/gilthari
	name = "Gilthari Croupier cyberdeck"
	desc = "A cranial cyberdeck with six script bays, gold on every surface that has no reason to be gold."
	script_bays = 6

/obj/item/organ/internal/augment/active/cyberdeck/gilthari/script_cost(singleton/cyber_script/S)
	. = ..() * pick(0, 0, 0, 1, 1, 1, 2, 2, 3)
	if (heat + S.heat <= max_heat)                 // проигрыш догоняет до красной черты, но запуск не отменяет
		. = min(., max_heat - heat)
	if (session)
		sound_to(session, sound(. > S.heat ? 'sound/machines/buzz-two.ogg' : 'sound/machines/twobeep.ogg', volume = 15))


// ---------------------------------------------------------------------------
// Xion: шахтёрская. Медленно, зато с места не сдвинуть.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/xion
	name = "Xion Ballast cyberdeck"
	desc = "A cranial cyberdeck with six script bays. It weighs about as much as the head it goes into."
	max_heat = 130
	script_bays = 6
	steady = TRUE


// ---------------------------------------------------------------------------
// Morpheus: в ней кто-то есть.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/morpheus
	name = "Morpheus Tenant cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. The diagnostic light blinks back at you."
	own_power = 10
	var/next_whim = 0

/obj/item/organ/internal/augment/active/cyberdeck/morpheus/session_started(mob/observer/cyberspace/R)
	next_whim = world.time + rand(CYBER_GHOST_MIN, CYBER_GHOST_MAX)

/obj/item/organ/internal/augment/active/cyberdeck/morpheus/deck_tick(mob/observer/cyberspace/R)
	if (world.time < next_whim || R.web_suspended)
		return
	next_whim = world.time + rand(CYBER_GHOST_MIN, CYBER_GHOST_MAX)
	var/turf/goal
	var/best = INFINITY
	for (var/datum/D in R.shot_targets(6))          // ей всё равно, друг это или враг
		var/turf/T = R.shot_turf(D)
		var/d = get_dist(R, T)
		if (d && d < best)
			best = d
			goal = T
	var/list/ready = list()
	for (var/singleton/cyber_script/S in scripts)
		if (S.menu_only || R.script_ready_at(S) > world.time || (goal ? (S.aim != "any") : (S.aim != "self")))
			continue
		ready += S
	if (!length(ready))
		return
	R.console_print(pick("i will do it.", "mine.", "you were slow.", "excuse me.", "let me."), "#b9a6ff")
	R.land_script(pick(ready), goal || R.loc, FALSE, goal ? get_dir(R, goal) : 0)


// ---------------------------------------------------------------------------
// Sinnesloschen: вместо выброса глохнет. Помогает удар по голове.
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// дека в голове заглохла
	var/obj/item/organ/internal/augment/active/cyberdeck/sinnes/cyber_stalled

/obj/item/organ/internal/augment/active/cyberdeck/sinnes
	name = "Sinnesloschen Model 3 cyberdeck"
	desc = "A cranial cyberdeck with seven script bays, painted hospital green. One dent in the casing looks like it came from the factory."
	max_heat = 110
	var/stalled_until = 0

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/stalled()
	return stalled_until > world.time

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/overheat_saved(mob/observer/cyberspace/R, source)
	take_internal_damage(3)
	if (is_broken())
		return FALSE
	heat = max_heat * 0.6
	stalled_until = world.time + CYBER_STALL_TIME
	R.stun_until = max(R.stun_until, stalled_until)
	R.command_flash()
	R.cyber_title("...", null, CYBER_COLOR_DEAD)
	R.console_error("[source]: no ignition.")
	var/mob/living/carbon/human/H = wearer()
	if (istype(H))
		H.cyber_stalled = src
		H.audible_message(SPAN_WARNING("Something in [H]'s head coughs, rattles and goes quiet."))
		playsound(H, 'sound/machines/buzz-two.ogg', 40, TRUE)
	addtimer(new Callback(src, PROC_REF(restart)), CYBER_STALL_TIME)
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/proc/restart(kicked = FALSE)
	if (QDELETED(src) || (!kicked && stalled()))
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || H.cyber_stalled != src)
		return
	H.cyber_stalled = null
	stalled_until = 0
	H.audible_message(SPAN_NOTICE("The thing in [H]'s head turns over and starts to hum."))
	playsound(H, 'sound/machines/ping.ogg', 35, TRUE)
	if (!session)
		return
	if (kicked)
		session.stun_until = 0
		session.last_damage = H.getBruteLoss() + H.getFireLoss()       // этот удар связь не рвёт
	session.command_flash()
	sound_to(session, sound('sound/machines/synth_yes.ogg', volume = 30))


// ---------------------------------------------------------------------------
// Кибер-Джекс, самосбор: красной черты нет, дальше горит раннер. Спасает лёд.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/jacks
	name = "homebrew cyberdeck"
	desc = "A cranial cyberdeck with ten script bays, soldered by hand. The thermal guard has been cut out with pliers. 12-57 is scratched on the inside."
	max_heat = 70
	script_bays = 10
	limitless = TRUE
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/tapeworm, /singleton/cyber_script/shiv/trio, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/// Холодно ли телу: лёд, снег, душ, мороз в отсеке.
/obj/item/organ/internal/augment/active/cyberdeck/jacks/proc/chilled(mob/living/carbon/human/H)
	if (H.bodytemperature < 295)
		return TRUE
	var/turf/T = get_turf(H)
	if (!T)
		return FALSE
	for (var/obj/structure/hygiene/shower/W in T)
		if (W.on)
			return TRUE
	var/datum/gas_mixture/G = T.return_air()
	return G && G.temperature < T0C + 8

/obj/item/organ/internal/augment/active/cyberdeck/jacks/add_heat(amount)
	var/over = heat + amount - max_heat
	..()
	if (over <= 0)
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	burn_body(over * (chilled(H) ? 0.06 : 0.35))
	if (session)
		session.lens_kick(1.4, 4)
		sound_to(session, sound('sound/effects/sparks1.ogg', volume = 25))
	if (prob(30))
		H.visible_message(SPAN_WARNING("Smoke curls out of [H]'s ear."))

/obj/item/organ/internal/augment/active/cyberdeck/jacks/overheat_saved(mob/observer/cyberspace/R, source)
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/jacks/deck_tick(mob/observer/cyberspace/R)
	var/mob/living/carbon/human/H = wearer()
	if (heat && istype(H) && chilled(H))
		heat = max(0, heat - 1)


// ---------------------------------------------------------------------------
// Мародёры Горлекса: абордаж. Разбил лёд -- обыскал карманы.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/gorlex
	name = "Gorlex Boarder cyberdeck"
	desc = "A cranial cyberdeck with seven script bays and somebody else's serial number filed off. Blood-red, naturally."
	max_heat = 110
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/tapeworm, /singleton/cyber_script/shiv, /singleton/cyber_script/hook/harpoon, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/obj/item/organ/internal/augment/active/cyberdeck/gorlex/ice_broken(mob/living/carbon/human/H, mob/observer/cyberspace/R)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
	if (!D || D == src)
		return
	var/what
	if (length(D.loot) && length(loot) < loot_max)
		var/datum/L = pick(D.loot)
		D.loot -= L
		loot += L
		what = cyber_loot_name(L)
	else if (!D.endless)
		var/list/copies = list()
		for (var/singleton/cyber_script/S in D.code)
			if (D.code[S] > 0 && code[S] < S.stock_max)
				copies += S
		if (!length(copies))
			return
		var/singleton/cyber_script/S = pick(copies)
		D.spend_code(S)
		add_code(S)
		what = S.title()
	if (!what || !R || R.leaving)
		return
	R.cyber_title("LOOT", what, "#ff5a4a")
	sound_to(R, sound('sound/machines/synth_yes.ogg', volume = 30))
	cyber_log("looted [what] from the deck of [key_name(H)].", R)

/// Дека, через которую человек сейчас в Сети, иначе его имплант.
/mob/living/carbon/human/proc/deck_in_use()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.body == src)
			return R.deck
	return get_cyberdeck()


// ---------------------------------------------------------------------------
// Чертёж деки в Сети: схематика, которая собирается в файл .CD для фабрикатора робототехники
// ---------------------------------------------------------------------------
/singleton/cyber_script/deck_plan
	name = "DECK PLAN"
	hand_color = "#6cd8b8"
	schematic_power = 40
	source = "// mechanical drawing, 41 sheets. bring it to a robotics fabricator"
	var/deck_type
	var/build_type = ROBOTFAB
	var/category = "Cyberdecks"
	var/list/materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 4000, MATERIAL_SILVER = 2000, MATERIAL_GOLD = 2000)
	var/datum/design/design

/singleton/cyber_script/deck_plan/nfo()
	return "[name]\n(c) [maker]. Cranial cyberdeck, production drawing.\n----------------\n[source]"

/singleton/cyber_script/deck_plan/compiled_file()
	if (!design)
		var/obj/item/I = deck_type
		design = new /datum/design
		design.name = initial(I.name)
		design.shortname = design.name
		design.item_name = design.name
		design.desc = initial(I.desc)
		design.id = "deck_[ckey(design.name)]"
		design.build_path = deck_type
		design.build_type = build_type
		design.materials = materials
		design.category = list(category)
		design.time = 30
		design.AssembleDesignUIData()
		var/datum/computer_file/binary/design/F = new
		F.design = design
		F.on_design_set()
		F.size = 4
		design.file = F
	return design.file.clone()

/// Чертёж прибора: печатает протолат.
/singleton/cyber_script/deck_plan/device
	hand_color = "#6cd8b8"
	schematic_power = 30
	build_type = PROTOLATHE
	category = "Recovered"
	source = "// mechanical drawing, 12 sheets. bring it to a protolathe"

/singleton/cyber_script/deck_plan/device/nfo()
	return "[name]\n(c) [maker]. Production drawing.\n----------------\n[source]"

/singleton/cyber_script/deck_plan/nanotrasen
	name = "NT-7X DECK"
	maker = "NanoTrasen"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
/singleton/cyber_script/deck_plan/ward
	name = "KATA DECK"
	maker = "Ward-Takahashi"
	schematic_weight = 3
	schematic_power = 60
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/ward
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 4000, MATERIAL_DIAMOND = 1000)
/singleton/cyber_script/deck_plan/hephaestus
	name = "HI-ANVIL DECK"
	maker = "Hephaestus Industries"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/hephaestus
	materials = list(MATERIAL_STEEL = 14000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 2000)
/singleton/cyber_script/deck_plan/zenghu
	name = "HARMONY DECK"
	maker = "Zeng-Hu Pharmaceuticals"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/zenghu
/singleton/cyber_script/deck_plan/bishop
	name = "LUMEN DECK"
	maker = "Bishop Cybernetics"
	schematic_weight = 4
	schematic_power = 50
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/bishop
	materials = list(MATERIAL_STEEL = 2000, MATERIAL_GLASS = 12000, MATERIAL_SILVER = 3000)
/singleton/cyber_script/deck_plan/gilthari
	name = "CROUPIER DECK"
	maker = "Gilthari Exports"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/gilthari
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 2000, MATERIAL_GOLD = 8000)
/singleton/cyber_script/deck_plan/xion
	name = "BALLAST DECK"
	maker = "Xion Industrial"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/xion
	materials = list(MATERIAL_STEEL = 16000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1000)
/singleton/cyber_script/deck_plan/morpheus
	name = "TENANT DECK"
	maker = "Morpheus Cyberkinetics"
	schematic_weight = 3
	schematic_power = 60
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/morpheus
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 3000, MATERIAL_PHORON = 1000)
/singleton/cyber_script/deck_plan/sinnes
	name = "MODEL 3 DECK"
	maker = "Sinnesloschen Electronics"
	schematic_weight = 4
	schematic_power = 30
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/sinnes
	materials = list(MATERIAL_STEEL = 9000, MATERIAL_GLASS = 2000)


// ---------------------------------------------------------------------------
// Имплантеры: аплинк и спавн администрацией
// ---------------------------------------------------------------------------
/obj/item/device/augment_implanter/cyberdeck/dais
	augment = /obj/item/organ/internal/augment/active/cyberdeck/dais
/obj/item/device/augment_implanter/cyberdeck/nanotrasen
	augment = /obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
/obj/item/device/augment_implanter/cyberdeck/ward
	augment = /obj/item/organ/internal/augment/active/cyberdeck/ward
/obj/item/device/augment_implanter/cyberdeck/hephaestus
	augment = /obj/item/organ/internal/augment/active/cyberdeck/hephaestus
/obj/item/device/augment_implanter/cyberdeck/zenghu
	augment = /obj/item/organ/internal/augment/active/cyberdeck/zenghu
/obj/item/device/augment_implanter/cyberdeck/bishop
	augment = /obj/item/organ/internal/augment/active/cyberdeck/bishop
/obj/item/device/augment_implanter/cyberdeck/gilthari
	augment = /obj/item/organ/internal/augment/active/cyberdeck/gilthari
/obj/item/device/augment_implanter/cyberdeck/xion
	augment = /obj/item/organ/internal/augment/active/cyberdeck/xion
/obj/item/device/augment_implanter/cyberdeck/morpheus
	augment = /obj/item/organ/internal/augment/active/cyberdeck/morpheus
/obj/item/device/augment_implanter/cyberdeck/sinnes
	augment = /obj/item/organ/internal/augment/active/cyberdeck/sinnes
/obj/item/device/augment_implanter/cyberdeck/jacks
	augment = /obj/item/organ/internal/augment/active/cyberdeck/jacks
/obj/item/device/augment_implanter/cyberdeck/gorlex
	augment = /obj/item/organ/internal/augment/active/cyberdeck/gorlex

/datum/uplink_item/item/augment/cyber_neuroport
	name = "Neuroport (arm)"
	desc = "A forearm socket with a retractable datajack. A cyberdeck is useless without one."
	item_cost = 8
	path = /obj/item/device/augment_implanter/neuroport

/datum/uplink_item/item/augment/cyber_deck_jacks
	name = "Homebrew Cyberdeck (head)"
	desc = "A hand-soldered cyberdeck from the Cyber-Jacks: ten script bays and no thermal guard. Keep ice nearby. A neuroport is sold separately."
	item_cost = 28
	path = /obj/item/device/augment_implanter/cyberdeck/jacks

/datum/uplink_item/item/augment/cyber_deck_gorlex
	name = "Gorlex Boarder Cyberdeck (head)"
	desc = "A seven-bay cyberdeck of the Gorlex Marauders. It goes through the pockets of whoever's ICE you break. A neuroport is sold separately."
	item_cost = 28
	path = /obj/item/device/augment_implanter/cyberdeck/gorlex

#undef CYBER_STALL_TIME
#undef CYBER_VOICE_GAP
#undef CYBER_GHOST_MIN
#undef CYBER_GHOST_MAX


// ===========================================================================
// РАЗДЕЛ «botwar»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВОЙНА БОТНЕТОВ И РЕЖИМЫ НАГРУЗКИ.
// Режим один на весь ботнет, переключается в botctl (раздел Load) или командой "botnet <режим>", CYBER_MODE_SWITCH
// машины простаивают. Мощность на сборку и расшифровку ботнет даёт только в первом:
//   compute    считает («payloads», «schematics», «cipher»);
//   mining     копит монету: CYBER_COIN_WORK TFLOPS x с за штуку. Тянет ток, шумит. Кошелёк пишут на флешку, банкомат
//              меняет его на наличные по курсу; курс проседает от каждого обмена. Выходят гроши, так и задумано;
//   failover   удар, который прошёл бы в деку хозяина, сжигает вместо неё одну машину;
//   raid       машины дерутся с чужими в CYBER_RAID_REACH тайлах: чем больше своих рядом, тем вернее. Горят обе стороны;
//   telemetry  машина докладывает хозяину о каждом чужом аватаре рядом.
//
// Чужого бота видно вблизи и после PING. Его бьёт любое оружие (struck), накрывает LOGIC BOMB, а SERIAL переписывает
// на себя. Сгоревший бот отдаёт хозяину жаром. Всё враждебное идёт через burn(): там и GOSTINETS.
//   FUSE      код: огонь бежит по чужому ботнету с машины на машину, пока соседняя ближе CYBER_FUSE_REACH.
//              Хозяин видит, какая следующая, и может её отпустить -- огонь встанет;
//   GOSTINETS  код: подарок в своей машине. Кто её сожжёт или перепишет -- остаётся без льда и с горячей декой;
//   PODNOZHKA  скрипт: встать за спиной у чужого раннера и не отходить. Не обернулся -- вылетел из Сети.
// ---------------------------------------------------------------------------
#define CYBER_MODE_SWITCH   (10 SECONDS)
#define CYBER_MODE_BEAT     (5 SECONDS)
#define CYBER_COIN_WORK     600             // десять консолей -- десять монет в минуту
#define CYBER_COIN_FLOOR    0.2
#define CYBER_COIN_SLIP     0.001           // настолько падает курс от одной монеты
#define CYBER_COIN_HEAL     0.01            // и настолько отрастает за минуту
#define CYBER_RAID_REACH    7
#define CYBER_WATCH_REACH   6
#define CYBER_WATCH_GAP     (30 SECONDS)
#define CYBER_BOT_WOUNDS    6
#define CYBER_BOT_RECOIL    6
#define CYBER_BOT_SENSE     4               // ближе этого чужой бот виден и без PING
#define CYBER_FUSE_REACH    8
#define CYBER_FUSE_TIME     25
#define CYBER_FUSE_HOPS     8
#define CYBER_GIFT_HEAT     70
#define CYBER_TRIP_TIME     25
#define CYBER_TRIP_STEP     3
#define CYBER_BOT_OWN       "#86dc7c"

// ---------------------------------------------------------------------------
// Бот как цель
// ---------------------------------------------------------------------------
/datum/cyber_bot
	var/wounds = 0
	/// внутри GOSTINETS
	var/singleton/cyber_script/gostinets/gift
	/// "\ref раннера" -> когда о нём докладывать снова
	var/list/reported

/datum/cyber_bot/proc/spot()
	return get_turf(target)

/datum/cyber_bot/proc/struck(amount, mob/observer/cyberspace/by, weapon)
	wounds += amount
	if (wounds >= CYBER_BOT_WOUNDS)
		burn(by, weapon)

/// Запись в журнале консоли: её читает следователь.
/datum/cyber_bot/proc/note(text)
	var/obj/machinery/computer/C = target
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - [text]")

/// Бота уничтожили. by -- чья рука, если она в Сети. recoil -- отдаёт ли жаром хозяину.
/datum/cyber_bot/proc/burn(mob/observer/cyberspace/by, how, recoil = TRUE)
	if (QDELETED(src))
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/D = deck
	var/obj/O = target
	var/turf/T = spot()
	var/singleton/cyber_script/gostinets/trap = gift
	gift = null
	note("background process killed: [how]")
	qdel(src)
	if (T)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		cyber_malfunction_fx(cyber_anchor(O) || O, "#ff8a3a", TRUE)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.z == T.z)
				R.cyber_ring(T, "#ff8a3a", 2, 6)
	if (!QDELETED(D))
		D.tell("NODE LOST: [T ? cyber_area_name(T) : "?"], [how].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
		if (recoil && D.session)
			D.add_heat(CYBER_BOT_RECOIL)
	if (trap)
		trap.opened(by, T, O)

/// Бот теперь работает на другую деку.
/datum/cyber_bot/proc/turn_over(obj/item/organ/internal/augment/active/cyberdeck/D, mob/observer/cyberspace/by)
	if (gift)
		burn(by, "foreign handshake")
		return FALSE
	var/obj/item/organ/internal/augment/active/cyberdeck/old = deck
	deck = D
	wounds = 0
	reported = null
	note("background process changed its controller")
	if (!QDELETED(old))
		old.tell("NODE TAKEN: [cyber_area_name(target)].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
	return TRUE

/// Сказать хозяину деки, где бы он ни был.
/obj/item/organ/internal/augment/active/cyberdeck/proc/tell(text, col, noise_file)
	if (session && !session.leaving)
		session.console_print(text, col)
		if (noise_file)
			sound_to(session, sound(noise_file, volume = 25))
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	to_chat(H, "<span style='color: [col]; font-family: monospace;'>[text]</span>")
	if (noise_file)
		sound_to(H, sound(noise_file, volume = 20))

/// Росчерк между двумя точками, который никто из раннеров сам не рисовал.
/singleton/cyber_web/proc/line_fx(turf/A, turf/B, col)
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.leaving && !QDELETED(R))
			R.shot_fx(A, B, col, 3)                // видят все, кто рядом, рисует любой
			return

/mob/observer/cyberspace
	var/list/shown_bots = list()

/mob/observer/cyberspace/proc/senses_bot(datum/cyber_bot/B)
	var/atom/A = QDELETED(B.target) ? null : cyber_anchor(B.target)
	if (!A || A.z != z)
		return FALSE
	return B.deck == deck || get_dist(src, A) <= CYBER_BOT_SENSE || web.reveal_end(B.target)

/// Чужие боты машины O.
/mob/observer/cyberspace/proc/foreign_bots(obj/O)
	. = list()
	for (var/datum/cyber_bot/B in web.botnet)
		if (B.target == O && B.deck != deck && !QDELETED(B))
			. += B

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_bots)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_bot/B in web.botnet)
		if (!senses_bot(B))
			continue
		var/atom/movable/A = cyber_anchor(B.target)
		if (!visible[get_turf(A)])
			continue
		keep[B] = TRUE
		var/fresh = !shown_bots[B]
		var/image/I = place(shown_bots, B, A, "sigil", CYBER_LAYER_NODE - 0.2, B.deck == deck ? CYBER_BOT_OWN : B.deck_color(), fresh ? 200 : null)
		if (fresh)
			I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
			I.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
			animate(I, transform = turn(matrix(0.85, 0, 0, 0, 0.85, 0), 120), alpha = 110, time = 10, loop = -1)
			animate(transform = turn(matrix(0.7, 0, 0, 0, 0.7, 0), 240), alpha = 200, time = 10)
			animate(transform = matrix(0.7, 0, 0, 0, 0.7, 0), time = 10)
	prune(shown_bots, keep)

/// У каждого чужого ботнета свой цвет: видно, что хозяин один.
/datum/cyber_bot/proc/deck_color()
	var/static/list/cols = list("#ff8a3a", "#e6bc46", "#dc48a8", "#9484c8", "#ff6a5a", "#5aa0ff")
	return cols[hex2num(copytext(md5("\ref[deck]"), 1, 3)) % length(cols) + 1]


// ---------------------------------------------------------------------------
// Чем его бьют
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/shot_turf(datum/D)
	var/datum/cyber_bot/B = D
	return istype(B) ? (QDELETED(B) || QDELETED(B.target) ? null : B.spot()) : ..()

/mob/observer/cyberspace/shot_targets(reach)
	. = ..()
	for (var/datum/cyber_bot/B in web.botnet)
		if (B.deck != deck && senses_bot(B) && get_dist(src, B.spot()) <= reach)
			. += B

/mob/observer/cyberspace/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	var/datum/cyber_bot/B = D
	if (!istype(B))
		return ..()
	spark_fx(B.spot(), "#ff8a3a", 1.1)
	B.struck(amount * (deck ? deck.shot_mult() : 1), src, weapon)

/mob/observer/cyberspace/bomb_blast(turf/T)
	. = ..()
	if (QDELETED(src) || !web || !T)
		return
	for (var/datum/cyber_bot/B in web.botnet.Copy())
		var/turf/S = QDELETED(B) ? null : B.spot()
		if (S && S.z == T.z && get_dist(S, T) <= 2)
			B.burn(B.deck == deck ? null : src, "LOGIC BOMB")

// SERIAL по машине с чужим ботом: стена падает, а бот переходит к взломщику.
/singleton/cyber_script/hard_breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. || !isobj(target) || !length(user.foreign_bots(target)) || !user.deck || !user.deck.can_take(CYBER_BREACH_HARD_HEAT))
		return
	var/turf/T = get_turf(target)
	if (T && T.z == user.z && get_dist(user, T) <= CYBER_PROXY_RANGE)
		return null

/mob/observer/cyberspace/hard_breach(obj/O)
	. = ..()
	if (QDELETED(src) || leaving || !deck || QDELETED(O) || !web.is_breached(O))
		return
	for (var/datum/cyber_bot/B in foreign_bots(O))
		var/obj/item/organ/internal/augment/active/cyberdeck/old = B.deck
		var/whose = (old && old.session) ? old.session.runner_tag() : "somebody who is not here"
		if (!B.turn_over(deck, src))
			return
		cyber_ring(get_turf(O), CYBER_BOT_OWN, 3, 7)
		console_print("[web.nid_of(O)]: it worked for [whose]. Now it works for you.", CYBER_BOT_OWN)
		cyber_log("took over a bot on \the [O].", src, get_turf(O))


// ---------------------------------------------------------------------------
// Режимы
// ---------------------------------------------------------------------------
/proc/cyber_bot_modes()
	var/static/list/modes = list("compute" = "Compute", "mining" = "Mining", "failover" = "Failover", "raid" = "Raid", "telemetry" = "Telemetry")
	return modes

/obj/item/organ/internal/augment/active/cyberdeck
	var/bot_mode = "compute"
	var/mode_until = 0
	var/mode_beating = FALSE
	/// намайненное
	var/coins = 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/set_bot_mode(mode)
	if (!cyber_bot_modes()[mode] || mode == bot_mode || mode_until > world.time)
		return FALSE
	bot_mode = mode
	mode_until = world.time + CYBER_MODE_SWITCH
	for (var/datum/cyber_bot/B in bots())
		B.note("background process restarted[mode == "mining" ? ", processor load 100%" : ""]")
	if (!mode_beating && mode != "compute")
		mode_beating = TRUE
		addtimer(new Callback(src, PROC_REF(mode_beat)), CYBER_MODE_BEAT)
	return TRUE

/// Мощность машин, чем бы они ни были заняты.
/obj/item/organ/internal/augment/active/cyberdeck/proc/raw_power()
	. = 0
	for (var/datum/cyber_bot/B in bots())
		. += B.power()

/singleton/cyber_web/bot_power(obj/item/organ/internal/augment/active/cyberdeck/D)
	if (D.bot_mode != "compute" || D.mode_until > world.time)
		return 0
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/compile_denial(singleton/cyber_script/S)
	. = ..()
	if (. && istype(S) && !compiling && raw_power() > 0)
		return "The botnet is busy with something else."

/obj/item/organ/internal/augment/active/cyberdeck/proc/mode_beat()
	if (QDELETED(src))
		return
	if (bot_mode == "compute")
		mode_beating = FALSE
		return
	addtimer(new Callback(src, PROC_REF(mode_beat)), CYBER_MODE_BEAT)
	if (is_broken() || mode_until > world.time)
		return
	var/list/live = list()
	for (var/datum/cyber_bot/B in bots())
		if (B.power())
			live += B
	if (!length(live))
		return
	switch (bot_mode)
		if ("mining")
			beat_mining(live)
		if ("raid")
			beat_raid(live)
		if ("telemetry")
			beat_telemetry(live)


// --- mining
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_mining(list/live)
	for (var/datum/cyber_bot/B in live)
		coins += B.power() * (CYBER_MODE_BEAT / 10) / CYBER_COIN_WORK
		B.wear(CYBER_MODE_BEAT)
		var/obj/machinery/M = B.target
		if (istype(M))
			M.use_power_oneoff(2000)
	var/datum/cyber_bot/hot = pick(live)               // вентиляторы на пределе: слышно и видно
	if (prob(40))
		playsound(hot.spot(), 'sound/machines/dotprinter.ogg', 15, TRUE)
	if (prob(15))
		cyber_malfunction_fx(cyber_anchor(hot.target) || hot.target, "#e6bc46", FALSE)

/singleton/cyber_web
	/// талеров за монету: обычный курс смены, нынешний и когда его считали
	var/coin_base = 0
	var/coin_now = 0
	var/coin_seen = 0

/singleton/cyber_web/proc/coin_rate()
	if (!coin_base)
		coin_base = rand(50, 110) / 100
		coin_now = coin_base
	else
		coin_now = min(coin_base, coin_now + CYBER_COIN_HEAL * (world.time - coin_seen) / (1 MINUTE))
	coin_seen = world.time
	return coin_now

/datum/computer_file/data/cyber_wallet
	filename = "wallet"
	filetype = "WLT"
	size = 1
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/coins = 0

/datum/computer_file/data/cyber_wallet/clone(rename = 0)
	var/datum/computer_file/data/cyber_wallet/F = ..()
	F.coins = 0
	F.stored_data = "COPY PROTECTION: this wallet is empty."
	return F

/datum/computer_file/data/cyber_wallet/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_wallet/cyber_readout()
	return coins ? list("[filename].WLT", stored_data, "#e6bc46") : null

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_wallet(obj/item/stock_parts/computer/hard_drive/portable/drive)
	if (!drive)
		return "No data crystal."
	if (coins < 0.01)
		return "The wallet is empty."
	var/datum/computer_file/data/cyber_wallet/F = new
	F.coins = coins
	F.stored_data = "[round(coins, 0.01)] coins. Bearer wallet: whoever holds it owns it."
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the file: no space or write protection."
	coins = 0
	return null

/obj/item/stock_parts/computer/hard_drive/portable/resolve_attackby(atom/A, mob/living/user, click_params)
	var/obj/machinery/atm/M = A
	if (istype(M))
		for (var/datum/computer_file/data/cyber_wallet/F in stored_files)
			if (F.coins)
				cash_in(F, M, user)
				return TRUE
	return ..()

/obj/item/stock_parts/computer/hard_drive/portable/proc/cash_in(datum/computer_file/data/cyber_wallet/F, obj/machinery/atm/M, mob/living/user)
	if (!M.is_powered() || M.emagged)
		to_chat(user, SPAN_WARNING("\The [M] does not react."))
		return
	user.visible_message(SPAN_NOTICE("[user] holds \the [src] to \the [M]."), SPAN_NOTICE("You hold \the [src] to \the [M]."))
	if (!do_after(user, 3 SECONDS, M) || !in_hands_of(user) || QDELETED(F) || !(F in stored_files) || !M.is_powered())
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/rate = web.coin_rate()
	var/sum = round(F.coins * rate)
	if (sum < 1)
		playsound(M, 'sound/machines/buzz-sigh.ogg', 25, TRUE)
		to_chat(user, SPAN_WARNING("\The [M] beeps: \"Exchange rate [round(rate, 0.01)]. The amount is below the minimum.\""))
		return
	var/sold = F.coins
	if (!remove_file(F))
		to_chat(user, SPAN_WARNING("\The [src] is write-protected."))
		return
	qdel(F)
	web.coin_now = max(CYBER_COIN_FLOOR, rate - sold * CYBER_COIN_SLIP)
	playsound(M, 'sound/items/polaroid1.ogg', 50, TRUE)
	spawn_money(sum, M.loc, user)
	// квитанция -- след: касса, время, сумма
	var/obj/item/paper/P = new (M.loc)
	P.SetName("exchange receipt")
	P.info = "<b>EXCHANGE RECEIPT</b><hr>[M.machine_id]<br>[stationtime2text()], [stationdate2text()]<br>Sold: [round(sold, 0.01)] coins<br>Rate: [round(rate, 0.01)]<br>Paid: [sum] [GLOB.using_map.local_currency_name]<hr>Origin of funds: not stated."
	M.add_fingerprint(user)
	cyber_log("cashed in [round(sold, 0.01)] mined coins for [sum].", user, get_turf(M))


// --- failover
/// Лёд ещё держит -- удар его. Дальше, вместо деки, горит машина.
/mob/observer/cyberspace/defense_burn(heat, damage, source, exposure = 0)
	if (leaving || QDELETED(src) || heat <= 0 || !deck || deck.bot_mode != "failover" || deck.mode_until > world.time)
		return ..()
	var/mob/living/carbon/human/H = body
	if (istype(H) && !H.body_ice_open())
		return ..()
	for (var/datum/cyber_bot/B in shuffle(deck.bots()))
		if (!B.power() || istype(B, /datum/cyber_bot/core))      // ядро собой не закрывает
			continue
		expose(exposure)
		lens_kick(1.2, 4)
		B.burn(null, "[source]", FALSE)
		return
	return ..()


// --- raid
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_raid(list/live)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_bot/mine in shuffle(live))
		var/turf/A = mine.spot()
		for (var/datum/cyber_bot/foe in web.botnet)
			if (QDELETED(foe) || QDELETED(foe.target) || QDELETED(foe.deck) || foe.deck == src)
				continue
			var/turf/B = foe.spot()
			if (!A || !B || A.z != B.z || get_dist(A, B) > CYBER_RAID_REACH)
				continue
			if (prob(50))                                  // одна схватка за раз
				raid_duel(mine, foe, A, B)
			return

/obj/item/organ/internal/augment/active/cyberdeck/proc/raid_duel(datum/cyber_bot/mine, datum/cyber_bot/foe, turf/A, turf/B)
	var/attack = raid_weight(B)
	var/hold = foe.deck.raid_weight(B) * (foe.deck.bot_mode == "raid" ? 1 : 0.5)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.line_fx(A, B, mine.deck_color())
	if (rand() * (attack + hold) < attack)
		var/trapped = foe.gift
		foe.burn(null, "raided")
		if (trapped)
			mine.burn(null, "raided")
	else
		mine.burn(null, "raid beaten off")

/// Сколько силы этой деки стоит вокруг тайла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/raid_weight(turf/T)
	. = 0
	for (var/datum/cyber_bot/B in bots())
		var/turf/S = B.spot()
		if (S && S.z == T.z && get_dist(S, T) <= CYBER_RAID_REACH)
			. += max(1, B.power())


// --- telemetry
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_telemetry(list/live)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.deck == src || R.leaving || R.web_suspended)
			continue
		for (var/datum/cyber_bot/B in live)
			var/turf/T = B.spot()
			var/key = "\ref[R]"
			if (!T || T.z != R.z || get_dist(T, R) > CYBER_WATCH_REACH || (B.reported && B.reported[key] > world.time))
				continue
			LAZYINITLIST(B.reported)
			B.reported[key] = world.time + CYBER_WATCH_GAP
			tell("[web.nid_of(B.target)], [cyber_area_name(T)]: [R.runner_tag()], [cyber_bearing(T, R)].", "#9ad0ff", 'sound/machines/quiet_beep.ogg')
			if (session && !session.leaving)
				session.cyber_ring(T, "#9ad0ff", 3, 8)
			break


// --- команда
/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd != "botnet" || !deck || !length(args_list))
		return ..()
	var/word = lowertext(args_list[1])
	if (word == "cut")
		var/id = length(args_list) > 1 ? uppertext(args_list[2]) : null
		for (var/datum/cyber_bot/B in deck.bots())
			if (uppertext(web.nid_of(B.target)) == id)
				qdel(B)
				console_print("[id] released.", CYBER_BOT_OWN)
				return TRUE
		console_error("No such node.")
		return TRUE
	if (!cyber_bot_modes()[word])
		console_error("botnet: '[word]'?")
	else if (deck.set_bot_mode(word))
		console_print("BOTNET: [cyber_bot_modes()[word]].", CYBER_BOT_OWN)
	else
		console_error("The botnet is [deck.bot_mode == word ? "already on it" : "still restarting"].")
	return TRUE


// ---------------------------------------------------------------------------
// FUSE
// ---------------------------------------------------------------------------
/singleton/cyber_script/fuse
	name = "FUSE"
	desc = "One-shot code. Set it on a foreign bot: the fire walks from machine to machine for as long as the next one stands close enough. The owner sees which one is next."
	heat = 20
	cooldown = 20 SECONDS
	command = "fuse"
	usage = "fuse"
	hand = "hand_fitil"
	hand_color = "#ff9a3c"
	aim = "any"
	stock_max = 1
	build_work = 2500
	schematic_weight = 6
	schematic_power = 40
	source = {"on "fuse" or release(THEIR MACHINE):
  wait(2.5); burn(it); next = nearest(same owner, 8 tiles)
  while (next) goto wait; // eight times and out of cord
  owner hears the hiss. "botnet cut" NID -- and there is no next
// plant your own far from each other. i did not"}

/singleton/cyber_script/fuse/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	var/best = at ? 2 : CYBER_FUSE_REACH + 1
	for (var/datum/cyber_bot/B in user.web.botnet)
		if (B.deck == user.deck || !user.senses_bot(B) || get_dist(user, B.spot()) > CYBER_PROXY_RANGE)
			continue
		var/d = get_dist(at || user.loc, B.spot())
		if (d < best)
			best = d
			. = B

/singleton/cyber_script/fuse/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!prey(user))
		return "FUSE: nothing here burns."

/singleton/cyber_script/fuse/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = prey(user)
	return B ? list(B.spot()) : ..()

/singleton/cyber_script/fuse/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = prey(user)
	cyber_log("set a fuse to somebody's botnet.", user, B.spot())
	hiss(user, B, CYBER_FUSE_HOPS, user.loc)

/singleton/cyber_script/fuse/proc/hiss(mob/observer/cyberspace/user, datum/cyber_bot/B, left, turf/back)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = B.spot()
	B.deck?.tell("FUSE: the fire goes to [web.nid_of(B.target)], [cyber_area_name(T)].", hand_color, 'sound/machines/triple_beep.ogg')
	if (back && back != T)
		web.line_fx(back, T, hand_color)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.client && !R.leaving && R.z == T.z && get_dist(R, T) <= 14)
			R.tile_warning(list(T), hand_color, CYBER_FUSE_TIME)
	addtimer(new Callback(src, PROC_REF(catch_fire), user, B, B.deck, left, T), CYBER_FUSE_TIME)

/singleton/cyber_script/fuse/proc/catch_fire(mob/observer/cyberspace/user, datum/cyber_bot/B, obj/item/organ/internal/augment/active/cyberdeck/D, left, turf/T)
	if (QDELETED(B) || B.deck != D)                  // отпустили или перехватили: дальше гореть нечему
		return
	var/mob/observer/cyberspace/hand = (QDELETED(user) || user.leaving) ? null : user
	B.burn(hand, name)
	if (--left <= 0 || QDELETED(D))
		return
	var/datum/cyber_bot/next
	var/best = CYBER_FUSE_REACH + 1
	for (var/datum/cyber_bot/N in D.bots())
		var/turf/S = N.spot()
		if (S && S.z == T.z && get_dist(S, T) < best)
			best = get_dist(S, T)
			next = N
	if (next)
		hiss(hand, next, left, T)


// ---------------------------------------------------------------------------
// GOSTINETS
// ---------------------------------------------------------------------------
/singleton/cyber_script/gostinets
	name = "GOSTINETS"
	desc = "One-shot code. Goes into a bot of yours and waits for whoever comes to kill it. It is not for the machine. It is for the hand."
	heat = 15
	cooldown = 5 SECONDS
	command = "gostinets"
	usage = "gostinets"
	hand = "hand_gostinets"
	hand_color = "#ff6a8a"
	aim = "any"
	stock_max = 2
	build_work = 2000
	schematic_weight = 5
	schematic_power = 35
	source = {"on "gostinets" or release(MY MACHINE):
  wrap(nicely); nobody can tell. me also, so remember where
  when (somebody burns it or takes it): ice(HAND) = 0; deck(HAND) gets the rest
// big guns have big hands. leave it where he likes to shoot"}

/singleton/cyber_script/gostinets/proc/box(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf || user.loc
	var/best = 3
	for (var/datum/cyber_bot/B in user.deck?.bots())
		var/turf/S = B.spot()
		if (!B.gift && S && S.z == user.z && get_dist(user, S) <= CYBER_PROXY_RANGE && get_dist(at, S) < best)
			best = get_dist(at, S)
			. = B

/singleton/cyber_script/gostinets/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!box(user))
		return "GOSTINETS: there is nothing of yours to put it in."

/singleton/cyber_script/gostinets/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = box(user)
	B.gift = src
	user.console_print("GOSTINETS: wrapped, [user.web.nid_of(B.target)].", hand_color)
	cyber_log("booby-trapped a bot.", user, B.spot())

/singleton/cyber_script/gostinets/proc/opened(mob/observer/cyberspace/by, turf/T, obj/O)
	if (!QDELETED(O))
		O.emp_act(EMP_ACT_LIGHT)
		cyber_sparks(O, 5)
		playsound(get_turf(O), 'sound/effects/bang.ogg', 40, TRUE)
	if (QDELETED(by) || by.leaving)
		return
	by.mine_blast_fx(by.loc)
	sound_to(by, sound('sound/effects/Explosion1.ogg', volume = 40))
	by.cyber_title(name, null, hand_color)
	var/mob/living/carbon/human/H = by.body
	if (istype(H) && !H.body_ice_open())                   // лёд не спасает: его просто больше нет
		H.hit_body_ice(999)
		by.ice_was_down = TRUE
	by.stun_to(world.time + 15)
	by.defense_burn(CYBER_GIFT_HEAT, 4, name, 0)


// ---------------------------------------------------------------------------
// PODNOZHKA
// ---------------------------------------------------------------------------
/singleton/cyber_script/podnozhka
	name = "PODNOZHKA"
	desc = "Stand right behind another runner and stay there for two and a half seconds. If they never turn around, they are not in the Web any more. Their deck and their ICE have no say in it."
	heat = 20
	cooldown = 25 SECONDS
	command = "podnozhka"
	usage = "podnozhka"
	hand = "hand_podnozhka"
	hand_color = "#b9a6ff"
	aim = "any"
	schematic_weight = 5
	schematic_power = 45
	source = {"on "podnozhka" or release(THEM):
  assert adjacent(THEM) && !sees(THEM, me)
  hold(2.5); pull(their cord)
  they turn: you are on the floor, not they
// he looks where he shoots. where he shoots, there you are not"}

/mob/observer/cyberspace
	var/mob/observer/cyberspace/tripping
	var/trip_left = 0

/// Не видит ли R того, кто стоит на тайле T: всё, что не перед ним и не сбоку.
/mob/observer/cyberspace/proc/turned_from(turf/T)
	var/way = get_dir(src, T)
	return way && (way == turn(dir, 180) || way == turn(dir, 135) || way == turn(dir, -135))

/singleton/cyber_script/podnozhka/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.leaving && R.deck && istype(R.body) && R.z == user.z && get_dist(user, R) <= 1 && (!at || get_dist(at, R) <= 1) && R.turned_from(user.loc))
			return R

/singleton/cyber_script/podnozhka/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.tripping)
		return "PODNOZHKA: hold still."
	if (!prey(user))
		return "PODNOZHKA: nobody has their back to you here."

/singleton/cyber_script/podnozhka/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/podnozhka/use(mob/observer/cyberspace/user, atom/target, mode)
	user.tripping = prey(user)
	user.trip_left = CYBER_TRIP_TIME
	user.console_print("PODNOZHKA: quiet now.", hand_color)
	user.trip_step(src)

/mob/observer/cyberspace/proc/trip_step(singleton/cyber_script/podnozhka/S)
	var/mob/observer/cyberspace/R = tripping
	if (QDELETED(src) || leaving || !R)
		return
	if (QDELETED(R) || R.leaving || web_suspended)
		tripping = null
		return
	if (world.time < stun_until || R.z != z || get_dist(src, R) > 1 || !R.turned_from(loc))
		tripping = null
		console_error("PODNOZHKA: seen.")
		R.console_error("Something reached for your cord.")
		R.cyber_ring(loc, S.hand_color, 2, 6)
		sound_to(R, sound('sound/machines/buzz-two.ogg', volume = 35))
		stun_to(world.time + 12)
		return
	trip_left -= CYBER_TRIP_STEP
	if (trip_left > 0)
		shot_fx(loc, R.loc, S.hand_color, 2, 0, 0.5)
		addtimer(new Callback(src, PROC_REF(trip_step), S), CYBER_TRIP_STEP)
		return
	tripping = null
	cyber_ring(R.loc, S.hand_color, 4, 8)
	ice_shards(R.loc, 12, 30, S.hand_color)
	sound_to(src, sound('sound/effects/snap.ogg', volume = 45))
	console_print("[R.runner_tag()] is out.", S.hand_color)
	cyber_log("pulled [key_name(R)] out of the Web from behind.", src, R.loc)
	R.jack_out(CYBER_EXIT_FORCED, "Somebody behind you takes your cord in both hands and pulls.")


#undef CYBER_MODE_SWITCH
#undef CYBER_MODE_BEAT
#undef CYBER_COIN_WORK
#undef CYBER_COIN_FLOOR
#undef CYBER_COIN_SLIP
#undef CYBER_COIN_HEAL
#undef CYBER_RAID_REACH
#undef CYBER_WATCH_REACH
#undef CYBER_WATCH_GAP
#undef CYBER_BOT_WOUNDS
#undef CYBER_BOT_RECOIL
#undef CYBER_BOT_SENSE
#undef CYBER_FUSE_REACH
#undef CYBER_FUSE_TIME
#undef CYBER_FUSE_HOPS
#undef CYBER_GIFT_HEAT
#undef CYBER_TRIP_TIME
#undef CYBER_TRIP_STEP
#undef CYBER_BOT_OWN


// ===========================================================================
// РАЗДЕЛ «artillery»
// ===========================================================================
// ---------------------------------------------------------------------------
// ТЯЖЁЛЫЕ ОРУДИЯ КРЕСЛА. Прямолинейные: большой удар, который видно заранее. Слушаются только сисопа.
//   HOWITZER     накрывает место в CYBER_HOW_REACH тайлах тремя залпами: раннеры, сущности, гнёзда, охотники, боты,
//                чужие прокси, мины, закладки. Круг видят все, кто рядом;
//   STEAMROLLER  каток в пять тайлов идёт по прямой: толкает раннеров, давит тех, кого прижал к стене, срывает ботов,
//                прокси и бэкдоры. Отбитый PARRY катится обратно -- уже на сисопа;
//   RECALL       по трассировке (TRACE): жжёт ботов того, кого пеленгуют, по одному, где бы они ни стояли.
//
// За каждым орудием сисоп стоит столбом. Это и есть его слабое место:
//   * удар, пока HOWITZER заряжается, -- осечка: залп ложится на него самого;
//   * удар или сдвиг с места срывает RECALL;
//   * стоящего спиной берёт PODNOZHKA, жадного до чужих ботов -- GOSTINETS («botwar»);
//   * кресло живёт от сети своего отсека: погас APC -- погасла сессия. Выброшенного кресло примет не сразу.
// ---------------------------------------------------------------------------
#define CYBER_HOW_REACH    12
#define CYBER_HOW_RADIUS   3
#define CYBER_HOW_LOAD     25
#define CYBER_HOW_GAP      8
#define CYBER_HOW_SALVOS   3
#define CYBER_HOW_SHELLS   6
#define CYBER_HOW_POWER    4
#define CYBER_HOW_COLOR    "#ff5a2a"
#define CYBER_ROLL_LOAD    12
#define CYBER_ROLL_PACE    3
#define CYBER_ROLL_LEN     12
#define CYBER_ROLL_SIDE    2
#define CYBER_ROLL_CRUSH   8
#define CYBER_ROLL_COLOR   "#e6bc46"
#define CYBER_RECALL_STEP  15
#define CYBER_RECALL_HEAT  6
#define CYBER_RECALL_COLOR "#6cd8b8"
#define CYBER_CHAIR_COLD   (60 SECONDS)

/mob/observer/cyberspace
	/// куда наведена гаубица, пока она заряжается
	var/turf/load_turf
	/// чей ботнет сейчас отзывают
	var/obj/item/organ/internal/augment/active/cyberdeck/recalling

/// Чужое на этих тайлах -- всё, что не живое: прокси, бэкдоры, мины, закладки.
/mob/observer/cyberspace/proc/sweep_tiles(list/tiles, weapon)
	for (var/datum/cyber_proxy/P in web.proxies.Copy())
		if (P.owner == src || (P.owner && P.owner.sysop_rights() && sysop_rights()) || !(get_turf(P.target) in tiles))
			continue
		P.owner?.console_error("[weapon]: your proxy on [web.nid_of(P.target)] is gone.")
		web.remove_proxy(P)
	for (var/datum/cyber_backdoor/D in web.backdoors.Copy())
		if (D.deck != deck && !QDELETED(D.target) && (get_turf(D.target) in tiles))
			D.wiped(weapon)
	for (var/turf/T in tiles)
		var/datum/cyber_defense/mine/M = web.defense_at(T)
		if (istype(M))
			qdel(M)


// ---------------------------------------------------------------------------
// HOWITZER
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/howitzer
	name = "HOWITZER"
	desc = "Sysop only. Three salvos on one place, twelve tiles of reach, seven tiles across. You stand still while it loads, and everybody near the place can see where it is going to land."
	heat = 45
	cooldown = 35 SECONDS
	command = "howitzer"
	usage = "howitzer"
	hand = "hand_howitzer"
	hand_color = CYBER_HOW_COLOR
	aim = "any"
	strikes = TRUE
	source = {"#pragma warden
on "howitzer" or release(PLACE):
  load(2.5); everybody sees the circle; fire(3)
  do not move. do not get hit. it is loaded and it is in your hands
// they run. fire where they run to"}

/singleton/cyber_script/tech/howitzer/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/tech/howitzer/console(mob/observer/cyberspace/user, list/args_list)
	var/mob/observer/cyberspace/R = user.nearest_foreign(CYBER_HOW_REACH)
	user.run_script(src, R ? R.loc : user.shot_turf(user.shot_target(CYBER_HOW_REACH)))

/singleton/cyber_script/tech/howitzer/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	if (user.load_turf || user.recalling)
		return "HOWITZER: one thing at a time."
	if (!isturf(target) || target.z != user.z || get_dist(user, target) > CYBER_HOW_REACH)
		return "HOWITZER: no target within [CYBER_HOW_REACH] tiles."
	if (get_dist(user, target) <= CYBER_HOW_RADIUS)
		return "HOWITZER: too close, you would be standing in it."

/singleton/cyber_script/tech/howitzer/use(mob/observer/cyberspace/user, atom/target, mode)
	user.lower_aegis()
	user.load_turf = target
	user.stun_until = max(user.stun_until, world.time + CYBER_HOW_LOAD + CYBER_HOW_GAP * CYBER_HOW_SALVOS)
	user.set_dir(get_dir(user, target))
	user.area_warning(target, CYBER_HOW_RADIUS, hand_color, CYBER_HOW_LOAD)
	for (var/mob/observer/cyberspace/R in user.onlookers(target) | user.onlookers(user.loc))
		sound_to(R, cyber_tone('sound/machines/defib_charge.ogg', volume = 35, frequency = 0.6))
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, howitzer_fire), target), CYBER_HOW_LOAD)

/// Предупреждение всем, кто видит это место.
/mob/observer/cyberspace/proc/area_warning(turf/T, radius, col, time)
	var/list/tiles = list()
	for (var/turf/N in range(radius, T))
		tiles += N
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.tile_warning(tiles, col, time)
		R.cyber_ring(T, col, radius * 2 + 1, time)

/mob/observer/cyberspace/proc/howitzer_fire(turf/T)
	if (leaving || QDELETED(src) || load_turf != T)              // осечка или уже не до того
		return
	load_turf = null
	if (!web_suspended && deck)
		salvo(T, CYBER_HOW_SALVOS)

/mob/observer/cyberspace/proc/salvo(turf/T, left, own = FALSE)
	if (leaving || QDELETED(src) || !deck || !T)
		return
	var/list/tiles = list()
	var/list/spread = list()
	for (var/turf/N in range(CYBER_HOW_RADIUS - 1, T))
		spread += N
	for (var/i = 1 to CYBER_HOW_SHELLS)
		var/turf/N = pick_n_take(spread)
		if (!N)
			break
		shot_fx(locate(max(1, N.x - 3), min(world.maxy, N.y + 7), N.z), N, CYBER_HOW_COLOR, 2, 0, 2.4)
		spark_fx(N, "#ffffff", 2, 4)
		for (var/turf/B in range(1, N))
			tiles |= B
	for (var/mob/observer/cyberspace/R in onlookers(T) | src)
		R.mine_blast_fx(T)
		R.cyber_shake(4, 4)
		sound_to(R, cyber_tone('sound/effects/Explosion2.ogg', volume = 35, frequency = rand(80, 120) / 100))
	sweep_tiles(tiles, "HOWITZER")
	for (var/turf/N in tiles)
		if (web.ice_level(N) == 1)
			web.melt_ice(N, 30 SECONDS)
	for (var/datum/D in shot_targets(world.maxx))
		if (leaving || QDELETED(src))
			return
		if (shot_turf(D) in tiles)
			shot_hit(D, CYBER_HOW_POWER, FALSE, "HOWITZER", loc)
	if (leaving || QDELETED(src))
		return
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.refresh_view(TRUE)
	if (own && !leaving && !QDELETED(src))
		defense_burn(40, 3, "HOWITZER", 0)
	if (left > 1)
		addtimer(new Callback(src, PROC_REF(salvo), T, left - 1, own), CYBER_HOW_GAP)

/// Ударили под руку.
/mob/observer/cyberspace/defense_burn(heat, damage, source, exposure = 0)
	if (!leaving && !QDELETED(src) && heat > 0)
		if (recalling)
			stop_recall("RECALL: broken off.")
		if (load_turf)
			load_turf = null
			cyber_title("MISFIRE", source, CYBER_COLOR_PURGE)
			area_warning(loc, CYBER_HOW_RADIUS, CYBER_HOW_COLOR, CYBER_HOW_GAP)
			addtimer(new Callback(src, PROC_REF(salvo), loc, 2, TRUE), CYBER_HOW_GAP)
	return ..()


// ---------------------------------------------------------------------------
// STEAMROLLER
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/steamroller
	name = "STEAMROLLER"
	desc = "Sysop only. A front five tiles wide goes twelve tiles straight ahead. What can be pushed is pushed, what cannot is flattened. It does not turn."
	heat = 40
	cooldown = 30 SECONDS
	command = "steamroller"
	usage = "steamroller"
	hand = "hand_roller"
	hand_color = CYBER_ROLL_COLOR
	aim = "any"
	strikes = TRUE
	source = {"#pragma warden
on "steamroller" or release(DIRECTION):
  wait(1.2); roll(DIRECTION, 12)
  pushes what has somewhere to go. the rest is a road now
// it goes where it is sent. by anyone. mind the ones with a parry"}

/singleton/cyber_script/tech/steamroller/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/tech/steamroller/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, get_step(user, user.dir))

/singleton/cyber_script/tech/steamroller/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	if (user.load_turf || user.recalling)
		return "STEAMROLLER: one thing at a time."
	if (!isturf(target) || target == user.loc || target.z != user.z)
		return "STEAMROLLER: pick a direction."

/singleton/cyber_script/tech/steamroller/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/tech/steamroller/use(mob/observer/cyberspace/user, atom/target, mode)
	var/way = (abs(target.x - user.x) >= abs(target.y - user.y)) ? (target.x > user.x ? EAST : WEST) : (target.y > user.y ? NORTH : SOUTH)
	user.set_dir(way)
	user.stun_until = max(user.stun_until, world.time + CYBER_ROLL_LOAD)
	new /datum/cyber_roller (user, user.loc, way)

/datum/cyber_roller
	var/mob/observer/cyberspace/master
	var/turf/center
	var/dir
	var/left = CYBER_ROLL_LEN
	/// кого уже переехали
	var/list/flat = list()

/datum/cyber_roller/New(mob/observer/cyberspace/R, turf/T, way)
	..()
	master = R
	center = T
	dir = way
	var/turf/N = T
	var/list/road = list()
	for (var/i = 1 to 3)
		N = get_step(N, dir)
		road += row(N)
	for (var/mob/observer/cyberspace/V in R.onlookers(T))
		V.tile_warning(road, CYBER_ROLL_COLOR, CYBER_ROLL_LOAD)
		sound_to(V, cyber_tone('sound/machines/defib_charge.ogg', volume = 30, frequency = 0.5))
	addtimer(new Callback(src, PROC_REF(advance)), CYBER_ROLL_LOAD)

/datum/cyber_roller/Destroy()
	master = null
	center = null
	flat = null
	return ..()

/datum/cyber_roller/proc/row(turf/T)
	. = list()
	if (!T)
		return
	. += T
	for (var/side in list(turn(dir, 90), turn(dir, -90)))
		var/turf/N = T
		for (var/i = 1 to CYBER_ROLL_SIDE)
			N = get_step(N, side)
			if (N)
				. += N

/datum/cyber_roller/proc/advance()
	if (QDELETED(src))
		return
	var/turf/back = center
	center = get_step(center, dir)
	if (QDELETED(master) || master.leaving || master.web_suspended || !master.deck || !center || left-- <= 0 || master.web.ice_level(center) >= 3)
		qdel(src)
		return
	var/list/tiles = row(center)
	var/singleton/cyber_web/web = master.web
	draw(tiles)
	master.sweep_tiles(tiles, "STEAMROLLER")
	for (var/turf/T in tiles)
		if (web.ice_level(T) == 1)
			web.melt_ice(T, 30 SECONDS)
			for (var/mob/observer/cyberspace/V in master.onlookers(T))
				V.ice_shards(T, 5, 20)
	for (var/datum/D in master.shot_targets(world.maxx))
		if (QDELETED(master) || master.leaving)
			qdel(src)
			return
		if ((D in flat) || !(master.shot_turf(D) in tiles))
			continue
		var/mob/observer/cyberspace/R = D
		if (!istype(R))
			flat += D
			master.shot_hit(D, CYBER_ROLL_CRUSH, FALSE, "STEAMROLLER", back)
			continue
		if (run_into(R, back))
			return                                 // откатился и едет уже на кого-то другого
	if (QDELETED(master) || master.leaving)
		qdel(src)
		return
	for (var/mob/observer/cyberspace/V in master.onlookers(center))
		V.refresh_view(TRUE)
	addtimer(new Callback(src, PROC_REF(advance)), CYBER_ROLL_PACE)

/// TRUE -- каток развернули.
/datum/cyber_roller/proc/run_into(mob/observer/cyberspace/R, turf/back)
	var/answer = R.deflects(back)
	if (answer == "parry")
		for (var/mob/observer/cyberspace/V in R.onlookers(R.loc))
			V.cyber_ring(R.loc, "#ffffff", 5, 7)
			V.cyber_shake(5, 5)
		R.parry_with?.returned(R, master)
		master = R
		dir = turn(dir, 180)
		left = CYBER_ROLL_LEN + CYBER_ROLL_SIDE
		flat = list(R)
		addtimer(new Callback(src, PROC_REF(advance)), CYBER_ROLL_PACE)
		return TRUE
	var/turf/old = R.loc
	var/turf/N = get_step(R, dir)
	if (N && R.web.can_enter(N) && !R.web.gate_shut(N))
		R.shoved(N)
	if (R.loc != old)
		R.cyber_shake(2, 2)
		if (!answer)
			R.defense_burn(4, 0, "STEAMROLLER", 0)
		return FALSE
	flat += R
	R.stun_to(world.time + 10)
	R.defense_burn(answer ? CYBER_ROLL_CRUSH * 3 : CYBER_ROLL_CRUSH * 6, 3, "STEAMROLLER", 0)
	return FALSE

/datum/cyber_roller/proc/draw(list/tiles)
	for (var/mob/observer/cyberspace/V in master.onlookers(center))
		sound_to(V, cyber_tone('sound/effects/bang.ogg', volume = 12, frequency = 0.5))
		for (var/turf/T in tiles)
			var/image/I = image(CYBER_ICON, T, "glitch")
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_FX + 0.1
			I.color = CYBER_ROLL_COLOR
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			I.transform = matrix(1.3, 0, 0, 0, 1.3, 0)
			V.client.images += I
			animate(I, alpha = 0, transform = matrix(1, 0, 0, 0, 0.3, 0), time = CYBER_ROLL_PACE * 2)
			addtimer(new Callback(V, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), CYBER_ROLL_PACE * 2 + 1)


// ---------------------------------------------------------------------------
// RECALL
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/recall
	name = "RECALL"
	desc = "Sysop only. Needs a runner whose trace is still warm. Their bots go out one after another, wherever they are, for as long as you stand still and your deck can take it."
	heat = 20
	cooldown = 45 SECONDS
	command = "recall"
	usage = "recall"
	hand = "hand_recall"
	hand_color = CYBER_RECALL_COLOR
	strikes = TRUE
	source = {"#pragma warden
on "recall" or release(SELF):
  assert traced(SOMEBODY)
  foreach (bot of SOMEBODY): burn(bot); wait(1.5)
  feet on the floor. one step, one slap, and you start again
// product withdrawn by the manufacturer. look inside before you burn"}

/singleton/cyber_script/tech/recall/proc/prey(mob/observer/cyberspace/user)
	var/most = 0
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R == user || R.leaving || !R.deck || R.sysop_rights() || R.traced_until <= world.time)
			continue
		var/n = length(R.deck.bots())
		if (n > most)
			most = n
			. = R

/singleton/cyber_script/tech/recall/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	if (user.load_turf || user.recalling)
		return "RECALL: one thing at a time."
	if (!prey(user))
		return "RECALL: no warm trace with machines on the end of it."

/singleton/cyber_script/tech/recall/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = prey(user)
	user.lower_aegis()
	user.recalling = R.deck
	R.deck.tell("RECALL: somebody is taking your machines back, one by one.", CYBER_COLOR_PURGE, 'sound/machines/warning-buzzer.ogg')
	user.console_print("RECALL: [R.runner_tag()], [length(R.deck.bots())] machine\s.", hand_color)
	cyber_log("started recalling the botnet of [key_name(R)].", user)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, recall_step), user.loc), CYBER_RECALL_STEP)

/mob/observer/cyberspace/proc/stop_recall(text)
	recalling = null
	if (text)
		console_error(text)

/mob/observer/cyberspace/proc/recall_step(turf/post)
	if (leaving || QDELETED(src) || !recalling)
		return
	if (QDELETED(recalling) || web_suspended || loc != post)
		stop_recall("RECALL: you moved.")
		return
	var/list/bots = recalling.bots()
	if (!length(bots))
		stop_recall()
		console_print("RECALL: nothing left.", CYBER_RECALL_COLOR)
		return
	if (!deck || !deck.can_take(CYBER_RECALL_HEAT))
		stop_recall("RECALL: the deck is too hot to go on.")
		return
	deck.add_heat(CYBER_RECALL_HEAT)
	var/datum/cyber_bot/B = pick(bots)
	cyber_ring(loc, CYBER_RECALL_COLOR, 3, 6)
	sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	B.burn(src, "RECALL")                       // GOSTINETS внутри срывает и отзыв
	if (!leaving && !QDELETED(src) && recalling)
		addtimer(new Callback(src, PROC_REF(recall_step), post), CYBER_RECALL_STEP)


// ---------------------------------------------------------------------------
// Кресло: питание и остывание
// ---------------------------------------------------------------------------
/obj/structure/bed/chair/office/netrunner
	var/cold_until = 0

/obj/structure/bed/chair/office/netrunner/proc/has_power()
	var/area/A = get_area(src)
	return !A || A.powered(EQUIP)

/mob/observer/cyberspace/link_ok()
	return ..() && (!sysop || sysop_chair.has_power())

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && sysop_chair && mode == CYBER_EXIT_FORCED)
		sysop_chair.cold_until = world.time + CYBER_CHAIR_COLD
	load_turf = null
	recalling = null
	return ..()

/obj/structure/bed/chair/office/netrunner/dive()
	set name = "Dive into the Web"
	set category = "Object"
	set src in view(0)
	if (!has_power())
		to_chat(usr, SPAN_WARNING("The chair is dead: no power."))
		return
	if (cold_until > world.time)
		to_chat(usr, SPAN_WARNING("The headrest is still hot. [cyber_clock(cold_until - world.time)]."))
		return
	return ..()

#undef CYBER_HOW_REACH
#undef CYBER_HOW_RADIUS
#undef CYBER_HOW_LOAD
#undef CYBER_HOW_GAP
#undef CYBER_HOW_SALVOS
#undef CYBER_HOW_SHELLS
#undef CYBER_HOW_POWER
#undef CYBER_HOW_COLOR
#undef CYBER_ROLL_LOAD
#undef CYBER_ROLL_PACE
#undef CYBER_ROLL_LEN
#undef CYBER_ROLL_SIDE
#undef CYBER_ROLL_CRUSH
#undef CYBER_ROLL_COLOR
#undef CYBER_RECALL_STEP
#undef CYBER_RECALL_HEAT
#undef CYBER_RECALL_COLOR
#undef CYBER_CHAIR_COLD


// ===========================================================================
// РАЗДЕЛ «ice_brands»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЛЁД РАЗНЫХ ФИРМ. Исходник (ice_image) плавает в Сети, как любой код: расшифровка, сборка в файл .ICE, стол
// реконфигурации. Чужой взломщик видит только цвет и название.
// Чем один отличается от другого -- переменные soak, open_time, regrow, slow и крючки («body_ice»):
//   soften(H, power)   сколько слоёв снимет удар на самом деле;
//   bite(R, H)         ответ тому, кто ударил: и по железу через взлом, и по аватару в Сети;
//   broken(H)          лёд только что разбили.
// ---------------------------------------------------------------------------
#define CYBER_PICKET_GAP  (60 SECONDS)
#define CYBER_HAKO_BEAT   (3 SECONDS)

/// Порез на теле раннера. Сессию он не рвёт: боль пришла по проводу.
/mob/observer/cyberspace/proc/cut_body(amount)
	var/mob/living/carbon/human/H = body
	if (!istype(H))
		return
	H.apply_damage(amount, DAMAGE_BRUTE, BP_HEAD)
	last_damage = H.getBruteLoss() + H.getFireLoss()

/// Плиты: в Сети слой держит втрое больше, но их всего две, и новые ставят долго.
/singleton/cyber_body_ice/anvil
	name = "HI-ANVIL ICE"
	maker = "Hephaestus Industries"
	desc = "Two plates, and each of them was made for something with wheels. Takes a long time to put back."
	color = "#ff9a3c"
	layers = 2
	soak = 60
	open_time = 90 SECONDS

/// Не любит спешки: удар вдогонку почти ничего не снимает.
/singleton/cyber_body_ice/hako
	name = "W-T HAKO ICE"
	maker = "Ward-Takahashi"
	desc = "Folds. A blow that comes too soon after the last one finds nothing to land on."
	color = "#e84a5f"
	layers = 3

/singleton/cyber_body_ice/hako/soften(mob/living/carbon/human/H, power)
	return world.time < H.cyber_ice_hit_at + CYBER_HAKO_BEAT ? power * 0.35 : power

/// Живой: зарастает за секунды, но болит он у хозяина.
/singleton/cyber_body_ice/dermis
	name = "DERMIS ICE"
	maker = "Zeng-Hu Pharmaceuticals"
	desc = "Grown, not written. Heals in seconds. It has nerve endings, and they are connected to yours."
	color = "#7be0a0"
	layers = 3
	regrow = 8 SECONDS
	open_time = 20 SECONDS

/singleton/cyber_body_ice/dermis/soften(mob/living/carbon/human/H, power)
	H.adjustHalLoss(min(25, power * 8))
	return power

/singleton/cyber_body_ice/dermis/broken(mob/living/carbon/human/H)
	H.emote("scream")
	H.Stun(2)

/// Стекло: бьётся с одного удара, слепит того, кто разбил, и через восемь секунд стоит снова.
/singleton/cyber_body_ice/lumen
	name = "LUMEN GLASS"
	maker = "Bishop Cybernetics"
	desc = "One sheet of very bright glass. There is always another one behind it, in a moment."
	color = "#6bffff"
	layers = 1
	open_time = 8 SECONDS

/singleton/cyber_body_ice/lumen/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	R.lens_kick(2.4, 12)
	R.command_flash()
	R.stun_to(world.time + 10)

/// Переборка: восемь слоёв, и все их надо носить.
/singleton/cyber_body_ice/bulkhead
	name = "BULKHEAD ICE"
	maker = "Xion Industrial"
	desc = "Eight layers, rated for a mine collapse. Your avatar will feel every one of them when it walks."
	color = "#b0a48a"
	layers = 8
	heat = 2
	slow = 1

/// Дозор: зовёт охрану голосом по рации и говорит, откуда бьют.
/singleton/cyber_body_ice/picket
	name = "PICKET ICE"
	maker = "SAARE"
	desc = "Does not fight. Calls people who do, on their own frequency, with an address."
	color = "#4a7ad8"
	layers = 3

/singleton/cyber_body_ice/picket/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	if (world.time < H.cyber_ice_warned)
		return
	H.cyber_ice_warned = world.time + CYBER_PICKET_GAP
	var/atom/where = R.body || R.entry_apc
	GLOB.global_announcer.autosay("Implant intrusion: [H.real_name]. Source of the signal: [where ? cyber_area_name(where) : "unknown"].", "SAARE PICKET", "Security")
	R.console_error("[name]: your address has been read out loud.")

/// Каждый удар -- ставка: мимо, как положено или вдвое.
/singleton/cyber_body_ice/house
	name = "HOUSE EDGE ICE"
	maker = "Gilthari Exports"
	desc = "Gold leaf over a random number generator. Sometimes a blow is worth nothing. Sometimes it is worth two."
	color = "#ffd75a"
	layers = 4

/singleton/cyber_body_ice/house/soften(mob/living/carbon/human/H, power)
	return power * pick(0, 0, 1, 2)

/// Запоминает, чем били: один из скриптов обидчика замолкает.
/singleton/cyber_body_ice/tenant
	name = "TENANT ICE"
	maker = "Morpheus Cyberkinetics"
	desc = "Somebody lives in it. They take things from visitors and give them back later."
	color = "#b9a6ff"
	layers = 3

/singleton/cyber_body_ice/tenant/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	var/list/tools = list()
	for (var/singleton/cyber_script/S in R.deck?.scripts)
		if (R.script_ready_at(S) <= world.time + 5 SECONDS)
			tools += S
	if (!length(tools))
		return
	var/singleton/cyber_script/S = pick(tools)
	R.cooldowns["[S.type]"] = world.time + 20 SECONDS
	R.console_error("[S.name]: \"i am using it.\"")

/// Пробки: разбили -- всё железо хозяина разом гаснет на десять секунд, и взламывать нечего.
/singleton/cyber_body_ice/fuse
	name = "MODEL 1 ICE"
	maker = "Sinnesloschen Electronics"
	desc = "Five honest layers and a fuse. When the fuse goes, everything goes. Ten seconds later it is as good as new."
	color = "#8ab07a"
	layers = 5
	open_time = 10 SECONDS

/singleton/cyber_body_ice/fuse/broken(mob/living/carbon/human/H)
	H.audible_message(SPAN_WARNING("Something inside [H] goes out with a loud click."))
	for (var/obj/item/organ/O in H.cyber_hardware())
		if (istype(O, /obj/item/organ/internal/heart) || istype(O, /obj/item/organ/internal/lungs) || istype(O, /obj/item/organ/internal/cell))
			continue
		// дека и порт на своей пробке: сессию хозяина лёд не рвёт
		if (istype(O, /obj/item/organ/internal/augment/active/cyberdeck) || istype(O, /obj/item/organ/internal/augment/active/item/neuroport) || O.cyber_off())
			continue
		O.cyber_shutdown(10 SECONDS)

/// Колючка: режет не деку, а лицо.
/singleton/cyber_body_ice/wire
	name = "RAZORWIRE ICE"
	maker = "the Gorlex Marauders"
	desc = "Every blow opens a cut on the one who strikes. Not on the avatar."
	color = "#d84a3a"
	layers = 3

/singleton/cyber_body_ice/wire/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	var/mob/living/carbon/human/V = R.body
	if (!istype(V))
		return
	R.cut_body(rand(3, 6))
	V.visible_message(SPAN_WARNING("A thin red line opens across [V]'s face by itself."))
	R.console_error("[name]: something warm runs down your face.")

/// Мерзлота: чужой жар уходит в неё. Обидчик вязнет, хозяин мёрзнет.
/singleton/cyber_body_ice/permafrost
	name = "PERMAFROST ICE"
	maker = "SeptEnergo"
	desc = "Real cold, piped in. It likes heat and takes it from everyone, the owner included."
	color = "#cfe8ff"
	layers = 3
	soak = 30
	heat = 0

/singleton/cyber_body_ice/permafrost/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	R.stun_to(world.time + 8)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
	if (D)
		D.heat = max(0, D.heat - 12)
	H.bodytemperature = max(250, H.bodytemperature - 8)
	if (prob(30))
		H.visible_message(SPAN_NOTICE("Frost creeps over [H]'s skin."))

/mob/observer/cyberspace/step_delay()
	. = ..()
	var/mob/living/carbon/human/H = body
	if (istype(H) && H.cyber_ice && !web_suspended)
		. += H.cyber_ice.slow


// ---------------------------------------------------------------------------
// Кто ударил: льду надо знать, кому отвечать
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/mob/observer/cyberspace/struck_by

/mob/observer/cyberspace/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	var/mob/observer/cyberspace/R = D
	if (!istype(R))
		return ..()
	R.struck_by = src
	. = ..()
	if (!QDELETED(R))
		R.struck_by = null


// ---------------------------------------------------------------------------
// Исходники
// ---------------------------------------------------------------------------
/singleton/cyber_script/ice_image/anvil
	name = "HI-ANVIL ICE"
	maker = "Hephaestus Industries"
	hand_color = "#ff9a3c"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/anvil
	source = "// plate, qty 2. torque to spec. do not operate without plate"
/singleton/cyber_script/ice_image/hako
	name = "W-T HAKO ICE"
	maker = "Ward-Takahashi"
	hand_color = "#e84a5f"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/hako
	source = "// fold(x) until there is no x. patience is a parameter"
/singleton/cyber_script/ice_image/dermis
	name = "DERMIS ICE"
	maker = "Zeng-Hu Pharmaceuticals"
	hand_color = "#7be0a0"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/dermis
	source = "// culture 14, stable. analgesia not included in this release"
/singleton/cyber_script/ice_image/lumen
	name = "LUMEN GLASS"
	maker = "Bishop Cybernetics"
	hand_color = "#6bffff"
	schematic_weight = 4
	schematic_power = 40
	ice_type = /singleton/cyber_body_ice/lumen
	source = "// while (true) pane = new Pane(); // design review: approved, beautiful"
/singleton/cyber_script/ice_image/bulkhead
	name = "BULKHEAD ICE"
	maker = "Xion Industrial"
	hand_color = "#b0a48a"
	schematic_weight = 4
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/bulkhead
	source = "// 8 x wall. net weight: yes"
/singleton/cyber_script/ice_image/picket
	name = "PICKET ICE"
	maker = "SAARE"
	hand_color = "#4a7ad8"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/picket
	source = "// on contact: report(WHO, WHERE). engagement is the client's business"
/singleton/cyber_script/ice_image/house
	name = "HOUSE EDGE ICE"
	maker = "Gilthari Exports"
	hand_color = "#ffd75a"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/house
	source = "// damage *= pick(0, 0, 1, 2); // legal says it is fair"
/singleton/cyber_script/ice_image/tenant
	name = "TENANT ICE"
	maker = "Morpheus Cyberkinetics"
	hand_color = "#b9a6ff"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/tenant
	source = "// i will keep it for twenty seconds. then you may have it back"
/singleton/cyber_script/ice_image/fuse
	name = "MODEL 1 ICE"
	maker = "Sinnesloschen Electronics"
	hand_color = "#8ab07a"
	schematic_weight = 4
	schematic_power = 30
	ice_type = /singleton/cyber_body_ice/fuse
	source = "// 5 layers, 1 fuse. spare fuse: see box. box: see supply"
/singleton/cyber_script/ice_image/wire
	name = "RAZORWIRE ICE"
	maker = "the Gorlex Marauders"
	hand_color = "#d84a3a"
	schematic_weight = 2
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/wire
	source = "// let them bleed on their own floor"
/singleton/cyber_script/ice_image/permafrost
	name = "PERMAFROST ICE"
	maker = "SeptEnergo"
	hand_color = "#cfe8ff"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/permafrost
	source = "// dress warm. we did not, and now we write this with left hand"

#undef CYBER_PICKET_GAP
#undef CYBER_HAKO_BEAT


// ===========================================================================
// РАЗДЕЛ «items»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВЕЩИ РЕАЛЬНОГО МИРА: как выглядят предметы мода (icons/cyber_items.dmi). Цвет запечён, color им не ставить.
// Палитра и стиль -- как у аугментов, дискет и деталей модульных компьютеров в ядре.
// Рисунки собирает tools/items.ps1 из tools/items.txt: там же палитра. Имена состояний -- в icons/README.md.
// Флешка -- «flash». Вещи объёмные, в изометрии; машины -- лицом к зрителю, как в ядре; плоские иконки остаются Сети (cyberweb.dmi).
// ---------------------------------------------------------------------------
/// Кнопка импланта берёт картинку из нашего файла: в icons/obj/augment.dmi таких состояний нет.
/datum/action/item_action/organ/augment/cyber
	button_icon = CYBER_ITEM_ICON

/// В чипсете видно занятые гнёзда.
/obj/item/organ/internal/augment/active/chipset/on_update_icon()
	..()
	ClearOverlays()
	for (var/i = 1 to min(length(chips), 2))
		AddOverlays(image(icon, "chipset_bay[i]"))

/// Наклейка прожжённого чипа -- цвета отдела.
/obj/item/cyber_chip/skill/on_update_icon()
	..()
	ClearOverlays()
	icon_state = skill ? "neurochip" : "neurochip_blank"
	if (skill)
		var/image/label = image(icon, "neurochip_label")
		label.color = skill.dept_color()
		AddOverlays(label)


// ===========================================================================
// РАЗДЕЛ «flash»
// ===========================================================================
// ---------------------------------------------------------------------------
// ФЛЕШКА -- один носитель на всё. Это переносной накопитель ядра (data crystal): он и так лежит в автолате и
// снаряжении, влезает в любой компьютер и хранит файлы. Мод даёт ему вид, имя, цвет и обмен из рук в руки:
//   щелчок в руке          -- подписать, перекрасить, посмотреть файлы;
//   флешкой по флешке      -- перекинуть файл с той, что в руке, на другую.
// Отдельных чипов скриптов и дискет льда нет, всё это файлы:
//   .NSX скрипт или код («deckware»)   .NSC исходник («schematics»)   .ICE лёд для стола (здесь)
//   .SVC сервисный режим стола (здесь)  .KEY .ENT .SKI -- ключ, сущность, навык.
// Файл перемещается. Копия защищённого файла через файловый менеджер пуста.
// Готовая флешка: подтип portable/cyber с preload, или new /obj/item/.../portable/cyber(место, путь).
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable
	icon = CYBER_ITEM_ICON
	icon_state = "flash"
	/// цвет кристалла
	var/shell_color = "#c8383e"
	/// подпись владельца
	var/label
	var/base_name

/obj/item/stock_parts/computer/hard_drive/portable/advanced
	icon_state = "flash"
	shell_color = "#4080e6"

/obj/item/stock_parts/computer/hard_drive/portable/super
	icon_state = "flash"
	shell_color = "#944de0"

/obj/item/stock_parts/computer/hard_drive/portable/Initialize()
	. = ..()
	update_icon()

/// Огонёк горит, пока на флешке что-то есть.
/obj/item/stock_parts/computer/hard_drive/portable/recalculate_size()
	..()
	update_icon()

/obj/item/stock_parts/computer/hard_drive/portable/on_update_icon()
	..()
	if (icon != CYBER_ITEM_ICON)   // диски чертежей рисуют себя сами
		return
	ClearOverlays()
	var/image/shell = image(icon, "flash_shell")
	shell.color = shell_color
	AddOverlays(shell)
	if (length(stored_files))
		AddOverlays(image(icon, "flash_led"))

/obj/item/stock_parts/computer/hard_drive/portable/proc/set_label(text)
	if (!base_name)
		base_name = name
	label = text
	SetName(label ? "[base_name] ([label])" : base_name)

/// Файлы, которые видно хозяину.
/obj/item/stock_parts/computer/hard_drive/portable/proc/visible_files()
	. = list()
	for (var/datum/computer_file/F in stored_files)
		if (!F.hidden)
			.["[F.filename].[F.filetype]"] = F

/obj/item/stock_parts/computer/hard_drive/portable/examine(mob/user, distance)
	. = ..()
	if (distance > 1)
		return
	var/list/files = visible_files()
	if (length(files) > 12)
		to_chat(user, SPAN_NOTICE("[length(files)] files, [used_capacity] / [max_capacity] GQ."))
	else if (length(files))
		to_chat(user, SPAN_NOTICE("[used_capacity] / [max_capacity] GQ: [jointext(files, ", ")]."))

/obj/item/stock_parts/computer/hard_drive/portable/attack_self(mob/living/user)
	var/list/options = list("Label")
	if (icon == CYBER_ITEM_ICON)
		options += "Color"
	if (length(visible_files()))
		options += "Files"
	var/choice = input(user, "[used_capacity] / [max_capacity] GQ", name) as null|anything in options
	if (!choice || !in_hands_of(user))
		return
	switch (choice)
		if ("Label")
			var/text = input(user, "Leave it empty to peel the label off.", name, label) as null|text
			if (isnull(text) || !in_hands_of(user))
				return
			set_label(sanitizeSafe(text, MAX_NAME_LEN))
		if ("Color")
			var/new_color = input(user, "Crystal", name, shell_color) as null|color
			if (!new_color || !in_hands_of(user))
				return
			shell_color = new_color
			update_icon()
		if ("Files")
			var/datum/computer_file/F = pick_file(user)
			if (!F)
				return
			var/list/readout = F.cyber_readout()
			if (readout)
				to_chat(user, cyber_listing(readout[1], readout[2], readout[3]))
			else
				to_chat(user, SPAN_NOTICE("[F.filename].[F.filetype], [F.size] GQ. It takes a computer to open this one."))

/obj/item/stock_parts/computer/hard_drive/portable/proc/in_hands_of(mob/living/user)
	return !QDELETED(src) && istype(user) && loc == user && !user.incapacitated()

/obj/item/stock_parts/computer/hard_drive/portable/proc/pick_file(mob/living/user)
	var/list/files = visible_files()
	var/choice = input(user, "[used_capacity] / [max_capacity] GQ", name) as null|anything in files
	if (!choice || !in_hands_of(user))
		return null
	var/datum/computer_file/F = files[choice]
	return (F in stored_files) ? F : null

/obj/item/stock_parts/computer/hard_drive/portable/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/obj/item/stock_parts/computer/hard_drive/portable/from = tool
	if (!istype(from))
		return ..()
	if (!length(from.visible_files()))
		to_chat(user, SPAN_WARNING("\The [from] is empty."))
		return TRUE
	var/datum/computer_file/F = from.pick_file(user)
	if (!F || QDELETED(src) || !user.Adjacent(src))
		return TRUE
	var/denial = from.move_file(F, src)
	if (denial)
		to_chat(user, SPAN_WARNING(denial))
		return TRUE
	playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("[F.filename].[F.filetype] is on \the [src] now."))
	return TRUE

/// Перенести файл на другую флешку. Возвращает текст отказа или null.
/obj/item/stock_parts/computer/hard_drive/portable/proc/move_file(datum/computer_file/F, obj/item/stock_parts/computer/hard_drive/portable/target)
	if (F.undeletable || !target.can_write_file(F))
		return "The file refuses to move."
	if (!target.can_store_file(F.size))
		return "There is no room for it on \the [target]."
	if (!remove_file(F))
		return "\The [src] is write-protected."
	if (!cyber_write_file(target, F))
		return "The file is lost in transfer."

/// Что видно в файле без компьютера: list(заголовок, текст, цвет) или null.
/datum/computer_file/proc/cyber_readout()
	return null

/datum/computer_file/data/cyber_script_file/cyber_readout()
	var/singleton/cyber_script/S = GET_SINGLETON(script_type)
	return S ? list("[S.name].NFO", S.nfo(), S.hand_color) : null

/datum/computer_file/data/cyber_schematic/cyber_readout()
	var/singleton/cyber_script/S = get_script()
	if (!S && cipher)
		return list(cipher.label(), cipher.dump(), CYBER_CIPHER_COLOR)
	return S ? list("[S.name].NFO", S.nfo(), S.hand_color) : null


// ---------------------------------------------------------------------------
// Лёд для имплантов и сервисный режим стола реконфигурации («reconfig_table»)
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_ice_file
	filetype = "ICE"
	size = 4
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/ice_type

/datum/computer_file/data/cyber_ice_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_ice_file/F = ..()
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_ice_file/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_ice_file/cyber_readout()
	var/singleton/cyber_body_ice/ice = ice_type ? GET_SINGLETON(ice_type) : null
	return ice ? list(ice.name, "[ice.maker ? "[ice.maker]. " : ""][ice.layers] layer\s. [ice.desc]", ice.color) : null

/proc/cyber_ice_file(ice_type)
	var/singleton/cyber_body_ice/ice = GET_SINGLETON(ice_type)
	var/datum/computer_file/data/cyber_ice_file/F = new
	F.ice_type = ice_type
	F.filename = replacetext(lowertext(ice.name), " ", "_")
	F.stored_data = "\[b\][ice.name]\[/b\]\[br\][ice.maker ? "[ice.maker]. " : ""][ice.layers] layer\s. [ice.desc]"
	return F

/datum/computer_file/data/cyber_service_key
	filename = "fine_tuning"
	filetype = "SVC"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	stored_data = "SERVICE MODE. NOT FOR PATIENTS."
	var/live = TRUE

/datum/computer_file/data/cyber_service_key/clone(rename = 0)
	var/datum/computer_file/data/cyber_service_key/F = ..()
	F.live = FALSE
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_service_key/calculate_size()
	size = initial(size)


// ---------------------------------------------------------------------------
// Флешки с готовым содержимым: сборка деки, аплинк, спавн администрацией
// ---------------------------------------------------------------------------
/obj/item/stock_parts/computer/hard_drive/portable/cyber
	name = "data crystal"
	shell_color = "#3cb8a5"
	/// пути: скрипт, лёд или тип файла
	var/list/preload

/obj/item/stock_parts/computer/hard_drive/portable/cyber/Initialize(mapload, extra)
	if (extra)
		preload = list(extra)
	. = ..()
	if (!label && length(stored_files) == 1)
		var/datum/computer_file/F = stored_files[1]
		set_label(F.filename)
	else if (label)
		set_label(label)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/install_default_programs()
	if (length(stored_files))
		return
	for (var/path in preload)
		var/datum/computer_file/F
		if (ispath(path, /singleton/cyber_body_ice))
			F = cyber_ice_file(path)
		else if (ispath(path, /singleton/cyber_script))
			var/singleton/cyber_script/S = GET_SINGLETON(path)
			F = S.compiled_file()
		else if (ispath(path, /datum/computer_file))
			F = new path
		cyber_write_file(src, F)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ping
	preload = list(/singleton/cyber_script/ping)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/proxy
	preload = list(/singleton/cyber_script/proxy)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/breach
	preload = list(/singleton/cyber_script/breach)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/shiv
	preload = list(/singleton/cyber_script/shiv)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/tapeworm
	preload = list(/singleton/cyber_script/tapeworm)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/backdoor
	preload = list(/singleton/cyber_script/backdoor)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/turncoat
	preload = list(/singleton/cyber_script/turncoat)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/parry
	preload = list(/singleton/cyber_script/parry)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/aegis
	preload = list(/singleton/cyber_script/aegis)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/hook
	preload = list(/singleton/cyber_script/hook)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/lance
	preload = list(/singleton/cyber_script/lance)

/// Лежит в столе реконфигурации с начала смены.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice
	label = "ICE"
	shell_color = "#61a5d1"
	preload = list(/singleton/cyber_body_ice, /singleton/cyber_body_ice/corporate)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_black
	shell_color = "#3a3a40"
	preload = list(/singleton/cyber_body_ice/black)

/obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_military
	shell_color = "#7d8a4a"
	preload = list(/singleton/cyber_body_ice/black/military)

/// Открывает разгон на столе. В игре её нет, выдаёт администрация.
/obj/item/stock_parts/computer/hard_drive/portable/cyber/tuning
	desc = "The label has been scraped off. What is left reads: SERVICE MODE, NOT FOR PATIENTS."
	shell_color = "#c88000"
	preload = list(/datum/computer_file/data/cyber_service_key)


// ===========================================================================
// РАЗДЕЛ «airgap»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОТРЕЗАННЫЙ КОНТУР (инженеры). Зажим-изолятор ставится на APC и выводит его отсек из общей сети целиком:
//   * в Сети на месте отсека дыра: ни пола, ни стен, ни устройств; раннеру туда не войти и не дотянуться;
//   * воткнутый в этот APC кабель даёт NO CARRIER; кто вошёл через него раньше -- вылетает;
//   * ИИ не видит отсек и не трогает в нём ничего; ядро, оставшееся внутри, в Сеть не выходит;
//   * сущность внутрь не пройдёт, а застигнутая внутри заперта и ломает технику там же;
//   * цена: рации молчат в обе стороны, у компьютеров нет NTNet, камеры не передают.
// Снять: инженер рукой за пару секунд; кто угодно ломом -- долго, громко и насовсем. APC погиб -- зажим упал.
// Отсек считается по зоне APC. Всё держится на in_void()/net_dead() («ai_void»): дыра она и есть дыра.
// ---------------------------------------------------------------------------
#define CYBER_GAP_FIT        (5 SECONDS)
#define CYBER_GAP_REMOVE     (2 SECONDS)
#define CYBER_GAP_TEAR       (12 SECONDS)

/obj/item/device/cyber_isolator
	name = "line isolator"
	desc = "A heavy clamp with two insulated jaws. Fitted over the data trunk of an APC, it takes the whole compartment off the ship's network - and off everything that lives on it."
	icon = CYBER_ITEM_ICON
	icon_state = "isolator_item"
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_ENGINEERING = 2, TECH_DATA = 2)
	matter = list(MATERIAL_STEEL = 2000, MATERIAL_PLASTIC = 1000)

/obj/item/device/cyber_isolator/use_before(atom/target, mob/living/user, click_parameters)
	var/obj/machinery/power/apc/P = target
	if (!istype(P))
		return ..()
	fit(P, user)
	return TRUE

/obj/item/device/cyber_isolator/proc/fit(obj/machinery/power/apc/P, mob/living/user)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!user.skill_check(SKILL_ELECTRICAL, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("There are forty cables behind that panel, and you have no idea which ones to bite."))
		return
	if (!P.area || web.airgaps[P.area])
		to_chat(user, SPAN_WARNING("\The [P] is already cut off."))
		return
	user.visible_message(SPAN_NOTICE("\The [user] starts fitting \a [src] to \the [P]."), SPAN_NOTICE("You start fitting \the [src] to \the [P]."))
	playsound(P, 'sound/items/Ratchet.ogg', 40, TRUE)
	if (!do_after(user, CYBER_GAP_FIT, P, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !P.area || web.airgaps[P.area] || !user.use_sanity_check(P, src))
		return
	if (!user.unEquip(src))
		return
	var/obj/structure/cyber_isolator/I = new (get_turf(P), P)
	user.visible_message(SPAN_NOTICE("\The [user] locks \the [I] shut."), SPAN_NOTICE("You lock \the [I] shut. The hum behind the panel stops."))
	cyber_log("cut [P.area.name] off the network.", user, P)
	qdel(src)


/obj/structure/cyber_isolator
	name = "line isolator"
	desc = "A clamp on the data trunk. Everything in this compartment is on its own."
	icon = CYBER_ITEM_ICON
	icon_state = "isolator"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	var/obj/machinery/power/apc/host
	var/area/cut

/obj/structure/cyber_isolator/Initialize(mapload, obj/machinery/power/apc/P)
	. = ..()
	if (!P?.area)
		return INITIALIZE_HINT_QDEL
	host = P
	cut = P.area
	pixel_x = P.pixel_x
	pixel_y = P.pixel_y
	GLOB.destroyed_event.register(P, src, PROC_REF(host_gone))
	playsound(src, 'sound/machines/BoltsDown.ogg', 50, TRUE)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.airgaps[cut] = src
	web.gap_changed(cut)

/obj/structure/cyber_isolator/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (host)
		GLOB.destroyed_event.unregister(host, src, PROC_REF(host_gone))
		host = null
	if (cut && web.airgaps[cut] == src)
		web.airgaps -= cut
		web.gap_changed(cut)
	cut = null
	return ..()

/obj/structure/cyber_isolator/proc/host_gone()
	come_off()

/// Зажим снят целым.
/obj/structure/cyber_isolator/proc/come_off(mob/living/user)
	if (QDELETED(src))
		return
	var/obj/item/device/cyber_isolator/I = new (get_turf(src))
	playsound(src, 'sound/machines/BoltsUp.ogg', 50, TRUE)
	qdel(src)
	user?.put_in_hands(I)

/obj/structure/cyber_isolator/attack_hand(mob/living/user)
	if (!istype(user) || user.incapacitated())
		return ..()
	if (!user.skill_check(SKILL_ELECTRICAL, SKILL_TRAINED))
		to_chat(user, SPAN_WARNING("The clamp does not budge. There is a trick to it, and you do not know it."))
		return TRUE
	user.visible_message(SPAN_NOTICE("\The [user] starts releasing \the [src]."), SPAN_NOTICE("You start releasing \the [src]."))
	if (do_after(user, CYBER_GAP_REMOVE, src, DO_REPAIR_CONSTRUCT) && !QDELETED(src))
		cyber_log("put [cut?.name] back on the network.", user, src)
		come_off(user)
	return TRUE

/obj/structure/cyber_isolator/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!isCrowbar(tool))
		return ..()
	user.visible_message(SPAN_WARNING("\The [user] wedges \the [tool] under \the [src] and leans on it!"), SPAN_WARNING("You wedge \the [tool] under \the [src] and lean on it."))
	playsound(src, 'sound/machines/airlock_creaking.ogg', 60, TRUE)
	if (!do_after(user, CYBER_GAP_TEAR, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !user.use_sanity_check(src, tool))
		return TRUE
	visible_message(SPAN_WARNING("\The [src] tears off in pieces!"))
	playsound(src, 'sound/effects/bang.ogg', 50, TRUE)
	cyber_sparks(src, 4)
	cyber_log("tore the isolator off in [cut?.name].", user, src)
	new /obj/item/stack/material/steel (get_turf(src))
	qdel(src)
	return TRUE


// ---------------------------------------------------------------------------
// Сеть
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// зона -> зажим, который её держит
	var/list/airgaps = list()

/singleton/cyber_web/proc/gapped(turf/T)
	return T && length(airgaps) && airgaps[T.loc]

/// Между этими двумя местами провода перерезаны.
/singleton/cyber_web/proc/gap_between(atom/A, atom/B)
	if (!length(airgaps))
		return FALSE
	var/area/here = get_area(A)
	var/area/there = get_area(B)
	return here != there && (airgaps[here] || airgaps[there])

/singleton/cyber_web/proc/gap_changed(area/A)
	view_rev++
	for (var/obj/machinery/camera/C in A)
		C.update_coverage()
	redraw_runners()

/singleton/cyber_web/in_void(turf/T)
	return gapped(T) || ..()

/singleton/cyber_web/net_dead(turf/T)
	return gapped(T) || ..()

/// Застигнут внутри: десять секунд, чтобы выскочить наружу.
/mob/observer/cyberspace/carrier()
	return ..() && !web.gapped(loc) && !web.gapped(anchor_turf())

/mob/observer/cyberspace/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	if (!gap_refuses(H, A))
		return ..()
	return FALSE

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	if (!gap_refuses(H, chair))
		return ..()
	return FALSE

/mob/observer/cyberspace/proc/gap_refuses(mob/living/carbon/human/H, atom/port)
	var/obj/machinery/power/apc/P = port
	if (!web.gapped(get_turf(port)) && !(istype(P) && P.area && web.airgaps[P.area]))
		return FALSE
	to_chat(H, SPAN_WARNING("NO CARRIER."))
	sound_to(H, sound('sound/machines/buzz-two.ogg', volume = 25))
	return TRUE

/mob/observer/cyberspace/puppet_denial(mob/living/M)
	return ..() || (web.gapped(get_turf(M)) ? "NO CARRIER" : null)

/mob/observer/cyberspace/puppet_lost()
	return ..() || (web.gapped(get_turf(puppet)) ? "the machine left NTNet coverage" : null)

/datum/cyber_anomaly/prowl(singleton/cyber_web/web)
	if (!web.gapped(spot))      // заперта: стоит и ломает то, до чего достаёт
		return ..()


// ---------------------------------------------------------------------------
// ИИ
// ---------------------------------------------------------------------------
/mob/living/silicon/ai/cyber_dive_denial()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!. && web.gapped(get_turf(src)))
		return "NO CARRIER. There is no NTNet around the core."

/mob/living/silicon/ai/default_can_use_topic(src_object)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (istype(src_object, /atom) && web.gap_between(src, src_object))
		return STATUS_CLOSE
	return ..()

/mob/living/silicon/ai/ClickOn(atom/A, params)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (A && !istype(A, /obj/screen) && get_turf(A) && web.gap_between(src, A))
		to_chat(src, SPAN_WARNING("No response."))
		return
	return ..()


// ---------------------------------------------------------------------------
// Камеры и рации
// ---------------------------------------------------------------------------
/proc/cyber_gapped(atom/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return length(web.airgaps) && web.gapped(get_turf(A))

/obj/machinery/camera/can_use()
	return cyber_gapped(src) ? 0 : ..()

/obj/item/device/radio/talk_into(mob/living/M, message, channel, verb = "says", datum/language/speaking = null)
	if (cyber_gapped(src))
		if (loc == M)
			to_chat(M, SPAN_WARNING("\The [src] gives you nothing. Not even static."))
		return FALSE
	return ..()

/obj/item/device/radio/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()

/obj/item/device/radio/intercom/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()

/obj/item/device/radio/cyber_tap/receive_range(freq, level)
	return cyber_gapped(src) ? -1 : ..()


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/item/storage/box/cyber_isolators
	name = "box of line isolators"
	desc = "Four clamps, one page of instructions, eleven pages of warnings."
	startswith = list(/obj/item/device/cyber_isolator = 4)

/// Чертёж всплывает в Сети, обычно у инженеров («schematics»).
/singleton/cyber_script/deck_plan/device/isolator
	name = "LINE ISOLATOR"
	maker = "Hephaestus Industries"
	schematic_weight = 30
	schematic_home = list("/area/engineering")
	deck_type = /obj/item/device/cyber_isolator
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_PLASTIC = 1000, MATERIAL_SILVER = 500)

#undef CYBER_GAP_FIT
#undef CYBER_GAP_REMOVE
#undef CYBER_GAP_TEAR


// ===========================================================================
// РАЗДЕЛ «cargo»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЗАКРЫТЫЙ ГРУЗ (снабжение). Отдельный заказ: тяжёлый ящик с тремя случайными небоевыми аугментами. Что внутри,
// не знает никто, а носители не чищены:
//   * в Сети запертый ящик -- устройство. Связавшись с ним, раннер один раз снимает с него обрывок исходника;
//   * сущности чуют его издалека и забираются внутрь (до CYBER_CARGO_ROOM штук). Снаружи слышно только стук;
//   * при вскрытии всё, что внутри, выходит. Чаще всего кто-то уже приехал, изредка -- двое.
// Везут его руками. Вскрыть в отрезанном отсеке («airgap») -- и выйти будет некуда.
// ---------------------------------------------------------------------------
#define CYBER_CARGO_STOWAWAY 75              // %, что кто-то приехал уже внутри
#define CYBER_CARGO_SECOND   25              // %, что приехал не один
#define CYBER_CARGO_ROOM     3
#define CYBER_CARGO_SMELL    14              // не дальше, чем сущность держит добычу («infestation»)
#define CYBER_CARGO_COUNT    3

/singleton/cyber_web
	/// запертые ящики
	var/list/cargo = list()

/obj/structure/closet/crate/large/cyber_cargo
	name = "sealed augment crate"
	desc = "A heavy crate with a customs seal from three ports ago. The declaration says \"assorted neural hardware, used\" and nothing else. Something inside is still drawing power."
	closet_appearance = /singleton/closet_appearance/large_crate/secure
	var/sealed = TRUE
	/// исходник с него уже сняли
	var/drained = FALSE
	/// виды сущностей, которые сидят внутри
	var/list/stowaways = list()

/obj/structure/closet/crate/large/cyber_cargo/Initialize()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo += src
	if (prob(CYBER_CARGO_STOWAWAY))
		stowaways += pick(cyber_wild_anomalies())
		if (prob(CYBER_CARGO_SECOND))
			stowaways += pick(cyber_wild_anomalies())
	return INITIALIZE_HINT_LATELOAD             // заказанный ящик сборка сама не наполняет, только стоящий на карте

/obj/structure/closet/crate/large/cyber_cargo/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo -= src
	return ..()

/obj/structure/closet/crate/large/cyber_cargo/WillContain()
	. = list()
	var/list/pool = list(
		/obj/item/organ/internal/augment/active/hud/health,
		/obj/item/organ/internal/augment/active/hud/janitor,
		/obj/item/organ/internal/augment/active/hud/science,
		/obj/item/organ/internal/augment/active/hud/security,
		/obj/item/organ/internal/augment/active/iatric_monitor,
		/obj/item/organ/internal/augment/active/internal_air_system,
		/obj/item/organ/internal/augment/active/leukocyte_breeder,
		/obj/item/organ/internal/augment/active/polytool/engineer,
		/obj/item/organ/internal/augment/active/polytool/surgical,
		/obj/item/organ/internal/augment/active/item/adaptive_binoculars,
		/obj/item/organ/internal/augment/active/item/corrective_lenses,
		/obj/item/organ/internal/augment/active/item/glare_dampeners,
		/obj/item/organ/internal/augment/active/item/neuroport,
		/obj/item/organ/internal/augment/active/chipset,
		/obj/item/organ/internal/augment/circadian_conditioner,
		/obj/item/organ/internal/augment/codex_access,
		/obj/item/organ/internal/augment/emergency_battery,
		/obj/item/organ/internal/augment/neurostimulator_implant,
		/obj/item/organ/internal/augment/pain_assistant,
		/obj/item/organ/internal/augment/recycler_suite,
		/obj/item/organ/internal/augment/skeletal_bracing,
		/obj/item/organ/internal/augment/ultraviolet_shielding)
	for (var/i = 1 to CYBER_CARGO_COUNT)
		.[pick_n_take(pool)] = 1

/obj/structure/closet/crate/large/cyber_cargo/open()
	. = ..()
	if (.)
		break_seal()

/obj/structure/closet/crate/large/cyber_cargo/on_death()
	break_seal()
	return ..()

/obj/structure/closet/crate/large/cyber_cargo/proc/break_seal()
	if (!sealed)
		return
	sealed = FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo -= src
	web.view_rev++
	var/turf/T = get_turf(src)
	for (var/path in stowaways)
		var/datum/cyber_anomaly/A = web.spawn_anomaly(path, T)
		if (!A)
			continue
		cyber_malfunction_fx(src, A.color, TRUE)
		playsound(T, A.cry, 45, FALSE)
		cyber_blink_lights(T, 6, 4, 5)
		visible_message(SPAN_WARNING("Something flickers out of \the [src], and it is not light."))
	stowaways.Cut()

/// Сущность залезла внутрь.
/obj/structure/closet/crate/large/cyber_cargo/proc/take_in(datum/cyber_anomaly/A)
	stowaways += A.type
	playsound(src, 'sound/effects/clang.ogg', 35, TRUE)
	visible_message(SPAN_WARNING("\The [src] jolts, as if something inside it turned over."))
	A.vanish()


// ---------------------------------------------------------------------------
// Сущности
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/hunt()
	if (file_type && !ishuman(prey) && !istype(prey, /obj/structure/closet/crate/large/cyber_cargo))
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		for (var/obj/structure/closet/crate/large/cyber_cargo/C in web.cargo)
			var/turf/T = get_turf(C)
			if (T && T.z == spot.z && get_dist(T, spot) <= CYBER_CARGO_SMELL && length(C.stowaways) < CYBER_CARGO_ROOM && !is_sated(C))
				prey = C
				meals = 0
				next_hunt = world.time + 10 SECONDS
				return
	return ..()

/datum/cyber_anomaly/prey_holds()
	var/obj/structure/closet/crate/large/cyber_cargo/C = prey
	if (istype(C) && (!C.sealed || length(C.stowaways) >= CYBER_CARGO_ROOM))
		return FALSE
	return ..()

/datum/cyber_anomaly/fed()
	var/obj/structure/closet/crate/large/cyber_cargo/C = prey
	if (!dead && istype(C) && get_dist(spot, C) <= 1)
		C.take_in(src)
		return
	return ..()


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/singleton/cyber_node/cargo
	name = "Cargo"
	desc = "A crate full of second-hand hardware. Not all of it was wiped."
	machine_types = list(/obj/structure/closet/crate/large/cyber_cargo)
	security = 1

/singleton/cyber_node/cargo/is_dead(obj/O)
	var/obj/structure/closet/crate/large/cyber_cargo/C = O
	return !C.sealed

/singleton/cyber_node/cargo/interact(mob/observer/cyberspace/user, obj/O)
	var/obj/structure/closet/crate/large/cyber_cargo/C = O
	var/list/pool = user.web.loose_code()
	if (!C.sealed || C.drained || !length(pool))
		user.console_error("CARGO: nothing left but firmware.")
		return
	if (!user.deck || length(user.deck.loot) >= user.deck.loot_max)
		user.console_error("The deck cache is full. Write it to a drive first.")
		return
	C.drained = TRUE
	var/script = pickweight(pool)
	user.web.taken_code |= script
	user.deck.loot += new /datum/cyber_cipher (script)
	user.console_print("CARGO: somebody forgot to wipe this. Source fragment copied.", CYBER_COLOR_LINKED)
	user.data_stream_fx(get_turf(C), CYBER_COLOR_LINKED, 6)
	sound_to(user, sound('sound/machines/twobeep.ogg', volume = 30))
	cyber_malfunction_fx(C, CYBER_COLOR_LINKED, FALSE)

/singleton/hierarchy/supply_pack/supply/cyber_cargo
	name = "Neural - Assorted used augments (no returns)"
	containertype = /obj/structure/closet/crate/large/cyber_cargo
	cost = 80
	containername = "sealed augment crate"

#undef CYBER_CARGO_STOWAWAY
#undef CYBER_CARGO_SECOND
#undef CYBER_CARGO_ROOM
#undef CYBER_CARGO_SMELL
#undef CYBER_CARGO_COUNT


// ===========================================================================
// РАЗДЕЛ «lastcall»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПОСЛЕДНИЙ ВЫЗОВ (медики). Одноразовый прибор снимает личность целиком. Согласия не спрашивает, но берёт только
// умирающий мозг: урон от CYBER_LAST_DAMAGE (в долях от смертельного; у человека это 175 из 200):
//   * через шесть секунд он просыпается в Сети прямо там, где лежит, без тела и без выхода;
//   * у него ровно минута, PING и один DOMINION: весь отсек разом -- его. Дальше пусть кричит интеркомами,
//     мигает светом, хлопает дверями -- как сумеет;
//   * через минуту тело умирает наверняка. Остановить нельзя ни ему, ни врачу. Умерло раньше -- минута его.
// Слепок у ИИ («engram») это не отменяет: после смерти он проснётся там.
// ---------------------------------------------------------------------------
#define CYBER_LAST_TIME      (60 SECONDS)
#define CYBER_LAST_FIT       (6 SECONDS)
#define CYBER_LAST_DAMAGE    0.875
#define CYBER_LAST_COLOR     "#e8f4ff"

/obj/item/device/cyber_imager
	name = "terminal imager"
	desc = "A Zeng-Hu hospice device: a folded crown of needles and a cartridge that fires once. It reads a dying mind out of its skull in one pass and holds it up for about a minute. Nothing it has read has ever been put back."
	icon = CYBER_ITEM_ICON
	icon_state = "imager"
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_BIO = 4, TECH_DATA = 4)
	matter = list(MATERIAL_STEEL = 1000, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 500)
	var/spent = FALSE
	var/working = FALSE

/obj/item/device/cyber_imager/examine(mob/user, distance)
	. = ..()
	if (distance <= 1 && spent)
		to_chat(user, SPAN_WARNING("The needles are black, and the cartridge has melted shut."))

/obj/item/device/cyber_imager/use_before(atom/target, mob/living/user, click_parameters)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return ..()
	read_mind(H, user)
	return TRUE

/obj/item/device/cyber_imager/proc/denial(mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(H)
	if (spent)
		return "The cartridge has already been fired."
	if (H.stat == DEAD)
		return "There is nobody left to read."
	if (!istype(H.internal_organs_by_name[BP_BRAIN], /obj/item/organ/internal/brain))
		return "The needles find nothing they were made for."
	if (H.getBrainLoss() < H.species.total_health * CYBER_LAST_DAMAGE)
		return "The needles will not go in. There is still too much holding that mind where it is."
	if (!T || !web.ntnet_on(T.z) || web.cut_off(T) || !web.nearest_enterable(T))
		return "The crown blinks red: NO CARRIER."
	if (!H.client || H.cyber_rider)
		return "The needles shiver and lie flat. Nobody answers."

/obj/item/device/cyber_imager/proc/read_mind(mob/living/carbon/human/H, mob/living/user)
	if (working)
		return
	if (!user.skill_check(SKILL_ANATOMY, SKILL_TRAINED) && !user.skill_check(SKILL_MEDICAL, SKILL_EXPERIENCED))
		to_chat(user, SPAN_WARNING("It has no instructions, only a list of people who may not use it. You are on it."))
		return
	var/reason = denial(H)
	if (reason)
		to_chat(user, SPAN_WARNING(reason))
		return
	working = TRUE
	user.visible_message(SPAN_WARNING("\The [user] lowers \the [src] over [H]'s head."), SPAN_NOTICE("You lower \the [src] over [H]'s head."))
	if (!user.use_sanity_check(H, src) || !do_after(user, CYBER_LAST_FIT, H, DO_MEDICAL) || QDELETED(src) || QDELETED(H) || !user.use_sanity_check(H, src))
		working = FALSE
		return
	working = FALSE
	reason = denial(H)
	if (reason)
		to_chat(user, SPAN_WARNING(reason))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/lastcall/L = new (web.nearest_enterable(get_turf(H)))
	if (!L.begin_last(H))
		qdel(L)
		to_chat(user, SPAN_WARNING("The crown blinks red: NO CARRIER."))
		return
	spent = TRUE
	icon_state = "imager_spent"
	playsound(H, 'sound/effects/bsd_zap_1.ogg', 50, FALSE)
	H.visible_message(SPAN_DANGER("The needles go in. [H] arches, and then nobody is holding that face up any more."))
	log_and_message_admins("digitised [key_name(H)] with \the [src]: the body dies in a minute.", user, get_turf(H))


// ---------------------------------------------------------------------------
// Минута
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/digital/last
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/ai/dominion)
	default_code = list()
	script_bays = 2

/mob/observer/cyberspace/lastcall
	var/mob/living/carbon/human/flesh
	var/datum/mind/flesh_mind

/mob/observer/cyberspace/lastcall/proc/begin_last(mob/living/carbon/human/H)
	entry_turf = get_turf(src)
	if (!entry_turf || !H.ckey)
		return FALSE
	flesh = H
	flesh_mind = H.mind
	deck = new /obj/item/organ/internal/augment/active/cyberdeck/digital/last (null)
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = H.real_name
	SetName(real_name)
	languages = H.languages?.Copy()
	session_warned = TRUE
	session_end = world.time + CYBER_LAST_TIME
	web.register_runner(src)
	ckey = H.ckey
	if (!client)
		web.unregister_runner(src)
		flesh = null
		return FALSE
	session_end = world.time + CYBER_LAST_TIME + loading_time
	H.Paralyse(60)
	to_chat(src, "<span style='color: [CYBER_LAST_COLOR];'><b>You are out.</b> It does not hurt any more, and it will not again. One minute. One word that everything around you has to obey: DOMINION. Say what you have to say.</span>")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("([H.real_name]) was digitised and has one minute.", src)
	return TRUE

/mob/observer/cyberspace/lastcall/Destroy()
	if (!leaving && flesh)
		jack_out(CYBER_EXIT_FORCED)
	flesh = null
	flesh_mind = null
	var/obj/item/organ/old = deck
	. = ..()
	QDEL_NULL(old)

/mob/observer/cyberspace/lastcall/body_holds()
	if (world.time < session_end)
		return TRUE
	jack_out(CYBER_EXIT_FORCED, "The minute is over.")
	return FALSE

/mob/observer/cyberspace/lastcall/danger_seconds()
	return max(0, (session_end - world.time) / 10)

/mob/observer/cyberspace/lastcall/link_ok()
	return TRUE

/mob/observer/cyberspace/lastcall/operator_mob()
	return QDELETED(flesh) ? null : flesh

/mob/observer/cyberspace/lastcall/puppet_mind()
	return flesh_mind

/mob/observer/cyberspace/lastcall/request_exit()
	if (!leaving)
		console_error("There is no way back in.")

/mob/observer/cyberspace/lastcall/throw_cord(turf/T, charged)
	request_exit()

/mob/observer/cyberspace/lastcall/emergency_exit()
	if (leaving)
		return
	if (world.time > emergency_until)
		emergency_until = world.time + 5 SECONDS
		console_error("That is the end of it. Say it again.")
		return
	jack_out(CYBER_EXIT_FORCED, "You let go.")

/mob/observer/cyberspace/lastcall/leave_bodiless(mode, reason)
	var/mob/living/carbon/human/H = flesh
	flesh = null
	var/was_dead = QDELETED(H) || H.stat == DEAD
	if (QDELETED(H))
		if (ckey)
			var/mob/observer/ghost/G = new (get_turf(src))
			G.ckey = ckey
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_ghost_mind), G, flesh_mind, real_name), 15)
			to_chat(G, "<span style='color: [CYBER_LAST_COLOR];'><b>[reason]</b></span>")
		return
	if (ckey)
		H.mind = flesh_mind
		H.ckey = ckey
		if (H.client)
			cyber_jack_out_fx(H.client, TRUE)
	to_chat(H, "<span style='color: [CYBER_LAST_COLOR];'><b>[reason || "The minute is over."]</b></span>")
	H.adjustBrainLoss(H.maxHealth * 2)
	var/obj/item/organ/internal/brain/B = H.internal_organs_by_name[BP_BRAIN]
	B?.die()
	if (H.stat != DEAD)
		H.death()
	if (was_dead && H.cyber_copy)       // умер раньше срока: слепок тогда не смог его разбудить
		H.cyber_copy.wake_in(5 SECONDS)


// ---------------------------------------------------------------------------
// DOMINION: один раз
// ---------------------------------------------------------------------------
/// Прокси на весь отсек, даже если APC в нём нет.
/datum/cyber_proxy/dominion/New(obj/T, mob/observer/cyberspace/who, area/A, until)
	..(T, who)
	area = A
	expire = until

/singleton/cyber_script/ai/dominion
	name = "DOMINION"
	desc = "Takes a whole compartment at once: every firewall down, every device linked, every gate released. It can be said once."
	heat = 40
	cooldown = 40 SECONDS
	menu_only = FALSE
	command = "dominion"
	hand = "hand_dominion"
	hand_color = CYBER_LAST_COLOR
	usage = "dominion"
	source = {"/* DOMINION - not written by anyone. */
for (;;) if (node = next(area)) node->owner = ME;
me = NULL;"}

/singleton/cyber_script/ai/dominion/proc/nodes(mob/observer/cyberspace/user, area/A)
	. = list()
	for (var/obj/O in A)
		if (O.z == user.z && (istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && user.web.node_for(O))
			. += O

/singleton/cyber_script/ai/dominion/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/turf/T = get_turf(target) || user.loc
	if (user.web.cut_off(T) || !length(nodes(user, T.loc)))
		return "DOMINION: nothing in there can obey."

/singleton/cyber_script/ai/dominion/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	var/area/A = T.loc
	var/list/all = nodes(user, A)
	var/until = max(user.session_end, world.time + CYBER_LAST_TIME)
	if (istype(user, /mob/observer/cyberspace/lastcall))
		until = user.session_end
		user.deck.scripts -= src
	user.web.add_proxy(new /datum/cyber_proxy/dominion (A.apc || all[1], user, A, until))
	for (var/obj/O in all)
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (N.proxy_host)
			user.web.set_breached(O, until)
		user.web.reveal(O, world.time + get_dist(T, O), until)
		user.linked[O] = until
		user.remember_device(O)
		var/obj/machinery/door/airlock/D = O
		if (istype(D))
			user.web.open_gate(D, max(1, until - world.time))
		if (prob(40))
			cyber_malfunction_fx(O, hand_color, prob(30))
	cyber_blink_lights(T, 7, 5, 5, A)
	user.cyber_title("[A.name]", "LISTENS // [length(all)] NODES", hand_color, 24)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 9, 12)
		R.cyber_shake(3, 6)
	cyber_log("(DOMINION) took every device in [A.name].", user, T)
	user.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/// Чертёж всплывает в Сети, обычно у медиков («schematics»).
/singleton/cyber_script/deck_plan/device/imager
	name = "TERMINAL IMAGER"
	maker = "Zeng-Hu Pharmaceuticals"
	schematic_weight = 30
	schematic_home = list("/area/medical")
	deck_type = /obj/item/device/cyber_imager
	materials = list(MATERIAL_STEEL = 2000, MATERIAL_GLASS = 3000, MATERIAL_SILVER = 2000, MATERIAL_GOLD = 500)

#undef CYBER_LAST_TIME
#undef CYBER_LAST_FIT
#undef CYBER_LAST_DAMAGE
#undef CYBER_LAST_COLOR
