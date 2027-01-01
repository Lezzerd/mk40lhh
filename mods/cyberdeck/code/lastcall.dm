// ---------------------------------------------------------------------------
// ПОСЛЕДНИЙ ВЫЗОВ (медики). Одноразовый прибор снимает личность целиком. Пациент жив, согласен, мозг органический:
//   * через шесть секунд он просыпается в Сети прямо там, где лежит, без тела и без выхода;
//   * у него ровно минута, PING и один DOMINION: весь отсек разом -- его. Дальше пусть кричит интеркомами,
//     мигает светом, хлопает дверями -- как сумеет;
//   * через минуту тело умирает наверняка. Остановить нельзя ни ему, ни врачу. Умерло раньше -- минута его.
// Слепок у ИИ (engram.dm) это не отменяет: после смерти он проснётся там.
// ---------------------------------------------------------------------------
#define CYBER_LAST_TIME      (60 SECONDS)
#define CYBER_LAST_FIT       (6 SECONDS)
#define CYBER_LAST_COLOR     "#e8f4ff"

/obj/item/device/cyber_imager
	name = "terminal imager"
	desc = "A Zeng-Hu hospice device: a folded crown of needles and a cartridge that fires once. It reads a living mind out of its skull in one pass and holds it up for about a minute. Nothing it has read has ever been put back."
	icon = CYBER_ITEM_ICON
	icon_state = "imager"
	w_class = ITEM_SIZE_SMALL
	origin_tech = list(TECH_BIO = 4, TECH_DATA = 4)
	matter = list(MATERIAL_STEEL = 1000, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 500)
	var/spent = FALSE
	var/working = FALSE

/obj/item/device/cyber_imager/examine(mob/user, distance)
	. = ..()
	if (distance <= 1 && spent)
		to_chat(user, SPAN_WARNING("The needles are black, and the cartridge has melted shut."))

/obj/item/device/cyber_imager/use_before(atom/target, mob/living/user, click_parameters)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return ..()
	read_mind(H, user)
	return TRUE

/obj/item/device/cyber_imager/proc/denial(mob/living/carbon/human/H)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = get_turf(H)
	if (spent)
		return "The cartridge has already been fired."
	if (H.stat == DEAD)
		return "There is nobody left to read."
	if (!istype(H.internal_organs_by_name[BP_BRAIN], /obj/item/organ/internal/brain))
		return "The needles find nothing they were made for."
	if (!T || !web.ntnet_on(T.z) || web.cut_off(T) || !web.nearest_enterable(T))
		return "The crown blinks red: NO CARRIER."
	if (!H.client)
		return "The needles shiver and lie flat. Nobody answers."

/obj/item/device/cyber_imager/proc/read_mind(mob/living/carbon/human/H, mob/living/user)
	if (working)
		return
	if (!user.skill_check(SKILL_ANATOMY, SKILL_TRAINED) && !user.skill_check(SKILL_MEDICAL, SKILL_EXPERIENCED))
		to_chat(user, SPAN_WARNING("It has no instructions, only a list of people who may not use it. You are on it."))
		return
	var/reason = denial(H)
	if (reason)
		to_chat(user, SPAN_WARNING(reason))
		return
	working = TRUE
	user.visible_message(SPAN_WARNING("\The [user] lowers \the [src] over [H]'s head."), SPAN_NOTICE("You lower \the [src] over [H]'s head and wait for an answer."))
	var/answer = H == user ? alert(H, "One minute outside of your body. Then you die, and nothing will stop it.", "Terminal imager", "Read me", "No") : alert(H, "[user] wants to read your mind out of your head. One minute outside of your body. Then you die, and nothing will stop it.", "Terminal imager", "Read me", "No")
	if (QDELETED(src) || QDELETED(H) || QDELETED(user))
		return
	if (answer != "Read me")
		working = FALSE
		to_chat(user, SPAN_WARNING("The needles lie flat. The answer is no."))
		return
	if (!user.use_sanity_check(H, src) || !do_after(user, CYBER_LAST_FIT, H, DO_MEDICAL) || QDELETED(src) || QDELETED(H) || !user.use_sanity_check(H, src))
		working = FALSE
		return
	working = FALSE
	reason = denial(H)
	if (reason)
		to_chat(user, SPAN_WARNING(reason))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/mob/observer/cyberspace/lastcall/L = new (web.nearest_enterable(get_turf(H)))
	if (!L.begin_last(H))
		qdel(L)
		to_chat(user, SPAN_WARNING("The crown blinks red: NO CARRIER."))
		return
	spent = TRUE
	icon_state = "imager_spent"
	playsound(H, 'sound/effects/bsd_zap_1.ogg', 50, FALSE)
	H.visible_message(SPAN_DANGER("The needles go in. [H] arches, and then nobody is holding that face up any more."))
	log_and_message_admins("digitised [key_name(H)] with \the [src]: the body dies in a minute.", user, get_turf(H))


