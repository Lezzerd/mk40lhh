// ---------------------------------------------------------------------------
// СТРАННЫЕ СУЩНОСТИ. В отличие от зверья из anomaly.dm, людей не кусают и гнёзд не вьют. Инфотехник
// убирает их чем обычно. Экипаж может и сам, без Сети, но должен догадаться как: игра не подсказывает.
//
//   ECHO       повторяет через интеркомы то, что рядом с ними говорили, голосами тех, кто говорил.
//              Скажи ей рядом с интеркомом её же фразу -- с третьего раза она захлебнётся;
//   MAGPIE     крадёт свет: гасит лампу за лампой и носит всё в одну, лиловую, которая светит всё ярче.
//              Разбей или выкрути её -- сорока сдохнет, а свет вернётся;
//   METRONOME  тикает в APC, всё чаще. Дотикает -- отсек слепнет. Полминуты без рубильника или без
//              батареи часы не переживают.
// ---------------------------------------------------------------------------
#define CYBER_ECHO_MEMORY     14             // фраз
#define CYBER_ECHO_HEAR       8
#define CYBER_ECHO_HITS       3
#define CYBER_MAGPIE_HOARD    45             // ламп
#define CYBER_MAGPIE_COLOR    "#b060ff"
#define CYBER_CLOCK_TIME      (3 MINUTES)
#define CYBER_CLOCK_STARVE    (15 SECONDS)
#define CYBER_CLOCK_DARK      45             // тиков energy_fail

/datum/cyber_anomaly/oddity
	wild = FALSE                       // заготовка
	storms = FALSE
	broods = 0

/// Железо в людях им неинтересно.
/datum/cyber_anomaly/oddity/meat_score(mob/living/carbon/human/H)
	return 0


// ---------------------------------------------------------------------------
// ECHO
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/oddity/echo
	name = "ECHO"
	state = "ent_echo"
	color = "#9fd8ff"
	desc = "It only says what it has heard."
	cry = 'sound/hallucinations/over_here1.ogg'
	wild = TRUE
	hp = 21
	max_hp = 21
	strike_reach = 4
	keep_away = 2
	/// фраза, которую она произнесла последней
	var/said
	var/deaf_until = 0

/datum/cyber_anomaly/oddity/echo/wants(obj/O)
	var/obj/item/device/radio/intercom/I = O
	return istype(I) && I.on

/singleton/cyber_web
	/// что говорили у интеркомов: list(имя, слова)
	var/list/phrases = list()

