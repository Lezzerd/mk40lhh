// ---------------------------------------------------------------------------
// СЕТЕВЫЕ СУЩНОСТИ. Общие для всех раннеров и живут сами по себе, даже когда в Сети
// никого: заводятся в технических туннелях, бродят сквозь стены и ломают технику
// вокруг себя -- временно, всё восстанавливается. Экипаж узнаёт о них по сбоям и по радио.
//
// Охотятся на устройства своего вида и на людей со слабым льдом, размножаются: infestation.dm.
//
//  * ПОЛТЕРГЕЙСТ -- хлопает шлюзами и клинит их, мигает светом;
//  * ПИЯВКА      -- пьёт заряд APC и крепнет от него, иногда роняет питание отсека;
//  * КРИКУН      -- говорит голосами интеркомов, автоматов и пожарных датчиков;
//  * ЧЕРВЬ       -- гасит консоли и ослепляет камеры.
//
// Как убрать: сброс антивируса рядом (программа NTOS или кнопка, загорающаяся на APC
// отсека), QUARANTINE, VULCAN сисопа, оружие раннера (duel.dm) и LOGIC BOMB. Прикоснуться к
// сущности в Сети -- ожог деки, а подойдёшь близко -- бросится сама (combat.dm). Убивший сущность раннер остужает деку.
// ---------------------------------------------------------------------------
#define CYBER_ANOM_FIRST_MIN  (25 MINUTES)   // от начала раунда
#define CYBER_ANOM_FIRST_MAX  (40 MINUTES)
#define CYBER_ANOM_GAP_MIN    (25 MINUTES)
#define CYBER_ANOM_GAP_MAX    (40 MINUTES)
#define CYBER_ANOM_LIFE       (6 MINUTES)
#define CYBER_ANOM_MAX        2
#define CYBER_ANOM_TICK       (2 SECONDS)
#define CYBER_ANOM_AUDIENCE   16             // дальше от живых игроков сбоев не устраивает
#define CYBER_ANOM_RADIUS     4              // в этом радиусе ломается техника
#define CYBER_ANOM_FAULT_GAP  (6 SECONDS)
#define CYBER_ANOM_GRACE      (20 SECONDS)   // тишина после появления
#define CYBER_ANOM_HP         20
#define CYBER_ANOM_CAGE_TIME  (20 SECONDS)
#define CYBER_ANOM_CAGE_RANGE 6
#define CYBER_ANOM_WALL_TIME  (90 SECONDS)   // сколько стоит лёд у чужой точки входа

/datum/cyber_anomaly
	var/name = "ANOMALY"
	var/state = "ent_polter"
	var/color = "#ffffff"
	var/desc = ""
	var/cry
	var/turf/spot
	var/heading
	var/hp = CYBER_ANOM_HP
	var/expire = 0
	var/caged_until = 0
	var/was_caged = FALSE
	var/next_fault = 0
	var/next_report = 0
	var/dead = FALSE
	/// FALSE -- сама в Сети не заводится: её кто-то присылает
	var/wild = TRUE
	/// подписана антивирусом: ни сброс, ни инфотехник её не тронут
	var/signed = FALSE
	/// "\ref раннера" -> когда его снова можно обжечь
	var/list/burned = list()
	/// APC отсека, на котором сейчас горит кнопка антивируса
	var/obj/machinery/power/apc/lit_apc

/datum/cyber_anomaly/polter
	name = "SETUP"
	state = "ent_polter"
	color = "#a48ad8"
	desc = "It says Next, Next, Next. Doors and lights agree."
	cry = 'sound/effects/ghost.ogg'

/datum/cyber_anomaly/leech
	name = "LEECHER"
	state = "ent_leech"
	color = "#86dc7c"
	desc = "It takes from the power grid and gives nothing back. 99%."
	cry = 'sound/hallucinations/growl1.ogg'

/datum/cyber_anomaly/screamer
	name = "INTRO"
	state = "ent_screamer"
	color = "#dc6080"
	desc = "It sends greetings through every speaker it can reach. It cannot be skipped."
	cry = 'sound/hallucinations/wail.ogg'

