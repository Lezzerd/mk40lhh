// ---------------------------------------------------------------------------
// КИБЕРДЕКА: бой, ядра, код и ботнет, двери Сети, прослушка, протоколы, чипсет.
// Порядок разделов важен: поздние дополняют процедуры ранних через ..()
//
//   «combat»            бой с сущностями: повадки и удары
//   «duel»              оружие и защита раннера: SHIV, PARRY, AEGIS, HOOK, LANCE; летящие снаряды
//   «core_room»         ключ от ядер, убранство крепостей, блэкаут отдела
//   «payloads»          код -- расходники деки и их сборка ботнетом
//   «botnet_ctl»        программа NTOS "botctl": ботнет и сборка кода
//   «botnet_hands»      бот без Сети: через датаджек и с флешки
//   «gates»             MUTEX -- сетевые двери над шлюзами, KEYGEN, коды отделов и вкладка Signatures в deckware
//   «listen»            прослушка магистралей: эфир отдела на тайле линии
//   «protocols»         протоколы: сильный одноразовый код для взломанных устройств
//   «chipset»           чипсет в голове, чипы навыков, образы из ядер и программа "chipburn"
//   «backdoor_flesh»    бэкдор в чужом протезе; ключ .KEY -- передача бэкдора другой деке
// ---------------------------------------------------------------------------


// ===========================================================================
// РАЗДЕЛ «combat»
// ===========================================================================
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
//  Пулемёт инфотехника -- «vulcan».
// Нож, щит и прочее оружие раннеров -- «duel». Все они берут сущности, гнёзда, охотников и чужих раннеров:
// shot_targets(), shot_hit(). Новая сущность: strike() и, если надо, strike_reach / keep_away / manoeuvre().
// ---------------------------------------------------------------------------
#define CYBER_FIGHT_SEE      4
#define CYBER_FIGHT_LOSE     12
#define CYBER_FIGHT_STEP     5               // тиков на шаг погони
#define CYBER_FIGHT_WINDUP   7
#define CYBER_FIGHT_MEMORY   (15 SECONDS)    // столько помнит обидчика, до которого не дотянуться
#define CYBER_FIGHT_REST     (20 SECONDS)    // отстала -- сама не полезет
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
			R.shove_to(get_step(R, get_dir(old, T)))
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
		R.shove_to(get_step(R, get_dir(R, spot)))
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
		V.shove_to(get_step(V, get_dir(V, spot)))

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
		V.shove_to(get_step(V, get_dir(from, V)))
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
		if (S.take(amount))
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


#undef CYBER_FIGHT_SEE
#undef CYBER_FIGHT_LOSE
#undef CYBER_FIGHT_STEP
#undef CYBER_FIGHT_WINDUP
#undef CYBER_FIGHT_MEMORY
#undef CYBER_FIGHT_REST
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


// ===========================================================================
// РАЗДЕЛ «duel»
// ===========================================================================
// ---------------------------------------------------------------------------
// ОРУЖИЕ И ЗАЩИТА РАННЕРА. Всё, что здесь летит, летит по-настоящему: тайл за тайлом, и от него можно уйти,
// спрятаться за льдом или отбить его назад.
//
//  SHIV   -- нож на нитке, один. Брошен -- летит и втыкается в первое, во что попал. Ещё раз скрипт (куда
//            угодно) -- нож идёт обратно к хозяину и режет всё по дороге; из раны выходит с мясом и дёргает
//            раненого за собой. От льда отскакивает до CYBER_BLADE_BOUNCES раз и с каждым разом острее.
//            Поймал после удачного броска и сразу бросил снова -- серия: быстрее и больнее, до CYBER_BLADE_STREAK.
//  PARRY  -- короткий миг, в который чужой удар уходит обратно в того, кто бил.
//  AEGIS  -- щит: закрывает от ударов с одной стороны, пока держишь, и всё это время греет деку.
//  HOOK   -- подтянуть цель к себе или себя к пустому тайлу.
//  LANCE  -- луч с замахом: насквозь по прямой до первого льда, а лёд -- трескается.
// PARRY и AEGIS отбивают всё, что спрашивает deflects(): удары сущностей, их выстрелы, стражей, оружие раннеров.
// ---------------------------------------------------------------------------
#define CYBER_BLADE_REACH    7
#define CYBER_BLADE_BOUNCES  2
#define CYBER_BLADE_STREAK   3
#define CYBER_BLADE_CATCH    12              // столько после поимки серия ещё жива
#define CYBER_BLADE_DAMAGE   3
#define CYBER_BLADE_COLOR    "#8fe8ff"
#define CYBER_PARRY_TIME     7
#define CYBER_AEGIS_HEAT     2.2             // за CYBER_TICK; дека за это время остывает на 1
#define CYBER_AEGIS_BLOCK    7               // жар за каждый принятый на щит удар
#define CYBER_AEGIS_COLOR    "#6cd8b8"
#define CYBER_HOOK_REACH     6
#define CYBER_LANCE_REACH    9
#define CYBER_LANCE_WINDUP   9
#define CYBER_LANCE_DAMAGE   9

/singleton/cyber_script
	/// брошенный скрипт не летит глифом: его cast() рисует полёт сам
	var/direct = FALSE
	/// после броска остаётся в ладони
	var/stays = FALSE


// ---------------------------------------------------------------------------
// То, что летит
// ---------------------------------------------------------------------------
/datum/cyber_shot
	var/turf/spot
	/// точное место, в тайлах
	var/fx
	var/fy
	var/vx = 0
	var/vy = 0
	/// сколько тайлов ещё пролетит
	var/left = 8
	/// тиков на тайл
	var/pace = 1
	var/power = 1
	var/color = "#ffffff"
	var/icon_from = CYBER_CORE_ICON
	var/state = "shot"
	var/size = 1
	var/spin = 0
	var/turned = 0
	var/image/body

/datum/cyber_shot/Destroy()
	if (body)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
			R.drop_fx_image(body)
	body = null
	spot = null
	return ..()

/// Нацелить: по большей оси шаг ровно в тайл.
/datum/cyber_shot/proc/aim_at(turf/goal)
	var/dx = goal.x - fx
	var/dy = goal.y - fy
	var/far = max(abs(dx), abs(dy))
	if (far < 0.5)
		return FALSE
	vx = dx / far
	vy = dy / far
	return TRUE

/datum/cyber_shot/proc/launch(turf/from, turf/goal)
	spot = from
	fx = from.x
	fy = from.y
	if (!aim_at(goal))
		qdel(src)
		return FALSE
	show_body()
	addtimer(new Callback(src, PROC_REF(fly)), pace)
	return TRUE

/datum/cyber_shot/proc/show_body()
	body = image(icon_from, spot, state)
	body.plane = CYBER_PLANE_WEB
	body.layer = CYBER_LAYER_FX + 0.3
	body.color = color
	body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	body.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	pose(0)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.client && !R.web_suspended && !R.leaving && R.z == spot.z)
			R.client.images += body

/// Повернуть картинку носом вперёд (или закрутить).
/datum/cyber_shot/proc/pose(time)
	var/matrix/M = matrix()
	M.Scale(size, size)
	if (spin)
		turned += spin
		M.Turn(turned)
	else
		M.Turn(-arctan(vx, vy))
	if (time)
		animate(body, transform = M, time = time, flags = ANIMATION_PARALLEL)
	else
		body.transform = M

/// Переставить на тайл N, доехав туда за time.
/datum/cyber_shot/proc/slide(turf/N, time = pace)
	var/dx = (spot.x - N.x) * 32
	var/dy = (spot.y - N.y) * 32
	spot = N
	if (!body)
		return
	body.loc = N
	body.pixel_x = dx
	body.pixel_y = dy
	animate(body, pixel_x = 0, pixel_y = 0, time = time)
	pose(time)

/datum/cyber_shot/proc/blocked(turf/T)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return !T || web.ice_level(T) || web.gate_shut(T)

/datum/cyber_shot/proc/fly()
	if (QDELETED(src) || !spot)
		return
	if (left <= 0)
		spent()
		return
	left--
	var/turf/N = locate(round(fx + vx, 1), round(fy + vy, 1), spot.z)
	if (blocked(N))
		if (hit_wall(N))
			addtimer(new Callback(src, PROC_REF(fly)), pace)
		return
	fx += vx
	fy += vy
	var/turf/old = spot
	slide(N)
	if (!enter(N, old) && !QDELETED(src))
		addtimer(new Callback(src, PROC_REF(fly)), pace)

/// Отразить скорость от преграды: по той оси, которая в неё упёрлась.
/datum/cyber_shot/proc/bounce()
	var/turf/A = locate(round(fx + vx, 1), round(fy, 1), spot.z)
	var/turf/B = locate(round(fx, 1), round(fy + vy, 1), spot.z)
	var/flat = abs(vx) > 0.4 && blocked(A)
	var/tall = abs(vy) > 0.4 && blocked(B)
	if (flat || !tall)
		vx = -vx
	if (tall || !flat)
		vy = -vy

/// Упёрлось в лёд. TRUE -- летит дальше.
/datum/cyber_shot/proc/hit_wall(turf/T)
	spent()
	return FALSE

/// Влетело на тайл. TRUE -- остановилось.
/datum/cyber_shot/proc/enter(turf/T, turf/old)
	return FALSE

/datum/cyber_shot/proc/spent()
	qdel(src)


// ---------------------------------------------------------------------------
// Отбить
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/parry_until = 0
	var/singleton/cyber_script/parry/parry_with
	/// куда смотрит щит; 0 -- опущен
	var/aegis_dir = 0
	var/singleton/cyber_script/aegis/aegis_with
	var/image/aegis_image

/// Удар идёт с тайла from. null -- прошёл, "parry" -- ушёл обратно, "aegis" -- остался на щите. light -- пуля.
/mob/observer/cyberspace/proc/deflects(turf/from, light = FALSE)
	if (leaving || !deck)
		return null
	if (parry_until > world.time)
		parry_until = 0
		cooldowns["[parry_with.type]"] = world.time     // отбил -- можно снова
		deck.heat = max(0, deck.heat - 8)
		for (var/mob/observer/cyberspace/R in onlookers(loc))
			R.cyber_ring(loc, "#ffffff", 3, 4)
			R.spark_fx(loc, "#ffffff", 1.6, 4)
		cyber_shake(3, 3)
		sound_to(src, cyber_tone('sound/weapons/blade1.ogg', volume = 45, frequency = 1.4))
		return "parry"
	if (aegis_dir && from && from != loc)
		var/turned = get_dir(src, from)
		if (turned == aegis_dir || turned == turn(aegis_dir, 45) || turned == turn(aegis_dir, -45))
			deck.add_heat((light ? 1 : CYBER_AEGIS_BLOCK))
			for (var/mob/observer/cyberspace/R in onlookers(loc))
				R.spark_fx(get_step(src, aegis_dir) || loc, CYBER_AEGIS_COLOR, 1.4, 8)
			sound_to(src, cyber_tone('sound/effects/Glasshit.ogg', volume = 35, frequency = 0.8))
			if (!deck.can_take(1))
				lower_aegis("AEGIS shatters.")
			return "aegis"
	return neighbour_shield(from, light)

/// Чужой широкий щит вплотную закрывает и этого раннера.
/mob/observer/cyberspace/proc/neighbour_shield(turf/from, light)
	if (!from || from == loc)
		return null
	var/way = get_dir(src, from)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || !R.aegis_dir || !R.aegis_with?.wide || !R.deck || R.leaving || R.z != z || get_dist(src, R) > 1)
			continue
		if (way != R.aegis_dir && way != turn(R.aegis_dir, 45) && way != turn(R.aegis_dir, -45))
			continue
		R.deck.add_heat(light ? 1 : CYBER_AEGIS_BLOCK * 2)
		for (var/mob/observer/cyberspace/O in onlookers(loc))
			O.spark_fx(get_step(src, R.aegis_dir) || loc, R.aegis_with.hand_color, 1.4, 8)
		if (!R.deck.can_take(1))
			R.lower_aegis("[R.aegis_with.name] shatters.")
		return "aegis"
	return null

/singleton/cyber_script/parry
	name = "PARRY"
	desc = "For a fraction of a second, whatever hits you hits the one who sent it. Time it right and it is ready again at once. Time it wrong and you stand there with your arm up."
	heat = 6
	cooldown = 3 SECONDS
	command = "parry"
	usage = "parry"
	hand = "hand_sever"
	hand_color = "#ffffff"
	aim = "any"
	direct = TRUE
	stays = TRUE
	source = {"on "parry" or release(ANYWHERE):
  open(me); wait(0.7); close(me)
  if hit while open: return(hit, sender)
// white flash, count one, then"}

/// Отбил удар живого раннера foe.
/singleton/cyber_script/parry/proc/returned(mob/observer/cyberspace/user, mob/observer/cyberspace/foe)
	return

/singleton/cyber_script/parry/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/parry/use(mob/observer/cyberspace/user, atom/target, mode)
	user.parry_until = world.time + CYBER_PARRY_TIME
	user.parry_with = src
	var/image/I = image(CYBER_HALO_ICON, user, "halo_in")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR + 0.3
	I.color = hand_color
	I.pixel_x = -32
	I.pixel_y = -32
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	I.transform = matrix(0.9, 0, 0, 0, 0.9, 0)
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		if (R.client)
			R.client.images += I
			addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), CYBER_PARRY_TIME + 1)
	animate(I, transform = matrix(0.4, 0, 0, 0, 0.4, 0), time = CYBER_PARRY_TIME)
	sound_to(user, cyber_tone('sound/weapons/punchmiss.ogg', volume = 30, frequency = 1.5))


// ---------------------------------------------------------------------------
// AEGIS
// ---------------------------------------------------------------------------
/singleton/cyber_script/aegis
	name = "AEGIS"
	desc = "A wall you carry on one arm. It stops whatever comes from the side you turn it to, and burns the deck for as long as it is up. Throw it at yourself to put it down."
	heat = 8
	cooldown = 1 SECOND
	command = "aegis"
	usage = "aegis"
	hand = "hand_wall"
	hand_color = CYBER_AEGIS_COLOR
	aim = "any"
	direct = TRUE
	schematic_weight = 6
	schematic_power = 30
	source = {"on "aegis" or release(DIRECTION):
  while (arm) hold(roof, DIRECTION); burn(deck)
  release(SELF): rest
// you pay, nobody touches. from this side. there is three more"}

/singleton/cyber_script/aegis
	/// прикрывает и соседей, греется за двоих
	var/wide = FALSE

/singleton/cyber_script/aegis/cast(mob/observer/cyberspace/user, turf/T, charged)
	if (user.aegis_dir && T == user.loc)
		user.lower_aegis()
		return TRUE
	return user.run_script(src, T == user.loc ? get_step(user, user.dir) : T)

/singleton/cyber_script/aegis/console(mob/observer/cyberspace/user, list/args_list)
	if (user.aegis_dir)
		user.lower_aegis()
	else
		user.run_script(src, get_step(user, user.dir))

/singleton/cyber_script/aegis/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/aegis/use(mob/observer/cyberspace/user, atom/target, mode)
	user.aegis_with = src
	user.raise_aegis(get_dir(user, target) || user.dir || SOUTH)

/// Чёрточка поперёк направления: щит раннера.
/proc/cyber_shield_image(atom/where, direction, col, wide = 1.6)
	var/image/I = image(CYBER_CORE_ICON, where, "shot")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR + 0.4
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
	var/matrix/M = matrix()
	M.Scale(2.2, wide)
	M.Turn(dir2angle(direction) + 90)
	I.transform = M
	I.pixel_x = ((direction & EAST) ? 15 : 0) - ((direction & WEST) ? 15 : 0)
	I.pixel_y = ((direction & NORTH) ? 15 : 0) - ((direction & SOUTH) ? 15 : 0)
	return I

/mob/observer/cyberspace/proc/raise_aegis(direction)
	drop_aegis_image()
	aegis_dir = direction
	aegis_image = cyber_shield_image(src, direction, aegis_with ? aegis_with.hand_color : CYBER_AEGIS_COLOR, aegis_with?.wide ? 3.4 : 1.6)
	sound_to(src, cyber_tone('sound/effects/phasein.ogg', volume = 20, frequency = 1.4))
	share_aegis()

/mob/observer/cyberspace/proc/share_aegis()
	if (!aegis_image)
		return
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.client && !R.web_suspended && !R.leaving && R.z == z)
			R.client.images |= aegis_image

/mob/observer/cyberspace/proc/drop_aegis_image()
	if (!aegis_image)
		return
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.drop_fx_image(aegis_image)
	aegis_image = null

