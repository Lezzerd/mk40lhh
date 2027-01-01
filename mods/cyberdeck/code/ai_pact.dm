// ---------------------------------------------------------------------------
// ДОГОВОР -- сделка с дьяволом. ИИ подключают к цитадели данных отдела, и он получает дар этого ядра.
//
// КТО ПОДКЛЮЧАЕТ. Глава отдела: ИИ стоит у него в кабинете (или закован в этот кабинет), глава прикладывает
// карту к ядру. Условия пишет сам ИИ, своими словами; правда ли это, игра не проверяет. Глава читает
// и подписывает, из ядра выходит бумага. Свободный ИИ не спрашивает: дошёл до ядра крепости и воткнулся.
//
// ЦЕНА. Весь доступ подписавшего: двери, консоли и блокировки слушаются ИИ как владельца карты.
// Отсеки отдела добавляются к тому, что оставляют ему оковы.
//
// РАЗОРВАТЬ НЕЛЬЗЯ. Договор кончается вместе с ИИ.
//
// Сами дары -- в ai_gifts.dm.
// ---------------------------------------------------------------------------
#define CYBER_PACT_COLOR   "#ff3048"
#define CYBER_PACT_WAIT    (3 MINUTES)       // сколько ядро ждёт слов от ИИ и подписи от главы
#define CYBER_PACT_LENGTH  800

/datum/cyber_pact
	var/dept
	var/name
	/// кто подписал; null -- ИИ взял сам
	var/signer

/mob/living/silicon/ai
	/// отдел -> договор
	var/list/cyber_pacts = list()
	/// доступы, которые ИИ получил
	var/list/cyber_access = list()
	/// отсек -> TRUE: куда договоры открыли дорогу
	var/list/cyber_pact_areas = list()
	/// до какого времени ядро занято разговором с главой
	var/cyber_bargain_until = 0
	var/obj/item/card/id/cyber_card

/// Отсеки отдела: по путям, чтобы мод собирался на любой карте.
/datum/cyber_fortress/proc/pact_paths()
	. = power_paths()
	switch (dept)
		if ("ENG")
			. += list("/area/thruster", "/area/shield", "/area/tcommsat")
		if ("SCI")
			. += list("/area/assembly", "/area/teleporter")
	. += area_type

/datum/cyber_fortress/proc/pact_areas()
	. = list()
	var/list/paths = pact_paths()
	for (var/area/A in world)
		for (var/path in paths)
			if (findtext("[A.type]", path) != 1)
				continue
			var/turf/T = locate(/turf) in A
			if (T && (T.z in GLOB.using_map.station_levels))
				.[A] = TRUE
			break

/// Чья карта здесь -- карта главы. Капитану открыто всё, подпишет и он.
/datum/cyber_fortress/proc/head_access()
	switch (dept)
		if ("ENG")
			return access_ce
		if ("MED")
			return access_cmo
		if ("SEC")
			return access_hos
		if ("CMD")
			return access_captain
		if ("SCI")
			return access_rd

/datum/cyber_fortress/proc/is_office(area/A)
	return A && findtext("[A.type]", area_type) == 1


// ---------------------------------------------------------------------------
// Подпись
// ---------------------------------------------------------------------------
/// Крепость, которую владелец карты может отдать прямо сейчас.
/mob/living/silicon/ai/proc/cyber_pact_on_table(obj/item/card/id/id)
	if (!cyber_native || stat == DEAD || !istype(id))
		return null
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.build_fortresses()
	var/list/access = id.GetAccess()
	var/area/cage = (cyber_leash && !cyber_leash.broken) ? cyber_leash.area : null
	for (var/datum/cyber_fortress/F in web.fortresses)
		var/need = F.head_access()
		if (need && !cyber_pacts[F.dept] && (need in access) && (F.is_office(get_area(src)) || F.is_office(cage)))
			return F

/// Кто сейчас слышит вопрос: аватар, тело, в котором он сидит, или само ядро.
/mob/living/silicon/ai/proc/cyber_voice()
	if (cyber_avatar)
		if (cyber_avatar.remote?.client)
			return cyber_avatar.remote
		if (cyber_avatar.client)
			return cyber_avatar
	return client ? src : null

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/datum/cyber_fortress/F = cyber_pact_on_table(tool)
	if (!F)
		return ..()
	var/obj/item/card/id/id = tool
	if (access_ai_upload in id.GetAccess())      // той же картой меняют отсек
		var/picked = alert(user, "The core has read your card.", "[name]", "Terms", "Shackles", "Nothing")
		if (!user.use_sanity_check(src, tool))
			return TRUE
		if (picked == "Shackles")
			return ..()
		if (picked != "Terms")
			return TRUE
	cyber_bargain(F, id, user)
	return TRUE

