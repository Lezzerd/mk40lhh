// ---------------------------------------------------------------------------
// ДЕКИ РАЗНЫХ ФИРМ. Параметры -- переменные, повадка -- крючки ниже. Игроку повадку никто не объясняет:
// в осмотре только вид. Спрайт у всех один.
//
// Где взять: «Первый класс» DAIS -- лодаут; остальные -- чертёж (/singleton/cyber_script/deck_plan) плавает в Сети,
// расшифровка и сборка в deckware, файл .CD несут на фабрикатор робототехники, имплант ставит хирург.
// Кибер-Джекс и Горлекс -- только аплинк антагониста.
//
// Крючки:
//   script_cost(S)        сколько жара стоит запуск;      can_take(n)      примет ли дека столько;
//   add_heat(n)           весь жар идёт через неё;        script_ran(...)  скрипт сработал;
//   shot_mult()           множитель оружия;               noise            множитель заметности;
//   steady                не толкнуть и не оглушить;      deck_tick(R)     раз в CYBER_TICK в Сети;
//   overheat_saved(R)     TRUE -- от перегрева не выбросило;
//   ice_broken(H, R)      раннер R этой декой разбил лёд человека H;
//   hit_taken(R), session_started(R), session_ended(R).
// ---------------------------------------------------------------------------
#define CYBER_STALL_TIME     (5 SECONDS)
#define CYBER_VOICE_GAP      (9 SECONDS)
#define CYBER_GHOST_MIN      (35 SECONDS)
#define CYBER_GHOST_MAX      (95 SECONDS)

/obj/item/organ/internal/augment/active/cyberdeck
	var/noise = 1
	var/steady = FALSE
	/// предела нагрева нет
	var/limitless = FALSE
	/// раннер, который сидит в Сети с этой декой
	var/mob/observer/cyberspace/session

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	session = null
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/proc/can_take(amount)
	return limitless || heat + amount <= max_heat

/obj/item/organ/internal/augment/active/cyberdeck/proc/add_heat(amount)
	heat = clamp(heat + amount, 0, max_heat)

/obj/item/organ/internal/augment/active/cyberdeck/proc/script_cost(singleton/cyber_script/S)
	return S.heat

/obj/item/organ/internal/augment/active/cyberdeck/proc/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/shot_mult()
	return 1

/obj/item/organ/internal/augment/active/cyberdeck/proc/stalled()
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/proc/overheat_saved(mob/observer/cyberspace/R, source)
	return FALSE

/obj/item/organ/internal/augment/active/cyberdeck/proc/hit_taken(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/ice_broken(mob/living/carbon/human/H, mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/session_started(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/session_ended(mob/observer/cyberspace/R)
	return

/obj/item/organ/internal/augment/active/cyberdeck/proc/deck_tick(mob/observer/cyberspace/R)
	return

/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !deck)
		return
	if (deck.session != src)
		deck.session = src
		deck.session_started(src)
	deck.deck_tick(src)

/mob/observer/cyberspace/jack_out(mode = CYBER_EXIT_NORMAL, reason)
	if (!leaving && deck && deck.session == src)
		deck.session = null
		deck.session_ended(src)
	return ..()

/// Оглушить до until: новое время не укорачивает прежнее.
/mob/observer/cyberspace/proc/stun_to(until)
	if (!deck || !deck.steady)
		stun_until = max(stun_until, until)

/// Сдвинуть против воли.
/mob/observer/cyberspace/proc/shoved(turf/N)
	if (!deck || !deck.steady)
		forceMove(N)

/mob/observer/cyberspace/step_delay()
	. = ..()
	if (!web_suspended && deck && deck.steady)
		. += 1

/// Жар ушёл в тело. Сессию такая боль не рвёт: раннер сам на это пошёл.
/obj/item/organ/internal/augment/active/cyberdeck/proc/burn_body(amount)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || amount <= 0)
		return
	H.apply_damage(amount, DAMAGE_BURN, pick(BP_HEAD, BP_CHEST))
	if (session && session.body == H)
		session.last_damage = H.getBruteLoss() + H.getFireLoss()


// ---------------------------------------------------------------------------
// DAIS «Первый класс». Учит детей программировать. Вслух.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/dais
	name = "DAIS First Class cyberdeck"
	desc = "A cranial cyberdeck for ages nine and up, with five script bays and rounded corners. There is a smiling sun on the casing."
	max_heat = 80
	script_bays = 5
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)
	var/next_voice = 0

