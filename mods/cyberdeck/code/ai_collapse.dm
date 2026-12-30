// ---------------------------------------------------------------------------
// ТЕЛО ИИ В СЕТИ: его оружие, что лежит на его орбите и что он чует сам.
// Всё, что относится к одной вещи (DOMINION, протоколы, захват машин), -- в меню этой вещи (actions.dm).
//
// COLLAPSE -- ОБРУШЕНИЕ СЕТИ. Пространство вокруг цели стягивается в точку вместе со всем, что в нём есть:
// цель не может двинуться, соседей волочёт к ней, лёд лопается. Потом точка схлопывается.
//   CYBER_CRUSH_TIME      от броска до удара;
//   CYBER_CRUSH_PULL      отсюда затягивает;
//   CYBER_CRUSH_DAMAGE    столько здоровья теряет цель -- сущность свою прочность, раннер настоящее тело;
//   затянутым вместе с ней достаётся половина.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_CRUSH_REACH    9
#define CYBER_CRUSH_PULL     3
#define CYBER_CRUSH_DAMAGE   20
#define CYBER_CRUSH_TIME     9
#define CYBER_CRUSH_MELT     (30 SECONDS)

/singleton/cyber_script/ai/collapse
	name = "COLLAPSE"
	menu_only = FALSE
	desc = "The Web stops having room for them."
	heat = 24
	cooldown = 5 SECONDS
	command = "collapse"
	hand = "hand_collapse"
	usage = "collapse"
	ai_face = 6                        // череп
	source = {"/* COLLAPSE - not written by anyone.
 *   throw it. or say it, and it finds the nearest one
 * Distance is a courtesy.
 */
while (dist(you, you)) dist--;"}

/singleton/cyber_script/ai/collapse/proc/point(mob/observer/cyberspace/user, atom/target)
	var/turf/T = get_turf(target)
	if (T && T != user.loc)
		return T
	var/best = INFINITY
	for (var/datum/D in user.shot_targets(CYBER_CRUSH_REACH))
		var/turf/N = user.shot_turf(D)
		if (get_dist(user, N) < best && user.covers(N))
			best = get_dist(user, N)
			. = N

/singleton/cyber_script/ai/collapse/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = point(user, target)
	if (!T)
		return "COLLAPSE: nobody."
	if (T.z != user.z || get_dist(user, T) > CYBER_CRUSH_REACH)
		return "COLLAPSE: too far."

/singleton/cyber_script/ai/collapse/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(point(user, target) || user.loc)

/singleton/cyber_script/ai/collapse/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = point(user, target)
	if (!T)
		return
	for (var/turf/N in range(2, T))
		if (user.covers(N) && user.web.ice_level(N))
			user.web.melt_ice(N, CYBER_CRUSH_MELT)
	user.web.refresh_around(T)
	var/list/caught = list()               // цель -> сколько ей достанется
	for (var/datum/D in user.shot_targets(CYBER_CRUSH_REACH + CYBER_CRUSH_PULL))
		var/turf/at = user.shot_turf(D)
		var/mob/observer/cyberspace/R = D
		if (!at || get_dist(at, T) > CYBER_CRUSH_PULL || !user.covers(at) || (istype(R) && R.jailer() && R.jailer() == user.jailer()))
			continue
		caught[D] = CYBER_CRUSH_DAMAGE * (get_dist(at, T) <= 1 ? 1 : 0.5)
		if (istype(R))
			R.stun_until = max(R.stun_until, world.time + CYBER_CRUSH_TIME + 4)
			R.cyber_title("THERE IS NO ROOM", "", hand_color, CYBER_CRUSH_TIME + 4)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.collapse_fx(T, CYBER_CRUSH_PULL + 1, CYBER_CRUSH_TIME)
		sound_to(R, sound('sound/effects/phasein.ogg', volume = 45))
	for (var/turf/N in range(CYBER_CRUSH_PULL + 1, T))
		if (get_dist(N, T) == CYBER_CRUSH_PULL + 1 && prob(60))
			user.shot_fx(N, T, prob(30) ? "#ffffff" : hand_color, CYBER_CRUSH_TIME, 0, 2)
	for (var/i = 1 to CYBER_CRUSH_PULL)
		addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, collapse_pull), T, caught), i * 2)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, collapse_crush), T, caught), CYBER_CRUSH_TIME)

/// Затянуть всех на шаг; гнёзда сидят в железе и никуда не едут.
/mob/observer/cyberspace/proc/collapse_pull(turf/T, list/caught)
	for (var/datum/D in caught)
		var/turf/at = shot_turf(D)
		if (!at || at == T || at.z != T.z)
			continue
		var/turf/N = get_step_towards(at, T)
		var/datum/cyber_anomaly/A = D
		var/datum/cyber_entity/sentry/S = D
		var/mob/observer/cyberspace/R = D
		if (istype(A))
			if (web.anomaly_turf_ok(N))
				A.hop_to(web, N, 2)
		else if (istype(S))
			S.glide(N)
		else if (istype(R) && web.can_enter(N))
			R.forceMove(N)
			R.refresh_view(TRUE)

/mob/observer/cyberspace/proc/collapse_crush(turf/T, list/caught)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, "#ffffff", 13, 9)
		R.cyber_ring(T, CYBER_AI_COLOR, 7, 6)
		R.lens_kick(3, 12)
		R.cyber_shake(9, 10)
		R.ice_shards(T, 16, 60)
		sound_to(R, sound('sound/effects/bang.ogg', volume = 60))
		sound_to(R, sound('sound/effects/bsd_zap_2.ogg', volume = 45))
	spark_fx(T, "#ffffff", 5, 0)
	collapse_echo(T)
	for (var/datum/D in caught)
		if (!shot_turf(D))
			continue
		var/amount = caught[D]
		var/mob/observer/cyberspace/R = D
		if (istype(R))
			R.crushed(amount)
			continue
		var/datum/cyber_anomaly/A = D
		shot_hit(D, istype(A) ? amount / max(0.1, A.armor) : amount, FALSE, "COLLAPSE")

