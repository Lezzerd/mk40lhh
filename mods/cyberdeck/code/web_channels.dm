// ---------------------------------------------------------------------------
// КАНАЛЫ ОТДЕЛОВ. Каждому отделу -- цвет и полоса на линиях трафика.
// Клик по линии подключает "тап": раннер временно слушает радиоканал отдела.
// area_prefixes сопоставляются с началом текстового пути области ("/area/security...")
// без жёсткой привязки к типам -- поправьте под карту, не трогая код.
// ---------------------------------------------------------------------------
/singleton/cyber_channel
	var/name = "channel"
	var/freq = PUB_FREQ
	var/color = "#ffffff"
	var/list/area_prefixes = list()

/singleton/cyber_channel/command
	name = "Command"
	freq = COMM_FREQ
	color = "#3d7bff"
	area_prefixes = list("/area/command", "/area/bridge", "/area/crew_quarters/heads")

/singleton/cyber_channel/security
	name = "Security"
	freq = SEC_FREQ
	color = "#ff3b3b"
	area_prefixes = list("/area/security")

/singleton/cyber_channel/medical
	name = "Medical"
	freq = MED_FREQ
	color = "#19e6d2"
	area_prefixes = list("/area/medical")

/singleton/cyber_channel/engineering
	name = "Engineering"
	freq = ENG_FREQ
	color = "#ff9a1f"
	area_prefixes = list("/area/engineering")

/singleton/cyber_channel/science
	name = "Science"
	freq = SCI_FREQ
	color = "#c24dff"
	area_prefixes = list("/area/rnd", "/area/science", "/area/research")

/singleton/cyber_channel/supply
	name = "Supply"
	freq = SUP_FREQ
	color = "#c9964f"
	area_prefixes = list("/area/supply", "/area/cargo", "/area/quartermaster")

/singleton/cyber_channel/service
	name = "Service"
	freq = SRV_FREQ
	color = "#8fe02d"
	area_prefixes = list("/area/crew_quarters", "/area/hydroponics", "/area/chapel", "/area/janitor", "/area/service")

/singleton/cyber_channel/exploration
	name = "Exploration"
	freq = EXP_FREQ
	color = "#e1e84a"
	area_prefixes = list("/area/exploration", "/area/hangar")


/// Смещение полосы канала в пикселях (одинаково по обеим осям: линии идут параллельно).
/singleton/cyber_channel/proc/lane_offset(index, total)
	return round((index - (total + 1) / 2) * 3)


// ---------------------------------------------------------------------------
// ТАП: скрытый всегда-включённый приёмник на частоте канала, лежащий в аватаре.
// Сообщения канала приходят раннеру обычным радио-текстом.
// ---------------------------------------------------------------------------
/obj/item/device/radio/infinite/cyber_tap
	name = "datastream tap"
	canhear_range = 0
	broadcasting = FALSE
	listening = TRUE

/obj/item/device/radio/infinite/cyber_tap/Initialize(mapload, tap_freq)
	if (tap_freq)
		frequency = tap_freq
	. = ..()
	// чтобы приёмник в мире не шумел "радио-помехами"
	last_radio_sound = 1e9


// Прослушка канала из аватара
/mob/observer/cyberspace/proc/tap_channel(singleton/cyber_channel/C)
	if (!deck)
		return
	var/list/entry = taps[C]
	if (entry)
		entry["expire"] = world.time + CYBER_TAP_TIME
		to_chat(src, SPAN_NOTICE("Tap on [C.name] extended."))
		return
	if (deck.heat + 10 > deck.max_heat)
		to_chat(src, SPAN_WARNING("Deck is overheating: cannot open another stream."))
		return
	deck.heat += 10
	var/obj/item/device/radio/infinite/cyber_tap/R = new (src, C.freq)
	taps[C] = list("radio" = R, "expire" = world.time + CYBER_TAP_TIME)
	to_chat(src, SPAN_NOTICE("<b>Tap established:</b> listening to the [C.name] channel for [CYBER_TAP_TIME / 10] seconds."))
	cyber_sparks_hud_flash()


/mob/observer/cyberspace/proc/expire_taps(force = FALSE)
	for (var/singleton/cyber_channel/C in taps.Copy())
		var/list/entry = taps[C]
		if (force || entry["expire"] < world.time)
			qdel(entry["radio"])
			taps -= C
			if (!force)
				to_chat(src, SPAN_WARNING("Tap on [C.name] has dropped."))
