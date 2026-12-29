// ---------------------------------------------------------------------------
// НАЖИМ. ИИ не выбирает протоколы из меню: он держит ЛКМ на вещи, и чем дольше держит, тем хуже ей.
// Ступени идут сами, раз в CYBER_PRESS_GAP; имя следующей стоит над целью. Отпустил, увёл курсор на
// другой тайл или сдвинулся с места -- всё остановилось. Короткий щелчок остаётся обычным щелчком.
//
// Лестницы:
//   невзломанное устройство -- сначала DOMINION (весь отсек);
//   APC          INSIGHT, GENEROSITY, ICARUS, NIGHTFALL, CRITICAL MASS;
//   шлюз         ENTROPY (если закрыт MUTEX), HOSPITALITY, OPEN HOUSE;
//   камера       PANOPTICON, PARANOIA;       интерком  CHOIR;
//   консоль      INSIGHT, APPLAUSE;          пульт воздуха  WINTER;
//   турель       ZEROTH;                     выключатель    FRIENDSHIP (через APC отсека);
//   человек      ENTROPY (пока есть лёд), MIGRAINE на него одного, WARCRY против него;
//   бот          WARCRY;                     чужой раннер   DEVOUR;
//   лёд          ENTROPY;                    пустой пол     MANIFOLD.
// Ступень, которая здесь невозможна (нет гравитации, батареи, автоматов), пропускается. Сделанная на
// этой цели отдыхает своё обычное время: нажал снова -- лестница продолжится с места, где бросил.
//
// Здесь же LASH, его оружие: удар щупальцем по линии.
// Росчерков (quirks.dm) у ИИ нет: их место занял нажим.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR       "#ff3048"
#define CYBER_PRESS_FIRST    8                // сколько держать до первой ступени
#define CYBER_PRESS_GAP      12
#define CYBER_PRESS_REACH    10
#define CYBER_LASH_REACH     6
#define CYBER_LASH_DAMAGE    4
#define CYBER_LASH_PUSH      2

/mob/observer/cyberspace/ai
	var/press_token = 0
	/// где стоял курсор и откуда ИИ давит
	var/turf/press_turf
	var/turf/press_from
	/// на что давит: устройство, существо, раннер или тайл
	var/atom/press_on
	/// сколько ступеней уже сработало
	var/press_fired = 0
	/// "цель-скрипт" -> когда ступень снова возможна
	var/list/press_rest = list()
	var/image/press_label

/// Во что упёрся курсор: раннер, человек, машина, устройство, сам тайл.
/mob/observer/cyberspace/ai/proc/press_pick(turf/T)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R != src && !R.leaving && get_turf(R) == T)
			return R
	var/mob/living/carbon/human/H = aug_at(T)
	if (H)
		return H
	var/list/nodes = nodes_at(T)
	if (length(nodes))
		return nodes[1]
	for (var/mob/living/bot/B in T)
		if (sees_puppet(B))
			return B
	return T

