// ---------------------------------------------------------------------------
// ТЁМНАЯ СЕТЬ РУИН. Только там, где игроки не появляются: обжитые корабли и колонии живут в обычной Сети.
//
//  ВИД. Пол почти чёрный, вместо названий отсеков -- обрывки чужих объявлений и сырой памяти. Из темноты смотрят:
//    подойдёшь -- отвернутся.
//  СКРЫТЫЕ СЕРВИСЫ. Стоят на полу, подписаны только адресом. Что это, узнаёшь, открыв (щелчок вплотную).
//      РЫНОК     торгует за монеты (botwar.dm) и скупает файлы из кэша деки. Купить напрямую дешевле, но могут кинуть:
//                рынок закрывается и оставляет вместо себя бомбу. Через ESCROW -- в полтора раза дороже и честно, пока
//                в здешней крепости жив сам ESCROW (guardians.dm).
//      ТАЙНИК    один файл, общий для всех тайников всех руин. Положенное может забрать другой раннер -- или неизвестно кто.
//      УТЕЧКА    чужая запись в обмен на свою: паспортные данные и счёт с PIN. По одной на человека.
//      ЗАКАЗЫ    имя любого, кто уже бывал в Сети. Заплати -- и за ним придёт CONTRACT, где бы он ни вошёл.
//      УЗЕЛ      луковая цепочка: каждый узел бросает в следующий, назад дороги нет, но по кругу вернёшься.
//      ПОДСТАВА  выглядит любым из них. В настоящем адресе цифры только от 2 до 7; здесь затесалась чужая.
// ---------------------------------------------------------------------------
#define CYBER_SVC_GAP        6               // тайлов между сервисами
#define CYBER_SCAM_CHANCE    30
#define CYBER_PRICE_CODE     40
#define CYBER_PRICE_PASS     20
#define CYBER_PRICE_GEAR     120
#define CYBER_PRICE_HIT      30
#define CYBER_HIT_TIME       (3 MINUTES)
#define CYBER_MENU_MAX       8

/singleton/cyber_web
	/// файл, который сейчас лежит во всех тайниках
	var/datum/drop_item
	var/drop_stocked = FALSE
	/// weakref тела -> имя: кто бывал в Сети за раунд
	var/list/handles = list()
	/// weakref тела -> FALSE (ждёт жертву) или сам исполнитель
	var/list/contracts = list()
	/// weakref тел, чьи записи уже в утечке
	var/list/leaked = list()

/// Появляются ли на этих уровнях игроки.
/singleton/cyber_web/proc/site_inhabited(list/zs)
	for (var/datum/submap/S in SSmapping.submaps)
		if (S.associated_z && length(GetConnectedZlevels(S.associated_z) & zs))
			return TRUE
	return FALSE

/singleton/cyber_web/settle_site(list/zs)
	set waitfor = FALSE
	if (!site_inhabited(zs))
		..()

/singleton/cyber_web/proc/is_dark(turf/T)
	return T && wild_z["[T.z]"]


// ---------------------------------------------------------------------------
// Вид
// ---------------------------------------------------------------------------
/singleton/cyber_web/floor_tint(turf/T)
	. = ..()
	if (!. && is_dark(T) && !proxied_areas[T.loc])
		return (cyber_hash(T, 41) % 5) ? "#33243f" : "#43203a"

/singleton/cyber_decor/tag/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return !web.is_dark(T) && ..()

/singleton/cyber_decor/pillar/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return !web.is_dark(T) && ..()

/singleton/cyber_decor/dark
	color = "#8a6a90"
	alpha = 150
	/// гаснет, когда подходят
	var/shy = FALSE

/singleton/cyber_decor/dark/applies(turf/T, area/A)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return web.is_dark(T) && !web.defenses[T]

/singleton/cyber_decor/dark/eye
	state = "dark_eye"
	chance = 16
	salt = 43
	order = 7
	shy = TRUE

/singleton/cyber_decor/dark/man
	state = "dark_man"
	color = "#b0a8a0"
	chance = 5
	salt = 47
	order = 6
	alpha = 120
	shy = TRUE

/singleton/cyber_decor/dark/text
	state = ""
	color = "#7a5a72"
	chance = 1001                  // по сетке
	salt = 53
	order = 4

