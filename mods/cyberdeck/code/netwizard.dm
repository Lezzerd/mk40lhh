// ---------------------------------------------------------------------------
// NETWIZARD: платный антивирус. То же, что NTcleaner, но вдвое шире и вдвое быстрее, а после сброса в Сети
// остаётся волшебник. Полторы минуты он ходит по палубе и кидается огненными шарами во всё неподписанное:
// раннеров (ИИ и энграммы -- тоже), сущности, гнёзда, закладки. Инфотехник и сисоп для него свои.
//
// Лицензия покупается с ID-карты и живёт в самой копии программы: скопированный файл просит денег заново.
// ---------------------------------------------------------------------------
#define CYBER_WIZARD_PRICE   500
#define CYBER_WIZARD_LIFE    (90 SECONDS)
#define CYBER_WIZARD_STEP    8               // тиков на шаг
#define CYBER_WIZARD_SEE     18
#define CYBER_WIZARD_RANGE   8
#define CYBER_WIZARD_GAP     18
#define CYBER_WIZARD_FLIGHT  9
#define CYBER_WIZARD_RETURN  4
#define CYBER_WIZARD_BOLT    8
#define CYBER_WIZARD_BLINK   40
#define CYBER_WIZARD_MANA    4
#define CYBER_WIZARD_TIRED   26
#define CYBER_WIZARD_RITE    24
#define CYBER_WIZARD_RITE_REACH 5
#define CYBER_WIZARD_BREAK   5               // урон, который срывает ритуал
#define CYBER_WIZARD_COLOR   "#8f78ff"

/datum/computer_file/program/cyber_antivirus/netwizard
	filename = "netwizard"
	filedesc = "NetWizard"
	extended_desc = "Tired of NTcleaner? NetWizard sweeps twice as far in half the time, and he does not leave when he is done! Trial copies do nothing. License sold separately."
	size = 6
	nanomodule_path = /datum/nano_module/program/cyber_antivirus/netwizard
	/// на кого куплена эта копия
	var/licensee

/datum/nano_module/program/cyber_antivirus/netwizard
	name = "NetWizard"
	radius = CYBER_PROXY_RADIUS * 2
	warning = CYBER_PURGE_WARNING / 2

/datum/nano_module/program/cyber_antivirus/netwizard/proc/licensee()
	var/datum/computer_file/program/cyber_antivirus/netwizard/N = program
	return istype(N) ? N.licensee : null

/datum/nano_module/program/cyber_antivirus/netwizard/locked_reason()
	return licensee() ? null : "He shakes his head."

/datum/nano_module/program/cyber_antivirus/netwizard/armed(datum/cyber_purge/P)
	P.wizard = TRUE

/datum/nano_module/program/cyber_antivirus/netwizard/fill(list/data)
	data["owner"] = licensee()
	if (!data["owner"])
		data["price"] = CYBER_WIZARD_PRICE
		data["currency"] = GLOB.using_map.local_currency_name_short

/datum/nano_module/program/cyber_antivirus/netwizard/Topic(href, href_list, state)
	. = ..()
	if (. != TOPIC_NOACTION || !href_list["buy"])
		return
	message = buy(usr)
	return TOPIC_REFRESH

/// Списать деньги с карты. Возвращает, что показать в окне.
/datum/nano_module/program/cyber_antivirus/netwizard/proc/buy(mob/living/user)
	var/datum/computer_file/program/cyber_antivirus/netwizard/N = program
	if (!istype(N) || N.licensee || !istype(user))
		return null
	var/obj/item/card/id/id = user.GetIdCard()
	var/datum/money_account/account = id ? get_account(id.associated_account_number) : null
	if (!account || account.suspended)
		return "Payment declined: no account on this ID."
	if (account.security_level)
		var/pin = input(user, "Enter pin code", "NetWizard") as null|num
		if (isnull(pin) || QDELETED(src) || QDELETED(N) || N.licensee || user.incapacitated() || user.GetIdCard() != id)
			return null
		account = attempt_account_access(id.associated_account_number, pin, 2)
		if (!account)
			return "Payment declined: wrong code."
	if (account.money < CYBER_WIZARD_PRICE || !account.withdraw(CYBER_WIZARD_PRICE, "NetWizard single copy license", "NetWizard Online Store"))
		return "Payment declined: insufficient funds. He looks disappointed."
	N.licensee = id.registered_name
	var/atom/S = get_source()
	if (S)
		playsound(S, 'sound/machines/chime.ogg', 40, FALSE)
	return "Thank you, [id.registered_name]! He is awake."


