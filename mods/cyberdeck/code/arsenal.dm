// ---------------------------------------------------------------------------
// АРСЕНАЛ. Оружие для драк в Сети: раннер на раннера и раннер на сущность. Чертежи плавают в Сети, как прочие.
//  VSESOZHZHENIE  огнемёт: конус, который держится на одном курсе, пока владелец ходит; за ним остаётся огонь.
//  BUCKSHOT  дробовик: шесть дробин веером, вплотную ложатся все и отбрасывают.
//  HALBERD   алебарда: замах, потом дуга. Бьёт остриём -- на втором тайле; вплотную только отпихивает древком.
//  HEATSINK  огненный шар из собственного жара деки: чем горячее дека, тем он злее. Холодной декой не бросить.
//  STACCATO  пистолет-пулемёт: короткие очереди на ходу, магазин, перезарядка.
//  ROLLBACK  откат: запоминает, где цель стоит; через три секунды возвращает её туда и бьёт за каждый пройденный
//            тайл. Стоишь на месте -- ничего не будет. На себя -- просто вернёт.
// Огонь жжёт всех, хозяина тоже. Всё летящее держат лёд, закрытый шлюз, PARRY и AEGIS.
// ---------------------------------------------------------------------------
#define CYBER_ARMS_REACH      7
#define CYBER_FIRE_TIME       (4 SECONDS)
#define CYBER_FIRE_STEP       5
#define CYBER_FIRE_BURN       0.8             // сущности за шаг
#define CYBER_FIRE_HEAT       4               // деке за шаг
#define CYBER_FIRE_COLOR      "#ff8a2a"
#define CYBER_SCORCH_REACH    4
#define CYBER_SCORCH_HALF     26              // половина угла конуса
#define CYBER_SCORCH_PULSES   8
#define CYBER_SCORCH_PACE     3
#define CYBER_SCORCH_DAMAGE   0.8
#define CYBER_BUCK_PELLETS    6
#define CYBER_BUCK_DAMAGE     1.4
#define CYBER_HALBERD_WINDUP  4
#define CYBER_HALBERD_HALF    75
#define CYBER_HALBERD_DAMAGE  7
#define CYBER_SINK_MIN        30
#define CYBER_SINK_VENT       25
#define CYBER_SMG_MAG         30
#define CYBER_SMG_BURST       5
#define CYBER_SMG_DAMAGE      0.5
#define CYBER_SMG_RELOAD      (4 SECONDS)
#define CYBER_ROLL_TIME       (3 SECONDS)
#define CYBER_ROLL_PER_TILE   1.5
#define CYBER_ROLL_MAX        9

/// Угол от a к b, градусы против часовой от востока.
/proc/cyber_angle(turf/a, turf/b)
	return arctan(b.x - a.x, b.y - a.y)

/// Насколько разошлись два угла, 0..180.
/proc/cyber_angle_gap(a, b)
	return abs((round(a - b) % 360 + 540) % 360 - 180)

/// Общее у всего арсенала: бросок -- это направление, из консоли -- в ближайшую цель.
/singleton/cyber_script/arms
	aim = "any"
	direct = TRUE
	strikes = TRUE

/singleton/cyber_script/arms/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/arms/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.shot_turf(user.shot_target(CYBER_ARMS_REACH)) || get_step(user, user.dir))

/singleton/cyber_script/arms/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isturf(target) || target.z != user.z || target == user.loc)
		return "[name]: pick a direction."

/singleton/cyber_script/arms/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // оружие рисует себя само

/// Отпихнуть от себя: сущность, стража или раннера.
/mob/observer/cyberspace/proc/push_off(datum/D, steps = 1)
	for (var/i = 1 to steps)
		var/turf/T = shot_turf(D)
		var/turf/N = T ? get_step_away(T, src) : null
		if (!N || N == T || web.gate_shut(N) || !web.can_enter(N))
			return
		put_at(D, N)

/// Переставить цель на тайл. FALSE -- туда нельзя или её не сдвинуть.
/mob/observer/cyberspace/proc/put_at(datum/D, turf/N)
	if (!N || !web.can_enter(N))
		return FALSE
	var/datum/cyber_anomaly/A = D
	var/datum/cyber_entity/sentry/S = D
	var/mob/observer/cyberspace/R = D
	if (istype(A))
		if (!web.anomaly_turf_ok(N) || (web.guards[N] && N != A.spot))
			return FALSE
		A.hop_to(web, N, 2)
	else if (istype(S))
		S.glide(N)
	else if (istype(R))
		R.shoved(N)
		R.refresh_view(TRUE)
		return R.loc == N
	else
		return FALSE
	return TRUE


