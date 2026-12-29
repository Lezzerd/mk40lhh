// ---------------------------------------------------------------------------
// ПРОСЛУШКА. Стоишь на магистрали -- слышишь радиоканал её отдела так, словно на теле надет наушник
// с его ключом: те же имена, языки, помехи телекоммуникаций.
//
// Сделано настоящим радиоприёмником (cyber_tap), который лежит внутри аватара и настроен на частоту
// линии: эфир приходит по штатному пути, поэтому заглушенная связь молчит и здесь.
// Приёмник ничего не передаёт и не шуршит. Слышен он на одном тайле, а живой человек, который
// оказался ровно на нём, лишнего не услышит (cyber_overhears): Сеть экипажу ничего не выдаёт.
// ---------------------------------------------------------------------------
/obj/item/device/radio/cyber_tap
	name = "carrier tap"
	canhear_range = 0
	cell = null
	power_usage = 0
	on = TRUE
	listening = TRUE
	broadcasting = FALSE
	last_radio_sound = INFINITY      // без шороха в реальном мире
	invisibility = INVISIBILITY_ABSTRACT
	simulated = FALSE
	var/mob/observer/cyberspace/owner

/obj/item/device/radio/cyber_tap/Initialize(mapload, freq)
	. = ..()
	owner = loc
	GLOB.listening_objects -= src
	set_frequency(freq)

/obj/item/device/radio/cyber_tap/Destroy()
	owner = null
	return ..()

/obj/item/device/radio/cyber_tap/hear_talk()
	return

/obj/item/device/radio/cyber_tap/emp_act()
	return

/obj/item/device/radio/cyber_tap/receive_range(freq, level)
	if (!owner || owner.leaving || !owner.client || freq != frequency)
		return -1
	var/turf/T = get_turf(src)
	if (!T || (!(0 in level) && !(T.z in level)))
		return -1
	owner.tap_heard = world.time
	for (var/mob/living/L in T)
		if (L.client)
			L.cyber_overhears = world.time
			L.cyber_overhears_freq = freq
	return canhear_range

/mob/living
	/// в этот тик и на этой частоте рядом сработал чужой приёмник раннера
	var/cyber_overhears = -1
	var/cyber_overhears_freq

/mob/living/hear_radio(message, verb = "says", datum/language/language = null, part_a, part_b, part_c, mob/speaker = null, hard_to_hear = 0, vname = "")
	if (cyber_overhears == world.time && !cyber_own_radio(cyber_overhears_freq))
		return
	return ..()

/// Слышит ли человек частоту сам: через любое настоящее радио рядом.
/mob/living/proc/cyber_own_radio(freq)
	var/turf/T = get_turf(src)
	for (var/obj/item/device/radio/R in GLOB.listening_objects)
		var/turf/RT = get_turf(R)
		if (!RT || RT.z != T.z || get_dist(RT, T) > R.canhear_range || R.receive_range(freq, list(T.z)) < 0)
			continue
		if (T in hear(R.canhear_range, RT))
			return TRUE
	return FALSE


/mob/observer/cyberspace
	/// канал -> приёмник
	var/list/taps = list()
	var/tap_heard = -1

/// Подогнать приёмники к магистралям под ногами.
/mob/observer/cyberspace/proc/sync_taps()
	var/list/want = list()
	if (!leaving && client && isturf(loc))
		for (var/datum/cyber_stream/S in web.stream_index[loc])
			want |= S.channel
	for (var/singleton/cyber_channel/C in taps.Copy())
		if (C in want)
			want -= C
			continue
		qdel(taps[C])
		taps -= C
	for (var/singleton/cyber_channel/C in want)
		taps[C] = new /obj/item/device/radio/cyber_tap(src, C.freq)
		console_print("CARRIER: [uppertext(C.name)] [format_frequency(C.freq)]. Listening while you stand on the line.", C.color)

/mob/observer/cyberspace/refresh_view(force = FALSE)
	. = ..()
	sync_taps()

/mob/observer/cyberspace/tick()
	. = ..()
	if (!leaving)
		sync_taps()

/mob/observer/cyberspace/Destroy()
	for (var/singleton/cyber_channel/C in taps)
		qdel(taps[C])
	taps.Cut()
	return ..()

/// Языки у аватара те же, что у тела: чужую речь он понимает не лучше.
/mob/observer/cyberspace/say_understands(mob/other, datum/language/speaking = null)
	if (body)
		return body.say_understands(other, speaking)
	return ..()

/mob/observer/cyberspace/Login()
	..()
	if (body)
		languages = body.languages?.Copy()