/singleton/cyber_decor/dark/text/applies(turf/T, area/A)
	return (T.x % 8) == 0 && (T.y % 5) == 0 && ..()

/singleton/cyber_decor/dark/text/make(turf/T, area/A)
	var/static/list/lines = list(
		"NO LOGS. NO NAMES. NO REFUNDS.",
		"vendor last seen: 1904 days ago",
		"mirror 3 of 9 - unreachable",
		"FULLZ / fresh / bulk discount",
		"is anyone still reading this",
		"PGP BLOCK TRUNCATED",
		"escrow only. do not ask.",
		"they know which node you came from",
		"looking for: a key that fits",
		"[CYBER_SCAM_CHANCE]% of reviews are written by the dead",
		"circuit broken, rebuilding",
		"thread locked by nobody",
		"do not open the last one",
		"selling my seat. not returning.")
	var/n = cyber_hash(T, 59)
	var/text = (n % 3) ? lines[1 + n % length(lines)] : uppertext(copytext(md5("[T.x]/[T.y]/[T.z]"), 1, 21))
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_TEXT
	I.layer = CYBER_LAYER_DECOR
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 192
	I.maptext_height = 16
	I.maptext_x = -64
	I.maptext_y = 10
	I.maptext = cyber_mt(text, color, 6)
	return I

/// Те, кто смотрит, гаснут в трёх тайлах.
/mob/observer/cyberspace/cyber_step(direction)
	var/turf/old = loc
	. = ..()
	if (loc == old || leaving || QDELETED(src) || !client || !web.is_dark(loc))
		return
	for (var/turf/T in range(3, src))
		var/singleton/cyber_decor/dark/D = decor_roll[T]
		if (!istype(D) || !D.shy)
			continue
		decor_roll[T] = FALSE
		var/image/I = shown_decor[T]
		if (!I)
			continue
		shown_decor -= T                     // дальше картинку гасим сами
		animate(I, alpha = 0, time = 3)
		addtimer(new Callback(src, PROC_REF(drop_fx_image), I), 4)


// ---------------------------------------------------------------------------
// Расстановка
// ---------------------------------------------------------------------------
/singleton/cyber_web/litter(list/floors, list/walls, list/doors)
	settle_services(floors)
	return ..()

/singleton/cyber_web/proc/settle_services(list/floors)
	var/list/free = list()
	for (var/turf/T in floors)
		if (!defenses[T] && !guards[T] && !fortress_turfs[T] && !(locate(/obj/machinery/power/apc) in range(3, T)))
			free += T
		CHECK_TICK
	var/list/wanted = list(/datum/cyber_defense/service/drop)
	for (var/path in list(/datum/cyber_defense/service/market, /datum/cyber_defense/service/leak, /datum/cyber_defense/service/board))
		if (prob(65))
			wanted += path
	var/big = length(free) >= 250
	for (var/i = 1 to (big ? 4 : 3))
		wanted += /datum/cyber_defense/service/relay
	for (var/i = 1 to (big ? 2 : 1))
		wanted += /datum/cyber_defense/service/seized
	place_services(wanted, free, CYBER_SVC_GAP)

/singleton/cyber_web/proc/place_services(list/wanted, list/free, gap)
	var/list/taken = list()
	var/list/ring = list()
	for (var/path in wanted)
		for (var/i = 1 to 60)
			if (!length(free))
				break
			var/turf/T = pick_n_take(free)
			var/crowded = FALSE
			for (var/turf/N in taken)
				if (N.z == T.z && get_dist(N, T) < gap)
					crowded = TRUE
					break
			if (crowded)
				continue
			var/datum/cyber_defense/service/S = add_defense(path, T)
			if (!S)
				continue
			taken += T
			var/datum/cyber_defense/service/relay/R = S
			if (istype(R))
				ring += R
				R.ring = ring
			break
		CHECK_TICK

/// Для админов: по одному сервису каждого вида вокруг точки и тёмный вид на весь уровень.
/singleton/cyber_web/proc/dark_corner(turf/T)
	var/list/free = list()
	for (var/turf/N in range(8, T))
		if (can_enter(N) && !cyber_is_void(N) && !defenses[N] && !guards[N])
			free += N
	if (!length(free))
		return FALSE
	wild_z["[T.z]"] = TRUE
	place_services(list(
		/datum/cyber_defense/service/drop,
		/datum/cyber_defense/service/market,
		/datum/cyber_defense/service/leak,
		/datum/cyber_defense/service/board,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/relay,
		/datum/cyber_defense/service/seized), free, 2)
	for (var/mob/observer/cyberspace/R in runners)
		R.refresh_view(TRUE)
	return TRUE


