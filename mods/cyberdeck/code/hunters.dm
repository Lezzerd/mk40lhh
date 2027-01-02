// ---------------------------------------------------------------------------
// ОХОТНИКИ: стражи крепостей, трассировщики, демоны Сети и военный летальный лёд.
// Устроены как NetWizard: у каждого свои приёмы, каждый приём виден заранее и у каждого есть ответ.
// Сделал несколько -- выдохся и стоит: тогда его и бить. Раненый дерётся злее. Одним касанием больше не убивают
// ни они, ни их: у охотника есть прочность (toughness), а попав сколько положено (hits_left), он уходит сам.
//
//  СТРАЖ         рывок по прямой (уйти с черты), вплотную -- удар вокруг себя (отойти). Раненый рвётся дважды подряд.
//  ТРАССИРОВЩИК  держится поодаль и светит лучом: три засечки -- тело раскрыто. Лёд между вами луч держит.
//  ДЕМОН         ныряет в пол и выходит там, где раннер стоял. Раненый раздваивается.
//  ЛЕТАЛЬНЫЙ ЛЁД три разрыва подряд по месту, где стоит раннер, или широкая полоса: она бьёт и по мозгу.
//
// Охотника видит только тот, за кем он пришёл. Новый охотник: cast() и, если надо, reach / keep.
// ---------------------------------------------------------------------------
#define CYBER_HUNTER_BREAK  5                // урон, который срывает замах
#define CYBER_HUNTER_PARRY  6

/datum/cyber_entity/sentry
	var/toughness = 12
	/// с какого расстояния бьёт и ближе какого сам не подходит
	var/reach = 6
	var/keep = 1
	/// приёмов до передышки, её длина и промежуток между приёмами
	var/max_mana = 3
	var/mana = 3
	var/rest = 22
	var/cast_gap = 12
	var/next_cast = 0
	var/tired_until = 0
	var/winding = FALSE
	var/spell_id = 0
	/// столько раз попадёт и уйдёт
	var/hits_left = 2

/datum/cyber_entity/sentry/proc/wounded()
	return wounds >= toughness / 2

/// Может ли ещё драться: замах могли сорвать, раннер -- уйти.
/datum/cyber_entity/sentry/proc/able()
	return !finished && !QDELETED(src) && !turned_until && !freed && spot && runner?.client && !runner.leaving && !runner.web_suspended && runner.z == spot.z

/datum/cyber_entity/sentry/proc/idle_pose()
	animate(body, transform = matrix(1.3, 0, 0, 0, 1.3, 7), alpha = 255, time = 8, loop = -1, easing = SINE_EASING)
	animate(transform = matrix(1.3, 0, 0, 0, 1.3, 4), time = 8, easing = SINE_EASING)

/// Один такт боя.
/datum/cyber_entity/sentry/proc/fight(turf/R)
	if (winding)
		return
	if (tired_until)
		if (world.time < tired_until)
			return
		tired_until = 0
		idle_pose()
	var/d = get_dist(spot, R)
	if (mana <= 0)
		mana = max_mana
		tire(rest)
		return
	if (world.time >= next_cast && d <= reach && runner.web.clear_shot(spot, R))
		mana--
		next_cast = world.time + cast_gap
		cast(R, d)
		return
	manoeuvre(R, d)

/datum/cyber_entity/sentry/proc/manoeuvre(turf/R, d)
	if (d > keep || !runner.web.clear_shot(spot, R))
		walk_to_turf(R)
	else if (d < keep)
		var/turf/back = get_step_away(spot, R)
		if (back && back != spot && (runner.web.can_enter(back) || runner.web.fortress_of(back)))
			glide(back)

/// Выдохся или оглушён.
/datum/cyber_entity/sentry/proc/tire(time)
	if (finished)
		return
	winding = FALSE
	spell_id++
	tired_until = max(tired_until, world.time + time)
	animate(body, transform = matrix(1.3, 0, 0, 0, 0.9, -4), alpha = 130, time = 2)
	if (runner?.client)
		sound_to(runner, cyber_tone('sound/weapons/smg_empty_alarm.ogg', volume = 20, frequency = 0.6))

/// Замах: тайлы загораются, через time -- удар.
/datum/cyber_entity/sentry/proc/wind(list/tiles, time, datum/callback/cb)
	winding = TRUE
	spell_id++
	if (length(tiles))
		runner.tile_warning(tiles, fortress ? fortress.color : CYBER_COLOR_PURGE, time)
	sound_to(runner, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(unwind), spell_id, cb), time)

/datum/cyber_entity/sentry/proc/unwind(id, datum/callback/cb)
	if (QDELETED(src) || !winding || id != spell_id)
		return
	winding = FALSE
	if (able())
		invoke_async(cb)
	else if (!finished)
		idle_pose()

