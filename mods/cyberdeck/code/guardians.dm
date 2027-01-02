// ---------------------------------------------------------------------------
// СТОРОЖА ТЁМНОЙ СЕТИ. Живут у заброшенных дата-крепостей (den.dm), общие для всех раннеров. Своей стороны у них нет:
// бьют любого, кто в деке, и инфотехника тоже. Каждый приём виден заранее, у каждого есть ответ, после нескольких --
// передышка. Устроены по образцу NetWizard.
//
//  ESCROW    посредник. Монета забирает у раннера один готовый скрипт "на хранение"; пока держит чужое, бьётся
//            вполсилы больнее: урон по нему режется. Сбей замах или убей -- всё вернёт. УСЛОВИЯ: горит та половина
//            круга, где стоит раннер, -- перебегай на другую, мимо него.
//  CONTRACT  наёмник. Почти невидим, стреляет издалека по черте и тут же меняет место. Раненый ведёт двумя стволами:
//            второй -- туда, куда раннер бежит. Вплотную -- нож. Отстрелялся -- перезаряжается на виду.
//  RANSOM    замок. Шифрует пол: помеченные плитки становятся льдом. Цепь подтягивает к себе. Раненый ставит срок:
//            не сорвёшь уроном -- платят все, кого он видит.
//  ONION     хозяин крепости, сидит внутри. Три слоя; каждый надо снять отдельно, и каждый следующий злее. Его
//            выстрел идёт через два узла, и щит надо держать к последнему. Второй приём -- разрывы на опережение.
// Новый сторож: подтип guardian с cast(), потом -- в garrison у крепости.
// ---------------------------------------------------------------------------
#define CYBER_GUARD_LEASH   17               // дальше от ядра за раннером не ходят
#define CYBER_GUARD_MEMORY  (20 SECONDS)
#define CYBER_GUARD_PURGE   8                // сброс антивируса их только ранит
#define CYBER_ESCROW_HOLD   (30 SECONDS)
#define CYBER_RANSOM_LOCK   (8 SECONDS)
#define CYBER_RANSOM_DUE    40
#define CYBER_ONION_LAYER   20

/datum/cyber_anomaly
	/// приписана к месту: в счёт гуляющих по Сети не идёт
	var/garrison = FALSE

/// Сколько сущностей гуляет само по себе.
/singleton/cyber_web/proc/loose_anomalies()
	. = 0
	for (var/datum/cyber_anomaly/A in anomalies)
		if (!A.garrison)
			.++

/datum/cyber_anomaly/guardian
	wild = FALSE
	broods = 0
	bursts = FALSE
	garrison = TRUE
	cry = 'sound/effects/screech.ogg'
	var/greeting = ""
	var/datum/cyber_fortress/military/den/den
	var/turf/post
	var/mob/observer/cyberspace/grudge
	var/grudge_until = 0
	/// "\ref раннера" -> когда его снова можно поприветствовать
	var/list/greeted = list()
	/// вид между приёмами
	var/rest_state
	var/see = 9
	var/cast_range = 8
	var/pace = 6
	var/max_mana = 3
	var/mana = 3
	var/cast_gap = 16
	var/tired = 28
	var/next_cast = 0
	var/next_blink = 0
	var/spell_id = 0
	var/wind_hurt = 0
	/// столько урона за замах его срывает
	var/wind_break = 5

/datum/cyber_anomaly/guardian/settled()
	expire = INFINITY
	rest_state = state
	if (!post)
		post = spot
	next_cast = world.time + 1 SECOND
	addtimer(new Callback(src, PROC_REF(think)), rand(5, 15))

/datum/cyber_anomaly/guardian/Destroy()
	if (den)
		den.guardians -= src
		if (dead)
			den.garrison -= type
	den = null
	grudge = null
	post = null
	return ..()

/// Общий такт только следит за сроком и клеткой.
/datum/cyber_anomaly/guardian/tick()
	if (dead)
		return
	if (world.time >= expire)                // убрал админ
		vanish()
		return
	var/caged = caged_until > world.time
	if (caged != was_caged)
		was_caged = caged
		redraw()