/// Ступени цели по порядку: list(путь скрипта, цель, режим).
/mob/observer/cyberspace/ai/proc/press_ladder(atom/A)
	. = list()
	var/turf/T = get_turf(A)
	if (!T)
		return
	if (istype(A, /mob/observer/cyberspace))
		. += list(list(/singleton/cyber_script/ai/devour, A))
		return
	var/mob/living/carbon/human/H = A
	if (istype(H))
		if (H.body_ice_left() > 0)
			. += list(list(/singleton/cyber_script/ai/entropy, H))
		. += list(list(/singleton/cyber_script/ai/migraine, H, "one"))
		. += list(list(/singleton/cyber_script/ai/warcry, H))
		return
	if (istype(A, /mob/living/bot))
		. += list(list(/singleton/cyber_script/ai/warcry, A))
		return
	if (isturf(A))
		if (web.ice_level(T) || web.gate_shut(T))
			. += list(list(/singleton/cyber_script/ai/entropy, T))
		else if (T != loc)
			. += list(list(/singleton/cyber_script/ai/manifold, T))
		return
	var/obj/O = A
	if (!istype(O))
		return
	if (istype(O, /obj/machinery/door/airlock) && web.gate_shut(T))
		. += list(list(/singleton/cyber_script/ai/entropy, O))
	if (!has_hacked(O))
		. += list(list(/singleton/cyber_script/ai/dominion, O))
	var/static/list/ladders = list(
		/obj/machinery/power/apc = list(/singleton/cyber_script/protocol/insight, /singleton/cyber_script/protocol/generosity, /singleton/cyber_script/protocol/icarus, /singleton/cyber_script/ai/nightfall, /singleton/cyber_script/protocol/ai/critical),
		/obj/machinery/door/airlock = list(/singleton/cyber_script/protocol/hospitality, /singleton/cyber_script/protocol/ai/open_house),
		/obj/machinery/camera = list(/singleton/cyber_script/ai/panopticon, /singleton/cyber_script/protocol/paranoia),
		/obj/item/device/radio/intercom = list(/singleton/cyber_script/protocol/choir),
		/obj/machinery/computer = list(/singleton/cyber_script/protocol/insight, /singleton/cyber_script/protocol/applause),
		/obj/machinery/alarm = list(/singleton/cyber_script/protocol/winter),
		/obj/machinery/porta_turret = list(/singleton/cyber_script/protocol/ai/zeroth),
		/obj/machinery/turretid = list(/singleton/cyber_script/protocol/ai/zeroth)
	)
	for (var/base in ladders)
		if (!istype(O, base))
			continue
		for (var/path in ladders[base])
			. += list(list(path, O))
		return
	// выключатель бьёт батареей своего отсека
	if (istype(O, /obj/machinery/light_switch) || istype(O, /obj/machinery/button))
		var/area/AR = T.loc
		if (AR.apc)
			. += list(list(/singleton/cyber_script/protocol/friendship, AR.apc))

/mob/observer/cyberspace/ai/proc/press_key(list/step)
	var/atom/target = step[2]
	// DOMINION берёт отсек, а не устройство
	if (step[1] == /singleton/cyber_script/ai/dominion)
		target = get_area(target)
	return "\ref[target]-[step[1]]"

/// Первая ступень, которая сейчас возможна; нет такой -- причина отказа последней или null.
/mob/observer/cyberspace/ai/proc/press_next()
	for (var/list/step in press_ladder(press_on))
		if (press_rest[press_key(step)] > world.time)
			continue
		var/singleton/cyber_script/S = GET_SINGLETON(step[1])
		var/denial = S.can_use(src, step[2], length(step) > 2 ? step[3] : null)
		if (!denial)
			return step
		. = denial

/mob/observer/cyberspace/ai/sigil_start(list/off)
	press_stop()
	press_fired = 0
	press_from = loc
	press_turf = offset_turf(off)
	if (!press_turf || get_dist(src, press_turf) > CYBER_PRESS_REACH)
		return
	press_on = press_pick(press_turf)
	addtimer(new Callback(src, PROC_REF(press_warn), press_token), 3)
	addtimer(new Callback(src, PROC_REF(press_step), press_token), CYBER_PRESS_FIRST)

/mob/observer/cyberspace/ai/sigil_drag(list/off)
	if (press_on && offset_turf(off) != press_turf)
		press_stop()

/// TRUE -- это был нажим, щелчком он не считается.
/mob/observer/cyberspace/ai/sigil_finish()
	press_stop()
	return press_fired > 0

/// Росчерков у него нет, и подсказывать их незачем.
/mob/observer/cyberspace/ai/sigil_hint_tick()
	return

/mob/observer/cyberspace/ai/drop_grip()
	press_stop()
	return ..()

/mob/observer/cyberspace/ai/teardown_view()
	press_stop()
	return ..()

/mob/observer/cyberspace/ai/proc/press_stop()
	press_token++
	press_on = null
	press_turf = null
	press_from = null
	if (press_label)
		drop_fx_image(press_label)
		press_label = null

