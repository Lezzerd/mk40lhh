// ---------------------------------------------------------------------------
// VULCAN -- ПУЛЕМЁТ СИСОПА. Не скрипт «применил -- попал», а оружие в руках: взял в ладонь, зажал ЛКМ,
// стволы раскрутились, дальше бьёт туда, куда смотрит курсор, пока держишь или пока не перегрелся.
//  * Стволы тяжёлые: за курсором доворачиваются не сразу (CYBER_GUN_TURN градусов за тик).
//  * Чем дольше очередь, тем шире разброс.
//  * Пуля летит по прямой и достаётся первому на пути. Лёд и закрытый шлюз её держат.
//  * Самонаведения нет: мимо -- значит мимо.
// Куда повёрнуты стволы, видят все раннеры рядом.
// ---------------------------------------------------------------------------
#define CYBER_GUN_RANGE      9
#define CYBER_GUN_COLOR      "#8affdc"
#define CYBER_GUN_SPIN       6               // тиков раскрутки до первого выстрела
#define CYBER_GUN_TURN       13
#define CYBER_GUN_HEAT       1.2             // жар выстрела
#define CYBER_GUN_BLOOM_MIN  1.5             // разброс, градусов в каждую сторону
#define CYBER_GUN_BLOOM_MAX  7
#define CYBER_GUN_BLOOM_STEP 0.15
#define CYBER_GUN_PACKET     5               // столько попаданий за очередь прожигают чужую деку

/singleton/cyber_script/tech/vulcan
	name = "VULCAN"
	desc = "Sysop only. Six rotating threads. Take it in hand, hold the button and point: it fires where the barrels look, not where you wish. They turn slowly, scatter when they run long, and the ice stops every round."
	heat = 4
	cooldown = 1 SECOND
	command = "vulcan"
	usage = "vulcan"
	hand = "hand_vulcan"
	aim = "any"
	stays = TRUE
	source = {"#pragma warden
while (held): spin(6)
  turn(barrels, cursor); fire(barrels + scatter); scatter++; heat++
// no lock-on. point it. it chews on runners too"}

/// Команда и бросок только дают пулемёт в руки.
/singleton/cyber_script/tech/vulcan/console(mob/observer/cyberspace/user, list/args_list)
	user.take_in_hand(src)

/singleton/cyber_script/tech/vulcan/cast(mob/observer/cyberspace/user, turf/T, charged)
	user.take_in_hand(src)
	return CYBER_CAST_PENDING

/singleton/cyber_script/tech/vulcan/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && user.gun_on)
		return "VULCAN is still firing."

/singleton/cyber_script/tech/vulcan/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null                              // очередь рисует себя сама

/singleton/cyber_script/tech/vulcan/use(mob/observer/cyberspace/user, atom/target, mode)
	user.spin_up()


/mob/observer/cyberspace
	var/gun_on = FALSE
	/// куда показывает курсор и куда смотрят стволы: градусы против часовой от востока
	var/gun_aim = 0
	var/gun_angle = 0
	var/gun_spin = 0
	var/gun_bloom = 0
	var/gun_shots = 0
	/// в кого попали этой очередью -> сколько раз
	var/list/gun_struck
	var/image/gun_ring
	var/image/gun_barrel


// ---------------------------------------------------------------------------
// Спуск
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/gun_point(list/off)
	if (off && (off[1] || off[2]))
		gun_aim = round(arctan(off[1], off[2]), 1)

/mob/observer/cyberspace/grip_down(object, params)
	if (!istype(hand_entry, /singleton/cyber_script/tech/vulcan) || !client || leaving || web_suspended)
		return ..()
	if (istype(object, /obj/screen) && !istype(object, /obj/screen/click_catcher))
		return ..()
	var/list/mods = params2list(params)
	if ((mods["button"] && mods["button"] != "left") || mods["shift"] || mods["ctrl"] || mods["alt"])
		return ..()
	var/list/off = cursor_offset(mods)
	if (!off)
		return ..()
	no_click_until = world.time + 2
	if (gun_on)                              // отпускание потерялось
		cease_fire()
		return TRUE
	gun_point(off)
	gun_angle = gun_aim
	grip = "gun"
	grip_since = world.time
	if (!run_script(hand_entry) || !gun_on)
		grip = null
	return TRUE

