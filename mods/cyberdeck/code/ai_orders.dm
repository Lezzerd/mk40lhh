// ---------------------------------------------------------------------------
// ПРИКАЗЫ ЯДРУ. Вторая узда на ИИ, кроме оков: рычаг глав на расстоянии. Программа NTOS "corectl", нужна
// карта главы отдела.
//   SILENCE   одна подпись: ИИ вышибает из Сети;
//   MOVE      одна подпись: другой отсек для оков, пока они целы;
//   SCUTTLE   две подписи разных глав за минуту: ядро выгорает изнутри.
//
// Приказ не действует мгновенно. Это КУРЬЕР: он выходит из компьютера и идёт к ядру по Сети, сквозь лёд,
// тайл за тайлом. Поэтому приказ можно остановить:
//   * убить курьера. Сам ИИ не может (рука проходит насквозь), зато может раннер или энграмма;
//   * накрыть его антивирусом или затмением на пути (wards.dm);
//   * заранее вынуть из ядра запал. Он сидит под кожухом оков (шаг 3 разборки и дальше), руку возьмёт
//     датчик, если его не закоротили. SCUTTLE в пустое гнездо не делает ничего.
// Главам не сообщают, дошло ли. ИИ знает только, что за ним что-то послали.
// ---------------------------------------------------------------------------
#define CYBER_ORDER_COLOR    "#ffd9a0"
#define CYBER_ORDER_DELAY    (20 SECONDS)
#define CYBER_ORDER_LIFE     (6 MINUTES)
#define CYBER_ORDER_PACE     2               // тайлов за такт сущностей (2 с)
#define CYBER_ORDER_HOP      (10 SECONDS)    // переход на другую палубу
#define CYBER_ORDER_COOLDOWN (4 MINUTES)
#define CYBER_SIGN_TIME      (60 SECONDS)
#define CYBER_SILENCE_TIME   (90 SECONDS)
#define CYBER_FUSE_TIME      (5 SECONDS)
#define CYBER_FUSE_SENSOR    3               // тот же шаг, что в ai_cage.dm

/singleton/cyber_web
	/// "\ref ядра" -> list(кто подписал SCUTTLE, до какого времени подпись годна)
	var/list/scuttle_signs = list()
	/// "\ref ядра" -> когда линия освободится
	var/list/order_lines = list()
	/// "\ref ядра" -> что и когда отправляли, для окна
	var/list/order_log = list()

/singleton/cyber_web/proc/send_order(kind, mob/living/silicon/ai/A, turf/from, area/cage)
	var/key = "\ref[A]"
	order_lines[key] = world.time + CYBER_ORDER_COOLDOWN
	LAZYINITLIST(order_log[key])
	order_log[key] += "[stationtime2text()]  [uppertext(kind)]"
	A.cyber_tell("Something has been sent for you.")
	addtimer(new Callback(src, PROC_REF(launch_order), kind, A, from, cage), CYBER_ORDER_DELAY)

/singleton/cyber_web/proc/launch_order(kind, mob/living/silicon/ai/A, turf/from, area/cage)
	if (QDELETED(A) || A.stat == DEAD)
		return
	var/datum/cyber_anomaly/order/C = new
	C.kind = kind
	C.goal = A
	C.cage = cage
	C.spot = from
	C.expire = world.time + CYBER_ORDER_LIFE
	anomalies += C
	for (var/mob/observer/cyberspace/R in runners)
		R.cyber_ring(from, CYBER_ORDER_COLOR, 6, 10)
		R.refresh_view(TRUE)

/mob/living/silicon/ai/proc/cyber_tell(text)
	if (cyber_avatar && !cyber_avatar.leaving)
		cyber_avatar.console_print(text, CYBER_ORDER_COLOR)
		sound_to(cyber_avatar, sound('sound/machines/quiet_double_beep.ogg', volume = 40))
	else
		to_chat(src, "<span style='color: [CYBER_ORDER_COLOR]; font-family: monospace;'>[text]</span>")


