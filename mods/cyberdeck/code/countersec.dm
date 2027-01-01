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
	prey.cut_down()


#undef CYBER_TURN_TIME
#undef CYBER_TURN_RANGE
#undef CYBER_TURN_GAP
#undef CYBER_TURN_LEASH
#undef CYBER_TURN_GRUDGE
#undef CYBER_TURN_COLOR
