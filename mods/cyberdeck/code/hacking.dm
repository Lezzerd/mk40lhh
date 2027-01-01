// ---------------------------------------------------------------------------
// ЛЮДИ С ЖЕЛЕЗОМ В СЕТИ
//  1. Их видно только после PING. Чем больше имплантов, тем ярче силуэт: один протез еле
//     тлеет, полный протез тела или робот светится целиком.
//  2. Взлом работает только в зоне действия прокси.
//  3. Все импланты человека закрыты общим льдом (body_ice.dm). Каждый щелчок скалывает слой,
//     и на каждый удар лёд отвечает раннеру.
//  4. Лёд снят -- лепестки: каждый имплант отдельно (/singleton/cyber_implant_act).
// ---------------------------------------------------------------------------
#define CYBER_BODY_HEAT       6              // нагрев за удар по льду (сверх ответа самого льда)
#define CYBER_BODY_PAGE       7              // имплантов на одном круге лепестков
#define CYBER_BODY_MARK_TIME  (15 SECONDS)   // сколько взломщик видит цель без пинга после удара

/// Железо, до которого можно дотянуться из Сети и со стола. Мозги, корпус и голова не в счёт.
/obj/item/organ/proc/cyber_hackable()
	return BP_IS_ROBOTIC(src) && !(status & (ORGAN_DEAD|ORGAN_CUT_AWAY))

/obj/item/organ/internal/mmi_holder/cyber_hackable()
	return FALSE

/obj/item/organ/internal/posibrain/cyber_hackable()
	return FALSE

/obj/item/organ/internal/shackles/cyber_hackable()
	return FALSE

/obj/item/organ/external/cyber_hackable()
	return ..() && !is_stump() && (organ_tag in list(BP_L_ARM, BP_R_ARM, BP_L_HAND, BP_R_HAND, BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT))

/mob/living/carbon/human/proc/cyber_hardware()
	. = list()
	for (var/obj/item/organ/internal/I in internal_organs)
		if (I.cyber_hackable())
			. += I
	for (var/obj/item/organ/external/E in organs)
		if (E.cyber_hackable())
			. += E

/// Сколько железа в человеке. Протез считается один раз, сколько бы частей в нём ни было.
/mob/living/carbon/human/proc/cyber_metal()
	. = 0
	for (var/obj/item/organ/internal/I in internal_organs)
		if (BP_IS_ROBOTIC(I))
			.++
	for (var/obj/item/organ/external/E in organs)
		if (BP_IS_ROBOTIC(E) && !BP_IS_ROBOTIC(E.parent))
			.++

/proc/cyber_is_augmented(mob/living/carbon/human/H)
	return istype(H) && H.cyber_metal() > 0

/// "left arm", "mechanical muscles / right leg"
/obj/item/organ/proc/cyber_place()
	return name

/obj/item/organ/internal/cyber_place()
	var/obj/item/organ/external/E = owner ? owner.get_organ(parent_organ) : null
	return E ? "[name] / [E.name]" : name


// ---------------------------------------------------------------------------
// Видимость
// ---------------------------------------------------------------------------
/singleton/cyber_web
	/// человек или киборг -> list(с какого, до какого времени виден после пинга)
	var/list/bodies_seen = list()

/mob/observer/cyberspace
	/// кого раннер ломает: такая цель видна ему и без пинга
	var/mob/living/carbon/human/hack_mark
	var/hack_mark_until = 0
	/// подпись лепестка -> имплант
	var/list/implant_menu

/mob/observer/cyberspace/Destroy()
	hack_mark = null
	implant_menu = null
	return ..()

/mob/observer/cyberspace/do_ping()
	. = ..()
	for (var/mob/living/old in web.bodies_seen.Copy())
		var/list/times = web.bodies_seen[old]
		if (QDELETED(old) || times[2] < world.time)
			web.bodies_seen -= old
	var/turf/T = get_turf(src)
	var/found = 0
	for (var/mob/living/carbon/human/H in get_area(src))
		if (!ping_covers(H.loc) || H == body || !isturf(H.loc) || !cyber_is_augmented(H))
			continue
		var/start = world.time + get_dist(T, H)
		web.bodies_seen[H] = list(start, start + CYBER_DETECT_TIME)
		found++
	// киборгов видно, но взломать их нельзя; оболочки и ботов показывает puppets.dm
	for (var/mob/living/silicon/robot/R in get_area(src))
		if (ping_covers(R.loc) && !cyber_puppet_kind(R))
			var/start = world.time + get_dist(T, R)
			web.bodies_seen[R] = list(start, start + CYBER_DETECT_TIME)
	if (found)
		console_print("PING: [found] implant signature\s.", CYBER_COLOR_AUGMENTED)