// ---------------------------------------------------------------------------
// Минута
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/digital/last
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/ai/dominion)
	default_code = list()
	script_bays = 2

/mob/observer/cyberspace/lastcall
	var/mob/living/carbon/human/flesh
	var/datum/mind/flesh_mind

/mob/observer/cyberspace/lastcall/proc/begin_last(mob/living/carbon/human/H)
	entry_turf = get_turf(src)
	if (!entry_turf || !H.ckey)
		return FALSE
	flesh = H
	flesh_mind = H.mind
	deck = new /obj/item/organ/internal/augment/active/cyberdeck/digital/last (null)
	allowed_z = GetConnectedZlevels(entry_turf.z)
	real_name = H.real_name
	SetName(real_name)
	languages = H.languages?.Copy()
	session_warned = TRUE
	session_end = world.time + CYBER_LAST_TIME
	web.register_runner(src)
	ckey = H.ckey
	if (!client)
		web.unregister_runner(src)
		flesh = null
		return FALSE
	session_end = world.time + CYBER_LAST_TIME + loading_time
	H.Paralyse(60)
	to_chat(src, "<span style='color: [CYBER_LAST_COLOR];'><b>You are out.</b> It does not hurt any more, and it will not again. One minute. One word that everything around you has to obey: DOMINION. Say what you have to say.</span>")
	addtimer(new Callback(src, PROC_REF(tick)), CYBER_TICK)
	cyber_log("([H.real_name]) was digitised and has one minute.", src)
	return TRUE

/mob/observer/cyberspace/lastcall/Destroy()
	if (!leaving && flesh)
		jack_out(CYBER_EXIT_FORCED)
	flesh = null
	flesh_mind = null
	var/obj/item/organ/old = deck
	. = ..()
	QDEL_NULL(old)

/mob/observer/cyberspace/lastcall/body_holds()
	if (world.time < session_end)
		return TRUE
	jack_out(CYBER_EXIT_FORCED, "The minute is over.")
	return FALSE

/mob/observer/cyberspace/lastcall/danger_seconds()
	return max(0, (session_end - world.time) / 10)

/mob/observer/cyberspace/lastcall/link_ok()
	return TRUE

/mob/observer/cyberspace/lastcall/operator_mob()
	return QDELETED(flesh) ? null : flesh

/mob/observer/cyberspace/lastcall/puppet_mind()
	return flesh_mind

/mob/observer/cyberspace/lastcall/request_exit()
	if (!leaving)
		console_error("There is no way back in.")

/mob/observer/cyberspace/lastcall/throw_cord(turf/T, charged)
	request_exit()

/mob/observer/cyberspace/lastcall/emergency_exit()
	if (leaving)
		return
	if (world.time > emergency_until)
		emergency_until = world.time + 5 SECONDS
		console_error("That is the end of it. Say it again.")
		return
	jack_out(CYBER_EXIT_FORCED, "You let go.")

