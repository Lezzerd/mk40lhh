// ---------------------------------------------------------------------------
// ЛЁД РАЗНЫХ ФИРМ. Исходник (ice_image) плавает в Сети, как любой код: расшифровка, сборка в файл .ICE, стол
// реконфигурации. Чужой взломщик видит только цвет и название.
// Чем один отличается от другого -- переменные soak, open_time, regrow, slow и крючки (body_ice.dm):
//   soften(H, power)   сколько слоёв снимет удар на самом деле;
//   bite(R, H)         ответ тому, кто ударил: и по железу через взлом, и по аватару в Сети;
//   broken(H)          лёд только что разбили.
// ---------------------------------------------------------------------------
#define CYBER_PICKET_GAP  (60 SECONDS)
#define CYBER_HAKO_BEAT   (3 SECONDS)

/// Порез на теле раннера. Сессию он не рвёт: боль пришла по проводу.
/mob/observer/cyberspace/proc/cut_body(amount)
	var/mob/living/carbon/human/H = body
	if (!istype(H))
		return
	H.apply_damage(amount, DAMAGE_BRUTE, BP_HEAD)
	last_damage = H.getBruteLoss() + H.getFireLoss()

/// Плиты: в Сети слой держит втрое больше, но их всего две, и новые ставят долго.
/singleton/cyber_body_ice/anvil
	name = "HI-ANVIL ICE"
	maker = "Hephaestus Industries"
	desc = "Two plates, and each of them was made for something with wheels. Takes a long time to put back."
	color = "#ff9a3c"
	layers = 2
	soak = 60
	open_time = 90 SECONDS

/// Не любит спешки: удар вдогонку почти ничего не снимает.
/singleton/cyber_body_ice/hako
	name = "W-T HAKO ICE"
	maker = "Ward-Takahashi"
	desc = "Folds. A blow that comes too soon after the last one finds nothing to land on."
	color = "#e84a5f"
	layers = 3

/singleton/cyber_body_ice/hako/soften(mob/living/carbon/human/H, power)
	return world.time < H.cyber_ice_hit_at + CYBER_HAKO_BEAT ? power * 0.35 : power

/// Живой: зарастает за секунды, но болит он у хозяина.
/singleton/cyber_body_ice/dermis
	name = "DERMIS ICE"
	maker = "Zeng-Hu Pharmaceuticals"
	desc = "Grown, not written. Heals in seconds. It has nerve endings, and they are connected to yours."
	color = "#7be0a0"
	layers = 3
	regrow = 8 SECONDS
	open_time = 20 SECONDS

/singleton/cyber_body_ice/dermis/soften(mob/living/carbon/human/H, power)
	H.adjustHalLoss(min(25, power * 8))
	return power

/singleton/cyber_body_ice/dermis/broken(mob/living/carbon/human/H)
	H.emote("scream")
	H.Stun(2)

/// Стекло: бьётся с одного удара, слепит того, кто разбил, и через восемь секунд стоит снова.
/singleton/cyber_body_ice/lumen
	name = "LUMEN GLASS"
	maker = "Bishop Cybernetics"
	desc = "One sheet of very bright glass. There is always another one behind it, in a moment."
	color = "#6bffff"
	layers = 1
	open_time = 8 SECONDS

/singleton/cyber_body_ice/lumen/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	R.lens_kick(2.4, 12)
	R.command_flash()
	R.stun_to(world.time + 10)

/// Переборка: восемь слоёв, и все их надо носить.
/singleton/cyber_body_ice/bulkhead
	name = "BULKHEAD ICE"
	maker = "Xion Industrial"
	desc = "Eight layers, rated for a mine collapse. Your avatar will feel every one of them when it walks."
	color = "#b0a48a"
	layers = 8
	heat = 2
	slow = 1

/// Дозор: зовёт охрану голосом по рации и говорит, откуда бьют.
/singleton/cyber_body_ice/picket
	name = "PICKET ICE"
	maker = "SAARE"
	desc = "Does not fight. Calls people who do, on their own frequency, with an address."
	color = "#4a7ad8"
	layers = 3