/mob/observer/cyberspace/proc/body_visible(mob/living/H)
	if (H == hack_mark && world.time < hack_mark_until)
		return TRUE
	var/list/times = web.bodies_seen[H]
	return times && world.time >= times[1] && world.time < times[2]

/// Кого вообще проверять: раскрытых пингом и свою цель, а не всё, что лежит вокруг.
/mob/observer/cyberspace/proc/body_candidates()
	. = list()
	for (var/mob/living/carbon/human/H in web.bodies_seen)
		. += H
	if (hack_mark && world.time < hack_mark_until)
		. |= hack_mark

/mob/observer/cyberspace/proc/sync_bodies(turf/T0, list/keep)
	for (var/mob/living/silicon/robot/R in web.bodies_seen)
		if (QDELETED(R) || R.z != z || !isturf(R.loc) || !visible[R.loc] || !body_visible(R))
			continue
		keep[R] = TRUE
		var/image/RI = place(shown_actors, R, R, "body_full", CYBER_LAYER_ACTOR, "#f0cae0", 255)
		RI.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	for (var/mob/living/carbon/human/H in body_candidates())
		if (H == body || H.z != z || !isturf(H.loc) || !visible[H.loc] || !body_visible(H))
			continue
		var/metal = H.cyber_metal()
		if (!metal)
			continue
		var/full = H.isSynthetic()
		var/state = full ? "body_full" : (metal > 3 ? "body_wired" : "body_trace")
		var/glow = full ? 255 : min(215, 80 + (metal - 1) * 22)
		keep[H] = TRUE
		var/image/I = place(shown_actors, H, H, state, CYBER_LAYER_ACTOR, full ? "#f0cae0" : CYBER_COLOR_AUGMENTED, glow)
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
		// лёд вокруг силуэта: цвет -- какой именно, трещины -- сколько осталось
		sync_hacked(H, keep)
		var/singleton/cyber_body_ice/ice = H.cyber_ice
		if (!ice)
			continue
		var/key = "\ref[H]-ice"
		keep[key] = TRUE
		var/ice_state = "body_open"
		if (!H.body_ice_open())
			ice_state = "body_ice_[clamp(4 - ceil(3 * H.body_ice_left() / ice.layers), 1, 3)]"
		var/ice_glow = (H == hack_mark && world.time < hack_mark_until) ? 230 : max(35, round(glow * 0.5))
		I = place(shown_actors, key, H, ice_state, CYBER_LAYER_ACTOR + 0.1, ice.color, ice_glow)
		I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM


// ---------------------------------------------------------------------------
// Взлом
// ---------------------------------------------------------------------------
/// Почему до человека сейчас не дотянуться; null -- можно.
/mob/observer/cyberspace/proc/body_denial(mob/living/carbon/human/H)
	if (QDELETED(H) || H.z != z || get_dist(src, H) > CYBER_INTERACT_RANGE)
		return "The signature is too far away."
	if (!body_visible(H))
		return "The signature is gone. PING again."
	if (!web.proxy_covering(H))
		return "No proxy covers that signature. Lure them into one, or plant it closer."
	return null

/mob/observer/cyberspace/proc/hack_human(mob/living/carbon/human/H)
	var/denial = body_denial(H)
	if (denial)
		console_error(denial)
		return
	if (!length(H.cyber_hardware()))
		console_error("Nothing in there answers.")
		return
	if (H.body_ice_open())
		open_implants(H)
		return
	if (world.time < next_hack)
		console_error("Your intrusion routines are still cooling down.")
		return
	if (!deck.can_take(CYBER_BODY_HEAT))
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(CYBER_BODY_HEAT)
	next_hack = world.time + CYBER_HACK_COOLDOWN
	strike_body_ice(H, 1)

