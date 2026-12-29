// ---------------------------------------------------------------------------
// КОД -- расходники деки. Скрипт -- инструмент: стоит в гнезде и работает сколько угодно. Код --
// одноразовая копия программы: запустил -- сгорела. Копии лежат в отдельной памяти деки (deck.code),
// гнёзд не занимают, на орбите стоят после скриптов, под именем виден остаток.
//
// У кода задан stock_max -- сколько копий держит дека, и build_work -- сколько труда (TFLOPS x с)
// стоит новая. Копии собирает ботнет: программа "botctl" (botnet_ctl.dm). Сборка идёт и после
// отключения кабеля, но встаёт, пока дека компилирует схематику.
//   PROXY, HARD BREACH -- взлом;
//   COOLANT    -- сбросить жар;           HOTPATCH -- снять все перезарядки и оцепенение;
//   LOGIC BOMB -- взрыв на тайле;         DECOY    -- двойник, за которым уходят охотники;
//   SKELETON   -- червь-отмычка: вскрывает все файрволы вокруг;
//   DEBUGGER   -- снимает мины, смолу и личины ложных ядер.
// Новый код: подтип /singleton/cyber_script с stock_max > 0. Стартовый запас -- default_code деки.
// ---------------------------------------------------------------------------
#define CYBER_BREW_STEP       (3 SECONDS)
#define CYBER_BREW_QUEUE      8
#define CYBER_BOMB_RADIUS     2
#define CYBER_BOMB_DAMAGE     12
#define CYBER_BOMB_FUSE       8
#define CYBER_DECOY_TIME      (14 SECONDS)
#define CYBER_DECOY_BITES     3
#define CYBER_SKELETON_RANGE  4
#define CYBER_SKELETON_MAX    6
#define CYBER_DEBUG_RANGE     6

/singleton/cyber_script
	/// 0 -- скрипт; больше -- код: столько копий помещается в деку
	var/stock_max = 0
	/// труд на одну копию, TFLOPS x секунды
	var/build_work = 600

/obj/item/organ/internal/augment/active/cyberdeck
	/// /singleton/cyber_script -> сколько копий осталось
	var/list/code
	var/list/default_code = list(/singleton/cyber_script/proxy = 3, /singleton/cyber_script/hard_breach = 1, /singleton/cyber_script/coolant = 1, /singleton/cyber_script/logic_bomb = 1)
	/// сколько TFLOPS дека считает сама, без ботнета
	var/own_power = 2
	/// очередь сборки кода и труд, вложенный в первую копию
	var/list/brew_queue = list()
	var/brew_done = 0
	var/brewing = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/tech
	default_code = list(/singleton/cyber_script/coolant = 1)
	own_power = 15                 // корпоративный кластер
/obj/item/organ/internal/augment/active/cyberdeck/sysop
	default_code = list(/singleton/cyber_script/coolant = 1)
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
	for (var/singleton/cyber_script/S in code)
		if (code[S] > 0)
			. += S

/obj/item/organ/internal/augment/active/cyberdeck/proc/spend_code(singleton/cyber_script/S)
	code[S] = max(0, code[S] - 1)

/obj/item/organ/internal/augment/active/cyberdeck/admin/spend_code(singleton/cyber_script/S)
	return

/obj/item/organ/internal/augment/active/cyberdeck
	/// код не кончается: ни счёта копий, ни сборки
	var/endless = FALSE

/obj/item/organ/internal/augment/active/cyberdeck/admin
	endless = TRUE

/obj/item/organ/internal/augment/active/cyberdeck/proc/add_code(singleton/cyber_script/S, count = 1)
	code[S] = min(S.stock_max, (code[S] || 0) + count)

/// Чип с кодом -- это копии, а не скрипт в гнездо.
/obj/item/organ/internal/augment/active/cyberdeck/load_chip(slot, obj/item/cyber_script_chip/chip, mob/living/carbon/human/H)
	var/singleton/cyber_script/S = chip ? chip.script : null
	if (!S || !S.stock_max)
		return ..()
	if (code[S] >= S.stock_max || !H.unEquip(chip))
		return FALSE
	add_code(S, S.stock_max)
	qdel(chip)
	return TRUE

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = deck
	. = ..()
	if (. && D && S.stock_max)
		D.spend_code(S)
		if (!leaving && !D.code[S])
			console_print("[S.name]: last copy spent.", CYBER_COLOR_DEAD)


