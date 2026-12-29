// ---------------------------------------------------------------------------
// ДЕКА КИБЕРТЕХНИКА (информационный техник). Головной имплант, как обычная дека,
// но собран, чтобы охранять Сеть, а не ломать её:
//  * в Вебе у владельца свой аватар -- страж со щитом и антенной (его видят и
//    другие раннеры); тот же аватар у сисопа в кресле;
//  * с неё доступен NETSTAT -- кто сейчас в Сети;
//  * скрипты (работают только с декой кибертехника или из кресла сисопа):
//    MEND  -- заново выращивает разбитый лёд и заживляет трещины вокруг;
//    SCRUB -- срывает чужие прокси и поднимает снятые файрволы вокруг;
//    TRACE -- пеленгует ближайшего чужого раннера: его тело видно в NETSTAT,
//             охрана получает сигнал по радио;
//    SEVER -- жжёт деку чужого раннера рядом; перегретая дека выбрасывает его из Сети.
//             Нет раннера -- рубит охотника или бьёт сетевую сущность;
//    VULCAN (combat.dm) -- скорострельная очередь по сущностям, охотникам и раннерам;
//    QUARANTINE (anomaly.dm) -- клетка для сущности;
//    DECRYPT (milbase.dm) -- тихий проход в военном льду и цифры шифра.
//  * дека -- ключ от ядер отделов (core_room.dm).
// Слабее в нападении: взлом (BREACH, PROXY) идёт с меньшей мощностью.
// ---------------------------------------------------------------------------
#define CYBER_TECH_MEND_RANGE   6
#define CYBER_TECH_SCRUB_RANGE  10
#define CYBER_TECH_TRACE_RANGE  14
#define CYBER_TECH_SEVER_RANGE  3
#define CYBER_TECH_SEVER_HEAT   35
#define CYBER_TECH_TRACE_TIME   (5 MINUTES)
#define CYBER_TECH_COLOR        "#6cd8b8"

/obj/item/organ/internal/augment/active/cyberdeck/tech
	name = "cybertech deck"
	desc = "A hardened cranial deck issued to information technicians: built to guard the Web rather than to break it. In the Web its owner shows up as a shielded warden."
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/tech/mend, /singleton/cyber_script/tech/scrub, /singleton/cyber_script/tech/trace, /singleton/cyber_script/tech/sever, /singleton/cyber_script/tech/vulcan, /singleton/cyber_script/tech/quarantine, /singleton/cyber_script/tech/decrypt, /singleton/cyber_script/sudo)
	max_heat = 120
	script_bays = 9
	hack_power = 0.8

/obj/item/device/augment_implanter/cybertech
	augment = /obj/item/organ/internal/augment/active/cyberdeck/tech
	instant = TRUE

/datum/gear/augment/cybertech_deck
	display_name = "cybertech deck (Information Technician)"
	path = /obj/item/organ/internal/augment/active/cyberdeck/tech
	cost = 4
	allowed_roles = list(/datum/job/infsys)


/mob/observer/cyberspace/proc/is_cybertech()
	return sysop_rights() || istype(deck, /obj/item/organ/internal/augment/active/cyberdeck/tech)

/// Аватар стража Сети.
/mob/observer/cyberspace/proc/warden_look()
	icon_state = "avatar_tech"

/mob/observer/cyberspace/begin(mob/living/carbon/human/H, obj/machinery/power/apc/A, obj/item/cyber_datajack/J)
	. = ..()
	if (. && istype(deck, /obj/item/organ/internal/augment/active/cyberdeck/tech))
		warden_look()
		color = CYBER_TECH_COLOR
		real_name = "[H.real_name] (cybertech)"
		SetName(real_name)
		addtimer(new Callback(src, PROC_REF(console_print), "CYBERTECH DECK. MEND -- regrow ICE; SCRUB -- wipe foreign proxies; TRACE -- locate an intruder; SEVER -- burn an intruder, a hunter or a network entity; VULCAN -- rapid fire; QUARANTINE -- cage an entity; DECRYPT -- open military ICE and ciphers; NETSTAT -- who is in the Web. The deck carries the CORE KEY: black ICE of the department fortresses lets you in.", CYBER_TECH_COLOR), CYBER_LOADING_TIME + 5)

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	. = ..()
	if (.)
		warden_look()

