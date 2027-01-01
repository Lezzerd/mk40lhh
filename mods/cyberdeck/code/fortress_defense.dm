// ---------------------------------------------------------------------------
// ЗАЩИТНЫЕ ПРОГРАММЫ КРЕПОСТЕЙ.
//
//  * ЛОГИЧЕСКАЯ МИНА -- скрыта. Наступил -- взрыв: нагрев, урон деке, оглушение
//    аватара и тревога крепости. PING проявляет мины в радиусе (каждому раннеру --
//    свои). Проявленную мину можно разминировать: DEFUSE рядом с ней и не двигаться
//    CYBER_MINE_DEFUSE_TIME; шаг в сторону во время разминирования -- подрыв.
//  * СМОЛА -- вязкий код вокруг ядра: шаг по ней втрое медленнее.
//  * ТРАССИРОВЩИК -- выходит из ядра по тревоге, медленно идёт за раннером и не
//    бьёт; догнал -- местоположение ТЕЛА раннера уходит инфотехнику. Гусар рубит и его.
//
// Защиту ставит сама крепость при постройке, а инфотехник-сисоп может расставлять
// мины и смолу где угодно (см. infotech.dm). Всё хранится в Вебе, общее для всех.
// ---------------------------------------------------------------------------

#define CYBER_MINES_PER_FORTRESS 3
#define CYBER_MINE_HEAT          25
#define CYBER_MINE_DAMAGE        10
#define CYBER_MINE_STUN          (2 SECONDS)
#define CYBER_MINE_DEFUSE_TIME   (3 SECONDS)
#define CYBER_TAR_SLOW           3              // множитель задержки шага на смоле

/datum/cyber_defense
	var/name = "defense"
	var/kind
	var/turf/spot
	var/datum/cyber_fortress/fortress
	/// скрыта ли от раннеров, пока её не проявят
	var/hidden = FALSE
	/// "\ref раннера" -> TRUE: кому проявлена
	var/list/revealed_to = list()
	/// ckey поставившего техника (null -- родная защита крепости)
	var/placed_by
	/// 0 -- вечная; иначе world.time, когда исчезнет
	var/expire = 0

/datum/cyber_defense/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (spot && web.defenses[spot] == src)
		web.defenses -= spot
	spot = null
	fortress = null
	return ..()

/datum/cyber_defense/proc/visible_to(mob/observer/cyberspace/C)
	return !hidden || C.core_key() || revealed_to["\ref[C]"]

/datum/cyber_defense/proc/make_image(mob/observer/cyberspace/C)
	return null

/// Раннер вошёл на тайл.
/datum/cyber_defense/proc/stepped(mob/observer/cyberspace/C)
	return

/datum/cyber_defense/mine
	name = "logic mine"
	kind = "mine"
	hidden = TRUE

/datum/cyber_defense/mine/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "mine")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = CYBER_COLOR_PURGE
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	I.transform = matrix(0.6, 0, 0, 0, 0.6, 0)
	animate(I, transform = turn(matrix(0.7, 0, 0, 0, 0.7, 0), 180), alpha = 255, time = 6, loop = -1)
	animate(transform = turn(matrix(0.55, 0, 0, 0, 0.55, 0), 360), alpha = 150, time = 6)
	return I

/datum/cyber_defense/mine/stepped(mob/observer/cyberspace/C)
	// ключ -- от своих крепостей, военные мины его не знают
	if (C.core_key() && !istype(fortress, /datum/cyber_fortress/military))
		return
	detonate(C)

/datum/cyber_defense/mine/proc/detonate(mob/observer/cyberspace/C)
	var/turf/T = spot
	for (var/mob/observer/cyberspace/R in C.web.runners)
		R.mine_blast_fx(T)
	C.stun_until = world.time + CYBER_MINE_STUN
	C.defusing = null
	C.console_error("LOGIC MINE DETONATED: deck [C.deck ? C.deck.integrity_percent() : 0]%, signal frozen.")
	sound_to(C, sound('sound/effects/Explosion1.ogg', volume = 40))
	if (fortress)
		fortress.alarm(C)
	tell_owner("Your logic mine at [cyber_area_name(T)] caught a runner.")
	qdel(src)
	C.defense_burn(CYBER_MINE_HEAT, CYBER_MINE_DAMAGE, "LOGIC MINE", 15)

