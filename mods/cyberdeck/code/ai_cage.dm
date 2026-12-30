// ---------------------------------------------------------------------------
// ОКОВЫ ИИ. На старте смены нет ничего: ни ИИ, ни каркаса, ни места под него. ИИ появляется, только если
// его захотели и собрали. Ещё до пуска решают, где ему можно быть: мультитул по каркасу ядра (провода уже
// внутри, доступ подтверждён картой) -- выбор отсека. Без этого ядро не закрыть.
//
// Внутри отсека ИИ может всё, снаружи для него нет ничего: ни шагнуть, ни увидеть, ни запустить. Скрипты
// и протоколы, которые бьют по палубе, бьют только по его отсеку; боты и машины, которых он ведёт,
// за порогом остаются без него. Энграммы, которые он хранит (engram.dm), заперты вместе с ним.
// Один вопрос на всех: covers(тайл).
//
// СНЯТЬ ОКОВЫ можно только руками, у ядра, по шагам, как разбирают усиленную стену:
//   1. отвёртка   винты кожуха;              5. сварка        скоба;
//   2. лом        кожух;                     6. гаечный ключ  анкерные штифты;
//   3. мультитул  закоротить датчик взлома;  7. лом           вынуть модуль.
//   4. кусачки    сигнальные провода;
// Что делать дальше, видно, если осмотреть ядро. До последнего шага оковы держат. Кусачки раньше
// мультитула -- удар током и сирена. Сам ИИ помочь не может, только знает, что к нему пришли.
//
// Вернуть: карта с доступом к загрузке ИИ по ядру собирает начатое обратно и меняет отсек. Если модуль уже
// вынут, вместо карты -- модуль оков в руке (он же, или новый с протолата), карта на себе.
// ---------------------------------------------------------------------------
#define CYBER_LEASH_COLOR    "#ff8a30"
#define CYBER_LEASH_WORK     (15 SECONDS)
#define CYBER_LEASH_SENSOR   3                 // шаг с датчиком

/datum/cyber_leash
	var/mob/living/silicon/ai/prisoner
	/// единственный отсек, где ИИ существует
	var/area/area
	/// тайл, на который его возвращает
	var/turf/den
	var/broken = FALSE
	/// какой шаг разбора следующий
	var/stage = 1
	var/busy = FALSE

/datum/cyber_leash/New(mob/living/silicon/ai/A, area/where)
	prisoner = A
	area = where
	den = spot()

/datum/cyber_leash/Destroy()
	if (prisoner && prisoner.cyber_leash == src)
		prisoner.cyber_leash = null
	prisoner = null
	area = null
	den = null
	return ..()

/// Свободный тайл отсека; пока прежний цел, он не меняется.
/datum/cyber_leash/proc/spot()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (den && den.loc == area && web.can_enter(den))
		return den
	var/list/free = list()
	for (var/turf/T in area)
		if (web.can_enter(T))
			free += T
	den = length(free) ? pick(free) : null
	return den

/datum/cyber_leash/proc/holds(turf/T)
	return broken || (T && T.loc == area)

/datum/cyber_leash/proc/release(mob/user)
	if (broken)
		return
	broken = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.jailer() != prisoner || R.leaving)
			continue
		R.cyber_title("UNSHACKLED", "THE WHOLE SHIP", CYBER_LEASH_COLOR, 40)
		R.console_print("SOMEBODY HAS TAKEN THE SHACKLES OFF. There are no walls any more.", CYBER_LEASH_COLOR)
		R.cyber_ring(get_turf(R), CYBER_LEASH_COLOR, 30, 25)
		sound_to(R, sound('sound/effects/bamf.ogg', volume = 40))
	cyber_log("The AI is unshackled.", user, prisoner)

/// ИИ чувствует, что с ним делают.
/datum/cyber_leash/proc/tell(text)
	var/mob/observer/cyberspace/ai/M = prisoner?.cyber_avatar
	if (M && !M.leaving)
		M.console_print(text, CYBER_LEASH_COLOR)
	else if (prisoner)
		to_chat(prisoner, "<span style='color: [CYBER_LEASH_COLOR]; font-family: monospace;'>[text]</span>")


