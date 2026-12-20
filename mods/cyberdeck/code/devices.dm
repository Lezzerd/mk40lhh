// ---------------------------------------------------------------------------
// СЕССИИ С УСТРОЙСТВАМИ (после соединения через прокси)
//  - КАМЕРА: зрение раннера переносится на камеру, как в приложении просмотра камер
//    (client.eye = камера). Пока идёт просмотр, Веб не виден. Прекратить можно в любой
//    момент: кнопка STOP, верб или просто шаг.
//  - ИНТЕРКОМ: раннер слышит речь в радиусе интеркома и может говорить через него
//    обычным чатом (Say); слышат все рядом с интеркомом в реальном мире.
// ---------------------------------------------------------------------------
/// Невидимое "ухо" на месте интеркома: регистрируется в GLOB.listening_objects
/// (как радио), получает hear_talk() от речи поблизости и пересылает раннеру.
/obj/effect/cyber_ear
	name = "intercom tap"
	invisibility = INVISIBILITY_MAXIMUM
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/mob/observer/cyberspace/owner
	var/hear_range = 2

/obj/effect/cyber_ear/Initialize(mapload, mob/observer/cyberspace/who, new_range)
	. = ..()
	owner = who
	if (new_range)
		hear_range = new_range
	GLOB.listening_objects += src

/obj/effect/cyber_ear/Destroy()
	GLOB.listening_objects -= src
	owner = null
	return ..()

/obj/effect/cyber_ear/hear_talk(mob/M, msg, verb = "says", datum/language/speaking = null)
	if (!owner || M == owner || get_dist(src, M) > hear_range)
		return
	var/mob/living/L = M
	var/voice = istype(L) ? L.GetVoice() : M.name
	to_chat(owner, "<span class='radio'>\[INTERCOM\] <b>[voice]</b> [verb], \"[msg]\"</span>")


/mob/observer/cyberspace/proc/start_device_session(obj/O)
	if (web_suspended || leaving)
		return
	if (linked[O] < world.time)
		return
	stop_device_session(TRUE)
	if (istype(O, /obj/machinery/camera))
		var/obj/machinery/camera/cam = O
		if (!cam.can_use())
			to_chat(src, SPAN_WARNING("The camera is offline."))
			return
		device_kind = "camera"
		device_target = cam
		suspend_web()
		client.perspective = EYE_PERSPECTIVE
		client.eye = cam
		to_chat(src, SPAN_NOTICE("You are looking through [cam.c_tag ? cam.c_tag : cam.name]. The Web is hidden. Press STOP, use the verb, or step to return."))
	else if (istype(O, /obj/item/device/radio/intercom))
		var/obj/item/device/radio/intercom/I = O
		if (!I.on)
			to_chat(src, SPAN_WARNING("The intercom is dead."))
			return
		device_kind = "intercom"
		device_target = I
		ear = new (get_turf(I), src, max(I.canhear_range, 2))
		to_chat(src, SPAN_NOTICE("You tap into \the [I]: you hear what is said around it, and anything you type with Say is spoken through it."))
	else
		return
	client.screen += hud_stop
	update_hud()


/mob/observer/cyberspace/proc/stop_device_session(silent = FALSE)
	if (!device_kind)
		return
	var/kind = device_kind
	device_kind = null
	device_target = null
	QDEL_NULL(ear)
	if (client)
		client.screen -= hud_stop
	if (kind == "camera" && client)
		client.perspective = MOB_PERSPECTIVE
		client.eye = src
		if (!leaving)
			resume_web()
	if (!silent)
		to_chat(src, SPAN_NOTICE("You end the [kind] session."))
	update_hud()


/mob/observer/cyberspace/verb/web_stop_session()
	set name = "Stop Device Session"
	set category = "Web"
	stop_device_session()


/// Камера/интерком должны оставаться исправными; пока сессия идёт, связь не гаснет.
/mob/observer/cyberspace/proc/check_device_session()
	if (!device_kind)
		return
	var/obj/O = device_target
	if (QDELETED(O))
		stop_device_session()
		return
	linked[O] = max(linked[O], world.time + 150)
	if (device_kind == "camera")
		var/obj/machinery/camera/cam = O
		if (!cam.can_use())
			to_chat(src, SPAN_WARNING("The camera went dark."))
			stop_device_session()
	else
		var/obj/item/device/radio/intercom/I = O
		if (!I.on)
			to_chat(src, SPAN_WARNING("The intercom went dead."))
			stop_device_session()


/// На время просмотра камеры Веб прячется: нет ни слоёв, ни рендереров, ни фона.
/mob/observer/cyberspace/proc/suspend_web()
	web_suspended = TRUE
	if (!client)
		return
	for (var/list/store in all_stores())
		for (var/key in store)
			client.images -= store[key]
		store.Cut()
	for (var/image/I in store_fx)
		client.images -= I
	store_fx.Cut()
	node_mode.Cut()   // новые image после возврата должны заново получить режим (мигание/парение)
	client.screen -= hud_void
	client.screen -= hud_backdrop
	client.screen -= hud_cutaway
	for (var/obj/screen/D in hud_dust)
		client.screen -= D
	remove_web_renderers()
	set_sight(0)
	see_invisible = SEE_INVISIBLE_LIVING


/mob/observer/cyberspace/proc/resume_web()
	web_suspended = FALSE
	if (!client)
		return
	add_web_renderers()
	client.screen += hud_backdrop
	client.screen += hud_void
	client.screen += hud_cutaway
	for (var/obj/screen/D in hud_dust)
		client.screen += D
	set_sight(SEE_TURFS | SEE_OBJS | SEE_MOBS | SEE_SELF)
	see_invisible = SEE_INVISIBLE_OBSERVER
	refresh_view(TRUE)


// Речь через интерком. Вне сессии с интеркомом Веб молчит.
/mob/observer/cyberspace/say(message)
	var/obj/item/device/radio/intercom/I = device_target
	if (device_kind != "intercom" || QDELETED(I))
		to_chat(src, SPAN_WARNING("The Web is silent. Link to an intercom to speak through it."))
		return
	message = sanitize(message)
	if (!message)
		return
	if (world.time < next_speech)
		to_chat(src, SPAN_WARNING("Your line is still busy."))
		return
	if (!I.on)
		to_chat(src, SPAN_WARNING("The intercom is dead."))
		stop_device_session()
		return
	next_speech = world.time + 10
	log_say("[ckey]/[real_name] (via web, [I] at [get_area(I)]): [message]", src)
	I.audible_message("<b>\The [I]</b> crackles, \"[message]\"", hearing_distance = 7)
	to_chat(src, SPAN_NOTICE("You say through \the [I]: \"[message]\""))