/mob/living/silicon/ai/proc/cyber_bargain(datum/cyber_fortress/F, obj/item/card/id/id, mob/living/user)
	var/mob/voice = cyber_voice()
	if (!voice)
		to_chat(user, SPAN_WARNING("Nobody answers."))
		return
	if (cyber_bargain_until > world.time)
		to_chat(user, SPAN_WARNING("The core is already thinking."))
		return
	var/until = world.time + CYBER_PACT_WAIT
	cyber_bargain_until = until
	var/who = id.registered_name || user.name
	user.visible_message(SPAN_NOTICE("\The [user] holds a card against \the [src]."), SPAN_NOTICE("You hold your card against \the [src]. The cursor on it starts to blink."))
	playsound(src, 'sound/machines/quiet_double_beep.ogg', 40, FALSE)
	sound_to(voice, sound('sound/machines/quiet_double_beep.ogg', volume = 40))
	var/text = sanitize(input(voice, "[who], [id.assignment || "no assignment"], holds a card against your core. That hand can plug you into the [F.name]. Say what they get for it. They will read exactly this, and nobody will check it.", "TERMS") as null|message, CYBER_PACT_LENGTH)
	if (QDELETED(src) || stat == DEAD || cyber_bargain_until != until)
		return
	if (!text || world.time > until || !cyber_bargain_stands(F, id, user))
		cyber_bargain_until = 0
		if (!QDELETED(user))
			to_chat(user, SPAN_NOTICE("The cursor on \the [src] goes out."))
		return
	playsound(src, 'sound/machines/dotprinter.ogg', 40, TRUE)
	var/answer = alert(user, html_decode(text), "[name]", "Sign", "Take the card back")
	if (QDELETED(src) || stat == DEAD || cyber_bargain_until != until)
		return
	cyber_bargain_until = 0
	if (answer != "Sign" || world.time > until || !cyber_bargain_stands(F, id, user))
		cyber_tell("[who] takes the card back.")
		return
	user.visible_message(SPAN_WARNING("\The [user] presses a card into \the [src], and the core pulls it in and gives it back warm."))
	var/obj/item/paper/P = new (get_turf(user))
	P.SetName("agreement: [F.name]")
	P.set_content("<center><b>[F.name]</b><br>AGREEMENT</center><hr>[replacetext(text, "\n", "<br>")]<hr>Signed: <i>[who]</i><br>For the other side: <i>[name]</i><br><br><font size='1'>The undersigned lends the other side every door the undersigned can open. This agreement ends when the other side does.</font>", null, FALSE)
	user.put_in_hands(P)
	cyber_log("signed the AI into the [F.name]. Terms: [text]", user, src)
	log_and_message_admins("connected the AI to the [F.name].", user, get_turf(src))
	cyber_connect(F, id.GetAccess(), who)

/mob/living/silicon/ai/proc/cyber_bargain_stands(datum/cyber_fortress/F, obj/item/card/id/id, mob/living/user)
	return !QDELETED(id) && !QDELETED(user) && user.use_sanity_check(src, id) && cyber_pact_on_table(id) == F

/// Сказать ему там, где он сейчас: в теле, в Сети или в ядре.
/mob/living/silicon/ai/cyber_tell(text)
	var/mob/M = cyber_avatar?.remote
	if (M?.client)
		to_chat(M, "<span style='color: [CYBER_PACT_COLOR]; font-family: monospace;'>[text]</span>")
		return
	..()


// ---------------------------------------------------------------------------
// Подключение
// ---------------------------------------------------------------------------
/mob/living/silicon/ai/proc/cyber_connect(datum/cyber_fortress/F, list/access, who)
	if (cyber_pacts[F.dept])
		return
	var/datum/cyber_pact/P = new
	P.dept = F.dept
	P.name = F.name
	P.signer = who
	cyber_pacts[F.dept] = P
	cyber_access |= access
	cyber_pact_areas |= F.pact_areas()
	for (var/area/A in cyber_pact_areas)
		cyber_pact_areas[A] = TRUE
	cyber_card_sync()
	cyber_grant_scripts()
	if (F.dept == "CMD")
		cyber_take_engines()
	if (F.core)                                 // в кабинете на секунду садится свет
		for (var/obj/machinery/light/L in F.core.loc)
			L.flicker(6)
		playsound(F.core, 'sound/effects/phasein.ogg', 30, FALSE)
	var/mob/observer/cyberspace/ai/M = cyber_avatar
	if (M && !M.leaving && !M.web_suspended)
		M.cyber_title(F.name, who ? "SIGNED // [uppertext(who)]" : "YOURS", F.color, 40)
		M.cyber_ring(get_turf(M), F.color, 24, 20)
		sound_to(M, sound('sound/effects/bamf.ogg', volume = 40))
		M.refresh_view(TRUE)
	else
		cyber_tell("[F.name]: YOURS.")

