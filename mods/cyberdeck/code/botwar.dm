// ---------------------------------------------------------------------------
// ВОЙНА БОТНЕТОВ И РЕЖИМЫ НАГРУЗКИ.
// Режим один на весь ботнет, переключается в botctl (раздел Load) или командой "botnet <режим>", CYBER_MODE_SWITCH
// машины простаивают. Мощность на сборку и расшифровку ботнет даёт только в первом:
//   compute    считает (payloads.dm, schematics.dm, cipher.dm);
//   mining     копит монету: CYBER_COIN_WORK TFLOPS x с за штуку. Тянет ток, шумит. Кошелёк пишут на флешку, банкомат
//              меняет его на наличные по курсу; курс проседает от каждого обмена. Выходят гроши, так и задумано;
//   failover   удар, который прошёл бы в деку хозяина, сжигает вместо неё одну машину;
//   raid       машины дерутся с чужими в CYBER_RAID_REACH тайлах: чем больше своих рядом, тем вернее. Горят обе стороны;
//   telemetry  машина докладывает хозяину о каждом чужом аватаре рядом.
//
// Чужого бота видно вблизи и после PING. Его бьёт любое оружие (struck), накрывает LOGIC BOMB, а SERIAL переписывает
// на себя. Сгоревший бот отдаёт хозяину жаром. Всё враждебное идёт через burn(): там и GOSTINETS.
//   FUSE      код: огонь бежит по чужому ботнету с машины на машину, пока соседняя ближе CYBER_FUSE_REACH.
//              Хозяин видит, какая следующая, и может её отпустить -- огонь встанет;
//   GOSTINETS  код: подарок в своей машине. Кто её сожжёт или перепишет -- остаётся без льда и с горячей декой;
//   PODNOZHKA  скрипт: встать за спиной у чужого раннера и не отходить. Не обернулся -- вылетел из Сети.
// ---------------------------------------------------------------------------
#define CYBER_MODE_SWITCH   (10 SECONDS)
#define CYBER_MODE_BEAT     (5 SECONDS)
#define CYBER_COIN_WORK     600             // десять консолей -- десять монет в минуту
#define CYBER_COIN_FLOOR    0.2
#define CYBER_COIN_SLIP     0.001           // настолько падает курс от одной монеты
#define CYBER_COIN_HEAL     0.01            // и настолько отрастает за минуту
#define CYBER_RAID_REACH    7
#define CYBER_WATCH_REACH   6
#define CYBER_WATCH_GAP     (30 SECONDS)
#define CYBER_BOT_WOUNDS    6
#define CYBER_BOT_RECOIL    6
#define CYBER_BOT_SENSE     4               // ближе этого чужой бот виден и без PING
#define CYBER_FUSE_REACH    8
#define CYBER_FUSE_TIME     25
#define CYBER_FUSE_HOPS     8
#define CYBER_GIFT_HEAT     70
#define CYBER_TRIP_TIME     25
#define CYBER_TRIP_STEP     3
#define CYBER_BOT_OWN       "#86dc7c"

// ---------------------------------------------------------------------------
// Бот как цель
// ---------------------------------------------------------------------------
/datum/cyber_bot
	var/wounds = 0
	/// внутри GOSTINETS
	var/singleton/cyber_script/gostinets/gift
	/// "\ref раннера" -> когда о нём докладывать снова
	var/list/reported

/datum/cyber_bot/proc/spot()
	return get_turf(target)

/datum/cyber_bot/proc/struck(amount, mob/observer/cyberspace/by, weapon)
	wounds += amount
	if (wounds >= CYBER_BOT_WOUNDS)
		burn(by, weapon)

/// Запись в журнале консоли: её читает следователь.
/datum/cyber_bot/proc/note(text)
	var/obj/machinery/computer/C = target
	if (istype(C))
		LAZYADD(C.cyber_proxy_log, "[stationtime2text()] - [text]")

