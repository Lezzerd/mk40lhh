// ---------------------------------------------------------------------------
// ЛЁД ИМПЛАНТОВ: один на человека, закрывает всё его железо сразу.
//  Ставится при появлении на смене (уровень -- по должности) или на столе реконфигурации
//  с дискеты (reconfig_table.dm). Разогнанный человек льда не держит (overclock.dm).
//  Разбитый лёд нарастает целиком через open_time. Лёд разных фирм -- ice_brands.dm.
//  В СЕТИ тот же лёд держит удары за деку: слой стоит soak нагрева. Кончился --
//  всё идёт в деку, а импланты открыты взлому: пора отступать.
// ---------------------------------------------------------------------------
#define CYBER_BODY_WARN_GAP    (8 SECONDS)

/mob/living/carbon/human
	var/singleton/cyber_body_ice/cyber_ice
	var/cyber_ice_damage = 0
	var/cyber_ice_hit_at = 0
	var/cyber_ice_open_until = 0
	var/cyber_ice_warned = 0
	var/cyber_ice_hunter = 0

/// Импланты сейчас ничем не закрыты.
/mob/living/carbon/human/proc/body_ice_open()
	return !cyber_ice || cyber_ice_open_until > world.time

/mob/living/carbon/human/proc/body_ice_left()
	if (body_ice_open())
		return 0
	if (cyber_ice_damage && world.time > cyber_ice_hit_at + cyber_ice.regrow)
		cyber_ice_damage = 0
	return cyber_ice.layers - cyber_ice_damage

/mob/living/carbon/human/proc/hit_body_ice(power)
	var/left = body_ice_left()
	if (power < 50)                         // больше -- лёд не бьют, а снимают целиком
		power = cyber_ice.soften(src, power)
	. = left - power
	cyber_ice_damage += power
	cyber_ice_hit_at = world.time
	if (. <= 0)
		cyber_ice_damage = 0
		cyber_ice_open_until = world.time + cyber_ice.open_time
		to_chat(src, SPAN_DANGER("<b>[cyber_ice.name] BREACHED.</b> Your implants are open to the network."))
		sound_to(src, sound('sound/machines/warning-buzzer.ogg', volume = 40))
		cyber_ice.broken(src)

/// path -- тип льда или null (снять).
/mob/living/carbon/human/proc/set_body_ice(path)
	cyber_ice = path ? GET_SINGLETON(path) : null
	cyber_ice_damage = 0
	cyber_ice_open_until = 0
	cyber_recheck_intrusion()


// ---------------------------------------------------------------------------
// Виды льда
// ---------------------------------------------------------------------------
/singleton/cyber_body_ice
	var/name = "STANDARD ICE"
	var/desc = "Consumer-grade. Slows an intruder down and heats their deck."
	var/color = CYBER_COLOR_ICE
	var/layers = 2
	var/heat = 4
	var/maker
	/// столько нагрева удара держит один слой в Сети
	var/soak = 20
	/// сколько импланты открыты после пролома
	var/open_time = 45 SECONDS
	/// через сколько без ударов недобитый лёд цел
	var/regrow = 40 SECONDS
	/// лишние тики на шаг аватара хозяина
	var/slow = 0

/singleton/cyber_body_ice/proc/soften(mob/living/carbon/human/H, power)
	return power

/singleton/cyber_body_ice/proc/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	return

/singleton/cyber_body_ice/proc/broken(mob/living/carbon/human/H)
	return

/// Ответ льда на каждый удар.
/singleton/cyber_body_ice/proc/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	runner.deck.add_heat(heat)
	bite(runner, H)

/// Лёд заметил взлом. Носитель об этом не узнаёт.
/singleton/cyber_body_ice/proc/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	return

/// Корпоративный: пеленгует раннера -- его тело видно в NETSTAT, как после TRACE.
/singleton/cyber_body_ice/corporate
	name = "CORPORATE ICE"
	desc = "Traces the intrusion back to where the intruder is plugged in and leaves the address in NETSTAT."
	color = CYBER_COLOR_ICE_HARD
	layers = 3
	heat = 6