/datum/cyber_defense/proc/tell_owner(text)
	if (!placed_by)
		return
	// хозяин ловушки узнаёт о ней, только пока сам в Сети
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.ckey == placed_by)
			R.console_print("SYSOP: [text]", CYBER_COLOR_LINKED)

/datum/cyber_defense/tar
	name = "tar code"
	kind = "tar"

/datum/cyber_defense/tar/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, "husk")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR + 0.2
	I.color = "#5b1d7a"
	I.alpha = 170
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	animate(I, alpha = 110, time = 12, loop = -1, easing = SINE_EASING)
	animate(alpha = 170, time = 12, easing = SINE_EASING)
	return I



// ---------------------------------------------------------------------------
// Реестр защиты в Вебе
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// turf -> /datum/cyber_defense (одна на тайл)
	var/list/defenses = list()

/singleton/cyber_web/proc/add_defense(path, turf/T, datum/cyber_fortress/F, owner, lifetime)
	if (!T || defenses[T])
		return null
	var/datum/cyber_defense/D = new path
	D.spot = T
	D.fortress = F
	D.placed_by = owner
	if (lifetime)
		D.expire = world.time + lifetime
		QDEL_IN(D, lifetime)
	defenses[T] = D
	return D

/singleton/cyber_web/proc/defense_at(turf/T)
	return defenses[T]

/// Крепость при постройке ставит смолу у ядра и мины по кабинету.
/datum/cyber_fortress/build(singleton/cyber_web/web)
	. = ..()
	if (!.)
		return
	var/list/free = list()
	for (var/turf/T in area)
		if (T.density || T == core || web.guards[T] || (locate(/obj/machinery/door) in T))
			continue
		free += T
	for (var/turf/T in free.Copy())
		if (get_dist(T, core) == 1)
			web.add_defense(/datum/cyber_defense/tar, T, src)
			free -= T
	for (var/i = 1 to CYBER_MINES_PER_FORTRESS)
		if (!length(free))
			break
		var/turf/T = pick_n_take(free)
		if (get_dist(T, core) >= 2)
			web.add_defense(/datum/cyber_defense/mine, T, src)

/// По тревоге из ядра выходит ещё и трассировщик.
/datum/cyber_fortress/alarm(mob/observer/cyberspace/runner)
	var/fresh = !(alarmed["\ref[runner]"] > world.time)
	. = ..()
	if (fresh && runner && !runner.core_key())
		runner.spawn_tracer(src)


// ---------------------------------------------------------------------------
// Раннер: шаг, пинг, ACCESS, отрисовка
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// сисоп (инфотехник из кресла): защита его не трогает и видна ему вся
	var/sysop = FALSE
	var/stun_until = 0
	var/datum/cyber_defense/mine/defusing
	var/list/shown_defenses = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_defenses)

/// Задержка шага: оглушение миной и вязкая смола.
/mob/observer/cyberspace/proc/step_delay()
	var/datum/cyber_defense/D = web.defense_at(loc)
	if (!core_key() && istype(D, /datum/cyber_defense/tar))
		return CYBER_MOVE_DELAY * CYBER_TAR_SLOW
	return CYBER_MOVE_DELAY

/mob/observer/cyberspace/cyber_step(direction)
	if (world.time < stun_until)
		return
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src))
		return
	if (defusing)
		var/datum/cyber_defense/mine/M = defusing
		defusing = null
		console_error("You moved while defusing!")
		if (!QDELETED(M))
			M.detonate(src)
		return
	var/datum/cyber_defense/D = web.defense_at(loc)
	if (D)
		D.stepped(src)

/mob/observer/cyberspace/do_ping()
	. = ..()
	var/key = "\ref[src]"
	var/found = 0
	for (var/turf/T in range(CYBER_PING_RANGE, src))
		var/datum/cyber_defense/D = web.defense_at(T)
		if (!D)
			continue
		if (istype(D, /datum/cyber_defense/mine) && !D.revealed_to[key])
			D.revealed_to[key] = TRUE
			found++
	if (found)
		console_print("PING: [found] logic mine\s exposed.", CYBER_COLOR_PURGE)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	sync_defenses()

/mob/observer/cyberspace/proc/sync_defenses()
	if (!client)
		return
	var/list/keep = list()
	for (var/turf/T in web.defenses)
		if (!visible[T])
			continue
		var/datum/cyber_defense/D = web.defenses[T]
		if (!D || !D.visible_to(src))
			continue
		keep[D] = TRUE
		if (!shown_defenses[D])
			var/image/I = D.make_image(src)
			if (I)
				shown_defenses[D] = I
				client.images += I
	prune(shown_defenses, keep)


