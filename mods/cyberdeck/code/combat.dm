// ---------------------------------------------------------------------------
// БОЙ В СЕТИ.
//  СУЩНОСТИ. Подошёл близко или задел -- сущность бросает добычу и берётся за раннера: такт раз в
//  CYBER_FIGHT_STEP, замах (вспышка и знак над ней, CYBER_FIGHT_WINDUP) и удар. Бьёт только то, что видит: лёд
//  и закрытые шлюзы -- укрытие, за ним она идёт туда, где видела врага последний раз, а потом бросает. Задетая
//  зовёт соседок. У каждого вида своя повадка и своя слабость:
//    ПОЛТЕРГЕЙСТ -- стрелок: пятится и бьёт очередью, потом перезаряжается и стоит столбом;
//    ПИЯВКА      -- щит спереди, его можно разбить; присасывается издали и тогда опускает его;
//    КРИКУН      -- вдох и три фронта крика с тихим местом в каждом; откричался -- выдохся;
//    ЧЕРВЬ       -- бросок по прямой, черта на полу видна заранее; промахнулся в лёд -- оглушён.
//  Сильный удар (CYBER_FIGHT_BREAK) в замах сбивает его. Убитая вздувается и рвётся: рядом достаётся всем, и
//  своим тоже. Из карантина -- не рвётся.
//  VULCAN -- скорострельная очередь инфотехника. Удержал заряд -- очередь вдвое длиннее.
// Нож, щит и прочее оружие раннеров -- duel.dm. Все они берут сущности, гнёзда, охотников и чужих раннеров:
// shot_targets(), shot_hit(). Новая сущность: strike() и, если надо, strike_reach / keep_away / manoeuvre().
// ---------------------------------------------------------------------------
#define CYBER_FIGHT_SEE      4
#define CYBER_FIGHT_LOSE     12
#define CYBER_FIGHT_STEP     5               // тиков на шаг погони
#define CYBER_FIGHT_WINDUP   7
#define CYBER_FIGHT_MEMORY   (15 SECONDS)    // столько помнит обидчика, до которого не дотянуться
#define CYBER_FIGHT_REST     (20 SECONDS)    // отстала -- сама не полезет
#define CYBER_SENTRY_WOUNDS  6               // урона, чтобы срубить охотника
#define CYBER_NEST_WOUNDS    6
#define CYBER_FIGHT_BREAK    5               // урон, который сбивает замах
#define CYBER_FIGHT_PARRY    6               // столько получает тот, чей удар отбили
#define CYBER_BURST_TIME     9
#define CYBER_SHELL_HP       10
#define CYBER_SHELL_DAZE     20
#define CYBER_SHELL_REGROW   (12 SECONDS)
#define CYBER_LATCH_REACH    6
#define CYBER_LATCH_STEP     5
#define CYBER_LATCH_PULSES   8
#define CYBER_LATCH_WOUND    2.5             // рана, от которой отваливается присоска
#define CYBER_SCREAM_FRONTS  3
#define CYBER_SCREAM_GAP     14              // между фронтами
#define CYBER_SCREAM_PACE    3               // тиков на тайл
#define CYBER_SCREAM_HUSH    48              // половина тихого места, градусов
#define CYBER_SCREAM_TIRED   26
#define CYBER_BOLT_COUNT     4
#define CYBER_BOLT_RELOAD    32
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
	/// оглушена: не бьёт, не ходит, панцирь опущен
	var/staggered_until = 0
	/// где видела врага последний раз
	var/turf/last_seen
	/// откуда пришёл удар, который сейчас считают
	var/turf/hit_from
	/// рвётся ли после смерти
	var/bursts = TRUE

/datum/cyber_anomaly/polter
	hp = 18
	max_hp = 18
	strike_reach = 7
	keep_away = 4
	/// сколько выстрелов осталось в очереди
	var/volley = 0
	var/reload_until = 0

/datum/cyber_anomaly/leech
	hp = 24
	max_hp = 24
	strike_reach = CYBER_LATCH_REACH - 1
	strike_gap = 30
	/// куда повёрнут панцирь
	var/guard_dir = SOUTH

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
	/// по каким тайлам пойдёт бросок
	var/list/path

/datum/cyber_anomaly/Destroy()
	foe = null
	last_seen = null
	hit_from = null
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