/mob/observer/cyberspace/proc/lower_aegis(reason)
	if (!aegis_dir)
		return
	aegis_dir = 0
	drop_aegis_image()
	if (reason)
		console_error(reason)
	sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 20))

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !aegis_dir || !deck)
		return
	if (web_suspended)
		lower_aegis()
		return
	deck.add_heat(CYBER_AEGIS_HEAT * (aegis_with?.wide ? 2 : 1))
	if (!deck.can_take(1))
		lower_aegis("AEGIS: the arm gives out.")
		return
	share_aegis()

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving)
		lower_aegis()
		while (blade)                          // у тройки следующий нож встаёт на место прежнего
			var/datum/cyber_shot/blade/B = blade
			qdel(B)
			if (blade == B)
				blade = null
	return ..()


// ---------------------------------------------------------------------------
// SHIV
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/datum/cyber_shot/blade/blade
	var/blade_streak = 0
	/// до какого времени серия ещё жива
	var/blade_hot = 0

/singleton/cyber_script/shiv
	schematic_weight = 8
	schematic_power = 20
	name = "SHIV"
	desc = "One blade on a long thread. Throw it, then call it back: it cuts on the way out and on the way home, and what it was stuck in comes along for a step. It comes off ICE sharper than it went in."
	heat = 5
	cooldown = 3
	command = "shiv"
	usage = "shiv"
	hand = "hand_shiv"
	hand_color = CYBER_BLADE_COLOR
	aim = "any"
	direct = TRUE
	stays = TRUE
	source = {"on "shiv" or release(ANYWHERE):
  if (blade == here) throw(blade); else pull(thread)
  ice(blade): angle = -angle; edge++
  caught(blade) && !waited: again. again. again
// yOu OnLy HaVe ThE oNe. DoNt StAnD wHeRe It WaNtS tO lAnD"}

/singleton/cyber_script/shiv/cast(mob/observer/cyberspace/user, turf/T, charged)
	if (user.blade)
		user.blade.recall()
		return TRUE
	return user.run_script(src, T)

/singleton/cyber_script/shiv/console(mob/observer/cyberspace/user, list/args_list)
	if (user.blade)
		user.blade.recall()
		return
	user.run_script(src, user.shot_turf(user.shot_target(CYBER_BLADE_REACH)) || get_ranged_target_turf(user, user.dir, CYBER_BLADE_REACH))

/singleton/cyber_script/shiv/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.blade)
		return "SHIV: it is not in your hand."
	if (!isturf(target) || target.z != user.z || target == user.loc)
		return "SHIV: throw it at something."

/singleton/cyber_script/shiv/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // нож рисует себя сам

/singleton/cyber_script/shiv/use(mob/observer/cyberspace/user, atom/target, mode)
	if (world.time > user.blade_hot)
		user.blade_streak = 0
	var/datum/cyber_shot/blade/B = new
	B.owner = user
	B.power = CYBER_BLADE_DAMAGE + user.blade_streak
	B.left = CYBER_BLADE_REACH + user.blade_streak
	B.size = 1.1 + user.blade_streak * 0.15
	if (user.blade_streak)
		B.color = BlendRGB(CYBER_BLADE_COLOR, "#ff5a4a", user.blade_streak / CYBER_BLADE_STREAK)
	user.blade = B
	user.set_dir(get_dir(user, target))
	sound_to(user, cyber_tone('sound/weapons/slash.ogg', volume = 30, frequency = 1 + user.blade_streak * 0.15))
	B.launch(user.loc, target)

/datum/cyber_shot/blade
	icon_from = CYBER_ICON
	state = "blade"
	color = CYBER_BLADE_COLOR
	left = CYBER_BLADE_REACH
	power = CYBER_BLADE_DAMAGE
	var/mob/observer/cyberspace/owner
	/// "out" -- летит, "rest" -- лежит или торчит, "back" -- возвращается
	var/phase = "out"
	var/bounces = 0
	/// в чём торчит
	var/datum/host
	/// кого уже задел на этом пути
	var/list/cut = list()
	/// задел ли хоть кого-то с самого броска
	var/blooded = FALSE
	var/steps_home = 0
	var/weapon = "SHIV"

/datum/cyber_shot/blade/Destroy()
	if (owner && owner.blade == src)
		owner.blade = null
	owner = null
	host = null
	cut = null
	return ..()

/// Летит остриём вперёд и оставляет за собой гаснущие копии.
/datum/cyber_shot/blade/slide(turf/N, time = pace)
	if (phase != "rest" && body && owner)
		var/image/G = image(icon_from, spot, state)
		G.plane = CYBER_PLANE_WEB
		G.layer = CYBER_LAYER_FX + 0.2
		G.color = color
		G.alpha = 130
		G.transform = body.transform
		G.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		G.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		for (var/mob/observer/cyberspace/R in owner.onlookers(spot))
			R.client.images += G
			addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), G), 5)
		animate(G, alpha = 0, time = 4)
	return ..()

/datum/cyber_shot/blade/proc/slice(datum/D, turf/from, amount = power)
	cut += D
	blooded = TRUE
	var/turf/T = owner.shot_turf(D)
	owner.spark_fx(T, color, 1.2 + bounces * 0.3)
	sound_to(owner, cyber_tone('sound/weapons/bladeslice.ogg', volume = 35, frequency = 1 + (owner.blade_streak + bounces) * 0.1))
	owner.shot_hit(D, amount, FALSE, weapon, from)

/// Всё, что стоит на тайле и ещё не порезано.
/datum/cyber_shot/blade/proc/meat(turf/T)
	. = list()
	for (var/datum/D in owner.shot_targets(world.maxx))
		if (!(D in cut) && owner.shot_turf(D) == T)
			. += D

/datum/cyber_shot/blade/hit_wall(turf/T)
	if (bounces >= CYBER_BLADE_BOUNCES)
		spent()
		return FALSE
	bounces++
	power++
	left = max(left, 4)
	bounce()
	cut.Cut()
	for (var/mob/observer/cyberspace/R in owner.onlookers(spot))
		R.ice_shards(T || spot, 4, 14)
		R.cyber_ring(spot, color, 1, 3)
		sound_to(R, cyber_tone('sound/effects/Glasshit.ogg', volume = 25, frequency = 1 + bounces * 0.2))
	return TRUE

/datum/cyber_shot/blade/enter(turf/T, turf/old)
	if (QDELETED(owner) || owner.leaving)
		qdel(src)
		return TRUE
	for (var/datum/D in meat(T))
		slice(D, old)
		if (QDELETED(src) || !owner)
			return TRUE
		if (owner.shot_turf(D))                   // жив -- торчит в нём
			host = D
			spent()
			return TRUE
	return FALSE

/datum/cyber_shot/blade/spent()
	phase = "rest"
	if (body)
		// в ране остаётся под тем же углом, на полу ложится как попало
		animate(body, transform = turn(matrix(size, 0, 0, 0, size, 0), host ? -arctan(vx, vy) : rand(0, 359)), time = 2)
	if (host)
		follow()

/// Торчит -- значит ходит вместе с раненым.
/datum/cyber_shot/blade/proc/follow()
	if (QDELETED(src) || phase != "rest" || !host)
		return
	if (QDELETED(owner) || owner.leaving)
		qdel(src)
		return
	var/turf/T = owner.shot_turf(host)
	if (!T || T.z != spot.z)
		host = null
		return
	if (T != spot)
		slide(T, 4)
	addtimer(new Callback(src, PROC_REF(follow)), 2)

/datum/cyber_shot/blade/proc/recall()
	if (phase == "back" || QDELETED(owner))
		return
	cut.Cut()
	var/datum/D = host
	host = null
	phase = "back"
	owner.shot_fx(owner.loc, spot, color, 2, 0, 0.4)
	sound_to(owner, cyber_tone('sound/weapons/punchmiss.ogg', volume = 25, frequency = 1.3))
	if (D && owner.shot_turf(D))
		slice(D, get_step_away(spot, owner) || spot, power + 2)
		if (QDELETED(src) || !owner)
			return
		if (owner.shot_turf(D))
			owner.tug(D, 1)
	home()

/datum/cyber_shot/blade/proc/home()
	if (QDELETED(src) || phase != "back")
		return
	if (QDELETED(owner) || owner.leaving || owner.z != spot.z || ++steps_home > 40)
		qdel(src)
		return
	if (spot == owner.loc)
		caught()
		return
	var/turf/old = spot
	// нитка тянет сквозь лёд: обратная дорога всегда прямая
	var/turf/N = get_step_towards(spot, owner)
	vx = N.x - spot.x
	vy = N.y - spot.y
	slide(N, 1)
	for (var/datum/D in meat(spot))
		slice(D, old)
		if (QDELETED(src) || !owner)
			return
	addtimer(new Callback(src, PROC_REF(home)), 1)

/datum/cyber_shot/blade/proc/caught()
	var/mob/observer/cyberspace/R = owner
	if (blooded)
		R.blade_streak = min(CYBER_BLADE_STREAK, (world.time <= R.blade_hot + 40) ? R.blade_streak + 1 : 1)
		R.blade_hot = world.time + CYBER_BLADE_CATCH
		R.cyber_ring(R.loc, BlendRGB(CYBER_BLADE_COLOR, "#ff5a4a", R.blade_streak / CYBER_BLADE_STREAK), 1 + R.blade_streak, 4)
	else
		R.blade_streak = 0
	sound_to(R, cyber_tone('sound/weapons/blade1.ogg', volume = 25, frequency = 0.9 + R.blade_streak * 0.2))
	qdel(src)


// ---------------------------------------------------------------------------
// Подтащить: сущность, стража или раннера
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/tug(datum/D, steps)
	for (var/i = 1 to steps)
		var/turf/T = shot_turf(D)
		if (!T || get_dist(src, T) <= 1)
			return
		var/turf/N = get_step_towards(T, src)
		if (!put_at(D, N))                   // «arsenal»
			return


// ---------------------------------------------------------------------------
// HOOK
// ---------------------------------------------------------------------------
/singleton/cyber_script/hook
	name = "HOOK"
	desc = "A barbed line. What it bites comes to you. If it bites nothing, you go to it."
	heat = 12
	cooldown = 7 SECONDS
	command = "hook"
	usage = "hook"
	hand = "hand_trap"
	hand_color = "#9ad0ff"
	aim = "any"
	direct = TRUE
	schematic_weight = 8
	schematic_power = 30
	source = {"on "hook" or release(PLACE):
  if (somebody(PLACE)) come(somebody, me)
  else come(me, PLACE)
// ICE cuts the line. you do not"}

/singleton/cyber_script/hook/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/hook/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.shot_turf(user.shot_target(CYBER_HOOK_REACH)))

/singleton/cyber_script/hook/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isturf(target) || target.z != user.z || get_dist(user, target) > CYBER_HOOK_REACH || target == user.loc)
		return "HOOK: the line is only [CYBER_HOOK_REACH] tiles long."
	if (!user.web.clear_shot(user.loc, target))
		return "HOOK: something is in the way."

/singleton/cyber_script/hook/use(mob/observer/cyberspace/user, atom/target, mode)
	user.shot_fx(user.loc, target, hand_color, 2, 0, 1.4)
	sound_to(user, sound('sound/effects/snap.ogg', volume = 35))
	for (var/datum/D in user.shot_targets(CYBER_HOOK_REACH + 1))
		var/turf/T = user.shot_turf(D)
		if (!T || get_dist(T, target) > 0 || istype(D, /datum/cyber_nest) || istype(D, /datum/cyber_bot))
			continue
		var/mob/observer/cyberspace/R = D
		if (istype(R) && R.deflects(user.loc))
			return
		user.tug(D, CYBER_HOOK_REACH)
		var/datum/cyber_anomaly/A = D
		if (istype(A))
			A.stagger(10)
			A.provoke(user)
		else if (istype(R))
			R.stun_to(world.time + 4)
			R.console_error("HOOK: something bites and pulls.")
		return
	var/turf/at = user.loc
	for (var/turf/N in getline(user.loc, target))
		if (N == at)
			continue
		if (!user.web.can_enter(N) || user.web.gate_shut(N))
			break
		at = N
	user.forceMove(at)
	user.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// LANCE
// ---------------------------------------------------------------------------
/singleton/cyber_script/lance
	name = "LANCE"
	desc = "A second to draw, a straight line to die on. Goes through everyone and stops at the first ICE, which remembers it."
	heat = 24
	cooldown = 9 SECONDS
	command = "lance"
	usage = "lance"
	hand = "hand_hussar"
	hand_color = "#ff7a5a"
	aim = "any"
	direct = TRUE
	schematic_weight = 6
	schematic_power = 45
	source = {"on "lance" or release(DIRECTION):
  draw; everyone sees the line; wait(0.9)
  foreach (thing on the line): through(thing)
// It DoEs NoT tUrN. tHeY dO. mAkE tHeM sTaY"}

/singleton/cyber_script/lance
	/// сколько блоков льда луч проходит насквозь
	var/pierce = 0

/singleton/cyber_script/lance/proc/fired(mob/observer/cyberspace/user, turf/last)
	return

/singleton/cyber_script/lance/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/lance/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.shot_turf(user.shot_target(CYBER_LANCE_REACH)) || get_step(user, user.dir))

/singleton/cyber_script/lance/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isturf(target) || target.z != user.z || target == user.loc)
		return "LANCE: pick a direction."

/singleton/cyber_script/lance/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/lance/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/line = user.web.ray(user.loc, target, CYBER_LANCE_REACH, pierce)
	if (!length(line))
		return
	user.stun_until = max(user.stun_until, world.time + CYBER_LANCE_WINDUP)
	user.set_dir(get_dir(user, target))
	user.line_warning(line, hand_color, CYBER_LANCE_WINDUP)
	sound_to(user, cyber_tone('sound/weapons/lasercannonfire.ogg', volume = 12, frequency = 0.5))
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, lance_fire), line, src), CYBER_LANCE_WINDUP)

/// Линия, по которой сейчас что-то пройдёт. Видят все.
/mob/observer/cyberspace/proc/line_warning(list/line, col, time)
	for (var/mob/observer/cyberspace/R in onlookers(line[1]) | onlookers(line[length(line)]))
		R.tile_warning(line, col, time)

/// Тайлы, которых сейчас коснётся удар.
/mob/observer/cyberspace/proc/tile_warning(list/tiles, col, time)
	if (!client || leaving || web_suspended)
		return
	for (var/turf/T in tiles)
		if (T.z != z)
			continue
		var/image/I = image(CYBER_ICON, T, "mote")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX
		I.color = col
		I.alpha = 60
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		client.images += I
		animate(I, alpha = 255, transform = matrix(2.4, 0, 0, 0, 2.4, 0), time = time)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), time + 1)

/mob/observer/cyberspace/proc/lance_fire(list/line, singleton/cyber_script/lance/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc))
		return
	var/turf/last = line[length(line)]
	for (var/side in list(-4, 0, 4))
		shot_fx(loc, last, side ? S.hand_color : "#ffffff", 2, side, side ? 2 : 3)
	for (var/mob/observer/cyberspace/R in onlookers(loc) | onlookers(last))
		R.cyber_shake(3, 4)
		sound_to(R, sound('sound/weapons/lasercannonfire.ogg', volume = 30))
	var/list/hit = shot_targets(CYBER_LANCE_REACH + 1)
	for (var/datum/D in hit)
		if (QDELETED(src) || leaving)
			return
		var/turf/T = shot_turf(D)
		if (!(T in line))
			continue
		spark_fx(T, "#ffffff", 2)
		shot_hit(D, CYBER_LANCE_DAMAGE, FALSE, S.name, loc)
	for (var/turf/I in line)
		if (!web.ice_level(I))
			continue
		if (web.ice_hit(I, 3))
			for (var/mob/observer/cyberspace/R in web.runners)
				R.ice_shatter_fx(I)
		for (var/mob/observer/cyberspace/R in onlookers(I))
			R.ice_shards(I, 8, 24)
			R.refresh_view(TRUE)
	S.fired(src, last)



#undef CYBER_BLADE_REACH
#undef CYBER_BLADE_BOUNCES
#undef CYBER_BLADE_STREAK
#undef CYBER_BLADE_CATCH
#undef CYBER_BLADE_DAMAGE
#undef CYBER_BLADE_COLOR
#undef CYBER_PARRY_TIME
#undef CYBER_AEGIS_HEAT
#undef CYBER_AEGIS_BLOCK
#undef CYBER_AEGIS_COLOR
#undef CYBER_HOOK_REACH
#undef CYBER_LANCE_REACH
#undef CYBER_LANCE_WINDUP
#undef CYBER_LANCE_DAMAGE


