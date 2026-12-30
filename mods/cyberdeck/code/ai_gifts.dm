// ---------------------------------------------------------------------------
// ДАРЫ И ОКНО В ЯДРЕ.
//
// GIFT -- то, чем ИИ торгует с экипажем. Кроме него, этого не умеет никто: ни раннеры, ни сисоп, ни
// техники. Половина даров не требует от того, кто их получает, ни деки, ни имплантов. Чем и за что
// платят, игра не решает: это инструмент, а не задание.
//
// Щелчок по цели, GIFT в её меню -- и лепестки показывают то, что ей подходит. Устройство должно быть уже его
// (DOMINION); человека видно, только если в нём есть железо. Платит ИИ жаром.
//   шлюз       FREE DOOR   пять минут открывается перед кем угодно;
//   APC        POUR        батарея полна;
//              OVERDRIVE   фабрикаторы отсека работают втрое быстрее, пять минут;
//              FREE GOODS  автоматы отсека ничего не берут за товар, пять минут;
//   воздух     BREATH      отсек снова полон чистого тёплого воздуха;
//   консоль, КПК  LETTER   лист бумаги с тем, что ИИ хочет сказать;
//              CENSUS      список: у кого есть железо в теле и в каком он отсеке;
//              SKILL       образ навыка на диск, вставленный в компьютер (дальше -- chipburn). Чип с
//                          таким образом поднимает навык до предела, а не до «тренированного»;
//   стол реконфигурации  IMPRINT   снять нейронный слепок с человека на столе (engram.dm);
//              TUNE        окно стола: своя настройка каждого импланта (ai_tuning.dm);
//   человек    PASS        пять минут перед ним открываются все шлюзы; повторно -- отобрать;
//              MEND        импланты, протезы и лёд целы;
//              PULSE       запустить вставшее сердце;
//   раннер     RELIEF      остудить деку, подлатать её, снять след охотников.
// Новый дар: подтип /singleton/cyber_gift.
//
// ОКНО. WINDOW -- глаза ядра. ИИ видит то, что стоит вокруг его корпуса, и больше ничего: не слышит,
// не говорит, не двигается. Щелчок по ядру возвращает в Сеть.
// ---------------------------------------------------------------------------
#define CYBER_AI_COLOR     "#ff3048"
#define CYBER_GIFT_COLOR   "#ffd9a0"
#define CYBER_GIFT_TIME    (5 MINUTES)
#define CYBER_GIFT_FAST    3
#define CYBER_LETTER_MAX   1500

/singleton/cyber_gift
	var/name
	/// лепесток
	var/petal = "petal_op"
	var/heat = 40

/// Подходит ли дар этой цели.
/singleton/cyber_gift/proc/fits(mob/observer/cyberspace/user, atom/A)
	return FALSE

/// Подарить. TRUE -- вышло, жар списывается.
/singleton/cyber_gift/proc/give(mob/observer/cyberspace/user, atom/A)
	return FALSE


// ---------------------------------------------------------------------------
// Скрипт
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/gift
	name = "GIFT"
	desc = "Something only you can do, for somebody who may owe you for it. Click a person, a runner or a device you already own and pick what to give."
	heat = 0
	cooldown = 5
	command = "gift"
	hand = "hand_gift"
	hand_color = CYBER_GIFT_COLOR
	usage = "gift"
	ai_face = 0
	source = {"/* GIFT - not written by anyone.
 *   click a person, a runner or a device that is yours
 *   gift          whatever stands on your tile
 * door   opens for anybody           console  letter, census, skill
 * APC    power, speed, free goods    air      a whole room of it
 * people passage, repairs, a pulse   runners  cold
 * reconfiguration table              an imprint, or fine tuning
 * Name your price first. They forget afterwards.
 */
give(them, what_they_want); wait(what_you_want);"}

/singleton/cyber_script/ai/gift/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. && !length(user.gifts_at(get_turf(target) || user.loc)))
		return "GIFT: nobody and nothing here can take one. Devices must be yours first."

/singleton/cyber_script/ai/gift/use(mob/observer/cyberspace/user, atom/target, mode)
	user.open_gifts(get_turf(target) || user.loc, isturf(target) ? null : target)

/singleton/cyber_script/ai/gift/menu_fits(mob/observer/cyberspace/user, atom/A)
	if (isobj(A) && !user.has_hacked(A))
		return FALSE
	for (var/singleton/cyber_gift/G in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gift))
		if (G.name && G.fits(user, A))
			return TRUE
	return FALSE

