// ---------------------------------------------------------------------------
// СКРИПТЫ ПРОТИВ ОХРАНЫ БАЗ ДАННЫХ. Оба добываются только сборкой из схематик.
//
//  TURNCOAT -- бросить в стража, охотника или трассировщика: CYBER_TURN_TIME он рубит
//    остальных за раннера. Потом приходит в себя и идёт за раннером, не отвлекаясь на гусара.
//    Промах тратит нагрев. Больше одного предателя не бывает.
//  ROSETTA -- бросить на ядро военного архива: называет цифру, которой в шифре НЕТ, попытку не
//    тратит. На один архив -- CYBER_ROSETTA_MAX раза на всех раннеров.
//    Исключённые цифры диск шифра больше не показывает.
// ---------------------------------------------------------------------------
#define CYBER_TURN_TIME      (20 SECONDS)
#define CYBER_TURN_RANGE     8
#define CYBER_TURN_GAP       (2 SECONDS)     // передышка предателя между ударами
#define CYBER_TURN_LEASH     2
#define CYBER_TURN_GRUDGE    (30 SECONDS)    // сколько он ещё охотится, очнувшись
#define CYBER_TURN_COLOR     "#9db56a"
#define CYBER_ROSETTA_MAX    2
#define CYBER_GLYPH_DX       12              // от угла клетки шрифта до её середины
#define CYBER_GLYPH_DY       10
#define CYBER_ROSETTA_COLOR  "#ffe08a"

// ---------------------------------------------------------------------------
// TURNCOAT
// ---------------------------------------------------------------------------
/singleton/cyber_script/turncoat
	name = "TURNCOAT"
	desc = "Rewrites the loyalty of one sentry, hunter or tracer. For twenty seconds it cuts down the others for you. Then it remembers who did this to it."
	heat = 22
	cooldown = 60 SECONDS
	command = "turncoat"
	usage = "turncoat"
	hand = "hand_turncoat"
	hand_color = CYBER_TURN_COLOR
	aim = "any"
	schematic_weight = 5
	schematic_power = 50
	source = {"on "turncoat" or release(HUNTER):
  swap(HUNTER.master, me); lasts 20s
  it will hunt its own pack
  miss: the heat stays, the hunter too
// afterwards it remembers your face. be elsewhere"}

/obj/item/cyber_script_chip/turncoat
	script_type = /singleton/cyber_script/turncoat

/singleton/cyber_script/turncoat/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/any = FALSE
	for (var/datum/cyber_entity/sentry/S in user.sentries)
		if (S.finished)
			continue
		if (S.turned_until)
			return "One traitor at a time."
		any = TRUE
	return any ? null : "Nobody is hunting you."

/// target -- тайл, куда попал бросок; без него (из консоли) -- ближайший страж.
/singleton/cyber_script/turncoat/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : CYBER_TURN_RANGE)
	if (S)
		S.turn_coat()
	else
		user.console_error("TURNCOAT: missed.")

/singleton/cyber_script/turncoat/cast(mob/observer/cyberspace/user, turf/T, charged)
	var/hit = user.sentry_near(T, 1)
	return user.run_script(src, T) && hit

/// Ближайший живой страж не дальше range от тайла.
/mob/observer/cyberspace/proc/sentry_near(turf/T, range)
	var/best = range + 1
	for (var/datum/cyber_entity/sentry/S in sentries)
		if (S.finished || S.turned_until || !S.spot || S.spot.z != T.z)
			continue
		var/d = get_dist(T, S.spot)
		if (d < best)
			best = d
			. = S

/datum/cyber_entity/sentry
	/// до какого времени страж на стороне раннера; 0 -- враг
	var/turned_until = 0
	/// очнувшийся предатель не отвлекается на гусара
	var/grudge = FALSE
	var/next_blow = 0
	var/old_color

/datum/cyber_entity/sentry/proc/turn_coat()
	turned_until = world.time + CYBER_TURN_TIME
	expire = max(expire, turned_until + CYBER_TURN_GRUDGE)
	old_color = body.color
	animate(body, color = CYBER_TURN_COLOR, time = 3, flags = ANIMATION_PARALLEL)
	runner.cyber_ring(spot, CYBER_TURN_COLOR, 3, 6)
	runner.data_stream_fx(spot, CYBER_TURN_COLOR, 6)
	sound_to(runner, sound('sound/machines/synth_yes.ogg', volume = 30))
	runner.console_print("TURNCOAT: it is yours for [CYBER_TURN_TIME / 10]s.", CYBER_TURN_COLOR)

/datum/cyber_entity/sentry/proc/come_to()
	turned_until = 0
	grudge = TRUE
	animate(body, color = old_color, time = 2, flags = ANIMATION_PARALLEL)
	runner.cyber_ring(spot, CYBER_COLOR_BREACHED, 4, 6)
	sound_to(runner, sound('sound/machines/warning-buzzer.ogg', volume = 30))
	runner.console_error("TURNCOAT: it remembers you.")