/datum/cyber_anomaly/proc/provoke(mob/observer/cyberspace/R, called = FALSE)
	if (dead || !istype(R) || !foe_ok(R))
		return
	var/fresh = (foe != R)
	foe = R
	foe_until = world.time + CYBER_FIGHT_MEMORY
	last_seen = get_turf(R)
	if (fresh)
		next_strike = max(next_strike, world.time + 8)
		R.console_error("[name] has noticed you.")
		R.cyber_ring(spot, color, 3, 6)
		sound_to(R, sound(cry, volume = 35))
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		if (!called)
			for (var/datum/cyber_anomaly/A in web.anomalies)
				if (A != src && !A.fighting && !A.signed && !A.dead && A.caged_until <= world.time && A.spot.z == spot.z && get_dist(A.spot, spot) <= CYBER_FIGHT_SEE + 2)
					A.provoke(R, TRUE)
	if (!fighting)
		fighting = TRUE
		addtimer(new Callback(src, PROC_REF(fight)), CYBER_FIGHT_STEP)

/datum/cyber_anomaly/proc/calm_down()
	foe = null
	last_seen = null
	fighting = FALSE
	rest_until = world.time + CYBER_FIGHT_REST

/// Нет ли между тайлами льда или закрытого шлюза.
/singleton/cyber_web/proc/clear_shot(turf/A, turf/B)
	if (!A || !B || A.z != B.z)
		return FALSE
	for (var/turf/T in getline(A, B))
		if (T != A && T != B && (ice_level(T) || gate_shut(T)))
			return FALSE
	return TRUE

/// Тайлы по прямой от from через goal, не дальше reach; лёд на пути -- последний из них.
/singleton/cyber_web/proc/ray(turf/from, turf/goal, reach, pierce = 0)
	. = list()
	var/dx = goal.x - from.x
	var/dy = goal.y - from.y
	var/far = max(abs(dx), abs(dy))
	if (!far)
		return
	for (var/i = 1 to reach)
		var/turf/N = locate(round(from.x + dx / far * i, 1), round(from.y + dy / far * i, 1), from.z)
		if (!N)
			return
		. += N
		if (ice_level(N) && pierce-- <= 0)
			return

/datum/cyber_anomaly/proc/fight()
	if (QDELETED(src) || dead || !spot)
		return
	if (!foe_ok(foe) || world.time > foe_until)
		calm_down()
		return
	addtimer(new Callback(src, PROC_REF(fight)), CYBER_FIGHT_STEP)
	if (caged_until > world.time || winding || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/at = get_turf(foe)
	var/d = get_dist(spot, at)
	if (!web.clear_shot(spot, at))
		// врага не видно: туда, где он был
		if (last_seen && get_dist(spot, last_seen) > 1)
			sidle(web, get_dir(spot, last_seen))
		else
			last_seen = null
			foe_until -= CYBER_FIGHT_STEP * 2    // потеряла след -- остывает втрое быстрее
		return
	last_seen = at
	if (d <= CYBER_FIGHT_SEE)
		foe_until = world.time + CYBER_FIGHT_MEMORY
	if (d <= strike_reach && world.time >= next_strike && !friend_ahead(web, at))
		wind_up()
		return
	manoeuvre(web, d)

/// Стоит ли на линии другая сущность.
/datum/cyber_anomaly/proc/friend_ahead(singleton/cyber_web/web, turf/goal)
	if (strike_reach <= 2)
		return FALSE
	var/list/line = getline(spot, goal)
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A != src && !A.dead && (A.spot in line))
			return TRUE
	return FALSE

/datum/cyber_anomaly/proc/manoeuvre(singleton/cyber_web/web, d)
	if (d < keep_away)
		sidle(web, get_dir(foe, spot))
	else if (d > max(1, keep_away))
		sidle(web, get_dir(spot, foe))
	else if (keep_away && prob(40))              // на своей дистанции не стоит, а ходит кругом
		sidle(web, turn(get_dir(spot, foe), pick(90, -90)))

/// Оглушить. Замах срывается.
/datum/cyber_anomaly/proc/stagger(time)
	if (dead)
		return
	var/was = staggered_until > world.time
	staggered_until = max(staggered_until, world.time + time)
	winding = FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.anomaly_stagger(src, time)
	if (!was)
		redraw()
		addtimer(new Callback(src, PROC_REF(recover)), time + 1)

/datum/cyber_anomaly/proc/recover()
	if (QDELETED(src) || dead)
		return
	if (staggered_until > world.time)
		addtimer(new Callback(src, PROC_REF(recover)), staggered_until - world.time + 1)
		return
	redraw()

