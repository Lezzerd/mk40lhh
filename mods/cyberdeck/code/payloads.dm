// ---------------------------------------------------------------------------
// КОД -- расходники деки. Скрипт -- инструмент: стоит в гнезде и работает сколько угодно. Код --
// одноразовая копия программы: запустил -- сгорела. Копии лежат в отдельной памяти деки (deck.code),
// гнёзд не занимают, на орбите стоят после скриптов, под именем виден остаток.
//
// У кода задан stock_max -- сколько копий держит дека, и build_work -- сколько труда (TFLOPS x с)
// стоит новая. Копии собирает ботнет: программа "botctl" (botnet_ctl.dm). Сборка идёт и после
// отключения кабеля, но встаёт, пока дека компилирует схематику.
//   PROXY, HARD BREACH -- взлом;
//   LOGIC BOMB -- взрыв на тайле.
// Новый код: подтип /singleton/cyber_script с stock_max > 0. Стартовый запас -- default_code деки.
// ---------------------------------------------------------------------------
#define CYBER_BREW_STEP       (3 SECONDS)
#define CYBER_BREW_QUEUE      8
#define CYBER_BOMB_RADIUS     2
#define CYBER_BOMB_DAMAGE     12
#define CYBER_BOMB_FUSE       8

/singleton/cyber_script
	/// 0 -- скрипт; больше -- код: столько копий помещается в деку
	var/stock_max = 0
	/// труд на одну копию, TFLOPS x секунды
	var/build_work = 600

/obj/item/organ/internal/augment/active/cyberdeck
	/// /singleton/cyber_script -> сколько копий осталось
	var/list/code
	var/list/default_code = list(/singleton/cyber_script/proxy = 3, /singleton/cyber_script/hard_breach = 1, /singleton/cyber_script/logic_bomb = 2)
	/// сколько TFLOPS дека считает сама, без ботнета
	var/own_power = 2
	/// очередь сборки кода и труд, вложенный в первую копию
	var/list/brew_queue = list()
	var/brew_done = 0
	var/brewing = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/sysop
	default_code = list()
	own_power = 25
/obj/item/organ/internal/augment/active/cyberdeck/admin
	own_power = 100000

/obj/item/organ/internal/augment/active/cyberdeck/Initialize()
	. = ..()
	code = list()
	for (var/path in default_code)
		code[GET_SINGLETON(path)] = default_code[path]

/obj/item/organ/internal/augment/active/cyberdeck/admin/Initialize()
	. = ..()
	for (var/singleton/cyber_script/S in cyber_code_list(TRUE))
		code[S] = S.stock_max

/// Весь код мода, в порядке реестра. with_ai -- вместе с кодом ИИ, который людям не собрать.
/proc/cyber_code_list(with_ai = FALSE)
	. = list()
	for (var/singleton/cyber_script/S in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_script))
		if (S.stock_max && S.command && (with_ai || !S.ai_only))   // без команды -- заготовка вроде /protocol
			. += S

/// Всё, что дека может запустить сейчас: скрипты в гнёздах, затем код, который ещё есть.
/obj/item/organ/internal/augment/active/cyberdeck/proc/loaded()
	. = list()
	for (var/singleton/cyber_script/S in scripts)
		. += S
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()      // infotech.dm
	for (var/singleton/cyber_script/S in C?.scripts)
		if (!has_version(S))
			. += S
	for (var/singleton/cyber_script/S in code)
		if (code[S] > 0)
			. += S
	for (var/singleton/cyber_script/S in C?.code)
		if (C.code[S] > 0)
			. |= S

/// Сначала свои копии, потом из памяти кресла.
/obj/item/organ/internal/augment/active/cyberdeck/proc/spend_code(singleton/cyber_script/S)
	if (code[S] > 0)
		code[S]--
		return
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck()
	if (C?.code[S] > 0)
		C.code[S]--

/obj/item/organ/internal/augment/active/cyberdeck/admin/spend_code(singleton/cyber_script/S)
	return

/obj/item/organ/internal/augment/active/cyberdeck
	/// код не кончается: ни счёта копий, ни сборки
	var/endless = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/admin
	endless = TRUE

/obj/item/organ/internal/augment/active/cyberdeck/proc/add_code(singleton/cyber_script/S, count = 1)
	code[S] = min(S.stock_max, (code[S] || 0) + count)

/// Файл с кодом -- это копии, а не скрипт в гнездо.
/obj/item/organ/internal/augment/active/cyberdeck/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S || !S.stock_max)
		return ..()
	if (code[S] >= S.stock_max)
		return "There is no room for more copies of [S.name]."
	if (!drive.remove_file(F))
		return "The crystal is write-protected: the script cannot be moved."
	qdel(F)
	add_code(S, S.stock_max)
	known_code |= S                          // brands.dm
	return null

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = deck
	. = ..()
	if (. && D && S.stock_max)
		D.spend_code(S)
		if (!leaving && !D.copies(S))
			console_print("[S.name]: last copy spent.", CYBER_COLOR_DEAD)


