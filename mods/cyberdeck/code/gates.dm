// ---------------------------------------------------------------------------
// MUTEX -- СЕТЕВЫЕ ДВЕРИ. Над каждым шлюзом корабля стоит блокировка: в Сети она закрывает проход и
// обзор, как закрытая дверь. Открывает её скрипт SUDO -- он есть в любой деке, но в заводском виде не
// подписан ни одним отделом. Подпись вводит программа NTOS "sudoc": код отдела с бумаги -> дека
// собирает SUDO заново и с этого момента открывает все шлюзы отдела.
//
//  ЧЬЯ БЛОКИРОВКА -- решают требования самого шлюза (req_access) в момент обращения: каждый доступ
//  принадлежит отделу, список «любой из» открывает код любого из отделов. Поэтому построенный в раунде,
//  перепрошитый или переставленный шлюз сразу ведёт себя правильно. Шлюз без требований -- общий, он
//  открыт всем; с доступом, который кораблю не известен, -- без подписи, его берёт и заводской SUDO.
//  ДВОЙНЫЕ ШЛЮЗЫ -- одна блокировка на оба тайла: открывается и рисуется целиком.
//  КОДЫ новые в каждом раунде, лежат на бумаге в кабинетах глав. Ни у кого из раннеров, включая
//  информационного техника, подписей в начале нет.
//
// Реестр cyber_gates (тайл -> шлюз) ведут сами шлюзы: появились, повернулись, переехали, исчезли.
// ---------------------------------------------------------------------------
#define CYBER_GATE_TIME      (8 SECONDS)     // сколько блокировка остаётся снятой
#define CYBER_GATE_RANGE     3
#define CYBER_GATE_TRIES     3               // неверных кодов подряд до паузы
#define CYBER_GATE_LOCKOUT   (30 SECONDS)
#define CYBER_GATE_UNSIGNED  "---"
#define CYBER_GATE_NEUTRAL   "#9fb2bd"

/// тайл -> шлюз, который его занимает
var/global/list/cyber_gates = list()

/singleton/cyber_gate_dept
	/// код отдела: он же начало кода доступа
	var/id
	var/name
	var/color
	/// где лежит бумага с кодом: первый отсек, который есть на карте
	var/list/offices = list()

/singleton/cyber_gate_dept/engineering
	id = "ENG"
	name = "Engineering"
	color = "#cf9f5c"
	offices = list("/area/crew_quarters/heads/office/ce")
/singleton/cyber_gate_dept/medical
	id = "MED"
	name = "Medical"
	color = "#86d8ac"
	offices = list("/area/crew_quarters/heads/office/cmo")
/singleton/cyber_gate_dept/security
	id = "SEC"
	name = "Security"
	color = "#ff3b30"
	offices = list("/area/crew_quarters/heads/office/hos")
/singleton/cyber_gate_dept/science
	id = "SCI"
	name = "Research"
	color = "#b072d8"
	offices = list("/area/crew_quarters/heads/office/rd")
/singleton/cyber_gate_dept/command
	id = "CMD"
	name = "Command"
	color = "#5aa7ff"
	offices = list("/area/crew_quarters/heads/office/captain")
/singleton/cyber_gate_dept/supply
	id = "SUP"
	name = "Supply"
	color = "#e0c04a"
	offices = list("/area/quartermaster/deckofficer", "/area/quartermaster/office")
/singleton/cyber_gate_dept/service
	id = "SRV"
	name = "Service"
	color = "#8fe02d"
	offices = list("/area/crew_quarters/heads/office/hop")

/proc/cyber_gate_dept(id)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		if (D.id == id)
			return D

/// Отдел, которому принадлежит доступ; CYBER_GATE_UNSIGNED -- кораблю он не известен.
/proc/cyber_access_dept(id)
	var/static/list/known = list()
	var/key = "[id]"
	. = known[key]
	if (.)
		return
	. = CYBER_GATE_UNSIGNED
	var/datum/access/A = get_access_by_id(id)
	switch (A?.region)
		if (ACCESS_REGION_SECURITY)
			. = "SEC"
		if (ACCESS_REGION_MEDBAY)
			. = "MED"
		if (ACCESS_REGION_RESEARCH)
			. = "SCI"
		if (ACCESS_REGION_ENGINEERING)
			. = "ENG"
		if (ACCESS_REGION_COMMAND)
			. = "CMD"
		if (ACCESS_REGION_SUPPLY)
			. = "SUP"
		if (ACCESS_REGION_GENERAL, ACCESS_REGION_SERVICE)
			. = "SRV"
	if (id == access_cmo)      // в реестре доступов главврач числится за командованием
		. = "MED"
	known[key] = .


