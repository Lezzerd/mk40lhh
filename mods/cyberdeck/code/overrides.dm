// ---------------------------------------------------------------------------
// ОВЕРРАЙДЫ. Разгон снимает ограничители с железа, оверрайд переписывает самого человека. Написать его
// может только ИИ: подарок OVERRIDE столу нейрореконфигурации, в котором стоит диск. Обычную дискету со
// льдом он при этом стирает и превращает в одноразовый диск; диск точной настройки остаётся собой и просто
// несёт оверрайд до первого применения.
// Дальше -- работа специалиста у стола: пациент, датаджек, кнопка Apply.
//
//   BLINK       прыжок на пять тайлов вперёд, сквозь стены и двери;
//   DEAD MAN    вставшее сердце запускается само, раз в пять минут;
//   VACUUM      не нужны ни воздух, ни давление, ни тепло;
//   NOBODY      турели, боты и камеры человека не видят. Глаза ИИ -- тоже;
//   MASTER KEY  любой шлюз открывается перед ним;
//   GLASS       десять секунд видит сквозь стены, раз в минуту.
//
// Держится на железе в теле: нет ни одной работающей части -- нет и оверрайдов. Больше
// CYBER_OVERRIDE_MAX за раз не помещается, лёд на такое тело не ложится, ЭМИ глушит их на полминуты.
// Снять можно на том же столе без всякого диска. Новый оверрайд: подтип /singleton/cyber_override.
// ---------------------------------------------------------------------------
#define CYBER_OVERRIDE_COLOR  "#ff3048"
#define CYBER_OVERRIDE_MAX    2
#define CYBER_OVERRIDE_TIME   (12 SECONDS)
#define CYBER_OVERRIDE_EMP    (30 SECONDS)
#define CYBER_BLINK_RANGE     5
#define CYBER_BLINK_REST      (15 SECONDS)
#define CYBER_DEADMAN_REST    (5 MINUTES)
#define CYBER_GLASS_TIME      (10 SECONDS)
#define CYBER_GLASS_REST      (60 SECONDS)

/singleton/cyber_override
	var/name
	var/desc
	/// глагол, который появляется у человека
	var/act

/singleton/cyber_override/proc/tick(mob/living/carbon/human/H)
	return

/singleton/cyber_override/blink
	name = "BLINK"
	desc = "steps five metres forward through whatever is in the way"
	act = /mob/living/carbon/human/proc/cyber_blink

/singleton/cyber_override/deadman
	name = "DEAD MAN"
	desc = "a heart that stops starts itself again, once in five minutes"

/singleton/cyber_override/vacuum
	name = "VACUUM"
	desc = "the body needs no air, no pressure and no warmth"

/singleton/cyber_override/nobody
	name = "NOBODY"
	desc = "turrets, bots and cameras look straight through the patient"

/singleton/cyber_override/masterkey
	name = "MASTER KEY"
	desc = "every airlock that is not bolted opens"

/singleton/cyber_override/glass
	name = "GLASS"
	desc = "ten seconds of sight through solid walls, once a minute"
	act = /mob/living/carbon/human/proc/cyber_glass


// ---------------------------------------------------------------------------
// Человек
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// записанные оверрайды; null, если их нет
	var/list/cyber_overrides
	var/cyber_override_mute = 0
	var/cyber_blink_at = 0
	var/cyber_deadman_at = 0
	var/cyber_glass_at = 0
	var/cyber_glass_until = 0

/mob/living/carbon/human/proc/cyber_overridden(path)
	if (!cyber_overrides || cyber_override_mute > world.time || !(GET_SINGLETON(path) in cyber_overrides))
		return FALSE
	for (var/obj/item/organ/O in cyber_hardware())
		if (!O.cyber_off())
			return TRUE
	return FALSE

/mob/living/carbon/human/proc/cyber_write_override(singleton/cyber_override/S)
	if ((S in cyber_overrides) || length(cyber_overrides) >= CYBER_OVERRIDE_MAX)
		return FALSE
	LAZYADD(cyber_overrides, S)
	set_body_ice(null)
	if (S.act)
		verbs |= S.act
	return TRUE

/mob/living/carbon/human/proc/cyber_wipe_override(singleton/cyber_override/S)
	if (!(S in cyber_overrides))
		return FALSE
	LAZYREMOVE(cyber_overrides, S)
	if (S.act)
		verbs -= S.act
	return TRUE

/// Невидим ли он для машин.
/proc/cyber_unseen(mob/living/carbon/human/H)
	return istype(H) && H.cyber_overrides && H.cyber_overridden(/singleton/cyber_override/nobody)

/mob/living/carbon/human/Life()
	. = ..()
	if (cyber_overrides && !QDELETED(src) && stat != DEAD)
		for (var/singleton/cyber_override/S in cyber_overrides)
			if (cyber_overridden(S.type))
				S.tick(src)