// ---------------------------------------------------------------------------
// Пуля: достаётся первому на своём пути
// ---------------------------------------------------------------------------
/datum/cyber_shot/round
	size = 0.7
	var/mob/observer/cyberspace/owner
	var/weapon = "SHOT"
	/// общий на залп список: кому от него уже досталось
	var/list/struck
	/// отбрасывает, если цель стояла вплотную
	var/knock = FALSE
	/// слабая: деку раннера греет, но не ломает, пока та не на пределе
	var/soft = FALSE

/datum/cyber_shot/round/Destroy()
	owner = null
	struck = null
	return ..()

/// Выстрелить под углом, а не в тайл.
/datum/cyber_shot/round/proc/fire(turf/from, angle)
	spot = from
	fx = from.x
	fy = from.y
	var/far = max(abs(cos(angle)), abs(sin(angle)))
	vx = cos(angle) / far
	vy = sin(angle) / far
	show_body()
	addtimer(new Callback(src, PROC_REF(fly)), pace)

/datum/cyber_shot/round/enter(turf/T, turf/old)
	if (QDELETED(owner) || owner.leaving || !owner.deck)
		qdel(src)
		return TRUE
	for (var/datum/D in owner.shot_targets(world.maxx))
		if (owner.shot_turf(D) != T)
			continue
		// первая пуля залпа бьёт громко, остальные -- очередью: иначе одна дробь жгла бы деку шесть раз
		var/first = struck && !struck[D]
		if (struck)
			struck[D] = TRUE
		owner.spark_fx(T, color, 0.9)
		var/mob/observer/cyberspace/hit = D
		if (soft && istype(hit))
			first = first && hit.deck.heat >= hit.deck.max_heat - 1
		var/mob/observer/cyberspace/shooter = owner
		shooter.shot_hit(D, power, !first, weapon, old)
		if (first && knock && !QDELETED(shooter) && !shooter.leaving && get_dist(shooter, T) <= 2)
			shooter.push_off(D, 1)
		if (!QDELETED(src))
			qdel(src)
		return TRUE
	return FALSE

/datum/cyber_shot/round/hit_wall(turf/T)
	if (owner && !QDELETED(owner))
		owner.spark_fx(spot, "#ffffff", 0.6, 8)
	return ..()


// ---------------------------------------------------------------------------
// Огонь на полу
// ---------------------------------------------------------------------------
/datum/cyber_fire
	var/turf/spot
	var/until = 0
	var/weakref/owner
	var/image/body

/singleton/cyber_web
	/// тайл -> /datum/cyber_fire
	var/list/fires = list()
	var/fires_on = FALSE

/singleton/cyber_web/proc/ignite(turf/T, mob/observer/cyberspace/by, time = CYBER_FIRE_TIME)
	if (!T || !can_enter(T) || gate_shut(T))
		return
	var/datum/cyber_fire/F = fires[T]
	if (!F)
		F = new
		F.spot = T
		F.body = image(CYBER_CORE_ICON, T, "fire")
		F.body.plane = CYBER_PLANE_WEB
		F.body.layer = CYBER_LAYER_FX - 0.1
		F.body.color = CYBER_FIRE_COLOR
		F.body.alpha = 200
		F.body.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		F.body.appearance_flags = RESET_COLOR | RESET_ALPHA
		fires[T] = F
		show_fire(F)
	F.until = max(F.until, world.time + time)
	F.owner = by ? weakref(by) : null
	if (!fires_on)
		fires_on = TRUE
		addtimer(new Callback(src, PROC_REF(fire_step)), CYBER_FIRE_STEP)

/singleton/cyber_web/proc/show_fire(datum/cyber_fire/F)
	for (var/mob/observer/cyberspace/R in runners + watchers)
		if (R.client && !R.leaving && !R.web_suspended && R.z == F.spot.z && get_dist(R, F.spot) <= max(R.view_hx, R.view_hy))
			R.client.images |= F.body

/singleton/cyber_web/proc/quench(datum/cyber_fire/F)
	for (var/mob/observer/cyberspace/R in runners + watchers)
		R.drop_fx_image(F.body)
	fires -= F.spot
	qdel(F)