// ===========================================================================
// РАЗДЕЛ «core_room»
// ===========================================================================
// ---------------------------------------------------------------------------
// ВНУТРИ КРЕПОСТИ.
//  КЛЮЧ. Сисоп в кресле -- сам себе ключ от ядер: чёрный лёд крепостей его пропускает, мины и
//    смола не трогают, корень открывается издалека и без тревоги. Саботаж ему закрыт.
//  УБРАНСТВО. Пол цвета отдела, редкие стойки вдоль стен, тусклые шины сходятся к ядру. Середина комнаты пустая:
//    видно должно быть ядро и то, что вокруг него ходит. Новых украшений сюда не добавлять.
//  ОБЕСТОЧИТЬ ОТДЕЛ. RUN BLACKOUT в любом ядре гасит APC этого отдела волной от ядра. Любой
//    инженер поднимет щиток вручную.
// ---------------------------------------------------------------------------
#define CYBER_BLACKOUT_TICKS  60              // тактов машин по 2 с
#define CYBER_BLACKOUT_WAVE   3               // тайлов в тик проходит темнота

// ---------------------------------------------------------------------------
// Ключ
// ---------------------------------------------------------------------------
/// В чужой сети выездной карты ключ ничего не открывает («den»).
/mob/observer/cyberspace/proc/core_key()
	return sysop && !web.wild_z["[z]"]

/datum/cyber_fortress/alarm(mob/observer/cyberspace/runner)
	if (runner && runner.core_key())
		return
	return ..()


// ---------------------------------------------------------------------------
// Убранство
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// отсек -> крепость, которая в нём стоит
	var/list/fortress_areas = list()

/datum/cyber_fortress/build(singleton/cyber_web/web)
	. = ..()
	if (. && area)
		web.fortress_areas[area] = src

/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (.)
		return
	var/datum/cyber_fortress/F = fortress_areas[T.loc]
	if (F)
		return BlendRGB("#0a1420", F.color, 0.55)

/singleton/cyber_decor/core
	state = ""
	chance = 1001                  // стоит на каждом тайле крепости
	salt = 23
	order = 1

/singleton/cyber_decor/core/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.fortress_areas[A] ? TRUE : FALSE

/singleton/cyber_decor/core/proc/piece(turf/T, piece_state, col, piece_alpha, layer_add = 0)
	var/image/I = image(CYBER_CORE_ICON, T, piece_state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR + layer_add
	I.color = col
	I.alpha = piece_alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	return I

/singleton/cyber_decor/core/make(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/cyber_fortress/F = web.fortress_areas[A]
	var/d = get_dist(T, F.core)
	var/roll = cyber_hash(T, 31)
	// стойки -- вдоль чёрного льда
	var/wall = 0
	for (var/dir in GLOB.cardinal)
		var/turf/N = get_step(T, dir)
		if (N && web.guards[N])
			wall = dir
			break
	if (wall && d > 2 && roll % 4 == 0)
		var/image/R = piece(T, roll % 3 ? "rack" : "tower", F.color, 130, 0.3)
		R.pixel_x = (wall & EAST) ? 5 : ((wall & WEST) ? -5 : 0)
		R.pixel_y = (wall & NORTH) ? 8 : ((wall & SOUTH) ? -4 : 2)
		return R
	// шины: прямые линии от ядра
	if (d > 0 && (T.x == F.core.x || T.y == F.core.y))
		var/image/C = piece(T, "conduit", F.color, 90)
		if (T.x == F.core.x)
			C.transform = turn(matrix(), T.y > F.core.y ? 90 : -90)
		else if (T.x > F.core.x)
			C.transform = turn(matrix(), 180)
		return C
	return image(loc = T)                 // пусто, но место занято: обычный декор Сети сюда не лезет


/mob/observer/cyberspace
	var/list/shown_halos = list()
	var/datum/cyber_fortress/inside_of

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_halos)

/// Нимб над ядром: одно тусклое кольцо, медленно.
/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (!F.core || F.core.z != z || !visible[F.core])
			continue
		for (var/ring in list("halo"))
			var/key = "\ref[F]-[ring]"
			keep[key] = TRUE
			if (shown_halos[key])
				continue
			var/image/I = image(CYBER_HALO_ICON, F.core, ring)
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_NODE - 0.1
			I.color = F.color
			I.pixel_x = -32
			I.pixel_y = -32
			I.alpha = 90
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			shown_halos[key] = I
			client.images += I
			var/time = 70
			animate(I, transform = turn(matrix(), 120), time = time, loop = -1)
			animate(transform = turn(matrix(), 240), time = time)
			animate(transform = matrix(), time = time)
	prune(shown_halos, keep)

/// Вошёл в крепость -- её имя на весь экран.
/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	if (leaving || QDELETED(src) || !client)
		return
	var/turf/T = loc
	var/datum/cyber_fortress/F = isturf(T) ? web.fortress_areas[T.loc] : null
	if (F == inside_of)
		return
	inside_of = F
	if (F)
		cyber_title(F.name, core_key() ? "CORE KEY PRESENT" : "[F.dept]-CORE // UNAUTHORISED PROCESS", F.color, 16)
		sound_to(src, sound('sound/ambience/ambiservers.ogg', volume = 20))


// ---------------------------------------------------------------------------
// Саботаж: обесточить отдел
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/blackout
	id = "blackout"
	name = "department blackout"
	desc = "cut the power to every compartment of this department for two minutes"
	sabotage = TRUE
	heat = 35
	cooldown = 10 MINUTES

/// Отсеки отдела по началу пути.
/datum/cyber_fortress/proc/power_paths()
	switch (dept)
		if ("ENG")
			return list("/area/engineering")
		if ("MED")
			return list("/area/medical")
		if ("SEC")
			return list("/area/security")
		if ("CMD")
			return list("/area/bridge", "/area/command", "/area/crew_quarters/heads/captain")
		if ("SCI")
			return list("/area/rnd", "/area/science", "/area/research")
	return list()

/datum/cyber_fortress/proc/power_areas()
	. = list()
	var/list/paths = power_paths()
	for (var/area/A in world)
		if (!A.apc || !(A.apc.z in GLOB.using_map.station_levels))
			continue
		// камеру реактора не трогаем: потушить её -- уже не блэкаут, а взрыв
		if (findtext("[A.type]", "/area/engineering/engine_room") == 1)
			continue
		if (A == area)
			. += A
			continue
		for (var/path in paths)
			if (findtext("[A.type]", path) == 1)
				. += A
				break

/singleton/cyber_root_op/blackout/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/areas = F.power_areas()
	if (!length(areas))
		C.console_error("No breakers of this department answer.")
		return FALSE
	for (var/area/A in areas)
		var/obj/machinery/power/apc/P = A.apc
		var/wait = (P.z == F.core.z) ? round(get_dist(P, F.core) / CYBER_BLACKOUT_WAVE) : rand(10, 25)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_cut_power), P, F.color), wait + 1)
	C.sabotage_fx(F, "[F.dept] BLACKOUT", "[length(areas)] COMPARTMENTS // 0 kW")
	C.console_print("[length(areas)] breaker\s folded. The department goes dark, room by room.", CYBER_COLOR_BREACHED)
	cyber_log("blacked out [F.dept] ([length(areas)] areas) via cyberdeck.", C)
	return TRUE

/proc/cyber_cut_power(obj/machinery/power/apc/P, col)
	if (QDELETED(P) || !P.operating)
		return
	cyber_malfunction_fx(P, col)
	P.cyber_flicker(3)
	P.energy_fail(CYBER_BLACKOUT_TICKS)

#undef CYBER_BLACKOUT_TICKS
#undef CYBER_BLACKOUT_WAVE


// ===========================================================================
// РАЗДЕЛ «payloads»
// ===========================================================================
// ---------------------------------------------------------------------------
// КОД -- расходники деки. Скрипт -- инструмент: стоит в гнезде и работает сколько угодно. Код --
// одноразовая копия программы: запустил -- сгорела. Копии лежат в отдельной памяти деки (deck.code),
// гнёзд не занимают, на орбите стоят после скриптов, под именем виден остаток.
//
// У кода задан stock_max -- сколько копий держит дека, и build_work -- сколько труда (TFLOPS x с)
// стоит новая. Копии собирает ботнет: программа "botctl" («botnet_ctl»). Сборка идёт и после
// отключения кабеля, но встаёт, пока дека компилирует схематику.
//   PROXY, HARD BREACH -- взлом;
//   LOGIC BOMB -- взрыв на тайле.
// Новый код: подтип /singleton/cyber_script с stock_max > 0. Стартовый запас -- default_code деки.
// ---------------------------------------------------------------------------
#define CYBER_BREW_STEP       (3 SECONDS)
#define CYBER_BREW_QUEUE      8
#define CYBER_BOMB_RADIUS     2
#define CYBER_BOMB_DAMAGE     12
#define CYBER_BOMB_FUSE       8

/singleton/cyber_script
	/// 0 -- скрипт; больше -- код: столько копий помещается в деку
	var/stock_max = 0
	/// труд на одну копию, TFLOPS x секунды
	var/build_work = 600

/obj/item/organ/internal/augment/active/cyberdeck
	/// /singleton/cyber_script -> сколько копий осталось
	var/list/code
	var/list/default_code = list(/singleton/cyber_script/proxy = 3, /singleton/cyber_script/hard_breach = 1, /singleton/cyber_script/logic_bomb = 2)
	/// сколько TFLOPS дека считает сама, без ботнета
	var/own_power = 2
	/// очередь сборки кода и труд, вложенный в первую копию
	var/list/brew_queue = list()
	var/brew_done = 0
	var/brewing = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/sysop
	default_code = list()
	own_power = 25
/obj/item/organ/internal/augment/active/cyberdeck/admin
	own_power = 100000

/obj/item/organ/internal/augment/active/cyberdeck/Initialize()
	. = ..()
	code = list()
	for (var/path in default_code)
		code[GET_SINGLETON(path)] = default_code[path]

/obj/item/organ/internal/augment/active/cyberdeck/admin/Initialize()
	. = ..()
	for (var/singleton/cyber_script/S in cyber_code_list(TRUE))
		code[S] = S.stock_max

/// Весь код мода, в порядке реестра. with_ai -- вместе с кодом ИИ, который людям не собрать.
/proc/cyber_code_list(with_ai = FALSE)
	. = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.stock_max && S.command && (with_ai || !S.ai_only))   // без команды -- заготовка вроде /protocol
			. += S

/// Всё, что дека может запустить сейчас: скрипты в гнёздах, затем код, который ещё есть.
/obj/item/organ/internal/augment/active/cyberdeck/proc/loaded()
	. = list()
	for (var/singleton/cyber_script/S in scripts)
		. += S
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()      // «infotech»
	for (var/singleton/cyber_script/S in C?.scripts)
		if (!has_version(S))
			. += S
	for (var/singleton/cyber_script/S in code)
		if (code[S] > 0)
			. += S
	for (var/singleton/cyber_script/S in C?.code)
		if (C.code[S] > 0)
			. |= S

/// Сначала свои копии, потом из памяти кресла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/spend_code(singleton/cyber_script/S)
	if (code[S] > 0)
		code[S]--
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	if (C?.code[S] > 0)
		C.code[S]--

/obj/item/organ/internal/augment/active/cyberdeck/admin/spend_code(singleton/cyber_script/S)
	return

/obj/item/organ/internal/augment/active/cyberdeck
	/// код не кончается: ни счёта копий, ни сборки
	var/endless = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/admin
	endless = TRUE

/obj/item/organ/internal/augment/active/cyberdeck/proc/add_code(singleton/cyber_script/S, count = 1)
	code[S] = min(S.stock_max, (code[S] || 0) + count)

/// Файл с кодом -- это копии, а не скрипт в гнездо.
/obj/item/organ/internal/augment/active/cyberdeck/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S || !S.stock_max)
		return ..()
	if (code[S] >= S.stock_max)
		return "There is no room for more copies of [S.name]."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the script cannot be moved."
	qdel(F)
	add_code(S, S.stock_max)
	known_code |= S                          // «brands»
	return null

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = deck
	. = ..()
	if (. && D && S.stock_max)
		D.spend_code(S)
		if (!leaving && !D.copies(S))
			console_print("[S.name]: last copy spent.", CYBER_COLOR_DEAD)


// ---------------------------------------------------------------------------
// Сборка ботнетом
// ---------------------------------------------------------------------------
/// Без ботнета. Сидящему в кресле считает и оно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/base_power()
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck(FALSE)
	return own_power + (C ? C.own_power : 0)

/obj/item/organ/internal/augment/active/cyberdeck/proc/total_power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return base_power() + web.bot_power(src)

/// Чем собирают код: пока ботнет занят схематикой, дека справляется одна.
/obj/item/organ/internal/augment/active/cyberdeck/proc/brew_power()
	return compiling ? base_power() : total_power()

/// Текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/queue_code(singleton/cyber_script/S)
	if (!istype(S) || !S.stock_max)
		return "Unknown code."
	if (!(S in buildable()))
		return "The deck has no source for [S.name]."
	if (length(brew_queue) >= CYBER_BREW_QUEUE)
		return "The build queue is full."
	var/coming = 0
	for (var/singleton/cyber_script/Q in brew_queue)
		if (Q == S)
			coming++
	if (code[S] + coming >= S.stock_max)
		return "The deck has no room for another copy of [S.name]."
	brew_queue += S
	if (!brewing)
		brewing = TRUE
		addtimer(new Callback(src, PROC_REF(brew_step)), CYBER_BREW_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/unqueue_code(index)
	if (index < 1 || index > length(brew_queue))
		return
	if (index == 1)
		brew_done = 0
	brew_queue.Cut(index, index + 1)

/obj/item/organ/internal/augment/active/cyberdeck/proc/brew_step()
	if (QDELETED(src))
		return
	if (!length(brew_queue))
		brewing = FALSE
		brew_done = 0
		return
	addtimer(new Callback(src, PROC_REF(brew_step)), CYBER_BREW_STEP)
	if (decoding || is_broken())                   // вся мощность ушла на расшифровку
		return
	brew_done += brew_power() * CYBER_BREW_STEP / 10
	if (!compiling)
		wear_bots(CYBER_BREW_STEP)                 // «schematics»
	var/list/bots = compiling ? null : bots()
	if (length(bots) && prob(35))      // занятую машину видно
		var/datum/cyber_bot/busy = pick(bots)
		cyber_malfunction_fx(cyber_anchor(busy.target) || busy.target, CYBER_COLOR_NODE, FALSE)
	var/mob/living/carbon/human/H = wearer()
	while (length(brew_queue))
		var/singleton/cyber_script/S = brew_queue[1]
		if (brew_done < S.build_work)
			return
		brew_done -= S.build_work
		brew_queue.Cut(1, 2)
		add_code(S)
		if (H)
			to_chat(H, "<span style='color: [S.hand_color]; font-family: monospace;'><b>[S.name]</b> rebuilt: [code[S]]/[S.stock_max]</span>")
			sound_to(H, sound('sound/machines/twobeep.ogg', volume = 20))
	brew_done = 0


// ---------------------------------------------------------------------------
// PROXY и HARD BREACH
// ---------------------------------------------------------------------------
/singleton/cyber_script/proxy
	stock_max = 4
	build_work = 500

/singleton/cyber_script/hard_breach
	name = "SERIAL"
	desc = "One-shot code. Smashes a firewall at once instead of picking it. Loud, and it runs hot. Takes three layers off the ICE of an implanted body."
	heat = 10
	cooldown = 4 SECONDS
	command = "breach"
	usage = "serial &lt;NID&gt;"
	hand = "hand_hammer"
	hand_color = "#ffb0a0"
	aim = "device"
	stock_max = 3
	build_work = 700
	source = {"on "serial" NID or release(DEVICE):
  shout it. everybody hears
  meat with ICE on it: three layers
// one serial, one door. they ban it the same second"}

/singleton/cyber_script/hard_breach/accepts(list/args_list)
	return length(args_list) && lowertext(args_list[1]) == "hard"

/singleton/cyber_script/hard_breach/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O, "hard")

/singleton/cyber_script/hard_breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.cast_on_device(src, T, "hard", charged)

/singleton/cyber_script/hard_breach/targets_at(mob/observer/cyberspace/user, turf/T)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	return B.targets_at(user, T)

/singleton/cyber_script/hard_breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	return B.can_use(user, target, "hard")

/singleton/cyber_script/hard_breach/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	B.use(user, target, "hard")


// ---------------------------------------------------------------------------
// LOGIC BOMB
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb
	schematic_weight = 8
	schematic_power = 30
	name = "LOGIC BOMB"
	desc = "One-shot code. Lands where you throw it and goes off a moment later: entities, nests, hunters, mines and plain ICE within two tiles. It does not care whose code you are."
	heat = 12
	cooldown = 5 SECONDS
	command = "bomb"
	usage = "bomb"
	hand = "hand_bomb"
	hand_color = "#ff5a4a"
	aim = "any"
	stock_max = 2
	build_work = 900
	source = {"on "bomb" or release(ANYWHERE):
  wait(0.8); unpack(unpack(unpack(x))) within 2 tiles
  plain walls crack for 30s
// 4 kb packed. everybody is equal, author also"}

/singleton/cyber_script/logic_bomb/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf
	if (T && get_dist(user, T) > 9)
		return "Too far to throw."

/singleton/cyber_script/logic_bomb/use(mob/observer/cyberspace/user, atom/target, mode)
	arm(user, user.cast_turf || user.shot_turf(user.shot_target(7)) || user.loc)

/singleton/cyber_script/logic_bomb/proc/blast(mob/observer/cyberspace/user, turf/T)
	user.bomb_blast(T)

/// Положить на тайл: через мгновение рванёт.
/singleton/cyber_script/logic_bomb/proc/arm(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		var/image/I = image(CYBER_GLYPH_ICON, T, "bomb_on")
		I.color = cyber_glyph_tint(src)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += I
		animate(I, transform = matrix(1.6, 0, 0, 0, 1.6, 0), time = CYBER_BOMB_FUSE, easing = QUAD_EASING | EASE_IN)
		addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), CYBER_BOMB_FUSE)
		sound_to(R, sound('sound/machines/triple_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(go_off), user, T), CYBER_BOMB_FUSE)

/singleton/cyber_script/logic_bomb/proc/go_off(mob/observer/cyberspace/user, turf/T)
	if (!QDELETED(user) && user.web)
		blast(user, T)

/mob/observer/cyberspace/proc/bomb_blast(turf/T)
	if (QDELETED(src) || !web || !T)
		return
	for (var/mob/observer/cyberspace/R in web.runners)
		R.mine_blast_fx(T)
		if (R.z == T.z && get_dist(R, T) <= 12)
			sound_to(R, sound('sound/effects/Explosion2.ogg', volume = 35))
	glitch_fx(T, "bomb")
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (A.spot && A.spot.z == T.z && get_dist(A.spot, T) <= CYBER_BOMB_RADIUS)
			A.hurt(CYBER_BOMB_DAMAGE, src)
	for (var/datum/cyber_nest/N in web.nests.Copy())
		var/turf/NT = get_turf(N.host)
		if (NT && NT.z == T.z && get_dist(NT, T) <= CYBER_BOMB_RADIUS)
			N.cure(src)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		for (var/datum/cyber_entity/sentry/S in R.sentries.Copy())
			if (!S.finished && !S.turned_until && S.spot && S.spot.z == T.z && get_dist(S.spot, T) <= CYBER_BOMB_RADIUS)
				S.cut_down()
	for (var/turf/N in range(CYBER_BOMB_RADIUS, T))
		var/datum/cyber_defense/mine/M = web.defense_at(N)
		if (istype(M))
			qdel(M)
		if (web.ice_level(N) == 1)
			web.melt_ice(N, 30 SECONDS)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!R.leaving && !R.web_suspended && R.z == T.z && get_dist(R, T) <= CYBER_BOMB_RADIUS)
			R.stun_to(world.time + 6)
			R.defense_burn(R == src ? 30 : 50, 5, "LOGIC BOMB", 5)
		if (!QDELETED(R) && !R.leaving)
			R.refresh_view(TRUE)


#undef CYBER_BREW_STEP
#undef CYBER_BREW_QUEUE
#undef CYBER_BOMB_RADIUS
#undef CYBER_BOMB_DAMAGE
#undef CYBER_BOMB_FUSE


// ===========================================================================
// РАЗДЕЛ «botnet_ctl»
// ===========================================================================
// ---------------------------------------------------------------------------
// ТЕРМИНАЛ УПРАВЛЕНИЯ БОТНЕТОМ: программа NTOS "botctl". Дека подключается так же, как к deckware:
// датаджеком к компьютеру (сисоп -- из кресла, компьютер рядом).
//  * машины: где стоит, сколько даёт, отпустить (след в журнале консоли остаётся);
//  * режим нагрузки и кошелёк («botwar»);
//  * сборка кода: заказать копии, очередь, ход. Чем больше ботнет, тем быстрее («payloads»).
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_botctl
	filename = "botctl"
	filedesc = "Distributed Node Manager"
	extended_desc = "Schedules background work across remote nodes and rebuilds single-use deck code. Requires a wired neuroport connection."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "signal-diag"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware/botctl
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware/botctl
	name = "Distributed Node Manager"
	template = "mods-cyber_botctl.tmpl"
	ui_height = 640

/datum/nano_module/program/cyber_deckware/botctl/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/power = deck.total_power()
	data["deck"] = deck.name
	data["own"] = deck.base_power()
	data["power"] = power
	data["busy"] = deck.compiling ? deck.compiling.name : null
	data["paused"] = deck.decoding ? TRUE : FALSE
	var/brew = deck.brew_power()

	var/list/nodes = list()
	var/online = 0
	for (var/datum/cyber_bot/B in web.bots_of(deck))
		var/tflops = B.power()
		if (tflops)
			online++
		nodes += list(list("ref" = "\ref[B]", "id" = web.nid_of(B.target), "name" = B.target.name, "area" = cyber_area_name(B.target), "power" = tflops))
	data["nodes"] = nodes
	var/obj/host = get_host()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(host)
	data["disk"] = drive ? "[drive.name], [drive.used_capacity] / [drive.max_capacity] GQ" : null
	data["here"] = host ? host.name : null
	data["can_seed"] = host && !deck.seeding && !deck.bot_denial(host)
	data["seeding"] = deck.seeding
	data["online"] = online
	data["raw"] = deck.raw_power()
	data["restarting"] = deck.mode_until > world.time
	data["coins"] = "[round(deck.coins, 0.01)]"
	data["has_coins"] = deck.coins >= 0.01
	var/list/modes = list()
	for (var/key in cyber_bot_modes())           // «botwar»
		modes += list(list("id" = key, "name" = cyber_bot_modes()[key], "on" = (deck.bot_mode == key)))
	data["modes"] = modes

	var/list/queued = list()
	for (var/singleton/cyber_script/S in deck.brew_queue)
		queued["[S.type]"] = (queued["[S.type]"] || 0) + 1
	var/list/stock = list()
	var/list/protocols = list()
	for (var/singleton/cyber_script/S in deck.buildable())
		var/have = deck.code[S] || 0
		var/coming = queued["[S.type]"] || 0
		var/list/row = list(list(
			"type" = "[S.type]",
			"name" = S.title(),
			"desc" = S.desc,
			"have" = have,
			"coming" = coming,
			"max" = S.stock_max,
			"time" = cyber_clock(S.build_work / max(1, brew) * 10),
			"full" = (have + coming >= S.stock_max)
		))
		if (istype(S, /singleton/cyber_script/protocol))
			protocols += row
		else
			stock += row
	data["stock"] = stock
	data["protocols"] = protocols

	var/list/queue = list()
	for (var/i = 1 to length(deck.brew_queue))
		var/singleton/cyber_script/S = deck.brew_queue[i]
		queue += list(list("index" = i, "name" = S.name))
	data["queue"] = queue
	if (length(queue))
		var/singleton/cyber_script/S = deck.brew_queue[1]
		data["progress"] = clamp(round(deck.brew_done * 100 / S.build_work), 0, 100)
		data["left"] = cyber_clock(max(0, S.build_work - deck.brew_done) / max(1, brew) * 10)

/datum/nano_module/program/cyber_deckware/botctl/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	switch (href_list["act"])
		if ("seed")                 // «botnet_hands»
			seed_host(deck, H)
		if ("seeder")
			var/denial = deck.write_seeder(H.cyber_data_disk(get_host()))
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
			else
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
		if ("mode")
			deck.set_bot_mode(href_list["mode"])
		if ("wallet")
			var/denial = deck.write_wallet(H.cyber_data_disk(get_host()))
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
			else
				playsound(H, 'sound/machines/twobeep.ogg', 40, FALSE)
		if ("build")
			var/path = text2path(href_list["code"])
			var/singleton/cyber_script/S = ispath(path, /singleton/cyber_script) ? GET_SINGLETON(path) : null
			var/denial = (S && S.ai_only) ? "Unknown code." : deck.queue_code(S)
			if (denial)
				to_chat(H, SPAN_WARNING(denial))
		if ("cancel")
			deck.unqueue_code(text2num(href_list["index"]))
		if ("source")
			var/path = text2path(href_list["code"])
			var/singleton/cyber_script/S = ispath(path, /singleton/cyber_script) ? GET_SINGLETON(path) : null
			if (S)
				to_chat(H, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))
		if ("drop")
			for (var/datum/cyber_bot/B in deck.bots())
				if ("\ref[B]" == href_list["node"])
					qdel(B)
					break
	return TOPIC_REFRESH


// ===========================================================================
// РАЗДЕЛ «botnet_hands»
// ===========================================================================
// ---------------------------------------------------------------------------
// БОТНЕТ РУКАМИ: бот на машину без выхода в Сеть. Взлом не нужен, кто стоит у клавиатуры, тот уже внутри.
//  * датаджек: кабель в компьютер, botctl, Install. Долго, зато сразу;
//  * флешка: botctl пишет на неё установщик .RUN, флешкой щёлкают по любой консоли, ноутбуку или КПК. Быстро,
//    дека и имплант не нужны: отнести может кто угодно. То же самое делает файловый менеджер, если флешка вставлена.
//    Один файл -- одна машина. Жар дека платит при записи.
// Бот такой же, как поставленный из Сети («schematics»). След: журнал консоли, отпечатки, сам файл на флешке.
// ---------------------------------------------------------------------------
#define CYBER_BOT_JACK_TIME    (15 SECONDS)
#define CYBER_BOT_FLASH_TIME   (6 SECONDS)

/obj/item/organ/internal/augment/active/cyberdeck
	/// идёт установка через датаджек
	var/seeding = FALSE

/// Почему на машину бота не поставить; null -- можно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/bot_denial(obj/O)
	if (!istype(O, /obj/machinery/computer) && !istype(O, /obj/item/modular_computer))
		return "It runs on consoles and handhelds only."
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(O)
	if (!N || N.is_dead(O))
		return "\The [O] does not respond."
	for (var/datum/cyber_bot/B in web.bots_of(src))
		if (B.target == O)
			return "That machine already works for you."
	return null

/// Поставить бота: общая часть для Сети, датаджека и флешки.
/obj/item/organ/internal/augment/active/cyberdeck/proc/plant_bot(obj/O)
	var/datum/cyber_bot/B = new (O, src)
	var/obj/machinery/computer/C = O
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - unknown background process, processor load 80%")
	return B


// ---------------------------------------------------------------------------
// Датаджек
// ---------------------------------------------------------------------------
/datum/nano_module/program/cyber_deckware/botctl/proc/seed_host(obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	set waitfor = FALSE
	var/obj/O = get_host()
	if (!O || deck.seeding)
		return
	var/denial = deck.bot_denial(O)
	if (!denial && !deck.can_take(CYBER_BOT_HEAT))
		denial = "The deck is overheating. Wait for it to cool."
	if (denial)
		to_chat(H, SPAN_WARNING(denial))
		return
	deck.seeding = TRUE
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	var/done = do_after(H, CYBER_BOT_JACK_TIME, O)
	if (QDELETED(deck))
		return
	deck.seeding = FALSE
	// за это время могли выдернуть кабель, выключить машину или поставить бота из Сети
	if (!done || QDELETED(O) || QDELETED(H) || H.deck_plugged_into(O) != deck || deck.bot_denial(O) || !deck.can_take(CYBER_BOT_HEAT))
		return
	deck.add_heat(CYBER_BOT_HEAT)
	deck.plant_bot(O)
	O.add_fingerprint(H)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	cyber_log("installed a bot on \the [O] by datajack.", H, get_turf(O))


// ---------------------------------------------------------------------------
// Флешка
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_seeder
	filename = "update"
	filetype = "RUN"
	size = 2
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	/// weakref деки, на которую будет работать машина
	var/controller

/datum/computer_file/data/cyber_seeder/clone(rename = 0)
	var/datum/computer_file/data/cyber_seeder/F = ..()
	F.controller = null
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_seeder/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_seeder/cyber_readout()
	return controller ? list("[filename].RUN", stored_data, CYBER_COLOR_LINKED) : null

/datum/computer_file/data/cyber_seeder/proc/get_deck()
	var/weakref/W = controller
	var/obj/item/organ/internal/augment/active/cyberdeck/D = istype(W) ? W.resolve() : null
	return QDELETED(D) ? null : D

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_seeder(obj/item/stock_parts/computer/hard_drive/portable/drive)
	if (!drive)
		return "No data crystal."
	if (!can_take(CYBER_BOT_HEAT))
		return "The deck is overheating. Wait for it to cool."
	var/datum/computer_file/data/cyber_seeder/F = new
	F.controller = weakref(src)
	F.stored_data = "One machine. Runs on contact. Reports to: [name]."
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the file: no space or write protection."
	add_heat(CYBER_BOT_HEAT)
	return null

/obj/item/stock_parts/computer/hard_drive/portable/resolve_attackby(atom/A, mob/living/user, click_params)
	if (istype(A, /obj/machinery/computer) || istype(A, /obj/item/modular_computer))
		for (var/datum/computer_file/data/cyber_seeder/F in stored_files)
			if (!F.controller)
				continue
			if (run_seeder(F, A, user))
				return TRUE
			break
	return ..()

/// FALSE -- человек хочет просто вставить флешку.
/obj/item/stock_parts/computer/hard_drive/portable/proc/run_seeder(datum/computer_file/data/cyber_seeder/F, obj/O, mob/living/user)
	// во что флешка вставляется, там её могли нести не за этим
	if (get_extension(O, /datum/extension/interactive/ntos))
		var/choice = alert(user, "[F.filename].[F.filetype]", name, "Run", "Insert", "Cancel")
		if (choice == "Insert")
			return FALSE
		if (choice != "Run")
			return TRUE
	if (!in_hands_of(user) || QDELETED(O) || !user.Adjacent(O))
		return TRUE
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = F.get_deck()
	var/denial = deck ? deck.bot_denial(O) : "Nobody answers at the other end."
	if (denial)
		to_chat(user, SPAN_WARNING(denial))
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] holds \the [src] to \the [O]."), SPAN_NOTICE("You hold \the [src] to \the [O]."))
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (!do_after(user, CYBER_BOT_FLASH_TIME, O) || !in_hands_of(user) || QDELETED(O) || QDELETED(F) || !(F in stored_files))
		return TRUE
	deck = F.get_deck()
	if (!deck || deck.bot_denial(O))
		return TRUE
	if (!remove_file(F))
		to_chat(user, SPAN_WARNING("\The [src] is write-protected."))
		return TRUE
	qdel(F)
	deck.plant_bot(O)
	O.add_fingerprint(user)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("\The [O] blinks once and goes on as before."))
	cyber_log("installed a bot on \the [O] from a flash drive.", user, get_turf(O))
	return TRUE

/// Установщик забирают файловым менеджером с вставленной флешки: копии у него нет, он сразу ставится на эту машину.
/obj/item/stock_parts/computer/hard_drive/portable/proc/pull_seeder(datum/computer_file/data/cyber_seeder/F, obj/O, mob/user, datum/computer_file/program/filemanager/PRG)
	set waitfor = FALSE
	if (pulling_seeder)
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/deck = F.get_deck()
	var/denial = deck ? deck.bot_denial(O) : "Nobody answers at the other end."
	if (!denial && read_only)
		denial = "The crystal is write-protected."
	if (denial)
		PRG.error = denial
		SStgui.update_uis(PRG.NM)
		return
	playsound(O, 'sound/machines/twobeep.ogg', 25, TRUE)
	pulling_seeder = TRUE
	// раннер и ИИ работают с машиной издалека: им стоять рядом не нужно
	var/done = !isliving(user) || !user.Adjacent(O) || do_after(user, CYBER_BOT_FLASH_TIME, O)
	pulling_seeder = FALSE
	if (!done || QDELETED(src) || QDELETED(O) || QDELETED(F) || !(F in stored_files) || !(src in O.GetAllContents()))
		return
	deck = F.get_deck()
	if (!deck || deck.bot_denial(O) || !remove_file(F))
		return
	qdel(F)
	deck.plant_bot(O)
	if (isliving(user) && user.Adjacent(O))
		O.add_fingerprint(user)
	playsound(O, 'sound/machines/ping.ogg', 25, TRUE)
	to_chat(user, SPAN_NOTICE("\The [O] blinks once and goes on as before."))
	cyber_log("installed a bot on \the [O] through its file manager.", user, get_turf(O))
	if (!QDELETED(PRG))
		SStgui.update_uis(PRG.NM)