// ---------------------------------------------------------------------------
// Сервис
// ---------------------------------------------------------------------------
/datum/cyber_defense/service
	name = "hidden service"
	kind = "service"
	var/sprite = "svc_drop"
	var/tint = "#8a6a90"
	var/address

/datum/cyber_defense/service/New()
	..()
	address = make_address()

/// Настоящий адрес: буквы и цифры от 2 до 7.
/datum/cyber_defense/service/proc/make_address()
	. = ""
	for (var/i = 1 to 8)
		. += prob(25) ? "[rand(2, 7)]" : ascii2text(rand(97, 122))

/datum/cyber_defense/service/make_image(mob/observer/cyberspace/C)
	var/image/I = image(CYBER_ICON, spot, sprite)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_PAD + 0.5
	I.color = tint
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = PIXEL_SCALE
	var/image/N = new
	N.plane = CYBER_PLANE_TEXT
	N.layer = CYBER_LAYER_DECOR
	N.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	N.maptext_width = 128
	N.maptext_height = 16
	N.maptext_x = -48
	N.maptext_y = -12
	N.maptext = "<center>[cyber_mt("[address].onion", "#a89ab0", 6)]</center>"
	I.overlays += N
	return I

/datum/cyber_defense/service/proc/redraw()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		if (!R.shown_defenses[src])
			continue
		if (R.client)
			R.client.images -= R.shown_defenses[src]
		R.shown_defenses -= src
		R.refresh_view(TRUE)

/datum/cyber_defense/service/proc/near(mob/observer/cyberspace/C)
	return !QDELETED(src) && spot && !QDELETED(C) && !C.leaving && !C.web_suspended && C.client && C.deck && C.z == spot.z && get_dist(C, spot) <= 1

/datum/cyber_defense/service/touched(mob/observer/cyberspace/C)
	if (near(C))
		sound_to(C, sound('sound/machines/quiet_double_beep.ogg', volume = 25))
		open(C)
	return TRUE

/datum/cyber_defense/service/proc/open(mob/observer/cyberspace/C)
	return

/datum/cyber_defense/service/proc/say(mob/observer/cyberspace/C, text, col)
	C.console_print("[address]: [text]", col || "#a89ab0")

/datum/cyber_defense/service/proc/room(mob/observer/cyberspace/C)
	if (length(C.deck.loot) < C.deck.loot_max)
		return TRUE
	C.console_error("The deck cache is full. Write it to a drive first.")
	return FALSE

/datum/cyber_defense/service/proc/charge(mob/observer/cyberspace/C, price)
	if (C.deck.coins < price)
		C.console_error("[price] coins. The wallet holds [round(C.deck.coins, 0.01)].")
		return FALSE
	C.deck.coins -= price
	sound_to(C, sound('sound/machines/ping.ogg', volume = 30))
	return TRUE

/// Выбор файла из кэша: список в консоль, номера -- на лепестки.
/datum/cyber_defense/service/proc/ask_file(mob/observer/cyberspace/C, datum/callback/cb, priced = FALSE)
	if (!length(C.deck.loot))
		C.console_error("The deck cache is empty.")
		return
	var/list/options = list()
	for (var/i = 1 to min(CYBER_MENU_MAX, length(C.deck.loot)))
		var/datum/L = C.deck.loot[i]
		options["[i]"] = "petal_op"
		say(C, "[i]  [cyber_loot_name(L)][priced ? "  +[round(cyber_dark_price(L) / 2)]" : ""]")
	C.open_petals(spot, options, tint, cb, TRUE)

/proc/cyber_dark_price(datum/L)
	if (istype(L, /singleton/cyber_mil_file))
		return CYBER_PRICE_GEAR
	if (istype(L, /datum/cyber_cipher))
		return CYBER_PRICE_CODE
	return CYBER_PRICE_PASS

