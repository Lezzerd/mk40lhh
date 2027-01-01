// ---------------------------------------------------------------------------
// ЗАКРЫТЫЙ ГРУЗ (снабжение). Отдельный заказ: тяжёлый ящик с тремя случайными небоевыми аугментами. Что внутри,
// не знает никто, а носители не чищены:
//   * в Сети запертый ящик -- устройство. Связавшись с ним, раннер один раз снимает с него обрывок исходника;
//   * сущности чуют его издалека и забираются внутрь (до CYBER_CARGO_ROOM штук). Снаружи слышно только стук;
//   * при вскрытии всё, что внутри, выходит. Чаще всего кто-то уже приехал, изредка -- двое.
// Везут его руками. Вскрыть в отрезанном отсеке (airgap.dm) -- и выйти будет некуда.
// ---------------------------------------------------------------------------
#define CYBER_CARGO_STOWAWAY 75              // %, что кто-то приехал уже внутри
#define CYBER_CARGO_SECOND   25              // %, что приехал не один
#define CYBER_CARGO_ROOM     3
#define CYBER_CARGO_SMELL    14              // не дальше, чем сущность держит добычу (infestation.dm)
#define CYBER_CARGO_COUNT    3

/singleton/cyber_web
	/// запертые ящики
	var/list/cargo = list()

/obj/structure/closet/crate/large/cyber_cargo
	name = "sealed augment crate"
	desc = "A heavy crate with a customs seal from three ports ago. The declaration says \"assorted neural hardware, used\" and nothing else. Something inside is still drawing power."
	closet_appearance = /singleton/closet_appearance/large_crate/secure
	var/sealed = TRUE
	/// исходник с него уже сняли
	var/drained = FALSE
	/// виды сущностей, которые сидят внутри
	var/list/stowaways = list()

/obj/structure/closet/crate/large/cyber_cargo/Initialize()
	. = ..()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo += src
	if (prob(CYBER_CARGO_STOWAWAY))
		stowaways += pick(cyber_wild_anomalies())
		if (prob(CYBER_CARGO_SECOND))
			stowaways += pick(cyber_wild_anomalies())
	return INITIALIZE_HINT_LATELOAD             // заказанный ящик сборка сама не наполняет, только стоящий на карте

/obj/structure/closet/crate/large/cyber_cargo/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo -= src
	return ..()

/obj/structure/closet/crate/large/cyber_cargo/WillContain()
	. = list()
	var/list/pool = list(
		/obj/item/organ/internal/augment/active/hud/health,
		/obj/item/organ/internal/augment/active/hud/janitor,
		/obj/item/organ/internal/augment/active/hud/science,
		/obj/item/organ/internal/augment/active/hud/security,
		/obj/item/organ/internal/augment/active/iatric_monitor,
		/obj/item/organ/internal/augment/active/internal_air_system,
		/obj/item/organ/internal/augment/active/leukocyte_breeder,
		/obj/item/organ/internal/augment/active/polytool/engineer,
		/obj/item/organ/internal/augment/active/polytool/surgical,
		/obj/item/organ/internal/augment/active/item/adaptive_binoculars,
		/obj/item/organ/internal/augment/active/item/corrective_lenses,
		/obj/item/organ/internal/augment/active/item/glare_dampeners,
		/obj/item/organ/internal/augment/active/item/neuroport,
		/obj/item/organ/internal/augment/active/chipset,
		/obj/item/organ/internal/augment/circadian_conditioner,
		/obj/item/organ/internal/augment/codex_access,
		/obj/item/organ/internal/augment/emergency_battery,
		/obj/item/organ/internal/augment/neurostimulator_implant,
		/obj/item/organ/internal/augment/pain_assistant,
		/obj/item/organ/internal/augment/recycler_suite,
		/obj/item/organ/internal/augment/skeletal_bracing,
		/obj/item/organ/internal/augment/ultraviolet_shielding)
	for (var/i = 1 to CYBER_CARGO_COUNT)
		.[pick_n_take(pool)] = 1

/obj/structure/closet/crate/large/cyber_cargo/open()
	. = ..()
	if (.)
		break_seal()