/datum/cyber_anomaly/guardian/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/guardian/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/guardian/provoke(mob/observer/cyberspace/R, called = FALSE)
	if (dead || !istype(R) || !fair(R))
		return
	if (grudge != R)
		greet(R)
	grudge = R
	grudge_until = world.time + CYBER_GUARD_MEMORY

/datum/cyber_anomaly/guardian/proc/greet(mob/observer/cyberspace/R)
	if (!greeting || R.z != spot.z || get_dist(R, spot) > 14 || greeted["\ref[R]"] > world.time)
		return
	greeted["\ref[R]"] = world.time + 1 MINUTE
	R.cyber_title(name, greeting, CYBER_COLOR_DARK, 18)
	R.cyber_ring(spot, CYBER_COLOR_DARK, 5, 8)
	sound_to(R, cyber_tone(cry, volume = 35, frequency = 0.7))

/datum/cyber_anomaly/guardian/proc/fair(mob/observer/cyberspace/R)
	return !QDELETED(R) && !R.leaving && R.client && R.deck && !R.web_suspended && !length(R.loading_fx) && isturf(R.loc)

/datum/cyber_anomaly/guardian/proc/reachable(mob/observer/cyberspace/R)
	return fair(R) && R.z == spot.z && get_dist(R, den ? den.core : spot) <= CYBER_GUARD_LEASH

/datum/cyber_anomaly/guardian/proc/choose(singleton/cyber_web/web)
	if (grudge && world.time < grudge_until && reachable(grudge))
		return grudge
	grudge = null
	var/best = see + 1
	for (var/mob/observer/cyberspace/R in web.runners)
		if (!reachable(R) || get_dist(R, spot) >= best || !web.clear_shot(spot, get_turf(R)))
			continue
		best = get_dist(R, spot)
		. = R
	if (.)
		provoke(.)

/datum/cyber_anomaly/guardian/proc/think()
	if (QDELETED(src) || dead || !spot)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/R = choose(web)
	addtimer(new Callback(src, PROC_REF(think)), R ? pace : 2 SECONDS)
	if (caged_until > world.time || winding || staggered_until > world.time)
		return
	if (!R)
		mana = max_mana
		if (post && post.z == spot.z && spot != post)
			sidle(web, get_dir(spot, post))
		return
	var/turf/T = get_turf(R)
	var/d = get_dist(spot, T)
	if (d <= see && web.clear_shot(spot, T))
		grudge_until = world.time + CYBER_GUARD_MEMORY
	else
		if (world.time < next_blink || !blink(web, T))
			sidle(web, get_dir(spot, T))
		return
	if (world.time >= next_cast)
		if (mana <= 0)
			exhale()
			return
		if (d <= cast_range)
			mana--
			next_cast = world.time + cast_gap
			cast(web, R, T, d)
			return
	if (d < keep_away && prob(60))
		sidle(web, get_dir(T, spot))
	else if (d > max(1, keep_away))
		sidle(web, get_dir(spot, T))
	else if (prob(40))
		sidle(web, turn(get_dir(spot, T), pick(90, -90)))

/datum/cyber_anomaly/guardian/proc/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	return

/// Выдохся: стоит и молчит.
/datum/cyber_anomaly/guardian/proc/exhale()
	mana = max_mana
	next_cast = world.time + tired + 6
	sound_near('sound/weapons/smg_empty_alarm.ogg', 25, 0.5)
	stagger(tired)

/// Переставиться. TRUE, если получилось.
/datum/cyber_anomaly/guardian/proc/blink(singleton/cyber_web/web, turf/T)
	return FALSE

/// Свободный тайл не ближе near и не дальше far от T, откуда его видно.
/datum/cyber_anomaly/guardian/proc/perch(singleton/cyber_web/web, turf/T, near, far)
	var/list/around = list()
	for (var/turf/N in range(far, T))
		if (get_dist(N, T) >= near)
			around += N
	for (var/i = 1 to 40)
		if (!length(around))
			return null
		var/turf/N = pick_n_take(around)
		if (web.anomaly_turf_ok(N) && !web.guards[N] && !web.ice_level(N) && !web.gate_shut(N) && web.clear_shot(N, T))
			return N


