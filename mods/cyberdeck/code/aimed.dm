// ---------------------------------------------------------------------------
// ПРОТОКОЛЫ С ПРИЦЕЛОМ. Обычный протокол бьёт по отсеку сразу, эти ждут ещё одного щелчка.
//   DRUZHBA -- APC копит дугу (искрит: в реальном мире это видно), раннер показывает тайл не дальше
//                 CYBER_ARC_REACH и на виду у APC. Разряд бьёт в него: людей, а технику на нём -- импульсом. Не
//                 выбрал за CYBER_ARC_TIME -- дуга уходит в ближайшего сама, хоть в хозяина.
//   LIMELIGHT  -- раннер садится в камеру, и каждый щелчок -- слабый лазер прямо из объектива.
//                 CYBER_LENS_SHOTS выстрелов, потом объектив слепнет. Камеру в упор видно и слышно.
// ---------------------------------------------------------------------------
#define CYBER_ARC_REACH    7
#define CYBER_ARC_TIME     (12 SECONDS)
#define CYBER_LENS_SHOTS   6
#define CYBER_LENS_GAP     8
#define CYBER_LENS_HEAT    5
#define CYBER_LENS_TIME    (45 SECONDS)
#define CYBER_LENS_COLOR   "#ff5a4a"

/mob/observer/cyberspace
	/// APC, который ждёт цели дуги
	var/obj/machinery/power/apc/arc_from
	var/arc_until = 0
	var/singleton/cyber_script/protocol/druzhba/arc_with
	/// заряженная камера
	var/obj/machinery/camera/lens
	var/lens_shots = 0
	var/lens_until = 0
	var/lens_ready = 0


// ---------------------------------------------------------------------------
// DRUZHBA
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	user.arc_from = target
	user.arc_with = src
	user.arc_until = world.time + CYBER_ARC_TIME
	user.console_print("[name]: pick a place.", hand_color)
	addtimer(new Callback(src, PROC_REF(charge), user, target), 10)

/// Пока дуга ищет цель, APC искрит, а раннер видит круг досягаемости.
/singleton/cyber_script/protocol/druzhba/proc/charge(mob/observer/cyberspace/user, obj/machinery/power/apc/P)
	if (QDELETED(P) || QDELETED(user) || user.arc_from != P)
		return
	if (user.leaving || world.time >= user.arc_until)
		user.arc_from = null
		var/mob/living/victim
		for (var/mob/living/M in view(CYBER_ARC_REACH, P))
			if (M.stat != DEAD && (!victim || get_dist(P, M) < get_dist(P, victim)))
				victim = M
		if (victim)
			discharge(P, get_turf(victim))
		return
	cyber_sparks(P, 2)
	P.cyber_flicker(1)
	user.cyber_ring(get_turf(P), hand_color, CYBER_ARC_REACH * 2 + 1, 9)
	addtimer(new Callback(src, PROC_REF(charge), user, P), 10)

/singleton/cyber_script/protocol/druzhba/proc/discharge(obj/machinery/power/apc/P, turf/goal)
	var/turf/T = get_turf(P)
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || !T || !goal)
		return
	var/share = cell.percent() / 100
	cell.charge = 0
	P.cyber_flicker(6)
	P.update_channels()
	P.update_icon()
	cyber_sparks(P, 6)
	playsound(T, 'sound/magic/lightning_bolt.ogg', 90, TRUE)
	if (goal != T)
		T.Beam(goal, "b_beam", time = 8)
	goal.visible_message(SPAN_DANGER("An arc leaps out of \the [P]!"))
	var/power = round(25 + 45 * share)
	if (!(locate(/mob/living) in goal))
		cyber_mist_shock(goal, power)        // corpware.dm: мимо людей, но в токопроводящий туман
	for (var/mob/living/M in goal)
		zap(M, power, T)
	for (var/obj/machinery/M in goal)
		if (M != P)
			M.emp_act(EMP_ACT_LIGHT)
			cyber_sparks(M, 4)

/singleton/cyber_script/protocol/druzhba/proc/zap(mob/living/M, power, turf/from)
	to_chat(M, SPAN_DANGER("The arc goes through you!"))
	if (iscarbon(M))
		M.electrocute_act(power, from)
		M.Weaken(4)
	else
		M.apply_damage(power, DAMAGE_BURN)
		M.emp_act(EMP_ACT_LIGHT)
	if (M.loc != from)
		M.throw_at(get_edge_target_turf(M, get_dir(from, M)), 3, 2)

/mob/observer/cyberspace/proc/aim_arc(turf/T)
	var/obj/machinery/power/apc/P = arc_from
	if (QDELETED(P) || !P.get_cell())
		arc_from = null
		return
	if (get_dist(P, T) > CYBER_ARC_REACH || !(T in view(CYBER_ARC_REACH, get_turf(P))))
		console_error("[arc_with.name]: the arc does not reach there.")
		return
	arc_from = null
	var/singleton/cyber_script/protocol/druzhba/S = arc_with
	cyber_log("aimed the [S.name] arc from \the [P].", src, T)
	data_stream_fx(T, S.hand_color, 6)
	S.discharge(P, T)


