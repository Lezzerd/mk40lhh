// ---------------------------------------------------------------------------
// ЭКСПЕРИМЕНТЫ. Недокументированное поведение Сети: каждый раунд разное, внутри раунда
// постоянное -- поэтому его можно открыть, запомнить и продать.
//
//  ЗАРЯД.   Заряженный скрипт (глиф удержан над целью) кроме своей работы вызывает причуду,
//           закреплённую за ним на этот раунд. Стоит нагрева.
//  РЕАКЦИЯ. Два разных скрипта, сработавших рядом за несколько секунд (хоть бы и от разных
//           раннеров), могут вступить в реакцию. Какая пара что даёт -- жребий раунда.
//  ЗНАК.    Росчерк мышью по полу. На раунд загадано CYBER_SIGILS знаков; Сеть иногда сама
//           чертит один из них огоньком. Неверный росчерк может огрызнуться.
//
// Игроку ничего не объясняется: только сам эффект. Новая причуда = подтип
// /singleton/cyber_quirk.
// ---------------------------------------------------------------------------
#define CYBER_SIGILS           6
#define CYBER_SIGIL_STROKE     40              // пикселей на один штрих
#define CYBER_SIGIL_HEAT       10
#define CYBER_SIGIL_COOLDOWN   (8 SECONDS)
#define CYBER_CHARGE_HEAT      12
#define CYBER_REACTION_TIME    (6 SECONDS)
#define CYBER_REACTION_CHANCE  65
#define CYBER_QUIRK_COLOR      "#e09cd0"

/singleton/cyber_quirk
	/// можно ли получить знаком
	var/good = TRUE

/singleton/cyber_quirk/proc/fire(mob/observer/cyberspace/user, turf/T)
	return

/singleton/cyber_quirk/chill/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.heat = max(0, user.deck.heat - 30)
	user.cyber_ring(user.loc, "#a0dce4", 5, 8)

/singleton/cyber_quirk/flare
	good = FALSE

/singleton/cyber_quirk/flare/fire(mob/observer/cyberspace/user, turf/T)
	user.deck.heat = min(user.deck.max_heat, user.deck.heat + 20)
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

/singleton/cyber_quirk/mire
	good = FALSE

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
		A.apc.flicker_lighting(6)
	cyber_malfunction_fx(T, CYBER_QUIRK_COLOR, TRUE)

/singleton/cyber_quirk/recompile/fire(mob/observer/cyberspace/user, turf/T)
	user.cooldowns.Cut()
	user.data_stream_fx(T, CYBER_COLOR_LINKED, 8)

/singleton/cyber_quirk/jam
	good = FALSE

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
				R.forceMove(N)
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
	/// "тип|тип" -> причуда реакции или FALSE
	var/list/reactions = list()
	/// "NESW" (штрихи) -> причуда
	var/list/sigils
	/// следы недавних скриптов: list(тип, turf, время)
	var/list/residue = list()

/singleton/cyber_web/proc/any_quirk(good_only = FALSE)
	var/list/pool = list()
	for (var/singleton/cyber_quirk/Q in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_quirk))
		if (Q.good || !good_only)
			pool += Q
	return pick(pool)

/singleton/cyber_web/proc/charge_quirk(singleton/cyber_script/S)
	. = charge_quirks["[S.type]"]
	if (!.)
		. = any_quirk()
		charge_quirks["[S.type]"] = .

/singleton/cyber_web/proc/reaction(a, b)
	var/key = (sorttext("[a]", "[b]") > 0) ? "[a]|[b]" : "[b]|[a]"
	. = reactions[key]
	if (isnull(.))
		. = prob(CYBER_REACTION_CHANCE) ? any_quirk() : FALSE
		reactions[key] = .

/singleton/cyber_web/proc/get_sigils()
	if (sigils)
		return sigils
	sigils = list()
	while (length(sigils) < CYBER_SIGILS)
		var/pattern = ""
		var/last = ""
		for (var/i = 1 to rand(3, 5))
			last = pick(list("N", "E", "S", "W") - last)
			pattern += last
		if (!sigils[pattern])
			sigils[pattern] = any_quirk(TRUE)
	return sigils

/singleton/cyber_web/proc/inside_fortress(turf/T)
	for (var/datum/cyber_fortress/F in fortresses)
		if (F.contains(T))
			return TRUE
	return (milbase && milbase.contains(T)) ? TRUE : FALSE

/singleton/cyber_web/proc/redraw_runners()
	for (var/mob/observer/cyberspace/R in runners)
		R.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/haste_until = 0
	var/mire_until = 0
	var/next_sigil = 0
	var/next_sigil_hint = 0
	var/sigil_path = ""
	var/list/sigil_anchor
	var/list/sigil_images = list()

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