/singleton/cyber_web/proc/dark_cipher()
	var/list/pool = loose_code()
	if (!length(pool))
		return null
	var/singleton/cyber_script/S = pickweight(pool)
	taken_code |= S
	return new /datum/cyber_cipher (S)


// ---------------------------------------------------------------------------
// РЫНОК
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/market
	sprite = "svc_market"
	tint = "#c9a23c"
	var/title
	var/list/stock

/datum/cyber_defense/service/market/New()
	..()
	title = pick("LOW TIDE", "GREY HARBOR", "THIRD SHIFT", "EVERGREEN", "QUIET ROOM", "PAPER MOON")

/datum/cyber_defense/service/market/proc/fill_stock(singleton/cyber_web/web)
	stock = list()
	for (var/i = 1 to 2)
		var/datum/cyber_cipher/X = web.dark_cipher()
		if (X)
			stock += X
	var/list/crew = list()
	for (var/mob/living/carbon/human/H in GLOB.living_players)
		if ((H.z in GLOB.using_map.station_levels) && length(H.GetAccess()))
			crew += H
	if (length(crew))
		var/mob/living/carbon/human/H = pick(crew)
		var/list/access = H.GetAccess()
		var/datum/cyber_imprint/P = new
		P.access = access.Copy()
		P.owner = H.real_name
		stock += P
	var/list/gear = list()
	for (var/singleton/cyber_mil_file/M in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_mil_file))
		if (M.faction == "DARK" && M.build_path && !M.prize && !M.arms)
			gear[M] = M.weight
	if (length(gear))
		stock += pickweight(gear)

/// Жив ли здешний ESCROW.
/datum/cyber_defense/service/market/proc/escrow_alive(singleton/cyber_web/web)
	for (var/datum/cyber_fortress/military/den/D in web.dens)
		if (spot.z in D.zs)
			return !isnull(D.garrison[/datum/cyber_anomaly/guardian/escrow])
	return TRUE

/datum/cyber_defense/service/market/open(mob/observer/cyberspace/C)
	if (!stock)
		fill_stock(C.web)
	say(C, "[title]. Wallet: [round(C.deck.coins, 0.01)].", tint)
	var/list/options = list()
	for (var/i = 1 to min(CYBER_MENU_MAX - 1, length(stock)))
		options["[i]"] = "petal_op"
		say(C, "[i]  [cyber_loot_name(stock[i])]  [cyber_dark_price(stock[i])]")
	options["sell"] = "petal_op_bad"
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(picked), C), TRUE)

/datum/cyber_defense/service/market/proc/picked(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	if (what == "sell")
		ask_file(C, new Callback(src, PROC_REF(sell), C), TRUE)
		return
	var/index = text2num(what)
	if (!index || index > length(stock))
		return
	var/datum/L = stock[index]
	var/price = cyber_dark_price(L)
	var/list/options = list("direct [price]" = "petal_op")
	if (escrow_alive(C.web))
		options["escrow [round(price * 1.5)]"] = "petal_op"
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(buy), C, L), TRUE)

/datum/cyber_defense/service/market/proc/buy(mob/observer/cyberspace/C, datum/L, how)
	if (!near(C))
		return
	C.close_petals()
	if (!(L in stock))
		say(C, "sold.")
		return
	var/safe = copytext(how, 1, 7) == "escrow"
	if (safe && !escrow_alive(C.web))
		say(C, "ESCROW does not answer.")
		return
	var/price = cyber_dark_price(L)
	if (!room(C) || !charge(C, safe ? round(price * 1.5) : price))
		return
	if (!safe && prob(CYBER_SCAM_CHANCE))
		shut_down(C)
		return
	stock -= L
	C.deck.loot += L
	say(C, "[cyber_loot_name(L)]. Pleasure.", CYBER_COLOR_LINKED)
	C.data_stream_fx(spot, tint, 6)
	cyber_log("bought [cyber_loot_name(L)] on a dark market for [safe ? round(price * 1.5) : price] coins.", C.body, spot)

/// Деньги взяли и закрылись.
/datum/cyber_defense/service/market/proc/shut_down(mob/observer/cyberspace/C)
	var/singleton/cyber_web/web = C.web
	var/turf/T = spot
	C.cyber_title(title, "HAS CLOSED. THANK YOU FOR YOUR TRUST.", tint, 20)
	qdel(src)
	var/datum/cyber_defense/zip/Z = web.add_defense(/datum/cyber_defense/zip, T)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.z == T.z)
			R.refresh_view(TRUE)
	Z?.approached(C)

