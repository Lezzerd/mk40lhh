// ---------------------------------------------------------------------------
// НАСТРОЙКА ОТ ИИ. Когда столом реконфигурации управляет ИИ, у каждого импланта появляется вторая строка --
// своя, не та, что у разгона (overclock.dm). Человек так не умеет: это не снятый ограничитель, а тысячи
// мелких поправок под одно конкретное тело. Чудес тут нет, только очень точно подогнанный протез.
//
// Как: стол уже взломан ИИ, GIFT -> TUNE открывает ему то же окно, что видит специалист с датаджеком.
// Льду и разгону настройка не мешает, цены у неё для человека нет, но на одного -- не больше
// CYBER_TUNE_MAX. Сбросить может кто угодно за столом; вынутый орган теряет её сам.
//
//   нога       ноша и броня почти не тормозят (одна нога -- наполовину);
//   рука       оружие в этой руке не уводит, и вторая рука ему не нужна;
//   глаза      вспышки и сварка не слепят;
//   сердце     кровь из ран уходит втрое медленнее;
//   лёгкие     одного вдоха хватает на пять минут;
//   печень     передозировки не бывает;
//   почки      верб Flush Blood: вымыть из крови всё постороннее;
//   мышцы      сбитый с ног встаёт вдвое быстрее;
//   кибердека  скрипты перезаряжаются быстрее на треть;
//   остальное  имплант не берёт ЭМИ, и из Сети его не выключить.
// Новая настройка: подтип /singleton/cyber_tuning.
// ---------------------------------------------------------------------------
#define CYBER_TUNE_MAX       3
#define CYBER_TUNE_TIME      (8 SECONDS)
#define CYBER_TUNE_HEAT      60
#define CYBER_TUNE_BLOOD     0.66             // какая доля потерянной крови остаётся в теле
#define CYBER_TUNE_BREATH    (5 MINUTES)
#define CYBER_FLUSH_WAIT     (5 MINUTES)

/obj/item/organ
	var/singleton/cyber_tuning/cyber_tune

/mob/living/carbon/human
	/// настроенные органы; null, если таких нет
	var/list/cyber_tuned
	var/cyber_flush_until = 0
	/// идёт ЭМИ: защищённые импланты в нём не участвуют
	var/cyber_in_emp = FALSE

/singleton/cyber_tuning
	var/name
	var/desc
	/// проверяется последней: подходит всему, что осталось
	var/fallback = FALSE

/singleton/cyber_tuning/proc/fits(obj/item/organ/O)
	return FALSE

/singleton/cyber_tuning/proc/enable(obj/item/organ/O, mob/living/carbon/human/H)
	return

/singleton/cyber_tuning/proc/disable(obj/item/organ/O, mob/living/carbon/human/H)
	return

/obj/item/organ/proc/tuning_profile()
	if (!cyber_hackable())
		return null
	var/singleton/cyber_tuning/rest
	for (var/path in subtypesof(/singleton/cyber_tuning))
		var/singleton/cyber_tuning/T = GET_SINGLETON(path)
		if (!T.fits(src))
			continue
		if (!T.fallback)
			return T
		rest = T
	return rest

/// Настроить (T) или вернуть как было (null).
/obj/item/organ/proc/set_tuning(singleton/cyber_tuning/T)
	if (cyber_tune == T || (T && !owner))
		return FALSE
	var/mob/living/carbon/human/H = owner
	if (cyber_tune)
		if (H)
			LAZYREMOVE(H.cyber_tuned, src)
		cyber_tune.disable(src, H)
		cyber_tune = null
	if (T)
		cyber_tune = T
		LAZYADD(H.cyber_tuned, src)
		T.enable(src, H)
	return TRUE

/// Настроен ли орган именно так и работает ли он сейчас.
/obj/item/organ/proc/tuning_works(path)
	return cyber_tune && cyber_tune.type == path && !cyber_off() && is_usable()

/obj/item/organ/internal/removed()
	set_tuning(null)
	return ..()

/obj/item/organ/external/removed()
	set_tuning(null)
	return ..()

/obj/item/organ/Destroy()
	set_tuning(null)
	return ..()

/// Сколько органов с такой настройкой сейчас работает.
/mob/living/carbon/human/proc/tuned_count(path)
	. = 0
	for (var/obj/item/organ/O in cyber_tuned)
		if (O.owner == src && O.tuning_works(path))
			.++


// ---------------------------------------------------------------------------
// Настройки
// ---------------------------------------------------------------------------
/singleton/cyber_tuning/leg
	name = "Load compensation"
	desc = "what you wear and carry barely slows you down; one leg does half of it"

/singleton/cyber_tuning/leg/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_LEG, BP_R_LEG))

/singleton/cyber_tuning/arm
	name = "Recoil compensation"
	desc = "a gun in this hand does not kick and does not need the other hand"

/singleton/cyber_tuning/arm/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_ARM, BP_R_ARM))

/singleton/cyber_tuning/eyes
	name = "Adaptive shutter"
	desc = "flashes and welding arcs do not blind you"

/singleton/cyber_tuning/eyes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/eyes)