/mob/observer/cyberspace/grip_drag(params)
	if (grip != "gun")
		return ..()
	gun_point(cursor_offset(params))

/mob/observer/cyberspace/grip_up(params)
	if (grip != "gun")
		return ..()
	no_click_until = world.time + 2
	drop_grip()
	return TRUE

/// Сюда сходятся и отпущенная кнопка, и «0», и уход из Сети.
/mob/observer/cyberspace/drop_grip()
	if (gun_on)
		cease_fire()
	return ..()


// ---------------------------------------------------------------------------
// Очередь
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/spin_up()
	gun_on = TRUE
	gun_spin = 0
	gun_shots = 0
	gun_bloom = CYBER_GUN_BLOOM_MIN
	gun_struck = list()
	// блок стволов: кольцо засечек вокруг аватара крутится, пока жмут на спуск
	gun_ring = image(CYBER_HALO_ICON, src, "halo_in")
	gun_ring.plane = CYBER_PLANE_WEB
	gun_ring.layer = CYBER_LAYER_AVATAR + 0.3
	gun_ring.color = CYBER_GUN_COLOR
	gun_ring.pixel_x = -32
	gun_ring.pixel_y = -32
	center_on(gun_ring, src)
	gun_ring.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	gun_ring.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	var/matrix/M = matrix(0.55, 0, 0, 0, 0.55, 0)
	gun_ring.transform = M
	// куда смотрят стволы
	gun_barrel = image(CYBER_CORE_ICON, src, "shot")
	gun_barrel.plane = CYBER_PLANE_WEB
	gun_barrel.layer = CYBER_LAYER_AVATAR + 0.31
	gun_barrel.color = CYBER_GUN_COLOR
	gun_barrel.alpha = 150
	center_on(gun_barrel, src)
	gun_barrel.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	gun_barrel.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	aim_barrel()
	share_gun()
	animate(gun_ring, transform = turn(M, 120), time = 2, loop = -1)
	animate(transform = turn(M, 240), time = 2)
	animate(transform = M, time = 2)
	sound_to(src, cyber_tone('sound/weapons/revolver_spin.ogg', volume = 30, frequency = 1.4))
	addtimer(new Callback(src, PROC_REF(gun_tick)), 1)

/mob/observer/cyberspace/proc/share_gun()
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		R.client?.images |= gun_ring
		R.client?.images |= gun_barrel

/mob/observer/cyberspace/proc/aim_barrel()
	var/matrix/M = matrix()
	M.Scale(1, 0.8)
	M.Translate(26, 0)
	M.Turn(-gun_angle)
	gun_barrel.transform = M

/mob/observer/cyberspace/proc/gun_tick()
	if (!gun_on)
		return
	if (!client || leaving || web_suspended || !deck || grip != "gun")
		cease_fire()
		return
	// стволы доворачиваются за курсором кратчайшим путём
	var/off = (gun_aim - gun_angle + 1080) % 360
	if (off > 180)
		off -= 360
	gun_angle = (gun_angle + clamp(off, -CYBER_GUN_TURN, CYBER_GUN_TURN) + 720) % 360
	aim_barrel()
	if (gun_spin < CYBER_GUN_SPIN)
		gun_spin++
		addtimer(new Callback(src, PROC_REF(gun_tick)), 1)
		return
	if (!deck.can_take(CYBER_GUN_HEAT))
		console_error("VULCAN: barrels overheated.")
		drop_grip()
		return
	addtimer(new Callback(src, PROC_REF(gun_tick)), 1)
	deck.add_heat(CYBER_GUN_HEAT)
	gun_shots++
	if (gun_shots % 5 == 1)
		share_gun()
		refresh_cyber_hud()
	fire_round()

