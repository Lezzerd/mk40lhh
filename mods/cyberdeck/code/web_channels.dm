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
// КЛЮЧИ КАНАЛОВ. Клик по магистрали вскрывает её и даёт деке временный ключ
// канала отдела (CYBER_KEY_TIME). В реальном мире ключ вводится через датаджек
// в интерком: интерком получает этот канал до истечения ключа. Ключ одноразовый.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	/// канал -> world.time истечения
	var/list/channel_keys = list()

/obj/item/organ/internal/augment/active/cyberdeck/proc/live_keys()
	. = list()
	for (var/singleton/cyber_channel/C in channel_keys)
		if (channel_keys[C] > world.time)
			.[C] = channel_keys[C]
		else
			channel_keys -= C

/mob/observer/cyberspace/proc/grab_channel_key(singleton/cyber_channel/C)
	if (!deck)
		return
	var/expire = deck.channel_keys[C]
	if (expire && expire > world.time)
		console_print("KEY [uppertext(C.name)] already held: [cyber_clock(expire - world.time)] left.", CYBER_COLOR_DEAD)
		return
	if (deck.heat + 10 > deck.max_heat)
		console_error("Deck is overheating: cannot crack another stream.")
		return
	deck.heat += 10
	deck.channel_keys[C] = world.time + CYBER_KEY_TIME
	console_print("KEY ACQUIRED: [uppertext(C.name)] channel, valid [CYBER_KEY_TIME / (1 MINUTE)] min.", C.color)
	console_print("Jack into an intercom in realspace to open the channel on it.", CYBER_COLOR_DEAD)
	command_flash()
	cyber_sparks_hud_flash()


/// Интерком, вскрытый ключом: какие частоты добавлены нами и до какого времени.
/obj/item/device/radio/intercom
	var/list/cyber_unlocked
	/// на чём интерком стоял до вскрытия: туда он вернётся, когда ключ истечёт
	var/cyber_home_freq

/obj/item/device/radio/intercom/proc/cyber_unlock(singleton/cyber_channel/C, expire)
	var/key = num2text(C.freq)
	LAZYINITLIST(cyber_unlocked)
	if (!internal_channels)
		internal_channels = list()
	if (!(key in internal_channels))
		internal_channels[key] = list()
		cyber_unlocked[key] = expire
	else if (cyber_unlocked[key])   // уже открыт нами -- продлеваем
		cyber_unlocked[key] = max(cyber_unlocked[key], expire)
	else
		return FALSE   // канал и так был на интеркоме
	if (isnull(cyber_home_freq))
		cyber_home_freq = frequency
	addtimer(new Callback(src, PROC_REF(cyber_relock), key), expire - world.time + 1)
	return TRUE

/obj/item/device/radio/intercom/proc/cyber_relock(key)
	if (!cyber_unlocked || isnull(cyber_unlocked[key]) || cyber_unlocked[key] > world.time)
		return
	cyber_unlocked -= key
	internal_channels -= key
	if (num2text(frequency) == key)
		set_frequency(cyber_home_freq || PUB_FREQ)
	if (!length(cyber_unlocked))
		cyber_home_freq = null

/// Переключить интерком на канал: приём включён, эфир слышен сразу.
/obj/item/device/radio/intercom/proc/cyber_tune(singleton/cyber_channel/C)
	set_frequency(C.freq)
	listening = TRUE
	SSnano.update_uis(src)


/// Датаджек в интерком: выбрать ключ и открыть канал.
/obj/item/cyber_datajack/proc/use_on_intercom(obj/item/device/radio/intercom/I, mob/user)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || loc != H)
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.get_cyberdeck()
	if (!D)
		to_chat(H, SPAN_WARNING("The jack finds no working cyberdeck to handshake with."))
		return
	var/list/keys = D.live_keys()
	if (!length(keys))
		to_chat(H, SPAN_WARNING("Your deck holds no channel keys. Crack a traffic line in the Web first."))
		return
	var/list/choices = list()
	var/list/by_name = list()
	for (var/singleton/cyber_channel/C in keys)
		var/image/key_image = image(CYBER_ICON, "crystal")
		key_image.color = C.color
		choices[C.name] = key_image
		by_name[C.name] = C
	var/pick = length(choices) == 1 ? choices[1] : show_radial_menu(H, I, choices, require_near = TRUE, tooltips = TRUE)
	if (!pick || QDELETED(I) || !H.Adjacent(I))
		return
	var/singleton/cyber_channel/C = by_name[pick]
	H.visible_message(
		SPAN_NOTICE("[H] plugs a datajack into \the [I]."),
		SPAN_NOTICE("You plug the datajack into \the [I] and load the [C.name] key..."))
	if (!do_after(H, 2 SECONDS, I))
		return
	var/expire = D.channel_keys[C]
	if (!expire || expire <= world.time)
		to_chat(H, SPAN_WARNING("The key has expired."))
		return
	if (!I.cyber_unlock(C, expire))
		I.cyber_tune(C)
		to_chat(H, SPAN_NOTICE("\The [I] already carries the [C.name] channel: tuned to it. The key stays in the deck."))
		return
	I.cyber_tune(C)
	D.channel_keys -= C
	playsound(I, 'sound/machines/twobeep.ogg', 40, TRUE)
	to_chat(H, SPAN_NOTICE("<b>[C.name] channel unlocked</b> on \the [I] for [round((expire - world.time) / (1 MINUTE), 0.1)] min. The intercom is tuned to it."))