// --- замах и удар ---
/datum/cyber_anomaly/guardian/proc/wind(time, datum/callback/cb, new_state)
	winding = TRUE
	wind_hurt = 0
	spell_id++
	if (new_state)
		state = new_state
	redraw()
	addtimer(new Callback(src, PROC_REF(unwind), spell_id, cb), time)

/datum/cyber_anomaly/guardian/proc/unwind(id, datum/callback/cb)
	if (QDELETED(src) || dead || !winding || id != spell_id)
		return
	winding = FALSE
	state = rest_state
	redraw()
	if (caged_until <= world.time)
		invoke_async(cb)

/datum/cyber_anomaly/guardian/stagger(time)
	spell_id++
	state = rest_state
	return ..()

/datum/cyber_anomaly/guardian/proc/hit_by(before)
	if (dead || !winding)
		return
	wind_hurt += before - hp
	if (wind_hurt >= wind_break)
		stagger(24)

/datum/cyber_anomaly/guardian/hurt(amount, mob/observer/cyberspace/source)
	if (!source)
		amount = min(amount, CYBER_GUARD_PURGE)
	var/before = hp
	. = ..()
	hit_by(before)

/datum/cyber_anomaly/guardian/graze(amount, mob/observer/cyberspace/source)
	var/before = hp
	. = ..()
	hit_by(before)
	provoke(source)

/datum/cyber_anomaly/guardian/proc/sound_near(what, volume = 30, frequency = 1)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == spot.z && get_dist(V, spot) <= 14)
			sound_to(V, cyber_tone(what, volume = volume, frequency = frequency))

/datum/cyber_anomaly/guardian/proc/warn(list/tiles, col, time)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == spot.z && get_dist(V, spot) <= 18)
			V.tile_warning(tiles, col, time)

/datum/cyber_anomaly/guardian/proc/ring(turf/T, col, size, time = 7)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z == T.z && get_dist(V, T) <= 16)
			V.cyber_ring(T, col, size, time)

/// Росчерк рисует любой раннер уровня: увидят его все, кто рядом.
/datum/cyber_anomaly/guardian/proc/beam(turf/from, turf/goal, col, time = 2)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners)
		if (V.z != spot.z)
			continue
		for (var/side in list(-3, 0, 3))
			V.shot_fx(from, goal, side ? col : "#ffffff", time, side, 2)
		return

/// Достать всех раннеров на тайлах. from -- откуда пришёл удар: для щитов.
/datum/cyber_anomaly/guardian/proc/smite(list/tiles, heat, damage, title, stun = 0, turf/from)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())
		if (dead || QDELETED(src) || !spot)
			return
		if (!fair(V) || !(V.loc in tiles) || answered(V, from || spot))
			continue
		if (stun)
			V.stun_to(world.time + stun)
		V.spark_fx(V.loc, color, 2)
		V.defense_burn(heat, damage, title, 0)

/// Разрыв 3x3 через time.
/datum/cyber_anomaly/guardian/proc/shellburst(turf/T, time, heat, damage, title)
	if (!T)
		return
	warn(range(1, T), "#ff5ad0", time)
	addtimer(new Callback(src, PROC_REF(burst_at), T, heat, damage, title), time)

/datum/cyber_anomaly/guardian/proc/burst_at(turf/T, heat, damage, title)
	if (QDELETED(src) || dead || !spot)
		return
	ring(T, "#ff5ad0", 4, 6)
	sound_near('sound/effects/bamf.ogg', 30)
	smite(range(1, T), heat, damage, title, 2, T)


// ---------------------------------------------------------------------------
// ESCROW
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/escrow
	name = "ESCROW"
	state = "ent_escrow"
	color = "#c9a23c"
	desc = "Neutral third party. Nobody has ever been refunded."
	greeting = "NEUTRAL THIRD PARTY"
	hp = 32
	max_hp = 32
	keep_away = 4
	max_mana = 4
	mana = 4
	/// что держит: list(раннер, ключ перезарядки)
	var/list/held = list()
	var/exhaling = FALSE

