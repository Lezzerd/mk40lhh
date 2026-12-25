// ---------------------------------------------------------------------------
// ПОВАДКИ СУЩНОСТЕЙ: охота, размножение, импланты.
//  ОХОТА. Сущность выбирает добычу и идёт к ней сквозь стены. Сначала -- человек с железом, у
//    которого льда нет, он сломан или в нём не больше CYBER_WEAK_ICE слоёв (разогнанные всегда
//    без льда). Нет таких -- ближайшее устройство своего вида (wants()): полтергейсту шлюзы,
//    пиявке APC, крикуну всё, что говорит, червю консоли и камеры. Наевшись, ищет следующее.
//  ГНЕЗДО. Сытая сущность заражает устройство или человека. Через CYBER_NEST_TIME из гнезда
//    выходит отродье: слабее, живёт меньше, но заражает и само. Число поколений, гнёзд и
//    сущностей ограничено, поэтому вспышка затухает и без экипажа.
//  УКУСЫ. Лёд скалывается по слою, потом страдает железо: у каждой сущности свой gnaw().
//    Сердце, лёгкие и батарею сущности не выключают.
//  ЛЕЧЕНИЕ. Гнездо убивают антивирус, SCRUB, SEVER, ракета рядом, обесточка или поломка
//    устройства, а у человека -- ещё и лёд, записанный на столе реконфигурации.
// Новая сущность: подтип с wants(), fault() и gnaw().
// ---------------------------------------------------------------------------
#define CYBER_WEAK_ICE        2
#define CYBER_HUNT_HUMAN      10             // с какого расстояния чует импланты
#define CYBER_HUNT_MACHINE    12
#define CYBER_HUNT_LOSE       16             // дальше этого добыча потеряна
#define CYBER_HUNT_GAP        (10 SECONDS)   // как часто пересматривает выбор
#define CYBER_HUNT_WARN       (6 SECONDS)    // от предупреждения до первого укуса
#define CYBER_BITE_GAP        (8 SECONDS)
#define CYBER_BITES_MAX       6              // потом отстаёт на CYBER_SATED_TIME
#define CYBER_BITES_NEST      3
#define CYBER_MEALS_MAX       5              // сбоев у одного устройства
#define CYBER_SATED_TIME      (2 MINUTES)
#define CYBER_GROWTH_ADULT    5              // сбоев и укусов до гнезда
#define CYBER_GROWTH_SPAWN    8
#define CYBER_SWARM_MAX       6
#define CYBER_NEST_MAX        4
#define CYBER_NEST_TIME       (45 SECONDS)
#define CYBER_NEST_TICK       (5 SECONDS)
#define CYBER_NEST_STARVE     7              // тактов без питания до гибели гнезда (затмение червя короче)
#define CYBER_SPAWN_LIFE      (4 MINUTES)
#define CYBER_SPAWN_HP        2
#define CYBER_NEST_RADIO_GAP  (60 SECONDS)

/atom/movable
	/// гнездо сетевой сущности в этом устройстве или человеке
	var/datum/cyber_nest/cyber_nest

/datum/cyber_anomaly
	/// устройство или человек, за которым сущность идёт
	var/atom/movable/prey
	var/next_hunt = 0
	var/next_bite = 0
	/// сбоев у текущего устройства / укусов текущего человека
	var/meals = 0
	/// "\ref" -> до какого времени эта добыча не интересна
	var/list/sated = list()
	var/growth = 0
	/// 0 -- пришла сама, 1 -- отродье, 2 -- отродье отродья (бесплодно)
	var/generation = 0
	/// сколько гнёзд ещё может отложить
	var/broods = 2
	var/max_hp = 4

/datum/cyber_anomaly/Destroy()
	prey = null
	return ..()


// ---------------------------------------------------------------------------
// Охота
// ---------------------------------------------------------------------------
/// Интересно ли сущности это устройство.
/datum/cyber_anomaly/proc/wants(obj/O)
	return FALSE

/datum/cyber_anomaly/polter/wants(obj/O)
	var/obj/machinery/door/airlock/D = O
	return istype(D) && D.operable() && D.arePowerSystemsOn()