/// Бота уничтожили. by -- чья рука, если она в Сети. recoil -- отдаёт ли жаром хозяину.
/datum/cyber_bot/proc/burn(mob/observer/cyberspace/by, how, recoil = TRUE)
	if (QDELETED(src))
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/D = deck
	var/obj/O = target
	var/turf/T = spot()
	var/singleton/cyber_script/gostinets/trap = gift
	gift = null
	note("background process killed: [how]")
	qdel(src)
	if (T)
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		cyber_malfunction_fx(cyber_anchor(O) || O, "#ff8a3a", TRUE)
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.z == T.z)
				R.cyber_ring(T, "#ff8a3a", 2, 6)
	if (!QDELETED(D))
		D.tell("NODE LOST: [T ? cyber_area_name(T) : "?"], [how].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
		if (recoil && D.session)
			D.add_heat(CYBER_BOT_RECOIL)
	if (trap)
		trap.opened(by, T, O)

/// Бот теперь работает на другую деку.
/datum/cyber_bot/proc/turn_over(obj/item/organ/internal/augment/active/cyberdeck/D, mob/observer/cyberspace/by)
	if (gift)
		burn(by, "foreign handshake")
		return FALSE
	var/obj/item/organ/internal/augment/active/cyberdeck/old = deck
	deck = D
	wounds = 0
	reported = null
	note("background process changed its controller")
	if (!QDELETED(old))
		old.tell("NODE TAKEN: [cyber_area_name(target)].", CYBER_COLOR_PURGE, 'sound/machines/buzz-two.ogg')
	return TRUE

/// Сказать хозяину деки, где бы он ни был.
/obj/item/organ/internal/augment/active/cyberdeck/proc/tell(text, col, noise_file)
	if (session && !session.leaving)
		session.console_print(text, col)
		if (noise_file)
			sound_to(session, sound(noise_file, volume = 25))
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	to_chat(H, "<span style='color: [col]; font-family: monospace;'>[text]</span>")
	if (noise_file)
		sound_to(H, sound(noise_file, volume = 20))

/// Росчерк между двумя точками, который никто из раннеров сам не рисовал.
/singleton/cyber_web/proc/line_fx(turf/A, turf/B, col)
	for (var/mob/observer/cyberspace/R in runners)
		if (!R.leaving && !QDELETED(R))
			R.shot_fx(A, B, col, 3)                // видят все, кто рядом, рисует любой
			return

/mob/observer/cyberspace
	var/list/shown_bots = list()

/mob/observer/cyberspace/proc/senses_bot(datum/cyber_bot/B)
	var/atom/A = QDELETED(B.target) ? null : cyber_anchor(B.target)
	if (!A || A.z != z)
		return FALSE
	return B.deck == deck || get_dist(src, A) <= CYBER_BOT_SENSE || web.reveal_end(B.target)

/// Чужие боты машины O.
/mob/observer/cyberspace/proc/foreign_bots(obj/O)
	. = list()
	for (var/datum/cyber_bot/B in web.botnet)
		if (B.target == O && B.deck != deck && !QDELETED(B))
			. += B

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_bots)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_bot/B in web.botnet)
		if (!senses_bot(B))
			continue
		var/atom/movable/A = cyber_anchor(B.target)
		if (!visible[get_turf(A)])
			continue
		keep[B] = TRUE
		var/fresh = !shown_bots[B]
		var/image/I = place(shown_bots, B, A, "sigil", CYBER_LAYER_NODE - 0.2, B.deck == deck ? CYBER_BOT_OWN : B.deck_color(), fresh ? 200 : null)
		if (fresh)
			I.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | PIXEL_SCALE
			I.transform = matrix(0.7, 0, 0, 0, 0.7, 0)
			animate(I, transform = turn(matrix(0.85, 0, 0, 0, 0.85, 0), 120), alpha = 110, time = 10, loop = -1)
			animate(transform = turn(matrix(0.7, 0, 0, 0, 0.7, 0), 240), alpha = 200, time = 10)
			animate(transform = matrix(0.7, 0, 0, 0, 0.7, 0), time = 10)
	prune(shown_bots, keep)

