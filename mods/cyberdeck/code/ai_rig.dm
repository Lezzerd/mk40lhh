// ---------------------------------------------------------------------------
// ПОДАРКИ С ПОДВОХОМ. Помощь ИИ настоящая и работает как обещано, пока он не решит иначе.
//
//   АВТОЛАТ.   SEIZE и лепесток RIG: всё, что автолат напечатает дальше, рабочее, но слушается ИИ. Команды:
//              burn  -- вещь раскаляется: жжёт руку (или то место, на котором надета) и вываливается из неё. Ещё
//                       CYBER_RIG_HOT её не взять. Толстые перчатки спасают. Повторять можно сколько угодно;
//              burst -- взрывается. В руке -- отрывает кисть с шансом CYBER_RIG_LIMB.
//   ИМПЛАНТ,   настроенный ИИ (ai_tuning.dm): detonate. CYBER_BLAST_FUSE он пищит, потом рвётся. Протез
//              отрывает, внутренний калечит орган и всё вокруг. Вырезали раньше -- рванёт там, где лежит.
//   ЧИП НАВЫКА: wear (ai_trojan.dm) или sear -- удар по мозгу, раз в CYBER_SEAR_REST.
//
// Откуда: щелчком по вещи или человеку в Сети; консолью -- на любом расстоянии, лишь бы был NTNet: "strings" --
// список, "pull <номер> [действие]" -- дёрнуть. На эти нитки оковы ИИ не действуют: он сам никуда не выходит.
//
// Найти: вещь на ощупь чуть тёплая. Обезвредить: SCRUB, антивирус, ЭМИ; имплант -- сбросить настройку на столе.
// ---------------------------------------------------------------------------
#define CYBER_RIG_MAX     24                 // вещей на один ИИ: старые остывают
#define CYBER_RIG_HOT     (12 SECONDS)
#define CYBER_RIG_BURN    14
#define CYBER_RIG_REST    (15 SECONDS)
#define CYBER_RIG_LIMB    50
#define CYBER_RIG_COLOR   "#ff7a30"
#define CYBER_BLAST_FUSE  3
#define CYBER_SEAR_REST   (1 MINUTE)
#define CYBER_SEAR_DAMAGE 20

/singleton/cyber_web
	var/list/rigs = list()

/obj/item
	/// подвох от ИИ
	var/datum/cyber_rig/cyber_rig

/datum/cyber_rig
	var/obj/item/item
	var/mob/living/silicon/ai/author
	var/hot_until = 0
	var/ready_at = 0

/datum/cyber_rig/New(obj/item/I, mob/living/silicon/ai/A)
	..()
	item = I
	author = A
	I.cyber_rig = src
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/count = 0
	for (var/i = length(web.rigs) to 1 step -1)
		var/datum/cyber_rig/R = web.rigs[i]
		if (R.author == A && ++count >= CYBER_RIG_MAX)
			qdel(R)
	web.rigs += src
	GLOB.item_equipped_event.register(I, src, PROC_REF(touched))

/datum/cyber_rig/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.rigs -= src
	if (item)
		GLOB.item_equipped_event.unregister(item, src)
		item.cyber_rig = null
	item = null
	author = null
	return ..()

/obj/item/Destroy()
	QDEL_NULL(cyber_rig)
	return ..()

/obj/item/emp_act(severity)
	. = ..()
	QDEL_NULL(cyber_rig)

/obj/item/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (cyber_rig && distance <= 1)
		to_chat(user, SPAN_NOTICE("It is faintly warm."))

/// Кто держит или носит вещь; в сумке она никого не обожжёт.
/datum/cyber_rig/proc/bearer()
	return ishuman(item?.loc) ? item.loc : null

/// Каким местом: рука, в которой вещь, иначе туловище.
/datum/cyber_rig/proc/zone(mob/living/carbon/human/H)
	if (H.r_hand == item)
		return BP_R_HAND
	if (H.l_hand == item)
		return BP_L_HAND
	return BP_CHEST