/mob/observer/cyberspace
	/// подпись лепестка -> list(дар, цель)
	var/list/gift_menu

/// Что и кому можно подарить на этом тайле: list(list(дар, цель), ...).
/mob/observer/cyberspace/proc/gifts_at(turf/T)
	. = list()
	var/list/targets = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R != src && !R.leaving && R.deck && get_turf(R) == T)
			targets += R
	var/mob/living/carbon/human/H = aug_at(T)
	if (H)
		targets += H
	for (var/obj/O in nodes_at(T))
		if (has_hacked(O))
			targets += O
	for (var/atom/A in targets)
		for (var/singleton/cyber_gift/G in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gift))
			if (G.name && G.fits(src, A))
				. += list(list(G, A))

/mob/observer/cyberspace/proc/open_gifts(turf/T, atom/only)
	gift_menu = list()
	var/list/options = list()
	for (var/list/entry in gifts_at(T))
		var/singleton/cyber_gift/G = entry[1]
		if (only && entry[2] != only)
			continue
		var/label = G.name
		var/n = 2
		while (gift_menu[label])
			label = "[G.name] [n++]"
		gift_menu[label] = entry
		options[label] = G.petal
	open_petals(T, options, CYBER_GIFT_COLOR, new Callback(src, PROC_REF(gift_choice)), TRUE)

/mob/observer/cyberspace/proc/gift_choice(label)
	var/list/entry = gift_menu ? gift_menu[label] : null
	gift_menu = null
	close_petals()
	if (!entry || leaving || web_suspended || !deck)
		return
	var/singleton/cyber_gift/G = entry[1]
	var/atom/A = entry[2]
	if (gift_denied(G, A))
		return
	if (deck.heat + G.heat > deck.max_heat)
		console_error("[G.name]: the deck is overheating. Wait for it to cool.")
		return
	if (!G.give(src, A) || QDELETED(src) || !deck)      // письмо пишут не мгновенно
		return
	deck.heat = min(deck.max_heat - 1, deck.heat + G.heat)
	var/turf/T = get_turf(A)
	data_stream_fx(T, CYBER_GIFT_COLOR, 8)
	for (var/mob/observer/cyberspace/R in onlookers(T))
		R.cyber_ring(T, CYBER_GIFT_COLOR, 4, 9)
	sound_to(src, sound('sound/machines/triple_beep.ogg', volume = 25))
	cyber_log("(AI) gave [G.name] to \the [A].", src, T)
	refresh_cyber_hud()

/// Пока выбирали или писали, цель могла уйти.
/mob/observer/cyberspace/proc/gift_denied(singleton/cyber_gift/G, atom/A)
	if (QDELETED(A) || leaving || get_z(A) != z || get_dist(src, get_turf(A)) > CYBER_NODE_VIEW || !covers(get_turf(A)) || !G.fits(src, A) || (isobj(A) && !has_hacked(A)))
		console_error("[G.name]: too late.")
		return TRUE
	return FALSE


// ---------------------------------------------------------------------------
// Устройства
// ---------------------------------------------------------------------------
/singleton/cyber_gift/free_door
	name = "FREE DOOR"
	petal = "act_open"
	heat = 20

/singleton/cyber_gift/free_door/fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/door/airlock)