/datum/cyber_anomaly/worm
	name = "AUTORUN"
	state = "ent_worm"
	color = "#cf9f5c"
	desc = "Somebody put in the wrong disk. Consoles go dark along its path."
	cry = 'sound/effects/screech.ogg'

/datum/cyber_anomaly/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.anomalies -= src
	light_apc(null)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.drop_anomaly_image(src)
	spot = null
	return ..()


// ---------------------------------------------------------------------------
// Жизнь сущности
// ---------------------------------------------------------------------------
/// Срок и клетка. TRUE -- на этом такте сущность ничего не делает.
/datum/cyber_anomaly/proc/on_hold()
	if (dead)
		return TRUE
	if (world.time >= expire)
		vanish()
		return TRUE
	. = caged_until > world.time
	if (. != was_caged)
		was_caged = .
		redraw()

/datum/cyber_anomaly/proc/tick()
	if (on_hold())
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	prowl(web)
	touch_runners(web)
	if (world.time >= next_fault)
		next_fault = world.time + CYBER_ANOM_FAULT_GAP + rand(0, 30)
		if (watched())
			fault()
		fed()
		if (world.time >= next_report)
			next_report = world.time + 100 SECONDS
			report()

/// Шаг: в основном прямо, сквозь стены, но не в космос и не в отсек без APC.
/datum/cyber_anomaly/proc/wander(singleton/cyber_web/web)
	if (!heading || prob(20))
		heading = pick(GLOB.cardinal)
	for (var/i = 1 to 4)
		var/turf/N = get_step(spot, heading)
		if (web.anomaly_turf_ok(N) && !web.guards[N])
			var/turf/old = spot
			spot = N
			moved(web, old)
			return
		heading = turn(heading, 90)

/datum/cyber_anomaly/proc/moved(singleton/cyber_web/web, turf/old, time = 12)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.glide_anomaly(src, old, time)
	var/area/A = spot.loc
	light_apc(A.apc)

/// Кнопка антивируса загорается на APC того отсека, где сейчас сущность.
/datum/cyber_anomaly/proc/light_apc(obj/machinery/power/apc/A)
	if (lit_apc == A)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/machinery/power/apc/old = lit_apc
	lit_apc = A
	web.refresh_apc_button(old)
	web.refresh_apc_button(A)

/datum/cyber_anomaly/proc/touch_runners(singleton/cyber_web/web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.loc == spot)
			burn(R)

/datum/cyber_anomaly/proc/burn(mob/observer/cyberspace/R)
	var/key = "\ref[R]"
	if (dead || caged_until > world.time || burned[key] > world.time || R.leaving)
		return
	burned[key] = world.time + 5 SECONDS
	if (R.deck)
		R.deck.add_heat(15)
		R.deck.take_internal_damage(R.sysop_rights() ? 2 : 4)
	R.stun_to(world.time + 8)
	R.console_error("[name] passes through you. [desc]")
	R.cyber_shake(6, 8)
	R.command_flash()
	R.purge_flash()
	sound_to(R, sound(cry, volume = 45))

/// Защитники узнают о сущности, только если сами в Сети: экипажу корабля Веб ничего не сообщает.
/datum/cyber_anomaly/proc/report()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (!R.leaving && R.sysop_rights() && R.same_net(spot))
			R.console_print("NETWORK WATCH: [name] in [cyber_area_name(spot)]. [desc]", color)
			sound_to(R, sound('sound/misc/notice1.ogg', volume = 40))

/datum/cyber_anomaly/proc/vanish()
	dead = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.fade_anomaly(src)
	QDEL_IN(src, 8)