// ---------------------------------------------------------------------------
// После сброса
// ---------------------------------------------------------------------------
/singleton/cyber_web/fire_purge(datum/cyber_purge/P)
	var/turf/T = (P && !QDELETED(P) && P.wizard) ? get_turf(P.source) : null
	. = ..()
	if (T)
		summon_wizard(T)

/singleton/cyber_web/proc/summon_wizard(turf/T)
	for (var/r = 0 to 3)
		for (var/turf/N in range(r, T))
			if (anomaly_turf_ok(N) && !guards[N])
				return spawn_anomaly(/datum/cyber_anomaly/wizard, N, TRUE)

/datum/cyber_anomaly/wizard
	name = "WIZARD"
	state = "ent_wizard"
	color = "#ffffff"
	desc = "He has a license."
	cry = 'sound/effects/phasein.ogg'
	wild = FALSE
	signed = TRUE
	broods = 0
	bursts = FALSE
	hp = 36
	max_hp = 36
	/// кто его последним ударил
	var/mob/observer/cyberspace/grudge
	var/next_cast = 0
	var/next_blink = 0
	/// заклинаний до передышки
	var/mana = CYBER_WIZARD_MANA
	var/last_spell
	/// сколько раз уже делился на отражения
	var/splits = 0
	var/list/mirrors = list()
	/// метка текущего ритуала и сколько урона он за него получил
	var/rite_id = 0
	var/rite_hurt = 0

/datum/cyber_anomaly/wizard/settled()
	expire = world.time + CYBER_WIZARD_LIFE
	next_cast = world.time + 1 SECOND
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z != spot.z || get_dist(R, spot) > CYBER_WIZARD_SEE)
			continue
		R.cyber_ring(spot, CYBER_WIZARD_COLOR, 9, 12)
		R.cyber_title("NETWIZARD", R.sysop_rights() ? "GOOD EVENING, COLLEAGUE" : "LICENSE, PLEASE", CYBER_WIZARD_COLOR, 26)
		sound_to(R, sound(cry, volume = 45))
	addtimer(new Callback(src, PROC_REF(conjure)), CYBER_WIZARD_STEP)

/datum/cyber_anomaly/wizard/Destroy()
	for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors.Copy())
		M.owner = null
		if (!M.dead)
			M.vanish()
	mirrors.Cut()
	grudge = null
	return ..()

/// Общий такт только следит за сроком и клеткой: живёт он быстрее.
/datum/cyber_anomaly/wizard/tick()
	if (dead)
		return
	if (world.time >= expire)
		vanish()
		return
	var/caged = caged_until > world.time
	if (caged != was_caged)
		was_caged = caged
		redraw()

/datum/cyber_anomaly/wizard/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/wizard/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/wizard/provoke(mob/observer/cyberspace/R, called = FALSE)
	if (istype(R) && fair_game(R))
		grudge = R

/// Сброс и инфотехник ему не вредят.
/datum/cyber_anomaly/wizard/hurt(amount, mob/observer/cyberspace/source)
	if (dead || !source || source.sysop_rights())
		return
	var/before = hp
	. = ..()
	if (dead)
		return
	if (winding)                                 // мелкие удары ритуал срывают вместе
		rite_hurt += before - hp
		if (rite_hurt >= CYBER_WIZARD_BREAK)
			stagger(20)
	for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors)
		M.redraw()

/datum/cyber_anomaly/wizard/graze(amount, mob/observer/cyberspace/source)
	if (!source || source.sysop_rights())
		return
	return ..()

/datum/cyber_anomaly/wizard/stagger(time)
	state = initial(state)
	return ..()

/datum/cyber_anomaly/wizard/proc/fair_game(mob/observer/cyberspace/R)
	return !QDELETED(R) && !R.leaving && R.client && R.deck && !R.web_suspended && !length(R.loading_fx) && !R.sysop_rights() && isturf(R.loc)

