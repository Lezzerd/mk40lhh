// ---------------------------------------------------------------------------
// СКРИПТЫ СИСОПА. Работают только из кресла нетраннера (infotech.dm) и с админской деки:
//    MEND  -- на себя: заново выращивает разбитый лёд и заживляет трещины вокруг; в тайл: чинит его
//             или ставит там блок льда на минуту;
//    SCRUB -- срывает чужие прокси и поднимает снятые файрволы вокруг;
//    TRACE -- пеленгует ближайшего чужого раннера: его тело видно в NETSTAT;
//    VULCAN (combat.dm) -- скорострельная очередь по сущностям, охотникам и раннерам;
//    QUARANTINE (anomaly.dm) -- клетка для сущности;
//    HOWITZER, STEAMROLLER, RECALL (artillery.dm) -- тяжёлые орудия.
// Своей деки у инфотехника нет: всё, что она умела, умеет кресло.
// ---------------------------------------------------------------------------
#define CYBER_TECH_MEND_RANGE   6
#define CYBER_TECH_WALL_TIME    (60 SECONDS)   // сколько стоит лёд, выращенный на пустом месте
#define CYBER_TECH_WALL_MAX     5              // столько таких блоков на одну деку
#define CYBER_TECH_SCRUB_RANGE  10
#define CYBER_TECH_TRACE_RANGE  14
#define CYBER_TECH_TRACE_TIME   (5 MINUTES)


/// Аватар стража Сети.
/mob/observer/cyberspace/proc/warden_look()
	icon_state = "avatar_tech"

/mob/observer/cyberspace/begin_sysop(mob/living/carbon/human/H, obj/structure/bed/chair/office/netrunner/chair)
	. = ..()
	if (.)
		warden_look()

/// Чужой раннер: не ты, не страж Сети и не уходит.
/mob/observer/cyberspace/proc/foreign_runners(range)
	. = list()
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R == src || R.leaving || R.sysop_rights() || R.z != z || get_dist(src, R) > range)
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

/singleton/cyber_script/tech/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return user.sysop_rights() ? null : "[name] answers only to sysop credentials."


/singleton/cyber_script/tech/mend
	name = "MEND"
	desc = "Sysop only. On yourself it regrows shattered ICE and seals cracks within six tiles. Thrown at a tile, it grows a block of ICE there."
	heat = 12
	cooldown = 20 SECONDS
	aim = "any"
	command = "mend"
	usage = "mend"

/singleton/cyber_script/tech/mend/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, T == user.loc ? null : T)

/singleton/cyber_script/tech/mend/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (. || !isturf(target))
		return
	var/singleton/cyber_web/web = user.web
	if (target.z != user.z || get_dist(user, target) > CYBER_TECH_MEND_RANGE)
		return "MEND: too far."
	if (web.ice_level(target) || web.ice_melted[target] > world.time)
		return
	if (length(user.deck.grown_ice()) >= CYBER_TECH_WALL_MAX)
		return "MEND: this deck cannot hold more ICE than that."
	if (!web.ice_fits(target))
		return "MEND: nothing can grow there."

/obj/item/organ/internal/augment/active/cyberdeck
	/// тайлы, на которых стоит лёд этой деки
	var/list/own_ice = list()

/obj/item/organ/internal/augment/active/cyberdeck/proc/grown_ice()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/turf/T in own_ice)
		if (!web.temp_ice[T])
			own_ice -= T
	return own_ice

/// Один тайл: заживить, вернуть разбитый блок или вырастить новый.
/singleton/cyber_script/tech/mend/proc/mend_tile(mob/observer/cyberspace/user, turf/T)
	var/singleton/cyber_web/web = user.web
	web.ice_damage -= T
	web.heal_scar(T)
	if (web.ice_melted[T] > world.time && web.ice_fits(T))
		web.ice_melted -= T
	else if (!web.ice_level(T) && web.raise_temp_ice(T, CYBER_TECH_WALL_TIME))
		user.deck.own_ice += T
	user.cooldowns["[type]"] = world.time + 3 SECONDS     // блок за блоком: стену ставят по кирпичу
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		R.cyber_ring(T, CYBER_COLOR_ICE, 2, 5)
		R.ice_shards(T, 6, 14, CYBER_COLOR_ICE)
	sound_to(user, sound('sound/effects/phasein.ogg', volume = 20))
	for (var/mob/observer/cyberspace/R in web.runners)
		R.refresh_view(TRUE)

/singleton/cyber_script/tech/mend/use(mob/observer/cyberspace/user, atom/target, mode)
	if (isturf(target))
		mend_tile(user, target)
		return
	var/singleton/cyber_web/web = user.web
	var/regrown = 0
	var/sealed = 0
	for (var/turf/T in range(CYBER_TECH_MEND_RANGE, get_turf(user)))
		if (web.ice_damage[T])
			web.ice_damage -= T
			sealed++
		if (web.ice_melted[T] > world.time)
			if (!web.ice_fits(T))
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
	desc = "Sysop only. Wipes every foreign proxy and restores cracked firewalls within ten tiles."
	heat = 25
	cooldown = 40 SECONDS
	command = "scrub"
	usage = "scrub"

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_web/web = user.web
	var/proxies = 0
	for (var/datum/cyber_proxy/P in web.proxies.Copy())
		if (P.owner == user || (P.owner && P.owner.sysop_rights()))
			continue
		var/turf/PT = get_turf(P.target)
		if (!PT || PT.z != user.z || get_dist(user, PT) > CYBER_TECH_SCRUB_RANGE)
			continue
		if (P.owner)
			P.owner.console_error("SCRUB: the sysop wiped your proxy on [web.nid_of(P.target)].")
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
	desc = "Sysop only. Locks onto the nearest foreign runner: their body shows up in NETSTAT for five minutes."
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
	R.console_error("TRACE: the sysop has locked onto your link. They know where your body is.")
	sound_to(R, sound('sound/machines/warning-buzzer.ogg', volume = 25))
	cyber_log("traced a netrunner ([key_name(R)]) to [where] from a netrunner chair.", user)


#undef CYBER_TECH_MEND_RANGE
#undef CYBER_TECH_WALL_TIME
#undef CYBER_TECH_WALL_MAX
#undef CYBER_TECH_SCRUB_RANGE
#undef CYBER_TECH_TRACE_RANGE
#undef CYBER_TECH_TRACE_TIME