/// Голос идёт из головы раннера: его слышат все, кто стоит у тела.
/obj/item/organ/internal/augment/active/cyberdeck/dais/proc/chirp(list/lines, sure = FALSE)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || (!sure && world.time < next_voice))
		return
	next_voice = world.time + CYBER_VOICE_GAP
	var/line = pick(lines)
	H.audible_message("<b>A child's voice</b> from inside [H]'s head says, \"[line]\"")
	playsound(H, 'sound/machines/twobeep.ogg', 25, TRUE)
	if (session)
		session.console_print("<i>[line]</i>", "#ffe27a")

/obj/item/organ/internal/augment/active/cyberdeck/dais/session_started(mob/observer/cyberspace/R)
	chirp(list("Hello, friend! Today we are going to learn about loops!", "Welcome back! Did you wash your hands?", "Yay, computer time! Ask a grown-up to stay close."), TRUE)

/obj/item/organ/internal/augment/active/cyberdeck/dais/session_ended(mob/observer/cyberspace/R)
	chirp(list("Bye-bye! Do not forget your homework!", "All done! Now go and play outside!"), TRUE)

/obj/item/organ/internal/augment/active/cyberdeck/dais/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	if (!prob(40))
		return
	if (istype(S, /singleton/cyber_script/breach) || istype(S, /singleton/cyber_script/hard_breach))
		chirp(list("Uh-oh! That is not our computer!", "Did we ask before touching that?", "Somebody is going to be very sad about that firewall!"))
	else if (istype(S, /singleton/cyber_script/shiv) || istype(S, /singleton/cyber_script/lance))
		chirp(list("We do not throw sharp things!", "Ouch! Say sorry!", "Good aim! But violence is never the answer."))
	else
		chirp(list("Great job! You ran [lowertext(S.name)]!", "Wow! You are a real programmer now!", "[S.name]! Can you spell it?", "Gold star for you!"))

/obj/item/organ/internal/augment/active/cyberdeck/dais/hit_taken(mob/observer/cyberspace/R)
	chirp(list("Oopsie! Something bit us!", "That was a mistake. Mistakes help us grow!", "Ow! Shall we tell the teacher?", "You are doing it wrong, but I believe in you!"))


// ---------------------------------------------------------------------------
// NanoTrasen, опытный образец: одно гнездо задаром, другое втридорога. Какие -- жребий смены.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
	name = "NanoTrasen NT-7X cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. PROTOTYPE - NOT FOR SALE is stamped across it, then crossed out by hand."
	max_heat = 120
	var/free_bay
	var/hot_bay

/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen/Initialize()
	. = ..()
	free_bay = rand(1, script_bays)
	hot_bay = free_bay % script_bays + 1
	if (prob(80))
		hot_bay = (free_bay - 1 + rand(1, script_bays - 1)) % script_bays + 1

/obj/item/organ/internal/augment/active/cyberdeck/nanotrasen/script_cost(singleton/cyber_script/S)
	. = ..()
	var/bay = scripts.Find(S)
	if (bay == free_bay)
		return 0
	if (bay && bay == hot_bay)
		return . * 2


// ---------------------------------------------------------------------------
// Ward-Takahashi: любит повторение. Сменил скрипт -- начинай сначала.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ward
	name = "Ward-Takahashi Kata cyberdeck"
	desc = "A cranial cyberdeck with nine script bays, machined so precisely that the seams are a matter of faith."
	script_bays = 9
	var/singleton/cyber_script/last_script
	var/streak = 0

/obj/item/organ/internal/augment/active/cyberdeck/ward/script_cost(singleton/cyber_script/S)
	return ..() * (S == last_script ? max(0.3, 1 - 0.15 * streak) : 1)

/obj/item/organ/internal/augment/active/cyberdeck/ward/script_ran(singleton/cyber_script/S, mob/observer/cyberspace/R)
	streak = (S == last_script) ? streak + 1 : 1
	last_script = S


// ---------------------------------------------------------------------------
// Hephaestus: раскалённая бьёт сильнее.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/hephaestus
	name = "Hephaestus HI-Anvil cyberdeck"
	desc = "A cranial cyberdeck with five script bays and a heat sink made for something with wheels."
	max_heat = 150
	script_bays = 5
	hack_power = 0.7
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/obj/item/organ/internal/augment/active/cyberdeck/hephaestus/shot_mult()
	return 0.9 + heat / max_heat