/mob/observer/cyberspace/lastcall/leave_bodiless(mode, reason)
	var/mob/living/carbon/human/H = flesh
	flesh = null
	var/was_dead = QDELETED(H) || H.stat == DEAD
	if (QDELETED(H))
		if (ckey)
			var/mob/observer/ghost/G = new (get_turf(src))
			G.ckey = ckey
			addtimer(new Callback(GLOBAL_PROC, GLOBAL_PROC_REF(cyber_ghost_mind), G, flesh_mind, real_name), 15)
			to_chat(G, "<span style='color: [CYBER_LAST_COLOR];'><b>[reason]</b></span>")
		return
	if (ckey)
		H.mind = flesh_mind
		H.ckey = ckey
		if (H.client)
			cyber_jack_out_fx(H.client, TRUE)
	to_chat(H, "<span style='color: [CYBER_LAST_COLOR];'><b>[reason || "The minute is over."]</b></span>")
	H.adjustBrainLoss(H.maxHealth * 2)
	var/obj/item/organ/internal/brain/B = H.internal_organs_by_name[BP_BRAIN]
	B?.die()
	if (H.stat != DEAD)
		H.death()
	if (was_dead && H.cyber_copy)       // умер раньше срока: слепок тогда не смог его разбудить
		H.cyber_copy.wake_in(5 SECONDS)


// ---------------------------------------------------------------------------
// DOMINION: один раз
// ---------------------------------------------------------------------------
/// Прокси на весь отсек, даже если APC в нём нет.
/datum/cyber_proxy/dominion/New(obj/T, mob/observer/cyberspace/who, area/A, until)
	..(T, who)
	area = A
	expire = until

/singleton/cyber_script/ai/dominion
	name = "DOMINION"
	desc = "Takes a whole compartment at once: every firewall down, every device linked, every gate released. It can be said once."
	heat = 40
	cooldown = 40 SECONDS
	menu_only = FALSE
	command = "dominion"
	hand = "hand_dominion"
	hand_color = CYBER_LAST_COLOR
	usage = "dominion"
	source = {"/* DOMINION - not written by anyone. */
for (;;) if (node = next(area)) node->owner = ME;
me = NULL;"}

/singleton/cyber_script/ai/dominion/proc/nodes(mob/observer/cyberspace/user, area/A)
	. = list()
	for (var/obj/O in A)
		if (O.z == user.z && (istype(O, /obj/machinery) || istype(O, /obj/item/device/radio/intercom) || istype(O, /obj/item/modular_computer)) && user.web.node_for(O))
			. += O

/singleton/cyber_script/ai/dominion/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (.)
		return
	var/turf/T = get_turf(target) || user.loc
	if (user.web.cut_off(T) || !length(nodes(user, T.loc)))
		return "DOMINION: nothing in there can obey."

/singleton/cyber_script/ai/dominion/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target) || user.loc
	var/area/A = T.loc
	var/list/all = nodes(user, A)
	var/until = max(user.session_end, world.time + CYBER_LAST_TIME)
	if (istype(user, /mob/observer/cyberspace/lastcall))
		until = user.session_end
		user.deck.scripts -= src
	user.web.add_proxy(new /datum/cyber_proxy/dominion (A.apc || all[1], user, A, until))
	for (var/obj/O in all)
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (N.proxy_host)
			user.web.set_breached(O, until)
		user.web.reveal(O, world.time + get_dist(T, O), until)
		user.linked[O] = until
		user.remember_device(O)
		var/obj/machinery/door/airlock/D = O
		if (istype(D))
			user.web.open_gate(D, max(1, until - world.time))
		if (prob(40))
			cyber_malfunction_fx(O, hand_color, prob(30))
	cyber_blink_lights(T, 7, 5, 5, A)
	user.cyber_title("[A.name]", "LISTENS // [length(all)] NODES", hand_color, 24)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 9, 12)
		R.cyber_shake(3, 6)
	cyber_log("(DOMINION) took every device in [A.name].", user, T)
	user.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Где взять
// ---------------------------------------------------------------------------
/obj/structure/closet/secure_closet/medical_sierrasenior/LateInitialize(mapload)
	..()
	new /obj/item/device/cyber_imager (opened ? loc : src)

/singleton/hierarchy/supply_pack/medical/cyber_imager
	name = "Equipment - Terminal imagers"
	contains = list(/obj/item/device/cyber_imager = 2)
	containertype = /obj/structure/closet/crate/secure
	cost = 50
	containername = "terminal imager crate"
	access = access_medical_equip

#undef CYBER_LAST_TIME
#undef CYBER_LAST_FIT
#undef CYBER_LAST_COLOR
