// ---------------------------------------------------------------------------
// ПРОТОКОЛЫ -- самый дорогой код деки. Как и прочий код (payloads.dm), протокол одноразовый: копию
// собирает ботнет в программе botctl, но труда она стоит в разы больше, а дека держит только одну.
//
// Протокол ложится на УЖЕ ВЗЛОМАННОЕ устройство (живое соединение, снятый файрвол или прокси на нём) и
// бьёт через него по реальному миру: по всему отсеку, где устройство стоит.
//   INSIGHT      APC, консоль  каждая лампа отсека вспыхивает как светошумовая граната;
//   FRIENDSHIP   APC           весь заряд батареи -- разрядом в ближайшего к APC;
//   ICARUS       APC           гравитация пропадает на восемь секунд и возвращается рывком;
//   GENEROSITY   APC           торговые автоматы отсека расстреливают людей товаром;
//   HOSPITALITY  шлюз, APC     все двери отсека захлопываются и встают на болты;
//   CHOIR        интерком      интеркомы вокруг кричат в резонанс;
//   PARANOIA     камера        все, кого видит камера, перестают верить своим глазам;
//   WINTER       пульт воздуха отсек вымораживает;
//   APPLAUSE     консоль       экраны отсека лопаются волной от консоли.
//
// Новый протокол: подтип /singleton/cyber_script/protocol с командой, списком hosts и fire().
// ---------------------------------------------------------------------------
#define CYBER_PROTOCOL_WINDUP   14            // от запуска до удара
#define CYBER_PROTOCOL_WORK     9000          // TFLOPS x с
#define CYBER_FLASH_RANGE       7
#define CYBER_ICARUS_TIME       (8 SECONDS)
#define CYBER_HOLD_TIME         (45 SECONDS)
#define CYBER_WINTER_TEMP       (T0C - 45)

/singleton/cyber_script
	/// только у ИИ (ai_scripts.dm): ботнет такое не собирает
	var/ai_only = FALSE

/singleton/cyber_script/protocol
	heat = 45
	cooldown = 60 SECONDS
	aim = "device"
	hand = "hand_protocol"
	hand_color = "#ffd23a"
	stock_max = 1
	build_work = CYBER_PROTOCOL_WORK
	/// на чём запускается и как это назвать в отказе
	var/list/hosts = list(/obj/machinery/power/apc)
	var/host_name = "an APC"
	/// надпись раннеру
	var/title
	/// нужно ли взламывать цель заранее
	var/needs_hack = TRUE

/singleton/cyber_script/protocol/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/protocol/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!isobj(target) || !is_type_in_list(target, hosts))
		return "[name] runs on [host_name]."
	if (needs_hack && !user.has_hacked(target))
		return "[name]: that device is not yours yet. Hack it first."
	var/turf/T = get_turf(target)
	if (!T || T.z != user.z || get_dist(user, T) > CYBER_PROXY_RANGE)
		return "[name]: the device is out of range."
	return denial(target, T.loc)

/// Дополнительные условия: текст отказа или null.
/singleton/cyber_script/protocol/proc/denial(obj/O, area/A)
	return null

/singleton/cyber_script/protocol/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/area/A = T.loc
	log_and_message_admins("ran the [name] protocol on \the [target] in [A.name].", user, T)
	user.cyber_title(name, title, hand_color, 26)
	user.data_stream_fx(T, hand_color, 9)
	user.cyber_shake(4, 8)
	user.lens_kick(1.9, 10)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, hand_color, 4, 6)
		R.cyber_ring(T, "#ffffff", 12, 16)
	sound_to(user, sound('sound/machines/warning-buzzer.ogg', volume = 25))
	cyber_malfunction_fx(target, hand_color)
	addtimer(new Callback(src, PROC_REF(strike), target, T, A), CYBER_PROTOCOL_WINDUP)

/singleton/cyber_script/protocol/proc/strike(obj/O, turf/T, area/A)
	if (!QDELETED(O))
		fire(O, get_turf(O) || T, A)

/singleton/cyber_script/protocol/proc/fire(obj/O, turf/T, area/A)
	return