/mob/observer/cyberspace/ai/proc/press_holds(token)
	return token == press_token && press_on && !QDELETED(press_on) && client && !leaving && !web_suspended && loc == press_from && grip == "sigil" && get_dist(src, get_turf(press_on)) <= CYBER_PRESS_REACH

/// Что случится, если не отпустить: имя над целью и сжимающаяся вспышка. Вспышку видят все раннеры рядом.
/mob/observer/cyberspace/ai/proc/press_warn(token)
	if (!press_holds(token))
		return
	if (press_label)
		drop_fx_image(press_label)
		press_label = null
	var/list/step = press_next()
	if (!islist(step))
		return
	var/singleton/cyber_script/S = GET_SINGLETON(step[1])
	var/turf/T = get_turf(press_on)
	press_label = image(loc = T)
	press_label.plane = CYBER_PLANE_TEXT
	press_label.layer = CYBER_LAYER_FX + 0.4
	press_label.color = S.hand_color
	press_label.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	cyber_draw_text(press_label, S.name, 24, FALSE)
	client.images += press_label
	var/time = press_fired ? CYBER_PRESS_GAP : CYBER_PRESS_FIRST - 3
	var/image/W = image(CYBER_CORE_ICON, T, "hit")
	W.plane = CYBER_PLANE_WEB
	W.layer = CYBER_LAYER_FX + 0.3
	W.color = S.hand_color
	W.alpha = 0
	W.transform = matrix(3.4, 0, 0, 0, 3.4, 0)
	W.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.client.images += W
		addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), W), time + 1)
	animate(W, transform = matrix(0.8, 0, 0, 0, 0.8, 0), alpha = 255, time = time, easing = QUAD_EASING | EASE_IN)
	sound_to(src, sound('sound/machines/quiet_double_beep.ogg', volume = 15 + min(press_fired, 5) * 5))

/mob/observer/cyberspace/ai/proc/press_step(token)
	if (!press_holds(token))
		return
	var/list/step = press_next()
	if (!islist(step))
		if (!press_fired && step)
			console_error(step)
		else if (press_fired)
			fizzle_fx(get_turf(press_on), CYBER_AI_COLOR)
		press_stop()
		return
	var/singleton/cyber_script/S = GET_SINGLETON(step[1])
	var/key = press_key(step)
	cooldowns -= "[S.type]"            // отдыхает ступень на этой цели, а не весь скрипт
	if (!run_script(S, step[2], length(step) > 2 ? step[3] : null))
		press_stop()
		return
	press_fired++
	press_rest[key] = world.time + S.cooldown
	if (!press_holds(token))           // MANIFOLD унёс самого ИИ
		return
	press_warn(token)
	addtimer(new Callback(src, PROC_REF(press_step), token), CYBER_PRESS_GAP)

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (leaving || QDELETED(src) || length(press_rest) < 40)
		return
	for (var/key in press_rest.Copy())
		if (press_rest[key] <= world.time)
			press_rest -= key


// ---------------------------------------------------------------------------
// LASH
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/lash
	name = "LASH"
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
		if (user.web.ice_level(N) || user.web.gate_shut(N))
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
// Орбита ИИ: только то, чем бьют, дарят и смотрят. Остальное -- нажимом или командой консоли
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/ring_entries()
	var/static/list/kept = list(
		/singleton/cyber_script/ai/lash,
		/singleton/cyber_script/logic_bomb,
		/singleton/cyber_script/decoy,
		/singleton/cyber_script/ai/gift,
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
		if ((istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && web.node_for(O))
			sensed[O] = until
	felt_puppets.Cut()
	for (var/mob/living/M in range(CYBER_NODE_VIEW, src))
		if (cyber_puppet_kind(M))
			felt_puppets[M] = TRUE

/mob/observer/cyberspace/ai/body_visible(mob/living/H)
	return TRUE

#undef CYBER_AI_COLOR
#undef CYBER_PRESS_FIRST
#undef CYBER_PRESS_GAP
#undef CYBER_PRESS_REACH
#undef CYBER_LASH_REACH
#undef CYBER_LASH_DAMAGE
#undef CYBER_LASH_PUSH