/mob/observer/cyberspace/proc/anomaly_stagger(datum/cyber_anomaly/A, time)
	if (!client || leaving || web_suspended || !shown_anomalies[A])
		return
	cyber_ring(A.spot, "#ffffff", 2, 4)
	for (var/i = 1 to 3)
		var/image/P = image(CYBER_ICON, A.spot, "mote")
		P.plane = CYBER_PLANE_WEB
		P.layer = CYBER_LAYER_FX + 0.3
		P.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		P.pixel_x = (i - 2) * 10
		P.pixel_y = 16
		client.images += P
		animate(P, pixel_y = 22, alpha = 60, time = 3, loop = -1)
		animate(pixel_y = 16, alpha = 255, time = 3)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), P), time)

/// Отбил ли раннер удар с тайла from. Парированный получает своё.
/datum/cyber_anomaly/proc/answered(mob/observer/cyberspace/R, turf/from = spot)
	var/answer = R.deflects(from)
	if (answer == "parry")
		R.shot_fx(R.loc, spot, "#ffffff", 2, 0, 2)
		stagger(16)
		hurt(CYBER_FIGHT_PARRY, R)
	return !!answer

/// Шаг в сторону dir_to; упёрлась -- вбок. TRUE, если сдвинулась.
/datum/cyber_anomaly/proc/sidle(singleton/cyber_web/web, dir_to)
	if (!dir_to)
		dir_to = pick(GLOB.cardinal)
	for (var/d in list(dir_to, turn(dir_to, 45), turn(dir_to, -45), turn(dir_to, 90), turn(dir_to, -90)))
		var/turf/N = get_step(spot, d)
		if (web.anomaly_turf_ok(N) && !web.guards[N] && !web.ice_level(N))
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
	if (!winding)                               // сорвали
		return
	winding = FALSE
	if (QDELETED(src) || dead || caged_until > world.time || !foe_ok(foe))
		return
	strike(foe, get_dist(spot, foe) <= strike_reach)

/// Удар. reached -- раннер всё ещё в пределах досягаемости.
/datum/cyber_anomaly/proc/strike(mob/observer/cyberspace/R, reached)
	if (reached && !answered(R))
		R.defense_burn(12, 3, name)


// --- ПОЛТЕРГЕЙСТ ---
/datum/cyber_anomaly/polter/strike(mob/observer/cyberspace/R, reached)
	volley = CYBER_BOLT_COUNT
	fire_bolt()

/datum/cyber_anomaly/polter/proc/fire_bolt()
	if (QDELETED(src) || dead || !spot || caged_until > world.time || staggered_until > world.time || !foe_ok(foe))
		volley = 0
		return
	var/datum/cyber_shot/bolt/B = new
	B.shooter = src
	B.title = name
	B.color = color
	if (get_turf(foe) != spot)
		B.launch(spot, get_turf(foe))
	else
		qdel(B)
	sound_to(foe, cyber_tone('sound/weapons/laser3.ogg', volume = 22, frequency = 0.6))
	if (--volley > 0)
		addtimer(new Callback(src, PROC_REF(fire_bolt)), 5)
		return
	reload_until = world.time + CYBER_BOLT_RELOAD
	next_strike = reload_until + rand(4, 12)
	sound_to(foe, cyber_tone('sound/weapons/smg_empty_alarm.ogg', volume = 25, frequency = 0.7))
	redraw()
	addtimer(new Callback(src, PROC_REF(redraw)), CYBER_BOLT_RELOAD + 1)

/datum/cyber_anomaly/polter/manoeuvre(singleton/cyber_web/web, d)
	if (reload_until > world.time)
		return
	if (d < keep_away && prob(40))               // пятится медленнее, чем бежит раннер
		return
	return ..()

/datum/cyber_shot/bolt
	pace = 2
	left = 9
	size = 0.9
	var/datum/cyber_anomaly/shooter
	/// кто отбил
	var/mob/observer/cyberspace/owner
	var/title

/datum/cyber_shot/bolt/Destroy()
	shooter = null
	owner = null
	return ..()

/datum/cyber_shot/bolt/hit_wall(turf/T)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (T && R.z == T.z && get_dist(R, T) <= 9)
			R.ice_shards(T, 3, 12)
	return ..()

/datum/cyber_shot/bolt/enter(turf/T, turf/old)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (owner)
		for (var/datum/cyber_anomaly/A in web.anomalies)
			if (A.spot == T && !A.dead)
				A.hurt(CYBER_FIGHT_PARRY / A.armor, owner)
				qdel(src)
				return TRUE
		return FALSE
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.loc != T || R.leaving || !R.deck || R.web_suspended || length(R.loading_fx))
			continue
		var/answer = R.deflects(old)
		if (answer == "parry" && !QDELETED(shooter) && shooter.spot && shooter.spot != T)
			owner = R
			fx = T.x
			fy = T.y
			aim_at(shooter.spot)
			left = 12
			pace = 1
			animate(body, color = "#ffffff", time = 1, flags = ANIMATION_PARALLEL)
			return FALSE
		if (!answer)
			R.spark_fx(T, color, 1.3)
			var/turf/N = get_step(R, get_dir(old, T))
			if (N && web.can_enter(N) && !web.ice_level(N))
				R.shoved(N)
				R.refresh_view(TRUE)
			sound_to(R, sound('sound/effects/bamf.ogg', volume = 25))
			R.defense_burn(7, 1, title)
		qdel(src)
		return TRUE
	return FALSE


