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

/// Каждый такт Life() владельца, пока орган работает.
/singleton/cyber_overclock/proc/tick(obj/item/organ/O, mob/living/carbon/human/H)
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
	desc = "you move 10% faster and pain slows you down half as much"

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
	desc = "every step takes 20% less time, running included; both legs add up"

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


/singleton/cyber_overclock/hand
	name = "Tendon overdrive"
	desc = "your bare hands strike 15% more often; both hands add up"

/singleton/cyber_overclock/hand/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_HAND, BP_R_HAND))

/singleton/cyber_overclock/foot
	name = "Magnetic soles"
	desc = "you never slip; with both feet you land from any height unharmed"

/singleton/cyber_overclock/foot/fits(obj/item/organ/O)
	return isorgan(O) && (O.organ_tag in list(BP_L_FOOT, BP_R_FOOT))

/singleton/cyber_overclock/stomach
	name = "Forced digestion"
	desc = "whatever you swallow works twice as fast"

/singleton/cyber_overclock/stomach/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/stomach)

/singleton/cyber_overclock/cooling
	name = "Open coolant loop"
	desc = "the body heats up half as much"

/singleton/cyber_overclock/cooling/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/cooling_system)

/singleton/cyber_overclock/armor
	name = "Reactive mesh"
	desc = "blows, blades and bullets hurt 20% less"

/singleton/cyber_overclock/armor/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/armor)

/singleton/cyber_overclock/nerves
	name = "Bypassed fuse"
	desc = "numbness lasts twice as long"

/singleton/cyber_overclock/nerves/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/nerve_dampeners)

/singleton/cyber_overclock/hud
	name = "Forged credentials"
	desc = "the display works without the right ID"

/singleton/cyber_overclock/hud/fits(obj/item/organ/internal/augment/active/hud/O)
	return istype(O) && (O.hud_type in list(HUD_MEDICAL, HUD_SECURITY))

/// Живая ткань затягивается, пока выращиватель включён.
/singleton/cyber_overclock/leukocytes
	name = "Runaway culture"
	desc = "while it is on, wounds in living flesh slowly close"

/singleton/cyber_overclock/leukocytes/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/leukocyte_breeder)

/singleton/cyber_overclock/leukocytes/tick(obj/item/organ/internal/augment/active/leukocyte_breeder/O, mob/living/carbon/human/H)
	if (O.active)
		H.heal_organ_damage(0.3, 0.3)

/singleton/cyber_overclock/air
	name = "Oxygen synthesis"
	desc = "the sac refills itself, even in vacuum"

/singleton/cyber_overclock/air/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/internal_air_system)

/singleton/cyber_overclock/air/tick(obj/item/organ/internal/augment/active/internal_air_system/O, mob/living/carbon/human/H)
	var/datum/gas_mixture/air = O.sac ? O.sac.air_contents : null
	if (air && H.species && H.species.breath_type && air.return_pressure() < 1013)
		air.adjust_gas(H.species.breath_type, STD_BREATH_VOLUME * air.volume / (R_IDEAL_GAS_EQUATION * T20C))

/singleton/cyber_overclock/nanites
	name = "Self-replication"
	desc = "the swarm regrows one charge a minute"

/singleton/cyber_overclock/nanites/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/nanounit)

/singleton/cyber_overclock/nanites/tick(obj/item/organ/internal/augment/active/nanounit/O, mob/living/carbon/human/H)
	if (!O.aura || O.charges >= initial(O.charges))
		O.cyber_stock["regrow"] = world.time + 1 MINUTE
	else if (world.time >= O.cyber_stock["regrow"])
		O.cyber_stock["regrow"] = world.time + 1 MINUTE
		O.charges++
		O.refresh_action_button()

/singleton/cyber_overclock/laser
	name = "Overcharged capacitor"
	desc = "the laser recharges twice as fast"

/singleton/cyber_overclock/laser/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/active/clicker/bale_eye)

/singleton/cyber_overclock/laser/enable(obj/item/organ/internal/augment/active/clicker/bale_eye/O)
	O.cyber_stock["time"] = O.recharge_time
	O.recharge_time = round(O.recharge_time * 0.5)

/singleton/cyber_overclock/laser/disable(obj/item/organ/internal/augment/active/clicker/bale_eye/O)
	O.recharge_time = O.cyber_stock["time"]

/singleton/cyber_overclock/battery
	name = "Trickle generator"
	desc = "slowly charges the battery of a synthetic body"

/singleton/cyber_overclock/battery/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/emergency_battery) && O.owner && O.owner.internal_organs_by_name[BP_CELL]

/singleton/cyber_overclock/battery/tick(obj/item/organ/O, mob/living/carbon/human/H)
	var/obj/item/organ/internal/cell/C = H.internal_organs_by_name[BP_CELL]
	if (istype(C) && C.cell)
		C.cell.give(0.4)

/singleton/cyber_overclock/recycler
	name = "Closed cycle"
	desc = "feeds you slowly out of your own waste"

/singleton/cyber_overclock/recycler/fits(obj/item/organ/O)
	return istype(O, /obj/item/organ/internal/augment/recycler_suite)

/singleton/cyber_overclock/recycler/tick(obj/item/organ/O, mob/living/carbon/human/H)
	if (H.nutrition < 350)
		H.adjust_nutrition(0.15)

// Выдвижное оружие: меняется сам предмет, прежние числа лежат в cyber_stock.
/singleton/cyber_overclock/blade
	name = "Resonant edge"
	desc = "the built-in weapon hits 35% harder"

/singleton/cyber_overclock/blade/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/material)