/// У каждого чужого ботнета свой цвет: видно, что хозяин один.
/datum/cyber_bot/proc/deck_color()
	var/static/list/cols = list("#ff8a3a", "#e6bc46", "#dc48a8", "#9484c8", "#ff6a5a", "#5aa0ff")
	return cols[hex2num(copytext(md5("\ref[deck]"), 1, 3)) % length(cols) + 1]


// ---------------------------------------------------------------------------
// Чем его бьют
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/shot_turf(datum/D)
	var/datum/cyber_bot/B = D
	return istype(B) ? (QDELETED(B) || QDELETED(B.target) ? null : B.spot()) : ..()

/mob/observer/cyberspace/shot_targets(reach)
	. = ..()
	for (var/datum/cyber_bot/B in web.botnet)
		if (B.deck != deck && senses_bot(B) && get_dist(src, B.spot()) <= reach)
			. += B

/mob/observer/cyberspace/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	var/datum/cyber_bot/B = D
	if (!istype(B))
		return ..()
	spark_fx(B.spot(), "#ff8a3a", 1.1)
	B.struck(amount * (deck ? deck.shot_mult() : 1), src, weapon)

/mob/observer/cyberspace/bomb_blast(turf/T)
	. = ..()
	if (QDELETED(src) || !web || !T)
		return
	for (var/datum/cyber_bot/B in web.botnet.Copy())
		var/turf/S = QDELETED(B) ? null : B.spot()
		if (S && S.z == T.z && get_dist(S, T) <= 2)
			B.burn(B.deck == deck ? null : src, "LOGIC BOMB")

// SERIAL по машине с чужим ботом: стена падает, а бот переходит к взломщику.
/singleton/cyber_script/hard_breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	if (!. || !isobj(target) || !length(user.foreign_bots(target)) || !user.deck || !user.deck.can_take(CYBER_BREACH_HARD_HEAT))
		return
	var/turf/T = get_turf(target)
	if (T && T.z == user.z && get_dist(user, T) <= CYBER_PROXY_RANGE)
		return null

/mob/observer/cyberspace/hard_breach(obj/O)
	. = ..()
	if (QDELETED(src) || leaving || !deck || QDELETED(O) || !web.is_breached(O))
		return
	for (var/datum/cyber_bot/B in foreign_bots(O))
		var/obj/item/organ/internal/augment/active/cyberdeck/old = B.deck
		var/whose = (old && old.session) ? old.session.runner_tag() : "somebody who is not here"
		if (!B.turn_over(deck, src))
			return
		cyber_ring(get_turf(O), CYBER_BOT_OWN, 3, 7)
		console_print("[web.nid_of(O)]: it worked for [whose]. Now it works for you.", CYBER_BOT_OWN)
		cyber_log("took over a bot on \the [O].", src, get_turf(O))


// ---------------------------------------------------------------------------
// Режимы
// ---------------------------------------------------------------------------
/proc/cyber_bot_modes()
	var/static/list/modes = list("compute" = "Compute", "mining" = "Mining", "failover" = "Failover", "raid" = "Raid", "telemetry" = "Telemetry")
	return modes

/obj/item/organ/internal/augment/active/cyberdeck
	var/bot_mode = "compute"
	var/mode_until = 0
	var/mode_beating = FALSE
	/// намайненное
	var/coins = 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/set_bot_mode(mode)
	if (!cyber_bot_modes()[mode] || mode == bot_mode || mode_until > world.time)
		return FALSE
	bot_mode = mode
	mode_until = world.time + CYBER_MODE_SWITCH
	for (var/datum/cyber_bot/B in bots())
		B.note("background process restarted[mode == "mining" ? ", processor load 100%" : ""]")
	if (!mode_beating && mode != "compute")
		mode_beating = TRUE
		addtimer(new Callback(src, PROC_REF(mode_beat)), CYBER_MODE_BEAT)
	return TRUE

/// Мощность машин, чем бы они ни были заняты.
/obj/item/organ/internal/augment/active/cyberdeck/proc/raw_power()
	. = 0
	for (var/datum/cyber_bot/B in bots())
		. += B.power()

