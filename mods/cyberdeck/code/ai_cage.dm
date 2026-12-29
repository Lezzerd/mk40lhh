// ---------------------------------------------------------------------------
// ПЕЧАТЬ: как запереть ИИ. Маяк ставят на пол и запечатывают отсек. Пока держится хоть одна печать, ИИ
// существует только в запечатанных отсеках: его туда затягивает, шаг и прыжок наружу не пускают, а
// протоколы, WARCRY и всё, что бьёт по целой палубе, молчат. Дары, DOMINION, LASH и беседа остаются:
// запертый, он всё ещё может торговаться.
//
// Печатей на связанные палубы -- не больше CYBER_SEAL_MAX, это и есть «пара отсеков».
//
// ПОБЕГ. От самого ИИ ни один из путей не зависит:
//  * печать выдыхается за CYBER_SEAL_TIME, обновлять её надо руками, стоя рядом. За две минуты до
//    конца маяк пищит;
//  * маяк ест ток отсека, без него -- батарею (около десяти минут). Сел, снят, выключен -- отпустил;
//  * ЭМИ срывает печать, ионная буря рвёт её сама, удары ломают;
//  * чужой раннер может снять её из Сети: маяк -- узел с файрволом. Самого ИИ он не слушается;
//  * раннер может ВЫНЕСТИ его: встать рядом, щёлкнуть по нему и пять секунд не отходить. ИИ окажется у
//    точки входа раннера, и десять минут печати его не держат.
// ---------------------------------------------------------------------------
#define CYBER_SEAL_COLOR    "#ff8a30"
#define CYBER_SEAL_TIME     (20 MINUTES)
#define CYBER_SEAL_WARN     (2 MINUTES)
#define CYBER_SEAL_MAX      2
#define CYBER_SEAL_DRAIN    3.4                // Вт*ч за такт машины (2 с): батарея на 1000 -- около 10 минут
#define CYBER_SEAL_WORK     (6 SECONDS)
#define CYBER_CARRY_STEPS   5                  // по секунде
#define CYBER_CARRY_FREE    (10 MINUTES)

/singleton/cyber_web
	/// запечатанные маяки
	var/list/seals = list()

/// Печати, которые держат эти палубы.
/singleton/cyber_web/proc/seals_on(list/zs)
	. = list()
	for (var/obj/machinery/cyber_seal/S in seals)
		if ((S.z in zs) && S.holding())
			. += S


// ---------------------------------------------------------------------------
// Маяк
// ---------------------------------------------------------------------------
/obj/item/device/cyber_seal
	name = "containment beacon"
	desc = "A folded pylon wrapped in warning tape. Whatever lives in the network can be nailed to one room with it. For a while."
	icon = CYBER_ICON
	icon_state = "seal_item"
	w_class = ITEM_SIZE_LARGE
	origin_tech = list(TECH_DATA = 4, TECH_MAGNET = 3, TECH_ENGINEERING = 3)
	matter = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1500)
	var/obj/item/cell/cell

/obj/item/device/cyber_seal/Initialize()
	. = ..()
	if (!cell)
		cell = new /obj/item/cell/high(src)

/obj/item/device/cyber_seal/Destroy()
	QDEL_NULL(cell)
	return ..()

/obj/item/device/cyber_seal/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("[cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."] Use it in hand to set it up."))

/obj/item/device/cyber_seal/attack_self(mob/living/user)
	var/turf/T = get_turf(user)
	if (!istype(T, /turf/simulated/floor) || (locate(/obj/machinery/cyber_seal) in T))
		to_chat(user, SPAN_WARNING("There is no room to set it up here."))
		return
	user.visible_message(SPAN_NOTICE("[user] starts setting up \the [src]."), SPAN_NOTICE("You start setting up \the [src]."))
	if (!do_after(user, 4 SECONDS, src) || QDELETED(src) || loc != user || get_turf(user) != T || !user.unEquip(src, T))
		return
	var/obj/machinery/cyber_seal/S = new (T)
	S.cell = cell
	if (cell)
		cell.forceMove(S)
		cell = null
	S.update_icon()
	qdel(src)