/// Получил. TRUE -- срублен.
/datum/cyber_entity/sentry/proc/take(amount)
	if (finished)
		return TRUE
	wounds += amount
	if (wounds >= toughness)
		cut_down()
		return TRUE
	runner.spark_fx(spot, "#ffffff", 1.2)
	if (winding && amount >= CYBER_HUNTER_BREAK)
		tire(12)
	return FALSE

/// Прошёл ли удар. Отбитый возвращается в того, кто бил.
/datum/cyber_entity/sentry/proc/lands(turf/from)
	switch (runner.deflects(from || spot))
		if ("parry")
			runner.shot_fx(runner.loc, spot, "#ffffff", 2, 0, 2)
			if (!take(CYBER_HUNTER_PARRY))
				tire(16)
			return FALSE
		if ("aegis")
			return FALSE
	return TRUE

/// Урон раннеру. После него может не быть ни раннера, ни охотника: вызывать последним.
/datum/cyber_entity/sentry/proc/harm(heat, damage, title, exposure = 0)
	var/mob/observer/cyberspace/C = runner
	C.command_flash()
	C.purge_flash()
	sound_to(C, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
	if (--hits_left <= 0)
		fade()
	C.defense_burn(heat, damage, title, exposure)

/// Приём по тайлу R, до него d.
/datum/cyber_entity/sentry/proc/cast(turf/R, d)
	if (d <= 1)
		wind(range(1, spot), 7, new Callback(src, PROC_REF(stomp)))
		return
	var/list/line = runner.web.ray(spot, R, reach, 99)
	wind(line, 8, new Callback(src, PROC_REF(dash), line))

/datum/cyber_entity/sentry/proc/stomp()
	runner.cyber_ring(spot, fortress.color, 3, 5)
	if (get_dist(spot, runner) > 1 || !lands())
		return
	runner.stun_to(world.time + 3)
	harm(9, 2, "KEY CHECK", 6)

/// Летит до конца черты, сквозь всех.
/datum/cyber_entity/sentry/proc/dash(list/line)
	var/turf/start = spot
	var/turf/last
	var/caught = FALSE
	for (var/turf/T in line)
		if (!runner.web.can_enter(T) && !runner.web.fortress_of(T))
			break
		last = T
		if (runner.loc == T)
			caught = TRUE
	if (!last)
		tire(12)
		return
	glide(last)
	runner.shot_fx(start, last, fortress.color, 3, 0, 2)
	if (caught)
		if (lands(start))
			harm(12, 3, "KEY CHECK", 10)
		return
	if (wounded() && mana > 0)               // раненый бросается сразу ещё раз
		next_cast = world.time


// ---------------------------------------------------------------------------
// ТРАССИРОВЩИК: не бьёт. Три засечки -- местоположение ТЕЛА уходит инфотехнику
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/tracer
	toughness = 8
	reach = 8
	keep = 5
	cast_gap = 16
	rest = 26
	hits_left = 3
	var/slow_toggle = FALSE

/datum/cyber_entity/sentry/tracer/start()
	. = ..()
	if (!.)
		return
	body.color = "#e6bc46"
	body.icon_state = "tracer"
	expire = world.time + CYBER_SENTRY_LIFE * 2

/datum/cyber_entity/sentry/tracer/tick()
	slow_toggle = !slow_toggle
	if (slow_toggle && !finished && world.time <= expire)
		return   // ходит через тик
	return ..()

/datum/cyber_entity/sentry/tracer/cast(turf/R, d)
	var/list/line = runner.web.ray(spot, R, reach + 2)
	if (length(line))
		wind(line, 9, new Callback(src, PROC_REF(beam), line))

/datum/cyber_entity/sentry/tracer/proc/beam(list/line)
	runner.shot_fx(spot, line[length(line)], "#e6bc46", 3, 0, 1)
	if (!(runner.loc in line) || !lands())
		return
	hits_left--
	runner.cyber_ring(runner.loc, "#e6bc46", 1 + hits_left * 2, 6)
	runner.command_flash()
	if (hits_left > 0)
		runner.console_error("TRACE: [hits_left] of 3 coordinates missing.")
		runner.expose(8)
		return
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = matrix(3, 0, 0, 0, 3, 0), alpha = 0, time = 5)
	C.console_error("TRACE COMPLETE: your physical location was reported to the system operator.")
	sound_to(C, sound('sound/machines/sensors/newcontact.ogg', volume = 50))
	C.traced_until = world.time + 5 MINUTES
	C.expose(30)
	if (fortress)
		var/where = C.body ? cyber_area_name(C.body) : "unknown"
		fortress.warn_technicians("TRACE COMPLETE", "Tracer from the [lowertext(fortress.name)] caught a runner. Their BODY is in: [where] (jacked into the APC there).", TRUE)
	QDEL_IN(src, 6)