/// Живые люди и звери отсека.
/proc/cyber_area_mobs(area/A)
	. = list()
	for (var/mob/living/M in GLOB.alive_mobs)
		if (get_area(M) == A && M.stat != DEAD)
			. += M


// ---------------------------------------------------------------------------
// INSIGHT
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/insight
	name = "INSIGHT"
	desc = "Protocol. Needs a hacked APC or console. Every lamp of the compartment goes off like a flashbang."
	command = "insight"
	hand = "hand_insight"
	usage = "insight &lt;NID&gt;"
	title = "LET THERE BE LIGHT"
	hosts = list(/obj/machinery/power/apc, /obj/machinery/computer)
	host_name = "an APC or a console"
	hand_color = "#fff6c8"
	source = {"/* INSIGHT - protocol, one-shot.
 * Dumps the whole lighting bus into the lamps at once.
 *   insight <NID>     hacked APC or console
 * Every working lamp of the compartment bursts like a flashbang.
 * Covered eyes and ears help. Your own body is not exempt.
 */
for (l = area->lamps; l; l = l->next) l->power = INT_MAX;"}

/singleton/cyber_script/protocol/insight/fire(obj/O, turf/T, area/A)
	var/list/lamps = list()
	for (var/obj/machinery/light/L in A)
		if (L.on && L.get_status() == LIGHT_OK)
			lamps += L
	var/list/struck = list()             // человек -> ближайшая к нему лампа: одна вспышка на человека
	for (var/obj/machinery/light/L in lamps)
		var/turf/LT = get_turf(L)
		new /obj/effect/smoke/illumination(LT, 5, CYBER_FLASH_RANGE + 2, 1, "#ffffff")
		cyber_sparks(L, 2)
		for (var/mob/living/carbon/M in viewers(CYBER_FLASH_RANGE, LT))
			if (!struck[M] || get_dist(M, LT) < get_dist(M, struck[M]))
				struck[M] = LT
	if (!length(lamps))
		return
	var/obj/item/grenade/flashbang/bomb = new (T)
	bomb.set_invisibility(INVISIBILITY_ABSTRACT)
	for (var/mob/living/carbon/M in struck)
		bomb.forceMove(struck[M])        // звук и сила вспышки -- от лампы над головой
		bomb.bang(struck[M], M)
	qdel(bomb)
	for (var/obj/machinery/light/L in lamps)
		if (prob(35))
			L.broken()


// ---------------------------------------------------------------------------
// FRIENDSHIP
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/friendship
	name = "FRIENDSHIP"
	desc = "Protocol. Needs a hacked APC. Arcs the whole cell into whoever stands closest to it. The fuller the cell, the warmer the hug."
	command = "friendship"
	hand = "hand_friendship"
	usage = "friendship &lt;NID&gt;"
	title = "REACHING OUT"
	hand_color = "#7ad8ff"
	source = {"/* FRIENDSHIP - protocol, one-shot.
 * Shorts the cell of a power node to the nearest warm body.
 *   friendship <NID>  hacked APC
 * Reach: seven metres, line of sight. The cell is left empty.
 */
body = nearest(apc, 7); arc(apc->cell, body); apc->cell->charge = 0;"}

/singleton/cyber_script/protocol/friendship/denial(obj/O, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || cell.charge < 100)
		return "[name]: the cell is flat, there is nothing to share."

/singleton/cyber_script/protocol/friendship/fire(obj/O, turf/T, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell)
		return
	var/mob/living/victim
	for (var/mob/living/M in view(7, T))
		if (M.stat != DEAD && (!victim || get_dist(T, M) < get_dist(T, victim)))
			victim = M
	var/share = cell.percent() / 100
	cell.charge = 0
	P.flicker_lighting(6)
	P.update_channels()
	P.update_icon()
	cyber_sparks(P, 6)
	playsound(T, 'sound/magic/lightning_bolt.ogg', 90, TRUE)
	if (!victim)
		return
	T.Beam(victim, "b_beam", time = 8)
	victim.visible_message(SPAN_DANGER("An arc leaps from \the [P] and embraces [victim]!"), SPAN_DANGER("An arc leaps from \the [P] and embraces you!"))
	if (iscarbon(victim))
		victim.electrocute_act(round(25 + 45 * share), P)
		victim.Weaken(4)
	else
		victim.apply_damage(round(25 + 45 * share), DAMAGE_BURN)
	victim.throw_at(get_edge_target_turf(victim, get_dir(T, victim) || pick(GLOB.cardinal)), 3, 2)


// ---------------------------------------------------------------------------
// ICARUS
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/icarus
	name = "ICARUS"
	desc = "Protocol. Needs a hacked APC. Switches the compartment's gravity off for eight seconds, then back on, all at once."
	command = "icarus"
	hand = "hand_icarus"
	usage = "icarus &lt;NID&gt;"
	title = "UP WE GO"
	hand_color = "#ffb45a"
	source = {"/* ICARUS - protocol, one-shot.
 *   icarus <NID>      hacked APC
 * Local gravity plates go to zero for eight seconds.
 * Then everybody lands. Magboots keep their owner on the floor.
 */
plates->g = 0; sleep(8); plates->g = 3 * G;"}

/singleton/cyber_script/protocol/icarus/denial(obj/O, area/A)
	if (!A.has_gravity)
		return "[name]: there is no gravity to take away."

/singleton/cyber_script/protocol/icarus/fire(obj/O, turf/T, area/A)
	A.gravitychange(FALSE)
	playsound(T, 'sound/effects/EMPulse.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		if (!M.Check_Shoegrip())
			to_chat(M, SPAN_DANGER("The deck lets go of you!"))
			M.throw_at(get_edge_target_turf(M, pick(GLOB.alldirs)), rand(1, 3), 1)
	addtimer(new Callback(src, PROC_REF(land), A, T), CYBER_ICARUS_TIME)

/singleton/cyber_script/protocol/icarus/proc/land(area/A, turf/T)
	A.gravitychange(TRUE)
	playsound(T, 'sound/effects/bang.ogg', 80, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		if (M.Check_Shoegrip())
			continue
		to_chat(M, SPAN_DANGER("Gravity comes back three times over and slams you into the deck!"))
		M.apply_damage(rand(12, 20), DAMAGE_BRUTE, pick(BP_ALL_LIMBS))
		M.Weaken(4)
		if (M.client)
			shake_camera(M, 6, 2)


// ---------------------------------------------------------------------------
// GENEROSITY
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/generosity
	name = "GENEROSITY"
	desc = "Protocol. Needs a hacked APC. Every vending machine of the compartment empties itself into the nearest person, one item at a time."
	command = "generosity"
	hand = "hand_generosity"
	usage = "generosity &lt;NID&gt;"
	title = "EVERYTHING MUST GO"
	hand_color = "#8fe02d"
	source = {"/* GENEROSITY - protocol, one-shot.
 *   generosity <NID>  hacked APC
 * Vendors of the compartment give their stock away, with force.
 * No vendors, no gifts: the protocol refuses to run.
 */
while (stock > 0) throw(stock--, nearest_customer);"}

/singleton/cyber_script/protocol/generosity/proc/vendors(area/A)
	. = list()
	for (var/obj/machinery/vending/V in A)
		if (V.operable())
			. += V

/singleton/cyber_script/protocol/generosity/denial(obj/O, area/A)
	if (!length(vendors(A)))
		return "[name]: no working vendors in that compartment."

/singleton/cyber_script/protocol/generosity/fire(obj/O, turf/T, area/A)
	for (var/obj/machinery/vending/V in vendors(A))
		cyber_malfunction_fx(V, hand_color)
		V.audible_message(SPAN_CLASS("game say", "<b>\The [V]</b> beeps, \"Today everything is free!\""))
		for (var/i = 1 to 14)
			addtimer(new Callback(V, TYPE_PROC_REF(/obj/machinery/vending, cyber_gift)), i * 5 + rand(0, 3))

/obj/machinery/vending/proc/cyber_gift()
	if (operable() && throw_item())
		playsound(src, 'sound/effects/metalhit.ogg', 30, TRUE)


// ---------------------------------------------------------------------------
// HOSPITALITY
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/hospitality
	name = "HOSPITALITY"
	desc = "Protocol. Needs a hacked airlock or APC. All airlocks around the compartment slam shut and bolt for forty-five seconds, safeties off."
	command = "hospitality"
	hand = "hand_hospitality"
	usage = "hospitality &lt;NID&gt;"
	title = "STAY A WHILE"
	hosts = list(/obj/machinery/power/apc, /obj/machinery/door/airlock)
	host_name = "an airlock or an APC"
	hand_color = "#ff8a3a"
	source = {"/* HOSPITALITY - protocol, one-shot.
 *   hospitality <NID> hacked airlock or APC
 * Every airlock in or next to the compartment closes and bolts.
 * Sensors are ignored: whoever stands in a doorway regrets it.
 * The bolts let go in forty-five seconds.
 */
for (d = doors; *d; d++) { slam(*d); bolt(*d); }"}

/singleton/cyber_script/protocol/hospitality/fire(obj/O, turf/T, area/A)
	var/list/doors = list()
	for (var/turf/F in A)                 // двери самого отсека и те, что стоят на его границе
		var/obj/machinery/door/airlock/D = cyber_gates[F]
		if (D)
			doors |= D
		for (var/dir in GLOB.cardinal)
			D = cyber_gates[get_step(F, dir)]
			if (D)
				doors |= D
	for (var/obj/machinery/door/airlock/D in doors)
		if (QDELETED(D) || D.locked)
			continue
		D.cyber_slam(CYBER_HOLD_TIME)

/obj/machinery/door/airlock/proc/cyber_slam(time)
	set waitfor = FALSE
	var/was_safe = safe
	safe = FALSE
	if (!density)
		close(TRUE)
	safe = was_safe
	if (QDELETED(src) || !lock(TRUE))
		return
	cyber_malfunction_fx(src, "#ff8a3a")
	addtimer(new Callback(src, PROC_REF(unlock), TRUE), time)


// ---------------------------------------------------------------------------
// CHOIR
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/choir
	name = "CHOIR"
	desc = "Protocol. Needs a hacked intercom. Every intercom within twelve metres screams in resonance: deafens and staggers whoever is near one."
	command = "choir"
	hand = "hand_choir"
	usage = "choir &lt;NID&gt;"
	title = "ALL TOGETHER NOW"
	hosts = list(/obj/item/device/radio/intercom)
	host_name = "an intercom"
	hand_color = "#c24dff"
	source = {"/* CHOIR - protocol, one-shot.
 *   choir <NID>       hacked intercom
 * Intercoms within twelve metres sing one note together.
 * Three metres from a speaker: deaf, dizzy, on the floor.
 */
tone(ALL_SPEAKERS, 3150, 140 /* dB */);"}

/singleton/cyber_script/protocol/choir/fire(obj/O, turf/T, area/A)
	var/list/hit = list()
	for (var/obj/item/device/radio/intercom/I in range(12, T))
		if (!I.on)
			continue
		cyber_malfunction_fx(I, hand_color, FALSE)
		playsound(I, 'sound/voice/shriek1.ogg', 90, FALSE)
		for (var/mob/living/carbon/M in hearers(3, get_turf(I)))
			hit |= M
	for (var/mob/living/carbon/M in hit)
		if (M.get_sound_volume_multiplier() < 0.2)
			to_chat(M, SPAN_WARNING("The intercoms scream; you feel it in your teeth."))
			continue
		to_chat(M, SPAN_DANGER("The intercoms scream in one voice. Something in your ears gives way!"))
		M.ear_damage += rand(10, 18)
		M.ear_deaf = max(M.ear_deaf, 20)
		M.mod_confused(12)
		M.Weaken(3)
		if (M.client)
			shake_camera(M, 15, 1)


// ---------------------------------------------------------------------------
// PARANOIA
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/paranoia
	name = "PARANOIA"
	desc = "Protocol. Needs a hacked camera. Whoever the camera sees starts seeing things too, for a minute and a half."
	command = "paranoia"
	hand = "hand_paranoia"
	usage = "paranoia &lt;NID&gt;"
	title = "WHAT WAS THAT"
	hosts = list(/obj/machinery/camera)
	host_name = "a camera"
	hand_color = "#a8b0ff"
	source = {"/* PARANOIA - protocol, one-shot.
 *   paranoia <NID>    hacked camera
 * The status lamp strobes on a frequency the brain cannot ignore.
 * Everyone in the frame hallucinates. The blind are safe.
 */
lamp->hz = 11.4; for (;;) blink(lamp);"}

/singleton/cyber_script/protocol/paranoia/fire(obj/O, turf/T, area/A)
	cyber_malfunction_fx(O, hand_color, FALSE)
	for (var/mob/living/carbon/M in viewers(7, T))
		if (M.stat || M.is_blind())
			continue
		to_chat(M, SPAN_WARNING("The little lamp on \the [O] blinks. You cannot look away for a second."))
		M.adjust_hallucination(90, 90)
		M.eye_blurry = max(M.eye_blurry, 5)


// ---------------------------------------------------------------------------
// WINTER
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/winter
	name = "WINTER"
	desc = "Protocol. Needs a hacked air alarm. Drops the air of the compartment to forty-five below zero in one breath."
	command = "winter"
	hand = "hand_winter"
	usage = "winter &lt;NID&gt;"
	title = "DRESS WARM"
	hosts = list(/obj/machinery/alarm)
	host_name = "an air alarm"
	hand_color = "#d8f4ff"
	source = {"/* WINTER - protocol, one-shot.
 *   winter <NID>      hacked air alarm
 * Every heat pump of the compartment runs backwards at once.
 * -45 C. The air itself stays breathable. Radiators win it back in time.
 */
setpoint = -45; while (temp > setpoint) pump(HEAT, OUT);"}

/singleton/cyber_script/protocol/winter/fire(obj/O, turf/T, area/A)
	var/list/done = list()
	for (var/turf/simulated/F in A)
		if (F.density)
			continue
		var/datum/gas_mixture/G = F.return_air()
		if (G && !done[G])
			done[G] = TRUE
			if (G.temperature > CYBER_WINTER_TEMP)
				G.temperature = CYBER_WINTER_TEMP
				G.update_values()
		if (prob(12))
			new /obj/effect/smoke/illumination(F, 30, 2, 0.4, "#bfe8ff")
	playsound(T, 'sound/effects/glass_crack1.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		to_chat(M, SPAN_DANGER("The vents inhale. Frost runs across the walls and your breath freezes in front of you!"))
		if (iscarbon(M))
			M.bodytemperature = max(M.bodytemperature - 40, 200)


// ---------------------------------------------------------------------------
// APPLAUSE
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/applause
	name = "APPLAUSE"
	desc = "Protocol. Needs a hacked console. The screens of the compartment burst one after another, starting with it. Bad place to sit."
	command = "applause"
	hand = "hand_applause"
	usage = "applause &lt;NID&gt;"
	title = "THANK YOU, THANK YOU"
	hosts = list(/obj/machinery/computer)
	host_name = "a console"
	hand_color = "#ff4a6a"
	source = {"/* APPLAUSE - protocol, one-shot.
 *   applause <NID>    hacked console
 * Screens of the compartment burst in a wave from the target.
 * Glass flies one metre. The consoles need new screens afterwards.
 */
for (d = 0; d < MAX; d++) clap(consoles_at(d));"}

/singleton/cyber_script/protocol/applause/fire(obj/O, turf/T, area/A)
	for (var/obj/machinery/computer/C in A)
		if (C.operable())
			addtimer(new Callback(C, TYPE_PROC_REF(/obj/machinery/computer, cyber_burst)), 1 + get_dist(T, C) * 3)

/obj/machinery/computer/proc/cyber_burst()
	if (QDELETED(src) || !operable())
		return
	visible_message(SPAN_DANGER("The screen of \the [src] bursts!"))
	playsound(src, 'sound/effects/Glassbr1.ogg', 80, TRUE)
	cyber_sparks(src, 5)
	set_broken(TRUE)
	for (var/mob/living/M in range(1, get_turf(src)))
		M.apply_damage(rand(12, 20), DAMAGE_BRUTE, pick(BP_ALL_LIMBS), DAMAGE_FLAG_SHARP)
		M.flash_eyes()

#undef CYBER_PROTOCOL_WINDUP
#undef CYBER_FLASH_RANGE
#undef CYBER_ICARUS_TIME
#undef CYBER_HOLD_TIME
#undef CYBER_WINTER_TEMP