/datum/cyber_anomaly/guardian/escrow/Destroy()
	give_back()
	return ..()

/datum/cyber_anomaly/guardian/escrow/exhale()
	exhaling = TRUE
	..()
	exhaling = FALSE

/datum/cyber_anomaly/guardian/escrow/stagger(time)
	if (!exhaling)
		give_back()
	return ..()

/datum/cyber_anomaly/guardian/escrow/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 5 && prob(45))
		// та половина круга, где сейчас раннер
		var/dx = T.x - spot.x
		var/dy = T.y - spot.y
		var/list/pan = list()
		for (var/turf/N in range(5, spot))
			if (N != spot && (N.x - spot.x) * dx + (N.y - spot.y) * dy > 0 && !web.ice_level(N))
				pan += N
		warn(pan, "#ffb43a", 17)
		sound_near('sound/effects/EMPulse.ogg', 20, 0.8)
		wind(17, new Callback(src, PROC_REF(terms), pan))
		return
	var/sx = clamp(T.x - spot.x, -1, 1)
	var/sy = clamp(T.y - spot.y, -1, 1)
	for (var/off in list(-2, 0, 2))
		var/turf/G = locate(T.x - sy * off, T.y + sx * off, T.z)
		if (!G || G == spot)
			continue
		var/datum/cyber_shot/coin/C = new
		C.broker = src
		C.launch(spot, G)
	sound_near('sound/machines/ping.ogg', 25, 0.8)

/datum/cyber_anomaly/guardian/escrow/proc/terms(list/pan)
	ring(spot, "#ffb43a", 10, 6)
	sound_near('sound/effects/bamf.ogg', 35, 0.7)
	smite(pan, 18, 3, "TERMS OF SERVICE", 3)

/datum/cyber_anomaly/guardian/escrow/proc/hold(mob/observer/cyberspace/R)
	var/list/ready = list()
	for (var/singleton/cyber_script/S in R.deck.scripts)
		if (R.script_ready_at(S) <= world.time)
			ready += S
	if (!length(ready))
		return
	var/singleton/cyber_script/S = pick(ready)
	var/key = "[S.type]"
	R.cooldowns[key] = world.time + CYBER_ESCROW_HOLD
	held += list(list(R, key))
	armor = 0.6
	R.console_error("[S.name]: held in ESCROW.")
	sound_to(R, sound('sound/machines/buzz-sigh.ogg', volume = 30))

/datum/cyber_anomaly/guardian/escrow/proc/give_back()
	for (var/list/entry in held)
		var/mob/observer/cyberspace/R = entry[1]
		if (QDELETED(R) || R.leaving)
			continue
		R.cooldowns[entry[2]] = min(R.cooldowns[entry[2]], world.time)
		R.console_print("ESCROW: released.", CYBER_COLOR_LINKED)
	held.Cut()
	armor = 1

/datum/cyber_shot/coin
	pace = 2
	left = 11
	icon_from = CYBER_ICON
	state = "coin"
	color = "#c9a23c"
	size = 0.9
	var/datum/cyber_anomaly/guardian/escrow/broker

/datum/cyber_shot/coin/Destroy()
	broker = null
	return ..()

/datum/cyber_shot/coin/enter(turf/T, turf/old)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (QDELETED(broker) || broker.dead)
		qdel(src)
		return TRUE
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.loc != T || !broker.fair(R))
			continue
		if (!broker.answered(R, old))
			broker.hold(R)
			R.defense_burn(6, 1, "DEPOSIT", 0)
		qdel(src)
		return TRUE
	return FALSE


// ---------------------------------------------------------------------------
// CONTRACT
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/contract
	name = "CONTRACT"
	state = "ent_contract"
	color = "#b9c4c8"
	desc = "Paid in advance, by somebody who is not here any more."
	greeting = "NOTHING PERSONAL"
	hp = 24
	max_hp = 24
	see = 13
	cast_range = 13
	keep_away = 6
	cast_gap = 18
	tired = 34

/datum/cyber_anomaly/guardian/contract/proc/cloaked()
	return !winding && !dead && staggered_until <= world.time && caged_until <= world.time