/datum/cyber_anomaly/leech/wants(obj/O)
	var/obj/machinery/power/apc/P = O
	if (!istype(P) || !P.operating)
		return FALSE
	var/obj/item/cell/cell = P.get_cell()
	return cell && cell.charge > 0

/datum/cyber_anomaly/screamer/wants(obj/O)
	var/obj/item/device/radio/intercom/I = O
	if (istype(I))
		return I.on
	var/obj/machinery/M = O
	return (istype(M, /obj/machinery/vending) || istype(M, /obj/machinery/firealarm)) && M.operable()

/datum/cyber_anomaly/worm/wants(obj/O)
	var/obj/machinery/M = O
	return (istype(M, /obj/machinery/computer) || istype(M, /obj/machinery/camera)) && M.operable()

/// Насколько лакомы импланты человека; 0 -- не по зубам. Отключившихся игроков не трогаем.
/datum/cyber_anomaly/proc/meat_score(mob/living/carbon/human/H)
	if (QDELETED(H) || H.stat == DEAD || !isturf(H.loc) || (H.mind && !H.client))
		return 0
	var/metal = H.cyber_metal()
	if (!metal || !length(H.cyber_hardware()))
		return 0
	var/shell = H.body_ice_left()
	if (shell > CYBER_WEAK_ICE)
		return 0
	return min(metal, 10) + (shell ? 0 : 10)

/datum/cyber_anomaly/proc/is_sated(atom/A)
	return sated["\ref[A]"] > world.time

/datum/cyber_anomaly/proc/leave_prey()
	if (prey)
		sated["\ref[prey]"] = world.time + CYBER_SATED_TIME
	prey = null
	meals = 0
	next_hunt = 0

/datum/cyber_anomaly/proc/prey_holds()
	if (QDELETED(prey))
		return FALSE
	var/turf/T = get_turf(prey)
	if (!T || T.z != spot.z || get_dist(T, spot) > CYBER_HUNT_LOSE)
		return FALSE
	return !ishuman(prey) || meat_score(prey)

/datum/cyber_anomaly/proc/hunt()
	next_hunt = world.time + CYBER_HUNT_GAP
	if (ishuman(prey))
		return   // выбранного человека не меняет, иначе металась бы между двумя
	var/atom/movable/found
	var/best = -INFINITY
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H.z != spot.z || get_dist(H, spot) > CYBER_HUNT_HUMAN || is_sated(H))
			continue
		var/score = meat_score(H)
		if (!score)
			continue
		score -= get_dist(H, spot) / 2
		if (score > best)
			best = score
			found = H
	// начатое устройство доедает, ради человека бросает
	if (!found && prey)
		return
	if (!found)
		for (var/obj/O in range(CYBER_HUNT_MACHINE, spot))
			if (O.cyber_nest || !wants(O) || is_sated(O))
				continue
			var/score = rand(0, 3) - get_dist(O, spot)
			if (score > best)
				best = score
				found = O
	if (!found)
		return
	prey = found
	meals = 0
	var/mob/living/carbon/human/victim = found
	if (istype(victim))
		next_bite = max(next_bite, world.time + CYBER_HUNT_WARN)
		to_chat(victim, SPAN_DANGER("Your implants prickle. Something in the network has caught your scent, and it is coming closer."))
		sound_to(victim, sound(cry, volume = 20))
		victim.cyber_twitch()

/// Ход сущности; зовётся из tick() раз в такт.
/datum/cyber_anomaly/proc/prowl(singleton/cyber_web/web)
	if (prey && !prey_holds())
		prey = null
		meals = 0
		next_hunt = 0
	if (world.time >= next_hunt)
		hunt()
	if (!prey)
		if (prob(65))
			wander(web)
		return
	// за человеком -- вдвое быстрее, но бегущего не догнать
	var/turf/start = spot
	for (var/i = 1 to (ishuman(prey) ? 2 : 1))
		if (get_dist(spot, prey) > 1 && !stalk(web))
			break
	if (spot != start)
		moved(web, start)
	if (ishuman(prey) && get_dist(spot, prey) <= 1 && world.time >= next_bite)
		next_bite = world.time + CYBER_BITE_GAP
		bite(prey)