// --- ПИЯВКА ---
// Щит спереди держит почти всё, но сам изнашивается: разбили -- она оглушена и голая, пока не вырастит новый, а растит
// она его из батареи отсека. Издали присасывается: греет деку, лечится и тянет к себе, зато щит в это время опущен.
// Рвут присоску лёд между вами, расстояние или рана. Вплотную бьёт щитом и отбрасывает.
/datum/cyber_anomaly/leech
	/// сколько ещё выдержит щит; 0 -- разбит
	var/shell = CYBER_SHELL_HP
	/// к кому присосалась
	var/mob/observer/cyberspace/latched
	var/pulses = 0

/datum/cyber_anomaly/leech/Destroy()
	latched = null
	return ..()

/datum/cyber_anomaly/leech/strike(mob/observer/cyberspace/R, reached)
	if (!reached || answered(R))
		return
	if (get_dist(spot, R) <= 1)
		bash(R)
		return
	latched = R
	pulses = CYBER_LATCH_PULSES
	next_strike = world.time + CYBER_LATCH_PULSES * CYBER_LATCH_STEP + 30
	redraw()
	sound_to(R, sound('sound/hallucinations/growl1.ogg', volume = 35))
	drain()

/// Удар щитом: отбрасывает на два тайла, об лёд -- больнее.
/datum/cyber_anomaly/leech/proc/bash(mob/observer/cyberspace/R)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/push = get_dir(spot, R) || guard_dir
	var/slammed = FALSE
	for (var/i = 1 to 2)
		var/turf/N = get_step(R, push)
		if (!N || web.ice_level(N) || !web.can_enter(N))
			slammed = TRUE
			break
		R.shoved(N)
	R.refresh_view(TRUE)
	R.spark_fx(get_turf(R), color, 2)
	R.cyber_shake(4, 4)
	sound_to(R, sound('sound/effects/bamf.ogg', volume = 35))
	R.stun_to(world.time + (slammed ? 9 : 3))
	R.defense_burn(slammed ? 16 : 9, slammed ? 4 : 1, name)

/datum/cyber_anomaly/leech/proc/let_loose()
	if (!latched)
		return
	latched = null
	pulses = 0
	next_strike = max(next_strike, world.time + 20)
	redraw()

/datum/cyber_anomaly/leech/proc/drain()
	if (QDELETED(src) || dead || !latched)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/R = latched
	if (!spot || pulses <= 0 || caged_until > world.time || staggered_until > world.time || !foe_ok(R) || !R.deck || get_dist(spot, R) > CYBER_LATCH_REACH || !web.clear_shot(spot, get_turf(R)))
		let_loose()
		return
	pulses--
	for (var/side in list(-3, 3))
		R.shot_fx(get_turf(R), spot, color, CYBER_LATCH_STEP - 1, side, 2)
	sound_to(R, cyber_tone('sound/effects/sparks2.ogg', volume = 18, frequency = 0.6))
	hp = min(max_hp * 1.5, hp + 1)
	if (get_dist(spot, R) > 2 && pulses % 2)
		var/turf/N = get_step(R, get_dir(R, spot))
		if (N && web.can_enter(N) && !web.ice_level(N))
			R.shoved(N)
			R.refresh_view(TRUE)
	addtimer(new Callback(src, PROC_REF(drain)), CYBER_LATCH_STEP)
	R.deck.add_heat(4)
	if (R.deck.heat >= R.deck.max_heat || !pulses)      // последний глоток -- самый злой
		R.defense_burn(4, 2, name)

/datum/cyber_anomaly/leech/hurt(amount, mob/observer/cyberspace/source)
	var/before = hp
	. = ..()
	if (!dead && latched && before - hp >= CYBER_LATCH_WOUND)
		let_loose()
		stagger(12)

/datum/cyber_anomaly/leech/stagger(time)
	let_loose()
	return ..()

/// Щит поворачивается за врагом, но не поспевает за тем, кто бежит кругом.
/datum/cyber_anomaly/leech/manoeuvre(singleton/cyber_web/web, d)
	if (latched)
		return
	. = ..()
	var/want = get_dir(spot, foe)
	if (!want || want == guard_dir || prob(45))
		return
	var/off = (dir2angle(want) - dir2angle(guard_dir) + 360) % 360
	guard_dir = turn(guard_dir, off <= 180 ? -45 : 45)
	redraw()