/singleton/cyber_web/proc/fire_step()
	for (var/turf/T in fires.Copy())
		var/datum/cyber_fire/F = fires[T]
		if (world.time >= F.until || !can_enter(T))
			quench(F)
		else
			show_fire(F)
	if (!length(fires))
		fires_on = FALSE
		return
	addtimer(new Callback(src, PROC_REF(fire_step)), CYBER_FIRE_STEP)
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		var/datum/cyber_fire/F = A.dead ? null : fires[A.spot]
		if (F)
			A.graze(CYBER_FIRE_BURN, F.owner?.resolve())
	for (var/mob/observer/cyberspace/R in runners.Copy())
		if (QDELETED(R) || R.leaving || R.web_suspended || !R.deck)
			continue
		if (fires[R.loc])
			sound_to(R, sound('sound/effects/sparks1.ogg', volume = 15))
			R.defense_burn(CYBER_FIRE_HEAT, 0, "FIRE", 0)


// ---------------------------------------------------------------------------
// VSESOZHZHENIE
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/scorch
	name = "VSESOZHZHENIE"
	desc = "A cone of burning garbage for as long as two breaths. You can walk while it runs, but not turn it. What it touches keeps burning, and the fire has no idea whose it is."
	heat = 22
	cooldown = 8 SECONDS
	command = "vsesozhzhenie"
	usage = "vsesozhzhenie"
	hand = "hand_scorch"
	hand_color = CYBER_FIRE_COLOR
	schematic_weight = 7
	schematic_power = 35
	source = {"on "vsesozhzhenie" or release(DIRECTION):
  for (2.4s): write(random(), everything in the cone)
  wherever it lands: leave it burning
// tested indoors. no more indoors"}

/singleton/cyber_script/arms/scorch/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.scorching)
		return "VSESOZHZHENIE is still burning."

/singleton/cyber_script/arms/scorch/use(mob/observer/cyberspace/user, atom/target, mode)
	user.scorching = TRUE
	user.set_dir(get_dir(user, target))
	user.scorch_pulse(cyber_angle(user.loc, target), CYBER_SCORCH_PULSES, list(), name)

/mob/observer/cyberspace
	var/scorching = FALSE

/mob/observer/cyberspace/proc/scorch_pulse(angle, left, list/struck, weapon)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc) || stun_until > world.time)
		scorching = FALSE
		return
	var/list/cone = list()
	for (var/turf/T in orange(CYBER_SCORCH_REACH, loc))
		if (T.z == z && cyber_angle_gap(cyber_angle(loc, T), angle) <= (get_dist(src, T) <= 1 ? 45 : CYBER_SCORCH_HALF) && web.clear_shot(loc, T))
			cone += T
	var/list/open = list()
	for (var/turf/T in cone)
		if (web.ice_level(T))
			if (left % 2 && prob(40) && web.ice_hit(T, 1))      // лёд тает, но нехотя
				for (var/mob/observer/cyberspace/R in web.runners)
					R.ice_shatter_fx(T)
					R.refresh_view(TRUE)
		else if (!web.gate_shut(T))
			open += T
	flame_fx(open)
	for (var/datum/D in shot_targets(CYBER_SCORCH_REACH))
		if (!(shot_turf(D) in open))
			continue
		var/first = !struck[D]
		struck[D] = TRUE
		shot_hit(D, CYBER_SCORCH_DAMAGE, !first, weapon, loc)
		if (leaving || QDELETED(src))
			return
	for (var/turf/T in open)
		if (get_dist(src, T) >= 2 && prob(18))
			web.ignite(T, src)
	if (left <= 1)
		scorching = FALSE
		return
	addtimer(new Callback(src, PROC_REF(scorch_pulse), angle, left - 1, struck, weapon), CYBER_SCORCH_PACE)