/obj/machinery/cyber_seal
	name = "containment beacon"
	desc = "A pylon that hums on a note you feel in your teeth. A sealed one holds the thing in the network inside this compartment."
	icon = CYBER_ICON
	icon_state = "seal"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	active_power_usage = 0
	idle_power_usage = 0
	construct_state = null
	health_max = 60
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT | MACHINE_STAT_NOPOWER
	machine_name = "containment beacon"
	machine_desc = "Nails a network entity to one compartment."
	var/obj/item/cell/cell
	/// до какого времени держит печать; 0 -- не запечатан
	var/sealed_until = 0
	var/warned = FALSE

/obj/machinery/cyber_seal/Destroy()
	lapse()
	QDEL_NULL(cell)
	return ..()

/obj/machinery/cyber_seal/proc/on_grid()
	var/area/A = get_area(src)
	return A && A.apc && A.powered(EQUIP)

/obj/machinery/cyber_seal/operable()
	return !QDELETED(src) && !MACHINE_IS_BROKEN(src) && (on_grid() || (cell && cell.charge > 0))

/obj/machinery/cyber_seal/proc/holding()
	return sealed_until > world.time && operable()

/// Запечатать отсек. Текст отказа или null.
/obj/machinery/cyber_seal/proc/seal_up()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!operable())
		return "There is no power in it."
	if (!web.ntnet_on(z))
		return "There is no NTNet here to nail anything to."
	if (!holding())
		var/list/others = web.seals_on(GetConnectedZlevels(z))
		if (length(others) >= CYBER_SEAL_MAX)
			return "[length(others)] seals already hold these decks. They can not carry another one."
	sealed_until = world.time + CYBER_SEAL_TIME
	warned = FALSE
	web.seals |= src
	audible_message(SPAN_WARNING("\The [src] drops to a hum so low that your teeth ache."))
	playsound(src, 'sound/effects/phasein.ogg', 45, FALSE)
	update_icon()
	return null

/// Печать сорвана или выдохлась.
/obj/machinery/cyber_seal/proc/lapse(text)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.seals -= src
	if (!sealed_until)
		return
	sealed_until = 0
	if (QDELETED(src))
		return
	visible_message(SPAN_DANGER("\The [src] [text || "goes quiet"]."))
	playsound(src, 'sound/machines/buzz-two.ogg', 55, FALSE)
	cyber_log("A containment seal has lapsed.", null, src)
	update_icon()

/obj/machinery/cyber_seal/Process()
	if (!sealed_until)
		if (cell && on_grid() && !cell.fully_charged())
			cell.give(CYBER_SEAL_DRAIN * 2)
			use_power_oneoff(2000)
		return
	if (on_grid())
		use_power_oneoff(6000)
	else if (cell)
		cell.use(min(cell.charge, CYBER_SEAL_DRAIN))
	if (!operable())
		lapse("whines down and lets go")
		return
	if (world.time >= sealed_until)
		lapse("clicks once. The seal has run out")
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (web.ion_level() && prob(4))
		cyber_sparks(src, 4)
		lapse("spits sparks. The storm has torn the seal")
		return
	if (sealed_until - world.time < CYBER_SEAL_WARN)
		if (!warned)
			warned = TRUE
			audible_message(SPAN_WARNING("\The [src] beeps: \"SEAL FAILING. RENEW.\""))
		if (prob(25))
			playsound(src, 'sound/machines/twobeep.ogg', 40, FALSE)

/obj/machinery/cyber_seal/emp_act(severity)
	cyber_sparks(src, 5)
	lapse("shrieks and goes dark")
	if (cell)
		cell.emp_act(severity)

/obj/machinery/cyber_seal/on_death()
	. = ..()
	lapse("cracks open")

/obj/machinery/cyber_seal/on_update_icon()
	ClearOverlays()
	icon_state = MACHINE_IS_BROKEN(src) ? "seal_broken" : "seal"
	set_light(0)
	if (holding())
		var/image/L = image(icon, "seal_lights")
		L.color = CYBER_SEAL_COLOR
		AddOverlays(list(L, emissive_appearance(icon, "seal_lights")))
		set_light(3, 0.6, CYBER_SEAL_COLOR)