/singleton/cyber_web/bot_power(obj/item/organ/internal/augment/active/cyberdeck/D)
	if (D.bot_mode != "compute" || D.mode_until > world.time)
		return 0
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/compile_denial(singleton/cyber_script/S)
	. = ..()
	if (. && istype(S) && !compiling && raw_power() > 0)
		return "The botnet is busy with something else."

/obj/item/organ/internal/augment/active/cyberdeck/proc/mode_beat()
	if (QDELETED(src))
		return
	if (bot_mode == "compute")
		mode_beating = FALSE
		return
	addtimer(new Callback(src, PROC_REF(mode_beat)), CYBER_MODE_BEAT)
	if (is_broken() || mode_until > world.time)
		return
	var/list/live = list()
	for (var/datum/cyber_bot/B in bots())
		if (B.power())
			live += B
	if (!length(live))
		return
	switch (bot_mode)
		if ("mining")
			beat_mining(live)
		if ("raid")
			beat_raid(live)
		if ("telemetry")
			beat_telemetry(live)


// --- mining
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_mining(list/live)
	for (var/datum/cyber_bot/B in live)
		coins += B.power() * (CYBER_MODE_BEAT / 10) / CYBER_COIN_WORK
		B.wear(CYBER_MODE_BEAT)
		var/obj/machinery/M = B.target
		if (istype(M))
			M.use_power_oneoff(2000)
	var/datum/cyber_bot/hot = pick(live)               // вентиляторы на пределе: слышно и видно
	if (prob(40))
		playsound(hot.spot(), 'sound/machines/dotprinter.ogg', 15, TRUE)
	if (prob(15))
		cyber_malfunction_fx(cyber_anchor(hot.target) || hot.target, "#e6bc46", FALSE)

/singleton/cyber_web
	/// талеров за монету: обычный курс смены, нынешний и когда его считали
	var/coin_base = 0
	var/coin_now = 0
	var/coin_seen = 0

/singleton/cyber_web/proc/coin_rate()
	if (!coin_base)
		coin_base = rand(50, 110) / 100
		coin_now = coin_base
	else
		coin_now = min(coin_base, coin_now + CYBER_COIN_HEAL * (world.time - coin_seen) / (1 MINUTE))
	coin_seen = world.time
	return coin_now

/datum/computer_file/data/cyber_wallet
	filename = "wallet"
	filetype = "WLT"
	size = 1
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/coins = 0

/datum/computer_file/data/cyber_wallet/clone(rename = 0)
	var/datum/computer_file/data/cyber_wallet/F = ..()
	F.coins = 0
	F.stored_data = "COPY PROTECTION: this wallet is empty."
	return F

/datum/computer_file/data/cyber_wallet/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_wallet/cyber_readout()
	return coins ? list("[filename].WLT", stored_data, "#e6bc46") : null

/obj/item/organ/internal/augment/active/cyberdeck/proc/write_wallet(obj/item/stock_parts/computer/hard_drive/portable/drive)
	if (!drive)
		return "No data crystal."
	if (coins < 0.01)
		return "The wallet is empty."
	var/datum/computer_file/data/cyber_wallet/F = new
	F.coins = coins
	F.stored_data = "[round(coins, 0.01)] coins. Bearer wallet: whoever holds it owns it."
	if (!cyber_write_file(drive, F))
		return "The crystal refuses the file: no space or write protection."
	coins = 0
	return null

/obj/item/stock_parts/computer/hard_drive/portable/resolve_attackby(atom/A, mob/living/user, click_params)
	var/obj/machinery/atm/M = A
	if (istype(M))
		for (var/datum/computer_file/data/cyber_wallet/F in stored_files)
			if (F.coins)
				cash_in(F, M, user)
				return TRUE
	return ..()