/// Урон. В карантине -- двойной. source -- раннер, если бил он.
/datum/cyber_anomaly/proc/hurt(amount, mob/observer/cyberspace/source)
	if (dead)
		return
	if (caged_until > world.time)
		amount *= 2
	hp -= amount
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, color, 3, 5)
		if (R.z == spot.z && get_dist(R, spot) <= 12)
			R.ice_shards(spot, 8, 28)
			sound_to(R, sound('sound/effects/bsd_zap_2.ogg', volume = 30))
	if (hp > 0)
		redraw()
		return
	dead = TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, "#ffffff", 9, 9)
		R.cyber_ring(spot, color, 14, 14)
		R.fade_anomaly(src)
		if (R.z == spot.z && get_dist(R, spot) <= 14)
			R.cyber_title("[name] DELETED", cyber_area_name(spot), color)
			R.cyber_shake(4, 7)
			sound_to(R, sound(cry, volume = 50))
			sound_to(R, sound('sound/effects/cascade.ogg', volume = 25))
	cyber_malfunction_fx(spot, color)
	playsound(spot, 'sound/effects/EMPulse.ogg', 40, FALSE)
	if (source)
		if (source.deck)
			source.deck.heat = max(0, source.deck.heat - 40)
		source.console_print("[name] erased.", CYBER_COLOR_LINKED)
	QDEL_IN(src, 8)


// ---------------------------------------------------------------------------
// Сбои. Всё временное: ничего не ломается насовсем.
// ---------------------------------------------------------------------------
/// До count работающих машин типа path рядом с сущностью. Добыча -- первой, заражённые не трогает:
/// погасить их значило бы убить своё гнездо.
/datum/cyber_anomaly/proc/machines(path, count)
	. = list()
	var/list/all = list()
	for (var/obj/machinery/M in range(CYBER_ANOM_RADIUS, spot))
		if (!istype(M, path) || M.cyber_nest || !M.operable())
			continue
		if (M == prey)
			. += M
		else
			all += M
	while (length(all) && length(.) < count)
		. += pick_n_take(all)

/datum/cyber_anomaly/proc/fault()
	return

/// Есть ли рядом живой игрок: без зрителей железо не мучаем, это только нагрузка на сервер.
/datum/cyber_anomaly/proc/watched()
	for (var/mob/M in GLOB.player_list)
		var/turf/T = get_turf(M)
		if (T && T.z == spot.z && get_dist(T, spot) <= CYBER_ANOM_AUDIENCE && !isghost(M))
			return TRUE
	return FALSE

/// Мигнуть несколькими лампами. Каждое мигание -- пересчёт освещения, поэтому отсек целиком не трогаем никогда.
/proc/cyber_blink_lights(atom/center, radius, count, times, area/only)
	var/turf/T = get_turf(center)
	if (!T)
		return
	var/list/lamps = list()
	for (var/obj/machinery/light/L in range(radius, T))
		if (L.on && !L.flickering && (!only || get_area(L) == only))
			lamps += L
	while (length(lamps) && count-- > 0)
		var/obj/machinery/light/L = pick_n_take(lamps)
		L.flicker(times)

/obj/machinery/power/apc/proc/cyber_flicker(times = 4)
	cyber_blink_lights(src, 7, 5, min(times, 6), area)

/datum/cyber_anomaly/polter/fault()
	cyber_blink_lights(spot, CYBER_ANOM_RADIUS, 3, 4)
	for (var/obj/machinery/door/airlock/D in machines(/obj/machinery/door/airlock, 2))
		if (istype(D, /obj/machinery/door/window) || D.locked || D.welded || !D.arePowerSystemsOn())
			continue
		cyber_malfunction_fx(D, color)
		if (D.density && prob(70))
			D.open()
		else if (!D.density)
			D.close()
		if (prob(30))
			D.lock()
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_unjam_door), D), 10 SECONDS)
	playsound(spot, 'sound/effects/ghost2.ogg', 15, TRUE)

/proc/cyber_unjam_door(obj/machinery/door/airlock/D)
	if (!QDELETED(D) && D.locked)
		D.unlock()