// ---------------------------------------------------------------------------
// Шлюз: какие тайлы занимает и что требует
// ---------------------------------------------------------------------------
/obj/machinery/door/airlock
	/// тайлы, записанные за шлюзом в cyber_gates: слева направо или снизу вверх
	var/list/cyber_gate_turfs

/// Все тайлы створок. Считаются по ширине и направлению, как это делает сам шлюз в update_bounds().
/obj/machinery/door/airlock/proc/cyber_gate_tiles()
	. = list()
	var/turf/T = loc
	if (!istype(T))
		return
	var/step = get_adjusted_dir(dir)
	for (var/i = 1 to max(1, width))
		if (!T)
			break
		. += T
		T = get_step(T, step)

/obj/machinery/door/airlock/proc/cyber_gate_sync()
	var/list/now = QDELETED(src) ? list() : cyber_gate_tiles()
	for (var/turf/T in cyber_gate_turfs)
		if (!(T in now) && cyber_gates[T] == src)
			cyber_gates -= T
	for (var/turf/T in now)
		cyber_gates[T] = src
	cyber_gate_turfs = now

/obj/machinery/door/airlock/Initialize()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/update_bounds()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/set_dir()
	. = ..()
	if (width > 1)
		cyber_gate_sync()

/obj/machinery/door/airlock/forceMove()      // шаттлы и всё, что двигает шлюз целиком
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/Move()
	. = ..()
	cyber_gate_sync()

/obj/machinery/door/airlock/Destroy()
	for (var/turf/T in cyber_gate_turfs)
		if (cyber_gates[T] == src)
			cyber_gates -= T
	cyber_gate_turfs = null
	return ..()

/// Чего требует шлюз: список условий, каждое -- список отделов, из которых годится любой.
/// Пусто -- шлюз общий.
/obj/machinery/door/airlock/proc/cyber_gate_need()
	. = list()
	for (var/entry in req_access)
		var/list/any = list()
		for (var/id in (islist(entry) ? entry : list(entry)))
			any |= cyber_access_dept(id)
		if (length(any))
			. += list(any)

/// Отделы, под которые шлюз подписан.
/obj/machinery/door/airlock/proc/cyber_gate_owners()
	. = list()
	for (var/list/any in cyber_gate_need())
		for (var/id in any)
			. |= id


// ---------------------------------------------------------------------------
// Блокировки в Сети
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// шлюз -> до какого времени блокировка снята
	var/list/gate_open = list()
	/// отдел -> код раунда
	var/list/gate_codes

/singleton/cyber_web/proc/gate_at(turf/T)
	var/obj/machinery/door/airlock/D = cyber_gates[T]
	if (!D)
		return null
	if (QDELETED(D))
		cyber_gates -= T
		return null
	return D

/// Закрыт ли тайл блокировкой прямо сейчас.
/singleton/cyber_web/proc/gate_shut(turf/T)
	var/obj/machinery/door/airlock/D = gate_at(T)
	return D && !(gate_open[D] > world.time) && length(D.cyber_gate_need())

/singleton/cyber_web/proc/open_gate(obj/machinery/door/airlock/D, time = CYBER_GATE_TIME)
	gate_open[D] = max(gate_open[D], world.time + time)
	addtimer(new Callback(src, PROC_REF(close_gate), D), time + 1)
	refresh_around(get_turf(D))

/singleton/cyber_web/proc/close_gate(obj/machinery/door/airlock/D)
	if (gate_open[D] > world.time)
		return
	gate_open -= D
	if (!QDELETED(D))
		refresh_around(get_turf(D))

/// Перерисовать Сеть раннерам, которым видно место.
/singleton/cyber_web/proc/refresh_around(turf/T)
	if (!T)
		return
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.leaving && R.z == T.z && get_dist(R, T) <= CYBER_DRAW_MAX + 2)
			R.refresh_view(TRUE)

/singleton/cyber_web/proc/gate_code(id)
	if (!gate_codes)
		gate_codes = list()
		for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
			var/hash = uppertext(md5("[D.id][rand()][world.realtime][rand()]"))
			gate_codes[D.id] = "[D.id]-[copytext(hash, 1, 5)]-[copytext(hash, 5, 9)]"
	return gate_codes[id]