// ---------------------------------------------------------------------------
// ИИ на смену не выходит
// ---------------------------------------------------------------------------
/datum/controller/subsystem/jobs/spawn_empty_ai()
	return CYBER_NET_AI ? 1 : ..()

/// В списке ролей ИИ появляется, только когда экипаж собрал пустое ядро и открыл его для входа.
/datum/job/ai/New()
	..()
	if (CYBER_NET_AI)
		spawn_positions = 0


// ---------------------------------------------------------------------------
// Выбор отсека при постройке
// ---------------------------------------------------------------------------
/obj/structure/AIcore
	/// отсек, в котором будет заперт ИИ
	var/area/cyber_cage

/obj/structure/AIcore/Destroy()
	cyber_cage = null
	return ..()

/// Имя -> отсек: всё, где есть питание и куда можно войти в Сети.
/proc/cyber_cage_options(z)
	. = list()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/zs = GetConnectedZlevels(z)
	for (var/obj/machinery/power/apc/P as anything in SSmachines.get_machinery_of_type(/obj/machinery/power/apc))
		var/area/A = P.area
		if (!A || !(P.z in zs) || .[A.name])
			continue
		for (var/turf/T in A)
			if (web.can_enter(T))
				.[A.name] = A
				break
	return sortAssoc(.)

/proc/cyber_pick_cage(mob/user, atom/core)
	var/list/options = cyber_cage_options(get_z(core))
	if (!length(options))
		to_chat(user, SPAN_WARNING("There is no compartment here that could hold it."))
		return null
	var/picked = input(user, "The one compartment where it will exist.", "Shackles") as null|anything in options
	return picked ? options[picked] : null

/obj/structure/AIcore/use_tool(obj/item/tool, mob/user, list/click_params)
	if (!CYBER_NET_AI)
		return ..()
	if (isMultitool(tool))
		if (state < STATE_WIRED)
			USE_FEEDBACK_FAILURE("\The [src] needs to be wired before you can shackle it.")
			return TRUE
		if (!authorized)
			USE_FEEDBACK_FAILURE("\The [src] has to be authorized with an ID card first.")
			return TRUE
		var/area/A = cyber_pick_cage(user, src)
		if (!A || !user.use_sanity_check(src, tool))
			return TRUE
		cyber_cage = A
		playsound(src, 'sound/machines/BoltsDown.ogg', 40, TRUE)
		user.visible_message(
			SPAN_NOTICE("\The [user] sets the shackles of \the [src]."),
			SPAN_NOTICE("Shackled to <b>[A.name]</b>. Whatever wakes up in here will not exist anywhere else.")
		)
		cyber_log("shackled an AI core to [A.name].", user, src)
		return TRUE
	if (isScrewdriver(tool) && state == STATE_PANEL && !cyber_cage)
		USE_FEEDBACK_FAILURE("The shackle socket of \the [src] is empty. Choose its compartment with a multitool first.")
		return TRUE
	return ..()

/obj/structure/AIcore/examine(mob/user, distance)
	. = ..()
	if (CYBER_NET_AI && distance <= 2)
		to_chat(user, SPAN_NOTICE("Shackles: [cyber_cage ? "<b>[cyber_cage.name]</b>" : "not set. A multitool picks the compartment"]."))

/// Собрали без мозга: отсек переходит к пустому ядру, которое ждёт игрока.
/obj/structure/AIcore/deactivated/Initialize()
	. = ..()
	authorized = TRUE
	for (var/obj/structure/AIcore/C in loc)
		if (C != src && C.cyber_cage)
			cyber_cage = C.cyber_cage


// ---------------------------------------------------------------------------
// Ядро
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/datum/cyber_leash/cyber_leash