/obj/item/stock_parts/computer/hard_drive/portable/proc/cash_in(datum/computer_file/data/cyber_wallet/F, obj/machinery/atm/M, mob/living/user)
	if (!M.is_powered() || M.emagged)
		to_chat(user, SPAN_WARNING("\The [M] does not react."))
		return
	user.visible_message(SPAN_NOTICE("[user] holds \the [src] to \the [M]."), SPAN_NOTICE("You hold \the [src] to \the [M]."))
	if (!do_after(user, 3 SECONDS, M) || !in_hands_of(user) || QDELETED(F) || !(F in stored_files) || !M.is_powered())
		return
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/rate = web.coin_rate()
	var/sum = round(F.coins * rate)
	if (sum < 1)
		playsound(M, 'sound/machines/buzz-sigh.ogg', 25, TRUE)
		to_chat(user, SPAN_WARNING("\The [M] beeps: \"Exchange rate [round(rate, 0.01)]. The amount is below the minimum.\""))
		return
	var/sold = F.coins
	if (!remove_file(F))
		to_chat(user, SPAN_WARNING("\The [src] is write-protected."))
		return
	qdel(F)
	web.coin_now = max(CYBER_COIN_FLOOR, rate - sold * CYBER_COIN_SLIP)
	playsound(M, 'sound/items/polaroid1.ogg', 50, TRUE)
	spawn_money(sum, M.loc, user)
	// квитанция -- след: касса, время, сумма
	var/obj/item/paper/P = new (M.loc)
	P.SetName("exchange receipt")
	P.info = "<b>EXCHANGE RECEIPT</b><hr>[M.machine_id]<br>[stationtime2text()], [stationdate2text()]<br>Sold: [round(sold, 0.01)] coins<br>Rate: [round(rate, 0.01)]<br>Paid: [sum] [GLOB.using_map.local_currency_name]<hr>Origin of funds: not stated."
	M.add_fingerprint(user)
	cyber_log("cashed in [round(sold, 0.01)] mined coins for [sum].", user, get_turf(M))


// --- failover
/// Лёд ещё держит -- удар его. Дальше, вместо деки, горит машина.
/mob/observer/cyberspace/defense_burn(heat, damage, source, exposure = 0)
	if (leaving || QDELETED(src) || heat <= 0 || !deck || deck.bot_mode != "failover" || deck.mode_until > world.time)
		return ..()
	var/mob/living/carbon/human/H = body
	if (istype(H) && !H.body_ice_open())
		return ..()
	for (var/datum/cyber_bot/B in shuffle(deck.bots()))
		if (!B.power() || istype(B, /datum/cyber_bot/core))      // ядро собой не закрывает
			continue
		expose(exposure)
		lens_kick(1.2, 4)
		B.burn(null, "[source]", FALSE)
		return
	return ..()


// --- raid
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_raid(list/live)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_bot/mine in shuffle(live))
		var/turf/A = mine.spot()
		for (var/datum/cyber_bot/foe in web.botnet)
			if (QDELETED(foe) || QDELETED(foe.target) || QDELETED(foe.deck) || foe.deck == src)
				continue
			var/turf/B = foe.spot()
			if (!A || !B || A.z != B.z || get_dist(A, B) > CYBER_RAID_REACH)
				continue
			if (prob(50))                                  // одна схватка за раз
				raid_duel(mine, foe, A, B)
			return

/obj/item/organ/internal/augment/active/cyberdeck/proc/raid_duel(datum/cyber_bot/mine, datum/cyber_bot/foe, turf/A, turf/B)
	var/attack = raid_weight(B)
	var/hold = foe.deck.raid_weight(B) * (foe.deck.bot_mode == "raid" ? 1 : 0.5)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.line_fx(A, B, mine.deck_color())
	if (rand() * (attack + hold) < attack)
		var/trapped = foe.gift
		foe.burn(null, "raided")
		if (trapped)
			mine.burn(null, "raided")
	else
		mine.burn(null, "raid beaten off")

/// Сколько силы этой деки стоит вокруг тайла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/raid_weight(turf/T)
	. = 0
	for (var/datum/cyber_bot/B in bots())
		var/turf/S = B.spot()
		if (S && S.z == T.z && get_dist(S, T) <= CYBER_RAID_REACH)
			. += max(1, B.power())


