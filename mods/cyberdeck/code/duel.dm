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
		if (!N || web.ice_level(N))
			return
		var/datum/cyber_anomaly/A = D
		var/datum/cyber_entity/sentry/S = D
		var/mob/observer/cyberspace/R = D
		if (istype(A))
			if (!web.anomaly_turf_ok(N) || web.guards[N])
				return
			A.hop_to(web, N, 2)
		else if (istype(S))
			S.glide(N)
		else if (istype(R) && web.can_enter(N))
			R.shoved(N)
			R.refresh_view(TRUE)
		else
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