/mob/observer/cyberspace/proc/flame_fx(list/tiles)
	var/list/seen = onlookers(loc) | src
	for (var/mob/observer/cyberspace/R in seen)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 14, frequency = rand(50, 70) / 100))
	for (var/turf/T in tiles)
		var/image/I = image(CYBER_CORE_ICON, loc, "fire")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX + 0.2
		I.color = pick("#ffe27a", "#ff8a2a", "#ff5a2a")
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
		I.transform = matrix(0.3, 0, 0, 0, 0.3, 0)
		for (var/mob/observer/cyberspace/R in seen)
			if (R.client)
				R.client.images += I
				addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 6)
		animate(I, pixel_x = (T.x - x) * 32 + rand(-6, 6), pixel_y = (T.y - y) * 32 + rand(-6, 6), transform = matrix(1.2, 0, 0, 0, 1.2, 0), time = 3)
		animate(alpha = 0, time = 2)


// ---------------------------------------------------------------------------
// BUCKSHOT
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/buckshot
	name = "BUCKSHOT"
	desc = "Six malformed packets at once. Across a room it is an insult. At arm's length it is an argument, and the other side leaves the conversation by a step."
	heat = 14
	cooldown = 3 SECONDS
	command = "buckshot"
	usage = "buckshot"
	hand = "hand_buckshot"
	hand_color = "#ffd25a"
	stays = TRUE
	schematic_weight = 8
	schematic_power = 25
	source = {"on "buckshot" or release(DIRECTION):
  for (i in 6): send(garbage, DIRECTION + random(-20, 20))
  if (close): push(them)
// checksum fails six times out of six. good"}

/singleton/cyber_script/arms/buckshot/use(mob/observer/cyberspace/user, atom/target, mode)
	var/angle = cyber_angle(user.loc, target)
	var/list/struck = list()
	user.set_dir(get_dir(user, target))
	for (var/i = 1 to CYBER_BUCK_PELLETS)
		var/datum/cyber_shot/round/P = new
		P.owner = user
		P.weapon = name
		P.power = CYBER_BUCK_DAMAGE
		P.color = hand_color
		P.left = 5
		P.struck = struck
		P.knock = TRUE
		P.fire(user.loc, angle + (i - (CYBER_BUCK_PELLETS + 1) / 2) * 7 + rand(-2, 2))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		R.cyber_shake(2, 2)
		sound_to(R, cyber_tone('sound/weapons/gunshot/shotgun.ogg', volume = 30, frequency = 1.2))
	user.spark_fx(get_step(user, user.dir) || user.loc, hand_color, 1.8, 2)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, rack_sound)), 8)

/mob/observer/cyberspace/proc/rack_sound()
	sound_to(src, sound('sound/weapons/shotgunpump.ogg', volume = 25))


// ---------------------------------------------------------------------------
// HALBERD
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/halberd
	name = "HALBERD"
	desc = "A long pole with the edge at the far end. It needs a moment and it needs room: two tiles away it cuts, one tile away it only shoves."
	heat = 12
	cooldown = 25
	command = "halberd"
	usage = "halberd"
	hand = "hand_halberd"
	hand_color = "#c8d8ff"
	stays = TRUE
	schematic_weight = 7
	schematic_power = 30
	source = {"on "halberd" or release(DIRECTION):
  feet.lock(); wait(0.4); sweep(150 deg)
  dist == 2: cut.  dist == 1: shaft, sorry
// eight hundred years old. nobody patched it"}

/singleton/cyber_script/arms/halberd/use(mob/observer/cyberspace/user, atom/target, mode)
	var/angle = cyber_angle(user.loc, target)
	var/list/arc = user.halberd_tiles(angle)
	user.stun_until = max(user.stun_until, world.time + CYBER_HALBERD_WINDUP)
	user.set_dir(get_dir(user, target))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		R.tile_warning(arc, hand_color, CYBER_HALBERD_WINDUP)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, halberd_sweep), angle, src), CYBER_HALBERD_WINDUP)

/mob/observer/cyberspace/proc/halberd_tiles(angle)
	. = list()
	for (var/turf/T in orange(2, loc))
		if (cyber_angle_gap(cyber_angle(loc, T), angle) <= CYBER_HALBERD_HALF && web.clear_shot(loc, T))
			. += T