/// Слова без пробелов, знаков и регистра.
/proc/cyber_bare_words(text)
	var/static/regex/junk = regex(@{"[\s.,!?;:'"()\-]+"}, "g")
	return replacetext(lowertext(html_decode("[text]")), junk, "")

/obj/item/device/radio/intercom/hear_talk(mob/M, msg, verb = "says", datum/language/speaking = null)
	. = ..()
	if (!on || !ishuman(M))
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.intercom_heard(src, M, msg)

/singleton/cyber_web/proc/intercom_heard(obj/item/device/radio/intercom/I, mob/living/carbon/human/M, msg)
	var/bare = cyber_bare_words(msg)
	if (length(bare) < 3)
		return
	for (var/datum/cyber_anomaly/oddity/echo/E in anomalies)
		if (E.dead || !E.said || E.spot.z != I.z || get_dist(E.spot, I) > CYBER_ECHO_HEAR || E.said != bare)
			continue
		E.answered(I)
		return                             // её же словами память не засоряем
	if (!M.client || length(msg) > 180)
		return
	var/voice = M.GetVoice()
	for (var/list/P in phrases)            // одну фразу слышат сразу несколько интеркомов
		if (P[1] == voice && P[2] == msg)
			return
	phrases += list(list(voice, msg))
	if (length(phrases) > CYBER_ECHO_MEMORY)
		phrases.Cut(1, 2)

/datum/cyber_anomaly/oddity/echo/fault()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/mouths = list()
	for (var/obj/item/device/radio/intercom/I in range(5, spot))
		if (I.on)
			mouths += I
	if (!length(mouths))
		return
	var/obj/item/device/radio/intercom/I = pick(mouths)
	if (!length(web.phrases))
		playsound(I, 'sound/misc/interference.ogg', 25, TRUE)
		return
	var/list/P = pick(web.phrases)
	said = cyber_bare_words(P[2])
	playsound(I, 'sound/effects/walkietalkie.ogg', 25, FALSE)
	I.audible_message(SPAN_CLASS("game say", "<span class='name'>[P[1]]</span> says, \"[P[2]]\""), hearing_distance = 6)

/// Ей ответили её же словами.
/datum/cyber_anomaly/oddity/echo/proc/answered(obj/item/device/radio/intercom/I)
	if (world.time < deaf_until)
		return
	deaf_until = world.time + 1 SECOND
	cyber_malfunction_fx(I, color)
	playsound(I, 'sound/hallucinations/wail.ogg', 45, TRUE)
	I.audible_message(SPAN_WARNING("\The [I] chokes on its own voice."), hearing_distance = 6)
	next_fault = max(next_fault, world.time + 4 SECONDS)
	hurt(ceil(max_hp / CYBER_ECHO_HITS))


// ---------------------------------------------------------------------------
// MAGPIE
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/oddity/magpie
	name = "MAGPIE"
	state = "ent_magpie"
	color = CYBER_MAGPIE_COLOR
	desc = "It likes everything that shines."
	cry = 'sound/effects/screech.ogg'
	wild = TRUE
	hp = 16
	max_hp = 16
	strike_reach = 3
	var/list/stolen = list()
	/// лампа, в которой лежит украденное
	var/obj/machinery/light/hoard
	var/obj/item/light/hoard_bulb
	var/list/hoard_was

/obj/machinery/light
	/// чья это добыча: пока сорока жива, лампа не горит
	var/datum/cyber_anomaly/oddity/magpie/cyber_thief
	var/datum/cyber_anomaly/oddity/magpie/cyber_hoard

/obj/machinery/light/seton(state)
	return ..(cyber_thief ? FALSE : state)

/obj/machinery/light/broken(skip_sound_and_sparks = FALSE)
	. = ..()
	cyber_hoard?.robbed()

/obj/machinery/light/remove_bulb()
	. = ..()
	cyber_hoard?.robbed()

/obj/machinery/light/Destroy()
	cyber_hoard?.robbed()
	if (cyber_thief)
		cyber_thief.stolen -= src
		cyber_thief = null
	return ..()

/datum/cyber_anomaly/oddity/magpie/wants(obj/O)
	var/obj/machinery/light/L = O
	return istype(L) && L.on && !L.cyber_thief && !L.cyber_hoard && L.get_status() == 0      // LIGHT_OK

/datum/cyber_anomaly/oddity/magpie/fault()
	var/list/shiny = list()
	for (var/obj/machinery/light/L in range(3, spot))
		if (wants(L))
			shiny += L
	if (length(shiny) && !hoard)
		nest_in(pick_n_take(shiny))
	for (var/i = 1 to 3)
		if (!length(shiny) || length(stolen) >= CYBER_MAGPIE_HOARD)
			break
		var/obj/machinery/light/L = pick_n_take(shiny)
		stolen += L
		L.cyber_thief = src
		L.seton(FALSE)
		playsound(L, 'sound/effects/sparks1.ogg', 15, TRUE)
	glow()
	prey = null                            // здесь уже темно: дальше
	next_hunt = 0

/datum/cyber_anomaly/oddity/magpie/proc/nest_in(obj/machinery/light/L)
	hoard = L
	hoard_bulb = L.lightbulb
	hoard_was = list(hoard_bulb.b_range, hoard_bulb.b_power, hoard_bulb.b_colour, hoard_bulb.color)
	L.cyber_hoard = src

/datum/cyber_anomaly/oddity/magpie/proc/glow()
	if (!hoard || QDELETED(hoard_bulb))
		return
	hoard_bulb.b_range = min(4 + round(length(stolen) / 4), 12)
	hoard_bulb.b_power = 1
	hoard_bulb.b_colour = CYBER_MAGPIE_COLOR
	hoard_bulb.color = CYBER_MAGPIE_COLOR
	hoard.update_icon(FALSE)

/// Лампу с добычей разбили, выкрутили или снесли.
/datum/cyber_anomaly/oddity/magpie/proc/robbed()
	hoard?.cyber_hoard = null
	hoard = null
	if (!dead)
		hurt(1000)

/datum/cyber_anomaly/oddity/magpie/Destroy()
	if (hoard_bulb && !QDELETED(hoard_bulb) && hoard_was)
		hoard_bulb.b_range = hoard_was[1]
		hoard_bulb.b_power = hoard_was[2]
		hoard_bulb.b_colour = hoard_was[3]
		hoard_bulb.color = hoard_was[4]
	hoard_bulb = null
	if (hoard)
		hoard.cyber_hoard = null
		hoard.update_icon(FALSE)
		hoard = null
	for (var/obj/machinery/light/L in stolen)
		L.cyber_thief = null
		L.seton(L.powered())
	stolen.Cut()
	return ..()


// ---------------------------------------------------------------------------
// METRONOME
// ---------------------------------------------------------------------------
/datum/cyber_anomaly/oddity/metronome
	name = "METRONOME"
	state = "ent_metronome"
	color = "#e8d9a0"
	desc = "It is counting."
	cry = 'sound/machines/quiet_double_beep.ogg'
	wild = TRUE
	hp = 26
	max_hp = 26
	strike_reach = 3
	var/obj/machinery/power/apc/clock
	var/left = CYBER_CLOCK_TIME
	/// с какого времени часам нечем идти
	var/stopped_at = 0

/datum/cyber_anomaly/oddity/metronome/settled()
	var/area/A = spot.loc
	clock = A.apc
	expire = INFINITY                      // срок у неё свой
	tock()

/datum/cyber_anomaly/oddity/metronome/Destroy()
	clock = null
	return ..()

// С места не сходит
/datum/cyber_anomaly/oddity/metronome/wander(singleton/cyber_web/web)
	return

/datum/cyber_anomaly/oddity/metronome/hunt()
	return

/datum/cyber_anomaly/oddity/metronome/sidle(singleton/cyber_web/web, dir_to)
	return FALSE

/datum/cyber_anomaly/oddity/metronome/proc/tock()
	if (QDELETED(src) || dead)
		return
	if (QDELETED(clock))
		hurt(1000)
		return
	var/gap = clamp(round(20 * left / CYBER_CLOCK_TIME), 3, 20)
	addtimer(new Callback(src, PROC_REF(tock)), gap)
	if (caged_until > world.time)
		return
	if (!clock.operating || !clock.operable() || !clock.get_cell())
		if (!stopped_at)
			stopped_at = world.time
		else if (world.time - stopped_at >= CYBER_CLOCK_STARVE)
			hurt(1000)
		return
	stopped_at = 0
	left -= gap
	playsound(clock, 'sound/machines/click.ogg', clamp(75 - round(left / 40), 25, 70), FALSE)
	if (left <= 0)
		midnight()

/datum/cyber_anomaly/oddity/metronome/fault()
	if (left < CYBER_CLOCK_TIME / 2)
		clock?.flicker_lighting(1)

/// Дотикала.
/datum/cyber_anomaly/oddity/metronome/proc/midnight()
	var/area/A = clock.area
	playsound(clock, 'sound/machines/BSD_explosion.ogg', 50, FALSE)
	cyber_malfunction_fx(clock, color)
	clock.energy_fail(CYBER_CLOCK_DARK)
	if (A)
		for (var/obj/machinery/light/L in A)
			if (prob(35))
				L.broken()
		for (var/obj/machinery/computer/C in A)
			cyber_malfunction_fx(C, color)
	vanish()

#undef CYBER_ECHO_MEMORY
#undef CYBER_ECHO_HEAR
#undef CYBER_ECHO_HITS
#undef CYBER_MAGPIE_HOARD
#undef CYBER_MAGPIE_COLOR
#undef CYBER_CLOCK_TIME
#undef CYBER_CLOCK_STARVE
#undef CYBER_CLOCK_DARK