// ---------------------------------------------------------------------------
// Zeng-Hu: часть жара забирает тело.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/zenghu
	name = "Zeng-Hu Harmony cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. Half of it is a cooling loop, and the loop has no radiator, only two vein clamps."
	max_heat = 90
	var/fever = 0

/obj/item/organ/internal/augment/active/cyberdeck/zenghu/add_heat(amount)
	var/mob/living/carbon/human/H = wearer()
	if (amount <= 0 || !istype(H) || H.stat == DEAD)
		return ..()
	var/share = amount * 0.4
	H.adjustHalLoss(share * 0.7)
	fever += share
	if (fever > 45)
		fever = 0
		H.vomit()
		to_chat(session || H, SPAN_WARNING("Your stomach turns over. Your blood is too warm."))
	return ..(amount - share)


// ---------------------------------------------------------------------------
// Bishop: тихая, хрупкая и слишком красивая.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/bishop
	name = "Bishop Lumen cyberdeck"
	desc = "A cranial cyberdeck with eight script bays in a shell of frosted glass. It feels like it would crack in a firm grip."
	max_heat = 90
	script_bays = 8
	max_damage = 18
	noise = 0.3

/obj/item/organ/internal/augment/active/cyberdeck/bishop/session_started(mob/observer/cyberspace/R)
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	set_light(3, 0.7, "#6bffff")
	H.visible_message(SPAN_NOTICE("Pale blue light spreads under the skin of [H]'s skull."))

/obj/item/organ/internal/augment/active/cyberdeck/bishop/session_ended(mob/observer/cyberspace/R)
	set_light(0)


// ---------------------------------------------------------------------------
// Gilthari: каждый запуск -- ставка.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/gilthari
	name = "Gilthari Croupier cyberdeck"
	desc = "A cranial cyberdeck with six script bays, gold on every surface that has no reason to be gold."
	script_bays = 6

/obj/item/organ/internal/augment/active/cyberdeck/gilthari/script_cost(singleton/cyber_script/S)
	. = ..() * pick(0, 0, 0, 1, 1, 1, 2, 2, 3)
	if (heat + S.heat <= max_heat)                 // проигрыш догоняет до красной черты, но запуск не отменяет
		. = min(., max_heat - heat)
	if (session)
		sound_to(session, sound(. > S.heat ? 'sound/machines/buzz-two.ogg' : 'sound/machines/twobeep.ogg', volume = 15))


// ---------------------------------------------------------------------------
// Xion: шахтёрская. Медленно, зато с места не сдвинуть.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/xion
	name = "Xion Ballast cyberdeck"
	desc = "A cranial cyberdeck with six script bays. It weighs about as much as the head it goes into."
	max_heat = 130
	script_bays = 6
	steady = TRUE


// ---------------------------------------------------------------------------
// Morpheus: в ней кто-то есть.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/morpheus
	name = "Morpheus Tenant cyberdeck"
	desc = "A cranial cyberdeck with seven script bays. The diagnostic light blinks back at you."
	own_power = 10
	var/next_whim = 0

/obj/item/organ/internal/augment/active/cyberdeck/morpheus/session_started(mob/observer/cyberspace/R)
	next_whim = world.time + rand(CYBER_GHOST_MIN, CYBER_GHOST_MAX)

/obj/item/organ/internal/augment/active/cyberdeck/morpheus/deck_tick(mob/observer/cyberspace/R)
	if (world.time < next_whim || R.web_suspended)
		return
	next_whim = world.time + rand(CYBER_GHOST_MIN, CYBER_GHOST_MAX)
	var/turf/goal
	var/best = INFINITY
	for (var/datum/D in R.shot_targets(6))          // ей всё равно, друг это или враг
		var/turf/T = R.shot_turf(D)
		var/d = get_dist(R, T)
		if (d && d < best)
			best = d
			goal = T
	var/list/ready = list()
	for (var/singleton/cyber_script/S in scripts)
		if (S.menu_only || R.script_ready_at(S) > world.time || (goal ? (S.aim != "any") : (S.aim != "self")))
			continue
		ready += S
	if (!length(ready))
		return
	R.console_print(pick("i will do it.", "mine.", "you were slow.", "excuse me.", "let me."), "#b9a6ff")
	R.land_script(pick(ready), goal || R.loc, FALSE, goal ? get_dir(R, goal) : 0)