/mob/observer/cyberspace/proc/halberd_sweep(angle, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc))
		return
	var/list/arc = halberd_tiles(angle)
	halberd_fx(angle, S.hand_color)
	for (var/datum/D in shot_targets(2))
		var/turf/T = shot_turf(D)
		if (!(T in arc))
			continue
		if (get_dist(src, T) >= 2)
			spark_fx(T, "#ffffff", 1.8)
			shot_hit(D, CYBER_HALBERD_DAMAGE, FALSE, S.name, loc)
		else
			spark_fx(T, S.hand_color, 1)
			shot_hit(D, 2, FALSE, S.name, loc)
			if (!leaving && !QDELETED(src))
				push_off(D, 1)
		if (leaving || QDELETED(src))
			return
	for (var/turf/T in arc)
		if (get_dist(src, T) != 2 || !web.ice_level(T))
			continue
		if (web.ice_hit(T, 1))
			for (var/mob/observer/cyberspace/R in web.runners)
				R.ice_shatter_fx(T)
				R.refresh_view(TRUE)
		for (var/mob/observer/cyberspace/R in onlookers(T))
			R.ice_shards(T, 2, 12)

/// Клинок проходит дугу: само древко -- знак скрипта, вытянутый вдоль радиуса.
/mob/observer/cyberspace/proc/halberd_fx(angle, col)
	var/image/I = image(CYBER_GLYPH_ICON, loc, "halberd")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.3
	I.color = col
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (!R.client)
			continue
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 6)
		sound_to(R, cyber_tone('sound/weapons/slashmiss.ogg', volume = 30, frequency = 0.7))
	for (var/i = 0 to 4)
		var/a = angle + CYBER_HALBERD_HALF - i * CYBER_HALBERD_HALF / 2
		var/matrix/M = matrix()
		M.Turn(45)                           // знак нарисован остриём на северо-восток
		M.Scale(2, 1.6)
		M.Translate(38, 0)
		M.Turn(-a)
		if (!i)
			I.transform = M
			animate(I, transform = M, time = 0)
		else
			animate(transform = M, time = 1)
	animate(alpha = 0, time = 1)


// ---------------------------------------------------------------------------
// HEATSINK
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/heatsink
	name = "HEATSINK"
	desc = "Rolls the heat of your own deck into a ball and throws it at somebody. The closer you are to burning, the better it gets. A cold deck has nothing to throw."
	heat = 0
	cooldown = 8 SECONDS
	command = "heatsink"
	usage = "heatsink"
	hand = "hand_heatsink"
	hand_color = "#ff5a2a"
	schematic_weight = 6
	schematic_power = 40
	source = {"on "heatsink" or release(PLACE):
  ball = deck.heat; deck.heat -= 25
  throw(ball, PLACE); within 1 tile: their problem now
// thermal engineering is moving the problem to other people"}

/singleton/cyber_script/arms/heatsink/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && (!user.deck || user.deck.heat < CYBER_SINK_MIN))
		return "HEATSINK: the deck is too cold."

/singleton/cyber_script/arms/heatsink/use(mob/observer/cyberspace/user, atom/target, mode)
	var/share = clamp(user.deck.heat / max(1, user.deck.max_heat), 0, 1)
	user.deck.heat = max(0, user.deck.heat - CYBER_SINK_VENT)
	user.refresh_cyber_hud()
	user.set_dir(get_dir(user, target))
	var/datum/cyber_shot/round/ember/B = new
	B.owner = user
	B.weapon = name
	B.power = 3 + share * 6
	B.size = 0.8 + share * 0.8
	B.left = min(CYBER_ARMS_REACH, get_dist(user, target))
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc) | user)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 30, frequency = 0.7))
	B.launch(user.loc, target)

/datum/cyber_shot/round/ember
	icon_from = CYBER_ICON
	state = "fireball"
	color = "#ff8a2a"
	pace = 2
	spin = 40

/datum/cyber_shot/round/ember/enter(turf/T, turf/old)
	if (QDELETED(owner) || owner.leaving || !owner.deck)
		qdel(src)
		return TRUE
	for (var/datum/D in owner.shot_targets(world.maxx))
		if (owner.shot_turf(D) != T)
			continue
		var/mob/observer/cyberspace/R = D
		if (istype(R) && R.parry_until > world.time)      // отбитый шар летит обратно
			var/mob/observer/cyberspace/thrower = owner
			R.deflects(old, FALSE)
			owner = R
			left = CYBER_ARMS_REACH
			if (!aim_at(get_turf(thrower)))
				spent()
				return TRUE
			return FALSE
		spent()
		return TRUE
	return FALSE

/datum/cyber_shot/round/ember/hit_wall(turf/T)
	spent()
	return FALSE