/datum/cyber_defense/service/market/proc/sell(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(C.deck.loot))
		return
	var/datum/L = C.deck.loot[index]
	C.deck.loot.Cut(index, index + 1)
	stock += L                               // теперь это купит кто-то другой
	var/sum = round(cyber_dark_price(L) / 2)
	C.deck.coins += sum
	sound_to(C, sound('sound/machines/ping.ogg', volume = 30))
	say(C, "+[sum].", CYBER_COLOR_LINKED)
	cyber_log("sold [cyber_loot_name(L)] on a dark market for [sum] coins.", C.body, spot)

/// У посредника оседают чужие деньги.
/datum/cyber_anomaly/guardian/escrow/hurt(amount, mob/observer/cyberspace/source)
	var/was = dead
	. = ..()
	if (was || !dead || !istype(source) || !source.deck)
		return
	var/sum = rand(25, 45)
	source.deck.coins += sum
	source.console_print("ESCROW: unclaimed deposits, [sum] coins.", color)


// ---------------------------------------------------------------------------
// ТАЙНИК
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/drop
	sprite = "svc_drop"
	tint = "#7f9a8c"

/datum/cyber_defense/service/drop/open(mob/observer/cyberspace/C)
	if (!C.web.drop_stocked)
		C.web.drop_stocked = TRUE
		if (!C.web.drop_item && prob(60))
			C.web.drop_item = C.web.dark_cipher()
	say(C, C.web.drop_item ? "[cyber_loot_name(C.web.drop_item)]." : "empty.", tint)
	C.open_petals(spot, C.web.drop_item ? list("take" = "petal_op") : list("leave" = "petal_op"), tint, new Callback(src, PROC_REF(picked), C), TRUE)