/singleton/cyber_tuning/heart
	name = "Pressure routing"
	desc = "your wounds bleed three times slower"

/singleton/cyber_tuning/heart/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/heart)

/singleton/cyber_tuning/lungs
	name = "Full extraction"
	desc = "one breath lasts five minutes"

/singleton/cyber_tuning/lungs/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/lungs)

/singleton/cyber_tuning/liver
	name = "Dose control"
	desc = "no medicine or drug can overdose you"

/singleton/cyber_tuning/liver/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/liver)

/singleton/cyber_tuning/kidneys
	name = "Manual dialysis"
	desc = "you can flush everything foreign out of your blood, once in five minutes"

/singleton/cyber_tuning/kidneys/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/kidneys)

/singleton/cyber_tuning/kidneys/enable(obj/item/organ/O, mob/living/carbon/human/H)
	H.verbs |= /mob/living/carbon/human/proc/cyber_flush_blood

/singleton/cyber_tuning/kidneys/disable(obj/item/organ/O, mob/living/carbon/human/H)
	if (H)
		H.verbs -= /mob/living/carbon/human/proc/cyber_flush_blood

/singleton/cyber_tuning/muscles
	name = "Balance reflex"
	desc = "knocked down, you are back on your feet twice as fast"

/singleton/cyber_tuning/muscles/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/muscle)

/singleton/cyber_tuning/deck
	name = "Rewritten scheduler"
	desc = "scripts recompile a third faster"

/singleton/cyber_tuning/deck/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/cyberdeck)

/singleton/cyber_tuning/shield
	name = "Signal discipline"
	desc = "EMP does not touch it, and nobody can switch it off from the Web"
	fallback = TRUE

/singleton/cyber_tuning/shield/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal)


// ---------------------------------------------------------------------------
// Как они работают
// ---------------------------------------------------------------------------
/mob/living/carbon/human/movement_delay(singleton/move_intent/using_intent = move_intent)
	. = ..()
	if (!cyber_tuned || buckled)
		return
	var/legs = tuned_count(/singleton/cyber_tuning/leg)
	if (legs)
		. -= cyber_gear_slowdown() * min(1, legs * 0.5) * 0.9

/// Сколько прибавила ноша: та же формула, что в movement_delay() ядра.
/mob/living/carbon/human/proc/cyber_gear_slowdown()
	. = 0
	var/size_mod = size_strength_mod()
	for (var/slot = slot_first to slot_last)
		var/obj/item/I = get_equipped_item(slot)
		if (!istype(I))
			continue
		var/slow = I.slowdown_general + I.slowdown_per_slot[slot] + I.slowdown_accessory
		if (slow > 0)
			. += (size_mod + 1 > 0) ? slow / (size_mod + 1) : max(0, slow - size_mod)

/// Держит ли предмет настроенная рука.
/obj/item/proc/cyber_tuned_grip(mob/living/carbon/human/H)
	if (!istype(H) || !H.cyber_tuned)
		return FALSE
	var/obj/item/organ/external/arm = H.get_organ(H.l_hand == src ? BP_L_ARM : (H.r_hand == src ? BP_R_ARM : null))
	return arm && arm.tuning_works(/singleton/cyber_tuning/arm)

/obj/item/gun/is_held_twohanded(mob/living/M)
	return cyber_tuned_grip(M) || ..()

/obj/item/gun/ce_get_recoil_strength(mob/user)
	return cyber_tuned_grip(user) ? 0 : ..()

/mob/living/carbon/human/eyecheck()
	if (cyber_tuned && tuned_count(/singleton/cyber_tuning/eyes))
		return FLASH_PROTECTION_MAJOR
	return ..()

/obj/item/organ/internal/heart/handle_blood()
	var/mob/living/carbon/human/H = owner
	if (!H || !H.vessel || !tuning_works(/singleton/cyber_tuning/heart))
		return ..()
	var/before = H.vessel.get_reagent_amount(/datum/reagent/blood)
	. = ..()
	if (QDELETED(H) || !H.vessel)
		return
	var/lost = before - H.vessel.get_reagent_amount(/datum/reagent/blood)
	if (lost > 0)
		H.vessel.add_reagent(/datum/reagent/blood, lost * CYBER_TUNE_BLOOD, H.get_blood_data())

/obj/item/organ/internal/lungs/handle_failed_breath()
	if (owner && world.time < last_successful_breath + CYBER_TUNE_BREATH && tuning_works(/singleton/cyber_tuning/lungs))
		owner.oxygen_alert = max(owner.oxygen_alert, 1)
		last_int_pressure = 0
		return
	return ..()

/// Порог передозировки на этот такт убран у каждого вещества в теле.
/mob/living/carbon/human/handle_metabolites()
	if (!cyber_tuned || !metabolized || !tuned_count(/singleton/cyber_tuning/liver))
		return ..()
	var/list/limits = list()
	for (var/datum/reagent/R in metabolized.reagent_list)
		limits[R] = R.overdose
		R.overdose = 0
	. = ..()
	for (var/datum/reagent/R in limits)
		if (!QDELETED(R))
			R.overdose = limits[R]