// --- telemetry
/obj/item/organ/internal/augment/active/cyberdeck/proc/beat_telemetry(list/live)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.deck == src || R.leaving || R.web_suspended)
			continue
		for (var/datum/cyber_bot/B in live)
			var/turf/T = B.spot()
			var/key = "\ref[R]"
			if (!T || T.z != R.z || get_dist(T, R) > CYBER_WATCH_REACH || (B.reported && B.reported[key] > world.time))
				continue
			LAZYINITLIST(B.reported)
			B.reported[key] = world.time + CYBER_WATCH_GAP
			tell("[web.nid_of(B.target)], [cyber_area_name(T)]: [R.runner_tag()], [cyber_bearing(T, R)].", "#9ad0ff", 'sound/machines/quiet_beep.ogg')
			if (session && !session.leaving)
				session.cyber_ring(T, "#9ad0ff", 3, 8)
			break


// --- команда
/mob/observer/cyberspace/extra_command(cmd, list/args_list, raw)
	if (cmd != "botnet" || !deck || !length(args_list))
		return ..()
	var/word = lowertext(args_list[1])
	if (word == "cut")
		var/id = length(args_list) > 1 ? uppertext(args_list[2]) : null
		for (var/datum/cyber_bot/B in deck.bots())
			if (uppertext(web.nid_of(B.target)) == id)
				qdel(B)
				console_print("[id] released.", CYBER_BOT_OWN)
				return TRUE
		console_error("No such node.")
		return TRUE
	if (!cyber_bot_modes()[word])
		console_error("botnet: '[word]'?")
	else if (deck.set_bot_mode(word))
		console_print("BOTNET: [cyber_bot_modes()[word]].", CYBER_BOT_OWN)
	else
		console_error("The botnet is [deck.bot_mode == word ? "already on it" : "still restarting"].")
	return TRUE


// ---------------------------------------------------------------------------
// FUSE
// ---------------------------------------------------------------------------
/singleton/cyber_script/fuse
	name = "FUSE"
	desc = "One-shot code. Set it on a foreign bot: the fire walks from machine to machine for as long as the next one stands close enough. The owner sees which one is next."
	heat = 20
	cooldown = 20 SECONDS
	command = "fuse"
	usage = "fuse"
	hand = "hand_fitil"
	hand_color = "#ff9a3c"
	aim = "any"
	stock_max = 1
	build_work = 2500
	schematic_weight = 6
	schematic_power = 40
	source = {"on "fuse" or release(THEIR MACHINE):
  wait(2.5); burn(it); next = nearest(same owner, 8 tiles)
  while (next) goto wait; // eight times and out of cord
  owner hears the hiss. "botnet cut" NID -- and there is no next
// plant your own far from each other. i did not"}

/singleton/cyber_script/fuse/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	var/best = at ? 2 : CYBER_FUSE_REACH + 1
	for (var/datum/cyber_bot/B in user.web.botnet)
		if (B.deck == user.deck || !user.senses_bot(B) || get_dist(user, B.spot()) > CYBER_PROXY_RANGE)
			continue
		var/d = get_dist(at || user.loc, B.spot())
		if (d < best)
			best = d
			. = B

/singleton/cyber_script/fuse/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!prey(user))
		return "FUSE: nothing here burns."

/singleton/cyber_script/fuse/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = prey(user)
	return B ? list(B.spot()) : ..()

/singleton/cyber_script/fuse/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = prey(user)
	cyber_log("set a fuse to somebody's botnet.", user, B.spot())
	hiss(user, B, CYBER_FUSE_HOPS, user.loc)

/singleton/cyber_script/fuse/proc/hiss(mob/observer/cyberspace/user, datum/cyber_bot/B, left, turf/back)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/turf/T = B.spot()
	B.deck?.tell("FUSE: the fire goes to [web.nid_of(B.target)], [cyber_area_name(T)].", hand_color, 'sound/machines/triple_beep.ogg')
	if (back && back != T)
		web.line_fx(back, T, hand_color)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.client && !R.leaving && R.z == T.z && get_dist(R, T) <= 14)
			R.tile_warning(list(T), hand_color, CYBER_FUSE_TIME)
	addtimer(new Callback(src, PROC_REF(catch_fire), user, B, B.deck, left, T), CYBER_FUSE_TIME)