/mob/living/carbon/human/emp_act(severity)
	. = ..()
	if (cyber_overrides)
		cyber_override_mute = world.time + CYBER_OVERRIDE_EMP
		to_chat(src, SPAN_DANGER("For a while you are only yourself."))

/singleton/cyber_override/deadman/tick(mob/living/carbon/human/H)
	if (world.time < H.cyber_deadman_at || !H.is_asystole() || H.isSynthetic())
		return
	H.cyber_deadman_at = world.time + CYBER_DEADMAN_REST
	H.adjustOxyLoss(-60)
	if (H.resuscitate())
		cyber_sparks(H, 3)
		to_chat(H, SPAN_DANGER("Something that is not your heart tells your heart to go on."))

/singleton/cyber_override/vacuum/tick(mob/living/carbon/human/H)
	if (H.species?.body_temperature)
		H.bodytemperature = H.species.body_temperature

/mob/living/carbon/human/need_breathe()
	if (cyber_overrides && cyber_overridden(/singleton/cyber_override/vacuum))
		return FALSE
	return ..()

/mob/living/carbon/human/calculate_affecting_pressure(pressure)
	if (cyber_overrides && cyber_overridden(/singleton/cyber_override/vacuum))
		return ONE_ATMOSPHERE
	return ..()

/obj/machinery/porta_turret/assess_living(mob/living/L)
	if (cyber_unseen(L))
		return 0                               // TURRET_NOT_TARGET
	return ..()

/mob/living/bot/confirmTarget(atom/A)
	if (cyber_unseen(A))
		return 0
	return ..()

/mob/living/carbon/human/tracking_status()
	if (cyber_unseen(src))
		return 2                               // TRACKING_TERMINATE: определён только в tracking.dm
	return ..()

/obj/machinery/door/airlock/allowed(mob/M)
	. = ..()
	if (. || locked)
		return
	var/mob/living/carbon/human/H = M
	if (istype(H) && H.cyber_overrides && H.cyber_overridden(/singleton/cyber_override/masterkey))
		return TRUE

/mob/living/carbon/human/proc/cyber_blink()
	set name = "Blink"
	set category = "Web"
	set desc = "Be five metres further. Whatever is in between does not count."
	if (incapacitated() || buckled || !isturf(loc) || !cyber_overridden(/singleton/cyber_override/blink))
		return
	if (world.time < cyber_blink_at)
		to_chat(src, SPAN_WARNING("Not yet: [cyber_clock(cyber_blink_at - world.time)]."))
		return
	var/turf/goal
	var/turf/N = loc
	for (var/i = 1 to CYBER_BLINK_RANGE)
		N = get_step(N, dir)
		if (!N)
			break
		var/free = !N.density
		for (var/obj/O in N)
			if (O.density)
				free = FALSE
		if (free)
			goal = N
	if (!goal)
		to_chat(src, SPAN_WARNING("There is nowhere to be."))
		return
	cyber_blink_at = world.time + CYBER_BLINK_REST
	for (var/obj/item/grab/G in grabbed_by)
		qdel(G)
	visible_message(SPAN_WARNING("[src] is not there any more."))
	cyber_sparks(src, 3)
	playsound(loc, 'sound/effects/phasein.ogg', 45, TRUE)
	forceMove(goal)
	cyber_sparks(src, 3)
	playsound(goal, 'sound/effects/phasein.ogg', 45, TRUE)
	adjustHalLoss(8)
	adjust_nutrition(-15)