/singleton/cyber_body_ice/corporate/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	if (world.time < H.cyber_ice_warned)
		return
	H.cyber_ice_warned = world.time + CYBER_BODY_WARN_GAP
	runner.traced_until = max(runner.traced_until, world.time + 5 MINUTES)
	runner.console_error("CORPORATE ICE: trace complete. Your body shows up in NETSTAT for five minutes.")

/// Чёрный: жжёт деку и мозг.
/singleton/cyber_body_ice/black
	name = "BLACK ICE"
	desc = "Illegal. Every blow burns the intruder's deck and brain."
	color = CYBER_COLOR_ICE_BLACK
	layers = 4
	heat = 8

/singleton/cyber_body_ice/black/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	..()
	runner.deck.take_internal_damage(rand(2, 4))
	if (istype(runner.body))
		runner.body.adjustBrainLoss(rand(1, 3))
	runner.cyber_shake(3, 4)
	sound_to(runner, sound('sound/effects/screech.ogg', volume = 25))
	runner.console_error("[name]: neural feedback. You taste blood.")

/// Военный: то же и охотник по следу раннера, раз на цель в полминуты.
/singleton/cyber_body_ice/black/military
	name = "MILITARY ICE"
	desc = "Fleet issue. Burns the intruder and releases a hunter that follows them through the Web."
	color = CYBER_COLOR_MIL
	layers = 6
	heat = 10

/singleton/cyber_body_ice/black/military/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	..()
	if (world.time < H.cyber_ice_hunter)
		return
	H.cyber_ice_hunter = world.time + 30 SECONDS
	// охотнику нужна крепость-хозяин: заводим безымянную с ядром поодаль от раннера
	var/list/spots = list()
	for (var/turf/T in range(7, runner))
		if (get_dist(T, runner) >= 5 && runner.web.can_enter(T))
			spots += T
	if (!length(spots))
		return
	var/datum/cyber_fortress/F = new
	F.name = name
	F.color = color
	F.core = pick(spots)
	runner.spawn_killer(F)
	runner.console_error("MILITARY ICE: a hunter has your scent.")


// ---------------------------------------------------------------------------
// Удары в Сети
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// лёд раннера разбит, он ещё не знает, что тот нарос
	var/ice_was_down = FALSE

/// Лёд принял удар на себя. Последний слой гибнет, но и этот удар до деки не доходит.
/// quiet -- пуля из очереди. У ИИ и энграмм тела нет, льда тоже.
/mob/observer/cyberspace/proc/ice_soak(heat, source, quiet = FALSE)
	var/mob/living/carbon/human/H = body
	if (!istype(H) || heat <= 0 || H.body_ice_open())
		return FALSE
	var/singleton/cyber_body_ice/ice = H.cyber_ice
	var/left = H.hit_body_ice(heat / ice.soak)
	if (!quiet && struck_by && !QDELETED(struck_by) && !struck_by.leaving && struck_by.deck)
		ice.bite(struck_by, H)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.ice_shards(loc, quiet ? 2 : 6, 22, ice.color)
	if (left > 0)
		if (!quiet)
			cyber_ring(loc, ice.color, 1, 5)
			cyber_shake(2, 3)
			H.cyber_show_strike(ice, left)
		sound_to(src, sound('sound/effects/Glasshit.ogg', volume = quiet ? 15 : 35))
		return TRUE
	ice_was_down = TRUE
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		R.ice_shards(loc, 14, 30, ice.color)
		R.cyber_ring(loc, "#ffffff", 3, 7)
	H.cyber_show_strike(ice, left)
	cyber_title("ICE DOWN", source, CYBER_COLOR_PURGE)
	cyber_shake(4, 6)
	sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 50))
	return TRUE