/// Где сейчас цель; null -- её нет или она ему не враг.
/datum/cyber_anomaly/wizard/proc/spot_of(datum/D)
	if (QDELETED(D))
		return null
	var/mob/observer/cyberspace/R = D
	if (istype(R))
		return fair_game(R) ? get_turf(R) : null
	var/datum/cyber_anomaly/A = D
	if (istype(A))
		return (A.dead || A.signed) ? null : A.spot
	var/datum/cyber_nest/N = D
	if (istype(N))
		return get_turf(N.host)
	var/datum/cyber_ward/W = D
	if (istype(W))
		return istype(W.deck, /obj/item/organ/internal/augment/active/cyberdeck/sysop) ? null : W.spot

/datum/cyber_anomaly/wizard/proc/choose(singleton/cyber_web/web)
	var/turf/G = spot_of(grudge)
	if (G && G.z == spot.z && get_dist(spot, G) <= CYBER_WIZARD_SEE)
		return grudge
	var/best = CYBER_WIZARD_SEE + 1
	for (var/datum/D in web.runners + web.anomalies + web.nests + web.wards)
		var/turf/T = spot_of(D)
		if (!T || T.z != spot.z)
			continue
		var/d = get_dist(spot, T)
		if (d < best)
			best = d
			. = D

/datum/cyber_anomaly/wizard/proc/conjure()
	if (QDELETED(src) || dead || !spot)
		return
	addtimer(new Callback(src, PROC_REF(conjure)), CYBER_WIZARD_STEP)
	if (caged_until > world.time || winding || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/D = choose(web)
	if (!D)
		mana = CYBER_WIZARD_MANA
		if (prob(50))
			wander(web)
		return
	var/turf/T = spot_of(D)
	var/d = get_dist(spot, T)
	if (ismob(D))
		duel(web, D, T, d)
		return
	// по сущностям, гнёздам и закладкам -- без изысков
	if (d <= CYBER_WIZARD_RANGE && world.time >= next_cast)
		next_cast = world.time + CYBER_WIZARD_GAP
		throw_ball(D, 1)
	else if (d > 3)
		sidle(web, get_dir(spot, T))


// ---------------------------------------------------------------------------
// Поединок с раннером. Каждое заклинание видно заранее, у каждого есть ответ:
//   шар        -- рвётся на тайл вокруг места, где цель стояла: уйти. Отбитый летит обратно;
//   молния     -- по прямой через цель; раненый бьёт тремя. Лёд держит, отбить можно;
//   ритуал     -- только раненый: горит всё вокруг, кроме тайлов вплотную к нему и тени за льдом. Урон срывает;
//   скачок     -- подошли вплотную или спрятались от него. Вплотную оставляет под собой огонь;
//   отражения  -- на двух третях и на трети прочности. Отражение держит посох в другой руке, его шары холостые,
//                 а ударишь -- вспыхнет.
// После CYBER_WIZARD_MANA заклинаний выдыхается и стоит: тогда его и бить.
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/wizard/proc/duel(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, d)
	var/wounded = hp <= max_hp / 2
	if (splits < 2 && hp <= max_hp * (splits ? 0.33 : 0.66))
		splits++
		multiply(web, T)
		return
	if (!web.clear_shot(spot, T))
		if (world.time < next_blink || !blink(web, T))
			sidle(web, get_dir(spot, T))
		return
	if (mana <= 0 && world.time >= next_cast)
		mana = CYBER_WIZARD_MANA
		next_cast = world.time + CYBER_WIZARD_TIRED + 6
		next_blink = world.time + CYBER_WIZARD_TIRED + 6
		for (var/mob/observer/cyberspace/V in R.onlookers(spot))
			sound_to(V, sound('sound/weapons/smg_empty_alarm.ogg', volume = 25, frequency = 0.5))
		stagger(CYBER_WIZARD_TIRED)
		return
	if (d <= 2 && world.time >= next_blink)
		var/turf/old = spot
		if (blink(web, T))
			kindle(old, 9)
			return
	if (d > CYBER_WIZARD_RANGE || world.time < next_cast)
		if (d > 4)
			sidle(web, get_dir(spot, T))
		else if (prob(45))
			sidle(web, turn(get_dir(spot, T), pick(90, -90)))
		return
	mana--
	next_cast = world.time + (wounded ? 12 : CYBER_WIZARD_GAP)
	var/list/spells = list("ball", "bolt")
	if (wounded && last_spell != "rite" && d <= CYBER_WIZARD_RITE_REACH)
		spells += "rite"
	last_spell = pick(spells)
	switch (last_spell)
		if ("ball")
			throw_ball(R, wounded ? 3 : 1)
		if ("bolt")
			aim_bolt(web, R, T, wounded)
		if ("rite")
			begin_rite(web, R)

/// Свободный тайл рядом с местом T, откуда его видно.
/datum/cyber_anomaly/wizard/proc/blink_spot(singleton/cyber_web/web, turf/T, list/taken)
	var/list/around = list()
	for (var/turf/N in range(5, T))
		if (get_dist(N, T) >= 3)
			around += N
	for (var/i = 1 to 40)
		if (!length(around))
			return null
		var/turf/N = pick_n_take(around)
		if (!(N in taken) && web.anomaly_turf_ok(N) && !web.guards[N] && !web.ice_level(N) && !web.gate_shut(N) && web.clear_shot(N, T))
			return N

/// Скачок. Отражения прыгают вместе с ним: кто где -- смотри заново.
/datum/cyber_anomaly/wizard/proc/blink(singleton/cyber_web/web, turf/T)
	next_blink = world.time + CYBER_WIZARD_BLINK
	var/list/taken = list()
	for (var/datum/cyber_anomaly/wizard/W in list(src) + mirrors)
		if (W.dead || W.caged_until > world.time)
			continue
		var/turf/N = blink_spot(web, T, taken)
		if (!N)
			continue
		taken += N
		for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
			V.cyber_ring(W.spot, CYBER_WIZARD_COLOR, 2, 5)
			V.cyber_ring(N, "#ffffff", 3, 6)
			if (W == src && V.z == N.z && get_dist(V, N) <= 12)
				sound_to(V, sound(cry, volume = 30, frequency = 1.5))
		W.hop_to(web, N, 1)
		if (W == src)
			. = TRUE

/datum/cyber_anomaly/wizard/proc/multiply(singleton/cyber_web/web, turf/T)
	for (var/i = length(mirrors) to splits)
		var/turf/N = blink_spot(web, T, list())
		if (!N)
			break
		var/datum/cyber_anomaly/wizard/mirror/M = web.spawn_anomaly(/datum/cyber_anomaly/wizard/mirror, N, TRUE)
		if (!M)
			continue
		M.owner = src
		M.expire = expire
		mirrors += M
		M.redraw()
	blink(web, T)
	next_cast = max(next_cast, world.time + 10)

/// count шаров подряд, каждый туда, где цель стоит в этот миг.
/datum/cyber_anomaly/wizard/proc/throw_ball(datum/D, count)
	if (QDELETED(src) || dead || !spot || caged_until > world.time || staggered_until > world.time)
		return
	var/turf/T = spot_of(D)
	if (!T || T.z != spot.z)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(spot, T, CYBER_WIZARD_FLIGHT)
		for (var/datum/cyber_anomaly/wizard/mirror/M in mirrors)
			if (!M.dead && M.spot)
				R.fireball_fx(M.spot, T, CYBER_WIZARD_FLIGHT)
	kindle(T, CYBER_WIZARD_FLIGHT, D)
	if (count > 1)
		addtimer(new Callback(src, PROC_REF(throw_ball), D, count - 1), 6)

/// Через time здесь рванёт.
/datum/cyber_anomaly/wizard/proc/kindle(turf/T, time, datum/D)
	var/list/around = list()
	for (var/turf/N in range(1, T))
		around += N
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z == T.z && get_dist(R, T) <= 12)
			R.tile_warning(around, "#ff9030", time)
	addtimer(new Callback(src, PROC_REF(land), D, T), time)