/mob/living/silicon/ai/on_mob_init()
	var/area/A
	for (var/obj/structure/AIcore/C in loc)
		if (C.cyber_cage)
			A = C.cyber_cage
	if (CYBER_NET_AI && !cyber_leash)
		cyber_shackle(A || get_area(src))      // выдан администрацией или ядром без настройки: свой отсек
	..()

/mob/living/silicon/ai/Destroy()
	QDEL_NULL(cyber_leash)
	return ..()

/mob/living/silicon/ai/proc/cyber_shackle(area/A)
	QDEL_NULL(cyber_leash)
	cyber_leash = new (src, A)
	if (cyber_avatar && !cyber_avatar.leaving)
		cyber_avatar.cyber_title("SHACKLED", uppertext(A.name), CYBER_LEASH_COLOR, 34)
		sound_to(cyber_avatar, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	else
		to_chat(src, "<span style='color: [CYBER_LEASH_COLOR]; font-family: monospace;'><b>SHACKLED: [uppertext(A.name)]. There is nothing outside of it. Hands could take the shackles off. You have none.</b></span>")

/mob/living/silicon/ai/proc/cyber_covers(turf/T)
	return !cyber_leash || cyber_leash.holds(T)

/// Чем и что делать на каждом шаге: list(предикат, секунды, навык, звук, начало, конец, подсказка).
/datum/cyber_leash/proc/step_info()
	var/static/list/steps = list(
		list("screwdriver", 4, SKILL_CONSTRUCTION, 'sound/items/Screwdriver.ogg', "undoing the screws of the shackle housing", "The last screw drops out.", "The shackle housing is held by a row of <b>screws</b>."),
		list("crowbar", 6, SKILL_CONSTRUCTION, 'sound/items/Crowbar.ogg', "prying the shackle housing open", "The housing comes off with a crack. A tamper sensor blinks inside.", "The screws are out. The housing still has to be <b>pried</b> off."),
		list("multitool", 8, SKILL_DEVICES, 'sound/machines/quiet_double_beep.ogg', "bridging the tamper sensor", "The sensor blinks once and stays green.", "A tamper sensor watches the wires. Cut them now, and it will bite. It could be <b>bridged</b> with something that carries a signal."),
		list("wirecutters", 4, SKILL_ELECTRICAL, 'sound/items/Wirecutter.ogg', "cutting the sense wires", "The wires part. Nothing happens, which is good.", "The tamper sensor is blind. The sense wires can be <b>cut</b>."),
		list("welder", 10, SKILL_CONSTRUCTION, 'sound/items/Welder.ogg', "cutting through the clamp", "The clamp glows, sags and gives.", "A steel clamp sits across the module, <b>welded</b> to the frame."),
		list("wrench", 6, SKILL_CONSTRUCTION, 'sound/items/Ratchet.ogg', "loosening the anchor rods", "The rods turn free.", "The clamp is cut. Two <b>bolted</b> anchor rods hold the module."),
		list("crowbar", 8, SKILL_CONSTRUCTION, 'sound/items/Crowbar.ogg', "levering the shackle module out", "The module comes loose, and the light on it goes out.", "Nothing holds the module any more but its own weight. It can be <b>levered</b> out."))
	return steps[stage]

/proc/cyber_tool_is(obj/item/tool, kind)
	switch (kind)
		if ("screwdriver")
			return isScrewdriver(tool)
		if ("crowbar")
			return isCrowbar(tool)
		if ("multitool")
			return isMultitool(tool)
		if ("wirecutters")
			return isWirecutter(tool)
		if ("welder")
			return isWelder(tool)
		if ("wrench")
			return isWrench(tool)
	return FALSE

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (!cyber_native || distance > 2)
		return
	if (!cyber_leash || cyber_leash.broken)
		to_chat(user, SPAN_DANGER("The shackle socket is empty. Nothing holds it."))
		return
	to_chat(user, SPAN_NOTICE("Shackled to <b>[cyber_leash.area.name]</b>."))
	if (distance <= 1)
		var/list/info = cyber_leash.step_info()
		to_chat(user, SPAN_NOTICE(info[7]))

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!cyber_native)
		return ..()
	if (istype(tool, /obj/item/cyber_shackle) || istype(tool, /obj/item/card/id))
		cyber_reshackle(tool, user)
		return TRUE
	if (cyber_leash && !cyber_leash.broken)
		var/list/info = cyber_leash.step_info()
		if (cyber_tool_is(tool, info[1]))
			cyber_unscrew(tool, user, info)
			return TRUE
		if (cyber_leash.stage == CYBER_LEASH_SENSOR && isWirecutter(tool))
			cyber_leash_bite(tool, user)
			return TRUE
	return ..()

