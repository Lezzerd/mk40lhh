// ---------------------------------------------------------------------------
// ТЕЛО ИИ В СЕТИ: удар LASH, что лежит на его орбите и что он чует сам.
// Всё, что относится к одной вещи (DOMINION, протоколы, дары, WARCRY), -- в меню этой вещи (actions.dm).
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_LASH_REACH     6
#define CYBER_LASH_DAMAGE    4
#define CYBER_LASH_PUSH      2

// ---------------------------------------------------------------------------
// LASH
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/lash
	name = "LASH"
	menu_only = FALSE
	desc = "A limb you did not have a moment ago. Hits everything on a line six metres long and throws it back. Ice stops it."
	heat = 12
	cooldown = 12
	command = "lash"
	hand = "hand_lash"
	usage = "lash"
	ai_face = 1                        // крик
	source = {"/* LASH - not written by anyone.
 *   throw it at whoever stands in your way
 *   lash          six metres the way you face
 * Everything on the line is struck and thrown back.
 */
while (reach--) hurt(*++spot);"}

/// Тайлы удара: от ИИ в сторону цели, до первого льда.
/singleton/cyber_script/ai/lash/proc/line(mob/observer/cyberspace/user, atom/target)
	. = list()
	var/turf/from = get_turf(user)
	var/turf/T = get_turf(target)
	if (!T || T == from)
		T = get_ranged_target_turf(user, user.dir || SOUTH, CYBER_LASH_REACH)
	if (!T || T == from)
		return
	// продлеваем до полной длины: замах не кончается на том, в кого бросили
	var/far = max(abs(T.x - from.x), abs(T.y - from.y))
	var/turf/goal = locate(clamp(from.x + round((T.x - from.x) * CYBER_LASH_REACH / far, 1), 1, world.maxx), clamp(from.y + round((T.y - from.y) * CYBER_LASH_REACH / far, 1), 1, world.maxy), from.z)
	for (var/turf/N in getline(from, goal))
		if (N == from)
			continue
		if (user.web.ice_level(N) || user.web.gate_shut(N) || !user.covers(N))
			break
		. += N

/singleton/cyber_script/ai/lash/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!length(line(user, target)))
		return "LASH: no room to swing."

/singleton/cyber_script/ai/lash/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/list/path = line(user, target)
	return length(path) ? list(path[length(path)]) : null

/singleton/cyber_script/ai/lash/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/path = line(user, target)
	if (!length(path))
		return
	var/turf/from = get_turf(user)
	var/turf/last = path[length(path)]
	user.shot_fx(from, last, "#ffffff", 2, 0, 3)
	user.shot_fx(from, last, hand_color, 3, 5, 4)
	user.shot_fx(from, last, hand_color, 3, -5, 4)
	for (var/mob/observer/cyberspace/R in user.onlookers(from) | user.onlookers(last))
		sound_to(R, sound('sound/weapons/slash.ogg', volume = 45))
		R.cyber_shake(2, 3)
	var/away = get_dir(from, last)
	for (var/datum/D in user.shot_targets(CYBER_LASH_REACH))
		var/turf/T = user.shot_turf(D)
		if (!(T in path))
			continue
		user.spark_fx(T, "#ffffff", 1.6)
		user.lash_push(D, away)
		var/mob/observer/cyberspace/R = D
		if (istype(R))
			R.stun_until = max(R.stun_until, world.time + 5)
			R.defense_burn(CYBER_LASH_DAMAGE * 7, 4, "LASH", 0)     // может выбросить: последним
		else
			user.shot_hit(D, CYBER_LASH_DAMAGE, FALSE, name)

/// Отбросить цель; гнёзда сидят в железе и никуда не летят.
/mob/observer/cyberspace/proc/lash_push(datum/D, away)
	for (var/i = 1 to CYBER_LASH_PUSH)
		var/turf/N = get_step(shot_turf(D), away)
		if (!N || !web.can_enter(N) || web.ice_level(N))
			break
		var/datum/cyber_anomaly/A = D
		var/datum/cyber_entity/sentry/S = D
		var/mob/observer/cyberspace/R = D
		if (istype(A))
			if (!web.anomaly_turf_ok(N) || web.guards[N])
				break
			A.hop_to(web, N, 2)
		else if (istype(S))
			S.glide(N)
		else if (istype(R))
			R.forceMove(N)
		else
			return
	var/mob/observer/cyberspace/V = D
	if (istype(V))
		V.refresh_view(TRUE)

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
		/singleton/cyber_script/ai/lash,
		/singleton/cyber_script/logic_bomb,
		/singleton/cyber_script/decoy,
		/singleton/cyber_script/ai/panopticon,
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
	felt_puppets.Cut()
	for (var/mob/living/M in range(CYBER_NODE_VIEW, src))
		if (cyber_puppet_kind(M) && covers(get_turf(M)))
			felt_puppets[M] = TRUE

/mob/observer/cyberspace/ai/body_visible(mob/living/H)
	return covers(get_turf(H))

#undef CYBER_AI_COLOR
#undef CYBER_LASH_REACH
#undef CYBER_LASH_DAMAGE
#undef CYBER_LASH_PUSH
