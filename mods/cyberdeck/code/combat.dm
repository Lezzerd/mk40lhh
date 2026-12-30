// ---------------------------------------------------------------------------
// БОЙ В СЕТИ.
//  СУЩНОСТИ больше не ждут, пока их разберут. Подошёл близко или задел -- сущность бросает
//  добычу и берётся за раннера: погоня раз в CYBER_FIGHT_STEP, замах (вспышка и знак над ней,
//  CYBER_FIGHT_WINDUP -- время отскочить) и удар, у каждого вида свой:
//    ПОЛТЕРГЕЙСТ -- отшвыривает издалека, под огнём перескакивает на другое место;
//    ПИЯВКА      -- присасывается и лечится теплом чужой деки;
//    КРИКУН      -- бьёт криком по площади и держится поодаль;
//    ЧЕРВЬ       -- бросок по прямой, сквозь всё, что на пути; панцирь держит половину урона.
//  SHIV   -- нож обычной деки: слабый, на крайний случай.
//  VULCAN -- скорострельная очередь инфотехника. Удержал заряд -- очередь вдвое длиннее.
// Оба оружия берут сущности, гнёзда, охотников и чужих раннеров: shot_targets(), shot_hit().
// Новая сущность: strike() и, если надо, strike_reach / keep_away.
// ---------------------------------------------------------------------------
#define CYBER_FIGHT_SEE      4
#define CYBER_FIGHT_LOSE     12
#define CYBER_FIGHT_STEP     5               // тиков на шаг погони
#define CYBER_FIGHT_WINDUP   7
#define CYBER_FIGHT_MEMORY   (15 SECONDS)    // столько помнит обидчика, до которого не дотянуться
#define CYBER_FIGHT_REST     (20 SECONDS)    // отстала -- сама не полезет
#define CYBER_SENTRY_WOUNDS  6               // урона, чтобы срубить охотника
#define CYBER_NEST_WOUNDS    6
#define CYBER_SHIV_RANGE     5
#define CYBER_SHIV_DAMAGE    2
#define CYBER_GUN_RANGE      9
#define CYBER_GUN_ROUNDS     12
#define CYBER_GUN_COLOR      "#8affdc"

// ---------------------------------------------------------------------------
// Крепче прежнего
// ---------------------------------------------------------------------------
/datum/cyber_anomaly
	hp = 20
	max_hp = 20
	var/strike_reach = 1
	/// ближе этого сама не подходит
	var/keep_away = 0
	var/strike_gap = 25
	/// доля урона, которая проходит
	var/armor = 1
	var/mob/observer/cyberspace/foe
	var/foe_until = 0
	var/fighting = FALSE
	var/winding = FALSE
	var/next_strike = 0
	var/rest_until = 0

/datum/cyber_anomaly/polter
	hp = 18
	max_hp = 18
	strike_reach = 5
	keep_away = 3

/datum/cyber_anomaly/leech
	hp = 24
	max_hp = 24
	strike_reach = 2
	strike_gap = 18

/datum/cyber_anomaly/screamer
	hp = 16
	max_hp = 16
	strike_reach = 5
	keep_away = 3
	strike_gap = 40

/datum/cyber_anomaly/worm
	hp = 18
	max_hp = 18
	strike_reach = 5
	strike_gap = 35
	armor = 0.5

/datum/cyber_anomaly/Destroy()
	foe = null
	return ..()

/// Мелкая: как отродье, но вынесло её бурей.
/datum/cyber_anomaly/proc/shrink()
	generation = 2
	max_hp = round(max_hp * 0.4)
	hp = max_hp
	redraw()


// ---------------------------------------------------------------------------
// Бой
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/proc/foe_ok(mob/observer/cyberspace/R)
	return !QDELETED(R) && R.client && !R.leaving && !R.web_suspended && !length(R.loading_fx) && R.z == spot.z && get_dist(spot, R) <= CYBER_FIGHT_LOSE

/datum/cyber_anomaly/proc/provoke(mob/observer/cyberspace/R)
	if (dead || !istype(R) || !foe_ok(R))
		return
	var/fresh = (foe != R)
	foe = R
	foe_until = world.time + CYBER_FIGHT_MEMORY
	if (fresh)
		next_strike = max(next_strike, world.time + 8)
		R.console_error("[name] has noticed you.")
		R.cyber_ring(spot, color, 3, 6)
		sound_to(R, sound(cry, volume = 35))
	if (!fighting)
		fighting = TRUE
		addtimer(new Callback(src, PROC_REF(fight)), CYBER_FIGHT_STEP)