/datum/cyber_anomaly/leech/fault()
	var/area/A = spot.loc
	var/obj/machinery/power/apc/P = A.apc
	if (istype(prey, /obj/machinery/power/apc) && get_dist(spot, prey) <= 1)
		P = prey
	if (!P || !P.operating || P.cyber_nest)
		return
	var/obj/item/cell/cell = P.get_cell()
	if (cell && cell.charge > 0)
		cell.use(min(cell.charge, cell.maxcharge * 0.06))
		if (prob(25) && hp < max_hp * 1.5)
			hp += 2
			redraw()
	cyber_malfunction_fx(P, color)
	playsound(P, 'sound/effects/sparks2.ogg', 30, TRUE)
	P.cyber_flicker(4)
	if (prob(5))
		P.energy_fail(8)

/datum/cyber_anomaly/screamer/fault()
	var/list/mouths = list()
	for (var/obj/item/device/radio/intercom/I in range(CYBER_ANOM_RADIUS, spot))
		if (I.on)
			mouths += I
	mouths += machines(/obj/machinery/vending, 2)
	if (length(mouths))
		var/obj/M = pick(mouths)
		cyber_malfunction_fx(M, color, FALSE)
		playsound(M, pick('sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/over_here1.ogg', 'sound/hallucinations/turn_around1.ogg', 'sound/misc/interference.ogg'), 45, TRUE)
	for (var/obj/machinery/vending/V in machines(/obj/machinery/vending, 1))
		if (prob(30))
			V.throw_item()
	if (prob(12))
		for (var/obj/machinery/firealarm/F in machines(/obj/machinery/firealarm, 1))
			F.alarm()
			cyber_malfunction_fx(F, color)
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_reset_firealarm), F), 20 SECONDS)

/proc/cyber_reset_firealarm(obj/machinery/firealarm/F)
	if (!QDELETED(F))
		F.reset()

/datum/cyber_anomaly/worm/fault()
	for (var/obj/machinery/computer/C in machines(/obj/machinery/computer, 2))
		if (!C.set_stat(MACHINE_STAT_NOPOWER, TRUE))
			continue
		C.queue_icon_update()
		cyber_malfunction_fx(C, color)
		addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_restore_power), C), rand(15, 25) SECONDS)
	for (var/obj/machinery/camera/K in machines(/obj/machinery/camera, 1))
		if (K.isEmpProof() || !K.set_stat(MACHINE_STAT_EMPED, TRUE))
			continue
		K.affected_by_emp_until = world.time + 30 SECONDS   // снимет сама камера
		K.update_icon()
		K.update_coverage()
		START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)
		cyber_malfunction_fx(K, color)

/// Питание консоли пересчитывается по отсеку: если его и правда нет, она останется тёмной.
/proc/cyber_restore_power(obj/machinery/M)
	if (!QDELETED(M))
		M.power_change()
		M.queue_icon_update()


// ---------------------------------------------------------------------------
// Веб: реестр, появление, антивирус
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/anomalies = list()
	var/next_anomaly = 0

/hook/roundstart/proc/cyber_start_anomalies()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.next_anomaly = world.time + rand(CYBER_ANOM_FIRST_MIN, CYBER_ANOM_FIRST_MAX)
	web.anomaly_tick()
	return TRUE

/singleton/cyber_web/proc/anomaly_tick()
	addtimer(new Callback(src, PROC_REF(anomaly_tick)), CYBER_ANOM_TICK)   // первым: ошибка в сущности не остановит цикл
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		A.tick()
	if (world.time >= next_anomaly && loose_anomalies() < CYBER_ANOM_MAX)
		next_anomaly = world.time + rand(CYBER_ANOM_GAP_MIN, CYBER_ANOM_GAP_MAX)
		spawn_anomaly()

/singleton/cyber_web/proc/anomaly_turf_ok(turf/T)
	if (!T || istype(T, /turf/space) || istype(T, /turf/simulated/open))
		return FALSE
	var/area/A = T.loc
	return A && !istype(A, /area/space) && A.apc

/// Сами сущности заводятся только в технических туннелях: там, где давно никто не чистил.
/singleton/cyber_web/proc/anomaly_den_ok(turf/T)
	return istype(T, /turf/simulated/floor) && istype(T.loc, /area/maintenance) && anomaly_turf_ok(T) && !guards[T]