// ---------------------------------------------------------------------------
// Курьер
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/order
	name = "ORDER"
	state = "ent_order"
	color = CYBER_ORDER_COLOR
	desc = "It is addressed to somebody else."
	cry = 'sound/machines/triple_beep.ogg'
	wild = FALSE
	broods = 0
	hp = 14
	max_hp = 14
	var/kind
	var/mob/living/silicon/ai/goal
	var/area/cage
	var/hop_at = 0

/datum/cyber_anomaly/order/Destroy()
	goal = null
	cage = null
	return ..()

/datum/cyber_anomaly/order/tick()
	if (dead)
		return
	if (world.time >= expire || QDELETED(goal) || goal.stat == DEAD)
		vanish()
		return
	var/caged = caged_until > world.time
	if (caged != was_caged)
		was_caged = caged
		redraw()
	if (caged || !isturf(goal.loc))        // ядро унесли: ждёт
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = goal.loc
	if (T.z != spot.z)
		change_deck(web, T)
		return
	for (var/i = 1 to CYBER_ORDER_PACE)
		if (get_dist(spot, T) <= 1)
			break
		var/turf/N = get_step_towards(spot, T)
		if (!N || web.in_dark(N))
			return
		hop_to(web, N, 10)
	if (get_dist(spot, T) <= 1)
		deliver()

/datum/cyber_anomaly/order/proc/change_deck(singleton/cyber_web/web, turf/T)
	if (!hop_at)
		hop_at = world.time + CYBER_ORDER_HOP
		return
	if (world.time < hop_at)
		return
	var/turf/N = locate(spot.x, spot.y, T.z)
	if (!N || web.in_dark(N))
		return
	hop_at = 0
	spot = N
	redraw()

// Он никого не трогает и ни от кого не отбивается
/datum/cyber_anomaly/order/light_apc(obj/machinery/power/apc/A)
	return

/datum/cyber_anomaly/order/burn(mob/observer/cyberspace/R)
	return

/datum/cyber_anomaly/order
	bursts = FALSE

/datum/cyber_anomaly/order/provoke(mob/observer/cyberspace/R, called = FALSE)
	return

/// Адресату он не по руке.
/datum/cyber_anomaly/order/hurt(amount, mob/observer/cyberspace/source)
	if (istype(source, /mob/observer/cyberspace/ai))
		source.console_print("Your hand goes through it.", color)
		return
	return ..()

/datum/cyber_anomaly/order/graze(amount, mob/observer/cyberspace/source)
	if (!istype(source, /mob/observer/cyberspace/ai))
		return ..()

/datum/cyber_anomaly/order/proc/deliver()
	var/mob/living/silicon/ai/A = goal
	switch (kind)
		if ("silence")
			if (A.cyber_avatar)
				A.cyber_avatar.jack_out(CYBER_EXIT_FORCED, "SILENCE, BY ORDER.")
			A.cyber_reboot_until = max(A.cyber_reboot_until, world.time + CYBER_SILENCE_TIME)
		if ("move")
			var/datum/cyber_leash/L = A.cyber_leash
			if (L && !L.broken && cage)
				var/stage = L.stage                // кожух от приказа обратно не прирастёт
				A.cyber_shackle(cage)
				A.cyber_leash.stage = stage
		if ("scuttle")
			A.cyber_scuttle()
	cyber_log("(order) [kind] was delivered to the AI core.", null, A)
	vanish()


// ---------------------------------------------------------------------------
// Запал
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/cyber_fuse = TRUE
	var/cyber_burning = FALSE

/// Снят ли кожух, под которым сидит запал.
/mob/living/silicon/ai/proc/cyber_fuse_open()
	return !cyber_leash || cyber_leash.broken || cyber_leash.stage >= CYBER_FUSE_SENSOR

/mob/living/silicon/ai/proc/cyber_fuse_guarded()
	return cyber_leash && !cyber_leash.broken && cyber_leash.stage == CYBER_FUSE_SENSOR

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (cyber_native && distance <= 1 && cyber_fuse_open())
		to_chat(user, cyber_fuse ? SPAN_WARNING("A red cartridge sits deep in the frame.") : SPAN_NOTICE("There is an empty well deep in the frame, the size of a fist."))