/datum/cyber_anomaly/proc/calm_down()
	foe = null
	fighting = FALSE
	rest_until = world.time + CYBER_FIGHT_REST

/datum/cyber_anomaly/proc/fight()
	if (QDELETED(src) || dead || !spot)
		return
	if (!foe_ok(foe) || world.time > foe_until)
		calm_down()
		return
	addtimer(new Callback(src, PROC_REF(fight)), CYBER_FIGHT_STEP)
	if (caged_until > world.time || winding)
		return
	if (foe.decoy_for(src))                // двойник интереснее хозяина
		foe_until = world.time + CYBER_FIGHT_MEMORY
		if (get_dist(spot, foe.decoy_spot) > 1)
			sidle(GET_SINGLETON(/singleton/cyber_web), get_dir(spot, foe.decoy_spot))
		else if (world.time >= next_strike)
			next_strike = world.time + strike_gap
			foe.bite_decoy()
		return
	var/d = get_dist(spot, foe)
	if (d <= CYBER_FIGHT_SEE)
		foe_until = world.time + CYBER_FIGHT_MEMORY
	if (d <= strike_reach && world.time >= next_strike)
		wind_up()
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (d < keep_away)
		sidle(web, get_dir(foe, spot))
	else if (d > max(1, keep_away))
		sidle(web, get_dir(spot, foe))

/// Шаг в сторону dir_to; упёрлась -- вбок. TRUE, если сдвинулась.
/datum/cyber_anomaly/proc/sidle(singleton/cyber_web/web, dir_to)
	if (!dir_to)
		dir_to = pick(GLOB.cardinal)
	for (var/d in list(dir_to, turn(dir_to, 45), turn(dir_to, -45), turn(dir_to, 90), turn(dir_to, -90)))
		var/turf/N = get_step(spot, d)
		if (web.anomaly_turf_ok(N) && !web.guards[N])
			hop_to(web, N, CYBER_FIGHT_STEP)
			return TRUE
	return FALSE

/datum/cyber_anomaly/proc/hop_to(singleton/cyber_web/web, turf/N, time)
	var/turf/old = spot
	spot = N
	moved(web, old, time)

