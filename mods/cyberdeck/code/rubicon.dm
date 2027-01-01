// ---------------------------------------------------------------------------
// RUBICON, дека Фонда Кухулин. Гнёзда опечатаны, в них только PING, BREACH и обряд.
//
// PROPHET'S RITE выпускает одну из сетевых сущностей в настоящий мир, на пол под указанным местом, на CYBER_RITE_LIFE.
//  * Идёт она на человека с псионическим даром -- любого, включая самого раннера. Остальных не трогает, даже если бьют.
//  * Стены её не держат: потеряла из виду -- через CYBER_RITE_BLINK выходит из воздуха рядом с ним.
//  * Рядом с одарённым никого -- просто бродит. Отказа нет: раннер узнаёт это, только если сам посмотрит.
//  * Лежачих не добивает. Убить её можно обычным оружием.
// ---------------------------------------------------------------------------
#define CYBER_RITE_LIFE     (30 SECONDS)
#define CYBER_RITE_SCENT    20               // на каком расстоянии чует дар
#define CYBER_RITE_BLINK    (6 SECONDS)
#define CYBER_RITE_WARNING  (1 SECOND)
#define CYBER_RITE_REACH    9
#define CYBER_RITE_COLOR    "#b48aff"

/obj/item/organ/internal/augment/active/cyberdeck/rubicon
	name = "Rubicon cyberdeck"
	desc = "A cranial cyberdeck of the Cuchulain Foundation. The bays are sealed with lead, and the lead is stamped with a raven."
	sealed = TRUE
	script_bays = 3
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/rite)
	max_heat = 130

/singleton/cyber_script/rite
	name = "PROPHET'S RITE"
	maker = "Cuchulain Foundation"
	desc = "Lets one of them out. It will know whom it came for."
	heat = 70
	cooldown = 90 SECONDS
	command = "rite"
	usage = "rite"
	hand = "hand_rite"
	hand_color = CYBER_RITE_COLOR
	aim = "any"
	source = {"(c) Cuchulain Foundation. Not for copying, reading aloud or reading twice.
----------------
name(it);            // any name. it is used to being called wrong
open(floor);
it.seek(the_one_who_hears);
count(30);           // do not stop counting"}

/singleton/cyber_script/rite/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/rite/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, get_step(user, user.dir))

/singleton/cyber_script/rite/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = target
	if (!isturf(T) || T.z != user.z || get_dist(user, T) > CYBER_RITE_REACH)
		return "RITE: too far."
	if (T.density || !user.web.anomaly_turf_ok(T) || user.web.cut_off(T))
		return "RITE: there is no floor there to open."

/singleton/cyber_script/rite/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = target
	var/path = pick(cyber_wild_anomalies())
	for (var/mob/observer/cyberspace/R in user.onlookers(T) | user)
		R.cyber_ring(T, hand_color, 5, 14)
	playsound(T, 'sound/effects/phasein.ogg', 40, TRUE)
	T.visible_message(SPAN_WARNING("The floor goes grainy, like a bad picture."))
	addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_rite_arrive), T, path), 2 SECONDS)
	cyber_log("(PROPHET'S RITE) let an entity into the real world.", user, T)
	message_admins("[key_name_admin(user)] summoned a network entity with PROPHET'S RITE.", T)

/proc/cyber_rite_arrive(turf/T, path)
	if (!T || T.density)
		return
	new /mob/living/simple_animal/hostile/cyber_rite (T, path)


// ---------------------------------------------------------------------------
// Сущность во плоти
// ---------------------------------------------------------------------------
/obj/item/natural_weapon/cyber_rite
	name = "static"
	attack_verb = list("overwrote", "corrupted", "skipped through", "truncated")
	hitsound = 'sound/effects/sparks2.ogg'
	damtype = DAMAGE_BURN
	force = 11

/datum/ai_holder/simple_animal/melee/cyber_rite
	cooperative = FALSE
	can_flee = FALSE
	base_wander_delay = 2
	vision_range = 9
	lose_target_timeout = 2 SECONDS

/// Только те, у кого есть дар. Бьёт кто-то другой -- ей всё равно.
/datum/ai_holder/simple_animal/melee/cyber_rite/can_pursue(atom/movable/target)
	var/mob/living/carbon/human/H = target
	return istype(H) && H.psi && ..()

/datum/ai_holder/simple_animal/melee/cyber_rite/react_to_attack(atom/movable/attacker)
	return can_pursue(attacker) && ..()

