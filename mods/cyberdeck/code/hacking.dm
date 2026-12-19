// Аугментирован ли человек (протезы / роботизированные органы / импланты)
/proc/cyber_is_augmented(mob/living/carbon/human/H)
	if (!istype(H))
		return FALSE
	for (var/obj/item/organ/external/E in H.organs)
		if (BP_IS_ROBOTIC(E))
			return TRUE
	for (var/obj/item/organ/internal/I in H.internal_organs)
		if (BP_IS_ROBOTIC(I))
			return TRUE
	return FALSE


// Хакерская атака на человека с имплантами: урон по импланту/протезу + искры.
/mob/observer/cyberspace/proc/hack_human(mob/living/carbon/human/H)
	if (world.time < next_hack)
		to_chat(src, SPAN_WARNING("Your intrusion routines are still cooling down."))
		return
	if (get_dist(src, H) > CYBER_INTERACT_RANGE)
		to_chat(src, SPAN_WARNING("The target is too far away."))
		return
	var/list/implants = list()
	var/list/prosthetics = list()
	for (var/obj/item/organ/internal/I in H.internal_organs)
		if (BP_IS_ROBOTIC(I))
			implants += I
	for (var/obj/item/organ/external/E in H.organs)
		if (BP_IS_ROBOTIC(E))
			prosthetics += E
	if (!length(implants) && !length(prosthetics))
		to_chat(src, SPAN_WARNING("No hackable hardware detected."))
		return
	if (deck.heat + 12 > deck.max_heat)
		to_chat(src, SPAN_WARNING("The deck is overheating. Wait for it to cool."))
		return
	deck.heat += 12
	next_hack = world.time + CYBER_HACK_COOLDOWN
	var/dmg = round(rand(8, 16) * deck.hack_power)

	var/hit_name
	if (length(implants))
		var/obj/item/organ/internal/I = pick(implants)
		hit_name = I.name
		I.take_internal_damage(dmg)
	else
		var/obj/item/organ/external/E = pick(prosthetics)
		hit_name = E.name
		H.apply_damage(dmg, DAMAGE_BURN, E.organ_tag)

	sparks(5, 0, get_turf(H))
	H.visible_message(
		SPAN_DANGER("[H] jerks as sparks burst from their hardware!"),
		SPAN_DANGER("Searing feedback races through your [hit_name] - you are being hacked!"))
	cyber_sparks_hud_flash()
	to_chat(src, SPAN_NOTICE("Intrusion successful: [H]'s [hit_name] burns out."))