/obj/structure/closet/crate/large/cyber_cargo/on_death()
	break_seal()
	return ..()

/obj/structure/closet/crate/large/cyber_cargo/proc/break_seal()
	if (!sealed)
		return
	sealed = FALSE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.cargo -= src
	web.view_rev++
	var/turf/T = get_turf(src)
	for (var/path in stowaways)
		var/datum/cyber_anomaly/A = web.spawn_anomaly(path, T)
		if (!A)
			continue
		cyber_malfunction_fx(src, A.color, TRUE)
		playsound(T, A.cry, 45, FALSE)
		cyber_blink_lights(T, 6, 4, 5)
		visible_message(SPAN_WARNING("Something flickers out of \the [src], and it is not light."))
	stowaways.Cut()

/// Сущность залезла внутрь.
/obj/structure/closet/crate/large/cyber_cargo/proc/take_in(datum/cyber_anomaly/A)
	stowaways += A.type
	playsound(src, 'sound/effects/clang.ogg', 35, TRUE)
	visible_message(SPAN_WARNING("\The [src] jolts, as if something inside it turned over."))
	A.vanish()


// ---------------------------------------------------------------------------
// Сущности
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/hunt()
	if (file_type && !ishuman(prey) && !istype(prey, /obj/structure/closet/crate/large/cyber_cargo))
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		for (var/obj/structure/closet/crate/large/cyber_cargo/C in web.cargo)
			var/turf/T = get_turf(C)
			if (T && T.z == spot.z && get_dist(T, spot) <= CYBER_CARGO_SMELL && length(C.stowaways) < CYBER_CARGO_ROOM && !is_sated(C))
				prey = C
				meals = 0
				next_hunt = world.time + 10 SECONDS
				return
	return ..()

/datum/cyber_anomaly/prey_holds()
	var/obj/structure/closet/crate/large/cyber_cargo/C = prey
	if (istype(C) && (!C.sealed || length(C.stowaways) >= CYBER_CARGO_ROOM))
		return FALSE
	return ..()

/datum/cyber_anomaly/fed()
	var/obj/structure/closet/crate/large/cyber_cargo/C = prey
	if (!dead && istype(C) && get_dist(spot, C) <= 1)
		C.take_in(src)
		return
	return ..()


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/singleton/cyber_node/cargo
	name = "Cargo"
	desc = "A crate full of second-hand hardware. Not all of it was wiped."
	machine_types = list(/obj/structure/closet/crate/large/cyber_cargo)
	security = 1

/singleton/cyber_node/cargo/is_dead(obj/O)
	var/obj/structure/closet/crate/large/cyber_cargo/C = O
	return !C.sealed

/singleton/cyber_node/cargo/interact(mob/observer/cyberspace/user, obj/O)
	var/obj/structure/closet/crate/large/cyber_cargo/C = O
	var/list/pool = user.web.loose_code()
	if (!C.sealed || C.drained || !length(pool))
		user.console_error("CARGO: nothing left but firmware.")
		return
	if (!user.deck || length(user.deck.loot) >= user.deck.loot_max)
		user.console_error("The deck cache is full. Write it to a drive first.")
		return
	C.drained = TRUE
	var/script = pickweight(pool)
	user.web.taken_code |= script
	user.deck.loot += new /datum/cyber_cipher (script)
	user.console_print("CARGO: somebody forgot to wipe this. Source fragment copied.", CYBER_COLOR_LINKED)
	user.data_stream_fx(get_turf(C), CYBER_COLOR_LINKED, 6)
	sound_to(user, sound('sound/machines/twobeep.ogg', volume = 30))
	cyber_malfunction_fx(C, CYBER_COLOR_LINKED, FALSE)

/singleton/hierarchy/supply_pack/supply/cyber_cargo
	name = "Neural - Assorted used augments (no returns)"
	containertype = /obj/structure/closet/crate/large/cyber_cargo
	cost = 80
	containername = "sealed augment crate"

#undef CYBER_CARGO_STOWAWAY
#undef CYBER_CARGO_SECOND
#undef CYBER_CARGO_ROOM
#undef CYBER_CARGO_SMELL
#undef CYBER_CARGO_COUNT