/// Приходится ли удар с тайла from в панцирь.
/datum/cyber_anomaly/proc/guarded(turf/from)
	return FALSE

/datum/cyber_anomaly/leech/guarded(turf/from)
	if (!from || from == spot || !fighting || shell <= 0 || latched || staggered_until > world.time || caged_until > world.time)
		return FALSE
	var/d = get_dir(spot, from)
	return d == guard_dir || d == turn(guard_dir, 45) || d == turn(guard_dir, -45)

/// Удар в щит высекает искры и точит его.
/datum/cyber_anomaly/leech/soften(amount)
	. = ..()
	if (!guarded(hit_from))
		return
	shell -= amount
	var/broken = shell <= 0
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z != spot.z || get_dist(R, spot) > 9)
			continue
		R.ice_shards(get_step(spot, guard_dir) || spot, broken ? 12 : 3, broken ? 34 : 14, "#c8f2bd")
		sound_to(R, cyber_tone(broken ? 'sound/effects/Glassbr3.ogg' : 'sound/effects/Glasshit.ogg', volume = 35, frequency = 0.7))
	if (!broken)
		return
	shell = 0
	stagger(CYBER_SHELL_DAZE)
	addtimer(new Callback(src, PROC_REF(regrow)), CYBER_SHELL_REGROW)

/// Новый щит стоит заряда: нет тока в отсеке -- нет и щита.
/datum/cyber_anomaly/leech/proc/regrow()
	if (QDELETED(src) || dead || !spot)
		return
	var/area/A = spot.loc
	var/obj/machinery/power/apc/P = A.apc
	var/obj/item/cell/cell = P?.get_cell()
	if (!cell || !P.operating || cell.charge < cell.maxcharge * 0.05 || latched || caged_until > world.time)
		addtimer(new Callback(src, PROC_REF(regrow)), 3 SECONDS)
		return
	cell.use(cell.maxcharge * 0.05)
	cyber_malfunction_fx(P, color)
	shell = CYBER_SHELL_HP
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, color, 3, 5)
	redraw()

/// Щит лицом туда, откуда она ждёт удара; повёрнутый от нас виден с изнанки.
/proc/cyber_shell_image(direction)
	var/image/I = image(CYBER_ICON, icon_state = "shell_[direction]")
	I.layer = CYBER_LAYER_FX + ((direction & NORTH) ? -0.25 : 0.05)
	I.plane = CYBER_PLANE_WEB
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
	I.transform = matrix(1.3, 0, 0, 0, 1.3, 0)
	I.pixel_x = ((direction & EAST) ? 20 : 0) - ((direction & WEST) ? 20 : 0)
	I.pixel_y = ((direction & NORTH) ? 16 : 0) - ((direction & SOUTH) ? 14 : 0)
	return I


// --- КРИКУН ---
// Вдох: подтягивает всех, кто рядом. Потом три фронта крика подряд: идут от него тайл за тайлом,
// и в каждом есть тихое место. Оно каждый раз съезжает в одну сторону. Лёд укрывает, но фронт его точит.
// Откричался -- выдохся: стоит и молчит.
/datum/cyber_anomaly/screamer
	/// сколько фронтов осталось
	var/fronts = 0
	/// куда смотрит тихое место, в градусах, и куда оно съезжает
	var/hush = 0
	var/hush_turn = 1

/datum/cyber_anomaly/screamer/wind_up()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners)
		if (!foe_ok(V) || V.network_friend() || get_dist(spot, V) > strike_reach || get_dist(spot, V) <= 2 || !web.clear_shot(spot, get_turf(V)))
			continue
		V.data_stream_fx(spot, color, 4)
		var/turf/N = get_step(V, get_dir(V, spot))
		if (N && web.can_enter(N) && !web.ice_level(N))
			V.shoved(N)
			V.refresh_view(TRUE)

/datum/cyber_anomaly/screamer/stagger(time)
	fronts = 0
	return ..()

/datum/cyber_anomaly/screamer/manoeuvre(singleton/cyber_web/web, d)
	if (!fronts)
		return ..()

/datum/cyber_anomaly/screamer/strike(mob/observer/cyberspace/R, reached)
	fronts = CYBER_SCREAM_FRONTS
	next_strike = world.time + CYBER_SCREAM_GAP * CYBER_SCREAM_FRONTS + CYBER_SCREAM_TIRED + 20
	hush_turn = pick(1, -1)
	var/turf/T = get_turf(R)
	hush = (T == spot ? rand(0, 359) : arctan(T.x - spot.x, T.y - spot.y)) + hush_turn * 50
	scream()