/datum/cyber_rig/proc/touched(obj/item/I, mob/user, slot)
	if (hot_until > world.time && ishuman(user))
		addtimer(new Callback(src, PROC_REF(scald)), 1)

/datum/cyber_rig/proc/burn()
	if (ready_at > world.time)
		return FALSE
	ready_at = world.time + CYBER_RIG_REST
	hot_until = world.time + CYBER_RIG_HOT
	playsound(get_turf(item), 'sound/items/Welder.ogg', 35, TRUE)
	if (!bearer())
		item.visible_message(SPAN_WARNING("\The [item] glows a dull red."))
	scald()
	return TRUE

/datum/cyber_rig/proc/scald()
	var/mob/living/carbon/human/H = bearer()
	if (QDELETED(src) || !H)
		return
	var/where = zone(H)
	if (where != BP_CHEST)
		var/obj/item/clothing/gloves/G = H.gloves
		if (istype(G) && G.max_heat_protection_temperature)
			to_chat(H, SPAN_WARNING("\The [item] is suddenly hot, even through \the [G]."))
			return
	H.visible_message(SPAN_WARNING("\The [item] sizzles against [H]'s skin!"), SPAN_DANGER("\The [item] turns red-hot and burns you!"))
	H.apply_damage(CYBER_RIG_BURN, DAMAGE_BURN, where)
	if (where != BP_CHEST)
		H.unEquip(item)

/datum/cyber_rig/proc/burst()
	var/mob/living/carbon/human/H = bearer()
	var/turf/T = get_turf(item)
	var/obj/item/I = item
	if (!T)
		return FALSE
	I.visible_message(SPAN_DANGER("\The [I] explodes!"))
	if (H)
		var/where = zone(H)
		H.apply_damage(35, DAMAGE_BRUTE, where)
		H.apply_damage(15, DAMAGE_BURN, where)
		var/obj/item/organ/external/E = H.get_organ(where)
		if (E && where != BP_CHEST && prob(CYBER_RIG_LIMB))
			E.droplimb(FALSE, DROPLIMB_BLUNT)
	qdel(I)                                  // вместе с ней и src
	explosion(T, 1, EX_ACT_LIGHT)
	return TRUE

/// Нет ядра -- некому и дёргать.
/mob/living/silicon/ai/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_rig/R in web.rigs.Copy())
		if (R.author == src)
			qdel(R)
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		for (var/obj/item/organ/O in H.cyber_tuned)
			if (O.cyber_tuner == src)
				O.cyber_tuner = null
	return ..()

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_rig/R in rigs.Copy())
		if (P.has_turf(R.item))
			qdel(R)

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	var/count = 0
	for (var/datum/cyber_rig/R in user.web.rigs.Copy())
		if (get_z(R.item) == user.z && get_dist(user, get_turf(R.item)) <= 10)
			qdel(R)
			count++
	if (count)
		user.console_print("SCRUB: something let go of [count] thing\s here.", CYBER_COLOR_LINKED)


// ---------------------------------------------------------------------------
// Автолат
// ---------------------------------------------------------------------------
/datum/cyber_seizure
	/// печатает ли станок с подвохом
	var/rigging = FALSE

/singleton/cyber_use/rig
	name = "RIG"
	petal = "petal_op_bad"
	heat = 15

/singleton/cyber_use/rig/accepts(obj/O)
	return istype(O, /obj/machinery/fabricator) && !istype(O, /obj/machinery/fabricator/rnd) && !istype(O, /obj/machinery/fabricator/food_replicator)

/singleton/cyber_use/rig/work(mob/observer/cyberspace/ai/user, obj/O)
	var/datum/cyber_seizure/S = user.web.seizure_of(O)
	S.rigging = !S.rigging
	user.console_print("RIG: [S.rigging ? "whatever it makes is yours" : "it makes honest things again"].", CYBER_RIG_COLOR)
	return TRUE