// ---------------------------------------------------------------------------
// Сборка ботнетом
// ---------------------------------------------------------------------------
/// Без ботнета. Сидящему в кресле считает и оно.
/obj/item/organ/internal/augment/active/cyberdeck/proc/base_power()
	var/obj/item/organ/internal/augment/active/cyberdeck/C = chair_deck(FALSE)
	return own_power + (C ? C.own_power : 0)

/obj/item/organ/internal/augment/active/cyberdeck/proc/total_power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return base_power() + web.bot_power(src)

/// Чем собирают код: пока ботнет занят схематикой, дека справляется одна.
/obj/item/organ/internal/augment/active/cyberdeck/proc/brew_power()
	return compiling ? base_power() : total_power()

/// Текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/queue_code(singleton/cyber_script/S)
	if (!istype(S) || !S.stock_max)
		return "Unknown code."
	if (!(S in buildable()))
		return "The deck has no source for [S.name]."
	if (length(brew_queue) >= CYBER_BREW_QUEUE)
		return "The build queue is full."
	var/coming = 0
	for (var/singleton/cyber_script/Q in brew_queue)
		if (Q == S)
			coming++
	if (code[S] + coming >= S.stock_max)
		return "The deck has no room for another copy of [S.name]."
	brew_queue += S
	if (!brewing)
		brewing = TRUE
		addtimer(new Callback(src, PROC_REF(brew_step)), CYBER_BREW_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/unqueue_code(index)
	if (index < 1 || index > length(brew_queue))
		return
	if (index == 1)
		brew_done = 0
	brew_queue.Cut(index, index + 1)

/obj/item/organ/internal/augment/active/cyberdeck/proc/brew_step()
	if (QDELETED(src))
		return
	if (!length(brew_queue))
		brewing = FALSE
		brew_done = 0
		return
	addtimer(new Callback(src, PROC_REF(brew_step)), CYBER_BREW_STEP)
	if (decoding || is_broken())                   // вся мощность ушла на расшифровку
		return
	brew_done += brew_power() * CYBER_BREW_STEP / 10
	if (!compiling)
		wear_bots(CYBER_BREW_STEP)                 // schematics.dm
	var/list/bots = compiling ? null : bots()
	if (length(bots) && prob(35))      // занятую машину видно
		var/datum/cyber_bot/busy = pick(bots)
		cyber_malfunction_fx(cyber_anchor(busy.target) || busy.target, CYBER_COLOR_NODE, FALSE)
	var/mob/living/carbon/human/H = wearer()
	while (length(brew_queue))
		var/singleton/cyber_script/S = brew_queue[1]
		if (brew_done < S.build_work)
			return
		brew_done -= S.build_work
		brew_queue.Cut(1, 2)
		add_code(S)
		if (H)
			to_chat(H, "<span style='color: [S.hand_color]; font-family: monospace;'><b>[S.name]</b> rebuilt: [code[S]]/[S.stock_max]</span>")
			sound_to(H, sound('sound/machines/twobeep.ogg', volume = 20))
	brew_done = 0


// ---------------------------------------------------------------------------
// PROXY и HARD BREACH
// ---------------------------------------------------------------------------
/singleton/cyber_script/proxy
	stock_max = 4
	build_work = 500

/singleton/cyber_script/hard_breach
	name = "SERIAL"
	desc = "One-shot code. Smashes a firewall at once instead of picking it. Loud, and it runs hot. Takes three layers off the ICE of an implanted body."
	heat = 10
	cooldown = 4 SECONDS
	command = "breach"
	usage = "serial &lt;NID&gt;"
	hand = "hand_hammer"
	hand_color = "#ffb0a0"
	aim = "device"
	stock_max = 3
	build_work = 700
	source = {"on "serial" NID or release(DEVICE):
  shout it. everybody hears
  meat with ICE on it: three layers
// one serial, one door. they ban it the same second"}

/singleton/cyber_script/hard_breach/accepts(list/args_list)
	return length(args_list) && lowertext(args_list[1]) == "hard"

/singleton/cyber_script/hard_breach/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 2)
	if (O)
		user.run_script(src, O, "hard")

/singleton/cyber_script/hard_breach/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.cast_on_device(src, T, "hard", charged)

/singleton/cyber_script/hard_breach/targets_at(mob/observer/cyberspace/user, turf/T)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	return B.targets_at(user, T)

/singleton/cyber_script/hard_breach/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	return B.can_use(user, target, "hard")

/singleton/cyber_script/hard_breach/use(mob/observer/cyberspace/user, atom/target, mode)
	var/singleton/cyber_script/breach/B = GET_SINGLETON(/singleton/cyber_script/breach)
	B.use(user, target, "hard")


// ---------------------------------------------------------------------------
// LOGIC BOMB
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb
	schematic_weight = 8
	schematic_power = 30
	name = "LOGIC BOMB"
	desc = "One-shot code. Lands where you throw it and goes off a moment later: entities, nests, hunters, mines and plain ICE within two tiles. It does not care whose code you are."
	heat = 12
	cooldown = 5 SECONDS
	command = "bomb"
	usage = "bomb"
	hand = "hand_bomb"
	hand_color = "#ff5a4a"
	aim = "any"
	stock_max = 2
	build_work = 900
	source = {"on "bomb" or release(ANYWHERE):
  wait(0.8); unpack(unpack(unpack(x))) within 2 tiles
  plain walls crack for 30s
// 4 kb packed. everybody is equal, author also"}

/singleton/cyber_script/logic_bomb/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf
	if (T && get_dist(user, T) > 9)
		return "Too far to throw."

/singleton/cyber_script/logic_bomb/use(mob/observer/cyberspace/user, atom/target, mode)
	arm(user, user.cast_turf || user.shot_turf(user.shot_target(7)) || user.loc)

/singleton/cyber_script/logic_bomb/proc/blast(mob/observer/cyberspace/user, turf/T)
	user.bomb_blast(T)

/// Положить на тайл: через мгновение рванёт.
/singleton/cyber_script/logic_bomb/proc/arm(mob/observer/cyberspace/user, turf/T)
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		var/image/I = image(CYBER_GLYPH_ICON, T, "bomb_on")
		I.color = cyber_glyph_tint(src)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += I
		animate(I, transform = matrix(1.6, 0, 0, 0, 1.6, 0), time = CYBER_BOMB_FUSE, easing = QUAD_EASING | EASE_IN)
		addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), CYBER_BOMB_FUSE)
		sound_to(R, sound('sound/machines/triple_beep.ogg', volume = 25))
	addtimer(new Callback(src, PROC_REF(go_off), user, T), CYBER_BOMB_FUSE)