/// Шаг к добыче. Упёрлась -- шаг вбок, упёрлась со всех сторон -- бросает её.
/datum/cyber_anomaly/proc/stalk(singleton/cyber_web/web)
	var/dir_to = get_dir(spot, get_turf(prey))
	var/list/tries = list(dir_to, turn(dir_to, 45), turn(dir_to, -45), turn(dir_to, 90), turn(dir_to, -90))
	for (var/d in tries)
		var/turf/N = get_step(spot, d)
		if (web.anomaly_turf_ok(N) && !web.guards[N])
			spot = N
			return TRUE
	leave_prey()
	return FALSE


// ---------------------------------------------------------------------------
// Укусы
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/proc/bite(mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(spot, color, 2, 5)
	meals++
	if (H.body_ice_left() > 0)
		var/singleton/cyber_body_ice/shell = H.cyber_ice
		var/left = H.hit_body_ice(1)
		H.cyber_show_strike(shell, left, "something in the network has broken into them!")
	else
		var/list/parts = list()
		for (var/obj/item/organ/O in H.cyber_hardware())
			if (istype(O, /obj/item/organ/internal/heart) || istype(O, /obj/item/organ/internal/lungs) || istype(O, /obj/item/organ/internal/cell))
				continue
			if (!O.cyber_off())
				parts += O
		cyber_malfunction_fx(H, color, TRUE)
		H.cyber_show_intrusion(CYBER_BITE_GAP)
		gnaw(H, length(parts) ? pick(parts) : null)
		growth++
		if (QDELETED(H) || H.stat == DEAD)
			prey = null
			return
		if (meals >= CYBER_BITES_NEST && lay_nest(H))
			leave_prey()
			return
	if (meals >= CYBER_BITES_MAX)
		leave_prey()

/// Что сущность делает с открытым железом. part может быть null: остались только жизненно важные органы.
/datum/cyber_anomaly/proc/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	part?.cyber_shutdown(10 SECONDS)

/// Полтергейст: чужая рука роняет вещи, нога подламывается.
/datum/cyber_anomaly/polter/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	var/list/limbs = list()
	for (var/obj/item/organ/external/E in H.cyber_hardware())
		if (!E.cyber_off())
			limbs += E
	if (length(limbs))
		part = pick(limbs)
	to_chat(H, SPAN_DANGER("Your [part ? part.name : "body"] stops being yours for a moment."))
	part?.cyber_shutdown(10 SECONDS)
	H.make_jittery(60)

/// Пиявка: пьёт батарею или силы и крепнет.
/datum/cyber_anomaly/leech/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	var/obj/item/organ/internal/cell/C = H.internal_organs_by_name[BP_CELL]
	if (istype(C) && C.cell)
		C.cell.use(min(C.cell.charge, C.cell.maxcharge * 0.06))
	else
		H.adjust_nutrition(-25)
	H.adjust_stamina(-40)
	to_chat(H, SPAN_DANGER("Something drinks the current straight out of your implants. You feel hollow."))
	if (hp < max_hp + 3)
		hp++
		redraw()

/// Крикун: кричит через импланты хозяина.
/datum/cyber_anomaly/screamer/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	H.audible_message(SPAN_DANGER("Something inside <b>\the [H]</b> screeches, \"[cyber_glitch_text(pick(lines), 8)]\""))
	playsound(H, pick('sound/hallucinations/i_see_you1.ogg', 'sound/hallucinations/over_here1.ogg', 'sound/hallucinations/turn_around1.ogg'), 50, TRUE)
	to_chat(H, SPAN_DANGER("It screams from inside your own skull!"))
	H.adjustEarDamage(2, 4)
	H.eye_blurry = max(H.eye_blurry, 6)
	H.set_confused(4)

/// Червь: грызёт сам имплант, повреждения остаются.
/datum/cyber_anomaly/worm/gnaw(mob/living/carbon/human/H, obj/item/organ/part)
	if (!part)
		return
	to_chat(H, SPAN_DANGER("Something is boring through your [part.name]!"))
	if (isorgan(part))
		var/obj/item/organ/external/E = part
		E.take_external_damage(0, 6)
	else
		part.take_general_damage(4)
	if (!QDELETED(part) && part.owner == H && prob(50))
		part.cyber_shutdown(8 SECONDS)


// ---------------------------------------------------------------------------
// Гнездо
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/nests = list()
	var/next_nest_radio = 0

/// Сбой устроен; рядом с добычей сущность ещё и растёт.
/datum/cyber_anomaly/proc/fed()
	if (!prey || ishuman(prey) || get_dist(spot, prey) > 1)
		return
	growth++
	meals++
	if (growth >= (generation ? CYBER_GROWTH_SPAWN : CYBER_GROWTH_ADULT))
		// саму добычу червь мог только что погасить: годится любое живое устройство рядом
		var/list/hosts = list()
		for (var/obj/O in range(2, spot))
			if (!O.cyber_nest && wants(O))
				hosts += O
		if (length(hosts) && lay_nest((prey in hosts) ? prey : pick(hosts)))
			leave_prey()
			return
	if (meals >= CYBER_MEALS_MAX)
		leave_prey()

/datum/cyber_anomaly/proc/lay_nest(atom/movable/host)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (dead || broods <= 0 || host.cyber_nest || length(web.nests) >= CYBER_NEST_MAX || length(web.anomalies) + length(web.nests) >= CYBER_SWARM_MAX)
		return FALSE
	if (growth < (generation ? CYBER_GROWTH_SPAWN : CYBER_GROWTH_ADULT))
		return FALSE
	broods--
	growth = 0
	new /datum/cyber_nest (host, src)
	return TRUE

/datum/cyber_nest
	var/atom/movable/host
	/// вид сущности, которая отсюда выйдет
	var/species
	var/name
	var/color
	var/generation = 1
	var/hatch_at = 0
	var/starving = 0
	var/obj/machinery/power/apc/apc

/datum/cyber_nest/New(atom/movable/new_host, datum/cyber_anomaly/parent)
	..()
	host = new_host
	host.cyber_nest = src
	species = parent.type
	name = parent.name
	color = parent.color
	generation = parent.generation + 1
	hatch_at = world.time + CYBER_NEST_TIME
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.nests += src
	mark_apc()
	cyber_malfunction_fx(host, color)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(get_turf(host), color, 4, 8)
		R.refresh_view(TRUE)
	var/mob/living/carbon/human/H = host
	if (istype(H))
		to_chat(H, SPAN_DANGER("<b>Something has settled in your implants, and it is growing.</b> Get to an antivirus or a reconfiguration table."))
		sound_to(H, sound('sound/machines/warning-buzzer.ogg', volume = 35))
	log_and_message_admins("A network entity ([name]) infected \the [host].", null, get_turf(host))
	if (GLOB.global_announcer && world.time >= web.next_nest_radio)
		web.next_nest_radio = world.time + CYBER_NEST_RADIO_GAP
		GLOB.global_announcer.autosay("[name] is replicating: [istype(H) ? "a crew member's implants are" : "\the [host] is"] infected in [cyber_area_name(host)]. Purge it within [CYBER_NEST_TIME / 10] seconds.", "Network Watch", "Engineering")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_NEST_TICK)

/datum/cyber_nest/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.nests -= src
	if (host)
		host.cyber_nest = null
	host = null
	var/obj/machinery/power/apc/old = apc
	apc = null
	web.refresh_apc_button(old)
	return ..()

/// На APC отсека с гнездом тоже горит кнопка антивируса.
/datum/cyber_nest/proc/mark_apc()
	var/area/A = get_area(host)
	var/obj/machinery/power/apc/now = A ? A.apc : null
	if (now == apc)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/obj/machinery/power/apc/old = apc
	apc = now
	web.refresh_apc_button(old)
	web.refresh_apc_button(apc)

/// Есть ли гнезду чем питаться.
/datum/cyber_nest/proc/host_alive()
	var/mob/living/carbon/human/H = host
	if (istype(H))
		return H.stat != DEAD && length(H.cyber_hardware())
	var/obj/machinery/power/apc/P = host
	if (istype(P))
		return P.operating && P.operable()
	var/obj/item/device/radio/intercom/I = host
	if (istype(I))
		return I.on
	var/obj/machinery/M = host
	return istype(M) && M.operable()

/datum/cyber_nest/proc/tick()
	if (QDELETED(src))
		return
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_NEST_TICK)   // первым: ошибка ниже не оставит вечное гнездо
	if (QDELETED(host) || !get_turf(host))
		qdel(src)
		return
	if (host_alive())
		starving = 0
	else if (ishuman(host) || ++starving >= CYBER_NEST_STARVE)
		cure()
		return
	mark_apc()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (world.time >= hatch_at && !starving && web.anomaly_turf_ok(get_turf(host)))
		hatch()
		return
	if (prob(60))
		cyber_malfunction_fx(host, color, prob(25))
	var/mob/living/carbon/human/H = host
	if (istype(H))
		H.cyber_show_intrusion(CYBER_NEST_TICK + 1 SECOND)

/datum/cyber_nest/proc/hatch()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(host)
	var/mob/living/carbon/human/H = host
	if (istype(H))
		to_chat(H, SPAN_DANGER("Something tears itself out of your implants!"))
		H.adjustHalLoss(20)
		H.cyber_twitch()
	host.visible_message(SPAN_DANGER("Coloured static bursts out of \the [host]!"))
	playsound(T, 'sound/effects/EMPulse.ogg', 30, TRUE)
	cyber_sparks(host, 4)
	var/atom/movable/old_host = host
	var/species_path = species
	var/gen = generation
	qdel(src)
	var/datum/cyber_anomaly/A = web.spawn_offspring(species_path, T, gen)
	if (A)
		A.sated["\ref[old_host]"] = world.time + CYBER_SATED_TIME

/// Гнездо уничтожено. source -- раннер, если это он.
/datum/cyber_nest/proc/cure(mob/observer/cyberspace/source)
	var/turf/T = get_turf(host)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.cyber_ring(T, "#ffffff", 5, 7)
	if (ishuman(host))
		to_chat(host, SPAN_NOTICE("The thing in your implants shrivels and goes quiet."))
	if (source)
		source.console_print("[name] nest burned out of \the [host].", CYBER_COLOR_LINKED)
	qdel(src)

/singleton/cyber_web/proc/spawn_offspring(path, turf/at, gen)
	var/datum/cyber_anomaly/A = new path
	A.spot = at
	A.generation = gen
	A.broods = gen >= 2 ? 0 : 1
	A.hp = CYBER_SPAWN_HP
	A.max_hp = CYBER_SPAWN_HP
	A.expire = world.time + CYBER_SPAWN_LIFE
	A.next_fault = world.time + 5 SECONDS
	A.next_bite = world.time + 5 SECONDS
	A.next_radio = world.time + CYBER_NEST_RADIO_GAP
	anomalies += A
	var/area/AR = at.loc
	A.light_apc(AR.apc)
	for (var/mob/observer/cyberspace/R in runners)
		R.console_print("[A.name] has hatched near [cyber_area_name(at)].", A.color)
		if (R.z == at.z)
			R.cyber_ring(at, A.color, 7, 9)
			sound_to(R, sound(A.cry, volume = 25))
		R.refresh_view(TRUE)
	return A

/singleton/cyber_web/proc/nearest_nest(turf/T, reach)
	var/best = reach + 1
	for (var/datum/cyber_nest/N in nests)
		var/turf/at = get_turf(N.host)
		if (!at || at.z != T.z)
			continue
		var/d = get_dist(T, at)
		if (d < best)
			best = d
			. = N


// ---------------------------------------------------------------------------
// Чем лечат
// ---------------------------------------------------------------------------
/singleton/cyber_web/apc_compromised(obj/machinery/power/apc/P)
	. = ..()
	if (.)
		return
	for (var/datum/cyber_nest/N in nests)
		if (P && N.apc == P)
			return TRUE

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_nest/N in nests.Copy())
		if (P.turfs[get_turf(N.host)])
			N.cure()

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	for (var/datum/cyber_nest/N in user.web.nests.Copy())
		var/turf/T = get_turf(N.host)
		if (T && T.z == user.z && get_dist(user, T) <= 10)
			N.cure(user)