/datum/cyber_anomaly/screamer/proc/scream()
	if (QDELETED(src) || dead || !spot || !fronts)
		return
	if (caged_until > world.time)
		fronts = 0
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == spot.z && get_dist(V, spot) <= 12)
			sound_to(V, cyber_tone(cry, volume = 45, frequency = 1.3 - fronts * 0.15))
			V.cyber_shake(1, 3)
	front(spot, 1, hush, list())
	hush += hush_turn * 50
	addtimer(new Callback(src, PROC_REF(next_scream)), CYBER_SCREAM_GAP)

/datum/cyber_anomaly/screamer/proc/next_scream()
	if (QDELETED(src) || dead || !fronts)
		return
	if (--fronts)
		scream()
	else
		stagger(CYBER_SCREAM_TIRED)

/// Фронт на расстоянии r от места from. struck -- кого этот фронт уже задел.
/datum/cyber_anomaly/screamer/proc/front(turf/from, r, quiet, list/struck)
	if (QDELETED(src) || dead || r > strike_reach + 1)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/loud = list()                       // тайл -> угол
	for (var/turf/T in range(r, from))
		if (get_dist(from, T) != r || !web.clear_shot(from, T))
			continue
		var/angle = arctan(T.x - from.x, T.y - from.y)
		var/off = abs((round(angle - quiet) % 360 + 540) % 360 - 180)
		if (off <= CYBER_SCREAM_HUSH)
			continue
		if (web.ice_level(T))
			if (web.ice_level(T) == 1)
				var/broken = web.ice_hit(T)
				for (var/mob/observer/cyberspace/V in web.runners)
					if (V.z != T.z || get_dist(V, T) > 9)
						continue
					V.ice_shards(T, 2, 12)
					if (broken)
						V.ice_shatter_fx(T)
						V.refresh_view(TRUE)
			continue
		if (!web.gate_shut(T))
			loud[T] = angle
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		V.scream_fx(loud, color)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())
		if (isnull(loud[V.loc]) || (V in struck) || !foe_ok(V) || V.network_friend())
			continue
		struck += V
		if (answered(V, from))
			if (QDELETED(src) || dead)
				return
			continue
		V.stun_to(world.time + 4)
		V.lens_kick(2, 8)
		V.command_flash()
		var/turf/N = get_step(V, get_dir(from, V))
		if (N && web.can_enter(N) && !web.ice_level(N))
			V.shoved(N)
			V.refresh_view(TRUE)
		V.defense_burn(9, 2, name)
	addtimer(new Callback(src, PROC_REF(front), from, r + 1, quiet, struck), CYBER_SCREAM_PACE)

/mob/observer/cyberspace/proc/scream_fx(list/loud, col)
	if (!client || leaving || web_suspended)
		return
	for (var/turf/T in loud)
		if (T.z != z || get_dist(src, T) > max(view_hx, view_hy))
			continue
		var/image/I = image(CYBER_ICON, T, "scream")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX + 0.1
		I.color = col
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.appearance_flags = PIXEL_SCALE
		var/angle = loud[T]
		I.transform = matrix().Turn(-angle)
		client.images += I
		animate(I, pixel_x = round(cos(angle) * 24), pixel_y = round(sin(angle) * 24), alpha = 0, time = CYBER_SCREAM_PACE + 2)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), CYBER_SCREAM_PACE + 3)


// --- ЧЕРВЬ ---
/datum/cyber_anomaly/worm/wind_up()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	path = web.ray(spot, get_turf(foe), strike_reach + 1)
	if (!length(path))                           // враг стоит прямо на ней
		path = list(spot)
	foe.line_warning(path, color, CYBER_FIGHT_WINDUP)
	return ..()

/// Идёт по черте, которую показал: ушёл с неё -- промах.
/datum/cyber_anomaly/worm/strike(mob/observer/cyberspace/R, reached)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/start = spot
	var/turf/at = spot
	var/crashed = FALSE
	var/list/caught = list()
	for (var/turf/N in path)
		if (web.ice_level(N) || web.gate_shut(N))
			crashed = TRUE
			break
		if (N != spot && (!web.anomaly_turf_ok(N) || web.guards[N]))
			break
		at = N
		for (var/mob/observer/cyberspace/V in web.runners)
			if (V.loc == N && foe_ok(V))
				caught += V
		if (length(caught))
			break
	path = null
	if (at != start)
		hop_to(web, at, 2)
		R.shot_fx(start, at, color, 5)
	sound_to(R, sound(cry, volume = 40))
	for (var/mob/observer/cyberspace/V in caught)
		if (answered(V, start))
			if (!dead)
				stagger(16)
			return
		V.stun_to(world.time + 5)
		V.defense_burn(18, 5, name)
	if (crashed && !length(caught))
		for (var/mob/observer/cyberspace/V in web.runners)
			if (V.z == at.z && get_dist(V, at) <= 9)
				V.ice_shards(at, 10, 26)
				V.cyber_shake(2, 3)
		stagger(28)