/obj/item/stock_parts/computer/hard_drive/portable
	var/pulling_seeder = FALSE

/datum/nano_module/program/computer_filemanager/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if (action == "PRG_copyfromusb" && ui && !ui.closing && ui.user == usr && ui.status == STATUS_INTERACTIVE && istext(params["name"]))
		var/datum/computer_file/program/filemanager/PRG = program
		var/obj/item/stock_parts/computer/hard_drive/portable/drive = get_portable_drive()
		var/datum/computer_file/data/cyber_seeder/F = drive?.find_file_by_name(params["name"])
		var/obj/O = PRG?.computer?.get_physical_host()
		if (O && istype(F) && F.controller)
			drive.pull_seeder(F, O, ui.user, PRG)
			return TRUE
	return ..()

#undef CYBER_BOT_JACK_TIME
#undef CYBER_BOT_FLASH_TIME


// ===========================================================================
// РАЗДЕЛ «gates»
// ===========================================================================
// ---------------------------------------------------------------------------
// MUTEX -- СЕТЕВЫЕ ДВЕРИ. Над каждым шлюзом корабля стоит блокировка: в Сети она закрывает проход и
// обзор, как закрытая дверь. Открывает её скрипт SUDO -- он есть в любой деке, но в заводском виде не
// подписан ни одним отделом. Подпись вводит вкладка Signatures программы deckware: код отдела с бумаги -> дека
// собирает SUDO заново и с этого момента открывает все шлюзы отдела.
//
//  ЧЬЯ БЛОКИРОВКА -- решают требования самого шлюза (req_access) в момент обращения: каждый доступ
//  принадлежит отделу, список «любой из» открывает код любого из отделов. Поэтому построенный в раунде,
//  перепрошитый или переставленный шлюз сразу ведёт себя правильно. Шлюз без требований -- общий, он
//  открыт всем; с доступом, который кораблю не известен, -- без подписи, его берёт и заводской SUDO.
//  ДВОЙНЫЕ ШЛЮЗЫ -- одна блокировка на оба тайла: открывается и рисуется целиком.
//  КОДЫ новые в каждом раунде, лежат на бумаге в кабинетах глав. Ни у кого из раннеров, включая
//  информационного техника, подписей в начале нет.
//
// Реестр cyber_gates (тайл -> шлюз) ведут сами шлюзы: появились, повернулись, переехали, исчезли.
// ---------------------------------------------------------------------------
#define CYBER_GATE_TIME      (8 SECONDS)     // сколько блокировка остаётся снятой
#define CYBER_GATE_RANGE     3
#define CYBER_GATE_TRIES     3               // неверных кодов подряд до паузы
#define CYBER_GATE_LOCKOUT   (30 SECONDS)
#define CYBER_GATE_UNSIGNED  "---"
#define CYBER_GATE_NEUTRAL   "#9fb2bd"

/// тайл -> шлюз, который его занимает
var/global/list/cyber_gates = list()

/singleton/cyber_gate_dept
	/// код отдела: он же начало кода доступа
	var/id
	var/name
	var/color
	/// где лежит бумага с кодом: первый отсек, который есть на карте
	var/list/offices = list()

/singleton/cyber_gate_dept/engineering
	id = "ENG"
	name = "Engineering"
	color = "#cf9f5c"
	offices = list("/area/crew_quarters/heads/office/ce")
/singleton/cyber_gate_dept/medical
	id = "MED"
	name = "Medical"
	color = "#86d8ac"
	offices = list("/area/crew_quarters/heads/office/cmo")
/singleton/cyber_gate_dept/security
	id = "SEC"
	name = "Security"
	color = "#ff3b30"
	offices = list("/area/crew_quarters/heads/office/hos")
/singleton/cyber_gate_dept/science
	id = "SCI"
	name = "Research"
	color = "#b072d8"
	offices = list("/area/crew_quarters/heads/office/rd")
/singleton/cyber_gate_dept/command
	id = "CMD"
	name = "Command"
	color = "#5aa7ff"
	offices = list("/area/crew_quarters/heads/office/captain")
/singleton/cyber_gate_dept/supply
	id = "SUP"
	name = "Supply"
	color = "#e0c04a"
	offices = list("/area/quartermaster/deckofficer", "/area/quartermaster/office")
/singleton/cyber_gate_dept/service
	id = "SRV"
	name = "Service"
	color = "#8fe02d"
	offices = list("/area/crew_quarters/heads/office/hop")

/proc/cyber_gate_dept(id)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		if (D.id == id)
			return D

/// Отдел, которому принадлежит доступ; CYBER_GATE_UNSIGNED -- кораблю он не известен.
/proc/cyber_access_dept(id)
	var/static/list/known = list()
	var/key = "[id]"
	. = known[key]
	if (.)
		return
	. = CYBER_GATE_UNSIGNED
	var/datum/access/A = get_access_by_id(id)
	switch (A?.region)
		if (ACCESS_REGION_SECURITY)
			. = "SEC"
		if (ACCESS_REGION_MEDBAY)
			. = "MED"
		if (ACCESS_REGION_RESEARCH)
			. = "SCI"
		if (ACCESS_REGION_ENGINEERING)
			. = "ENG"
		if (ACCESS_REGION_COMMAND)
			. = "CMD"
		if (ACCESS_REGION_SUPPLY)
			. = "SUP"
		if (ACCESS_REGION_GENERAL, ACCESS_REGION_SERVICE)
			. = "SRV"
	if (id == access_cmo)      // в реестре доступов главврач числится за командованием
		. = "MED"
	known[key] = .


// ---------------------------------------------------------------------------
// Шлюз: какие тайлы занимает и что требует
// ---------------------------------------------------------------------------
/obj/machinery/door/airlock
	/// тайлы, записанные за шлюзом в cyber_gates: слева направо или снизу вверх
	var/list/cyber_gate_turfs

/// Все тайлы створок. Считаются по ширине и направлению, как это делает сам шлюз в update_bounds().
/obj/machinery/door/airlock/proc/cyber_gate_tiles()
	. = list()
	var/turf/T = loc
	if (!istype(T))
		return
	var/step = get_adjusted_dir(dir)
	for (var/i = 1 to max(1, width))
		if (!T)
			break
		. += T
		T = get_step(T, step)

/// Дверца стоит на краю тайла, а не на нём: блокировки в Сети она не даёт.
/obj/machinery/door/window/cyber_gate_tiles()
	return list()

/obj/machinery/door/airlock/proc/cyber_gate_sync()
	var/list/now = QDELETED(src) ? list() : cyber_gate_tiles()
	for (var/turf/T in cyber_gate_turfs)
		if (!(T in now) && cyber_gates[T] == src)
			cyber_gates -= T
	for (var/turf/T in now)
		cyber_gates[T] = src
	cyber_gate_turfs = now

/obj/machinery/door/airlock/Initialize()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/update_bounds()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/set_dir()
	. = ..()
	if (width > 1)
		cyber_gate_sync()

/obj/machinery/door/airlock/forceMove()      // шаттлы и всё, что двигает шлюз целиком
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/Move()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/Destroy()
	for (var/turf/T in cyber_gate_turfs)
		if (cyber_gates[T] == src)
			cyber_gates -= T
	cyber_gate_turfs = null
	return ..()

/// Чего требует шлюз: список условий, каждое -- список отделов, из которых годится любой.
/// Пусто -- шлюз общий.
/obj/machinery/door/airlock/proc/cyber_gate_need()
	. = list()
	for (var/entry in req_access)
		var/list/any = list()
		for (var/id in (islist(entry) ? entry : list(entry)))
			any |= cyber_access_dept(id)
		if (length(any))
			. += list(any)

/// Отделы, под которые шлюз подписан.
/obj/machinery/door/airlock/proc/cyber_gate_owners()
	. = list()
	for (var/list/any in cyber_gate_need())
		for (var/id in any)
			. |= id


// ---------------------------------------------------------------------------
// Блокировки в Сети
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// шлюз -> до какого времени блокировка снята
	var/list/gate_open = list()
	/// отдел -> код раунда
	var/list/gate_codes

/// Блокировки держат отделы корабля: чужие шлюзы на выездных картах для Сети просто двери.
/singleton/cyber_web/proc/gate_at(turf/T)
	var/obj/machinery/door/airlock/D = cyber_gates[T]
	if (!D)
		return null
	if (QDELETED(D))
		cyber_gates -= T
		return null
	return aboard(T.z) ? D : null

/// Закрыт ли тайл блокировкой прямо сейчас.
/singleton/cyber_web/proc/gate_shut(turf/T)
	var/obj/machinery/door/airlock/D = gate_at(T)
	return D && !(gate_open[D] > world.time) && length(D.cyber_gate_need())

/singleton/cyber_web/proc/open_gate(obj/machinery/door/airlock/D, time = CYBER_GATE_TIME)
	gate_open[D] = max(gate_open[D], world.time + time)
	view_rev++
	addtimer(new Callback(src, PROC_REF(close_gate), D), time + 1)
	refresh_around(get_turf(D))

/singleton/cyber_web/proc/close_gate(obj/machinery/door/airlock/D)
	if (gate_open[D] > world.time)
		return
	gate_open -= D
	view_rev++
	if (!QDELETED(D))
		refresh_around(get_turf(D))

/// Перерисовать Сеть раннерам, которым видно место.
/singleton/cyber_web/proc/refresh_around(turf/T)
	if (!T)
		return
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.leaving && R.z == T.z && get_dist(R, T) <= CYBER_DRAW_MAX + 2)
			R.refresh_view(TRUE)

/singleton/cyber_web/proc/gate_code(id)
	if (!gate_codes)
		gate_codes = list()
		for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
			var/hash = uppertext(md5("[D.id][rand()][world.realtime][rand()]"))
			gate_codes[D.id] = "[D.id]-[copytext(hash, 1, 5)]-[copytext(hash, 5, 9)]"
	return gate_codes[id]

/// Отдел, чей код набран; null -- такого кода нет. Регистр, пробелы и дефисы не важны.
/singleton/cyber_web/proc/dept_by_code(text)
	text = cyber_code_letters(text)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		if (length(text) && text == cyber_code_letters(gate_code(D.id)))
			return D

/proc/cyber_code_letters(text)
	return uppertext(replacetext(replacetext("[text]", "-", ""), " ", ""))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// отдел -> TRUE: подписи, собранные в SUDO
	var/list/gate_keys = list()
	var/gate_tries = 0
	var/gate_lockout = 0

/mob/observer/cyberspace
	var/list/shown_gates = list()
	var/next_gate_bump = 0

/mob/observer/cyberspace/proc/gate_key(id)
	return id == CYBER_GATE_UNSIGNED || has_admin_deck() || (deck && deck.gate_signed(id))

/// null -- подписей раннера хватает; иначе отделы, которых не хватает.
/mob/observer/cyberspace/proc/gate_denial(obj/machinery/door/airlock/D)
	for (var/list/any in D.cyber_gate_need())
		var/fits = FALSE
		for (var/id in any)
			if (gate_key(id))
				fits = TRUE
				break
		if (!fits)
			return jointext(any, " or ")

/// Ближайшая закрытая блокировка: сначала прямо по курсу, затем вокруг.
/mob/observer/cyberspace/proc/gate_ahead()
	var/list/around = list(get_step(src, dir))
	for (var/d in GLOB.cardinal)
		around += get_step(src, d)
	for (var/turf/T in around)
		if (web.gate_shut(T))
			return web.gate_at(T)

/// Снаружи блокировка не пускает никого, даже ключ от ядра; внутри двойного шлюза можно перейти на соседнюю створку.
/mob/observer/cyberspace/cyber_step(direction)
	if (leaving || !client || device_kind == "camera" || world.time < stun_until)
		return ..()
	var/turf/dest = get_step(src, direction)
	var/list/way = list(dest)
	if (direction & (direction - 1))
		way += list(get_step(src, direction & (NORTH | SOUTH)), get_step(src, direction & (EAST | WEST)))
	var/obj/machinery/door/airlock/here = web.gate_at(loc)
	for (var/turf/T in way)
		if (!web.gate_shut(T) || web.gate_at(T) == here)
			continue
		if (web.ice_level(T) && !(core_key() && web.guards[T] == 3))   // сначала лёд, блокировка за ним
			continue
		set_dir(direction)
		bump_gate(T)
		return
	return ..()

/// Упёрся в блокировку: SUDO из деки срабатывает сам, как карта у двери.
/mob/observer/cyberspace/proc/bump_gate(turf/T)
	if (world.time < next_gate_bump)
		return
	next_gate_bump = world.time + 7
	var/image/I = shown_gates[T]
	if (I)
		var/base = I.color
		animate(I, color = "#ffffff", time = 1)
		animate(color = base, time = 5)
	var/singleton/cyber_script/S = GET_SINGLETON(/singleton/cyber_script/sudo)
	if (deck && (S in deck.loaded()))
		run_script(S, T)
	else
		var/obj/machinery/door/airlock/D = web.gate_at(T)
		console_error("MUTEX held by [jointext(D.cyber_gate_owners(), "/")]. No KEYGEN in the deck.")

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_gates)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!tiles_fresh)
		return
	var/list/keep = list()
	for (var/turf/T in visible)
		var/obj/machinery/door/airlock/D = cyber_gates[T] ? web.gate_at(T) : null
		if (!D || web.ice_level(T))
			continue
		keep[T] = TRUE
		var/list/owners = D.cyber_gate_owners()
		var/singleton/cyber_gate_dept/dept = length(owners) ? cyber_gate_dept(owners[1]) : null
		var/shut = web.gate_shut(T)
		var/state = shut ? "gate" : "gate_open"
		if (length(D.cyber_gate_turfs) == 2)
			var/side = (T == D.cyber_gate_turfs[1])
			if (get_adjusted_door_axis(D) == EAST)
				state += side ? "_l" : "_r"
			else
				state += side ? "_b" : "_t"
		var/level = closeness(T) / CYBER_FADE_STEPS
		place(shown_gates, T, T, state, CYBER_LAYER_ICE + 0.1, dept ? dept.color : CYBER_GATE_NEUTRAL, round(shut ? 130 + 125 * level : 70 + 100 * level))
	prune(shown_gates, keep)

/proc/get_adjusted_door_axis(obj/machinery/door/D)
	return D.get_adjusted_dir(D.dir)

/mob/observer/cyberspace/web_examine(turf/T, obj/O, mob/living/carbon/human/H)
	. = ..()
	var/obj/machinery/door/airlock/D = web.gate_at(T)
	if (!D || web.ice_level(T))
		return
	if (!length(D.cyber_gate_need()))
		to_chat(src, SPAN_NOTICE("MUTEX: public, nobody holds it."))
		return
	var/denial = gate_denial(D)
	to_chat(src, SPAN_NOTICE("MUTEX: [web.gate_shut(T) ? "held" : "released"]. Signature: [jointext(D.cyber_gate_owners(), " / ")]. [denial ? "Your KEYGEN is not signed for it." : "Your KEYGEN opens it."]"))