/// Виды, которые заводятся сами.
/proc/cyber_wild_anomalies()
	. = list()
	for (var/path in subtypesof(/datum/cyber_anomaly))
		var/datum/cyber_anomaly/A = path
		if (initial(A.wild))
			. += path

/// Сущность встала на место.
/datum/cyber_anomaly/proc/settled()
	return

/singleton/cyber_web
	/// технические туннели корабля
	var/list/tunnels

/// Случайное место в туннелях корабля.
/singleton/cyber_web/proc/tunnel_spot()
	if (!tunnels)
		tunnels = list()
		for (var/area/maintenance/A in world)
			if (A.apc && aboard(A.apc.z))
				tunnels += A
	for (var/i = 1 to 8)
		if (!length(tunnels))
			return null
		var/list/spots = list()
		for (var/turf/simulated/floor/T in pick(tunnels))
			if (aboard(T.z) && anomaly_den_ok(T))
				spots += T
		if (length(spots))
			return pick(spots)
	return null

/// Выпустить сущность. Без места -- случайный техтуннель, без типа -- случайный вид. quiet -- без
/// объявлений: в ионную бурю их слишком много (signal.dm).
/singleton/cyber_web/proc/spawn_anomaly(path, turf/at, quiet = FALSE)
	if (!at)
		at = tunnel_spot()
	if (!at || !anomaly_turf_ok(at))
		return null
	if (!path)
		path = pick(cyber_wild_anomalies())
	var/datum/cyber_anomaly/A = new path
	A.spot = at
	A.expire = world.time + CYBER_ANOM_LIFE
	A.next_fault = world.time + CYBER_ANOM_GRACE
	anomalies += A
	var/area/AR = at.loc
	A.light_apc(AR.apc)
	A.settled()
	refresh_around(at)
	if (quiet)
		return A
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.same_net(at))
			continue
		R.console_print("Something without a signature has entered the Web near [cyber_area_name(at)].", A.color)
		R.system_voice("anomaly", TRUE)
		if (R.z == at.z)
			sound_to(R, sound(A.cry, volume = 25))
	cyber_log("A network entity ([A.name]) appeared in cyberspace.", null, at)
	return A

/singleton/cyber_web/proc/nearest_anomaly(turf/T, reach)
	var/best = reach + 1
	for (var/datum/cyber_anomaly/A in anomalies)
		if (A.dead || !A.spot || A.spot.z != T.z)
			continue
		var/d = get_dist(T, A.spot)
		if (d < best)
			best = d
			. = A

/// На APC горит кнопка антивируса, пока в отсеке сущность, а не только при чужом прокси.
/singleton/cyber_web/apc_compromised(obj/machinery/power/apc/P)
	. = ..()
	if (.)
		return
	for (var/datum/cyber_anomaly/A in anomalies)
		if (P && !A.dead && A.lit_apc == P)
			return TRUE

/// Сброс убивает сущность, если его зона подошла к ней на три тайла.
/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_anomaly/A in anomalies.Copy())
		if (A.dead)
			continue
		for (var/turf/T in range(3, A.spot))
			if (P.turfs[T])
				A.hurt(100)
				break


// ---------------------------------------------------------------------------
// Раннер: вид, касание, поиск
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_anomalies = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_anomalies)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.dead || !A.spot || A.spot.z != z || !visible[A.spot])
			continue
		keep[A] = TRUE
		if (!shown_anomalies[A])
			var/image/I = anomaly_image(A)
			shown_anomalies[A] = I
			client.images += I
	prune(shown_anomalies, keep)

