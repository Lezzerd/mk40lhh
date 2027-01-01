// ---------------------------------------------------------------------------
// СТОЛ НЕЙРОРЕКОНФИГУРАЦИИ (робототехник и биомеханик).
//  1. Пациент ложится на стол.
//  2. Специалист (SKILL_DEVICES не ниже TRAINED) щёлкает по столу датаджеком -- своим из
//     нейропорта или сервисным, который лежит у стола.
//  3. В окне: состояние имплантов и льда, запись льда с флешки, перезапуск.
//  4. Разгон открывается, только пока в столе стоит флешка с файлом точной настройки (.SVC, flash.dm).
//     В игре его нет, выдаёт администрация. Вернуть заводской режим можно и без него.
// Когда столом управляет ИИ, у имплантов появляются свои настройки -- ai_tuning.dm.
// Протезы кистей и стоп стол не показывает, а импланты внутри них -- показывает.
// Железо, которое нельзя разогнать, стол не показывает, пока оно не выключено (тогда его надо запустить).
// Флешки вставляются в стол (щелчок флешкой), файлы .ICE при записи не расходуются.
// ---------------------------------------------------------------------------
#define CYBER_TABLE_DISKS   4
#define CYBER_TABLE_WRITE   (6 SECONDS)
#define CYBER_TABLE_TUNE    (8 SECONDS)
#define CYBER_TABLE_BOOT    (3 SECONDS)

/obj/item/cyber_datajack/service
	name = "service datajack"
	icon_state = "datajack_service"
	// не имплант: обычный кабель в кулаке
	item_state_slots = list(
		slot_l_hand_str = "datajack_service_l",
		slot_r_hand_str = "datajack_service_r")
	desc = "A workshop datajack on a long lead, for people who service implants without having any. It fits reconfiguration tables; with no neuroport behind it, it opens nothing else."

/obj/item/cyber_datajack/service/needs_neuroport()
	return FALSE

/obj/item/cyber_datajack/proc/needs_neuroport()
	return TRUE

/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	var/obj/machinery/optable/cyber_reconfig/T = A
	if (istype(T))
		T.jack_in(src, user)
		return TRUE
	return ..()

/obj/item/stock_parts/circuitboard/optable/cyber_reconfig
	name = "circuit board (neural reconfiguration table)"
	build_path = /obj/machinery/optable/cyber_reconfig

/obj/machinery/optable/cyber_reconfig
	name = "neural reconfiguration table"
	desc = "An operating table rebuilt around a spinal bus. It reads whatever hardware is lying on it, writes ICE to it, and takes the limiters off."
	icon = 'mods/cyberdeck/icons/reconfig_table.dmi'
	machine_name = "neural reconfiguration table"
	machine_desc = "Services implants, prosthetics and synthetic bodies: diagnostics, implant ICE, overclocking. Operated with a datajack."
	/// вставленные флешки
	var/list/disks = list()
	var/busy = FALSE

/obj/machinery/optable/cyber_reconfig/Destroy()
	for (var/obj/item/D in disks)
		D.dropInto(loc)
	disks.Cut()
	return ..()

/// Все образы льда на вставленных флешках.
/obj/machinery/optable/cyber_reconfig/proc/ice_files()
	. = list()
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in disks)
		for (var/datum/computer_file/data/cyber_ice_file/F in D.stored_files)
			if (F.ice_type)
				. += F

/// Файл точной настройки открывает разгон.
/obj/machinery/optable/cyber_reconfig/proc/service_mode()
	for (var/obj/item/stock_parts/computer/hard_drive/portable/D in disks)
		for (var/datum/computer_file/data/cyber_service_key/F in D.stored_files)
			if (F.live)
				return TRUE
	return FALSE

/obj/machinery/optable/cyber_reconfig/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("[length(disks)] of [CYBER_TABLE_DISKS] disk slots are taken."))
	if (service_mode())
		to_chat(user, SPAN_WARNING("The lights are amber: the limiters can be taken off."))

/obj/machinery/optable/cyber_reconfig/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if (!istype(tool, /obj/item/stock_parts/computer/hard_drive/portable))
		return ..()
	if (length(disks) >= CYBER_TABLE_DISKS)
		to_chat(user, SPAN_WARNING("Every disk slot is taken."))
	else if (user.unEquip(tool, src))
		var/unlocked = service_mode()
		disks += tool
		to_chat(user, SPAN_NOTICE("You slide \the [tool] into \the [src]."))
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
		if (!unlocked && service_mode())
			visible_message(SPAN_WARNING("\The [src] clunks, and its lights go amber."))
			playsound(src, 'sound/machines/twobeep.ogg', 40, TRUE)
		SSnano.update_uis(src)
	return TRUE

