// ---------------------------------------------------------------------------
// ЭКСПЕРИМЕНТЫ. Недокументированное поведение Сети: каждый раунд разное, внутри раунда
// постоянное -- поэтому его можно открыть, запомнить и продать.
//
//  ЗАРЯД.   Заряженный скрипт (глиф удержан над целью) кроме своей работы вызывает причуду,
//           закреплённую за ним на этот раунд. Стоит нагрева.
//
// Игроку ничего не объясняется: только сам эффект. Новая причуда = подтип
// /singleton/cyber_quirk.
// ---------------------------------------------------------------------------
#define CYBER_CHARGE_HEAT      12
#define CYBER_QUIRK_COLOR      "#e09cd0"

/singleton/cyber_quirk/proc/fire(mob/observer/cyberspace/user, turf/T)
	return

/singleton/cyber_quirk/chill/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.heat = max(0, user.deck.heat - 30)
	user.cyber_ring(user.loc, "#a0dce4", 5, 8)

/singleton/cyber_quirk/flare/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.add_heat(20)
	user.cyber_ring(T, "#ff7a2a", 5, 6)
	user.cyber_shake(4, 6)

/singleton/cyber_quirk/echo/fire(mob/observer/cyberspace/user, turf/T)
	user.do_ping()

/// Раннера швыряет в случайное место рядом (не внутрь крепостей).
/singleton/cyber_quirk/rift/fire(mob/observer/cyberspace/user, turf/T)
	var/list/spots = list()
	for (var/turf/N in range(7, user))
		if (get_dist(N, user) >= 3 && user.web.can_enter(N) && !user.web.ice_level(N) && !user.web.inside_fortress(N))
			spots += N
	if (!length(spots))
		return
	user.cyber_ring(user.loc, "#b072d8", 3, 6)
	user.forceMove(pick(spots))
	user.cyber_ring(user.loc, "#b072d8", 4, 8)
	user.command_flash()
	user.refresh_view(TRUE)

/// Лёд вырастает крестом вокруг точки.
/singleton/cyber_quirk/frost/fire(mob/observer/cyberspace/user, turf/T)
	for (var/d in GLOB.cardinal)
		user.web.raise_temp_ice(get_step(T, d), 12 SECONDS)
	user.web.redraw_runners()

/singleton/cyber_quirk/thaw/fire(mob/observer/cyberspace/user, turf/T)
	for (var/turf/N in range(1, T))
		var/level = user.web.ice_level(N)
		if (level && level <= 2)
			user.web.melt_ice(N, 15 SECONDS)
			for (var/mob/observer/cyberspace/R in user.onlookers(N))
				R.ice_shatter_fx(N)
	user.web.redraw_runners()

/singleton/cyber_quirk/haste/fire(mob/observer/cyberspace/user, turf/T)
	user.haste_until = world.time + 10 SECONDS

/singleton/cyber_quirk/mire/fire(mob/observer/cyberspace/user, turf/T)
	user.mire_until = world.time + 6 SECONDS

/// Ложные аватары разбегаются в стороны.
/singleton/cyber_quirk/mirage/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(user.loc))
		for (var/i = 1 to 4)
			var/image/I = image(CYBER_ICON, user.loc, user.icon_state)
			I.plane = CYBER_PLANE_WEB
			I.layer = CYBER_LAYER_AVATAR
			I.color = user.color
			I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
			R.client.images += I
			var/angle = i * 90 + 45
			animate(I, pixel_x = sin(angle) * 150, pixel_y = cos(angle) * 150, time = 25)
			animate(alpha = 0, time = 5)
			addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), 31)

/// В реальном отсеке мигает свет.
/singleton/cyber_quirk/flicker/fire(mob/observer/cyberspace/user, turf/T)
	var/area/A = get_area(T)
	if (A && A.apc)
		A.apc.cyber_flicker(6)
	cyber_malfunction_fx(T, CYBER_QUIRK_COLOR, TRUE)

/singleton/cyber_quirk/recompile/fire(mob/observer/cyberspace/user, turf/T)
	user.cooldowns.Cut()
	user.data_stream_fx(T, CYBER_COLOR_LINKED, 8)

/singleton/cyber_quirk/jam/fire(mob/observer/cyberspace/user, turf/T)
	var/list/loaded = list()
	for (var/singleton/cyber_script/S in user.deck.scripts)
		loaded += S
	if (length(loaded))
		var/singleton/cyber_script/S = pick(loaded)
		user.cooldowns["[S.type]"] = world.time + 15 SECONDS
	user.command_flash()

/// Всех, кто рядом с точкой, стягивает к ней.
/singleton/cyber_quirk/gravity/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R.leaving || R.web_suspended || R.z != T.z || get_dist(R, T) > 5 || R.loc == T)
			continue
		for (var/i = 1 to 2)
			var/turf/N = get_step_towards(R, T)
			if (N && user.web.can_enter(N) && !user.web.ice_level(N) && !user.web.inside_fortress(N))
				R.shoved(N)
		R.cyber_shake(3, 4)
		R.refresh_view(TRUE)

/singleton/cyber_quirk/static_burst/fire(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.command_flash()
		R.cyber_shake(3, 6)

/// Что-то поёт в реальном мире.
/singleton/cyber_quirk/song/fire(mob/observer/cyberspace/user, turf/T)
	playsound(T, pick('sound/machines/chime.ogg', 'sound/machines/synth_yes.ogg', 'sound/machines/boop1.ogg'), 35, TRUE)
	cyber_malfunction_fx(T, CYBER_QUIRK_COLOR, FALSE)


// ---------------------------------------------------------------------------
// Жребий раунда
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// "тип скрипта" -> причуда заряда
	var/list/charge_quirks = list()

/singleton/cyber_web/proc/charge_quirk(singleton/cyber_script/S)
	. = charge_quirks["[S.type]"]
	if (!.)
		. = pick(GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_quirk))
		charge_quirks["[S.type]"] = .

/singleton/cyber_web/proc/inside_fortress(turf/T)
	for (var/datum/cyber_fortress/F in fortresses)
		if (F.contains(T))
			return TRUE
	return vault_holding(T) ? TRUE : FALSE

// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/haste_until = 0
	var/mire_until = 0

/mob/observer/cyberspace/step_delay()
	. = ..()
	if (web_suspended)
		return
	if (world.time < haste_until)
		. = max(1, . - 1)
	if (world.time < mire_until)
		. *= 2

/mob/observer/cyberspace/proc/quirk_fx(turf/T)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, CYBER_QUIRK_COLOR, 3, 6)
		sound_to(R, sound('sound/effects/phasein.ogg', volume = 18))

/// Заряженный скрипт сработал на тайле T.
/mob/observer/cyberspace/proc/after_cast(singleton/cyber_script/S, turf/T, charged)
	if (!charged || leaving || !deck || !T)
		return
	deck.add_heat(CYBER_CHARGE_HEAT)
	var/singleton/cyber_quirk/Q = web.charge_quirk(S)
	quirk_fx(T)
	Q.fire(src, T)

#undef CYBER_CHARGE_HEAT
#undef CYBER_QUIRK_COLOR