/datum/cyber_anomaly/wizard/proc/land(datum/D, turf/T)
	if (QDELETED(src) || !T)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (R.z != T.z || get_dist(R, T) > 12)
			continue
		R.cyber_ring(T, "#ff9030", 4, 6)
		R.ice_shards(T, 7, 26, "#ffb040")
		sound_to(R, sound('sound/effects/bamf.ogg', volume = 30))
	var/turf/now = spot_of(D)
	if (now && !ismob(D) && now.z == T.z && get_dist(now, T) <= 1)
		var/datum/cyber_anomaly/A = D
		var/datum/cyber_nest/N = D
		var/datum/cyber_ward/W = D
		if (istype(A))
			A.hurt(9)
		else if (istype(N))
			N.cure()
		else if (istype(W))
			W.collapse("BURNED")
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!fair_game(R) || R.z != T.z || get_dist(R, T) > 1)
			continue
		var/answer = R.deflects(spot)
		if (answer)
			if (answer == "parry")
				throw_back(web, R)
			continue
		var/direct = R.loc == T
		R.stun_until = max(R.stun_until, world.time + (direct ? 3 : 1))
		R.defense_burn(direct ? 20 : 10, direct ? 4 : 1, "FIREBALL", 0)

/// Отбитый шар летит в волшебника.
/datum/cyber_anomaly/wizard/proc/throw_back(singleton/cyber_web/web, mob/observer/cyberspace/by)
	if (dead || !spot)
		return
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(by.loc, spot, CYBER_WIZARD_RETURN)
	addtimer(new Callback(src, PROC_REF(hurt), 9, by), CYBER_WIZARD_RETURN)