// ---------------------------------------------------------------------------
// Сборка ботнетом
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/proc/total_power()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	return own_power + web.bot_power(src)

/// Текст отказа или null.
/obj/item/organ/internal/augment/active/cyberdeck/proc/queue_code(singleton/cyber_script/S)
	if (!istype(S) || !S.stock_max)
		return "Unknown code."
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
	if (compiling || is_broken())      // вся мощность ушла на схематику
		return
	brew_done += total_power() * CYBER_BREW_STEP / 10
	var/list/bots = bots()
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
	name = "HARD BREACH"
	desc = "One-shot code. Smashes a firewall at once instead of picking it. Loud, and it runs hot. Takes three layers off the ICE of an implanted body."
	heat = 10
	cooldown = 4 SECONDS
	command = "breach"
	usage = "breach hard &lt;NID&gt;"
	hand = "hand_hammer"
	hand_color = "#ffb0a0"
	aim = "device"
	stock_max = 3
	build_work = 700
	source = {"// one copy, one door
on "breach hard" NID or release(DEVICE):
  hit it. everybody hears
  meat with ICE on it: three layers"}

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
// COOLANT, HOTPATCH
// ---------------------------------------------------------------------------
/singleton/cyber_script/coolant
	name = "COOLANT"
	desc = "One-shot code. Floods the deck and takes sixty points of heat out of it."
	heat = 0
	cooldown = 5 SECONDS
	command = "coolant"
	usage = "coolant"
	hand = "hand_coolant"
	hand_color = "#a0dce4"
	stock_max = 2
	build_work = 600
	source = {"on "coolant" or release(SELF):
  heat -= 60; free(this)
// drink responsibly"}

/singleton/cyber_script/coolant/use(mob/observer/cyberspace/user, atom/target, mode)
	user.deck.heat = max(0, user.deck.heat - 60)
	user.cyber_ring(user.loc, hand_color, 4, 8)
	user.ice_shards(user.loc, 10, 30, hand_color)
	sound_to(user, sound('sound/effects/extinguish.ogg', volume = 30))
	user.console_print("COOLANT: deck heat [round(user.deck.heat)]/[user.deck.max_heat].", hand_color)

/singleton/cyber_script/hotpatch
	name = "HOTPATCH"
	desc = "One-shot code. Every script comes off cooldown and whatever froze your signal lets go."
	heat = 5
	cooldown = 10 SECONDS
	command = "hotpatch"
	usage = "hotpatch"
	hand = "hand_patch"
	hand_color = "#86d8ac"
	stock_max = 2
	build_work = 700
	source = {"on "hotpatch" or release(SELF):
  foreach script: ready = now
  unfreeze(self); unstick(self)
// do not patch the patch"}

/singleton/cyber_script/hotpatch/use(mob/observer/cyberspace/user, atom/target, mode)
	user.cooldowns.Cut()
	user.cooldowns["[type]"] = world.time + cooldown   // самого себя не чинит
	user.stun_until = 0
	user.mire_until = 0
	user.next_connect = 0
	user.data_stream_fx(user.loc, hand_color, 8)
	user.cyber_ring(user.loc, hand_color, 5, 7)
	sound_to(user, sound('sound/machines/synth_yes.ogg', volume = 25))
	user.console_print("HOTPATCH: all threads ready.", hand_color)


// ---------------------------------------------------------------------------
// LOGIC BOMB
// ---------------------------------------------------------------------------
/singleton/cyber_script/logic_bomb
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
  wait(0.8); foreach thing within 2 tiles: overflow()
  plain walls crack for 30s
// 'foreach' includes the author"}

/singleton/cyber_script/logic_bomb/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf
	if (T && get_dist(user, T) > 9)
		return "Too far to throw."

/singleton/cyber_script/logic_bomb/use(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = user.cast_turf || user.shot_turf(user.shot_target(7)) || user.loc
	for (var/mob/observer/cyberspace/R in user.onlookers(T))
		var/image/I = image(CYBER_GLYPH_ICON, T, "bomb_on")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_FX
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += I
		animate(I, transform = matrix(1.6, 0, 0, 0, 1.6, 0), time = CYBER_BOMB_FUSE, easing = QUAD_EASING | EASE_IN)
		addtimer(new Callback(R, TYPE_PROC_REF(/mob/observer/cyberspace, drop_fx_image), I), CYBER_BOMB_FUSE)
		sound_to(R, sound('sound/machines/triple_beep.ogg', volume = 25))
	addtimer(new Callback(user, TYPE_PROC_REF(/mob/observer/cyberspace, bomb_blast), T), CYBER_BOMB_FUSE)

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
			R.stun_until = max(R.stun_until, world.time + 6)
			R.defense_burn(R == src ? 20 : 30, 5, "LOGIC BOMB", 5)
		if (!QDELETED(R) && !R.leaving)
			R.refresh_view(TRUE)


// ---------------------------------------------------------------------------
// DECOY
// ---------------------------------------------------------------------------
/singleton/cyber_script/decoy
	name = "DECOY"
	desc = "One-shot code. Leaves a copy of you behind. For fourteen seconds hunters and entities go for it instead; three bites tear it apart."
	heat = 10
	cooldown = 10 SECONDS
	command = "decoy"
	usage = "decoy"
	hand = "hand_decoy"
	hand_color = "#b072d8"
	stock_max = 2
	build_work = 700
	source = {"on "decoy" or release(SELF):
  leave(me, 14s); walk away
// it believes it is the original. be kind"}

/singleton/cyber_script/decoy/use(mob/observer/cyberspace/user, atom/target, mode)
	user.leave_decoy()

/mob/observer/cyberspace
	var/turf/decoy_spot
	var/decoy_until = 0
	var/decoy_bites = 0

/mob/observer/cyberspace/proc/decoy_alive()
	return decoy_spot && world.time < decoy_until && decoy_bites > 0

/// Обманывает ли двойник эту сущность.
/mob/observer/cyberspace/proc/decoy_for(datum/cyber_anomaly/A)
	return decoy_alive() && A.spot && A.spot.z == decoy_spot.z && get_dist(A.spot, decoy_spot) <= 10

/mob/observer/cyberspace/proc/leave_decoy()
	decoy_spot = loc
	decoy_until = world.time + CYBER_DECOY_TIME
	decoy_bites = CYBER_DECOY_BITES
	lose_notice(25)
	for (var/mob/observer/cyberspace/R in onlookers(loc))
		var/image/I = image(icon, loc, icon_state)
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_AVATAR - 0.1
		I.color = color
		I.dir = dir
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		R.client.images += I
		animate(I, pixel_x = 2, alpha = 190, time = 3, loop = -1)
		animate(pixel_x = -1, alpha = 255, time = 5)
		R.decoy_images += list(list(I, src))
		addtimer(new Callback(R, PROC_REF(drop_decoy_image), I), CYBER_DECOY_TIME)
	cyber_ring(loc, "#b072d8", 4, 8)
	animate(src, alpha = 90, time = 2)
	animate(alpha = 255, time = 20)
	sound_to(src, sound('sound/effects/phasein.ogg', volume = 25))
	console_print("DECOY: it holds for [CYBER_DECOY_TIME / 10]s. Move.", "#b072d8")

/mob/observer/cyberspace
	/// чужие и свои двойники на экране: list(image, чей)
	var/list/decoy_images = list()

/mob/observer/cyberspace/proc/drop_decoy_image(image/I)
	drop_fx_image(I)
	for (var/list/entry in decoy_images)
		if (entry[1] == I)
			decoy_images -= list(entry)
			return

/mob/observer/cyberspace/proc/bite_decoy()
	decoy_bites--
	cyber_ring(decoy_spot, CYBER_COLOR_BREACHED, 3, 5)
	sound_to(src, sound('sound/effects/bsd_zap_1.ogg', volume = 20))
	if (decoy_bites > 0)
		return
	fizzle_fx(decoy_spot, "#b072d8")
	for (var/mob/observer/cyberspace/R in web.runners)
		for (var/list/entry in R.decoy_images.Copy())
			if (entry[2] == src)
				R.drop_decoy_image(entry[1])
	decoy_spot = null
	console_error("DECOY torn apart.")

/// Охотник идёт к двойнику, рвёт его и на этом выдыхается.
/datum/cyber_entity/sentry/tick()
	if (finished || turned_until || !runner || !runner.client || runner.leaving || runner.web_suspended || world.time > expire || !spot || !runner.decoy_alive() || runner.decoy_spot.z != spot.z)
		return ..()
	if (get_dist(spot, runner.decoy_spot) > 1)
		walk_to_turf(runner.decoy_spot)
		return
	runner.bite_decoy()
	fade()


// ---------------------------------------------------------------------------
// SKELETON
// ---------------------------------------------------------------------------
/singleton/cyber_script/skeleton
	name = "SKELETON"
	desc = "One-shot code. A worm made of master keys: drops the firewall of every console, handheld and APC within four tiles, up to six of them, without a miss."
	heat = 25
	cooldown = 10 SECONDS
	command = "skeleton"
	usage = "skeleton"
	hand = "hand_unlock"
	hand_color = "#e6bc46"
	stock_max = 1
	build_work = 1600
	source = {"on "skeleton" or release(SELF):
  foreach wall within 4 tiles, max 6: open()
  then it eats itself
// quiet it is not"}

/singleton/cyber_script/skeleton/proc/doors(mob/observer/cyberspace/user)
	. = list()
	for (var/obj/O in range(CYBER_SKELETON_RANGE, user.loc))
		var/singleton/cyber_node/N = user.web.node_for(O)
		if (!N || !N.proxy_host || N.is_dead(O) || user.web.is_breached(O) || user.web.proxy_on(O))
			continue
		. += O
		if (length(.) >= CYBER_SKELETON_MAX)
			return

/singleton/cyber_script/skeleton/can_use(mob/observer/cyberspace/user, atom/target, mode)
	return length(doors(user)) ? null : "SKELETON: no firewall within [CYBER_SKELETON_RANGE] tiles."

/singleton/cyber_script/skeleton/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/obj/O in doors(user))
		. |= get_turf(O)

/singleton/cyber_script/skeleton/use(mob/observer/cyberspace/user, atom/target, mode)
	for (var/obj/O in doors(user))
		user.shot_fx(user.loc, get_turf(O), hand_color, 4)
		user.web.reveal(O, world.time, world.time + CYBER_DETECT_TIME)
		user.breach_success(O, user.web.node_for(O))
	sound_to(user, sound('sound/effects/cascade.ogg', volume = 30))


// ---------------------------------------------------------------------------
// DEBUGGER
// ---------------------------------------------------------------------------
/singleton/cyber_script/debugger
	name = "DEBUGGER"
	desc = "One-shot code. Steps through everything within six tiles: logic mines are disarmed without a sound, tar dissolves, false cores show what they are."
	heat = 8
	cooldown = 5 SECONDS
	command = "debug"
	usage = "debug"
	hand = "hand_debug"
	hand_color = "#86dc7c"
	stock_max = 2
	build_work = 600
	source = {"on "debug" or release(SELF):
  within 6 tiles: mines sleep, tar thins, liars confess
// whoever left the mine finds out later. or never"}

/singleton/cyber_script/debugger/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/turf/T in range(CYBER_DEBUG_RANGE, user.loc))
		if (user.web.defense_at(T))
			. += T

/singleton/cyber_script/debugger/use(mob/observer/cyberspace/user, atom/target, mode)
	var/cleared = 0
	var/key = "\ref[user]"
	for (var/turf/T in range(CYBER_DEBUG_RANGE, user.loc))
		var/datum/cyber_defense/D = user.web.defense_at(T)
		var/datum/cyber_defense/decoy/Y = D
		if (istype(Y))
			if (!Y.exposed_to[key])
				Y.exposed_to[key] = TRUE
				user.console_print("DEBUG: the core [get_dist(user, T)]m [dir2text(get_dir(user, T))] is a decoy.", "#ff6a6a")
				var/image/old = user.shown_defenses[Y]
				if (old)                       // перерисовать подпись
					user.client?.images -= old
					user.shown_defenses -= Y
		else if (D)
			qdel(D)
			cleared++
	user.defusing = null
	user.cyber_ring(user.loc, hand_color, CYBER_DEBUG_RANGE * 2, 10)
	user.console_print("DEBUG: [cleared] trap\s stepped over.", hand_color)
	for (var/mob/observer/cyberspace/R in user.web.runners)
		R.refresh_view(TRUE)

#undef CYBER_BREW_STEP
#undef CYBER_BREW_QUEUE
#undef CYBER_BOMB_RADIUS
#undef CYBER_BOMB_DAMAGE
#undef CYBER_BOMB_FUSE
#undef CYBER_DECOY_TIME
#undef CYBER_DECOY_BITES
#undef CYBER_SKELETON_RANGE
#undef CYBER_SKELETON_MAX
#undef CYBER_DEBUG_RANGE