/obj/machinery/optable/cyber_reconfig/proc/jack_in(obj/item/cyber_datajack/J, mob/living/carbon/human/H)
	if (!istype(H) || J.loc != H || J.session)
		return
	if (inoperable())
		to_chat(H, SPAN_WARNING("\The [src] has no power."))
		return
	if (J.plugged == src)
		ui_interact(H)
		return
	if (J.needs_neuroport() && !H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	if (!H.skill_check(SKILL_DEVICES, SKILL_TRAINED))
		to_chat(H, SPAN_WARNING("You plug in, and a wall of raw telemetry looks back. You have no idea what any of it means."))
		return
	H.visible_message(SPAN_NOTICE("[H] plugs a datajack into \the [src]."), SPAN_NOTICE("You plug the datajack into \the [src]."))
	if (!do_after(H, 1 SECOND, src) || QDELETED(J) || J.loc != H || J.session)
		return
	J.plugged = src
	J.plug_watch()
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	ui_interact(H)

/obj/machinery/optable/cyber_reconfig/proc/jack_of(mob/living/carbon/human/H)
	if (!istype(H) || H.incapacitated())
		return null
	for (var/obj/item/cyber_datajack/J in list(H.get_active_hand(), H.get_inactive_hand()))
		if (J.plugged == src && J.plug_holds())
			return J

/obj/machinery/optable/cyber_reconfig/proc/patient()
	return check_victim() ? victim : null

/// Железо пациента, которое видит стол. Скрытые от сканеров импланты он тоже не видит.
/obj/machinery/optable/cyber_reconfig/proc/patient_parts(mob/living/carbon/human/P)
	. = P.cyber_hardware()
	for (var/obj/item/organ/external/E in .)
		if (E.organ_tag in list(BP_L_HAND, BP_R_HAND, BP_L_FOOT, BP_R_FOOT))
			. -= E
	for (var/obj/item/organ/internal/augment/A in .)
		if (!(A.augment_flags & AUGMENT_SCANNABLE))
			. -= A

/// Экран и клавиатура столу не нужны, всё идёт через датаджек: без этого окно не открылось бы.
/obj/machinery/optable/cyber_reconfig/CanUseTopic(mob/user, datum/topic_state/state = GLOB.default_state)
	if (inoperable())
		return STATUS_CLOSE
	return state.can_use_topic(src, user)

/obj/machinery/optable/cyber_reconfig/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1, datum/topic_state/state = GLOB.default_state)
	var/list/data = list()
	data["remote"] = remote_ai(user) ? TRUE : FALSE
	data["jacked"] = (jack_of(user) || data["remote"]) ? TRUE : FALSE
	data["busy"] = busy
	var/unlocked = service_mode()
	data["tuning"] = unlocked
	var/list/slots = list()
	for (var/i = 1 to length(disks))
		var/obj/item/stock_parts/computer/hard_drive/portable/D = disks[i]
		slots += list(list("slot" = i, "name" = D.name))
	data["disks"] = slots
	var/list/images = list()
	for (var/datum/computer_file/data/cyber_ice_file/F in ice_files())
		var/singleton/cyber_body_ice/I = GET_SINGLETON(F.ice_type)
		images += list(list("uid" = F.uid, "name" = I.name, "layers" = I.layers, "desc" = I.desc))
	data["images"] = images
	var/mob/living/carbon/human/P = data["jacked"] ? patient() : null
	data["patient"] = P ? P.name : null
	if (P)
		var/list/rows = list()
		for (var/obj/item/organ/O in patient_parts(P))
			var/singleton/cyber_overclock/oc = O.cyber_oc || O.overclock_profile()
			var/singleton/cyber_tuning/tune = O.cyber_tune || O.tuning_profile()
			var/obj/item/organ/internal/augment/active/cyberdeck/D = O
			var/mark = istype(D) ? D.signature() : null
			var/foreign = P.cyber_foreign_code(O)
			if (!oc && !mark && !foreign && !O.cyber_off() && !O.cyber_tune && !(data["remote"] && tune))
				continue
			rows += list(list(
				"ref" = "\ref[O]",
				"name" = O.cyber_place(),
				"health" = O.cyber_integrity(),
				"off" = O.cyber_off(),
				"mark" = mark,
				"foreign" = foreign ? TRUE : FALSE,
				"oc" = O.cyber_oc ? TRUE : FALSE,
				"profile" = oc ? oc.name : null,
				"gain" = oc ? oc.desc : null,
				"tuned" = O.cyber_tune ? TRUE : FALSE,
				"tune" = tune ? tune.name : null,
				"tune_desc" = tune ? tune.desc : null
			))
		data["parts"] = rows
		data["tunes"] = length(P.cyber_tuned)
		data["load"] = length(P.cyber_oc_parts)
		data["ice"] = P.cyber_ice ? P.cyber_ice.name : null
		data["ice_max"] = P.cyber_ice ? P.cyber_ice.layers : 0
		data["ice_left"] = ceil(P.body_ice_left())

	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if (!ui)
		ui = new(user, src, ui_key, "mods-cyber_reconfig.tmpl", name, 860, 600, state = state)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/item/organ/proc/cyber_integrity()
	return max_damage ? clamp(round(100 * (1 - damage / max_damage)), 0, 100) : 100