/mob/observer/cyberspace/anomaly_image(datum/cyber_anomaly/A)
	. = ..()
	var/datum/cyber_anomaly/guardian/contract/C = A
	if (!istype(C) || !C.cloaked())
		return
	var/image/I = .
	if (!I)
		return
	I.overlays.Cut()                         // и подписи не видно
	animate(I, transform = matrix(1.4, 0, 0, 0, 1.4, 0), alpha = 38, time = 4)

/datum/cyber_anomaly/guardian/contract/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 2)
		warn(range(1, spot), "#ff2a2a", 7)
		wind(7, new Callback(src, PROC_REF(stab)))
		return
	var/list/lines = list(web.ray(spot, T, 15))
	if (hp <= max_hp / 2)
		var/turf/lead = T
		for (var/i = 1 to 3)
			lead = get_step(lead, R.dir) || lead
		if (lead != spot)
			lines += list(web.ray(spot, lead, 15))
	for (var/list/line in lines)
		if (length(line))
			warn(line, "#ff2a2a", 11)
	sound_near('sound/machines/quiet_double_beep.ogg', 35)
	wind(11, new Callback(src, PROC_REF(shoot), lines), "ent_contract_aim")

/datum/cyber_anomaly/guardian/contract/proc/shoot(list/lines)
	sound_near('sound/weapons/lasercannonfire.ogg', 35, 1.3)
	var/list/tiles = list()
	for (var/list/line in lines)
		if (!length(line))
			continue
		beam(spot, line[length(line)], "#ff2a2a")
		tiles |= line
	smite(tiles, 20, 4, "CONTRACT", 3)
	slip()

/datum/cyber_anomaly/guardian/contract/proc/stab()
	ring(spot, "#ff2a2a", 3, 4)
	smite(range(1, spot), 12, 4, "CONTRACT", 4)
	slip()