/mob/observer/cyberspace/proc/anomaly_image(datum/cyber_anomaly/A)
	var/image/I = image(CYBER_ICON, A.spot, A.state)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX - 0.2
	I.color = A.color
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/label = image(loc = A.spot)
	label.plane = CYBER_PLANE_TEXT
	label.color = A.color
	label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
	cyber_draw_text(label, "[A.name][A.generation ? " SPAWN" : ""] [ceil(A.shown_hp())]", 34)
	I.overlays += label
	if (A.caged_until > world.time)
		var/image/K = image(CYBER_ICON, "cage")
		K.color = "#6cd8b8"
		K.appearance_flags = RESET_COLOR
		K.transform = matrix(1.2, 0, 0, 0, 1.2, 0)
		I.overlays += K
		I.alpha = 160
		return I
	// дышит и рвётся по горизонтали, как плохой сигнал
	var/k = A.generation ? 0.6 : 1   // отродье мельче
	animate(I, transform = matrix(1.5 * k, 0, 0, 0, 1.5 * k, 0), alpha = 255, time = 6, loop = -1, easing = SINE_EASING)
	animate(transform = matrix(1.9 * k, 0, 0, 0, 1.2 * k, 0), alpha = 150, time = 1)
	animate(transform = matrix(1.25 * k, 0, 0, 0, 1.25 * k, 0), alpha = 220, time = 6, easing = SINE_EASING)
	return I

/// Прочность в подписи.
/datum/cyber_anomaly/proc/shown_hp()
	return hp

/datum/cyber_anomaly/proc/redraw()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.drop_anomaly_image(src)
	web.refresh_around(spot)

/mob/observer/cyberspace/proc/drop_anomaly_image(datum/cyber_anomaly/A)
	var/image/I = shown_anomalies[A]
	if (I && client)
		client.images -= I
	shown_anomalies -= A

/mob/observer/cyberspace/proc/glide_anomaly(datum/cyber_anomaly/A, turf/old, time = 12)
	var/image/I = shown_anomalies[A]
	if (!I)
		return
	I.loc = A.spot
	I.pixel_x = (old.x - A.spot.x) * world.icon_size
	I.pixel_y = (old.y - A.spot.y) * world.icon_size
	animate(I, pixel_x = 0, pixel_y = 0, time = time, easing = SINE_EASING, flags = ANIMATION_PARALLEL)

/mob/observer/cyberspace/proc/fade_anomaly(datum/cyber_anomaly/A)
	var/image/I = shown_anomalies[A]
	if (!I)
		return
	shown_anomalies -= A
	animate(I, transform = matrix(3.5, 0, 0, 0, 0.1, 0), color = "#ffffff", alpha = 0, time = 6)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 7)

/mob/observer/cyberspace/cyber_step(direction)
	. = ..()
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.spot == loc)
			A.burn(src)

/mob/observer/cyberspace/proc/anomaly_bearings(reach)
	for (var/datum/cyber_anomaly/A in web.anomalies)
		if (A.dead || !A.spot)
			continue
		var/same = A.spot.z == z
		if (reach && (!same || get_dist(src, A.spot) > reach))
			continue
		console_print("[A.name]  [same ? "[cyber_bearing(src, A.spot)]" : "another deck, [cyber_area_name(A.spot)]"][A.caged_until > world.time ? "  QUARANTINED" : ""]", A.color)

/mob/observer/cyberspace/do_ping()
	. = ..()
	anomaly_bearings(CYBER_PING_RANGE * 2)

/mob/observer/cyberspace/console_scan()
	. = ..()
	anomaly_bearings(sysop_rights() ? 0 : CYBER_PING_RANGE)   // сисоп видит все палубы


// ---------------------------------------------------------------------------
// QUARANTINE (сисоп и ИИ)
//   сущность           клетка: замирает, перестаёт ломать технику, получает двойной урон;
//   сущность в клетке  ещё раз -- архив: она уходит в кэш деки файлом. Файл пишется на дискету, как любая добыча,
//                      и выпускается с любого компьютера (deckware, Release) -- живой и злой;
//   чужой раннер       лёд вокруг его точки входа: обратно в тело дорога закрыта, пока лёд не разбит.
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech/quarantine
	name = "QUARANTINE"
	desc = "Cages a network entity for twenty seconds: it stops moving and breaking equipment, and takes double damage. Cast it on a caged entity to archive it in the deck. On a foreign runner, it walls up the place they came in through."
	heat = 15
	cooldown = 12 SECONDS
	command = "quarantine"
	usage = "quarantine"