// ---------------------------------------------------------------------------
// SUDO
// ---------------------------------------------------------------------------
/singleton/cyber_script/sudo
	name = "KEYGEN"
	desc = "Releases the MUTEX over an airlock for eight seconds. Out of the box it carries no department signature: recompile it with a department's access code in the Neural Deck Configurator."
	glyph = "btn_script"
	heat = 2
	cooldown = 5
	command = "sudo"
	usage = "keygen"
	hand = "hand_sudo"
	hand_color = "#bfefff"
	aim = "any"
	source = {"/* KEYGEN - releases a MUTEX.
 * Every airlock of the ship holds one. It blocks the way and the view.
 *   keygen        releases the MUTEX in front of you
 *   or throw it at the gate, or just walk into the gate.
 * The gate belongs to the department whose access the airlock asks for.
 * KEYGEN must be signed by that department. Factory build: no signatures.
 * Signing: program "deckware", Signatures, neuroport cable, the department's code.
 * Heads of staff keep the codes on paper in their offices.
 */
if (!signature_ok(gate.owner)) return EACCES;
gate.unlock(8);"}

/singleton/cyber_script/sudo/proc/pick_gate(mob/observer/cyberspace/user, atom/target)
	return target ? user.web.gate_at(get_turf(target)) : user.gate_ahead()

/singleton/cyber_script/sudo/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/sudo/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	return D ? D.cyber_gate_turfs.Copy() : ..()

/singleton/cyber_script/sudo/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	if (!D)
		return "KEYGEN: no MUTEX here."
	var/turf/T = get_turf(D)
	if (T.z != user.z || get_dist(user, T) > CYBER_GATE_RANGE)
		return "KEYGEN: the gate is out of range."
	if (!user.web.gate_shut(T))
		return "KEYGEN: that MUTEX is not held."
	var/denial = user.gate_denial(D)
	if (denial)
		sound_to(user, sound('sound/machines/buzz-sigh.ogg', volume = 18))
		return "KEYGEN: permission denied. Signature required: [denial]."

/singleton/cyber_script/sudo/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	if (!D)
		return
	user.web.open_gate(D)
	var/list/owners = D.cyber_gate_owners()
	var/singleton/cyber_gate_dept/dept = length(owners) ? cyber_gate_dept(owners[1]) : null
	for (var/turf/T in D.cyber_gate_turfs)
		user.cyber_ring(T, dept ? dept.color : CYBER_GATE_NEUTRAL, 2, 6)
	sound_to(user, sound('sound/machines/door_open.ogg', volume = 14))


// ---------------------------------------------------------------------------
// Вкладка Signatures в программе deckware: подписать KEYGEN кодом отдела
// ---------------------------------------------------------------------------
/datum/nano_module/program/cyber_deckware/proc/fill_signatures(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck)
	data["loaded"] = deck.has_line(/singleton/cyber_script/sudo) ? TRUE : FALSE
	data["locked"] = deck.gate_lockout > world.time ? cyber_clock(deck.gate_lockout - world.time) : null
	var/list/rows = list()
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		rows += list(list("id" = D.id, "name" = D.name, "signed" = deck.gate_keys[D.id] ? TRUE : FALSE))
	data["depts"] = rows

/datum/nano_module/program/cyber_deckware/proc/enter_signature(obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	if (deck.gate_lockout > world.time)
		return
	var/text = input(H, "Department access code:", name) as text|null
	if (!text || QDELETED(deck) || get_deck(H) != deck || deck.gate_lockout > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_gate_dept/D = web.dept_by_code(copytext(text, 1, 40))
	var/atom/host = get_host()
	if (!D)
		playsound(host, 'sound/machines/buzz-sigh.ogg', 25, FALSE)
		if (++deck.gate_tries >= CYBER_GATE_TRIES)
			deck.gate_tries = 0
			deck.gate_lockout = world.time + CYBER_GATE_LOCKOUT
		to_chat(H, SPAN_WARNING("Bad signature, build aborted."))
		return
	deck.gate_tries = 0
	deck.gate_keys[D.id] = TRUE
	playsound(host, 'sound/machines/twobeep.ogg', 30, FALSE)
	to_chat(H, SPAN_NOTICE("KEYGEN rebuilt. Signature added: <b><span style='color: [D.color]'>[D.id]</span></b>."))


// ---------------------------------------------------------------------------
// Бумаги с кодами в кабинетах глав
// ---------------------------------------------------------------------------
/hook/roundstart/proc/cyber_place_gate_codes()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		var/code = web.gate_code(D.id)
		var/turf/T = D.paper_spot()
		if (T)
			new /obj/item/paper(T, "\[center\]\[b\][uppertext(D.name)] :: NETWORK ACCESS CODE\[/b\]\[/center\]\[hr\]\[center\]\[large\]\[b\][code]\[/b\]\[/large\]\[/center\]\[hr\]This code signs the access script of a cranial deck for every network gate of the department. Issued to the head of department. Hand it over at your own discretion; whoever knows it can walk your corridors in the network.\[br\]\[br\]\[small\]Entered in the Neural Deck Configurator, tab \"Signatures\", with a neuroport cable connected.\[/small\]", "[D.name] network access code")
		log_debug("Cyberspace gate code [code]: [T ? "paper at [T.x],[T.y],[T.z]" : "no office on this map"].")
	return TRUE

/// Стол в кабинете главы; нет стола -- любое свободное место на полу.
/singleton/cyber_gate_dept/proc/paper_spot()
	for (var/text in offices)
		var/path = text2path(text)
		if (!path)
			continue
		for (var/area/A in world)
			if (A.type != path)
				continue
			var/list/desks = list()
			for (var/obj/structure/table/S in A)
				var/turf/T = get_turf(S)
				if (!(locate(/obj/machinery) in T))
					desks |= T
			if (length(desks))
				return pick(desks)
			for (var/turf/simulated/floor/T in A)
				if (cyber_chair_spot_ok(T))
					return T

#undef CYBER_GATE_TRIES
#undef CYBER_GATE_LOCKOUT
#undef CYBER_GATE_UNSIGNED
#undef CYBER_GATE_NEUTRAL


// ===========================================================================
// РАЗДЕЛ «listen»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРОСЛУШКА. Стоишь на магистрали -- слышишь радиоканал её отдела так, словно на теле надет наушник
// с его ключом: те же имена, языки, помехи телекоммуникаций.
//
// Сделано настоящим радиоприёмником (cyber_tap), который лежит внутри аватара и настроен на частоту
// линии: эфир приходит по штатному пути, поэтому заглушенная связь молчит и здесь.
// Приёмник ничего не передаёт и не шуршит. Слышен он на одном тайле, а живой человек, который
// оказался ровно на нём, лишнего не услышит (cyber_overhears): Сеть экипажу ничего не выдаёт.
// ---------------------------------------------------------------------------
/obj/item/device/radio/cyber_tap
	name = "carrier tap"
	canhear_range = 0
	cell = null
	power_usage = 0
	on = TRUE
	listening = TRUE
	broadcasting = FALSE
	last_radio_sound = INFINITY      // без шороха в реальном мире
	invisibility = INVISIBILITY_ABSTRACT
	simulated = FALSE
	var/mob/observer/cyberspace/owner

/obj/item/device/radio/cyber_tap/Initialize(mapload, freq)
	. = ..()
	owner = loc
	GLOB.listening_objects -= src
	set_frequency(freq)

/obj/item/device/radio/cyber_tap/Destroy()
	owner = null
	return ..()

/obj/item/device/radio/cyber_tap/hear_talk()
	return

/obj/item/device/radio/cyber_tap/emp_act()
	return

/obj/item/device/radio/cyber_tap/receive_range(freq, level)
	if (!owner || owner.leaving || !owner.client || freq != frequency)
		return -1
	var/turf/T = get_turf(src)
	if (!T || (!(0 in level) && !(T.z in level)))
		return -1
	owner.tap_heard = world.time
	for (var/mob/living/L in T)
		if (L.client)
			L.cyber_overhears = world.time
			L.cyber_overhears_freq = freq
	return canhear_range

/mob/living
	/// в этот тик и на этой частоте рядом сработал чужой приёмник раннера
	var/cyber_overhears = -1
	var/cyber_overhears_freq

/mob/living/hear_radio(message, verb = "says", datum/language/language = null, part_a, part_b, part_c, mob/speaker = null, hard_to_hear = 0, vname = "")
	if (cyber_overhears == world.time && !cyber_own_radio(cyber_overhears_freq))
		return
	return ..()

/// Слышит ли человек частоту сам: через любое настоящее радио рядом.
/mob/living/proc/cyber_own_radio(freq)
	var/turf/T = get_turf(src)
	for (var/obj/item/device/radio/R in GLOB.listening_objects)
		var/turf/RT = get_turf(R)
		if (!RT || RT.z != T.z || get_dist(RT, T) > R.canhear_range || R.receive_range(freq, list(T.z)) < 0)
			continue
		if (T in hear(R.canhear_range, RT))
			return TRUE
	return FALSE


/mob/observer/cyberspace
	/// канал -> приёмник
	var/list/taps = list()
	var/tap_heard = -1

/// Подогнать приёмники к магистралям под ногами.
/mob/observer/cyberspace/proc/sync_taps()
	var/list/want = list()
	if (!leaving && client && isturf(loc))
		for (var/datum/cyber_stream/S in web.stream_index[loc])
			want |= S.channel
	for (var/singleton/cyber_channel/C in taps.Copy())
		if (C in want)
			want -= C
			continue
		qdel(taps[C])
		taps -= C
	for (var/singleton/cyber_channel/C in want)
		taps[C] = new /obj/item/device/radio/cyber_tap(src, C.freq)

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving)
		sync_taps()

/mob/observer/cyberspace/Destroy()
	for (var/singleton/cyber_channel/C in taps)
		qdel(taps[C])
	taps.Cut()
	return ..()

/// Языки у аватара те же, что у тела: чужую речь он понимает не лучше.
/mob/observer/cyberspace/say_understands(mob/other, datum/language/speaking = null)
	if (body)
		return body.say_understands(other, speaking)
	return ..()

/mob/observer/cyberspace/Login()
	..()
	if (body)
		languages = body.languages?.Copy()


// ===========================================================================
// РАЗДЕЛ «protocols»
// ===========================================================================
// ---------------------------------------------------------------------------
// ПРОТОКОЛЫ -- самый дорогой код деки. Как и прочий код («payloads»), протокол одноразовый: копию
// собирает ботнет в программе botctl, но труда она стоит в разы больше, а дека держит только одну.
//
// Протокол ложится на УЖЕ ВЗЛОМАННОЕ устройство (живое соединение, снятый файрвол или прокси на нём) и
// бьёт через него по реальному миру: по всему отсеку, где устройство стоит.
//   INSIGHT      APC, консоль  каждая лампа отсека вспыхивает как светошумовая граната;
//   DRUZHBA      APC           весь заряд батареи -- разрядом в указанный тайл («aimed»);
//   ICARUS       APC           гравитация пропадает на восемь секунд и возвращается рывком;
//   LIMELIGHT    камера        раннер садится в неё и стреляет слабым лазером («aimed»);
//   HOSPITALITY  шлюз, APC     все двери отсека захлопываются и встают на болты;
//   WINTER       пульт воздуха отсек вымораживает.
//
// Новый протокол: подтип /singleton/cyber_script/protocol с командой, списком hosts и fire().
// ---------------------------------------------------------------------------
#define CYBER_PROTOCOL_WINDUP   14            // от запуска до удара
#define CYBER_PROTOCOL_WORK     9000          // TFLOPS x с
#define CYBER_FLASH_RANGE       7
#define CYBER_ICARUS_TIME       (8 SECONDS)
#define CYBER_HOLD_TIME         (45 SECONDS)
#define CYBER_WINTER_TEMP       (T0C - 45)

/singleton/cyber_script
	/// только у ИИ («ai_scripts»): ботнет такое не собирает
	var/ai_only = FALSE

/singleton/cyber_script/protocol
	heat = 45
	cooldown = 60 SECONDS
	aim = "device"
	hand = "hand_protocol"
	hand_color = "#ffd23a"
	stock_max = 1
	build_work = CYBER_PROTOCOL_WORK
	/// на чём запускается и как это назвать в отказе
	var/list/hosts = list(/obj/machinery/power/apc)
	var/host_name = "an APC"
	/// надпись раннеру
	var/title
	/// нужно ли взламывать цель заранее
	var/needs_hack = TRUE

/singleton/cyber_script/protocol/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/protocol/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isobj(target) || !is_type_in_list(target, hosts))
		return "[name] runs on [host_name]."
	if (needs_hack && !user.has_hacked(target))
		return "[name]: that device is not yours yet. Hack it first."
	var/turf/T = get_turf(target)
	if (!T || T.z != user.z || get_dist(user, T) > CYBER_PROXY_RANGE)
		return "[name]: the device is out of range."
	return denial(target, T.loc)

/// Дополнительные условия: текст отказа или null.
/singleton/cyber_script/protocol/proc/denial(obj/O, area/A)
	return null

/singleton/cyber_script/protocol/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/area/A = T.loc
	cyber_log("ran the [name] protocol on \the [target] in [A.name].", user, T)
	user.cyber_title(name, title, hand_color, 26)
	user.data_stream_fx(T, hand_color, 9)
	user.cyber_shake(4, 8)
	user.lens_kick(1.9, 10)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 4, 6)
		R.cyber_ring(T, "#ffffff", 12, 16)
	sound_to(user, sound('sound/machines/warning-buzzer.ogg', volume = 25))
	cyber_malfunction_fx(target, hand_color)
	addtimer(new Callback(src, PROC_REF(strike), target, T, A), CYBER_PROTOCOL_WINDUP)

/singleton/cyber_script/protocol/proc/strike(obj/O, turf/T, area/A)
	if (!QDELETED(O))
		fire(O, get_turf(O) || T, A)

/singleton/cyber_script/protocol/proc/fire(obj/O, turf/T, area/A)
	return

/// Живые люди и звери отсека.
/proc/cyber_area_mobs(area/A)
	. = list()
	for (var/mob/living/M in GLOB.alive_mobs)
		if (get_area(M) == A && M.stat != DEAD)
			. += M


