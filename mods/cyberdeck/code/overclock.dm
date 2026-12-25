// ---------------------------------------------------------------------------
// РАЗГОН. На столе реконфигурации с железа снимают ограничители: каждый орган даёт свой бонус.
// Цена общая и растёт с каждым разогнанным органом:
//   - льда на человеке больше нет, и поставить его нельзя, пока разогнан хоть один орган;
//   - тело хуже держит удары (+CYBER_OC_FRAGILE за орган, до CYBER_OC_FRAGILE_MAX);
//   - голод (у синтетиков -- расход батареи), редкие сбои: дрожь, рябь в глазах, износ органа;
//   - удалённое отключение разогнанного органа длится в полтора раза дольше.
// Новый профиль -- новый подтип /singleton/cyber_overclock.
// ---------------------------------------------------------------------------
#define CYBER_OC_FRAGILE       0.06
#define CYBER_OC_FRAGILE_MAX   0.3

/obj/item/organ
	var/singleton/cyber_overclock/cyber_oc
	/// заводские значения того, что поменял разгон
	var/list/cyber_stock

/mob/living/carbon/human
	/// разогнанные органы; null, если таких нет
	var/list/cyber_oc_parts

/singleton/cyber_overclock
	var/name
	var/desc

/singleton/cyber_overclock/proc/fits(obj/item/organ/O)
	return FALSE

/singleton/cyber_overclock/proc/enable(obj/item/organ/O)
	return

/singleton/cyber_overclock/proc/disable(obj/item/organ/O)
	return

/obj/item/organ/proc/overclock_profile()
	if (!cyber_hackable())
		return null
	for (var/path in subtypesof(/singleton/cyber_overclock))
		var/singleton/cyber_overclock/P = GET_SINGLETON(path)
		if (P.fits(src))
			return P

/obj/item/organ/proc/set_overclock(on)
	if (on)
		var/singleton/cyber_overclock/P = overclock_profile()
		if (!P || cyber_oc || !owner)
			return FALSE
		cyber_oc = P
		cyber_stock = list()
		P.enable(src)
		LAZYADD(owner.cyber_oc_parts, src)
		owner.set_body_ice(null)
		return TRUE
	if (!cyber_oc)
		return FALSE
	cyber_oc.disable(src)
	cyber_oc = null
	cyber_stock = null
	if (owner)
		LAZYREMOVE(owner.cyber_oc_parts, src)
	return TRUE

/// Вынутый или оторванный орган теряет разгон.
/obj/item/organ/internal/removed(mob/living/user, drop_organ = 1, detach = 1)
	set_overclock(FALSE)
	return ..()

/// Сколько органов с этим профилем сейчас работает.
/mob/living/carbon/human/proc/oc_count(path)
	. = 0
	for (var/obj/item/organ/O in cyber_oc_parts)
		if (O.owner == src && O.cyber_oc && O.cyber_oc.type == path && !O.cyber_off() && O.is_usable())
			.++


// ---------------------------------------------------------------------------
// Профили
// ---------------------------------------------------------------------------
/singleton/cyber_overclock/muscles
	name = "Limiter removed"
	desc = "leaps have no cooldown and no wind-up"

/singleton/cyber_overclock/muscles/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/muscle)

/singleton/cyber_overclock/lungs
	name = "Forced exchange"
	desc = "stamina drains twice as slowly and returns twice as fast"

/singleton/cyber_overclock/lungs/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/lungs)

/singleton/cyber_overclock/heart
	name = "High-pressure pump"
	desc = "you move faster and pain slows you down less"

/singleton/cyber_overclock/heart/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/heart)

/singleton/cyber_overclock/eyes
	name = "Open aperture"
	desc = "you see in the dark"

/singleton/cyber_overclock/eyes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/eyes)

/singleton/cyber_overclock/eyes/enable(obj/item/organ/internal/eyes/O)
	O.cyber_stock["range"] = O.darksight_range
	O.darksight_range = max(7, O.darksight_range)

/singleton/cyber_overclock/eyes/disable(obj/item/organ/internal/eyes/O)
	O.darksight_range = O.cyber_stock["range"]

/singleton/cyber_overclock/filter
	name = "Hard filtration"
	desc = "flushes toxins and radiation out of the body"

/singleton/cyber_overclock/filter/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/liver) || istype(O, /obj/item/organ/internal/kidneys)

/singleton/cyber_overclock/cell
	name = "Undervolted servos"
	desc = "the body draws half the power"

/singleton/cyber_overclock/cell/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/cell)

/singleton/cyber_overclock/cell/enable(obj/item/organ/internal/cell/O)
	O.cyber_stock["cost"] = O.servo_cost
	O.servo_cost *= 0.5

/singleton/cyber_overclock/cell/disable(obj/item/organ/internal/cell/O)
	O.servo_cost = O.cyber_stock["cost"]

/singleton/cyber_overclock/leg
	name = "Servo overdrive"
	desc = "you run faster; both legs add up"

/singleton/cyber_overclock/leg/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_LEG, BP_R_LEG))

/singleton/cyber_overclock/arm
	name = "Piston overdrive"
	desc = "your punches hit harder; both arms add up"

/singleton/cyber_overclock/arm/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_ARM, BP_R_ARM))

/singleton/cyber_overclock/deck
	name = "Bypassed thermal guard"
	desc = "the deck takes 40 more heat"

/singleton/cyber_overclock/deck/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/cyberdeck)

/singleton/cyber_overclock/deck/enable(obj/item/organ/internal/augment/active/cyberdeck/O)
	O.max_heat += 40

/singleton/cyber_overclock/deck/disable(obj/item/organ/internal/augment/active/cyberdeck/O)
	O.max_heat -= 40