/// Скрипт сработал на тайле T: заряд и реакции.
/mob/observer/cyberspace/proc/after_cast(singleton/cyber_script/S, turf/T, charged)
	if (leaving || !deck || !T)
		return
	// у этих двух заряд уже имеет свой смысл
	if (charged && !istype(S, /singleton/cyber_script/tech/vulcan) && !istype(S, /singleton/cyber_script/sysop_trap))
		deck.heat = min(deck.max_heat, deck.heat + CYBER_CHARGE_HEAT)
		var/singleton/cyber_quirk/Q = web.charge_quirk(S)
		quirk_fx(T)
		Q.fire(src, T)
	for (var/list/old in web.residue.Copy())
		if (old[3] < world.time)
			web.residue -= list(old)
			continue
		var/turf/OT = old[2]
		if (old[1] == S.type || OT.z != T.z || get_dist(OT, T) > 1)
			continue
		web.residue -= list(old)
		var/singleton/cyber_quirk/Q = web.reaction(old[1], S.type)
		if (Q)
			quirk_fx(T)
			Q.fire(src, T)
			return                       // оба следа выгорели
	web.residue += list(list(S.type, T, world.time + CYBER_REACTION_TIME))


// --- знаки ---
/mob/observer/cyberspace/proc/sigil_start(list/off)
	sigil_path = ""
	sigil_anchor = off
	sigil_images = list()

/mob/observer/cyberspace/proc/sigil_drag(list/off)
	if (!sigil_anchor)
		return
	var/dx = off[1] - sigil_anchor[1]
	var/dy = off[2] - sigil_anchor[2]
	if (max(abs(dx), abs(dy)) < CYBER_SIGIL_STROKE || length(sigil_path) > 8)
		return
	var/stroke = (abs(dx) > abs(dy)) ? (dx > 0 ? "E" : "W") : (dy > 0 ? "N" : "S")
	if (copytext(sigil_path, -1) != stroke)
		sigil_path += stroke
	sigil_images += sigil_line(sigil_anchor, off)
	sigil_anchor = off

/// Светящийся штрих на полу между двумя точками экрана.
/mob/observer/cyberspace/proc/sigil_line(list/a, list/b)
	var/dx = b[1] - a[1]
	var/dy = b[2] - a[2]
	var/image/I = image(CYBER_ICON, loc, "thread")
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR + 0.5
	I.color = CYBER_QUIRK_COLOR
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/matrix/M = matrix()
	M.Scale(max(1, sqrt(dx * dx + dy * dy)) / 32, 2)
	M.Turn(-arctan(dx, dy))
	M.Translate(a[1] + dx / 2, a[2] + dy / 2)
	I.transform = M
	client.images += I
	return I

/// TRUE, если это был росчерк, а не обычный щелчок.
/mob/observer/cyberspace/proc/sigil_finish()
	var/path = sigil_path
	var/list/images = sigil_images
	sigil_path = ""
	sigil_anchor = null
	sigil_images = list()
	for (var/image/I in images)
		animate(I, alpha = 0, time = 8)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 9)
	if (!length(path))
		return FALSE
	if (length(path) < 3)
		return TRUE
	if (world.time < next_sigil || deck.heat + CYBER_SIGIL_HEAT > deck.max_heat)
		fizzle_fx(loc, CYBER_QUIRK_COLOR)
		return TRUE
	next_sigil = world.time + CYBER_SIGIL_COOLDOWN
	var/singleton/cyber_quirk/Q = web.get_sigils()[path]
	if (Q)
		deck.heat += CYBER_SIGIL_HEAT
		for (var/image/I in images)
			I.color = "#ffffff"
		quirk_fx(loc)
		Q.fire(src, loc)
		return TRUE
	deck.heat += 3
	fizzle_fx(loc, CYBER_QUIRK_COLOR)
	if (prob(15))
		Q = pick(GET_SINGLETON(/singleton/cyber_quirk/flare), GET_SINGLETON(/singleton/cyber_quirk/mire), GET_SINGLETON(/singleton/cyber_quirk/jam))
		Q.fire(src, loc)
	return TRUE

/// Сеть изредка сама чертит один из настоящих знаков.
/mob/observer/cyberspace/proc/sigil_hint_tick()
	if (!next_sigil_hint)
		next_sigil_hint = world.time + rand(60, 150) SECONDS
	if (world.time < next_sigil_hint || web_suspended || !client)
		return
	next_sigil_hint = world.time + rand(120, 240) SECONDS
	draw_sigil_hint(pick(web.get_sigils()))

/mob/observer/cyberspace/proc/draw_sigil_hint(pattern)
	var/list/at = list(rand(-120, 120), rand(-90, 90))
	for (var/i = 1 to length(pattern))
		var/list/next = at.Copy()
		switch (copytext(pattern, i, i + 1))
			if ("N")
				next[2] += 44
			if ("S")
				next[2] -= 44
			if ("E")
				next[1] += 44
			if ("W")
				next[1] -= 44
		var/image/I = sigil_line(at, next)
		I.alpha = 0
		animate(I, alpha = 0, time = i * 5)
		animate(alpha = 190, time = 3)
		animate(alpha = 0, time = 30)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), i * 5 + 34)
		at = next

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving && !QDELETED(src))
		sigil_hint_tick()

#undef CYBER_SIGILS
#undef CYBER_SIGIL_STROKE
#undef CYBER_SIGIL_HEAT
#undef CYBER_SIGIL_COOLDOWN
#undef CYBER_CHARGE_HEAT
#undef CYBER_REACTION_TIME
#undef CYBER_REACTION_CHANCE
#undef CYBER_QUIRK_COLOR