// ---------------------------------------------------------------------------
// LIMELIGHT
// ---------------------------------------------------------------------------
/obj/item/projectile/beam/cyber_lens
	name = "focused light"
	damage = 14
	armor_penetration = 0

/singleton/cyber_script/protocol/limelight
	schematic_weight = 4
	schematic_power = 40
	name = "LIMELIGHT"
	desc = "Protocol. Needs a hacked camera. You sit behind the lens and it burns where you point: six weak shots, then it goes blind."
	command = "limelight"
	hand = "hand_panopticon"
	usage = "limelight &lt;NID&gt;"
	title = "SMILE"
	hosts = list(/obj/machinery/camera)
	host_name = "a camera"
	hand_color = CYBER_LENS_COLOR
	heat = 30
	source = {"/* LIMELIGHT - protocol, one-shot.
 *   limelight <NID>   hacked camera
 * Runs the focus motor past its stop and the night lamp past its rating.
 * You will be looking through it. Point. Six frames, then the glass is gone.
 */
while (frames--) { focus(cursor); lamp = OVERLOAD; }"}

/singleton/cyber_script/protocol/limelight/denial(obj/O, area/A)
	var/obj/machinery/camera/K = O
	if (!K.can_use())
		return "[name]: the camera is dead."

/singleton/cyber_script/protocol/limelight/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, sit_in_lens), target), 16)

/mob/observer/cyberspace/proc/sit_in_lens(obj/machinery/camera/K)
	if (leaving || !client || QDELETED(K) || !K.can_use())
		return
	lens = K
	lens_shots = CYBER_LENS_SHOTS
	lens_until = world.time + CYBER_LENS_TIME
	linked[K] = max(linked[K], world.time + 150)
	K.visible_message(SPAN_WARNING("\The [K] whirrs, and a red light comes on behind its lens."))
	playsound(K, 'sound/machines/quiet_double_beep.ogg', 40, TRUE)
	start_device_session(K)

/mob/observer/cyberspace/proc/lens_fire(atom/A)
	var/obj/machinery/camera/K = lens
	var/turf/T = get_turf(A)
	if (!T || T.z != K.z || T == get_turf(K) || world.time < lens_ready || !deck)
		return
	if (world.time > lens_until)
		lens_burn()
		return
	if (!deck.can_take(CYBER_LENS_HEAT))
		to_chat(src, SPAN_WARNING("The deck is overheating."))
		return
	deck.add_heat(CYBER_LENS_HEAT)
	lens_ready = world.time + CYBER_LENS_GAP
	K.set_dir(get_dir(K, T))
	var/obj/item/projectile/beam/cyber_lens/P = new (get_turf(K))
	P.firer = src
	P.shot_from = "\the [K]"
	playsound(K, 'sound/weapons/laser3.ogg', 40, TRUE)
	if (lens_shots == CYBER_LENS_SHOTS)
		cyber_log("opened fire through \the [K] (LIMELIGHT).", src, T)
	P.launch(A, pick(BP_CHEST, BP_CHEST, BP_GROIN, BP_HEAD))
	if (--lens_shots <= 0)
		lens_burn()

/// Объектив прогорел: камера слепнет, как от импульса, и чинится сама.
/mob/observer/cyberspace/proc/lens_burn()
	var/obj/machinery/camera/K = lens
	lens = null
	lens_shots = 0
	if (device_target == K)
		stop_device_session()
	if (QDELETED(K))
		return
	cyber_sparks(K, 4)
	if (!K.isEmpProof() && K.set_stat(MACHINE_STAT_EMPED, TRUE))
		K.affected_by_emp_until = world.time + 60 SECONDS
		K.update_icon()
		K.update_coverage()
		START_PROCESSING_MACHINE(K, MACHINERY_PROCESS_SELF)

/mob/observer/cyberspace/stop_device_session(silent = FALSE)
	. = ..()
	if (lens && !device_kind && lens_shots < CYBER_LENS_SHOTS)      // встал из-за объектива -- код догорел
		lens_burn()

/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (lens && device_kind == "camera" && device_target == lens && A && !istype(A, /obj/screen))
		lens_fire(A)
		return
	if (arc_from && client && !leaving && !web_suspended)
		var/list/off = cursor_offset(params2list(params))
		if (off)
			aim_arc(offset_turf(off))
			return
	return ..()

#undef CYBER_ARC_REACH
#undef CYBER_ARC_TIME
#undef CYBER_LENS_SHOTS
#undef CYBER_LENS_GAP
#undef CYBER_LENS_HEAT
#undef CYBER_LENS_TIME
#undef CYBER_LENS_COLOR