// ---------------------------------------------------------------------------
// DEFUSE
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/console_defuse()
	var/key = "\ref[src]"
	var/datum/cyber_defense/mine/M
	for (var/turf/T in range(1, src))
		var/datum/cyber_defense/mine/D = web.defense_at(T)
		if (istype(D) && (D.revealed_to[key] || core_key()))
			M = D
			break
	if (!M)
		console_error("No exposed logic mine next to you.")
		return
	if (core_key())
		console_print("Mine disarmed.", CYBER_COLOR_LINKED)
		qdel(M)
		return
	defusing = M
	console_print("DEFUSING... hold still for [CYBER_MINE_DEFUSE_TIME / 10]s.", "#e6bc46")
	sound_to(src, sound('sound/machines/click.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(defuse_done), M), CYBER_MINE_DEFUSE_TIME)

/mob/observer/cyberspace/proc/defuse_done(datum/cyber_defense/mine/M)
	if (defusing != M)
		return
	defusing = null
	if (QDELETED(M))
		return
	if (deck)
		deck.heat = min(deck.max_heat, deck.heat + 5)
	console_print("Logic mine disarmed.", CYBER_COLOR_LINKED)
	sound_to(src, sound('sound/machines/twobeep.ogg', volume = 30))
	ice_shards(M.spot, 8, 16)
	M.tell_owner("A runner disarmed your logic mine at [cyber_area_name(M.spot)].")
	qdel(M)

/// Взрыв мины: красные кольца, искры, тряска (виден всем раннерам рядом).
/mob/observer/cyberspace/proc/mine_blast_fx(turf/T)
	if (!client || web_suspended || T.z != z || get_dist(src, T) > 12)
		return
	for (var/i = 1 to 2)
		var/image/R = image(CYBER_RING_ICON, T, "ping")
		R.plane = CYBER_PLANE_WEB
		R.layer = CYBER_LAYER_FX
		R.color = i == 1 ? "#ff2a2a" : "#e6bc46"
		R.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.transform = CYBER_RING_SCALE(0.2)
		client.images += R
		animate(R, transform = CYBER_RING_SCALE(3 + i * 2), alpha = 0, time = 6 + i * 3, easing = QUAD_EASING | EASE_OUT)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), R), 14)
	ice_shards(T, 12, 40)
	if (get_dist(src, T) <= 3)
		cyber_shake(4, 6)
		command_flash()


// ---------------------------------------------------------------------------
// ТРАССИРОВЩИК: медленный страж без удара; догнал -- тело раннера раскрыто.
// ---------------------------------------------------------------------------
/datum/cyber_entity/sentry/tracer
	var/slow_toggle = FALSE

/datum/cyber_entity/sentry/tracer/start()
	. = ..()
	if (!.)
		return
	body.color = "#e6bc46"
	body.icon_state = "tracer"
	expire = world.time + CYBER_SENTRY_LIFE * 2

/datum/cyber_entity/sentry/tracer/tick()
	slow_toggle = !slow_toggle
	if (slow_toggle && !finished && world.time <= expire)
		return   // ходит через тик
	return ..()

/datum/cyber_entity/sentry/tracer/strike()
	finished = TRUE
	var/mob/observer/cyberspace/C = runner
	animate(body, transform = matrix(3, 0, 0, 0, 3, 0), alpha = 0, time = 5)
	C.console_error("TRACE COMPLETE: your physical location was reported to the system operator.")
	sound_to(C, sound('sound/machines/sensors/newcontact.ogg', volume = 50))
	C.traced_until = world.time + 5 MINUTES
	C.expose(30)
	if (fortress)
		var/where = C.body ? cyber_area_name(C.body) : "unknown"
		fortress.warn_technicians("TRACE COMPLETE", "Tracer from the [lowertext(fortress.name)] caught a runner. Their BODY is in: [where] (jacked into the APC there).", TRUE)
	QDEL_IN(src, 6)

/mob/observer/cyberspace
	var/traced_until = 0

/mob/observer/cyberspace/proc/spawn_tracer(datum/cyber_fortress/F)
	var/datum/cyber_entity/sentry/tracer/S = new (src)
	S.fortress = F
	if (!S.start())
		qdel(S)
		return
	sentries += S

/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd == "defuse")
		console_defuse()
		return TRUE
	return ..()