/mob/observer/cyberspace/proc/fire_round()
	var/angle = gun_angle + rand(-gun_bloom * 10, gun_bloom * 10) / 10
	gun_bloom = min(CYBER_GUN_BLOOM_MAX, gun_bloom + CYBER_GUN_BLOOM_STEP)
	var/list/marks = list()
	for (var/datum/D in shot_targets(CYBER_GUN_RANGE))
		var/turf/at = shot_turf(D)
		if (at && !marks[at])
			marks[at] = D
	// первый на линии получает пулю; лёд и закрытый шлюз её ловят
	var/datum/struck
	var/turf/goal = loc
	var/wall = FALSE
	var/far = CYBER_GUN_RANGE
	for (var/i = 1 to CYBER_GUN_RANGE * 2)
		var/turf/T = locate(round(x + cos(angle) * i / 2, 1), round(y + sin(angle) * i / 2, 1), z)
		if (!T)
			far = i / 2
			break
		if (T == goal || T == loc)
			continue
		goal = T
		struck = marks[T]
		wall = !struck && (web.ice_level(T) || web.gate_shut(T))
		if (struck || wall)
			far = i / 2
			break
	tracer_fx(angle, far * 32, (gun_shots % 2) ? 5 : -5)
	shell_fx()
	if (goal != loc)
		set_dir(get_dir(src, goal))
	for (var/mob/observer/cyberspace/R in onlookers(loc) | src)
		if (gun_shots % 2 || R == src)
			sound_to(R, cyber_tone('sound/weapons/laser3.ogg', volume = R == src ? 16 : 9, frequency = rand(150, 190) / 100))
	// отдача: картинку отбрасывает назад
	animate(client, pixel_x = round(-cos(angle) * 2) + rand(-1, 1), pixel_y = round(-sin(angle) * 2) + rand(-1, 1), time = 0)
	animate(pixel_x = 0, pixel_y = 0, time = 1)
	if (struck)
		addtimer(new Callback(src, PROC_REF(round_lands), struck, goal), 2)
	else if (wall)
		spark_fx(goal, "#ffffff", 0.7, 8)

/mob/observer/cyberspace/proc/round_lands(datum/D, turf/T)
	if (leaving || QDELETED(src) || !deck)
		return
	spark_fx(T, CYBER_GUN_COLOR, 0.9)
	if (!shot_turf(D))
		return
	shot_hit(D, 1, TRUE, "VULCAN", loc)
	if (!gun_struck)
		return
	gun_struck[D] = gun_struck[D] + 1
	var/datum/cyber_anomaly/A = D
	if (istype(A) && shot_turf(A) && gun_struck[D] % 5 == 1)
		A.redraw()
		A.provoke(src)

/// Трассер идёт точно по углу ствола, а не от тайла к тайлу.
/mob/observer/cyberspace/proc/tracer_fx(angle, len, side)
	var/image/I = image(CYBER_CORE_ICON, loc, "shot")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.2
	I.color = prob(25) ? "#ffffff" : CYBER_GUN_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	var/matrix/M = matrix()
	M.Scale(1.3, 1)
	M.Turn(-angle)
	I.transform = M
	I.pixel_x = round(cos(angle) * 16 - sin(angle) * side)
	I.pixel_y = round(sin(angle) * 16 + cos(angle) * side)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), 3)
	animate(I, pixel_x = round(cos(angle) * len), pixel_y = round(sin(angle) * len), time = 2)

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
	gun_on = FALSE
	if (grip == "gun")
		grip = null
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers + src)
		R.client?.images -= gun_ring
		R.client?.images -= gun_barrel
	gun_ring = null
	gun_barrel = null
	var/list/struck = gun_struck
	gun_struck = null
	if (leaving || QDELETED(src) || !deck)
		return
	if (gun_shots)
		sound_to(src, sound('sound/weapons/smg_empty_alarm.ogg', volume = 18))
	refresh_cyber_hud()
	for (var/datum/D in struck)
		if (!shot_turf(D))
			continue
		var/datum/cyber_anomaly/A = D
		var/mob/observer/cyberspace/R = D
		if (istype(A))
			A.redraw()
		else if (istype(R))
			console_print("VULCAN: [struck[D]] hit\s on [R.runner_tag()].", CYBER_GUN_COLOR)
			if (struck[D] >= CYBER_GUN_PACKET)
				R.defense_burn(3, 3, "VULCAN")

#undef CYBER_GUN_RANGE
#undef CYBER_GUN_COLOR
#undef CYBER_GUN_SPIN
#undef CYBER_GUN_TURN
#undef CYBER_GUN_HEAT
#undef CYBER_GUN_BLOOM_MIN
#undef CYBER_GUN_BLOOM_MAX
#undef CYBER_GUN_BLOOM_STEP
#undef CYBER_GUN_PACKET