/mob/living/simple_animal/hostile/cyber_rite
	name = "something"
	desc = "It has the wrong number of colours."
	icon = CYBER_ICON
	icon_state = "ent_polter"
	maxHealth = 130
	health = 130
	faction = "cyber_rite"
	natural_weapon = /obj/item/natural_weapon/cyber_rite
	ai_holder = /datum/ai_holder/simple_animal/melee/cyber_rite
	movement_cooldown = 2
	min_gas = null
	max_gas = null
	minbodytemp = 0
	maxbodytemp = 10000
	poison_resist = 1
	shock_resist = 1
	can_escape = TRUE
	meat_type = null
	meat_amount = 0
	bone_amount = 0
	skin_amount = 0
	response_help = "puts a hand through"
	response_disarm = "waves at"
	response_harm = "swings at"
	var/expire = 0
	var/next_blink = 0
	var/cry
	var/gone = FALSE

/mob/living/simple_animal/hostile/cyber_rite/Initialize(mapload, path)
	. = ..()
	var/datum/cyber_anomaly/A = path || /datum/cyber_anomaly/polter
	SetName(initial(A.name))
	real_name = name
	icon_state = initial(A.state)
	icon_living = icon_state
	icon_dead = icon_state
	color = initial(A.color)
	cry = initial(A.cry)
	alpha = 0
	animate(src, alpha = 230, time = 6)
	set_light(3, 0.7, color)
	expire = world.time + CYBER_RITE_LIFE
	next_blink = world.time + CYBER_RITE_BLINK
	visible_message(SPAN_DANGER("\The [src] climbs out of the floor."))
	if (cry)
		playsound(src, cry, 50, TRUE)
	addtimer(new Callback(src, PROC_REF(rite_tick)), 1 SECOND)

/mob/living/simple_animal/hostile/cyber_rite/proc/quarry()
	RETURN_TYPE(/mob/living/carbon/human)
	var/turf/here = get_turf(src)
	var/best = CYBER_RITE_SCENT + 1
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (!H.psi || H.stat || (H.status_flags & NOTARGET))
			continue
		var/turf/T = get_turf(H)
		if (T && here && T.z == here.z && get_dist(here, T) < best)
			best = get_dist(here, T)
			. = H

/mob/living/simple_animal/hostile/cyber_rite/proc/rite_tick()
	if (gone || QDELETED(src))
		return
	if (world.time >= expire)
		rite_end()
		return
	addtimer(new Callback(src, PROC_REF(rite_tick)), 1 SECOND)
	if (prob(25))
		cyber_sparks(src, 1)
	var/mob/living/carbon/human/H = quarry()
	if (!H || world.time < next_blink || get_dist(src, H) <= 2)
		return
	if (get_dist(src, H) <= 7 && can_see(src, H, 7))
		return
	next_blink = world.time + CYBER_RITE_BLINK
	var/list/spots = list()
	for (var/turf/simulated/floor/T in orange(2, get_turf(H)))
		if (!T.density && !T.contains_dense_objects() && can_see(H, T, 3))
			spots += T
	if (!length(spots))
		return
	var/turf/T = pick(spots)
	cyber_sparks(T, 2)
	T.visible_message(SPAN_WARNING("The air goes grainy."))
	addtimer(new Callback(src, PROC_REF(blink_to), T), CYBER_RITE_WARNING)

/mob/living/simple_animal/hostile/cyber_rite/proc/blink_to(turf/T)
	if (gone || QDELETED(src) || stat == DEAD)
		return
	cyber_sparks(src, 2)
	forceMove(T)
	playsound(src, 'sound/effects/phasein.ogg', 35, TRUE)

/mob/living/simple_animal/hostile/cyber_rite/proc/rite_end()
	if (gone)
		return
	gone = TRUE
	visible_message(SPAN_WARNING("\The [src] skips, repeats itself twice and is not there any more."))
	cyber_sparks(get_turf(src), 4)
	qdel(src)

/mob/living/simple_animal/hostile/cyber_rite/death(gibbed, deathmessage, show_dead_message)
	..(gibbed, "comes apart into squares.", show_dead_message)
	if (!gone)
		gone = TRUE
		cyber_sparks(get_turf(src), 4)
		QDEL_IN(src, 1)

/mob/living/simple_animal/hostile/cyber_rite/gib()
	rite_end()


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/item/device/augment_implanter/cyberdeck/rubicon
	augment = /obj/item/organ/internal/augment/active/cyberdeck/rubicon

/datum/uplink_item/item/augment/cyber_deck_rubicon
	name = "Rubicon Cyberdeck (head)"
	desc = "A sealed three-script cyberdeck of the Cuchulain Foundation. One of the scripts lets a network entity out into the real world for half a minute, and it goes for psionics. A neuroport is sold separately."
	item_cost = 36
	path = /obj/item/device/augment_implanter/cyberdeck/rubicon

#undef CYBER_RITE_LIFE
#undef CYBER_RITE_SCENT
#undef CYBER_RITE_BLINK
#undef CYBER_RITE_WARNING
#undef CYBER_RITE_REACH
#undef CYBER_RITE_COLOR