/datum/cyber_defense/service/drop/proc/picked(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	if (what == "leave")
		ask_file(C, new Callback(src, PROC_REF(leave), C))
		return
	C.close_petals()
	if (!C.web.drop_item)
		say(C, "empty.")
		return
	if (!room(C))
		return
	var/datum/L = C.web.drop_item
	C.web.drop_item = null
	C.deck.loot += L
	C.data_stream_fx(spot, tint, 6)
	sound_to(C, sound('sound/machines/twobeep.ogg', volume = 30))
	cyber_log("took [cyber_loot_name(L)] from a dead drop.", C.body, spot)

/datum/cyber_defense/service/drop/proc/leave(mob/observer/cyberspace/C, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(C.deck.loot))
		return
	if (C.web.drop_item)                     // кто-то успел раньше с другого конца
		say(C, "occupied.")
		return
	var/datum/L = C.deck.loot[index]
	C.deck.loot.Cut(index, index + 1)
	C.web.drop_item = L
	sound_to(C, sound('sound/machines/BoltsUp.ogg', volume = 25))
	cyber_log("left [cyber_loot_name(L)] in a dead drop.", C.body, spot)
	addtimer(new Callback(C.web, TYPE_PROC_REF(/singleton/cyber_web, drop_trade), L), rand(8, 15) MINUTES)

/// Тайником пользуются не только игроки: долго пролежавшее могут и подменить.
/singleton/cyber_web/proc/drop_trade(datum/L)
	if (drop_item != L || prob(50))
		return
	var/datum/cyber_cipher/X = dark_cipher()
	if (X)
		drop_item = X


// ---------------------------------------------------------------------------
// УТЕЧКА
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/leak
	sprite = "svc_leak"
	tint = "#6f8fa8"
	/// weakref тел, которые своё уже получили
	var/list/served = list()

/datum/cyber_defense/service/leak/open(mob/observer/cyberspace/C)
	if (!ishuman(C.body))
		say(C, "no record of you. Nothing to trade.")
		return
	if (weakref(C.body) in served)
		say(C, "we already have yours.")
		return
	say(C, "yours for somebody else's.", tint)
	C.open_petals(spot, list("trade" = "petal_op_bad"), tint, new Callback(src, PROC_REF(trade), C), TRUE)

/datum/cyber_defense/service/leak/proc/trade(mob/observer/cyberspace/C)
	if (!near(C) || !ishuman(C.body) || (weakref(C.body) in served))
		return
	C.close_petals()
	var/list/pool = list()
	for (var/mob/living/carbon/human/H in GLOB.human_mobs)
		if (H != C.body && H.mind?.initial_account)
			pool[H] = (weakref(H) in C.web.leaked) ? 4 : 1     // кто торговал собой, всплывает чаще
	served += weakref(C.body)
	C.web.leaked |= weakref(C.body)
	if (!length(pool))
		say(C, "nobody left to trade.")
		return
	var/mob/living/carbon/human/H = pickweight(pool)
	var/datum/money_account/A = H.mind.initial_account
	say(C, "NAME     [html_encode(H.real_name)]", "#c8d4dc")
	say(C, "AGE      [H.age]   [html_encode(H.mind.assigned_role || "UNKNOWN")]", "#c8d4dc")
	say(C, "ACCOUNT  [A.account_number]   PIN [A.remote_access_pin]", "#c8d4dc")
	C.data_stream_fx(spot, tint, 6)
	cyber_log("pulled the leaked record of [key_name(H)] (account and PIN) from the dark web.", C.body, spot)


// ---------------------------------------------------------------------------
// ЗАКАЗЫ
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/board
	sprite = "svc_board"
	tint = "#a83a32"

/datum/cyber_defense/service/board/open(mob/observer/cyberspace/C)
	var/list/names = list()
	var/list/options = list()
	for (var/weakref/W in C.web.handles)
		if (W.resolve() == C.body || !W.resolve())
			continue
		if (length(names) >= CYBER_MENU_MAX)
			break
		names += W
		var/n = length(names)
		say(C, "[n]  [html_encode(C.web.handles[W])]  [isnull(C.web.contracts[W]) ? CYBER_PRICE_HIT : "TAKEN"]")
		if (isnull(C.web.contracts[W]))
			options["[n]"] = "petal_op_bad"
	if (weakref(C.body) in C.web.contracts)
		say(C, "you are on this list.", tint)
	if (!length(options))
		say(C, "no open work.")
		return
	C.open_petals(spot, options, tint, new Callback(src, PROC_REF(order), C, names), TRUE)

/datum/cyber_defense/service/board/proc/order(mob/observer/cyberspace/C, list/names, what)
	if (!near(C))
		return
	C.close_petals()
	var/index = text2num(what)
	if (!index || index > length(names))
		return
	var/weakref/W = names[index]
	if (!isnull(C.web.contracts[W]) || !charge(C, CYBER_PRICE_HIT))
		return
	C.web.contracts[W] = FALSE
	say(C, "accepted. Nothing personal.", tint)
	cyber_log("put a contract on [C.web.handles[W]] in the dark web.", C.body, spot)

/singleton/cyber_web/anomaly_tick()
	. = ..()
	for (var/mob/observer/cyberspace/R in runners)
		if (ishuman(R.body))
			handles[weakref(R.body)] = R.body.real_name
	for (var/weakref/W in contracts.Copy())
		var/mob/target = W.resolve()
		if (!target)
			contracts -= W
			continue
		if (contracts[W] || !prob(5))
			continue
		for (var/mob/observer/cyberspace/R in runners)
			if (R.body == target)
				send_contract(R, W)
				break

/singleton/cyber_web/proc/send_contract(mob/observer/cyberspace/R, weakref/W)
	if (contracts[W])                        // уже идут
		return
	if (R.leaving || R.web_suspended || !R.deck || !R.client || length(R.loading_fx))
		return
	var/list/spots = list()
	for (var/turf/T in range(10, R))
		if (get_dist(T, R) >= 6 && can_enter(T) && anomaly_turf_ok(T) && !guards[T])
			spots += T
	if (!length(spots))
		return
	var/datum/cyber_anomaly/guardian/contract/hired/H = spawn_anomaly(/datum/cyber_anomaly/guardian/contract/hired, pick(spots), TRUE)
	if (!H)
		return
	H.mark = W
	H.until = world.time + CYBER_HIT_TIME
	contracts[W] = H
	H.provoke(R)

/// Наёмник: знает одного человека и уходит, когда тот ушёл или вышло время.
/datum/cyber_anomaly/guardian/contract/hired
	var/weakref/mark
	var/until = 0
	var/misses = 0

/datum/cyber_anomaly/guardian/contract/hired/choose(singleton/cyber_web/web)
	if (!mark)
		return ..()
	if (world.time < until)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.body == mark.resolve() && reachable(R))
				misses = 0
				if (grudge != R)
					provoke(R)
				return R
		if (++misses < 5)
			return null
	vanish()
	return null