/datum/cyber_shot/round/ember/spent()
	var/mob/observer/cyberspace/by = owner
	var/turf/T = spot
	var/force = power
	var/called = weapon
	qdel(src)
	if (by && !QDELETED(by) && !by.leaving && by.deck && T)
		by.ember_burst(T, force, called)

/mob/observer/cyberspace/proc/ember_burst(turf/T, power, weapon)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, CYBER_FIRE_COLOR, 3, 5)
		R.ice_shards(T, 10, 40, CYBER_FIRE_COLOR)
		R.cyber_shake(3, 4)
		sound_to(R, cyber_tone('sound/effects/bamf.ogg', volume = 35, frequency = 0.9))
	for (var/turf/N in range(1, T))
		if (web.ice_level(N))
			if (web.ice_hit(N, 1))
				for (var/mob/observer/cyberspace/R in web.runners)
					R.ice_shatter_fx(N)
					R.refresh_view(TRUE)
		else if (N == T || prob(50))
			web.ignite(N, src)
	for (var/datum/D in shot_targets(world.maxx))
		var/turf/at = shot_turf(D)
		if (!at || get_dist(at, T) > 1 || !web.clear_shot(T, at))
			continue
		shot_hit(D, at == T ? power : power * 0.6, FALSE, weapon, T)
		if (leaving || QDELETED(src))
			return
	if (z == T.z && get_dist(src, T) <= 1)      // свой жар тоже жжётся
		defense_burn(CYBER_SINK_VENT, 2, weapon, 0)


// ---------------------------------------------------------------------------
// STACCATO
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/smg_left = CYBER_SMG_MAG
	var/smg_ready = 0

/singleton/cyber_script/arms/staccato
	name = "STACCATO"
	desc = "Five small lies per click, thirty in the magazine. Nobody ever aimed one of these. You fire it while you run, and then you run some more while it reloads."
	heat = 4
	cooldown = 7
	command = "staccato"
	usage = "staccato"
	hand = "hand_staccato"
	hand_color = "#8affdc"
	stays = TRUE
	schematic_weight = 8
	schematic_power = 25
	source = {"on "staccato" or release(DIRECTION):
  repeat(5): send(1 byte, DIRECTION + random(-9, 9))
  if (!magazine): wait(4)
// fits under a coat. so does your whole career"}

/singleton/cyber_script/arms/staccato/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.smg_ready > world.time)
		return "STACCATO: reloading."

/singleton/cyber_script/arms/staccato/use(mob/observer/cyberspace/user, atom/target, mode)
	user.set_dir(get_dir(user, target))
	user.smg_round(cyber_angle(user.loc, target), CYBER_SMG_BURST, list(), src)

/mob/observer/cyberspace/proc/smg_round(angle, left, list/struck, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || !isturf(loc) || smg_ready > world.time)
		return
	var/datum/cyber_shot/round/P = new
	P.owner = src
	P.weapon = S.name
	P.power = CYBER_SMG_DAMAGE
	P.color = prob(30) ? "#ffffff" : S.hand_color
	P.size = 0.5
	P.left = 6
	P.struck = struck
	P.soft = TRUE
	P.fire(loc, angle + rand(-9, 9))
	shell_fx()                               // vulcan.dm
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		sound_to(R, cyber_tone('sound/weapons/laser3.ogg', volume = R == src ? 15 : 9, frequency = rand(210, 240) / 100))
	if (--smg_left <= 0)
		smg_left = CYBER_SMG_MAG
		smg_ready = world.time + CYBER_SMG_RELOAD
		sound_to(src, sound('sound/weapons/smg_empty_alarm.ogg', volume = 25))
		cyber_float_text("RELOAD", S.hand_color)
		return
	if (left > 1)
		addtimer(new Callback(src, PROC_REF(smg_round), angle, left - 1, struck, S), 1)


// ---------------------------------------------------------------------------
// ROLLBACK
// ---------------------------------------------------------------------------
/singleton/cyber_script/arms/rollback
	name = "ROLLBACK"
	desc = "Remembers where somebody is standing. Three seconds later the Web agrees with you and disagrees with them, and every tile they have walked since comes out of their hide. Works on yourself, if you would rather be where you were."
	heat = 16
	cooldown = 10 SECONDS
	command = "rollback"
	usage = "rollback"
	hand = "hand_rollback"
	hand_color = "#c78aff"
	schematic_weight = 6
	schematic_power = 45
	source = {"on "rollback" or release(SOMEBODY):
  save(SOMEBODY.pos); wait(3)
  SOMEBODY.pos = saved; hurt += distance
// they were never there. i have logs"}

/singleton/cyber_script/arms/rollback/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, length(args_list) && lowertext(args_list[1]) == "me" ? user.loc : user.shot_turf(user.shot_target(CYBER_ARMS_REACH)))