/mob/observer/cyberspace/rocket_explode(image/R, turf/T)
	. = ..()
	for (var/datum/cyber_nest/N in web.nests.Copy())
		var/turf/at = get_turf(N.host)
		if (T && at && at.z == T.z && get_dist(at, T) <= 1)
			N.cure(src)

/// Свежий лёд со стола выжигает гнездо.
/mob/living/carbon/human/set_body_ice(path)
	. = ..()
	if (path && cyber_nest)
		cyber_nest.cure()


// ---------------------------------------------------------------------------
// Как видно
// ---------------------------------------------------------------------------
/obj/examine(mob/user)
	. = ..()
	if (cyber_nest)
		to_chat(user, SPAN_DANGER("Coloured static crawls under its casing, as if something were growing in there. Cutting its power or running an antivirus nearby might help."))

/mob/living/carbon/human/examine(mob/user, distance)
	. = ..()
	if (cyber_nest)
		to_chat(user, SPAN_DANGER("Something bright pulses under their skin, out of step with their heartbeat."))

/mob/observer/cyberspace
	var/list/shown_nests = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_nests)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_nest/N in web.nests)
		var/turf/T = get_turf(N.host)
		if (!T || T.z != z || !visible[T])
			continue
		var/key = "\ref[N]"
		keep[key] = TRUE
		if (shown_nests[key])
			continue
		var/image/I = cyber_follow(place(shown_nests, key, isturf(N.host.loc) ? N.host : T, "hacked", CYBER_LAYER_NODE + 0.2, N.color, 255), N.host)
		var/image/label = image(loc = I.loc)
		label.plane = CYBER_PLANE_TEXT
		label.color = N.color
		label.appearance_flags = RESET_COLOR | RESET_TRANSFORM | PIXEL_SCALE
		cyber_draw_text(label, "INFECTED", 30)
		I.overlays += label
		animate(I, transform = matrix(1.25, 0, 0, 0, 1.25, 0), time = 5, loop = -1, easing = SINE_EASING)
		animate(transform = matrix(0.9, 0, 0, 0, 0.9, 0), time = 5, easing = SINE_EASING)
	prune(shown_nests, keep)