/datum/design/Fabricate(newloc, mat_efficiency, fabricator)
	. = ..()
	var/obj/item/I = .
	if (!istype(I) || istype(I, /obj/item/stack) || I.cyber_rig)      // листы и стержни сливаются в чужие пачки
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/datum/cyber_seizure/S = length(web.seizures) ? web.seizure_of(fabricator) : null
	if (S?.rigging && S.holds())
		new /datum/cyber_rig(I, S.lord)


// ---------------------------------------------------------------------------
// Имплант и чип
// ---------------------------------------------------------------------------
/obj/item/organ
	/// чья это настройка
	var/mob/living/silicon/ai/cyber_tuner
	var/cyber_fused = FALSE

/obj/item/organ/set_tuning(singleton/cyber_tuning/T)
	. = ..()
	if (. && !T)
		cyber_tuner = null

/obj/item/organ/proc/cyber_detonate(step = CYBER_BLAST_FUSE)
	if (QDELETED(src))
		return
	var/turf/T = get_turf(src)
	if (!T)
		cyber_fused = FALSE
		return
	if (step > 0)
		playsound(T, 'sound/machines/quiet_double_beep.ogg', 60, FALSE)
		if (owner)
			to_chat(owner, SPAN_DANGER("Your [name] is beeping. It is getting hot."))
		addtimer(new Callback(src, PROC_REF(cyber_detonate), step - 1), 1 SECOND)
		return
	var/mob/living/carbon/human/H = owner
	var/obj/item/organ/external/limb = src
	if (!H)
		visible_message(SPAN_DANGER("\The [src] explodes!"))
		qdel(src)
	else if (istype(limb))
		if (limb.parent)
			H.apply_damage(25, DAMAGE_BRUTE, limb.parent.organ_tag)
		limb.droplimb(FALSE, DROPLIMB_BLUNT)
	else
		var/obj/item/organ/internal/I = src
		var/where = I.parent_organ
		H.visible_message(SPAN_DANGER("Something bursts inside [H]!"), SPAN_DANGER("Your [name] bursts inside you!"))
		set_tuning(null)
		cyber_fused = FALSE
		H.apply_damage(45, DAMAGE_BRUTE, where)
		H.apply_damage(15, DAMAGE_BURN, where)
		if (where == BP_HEAD)
			H.adjustBrainLoss(40)
		I.die()
	explosion(T, 1, EX_ACT_LIGHT)

/// Импланты этого человека, настроенные этим ИИ.
/mob/living/carbon/human/proc/cyber_tuned_by(mob/living/silicon/ai/A)
	. = list()
	for (var/obj/item/organ/O in cyber_tuned)
		if (O.cyber_tuner == A && !O.cyber_fused)
			. += O

/singleton/cyber_trojan/detonate
	name = "detonate"
	petal = "petal_op_bad"

/singleton/cyber_trojan/detonate/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return length(H.cyber_tuned_by(user.core)) > 0

/singleton/cyber_trojan/detonate/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	var/list/parts = H.cyber_tuned_by(user.core)
	if (length(parts) == 1)
		user.pull_string(parts[1], "detonate")
		return
	var/list/options = list()
	user.string_menu = list()
	for (var/obj/item/organ/O in parts)
		var/label = user.string_label(O.cyber_label())
		options[label] = "petal_organ"
		user.string_menu[label] = list(O, "detonate")
	user.open_petals(H, options, CYBER_RIG_COLOR, new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace/ai, string_petal)), TRUE)

/mob/living/carbon/human
	var/cyber_sear_ready = 0

/singleton/cyber_trojan/sear
	name = "sear"
	petal = "petal_op_bad"

