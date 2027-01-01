// ---------------------------------------------------------------------------
// ГЛУБИНА. Точка входа пропадает, и сам раннер из Сети уже не выйдет: его вытаскивает только другой человек.
// Как туда попадают:
//   * кончилось время связи (раньше просто выбрасывало);
//   * деку дожгли до конца или накрыла чистка: с шансом CYBER_DEEP_SLIP шнур лопается вместо выброса.
// Там:
//   * не работают ни выход, ни шнур, ни аварийный выход; перегрев и чистки калечат, но не выбрасывают;
//   * деке холодно: остывает вдвое быстрее; изредка рядом всплывает чужой код -- за этим ныряют нарочно, с напарником;
//   * мозг потихоньку сдаёт.
// Как вытащить:
//   * датаджеком или мультитулом в тело -- чисто, но не быстро;
//   * оторвать тело от кабеля (или разбить кресло) -- сразу, с травмой;
//   * в Сети: другой раннер встаёт рядом у СВОЕЙ точки входа и выходит -- ныряльщик уходит с ним.
// Просить о помощи -- чем есть: интеркомы, голос через динамики, другие раннеры. Тонет только живой человек:
// у ИИ, интеллектов, энграмм и консольщиков тела на том конце нет.
// ---------------------------------------------------------------------------
#define CYBER_DEEP_SLIP       25              // процент
#define CYBER_DEEP_GRACE      (3 MINUTES)
#define CYBER_DEEP_ROT        (40 SECONDS)    // столько стоит единица мозга после отсрочки
#define CYBER_DEEP_HURT_GAP   (6 SECONDS)     // не чаще этого калечит вместо выброса
#define CYBER_DEEP_FIND       (4 MINUTES)
#define CYBER_DEEP_FINDS      3
#define CYBER_DEEP_JACK       (8 SECONDS)
#define CYBER_DEEP_MULTITOOL  (25 SECONDS)
#define CYBER_DEEP_COLOR      "#5a7aff"

/mob/observer/cyberspace
	/// точки входа больше нет
	var/deep = FALSE
	var/deep_since = 0
	var/next_rot = 0
	var/next_deep_hurt = 0
	var/next_find = 0
	var/finds_left = CYBER_DEEP_FINDS

/// Может ли этот раннер утонуть: нужно живое тело на том конце.
/mob/observer/cyberspace/proc/can_sink()
	return type == /mob/observer/cyberspace && !deep && !leaving && !remote && istype(body) && !QDELETED(body) && body.stat != DEAD && deck

/// Утопить. FALSE -- не вышло, пусть выбрасывает как обычно.
/mob/observer/cyberspace/proc/sink()
	if (!can_sink() || !link_ok())
		return FALSE
	deep = TRUE
	deep_since = world.time
	next_rot = world.time + CYBER_DEEP_GRACE
	next_find = world.time + CYBER_DEEP_FIND / 2
	session_end = world.time
	session_warned = TRUE
	net_lost_at = 0
	deck.heat = min(deck.heat, deck.max_heat * 0.5)
	var/turf/was = entry_turf
	entry_turf = null
	close_petals()
	for (var/mob/observer/cyberspace/R in onlookers(was) | src)
		R.ice_shards(was, 14, 40, CYBER_COLOR_ENTRY)
		R.cyber_ring(was, CYBER_COLOR_ENTRY, 4, 12)
	command_flash()
	cyber_shake(5, 14)
	lens_kick(3, 16)
	cyber_title("NO SURFACE", "", CYBER_DEEP_COLOR, 40)
	sound_to(src, cyber_tone('sound/effects/phasein.ogg', volume = 45, frequency = 0.4))
	to_chat(src, "<span style='color: [CYBER_DEEP_COLOR];'><b>The line goes slack.</b> Where the entry point was there is only floor. You cannot feel your hands, and nobody up there knows.</span>")
	if (body)
		body.visible_message(SPAN_WARNING("[body]'s breathing slows down, and the lights on their datajack go out one by one."))
	color = CYBER_DEEP_COLOR
	refresh_view(TRUE)
	cyber_log("lost their entry point: deep dive.", src)
	return TRUE

/// Сеть выбрасывает раннера. Утонувшему некуда: его калечит на месте.
/mob/observer/cyberspace/proc/web_kick(mode, reason, slippery = FALSE)
	if (leaving)
		return
	if (!deep && slippery && prob(CYBER_DEEP_SLIP) && sink())
		return
	if (!deep)
		jack_out(mode, reason)
		return
	if (deck)
		deck.heat = min(deck.heat, deck.max_heat * 0.6)
	if (world.time < next_deep_hurt)
		return
	next_deep_hurt = world.time + CYBER_DEEP_HURT_GAP
	if (deck && deck.integrity_percent() > 55)              // дотла не жжём: без деки его было бы не достать
		deck.take_internal_damage(rand(4, 9))
	body?.adjustBrainLoss(rand(2, 4))
	stun_to(world.time + 15)
	command_flash()
	cyber_shake(5, 10)
	sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 40))
	to_chat(src, SPAN_DANGER("The Web tries to throw you out. There is nowhere to throw you."))

/// Вытащили.
/mob/observer/cyberspace/proc/surface(mob/by)
	if (!deep || leaving)
		return
	cyber_log("was pulled out of a deep dive[by ? " by [key_name(by)]" : ""].", src)
	jack_out(CYBER_EXIT_NORMAL)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && deep && mode != CYBER_EXIT_NORMAL && istype(body) && !QDELETED(body) && body.stat != DEAD)
		body.adjustBrainLoss(rand(10, 18))             // с такой глубины рывком не поднимают
		to_chat(body, SPAN_DANGER("You come up too fast."))
	return ..()

