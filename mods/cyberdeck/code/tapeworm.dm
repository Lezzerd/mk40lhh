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