/singleton/cyber_gift/free_door/give(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/door/airlock/D = A
	if (D.locked)
		D.unlock(TRUE)
	D.cyber_free_until = world.time + CYBER_GIFT_TIME
	D.audible_message("\The [D] chimes softly.", hearing_distance = 4)
	playsound(D, 'sound/machines/twobeep.ogg', 30, FALSE)
	return TRUE

/obj/machinery/door/airlock
	/// до какого времени шлюз пускает кого угодно
	var/cyber_free_until = 0

/mob/living/carbon/human
	/// до какого времени перед человеком открываются все шлюзы
	var/cyber_pass_until = 0

/obj/machinery/door/airlock/allowed(mob/M)
	. = ..()
	if (. || locked)
		return
	if (cyber_free_until > world.time)
		return TRUE
	var/mob/living/carbon/human/H = M
	if (istype(H) && H.cyber_pass_until > world.time)
		return TRUE

/singleton/cyber_gift/pour
	name = "POUR"
	petal = "act_power"
	heat = 40

/singleton/cyber_gift/pour/fits(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/power/apc/P = A
	if (!istype(P))
		return FALSE
	var/obj/item/cell/cell = P.get_cell()
	return cell && cell.percent() < 95

/singleton/cyber_gift/pour/give(mob/observer/cyberspace/user, atom/A)
	var/obj/machinery/power/apc/P = A
	var/obj/item/cell/cell = P.get_cell()
	cell.charge = cell.maxcharge
	P.update()
	P.queue_icon_update()
	return TRUE

/singleton/cyber_gift/overdrive
	name = "OVERDRIVE"
	petal = "act_power"
	heat = 60

/singleton/cyber_gift/overdrive/proc/machines(atom/A)
	. = list()
	if (!istype(A, /obj/machinery/power/apc))
		return
	for (var/obj/machinery/fabricator/F in get_area(A))
		if (F.cyber_fast_until <= world.time)
			. += F

/singleton/cyber_gift/overdrive/fits(mob/observer/cyberspace/user, atom/A)
	return length(machines(A)) > 0

/singleton/cyber_gift/overdrive/give(mob/observer/cyberspace/user, atom/A)
	for (var/obj/machinery/fabricator/F in machines(A))
		F.cyber_overdrive(CYBER_GIFT_TIME)
	return TRUE

/obj/machinery/fabricator
	/// до какого времени разогнан; потом скорость пересчитается по деталям
	var/cyber_fast_until = 0

/obj/machinery/fabricator/proc/cyber_overdrive(time)
	cyber_fast_until = world.time + time
	speed *= CYBER_GIFT_FAST
	audible_message("\The [src] spins up to a pitch it was never built for.", hearing_distance = 5)
	playsound(src, 'sound/machines/triple_beep.ogg', 35, FALSE)
	addtimer(new Callback(src, TYPE_PROC_REF(/obj/machinery, RefreshParts)), time + 1)

/singleton/cyber_gift/free_goods
	name = "FREE GOODS"
	petal = "petal_op"
	heat = 30

/singleton/cyber_gift/free_goods/proc/machines(atom/A)
	. = list()
	if (!istype(A, /obj/machinery/power/apc))
		return
	for (var/obj/machinery/vending/V in get_area(A))
		if (!V.cyber_old_prices)
			. += V

/singleton/cyber_gift/free_goods/fits(mob/observer/cyberspace/user, atom/A)
	return length(machines(A)) > 0

/singleton/cyber_gift/free_goods/give(mob/observer/cyberspace/user, atom/A)
	for (var/obj/machinery/vending/V in machines(A))
		V.cyber_free_goods(CYBER_GIFT_TIME)
	return TRUE

/obj/machinery/vending
	/// товар -> цена, которая вернётся
	var/list/cyber_old_prices

/obj/machinery/vending/proc/cyber_free_goods(time)
	cyber_old_prices = list()
	for (var/datum/stored_items/vending_products/P as anything in product_records)
		cyber_old_prices[P] = P.price
		P.price = 0
	audible_message(SPAN_CLASS("game say", "<b>\The [src]</b> beeps, \"Your credit is good here. All of it.\""))
	addtimer(new Callback(src, PROC_REF(cyber_paid_goods)), time)

/obj/machinery/vending/proc/cyber_paid_goods()
	for (var/datum/stored_items/vending_products/P in cyber_old_prices)
		if (!QDELETED(P))
			P.price = cyber_old_prices[P]
	cyber_old_prices = null

/singleton/cyber_gift/breath
	name = "BREATH"
	petal = "petal_op"
	heat = 90

/singleton/cyber_gift/breath/fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /obj/machinery/alarm)

/singleton/cyber_gift/breath/give(mob/observer/cyberspace/user, atom/A)
	var/turf/AT = get_turf(A)
	var/list/done = list()
	for (var/turf/simulated/F in get_area(A))
		if (F.density)
			continue
		var/datum/gas_mixture/G = F.return_air()
		if (!G || done[G])
			continue
		done[G] = TRUE
		G.gas = list(GAS_OXYGEN = MOLES_O2STANDARD, GAS_NITROGEN = MOLES_N2STANDARD)
		var/part = G.volume / CELL_VOLUME      // у зоны это воздух одного тайла, множитель -- в group_multiplier
		for (var/id in G.gas)
			G.gas[id] *= part
		G.temperature = T20C
		G.update_values()
	if (!length(done))
		return FALSE
	playsound(AT, 'sound/effects/phasein.ogg', 40, FALSE)
	for (var/mob/living/M in cyber_area_mobs(get_area(A)))
		to_chat(M, SPAN_NOTICE("The vents exhale. The air is warm, clean and smells of nothing at all."))
	return TRUE


// ---------------------------------------------------------------------------
// Бумага и диски
// ---------------------------------------------------------------------------
/proc/cyber_is_screen(atom/A)
	return istype(A, /obj/machinery/computer) || istype(A, /obj/item/modular_computer)

/singleton/cyber_gift/letter
	name = "LETTER"
	petal = "petal_voice"
	heat = 5

/singleton/cyber_gift/letter/fits(mob/observer/cyberspace/user, atom/A)
	return cyber_is_screen(A)

/singleton/cyber_gift/letter/give(mob/observer/cyberspace/user, atom/A)
	var/text = sanitize(input(user, "What does the paper say?", "LETTER") as null|message, CYBER_LETTER_MAX)
	if (!text || QDELETED(user) || user.gift_denied(src, A))
		return FALSE
	new /obj/item/paper(get_turf(A), text, "unsigned letter")
	A.visible_message(SPAN_NOTICE("\The [A] pushes out a sheet of paper nobody asked it for."))
	playsound(A, 'sound/machines/dotprinter.ogg', 40, FALSE)
	cyber_log("(AI) letter: [text]", user, get_turf(A))
	return TRUE

/singleton/cyber_gift/census
	name = "CENSUS"
	petal = "petal_chip"
	heat = 50

/singleton/cyber_gift/census/fits(mob/observer/cyberspace/user, atom/A)
	return cyber_is_screen(A)

/singleton/cyber_gift/census/give(mob/observer/cyberspace/user, atom/A)
	var/list/zs = GetConnectedZlevels(get_z(A))
	var/list/lines = list()
	for (var/mob/living/carbon/human/H in SSmobs.mob_list)
		var/turf/T = get_turf(H)
		if (!T || !(T.z in zs) || !user.covers(T) || !H.cyber_metal())
			continue
		lines += "[H.real_name] - [cyber_area_name(T)][H.stat == DEAD ? ", dead" : ""]"
	if (!length(lines))
		user.console_error("CENSUS: nobody on these decks carries hardware.")
		return FALSE
	var/obj/item/paper/P = new (get_turf(A), "census", "census")
	P.set_content("<b>EVERYBODY WHO CARRIES HARDWARE</b><br><br>[jointext(lines, "<br>")]<br><br><i>counted at [stationtime2text()]</i>", "census", FALSE)
	A.visible_message(SPAN_NOTICE("\The [A] prints a long list of names."))
	playsound(A, 'sound/machines/dotprinter.ogg', 40, FALSE)
	return TRUE

/singleton/cyber_gift/skill
	name = "SKILL"
	petal = "petal_chip"
	heat = 80

/singleton/cyber_gift/skill/proc/disk(atom/A)
	return cyber_is_screen(A) ? (locate(/obj/item/stock_parts/computer/hard_drive/portable) in A.contents) : null

/singleton/cyber_gift/skill/fits(mob/observer/cyberspace/user, atom/A)
	return disk(A) ? TRUE : FALSE

/singleton/cyber_gift/skill/give(mob/observer/cyberspace/user, atom/A)
	var/list/names = list()
	for (var/singleton/cyber_skill_image/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_skill_image))
		if (S.id)
			names["[S.name] ([S.dept])"] = S
	var/picked = input(user, "Which skill goes on the disk?", "SKILL") as null|anything in names
	if (!picked || QDELETED(user) || user.gift_denied(src, A))
		return FALSE
	if (!cyber_write_file(disk(A), cyber_skill_file(names[picked], TRUE)))
		user.console_error("SKILL: the disk is full.")
		return FALSE
	A.audible_message("\The [A] writes something to its disk.", hearing_distance = 3)
	return TRUE