/// Замах виден всем: белая вспышка и знак над сущностью.
/datum/cyber_anomaly/proc/wind_up()
	winding = TRUE
	next_strike = world.time + strike_gap + rand(0, 10)
	for (var/mob/observer/cyberspace/R in foe.onlookers(spot))
		R.anomaly_windup(src, CYBER_FIGHT_WINDUP)
	sound_to(foe, sound('sound/machines/quiet_double_beep.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(let_go)), CYBER_FIGHT_WINDUP)

/datum/cyber_anomaly/proc/let_go()
	winding = FALSE
	if (QDELETED(src) || dead || caged_until > world.time || !foe_ok(foe))
		return
	strike(foe, get_dist(spot, foe) <= strike_reach)

/// Удар. reached -- раннер всё ещё в пределах досягаемости.
/datum/cyber_anomaly/proc/strike(mob/observer/cyberspace/R, reached)
	if (reached)
		R.defense_burn(12, 3, name)

/datum/cyber_anomaly/polter/strike(mob/observer/cyberspace/R, reached)
	R.shot_fx(spot, R.loc, color, 3)
	if (!reached)
		return
	var/away = get_dir(spot, R) || pick(GLOB.cardinal)
	for (var/i = 1 to 3)
		var/turf/N = get_step(R, away)
		if (!N || !R.web.can_enter(N) || R.web.ice_level(N))
			break
		R.forceMove(N)
	R.refresh_view(TRUE)
	sound_to(R, sound('sound/effects/bamf.ogg', volume = 35))
	R.stun_until = max(R.stun_until, world.time + 4)
	R.defense_burn(10, 2, name)

/datum/cyber_anomaly/leech/strike(mob/observer/cyberspace/R, reached)
	if (!reached)
		return
	hp = min(max_hp * 1.5, hp + 4)
	redraw()
	R.data_stream_fx(spot, color, 8)
	sound_to(R, sound('sound/hallucinations/growl1.ogg', volume = 35))
	R.defense_burn(16, 1, name)

/datum/cyber_anomaly/screamer/strike(mob/observer/cyberspace/R, reached)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())   // удар может выбросить раннера из Сети
		V.cyber_ring(spot, color, strike_reach * 2 + 1, 6)
		V.cyber_ring(spot, "#ffffff", strike_reach * 2 - 2, 8)
		if (!foe_ok(V) || get_dist(spot, V) > strike_reach)
			continue
		sound_to(V, sound(cry, volume = 60))
		V.stun_until = max(V.stun_until, world.time + 9)
		V.lens_kick(2.2, 12)
		V.command_flash()
		V.defense_burn(8, 2, name)

/datum/cyber_anomaly/worm/strike(mob/observer/cyberspace/R, reached)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/start = spot
	var/turf/at = spot
	var/turf/goal = get_turf(R)
	for (var/i = 1 to strike_reach)
		if (at == goal)
			break
		var/turf/N = get_step_towards(at, goal)
		if (!web.anomaly_turf_ok(N) || web.guards[N])
			break
		at = N
	if (at != start)
		hop_to(web, at, 2)
		R.shot_fx(start, at, color, 5)
	sound_to(R, sound(cry, volume = 40))
	if (get_dist(at, R) <= 0)
		R.defense_burn(18, 5, name)
		R.stun_until = max(R.stun_until, world.time + 5)

/// Пока дерётся, ни бродить, ни охотиться некогда. Раннер подошёл вплотную -- бросается сама.
/datum/cyber_anomaly/prowl(singleton/cyber_web/web)
	if (fighting)
		return
	if (world.time >= rest_until)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (foe_ok(R) && get_dist(spot, R) <= CYBER_FIGHT_SEE && !R.decoy_for(src) && prob(ion_born ? 80 : 45))
				provoke(R)
				return
	return ..()

/datum/cyber_anomaly/hurt(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	. = ..(max(0.5, amount * armor), source)
	if (!dead)
		provoke(source)

/// Попадание из очереди: без колец и перерисовки, они бы легли поверх друг друга.
/datum/cyber_anomaly/proc/graze(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	var/real = max(0.5, amount * armor) * (caged_until > world.time ? 2 : 1)
	if (hp - real <= 0)
		hurt(amount, source)
		return
	hp -= real

/// Полтергейст под огнём перескакивает.
/datum/cyber_anomaly/polter/provoke(mob/observer/cyberspace/R)
	. = ..()
	if (dead || caged_until > world.time || !prob(35))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/N = pick(orange(3, spot))
	if (!web.anomaly_turf_ok(N) || web.guards[N])
		return
	for (var/mob/observer/cyberspace/V in web.runners)
		V.cyber_ring(spot, color, 3, 5)
	hop_to(web, N, 1)

/mob/observer/cyberspace/proc/anomaly_windup(datum/cyber_anomaly/A, time)
	var/image/I = shown_anomalies[A]
	if (!client || !I)
		return
	var/image/W = image(CYBER_CORE_ICON, A.spot, "hit")
	W.plane = CYBER_PLANE_WEB
	W.layer = CYBER_LAYER_FX + 0.3
	W.color = "#ffffff"
	W.alpha = 0
	W.transform = matrix(3.2, 0, 0, 0, 3.2, 0)
	W.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	client.images += W
	animate(W, transform = matrix(0.8, 0, 0, 0, 0.8, 0), alpha = 255, time = time, easing = QUAD_EASING | EASE_IN)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), W), time + 1)
	var/image/T = image(loc = A.spot)
	T.plane = CYBER_PLANE_TEXT
	T.layer = CYBER_LAYER_FX
	T.color = CYBER_COLOR_PURGE
	T.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(T, "!!", 46, FALSE)
	client.images += T
	addtimer(new Callback(src, PROC_REF(drop_fx_image), T), time + 1)


// ---------------------------------------------------------------------------
// Цели оружия
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry
	var/wounds = 0

/datum/cyber_nest
	var/wounds = 0

/// Где стоит цель; null -- её уже нет.
/mob/observer/cyberspace/proc/shot_turf(datum/D)
	if (QDELETED(D))
		return null
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		return A.dead ? null : A.spot
	var/datum/cyber_entity/sentry/S = D
	if (istype(S))
		return S.finished ? null : S.spot
	var/datum/cyber_nest/N = D
	if (istype(N))
		return get_turf(N.host)
	var/mob/observer/cyberspace/R = D
	if (istype(R))
		return (R.leaving || !R.deck) ? null : get_turf(R)