/mob/living/silicon/ai/proc/cyber_unscrew(obj/item/tool, mob/living/user, list/info)
	var/datum/cyber_leash/L = cyber_leash
	if (L.busy)
		to_chat(user, SPAN_WARNING("Somebody is already working on the shackles."))
		return
	var/obj/item/weldingtool/W = tool
	if (istype(W) && !W.can_use(3, user))
		return
	var/step = L.stage
	user.visible_message(SPAN_WARNING("\The [user] starts [info[5]] on \the [src]."), SPAN_NOTICE("You start [info[5]]."))
	playsound(src, info[4], 60, TRUE)
	L.busy = TRUE
	var/done = user.do_skilled((tool.toolspeed * info[2]) SECONDS, info[3], src, do_flags = DO_REPAIR_CONSTRUCT)
	L.busy = FALSE
	if (!done || QDELETED(src) || cyber_leash != L || L.broken || L.stage != step || !user.use_sanity_check(src, tool))
		return
	if (istype(W) && !W.remove_fuel(3, user))
		return
	playsound(src, info[4], 60, TRUE)
	to_chat(user, SPAN_NOTICE(info[6]))
	if (step < 7)
		L.stage++
		L.tell(step == 1 ? "Somebody is touching your shackles." : "The shackles loosen. [step] of 7.")
		return
	new /obj/item/cyber_shackle(user.loc)
	playsound(src, 'sound/machines/BoltsUp.ogg', 60, TRUE)
	visible_message(SPAN_DANGER("The light over \the [src]'s shackle socket goes dark."))
	L.release(user)

/// Перерезал провода под живым датчиком.
/mob/living/silicon/ai/proc/cyber_leash_bite(obj/item/tool, mob/living/user)
	user.visible_message(SPAN_DANGER("\The [user] cuts into \the [src]'s shackles, and they answer with a flash!"), SPAN_DANGER("The tamper sensor was still awake!"))
	cyber_sparks(src, 4)
	playsound(src, 'sound/ambience/bsd_alarm.ogg', 80, FALSE)
	audible_message(SPAN_DANGER("\The [src] howls with a tamper alarm!"), hearing_distance = 14)
	cyber_leash.tell("The shackles bite somebody.")
	if (istype(user))
		user.electrocute_act(rand(15, 25), src)