/singleton/cyber_script/tech/quarantine/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	var/datum/cyber_anomaly/A = user.web.nearest_anomaly(at || user.loc, at ? 1 : CYBER_ANOM_CAGE_RANGE)
	if (A && get_dist(user, A.spot) <= CYBER_ANOM_CAGE_RANGE + 3)
		return A
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.leaving && R.entry_turf && !R.sysop_rights() && R.z == user.z && get_dist(user, R) <= CYBER_ANOM_CAGE_RANGE + 3 && (!at || get_dist(R, at) <= 1))
			return R

/singleton/cyber_script/tech/quarantine/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!istype(user, /mob/observer/cyberspace/ai))
		. = ..()
	if (.)
		return
	var/datum/cyber_anomaly/A = prey(user)
	if (!A)
		return "QUARANTINE: nothing there to lock up."
	if (istype(A) && A.caged_until > world.time)
		if (!A.file_type)
			return "QUARANTINE: [A.name] does not fit into a file."
		if (length(user.deck.loot) >= user.deck.loot_max)
			return "QUARANTINE: the deck cache is full."

/singleton/cyber_script/tech/quarantine/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_anomaly/A = prey(user)
	if (!istype(A))
		if (A)
			wall_up(user, A)
		return
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.cyber_ring(A.spot, "#6cd8b8", 4, 7)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 40))
	if (A.caged_until > world.time)
		A.archive(user)
		return
	A.caged_until = world.time + CYBER_ANOM_CAGE_TIME
	A.was_caged = TRUE
	A.redraw()
	user.console_print("QUARANTINE: [A.name] caged.", "#6cd8b8")

/singleton/cyber_script/tech/quarantine/proc/wall_up(mob/observer/cyberspace/user, mob/observer/cyberspace/R)
	var/count = 0
	for (var/turf/T in range(1, R.entry_turf))
		if (user.web.raise_temp_ice(T, CYBER_ANOM_WALL_TIME))
			count++
	user.console_print("QUARANTINE: [R.runner_tag()], entry in [cyber_area_name(R.entry_turf)], [count] block\s of ICE.", "#6cd8b8")
	user.data_stream_fx(R.loc, "#6cd8b8", 6)
	R.console_error("Something heavy closes over the way you came in.")
	sound_to(R, sound('sound/machines/BoltsDown.ogg', volume = 45))
	user.web.redraw_runners()

/datum/cyber_anomaly
	/// каким файлом она становится в архиве; null -- в файл не лезет
	var/file_type

/datum/cyber_anomaly/polter
	file_type = /singleton/cyber_specimen/polter
/datum/cyber_anomaly/leech
	file_type = /singleton/cyber_specimen/leech
/datum/cyber_anomaly/screamer
	file_type = /singleton/cyber_specimen/screamer
/datum/cyber_anomaly/worm
	file_type = /singleton/cyber_specimen/worm

/datum/cyber_anomaly/proc/archive(mob/observer/cyberspace/user)
	user.deck.loot += GET_SINGLETON(file_type)
	cyber_log("archived a network entity ([name]).", user, spot)
	user.console_print("[name] archived. It is still moving in there.", color)
	sound_to(user, sound(cry, volume = 30))
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.ice_shards(spot, 10, 24, color)
	vanish()

/// Пойманная сущность в кэше деки и на дискете.
/singleton/cyber_specimen
	var/name
	var/id
	var/path

/singleton/cyber_specimen/polter
	name = "SETUP"
	id = "poltergeist"
	path = /datum/cyber_anomaly/polter
/singleton/cyber_specimen/leech
	name = "LEECHER"
	id = "leech"
	path = /datum/cyber_anomaly/leech
/singleton/cyber_specimen/screamer
	name = "INTRO"
	id = "screamer"
	path = /datum/cyber_anomaly/screamer
/singleton/cyber_specimen/worm
	name = "AUTORUN"
	id = "worm"
	path = /datum/cyber_anomaly/worm

