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
#define CYBER_WIZARD_FLIGHT  5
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
	hp = 30
	max_hp = 30
	/// кто его последним ударил
	var/mob/observer/cyberspace/grudge
	var/next_ball = 0

/datum/cyber_anomaly/wizard/settled()
	expire = world.time + CYBER_WIZARD_LIFE
	next_ball = world.time + 1 SECOND
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z != spot.z || get_dist(R, spot) > CYBER_WIZARD_SEE)
			continue
		R.cyber_ring(spot, CYBER_WIZARD_COLOR, 9, 12)
		R.cyber_title("NETWIZARD", R.is_cybertech() ? "GOOD EVENING, COLLEAGUE" : "LICENSE, PLEASE", CYBER_WIZARD_COLOR, 26)
		sound_to(R, sound(cry, volume = 45))
	addtimer(new Callback(src, PROC_REF(conjure)), CYBER_WIZARD_STEP)

/datum/cyber_anomaly/wizard/Destroy()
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
	if (!source || source.is_cybertech())
		return
	return ..()

/datum/cyber_anomaly/wizard/graze(amount, mob/observer/cyberspace/source)
	if (!source || source.is_cybertech())
		return
	return ..()

/datum/cyber_anomaly/wizard/proc/fair_game(mob/observer/cyberspace/R)
	return !QDELETED(R) && !R.leaving && R.client && R.deck && !R.web_suspended && !length(R.loading_fx) && !R.is_cybertech() && isturf(R.loc)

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
		return istype(W.deck, /obj/item/organ/internal/augment/active/cyberdeck/tech) ? null : W.spot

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
	if (caged_until > world.time)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/D = choose(web)
	if (!D)
		if (prob(50))
			wander(web)
		return
	var/turf/T = spot_of(D)
	var/d = get_dist(spot, T)
	if (d <= CYBER_WIZARD_RANGE && world.time >= next_ball)
		next_ball = world.time + CYBER_WIZARD_GAP
		throw_ball(web, D, T)
		return
	if (d > 3)
		sidle(web, get_dir(spot, T))

/datum/cyber_anomaly/wizard/proc/throw_ball(singleton/cyber_web/web, datum/D, turf/T)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(spot, T, CYBER_WIZARD_FLIGHT)
	addtimer(new Callback(src, PROC_REF(land), D, T), CYBER_WIZARD_FLIGHT)

/// Шар летит туда, где цель была: раннер может отскочить.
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
		if (fair_game(R) && R.z == T.z && get_dist(R, T) <= 0)
			var/answer = R.deflects(spot)
			if (answer)
				if (answer == "parry")
					throw_back(web, R)
				continue
			R.stun_until = max(R.stun_until, world.time + 3)
			R.defense_burn(20, 4, "FIREBALL", 0)

/// Отбитый шар летит в волшебника.
/datum/cyber_anomaly/wizard/proc/throw_back(singleton/cyber_web/web, mob/observer/cyberspace/by)
	if (dead || !spot)
		return
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		R.fireball_fx(by.loc, spot, CYBER_WIZARD_FLIGHT)
	addtimer(new Callback(src, PROC_REF(hurt), 9, by), CYBER_WIZARD_FLIGHT)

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
#undef CYBER_WIZARD_COLOR