/mob/observer/cyberspace/anomaly_bearings(reach)
	. = ..()
	for (var/datum/cyber_nest/N in web.nests)
		var/turf/T = get_turf(N.host)
		if (!T || (reach && (T.z != z || get_dist(src, T) > reach)))
			continue
		console_print("[N.name] NEST  \the [N.host]  [T.z == z ? "[cyber_bearing(src, T)]" : "another deck, [cyber_area_name(T)]"]  hatches in [cyber_clock(max(0, N.hatch_at - world.time))]", N.color)

#undef CYBER_WEAK_ICE
#undef CYBER_HUNT_HUMAN
#undef CYBER_HUNT_MACHINE
#undef CYBER_HUNT_LOSE
#undef CYBER_HUNT_GAP
#undef CYBER_HUNT_WARN
#undef CYBER_BITE_GAP
#undef CYBER_BITES_MAX
#undef CYBER_BITES_NEST
#undef CYBER_MEALS_MAX
#undef CYBER_SATED_TIME
#undef CYBER_GROWTH_ADULT
#undef CYBER_GROWTH_SPAWN
#undef CYBER_SWARM_MAX
#undef CYBER_NEST_MAX
#undef CYBER_NEST_TIME
#undef CYBER_NEST_TICK
#undef CYBER_NEST_STARVE
#undef CYBER_SPAWN_LIFE
#undef CYBER_SPAWN_HP
#undef CYBER_NEST_RADIO_GAP