/mob/living/carbon/human/proc/cyber_glass()
	set name = "Glass"
	set category = "Web"
	set desc = "For ten seconds the walls are not there."
	if (stat || !cyber_overridden(/singleton/cyber_override/glass))
		return
	if (world.time < cyber_glass_at)
		to_chat(src, SPAN_WARNING("Not yet: [cyber_clock(cyber_glass_at - world.time)]."))
		return
	cyber_glass_at = world.time + CYBER_GLASS_REST
	cyber_glass_until = world.time + CYBER_GLASS_TIME
	update_living_sight()
	sound_to(src, sound('sound/machines/triple_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(cyber_glass_end)), CYBER_GLASS_TIME + 1)

/mob/living/carbon/human/proc/cyber_glass_end()
	update_living_sight()
	eye_blurry = max(eye_blurry, 4)

/mob/living/carbon/human/update_living_sight()
	..()
	if (cyber_glass_until > world.time)
		set_sight(sight | SEE_TURFS | SEE_MOBS | SEE_OBJS)


// ---------------------------------------------------------------------------
// Диск и стол
// ---------------------------------------------------------------------------
/obj/item/cyber_tuning_disk
	/// снимает ли ограничители; одноразовый диск от ИИ -- нет
	var/service = TRUE
	/// путь записанного оверрайда
	var/overwrite

/obj/item/cyber_tuning_disk/written
	name = "overwritten disk"
	desc = "It used to hold something harmless. The label has gone black, and it is warm. It fits the service slot of a neural reconfiguration table."
	color = CYBER_OVERRIDE_COLOR
	service = FALSE

/obj/item/cyber_tuning_disk/examine(mob/user, distance)
	. = ..()
	if (distance <= 1 && overwrite)
		var/singleton/cyber_override/S = GET_SINGLETON(overwrite)
		to_chat(user, SPAN_WARNING("Something has been written on it: <b>[S.name]</b>. Once."))

/singleton/cyber_gift/override
	name = "OVERRIDE"
	petal = "petal_chip"
	heat = 120

/singleton/cyber_gift/override/fits(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/optable/cyber_reconfig/T = A
	return istype(T) && (T.tuner ? !T.tuner.overwrite : length(T.disks) > 0)

/singleton/cyber_gift/override/give(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/optable/cyber_reconfig/T = A
	var/list/names = list()
	for (var/singleton/cyber_override/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_override))
		if (S.name)
			names["[S.name]: [S.desc]"] = S
	var/picked = input(user, "What goes on the disk?", "OVERRIDE") as null|anything in names
	if (!picked || QDELETED(user) || user.gift_denied(src, A))
		return FALSE
	var/singleton/cyber_override/S = names[picked]
	if (!T.tuner)
		var/obj/item/cyber_ice_disk/D = T.disks[length(T.disks)]
		T.disks -= D
		qdel(D)
		T.tuner = new /obj/item/cyber_tuning_disk/written(T)
	T.tuner.overwrite = S.type
	T.visible_message(SPAN_WARNING("One of the disks in \the [T] spins up by itself and glows red."))
	playsound(T, 'sound/machines/twobeep.ogg', 40, TRUE)
	SSnano.update_uis(T)
	return TRUE

/obj/machinery/optable/cyber_reconfig/proc/apply_override(mob/living/user, mob/living/carbon/human/P)
	var/singleton/cyber_override/S = tuner?.overwrite ? GET_SINGLETON(tuner.overwrite) : null
	if (!S)
		return
	if (!length(patient_parts(P)))
		to_chat(user, SPAN_WARNING("There is no hardware in the patient for it to live in."))
		return
	if ((S in P.cyber_overrides) || length(P.cyber_overrides) >= CYBER_OVERRIDE_MAX)
		to_chat(user, SPAN_WARNING("There is no room for it in there."))
		return
	to_chat(P, SPAN_DANGER("Something starts to rewrite you from the inside."))
	if (!work(user, P, CYBER_OVERRIDE_TIME) || !tuner || tuner.overwrite != S.type || !P.cyber_write_override(S))
		return
	cyber_sparks(src, 4)
	tuner.overwrite = null
	if (!tuner.service)
		QDEL_NULL(tuner)
		visible_message(SPAN_NOTICE("The disk in \the [src] burns out with a small, final click."))
	to_chat(P, "<span style='color: [CYBER_OVERRIDE_COLOR]; font-size: 120%;'><b>[S.name]</b></span>: [S.desc].[S.act ? " Look in the Web tab." : ""]")
	admin_attack_log(user, P, "Wrote override [S.name]", "Had override [S.name] written", "wrote the override [S.name] into")
	SSnano.update_uis(src)

/obj/machinery/optable/cyber_reconfig/proc/strip_override(mob/living/user, mob/living/carbon/human/P, singleton/cyber_override/S)
	if (!work(user, P, CYBER_OVERRIDE_TIME / 2) || !P.cyber_wipe_override(S))
		return
	to_chat(P, SPAN_NOTICE("[S.name] is gone. You are only yourself again."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)

/obj/machinery/optable/cyber_reconfig/OnTopic(mob/user, list/href_list)
	var/act = href_list["act"]
	if (act != "override" && act != "strip")
		return ..()
	var/mob/living/carbon/human/P = patient()
	if (busy || !jack_of(user) || inoperable() || !P)
		return TOPIC_REFRESH
	if (act == "override")
		invoke_async(src, PROC_REF(apply_override), user, P)
	else
		for (var/singleton/cyber_override/S in P.cyber_overrides)
			if ("[S.type]" == href_list["id"])
				invoke_async(src, PROC_REF(strip_override), user, P, S)
				break
	return TOPIC_REFRESH

#undef CYBER_OVERRIDE_COLOR
#undef CYBER_OVERRIDE_MAX
#undef CYBER_OVERRIDE_TIME
#undef CYBER_OVERRIDE_EMP
#undef CYBER_BLINK_RANGE
#undef CYBER_BLINK_REST
#undef CYBER_DEADMAN_REST
#undef CYBER_GLASS_TIME
#undef CYBER_GLASS_REST
