// ---------------------------------------------------------------------------
// СЕТЬ ПОВТОРЯЕТ КОРАБЛЬ.
//
// Лёд и блокировки держатся на настоящих стенах и дверях:
//   * шлюз открыт в реальности -- его MUTEX отпущен, за человеком можно пройти следом;
//   * чёрный лёд крепости стоит, пока цела преграда под ним. Открытая дверь кабинета, разобранная стена, выбитое
//     окно -- дыра, пока преграду не вернут;
//   * обесточенный кабинет чёрного льда не держит: остаётся обычный лёд стен и MUTEX двери (его открывает
//     подписанный KEYGEN). Но и ядро без тока не отвечает: свет придётся вернуть, и лёд закроется за спиной;
//   * подключился к APC внутри кабинета -- ты уже внутри;
//   * снаружи через целый чёрный лёд до устройств под ним не дотянуться.
// Поэтому крепость вскрывают люди: сообщник, взятка, авария, кража. TAPEWORM остаётся тихим путём.
// ---------------------------------------------------------------------------
#define CYBER_FRAME_TICK   (1 SECOND)
#define CYBER_BREACH_DARK  2     // нет тока: чёрный лёд погас, обычный остался

/singleton/cyber_web
	/// тайл периметра -> крепость. Только там, где к началу смены стояла целая преграда
	var/list/frames
	/// тайл периметра -> CYBER_BREACH_*
	var/list/breaches = list()
	var/frame_loop = FALSE

/// Стоит ли на тайле что-то, что держит лёд: стена, окно во весь тайл, закрытая дверь.
/proc/cyber_barrier(turf/T)
	if (T.density)
		return TRUE
	var/obj/machinery/door/airlock/gate = cyber_gates[T]      // широкий шлюз числится и за вторым своим тайлом
	if (gate && !QDELETED(gate) && gate.density)
		return TRUE
	for (var/obj/machinery/door/D in T)
		if (D.density && !istype(D, /obj/machinery/door/window))
			return TRUE
	for (var/obj/structure/window/W in T)
		if (W.anchored && W.is_fulltile())
			return TRUE
	return FALSE

/// Голый пол на краю кабинета: его закрывают соседи снаружи.
/datum/cyber_fortress/proc/edge_open(turf/T)
	for (var/d in GLOB.cardinal)
		var/turf/N = get_step(T, d)
		if (N && N.loc != area && !cyber_barrier(N))
			return TRUE
	return FALSE

/datum/cyber_fortress/proc/is_dark()
	return area && area.requires_power && !area.power_equip

/singleton/cyber_web/build_fortresses()
	..()
	if (frames)
		return
	frames = list()
	for (var/turf/T in fortress_turfs)
		var/datum/cyber_fortress/F = fortress_turfs[T]
		if (guards[T] != 3 || istype(F, /datum/cyber_fortress/military))
			continue
		if (cyber_barrier(T) || cyber_gates[T])
			frames[T] = F
			F.frame_walls[T] = TRUE
		else if (!F.edge_open(T))
			frames[T] = F

/datum/cyber_fortress
	/// тайлы периметра, где преграда стоит на самом тайле, а не у соседа
	var/list/frame_walls = list()

/hook/roundstart/proc/cyber_frame_fortresses()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.build_fortresses()      // запомнить целые стены до того, как за них возьмутся
	return TRUE

/singleton/cyber_web/proc/breach_at(turf/T)
	var/datum/cyber_fortress/F = frames[T]
	if (F.frame_walls[T] ? !cyber_barrier(T) : F.edge_open(T))
		return CYBER_BREACH_OPEN
	return F.is_dark() ? CYBER_BREACH_DARK : 0

/singleton/cyber_web/proc/check_frames()
	var/list/changed = list()
	for (var/turf/T in frames)
		var/now = breach_at(T)
		if (now == (breaches[T] || 0))
			continue
		if (now)
			breaches[T] = now
		else
			breaches -= T
		changed[frames[T]] = T
	if (!length(changed))
		return
	view_rev++
	for (var/key in changed)
		refresh_around(changed[key])

/singleton/cyber_web/register_runner(mob/observer/cyberspace/C)
	. = ..()
	if (!frame_loop && length(frames))
		frame_loop = TRUE
		frame_tick()

/singleton/cyber_web/proc/frame_tick()
	if (!length(runners))
		frame_loop = FALSE
		return
	check_frames()
	addtimer(new Callback(src, PROC_REF(frame_tick)), CYBER_FRAME_TICK)

/obj/machinery/door/airlock/set_density(new_density)
	var/was = density
	. = ..()
	if (was == density || !length(cyber_gate_turfs) || GAME_STATE < RUNLEVEL_GAME)
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (!length(web.runners))
		return
	for (var/turf/T in range(1, src))
		if (web.frames?[T])
			web.check_frames()
			break
	web.refresh_around(get_turf(src))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/// Точка входа -- в отсеке самого APC, а не по ту сторону стены.
/singleton/cyber_web/proc/entry_for(obj/machinery/power/apc/A)
	var/turf/T = get_turf(A)
	for (var/r = 1 to 4)
		for (var/turf/N in orange(r, T))
			if (N.loc == A.area && can_enter(N) && !gate_at(N))
				return N
	return nearest_enterable(T)

/mob/observer/cyberspace/try_connect(obj/O)
	var/turf/T = get_turf(O)
	var/datum/cyber_fortress/F = T && web.frames?[T]
	if (F && web.ice_level(T) == 3 && !core_key() && !F.contains(src))
		web_tell(SPAN_WARNING("Black ICE. Nothing gets through."))
		return
	return ..()

/// Обесточенное ядро не отвечает.
/mob/observer/cyberspace/proc/dark_core()
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.core && F.core.z == z && F.is_dark() && F.contains(src))
			console_error("[F.name]: no power.")
			return TRUE

/mob/observer/cyberspace/console_access()
	if (!core_key() && dark_core())
		return
	return ..()

/mob/observer/cyberspace/console_run(list/args_list)
	if (!core_key() && dark_core())
		return
	return ..()

#undef CYBER_FRAME_TICK
#undef CYBER_BREACH_DARK