/datum/cyber_entity/sentry/tick()
	if (!turned_until || finished || !runner || !runner.client || runner.leaving || runner.web_suspended || runner.z != spot.z)
		return ..()
	if (world.time > turned_until)
		come_to()
		return
	var/datum/cyber_entity/sentry/prey
	var/best = INFINITY
	for (var/datum/cyber_entity/sentry/S in runner.sentries)
		if (S == src || S.finished || !S.spot || S.spot.z != spot.z)
			continue
		var/d = get_dist(spot, S.spot)
		if (d < best)
			best = d
			prey = S
	if (!prey)
		if (get_dist(spot, runner) > CYBER_TURN_LEASH)
			walk_to_turf(get_turf(runner))
		return
	if (best > 1)
		walk_to_turf(prey.spot)
		return
	if (world.time < next_blow)
		return
	next_blow = world.time + CYBER_TURN_GAP
	runner.cyber_ring(prey.spot, CYBER_TURN_COLOR, 2, 4)
	sound_to(runner, sound('sound/effects/bsd_zap_2.ogg', volume = 30))
	prey.cut_down()


// ---------------------------------------------------------------------------
// ROSETTA
// ---------------------------------------------------------------------------
/singleton/cyber_script/rosetta
	name = "ROSETTA"
	desc = "Compares a military cipher with older ones and names a digit that is not in it. Costs no attempt, but each vault gives in only twice."
	heat = 45
	cooldown = 30 SECONDS
	command = "rosetta"
	usage = "rosetta"
	hand = "hand_rosetta"
	hand_color = CYBER_ROSETTA_COLOR
	aim = "any"
	schematic_weight = 5
	schematic_power = 40
	source = {"on "rosetta" or release(RED CORE):
  compare(cipher, every dead language we know)
  return one digit that is NOT there
  works twice per vault. the lock does not count it
// it reads what is missing. draw your own conclusions"}

/obj/item/cyber_script_chip/rosetta
	script_type = /singleton/cyber_script/rosetta

/datum/cyber_fortress/military
	/// цифры, которых в шифре точно нет (раскрыты ROSETTA)
	var/list/absent = list()

/datum/cyber_fortress/military/proc/hidden_absent()
	. = list()
	for (var/n = 1 to CYBER_DIAL_MAX)
		if (!(n in code) && !(n in absent))
			. += n

/singleton/cyber_script/rosetta/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (!M || !M.contains(user) || get_dist(user, M.core) > CYBER_ACCESS_RANGE)
		return "ROSETTA: no military core within reach."
	if (M.unlocked)
		return "The cipher is already broken."
	if (length(M.absent) >= CYBER_ROSETTA_MAX || !length(M.hidden_absent()))
		return "ROSETTA: this vault has nothing more to say."
	return null

/singleton/cyber_script/rosetta/cast(mob/observer/cyberspace/user, turf/T, charged)
	var/datum/cyber_fortress/military/M = user.web.milbase
	return M && T.z == M.core.z && get_dist(T, M.core) <= 1 && user.run_script(src)

/singleton/cyber_script/rosetta/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_fortress/military/M = user.web.milbase
	var/n = pick(M.hidden_absent())
	M.absent += n
	for (var/mob/observer/cyberspace/R in user.onlookers(M.core))
		R.struck_digit_fx(M.core, n)
	user.data_stream_fx(M.core, CYBER_ROSETTA_COLOR, 8)
	sound_to(user, sound('sound/machines/triple_beep.ogg', volume = 30))
	user.console_print("ROSETTA: no [n] in this cipher. ([length(M.absent)]/[CYBER_ROSETTA_MAX])", CYBER_ROSETTA_COLOR)
	if (user.petal_anchor == M.core)       // раскрытый диск перестроить без этой цифры
		user.open_dial(M)

/// Над ядром всплывает зачёркнутая цифра.
/mob/observer/cyberspace/proc/struck_digit_fx(turf/T, n)
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_FX
	I.color = CYBER_ROSETTA_COLOR
	I.appearance_flags = PIXEL_SCALE
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	// место -- в transform: сдвиг pixel_x вместе с картинкой не растёт. Глиф стоит в углу клетки.
	var/image/G = image(cyber_font_icon(), "[n]")
	G.transform = matrix(1, 0, CYBER_GLYPH_DX, 0, 1, CYBER_GLYPH_DY)
	I.overlays += G
	var/image/strike = image(CYBER_ICON, "thread")
	strike.color = CYBER_COLOR_BREACHED
	strike.appearance_flags = RESET_COLOR
	strike.transform = matrix(matrix(0.4, 0, 0, 0, 1, 0), -40, MATRIX_ROTATE)
	I.overlays += strike
	client.images += I
	I.transform = matrix(2, 0, 0, 0, 2, 56)
	animate(I, transform = matrix(4, 0, 0, 0, 4, 88), time = 12, easing = QUAD_EASING | EASE_OUT)
	animate(alpha = 0, time = 14)
	addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 27)

#undef CYBER_TURN_TIME
#undef CYBER_TURN_RANGE
#undef CYBER_TURN_GAP
#undef CYBER_TURN_LEASH
#undef CYBER_TURN_GRUDGE
#undef CYBER_TURN_COLOR
#undef CYBER_ROSETTA_MAX
#undef CYBER_GLYPH_DX
#undef CYBER_GLYPH_DY
#undef CYBER_ROSETTA_COLOR