/singleton/cyber_script/fuse/proc/catch_fire(mob/observer/cyberspace/user, datum/cyber_bot/B, obj/item/organ/internal/augment/active/cyberdeck/D, left, turf/T)
	if (QDELETED(B) || B.deck != D)                  // отпустили или перехватили: дальше гореть нечему
		return
	var/mob/observer/cyberspace/hand = (QDELETED(user) || user.leaving) ? null : user
	B.burn(hand, name)
	if (--left <= 0 || QDELETED(D))
		return
	var/datum/cyber_bot/next
	var/best = CYBER_FUSE_REACH + 1
	for (var/datum/cyber_bot/N in D.bots())
		var/turf/S = N.spot()
		if (S && S.z == T.z && get_dist(S, T) < best)
			best = get_dist(S, T)
			next = N
	if (next)
		hiss(hand, next, left, T)


// ---------------------------------------------------------------------------
// GOSTINETS
// ---------------------------------------------------------------------------
/singleton/cyber_script/gostinets
	name = "GOSTINETS"
	desc = "One-shot code. Goes into a bot of yours and waits for whoever comes to kill it. It is not for the machine. It is for the hand."
	heat = 15
	cooldown = 5 SECONDS
	command = "gostinets"
	usage = "gostinets"
	hand = "hand_gostinets"
	hand_color = "#ff6a8a"
	aim = "any"
	stock_max = 2
	build_work = 2000
	schematic_weight = 5
	schematic_power = 35
	source = {"on "gostinets" or release(MY MACHINE):
  wrap(nicely); nobody can tell. me also, so remember where
  when (somebody burns it or takes it): ice(HAND) = 0; deck(HAND) gets the rest
// big guns have big hands. leave it where he likes to shoot"}

/singleton/cyber_script/gostinets/proc/box(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf || user.loc
	var/best = 3
	for (var/datum/cyber_bot/B in user.deck?.bots())
		var/turf/S = B.spot()
		if (!B.gift && S && S.z == user.z && get_dist(user, S) <= CYBER_PROXY_RANGE && get_dist(at, S) < best)
			best = get_dist(at, S)
			. = B

/singleton/cyber_script/gostinets/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (!box(user))
		return "GOSTINETS: there is nothing of yours to put it in."

/singleton/cyber_script/gostinets/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_bot/B = box(user)
	B.gift = src
	user.console_print("GOSTINETS: wrapped, [user.web.nid_of(B.target)].", hand_color)
	cyber_log("booby-trapped a bot.", user, B.spot())

/singleton/cyber_script/gostinets/proc/opened(mob/observer/cyberspace/by, turf/T, obj/O)
	if (!QDELETED(O))
		O.emp_act(EMP_ACT_LIGHT)
		cyber_sparks(O, 5)
		playsound(get_turf(O), 'sound/effects/bang.ogg', 40, TRUE)
	if (QDELETED(by) || by.leaving)
		return
	by.mine_blast_fx(by.loc)
	sound_to(by, sound('sound/effects/Explosion1.ogg', volume = 40))
	by.cyber_title(name, null, hand_color)
	var/mob/living/carbon/human/H = by.body
	if (istype(H) && !H.body_ice_open())                   // лёд не спасает: его просто больше нет
		H.hit_body_ice(999)
		by.ice_was_down = TRUE
	by.stun_to(world.time + 15)
	by.defense_burn(CYBER_GIFT_HEAT, 4, name, 0)


// ---------------------------------------------------------------------------
// PODNOZHKA
// ---------------------------------------------------------------------------
/singleton/cyber_script/podnozhka
	name = "PODNOZHKA"
	desc = "Stand right behind another runner and stay there for two and a half seconds. If they never turn around, they are not in the Web any more. Their deck and their ICE have no say in it."
	heat = 20
	cooldown = 25 SECONDS
	command = "podnozhka"
	usage = "podnozhka"
	hand = "hand_podnozhka"
	hand_color = "#b9a6ff"
	aim = "any"
	schematic_weight = 5
	schematic_power = 45
	source = {"on "podnozhka" or release(THEM):
  assert adjacent(THEM) && !sees(THEM, me)
  hold(2.5); pull(their cord)
  they turn: you are on the floor, not they
// he looks where he shoots. where he shoots, there you are not"}

/mob/observer/cyberspace
	var/mob/observer/cyberspace/tripping
	var/trip_left = 0

/// Не видит ли R того, кто стоит на тайле T: всё, что не перед ним и не сбоку.
/mob/observer/cyberspace/proc/turned_from(turf/T)
	var/way = get_dir(src, T)
	return way && (way == turn(dir, 180) || way == turn(dir, 135) || way == turn(dir, -135))

/singleton/cyber_script/podnozhka/proc/prey(mob/observer/cyberspace/user)
	var/turf/at = user.cast_turf
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.leaving && R.deck && istype(R.body) && R.z == user.z && get_dist(user, R) <= 1 && (!at || get_dist(at, R) <= 1) && R.turned_from(user.loc))
			return R

/singleton/cyber_script/podnozhka/can_use(mob/observer/cyberspace/user, atom/target, mode)
	if (user.tripping)
		return "PODNOZHKA: hold still."
	if (!prey(user))
		return "PODNOZHKA: nobody has their back to you here."

/singleton/cyber_script/podnozhka/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.loc)

/singleton/cyber_script/podnozhka/use(mob/observer/cyberspace/user, atom/target, mode)
	user.tripping = prey(user)
	user.trip_left = CYBER_TRIP_TIME
	user.console_print("PODNOZHKA: quiet now.", hand_color)
	user.trip_step(src)

/mob/observer/cyberspace/proc/trip_step(singleton/cyber_script/podnozhka/S)
	var/mob/observer/cyberspace/R = tripping
	if (QDELETED(src) || leaving || !R)
		return
	if (QDELETED(R) || R.leaving || web_suspended)
		tripping = null
		return
	if (world.time < stun_until || R.z != z || get_dist(src, R) > 1 || !R.turned_from(loc))
		tripping = null
		console_error("PODNOZHKA: seen.")
		R.console_error("Something reached for your cord.")
		R.cyber_ring(loc, S.hand_color, 2, 6)
		sound_to(R, sound('sound/machines/buzz-two.ogg', volume = 35))
		stun_to(world.time + 12)
		return
	trip_left -= CYBER_TRIP_STEP
	if (trip_left > 0)
		shot_fx(loc, R.loc, S.hand_color, 2, 0, 0.5)
		addtimer(new Callback(src, PROC_REF(trip_step), S), CYBER_TRIP_STEP)
		return
	tripping = null
	cyber_ring(R.loc, S.hand_color, 4, 8)
	ice_shards(R.loc, 12, 30, S.hand_color)
	sound_to(src, sound('sound/effects/snap.ogg', volume = 45))
	console_print("[R.runner_tag()] is out.", S.hand_color)
	cyber_log("pulled [key_name(R)] out of the Web from behind.", src, R.loc)
	R.jack_out(CYBER_EXIT_FORCED, "Somebody behind you takes your cord in both hands and pulls.")


#undef CYBER_MODE_SWITCH
#undef CYBER_MODE_BEAT
#undef CYBER_COIN_WORK
#undef CYBER_COIN_FLOOR
#undef CYBER_COIN_SLIP
#undef CYBER_COIN_HEAL
#undef CYBER_RAID_REACH
#undef CYBER_WATCH_REACH
#undef CYBER_WATCH_GAP
#undef CYBER_BOT_WOUNDS
#undef CYBER_BOT_RECOIL
#undef CYBER_BOT_SENSE
#undef CYBER_FUSE_REACH
#undef CYBER_FUSE_TIME
#undef CYBER_FUSE_HOPS
#undef CYBER_GIFT_HEAT
#undef CYBER_TRIP_TIME
#undef CYBER_TRIP_STEP
#undef CYBER_BOT_OWN
