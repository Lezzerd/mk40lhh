// ---------------------------------------------------------------------------
// ЧТО ИИ ОСТАВЛЯЕТ СЕБЕ. Помощь у него настоящая, и в каждой есть ход внутрь. Игра об этом не говорит
// никому, кроме самого ИИ: тем, кто помощь принял, остаются только странности.
//
// ЧИП НАВЫКА. Образ, который пишет SKILL (ai_seize.dm), помнит, из какого ядра он вышел; через дискету и
// chipburn это доходит до чипа. Пока такой чип стоит в чипсете, в лепестках человека у ИИ есть WEAR:
// CYBER_WEAR_TIME он ходит, говорит и держит вещи чужим телом. Хозяин всё видит и ничего не может.
//   Прервать: ЭМИ, смерть, уход из-под NTNet или из отсека скованного ИИ. После -- CYBER_WEAR_REST тело не взять.
//   Не попасться: не ставить чип, на котором больше, чем человек выучит за жизнь.
// Подрыв импланта, удар по мозгу и вещи из автолата -- ai_rig.dm. Новый ход: подтип /singleton/cyber_trojan.
// ---------------------------------------------------------------------------
#define CYBER_WEAR_TIME    (30 SECONDS)
#define CYBER_WEAR_REST    (10 MINUTES)
#define CYBER_WEAR_HEAT    120
#define CYBER_WEAR_COLOR   "#ff3048"

/singleton/cyber_trojan
	/// подпись лепестка
	var/name
	var/petal = "petal_dive"

/singleton/cyber_trojan/proc/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return FALSE

/singleton/cyber_trojan/proc/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (!ishuman(A) || !core)
		return
	for (var/singleton/cyber_trojan/T in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_trojan))
		if (T.name && T.fits(src, A))
			.[T.name] = T.petal

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (ishuman(A) && core && !leaving && !web_suspended)
		for (var/singleton/cyber_trojan/T in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_trojan))
			if (T.name != action)
				continue
			if (get_z(A) == z && covers(get_turf(A)) && T.fits(src, A))
				T.fire(src, A)
			else
				console_error("It is not where you left it.")
			return
	return ..()


// ---------------------------------------------------------------------------
// Чип помнит, чей он
// ---------------------------------------------------------------------------
/obj/item/cyber_chip/skill
	/// ядро, из которого вышел образ
	var/mob/living/silicon/ai/author

/obj/item/cyber_chip/skill/Destroy()
	author = null
	return ..()

/// Чип этого ИИ в исправном чипсете.
/mob/living/carbon/human/proc/cyber_worn_chip(mob/living/silicon/ai/A)
	var/obj/item/organ/internal/augment/active/chipset/C = locate() in internal_organs
	if (!C || C.is_broken())
		return null
	for (var/obj/item/cyber_chip/skill/S in C.chips)
		if (S.skill && S.author && S.author == A)
			return S

/obj/item/organ/internal/augment/active/chipset/onRemove()
	if (owner && owner.cyber_session)
		owner.cyber_session.release_puppet("the chipset is out")
	return ..()


// ---------------------------------------------------------------------------
// WEAR
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// раньше этого времени тело снова не взять
	var/cyber_wear_ready = 0

/// Хозяин тела на это время: смотрит своими глазами.
/mob/cyber_between/witness
	var/mob/living/carbon/human/flesh

/mob/cyber_between/witness/Destroy()
	flesh = null
	return ..()

/mob/cyber_between/witness/Login()
	if (client && flesh)
		client.perspective = EYE_PERSPECTIVE
		client.eye = flesh
		to_chat(src, "<span style='color: [CYBER_WEAR_COLOR]; font-size: 140%;'><b>Your hand moves. You did not move it.</b></span>")

/mob/observer/cyberspace/ai
	var/mob/cyber_between/witness/witness
	var/datum/mind/worn_mind
	var/wear_until = 0
	var/wear_warned = FALSE

/singleton/cyber_trojan/wear
	name = "wear"