/// Отдел, чей код набран; null -- такого кода нет. Регистр, пробелы и дефисы не важны.
/singleton/cyber_web/proc/dept_by_code(text)
	text = cyber_code_letters(text)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		if (length(text) && text == cyber_code_letters(gate_code(D.id)))
			return D

/proc/cyber_code_letters(text)
	return uppertext(replacetext(replacetext("[text]", "-", ""), " ", ""))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// отдел -> TRUE: подписи, собранные в SUDO
	var/list/gate_keys = list()
	var/gate_tries = 0
	var/gate_lockout = 0

/mob/observer/cyberspace
	var/list/shown_gates = list()
	var/next_gate_bump = 0

/mob/observer/cyberspace/proc/gate_key(id)
	return id == CYBER_GATE_UNSIGNED || has_admin_deck() || (deck && deck.gate_keys[id])

/// null -- подписей раннера хватает; иначе отделы, которых не хватает.
/mob/observer/cyberspace/proc/gate_denial(obj/machinery/door/airlock/D)
	for (var/list/any in D.cyber_gate_need())
		var/fits = FALSE
		for (var/id in any)
			if (gate_key(id))
				fits = TRUE
				break
		if (!fits)
			return jointext(any, " or ")

/// Ближайшая закрытая блокировка: сначала прямо по курсу, затем вокруг.
/mob/observer/cyberspace/proc/gate_ahead()
	var/list/around = list(get_step(src, dir))
	for (var/d in GLOB.cardinal)
		around += get_step(src, d)
	for (var/turf/T in around)
		if (web.gate_shut(T))
			return web.gate_at(T)

/// Снаружи блокировка не пускает никого, даже ключ от ядра; внутри двойного шлюза можно перейти на соседнюю створку.
/mob/observer/cyberspace/cyber_step(direction)
	if (leaving || !client || device_kind == "camera" || world.time < stun_until)
		return ..()
	var/turf/dest = get_step(src, direction)
	var/list/way = list(dest)
	if (direction & (direction - 1))
		way += list(get_step(src, direction & (NORTH | SOUTH)), get_step(src, direction & (EAST | WEST)))
	var/obj/machinery/door/airlock/here = web.gate_at(loc)
	for (var/turf/T in way)
		if (!web.gate_shut(T) || web.gate_at(T) == here)
			continue
		if (web.ice_level(T) && !(core_key() && web.guards[T] == 3))   // сначала лёд, блокировка за ним
			continue
		set_dir(direction)
		bump_gate(T)
		return
	return ..()

/// Упёрся в блокировку: SUDO из деки срабатывает сам, как карта у двери.
/mob/observer/cyberspace/proc/bump_gate(turf/T)
	if (world.time < next_gate_bump)
		return
	next_gate_bump = world.time + 7
	var/image/I = shown_gates[T]
	if (I)
		var/base = I.color
		animate(I, color = "#ffffff", time = 1)
		animate(color = base, time = 5)
	var/singleton/cyber_script/S = GET_SINGLETON(/singleton/cyber_script/sudo)
	if (deck && (S in deck.loaded()))
		run_script(S, T)
	else
		var/obj/machinery/door/airlock/D = web.gate_at(T)
		console_error("MUTEX held by [jointext(D.cyber_gate_owners(), "/")]. No KEYGEN in the deck.")

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_gates)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	var/list/keep = list()
	for (var/turf/T in visible)
		var/obj/machinery/door/airlock/D = cyber_gates[T] ? web.gate_at(T) : null
		if (!D || web.ice_level(T))
			continue
		keep[T] = TRUE
		var/list/owners = D.cyber_gate_owners()
		var/singleton/cyber_gate_dept/dept = length(owners) ? cyber_gate_dept(owners[1]) : null
		var/shut = web.gate_shut(T)
		var/state = shut ? "gate" : "gate_open"
		if (length(D.cyber_gate_turfs) == 2)
			var/side = (T == D.cyber_gate_turfs[1])
			if (get_adjusted_door_axis(D) == EAST)
				state += side ? "_l" : "_r"
			else
				state += side ? "_b" : "_t"
		var/level = closeness(T) / CYBER_FADE_STEPS
		place(shown_gates, T, T, state, CYBER_LAYER_ICE + 0.1, dept ? dept.color : CYBER_GATE_NEUTRAL, round(shut ? 130 + 125 * level : 70 + 100 * level))
		// табличка на закрытых воротах; у двойных -- одна посередине
		var/wide = length(D.cyber_gate_turfs) == 2
		if (shut && (!wide || T == D.cyber_gate_turfs[1]))
			keep["invite\ref[T]"] = TRUE
			var/image/plate = place(shown_gates, "invite\ref[T]", T, "invite", CYBER_LAYER_ICE + 0.15, dept ? dept.color : CYBER_GATE_NEUTRAL, round(130 + 125 * level))
			var/turf/other = wide ? D.cyber_gate_turfs[2] : T
			plate.pixel_x = (other.x - T.x) * 16
			plate.pixel_y = (other.y - T.y) * 16
	prune(shown_gates, keep)