/// Чужой раннер: не ты, не страж Сети и не уходит.
/mob/observer/cyberspace/proc/foreign_runners(range)
	. = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving || R.is_cybertech() || R.z != z || get_dist(src, R) > range)
			continue
		. += R

/mob/observer/cyberspace/proc/nearest_foreign(range)
	var/best_d = INFINITY
	for (var/mob/observer/cyberspace/R in foreign_runners(range))
		var/d = get_dist(src, R)
		if (d < best_d)
			best_d = d
			. = R

/mob/observer/cyberspace/proc/runner_tag()
	return "RUNNER-[copytext(md5("\ref[src]"), 1, 5)]"


// ---------------------------------------------------------------------------
// Скрипты
// ---------------------------------------------------------------------------
/singleton/cyber_script/tech
	glyph = "btn_script"
	chip_state = "chip"

/singleton/cyber_script/tech/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.is_cybertech() ? null : "[name] answers only to a cybertech deck."


/singleton/cyber_script/tech/mend
	name = "MEND"
	desc = "Cybertech only. Regrows shattered ICE and seals cracks within six tiles."
	heat = 20
	cooldown = 20 SECONDS
	command = "mend"
	usage = "mend"

/singleton/cyber_script/tech/mend/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_web/web = user.web
	var/regrown = 0
	var/sealed = 0
	for (var/turf/T in range(CYBER_TECH_MEND_RANGE, get_turf(user)))
		if (web.ice_damage[T])
			web.ice_damage -= T
			sealed++
		if (web.ice_melted[T] > world.time)
			var/occupied = FALSE
			for (var/mob/observer/cyberspace/R in web.runners)
				if (R.loc == T)
					occupied = TRUE
					break
			if (occupied)
				continue                       // не замуровываем раннера в лёд
			web.ice_melted -= T
			if (web.ice_level(T))
				regrown++
	user.console_print("MEND: [regrown] block\s of ICE regrown, [sealed] crack\s sealed.", CYBER_COLOR_ICE)
	sound_to(user, sound('sound/effects/phasein.ogg', volume = 20))
	for (var/mob/observer/cyberspace/R in web.runners)
		R.refresh_view(TRUE)


/singleton/cyber_script/tech/scrub
	name = "SCRUB"
	desc = "Cybertech only. Wipes every foreign proxy and restores cracked firewalls within ten tiles."
	heat = 25
	cooldown = 40 SECONDS
	command = "scrub"
	usage = "scrub"

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_web/web = user.web
	var/proxies = 0
	for (var/datum/cyber_proxy/P in web.proxies.Copy())
		if (P.owner == user || (P.owner && P.owner.is_cybertech()))
			continue
		var/turf/PT = get_turf(P.target)
		if (!PT || PT.z != user.z || get_dist(user, PT) > CYBER_TECH_SCRUB_RANGE)
			continue
		if (P.owner)
			P.owner.console_error("SCRUB: a cybertech wiped your proxy on [web.nid_of(P.target)].")
		web.remove_proxy(P)
		proxies++
	var/walls = 0
	for (var/key in web.breached.Copy())
		var/obj/O = locate(key)
		if (!O)
			web.breached -= key
			continue
		var/turf/OT = get_turf(O)
		if (OT && OT.z == user.z && get_dist(user, OT) <= CYBER_TECH_SCRUB_RANGE)
			web.breached -= key
			walls++
	user.console_print("SCRUB: [proxies] foreign prox[proxies == 1 ? "y" : "ies"] wiped, [walls] firewall\s restored.", CYBER_COLOR_LINKED)
	for (var/mob/observer/cyberspace/R in web.runners)
		R.refresh_view(TRUE)