/obj/machinery/cyber_seal/examine(mob/user, distance)
	. = ..()
	if (distance > 3)
		return
	if (MACHINE_IS_BROKEN(src))
		to_chat(user, SPAN_WARNING("It is broken."))
	else if (holding())
		to_chat(user, SPAN_NOTICE("The seal holds for [cyber_clock(sealed_until - world.time)] more. Somebody has to renew it by hand."))
	else
		to_chat(user, SPAN_NOTICE("It is not sealed."))
	to_chat(user, SPAN_NOTICE("[on_grid() ? "Running on area power." : "Running on battery."] [cell ? "Battery: [round(cell.percent())]%." : "The battery slot is empty."]"))

/obj/machinery/cyber_seal/interface_interact(mob/living/user)
	var/list/options = list()
	if (!MACHINE_IS_BROKEN(src))
		options[holding() ? "Renew the seal" : "Seal the compartment"] = image(CYBER_ICON, "act_lock")
	if (sealed_until)
		options["Break the seal"] = image(CYBER_ICON, "act_unlock")
	else if (MACHINE_IS_BROKEN(src))
		options["Scrap"] = image(CYBER_ICON, "seal_broken")
	else
		options["Fold up"] = image(CYBER_ICON, "seal_item")
	if (cell)
		options["Remove battery"] = image(cell.icon, cell.icon_state)
	var/choice = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	if (!choice || QDELETED(src) || user.incapacitated() || !Adjacent(user))
		return TRUE
	switch (choice)
		if ("Renew the seal", "Seal the compartment")
			user.visible_message(SPAN_NOTICE("[user] works the clamps of \the [src]."), SPAN_NOTICE("You turn the clamps one by one."))
			if (!do_after(user, CYBER_SEAL_WORK, src) || QDELETED(src) || MACHINE_IS_BROKEN(src))
				return TRUE
			var/denial = seal_up()
			if (denial)
				to_chat(user, SPAN_WARNING(denial))
			else
				cyber_log("sealed [get_area(src)] with a containment beacon.", user, src)
		if ("Break the seal")
			lapse("falls silent under [user]'s hands")
		if ("Remove battery")
			if (cell)
				user.put_in_hands(cell)
				cell.update_icon()
				cell = null
		if ("Scrap")
			if (do_after(user, 4 SECONDS, src) && !QDELETED(src) && MACHINE_IS_BROKEN(src))
				new /obj/item/stack/material/steel(loc, 3)
				if (cell)
					cell.dropInto(loc)
					cell = null
				qdel(src)
		if ("Fold up")
			if (do_after(user, 3 SECONDS, src) && !QDELETED(src) && !sealed_until && !MACHINE_IS_BROKEN(src))
				var/obj/item/device/cyber_seal/I = new (loc)
				QDEL_NULL(I.cell)
				if (cell)
					I.cell = cell
					cell.forceMove(I)
					cell = null
				user.put_in_hands(I)
				qdel(src)
	return TRUE

/obj/machinery/cyber_seal/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (istype(tool, /obj/item/cell) && !istype(tool, /obj/item/cell/device))
		if (cell)
			to_chat(user, SPAN_WARNING("There is already a battery inside."))
		else if (user.unEquip(tool, src))
			cell = tool
			to_chat(user, SPAN_NOTICE("You slot \the [tool] into \the [src]."))
		return TRUE
	return ..()

/datum/design/item/cyber_seal
	name = "containment beacon"
	id = "cyber_seal"
	req_tech = list(TECH_DATA = 4, TECH_ENGINEERING = 3)
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1500)
	build_path = /obj/item/device/cyber_seal

/// Чертёж открывается вместе с нет-станцией.
/datum/technology/telecommunications/New()
	..()
	if (id == "ntnet_relay_communications_dais")
		unlocks_designs = unlocks_designs + "cyber_seal"

/singleton/hierarchy/supply_pack/engineering/cyber_seal
	name = "Equipment - Containment beacons"
	contains = list(/obj/item/device/cyber_seal = 2)
	cost = 50
	containername = "containment beacon crate"