/singleton/cyber_trojan/sear/fits(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	return H.stat != DEAD && H.cyber_worn_chip(user.core)

/singleton/cyber_trojan/sear/fire(mob/observer/cyberspace/ai/user, mob/living/carbon/human/H)
	user.pull_string(H.cyber_worn_chip(user.core), "sear")


// ---------------------------------------------------------------------------
// Нитки
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/ai
	/// подпись лепестка -> list(вещь, действие)
	var/list/string_menu
	/// последний список "strings": номера в нём не съезжают
	var/list/string_list
	var/list/shown_rigs = list()

/mob/observer/cyberspace/ai/proc/string_label(text)
	. = text
	var/n = 2
	while (string_menu[.])
		. = "[text] [n++]"

/// Что можно сделать с этой вещью.
/mob/observer/cyberspace/ai/proc/string_acts(obj/item/I)
	if (QDELETED(I) || !core)
		return list()
	if (I.cyber_rig?.author == core)
		return list("burn", "burst")
	var/obj/item/organ/O = I
	if (istype(O) && O.owner && O.cyber_tuner == core && !O.cyber_fused)
		return list("detonate")
	var/obj/item/cyber_chip/skill/S = I
	if (istype(S))
		var/mob/living/carbon/human/H = chip_wearer(S)
		if (H && H.stat != DEAD && H.cyber_worn_chip(core))
			return list("sear")
	return list()

/mob/observer/cyberspace/ai/proc/chip_wearer(obj/item/cyber_chip/skill/S)
	var/obj/item/organ/internal/augment/active/chipset/C = S.loc
	return istype(C) ? C.owner : null

/mob/observer/cyberspace/ai/proc/pull_string(obj/item/I, action)
	if (leaving || !deck || !(action in string_acts(I)))
		console_error("The string is slack.")
		return FALSE
	var/turf/T = get_turf(I)
	if (!T || !web.ntnet_on(T.z))
		console_error("No NTNet there.")
		return FALSE
	var/cost = list("burn" = 15, "burst" = 50, "detonate" = 100, "sear" = 40)[action]
	if (deck.heat + cost > deck.max_heat)
		console_error("The lattice is overheating. Wait for it to cool.")
		return FALSE
	var/obj/item/organ/O = I
	var/mob/living/carbon/human/H
	switch (action)
		if ("burn")
			H = I.cyber_rig.bearer()
			if (!I.cyber_rig.burn())
				console_error("It has not cooled down yet.")
				return FALSE
		if ("burst")
			H = I.cyber_rig.bearer()
			cyber_log("(AI) blew up \the [I][H ? " on [key_name(H)]" : ""].", src, T)
			log_and_message_admins("blew up \the [I] made by a seized autolathe.", src, T)
			I.cyber_rig.burst()
		if ("detonate")
			H = O.owner
			O.cyber_fused = TRUE
			log_and_message_admins("detonated the [O.name] of [key_name(H)].", src, T)
			O.cyber_detonate()
		if ("sear")
			H = chip_wearer(I)
			if (H.cyber_sear_ready > world.time)
				console_error("That mind is still smoking. [round((H.cyber_sear_ready - world.time) / 10)]s.")
				return FALSE
			H.cyber_sear_ready = world.time + CYBER_SEAR_REST
			H.adjustBrainLoss(CYBER_SEAR_DAMAGE)
			H.eye_blurry = max(H.eye_blurry, 6)
			to_chat(H, SPAN_DANGER("A white needle goes in behind your eyes and turns."))
	deck.heat += cost
	if (action != "burst")
		cyber_log("(AI) used [action] on \the [I][H ? " of [key_name(H)]" : ""].", src, T)
	if (T.z == z)
		cyber_ring(T, CYBER_RIG_COLOR, 3, 6)
	sound_to(src, sound('sound/machines/triple_beep.ogg', volume = 25))
	refresh_view(TRUE)
	return TRUE

/mob/observer/cyberspace/ai/proc/string_petal(label)
	var/list/entry = string_menu ? string_menu[label] : null
	close_petals()
	if (entry && !leaving && !web_suspended)
		pull_string(entry[1], entry[2])

// --- в Сети ---
/mob/observer/cyberspace/ai/all_stores()
	. = ..()
	. += list(shown_rigs)

/mob/observer/cyberspace/ai/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author != core)
			continue
		var/atom/movable/A = cyber_anchor(R.item)
		if (!A || A.z != z || get_dist(src, A) > CYBER_NODE_VIEW)
			continue
		var/key = "\ref[R]"
		keep[key] = TRUE
		cyber_follow(place(shown_rigs, key, A, "seam", CYBER_LAYER_NODE + 0.2, CYBER_RIG_COLOR, 255), A)
	prune(shown_rigs, keep)

