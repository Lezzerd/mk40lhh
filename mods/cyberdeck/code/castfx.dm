// ---------------------------------------------------------------------------
// ПРИМЕНЕНИЕ СКРИПТОВ НА ЭКРАНЕ. У каждого скрипта своя короткая картина в том месте, где он
// сработал: PING раскрывает глаз, PROXY вбивает гвоздь с корнями, TRAP смыкает челюсти. Видят все
// раннеры рядом, и из консоли тоже: картину запускает run_script(), а не бросок.
//
// Кадры -- cyber_cast.dmi (64x64, "<глиф>_1".."<глиф>_10", цвет уже запечён). Нет своих -- "script".
// Где рисовать, решает /singleton/cyber_script/proc/fx_spots(); null -- нигде.
// ---------------------------------------------------------------------------
#define CYBER_CAST_FRAMES 10

/// Тайлы, на которых скрипт сейчас сработает. Зовётся ДО use(): цель может не пережить применения.
/singleton/cyber_script/proc/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(get_turf(target) || user.cast_turf || user.loc)

/singleton/cyber_script/turncoat/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : 8)
	return S ? list(S.spot) : null

/singleton/cyber_script/rosetta/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.web.milbase.core)

/// Стена встаёт там, где льда ещё нет.
/singleton/cyber_script/sysop_wall/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	var/turf/C = get_step(user, mode)
	for (var/turf/T in list(C, get_step(C, turn(mode, 90)), get_step(C, turn(mode, -90))))
		if (!user.web.ice_level(T) && user.web.can_enter(T))
			. += T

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
	if (!.)
		return
	for (var/turf/T in spots)
		script_fx(S, T, mode == "hard")

/// Проиграть картину скрипта на тайле всем, кто его видит.
/mob/observer/cyberspace/proc/script_fx(singleton/cyber_script/S, turf/T, charged = FALSE)
	var/static/list/known = icon_states(CYBER_CAST_ICON)
	var/base = cyber_glyph_name(S, charged)
	if (!("[base]_1" in known))
		base = "script"
	var/image/I = image(CYBER_CAST_ICON, T, "[base]_1")
	I.plane = CYBER_PLANE_WEB
	I.layer = (T == loc) ? CYBER_LAYER_AVATAR - 0.5 : CYBER_LAYER_FX + 0.1   // на себе -- за спиной
	I.pixel_x = -16
	I.pixel_y = -16
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.client.images += I
		addtimer(new Callback(R, PROC_REF(drop_fx_image), I), CYBER_CAST_FRAMES + 2)
	animate(I, icon_state = "[base]_1", time = 1)
	for (var/i = 2 to CYBER_CAST_FRAMES)
		animate(icon_state = "[base]_[i]", time = 1)
	animate(alpha = 0, time = 1)

#undef CYBER_CAST_FRAMES