/// Сделал дело -- ушёл на другую точку.
/datum/cyber_anomaly/guardian/contract/proc/slip()
	if (dead || QDELETED(src) || !spot || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/R = choose(web)
	if (R)
		blink(web, get_turf(R))

/datum/cyber_anomaly/guardian/contract/blink(singleton/cyber_web/web, turf/T)
	next_blink = world.time + 30
	var/turf/N = perch(web, T, 5, 9)
	if (!N)
		return FALSE
	ring(spot, "#8a5a6a", 2, 5)
	hop_to(web, N, 2)
	redraw()
	return TRUE


// ---------------------------------------------------------------------------
// RANSOM
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/ransom
	name = "RANSOM"
	state = "ent_ransom"
	color = "#e0352a"
	desc = "All your files. It says please, in eleven languages."
	greeting = "YOUR FILES ARE SAFE WITH US"
	hp = 46
	max_hp = 46
	armor = 0.85
	pace = 9
	keep_away = 2
	wind_break = 7
	var/last_due = 0

/datum/cyber_anomaly/guardian/ransom/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (hp <= max_hp * 0.6 && world.time > last_due + 20 SECONDS)
		last_due = world.time
		ring(spot, "#ff3a2a", 12, CYBER_RANSOM_DUE)
		for (var/mob/observer/cyberspace/V in R.onlookers(spot))
			V.cyber_title("PAYMENT DUE", "4 SECONDS", "#ff3a2a", 20)
		sound_near('sound/machines/warning-buzzer.ogg', 35)
		wind(CYBER_RANSOM_DUE, new Callback(src, PROC_REF(collect)), "ent_ransom_due")
		return
	if (d > 2 && prob(50))
		var/list/line = web.ray(spot, T, 9)
		if (length(line))
			warn(line, "#c0c6d2", 9)
			wind(9, new Callback(src, PROC_REF(chain), line))
			return
	var/list/tiles = list(T)
	var/list/around = list()
	for (var/turf/N in orange(2, T))
		if (N != spot && web.can_enter(N))
			around += N
	for (var/i = 1 to 7)
		if (length(around))
			tiles += pick_n_take(around)
	warn(tiles, "#ff3a2a", 13)
	wind(13, new Callback(src, PROC_REF(encrypt), tiles))

/datum/cyber_anomaly/guardian/ransom/proc/encrypt(list/tiles)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	sound_near('sound/machines/BoltsDown.ogg', 40)
	smite(tiles, 14, 3, "ENCRYPTED", 3)
	for (var/turf/N in tiles)
		var/spare = FALSE                    // ничью точку входа не замуровываем
		for (var/mob/observer/cyberspace/V in web.runners)
			if (V.entry_turf && V.entry_turf.z == N.z && get_dist(V.entry_turf, N) <= 1)
				spare = TRUE
		if (!spare)
			web.raise_temp_ice(N, CYBER_RANSOM_LOCK)
	for (var/mob/observer/cyberspace/V in web.runners)
		V.refresh_view(TRUE)

/datum/cyber_anomaly/guardian/ransom/proc/chain(list/line)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	beam(spot, line[length(line)], "#9aa0ac", 3)
	sound_near('sound/weapons/blade1.ogg', 35, 0.6)
	for (var/turf/N in line)
		for (var/mob/observer/cyberspace/V in web.runners.Copy())
			if (V.loc != N || !fair(V))
				continue
			if (answered(V))
				return
			for (var/i = 1 to 7)
				var/turf/next = get_step_towards(V, spot)
				if (!next || get_dist(V, spot) <= 1 || !web.can_enter(next))
					break
				V.shoved(next)
			V.refresh_view(TRUE)
			V.stun_to(world.time + 5)
			V.defense_burn(9, 2, "CHAIN", 0)
			return

/datum/cyber_anomaly/guardian/ransom/proc/collect()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	ring(spot, "#ffffff", 14, 8)
	sound_near('sound/effects/cascade.ogg', 40)
	var/list/seen = list()
	for (var/mob/observer/cyberspace/V in web.runners)
		if (fair(V) && V.z == spot.z && get_dist(V, spot) <= 12 && web.clear_shot(spot, get_turf(V)))
			seen |= V.loc
	smite(seen, 26, 6, "PAYMENT", 6)


// ---------------------------------------------------------------------------
// ONION: хозяин крепости
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/guardian/onion
	name = "ONION"
	state = "ent_onion_3"
	color = "#c0508a"
	desc = "Peel it. There is somebody underneath."
	greeting = "YOU WERE NOT INVITED"
	cry = 'sound/hallucinations/growl1.ogg'
	hp = CYBER_ONION_LAYER * 3
	max_hp = CYBER_ONION_LAYER * 3
	keep_away = 3
	max_mana = 4
	mana = 4
	tired = 30
	var/layer = 3
	var/peeling = 0

/// Слой по прочности: после сна крепости он остаётся снятым.
/datum/cyber_anomaly/guardian/onion/settled()
	..()
	set_layer()

/datum/cyber_anomaly/guardian/onion/proc/set_layer()
	layer = clamp(ceil(hp / CYBER_ONION_LAYER), 1, 3)
	rest_state = "ent_onion_[layer]"
	state = rest_state

/// Один удар больше одного слоя не снимет.
/datum/cyber_anomaly/guardian/onion/proc/layer_holds(amount, mob/observer/cyberspace/source)
	if (dead || peeling > world.time)
		return TRUE
	var/bottom = (layer - 1) * CYBER_ONION_LAYER
	if (layer == 1 || hp - soften(amount) * (caged_until > world.time ? 2 : 1) > bottom)
		return FALSE
	hp = bottom
	peel()
	provoke(source)
	return TRUE

/datum/cyber_anomaly/guardian/onion/hurt(amount, mob/observer/cyberspace/source)
	if (!source)
		amount = min(amount, CYBER_GUARD_PURGE)
	if (!layer_holds(amount, source))
		return ..()

/datum/cyber_anomaly/guardian/onion/graze(amount, mob/observer/cyberspace/source)
	if (!layer_holds(amount, source))
		return ..()

/// Слой сошёл: волна отбрасывает всех, кто рядом, и он сразу снова полон сил.
/datum/cyber_anomaly/guardian/onion/proc/peel()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	winding = FALSE
	spell_id++
	staggered_until = 0
	peeling = world.time + 14
	set_layer()
	mana = max_mana
	next_cast = world.time + 14
	ring(spot, CYBER_COLOR_DARK, 9, 8)
	ring(spot, "#ffffff", 5, 5)
	sound_near('sound/effects/Glassbr3.ogg', 45, 0.5)
	for (var/mob/observer/cyberspace/V in web.runners)
		if (V.z != spot.z || get_dist(V, spot) > 12)
			continue
		V.ice_shards(spot, 14, 44, "#b98cff")
		V.cyber_shake(4, 6)
		if (get_dist(V, spot) > 3 || !fair(V))
			continue
		for (var/i = 1 to 2)
			var/turf/N = get_step_away(V, spot)
			if (N && web.can_enter(N))
				V.shoved(N)
		V.refresh_view(TRUE)
	redraw()

/// За порог крепости не выходит, даже если лёд пробит.
/datum/cyber_anomaly/guardian/onion/hop_to(singleton/cyber_web/web, turf/N, time)
	if (den && !den.contains(N))
		return
	return ..()

/datum/cyber_anomaly/guardian/onion/blink(singleton/cyber_web/web, turf/T)
	if (den && !den.contains(T))             // из крепости не выходит
		return FALSE
	next_blink = world.time + 35
	var/turf/N = perch(web, T, 3, 5)
	if (!N || (den && !den.contains(N)))
		return FALSE
	ring(spot, CYBER_COLOR_DARK, 3, 5)
	hop_to(web, N, 1)
	ring(N, "#ffffff", 3, 5)
	return TRUE

/datum/cyber_anomaly/guardian/onion/cast(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	if (d <= 1 && world.time >= next_blink)
		var/turf/old = spot
		if (blink(web, T))
			shellburst(old, 9, 12, 2, "EXIT NODE")
			return
	if (prob(layer == 3 ? 30 : 45))
		var/turf/lead = T
		for (var/i = 1 to 3)
			lead = get_step(lead, R.dir) || lead
		shellburst(T, 9, 13, 3, "EXIT NODE")
		shellburst(lead, 13, 13, 3, "EXIT NODE")
		if (layer == 1)
			shellburst(locate(T.x + rand(-3, 3), T.y + rand(-3, 3), T.z), 17, 13, 3, "EXIT NODE")
		next_cast = world.time + 20
		return
	// цепь узлов: выстрел выходит из последнего
	var/list/legs = list()
	var/list/tiles = list()
	for (var/n = 1 to 4 - layer)
		var/turf/first = perch(web, spot, 2, 4)
		var/turf/second = perch(web, T, 2, 4)
		if (!first || !second || !web.clear_shot(first, second))
			first = second
		if (!second)
			continue
		legs += list(list(spot, first), list(first, second), list(second, T))
		tiles |= getline(spot, first) + getline(first, second) + getline(second, T)
		ring(first, CYBER_COLOR_DARK, 2, 12)
		ring(second, CYBER_COLOR_DARK, 2, 12)
	if (!length(legs))
		next_cast = world.time + 5
		return
	tiles -= spot
	warn(tiles, CYBER_COLOR_DARK, 13)
	sound_near('sound/effects/phasein.ogg', 25, 1.4)
	wind(13, new Callback(src, PROC_REF(circuit), legs, tiles))

/datum/cyber_anomaly/guardian/onion/proc/circuit(list/legs, list/tiles)
	sound_near('sound/effects/bsd_zap_1.ogg', 35)
	var/turf/from
	for (var/list/leg in legs)
		if (leg[1] == leg[2])
			continue
		beam(leg[1], leg[2], CYBER_COLOR_DARK)
		from = leg[1]
	smite(tiles, 16, 4, "CIRCUIT", 3, from)

#undef CYBER_GUARD_LEASH
#undef CYBER_GUARD_MEMORY
#undef CYBER_GUARD_PURGE
#undef CYBER_ESCROW_HOLD
#undef CYBER_RANSOM_LOCK
#undef CYBER_RANSOM_DUE
#undef CYBER_ONION_LAYER
