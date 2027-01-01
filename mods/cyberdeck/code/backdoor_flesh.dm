// ---------------------------------------------------------------------------
// БЭКДОР В ПРОТЕЗЕ. Когда лёд человека сломан, у каждого его импланта есть лепесток backdoor (дека должна держать
// скрипт BACKDOOR). Устройство-бэкдор открывает меню; этот проще и злее: выключает железо на тот же
// срок, что и shutdown в Сети, -- рука роняет оружие, нога подгибается, глаза гаснут.
//
// Когда он сработает, решают при закладке:
//   by hand      Trigger Backdoor в реальном мире, в девяти тайлах;
//   gun drawn    сам: в руках огнестрел и намерение -- вред;
//   badly hurt   сам: здоровья меньше половины;
//   coming back  сам: человек вышел из отсека, где его взломали, и вернулся.
// Хватает его на CYBER_FLESH_CHARGES срабатывания, между ними CYBER_FLESH_REST. Бэкдор живёт в самом протезе: пересадили
// руку -- пересадили и его.
//
// НАЙТИ. Человек чувствует только сами сбои. Стол реконфигурации показывает чужой код в железе и
// вырезает его; при этом выходит на свет подпись деки (та же, что на шрамах TAPEWORM). Ещё его стирают
// антивирус и SCRUB.
//
// ПЕРЕДАТЬ. Любой бэкдор можно выписать из deckware на дискету ключом .KEY. Кто установит ключ в свою деку, тому
// бэкдор и служит; у прежнего хозяина он пропадает.
// ---------------------------------------------------------------------------
#define CYBER_FLESH_CHARGES  3
#define CYBER_FLESH_REST     (45 SECONDS)
#define CYBER_FLESH_TICK     (1 SECOND)
#define CYBER_FLESH_COLOR    "#e6bc46"

/obj/item/organ
	/// чужой код в этом железе
	var/datum/cyber_backdoor/flesh/cyber_foreign

/obj/item/organ/Destroy()
	QDEL_NULL(cyber_foreign)
	return ..()

/mob/living/carbon/human/proc/cyber_foreign_code(obj/item/organ/O)
	return O.owner == src ? O.cyber_foreign : null

/datum/cyber_backdoor/flesh
	/// "by hand" / "gun drawn" / "badly hurt" / "coming back"
	var/mode = "by hand"
	var/charges = CYBER_FLESH_CHARGES
	var/ready_at = 0
	/// отсек, в котором человека взломали
	var/area/room
	var/was_out = FALSE

/datum/cyber_backdoor/flesh/Destroy()
	var/obj/item/organ/O = target
	if (istype(O) && O.cyber_foreign == src)
		O.cyber_foreign = null
	room = null
	return ..()

/datum/cyber_backdoor/flesh/label()
	var/obj/item/organ/O = target
	return O.owner ? "[O.cyber_place()] of [O.owner.name]" : O.name

/datum/cyber_backdoor/flesh/activate(mob/living/carbon/human/H)
	if (ready_at > world.time)
		to_chat(H, SPAN_WARNING("The backdoor is still catching its breath ([round((ready_at - world.time) / 10)]s)."))
		return
	if (fire())
		deck.heat = min(deck.max_heat, deck.heat + 8)
		sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 35))
	else
		to_chat(H, SPAN_WARNING("The backdoor answers, and nothing happens."))

/// Погасить железо. TRUE -- вышло.
/datum/cyber_backdoor/flesh/proc/fire()
	var/obj/item/organ/O = target
	if (QDELETED(O) || !O.owner || O.owner.stat == DEAD || O.cyber_off())
		return FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(O)
	if (!T || !web.ntnet_on(T.z) || !O.cyber_shutdown())
		return FALSE
	ready_at = world.time + CYBER_FLESH_REST
	cyber_log("a backdoor shut down the [O.name] of [key_name(O.owner)] ([mode]).", deck ? deck.wearer() : null, T)
	if (--charges <= 0)
		burn_out()
	return TRUE

/datum/cyber_backdoor/flesh/proc/watch()
	if (QDELETED(src) || QDELETED(target))
		return
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_FLESH_TICK)
	if (ready_at > world.time || !due())
		return
	if (!fire())
		ready_at = world.time + 5 SECONDS       // не получилось: подождать, а не долбить каждую секунду
		return
	was_out = FALSE
	var/mob/living/carbon/human/H = deck ? deck.wearer() : null
	if (H)
		to_chat(H, "<span style='color: [CYBER_FLESH_COLOR]; font-family: monospace;'>TRAINER :: [label()] :: [mode]</span>")
		sound_to(H, sound('sound/machines/twobeep.ogg', volume = 20))