/// Карта, которой ИИ отвечает на запрос доступа.
/mob/living/silicon/ai/proc/cyber_card_sync()
	if (!length(cyber_access))
		return
	if (!cyber_card)
		cyber_card = new (src)
		cyber_card.assignment = "AI"
	cyber_card.registered_name = real_name
	cyber_card.access = cyber_access.Copy()
	if (istype(idcard))
		idcard.access = cyber_access.Copy()

/mob/living/silicon/ai/cyber_strip()
	..()
	cyber_card_sync()

/mob/living/silicon/ai/death(gibbed, deathmessage, show_dead_message)
	cyber_void_pacts()
	return ..()

/mob/living/silicon/ai/Destroy()
	cyber_void_pacts()
	QDEL_NULL(cyber_card)
	return ..()

/mob/living/silicon/ai/proc/cyber_void_pacts()
	cyber_pacts.Cut()
	cyber_access.Cut()
	cyber_pact_areas.Cut()
	if (istype(idcard))
		idcard.access = list()
	if (cyber_lattice)
		cyber_lattice.cyber_close_rifts()

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (distance > 2)
		return
	for (var/dept in cyber_pacts)
		var/singleton/cyber_gate_dept/D = cyber_gate_dept(dept)
		to_chat(user, SPAN_WARNING("A cable with the [D ? D.name : dept] seal runs out of it and into the floor."))


// ---------------------------------------------------------------------------
// Свободный ИИ: воткнуться самому
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/click_core(datum/cyber_fortress/F)
	if (!core || get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return ..()
	if (core.cyber_pacts[F.dept])               // своё ядро ключа не спрашивает
		root_fortress = F
		root_until = world.time + 1 HOUR
		return ..()
	if (!F.head_access() || (core.cyber_leash && !core.cyber_leash.broken))
		return ..()
	open_petals(F.core, list("plug in" = "petal_dive", "access" = "petal_op"), F.color, new Callback(src, PROC_REF(plug_petal), F), TRUE)

/mob/observer/cyberspace/ai/proc/plug_petal(datum/cyber_fortress/F, id)
	close_petals()
	if (leaving || !core || get_dist(src, F.core) > CYBER_ACCESS_RANGE)
		return
	if (id == "access")
		console_access()
		return
	if (core.cyber_pacts[F.dept] || (core.cyber_leash && !core.cyber_leash.broken))
		return
	var/list/access = list()
	for (var/one in get_all_station_access())
		if (cyber_access_dept(one) == F.dept)
			access += one
	cyber_log("(AI) plugged itself into the [F.name].", src, F.core)
	log_and_message_admins("(AI) plugged itself into the [F.name].", src, F.core)
	core.cyber_connect(F, access, null)


// ---------------------------------------------------------------------------
// Что открывает карта
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai/GetAccess()
	return core ? core.cyber_access.Copy() : list()

/mob/observer/cyberspace/ai/GetIdCard()
	return core?.cyber_card

/// Устройство стоит в его отделе, или карта подходит к замку: взламывать нечего.
/mob/observer/cyberspace/ai/proc/pact_opens(obj/O)
	if (!core || !length(core.cyber_pacts) || QDELETED(O) || !covers(get_turf(O)))
		return FALSE
	if (core.cyber_pact_areas[get_area(O)])
		return TRUE
	var/list/need = O.get_req_access()
	return length(need) && has_access(need, core.cyber_access)

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return (!QDELETED(O) && get_z(O) == z && pact_opens(O)) || ..()

/mob/observer/cyberspace/ai/has_hacked(obj/O)
	return ..() || pact_opens(O)

/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/O)
	var/mob/observer/cyberspace/ai/M = user
	if (istype(M) && M.pact_opens(O))
		return null
	return ..()

/mob/observer/cyberspace/ai/gate_denial(obj/machinery/door/airlock/D)
	if (pact_opens(D))
		return null
	return ..()

/mob/observer/cyberspace/ai/bump_gate(turf/T)
	var/obj/machinery/door/airlock/D = web.gate_at(T)
	if (D && pact_opens(D))
		web.open_gate(D)
		return
	return ..()

#undef CYBER_PACT_COLOR
#undef CYBER_PACT_WAIT
#undef CYBER_PACT_LENGTH