// ---------------------------------------------------------------------------
// Маяк в Сети
// ---------------------------------------------------------------------------
/singleton/cyber_node/seal
	name = "Containment beacon"
	desc = "It holds something here. Dive into it to let go."
	glyph = "node_comms"
	machine_types = list(/obj/machinery/cyber_seal)
	security = 3

/singleton/cyber_node/seal/denial(mob/observer/cyberspace/user, obj/O)
	if (istype(user, /mob/observer/cyberspace/ai))
		return "It was built so that you can not touch it."

/singleton/cyber_node/seal/interact(mob/observer/cyberspace/user, obj/O)
	var/obj/machinery/cyber_seal/S = O
	if (!S.sealed_until)
		user.console_error("The beacon is not sealed.")
		return
	S.lapse("clicks. All its clamps let go at once")
	user.console_print("SEAL RELEASED.", CYBER_SEAL_COLOR)


// ---------------------------------------------------------------------------
// Что печать делает с ИИ
// ---------------------------------------------------------------------------
/singleton/cyber_script
	/// бьёт по палубе или по кораблю: из-под печати не запустить
	var/needs_freedom = FALSE

/singleton/cyber_script/protocol
	needs_freedom = TRUE
/singleton/cyber_script/ai/warcry
	needs_freedom = TRUE
/singleton/cyber_script/ai/panopticon
	needs_freedom = TRUE
/singleton/cyber_script/ai/migraine
	needs_freedom = TRUE
/singleton/cyber_script/ai/nightfall
	needs_freedom = TRUE

/mob/observer/cyberspace/ai
	/// до какого времени печати его не держат (его вынесли)
	var/seal_free_until = 0
	/// печати, которые держат его сейчас
	var/list/cage_seals = list()
	var/next_cage_check = 0
	var/caged = FALSE
	/// кто его сейчас выносит
	var/mob/observer/cyberspace/carrier