/obj/item/organ/external/cyber_integrity()
	return max_damage ? clamp(round(100 * (1 - get_damage() / max_damage)), 0, 100) : 100

/obj/machinery/optable/cyber_reconfig/OnTopic(mob/user, list/href_list)
	if ((!jack_of(user) && !remote_ai(user)) || inoperable())
		return TOPIC_REFRESH
	var/act = href_list["act"]
	if (act == "eject")
		if (busy)
			return TOPIC_HANDLED
		var/obj/item/D = disk_in(href_list["slot"])
		if (D)
			disks -= D
			hand_out(D, user)
		return TOPIC_REFRESH
	if (busy)
		return TOPIC_HANDLED
	var/mob/living/carbon/human/P = patient()
	if (!P)
		return TOPIC_REFRESH
	switch (act)
		if ("write", "wipe")
			invoke_async(src, PROC_REF(service_ice), user, P, act == "write" ? image_by_uid(text2num(href_list["image"])) : null, act == "wipe")
		if ("overclock", "stock", "boot")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O && (service_mode() || act != "overclock"))
				invoke_async(src, PROC_REF(service_part), user, P, O, act)
		if ("purge")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O)
				invoke_async(src, PROC_REF(service_foreign), user, P, O)
		if ("tune", "untune")
			var/obj/item/organ/O = locate(href_list["part"]) in patient_parts(P)
			if (O)
				invoke_async(src, PROC_REF(service_tuning), user, P, O, act == "tune")
	return TOPIC_REFRESH

/obj/machinery/optable/cyber_reconfig/proc/disk_in(slot)
	slot = text2num(slot)
	return (isnum(slot) && slot == round(slot) && slot >= 1 && slot <= length(disks)) ? disks[slot] : null

/obj/machinery/optable/cyber_reconfig/proc/image_by_uid(uid)
	for (var/datum/computer_file/F in ice_files())
		if (F.uid == uid)
			return F

/// ИИ флешку взять нечем: она выпадает рядом.
/obj/machinery/optable/cyber_reconfig/proc/hand_out(obj/item/I, mob/user)
	if (isliving(user))
		user.put_in_hands(I)
	else
		I.dropInto(loc)

/// Подождать, не выпуская кабель и пациента.
/obj/machinery/optable/cyber_reconfig/proc/work(mob/user, mob/living/carbon/human/P, time)
	busy = TRUE
	playsound(src, 'sound/machines/quiet_double_beep.ogg', 30, TRUE)
	var/mob/observer/cyberspace/ai/A = remote_ai(user)
	if (A)
		. = remote_work(A, P, time)
		busy = FALSE
		return
	. = do_after(user, time, src, DO_PUBLIC_UNIQUE)
	busy = FALSE
	return . && !QDELETED(src) && !inoperable() && jack_of(user) && patient() == P

/obj/machinery/optable/cyber_reconfig/proc/service_ice(mob/user, mob/living/carbon/human/P, datum/computer_file/data/cyber_ice_file/F, wipe)
	if (!F && !wipe)
		return
	var/singleton/cyber_body_ice/I = F ? GET_SINGLETON(F.ice_type) : null
	if (I && length(P.cyber_oc_parts))
		to_chat(user, SPAN_WARNING("ICE will not hold on overclocked hardware. Restore the limiters first."))
		return
	if (!work(user, P, CYBER_TABLE_WRITE) || (I && (length(P.cyber_oc_parts) || !(F in ice_files()))))
		return
	P.set_body_ice(I ? I.type : null)
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	to_chat(P, I ? SPAN_NOTICE("A cold shell closes around your implants: [I.name].") : SPAN_WARNING("The cold shell around your implants melts away."))
	to_chat(user, SPAN_NOTICE(I ? "[I.name] written." : "ICE wiped."))
	SSnano.update_uis(src)