/singleton/cyber_body_ice/picket/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	if (world.time < H.cyber_ice_warned)
		return
	H.cyber_ice_warned = world.time + CYBER_PICKET_GAP
	var/atom/where = R.body || R.entry_apc
	GLOB.global_announcer.autosay("Implant intrusion: [H.real_name]. Source of the signal: [where ? cyber_area_name(where) : "unknown"].", "SAARE PICKET", "Security")
	R.console_error("[name]: your address has been read out loud.")

/// Каждый удар -- ставка: мимо, как положено или вдвое.
/singleton/cyber_body_ice/house
	name = "HOUSE EDGE ICE"
	maker = "Gilthari Exports"
	desc = "Gold leaf over a random number generator. Sometimes a blow is worth nothing. Sometimes it is worth two."
	color = "#ffd75a"
	layers = 4

/singleton/cyber_body_ice/house/soften(mob/living/carbon/human/H, power)
	return power * pick(0, 0, 1, 2)

/// Запоминает, чем били: один из скриптов обидчика замолкает.
/singleton/cyber_body_ice/tenant
	name = "TENANT ICE"
	maker = "Morpheus Cyberkinetics"
	desc = "Somebody lives in it. They take things from visitors and give them back later."
	color = "#b9a6ff"
	layers = 3

/singleton/cyber_body_ice/tenant/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	var/list/tools = list()
	for (var/singleton/cyber_script/S in R.deck?.scripts)
		if (R.script_ready_at(S) <= world.time + 5 SECONDS)
			tools += S
	if (!length(tools))
		return
	var/singleton/cyber_script/S = pick(tools)
	R.cooldowns["[S.type]"] = world.time + 20 SECONDS
	R.console_error("[S.name]: \"i am using it.\"")

/// Пробки: разбили -- всё железо хозяина разом гаснет на десять секунд, и взламывать нечего.
/singleton/cyber_body_ice/fuse
	name = "MODEL 1 ICE"
	maker = "Sinnesloschen Electronics"
	desc = "Five honest layers and a fuse. When the fuse goes, everything goes. Ten seconds later it is as good as new."
	color = "#8ab07a"
	layers = 5
	open_time = 10 SECONDS

/singleton/cyber_body_ice/fuse/broken(mob/living/carbon/human/H)
	H.audible_message(SPAN_WARNING("Something inside [H] goes out with a loud click."))
	for (var/obj/item/organ/O in H.cyber_hardware())
		if (istype(O, /obj/item/organ/internal/heart) || istype(O, /obj/item/organ/internal/lungs) || istype(O, /obj/item/organ/internal/cell))
			continue
		// дека и порт на своей пробке: сессию хозяина лёд не рвёт
		if (istype(O, /obj/item/organ/internal/augment/active/cyberdeck) || istype(O, /obj/item/organ/internal/augment/active/item/neuroport) || O.cyber_off())
			continue
		O.cyber_shutdown(10 SECONDS)

/// Колючка: режет не деку, а лицо.
/singleton/cyber_body_ice/wire
	name = "RAZORWIRE ICE"
	maker = "the Gorlex Marauders"
	desc = "Every blow opens a cut on the one who strikes. Not on the avatar."
	color = "#d84a3a"
	layers = 3

/singleton/cyber_body_ice/wire/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	var/mob/living/carbon/human/V = R.body
	if (!istype(V))
		return
	R.cut_body(rand(3, 6))
	V.visible_message(SPAN_WARNING("A thin red line opens across [V]'s face by itself."))
	R.console_error("[name]: something warm runs down your face.")

/// Мерзлота: чужой жар уходит в неё. Обидчик вязнет, хозяин мёрзнет.
/singleton/cyber_body_ice/permafrost
	name = "PERMAFROST ICE"
	maker = "SeptEnergo"
	desc = "Real cold, piped in. It likes heat and takes it from everyone, the owner included."
	color = "#cfe8ff"
	layers = 3
	soak = 30
	heat = 0

/singleton/cyber_body_ice/permafrost/bite(mob/observer/cyberspace/R, mob/living/carbon/human/H)
	R.stun_to(world.time + 8)
	var/obj/item/organ/internal/augment/active/cyberdeck/D = H.deck_in_use()
	if (D)
		D.heat = max(0, D.heat - 12)
	H.bodytemperature = max(250, H.bodytemperature - 8)
	if (prob(30))
		H.visible_message(SPAN_NOTICE("Frost creeps over [H]'s skin."))

