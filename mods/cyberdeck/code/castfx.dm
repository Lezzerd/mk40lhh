// ---------------------------------------------------------------------------
// СЛЕД СКРИПТА В СЕТИ. Там, где скрипт сработал, картинку на миг рвёт маленький глитч: полосы помех
// в пределах одного тайла. Ни символов, ни текста; скрипты различаются цветом и тем, как помехи
// движутся: PING проходит снизу вверх, BREACH рвёт в стороны, TRAP смыкается, VEIL осыпается.
//
// PING, SCRUB, MEND и другие задевают несколько целей -- глитч на каждой, волной от раннера.
// Пока идёт BREACH или PROXY, помехи на цели не гаснут и густеют (mark_work в presence.dm).
//
// Кадры -- cyber_cast.dmi (32x32, цвет запечён): "<глиф>_1..8", "brute_0..3", "upload_0..3".
// Видят все раннеры рядом; запуск из консоли тоже считается.
// ---------------------------------------------------------------------------
#define CYBER_CAST_FRAMES   8
#define CYBER_CAST_TARGETS  14       // больше целей за раз не рисуем

/// Тайлы, которые скрипт сейчас заденет. Зовётся ДО use(): цель может не пережить применения.
/// null -- промах, не рисовать ничего; пустой список -- глитч на самом раннере.
/singleton/cyber_script/proc/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	if (aim == "self")
		return list(user.loc)
	return list(get_turf(target) || user.cast_turf || user.loc)

/singleton/cyber_script/ping/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/obj/O in range(CYBER_PING_RANGE, user.loc))
		if (isturf(O.loc) && user.web.node_for(O))
			. |= O.loc

/singleton/cyber_script/turncoat/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : 8)
	return S ? list(S.spot) : null

/singleton/cyber_script/rosetta/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.web.milbase.core)

/singleton/cyber_script/sysop_wall/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	var/turf/C = get_step(user, mode)
	for (var/turf/T in list(C, get_step(C, turn(mode, 90)), get_step(C, turn(mode, -90))))
		if (!user.web.ice_level(T) && user.web.can_enter(T))
			. += T

/singleton/cyber_script/sysop_warden/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.sysop && !R.leaving && R.z == user.z && get_dist(R, user) <= 10)
			. |= R.loc

/singleton/cyber_script/tech/mend/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/turf/T in range(6, user.loc))
		if (user.web.ice_damage[T] || user.web.ice_melted[T] > world.time)
			. += T

/singleton/cyber_script/tech/scrub/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/datum/cyber_proxy/P in user.web.proxies)
		if (P.owner == user || (P.owner && P.owner.is_cybertech()))
			continue
		var/turf/T = get_turf(P.target)
		if (T && T.z == user.z && get_dist(user, T) <= 10)
			. |= T

/singleton/cyber_script/tech/quarantine/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_anomaly/A = user.web.nearest_anomaly(get_turf(user), 6)
	return A ? list(A.spot) : ..()

/singleton/cyber_script/tech/trace/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(14)
	return R ? list(R.loc) : ..()

/singleton/cyber_script/tech/decrypt/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (M.contains(user) && get_dist(user, M.core) <= CYBER_ACCESS_RANGE)
		return list(M.core)
	return list(ice_block(user))

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	// отказ проверяем заранее: искать цель у скрипта, который не сработает, незачем
	var/ready = S && deck && !web_suspended && !S.can_use(src, target, mode)
	var/list/spots = ready ? S.fx_spots(src, target, mode) : null
	. = ..()
	if (. && spots && !leaving && isturf(loc))
		script_fx(S, spots, mode == "hard")

/// Глитч скрипта на каждой цели; дальние срабатывают чуть позже ближних.
/mob/observer/cyberspace/proc/script_fx(singleton/cyber_script/S, list/spots, hard = FALSE)
	if (!length(spots))
		spots = list(loc)
	if (job_target && spots[1] == get_turf(job_target))   // начатая работа рисует свои помехи, пока идёт
		return
	var/shown = 0
	for (var/turf/T in shuffle(spots))
		if (T.z != z)
			continue
		var/wait = length(spots) > 1 ? round(get_dist(src, T) / 2) : 0
		glitch_fx(T, cyber_glyph_name(S, hard), wait)
		if (++shown >= CYBER_CAST_TARGETS)
			break

/mob/observer/cyberspace/proc/glitch_fx(turf/T, base, wait = 0)
	var/static/list/known = icon_states(CYBER_CAST_ICON)
	if (!("[base]_1" in known))
		base = "script"
	var/image/I = image(CYBER_CAST_ICON, T, "[base]_1")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_FX + 0.1
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), wait + CYBER_CAST_FRAMES + 1)
	if (wait)
		I.alpha = 0
		animate(I, alpha = 0, time = wait)
		animate(alpha = 255, icon_state = "[base]_1", time = 1)
	else
		animate(I, icon_state = "[base]_1", time = 1)
	for (var/i = 2 to CYBER_CAST_FRAMES)
		animate(icon_state = "[base]_[i]", time = 1)

/// Работа закончилась удачно: последний рывок помех.
/mob/observer/cyberspace/finish_breach()
	var/obj/O = job_target
	. = ..()
	if (!leaving && !web_suspended && !QDELETED(O) && web.is_breached(O))
		glitch_fx(get_turf(O), "pick")

/mob/observer/cyberspace/finish_proxy()
	var/obj/O = job_target
	. = ..()
	if (!leaving && !web_suspended && !QDELETED(O) && web.proxy_on(O))
		glitch_fx(get_turf(O), "seed")

#undef CYBER_CAST_FRAMES
#undef CYBER_CAST_TARGETS