// ---------------------------------------------------------------------------
// ДЕМОН: ныряет и выходит под ногами. Одно попадание -- и Сеть на время отстаёт
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/daemon
	toughness = 10
	reach = 9
	cast_gap = 14
	hits_left = 1
	var/forked = FALSE

/datum/cyber_entity/sentry/daemon/cast(turf/R, d)
	wind(range(1, R), 10, new Callback(src, PROC_REF(emerge), R))
	runner.ice_shards(spot, 5, 16, fortress.color)
	animate(body, alpha = 0, transform = matrix(1.3, 0, 0, 0, 0.1, -10), time = 4)

/datum/cyber_entity/sentry/daemon/proc/emerge(turf/T)
	spot = T
	body.loc = T
	body.pixel_x = 0
	body.pixel_y = 0
	idle_pose()
	runner.cyber_ring(T, fortress.color, 4, 6)
	runner.ice_shards(T, 10, 30, fortress.color)
	sound_to(runner, sound('sound/effects/bamf.ogg', volume = 30))
	if (get_dist(T, runner) > 1 || !lands())
		return
	runner.stun_to(world.time + 5)
	runner.lose_notice(30)
	harm(14, 5, "PAGE FAULT", 0)

/datum/cyber_entity/sentry/daemon/take(amount)
	. = ..()
	if (. || forked || !wounded())
		return
	forked = TRUE
	var/datum/cyber_entity/sentry/daemon/W = new (runner)
	W.from = get_step_away(spot, runner) || spot
	W.forked = TRUE
	W.toughness = 5
	if (!W.start())
		qdel(W)
		return
	runner.sentries += W
	runner.cyber_float_text("FORK()", fortress.color)


// ---------------------------------------------------------------------------
// ЛЕТАЛЬНЫЙ ЛЁД: бьёт и по телу
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/killer
	toughness = 14
	reach = 9
	keep = 4
	max_mana = 4
	mana = 4
	cast_gap = 16
	rest = 24
	hits_left = 3

/datum/cyber_entity/sentry/killer/cast(turf/R, d)
	if (prob(wounded() ? 60 : 35))
		var/list/band = list()
		for (var/turf/T in runner.web.ray(spot, R, reach + 2))
			band |= T
			for (var/dir in GLOB.cardinal)
				var/turf/N = get_step(T, dir)
				if (N && N != spot)
					band |= N
		wind(band, 11, new Callback(src, PROC_REF(execute), band, R))
		return
	winding = TRUE
	spell_id++
	volley(3, spell_id)

/// Разрыв там, где раннер стоит сейчас; потом ещё.
/datum/cyber_entity/sentry/killer/proc/volley(left, id)
	if (QDELETED(src) || !winding || id != spell_id)
		return
	if (!able() || left <= 0)
		winding = FALSE
		return
	var/turf/T = get_turf(runner)
	var/list/cross = list(T)
	for (var/dir in GLOB.cardinal)
		cross += get_step(T, dir)
	runner.tile_warning(cross, CYBER_COLOR_MIL, 8)
	sound_to(runner, sound('sound/machines/quiet_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(blast), cross, T), 8)
	addtimer(new Callback(src, PROC_REF(volley), left - 1, id), 6)

/datum/cyber_entity/sentry/killer/proc/blast(list/cross, turf/T)
	if (!able())
		return
	runner.cyber_ring(T, CYBER_COLOR_MIL, 2, 4)
	runner.ice_shards(T, 5, 20, "#ff5a3a")
	if ((runner.loc in cross) && lands())
		harm(10, 3, "LICENSE CHECK", 0)

/datum/cyber_entity/sentry/killer/proc/execute(list/band, turf/R)
	for (var/side in list(-10, 0, 10))
		runner.shot_fx(spot, R, side ? CYBER_COLOR_MIL : "#ffffff", 2, side, 3)
	sound_to(runner, sound('sound/weapons/lasercannonfire.ogg', volume = 30))
	if (!(runner.loc in band) || !lands())
		return
	var/mob/living/carbon/human/H = runner.body
	if (istype(H))
		H.adjustBrainLoss(4)
	sound_to(runner, sound('sound/effects/screech.ogg', volume = 30))
	runner.console_error("LETHAL ICE: neural feedback. You taste blood.")
	harm(20, 6, "EXECUTION", 0)

#undef CYBER_HUNTER_BREAK
#undef CYBER_HUNTER_PARRY