/mob/living/carbon/human/proc/cyber_flush_blood()
	set name = "Flush Blood"
	set category = "IC"
	set desc = "Let your kidneys wash everything foreign out of your blood."
	if (stat == DEAD)
		return
	if (!tuned_count(/singleton/cyber_tuning/kidneys))
		to_chat(src, SPAN_WARNING("Your kidneys do not answer."))
		return
	if (cyber_flush_until > world.time)
		to_chat(src, SPAN_WARNING("The filters are still clogged for [cyber_clock(cyber_flush_until - world.time)]."))
		return
	cyber_flush_until = world.time + CYBER_FLUSH_WAIT
	bloodstr?.clear_reagents()
	metabolized?.clear_reagents()
	adjust_nutrition(-40)
	to_chat(src, SPAN_NOTICE("A dull ache rolls through your back. Your blood is clean, the good things included."))

/mob/living/carbon/human/Weaken(amount)
	if (cyber_tuned && amount > 1 && tuned_count(/singleton/cyber_tuning/muscles))
		amount = ceil(amount * 0.5)
	return ..(amount)

/obj/item/organ/proc/cyber_shielded()
	return cyber_tune && cyber_tune.type == /singleton/cyber_tuning/shield

/mob/living/carbon/human/emp_act(severity)
	cyber_in_emp = length(cyber_tuned) > 0
	. = ..()
	cyber_in_emp = FALSE

/mob/living/carbon/human/get_contents(obj/item/storage/Storage = null)
	. = ..()
	if (cyber_in_emp && !Storage)
		for (var/obj/item/organ/O in cyber_tuned)
			if (O.cyber_shielded())
				. -= O


// ---------------------------------------------------------------------------
// ИИ за столом
// ---------------------------------------------------------------------------
/// Аватар ИИ, если это он и стол уже его.
/obj/machinery/optable/cyber_reconfig/proc/remote_ai(mob/user)
	var/mob/observer/cyberspace/ai/A = user
	return (istype(A) && !A.leaving && A.can_reach(src)) ? A : null

/// Ждать, пока ИИ работает: рук у него нет, но и отвлечь его нельзя.
/obj/machinery/optable/cyber_reconfig/proc/remote_work(mob/observer/cyberspace/ai/A, mob/living/carbon/human/P, time)
	for (var/i = 1 to ceil(time / 10))
		if (QDELETED(src) || inoperable() || !remote_ai(A) || patient() != P)
			return FALSE
		A.data_stream_fx(get_turf(src), "#ff3048", 4)
		sleep(1 SECOND)
	return !QDELETED(src) && !inoperable() && remote_ai(A) && patient() == P

/obj/machinery/optable/cyber_reconfig/proc/service_tuning(mob/user, mob/living/carbon/human/P, obj/item/organ/O, on)
	var/mob/observer/cyberspace/ai/A = remote_ai(user)
	var/singleton/cyber_tuning/T = on ? O.tuning_profile() : null
	if (on)
		if (!A || !A.deck || !T || O.cyber_tune)
			return
		if (length(P.cyber_tuned) >= CYBER_TUNE_MAX)
			A.console_error("TUNE: one body will not remember more than [CYBER_TUNE_MAX].")
			return
		if (A.deck.heat + CYBER_TUNE_HEAT > A.deck.max_heat)
			A.console_error("TUNE: the lattice is overheating. Wait for it to cool.")
			return
		visible_message(SPAN_WARNING("\The [src] starts to work on its own, too fast to follow."))
	if (!work(user, P, CYBER_TUNE_TIME) || QDELETED(O) || O.owner != P)
		return
	if (on && (O.cyber_tune || length(P.cyber_tuned) >= CYBER_TUNE_MAX || !A.deck))
		return
	if (!O.set_tuning(T))
		return
	if (on)
		A.deck.heat = min(A.deck.max_heat - 1, A.deck.heat + CYBER_TUNE_HEAT)
		cyber_sparks(src, 2)
		to_chat(P, SPAN_NOTICE("Your [O.name] stops, thinks, and starts again as if it had always been yours. <b>[T.name]</b>: [T.desc]."))
		cyber_log("(AI) tuned [O.name] of [key_name(P)]: [T.name].", A, src)
	else
		to_chat(P, SPAN_NOTICE("Your [O.name] forgets what it was taught."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)

/singleton/cyber_gift/tune
	name = "TUNE"
	petal = "petal_organ"
	heat = 0

/singleton/cyber_gift/tune/fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/optable/cyber_reconfig) && istype(user, /mob/observer/cyberspace/ai)

/singleton/cyber_gift/tune/give(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/optable/cyber_reconfig/T = A
	if (T.remote_ai(user))
		T.ui_interact(user)
	return FALSE                       // платят за настройку, а не за окно

#undef CYBER_TUNE_MAX
#undef CYBER_TUNE_TIME
#undef CYBER_TUNE_HEAT
#undef CYBER_TUNE_BLOOD
#undef CYBER_TUNE_BREATH
#undef CYBER_FLUSH_WAIT