/// Всё, во что можно попасть отсюда не дальше reach.
/mob/observer/cyberspace/proc/shot_targets(reach)
	var/list/all = list()
	all += web.anomalies
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (!S.turned_until)
			all += S
	all += web.nests
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R != src && !(is_cybertech() && R.is_cybertech()))
			all += R
	for (var/datum/D in all.Copy())
		var/datum/cyber_anomaly/A = D
		if (istype(A) && A.signed && is_cybertech())
			all -= D
			continue
		var/turf/T = shot_turf(D)
		if (!T || T.z != z || get_dist(src, T) > reach)
			all -= D
	return all

/// Во что попадёт скрипт: брошенный -- в ближайшее к месту броска, из консоли -- в ближайшее к раннеру.
/// Чужих раннеров наугад не бьём: в них надо целиться.
/mob/observer/cyberspace/proc/shot_target(reach)
	var/best = cast_turf ? 2 : INFINITY
	for (var/datum/D in shot_targets(reach))
		var/turf/T = shot_turf(D)
		var/d = get_dist(cast_turf || src, T)
		if (ismob(D) && (!cast_turf || d))
			continue
		if (d < best)
			best = d
			. = D

/// Попадание. quiet -- пуля из очереди, последнюю бьём громко.
/mob/observer/cyberspace/proc/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT")
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		if (quiet)
			A.graze(amount, src)
		else
			A.hurt(amount, src)
		return
	var/datum/cyber_entity/sentry/S = D
	if (istype(S))
		S.wounds += amount
		if (S.wounds >= CYBER_SENTRY_WOUNDS)
			S.cut_down()
			console_print("[weapon]: hunter cut down.", CYBER_COLOR_LINKED)
		return
	var/datum/cyber_nest/N = D
	if (istype(N))
		N.wounds += amount
		if (N.wounds >= CYBER_NEST_WOUNDS)
			N.cure(src)
		return
	var/mob/observer/cyberspace/R = D
	if (!istype(R) || !R.deck)
		return
	if (quiet)
		R.deck.heat = min(R.deck.max_heat - 1, R.deck.heat + amount * (istype(R, /mob/observer/cyberspace/ai) ? 1.5 : 3))
		R.cyber_shake(2, 2)
	else
		R.defense_burn(amount * 3, 1, weapon)


// ---------------------------------------------------------------------------
// Как это выглядит
// ---------------------------------------------------------------------------
/// Росчерк от тайла к тайлу за time. Видят все раннеры рядом.
/mob/observer/cyberspace/proc/shot_fx(turf/from, turf/goal, col, time = 2, side = 0, thick = 1)
	if (!from || !goal || from.z != goal.z)
		return
	var/dx = (goal.x - from.x) * 32
	var/dy = (goal.y - from.y) * 32
	var/angle = -arctan(dx, dy)
	var/len = max(1, sqrt(dx * dx + dy * dy))
	var/ox = -dy / len * side
	var/oy = dx / len * side
	var/image/I = image(CYBER_CORE_ICON, from, "shot")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.2
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	var/matrix/M = matrix()
	M.Scale(1.3, thick)
	M.Turn(angle)
	I.transform = M
	I.pixel_x = round(ox)
	I.pixel_y = round(oy)
	for (var/mob/observer/cyberspace/R in onlookers(from) | onlookers(goal))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), time + 1)
	animate(I, pixel_x = round(dx + ox * 0.3), pixel_y = round(dy + oy * 0.3), time = time)

/// Вспышка попадания.
/mob/observer/cyberspace/proc/spark_fx(turf/T, col, size = 1, spread = 6)
	var/image/I = image(CYBER_CORE_ICON, T, "hit")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.25
	I.color = col
	I.pixel_x = rand(-spread, spread)
	I.pixel_y = rand(-spread, spread)
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = turn(matrix(size, 0, 0, 0, size, 0), pick(0, 90, 180, 270))
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 4)


// ---------------------------------------------------------------------------
// SHIV
// ---------------------------------------------------------------------------
/singleton/cyber_script/shiv
	name = "SHIV"
	desc = "A sharpened debugger. Two points of damage to whatever stands within five tiles. Better than bare hands, and not by much."
	heat = 9
	cooldown = 3 SECONDS
	command = "shiv"
	usage = "shiv"
	hand = "hand_shiv"
	hand_color = "#d8e0e4"
	aim = "any"