/datum/computer_file/data/cyber_specimen
	filetype = "ENT"
	size = 16
	read_only = TRUE
	do_not_edit = TRUE
	var/specimen

/// Одна сущность -- один файл: копия пуста.
/datum/computer_file/data/cyber_specimen/clone(rename = 0)
	return null

/datum/computer_file/data/cyber_specimen/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_specimen/proc/setup(singleton/cyber_specimen/S)
	specimen = S.type
	filename = "[S.id]_[rand(100, 999)]"
	stored_data = "\[b\]ARCHIVE\[/b\]\[br\]The contents change every time you look."

/// Выпустить с этого компьютера. Текст отказа или null.
/datum/computer_file/data/cyber_specimen/proc/release(atom/host, mob/user)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_specimen/S = GET_SINGLETON(specimen)
	var/turf/T = get_turf(host)
	if (!S || !T || !web.ntnet_on(T.z))
		return "No NTNet: there is nowhere to let it out."
	if (!web.anomaly_turf_ok(T))
		return "This compartment has no power grid to live in."
	if (!web.spawn_anomaly(S.path, T))
		return "It does not want to come out."
	cyber_malfunction_fx(host, CYBER_COLOR_BREACHED)
	playsound(host, 'sound/machines/buzz-two.ogg', 50, FALSE)
	host.visible_message(SPAN_WARNING("The screen of \the [host] goes black, and something moves across it."))
	cyber_log("released an archived entity ([S.name]).", user, T)


// ---------------------------------------------------------------------------
// Маяк для проверки: в руке открывает меню и вызывает событие прямо здесь
// ---------------------------------------------------------------------------
/obj/item/device/cyber_test_beacon
	name = "network test beacon"
	desc = "A debugging tool. Summons network entities and military segments where you stand."
	icon = CYBER_ITEM_ICON
	icon_state = "beacon"
	w_class = ITEM_SIZE_TINY

/obj/item/device/cyber_test_beacon/attack_self(mob/user)
	var/list/options = list("Military segment" = "mil", "Script schematic" = "schem", "Ion storm" = "ion")
	for (var/path in cyber_wild_anomalies())
		var/datum/cyber_anomaly/A = path
		options["Entity: [initial(A.name)]"] = path
	var/choice = input(user, "Summon what?", name) as null | anything in options
	if (!choice || QDELETED(src) || user.incapacitated() || loc != user)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(user)
	if (options[choice] == "ion")
		web.start_ion_storm(1)
		to_chat(user, SPAN_NOTICE("The Web is tearing for three minutes."))
		return
	if (options[choice] == "schem")
		web.spawn_schematic(T.z, T)
		to_chat(user, SPAN_NOTICE("Summoned."))
		return
	if (options[choice] != "mil")
		var/done = web.spawn_anomaly(options[choice], T)
		to_chat(user, done ? SPAN_NOTICE("Summoned.") : SPAN_WARNING("This compartment has no APC."))
		return
	if (!length(web.runners))
		to_chat(user, SPAN_WARNING("Nobody is in the Web: a segment erases itself at once. Have a runner jack in first."))
		return
	var/built = web.spawn_milbase(T.z, T)
	to_chat(user, built ? SPAN_NOTICE("Summoned.") : SPAN_WARNING("No room here (7x7 without fortresses, space or runners nearby), or a segment already exists."))

#undef CYBER_ANOM_WALL_TIME
#undef CYBER_ANOM_FIRST_MIN
#undef CYBER_ANOM_FIRST_MAX
#undef CYBER_ANOM_GAP_MIN
#undef CYBER_ANOM_GAP_MAX
#undef CYBER_ANOM_LIFE
#undef CYBER_ANOM_MAX
#undef CYBER_ANOM_TICK
#undef CYBER_ANOM_RADIUS
#undef CYBER_ANOM_FAULT_GAP
#undef CYBER_ANOM_GRACE
#undef CYBER_ANOM_HP
#undef CYBER_ANOM_CAGE_TIME
#undef CYBER_ANOM_CAGE_RANGE