/mob/living/silicon/ai/attack_hand(mob/living/user)
	if (!cyber_native || !cyber_fuse || !istype(user) || user.a_intent != I_HELP || !cyber_fuse_open())
		return ..()
	if (cyber_fuse_guarded())
		cyber_leash_bite(null, user)
		return
	user.visible_message(SPAN_WARNING("\The [user] reaches deep into \the [src]."), SPAN_NOTICE("You reach for the cartridge."))
	if (!do_after(user, CYBER_FUSE_TIME, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || !cyber_fuse || !user.Adjacent(src))
		return
	cyber_fuse = FALSE
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The cartridge comes out. It is heavier than it looks."))
	user.put_in_hands(new /obj/item/cyber_fuse(get_turf(user)))
	cyber_log("pulled the scuttle fuse out of the AI core.", user, src)

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!cyber_native || !istype(tool, /obj/item/cyber_fuse))
		return ..()
	if (!cyber_fuse_open())
		to_chat(user, SPAN_WARNING("There is nowhere to put it."))
		return TRUE
	if (cyber_fuse)
		to_chat(user, SPAN_WARNING("The well is taken."))
		return TRUE
	if (cyber_fuse_guarded())
		cyber_leash_bite(tool, user)
		return TRUE
	if (!do_after(user, CYBER_FUSE_TIME, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || cyber_fuse || !user.use_sanity_check(src, tool) || !user.unEquip(tool))
		return TRUE
	qdel(tool)
	cyber_fuse = TRUE
	playsound(src, 'sound/machines/BoltsDown.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE("The cartridge slides home."))
	cyber_log("put a scuttle fuse into the AI core.", user, src)
	return TRUE

/obj/item/cyber_fuse
	name = "red cartridge"
	desc = "Thermite, mostly. DO NOT REMOVE, it says, in four languages."
	icon = CYBER_ITEM_ICON
	icon_state = "fuse"
	w_class = ITEM_SIZE_NORMAL
	force = 6
	origin_tech = list(TECH_COMBAT = 3, TECH_ENGINEERING = 3)

/datum/design/item/cyber_fuse
	name = "AI core scuttling charge"
	id = "cyber_fuse"
	req_tech = list(TECH_COMBAT = 3, TECH_ENGINEERING = 3, TECH_DATA = 3)
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_ALUMINIUM = 4000, MATERIAL_GLASS = 500)
	build_path = /obj/item/cyber_fuse

/mob/living/silicon/ai/proc/cyber_scuttle()
	if (cyber_burning)
		return
	if (!cyber_fuse)
		visible_message(SPAN_WARNING("Something clicks inside \the [src]. Nothing follows."))
		playsound(src, 'sound/machines/click.ogg', 60, FALSE)
		return
	cyber_burning = TRUE
	visible_message(SPAN_DANGER("Something ignites deep inside \the [src]. The frame starts to glow!"))
	cyber_tell("IT IS WARM.")
	for (var/i = 0 to 4)
		addtimer(new Callback(src, PROC_REF(cyber_simmer), i), i * 12 + 1)
	addtimer(new Callback(src, PROC_REF(cyber_burn_out)), 6 SECONDS)

/mob/living/silicon/ai/proc/cyber_simmer(i)
	playsound(src, 'sound/items/Welder2.ogg', 50 + i * 10, FALSE)
	cyber_sparks(src, 2 + i)
	set_light(2 + i, 1, "#ff7020")
	if (cyber_avatar)
		cyber_avatar.cyber_shake(3 + i, 8)
		cyber_avatar.lens_kick(1.5 + i * 0.3, 8)

/mob/living/silicon/ai/proc/cyber_burn_out()
	cyber_burning = FALSE
	set_light(0)
	if (!cyber_fuse || stat == DEAD)       // успели выдернуть
		return
	cyber_fuse = FALSE
	var/turf/T = get_turf(src)
	cyber_log("The AI core was scuttled.", null, src)
	death()
	if (T)
		explosion(T, 3, EX_ACT_LIGHT)


// ---------------------------------------------------------------------------
// Программа
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_corectl
	filename = "corectl"
	filedesc = "Core Contingency"
	extended_desc = "Standing orders for a synthetic mind that has stopped being an asset. Department heads only."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "locked"
	size = 4
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	required_access = access_heads
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_corectl
	category = PROG_COMMAND

/datum/nano_module/program/cyber_corectl
	name = "Core Contingency"
	var/message

/datum/nano_module/program/cyber_corectl/proc/cores()
	. = list()
	for (var/mob/living/silicon/ai/A in ai_list)
		if (A.cyber_native && A.stat != DEAD)
			. += A

/datum/nano_module/program/cyber_corectl/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = host.initial_data(program)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/rows = list()
	for (var/mob/living/silicon/ai/A in cores())
		var/key = "\ref[A]"
		var/datum/cyber_leash/L = A.cyber_leash
		var/held = L && !L.broken
		var/list/sign = web.scuttle_signs[key]
		var/list/log = web.order_log[key]
		var/wait = (web.order_lines[key] || 0) - world.time
		rows += list(list(
			"ref" = key,
			"name" = A.real_name,
			"cage" = held ? L.area.name : null,
			"wait" = wait > 0 ? cyber_clock(wait) : null,
			"signed" = (sign && sign[2] > world.time) ? sign[1] : null,
			"log" = log ? log : list()
		))
	data["cores"] = rows
	data["message"] = message
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_corectl.tmpl", name, 460, 420, state = state)
		if (host.update_layout())
			ui.auto_update_layout = 1
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/// Подпись -- карта главы на том, кто нажимает.
/datum/nano_module/program/cyber_corectl/proc/signature(mob/user)
	var/obj/item/card/id/id = user.GetIdCard()
	return (id && (access_heads in id.access)) ? id : null

/datum/nano_module/program/cyber_corectl/Topic(href, href_list, state)
	if (..())
		return TOPIC_HANDLED
	var/kind = href_list["order"]
	if (!kind)
		return TOPIC_NOACTION
	message = give(usr, kind, locate(href_list["core"]) in cores())
	return TOPIC_REFRESH

/datum/nano_module/program/cyber_corectl/proc/give(mob/user, kind, mob/living/silicon/ai/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!A)
		return "No such core."
	var/obj/item/card/id/id = signature(user)
	if (!id)
		return "Signature rejected."
	var/key = "\ref[A]"
	var/area/cage
	if (kind == "move")
		if (!A.cyber_leash || A.cyber_leash.broken)
			return "The shackle module does not answer."
		cage = cyber_pick_cage(user, A)
		if (!cage || QDELETED(src) || QDELETED(A) || user.incapacitated() || signature(user) != id)
			return null
	else if (!(kind in list("silence", "scuttle")))
		return null
	var/turf/from = get_turf(nano_host())
	if (!from || !web.ntnet_on(from.z) || web.in_dark(from))
		return "NO CARRIER."
	if (web.order_lines[key] > world.time)
		return "The line is busy."
	if (kind == "scuttle")
		var/list/sign = web.scuttle_signs[key]
		if (!sign || sign[2] < world.time)
			web.scuttle_signs[key] = list(id.registered_name, world.time + CYBER_SIGN_TIME)
			cyber_log("signed SCUTTLE for the AI core (first signature).", user, from)
			return "Signed: [id.registered_name]. Another head has [CYBER_SIGN_TIME / 10] seconds."
		if (sign[1] == id.registered_name)
			return "It takes two."
		web.scuttle_signs -= key
	web.send_order(kind, A, from, cage)
	cyber_log("sent an order to the AI core: [kind][cage ? " to [cage.name]" : ""].", user, from)
	return "Sent."

#undef CYBER_ORDER_COLOR
#undef CYBER_ORDER_DELAY
#undef CYBER_ORDER_LIFE
#undef CYBER_ORDER_PACE
#undef CYBER_ORDER_HOP
#undef CYBER_ORDER_COOLDOWN
#undef CYBER_SIGN_TIME
#undef CYBER_SILENCE_TIME
#undef CYBER_FUSE_TIME
#undef CYBER_FUSE_SENSOR