/singleton/cyber_script/shiv/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.shot_target(CYBER_SHIV_RANGE) ? null : "SHIV: nothing to cut within [CYBER_SHIV_RANGE] tiles."

/singleton/cyber_script/shiv/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.shot_turf(user.shot_target(CYBER_SHIV_RANGE)))

/singleton/cyber_script/shiv/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/D = user.shot_target(CYBER_SHIV_RANGE)
	var/turf/T = user.shot_turf(D)
	if (!T)
		return
	user.shot_fx(user.loc, T, hand_color, 2, 0, 2)
	sound_to(user, sound('sound/weapons/slash.ogg', volume = 30))
	user.shot_hit(D, CYBER_SHIV_DAMAGE, FALSE, name)


// ---------------------------------------------------------------------------
// VULCAN
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/vulcan
	name = "VULCAN"
	desc = "Cybertech only. Six rotating threads empty themselves into one target: a dozen rounds a burst, nine tiles of reach. Hold it until it shakes and the burst runs twice as long."
	heat = 14
	cooldown = 4 SECONDS
	command = "vulcan"
	usage = "vulcan \[long\]"
	hand = "hand_vulcan"
	aim = "any"

/singleton/cyber_script/tech/vulcan/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, null, (length(args_list) && lowertext(args_list[1]) == "long") ? "long" : null)

/singleton/cyber_script/tech/vulcan/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, null, charged ? "long" : null)

/singleton/cyber_script/tech/vulcan/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	if (user.gun_target)
		return "VULCAN is still firing."
	if (mode == "long" && user.deck.heat + heat * 2 > user.deck.max_heat)
		return "The deck is too hot for a long burst."
	if (!user.shot_target(CYBER_GUN_RANGE))
		return "VULCAN: no target within [CYBER_GUN_RANGE] tiles."

/singleton/cyber_script/tech/vulcan/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // очередь рисует себя сама

/singleton/cyber_script/tech/vulcan/use(mob/observer/cyberspace/user, atom/target, mode)
	if (mode == "long")
		user.deck.heat += heat
	user.open_fire(user.shot_target(CYBER_GUN_RANGE), CYBER_GUN_ROUNDS * (mode == "long" ? 2 : 1))

/mob/observer/cyberspace
	/// по кому идёт очередь
	var/datum/gun_target
	var/gun_rounds = 0
	var/gun_hits = 0
	var/image/gun_ring

/mob/observer/cyberspace/proc/open_fire(datum/D, rounds)
	if (!D)
		return
	gun_target = D
	gun_rounds = rounds
	gun_hits = 0
	// блок стволов: кольцо засечек раскручивается вокруг аватара, пока идёт очередь
	gun_ring = image(CYBER_HALO_ICON, src, "halo_in")
	gun_ring.plane = CYBER_PLANE_WEB
	gun_ring.layer = CYBER_LAYER_AVATAR + 0.3
	gun_ring.color = CYBER_GUN_COLOR
	gun_ring.pixel_x = -32
	gun_ring.pixel_y = -32
	gun_ring.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	gun_ring.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	gun_ring.transform = matrix(1.1, 0, 0, 0, 1.1, 0)
	gun_ring.alpha = 0
	var/life = rounds + 8
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (R.client)
			R.client.images += gun_ring
			addtimer(new Callback(R, PROC_REF(drop_fx_image), gun_ring), life)
	var/matrix/M = matrix(0.55, 0, 0, 0, 0.55, 0)
	animate(gun_ring, alpha = 230, transform = turn(M, 60), time = 2)
	for (var/i = 1 to round(rounds / 2))
		animate(transform = turn(M, 60 + i * 110), time = 2)
	animate(alpha = 0, transform = matrix(1.3, 0, 0, 0, 1.3, 0), time = 4)
	sound_to(src, sound('sound/weapons/revolver_spin.ogg', volume = 30, frequency = 1.4))
	addtimer(new Callback(src, PROC_REF(fire_round)), 2)

