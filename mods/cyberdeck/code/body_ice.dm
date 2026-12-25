// ---------------------------------------------------------------------------
// ЛЁД ИМПЛАНТОВ: один на человека, закрывает всё его железо сразу.
//  Ставится при появлении на смене (уровень -- по должности) или на столе реконфигурации
//  с дискеты (reconfig_table.dm). Разогнанный человек льда не держит (overclock.dm).
//  Разбитый лёд нарастает целиком через CYBER_BODY_OPEN_TIME.
// ---------------------------------------------------------------------------
#define CYBER_BODY_OPEN_TIME   (45 SECONDS)   // сколько импланты открыты после пролома
#define CYBER_BODY_REGROW      (40 SECONDS)   // недобитый лёд затягивается без новых ударов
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
	if (cyber_ice_damage && world.time > cyber_ice_hit_at + CYBER_BODY_REGROW)
		cyber_ice_damage = 0
	return cyber_ice.layers - cyber_ice_damage

/mob/living/carbon/human/proc/hit_body_ice(power)
	. = body_ice_left() - power
	cyber_ice_damage += power
	cyber_ice_hit_at = world.time
	if (. <= 0)
		cyber_ice_damage = 0
		cyber_ice_open_until = world.time + CYBER_BODY_OPEN_TIME
		to_chat(src, SPAN_DANGER("<b>[cyber_ice.name] BREACHED.</b> Your implants are open to the network."))
		sound_to(src, sound('sound/machines/warning-buzzer.ogg', volume = 40))

/// path -- тип льда или null (снять).
/mob/living/carbon/human/proc/set_body_ice(path)
	cyber_ice = path ? GET_SINGLETON(path) : null
	cyber_ice_damage = 0
	cyber_ice_open_until = 0


// ---------------------------------------------------------------------------
// Виды льда
// ---------------------------------------------------------------------------
/singleton/cyber_body_ice
	var/name = "STANDARD ICE"
	var/desc = "Consumer-grade. Slows an intruder down and heats their deck."
	var/color = CYBER_COLOR_ICE
	var/layers = 2
	var/heat = 4

/// Ответ льда на каждый удар.
/singleton/cyber_body_ice/proc/react(mob/observer/cyberspace/runner, mob/living/carbon/human/H)
	runner.deck.heat = min(runner.deck.max_heat, runner.deck.heat + heat)

/singleton/cyber_body_ice/proc/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	if (world.time < H.cyber_ice_warned)
		return
	H.cyber_ice_warned = world.time + CYBER_BODY_WARN_GAP
	to_chat(H, SPAN_WARNING("Cold needles behind your eyes: something is chipping at your [name]."))
	sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 25))

/// Корпоративный: выдаёт раннера -- носителю и журналу NTNet.
/singleton/cyber_body_ice/corporate
	name = "CORPORATE ICE"
	desc = "Traces the intrusion back to where the intruder is plugged in and reports it."
	color = CYBER_COLOR_ICE_HARD
	layers = 3
	heat = 6

/singleton/cyber_body_ice/corporate/warn(mob/living/carbon/human/H, mob/observer/cyberspace/runner)
	if (world.time < H.cyber_ice_warned)
		return
	..()
	var/turf/T = get_turf(runner.body)
	to_chat(H, SPAN_DANGER("<b>TRACE:</b> the intruder is plugged in at [T ? cyber_area_name(T) : "an unknown location"]."))
	if (ntnet_global)
		ntnet_global.add_log_with_ids_check("Implant intrusion traced to [T ? cyber_area_name(T) : "an unknown location"].")
	runner.console_error("CORPORATE ICE: trace complete. They know where your body is.")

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


// BREACH берёт и людей: мягкий снимает два слоя, жёсткий -- три.
/singleton/cyber_script/breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	var/mob/living/carbon/human/H = user.aug_at(T)
	var/obj/O = user.node_at(T)
	// КПК в кармане раскрыт на том же тайле: пока человек вне прокси, скрипт бьёт в КПК
	if (H && !H.body_ice_open() && (!O || (cyber_anchor(O) == H && user.web.proxy_covering(H))))
		return user.run_script(src, H, charged ? "hard" : "soft")
	return ..()

/singleton/cyber_script/breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return ..()
	if (H.body_ice_open())
		return "There is no ICE on that signature."
	if (mode == "hard" && user.deck.heat + CYBER_BREACH_HARD_HEAT > user.deck.max_heat)
		return "The deck is too hot for a hard breach."
	return user.body_denial(H)

/singleton/cyber_script/breach/use(mob/observer/cyberspace/user, atom/target, mode)
	if (!ishuman(target))
		return ..()
	if (mode == "hard")
		user.deck.heat = min(user.deck.max_heat, user.deck.heat + CYBER_BREACH_HARD_HEAT)
		cyber_sparks(target, 3)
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


// ---------------------------------------------------------------------------
// Дискеты: многоразовые
// ---------------------------------------------------------------------------
/obj/item/cyber_ice_disk
	name = "ICE disk (standard)"
	desc = "An intrusion countermeasure image for implanted hardware. It is written with a neural reconfiguration table and can be used again and again."
	icon = CYBER_ICON
	icon_state = "ice_disk"
	w_class = ITEM_SIZE_TINY
	var/singleton/cyber_body_ice/ice = /singleton/cyber_body_ice

/obj/item/cyber_ice_disk/Initialize()
	. = ..()
	ice = GET_SINGLETON(ice)
	color = ice.color

/obj/item/cyber_ice_disk/examine(mob/user, distance)
	. = ..()
	if (distance <= 1)
		to_chat(user, SPAN_NOTICE("[ice.name], [ice.layers] layers. [ice.desc]"))

/obj/item/cyber_ice_disk/corporate
	name = "ICE disk (corporate)"
	ice = /singleton/cyber_body_ice/corporate

/obj/item/cyber_ice_disk/black
	name = "ICE disk (black)"
	ice = /singleton/cyber_body_ice/black

/obj/item/cyber_ice_disk/military
	name = "ICE disk (military)"
	ice = /singleton/cyber_body_ice/black/military

/datum/uplink_item/item/augment/cyber_black_ice
	name = "Black ICE disk"
	desc = "A reusable disk with lethal ICE for implants. Whoever tries to hack you pays with their deck and their brain. Needs a neural reconfiguration table to install."
	item_cost = 16
	path = /obj/item/cyber_ice_disk/black

/singleton/cyber_mil_file/black_ice
	name = "Black ICE image"
	faction = "HEPH"
	build_path = /obj/item/cyber_ice_disk/black
	materials = list(MATERIAL_STEEL = 2000, MATERIAL_GLASS = 2000, MATERIAL_GOLD = 1000)

/singleton/cyber_mil_file/military_ice
	name = "Military ICE image"
	faction = "FLEET"
	build_path = /obj/item/cyber_ice_disk/military
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 3000, MATERIAL_GOLD = 2000, MATERIAL_DIAMOND = 1000)
	weight = 6

#undef CYBER_BODY_OPEN_TIME
#undef CYBER_BODY_REGROW
#undef CYBER_BODY_WARN_GAP