/mob/observer/cyberspace/ai/proc/rigs_at(turf/T)
	. = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author == core && get_turf(R.item) == T)
			. += R.item

/mob/observer/cyberspace/ai/proc/open_rigs(turf/T)
	var/list/things = rigs_at(T)
	var/list/options = list()
	string_menu = list()
	for (var/obj/item/I in things)
		if (length(options) >= 10)
			break
		for (var/act in string_acts(I))
			var/label = string_label(length(things) > 1 ? "[act] [I.name]" : act)
			options[label] = (act == "burst") ? "petal_op_bad" : "petal_op"
			string_menu[label] = list(I, act)
	open_petals(T, options, CYBER_RIG_COLOR, new Callback(src, PROC_REF(string_petal)), TRUE)

/mob/observer/cyberspace/ai/click_scenery(atom/A, params)
	. = ..()
	if (. || !client || leaving || web_suspended || !core || !A)
		return
	var/list/mods = params2list(params)
	var/turf/T = get_turf(A)
	if (!T || T.z != z || mods["shift"] || mods["ctrl"] || mods["alt"] || !length(rigs_at(T)))
		return
	if (length(tile_targets(T)))             // у железного человека вещи -- в его меню
		return
	open_rigs(T)
	return TRUE

/mob/observer/cyberspace/ai/menu_extra(atom/A)
	. = ..()
	if (core && ishuman(A) && length(rigs_at(get_turf(A))))
		.["printed"] = "petal_op_bad"

/mob/observer/cyberspace/ai/extra_act(atom/A, action)
	if (action == "printed")
		if (!QDELETED(A) && !leaving && !web_suspended && get_z(A) == z)
			open_rigs(get_turf(A))
		return
	return ..()

// --- консоль ---
/mob/observer/cyberspace/ai/extra_command(cmd, list/args_list, raw)
	switch (cmd)
		if ("strings")
			list_strings()
			return TRUE
		if ("pull")
			var/index = length(args_list) ? text2num(args_list[1]) : null
			if (!isnum(index) || index < 1 || index > length(string_list) || index != round(index))
				console_error("Usage: pull &lt;number from \"strings\"&gt; \[action\]")
				return TRUE
			var/weakref/W = string_list[index]
			var/obj/item/I = W.resolve()
			var/list/acts = string_acts(I)
			var/act = length(args_list) > 1 ? lowertext(args_list[2]) : (length(acts) == 1 ? acts[1] : null)
			if (length(acts) && !(act in acts))
				console_error("pull [index]: [jointext(acts, " or ")]?")
			else
				pull_string(I, act)
			return TRUE
	return ..()

/mob/observer/cyberspace/ai/proc/list_strings()
	string_list = list()
	if (!core)
		return
	var/list/things = list()
	for (var/datum/cyber_rig/R in web.rigs)
		if (R.author == core)
			things += R.item
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		things += H.cyber_tuned_by(core)
		var/obj/item/chip = H.cyber_worn_chip(core)
		if (chip)
			things += chip
	if (!length(things))
		console_error("Nobody owes you anything.")
		return
	for (var/i = 1 to length(things))
		var/obj/item/I = things[i]
		string_list += weakref(I)
		var/atom/movable/A = cyber_anchor(I)
		console_print("[i]. [uppertext(I.name)]  [ismob(A) ? A.name : "nobody"]  [cyber_area_name(I)]  // [jointext(string_acts(I), ", ") || "slack"]", CYBER_RIG_COLOR)

#undef CYBER_RIG_MAX
#undef CYBER_RIG_HOT
#undef CYBER_RIG_BURN
#undef CYBER_RIG_REST
#undef CYBER_RIG_LIMB
#undef CYBER_RIG_COLOR
#undef CYBER_BLAST_FUSE
#undef CYBER_SEAR_REST
#undef CYBER_SEAR_DAMAGE