/// Настал ли момент.
/datum/cyber_backdoor/flesh/proc/due()
	var/obj/item/organ/O = target
	var/mob/living/carbon/human/P = O.owner
	if (!istype(P) || P.stat == DEAD)
		return FALSE
	switch (mode)
		if ("gun drawn")
			return P.a_intent == I_HURT && (istype(P.get_active_hand(), /obj/item/gun) || istype(P.get_inactive_hand(), /obj/item/gun))
		if ("badly hurt")
			return P.stat == CONSCIOUS && P.health < P.maxHealth / 2
		if ("coming back")
			if (get_area(P) != room)
				was_out = TRUE
				return FALSE
			return was_out


// ---------------------------------------------------------------------------
// Закладка
// ---------------------------------------------------------------------------
/singleton/cyber_implant_act/proc/allowed(mob/observer/cyberspace/user)
	return TRUE

/singleton/cyber_implant_act/backdoor
	name = "backdoor"
	petal = "backdoor"
	heat = 25

/singleton/cyber_implant_act/backdoor/allowed(mob/observer/cyberspace/user)
	return user.deck && (GET_SINGLETON(/singleton/cyber_script/backdoor) in user.deck.loaded())

/singleton/cyber_implant_act/backdoor/fits(obj/item/organ/O)
	return !O.cyber_foreign && !O.cyber_shielded()

/singleton/cyber_implant_act/backdoor/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	user.open_petals(H, list("by hand" = "petal_limb", "gun drawn" = "order_attack", "badly hurt" = "petal_organ", "coming back" = "petal_more"), CYBER_FLESH_COLOR, new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, plant_flesh), H, O), TRUE)

/mob/observer/cyberspace/proc/plant_flesh(mob/living/carbon/human/H, obj/item/organ/O, mode)
	close_petals()
	if (leaving || !deck || !implant_ok(H, O) || O.cyber_foreign)
		return
	if (length(deck.backdoors) >= deck.backdoor_max)
		qdel(deck.backdoors[1])
	var/datum/cyber_backdoor/flesh/B = new
	B.target = O
	B.deck = deck
	B.mode = mode
	B.room = get_area(H)
	O.cyber_foreign = B
	deck.backdoors += B
	web.backdoors += B
	if (mode != "by hand")
		B.watch()
	var/mob/living/carbon/human/me = body
	if (istype(me))
		me.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor
	console_print("TRAINER: [B.label()], [mode] ([length(deck.backdoors)]/[deck.backdoor_max]).", CYBER_FLESH_COLOR)
	cyber_ring(get_turf(H), CYBER_FLESH_COLOR, 2, 6)
	sound_to(src, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_log("planted a backdoor in the [O.name] of [key_name(H)] ([mode]).", src, get_turf(H))
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Стол: найти и вырезать
// ---------------------------------------------------------------------------
/obj/machinery/optable/cyber_reconfig/proc/service_foreign(mob/user, mob/living/carbon/human/P, obj/item/organ/O)
	if (!work(user, P, 10 SECONDS) || QDELETED(O) || O.owner != P || !O.cyber_foreign)
		return
	var/datum/cyber_backdoor/flesh/B = O.cyber_foreign
	var/mark = B.deck ? B.deck.signature() : "burned out"
	B.wiped("somebody cut it out")
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("The table pulls a knot of foreign code out of \the [O]. It is signed: <b>[mark]</b>."))
	cyber_log("removed a backdoor from the [O.name] of [key_name(P)].", user, src)
	SSnano.update_uis(src)


// ---------------------------------------------------------------------------
// Ключ на дискете
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_key
	filetype = "KEY"
	size = 2
	read_only = TRUE
	do_not_edit = TRUE
	var/datum/cyber_backdoor/door

/datum/computer_file/data/cyber_key/Destroy()
	door = null
	return ..()

/datum/computer_file/data/cyber_key/clone(rename = 0)
	var/datum/computer_file/data/cyber_key/F = ..()
	F.door = door
	return F

/datum/computer_file/data/cyber_key/calculate_size()
	size = initial(size)

/// Кто первым установит ключ, тому и дверь. Текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/install_key(datum/computer_file/data/cyber_key/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/datum/cyber_backdoor/B = F.door
	if (QDELETED(B) || QDELETED(B.target) || B.active_until)
		return "The key fits nothing any more."
	if (B.deck == src)
		return "That backdoor is already yours."
	if (length(backdoors) >= backdoor_max)
		return "The deck holds as many backdoors as it can."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the key cannot be moved."
	qdel(F)
	if (B.deck)
		B.deck.backdoors -= B
	B.deck = src
	backdoors += B
	var/mob/living/carbon/human/H = wearer()
	if (H)
		H.verbs |= /mob/living/carbon/human/proc/cyber_trigger_backdoor

#undef CYBER_FLESH_CHARGES
#undef CYBER_FLESH_REST
#undef CYBER_FLESH_TICK
#undef CYBER_FLESH_COLOR
