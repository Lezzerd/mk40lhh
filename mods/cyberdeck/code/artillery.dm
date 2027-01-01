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
//   * стоящего спиной берёт PODNOZHKA, жадного до чужих ботов -- GOSTINETS (botwar.dm);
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
