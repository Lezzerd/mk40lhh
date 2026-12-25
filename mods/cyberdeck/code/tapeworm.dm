// ---------------------------------------------------------------------------
// ЧЕРВЬ (скрипт TAPEWORM, команда WORM). Прогрызает один блок льда БЕЗ тревоги.
// Чем хуже солнцепёка:
//  * медленно: CYBER_WORM_BITE на каждую единицу прочности (обычный лёд -- 12 с,
//    чёрный -- 36 с, военный -- 56 с);
//  * один червь на раннера, один блок, только вплотную; дальше CYBER_WORM_LEASH
//    тайлов от хозяина он умирает и прогресс теряется;
//  * всё время работы греет деку -- на чёрный лёд уходит почти весь запас;
//  * дыра затягивается втрое быстрее, чем после ракеты;
//  * его видно всем в Сети, а MEND, сброс антивируса и тревога крепости его убивают.
// ---------------------------------------------------------------------------
#define CYBER_WORM_BITE   (4 SECONDS)
#define CYBER_WORM_LEASH  4
#define CYBER_WORM_HEAT   1.7                // за CYBER_TICK; дека за это время остывает на 1
#define CYBER_WORM_HOLE   (40 SECONDS)
#define CYBER_WORM_COLOR  "#acd850"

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
	user.tapeworm = W
	user.web.tapeworms += W
	user.set_dir(get_dir(user, target))
	user.console_print("TAPEWORM: feeding. [round(W.need * CYBER_TICK / 10)]s to breach. Stay within [CYBER_WORM_LEASH] tiles.", CYBER_WORM_COLOR)
	sound_to(user, sound('sound/hallucinations/growl2.ogg', volume = 25))
	W.redraw()


/datum/cyber_tapeworm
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
	runner.deck.heat += CYBER_WORM_HEAT
	if (runner.deck.heat >= runner.deck.max_heat)
		runner.deck.heat = runner.deck.max_heat
		die("the deck is overheated.")
		return
	progress++
	if (progress >= need)
		web.ice_damage -= spot
		web.melt_ice(spot, CYBER_WORM_HOLE)
		runner.console_print("TAPEWORM: through. The hole closes in [CYBER_WORM_HOLE / 10]s. Nobody heard it.", CYBER_COLOR_LINKED)
		for (var/mob/observer/cyberspace/R in web.runners)
			R.ice_shatter_fx(spot)
		sound_to(runner, sound('sound/effects/phasein.ogg', volume = 25))
		qdel(src)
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

/// MEND заращивает лёд вместе с червём.
/singleton/cyber_script/tech/mend/use(mob/observer/cyberspace/user, atom/target, mode)
	for (var/datum/cyber_tapeworm/W in user.web.tapeworms.Copy())
		if (W.spot.z == user.z && get_dist(user, W.spot) <= 6)
			W.die("a cybertech mended the ICE around it.")
			user.console_print("MEND: a worm was crushed in the ICE.", CYBER_COLOR_LINKED)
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