// ---------------------------------------------------------------------------
// Sinnesloschen: вместо выброса глохнет. Помогает удар по голове.
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// дека в голове заглохла
	var/obj/item/organ/internal/augment/active/cyberdeck/sinnes/cyber_stalled

/obj/item/organ/internal/augment/active/cyberdeck/sinnes
	name = "Sinnesloschen Model 3 cyberdeck"
	desc = "A cranial cyberdeck with seven script bays, painted hospital green. One dent in the casing looks like it came from the factory."
	max_heat = 110
	var/stalled_until = 0

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/stalled()
	return stalled_until > world.time

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/overheat_saved(mob/observer/cyberspace/R, source)
	take_internal_damage(3)
	if (is_broken())
		return FALSE
	heat = max_heat * 0.6
	stalled_until = world.time + CYBER_STALL_TIME
	R.stun_until = max(R.stun_until, stalled_until)
	R.command_flash()
	R.cyber_title("...", null, CYBER_COLOR_DEAD)
	R.console_error("[source]: no ignition.")
	var/mob/living/carbon/human/H = wearer()
	if (istype(H))
		H.cyber_stalled = src
		H.audible_message(SPAN_WARNING("Something in [H]'s head coughs, rattles and goes quiet."))
		playsound(H, 'sound/machines/buzz-two.ogg', 40, TRUE)
	addtimer(new Callback(src, PROC_REF(restart)), CYBER_STALL_TIME)
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/sinnes/proc/restart(kicked = FALSE)
	if (QDELETED(src) || (!kicked && stalled()))
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H) || H.cyber_stalled != src)
		return
	H.cyber_stalled = null
	stalled_until = 0
	H.audible_message(SPAN_NOTICE("The thing in [H]'s head turns over and starts to hum."))
	playsound(H, 'sound/machines/ping.ogg', 35, TRUE)
	if (!session)
		return
	if (kicked)
		session.stun_until = 0
		session.last_damage = H.getBruteLoss() + H.getFireLoss()       // этот удар связь не рвёт
	session.command_flash()
	sound_to(session, sound('sound/machines/synth_yes.ogg', volume = 30))


// ---------------------------------------------------------------------------
// Кибер-Джекс, самосбор: красной черты нет, дальше горит раннер. Спасает лёд.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/jacks
	name = "homebrew cyberdeck"
	desc = "A cranial cyberdeck with ten script bays, soldered by hand. The thermal guard has been cut out with pliers. 12-57 is scratched on the inside."
	max_heat = 70
	script_bays = 10
	limitless = TRUE
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/tapeworm, /singleton/cyber_script/shiv/trio, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/// Холодно ли телу: лёд, снег, душ, мороз в отсеке.
/obj/item/organ/internal/augment/active/cyberdeck/jacks/proc/chilled(mob/living/carbon/human/H)
	if (H.bodytemperature < 295)
		return TRUE
	var/turf/T = get_turf(H)
	if (!T)
		return FALSE
	for (var/obj/structure/hygiene/shower/W in T)
		if (W.on)
			return TRUE
	var/datum/gas_mixture/G = T.return_air()
	return G && G.temperature < T0C + 8

/obj/item/organ/internal/augment/active/cyberdeck/jacks/add_heat(amount)
	var/over = heat + amount - max_heat
	..()
	if (over <= 0)
		return
	var/mob/living/carbon/human/H = wearer()
	if (!istype(H))
		return
	burn_body(over * (chilled(H) ? 0.06 : 0.35))
	if (session)
		session.lens_kick(1.4, 4)
		sound_to(session, sound('sound/effects/sparks1.ogg', volume = 25))
	if (prob(30))
		H.visible_message(SPAN_WARNING("Smoke curls out of [H]'s ear."))

/obj/item/organ/internal/augment/active/cyberdeck/jacks/overheat_saved(mob/observer/cyberspace/R, source)
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/jacks/deck_tick(mob/observer/cyberspace/R)
	var/mob/living/carbon/human/H = wearer()
	if (heat && istype(H) && chilled(H))
		heat = max(0, heat - 1)


// ---------------------------------------------------------------------------
// Мародёры Горлекса: абордаж. Разбил лёд -- обыскал карманы.
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/gorlex
	name = "Gorlex Boarder cyberdeck"
	desc = "A cranial cyberdeck with seven script bays and somebody else's serial number filed off. Blood-red, naturally."
	max_heat = 110
	default_scripts = list(/singleton/cyber_script/ping, /singleton/cyber_script/breach, /singleton/cyber_script/tapeworm, /singleton/cyber_script/shiv, /singleton/cyber_script/hook/harpoon, /singleton/cyber_script/parry, /singleton/cyber_script/sudo)