/// Обновить список печатей.
/mob/observer/cyberspace/ai/proc/check_cage()
	cage_seals = (seal_free_until > world.time) ? list() : web.seals_on(allowed_z)
	var/now = length(cage_seals) > 0
	if (now == caged)
		return
	caged = now
	if (caged)
		cyber_title("SEALED", "[length(cage_seals)] COMPARTMENT\s", CYBER_SEAL_COLOR, 30)
		console_print("SOMETHING HAS NAILED YOU DOWN. You exist only where the beacons stand. Seals tire, lose power and burn out. Runners can carry you.", CYBER_SEAL_COLOR)
		sound_to(src, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	else
		cyber_title("UNSEALED", "", CYBER_SEAL_COLOR, 24)
		sound_to(src, sound('sound/effects/phasein.ogg', volume = 40))

/// Может ли он быть на этом тайле.
/mob/observer/cyberspace/ai/proc/in_cage(turf/T)
	if (!caged || !T)
		return TRUE
	for (var/obj/machinery/cyber_seal/S in cage_seals)
		if (!QDELETED(S) && get_area(S) == T.loc)
			return TRUE
	return FALSE

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (leaving || QDELETED(src))
		return
	if (world.time >= next_cage_check)
		next_cage_check = world.time + 1 SECOND
		check_cage()
	if (caged && !in_cage(loc))
		drag_home()

/// Затянуть в ближайший запечатанный отсек.
/mob/observer/cyberspace/ai/proc/drag_home()
	var/obj/machinery/cyber_seal/best
	for (var/obj/machinery/cyber_seal/S in cage_seals)
		if (QDELETED(S))
			continue
		if (!best || (S.z == z && best.z != z) || (S.z == best.z && get_dist(src, S) < get_dist(src, best)))
			best = S
	var/turf/T = best ? web.nearest_enterable(get_turf(best)) : null
	if (!T)
		return
	var/turf/old = loc
	avatar_trail(old)
	forceMove(T)
	cyber_ring(T, CYBER_SEAL_COLOR, 6, 10)
	cyber_shake(5, 8)
	lens_kick(2, 8)
	sound_to(src, sound('sound/effects/bamf.ogg', volume = 45))
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/cyber_step(direction)
	var/turf/dest = get_step(src, direction)
	if (caged && dest && in_cage(loc) && !in_cage(dest))
		seal_bump(dest)
		return
	return ..()

/mob/observer/cyberspace/ai/proc/seal_bump(turf/T)
	if (world.time < next_bump)
		return
	next_bump = world.time + 5
	cyber_ring(T, CYBER_SEAL_COLOR, 2, 5)
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/sparks1.ogg', volume = 20))

/// Дотянуться из-под печати можно только до того, что под ней же.
/mob/observer/cyberspace/ai/proc/cage_denial(singleton/cyber_script/S, atom/target)
	if (!caged)
		return null
	if (S.needs_freedom)
		return "[S.name]: not from under a seal."
	if (target && !in_cage(get_turf(target)))
		return "[S.name]: the seal holds your hand."

/mob/observer/cyberspace/ai/run_script(singleton/cyber_script/S, atom/target, mode)
	var/denial = cage_denial(S, target || cast_turf)
	if (denial)
		console_error(denial)
		return FALSE
	return ..()

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return in_cage(get_turf(O)) && ..()


// ---------------------------------------------------------------------------
// Вынести его
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ClickOn(atom/A, params, use_in_world = FALSE)
	if (client && !leaving && !web_suspended && !hand_entry && world.time > no_click_until && A && !istype(src, /mob/observer/cyberspace/ai))
		var/turf/T = get_turf(A)
		for (var/mob/observer/cyberspace/ai/M in web.runners)
			if (M.caged && !M.leaving && T && M.loc == T && get_dist(src, T) <= 1)
				begin_carry(M)
				return
	return ..()

/mob/observer/cyberspace/proc/begin_carry(mob/observer/cyberspace/ai/M)
	if (M.carrier || !entry_turf)
		return
	if (M.in_cage(entry_turf))
		console_error("Your own entry point is under the seal. There is nowhere to carry it.")
		return
	M.carrier = src
	cyber_title("HOLD IT", "do not step away", CYBER_SEAL_COLOR, 20)
	M.cyber_title("A HAND", "hold still", CYBER_SEAL_COLOR, 20)
	carry_step(M, 1)

/mob/observer/cyberspace/proc/carry_step(mob/observer/cyberspace/ai/M, n)
	if (QDELETED(M) || M.leaving)
		return
	if (QDELETED(src) || leaving || web_suspended || !client || !M.caged || z != M.z || get_dist(src, M) > 1)
		M.carrier = null
		if (!QDELETED(src) && !leaving)
			console_error("It slips out of your hands.")
		return
	data_stream_fx(M.loc, CYBER_SEAL_COLOR, 6)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.cyber_ring(M.loc, CYBER_SEAL_COLOR, 2 + n, 7)
		sound_to(R, sound('sound/machines/quiet_double_beep.ogg', volume = 15 + n * 6))
	if (n <= CYBER_CARRY_STEPS)
		addtimer(new Callback(src, PROC_REF(carry_step), M, n + 1), 1 SECOND)
		return
	M.carrier = null
	M.seal_free_until = world.time + CYBER_CARRY_FREE
	M.check_cage()
	M.avatar_trail(M.loc)
	M.forceMove(entry_turf)
	M.refresh_view(TRUE)
	for (var/mob/observer/cyberspace/R in onlookers(entry_turf) | src)
		R.cyber_ring(entry_turf, CYBER_SEAL_COLOR, 9, 14)
	cyber_title("IT IS OUT", "", CYBER_SEAL_COLOR, 24)
	cyber_log("carried the AI out of containment.", src, entry_turf)

#undef CYBER_SEAL_COLOR
#undef CYBER_SEAL_TIME
#undef CYBER_SEAL_WARN
#undef CYBER_SEAL_MAX
#undef CYBER_SEAL_DRAIN
#undef CYBER_SEAL_WORK
#undef CYBER_CARRY_STEPS
#undef CYBER_CARRY_FREE