/// Железо и лампы вокруг тоже чувствуют, что места стало меньше.
/mob/observer/cyberspace/proc/collapse_echo(turf/T)
	playsound(T, 'sound/effects/EMPulse.ogg', 45, FALSE)
	cyber_sparks(T, 3)
	for (var/obj/machinery/light/L in range(CYBER_CRUSH_PULL + 1, T))
		if (!covers(get_turf(L)))
			continue
		if (L.on && prob(20))
			L.broken()
		else
			L.flicker(3)
	for (var/mob/living/M in range(CYBER_CRUSH_PULL, T))
		if (M.client)
			shake_camera(M, 5, 1)

/// Раннер попал под обрушение: сжимает и тело в кресле.
/mob/observer/cyberspace/proc/crushed(amount)
	var/mob/living/carbon/human/H = body
	if (istype(H) && H.stat != DEAD)
		H.adjustBruteLoss(amount)
		H.visible_message(SPAN_DANGER("[H]'s whole body is wrung like a wet cloth. Something inside of them cracks."))
		playsound(H, 'sound/effects/bang.ogg', 25, TRUE)
		last_damage = H.getBruteLoss() + H.getFireLoss()   // это не нападение на тело: связь держится
	cyber_title("COLLAPSE", "", CYBER_AI_COLOR, 18)
	command_flash()
	defense_burn(amount * 2.5, round(amount / 2), "COLLAPSE", 0)     // может выбросить: последним

/// Пол и лёд складываются к точке и расправляются обратно. Конечные значения равны исходным.
/mob/observer/cyberspace/proc/collapse_fx(turf/T, reach, time)
	if (!client || web_suspended || T.z != z)
		return
	for (var/turf/N in range(reach, T))
		var/dx = (T.x - N.x) * world.icon_size
		var/dy = (T.y - N.y) * world.icon_size
		for (var/list/store in list(shown_floor, shown_ice))
			var/image/I = store[N]
			if (!I)
				continue
			var/matrix/keep = matrix(I.transform)
			var/matrix/small = matrix(I.transform)
			small.Scale(0.35)
			animate(I, pixel_x = round(dx * 0.85), pixel_y = round(dy * 0.85), transform = small, time = time, easing = CUBIC_EASING | EASE_IN)
			animate(pixel_x = round(-dx * 0.15), pixel_y = round(-dy * 0.15), transform = keep, time = 3, easing = QUAD_EASING | EASE_OUT)
			animate(pixel_x = 0, pixel_y = 0, time = 4)

/// Чужие охотники для него такая же добыча, как всё остальное.
/mob/observer/cyberspace/ai/shot_targets(reach)
	. = ..()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src)
			continue
		for (var/datum/cyber_entity/sentry/S in R.sentries)
			var/turf/T = shot_turf(S)
			if (T && T.z == z && get_dist(src, T) <= reach)
				. |= S


// ---------------------------------------------------------------------------
// Орбита ИИ: только то, чем бьют и смотрят. Остальное -- в меню цели или командой консоли
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/ring_entries()
	var/static/list/kept = list(
		/singleton/cyber_script/ai/collapse,
		/singleton/cyber_script/logic_bomb,
		/singleton/cyber_script/tech/quarantine,
		/singleton/cyber_script/ai/conscript,
		/singleton/cyber_script/ai/window
	)
	. = list()
	var/list/loaded = deck?.loaded()
	for (var/path in kept)
		var/singleton/cyber_script/S = GET_SINGLETON(path)
		if (S in loaded)
			. += S

/// Устройства рядом он чует сам, люди с имплантами светятся для него всегда.
/mob/observer/cyberspace
	var/next_sense = 0

/mob/observer/cyberspace/ai/refresh_view(force = FALSE)
	sense_nodes()
	return ..()

/// Не чаще раза в секунду: перебирает всё вокруг.
/mob/observer/cyberspace/proc/sense_nodes()
	if (world.time < next_sense)
		return
	next_sense = world.time + 1 SECOND
	var/until = world.time + 3 SECONDS
	for (var/obj/O in sensed)
		if (QDELETED(O) || sensed[O] <= world.time)
			sensed -= O
	for (var/obj/O in range(CYBER_NODE_VIEW, src))
		if ((istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && covers(get_turf(O)) && web.node_for(O))
			sensed[O] = until
	var/area/room = get_area(src)              // свой отсек виден целиком, как бы велик он ни был
	for (var/obj/machinery/O in room)
		if (O.z == z && covers(O.loc) && web.node_for(O))
			sensed[O] = until
	felt_puppets.Cut()
	for (var/mob/living/M in range(CYBER_NODE_VIEW, src))
		if (cyber_puppet_kind(M) && covers(get_turf(M)))
			felt_puppets[M] = TRUE

/mob/observer/cyberspace/ai/body_visible(mob/living/H)
	return covers(get_turf(H))

#undef CYBER_AI_COLOR
#undef CYBER_CRUSH_REACH
#undef CYBER_CRUSH_PULL
#undef CYBER_CRUSH_DAMAGE
#undef CYBER_CRUSH_TIME
#undef CYBER_CRUSH_MELT
