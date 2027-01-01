// ---------------------------------------------------------------------------
// ОСТАТОЧНЫЙ ЗАРЯД -- улика взлома в настоящем мире.
//
// Каждое действие деки над машиной оставляет в её сервисном порту несколько знаков подписи деки. Чем больше машину
// дёргали, тем полнее подпись. Пока след свежий, порт тёплый: это заметит любой, кто осмотрит машину вплотную.
// Знаки читаются мультитулом в руке при осмотре. Целиком подпись видна только на самой деке (tapeworm.dm,
// signature()), то есть на операционном или нейростоле: улика ведёт к телу, а не к имени.
// Антивирусная очистка отсека стирает и след: чистить сразу или сначала снять улики -- выбор экипажа.
// ---------------------------------------------------------------------------
#define CYBER_RESIDUE_WARM  (5 MINUTES)
#define CYBER_RESIDUE_MAX   3             // столько разных дек помнит порт

/obj/machinery
	/// подпись деки -> /datum/cyber_residue
	var/list/cyber_residue

/obj/item/modular_computer
	var/list/cyber_residue

/datum/cyber_residue
	var/mark
	/// номера прочитанных знаков
	var/list/known = list()
	var/when = 0
	var/clock

/datum/cyber_residue/proc/read_out()
	. = ""
	for (var/i = 1 to length(mark))
		var/letter = copytext(mark, i, i + 1)
		. += (letter == "-" || (i in known)) ? letter : "?"

/proc/cyber_residue_of(obj/O)
	var/obj/machinery/M = O
	if (istype(M))
		return M.cyber_residue
	var/obj/item/modular_computer/C = O
	return istype(C) ? C.cyber_residue : null

/proc/cyber_set_residue(obj/O, list/marks)
	var/obj/machinery/M = O
	if (istype(M))
		M.cyber_residue = marks
		return
	var/obj/item/modular_computer/C = O
	if (istype(C))
		C.cyber_residue = marks

/// Оставить в порту O ещё несколько знаков подписи деки.
/proc/cyber_residue(obj/O, obj/item/organ/internal/augment/active/cyberdeck/deck, letters = 1)
	if (QDELETED(O) || !istype(deck))
		return
	var/list/marks = cyber_residue_of(O) || list()
	var/mark = deck.signature()
	var/datum/cyber_residue/R = marks[mark]
	if (!R)
		R = new
		R.mark = mark
		if (length(marks) >= CYBER_RESIDUE_MAX)
			marks.Cut(1, 2)
		marks[mark] = R
	R.when = world.time
	R.clock = stationtime2text()
	var/list/hidden = list()
	for (var/i = 1 to length(mark))
		if (!(i in R.known) && copytext(mark, i, i + 1) != "-")
			hidden += i
	for (var/i = 1 to min(letters, length(hidden)))
		var/n = pick(hidden)
		hidden -= n
		R.known += n
	cyber_set_residue(O, marks)

/proc/cyber_examine_residue(obj/O, mob/user, distance)
	var/list/marks = cyber_residue_of(O)
	if (!length(marks) || distance > 1)
		return
	var/datum/cyber_residue/last = marks[marks[length(marks)]]
	for (var/mark in marks)
		var/datum/cyber_residue/R = marks[mark]
		if (R.when > last.when)
			last = R
	if (world.time - last.when < CYBER_RESIDUE_WARM)
		to_chat(user, SPAN_WARNING("The service port is warm."))
	var/obj/item/tool = user.get_active_hand()
	if (!tool || !isMultitool(tool))
		return
	for (var/mark in marks)
		var/datum/cyber_residue/R = marks[mark]
		to_chat(user, SPAN_NOTICE("Residual charge in the port: <b>[R.read_out()]</b>, [R.clock]."))

/obj/machinery/examine(mob/user, distance)
	. = ..()
	cyber_examine_residue(src, user, distance)

/obj/item/modular_computer/examine(mob/user, distance)
	. = ..()
	cyber_examine_residue(src, user, distance)

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/turf/T in P.turfs)
		for (var/obj/O in T)
			if (cyber_residue_of(O))
				cyber_set_residue(O, null)

#undef CYBER_RESIDUE_WARM
#undef CYBER_RESIDUE_MAX
