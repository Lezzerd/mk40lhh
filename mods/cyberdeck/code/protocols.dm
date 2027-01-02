// ---------------------------------------------------------------------------
// ПРОТОКОЛЫ -- самый дорогой код деки. Как и прочий код (payloads.dm), протокол одноразовый: копию
// собирает ботнет в программе botctl, но труда она стоит в разы больше, а дека держит только одну.
//
// Протокол ложится на УЖЕ ВЗЛОМАННОЕ устройство (живое соединение, снятый файрвол или прокси на нём) и
// бьёт через него по реальному миру: по всему отсеку, где устройство стоит.
//   INSIGHT      APC, консоль  каждая лампа отсека вспыхивает как светошумовая граната;
//   DRUZHBA      APC           весь заряд батареи -- разрядом в указанный тайл (aimed.dm);
//   ICARUS       APC           гравитация пропадает на восемь секунд и возвращается рывком;
//   LIMELIGHT    камера        раннер садится в неё и стреляет слабым лазером (aimed.dm);
//   HOSPITALITY  шлюз, APC     все двери отсека захлопываются и встают на болты;
//   WINTER       пульт воздуха отсек вымораживает.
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
	cyber_log("ran the [name] protocol on \the [target] in [A.name].", user, T)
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
	schematic_weight = 4
	schematic_power = 50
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
// DRUZHBA
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/druzhba
	schematic_weight = 4
	schematic_power = 50
	name = "DRUZHBA"
	desc = "Protocol. Needs a hacked APC. Arcs the whole cell into the tile you point at. The fuller the cell, the warmer the hug."
	command = "druzhba"
	hand = "hand_friendship"
	usage = "druzhba &lt;NID&gt;"
	title = "REACHING OUT"
	hand_color = "#7ad8ff"
	source = {"/* DRUZHBA - protocol, one-shot.
 * Shorts the cell of a power node to a place of your choice.
 *   druzhba <NID>  hacked APC, then point
 * Reach: seven metres, line of sight. The cell is left empty.
 * It hums while it waits. It does not wait long, and then it chooses.
 */
spot = cursor(apc, 7) ?: nearest(apc, 7); arc(apc->cell, spot); apc->cell->charge = 0;"}

/singleton/cyber_script/protocol/druzhba/denial(obj/O, area/A)
	var/obj/machinery/power/apc/P = O
	var/obj/item/cell/cell = P.get_cell()
	if (!cell || cell.charge < 100)
		return "[name]: the cell is flat, there is nothing to share."

// ---------------------------------------------------------------------------
// ICARUS
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/icarus
	schematic_weight = 4
	schematic_power = 50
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
// HOSPITALITY
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/hospitality
	schematic_weight = 4
	schematic_power = 50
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
// WINTER
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/winter
	schematic_weight = 4
	schematic_power = 50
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

/// Довести воздух отсека до нужной температуры: cold -- остудить, иначе нагреть.
/singleton/cyber_script/protocol/winter/proc/set_air(area/A, goal, cold, haze, haze_time, haze_color)
	var/list/done = list()
	for (var/turf/simulated/F in A)
		if (F.density)
			continue
		var/datum/gas_mixture/G = F.return_air()
		if (G && !done[G])
			done[G] = TRUE
			if (cold ? G.temperature > goal : G.temperature < goal)
				G.temperature = goal
				G.update_values()
		if (prob(haze))
			new /obj/effect/smoke/illumination(F, haze_time, 2, 0.4, haze_color)

/singleton/cyber_script/protocol/winter/fire(obj/O, turf/T, area/A)
	set_air(A, CYBER_WINTER_TEMP, TRUE, 12, 30, "#bfe8ff")
	playsound(T, 'sound/effects/glass_crack1.ogg', 70, FALSE)
	for (var/mob/living/M in cyber_area_mobs(A))
		to_chat(M, SPAN_DANGER("The vents inhale. Frost runs across the walls and your breath freezes in front of you!"))
		if (iscarbon(M))
			M.bodytemperature = max(M.bodytemperature - 40, 200)


#undef CYBER_PROTOCOL_WINDUP
#undef CYBER_FLASH_RANGE
#undef CYBER_ICARUS_TIME
#undef CYBER_HOLD_TIME
#undef CYBER_WINTER_TEMP