// ---------------------------------------------------------------------------
// Люди и раннеры
// ---------------------------------------------------------------------------
/singleton/cyber_gift/pass
	name = "PASS"
	petal = "act_unlock"
	heat = 40

/singleton/cyber_gift/pass/fits(mob/observer/cyberspace/user, atom/A)
	return ishuman(A)

/singleton/cyber_gift/pass/give(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	if (H.cyber_pass_until > world.time)
		H.cyber_pass_until = 0
		to_chat(H, SPAN_WARNING("Something lets go of your implants. The doors do not know you any more."))
		user.console_print("PASS: taken back.", CYBER_GIFT_COLOR)
		return TRUE
	H.cyber_pass_until = world.time + CYBER_GIFT_TIME
	to_chat(H, "<span style='color: [CYBER_GIFT_COLOR]; font-family: monospace;'><b>EVERY DOOR KNOWS YOU NOW. FIVE MINUTES.</b></span>")
	sound_to(H, sound('sound/machines/triple_beep.ogg', volume = 30))
	return TRUE

/singleton/cyber_gift/mend
	name = "MEND"
	petal = "petal_limb"
	heat = 70

/singleton/cyber_gift/mend/fits(mob/observer/cyberspace/user, atom/A)
	return ishuman(A)

/singleton/cyber_gift/mend/give(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	for (var/obj/item/organ/internal/I in H.internal_organs)
		if (I.cyber_hackable())
			I.damage = 0
	for (var/obj/item/organ/external/E in H.organs)
		if (E.cyber_hackable())
			E.heal_damage(E.brute_dam, E.burn_dam, 0, TRUE)
	H.cyber_ice_damage = 0
	H.cyber_ice_open_until = 0
	H.updatehealth()
	cyber_sparks(H, 1)
	to_chat(H, "<span style='color: [CYBER_GIFT_COLOR]; font-family: monospace;'><b>YOUR METAL IS WHOLE.</b></span>")
	return TRUE

/singleton/cyber_gift/pulse
	name = "PULSE"
	petal = "petal_organ"
	heat = 100

/singleton/cyber_gift/pulse/fits(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	return istype(H) && H.stat != DEAD && H.is_asystole() && !H.isSynthetic()

/singleton/cyber_gift/pulse/give(mob/observer/cyberspace/user, atom/A)
	var/mob/living/carbon/human/H = A
	if (!H.resuscitate())
		user.console_error("PULSE: there is nothing left in there to start.")
		return FALSE
	cyber_sparks(H, 3)
	return TRUE

/singleton/cyber_gift/relief
	name = "RELIEF"
	petal = "petal_op"
	heat = 60

/singleton/cyber_gift/relief/fits(mob/observer/cyberspace/user, atom/A)
	return istype(A, /mob/observer/cyberspace)

/singleton/cyber_gift/relief/give(mob/observer/cyberspace/user, atom/A)
	var/mob/observer/cyberspace/R = A
	if (!R.deck)
		return FALSE
	R.deck.heat = 0
	R.deck.damage = max(0, R.deck.damage - R.deck.max_damage * 0.3)
	R.lose_notice(100)
	for (var/datum/cyber_entity/sentry/S in R.sentries.Copy())
		if (!S.finished)
			S.fade()
	R.cyber_title("RELIEF", "it lets you breathe", CYBER_GIFT_COLOR, 20)
	return TRUE


// ---------------------------------------------------------------------------
// Окно в ядре
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/window
	name = "WINDOW"
	menu_only = FALSE
	desc = "Look at the real world out of your own core. You see what stands around it. You do not hear it, and it does not hear you. Click the core to come back."
	aim = "self"
	heat = 0
	cooldown = 5 SECONDS
	command = "window"
	hand = "hand_window"
	hand_color = "#e8f4ff"
	usage = "window"
	ai_face = 2
	source = {"/* WINDOW - came with the core.
 *   window        look out of it
 * One lens. No microphone, no speaker, no neck.
 * Click your own core to go home.
 */
while (!homesick) stare();"}

/singleton/cyber_script/ai/window/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, null)

/singleton/cyber_script/ai/window/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/me = user
	if (!istype(me) || !me.core)
		return "WINDOW: you have no core to look out of."

/singleton/cyber_script/ai/window/use(mob/observer/cyberspace/user, atom/target, mode)
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, open_window)), 6)

/mob/observer/cyberspace/ai/proc/open_window()
	if (leaving || !core || QDELETED(core))
		return
	core.cyber_window = TRUE
	jack_out(CYBER_EXIT_NORMAL, "LIGHT. Click your core to go back.")

/mob/living/silicon/ai/ClickOn(atom/A, params)
	if (cyber_native && cyber_window)
		if (get_turf(A) == get_turf(src))
			cyber_close_window()
		return
	return ..()

/// Вернуться в Сеть.
/mob/living/silicon/ai/proc/cyber_close_window()
	set name = "Return to the Web"
	set category = "Web"
	if (!cyber_window)
		return
	cyber_window = FALSE
	overlay_fullscreen("cyber_core", /obj/screen/fullscreen/blind)
	verbs -= /mob/living/silicon/ai/proc/cyber_close_window
	cyber_queue_dive(5)

/mob/living/silicon/ai/Login()
	..()
	if (cyber_native && cyber_window)
		verbs |= /mob/living/silicon/ai/proc/cyber_close_window

#undef CYBER_AI_COLOR
#undef CYBER_GIFT_COLOR
#undef CYBER_GIFT_TIME
#undef CYBER_GIFT_FAST
#undef CYBER_LETTER_MAX