// ---------------------------------------------------------------------------
// INSIGHT
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/insight
	schematic_weight = 4
	schematic_power = 50
	name = "INSIGHT"
	desc = "Protocol. Needs a hacked APC or console. Every lamp of the compartment goes off like a flashbang."
	command = "insight"
	hand = "hand_insight"
	usage = "insight &lt;NID&gt;"
	title = "LET THERE BE LIGHT"
	hosts = list(/obj/machinery/power/apc, /obj/machinery/computer)
	host_name = "an APC or a console"
	hand_color = "#fff6c8"
	source = {"/* INSIGHT - protocol, one-shot.
 * Dumps the whole lighting bus into the lamps at once.
 *   insight <NID>     hacked APC or console
 * Every working lamp of the compartment bursts like a flashbang.
 * Covered eyes and ears help. Your own body is not exempt.
 */
for (l = area->lamps; l; l = l->next) l->power = INT_MAX;"}

/singleton/cyber_script/protocol/insight/fire(obj/O, turf/T, area/A)
	var/list/lamps = list()
	for (var/obj/machinery/light/L in A)
		if (L.on && L.get_status() == LIGHT_OK)
			lamps += L
	var/list/struck = list()             // человек -> ближайшая к нему лампа: одна вспышка на человека
	for (var/obj/machinery/light/L in lamps)
		var/turf/LT = get_turf(L)
		new /obj/effect/smoke/illumination(LT, 5, CYBER_FLASH_RANGE + 2, 1, "#ffffff")
		cyber_sparks(L, 2)
		for (var/mob/living/carbon/M in viewers(CYBER_FLASH_RANGE, LT))
			if (!struck[M] || get_dist(M, LT) < get_dist(M, struck[M]))
				struck[M] = LT
	if (!length(lamps))
		return
	var/obj/item/grenade/flashbang/bomb = new (T)
	bomb.set_invisibility(INVISIBILITY_ABSTRACT)
	for (var/mob/living/carbon/M in struck)
		bomb.forceMove(struck[M])        // звук и сила вспышки -- от лампы над головой
		bomb.bang(struck[M], M)
	qdel(bomb)
	for (var/obj/machinery/light/L in lamps)
		if (prob(35))
			L.broken()


// ---------------------------------------------------------------------------
// DRUZHBA
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba
	schematic_weight = 4
	schematic_power = 50
	name = "DRUZHBA"
	desc = "Protocol. Needs a hacked APC. Arcs the whole cell into the tile you point at. The fuller the cell, the warmer the hug."
	command = "druzhba"
	hand = "hand_friendship"
	usage = "druzhba &lt;NID&gt;"
	title = "REACHING OUT"
	hand_color = "#7ad8ff"
	source = {"/* DRUZHBA - protocol, one-shot.
 * Shorts the cell of a power node to a place of your choice.
 *   druzhba <NID>  hacked APC, then point
 * Reach: seven metres, line of sight. The cell is left empty.
 * It hums while it waits. It does not wait long, and then it chooses.
 */
spot = cursor(apc, 7) ?: nearest(apc, 7); arc(apc->cell, spot); apc->cell->charge = 0;"}

/singleton/cyber_script/protocol/druzhba/denial(obj/O, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || cell.charge < 100)
		return "[name]: the cell is flat, there is nothing to share."

// ---------------------------------------------------------------------------
// ICARUS
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/icarus
	schematic_weight = 4
	schematic_power = 50
	name = "ICARUS"
	desc = "Protocol. Needs a hacked APC. Switches the compartment's gravity off for eight seconds, then back on, all at once."
	command = "icarus"
	hand = "hand_icarus"
	usage = "icarus &lt;NID&gt;"
	title = "UP WE GO"
	hand_color = "#ffb45a"
	source = {"/* ICARUS - protocol, one-shot.
 *   icarus <NID>      hacked APC
 * Local gravity plates go to zero for eight seconds.
 * Then everybody lands. Magboots keep their owner on the floor.
 */
plates->g = 0; sleep(8); plates->g = 3 * G;"}

/singleton/cyber_script/protocol/icarus/denial(obj/O, area/A)
	if (!A.has_gravity)
		return "[name]: there is no gravity to take away."

/singleton/cyber_script/protocol/icarus/fire(obj/O, turf/T, area/A)
	A.gravitychange(FALSE)
	playsound(T, 'sound/effects/EMPulse.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		if (!M.Check_Shoegrip())
			to_chat(M, SPAN_DANGER("The deck lets go of you!"))
			M.throw_at(get_edge_target_turf(M, pick(GLOB.alldirs)), rand(1, 3), 1)
	addtimer(new Callback(src, PROC_REF(land), A, T), CYBER_ICARUS_TIME)

/singleton/cyber_script/protocol/icarus/proc/land(area/A, turf/T)
	A.gravitychange(TRUE)
	playsound(T, 'sound/effects/bang.ogg', 80, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		if (M.Check_Shoegrip())
			continue
		to_chat(M, SPAN_DANGER("Gravity comes back three times over and slams you into the deck!"))
		M.apply_damage(rand(12, 20), DAMAGE_BRUTE, pick(BP_ALL_LIMBS))
		M.Weaken(4)
		if (M.client)
			shake_camera(M, 6, 2)


// ---------------------------------------------------------------------------
// HOSPITALITY
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/hospitality
	schematic_weight = 4
	schematic_power = 50
	name = "HOSPITALITY"
	desc = "Protocol. Needs a hacked airlock or APC. All airlocks around the compartment slam shut and bolt for forty-five seconds, safeties off."
	command = "hospitality"
	hand = "hand_hospitality"
	usage = "hospitality &lt;NID&gt;"
	title = "STAY A WHILE"
	hosts = list(/obj/machinery/power/apc, /obj/machinery/door/airlock)
	host_name = "an airlock or an APC"
	hand_color = "#ff8a3a"
	source = {"/* HOSPITALITY - protocol, one-shot.
 *   hospitality <NID> hacked airlock or APC
 * Every airlock in or next to the compartment closes and bolts.
 * Sensors are ignored: whoever stands in a doorway regrets it.
 * The bolts let go in forty-five seconds.
 */
for (d = doors; *d; d++) { slam(*d); bolt(*d); }"}

/singleton/cyber_script/protocol/hospitality/fire(obj/O, turf/T, area/A)
	var/list/doors = list()
	for (var/turf/F in A)                 // двери самого отсека и те, что стоят на его границе
		var/obj/machinery/door/airlock/D = cyber_gates[F]
		if (D)
			doors |= D
		for (var/dir in GLOB.cardinal)
			D = cyber_gates[get_step(F, dir)]
			if (D)
				doors |= D
	for (var/obj/machinery/door/airlock/D in doors)
		if (QDELETED(D) || D.locked)
			continue
		D.cyber_slam(CYBER_HOLD_TIME)

/obj/machinery/door/airlock/proc/cyber_slam(time)
	set waitfor = FALSE
	var/was_safe = safe
	safe = FALSE
	if (!density)
		close(TRUE)
	safe = was_safe
	if (QDELETED(src) || !lock(TRUE))
		return
	cyber_malfunction_fx(src, "#ff8a3a")
	addtimer(new Callback(src, PROC_REF(unlock), TRUE), time)


// ---------------------------------------------------------------------------
// WINTER
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/winter
	schematic_weight = 4
	schematic_power = 50
	name = "WINTER"
	desc = "Protocol. Needs a hacked air alarm. Drops the air of the compartment to forty-five below zero in one breath."
	command = "winter"
	hand = "hand_winter"
	usage = "winter &lt;NID&gt;"
	title = "DRESS WARM"
	hosts = list(/obj/machinery/alarm)
	host_name = "an air alarm"
	hand_color = "#d8f4ff"
	source = {"/* WINTER - protocol, one-shot.
 *   winter <NID>      hacked air alarm
 * Every heat pump of the compartment runs backwards at once.
 * -45 C. The air itself stays breathable. Radiators win it back in time.
 */
setpoint = -45; while (temp > setpoint) pump(HEAT, OUT);"}

/// Довести воздух отсека до нужной температуры: cold -- остудить, иначе нагреть.
/singleton/cyber_script/protocol/winter/proc/set_air(area/A, goal, cold, haze, haze_time, haze_color)
	var/list/done = list()
	for (var/turf/simulated/F in A)
		if (F.density)
			continue
		var/datum/gas_mixture/G = F.return_air()
		if (G && !done[G])
			done[G] = TRUE
			if (cold ? G.temperature > goal : G.temperature < goal)
				G.temperature = goal
				G.update_values()
		if (prob(haze))
			new /obj/effect/smoke/illumination(F, haze_time, 2, 0.4, haze_color)

/singleton/cyber_script/protocol/winter/fire(obj/O, turf/T, area/A)
	set_air(A, CYBER_WINTER_TEMP, TRUE, 12, 30, "#bfe8ff")
	playsound(T, 'sound/effects/glass_crack1.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		to_chat(M, SPAN_DANGER("The vents inhale. Frost runs across the walls and your breath freezes in front of you!"))
		if (iscarbon(M))
			M.bodytemperature = max(M.bodytemperature - 40, 200)


#undef CYBER_PROTOCOL_WINDUP
#undef CYBER_FLASH_RANGE
#undef CYBER_ICARUS_TIME
#undef CYBER_HOLD_TIME
#undef CYBER_WINTER_TEMP


// ===========================================================================
// РАЗДЕЛ «chipset»
// ===========================================================================
// ---------------------------------------------------------------------------
// ЧИПСЕТ -- имплант в голову с двумя гнёздами под чипы. Стоит рядом с кибердекой и глазами (свой слот).
// Кнопка импланта: чип в активной руке -- вставить, рука свободна -- вынуть.
//
// Новый вид чипа: подтип /obj/item/cyber_chip, действие -- в on_insert()/on_eject().
//
// ЧИП НАВЫКА. Поднимает один навык до «тренированного». Навык и так не ниже -- чип ничего не меняет.
//   1. образ навыка лежит в ядре отдела: операция SKILLS у ядра (корень или ключ от ядра) кладёт его
//      в кэш деки;
//   2. deckware пишет образ из кэша на дискету (.SKI; образ, в отличие от скриптов, копируется);
//   3. программа "chipburn" прошивает им пустой чип: дискета в компьютере или в руке, чип в другой руке;
//   4. чип -- в гнездо чипсета.
// Образ, который пишет ИИ (SKILL в «ai_seize»), снят с энграммы живого человека и учит до его уровня
// (и не только: «ai_trojan»).
// Энграмма на чипе -- «engram».
// Новый навык: подтип /singleton/cyber_skill_image.
// ---------------------------------------------------------------------------
#define CYBER_CHIP_SLOTS   2
#define CYBER_BURN_TIME    (6 SECONDS)

/obj/item/organ/internal/augment/active/chipset
	name = "chipset"
	desc = "A cranial socket array with two bays for neural chips. What it does depends on what you put in."
	action_button_name = "Chip bays"
	icon = CYBER_ITEM_ICON
	icon_state = "chipset"
	default_action_type = /datum/action/item_action/organ/augment/cyber
	augment_slots = AUGMENT_FLUFF                              // AUGMENT_HEAD занят кибердекой
	augment_flags = AUGMENT_BIOLOGICAL | AUGMENT_SCANNABLE
	origin_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_BIO = 2)
	var/list/chips = list()
	var/busy = FALSE
	/// TRUE -- чипы на миг молчат: спрашиваем собственный навык человека
	var/quiet = FALSE

/obj/item/organ/internal/augment/active/chipset/onInstall()
	..()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_insert(owner)

/obj/item/organ/internal/augment/active/chipset/onRemove()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_eject(owner)
	..()

/obj/item/organ/internal/augment/active/chipset/Destroy()
	for (var/obj/item/cyber_chip/C in chips)
		C.on_eject(owner)
	QDEL_NULL_LIST(chips)
	return ..()

/obj/item/organ/internal/augment/active/chipset/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		var/list/names = list()
		for (var/obj/item/cyber_chip/C in chips)
			names += C.name
		to_chat(user, SPAN_NOTICE("[length(chips)] of [CYBER_CHIP_SLOTS] bays taken[length(names) ? ": [english_list(names)]" : ""]."))

/obj/item/organ/internal/augment/active/chipset/activate()
	if (busy || !can_activate() || !ishuman(owner))
		return
	var/mob/living/carbon/human/H = owner
	var/obj/item/cyber_chip/held = H.get_active_hand()
	busy = TRUE
	if (istype(held))
		insert_chip(held, H)
	else
		eject_menu(H)
	busy = FALSE

/obj/item/organ/internal/augment/active/chipset/proc/insert_chip(obj/item/cyber_chip/C, mob/living/carbon/human/H)
	if (length(chips) >= CYBER_CHIP_SLOTS)
		to_chat(H, SPAN_WARNING("Both chip bays are taken."))
		return
	H.visible_message(SPAN_NOTICE("[H] tilts their head and slides \a [C] into a socket behind the ear."), SPAN_NOTICE("You slide \the [C] into a free bay..."))
	if (!do_after(H, 2 SECONDS, C) || owner != H || length(chips) >= CYBER_CHIP_SLOTS || C.loc != H)
		return
	if (!H.unEquip(C, src))
		return
	chips += C
	update_icon()
	C.on_insert(H)
	playsound(H, 'sound/machines/twobeep.ogg', 20, TRUE)

/obj/item/organ/internal/augment/active/chipset/proc/eject_menu(mob/living/carbon/human/H)
	if (!length(chips))
		to_chat(H, SPAN_WARNING("The bays are empty. Hold a chip to insert it."))
		return
	var/list/options = list()
	var/list/by_name = list()
	for (var/obj/item/cyber_chip/C in chips)
		var/label = C.name
		if (by_name[label])
			label = "[label] (2)"
		var/image/face = image(C.icon, C.icon_state)
		face.overlays = C.overlays
		options[label] = face
		by_name[label] = C
	var/choice = show_radial_menu(H, H, options, tooltips = TRUE)
	var/obj/item/cyber_chip/C = choice ? by_name[choice] : null
	if (!C || !(C in chips) || owner != H || H.incapacitated())
		return
	chips -= C
	update_icon()
	C.on_eject(H)
	H.put_in_hands(C)
	H.visible_message(SPAN_NOTICE("[H] pops a chip out from behind their ear."), SPAN_NOTICE("You eject \the [C]."))


// ---------------------------------------------------------------------------
// Чипы
// ---------------------------------------------------------------------------
/obj/item/cyber_chip
	name = "neural chip"
	desc = "A sliver of memory for a cranial chipset."
	icon = CYBER_ITEM_ICON
	icon_state = "neurochip_blank"
	w_class = ITEM_SIZE_TINY

/obj/item/cyber_chip/proc/on_insert(mob/living/carbon/human/H)
	return

/obj/item/cyber_chip/proc/on_eject(mob/living/carbon/human/H)
	return

/obj/item/cyber_chip/skill
	name = "blank skill chip"
	desc = "An empty skill chip. It needs a skill image, burned in with the chipburn program."
	var/singleton/cyber_skill_image/skill
	/// до какого уровня поднимает; образ от ИИ -- до предела
	var/teaches = SKILL_TRAINED

/obj/item/cyber_chip/skill/proc/burn(singleton/cyber_skill_image/S, new_level = SKILL_TRAINED)
	skill = S
	teaches = new_level
	update_icon()
	SetName("skill chip ([S.name])")
	desc = "A burned skill chip: [S.name]. In a cranial chipset it brings that skill up to a trained level."
	if (teaches > SKILL_TRAINED)
		SetName("skill chip ([S.name], unbound)")
		desc = "A burned skill chip: [S.name]. There is more on it than a person could learn in one life."

/obj/item/cyber_chip/skill/on_insert(mob/living/carbon/human/H)
	if (!istype(H))
		return
	if (!skill)
		to_chat(H, SPAN_WARNING("The chip is blank."))
		return
	var/obj/item/organ/internal/augment/active/chipset/set_in = loc
	var/own = teaches
	if (istype(set_in))
		set_in.quiet = TRUE
		own = H.get_skill_value(skill.skill)
		set_in.quiet = FALSE
	H.skillset?.on_levels_change()
	if (own < teaches)
		to_chat(H, SPAN_NOTICE("Someone else's habits settle into your hands. <b>[skill.name]</b>: [teaches > SKILL_TRAINED ? "mastered" : "trained"]."))
	else
		to_chat(H, SPAN_NOTICE("The chip has nothing to teach you about [lowertext(skill.name)]."))

/obj/item/cyber_chip/skill/on_eject(mob/living/carbon/human/H)
	if (istype(H) && skill)
		H.skillset?.on_levels_change()

/// До какого уровня чипы поднимают навык; 0 -- не поднимают.
/mob/living/carbon/human/proc/cyber_chip_teaches(skill_path)
	var/obj/item/organ/internal/augment/active/chipset/C = locate() in internal_organs
	if (!C || C.quiet || C.is_broken())
		return 0
	. = 0
	for (var/obj/item/cyber_chip/skill/S in C.chips)
		if (S.skill && S.skill.skill == skill_path)
			. = max(., S.teaches)

/datum/skillset/get_value(skill_path)
	. = ..()
	if (. < SKILL_MASTER)
		var/mob/living/carbon/human/H = owner
		if (istype(H))
			return max(., H.cyber_chip_teaches(skill_path))


// ---------------------------------------------------------------------------
// Образы навыков
// ---------------------------------------------------------------------------
/singleton/cyber_skill_image
	/// имя в консоли и на лепестке
	var/id
	var/name
	var/skill
	/// из чьего ядра скачивается
	var/dept

/singleton/cyber_skill_image/proc/dept_color()
	var/singleton/cyber_gate_dept/D = cyber_gate_dept(dept)
	return D ? D.color : CYBER_COLOR_NODE

#define CYBER_SKILL(TYPE, DEPT, ID, NAME, SKILL) /singleton/cyber_skill_image/##TYPE { id = ID; name = NAME; dept = DEPT; skill = SKILL }
CYBER_SKILL(construction, "ENG", "construction", "Construction", SKILL_CONSTRUCTION)
CYBER_SKILL(electrical, "ENG", "electrical", "Electrical Engineering", SKILL_ELECTRICAL)
CYBER_SKILL(atmos, "ENG", "atmos", "Atmospherics", SKILL_ATMOS)
CYBER_SKILL(engines, "ENG", "engines", "Engines", SKILL_ENGINES)
CYBER_SKILL(eva, "ENG", "eva", "Extra-vehicular Activity", SKILL_EVA)
CYBER_SKILL(medical, "MED", "medicine", "Medicine", SKILL_MEDICAL)
CYBER_SKILL(anatomy, "MED", "anatomy", "Anatomy", SKILL_ANATOMY)
CYBER_SKILL(chemistry, "MED", "chemistry", "Chemistry", SKILL_CHEMISTRY)
CYBER_SKILL(virology, "MED", "virology", "Virology", SKILL_VIROLOGY)
CYBER_SKILL(combat, "SEC", "combat", "Close Combat", SKILL_COMBAT)
CYBER_SKILL(weapons, "SEC", "weapons", "Weapons Expertise", SKILL_WEAPONS)
CYBER_SKILL(forensics, "SEC", "forensics", "Forensics", SKILL_FORENSICS)
CYBER_SKILL(devices, "SCI", "devices", "Complex Devices", SKILL_DEVICES)
CYBER_SKILL(science, "SCI", "science", "Science", SKILL_SCIENCE)
CYBER_SKILL(computer, "SCI", "computers", "Information Technology", SKILL_COMPUTER)
CYBER_SKILL(mech, "SCI", "exosuits", "Exosuit Operation", SKILL_MECH)
CYBER_SKILL(pilot, "CMD", "pilot", "Piloting", SKILL_PILOT)
CYBER_SKILL(bureaucracy, "CMD", "bureaucracy", "Bureaucracy", SKILL_BUREAUCRACY)
CYBER_SKILL(finance, "CMD", "finance", "Finance", SKILL_FINANCE)
CYBER_SKILL(hauling, "CMD", "hauling", "Athletics", SKILL_HAULING)
CYBER_SKILL(cooking, "CMD", "cooking", "Cooking", SKILL_COOKING)
CYBER_SKILL(botany, "CMD", "botany", "Botany", SKILL_BOTANY)
#undef CYBER_SKILL

/singleton/cyber_root_op/skills
	id = "skills"
	name = "Skill images"
	desc = "download a skill image from the department's training base into the deck cache"
	heat = 12
	cooldown = 45 SECONDS
	usage = "skills &lt;skill&gt;"

/singleton/cyber_root_op/skills/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	var/list/options = list()
	var/singleton/cyber_skill_image/pick
	for (var/singleton/cyber_skill_image/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_skill_image))
		if (S.dept != F.dept)
			continue
		options[S.id] = "petal_chip"
		if (length(args_list) && lowertext(args_list[1]) == S.id)
			pick = S
	if (!length(options))
		C.console_error("[F.name] keeps no training base.")
		return FALSE
	if (!pick)
		C.console_print("TRAINING BASE: [jointext(options, ", ")]", F.color)
		C.open_petals(F.core, options, F.color, new Callback(C, TYPE_PROC_REF(/mob/observer/cyberspace, skill_petal), F), TRUE)
		return FALSE
	if (!C.deck)
		return FALSE
	if (pick in C.deck.loot)
		C.console_error("That image is already in the deck cache.")
		return FALSE
	if (length(C.deck.loot) >= C.deck.loot_max)
		C.console_error("The deck cache is full.")
		return FALSE
	C.deck.loot += pick
	C.data_stream_fx(F.core, F.color, 8)
	C.console_print("IMAGE CACHED: [pick.name]. Write it to a disk in deckware, then burn a blank chip with chipburn.", F.color)
	return TRUE

/mob/observer/cyberspace/proc/skill_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (!leaving)
		console_run(sysop ? list("skills", F.dept, id) : list("skills", id))

/datum/computer_file/data/cyber_skill_file
	filetype = "SKI"
	size = 6
	read_only = TRUE
	do_not_edit = TRUE
	var/image_type
	var/teaches = SKILL_TRAINED
	/// ИИ, который это записал
	var/mob/living/silicon/ai/author

/datum/computer_file/data/cyber_skill_file/clone(rename = 0)
	var/datum/computer_file/data/cyber_skill_file/F = ..()
	F.image_type = image_type
	F.teaches = teaches
	F.author = author
	return F

/datum/computer_file/data/cyber_skill_file/calculate_size()
	size = initial(size)

/// level выше «тренированного» и source -- с энграммы («engram»); без них -- образ из ядра отдела.
/proc/cyber_skill_file(singleton/cyber_skill_image/S, level = SKILL_TRAINED, mob/living/silicon/ai/author, source)
	var/datum/computer_file/data/cyber_skill_file/F = new
	F.image_type = S.type
	F.author = author
	F.teaches = max(level, SKILL_TRAINED)
	F.filename = "[source ? "mind" : "skill"]_[S.id]"
	F.stored_data = "\[b\]SKILL IMAGE: [S.name]\[/b\]\[br\]Source: [source || "[S.dept] training base"].\[br\]Burn it into a blank skill chip with chipburn."
	return F


// ---------------------------------------------------------------------------
// Программа "chipburn": образ -> пустой чип. Дека не нужна.
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_chipburn
	filename = "chipburn"
	filedesc = "Neural Chip Writer"
	extended_desc = "Burns skill images into blank neural chips. Put the data crystal into the computer and hold the chip to the reader."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "disk"
	size = 4
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware/chipburn
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware/chipburn
	name = "Neural Chip Writer"
	template = "mods-cyber_chipburn.tmpl"
	ui_height = 420
	needs_deck = FALSE
	var/burning = FALSE

/mob/living/carbon/human/proc/held_blank_chip()
	for (var/obj/item/cyber_chip/skill/C in list(get_active_hand(), get_inactive_hand()))
		if (!C.skill)
			return C

/datum/nano_module/program/cyber_deckware/chipburn/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = istype(H) ? H.cyber_data_disk(get_host()) : null
	data["disk"] = drive ? drive.name : null
	data["chip"] = (istype(H) && H.held_blank_chip()) ? TRUE : FALSE
	data["burning"] = burning
	var/list/images = list()
	for (var/datum/computer_file/data/cyber_skill_file/F in drive?.stored_files)
		var/singleton/cyber_skill_image/S = GET_SINGLETON(F.image_type)
		if (S)
			images += list(list("uid" = F.uid, "file" = "[F.filename].[F.filetype]", "name" = S.name, "dept" = S.dept))
	data["images"] = images

/datum/nano_module/program/cyber_deckware/chipburn/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	if (href_list["act"] != "burn" || burning || !istype(H) || H.incapacitated())
		return TOPIC_REFRESH
	var/atom/host = get_host()
	var/obj/item/cyber_chip/skill/C = H.held_blank_chip()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = H.cyber_data_disk(host)
	if (!C || !drive || !host)
		return TOPIC_REFRESH
	var/uid = text2num(href_list["uid"])
	for (var/datum/computer_file/data/cyber_skill_file/F in drive.stored_files)
		if (F.uid == uid)
			burn_chip(C, GET_SINGLETON(F.image_type), H, host, F.teaches, F.author)
			break
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_deckware/chipburn/proc/burn_chip(obj/item/cyber_chip/skill/C, singleton/cyber_skill_image/S, mob/living/carbon/human/H, atom/host, level = SKILL_TRAINED, mob/living/silicon/ai/author)
	set waitfor = FALSE
	if (!S)
		return
	burning = TRUE
	H.visible_message(SPAN_NOTICE("[H] holds \the [C] to the reader of \the [host]."), SPAN_NOTICE("Writing <b>[S.name]</b>. Hold the chip still."))
	playsound(host, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (do_after(H, CYBER_BURN_TIME, C) && !QDELETED(C) && !C.skill && C.loc == H && !QDELETED(host))
		C.burn(S, level)
		C.author = author
		playsound(host, 'sound/machines/ping.ogg', 30, TRUE)
		to_chat(H, SPAN_NOTICE("Chip burned: <b>[S.name]</b>."))
	burning = FALSE


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/datum/gear/augment/chipset
	display_name = "chipset"
	path = /obj/item/organ/internal/augment/active/chipset
	cost = 3

/obj/item/device/augment_implanter/chipset
	augment = /obj/item/organ/internal/augment/active/chipset
	instant = TRUE

/datum/design/item/mechfab/augment/cyber_chipset
	name = "Chipset"
	id = "augment_cyber_chipset"
	build_path = /obj/item/organ/internal/augment/active/chipset
	req_tech = list(TECH_DATA = 3, TECH_MAGNET = 3, TECH_BIO = 2)
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 500)

/datum/design/item/cyber_skill_chip
	name = "blank skill chip"
	id = "cyber_skill_chip"
	req_tech = list(TECH_DATA = 3)
	materials = list(MATERIAL_STEEL = 200, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 100)
	build_path = /obj/item/cyber_chip/skill

/singleton/hierarchy/supply_pack/science/cyber_chips
	name = "Neural - Chipset and blank skill chips"
	contains = list(/obj/item/device/augment_implanter/chipset, /obj/item/cyber_chip/skill = 4)
	cost = 40
	containername = "neural chip crate"

#undef CYBER_CHIP_SLOTS
#undef CYBER_BURN_TIME


// ===========================================================================
// РАЗДЕЛ «backdoor_flesh»
// ===========================================================================
// ---------------------------------------------------------------------------
// БЭКДОР В ПРОТЕЗЕ. Когда лёд человека сломан, у каждого его импланта есть лепесток backdoor (дека должна держать
// скрипт BACKDOOR). Устройство-бэкдор открывает меню; этот проще и злее: выключает железо на тот же
// срок, что и shutdown в Сети, -- рука роняет оружие, нога подгибается, глаза гаснут.
//
// Когда он сработает, решают при закладке:
//   by hand      Trigger Backdoor в реальном мире, в девяти тайлах;
//   gun drawn    сам: в руках огнестрел и намерение -- вред;
//   badly hurt   сам: здоровья меньше половины;
//   coming back  сам: человек вышел из отсека, где его взломали, и вернулся.
// Хватает его на CYBER_FLESH_CHARGES срабатывания, между ними CYBER_FLESH_REST. Бэкдор живёт в самом протезе: пересадили
// руку -- пересадили и его.
//
// НАЙТИ. Человек чувствует только сами сбои. Стол реконфигурации показывает чужой код в железе и
// вырезает его; при этом выходит на свет подпись деки (та же, что на шрамах TAPEWORM). Ещё его стирают
// антивирус и SCRUB.
//
// ПЕРЕДАТЬ. Любой бэкдор можно выписать из deckware на дискету ключом .KEY. Кто установит ключ в свою деку, тому
// бэкдор и служит; у прежнего хозяина он пропадает.
// ---------------------------------------------------------------------------
#define CYBER_FLESH_CHARGES  3
#define CYBER_FLESH_REST     (45 SECONDS)
#define CYBER_FLESH_TICK     (1 SECOND)
#define CYBER_FLESH_COLOR    "#e6bc46"

/obj/item/organ
	/// чужой код в этом железе
	var/datum/cyber_backdoor/flesh/cyber_foreign

/obj/item/organ/Destroy()
	QDEL_NULL(cyber_foreign)
	return ..()

/mob/living/carbon/human/proc/cyber_foreign_code(obj/item/organ/O)
	return O.owner == src ? O.cyber_foreign : null

/datum/cyber_backdoor/flesh
	/// "by hand" / "gun drawn" / "badly hurt" / "coming back"
	var/mode = "by hand"
	var/charges = CYBER_FLESH_CHARGES
	var/ready_at = 0
	/// отсек, в котором человека взломали
	var/area/room
	var/was_out = FALSE

/datum/cyber_backdoor/flesh/Destroy()
	var/obj/item/organ/O = target
	if (istype(O) && O.cyber_foreign == src)
		O.cyber_foreign = null
	room = null
	return ..()

/datum/cyber_backdoor/flesh/label()
	var/obj/item/organ/O = target
	return O.owner ? "[O.cyber_place()] of [O.owner.name]" : O.name

/datum/cyber_backdoor/flesh/activate(mob/living/carbon/human/H)
	if (ready_at > world.time)
		to_chat(H, SPAN_WARNING("The backdoor is still catching its breath ([round((ready_at - world.time) / 10)]s)."))
		return
	if (fire())
		deck.add_heat(8)
		sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 35))
	else
		to_chat(H, SPAN_WARNING("The backdoor answers, and nothing happens."))

/// Погасить железо. TRUE -- вышло.
/datum/cyber_backdoor/flesh/proc/fire()
	var/obj/item/organ/O = target
	if (QDELETED(O) || !O.owner || O.owner.stat == DEAD || O.cyber_off())
		return FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(O)
	if (!T || !web.ntnet_on(T.z) || !O.cyber_shutdown())
		return FALSE
	ready_at = world.time + CYBER_FLESH_REST
	cyber_log("a backdoor shut down the [O.name] of [key_name(O.owner)] ([mode]).", deck ? deck.wearer() : null, T)
	if (--charges <= 0)
		burn_out()
	return TRUE

/datum/cyber_backdoor/flesh/proc/watch()
	if (QDELETED(src) || QDELETED(target))
		return
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_FLESH_TICK)
	if (ready_at > world.time || !due())
		return
	if (!fire())
		ready_at = world.time + 5 SECONDS       // не получилось: подождать, а не долбить каждую секунду
		return
	was_out = FALSE
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, "<span style='color: [CYBER_FLESH_COLOR]; font-family: monospace;'>TRAINER :: [label()] :: [mode]</span>")
		sound_to(H, sound('sound/machines/twobeep.ogg', volume = 20))

/// Настал ли момент.
/datum/cyber_backdoor/flesh/proc/due()
	var/obj/item/organ/O = target
	var/mob/living/carbon/human/P = O.owner
	if (!istype(P) || P.stat == DEAD)
		return FALSE
	switch (mode)
		if ("gun drawn")
			return P.a_intent == I_HURT && (istype(P.get_active_hand(), /obj/item/gun) || istype(P.get_inactive_hand(), /obj/item/gun))
		if ("badly hurt")
			return P.stat == CONSCIOUS && P.health < P.maxHealth / 2
		if ("coming back")
			if (get_area(P) != room)
				was_out = TRUE
				return FALSE
			return was_out


// ---------------------------------------------------------------------------
// Закладка
// ---------------------------------------------------------------------------
/singleton/cyber_implant_act/proc/allowed(mob/observer/cyberspace/user)
	return TRUE

/singleton/cyber_implant_act/backdoor
	name = "backdoor"
	petal = "backdoor"
	heat = 25

/singleton/cyber_implant_act/backdoor/allowed(mob/observer/cyberspace/user)
	return user.deck && user.deck.has_line(/singleton/cyber_script/backdoor)

/singleton/cyber_implant_act/backdoor/fits(obj/item/organ/O)
	return !O.cyber_foreign && !O.cyber_shielded()

/singleton/cyber_implant_act/backdoor/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	user.open_petals(H, list("by hand" = "petal_limb", "gun drawn" = "order_attack", "badly hurt" = "petal_organ", "coming back" = "petal_more"), CYBER_FLESH_COLOR, new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, plant_flesh), H, O), TRUE)