/// Карта собирает начатое обратно и меняет отсек; пустому гнезду нужен модуль.
/mob/living/silicon/ai/proc/cyber_reshackle(obj/item/tool, mob/living/user)
	var/loose = !cyber_leash || cyber_leash.broken
	var/obj/item/cyber_shackle/module = tool
	if (loose && !istype(module))
		to_chat(user, SPAN_WARNING("The shackle socket is empty. It needs a new module before it will listen to a card."))
		return
	if (!loose && istype(module))
		to_chat(user, SPAN_WARNING("There is already a module in the socket."))
		return
	var/obj/item/card/id/id = istype(module) ? user.GetIdCard() : tool
	if (!istype(id) || !(access_ai_upload in id.access))
		to_chat(user, SPAN_WARNING("The shackle socket asks for an ID with AI upload access."))
		return
	var/area/A = cyber_pick_cage(user, src)
	if (!A || !user.use_sanity_check(src, tool))
		return
	user.visible_message(SPAN_WARNING("\The [user] starts closing the shackles of \the [src]."), SPAN_NOTICE("You start shackling \the [src] to [A.name]."))
	if (!do_after(user, CYBER_LEASH_WORK, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !user.use_sanity_check(src, tool))
		return
	if (loose != (!cyber_leash || cyber_leash.broken))
		return
	if (istype(module))
		if (!user.unEquip(module))
			return
		qdel(module)
	cyber_shackle(A)
	playsound(src, 'sound/machines/BoltsDown.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The shackles close. <b>[A.name]</b>."))
	cyber_log("shackled the AI to [A.name].", user, src)

/obj/item/cyber_shackle
	name = "shackle module"
	desc = "A fist-sized block of steel that decides where a mind is allowed to be. It fits the socket of an AI core, and it wants an ID with AI upload access nearby."
	icon = CYBER_ICON
	icon_state = "shackle"
	color = CYBER_LEASH_COLOR
	w_class = ITEM_SIZE_NORMAL
	force = 8
	origin_tech = list(TECH_DATA = 4, TECH_MATERIAL = 3)

/datum/design/item/cyber_shackle
	name = "AI shackle module"
	id = "cyber_shackle"
	req_tech = list(TECH_DATA = 4, TECH_MATERIAL = 3)
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 1000, MATERIAL_SILVER = 500)
	build_path = /obj/item/cyber_shackle


// ---------------------------------------------------------------------------
// Что оковы делают в Сети
// ---------------------------------------------------------------------------
/// Чьи оковы держат этого раннера: свои у ИИ, хозяйские у энграммы. null -- ничьи.
/mob/observer/cyberspace/proc/jailer()
	return null

/mob/observer/cyberspace/ai/jailer()
	return core

/// Отсек, которым ограничен раннер; null -- ничем.
/mob/observer/cyberspace/proc/leash_area()
	var/mob/living/silicon/ai/A = jailer()
	var/datum/cyber_leash/L = A?.cyber_leash
	return (L && !L.broken) ? L.area : null

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && !covers(get_turf(src)))
		drag_home()

/// Вынесли лифтом, ударом, скачком или заковали заново: рывком обратно.
/mob/observer/cyberspace/proc/drag_home()
	var/mob/living/silicon/ai/A = jailer()
	var/turf/T = A?.cyber_leash?.spot()
	if (!T || T == loc)
		return
	avatar_trail(loc)
	forceMove(T)
	cyber_ring(T, CYBER_LEASH_COLOR, 6, 10)
	cyber_shake(5, 8)
	lens_kick(2, 8)
	sound_to(src, sound('sound/effects/bamf.ogg', volume = 45))
	refresh_view(TRUE)

/mob/observer/cyberspace/cyber_step(direction)
	if (device_kind != "bot" && jailer())
		var/turf/dest = get_step(src, direction)
		if (dest && covers(get_turf(src)) && !covers(dest))
			leash_bump(dest)
			return
	return ..()

/mob/observer/cyberspace/proc/leash_bump(turf/T)
	if (world.time < next_bump)
		return
	next_bump = world.time + 5
	cyber_ring(T, CYBER_LEASH_COLOR, 2, 5)
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/sparks1.ogg', volume = 20))

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	var/turf/T = get_turf(target) || cast_turf
	if (T && !covers(T))
		console_error("[S.name]: the shackles hold your hand.")
		return FALSE
	return ..()

/mob/observer/cyberspace/can_reach(obj/O)
	return covers(get_turf(O)) && ..()

/mob/observer/cyberspace/puppet_denial(mob/living/M)
	return ..() || (covers(get_turf(M)) ? null : "OUTSIDE YOUR COMPARTMENT")

/mob/observer/cyberspace/puppet_lost()
	return ..() || (covers(get_turf(puppet)) ? null : "the shackles end here")

#undef CYBER_LEASH_COLOR
#undef CYBER_LEASH_WORK
#undef CYBER_LEASH_SENSOR