/mob/observer/cyberspace/tick()
	. = ..()
	if (!ice_was_down || leaving || QDELETED(src))
		return
	var/mob/living/carbon/human/H = body
	if (!istype(H) || !H.cyber_ice)
		ice_was_down = FALSE
	else if (!H.body_ice_open())
		ice_was_down = FALSE
		cyber_ring(loc, H.cyber_ice.color, 2, 6)
		console_print("[H.cyber_ice.name]: SEALED.", H.cyber_ice.color)
		sound_to(src, sound('sound/effects/phasein.ogg', volume = 25))

/mob/observer/cyberspace/status_lines()
	. = ..()
	var/mob/living/carbon/human/H = body
	if (istype(H))
		. += "ICE   [H.cyber_ice ? cyber_bar(H.body_ice_left(), H.cyber_ice.layers) : "NONE"]"


// BREACH берёт и людей: мягкий снимает два слоя, жёсткий -- три.
/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return ..()
	if (H.body_ice_open())
		return "There is no ICE on that signature."
	if (mode == "hard" && !user.deck.can_take(CYBER_BREACH_HARD_HEAT))
		return "The deck is too hot for a hard breach."
	return user.body_denial(H)

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target, mode)
	if (!ishuman(target))
		return ..()
	if (mode == "hard")
		user.deck.add_heat(CYBER_BREACH_HARD_HEAT)
		cyber_hard_echo(target)
	user.strike_body_ice(target, mode == "hard" ? 3 : 2)


/// КПК в кармане и железо под кожей -- на одном тайле: сначала выбрать, что из них.
/mob/observer/cyberspace/click_node(obj/O, list/mods)
	var/mob/living/carbon/human/H = cyber_anchor(O)
	if (!length(mods) || mods["carried"] || !istype(H) || H == body || mods["ctrl"] || mods["alt"] || !body_visible(H) || !length(H.cyber_hardware()))
		return ..()
	open_petals(H, list("implants" = "petal_chip", "device" = "petal_dive"), CYBER_COLOR_AUGMENTED, new Callback(src, PROC_REF(carrier_choice), H, O, mods), TRUE)

/mob/observer/cyberspace/proc/carrier_choice(mob/living/carbon/human/H, obj/O, list/mods, label)
	close_petals()
	if (leaving || QDELETED(H))
		return
	if (label == "implants")
		hack_human(H)
	else if (!QDELETED(O))
		mods["carried"] = "1"
		click_node(O, mods)


// ---------------------------------------------------------------------------
// Лёд при появлении на смене
// ---------------------------------------------------------------------------
/datum/controller/subsystem/jobs/equip_rank(mob/living/carbon/human/H, rank, joined_late = 0)
	. = ..()
	var/mob/living/carbon/human/crew = ishuman(.) ? . : H
	if (!istype(crew) || QDELETED(crew) || crew.cyber_ice || !cyber_is_augmented(crew))
		return
	var/datum/job/job = get_by_title(rank)
	var/corporate = job && (job.head_position || (job.department_flag & (COM|SEC)))
	crew.set_body_ice(corporate ? /singleton/cyber_body_ice/corporate : /singleton/cyber_body_ice)
	to_chat(crew, SPAN_NOTICE("Your implants are covered by [crew.cyber_ice.name]."))


/datum/uplink_item/item/augment/cyber_black_ice
	name = "Black ICE crystal"
	desc = "A data crystal with lethal ICE for implants. Whoever tries to hack you pays with their deck and their brain. Needs a neural reconfiguration table to install."
	item_cost = 16
	path = /obj/item/stock_parts/computer/hard_drive/portable/cyber/ice_black

/singleton/cyber_mil_file/black_ice
	name = "Black ICE source code"
	faction = "HEPH"
	source = /singleton/cyber_script/ice_image/black

/singleton/cyber_mil_file/military_ice
	name = "Military ICE source code"
	faction = "FLEET"
	source = /singleton/cyber_script/ice_image/military
	weight = 6

#undef CYBER_BODY_WARN_GAP