/proc/get_adjusted_door_axis(obj/machinery/door/D)
	return D.get_adjusted_dir(D.dir)

/mob/observer/cyberspace/web_examine(turf/T, obj/O, mob/living/carbon/human/H)
	. = ..()
	var/obj/machinery/door/airlock/D = web.gate_at(T)
	if (!D || web.ice_level(T))
		return
	if (!length(D.cyber_gate_need()))
		to_chat(src, SPAN_NOTICE("MUTEX: public, nobody holds it."))
		return
	var/denial = gate_denial(D)
	to_chat(src, SPAN_NOTICE("MUTEX: [web.gate_shut(T) ? "held" : "released"]. Signature: [jointext(D.cyber_gate_owners(), " / ")]. [denial ? "Your KEYGEN is not signed for it." : "Your KEYGEN opens it."]"))


// ---------------------------------------------------------------------------
// SUDO
// ---------------------------------------------------------------------------
/singleton/cyber_script/sudo
	name = "KEYGEN"
	desc = "Releases the MUTEX over an airlock for eight seconds. Out of the box it carries no department signature: recompile it with a department's access code in the sudoc program."
	glyph = "btn_script"
	heat = 2
	cooldown = 5
	command = "sudo"
	usage = "keygen"
	hand = "hand_keygen"
	hand_color = "#bfefff"
	aim = "any"
	source = {"/* KEYGEN - releases a MUTEX.
 * Every airlock of the ship holds one. It blocks the way and the view.
 *   keygen        releases the MUTEX in front of you
 *   or throw it at the gate, or just walk into the gate.
 * The gate belongs to the department whose access the airlock asks for.
 * KEYGEN must be signed by that department. Factory build: no signatures.
 * Signing: NTOS program "sudoc", neuroport cable, the department's code.
 * Heads of staff keep the codes on paper in their offices.
 */
if (!signature_ok(gate.owner)) return EACCES;
gate.unlock(8);"}

/singleton/cyber_script/sudo/proc/pick_gate(mob/observer/cyberspace/user, atom/target)
	return target ? user.web.gate_at(get_turf(target)) : user.gate_ahead()

/singleton/cyber_script/sudo/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T)

/singleton/cyber_script/sudo/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	return D ? D.cyber_gate_turfs.Copy() : ..()

/singleton/cyber_script/sudo/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	if (!D)
		return "KEYGEN: no MUTEX here."
	var/turf/T = get_turf(D)
	if (T.z != user.z || get_dist(user, T) > CYBER_GATE_RANGE)
		return "KEYGEN: the gate is out of range."
	if (!user.web.gate_shut(T))
		return "KEYGEN: that MUTEX is not held."
	var/denial = user.gate_denial(D)
	if (denial)
		sound_to(user, sound('sound/machines/buzz-sigh.ogg', volume = 18))
		return "KEYGEN: permission denied. Signature required: [denial]."

/singleton/cyber_script/sudo/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/machinery/door/airlock/D = pick_gate(user, target)
	if (!D)
		return
	user.web.open_gate(D)
	var/list/owners = D.cyber_gate_owners()
	var/singleton/cyber_gate_dept/dept = length(owners) ? cyber_gate_dept(owners[1]) : null
	for (var/turf/T in D.cyber_gate_turfs)
		user.cyber_ring(T, dept ? dept.color : CYBER_GATE_NEUTRAL, 2, 6)
	sound_to(user, sound('sound/machines/door_open.ogg', volume = 14))