/mob/observer/cyberspace/body_holds()
	if (!deep)
		return ..()
	if (!body || QDELETED(body) || body.stat == DEAD)
		jack_out(CYBER_EXIT_FORCED, "Your body has flatlined.")
		return FALSE
	var/obj/item/organ/internal/augment/active/cyberdeck/D = body.get_cyberdeck()
	if (D)
		deck = D
	else if (!sysop && (QDELETED(deck) || deck.owner != body))   // сломанная дека держит, вынутая -- нет
		jack_out(CYBER_EXIT_FORCED, "Your cyberdeck is gone.")
		return FALSE
	if (QDELETED(deck) || !link_ok())
		jack_out(CYBER_EXIT_FORCED, "Somebody tears you loose.")
		return FALSE
	last_damage = body.getBruteLoss() + body.getFireLoss()
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (!deep || leaving || QDELETED(src))
		return
	if (!ckey && !remote)                                  // игрок ушёл в другое тело
		jack_out(CYBER_EXIT_EMERGENCY, "Your connection to the Web collapses.")
		return
	deck.heat = max(0, deck.heat - 1)
	if (world.time >= next_rot)
		next_rot = world.time + CYBER_DEEP_ROT
		body.adjustBrainLoss(1)
		if (prob(30))
			to_chat(src, "<span style='color: [CYBER_DEEP_COLOR];'><i>[pick("What was the name of the ship?", "You try to remember which hand the cable is in.", "It is quiet here. It would be easy to stay.", "Somebody is breathing for you.", "You were going to ask somebody for something.")]</i></span>")
	if (finds_left && world.time >= next_find)
		next_find = world.time + CYBER_DEEP_FIND
		finds_left--
		for (var/turf/T in shuffle(orange(4, loc)))
			if (istype(T, /turf/simulated/floor) && web.can_enter(T) && !web.fortress_turfs[T])
				web.spawn_schematic(z, T)
				break

/mob/observer/cyberspace/status_lines()
	. = ..()
	if (deep && length(.))
		.[1] = "LINK  --:--"

/mob/observer/cyberspace/request_exit()
	if (deep && !leaving)
		to_chat(src, SPAN_WARNING("Up is not a direction here."))
		return
	// выходит один -- уходят все утонувшие, кто держится рядом. Рука должна быть человеческой.
	if (!leaving && istype(body) && at_entry(entry_turf))
		for (var/mob/observer/cyberspace/R in web.runners.Copy())
			if (R != src && R.deep && R.z == z && get_dist(src, R) <= 1)
				R.surface(src)
	return ..()

/// Переподключился клиент: интерфейс строится заново.
/mob/observer/cyberspace/Login()
	if (deep)
		teardown_view()
	return ..()


// ---------------------------------------------------------------------------
// С этой стороны
// ---------------------------------------------------------------------------
/mob/living/carbon/human/proc/cyber_diver()
	RETURN_TYPE(/mob/observer/cyberspace)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.body == src && R.deep && !R.leaving)
			return R

/mob/living/carbon/human/examine(mob/user, distance)
	. = ..()
	if (distance <= 2 && cyber_diver())
		to_chat(user, SPAN_WARNING("One breath every ten seconds. The eyes are moving behind the lids, and the cable in the arm is cold."))

/// Поднять ныряльщика: TRUE -- это был он.
/mob/living/carbon/human/proc/cyber_haul(mob/living/user, obj/item/tool, time)
	var/mob/observer/cyberspace/R = cyber_diver()
	if (!R || user == src)
		return FALSE
	user.visible_message(
		SPAN_NOTICE("[user] holds \the [tool] to the port in [src]'s arm and starts reeling something in."),
		SPAN_NOTICE("You find the line in [src]'s arm. There is weight on it. You start to pull."))
	to_chat(R, "<span style='color: [CYBER_DEEP_COLOR];'><b>Something takes up the slack.</b></span>")
	if (!do_after(user, time, src))
		if (!QDELETED(R) && !R.leaving)
			to_chat(R, "<span style='color: [CYBER_DEEP_COLOR];'>The line goes slack again.</span>")
		return TRUE
	if (!QDELETED(R) && R.deep && !R.leaving)
		to_chat(user, SPAN_NOTICE("[src] takes a breath, a real one."))
		R.surface(user)
	return TRUE

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	var/mob/living/carbon/human/H = A
	if (istype(H) && H != user && !session && H.cyber_haul(user, src, CYBER_DEEP_JACK))
		return TRUE
	return ..()

/obj/item/device/multitool/resolve_attackby(atom/A, mob/living/user, click_params)
	var/mob/living/carbon/human/H = A
	if (istype(H) && H != user && H.cyber_haul(user, src, CYBER_DEEP_MULTITOOL))
		return TRUE
	return ..()


#undef CYBER_DEEP_SLIP
#undef CYBER_DEEP_GRACE
#undef CYBER_DEEP_ROT
#undef CYBER_DEEP_HURT_GAP
#undef CYBER_DEEP_FIND
#undef CYBER_DEEP_FINDS
#undef CYBER_DEEP_JACK
#undef CYBER_DEEP_MULTITOOL
#undef CYBER_DEEP_COLOR