/datum/cyber_anomaly/wizard/proc/aim_bolt(singleton/cyber_web/web, mob/observer/cyberspace/R, turf/T, triple)
	var/list/goals = list(T)
	if (triple)
		var/sx = clamp(T.x - spot.x, -1, 1)
		var/sy = clamp(T.y - spot.y, -1, 1)
		goals += locate(T.x - sy * 2, T.y + sx * 2, T.z)
		goals += locate(T.x + sy * 2, T.y - sx * 2, T.z)
	var/list/lines = list()
	for (var/turf/G in goals)
		var/list/line = web.ray(spot, G, CYBER_WIZARD_RANGE + 1)
		if (!length(line))
			continue
		lines += list(line)
		R.line_warning(line, "#9ad0ff", CYBER_WIZARD_BOLT)
	sound_to(R, sound('sound/effects/sparks2.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(discharge), R, lines), CYBER_WIZARD_BOLT)

/datum/cyber_anomaly/wizard/proc/discharge(mob/observer/cyberspace/R, list/lines)
	if (QDELETED(src) || dead || !spot || QDELETED(R) || caged_until > world.time || staggered_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/struck = list()
	for (var/list/line in lines)
		var/turf/last = line[length(line)]
		for (var/side in list(-3, 0, 3))
			R.shot_fx(spot, last, side ? "#9ad0ff" : "#ffffff", 2, side, 2)
		for (var/mob/observer/cyberspace/V in web.runners)
			if (fair_game(V) && (V.loc in line))
				struck |= V
	for (var/mob/observer/cyberspace/V in R.onlookers(spot))
		sound_to(V, sound('sound/effects/bsd_zap_1.ogg', volume = 35))
	for (var/mob/observer/cyberspace/V in struck)
		var/answer = V.deflects(spot)
		if (answer == "parry")
			V.shot_fx(V.loc, spot, "#ffffff", 2, 0, 2)
			hurt(6, V)
			if (dead || QDELETED(src))
				return
			stagger(14)
		if (answer)
			continue
		V.spark_fx(V.loc, "#9ad0ff", 2)
		V.stun_until = max(V.stun_until, world.time + 4)
		V.defense_burn(15, 3, "LIGHTNING", 0)

/datum/cyber_anomaly/wizard/proc/begin_rite(singleton/cyber_web/web, mob/observer/cyberspace/R)
	winding = TRUE
	rite_hurt = 0
	rite_id++
	state = "ent_wizard_cast"
	redraw()
	var/list/tiles = list()
	for (var/turf/N in range(CYBER_WIZARD_RITE_REACH, spot))
		if (get_dist(N, spot) >= 2 && !web.ice_level(N) && web.clear_shot(spot, N))
			tiles += N
	for (var/mob/observer/cyberspace/V in R.onlookers(spot))
		V.tile_warning(tiles, CYBER_WIZARD_COLOR, CYBER_WIZARD_RITE)
		V.cyber_ring(spot, CYBER_WIZARD_COLOR, 11, CYBER_WIZARD_RITE)
		sound_to(V, sound('sound/effects/EMPulse.ogg', volume = 25, frequency = 0.6))
	addtimer(new Callback(src, PROC_REF(finish_rite), tiles, rite_id), CYBER_WIZARD_RITE)

/datum/cyber_anomaly/wizard/proc/finish_rite(list/tiles, id)
	if (QDELETED(src) || dead || !spot || !winding || id != rite_id)
		return
	winding = FALSE
	state = initial(state)
	redraw()
	if (caged_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/V in web.runners + web.watchers)
		if (V.z != spot.z || get_dist(V, spot) > 14)
			continue
		V.cyber_ring(spot, "#ffffff", 8, 5)
		V.cyber_ring(spot, CYBER_WIZARD_COLOR, 12, 8)
		V.cyber_shake(3, 5)
		sound_to(V, sound('sound/effects/bamf.ogg', volume = 40, frequency = 0.6))
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (!A.dead && !A.signed && (A.spot in tiles))
			A.hurt(9)
	for (var/mob/observer/cyberspace/V in web.runners.Copy())
		if (fair_game(V) && (V.loc in tiles) && !V.deflects(spot))
			V.stun_until = max(V.stun_until, world.time + 6)
			V.defense_burn(26, 5, "LICENSE AGREEMENT", 0)


// ---------------------------------------------------------------------------
// Отражение: само ничего не решает, только стоит, прыгает и обманывает
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/wizard/mirror
	state = "ent_wizard_m"
	hp = 1
	max_hp = 1
	var/datum/cyber_anomaly/wizard/owner

/datum/cyber_anomaly/wizard/mirror/Destroy()
	if (owner)
		owner.mirrors -= src
	owner = null
	return ..()

/datum/cyber_anomaly/wizard/mirror/settled()
	return

/datum/cyber_anomaly/wizard/mirror/shown_hp()
	return owner ? owner.shown_hp() : ..()

/datum/cyber_anomaly/wizard/mirror/provoke(mob/observer/cyberspace/R, called = FALSE)
	owner?.provoke(R)

/datum/cyber_anomaly/wizard/mirror/stagger(time)
	return

/datum/cyber_anomaly/wizard/mirror/hurt(amount, mob/observer/cyberspace/source)
	if (dead || !source || source.sysop_rights())
		return
	provoke(source)
	owner?.kindle(spot, 7)
	vanish()

/datum/cyber_anomaly/wizard/mirror/graze(amount, mob/observer/cyberspace/source)
	hurt(amount, source)

/mob/observer/cyberspace/proc/fireball_fx(turf/from, turf/goal, time)
	if (!client || leaving || web_suspended || from.z != z || get_dist(src, from) > 16)
		return
	var/image/I = image(CYBER_ICON, from, "fireball")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.3
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.5, 0, 0, 0, 0.5, 0)
	client.images += I
	animate(I, pixel_x = (goal.x - from.x) * 32, pixel_y = (goal.y - from.y) * 32, transform = matrix(1.4, 0, 0, 0, 1.4, 0), time = time)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), time + 1)

#undef CYBER_WIZARD_PRICE
#undef CYBER_WIZARD_LIFE
#undef CYBER_WIZARD_STEP
#undef CYBER_WIZARD_SEE
#undef CYBER_WIZARD_RANGE
#undef CYBER_WIZARD_GAP
#undef CYBER_WIZARD_FLIGHT
#undef CYBER_WIZARD_RETURN
#undef CYBER_WIZARD_BOLT
#undef CYBER_WIZARD_BLINK
#undef CYBER_WIZARD_MANA
#undef CYBER_WIZARD_TIRED
#undef CYBER_WIZARD_RITE
#undef CYBER_WIZARD_RITE_REACH
#undef CYBER_WIZARD_BREAK
#undef CYBER_WIZARD_COLOR