/singleton/cyber_script/logic_bomb/proc/go_off(mob/observer/cyberspace/user, turf/T)
	if (!QDELETED(user) && user.web)
		blast(user, T)

/mob/observer/cyberspace/proc/bomb_blast(turf/T)
	if (QDELETED(src) || !web || !T)
		return
	for (var/mob/observer/cyberspace/R in web.runners)
		R.mine_blast_fx(T)
		if (R.z == T.z && get_dist(R, T) <= 12)
			sound_to(R, sound('sound/effects/Explosion2.ogg', volume = 35))
	glitch_fx(T, "bomb")
	for (var/datum/cyber_anomaly/A in web.anomalies.Copy())
		if (A.spot && A.spot.z == T.z && get_dist(A.spot, T) <= CYBER_BOMB_RADIUS)
			A.hurt(CYBER_BOMB_DAMAGE, src)
	for (var/datum/cyber_nest/N in web.nests.Copy())
		var/turf/NT = get_turf(N.host)
		if (NT && NT.z == T.z && get_dist(NT, T) <= CYBER_BOMB_RADIUS)
			N.cure(src)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		for (var/datum/cyber_entity/sentry/S in R.sentries.Copy())
			if (!S.finished && !S.turned_until && S.spot && S.spot.z == T.z && get_dist(S.spot, T) <= CYBER_BOMB_RADIUS)
				S.cut_down()
	for (var/turf/N in range(CYBER_BOMB_RADIUS, T))
		var/datum/cyber_defense/mine/M = web.defense_at(N)
		if (istype(M))
			qdel(M)
		if (web.ice_level(N) == 1)
			web.melt_ice(N, 30 SECONDS)
	for (var/mob/observer/cyberspace/R in web.runners.Copy())
		if (!R.leaving && !R.web_suspended && R.z == T.z && get_dist(R, T) <= CYBER_BOMB_RADIUS)
			R.stun_to(world.time + 6)
			R.defense_burn(R == src ? 30 : 50, 5, "LOGIC BOMB", 5)
		if (!QDELETED(R) && !R.leaving)
			R.refresh_view(TRUE)


#undef CYBER_BREW_STEP
#undef CYBER_BREW_QUEUE
#undef CYBER_BOMB_RADIUS
#undef CYBER_BOMB_DAMAGE
#undef CYBER_BOMB_FUSE