/// Удар по льду человека. power -- сколько слоёв снимает обычная дека.
/mob/observer/cyberspace/proc/strike_body_ice(mob/living/carbon/human/H, power)
	var/singleton/cyber_body_ice/ice = H.cyber_ice
	if (!ice || H.body_ice_open())
		return
	var/turf/T = get_turf(H)
	hack_mark = H
	hack_mark_until = world.time + CYBER_BODY_MARK_TIME
	var/left = H.hit_body_ice(power * deck.hack_power)
	cyber_ring(T, ice.color, 1, 5)
	ice_shards(T, 4, 26, ice.color)
	hack_fx(H, ice.color, 5)
	H.cyber_show_strike(ice, left)
	sound_to(src, sound('sound/effects/Glasshit.ogg', volume = 30))
	ice.warn(H, src)
	ice.react(src, H)
	if (QDELETED(src) || leaving || !deck)
		return
	if (left > 0)
		console_print("[ice.name]: [ceil(left)] of [ice.layers] layers left.", ice.color)
	else
		hack_mark_until = H.cyber_ice_open_until
		cyber_ring(T, "#ffffff", 3, 7)
		sound_to(src, sound('sound/effects/Glassbr3.ogg', volume = 40))
		console_print("[ice.name] IS DOWN for [round((H.cyber_ice_open_until - world.time) / 10)]s. Their hardware is yours.", CYBER_COLOR_LINKED)
		deck.ice_broken(H, src)
		cyber_log("broke the implant ICE of [key_name(H)] from cyberspace.", src, T)
	refresh_view(TRUE)


// ---------------------------------------------------------------------------
// Импланты по одному
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/open_implants(mob/living/carbon/human/H, page = 0)
	var/list/parts = H.cyber_hardware()
	if (page * CYBER_BODY_PAGE >= length(parts))
		page = 0
	var/list/options = list()
	implant_menu = list()
	for (var/i = page * CYBER_BODY_PAGE + 1 to min(length(parts), (page + 1) * CYBER_BODY_PAGE))
		var/obj/item/organ/O = parts[i]
		var/label = O.cyber_label()
		var/base = label
		var/n = 2
		while (options[label])
			label = "[base] [n++]"
		options[label] = isorgan(O) ? "petal_limb" : (istype(O, /obj/item/organ/internal/augment) ? "petal_chip" : "petal_organ")
		implant_menu[label] = O
	if (length(parts) > CYBER_BODY_PAGE)
		options["more"] = "petal_more"
	open_petals(H, options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(implant_petal), H, page), TRUE)
	for (var/obj/screen/cyber_petal/P in petals)
		var/obj/item/organ/O = implant_menu[P.payload]
		if (O && O.cyber_off())
			P.color = CYBER_COLOR_DEAD

/// Короткая подпись лепестка: "L ARM", "MUSCLES R LEG"
/obj/item/organ/proc/cyber_label()
	. = name
	for (var/word in list("robotic ", "mechanical ", "integrated ", "optical "))
		. = replacetext(., word, "")
	return copytext(replacetext(replacetext(., "left", "L"), "right", "R"), 1, 14)

/mob/observer/cyberspace/proc/implant_petal(mob/living/carbon/human/H, page, label)
	var/obj/item/organ/O = implant_menu ? implant_menu[label] : null
	close_petals()
	if (leaving)
		return
	if (label == "more")
		open_implants(H, page + 1)
		return
	if (!O || !implant_ok(H, O))
		return
	var/list/acts = list()
	for (var/path in subtypesof(/singleton/cyber_implant_act))
		var/singleton/cyber_implant_act/A = GET_SINGLETON(path)
		if (A.fits(O) && A.allowed(src))
			acts[A.name] = A
	if (length(acts) == 1)
		implant_act(H, O, acts[acts[1]])
	else if (length(acts))
		var/list/options = list()
		for (var/key in acts)
			var/singleton/cyber_implant_act/A = acts[key]
			options[key] = A.petal
		implant_menu = acts
		open_petals(H, options, CYBER_COLOR_LINKED, new Callback(src, PROC_REF(implant_choice), H, O), TRUE)
	else
		console_error("[O.cyber_place()]: already dark.")

/mob/observer/cyberspace/proc/implant_choice(mob/living/carbon/human/H, obj/item/organ/O, label)
	var/singleton/cyber_implant_act/A = implant_menu ? implant_menu[label] : null
	close_petals()
	if (istype(A) && !leaving)
		implant_act(H, O, A)

/mob/observer/cyberspace/proc/implant_ok(mob/living/carbon/human/H, obj/item/organ/O)
	var/denial = body_denial(H)
	if (!denial && !H.body_ice_open())
		denial = "The ICE has grown back."
	if (!denial && (QDELETED(O) || O.owner != H || !O.cyber_hackable()))
		denial = "That hardware no longer answers."
	if (denial)
		console_error(denial)
	return !denial