/singleton/cyber_overclock/sandevistan
	name = "Cooling bypass"
	desc = "the implant recovers much faster"

/singleton/cyber_overclock/sandevistan/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/sandevistan)

/singleton/cyber_overclock/sandevistan/enable(obj/item/organ/internal/augment/active/sandevistan/O)
	O.cyber_stock["mult"] = O.aug_cooldown_multiplier
	O.aug_cooldown_multiplier *= 0.6

/singleton/cyber_overclock/sandevistan/disable(obj/item/organ/internal/augment/active/sandevistan/O)
	O.aug_cooldown_multiplier = O.cyber_stock["mult"]

/singleton/cyber_overclock/booster
	name = "Unfiltered signal"
	desc = "the skill bonus is one level higher"

/singleton/cyber_overclock/booster/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/boost/reflex) || istype(O, /obj/item/organ/internal/augment/boost/shooting)

/singleton/cyber_overclock/booster/enable(obj/item/organ/internal/augment/boost/O)
	O.cyber_stock["buffs"] = O.buffs.Copy()
	var/list/better = list()
	for (var/skill in O.buffs)
		better[skill] = O.buffs[skill] + 1
	rebuff(O, better)

/singleton/cyber_overclock/booster/disable(obj/item/organ/internal/augment/boost/O)
	rebuff(O, O.cyber_stock["buffs"])

/// Снять бонус и выдать заново: штатный recalculate() считает потолок навыка вместе со старым
/// бонусом и урезает новый.
/singleton/cyber_overclock/booster/proc/rebuff(obj/item/organ/internal/augment/boost/O, list/buffs)
	if (O.owner)
		O.onRemove()
	O.active = FALSE
	O.buffs = buffs
	if (O.owner)
		O.onInstall()


// ---------------------------------------------------------------------------
// Бонусы, которым нужен человек целиком
// ---------------------------------------------------------------------------
/singleton/maneuver/leap/perform(mob/living/user, atom/target, strength, reflexively = FALSE)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || !H.cyber_oc_parts || !H.oc_count(/singleton/cyber_overclock/muscles))
		return ..()
	// приготовление к прыжку живёт в общем синглтоне: убрать его только на время проверки нельзя
	// (внутри do_after могли бы оказаться чужие прыжки), поэтому прыгаем как по рефлексу
	if (H.throwing)
		return FALSE            // уже в воздухе
	H.last_special = 0
	. = ..(user, target, reflexively ? strength : strength / reflexive_modifier, TRUE)
	H.last_special = 0

/mob/living/carbon/human/adjust_stamina(amt)
	if (cyber_oc_parts && oc_count(/singleton/cyber_overclock/lungs))
		amt *= amt < 0 ? 0.5 : 2
	return ..(amt)

/mob/living/carbon/human/movement_delay(singleton/move_intent/using_intent = move_intent)
	. = ..()
	if (!cyber_oc_parts)
		return
	. -= 0.25 * oc_count(/singleton/cyber_overclock/leg)
	if (oc_count(/singleton/cyber_overclock/heart))
		. -= 0.25 + 0.5 * get_pain_slowdown()

/datum/unarmed_attack/get_unarmed_damage(mob/living/carbon/human/user)
	. = ..()
	if (istype(user) && user.cyber_oc_parts && !istype(src, /datum/unarmed_attack/bite))
		. += 3 * user.oc_count(/singleton/cyber_overclock/arm)


// ---------------------------------------------------------------------------
// Расплата
// ---------------------------------------------------------------------------
/mob/living/carbon/human/apply_damage(damage = 0, damagetype = DAMAGE_BRUTE, def_zone, damage_flags = FLAGS_OFF, obj/used_weapon, armor_pen, silent = FALSE, obj/item/organ/external/given_organ)
	if (cyber_oc_parts && damage > 0 && (damagetype == DAMAGE_BRUTE || damagetype == DAMAGE_BURN))
		damage *= 1 + min(CYBER_OC_FRAGILE_MAX, CYBER_OC_FRAGILE * length(cyber_oc_parts))
	return ..(damage, damagetype, def_zone, damage_flags, used_weapon, armor_pen, silent, given_organ)

/mob/living/carbon/human/Life()
	. = ..()
	if (cyber_oc_parts && !QDELETED(src) && stat != DEAD)
		overclock_strain()

/mob/living/carbon/human/proc/overclock_strain()
	for (var/obj/item/organ/O in cyber_oc_parts.Copy())
		if (QDELETED(O) || O.owner != src)
			LAZYREMOVE(cyber_oc_parts, O)
			if (!QDELETED(O))
				O.set_overclock(FALSE)
	var/load = length(cyber_oc_parts)
	if (!load)
		return
	var/filters = oc_count(/singleton/cyber_overclock/filter)
	if (filters)
		adjustToxLoss(-0.4 * filters)
		if (radiation > 0)
			radiation = max(0, radiation - filters)
	if (isSynthetic())
		var/obj/item/organ/internal/cell/C = internal_organs_by_name[BP_CELL]
		if (istype(C))
			C.use(0.1 * load)
	else
		adjust_nutrition(-0.05 * load)
	if (!prob(load))
		return
	var/obj/item/organ/victim = pick(cyber_oc_parts)
	to_chat(src, SPAN_WARNING("Your overclocked [victim.name] stutters, and for a moment so do you."))
	make_jittery(20)
	eye_blurry = max(eye_blurry, 4)
	if (isorgan(victim))
		var/obj/item/organ/external/E = victim
		E.take_external_damage(0, 2)
	else
		victim.take_general_damage(1.5)

#undef CYBER_OC_FRAGILE
#undef CYBER_OC_FRAGILE_MAX