/mob/observer/cyberspace/proc/fire_round()
	var/datum/D = gun_target
	var/turf/T = shot_turf(D)
	if (!client || leaving || web_suspended || !T || T.z != z || get_dist(src, T) > CYBER_GUN_RANGE + 2 || gun_rounds <= 0)
		cease_fire()
		return
	gun_rounds--
	var/far = max(0, get_dist(src, T) - 4)
	var/hit = prob(88 - far * 6)
	var/turf/goal = hit ? T : (get_step(T, pick(GLOB.alldirs)) || T)
	shot_fx(loc, goal, prob(25) ? "#ffffff" : CYBER_GUN_COLOR, 2, (gun_rounds % 2) ? 7 : -7)
	spark_fx(loc, "#ffffff", 0.6, 5)
	shell_fx()
	set_dir(get_dir(src, T) || dir)
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (gun_rounds % 2 || R == src)
			sound_to(R, sound('sound/weapons/laser3.ogg', volume = R == src ? 16 : 9, frequency = rand(150, 190) / 100))
	// отдача: картинку отбрасывает назад и подбрасывает
	var/kick = get_dir(T, src)
	animate(client, pixel_x = ((kick & EAST) ? 2 : 0) - ((kick & WEST) ? 2 : 0) + rand(-1, 1), pixel_y = ((kick & NORTH) ? 2 : 0) - ((kick & SOUTH) ? 2 : 0) + rand(-1, 1), time = 0)
	animate(pixel_x = 0, pixel_y = 0, time = 1)
	if (hit)
		gun_hits++
		addtimer(new Callback(src, PROC_REF(round_lands), D, T), 2)
	addtimer(new Callback(src, PROC_REF(fire_round)), 1)

/mob/observer/cyberspace/proc/round_lands(datum/D, turf/T)
	if (leaving || QDELETED(src))
		return
	spark_fx(T, CYBER_GUN_COLOR, 0.9)
	if (shot_turf(D))
		shot_hit(D, 1, TRUE, "VULCAN")

/// Стреляная гильза -- обрывок кода.
/mob/observer/cyberspace/proc/shell_fx()
	var/image/P = image(CYBER_ICON, loc, "dust")
	P.plane = CYBER_PLANE_WEB
	P.layer = CYBER_LAYER_FX
	P.color = "#e6bc46"
	P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.client.images += P
		addtimer(new Callback(R, PROC_REF(drop_fx_image), P), 9)
	var/side = pick(-1, 1)
	animate(P, pixel_x = side * rand(8, 14), pixel_y = rand(8, 14), time = 3, easing = QUAD_EASING | EASE_OUT)
	animate(pixel_x = side * rand(16, 24), pixel_y = -14, alpha = 0, time = 5, easing = QUAD_EASING | EASE_IN)

/mob/observer/cyberspace/proc/cease_fire()
	var/datum/D = gun_target
	gun_target = null
	gun_rounds = 0
	gun_ring = null
	if (leaving || QDELETED(src))
		return
	sound_to(src, sound('sound/weapons/smg_empty_alarm.ogg', volume = 18))
	var/turf/T = shot_turf(D)
	if (!T)
		return
	var/datum/cyber_anomaly/A = D
	var/mob/observer/cyberspace/R = D
	if (istype(A))
		A.redraw()
		A.provoke(src)
		cyber_ring(T, A.color, 3, 5)
	else if (istype(R) && gun_hits)
		R.defense_burn(3, 3, "VULCAN")
		console_print("VULCAN: [gun_hits] hit\s on [R.runner_tag()].", CYBER_GUN_COLOR)

/singleton/cyber_script/shiv
	source = {"on "shiv" or release(ANYTHING THAT BITES):
  range 5; bleed(2)
// they hit back now. white flash: move your feet
// caged things bleed twice. you do not have a cage, do you"}

/singleton/cyber_script/tech/vulcan
	source = {"#pragma warden
on "vulcan" or release(ANYTHING THAT BITES):
  spin(6); fire(12); if held until it shakes: fire(24)
// it chews on runners too. their decks do not like the heat"}

#undef CYBER_FIGHT_SEE
#undef CYBER_FIGHT_LOSE
#undef CYBER_FIGHT_STEP
#undef CYBER_FIGHT_WINDUP
#undef CYBER_FIGHT_MEMORY
#undef CYBER_FIGHT_REST
#undef CYBER_SENTRY_WOUNDS
#undef CYBER_NEST_WOUNDS
#undef CYBER_SHIV_RANGE
#undef CYBER_SHIV_DAMAGE
#undef CYBER_GUN_RANGE
#undef CYBER_GUN_ROUNDS
#undef CYBER_GUN_COLOR