/obj/item/organ/internal/augment/active/cyberdeck/gorlex/ice_broken(mob/living/carbon/human/H, mob/observer/cyberspace/R)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
	if (!D || D == src)
		return
	var/what
	if (length(D.loot) && length(loot) < loot_max)
		var/datum/L = pick(D.loot)
		D.loot -= L
		loot += L
		what = cyber_loot_name(L)
	else if (!D.endless)
		var/list/copies = list()
		for (var/singleton/cyber_script/S in D.code)
			if (D.code[S] > 0 && code[S] < S.stock_max)
				copies += S
		if (!length(copies))
			return
		var/singleton/cyber_script/S = pick(copies)
		D.spend_code(S)
		add_code(S)
		what = S.title()
	if (!what || !R || R.leaving)
		return
	R.cyber_title("LOOT", what, "#ff5a4a")
	sound_to(R, sound('sound/machines/synth_yes.ogg', volume = 30))
	cyber_log("looted [what] from the deck of [key_name(H)].", R)

/// Дека, через которую человек сейчас в Сети, иначе его имплант.
/mob/living/carbon/human/proc/deck_in_use()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.body == src)
			return R.deck
	return get_cyberdeck()


// ---------------------------------------------------------------------------
// Чертёж деки в Сети: схематика, которая собирается в файл .CD для фабрикатора робототехники
// ---------------------------------------------------------------------------
/singleton/cyber_script/deck_plan
	name = "DECK PLAN"
	hand_color = "#6cd8b8"
	schematic_power = 40
	source = "// mechanical drawing, 41 sheets. bring it to a robotics fabricator"
	var/deck_type
	var/build_type = ROBOTFAB
	var/category = "Cyberdecks"
	var/list/materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 4000, MATERIAL_SILVER = 2000, MATERIAL_GOLD = 2000)
	var/datum/design/design

/singleton/cyber_script/deck_plan/nfo()
	return "[name]\n(c) [maker]. Cranial cyberdeck, production drawing.\n----------------\n[source]"

/singleton/cyber_script/deck_plan/compiled_file()
	if (!design)
		var/obj/item/I = deck_type
		design = new /datum/design
		design.name = initial(I.name)
		design.shortname = design.name
		design.item_name = design.name
		design.desc = initial(I.desc)
		design.id = "deck_[ckey(design.name)]"
		design.build_path = deck_type
		design.build_type = build_type
		design.materials = materials
		design.category = list(category)
		design.time = 30
		design.AssembleDesignUIData()
		var/datum/computer_file/binary/design/F = new
		F.design = design
		F.on_design_set()
		F.size = 4
		design.file = F
	return design.file.clone()

/// Чертёж прибора: печатает протолат.
/singleton/cyber_script/deck_plan/device
	hand_color = "#6cd8b8"
	schematic_power = 30
	build_type = PROTOLATHE
	category = "Recovered"
	source = "// mechanical drawing, 12 sheets. bring it to a protolathe"

/singleton/cyber_script/deck_plan/device/nfo()
	return "[name]\n(c) [maker]. Production drawing.\n----------------\n[source]"

/singleton/cyber_script/deck_plan/nanotrasen
	name = "NT-7X DECK"
	maker = "NanoTrasen"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
/singleton/cyber_script/deck_plan/ward
	name = "KATA DECK"
	maker = "Ward-Takahashi"
	schematic_weight = 3
	schematic_power = 60
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/ward
	materials = list(MATERIAL_STEEL = 6000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 4000, MATERIAL_DIAMOND = 1000)
/singleton/cyber_script/deck_plan/hephaestus
	name = "HI-ANVIL DECK"
	maker = "Hephaestus Industries"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/hephaestus
	materials = list(MATERIAL_STEEL = 14000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 2000)
/singleton/cyber_script/deck_plan/zenghu
	name = "HARMONY DECK"
	maker = "Zeng-Hu Pharmaceuticals"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/zenghu
/singleton/cyber_script/deck_plan/bishop
	name = "LUMEN DECK"
	maker = "Bishop Cybernetics"
	schematic_weight = 4
	schematic_power = 50
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/bishop
	materials = list(MATERIAL_STEEL = 2000, MATERIAL_GLASS = 12000, MATERIAL_SILVER = 3000)