/datum/cyber_anomaly/guardian/contract/hired/Destroy()
	if (mark)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		web.contracts -= mark
	mark = null
	return ..()


// ---------------------------------------------------------------------------
// УЗЕЛ
// ---------------------------------------------------------------------------
/datum/cyber_defense/service/relay
	sprite = "svc_relay"
	tint = "#8a4dff"
	/// вся цепочка места, общий список
	var/list/ring

/datum/cyber_defense/service/relay/Destroy()
	if (ring)
		ring -= src
	ring = null
	return ..()

/datum/cyber_defense/service/relay/open(mob/observer/cyberspace/C)
	var/n = length(ring)
	var/at = ring.Find(src)
	for (var/i = 1 to n - 1)
		var/datum/cyber_defense/service/relay/R = ring[(at + i - 1) % n + 1]
		if (!R.spot || !(R.spot.z in C.allowed_z) || !C.web.can_enter(R.spot))
			continue
		C.close_petals()
		C.forceMove(R.spot)
		C.lift_fx(FALSE)
		C.refresh_view(TRUE)
		C.expose(4)
		sound_to(C, cyber_tone('sound/effects/EMPulse.ogg', volume = 20, frequency = 1.4))
		R.say(C, "hop.", tint)
		return
	say(C, "circuit broken.")


// ---------------------------------------------------------------------------
// ПОДСТАВА
// ---------------------------------------------------------------------------
/// Охотникам нужен хозяин; крепости за ним нет (без area_type она не строится).
/datum/cyber_fortress/seizure
	name = "SEIZED SERVICE"
	color = "#3f7bd0"

/datum/cyber_defense/service/seized
	var/sprung = FALSE
	var/datum/cyber_fortress/seizure/warrant

/datum/cyber_defense/service/seized/Destroy()
	warrant = null
	return ..()

/datum/cyber_defense/service/seized/New()
	..()
	var/static/list/masks = list("svc_market" = "#c9a23c", "svc_drop" = "#7f9a8c", "svc_leak" = "#6f8fa8", "svc_board" = "#a83a32", "svc_relay" = "#8a4dff")
	sprite = pick(masks)
	tint = masks[sprite]

/datum/cyber_defense/service/seized/make_address()
	. = ..()
	var/at = rand(1, 8)
	return "[copytext(., 1, at)][pick("0", "1", "8", "9")][copytext(., at + 1)]"

/datum/cyber_defense/service/seized/open(mob/observer/cyberspace/C)
	if (sprung)
		say(C, "THIS HIDDEN SERVICE HAS BEEN SEIZED.")
		return
	sprung = TRUE
	sprite = "svc_seized"
	tint = "#3f7bd0"
	redraw()
	C.cyber_title("THIS HIDDEN SERVICE", "HAS BEEN SEIZED", tint, 24)
	C.command_flash()
	sound_to(C, sound('sound/effects/siren.ogg', volume = 25))
	C.expose(20)
	warrant = new
	warrant.core = spot
	var/list/gates = list()                  // приходят со стороны, а не из самого сервиса
	for (var/turf/T in range(8, C))
		if (get_dist(T, C) >= 6 && C.web.can_enter(T))
			gates += T
	for (var/i = 1 to 2)
		var/before = length(C.sentries)
		C.spawn_killer(warrant)
		if (length(C.sentries) <= before || !length(gates))
			continue
		var/datum/cyber_entity/sentry/K = C.sentries[length(C.sentries)]
		K.spot = pick(gates)
		K.body.loc = K.spot

#undef CYBER_SVC_GAP
#undef CYBER_SCAM_CHANCE
#undef CYBER_PRICE_CODE
#undef CYBER_PRICE_PASS
#undef CYBER_PRICE_GEAR
#undef CYBER_PRICE_HIT
#undef CYBER_HIT_TIME
#undef CYBER_MENU_MAX