/singleton/cyber_script/arms/rollback/proc/quarry(mob/observer/cyberspace/user, turf/T)
	if (!isturf(T) || T.z != user.z)
		return null
	if (T == user.loc)
		return user
	var/best = 2
	for (var/datum/D in user.shot_targets(CYBER_ARMS_REACH))
		if (!ismob(D) && !istype(D, /datum/cyber_anomaly) && !istype(D, /datum/cyber_entity/sentry))
			continue
		var/d = get_dist(user.shot_turf(D), T)
		if (d < best)
			best = d
			. = D

/singleton/cyber_script/arms/rollback/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!quarry(user, target))
		return "ROLLBACK: nobody to remember there."

/singleton/cyber_script/arms/rollback/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/D = quarry(user, target)
	var/turf/T = D == user ? user.loc : user.shot_turf(D)
	if (!T)
		return
	var/mob/observer/cyberspace/R = D
	if (D != user && istype(R) && R.deflects(user.loc))
		return
	user.saved_spot_fx(D, T, hand_color)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, roll_back), D, T, src), CYBER_ROLL_TIME)

/// Отпечаток на месте, куда вернут: часы из точек, которые гаснут.
/mob/observer/cyberspace/proc/saved_spot_fx(datum/D, turf/T, col)
	var/mob/observer/cyberspace/V = D
	var/datum/cyber_anomaly/A = D
	var/image/I = image(CYBER_ICON, T, istype(V) ? "avatar" : istype(A) ? A.state : "sentry")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_AVATAR - 0.1
	I.color = col
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	for (var/mob/observer/cyberspace/R in onlookers(T) | src)
		if (!R.client)
			continue
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), CYBER_ROLL_TIME + 1)
		R.cyber_ring(T, col, 2, 5)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 25, frequency = 1.8))
	animate(I, alpha = 50, time = 5, loop = CYBER_ROLL_TIME / 10)
	animate(alpha = 170, time = 5)

/mob/observer/cyberspace/proc/roll_back(datum/D, turf/T, singleton/cyber_script/S)
	if (leaving || QDELETED(src) || web_suspended || !deck || QDELETED(D))
		return
	var/turf/now = D == src ? loc : shot_turf(D)
	if (!isturf(now) || now == T || now.z != T.z)
		return
	var/far = get_dist(now, T)
	if (!put_at(D, T))
		return
	shot_fx(now, T, S.hand_color, 2, 0, 1.6)
	for (var/mob/observer/cyberspace/R in onlookers(T) | src)
		R.cyber_ring(T, S.hand_color, 2, 4)
		sound_to(R, cyber_tone('sound/effects/phasein.ogg', volume = 35, frequency = 0.6))
	if (D == src)
		return
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		A.stagger(6)
	shot_hit(D, min(CYBER_ROLL_MAX, far * CYBER_ROLL_PER_TILE), FALSE, S.name, T)


#undef CYBER_ARMS_REACH
#undef CYBER_FIRE_TIME
#undef CYBER_FIRE_STEP
#undef CYBER_FIRE_BURN
#undef CYBER_FIRE_HEAT
#undef CYBER_FIRE_COLOR
#undef CYBER_SCORCH_REACH
#undef CYBER_SCORCH_HALF
#undef CYBER_SCORCH_PULSES
#undef CYBER_SCORCH_PACE
#undef CYBER_SCORCH_DAMAGE
#undef CYBER_BUCK_PELLETS
#undef CYBER_BUCK_DAMAGE
#undef CYBER_HALBERD_WINDUP
#undef CYBER_HALBERD_HALF
#undef CYBER_HALBERD_DAMAGE
#undef CYBER_SINK_MIN
#undef CYBER_SINK_VENT
#undef CYBER_SMG_MAG
#undef CYBER_SMG_BURST
#undef CYBER_SMG_DAMAGE
#undef CYBER_SMG_RELOAD
#undef CYBER_ROLL_TIME
#undef CYBER_ROLL_PER_TILE
#undef CYBER_ROLL_MAX