/obj/machinery/optable/cyber_reconfig/proc/service_part(mob/user, mob/living/carbon/human/P, obj/item/organ/O, act)
	if (!work(user, P, act == "boot" ? CYBER_TABLE_BOOT : CYBER_TABLE_TUNE) || QDELETED(O) || O.owner != P)
		return
	if (act == "overclock" && !service_mode())
		to_chat(user, SPAN_WARNING("The table has dropped out of service mode."))
		return
	switch (act)
		if ("boot")
			O.cyber_reboot(TRUE)
		if ("overclock")
			if (!O.set_overclock(TRUE))
				return
			cyber_sparks(src, 2)
			to_chat(P, SPAN_WARNING("Your [O.name] whines as its limiters come off: [O.cyber_oc.desc]. Whatever ICE you had is gone."))
			admin_attack_log(user, P, "Overclocked [O.name]", "Had [O.name] overclocked", "overclocked the [O.name] of")
		if ("stock")
			if (!O.set_overclock(FALSE))
				return
			to_chat(P, SPAN_NOTICE("Your [O.name] settles back to its factory rhythm."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)


// ---------------------------------------------------------------------------
// Расстановка: рядом с операционными столами робототехника и биомеханика. Карту не трогаем.
// ---------------------------------------------------------------------------
/hook/roundstart/proc/cyber_place_reconfig_tables()
	if (locate(/obj/machinery/optable/cyber_reconfig) in world)
		return TRUE
	// мастерская робототехника; кабинет биомеханика, а если там тесно -- его операционная
	cyber_place_reconfig_table(list("/area/assembly/robotics"))
	cyber_place_reconfig_table(list("/area/assembly/robotics/office", "/area/assembly/robotics/surgery"))
	return TRUE

/proc/cyber_place_reconfig_table(list/rooms)
	for (var/room in rooms)
		var/path = text2path(room)   // строкой: комнаты есть не на каждой карте
		if (!path)
			continue
		for (var/area/A in world)
			if (A.type != path)
				continue
			var/turf/best
			var/best_score = -INFINITY
			for (var/turf/T in A)
				if (!cyber_chair_spot_ok(T))
					continue
				// у стены или мебели, но не поперёк прохода и не у двери
				var/score = 0
				var/blocked = FALSE
				for (var/d in GLOB.alldirs)
					var/turf/N = get_step(T, d)
					if (!N)
						continue
					if (locate(/obj/machinery/door) in N)
						blocked = TRUE
						break
					if (d in GLOB.cardinal)
						score += N.density ? 3 : 0
						score += cyber_chair_spot_ok(N) ? 1 : 0
				if (!blocked && score > best_score && cyber_table_keeps_path(T))
					best = T
					best_score = score
			if (!best)
				continue
			var/obj/machinery/optable/cyber_reconfig/R = new (best)
			R.disks += new /obj/item/stock_parts/computer/hard_drive/portable/cyber/ice(R)
			new /obj/item/cyber_datajack/service(best)
			log_debug("Reconfiguration table placed at [best.x],[best.y],[best.z] ([A.name]).")
			return R
	log_debug("Reconfiguration table: no free spot in [jointext(rooms, ", ")].")

/// Стол не должен перекрыть проход: свободные соседи остаются связаны друг с другом в обход T.
/proc/cyber_table_keeps_path(turf/T)
	var/list/around = list()
	for (var/d in GLOB.cardinal)
		var/turf/N = get_step(T, d)
		if (cyber_chair_spot_ok(N))
			around += N
	if (!length(around))
		return FALSE              // к нему не подойти
	var/list/reach = list(around[1])
	for (var/i = 1; i <= length(reach); i++)
		for (var/d in GLOB.cardinal)
			var/turf/N = get_step(reach[i], d)
			if (N != T && !(N in reach) && get_dist(N, T) <= 2 && cyber_chair_spot_ok(N))
				reach += N
	for (var/turf/N in around)
		if (!(N in reach))
			return FALSE
	return TRUE

#undef CYBER_TABLE_DISKS
#undef CYBER_TABLE_WRITE
#undef CYBER_TABLE_TUNE
#undef CYBER_TABLE_BOOT