/singleton/cyber_trojan/wear/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return H.stat != DEAD && H.cyber_worn_chip(user.core) && !H.cyber_session && !H.cyber_passenger

/singleton/cyber_trojan/wear/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	if (user.puppet || user.hijack_target)
		return
	if (H.cyber_wear_ready > world.time)
		user.console_error("WEAR: that body is still raw. [round((H.cyber_wear_ready - world.time) / 10)]s.")
		return
	if (!user.web.ntnet_on(H.z))
		user.console_error("WEAR: no NTNet there.")
		return
	if (user.deck.heat + CYBER_WEAR_HEAT > user.deck.max_heat)
		user.console_error("WEAR: the deck is overheating. Wait for it to cool.")
		return
	user.deck.heat += CYBER_WEAR_HEAT
	user.wear_body(H)

/mob/observer/cyberspace/ai/proc/wear_body(mob/living/carbon/human/H)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (R != src && R.body == H)               // хозяин был в Сети: пусть вернётся и посмотрит
			R.jack_out(CYBER_EXIT_EMERGENCY, "Something is wearing your body.")
	if (!puppet_mind() || QDELETED(H))
		return
	abort_job()
	stop_device_session(TRUE)
	H.cyber_wear_ready = world.time + CYBER_WEAR_REST
	wear_until = world.time + CYBER_WEAR_TIME
	wear_warned = FALSE
	worn_mind = H.mind
	witness = new (null)
	witness.flesh = H
	if (H.ckey)
		witness.ckey = H.ckey
	puppet = H
	H.cyber_session = src
	puppet_hot = FALSE
	puppet_net_warned = FALSE
	cyber_log("(AI) is wearing the body of [H.real_name] ([witness.ckey || "no player"]).", src, get_turf(H))
	log_and_message_admins("is wearing the body of [H.real_name] through a skill chip.", src, get_turf(H), H)
	H.visible_message(SPAN_NOTICE("[H] stops, and then goes on as if nothing had happened."))
	possess(H)

/mob/observer/cyberspace/ai/release_puppet(reason, to_body = FALSE)
	var/mob/living/carbon/human/H = puppet
	if (!istype(H) || !witness)
		return ..()
	var/mob/cyber_between/witness/W = witness
	witness = null
	. = ..()
	if (!QDELETED(H))
		H.mind = worn_mind
		if (worn_mind)
			worn_mind.current = H
		if (W.ckey)
			H.ckey = W.ckey
		H.Weaken(2)
		to_chat(H, "<span style='color: [CYBER_WEAR_COLOR];'><b>It lets go. Your fingers are yours again.</b></span>")
		H.visible_message(SPAN_WARNING("[H]'s knees give way."))
	worn_mind = null
	qdel(W)

/mob/observer/cyberspace/ai/puppet_lost()
	. = ..()
	if (. || !witness)
		return
	if (!(puppet_chip_ok()))
		return "the chip is gone"
	if (world.time >= wear_until)
		return "the body pushed you out"
	if (!wear_warned && world.time >= wear_until - 5 SECONDS)
		wear_warned = TRUE
		to_chat(remote, SPAN_DANGER("The body is waking up. Five seconds."))

/mob/observer/cyberspace/ai/proc/puppet_chip_ok()
	var/mob/living/carbon/human/H = puppet
	return istype(H) && H.cyber_worn_chip(core)

/// Сначала хозяин возвращается в тело, потом тело умирает: иначе погибнет не тот.
/mob/living/carbon/human/death(gibbed, deathmessage, show_dead_message)
	if (stat != DEAD && cyber_session)
		cyber_session.release_puppet("the body is dying")
	return ..()

/mob/living/carbon/human/Destroy()
	if (cyber_session)
		cyber_session.release_puppet("the body is gone")
	return ..()

#undef CYBER_WEAR_TIME
#undef CYBER_WEAR_REST
#undef CYBER_WEAR_HEAT
#undef CYBER_WEAR_COLOR
