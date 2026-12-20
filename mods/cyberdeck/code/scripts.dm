// ---------------------------------------------------------------------------
// СКРИПТЫ КИБЕРДЕКИ. Три слота; каждый слот хранит /singleton/cyber_script.
// Новый скрипт = новый подтип + (опционально) подтип чипа.
// Нагрев (heat) -- ресурс деки: растёт от скриптов, остывает со временем.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/name = "script"
	var/desc = "Does something."
	/// Иконки: кнопка HUD (btn_*) и предмет-чип (chip_*)
	var/glyph = "btn_script"
	var/chip_state = "chip"
	var/heat = 10
	var/cooldown = 5 SECONDS
	/// Требует клика по цели после "взвода" кнопки
	var/targeted = FALSE

/// null -- можно; текст -- отказ
/singleton/cyber_script/proc/can_use(mob/observer/cyberspace/user, atom/target)
	return null

/singleton/cyber_script/proc/use(mob/observer/cyberspace/user, atom/target)
	return


// PING: расходящаяся волна раскрывает устройства вокруг на 10 секунд (видно ВСЕМ раннерам)
/singleton/cyber_script/ping
	name = "PING"
	desc = "Sweeps the area and reveals every networked device in reach for ten seconds."
	glyph = "btn_ping"
	chip_state = "chip_ping"
	heat = 8
	cooldown = 8 SECONDS

/singleton/cyber_script/ping/use(mob/observer/cyberspace/user, atom/target)
	user.do_ping()


// PROXY: ставит прокси на консоль или APC; прокси открывает возможность соединений
/singleton/cyber_script/proxy
	name = "PROXY"
	desc = "Installs a relay on a console or an APC. Through it you can link to devices: within five tiles of a console, or anywhere in an APC's compartment."
	glyph = "btn_proxy"
	chip_state = "chip_proxy"
	heat = 25
	cooldown = 20 SECONDS
	targeted = TRUE

/singleton/cyber_script/proxy/can_use(mob/observer/cyberspace/user, atom/target)
	var/obj/O = target
	if (!istype(O))
		return "PROXY needs a console or an APC as its target."
	var/singleton/cyber_node/N = user.web.node_for(O)
	if (!N || !N.proxy_host)
		return "PROXY can only be installed on a console or an APC."
	if (user.web.proxy_on(O))
		return "That device already hosts a proxy."
	if (!user.web.is_revealed(O) && !(user.linked[O] > world.time))
		return "The target is hidden. PING first."
	if (user.job_target)
		return "A proxy is already being installed."
	if (user.z != O.z || get_dist(user, O) > CYBER_PROXY_RANGE)
		return "The target is out of range."
	return null

/singleton/cyber_script/proxy/use(mob/observer/cyberspace/user, atom/target)
	user.begin_proxy(target)


// ---------------------------------------------------------------------------
// PING (аватар): волну видят все раннеры поблизости
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/do_ping()
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/obj/O in range(CYBER_PING_RANGE, T))
		if (!isturf(O.loc) || !web.node_for(O))
			continue
		var/delay = get_dist(src, O)   // узлы проявляются, когда до них доходит волна
		web.reveal(O, world.time + delay, world.time + delay + CYBER_DETECT_TIME)
		found++
	for (var/mob/observer/cyberspace/C in web.runners)
		C.show_ping_fx(T)
	to_chat(src, SPAN_NOTICE("PING: [found] device\s answered."))
	sound_to(src, sound('sound/effects/scanbeep.ogg', volume = 30))
	if (prob(25))
		system_voice("ping")
	addtimer(new Callback(src, PROC_REF(refresh_view), TRUE), 3)

/mob/observer/cyberspace/proc/show_ping_fx(turf/T)
	if (!client || web_suspended || T.z != z || get_dist(src, T) > CYBER_PING_RANGE * 2)
		return
	var/image/I = image(CYBER_ICON, T, "ping")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_COLOR_PING
	I.alpha = 220
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.transform = matrix(0.2, 0, 0, 0, 0.2, 0)
	client.images += I
	store_fx += I
	animate(I, transform = matrix(CYBER_PING_RANGE * 2, 0, 0, 0, CYBER_PING_RANGE * 2, 0), alpha = 0, time = 14, easing = SINE_EASING)
	addtimer(new Callback(src, PROC_REF(drop_fx), I), 16)

/mob/observer/cyberspace/proc/drop_fx(image/I)
	if (client)
		client.images -= I
	store_fx -= I


// ---------------------------------------------------------------------------
// ЭФФЕКТЫ В РЕАЛЬНОМ МИРЕ
// ---------------------------------------------------------------------------
/proc/cyber_sparks(atom/target, amount = 3)
	if (QDELETED(target))
		return
	sparks(amount, 1, get_turf(target))

/// Красная вспышка-маячок на месте брутфорса (живёт недолго)
/obj/effect/cyber_beacon
	name = "intrusion beacon"
	desc = "A flickering red light. Something is hammering at a device here."
	icon = CYBER_ICON
	icon_state = "beacon"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/effect/cyber_beacon/Initialize(mapload)
	. = ..()
	pixel_y = 6
	set_light(3, 0.7, "#ff2a2a")
	pulse()

/obj/effect/cyber_beacon/proc/pulse()
	if (QDELETED(src))
		return
	animate(src, alpha = 90, time = 3)
	animate(alpha = 255, time = 3)
	addtimer(new Callback(src, PROC_REF(pulse)), 6)