/mob/observer/cyberspace/proc/implant_act(mob/living/carbon/human/H, obj/item/organ/O, singleton/cyber_implant_act/A)
	if (!implant_ok(H, O) || !A.fits(O) || !A.allowed(src))
		return
	if (world.time < next_hack)
		console_error("Your intrusion routines are still cooling down.")
		return
	if (!deck.can_take(A.heat))
		fizzle_fx(get_turf(H), CYBER_COLOR_LINKED)
		console_error("The deck is overheating. Wait for it to cool.")
		return
	deck.add_heat(A.heat)
	next_hack = world.time + CYBER_HACK_COOLDOWN
	hack_mark = H
	hack_mark_until = max(hack_mark_until, world.time + CYBER_BODY_MARK_TIME)
	cyber_ring(get_turf(H), CYBER_COLOR_LINKED, 2, 5)
	hack_fx(H, CYBER_COLOR_LINKED, 8)
	A.act(src, H, O)
	cyber_log("used [A.name] on the [O.name] of [key_name(H)] from cyberspace.", src, get_turf(H))
	refresh_view(TRUE)

/// Действие над имплантом. Новое действие -- новый подтип, лепесток появится сам.
/singleton/cyber_implant_act
	var/name
	var/petal = "petal_chip"
	var/heat = 10

/singleton/cyber_implant_act/proc/fits(obj/item/organ/O)
	return TRUE

/singleton/cyber_implant_act/proc/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	return

/singleton/cyber_implant_act/shutdown
	name = "shutdown"
	petal = "petal_off"

/singleton/cyber_implant_act/shutdown/fits(obj/item/organ/O)
	return !O.cyber_off()

/singleton/cyber_implant_act/shutdown/act(mob/observer/cyberspace/user, mob/living/carbon/human/H, obj/item/organ/O)
	var/time = O.cyber_shutdown()
	if (!time)
		user.console_error("[uppertext(O.cyber_place())]: no response. Somebody has rewritten it, and it does not listen to anyone.")
		return
	user.console_print("[uppertext(O.cyber_place())]: OFFLINE for [round(time / 10)]s.", CYBER_COLOR_LINKED)
	user.cyber_sparks_hud_flash()


// ---------------------------------------------------------------------------
// Отключение импланта. Выключенный орган ведёт себя как сломанный, но урона не получает.
// ---------------------------------------------------------------------------
/obj/item/organ
	var/cyber_off_until = 0
	/// сколько имплант лежит после отключения
	var/cyber_off_time = 30 SECONDS

// Без них долго не живут: короткий сбой вместо казни.
/obj/item/organ/internal/heart
	cyber_off_time = 8 SECONDS
/obj/item/organ/internal/cell
	cyber_off_time = 8 SECONDS
/obj/item/organ/internal/lungs
	cyber_off_time = 15 SECONDS

/obj/item/organ/proc/cyber_off()
	return cyber_off_until > world.time

/obj/item/organ/internal/is_broken()
	return ..() || cyber_off()

/// Рука не работает и тогда, когда выключено то, на чём она держится.
/obj/item/organ/external/is_usable()
	return ..() && !cyber_off() && !(parent && parent.cyber_off())

/// Выключить. limit -- вместо обычного срока. Возвращает, на сколько.
/obj/item/organ/proc/cyber_shutdown(limit)
	if (cyber_shielded())
		return 0
	var/time = limit || cyber_off_time
	if (cyber_oc)
		time *= 1.5
	cyber_off_until = world.time + time
	addtimer(new Callback(src, PROC_REF(cyber_reboot)), time + 1)
	if (owner)
		owner.cyber_show_shutdown(src, time)
		cyber_sparks(owner, 3)
	return time

/obj/item/organ/proc/cyber_reboot(force)
	if (!cyber_off_until || (cyber_off() && !force))
		return
	cyber_off_until = 0
	if (owner)
		owner.cyber_recheck_intrusion()

/obj/item/organ/external/cyber_shutdown()
	. = ..()
	if (!. || !owner)
		return
	switch (organ_tag)
		if (BP_L_ARM, BP_R_ARM, BP_L_HAND, BP_R_HAND)
			owner.grasp_damage_disarm(src)
		if (BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT)
			owner.stance_damage_prone(src)

/obj/item/organ/internal/augment/active/item/cyber_shutdown()
	. = ..()
	if (. && owner)
		retract()

/obj/item/organ/internal/augment/active/hud/cyber_shutdown()
	. = ..()
	if (.)
		active = FALSE

/obj/item/organ/internal/augment/active/leukocyte_breeder/cyber_shutdown()
	. = ..()
	if (.)
		active = FALSE

#undef CYBER_BODY_HEAT
#undef CYBER_BODY_PAGE
#undef CYBER_BODY_MARK_TIME