/singleton/cyber_overclock/blade/enable(obj/item/organ/internal/augment/active/item/O)
	O.cyber_stock["item"] = O.item
	O.cyber_stock["force"] = O.item.force
	O.item.force = round(O.item.force * 1.35)

/singleton/cyber_overclock/blade/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/I = O.cyber_stock["item"]
	if (!QDELETED(I))
		I.force = O.cyber_stock["force"]

/singleton/cyber_overclock/powerfist
	name = "Rapid valves"
	desc = "the gauntlet is ready for the next blow much sooner"

/singleton/cyber_overclock/powerfist/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/powerfist)

/singleton/cyber_overclock/powerfist/enable(obj/item/organ/internal/augment/active/item/O)
	O.cyber_stock["item"] = O.item
	O.cyber_stock["cooldown"] = O.item.attack_cooldown
	O.item.attack_cooldown *= 0.5

/singleton/cyber_overclock/powerfist/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/I = O.cyber_stock["item"]
	if (!QDELETED(I))
		I.attack_cooldown = O.cyber_stock["cooldown"]

/singleton/cyber_overclock/shotgun
	name = "Second chamber"
	desc = "the shotgun holds one more shell"

/singleton/cyber_overclock/shotgun/fits(obj/item/organ/internal/augment/active/item/O)
	return istype(O) && istype(O.item, /obj/item/gun/projectile/shotgun/popout)

/singleton/cyber_overclock/shotgun/enable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/gun/projectile/shotgun/popout/G = O.item
	O.cyber_stock["item"] = G
	G.max_shells++

/singleton/cyber_overclock/shotgun/disable(obj/item/organ/internal/augment/active/item/O)
	var/obj/item/gun/projectile/shotgun/popout/G = O.cyber_stock["item"]
	if (!QDELETED(G))
		G.max_shells--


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
	if (oc_count(/singleton/cyber_overclock/heart))
		. -= 0.5 * get_pain_slowdown()

// Скорость ног и сердца нельзя вычитать в movement_delay(): ядро не пускает задержку шага ниже 1,
// а бег и так даёт ровно 1 -- прибавка пропадала. Поэтому множитель стоит после этого порога.
/mob/living/carbon/human/proc/overclock_step()
	if (!cyber_oc_parts || lying || buckled)
		return 1
	. = 0.8 ** oc_count(/singleton/cyber_overclock/leg)
	if (oc_count(/singleton/cyber_overclock/heart))
		. *= 0.9

/datum/movement_handler/mob/delay/proc/overclocked(add_delay)
	var/mob/living/carbon/human/H = mob
	return istype(H) ? max(world.tick_lag, add_delay * H.overclock_step()) : add_delay

/datum/movement_handler/mob/delay/BeginStep(add_delay, is_diagonal)
	return ..(overclocked(add_delay), is_diagonal)

/datum/movement_handler/mob/delay/FinishStep(add_delay, extra_delay)
	return ..(overclocked(add_delay), extra_delay)

/datum/unarmed_attack/get_unarmed_damage(mob/living/carbon/human/user)
	. = ..()
	if (istype(user) && user.cyber_oc_parts && !istype(src, /datum/unarmed_attack/bite))
		. += 3 * user.oc_count(/singleton/cyber_overclock/arm)

/mob/living/carbon/human/setClickCooldown(timeout)
	if (cyber_oc_parts && a_intent == I_HURT && !get_active_hand())
		timeout *= 0.85 ** oc_count(/singleton/cyber_overclock/hand)
	return ..(timeout)

/mob/living/carbon/human/slip(slipped_on, stun_duration = 8)
	if (cyber_oc_parts && oc_count(/singleton/cyber_overclock/foot))
		return FALSE
	return ..()

/mob/living/carbon/human/handle_fall_effect(turf/landing)
	if (cyber_oc_parts && !lying && oc_count(/singleton/cyber_overclock/foot) >= 2)
		visible_message(SPAN_WARNING("\The [src] slams down on both feet, sparks flying, and straightens up."), SPAN_NOTICE("Your feet take the whole impact."))
		playsound(landing, 'sound/effects/bamf.ogg', 50, TRUE)
		cyber_sparks(src, 3)
		return
	return ..()

/obj/item/organ/internal/stomach/metabolize()
	..()
	if (cyber_oc && !cyber_off())
		..()

/obj/item/organ/internal/cooling_system/get_tempgain()
	. = ..()
	if (cyber_oc && !cyber_off() && . > 0)
		. *= 0.5

/obj/item/organ/internal/augment/active/nerve_dampeners/activate()
	var/before = ticks_remaining
	. = ..()
	if (cyber_oc && !before)
		ticks_remaining *= 2

/obj/item/organ/internal/augment/active/hud/allowed(mob/M)
	return cyber_oc ? TRUE : ..()


// ---------------------------------------------------------------------------
// Расплата
// ---------------------------------------------------------------------------
/mob/living/carbon/human/apply_damage(damage = 0, damagetype = DAMAGE_BRUTE, def_zone, damage_flags = FLAGS_OFF, obj/used_weapon, armor_pen, silent = FALSE, obj/item/organ/external/given_organ)
	if (cyber_oc_parts && damage > 0 && (damagetype == DAMAGE_BRUTE || damagetype == DAMAGE_BURN))
		damage *= 1 + min(CYBER_OC_FRAGILE_MAX, CYBER_OC_FRAGILE * length(cyber_oc_parts))
		if (damagetype == DAMAGE_BRUTE && oc_count(/singleton/cyber_overclock/armor))
			damage *= 0.8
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
	for (var/obj/item/organ/O in cyber_oc_parts)
		if (!O.cyber_off() && O.is_usable())
			O.cyber_oc.tick(O, src)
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