/singleton/cyber_script/tech/trace
	name = "TRACE"
	desc = "Cybertech only. Locks onto the nearest foreign runner: their body shows up in NETSTAT for five minutes."
	heat = 15
	cooldown = 30 SECONDS
	command = "trace"
	usage = "trace"

/singleton/cyber_script/tech/trace/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(CYBER_TECH_TRACE_RANGE)
	if (!R)
		user.console_error("TRACE: no foreign runner within [CYBER_TECH_TRACE_RANGE] tiles.")
		return
	R.traced_until = world.time + CYBER_TECH_TRACE_TIME
	var/where = R.body ? cyber_area_name(R.body) : (R.entry_apc ? cyber_area_name(R.entry_apc) : "unknown")
	user.console_print("TRACE: [R.runner_tag()] -- body in [where], jacked in at [R.entry_apc ? cyber_area_name(R.entry_apc) : "?"].", CYBER_COLOR_PURGE)
	R.console_error("TRACE: a cybertech has locked onto your link. They know where your body is.")
	sound_to(R, sound('sound/machines/warning-buzzer.ogg', volume = 25))
	log_and_message_admins("traced a netrunner ([key_name(R)]) to [where] with a cybertech deck.", user)


/singleton/cyber_script/tech/sever
	name = "SEVER"
	desc = "Cybertech only. Burns the deck of the nearest foreign runner within three tiles; an overheated deck is thrown out of the Web. With no runner in reach it cuts down a hunting sentry or damages a network entity."
	heat = 20
	cooldown = 15 SECONDS
	command = "sever"
	usage = "sever"

/singleton/cyber_script/tech/sever/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(CYBER_TECH_SEVER_RANGE)
	if (!R || !R.deck)
		// чужих раннеров нет: режем охотника рядом, затем сетевую сущность
		for (var/datum/cyber_entity/sentry/S in user.sentries)
			if (!S.finished && !S.turned_until && S.spot && S.spot.z == user.z && get_dist(user, S.spot) <= CYBER_TECH_SEVER_RANGE)
				S.cut_down()
				user.console_print("SEVER: hunter cut down.", CYBER_COLOR_LINKED)
				sound_to(user, sound('sound/effects/bsd_zap_2.ogg', volume = 35))
				return
		var/datum/cyber_anomaly/A = user.web.nearest_anomaly(get_turf(user), CYBER_TECH_SEVER_RANGE)
		if (A)
			A.hurt(6, user)
			return
		var/datum/cyber_nest/N = user.web.nearest_nest(get_turf(user), CYBER_TECH_SEVER_RANGE)
		if (N)
			N.cure(user)
			return
		user.console_error("SEVER: nothing to cut within [CYBER_TECH_SEVER_RANGE] tiles.")
		return
	R.deck.heat = min(R.deck.max_heat, R.deck.heat + CYBER_TECH_SEVER_HEAT)
	R.deck.take_internal_damage(rand(4, 8))
	R.cyber_sparks_hud_flash()
	cyber_sparks(R, 3)
	if (R.deck.heat >= R.deck.max_heat)
		user.console_print("SEVER: [R.runner_tag()] overheated and was thrown out of the Web.", CYBER_COLOR_LINKED)
		R.jack_out(CYBER_EXIT_FORCED, "A cybertech SEVER burns through your deck and throws you out of the Web!")
		return
	user.console_print("SEVER: [R.runner_tag()] deck at [round(R.deck.heat)]/[R.deck.max_heat] heat.", CYBER_COLOR_LINKED)
	R.console_error("SEVER: a cybertech is burning your deck!")

#undef CYBER_TECH_MEND_RANGE
#undef CYBER_TECH_SCRUB_RANGE
#undef CYBER_TECH_TRACE_RANGE
#undef CYBER_TECH_SEVER_RANGE
#undef CYBER_TECH_SEVER_HEAT
#undef CYBER_TECH_TRACE_TIME
#undef CYBER_TECH_COLOR