/mob/observer/cyberspace/proc/plant_flesh(mob/living/carbon/human/H, obj/item/organ/O, mode)
	close_petals()
	if (leaving || !deck || !implant_ok(H, O) || O.cyber_foreign)
		return
	if (length(deck.backdoors) >= deck.backdoor_max)
		qdel(deck.backdoors[1])
	var/datum/cyber_backdoor/flesh/B = new
	B.target = O
	B.deck = deck
	B.mode = mode
	B.room = get_area(H)
	O.cyber_foreign = B
	deck.backdoors += B
	web.backdoors += B
	if (mode != "by hand")
		B.watch()
	var/mob/living/carbon/human/me = body
	if (istype(me))
		me.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor
	console_print("TRAINER: [B.label()], [mode] ([length(deck.backdoors)]/[deck.backdoor_max]).", CYBER_FLESH_COLOR)
	cyber_ring(get_turf(H), CYBER_FLESH_COLOR, 2, 6)
	sound_to(src, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("planted a backdoor in the [O.name] of [key_name(H)] ([mode]).", src, get_turf(H))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Стол: найти и вырезать
// ---------------------------------------------------------------------------
/obj/machinery/optable/cyber_reconfig/proc/service_foreign(mob/user, mob/living/carbon/human/P, obj/item/organ/O)
	if (!work(user, P, 10 SECONDS) || QDELETED(O) || O.owner != P || !O.cyber_foreign)
		return
	var/datum/cyber_backdoor/flesh/B = O.cyber_foreign
	var/mark = B.deck ? B.deck.signature() : "burned out"
	B.wiped("somebody cut it out")
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("The table pulls a knot of foreign code out of \the [O]. It is signed: <b>[mark]</b>."))
	cyber_log("removed a backdoor from the [O.name] of [key_name(P)].", user, src)
	SSnano.update_uis(src)


// ---------------------------------------------------------------------------
// Ключ на дискете
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_key
	filetype = "KEY"
	size = 2
	read_only = TRUE
	do_not_edit = TRUE
	var/datum/cyber_backdoor/door

/datum/computer_file/data/cyber_key/Destroy()
	door = null
	return ..()

/datum/computer_file/data/cyber_key/clone(rename = 0)
	var/datum/computer_file/data/cyber_key/F = ..()
	F.door = door
	return F

/datum/computer_file/data/cyber_key/calculate_size()
	size = initial(size)

/// Кто первым установит ключ, тому и дверь. Текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/install_key(datum/computer_file/data/cyber_key/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/datum/cyber_backdoor/B = F.door
	if (QDELETED(B) || QDELETED(B.target) || B.active_until)
		return "The key fits nothing any more."
	if (B.deck == src)
		return "That backdoor is already yours."
	if (length(backdoors) >= backdoor_max)
		return "The deck holds as many backdoors as it can."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the key cannot be moved."
	qdel(F)
	if (B.deck)
		B.deck.backdoors -= B
	B.deck = src
	backdoors += B
	var/mob/living/carbon/human/H = wearer()
	if (H)
		H.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor

#undef CYBER_FLESH_CHARGES
#undef CYBER_FLESH_REST
#undef CYBER_FLESH_TICK
#undef CYBER_FLESH_COLOR