/singleton/cyber_script/deck_plan/gilthari
	name = "CROUPIER DECK"
	maker = "Gilthari Exports"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/gilthari
	materials = list(MATERIAL_STEEL = 3000, MATERIAL_GLASS = 2000, MATERIAL_GOLD = 8000)
/singleton/cyber_script/deck_plan/xion
	name = "BALLAST DECK"
	maker = "Xion Industrial"
	schematic_weight = 4
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/xion
	materials = list(MATERIAL_STEEL = 16000, MATERIAL_GLASS = 2000, MATERIAL_SILVER = 1000)
/singleton/cyber_script/deck_plan/morpheus
	name = "TENANT DECK"
	maker = "Morpheus Cyberkinetics"
	schematic_weight = 3
	schematic_power = 60
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/morpheus
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_GLASS = 4000, MATERIAL_GOLD = 3000, MATERIAL_PHORON = 1000)
/singleton/cyber_script/deck_plan/sinnes
	name = "MODEL 3 DECK"
	maker = "Sinnesloschen Electronics"
	schematic_weight = 4
	schematic_power = 30
	deck_type = /obj/item/organ/internal/augment/active/cyberdeck/sinnes
	materials = list(MATERIAL_STEEL = 9000, MATERIAL_GLASS = 2000)


// ---------------------------------------------------------------------------
// Имплантеры: аплинк и спавн администрацией
// ---------------------------------------------------------------------------
/obj/item/device/augment_implanter/cyberdeck/dais
	augment = /obj/item/organ/internal/augment/active/cyberdeck/dais
/obj/item/device/augment_implanter/cyberdeck/nanotrasen
	augment = /obj/item/organ/internal/augment/active/cyberdeck/nanotrasen
/obj/item/device/augment_implanter/cyberdeck/ward
	augment = /obj/item/organ/internal/augment/active/cyberdeck/ward
/obj/item/device/augment_implanter/cyberdeck/hephaestus
	augment = /obj/item/organ/internal/augment/active/cyberdeck/hephaestus
/obj/item/device/augment_implanter/cyberdeck/zenghu
	augment = /obj/item/organ/internal/augment/active/cyberdeck/zenghu
/obj/item/device/augment_implanter/cyberdeck/bishop
	augment = /obj/item/organ/internal/augment/active/cyberdeck/bishop
/obj/item/device/augment_implanter/cyberdeck/gilthari
	augment = /obj/item/organ/internal/augment/active/cyberdeck/gilthari
/obj/item/device/augment_implanter/cyberdeck/xion
	augment = /obj/item/organ/internal/augment/active/cyberdeck/xion
/obj/item/device/augment_implanter/cyberdeck/morpheus
	augment = /obj/item/organ/internal/augment/active/cyberdeck/morpheus
/obj/item/device/augment_implanter/cyberdeck/sinnes
	augment = /obj/item/organ/internal/augment/active/cyberdeck/sinnes
/obj/item/device/augment_implanter/cyberdeck/jacks
	augment = /obj/item/organ/internal/augment/active/cyberdeck/jacks
/obj/item/device/augment_implanter/cyberdeck/gorlex
	augment = /obj/item/organ/internal/augment/active/cyberdeck/gorlex

/datum/uplink_item/item/augment/cyber_neuroport
	name = "Neuroport (arm)"
	desc = "A forearm socket with a retractable datajack. A cyberdeck is useless without one."
	item_cost = 8
	path = /obj/item/device/augment_implanter/neuroport

/datum/uplink_item/item/augment/cyber_deck_jacks
	name = "Homebrew Cyberdeck (head)"
	desc = "A hand-soldered cyberdeck from the Cyber-Jacks: ten script bays and no thermal guard. Keep ice nearby. A neuroport is sold separately."
	item_cost = 28
	path = /obj/item/device/augment_implanter/cyberdeck/jacks

/datum/uplink_item/item/augment/cyber_deck_gorlex
	name = "Gorlex Boarder Cyberdeck (head)"
	desc = "A seven-bay cyberdeck of the Gorlex Marauders. It goes through the pockets of whoever's ICE you break. A neuroport is sold separately."
	item_cost = 28
	path = /obj/item/device/augment_implanter/cyberdeck/gorlex

#undef CYBER_STALL_TIME
#undef CYBER_VOICE_GAP
#undef CYBER_GHOST_MIN
#undef CYBER_GHOST_MAX