// ---------------------------------------------------------------------------
// Программа "sudoc": подписать SUDO кодом отдела
// ---------------------------------------------------------------------------
/datum/computer_file/program/cyber_sudoc
	filename = "sudoc"
	filedesc = "Signature Compiler"
	extended_desc = "Rebuilds the access script of a cranial deck with a department signature. Requires a wired neuroport connection and the department's access code."
	program_icon_state = "generic"
	program_key_state = "generic_key"
	program_menu_icon = "key"
	size = 3
	requires_ntnet = FALSE
	available_on_ntnet = TRUE
	usage_flags = PROGRAM_ALL
	nanomodule_path = /datum/nano_module/program/cyber_deckware/sudoc
	category = PROG_UTIL

/datum/nano_module/program/cyber_deckware/sudoc
	name = "Signature Compiler"
	template = "mods-cyber_sudoc.tmpl"
	ui_height = 420

/datum/nano_module/program/cyber_deckware/sudoc/fill_deck(list/data, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	data["deck"] = deck.name
	data["loaded"] = (GET_SINGLETON(/singleton/cyber_script/sudo) in deck.scripts) ? TRUE : FALSE
	data["locked"] = deck.gate_lockout > world.time ? cyber_clock(deck.gate_lockout - world.time) : null
	var/list/rows = list()
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		rows += list(list("id" = D.id, "name" = D.name, "signed" = deck.gate_keys[D.id] ? TRUE : FALSE))
	data["depts"] = rows

/datum/nano_module/program/cyber_deckware/sudoc/deck_topic(href_list, obj/item/organ/internal/augment/active/cyberdeck/deck, mob/living/carbon/human/H)
	if (href_list["act"] != "code" || deck.gate_lockout > world.time)
		return TOPIC_REFRESH
	var/text = input(H, "Department access code:", name) as text|null
	if (!text || QDELETED(deck) || get_deck(H) != deck || deck.gate_lockout > world.time)
		return TOPIC_REFRESH
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_gate_dept/D = web.dept_by_code(copytext(text, 1, 40))
	var/atom/host = get_host()
	if (!D)
		playsound(host, 'sound/machines/buzz-sigh.ogg', 25, FALSE)
		if (++deck.gate_tries >= CYBER_GATE_TRIES)
			deck.gate_tries = 0
			deck.gate_lockout = world.time + CYBER_GATE_LOCKOUT
		to_chat(H, SPAN_WARNING("sudoc: bad signature, build aborted."))
		return TOPIC_REFRESH
	deck.gate_tries = 0
	deck.gate_keys[D.id] = TRUE
	playsound(host, 'sound/machines/twobeep.ogg', 30, FALSE)
	to_chat(H, SPAN_NOTICE("sudoc: KEYGEN rebuilt. Signature added: <b><span style='color: [D.color]'>[D.id]</span></b>."))
	return TOPIC_REFRESH


// ---------------------------------------------------------------------------
// Бумаги с кодами в кабинетах глав
// ---------------------------------------------------------------------------
/hook/roundstart/proc/cyber_place_gate_codes()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/singleton/cyber_gate_dept/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_gate_dept))
		var/code = web.gate_code(D.id)
		var/turf/T = D.paper_spot()
		if (T)
			new /obj/item/paper(T, "\[center\]\[b\][uppertext(D.name)] :: NETWORK ACCESS CODE\[/b\]\[/center\]\[hr\]\[center\]\[large\]\[b\][code]\[/b\]\[/large\]\[/center\]\[hr\]This code signs the access script of a cranial deck for every network gate of the department. Issued to the head of department. Hand it over at your own discretion; whoever knows it can walk your corridors in the network.\[br\]\[br\]\[small\]Entered in the NTOS program \"sudoc\" with a neuroport cable connected.\[/small\]", "[D.name] network access code")
		log_debug("Cyberspace gate code [code]: [T ? "paper at [T.x],[T.y],[T.z]" : "no office on this map"].")
	return TRUE

/// Стол в кабинете главы; нет стола -- любое свободное место на полу.
/singleton/cyber_gate_dept/proc/paper_spot()
	for (var/text in offices)
		var/path = text2path(text)
		if (!path)
			continue
		for (var/area/A in world)
			if (A.type != path)
				continue
			var/list/desks = list()
			for (var/obj/structure/table/S in A)
				var/turf/T = get_turf(S)
				if (!(locate(/obj/machinery) in T))
					desks |= T
			if (length(desks))
				return pick(desks)
			for (var/turf/simulated/floor/T in A)
				if (cyber_chair_spot_ok(T))
					return T

#undef CYBER_GATE_TRIES
#undef CYBER_GATE_LOCKOUT
#undef CYBER_GATE_UNSIGNED
#undef CYBER_GATE_NEUTRAL