/mob/observer/cyberspace/step_delay()
	. = ..()
	var/mob/living/carbon/human/H = body
	if (istype(H) && H.cyber_ice && !web_suspended)
		. += H.cyber_ice.slow


// ---------------------------------------------------------------------------
// Кто ударил: льду надо знать, кому отвечать
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/mob/observer/cyberspace/struck_by

/mob/observer/cyberspace/shot_hit(datum/D, amount, quiet = FALSE, weapon = "SHOT", turf/from)
	var/mob/observer/cyberspace/R = D
	if (!istype(R))
		return ..()
	R.struck_by = src
	. = ..()
	if (!QDELETED(R))
		R.struck_by = null


// ---------------------------------------------------------------------------
// Исходники
// ---------------------------------------------------------------------------
/singleton/cyber_script/ice_image/anvil
	name = "HI-ANVIL ICE"
	maker = "Hephaestus Industries"
	hand_color = "#ff9a3c"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/anvil
	source = "// plate, qty 2. torque to spec. do not operate without plate"
/singleton/cyber_script/ice_image/hako
	name = "W-T HAKO ICE"
	maker = "Ward-Takahashi"
	hand_color = "#e84a5f"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/hako
	source = "// fold(x) until there is no x. patience is a parameter"
/singleton/cyber_script/ice_image/dermis
	name = "DERMIS ICE"
	maker = "Zeng-Hu Pharmaceuticals"
	hand_color = "#7be0a0"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/dermis
	source = "// culture 14, stable. analgesia not included in this release"
/singleton/cyber_script/ice_image/lumen
	name = "LUMEN GLASS"
	maker = "Bishop Cybernetics"
	hand_color = "#6bffff"
	schematic_weight = 4
	schematic_power = 40
	ice_type = /singleton/cyber_body_ice/lumen
	source = "// while (true) pane = new Pane(); // design review: approved, beautiful"
/singleton/cyber_script/ice_image/bulkhead
	name = "BULKHEAD ICE"
	maker = "Xion Industrial"
	hand_color = "#b0a48a"
	schematic_weight = 4
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/bulkhead
	source = "// 8 x wall. net weight: yes"
/singleton/cyber_script/ice_image/picket
	name = "PICKET ICE"
	maker = "SAARE"
	hand_color = "#4a7ad8"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/picket
	source = "// on contact: report(WHO, WHERE). engagement is the client's business"
/singleton/cyber_script/ice_image/house
	name = "HOUSE EDGE ICE"
	maker = "Gilthari Exports"
	hand_color = "#ffd75a"
	schematic_weight = 4
	schematic_power = 50
	ice_type = /singleton/cyber_body_ice/house
	source = "// damage *= pick(0, 0, 1, 2); // legal says it is fair"
/singleton/cyber_script/ice_image/tenant
	name = "TENANT ICE"
	maker = "Morpheus Cyberkinetics"
	hand_color = "#b9a6ff"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/tenant
	source = "// i will keep it for twenty seconds. then you may have it back"
/singleton/cyber_script/ice_image/fuse
	name = "MODEL 1 ICE"
	maker = "Sinnesloschen Electronics"
	hand_color = "#8ab07a"
	schematic_weight = 4
	schematic_power = 30
	ice_type = /singleton/cyber_body_ice/fuse
	source = "// 5 layers, 1 fuse. spare fuse: see box. box: see supply"
/singleton/cyber_script/ice_image/wire
	name = "RAZORWIRE ICE"
	maker = "the Gorlex Marauders"
	hand_color = "#d84a3a"
	schematic_weight = 2
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/wire
	source = "// let them bleed on their own floor"
/singleton/cyber_script/ice_image/permafrost
	name = "PERMAFROST ICE"
	maker = "SeptEnergo"
	hand_color = "#cfe8ff"
	schematic_weight = 3
	schematic_power = 60
	ice_type = /singleton/cyber_body_ice/permafrost
	source = "// dress warm. we did not, and now we write this with left hand"

#undef CYBER_PICKET_GAP
#undef CYBER_HAKO_BEAT