/// Пока дерётся, ни бродить, ни охотиться некогда. Раннер подошёл вплотную -- бросается сама.
/datum/cyber_anomaly/prowl(singleton/cyber_web/web)
	if (fighting)
		return
	if (world.time >= rest_until)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (foe_ok(R) && get_dist(spot, R) <= CYBER_FIGHT_SEE && web.clear_shot(spot, get_turf(R)) && prob(ion_born ? 80 : 45))
				provoke(R)
				return
	return ..()

/// Сколько от удара пройдёт: панцирь, броня (оглушённую она не держит).
/datum/cyber_anomaly/proc/soften(amount)
	if (guarded(hit_from))
		amount *= 0.2
	return max(0.4, staggered_until > world.time ? amount : amount * armor)

/datum/cyber_anomaly/hurt(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	amount = soften(amount)
	. = ..(amount, source)
	if (!dead)
		if (winding && amount >= CYBER_FIGHT_BREAK)
			stagger(12)
		provoke(source)
	else if (bursts && !generation && caged_until <= world.time)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		web.swell(spot, color, name)

/// Попадание из очереди: без колец и перерисовки, они бы легли поверх друг друга.
/datum/cyber_anomaly/proc/graze(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	var/real = soften(amount) * (caged_until > world.time ? 2 : 1)
	if (hp - real <= 0)
		hurt(amount, source)
		return
	hp -= real

/// Останки вздуваются и рвутся.
/singleton/cyber_web/proc/swell(turf/T, col, title)
	var/list/around = list()
	for (var/turf/N in range(1, T))
		around += N
	for (var/mob/observer/cyberspace/R in runners + watchers)
		R.tile_warning(around, col, CYBER_BURST_TIME)
	addtimer(new Callback(src, PROC_REF(burst), T, col, title), CYBER_BURST_TIME)

/singleton/cyber_web/proc/burst(turf/T, col, title)
	for (var/mob/observer/cyberspace/R in runners + watchers)
		if (R.z != T.z || get_dist(R, T) > 12)
			continue
		R.cyber_ring(T, col, 4, 4)
		R.ice_shards(T, 12, 44, col)
		sound_to(R, cyber_tone('sound/effects/bamf.ogg', volume = 30, frequency = 0.8))
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		if (!A.dead && A.spot && A.spot.z == T.z && get_dist(A.spot, T) <= 1)
			A.hurt(7 / A.armor)
	for (var/mob/observer/cyberspace/R in runners.Copy())
		if (R.z == T.z && get_dist(R, T) <= 1 && !R.web_suspended && !length(R.loading_fx) && !R.deflects(T))
			R.defense_burn(12, 3, "[title] REMAINS", 0)

/// Свой вид у оглушённой, перезаряжающейся и у панциря.
/mob/observer/cyberspace/anomaly_image(datum/cyber_anomaly/A)
	var/image/I = ..()
	. = I
	if (A.caged_until > world.time)
		return
	var/datum/cyber_anomaly/polter/P = A
	if (A.staggered_until > world.time || (istype(P) && P.reload_until > world.time))
		animate(I, transform = matrix(1.3, 0, 0, 0, 1, -4), alpha = 130, time = 2)
		return
	var/datum/cyber_anomaly/leech/L = A
	if (istype(L) && L.fighting && L.shell > 0 && !L.latched)
		I.overlays += cyber_shell_image(L.guard_dir)

/// Полтергейст под огнём перескакивает.
/datum/cyber_anomaly/polter/provoke(mob/observer/cyberspace/R, called = FALSE)
	. = ..()
	if (dead || caged_until > world.time || reload_until > world.time || staggered_until > world.time || !prob(20))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/N = pick(orange(3, spot))
	if (!web.anomaly_turf_ok(N) || web.guards[N] || web.ice_level(N))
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
		if (R != src && !(sysop_rights() && R.sysop_rights()))
			all += R
	for (var/datum/D in all.Copy())
		var/datum/cyber_anomaly/A = D
		if (istype(A) && A.signed && sysop_rights())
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

/// Попадание. quiet -- пуля из очереди, последнюю бьём громко. from -- откуда прилетело: для щитов.
/mob/observer/cyberspace/proc/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	if (deck)
		amount *= deck.shot_mult()
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		A.hit_from = from
		if (A.guarded(from))
			spark_fx(A.spot, "#ffffff", 0.8, 10)
			sound_to(src, sound('sound/effects/Glasshit.ogg', volume = 20))
		if (quiet)
			A.graze(amount, src)
		else
			A.hurt(amount, src)
		A.hit_from = null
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
	var/answer = R.deflects(from, quiet)
	if (answer)
		if (answer == "parry")
			R.parry_with?.returned(R, src)
			defense_burn(max(6, amount * 3), 1, "[weapon], RETURNED", 0)
		return
	// живого раннера держит лёд, поэтому бьём вдвое сильнее; у ИИ и энграмм льда нет
	var/live = istype(R.body)
	var/mob/living/carbon/human/H = live ? R.body : null
	var/shielded = H && !H.body_ice_open()
	if (!quiet)
		R.defense_burn(amount * (live ? 6 : 3), live ? 3 : 1, weapon)
		if (shielded && H.body_ice_open())
			deck?.ice_broken(H, src)
		return
	var/burn = amount * (live ? 6 : istype(R, /mob/observer/cyberspace/ai) ? 1.5 : 3)
	if (!R.ice_soak(burn, weapon, TRUE))
		R.deck.heat = min(R.deck.max_heat - 1, R.deck.heat + burn)
		R.cyber_shake(2, 2)
	else if (shielded && H.body_ice_open())
		deck?.ice_broken(H, src)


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
// VULCAN
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/vulcan
	name = "VULCAN"
	desc = "Sysop only. Six rotating threads empty themselves into one target: a dozen rounds a burst, nine tiles of reach. Hold it until it shakes and the burst runs twice as long."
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
	if (mode == "long" && !user.deck.can_take(heat * 2))
		return "The deck is too hot for a long burst."
	if (!user.shot_target(CYBER_GUN_RANGE))
		return "VULCAN: no target within [CYBER_GUN_RANGE] tiles."

/singleton/cyber_script/tech/vulcan/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // очередь рисует себя сама

/singleton/cyber_script/tech/vulcan/use(mob/observer/cyberspace/user, atom/target, mode)
	if (mode == "long")
		user.deck.add_heat(heat)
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
	sound_to(src, cyber_tone('sound/weapons/revolver_spin.ogg', volume = 30, frequency = 1.4))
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
			sound_to(R, cyber_tone('sound/weapons/laser3.ogg', volume = R == src ? 16 : 9, frequency = rand(150, 190) / 100))
	// отдача: картинку отбрасывает назад и подбрасывает
	var/kick = get_dir(T, src)
	animate(client, pixel_x = ((kick & EAST) ? 2 : 0) - ((kick & WEST) ? 2 : 0) + rand(-1, 1), pixel_y = ((kick & NORTH) ? 2 : 0) - ((kick & SOUTH) ? 2 : 0) + rand(-1, 1), time = 0)
	animate(pixel_x = 0, pixel_y = 0, time = 1)
	if (!web.clear_shot(loc, T))
		hit = FALSE                              // лёд ловит пули
	if (hit)
		gun_hits++
		addtimer(new Callback(src, PROC_REF(round_lands), D, T), 2)
	addtimer(new Callback(src, PROC_REF(fire_round)), 1)

/mob/observer/cyberspace/proc/round_lands(datum/D, turf/T)
	if (leaving || QDELETED(src))
		return
	spark_fx(T, CYBER_GUN_COLOR, 0.9)
	if (shot_turf(D))
		shot_hit(D, 1, TRUE, "VULCAN", loc)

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
#undef CYBER_FIGHT_BREAK
#undef CYBER_FIGHT_PARRY
#undef CYBER_BURST_TIME
#undef CYBER_SHELL_HP
#undef CYBER_SHELL_DAZE
#undef CYBER_SHELL_REGROW
#undef CYBER_LATCH_REACH
#undef CYBER_LATCH_STEP
#undef CYBER_LATCH_PULSES
#undef CYBER_LATCH_WOUND
#undef CYBER_SCREAM_FRONTS
#undef CYBER_SCREAM_GAP
#undef CYBER_SCREAM_PACE
#undef CYBER_SCREAM_HUSH
#undef CYBER_SCREAM_TIRED
#undef CYBER_BOLT_COUNT
#undef CYBER_BOLT_RELOAD
#undef CYBER_GUN_RANGE
#undef CYBER_GUN_ROUNDS
#undef CYBER_GUN_COLOR
