// ---------------------------------------------------------------------------
// ФИРМЕННЫЕ СКРИПТЫ, КОД И ПРОТОКОЛЫ, у которых нет оригинала в заводской деке. Все -- из схематик.
// У каждого есть версия другой фирмы (base, brands.dm).
//
//  скрипты    W-T TANDEM (Ward-Takahashi)   два устройства повторяют друг друга;  XI INTERLOCK (Xion) -- наоборот
//             FALSE COLORS (SAARE)          слепок карты со следующего прошедшего; WATCHLIST (PCRC) -- ждёт имя
//             GRIPCARE (Bishop)             протез не выпускает предмет;           HI-PITCH (Hephaestus) -- швыряет
//  код        HI-TIMER (Hephaestus)         действие по часам;                     TRIPWIRE (Горлекс) -- по шагам
//  протоколы  SERENITY MIST (Zeng-Hu)       туман;                                 GRIDSTORM (SeptEnergo) -- токопроводящий
//             EMCON (Флот ЦПСС)             звук не выходит из отсека;             OPEN MIC (Astro Media) -- выходит весь
//
// ЗАКЛАДКА (/datum/cyber_plant) -- то, что скрипт оставил в устройстве и что живёт без раннера. Её стирает
// сброс антивируса и SCRUB сисопа. Без NTNet на палубе она молчит.
// ---------------------------------------------------------------------------
#define CYBER_TIE_STEP       3
#define CYBER_TIE_SETTLE     15
#define CYBER_PLANT_MAX      3
#define CYBER_CLENCH_TIME    (15 SECONDS)
#define CYBER_WIRE_ARM       (10 SECONDS)
#define CYBER_MIST_TIME      (40 SECONDS)
#define CYBER_MIST_RADIUS    9
#define CYBER_MUTE_TIME      (30 SECONDS)
#define CYBER_MIC_TIME       (60 SECONDS)
#define CYBER_MIC_RANGE      6

// ---------------------------------------------------------------------------
// Закладки
// ---------------------------------------------------------------------------
/singleton/cyber_web
	var/list/plants = list()

/datum/cyber_plant
	/// чья; её имя и цвет
	var/singleton/cyber_script/kind
	var/list/hosts
	var/obj/item/organ/internal/augment/active/cyberdeck/deck

/datum/cyber_plant/New(singleton/cyber_script/S, list/where, mob/observer/cyberspace/user)
	..()
	kind = S
	hosts = where
	deck = user.deck
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/mine = list()
	for (var/datum/cyber_plant/P in web.plants)
		if (P.kind == S && P.deck == deck)
			mine += P
	if (length(mine) >= CYBER_PLANT_MAX)       // лишняя вытесняет самую старую
		qdel(mine[1])
	web.plants += src

/datum/cyber_plant/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.plants -= src
	hosts = null
	deck = null
	return ..()

/// Все ли устройства на месте.
/datum/cyber_plant/proc/alive()
	if (QDELETED(src))
		return FALSE
	for (var/obj/O in hosts)
		if (QDELETED(O))
			qdel(src)
			return FALSE
	return TRUE

/datum/cyber_plant/proc/online()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/obj/O in hosts)
		var/turf/T = get_turf(O)
		if (!T || !web.ntnet_on(T.z))
			return FALSE
	return TRUE

/// Кому докладывать: раннеру, если хозяин в Сети, иначе ему самому.
/datum/cyber_plant/proc/report(text)
	if (QDELETED(deck))
		return
	var/mob/hears = deck.session || deck.wearer()
	if (!hears)
		return
	to_chat(hears, "<span style='color: [kind.hand_color]; font-family: monospace;'><b>[kind.name]</b> :: [text]</span>")
	sound_to(hears, sound('sound/machines/twobeep.ogg', volume = 25))

/datum/cyber_plant/proc/wiped(reason)
	report("gone ([reason]).")
	qdel(src)

/singleton/cyber_web/purge_entities(datum/cyber_purge/P)
	. = ..()
	for (var/datum/cyber_plant/X in plants.Copy())
		for (var/obj/O in X.hosts)
			if (P.has_turf(O))
				X.wiped("antivirus")
				break

/singleton/cyber_script/tech/scrub/use(mob/observer/cyberspace/user, atom/target, mode)
	. = ..()
	for (var/datum/cyber_plant/X in user.web.plants.Copy())
		if (X.deck == user.deck)
			continue
		for (var/obj/O in X.hosts)
			if (get_z(O) == user.z && get_dist(user, get_turf(O)) <= 10)
				user.cyber_ring(get_turf(O), X.kind.hand_color, 3, 7)
				X.wiped("scrubbed by the sysop")
				break

/// Общие условия для скрипта, который ложится на взломанное устройство.
/singleton/cyber_script/proc/host_denial(mob/observer/cyberspace/user, atom/target)
	var/singleton/cyber_node/N = isobj(target) ? user.web.node_for(target) : null
	if (!N)
		return "[name] needs a device."
	if (!user.has_hacked(target))
		return "[name]: that device is not yours yet. Hack it first."
	var/turf/T = get_turf(target)
	if (!T || T.z != user.z || get_dist(user, T) > CYBER_PROXY_RANGE)
		return "[name]: the device is out of range."
	return null

/singleton/cyber_script/plant
	aim = "device"
	menu_only = TRUE

/singleton/cyber_script/plant/console(mob/observer/cyberspace/user, list/args_list)
	var/obj/O = user.console_target(args_list, 1)
	if (O)
		user.run_script(src, O)

/singleton/cyber_script/plant/proc/planted(mob/observer/cyberspace/user, obj/O)
	user.cyber_ring(get_turf(O), hand_color, 3, 7)
	user.data_stream_fx(get_turf(O), hand_color, 4)
	sound_to(user, sound('sound/machines/BoltsDown.ogg', volume = 30))
	cyber_residue(O, user.deck)
	cyber_log("left [name] in \the [O], [cyber_area_name(O)].", user, get_turf(O))


// ---------------------------------------------------------------------------
// Вопрос перед запуском. Пока раннер выбирает, ни жар, ни копия кода не тратятся: ответ приходит режимом (mode).
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/asks = FALSE

/singleton/cyber_script/proc/ask(mob/observer/cyberspace/user, atom/target)
	return

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	if (!S || !S.asks || mode || leaving || web_suspended || !deck || !(S in deck.loaded()))
		return ..()
	if (S.can_use(src, target) || script_ready_at(S) > world.time || !deck.can_take(S.heat))
		return ..()                             // отказ объяснит обычный путь
	S.ask(src, target)
	return CYBER_CAST_PENDING


// ---------------------------------------------------------------------------
// W-T TANDEM: Ward-Takahashi. Что случилось с одним устройством, случается и с другим.
// ---------------------------------------------------------------------------
/// Можно ли связать, и включено ли сейчас: открыта дверь, работает APC, видит камера. null -- занято, ждём.
/singleton/cyber_node/proc/can_tie(obj/O)
	return FALSE
/singleton/cyber_node/proc/tie_state(obj/O)
	return null
/singleton/cyber_node/proc/tie_set(obj/O, on)
	return

/singleton/cyber_node/gateway/can_tie(obj/O)
	return istype(O, /obj/machinery/door)
/singleton/cyber_node/gateway/tie_state(obj/O)
	var/obj/machinery/door/D = O
	return D.operating ? null : !D.density
/singleton/cyber_node/gateway/tie_set(obj/O, on)
	var/obj/machinery/door/D = O
	if (on)
		D.open()
	else
		D.close()

/singleton/cyber_node/apc/can_tie(obj/O)
	return TRUE
/singleton/cyber_node/apc/tie_state(obj/O)
	var/obj/machinery/power/apc/A = O
	return !!A.operating
/singleton/cyber_node/apc/tie_set(obj/O, on)
	var/obj/machinery/power/apc/A = O
	if (!!A.operating != !!on)
		A.toggle_breaker()

/singleton/cyber_node/optic/can_tie(obj/O)
	return istype(O, /obj/machinery/camera)
/singleton/cyber_node/optic/tie_state(obj/O)
	var/obj/machinery/camera/K = O
	return !!K.can_use()
/singleton/cyber_node/optic/tie_set(obj/O, on)
	var/obj/machinery/camera/K = O
	if (!on)
		cyber_blind_camera(K, 5 MINUTES)
	else if (K.set_stat(MACHINE_STAT_EMPED, FALSE))
		K.affected_by_emp_until = 0
		K.update_icon()
		K.update_coverage()

/singleton/cyber_node/sentry/can_tie(obj/O)
	return istype(O, /obj/machinery/turretid) || istype(O, /obj/machinery/porta_turret)
/singleton/cyber_node/sentry/tie_state(obj/O)
	var/obj/machinery/turretid/C = O
	if (istype(C))
		return !!C.enabled
	var/obj/machinery/porta_turret/T = O
	return !!T.enabled
/singleton/cyber_node/sentry/tie_set(obj/O, on)
	if (tie_state(O) != !!on)
		backdoor_act(O, "Stand down / rearm")

/singleton/cyber_node/switch_node/can_tie(obj/O)
	return istype(O, /obj/machinery/light_switch) || istype(O, /obj/machinery/button)
/singleton/cyber_node/switch_node/tie_state(obj/O)
	var/obj/machinery/light_switch/L = O
	if (istype(L))
		return !!L.on
	var/obj/machinery/button/B = O
	return B.operating ? null : !!B.active
/singleton/cyber_node/switch_node/tie_set(obj/O, on)
	backdoor_act(O, "Press")

/mob/observer/cyberspace
	/// первый конец связки
	var/obj/tie_first

/singleton/cyber_script/plant/tandem
	name = "W-T TANDEM"
	maker = "Ward-Takahashi"
	desc = "Ties two hacked devices together. Pick one, then the other. From then on what happens to either happens to both."
	heat = 12
	cooldown = 2 SECONDS
	command = "tandem"
	usage = "tandem &lt;NID&gt;"
	hand = "hand_link"
	hand_color = "#7fd0ff"
	schematic_weight = 5
	schematic_power = 40
	source = {"on "tandem" NID or release(DEVICE):
  first call:  remember(DEVICE)
  second call: bind(remembered, DEVICE, both ways)
  // open is on. closed is off. a lens that sees is on
  // two arms, one worker. W-T workplace harmony, sheet 6"}
	/// один включился -- второй выключился
	var/inverse = FALSE

/singleton/cyber_script/plant/tandem/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (.)
		return
	var/singleton/cyber_node/N = user.web.node_for(target)
	if (!N.can_tie(target))
		return "[name]: that device has nothing to tie."

/singleton/cyber_script/plant/tandem/use(mob/observer/cyberspace/user, atom/target, mode)
	var/obj/first = user.tie_first
	if (QDELETED(first) || first == target)
		user.tie_first = (first == target) ? null : target
		user.cyber_ring(get_turf(target), hand_color, 2, 6)
		user.console_print("[name]: [user.tie_first ? "one end is in [user.web.nid_of(target)]" : "released"].", hand_color)
		return
	user.tie_first = null
	new /datum/cyber_plant/tie(src, list(first, target), user)
	if (get_z(first) == user.z)
		user.shot_fx(get_turf(first), get_turf(target), hand_color, 10)
	planted(user, target)

/datum/cyber_plant/tie
	var/list/last
	var/settle_until = 0

/datum/cyber_plant/tie/New()
	..()
	last = list(read(1), read(2))
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_TIE_STEP)

/datum/cyber_plant/tie/proc/read(i)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(hosts[i])
	return N ? N.tie_state(hosts[i]) : null

/datum/cyber_plant/tie/proc/watch()
	if (!alive())
		return
	addtimer(new Callback(src, PROC_REF(watch)), CYBER_TIE_STEP)
	if (world.time < settle_until)
		return
	var/list/now = list(read(1), read(2))
	if (isnull(now[1]) || isnull(now[2]))      // створка ещё едет
		return
	if (settle_until)                          // связка только что сработала: что вышло, то и вышло
		settle_until = 0
		last = now
		return
	for (var/i = 1 to 2)
		if (isnull(last[i]) || now[i] == last[i])
			continue
		last = now
		if (online())
			pass_on(hosts[i], hosts[3 - i], now[i], now[3 - i])
		return
	last = now

/datum/cyber_plant/tie/proc/pass_on(obj/source, obj/other_end, on, other)
	var/singleton/cyber_script/plant/tandem/S = kind
	var/want = on
	if (S.inverse)
		// шлюз закрывается сам; если от этого открывать другой, пара хлопала бы вечно
		if (!on && istype(source, /obj/machinery/door) && istype(other_end, /obj/machinery/door))
			return
		want = !on
	if (!!other == !!want)
		return
	settle_until = world.time + CYBER_TIE_SETTLE
	cyber_malfunction_fx(other_end, kind.hand_color, FALSE)
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(other_end)
	if (N)
		invoke_async(N, TYPE_PROC_REF(/singleton/cyber_node, tie_set), other_end, want)

/singleton/cyber_script/plant/tandem/interlock
	name = "XI INTERLOCK"
	maker = "Xion Industrial"
	base = /singleton/cyber_script/plant/tandem
	desc = "Industrial safety for two hacked devices. Pick one, then the other. When one goes on, the other goes off."
	command = "interlock"
	usage = "interlock &lt;NID&gt;"
	hand_color = "#ffb347"
	inverse = TRUE
	schematic_weight = 4
	source = {"on "interlock" NID or release(DEVICE):
  first call:  remember(DEVICE)
  second call: never(both on)
  // written after the press in Shop 3. and after the one in Shop 4"}


// ---------------------------------------------------------------------------
// FALSE COLORS: SAARE. Слепок доступа со следующего, кто пройдёт через шлюз.
// ---------------------------------------------------------------------------
/datum/cyber_plant/door/New(singleton/cyber_script/S, list/where, mob/observer/cyberspace/user)
	..()
	var/obj/machinery/door/airlock/D = where[1]
	LAZYADD(D.cyber_eyes, src)

/datum/cyber_plant/door/Destroy()
	var/obj/machinery/door/airlock/D = length(hosts) ? hosts[1] : null
	if (D)
		LAZYREMOVE(D.cyber_eyes, src)
	return ..()

/datum/cyber_plant/door/proc/passed(mob/living/carbon/human/H)
	return

/obj/machinery/door/airlock
	/// закладки, которые смотрят, кто проходит
	var/list/cyber_eyes

/obj/machinery/door/airlock/Crossed(atom/movable/AM)
	. = ..()
	if (!cyber_eyes || !ishuman(AM))
		return
	for (var/datum/cyber_plant/door/P in cyber_eyes.Copy())
		if (!QDELETED(P) && P.online())
			P.passed(AM)

/singleton/cyber_script/plant/imprint
	name = "FALSE COLORS"
	maker = "SAARE"
	desc = "Sits in a hacked airlock and copies the access of the next person who walks through. The copy goes to the deck cache. Write it to a flash drive and touch a door with it: it opens once."
	heat = 15
	cooldown = 20 SECONDS
	command = "falsecolors"
	usage = "falsecolors &lt;NID&gt;"
	hand = "hand_signet"
	hand_color = "#c8b070"
	schematic_weight = 5
	schematic_power = 45
	source = {"on "falsecolors" NID or release(AIRLOCK):
  wait(next man through); copy(his papers)
  deck.cache += papers     // one door, one use, burn after
  // sail under their flag. hoist ours when it no longer matters"}

/singleton/cyber_script/plant/imprint/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (!. && !istype(target, /obj/machinery/door/airlock))
		return "[name] works on airlocks."

/singleton/cyber_script/plant/imprint/use(mob/observer/cyberspace/user, atom/target, mode)
	new /datum/cyber_plant/door/imprint(src, list(target), user)
	planted(user, target)

/datum/cyber_plant/door/imprint/passed(mob/living/carbon/human/H)
	if (QDELETED(deck) || H == deck.wearer())
		return
	var/list/access = H.GetAccess()
	if (!length(access))
		return
	if (length(deck.loot) >= deck.loot_max)
		report("cache full.")
		return
	var/obj/item/card/id/I = H.GetIdCard()
	var/datum/cyber_imprint/M = new
	M.access = access.Copy()
	M.owner = I?.registered_name || H.name
	deck.loot += M
	report("[M.owner], [cyber_area_name(hosts[1])].")
	cyber_log("copied the access of [key_name(H)] at \the [hosts[1]].", deck.wearer(), get_turf(H))
	qdel(src)

/// Слепок в кэше деки; на флешке -- файл .PAS.
/datum/cyber_imprint
	var/owner
	var/list/access

/datum/computer_file/data/cyber_imprint
	filetype = "PAS"
	size = 1
	read_only = TRUE
	unsendable = TRUE
	do_not_edit = TRUE
	var/list/access

/datum/computer_file/data/cyber_imprint/clone(rename = 0)
	var/datum/computer_file/data/cyber_imprint/F = ..()
	F.access = null
	F.stored_data = "COPY PROTECTION: this image carries no code."
	return F

/datum/computer_file/data/cyber_imprint/calculate_size()
	size = initial(size)

/datum/computer_file/data/cyber_imprint/cyber_readout()
	return length(access) ? list("[filename].PAS", stored_data, "#c8b070") : null

/datum/cyber_imprint/proc/as_file()
	var/datum/computer_file/data/cyber_imprint/F = new
	F.access = access.Copy()
	F.filename = "pass_[ckey(owner)]"
	F.stored_data = "[html_encode(owner)]. Good for one door."
	return F

/obj/machinery/door/airlock/use_tool(obj/item/tool, mob/living/user, list/click_params)
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = tool
	if (!istype(drive) || p_open)
		return ..()
	var/datum/computer_file/data/cyber_imprint/any = locate() in drive.stored_files
	if (!any)
		return ..()
	if (isElectrified() && shock(user, 75))
		return TRUE
	any = null
	for (var/datum/computer_file/data/cyber_imprint/F in drive.stored_files)
		if (!length(F.access))
			continue
		any = F
		if (!density || operating || !can_open() || !check_access_list(F.access))
			continue
		if (!drive.remove_file(F))
			break
		qdel(F)
		user.visible_message(SPAN_NOTICE("[user] touches \the [drive] to \the [src]'s reader."))
		playsound(src, 'sound/machines/ping.ogg', 20, FALSE)
		cyber_log("opened \the [src] with a copied access.", user, get_turf(src))
		open()
		return TRUE
	if (!any)
		return ..()
	to_chat(user, SPAN_WARNING("The reader blinks red."))
	playsound(src, 'sound/machines/buzz-two.ogg', 20, FALSE)
	return TRUE


// WATCHLIST: PCRC. Ждёт одного человека и докладывает каждый раз, когда тот прошёл. Имя -- с лица или с карты.
/singleton/cyber_script/plant/imprint/watch
	name = "WATCHLIST"
	maker = "PCRC"
	base = /singleton/cyber_script/plant/imprint
	desc = "Sits in a hacked airlock and waits for one name. Reports every time that person walks through, by face or by card."
	command = "watchlist"
	usage = "watchlist &lt;NID&gt;"
	hand_color = "#6a9cff"
	schematic_weight = 4
	schematic_power = 35
	asks = TRUE
	source = {"on "watchlist" NID or release(AIRLOCK):
  ask(client, NAME)
  while (contract.paid) if (face == NAME || card == NAME) call(client)
  // we do not ask why. we ask for a spelling"}

/singleton/cyber_script/plant/imprint/watch/ask(mob/observer/cyberspace/user, atom/target)
	set waitfor = FALSE
	var/who = sanitize(input(user, "Name:", name) as text|null, 64)
	if (who && !QDELETED(user) && !user.leaving && !QDELETED(target))
		user.run_script(src, target, who)

/singleton/cyber_script/plant/imprint/watch/use(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_plant/door/watch/P = new (src, list(target), user)
	P.who = mode
	planted(user, target)

/datum/cyber_plant/door/watch
	var/who
	var/next_report = 0

/datum/cyber_plant/door/watch/passed(mob/living/carbon/human/H)
	if (world.time < next_report)
		return
	var/obj/item/card/id/I = H.GetIdCard()
	if (!findtext(H.name, who) && !(I && findtext(I.registered_name, who)))
		return
	next_report = world.time + 30
	report("[H.name], [cyber_area_name(hosts[1])], [stationtime2text()].")


// ---------------------------------------------------------------------------
// GRIPCARE: Bishop. Рука-протез сжимается и не отпускает.
// ---------------------------------------------------------------------------
/mob/living/carbon/human
	/// предмет, который держит сведённый протез
	var/obj/item/cyber_clench
	var/cyber_clench_until = 0

/mob/living/carbon/human/canUnEquip(obj/item/I)
	if (I && I == cyber_clench && cyber_clench_until > world.time && (I == l_hand || I == r_hand))
		to_chat(src, SPAN_WARNING("Your hand does not open."))
		return FALSE
	return ..()

/// Протез кисти или всей руки, в котором что-то есть: list(орган, предмет).
/mob/living/carbon/human/proc/cyber_full_hand()
	var/list/sides = hand ? list(BP_L_HAND, BP_R_HAND) : list(BP_R_HAND, BP_L_HAND)
	for (var/side in sides)
		var/obj/item/held = (side == BP_L_HAND) ? l_hand : r_hand
		var/obj/item/organ/external/E = organs_by_name[side]
		if (held && E && E.cyber_hackable() && !E.cyber_off())
			return list(E, held)

/singleton/cyber_script/grip
	name = "GRIPCARE"
	maker = "Bishop Cybernetics"
	desc = "Needs a person whose implant ICE is down and whose prosthetic hand holds something. The hand closes, and for fifteen seconds it will not let go."
	heat = 14
	cooldown = 12 SECONDS
	command = "gripcare"
	usage = "gripcare"
	hand = "hand_grip"
	hand_color = "#e8a0ff"
	aim = "device"
	menu_only = TRUE
	schematic_weight = 5
	schematic_power = 40
	source = {"on release(PERSON):
  require ICE(PERSON) == down
  hand.hold(whatever is in it, 15)
  // never drop your glass again. Bishop: beauty that holds on"}

/singleton/cyber_script/grip/console(mob/observer/cyberspace/user, list/args_list)
	user.console_error("[name]: point at the person.")

/singleton/cyber_script/grip/targets_at(mob/observer/cyberspace/user, turf/T)
	var/mob/living/carbon/human/H = user.aug_at(T)
	return H ? list(H) : list()

/singleton/cyber_script/grip/menu_fits(mob/observer/cyberspace/user, atom/A)
	return ishuman(A) && !can_use(user, A)

/singleton/cyber_script/grip/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	if (!istype(H))
		return "[name] needs a person."
	. = user.body_denial(H)
	if (.)
		return
	if (!H.body_ice_open())
		return "[name]: their ICE is still up."
	if (!H.cyber_full_hand())
		return "[name]: there is nothing in a hand you could reach."

/singleton/cyber_script/grip/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/living/carbon/human/H = target
	var/list/found = H.cyber_full_hand()
	user.hack_fx(H, hand_color, 8)
	user.cyber_ring(get_turf(H), hand_color, 2, 5)
	cyber_log("used [name] on [key_name(H)], holding \the [found[2]].", user, get_turf(H))
	squeeze(H, found[1], found[2])

/singleton/cyber_script/grip/proc/squeeze(mob/living/carbon/human/H, obj/item/organ/external/E, obj/item/held)
	H.cyber_clench = held
	H.cyber_clench_until = world.time + CYBER_CLENCH_TIME
	playsound(H, 'sound/machines/click.ogg', 40, TRUE)
	to_chat(H, SPAN_DANGER("Your [E.name] clamps shut around \the [held]!"))

/singleton/cyber_script/grip/pitch
	name = "HI-PITCH"
	maker = "Hephaestus Industries"
	base = /singleton/cyber_script/grip
	desc = "Needs a person whose implant ICE is down and whose prosthetic hand holds something. The hand throws it, hard, wherever its owner is looking."
	command = "pitch"
	usage = "pitch"
	hand_color = "#ff9a3c"
	schematic_weight = 4
	source = {"on release(PERSON):
  require ICE(PERSON) == down
  arm.torque = MAX; arm.release(at peak)
  // loader calibration routine. stand clear of the loader"}

/singleton/cyber_script/grip/pitch/squeeze(mob/living/carbon/human/H, obj/item/organ/external/E, obj/item/held)
	if (!H.unEquip(held))
		to_chat(H, SPAN_DANGER("Your [E.name] jerks!"))
		return
	H.visible_message(SPAN_DANGER("[H]'s [E.name] snaps forward and hurls \the [held]!"), SPAN_DANGER("Your [E.name] snaps forward and hurls \the [held]!"))
	playsound(H, 'sound/weapons/punchmiss.ogg', 50, TRUE)
	held.dropInto(get_turf(H))
	held.throw_at(get_edge_target_turf(H, H.dir), 8, 3, H)


// ---------------------------------------------------------------------------
// HI-TIMER: Hephaestus. Действие на взломанном устройстве сработает само, когда раннера рядом уже нет.
// ---------------------------------------------------------------------------
/singleton/cyber_script/plant/timer
	name = "HI-TIMER"
	maker = "Hephaestus Industries"
	desc = "One-shot code. Leaves an order in a hacked device: what to do and in how many minutes. You may be anywhere by then."
	heat = 12
	cooldown = 4 SECONDS
	command = "timer"
	usage = "timer &lt;NID&gt;"
	hand = "hand_timer"
	hand_color = "#ff8a3a"
	asks = TRUE
	stock_max = 3
	build_work = 700
	schematic_weight = 5
	schematic_power = 35
	source = {"on "timer" NID or release(DEVICE):
  pick(action); pick(1, 3, 5, 10 min)
  sleep(that); do(action)
  // demolition crew is to be seen in the canteen at the time of detonation"}

/singleton/cyber_script/plant/timer/can_use(mob/observer/cyberspace/user, atom/target, mode)
	. = host_denial(user, target)
	if (.)
		return
	var/singleton/cyber_node/N = user.web.node_for(target)
	if (!length(N.backdoor_options(target)))
		return "[name]: that device takes no orders."

/singleton/cyber_script/plant/timer/ask(mob/observer/cyberspace/user, atom/target)
	var/singleton/cyber_node/N = user.web.node_for(target)
	user.open_petals(cyber_anchor(target), N.backdoor_options(target), hand_color, new Callback(src, PROC_REF(ask_when), user, target), TRUE)

/singleton/cyber_script/plant/timer/proc/ask_when(mob/observer/cyberspace/user, obj/target, action)
	user.close_petals()
	if (user.leaving || QDELETED(target))
		return
	user.open_petals(cyber_anchor(target), list("1 min" = "petal_op", "3 min" = "petal_op", "5 min" = "petal_op", "10 min" = "petal_op"), hand_color, new Callback(src, PROC_REF(answered), user, target, action), TRUE)

/singleton/cyber_script/plant/timer/proc/answered(mob/observer/cyberspace/user, obj/target, action, when)
	user.close_petals()
	if (!user.leaving && !QDELETED(target))
		user.run_script(src, target, "[action]|[text2num(when)]")

/singleton/cyber_script/plant/timer/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/order = splittext(mode, "|")
	var/datum/cyber_plant/order/P = new (src, list(target), user)
	P.action = order[1]
	arm(P, length(order) > 1 ? text2num(order[2]) : 0)
	planted(user, target)

/singleton/cyber_script/plant/timer/proc/arm(datum/cyber_plant/order/P, minutes)
	addtimer(new Callback(P, TYPE_PROC_REF(/datum/cyber_plant/order, go_off)), max(1, minutes) MINUTES)

/datum/cyber_plant/order
	var/action

/datum/cyber_plant/order/proc/go_off()
	if (!alive())
		return
	var/obj/O = hosts[1]
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/singleton/cyber_node/N = web.node_for(O)
	var/mob/living/owner = QDELETED(deck) ? null : deck.wearer()
	if (N && !N.is_dead(O) && online())
		cyber_malfunction_fx(O, kind.hand_color, FALSE)
		cyber_log("[kind.name] went off in \the [O]: [action].", owner, get_turf(O))
		invoke_async(N, TYPE_PROC_REF(/singleton/cyber_node, backdoor_act), O, action, owner)
	qdel(src)


// TRIPWIRE: Мародёры Горлекса. Срабатывает не по часам, а когда в отсек кто-то вошёл. Хозяина не трогает.
/singleton/cyber_script/plant/timer/wire
	name = "TRIPWIRE"
	maker = "the Gorlex Marauders"
	base = /singleton/cyber_script/plant/timer
	desc = "One-shot code. Leaves an order in a hacked device. It is carried out when somebody walks into the compartment. Ten seconds to get out."
	command = "tripwire"
	usage = "tripwire &lt;NID&gt;"
	hand_color = "#ff4a3a"
	crew = "MARAUDER TOOLS"
	cracker = "b0atswain"
	greet = "greetz: whoever opens this door"
	schematic_weight = 4
	schematic_power = 40
	source = {"on "tripwire" NID or release(DEVICE):
  pick(action); wait(10)
  first boot over the threshold: do(action)
// it knows your boots. it does not know your friends"}

/singleton/cyber_script/plant/timer/wire/ask_when(mob/observer/cyberspace/user, obj/target, action)
	answered(user, target, action, "0")

/singleton/cyber_script/plant/timer/wire/use(mob/observer/cyberspace/user, atom/target, mode)
	var/list/order = splittext(mode, "|")
	var/datum/cyber_plant/order/wire/P = new (src, list(target), user)
	P.action = order[1]
	P.set_area(get_area(target))
	planted(user, target)

/area
	var/list/cyber_wires

/datum/cyber_plant/order/wire
	var/area/room
	var/armed_at = 0

/datum/cyber_plant/order/wire/proc/set_area(area/A)
	room = A
	armed_at = world.time + CYBER_WIRE_ARM
	LAZYADD(room.cyber_wires, src)

/datum/cyber_plant/order/wire/Destroy()
	if (room)
		LAZYREMOVE(room.cyber_wires, src)
	room = null
	return ..()

/datum/cyber_plant/order/wire/proc/stepped(mob/living/carbon/human/H)
	if (world.time < armed_at || H.stat == DEAD || (!QDELETED(deck) && H == deck.wearer()))
		return
	armed_at = INFINITY
	addtimer(new Callback(src, PROC_REF(go_off)), 5)


// ---------------------------------------------------------------------------
// SERENITY MIST: Zeng-Hu. Туман из вентиляции: видно на шаг-два, лазер в нём вязнет.
// ---------------------------------------------------------------------------
/obj/effect/smoke/cyber_mist
	name = "mist"
	anchored = TRUE
	alpha = 190
	color = "#d8e8f0"
	time_to_live = CYBER_MIST_TIME
	var/conducts = FALSE

/obj/effect/smoke/cyber_mist/CanPass(atom/movable/mover, turf/target, height = 0, air_group = 0)
	if (!air_group && height)
		var/obj/item/projectile/beam/B = mover
		if (istype(B))
			B.damage = B.damage * 0.75
	return TRUE

/obj/effect/smoke/cyber_mist/storm
	name = "crackling mist"
	color = "#8fb0ff"
	conducts = TRUE

/singleton/cyber_script/protocol/mist
	name = "SERENITY MIST"
	maker = "Zeng-Hu Pharmaceuticals"
	desc = "Protocol. Needs a hacked air alarm. The vents fill the surroundings with thick white mist for forty seconds. Nobody sees past an arm's length and lasers fade in it."
	command = "mist"
	hand = "hand_mist"
	usage = "mist &lt;NID&gt;"
	title = "BREATHE OUT"
	hosts = list(/obj/machinery/alarm)
	host_name = "an air alarm"
	hand_color = "#cfe8f0"
	schematic_weight = 3
	schematic_power = 60
	source = {"/* SERENITY MIST - spa and hospice line, one-shot.
 *   mist <NID>        hacked air alarm
 * Humidifiers of the compartment at full output for forty seconds.
 * Harmless. Clients report calm, then bruises. Do not run.
 */
while (t < 40) vents->emit(H2O, fine);"}
	var/mist_type = /obj/effect/smoke/cyber_mist

/singleton/cyber_script/protocol/mist/fire(obj/O, turf/T, area/A)
	playsound(T, 'sound/effects/smoke.ogg', 70, FALSE)
	for (var/turf/simulated/F in range(CYBER_MIST_RADIUS, T))
		// через клетку: облако и так шире тайла, а игре вдвое легче
		if (F.density || F.loc != A || (F.x + F.y) % 2)
			continue
		addtimer(new Callback(src, PROC_REF(puff), F), 1 + get_dist(F, T) * 2)

/singleton/cyber_script/protocol/mist/proc/puff(turf/F)
	new mist_type(F)

/singleton/cyber_script/protocol/mist/storm
	name = "GRIDSTORM"
	maker = "SeptEnergo"
	base = /singleton/cyber_script/protocol/mist
	desc = "Protocol. Needs a hacked air alarm. Forty seconds of mist that conducts. Shock one person in it and everybody in it is shocked."
	command = "gridstorm"
	usage = "gridstorm &lt;NID&gt;"
	title = "MIND THE GAP"
	hand_color = "#7f9cff"
	mist_type = /obj/effect/smoke/cyber_mist/storm
	schematic_weight = 2
	source = {"/* GRIDSTORM - insulation test, one-shot.
 *   gridstorm <NID>   hacked air alarm
 * Ionised mist, 40 s. Any current that finds one body finds all of them.
 * Supplies no current of its own. Bring yours.
 */
mist->resistance = 0;"}

/singleton/cyber_script/protocol/mist/storm/puff(turf/F)
	..()
	if (prob(12))
		playsound(F, 'sound/effects/sparks1.ogg', 15, TRUE)

/proc/cyber_conducts(turf/T)
	if (!T)
		return FALSE
	for (var/obj/effect/smoke/cyber_mist/M in range(1, T))
		if (M.conducts && M.opacity)
			return TRUE
	return FALSE

/// Ток нашёл в тумане одного -- нашёл всех. Второй раз по цепочке не идёт.
/proc/cyber_mist_shock(turf/T, power, mob/living/first)
	var/static/busy = FALSE
	if (busy || power < 2 || !cyber_conducts(T))
		return
	busy = TRUE
	for (var/mob/living/carbon/human/H in GLOB.alive_mobs)
		if (H == first || H.z != T.z || !isturf(H.loc) || get_dist(H, T) > CYBER_MIST_RADIUS * 2 || get_area(H) != T.loc || !cyber_conducts(H.loc))
			continue
		T.Beam(H, "b_beam", time = 5)
		H.electrocute_act(round(power * 0.6), T)
		H.Weaken(2)
	busy = FALSE

/mob/living/carbon/human/electrocute_act(shock_damage, obj/source, base_siemens_coeff = 1.0, def_zone = null)
	. = ..()
	if (.)
		cyber_mist_shock(get_turf(src), shock_damage, src)


// ---------------------------------------------------------------------------
// EMCON: Флот ЦПСС. Радиомолчание: ни голос, ни выстрел, ни рация из отсека не выходят. Внутрь слышно как обычно.
// ---------------------------------------------------------------------------
/area
	/// до какого времени отсек нем снаружи; до какого его слушают интеркомы палубы
	var/cyber_mute_until = 0
	var/cyber_mic_until = 0

/// Есть ли на корабле хоть один немой отсек: иначе каждый звук игры проверялся бы зря.
var/global/cyber_any_mute = 0

/proc/cyber_muted(atom/A)
	if (world.time >= cyber_any_mute)
		return null
	var/area/R = get_area(A)
	return (R && R.cyber_mute_until > world.time) ? R : null

/singleton/cyber_script/protocol/emcon
	name = "EMCON"
	maker = "SCG Fleet"
	desc = "Protocol. Needs a hacked APC. For thirty seconds no sound leaves the compartment: no voice, no shot, no radio."
	command = "emcon"
	hand = "hand_mute"
	usage = "emcon &lt;NID&gt;"
	title = "SILENCE ON DECK"
	hand_color = "#6aa8ff"
	schematic_weight = 3
	schematic_power = 65
	source = {"/* EMCON - emission control, one-shot. FLEET USE ONLY.
 *   emcon <NID>       hacked APC
 * 30 s. Nothing audible or transmitted leaves the compartment.
 * Traffic inbound is unaffected. Personnel inside are not notified.
 */
out = NULL; sleep(30); out = stdout;"}

/singleton/cyber_script/protocol/emcon/fire(obj/O, turf/T, area/A)
	A.cyber_mute_until = world.time + CYBER_MUTE_TIME
	cyber_any_mute = max(cyber_any_mute, A.cyber_mute_until)

/mob/hear_say(message, verb = "says", datum/language/language, alt_name, italics, mob/speaker, sound/speech_sound, sound_vol)
	var/area/R = speaker ? cyber_muted(speaker) : null
	if (R && get_area(src) != R)
		return
	return ..()

/mob/playsound_local(turf/turf_source, soundin, vol as num, vary, frequency, falloff, is_global, extrarange)
	var/area/R = isturf(turf_source) ? cyber_muted(turf_source) : null
	if (R && get_area(src) != R)
		return
	return ..()

/// Игроки снаружи немого отсека.
/proc/cyber_outside(area/R)
	. = list()
	for (var/mob/M in GLOB.player_list)
		if (get_area(M) != R)
			. += M

/atom/audible_message(message, deaf_message, hearing_distance = world.view, checkghosts = null, list/exclude_objs = null, list/exclude_mobs = null, runemessage = -1)
	var/area/R = cyber_muted(src)
	if (R)
		exclude_mobs = (exclude_mobs || list()) | cyber_outside(R)
	return ..(message, deaf_message, hearing_distance, checkghosts, exclude_objs, exclude_mobs, runemessage)

/mob/audible_message(message, self_message, deaf_message, hearing_distance = world.view, checkghosts = null, narrate = FALSE, list/exclude_objs = null, list/exclude_mobs = null, runemessage = -1)
	var/area/R = cyber_muted(src)
	if (R)
		exclude_mobs = (exclude_mobs || list()) | cyber_outside(R)
	return ..(message, self_message, deaf_message, hearing_distance, checkghosts, narrate, exclude_objs, exclude_mobs, runemessage)

/obj/item/device/radio/talk_into(mob/living/M, message, channel, verb = "says", datum/language/speaking = null)
	if (cyber_muted(src) || (M && cyber_muted(M)))
		if (loc == M)
			to_chat(M, SPAN_WARNING("\The [src] clicks. Nobody answers."))
		return FALSE
	return ..()


// ---------------------------------------------------------------------------
// OPEN MIC: Astro Media. Всё, что говорят в отсеке, звучит из интеркомов палубы.
// ---------------------------------------------------------------------------
/singleton/cyber_script/protocol/emcon/mic
	name = "OPEN MIC"
	maker = "Astro Media-Journalism"
	base = /singleton/cyber_script/protocol/emcon
	desc = "Protocol. Needs a hacked intercom. For a minute every word said around it comes out of every intercom of the deck."
	command = "openmic"
	usage = "openmic &lt;NID&gt;"
	title = "YOU ARE ON AIR"
	hosts = list(/obj/item/device/radio/intercom)
	host_name = "an intercom"
	hand_color = "#ffe04a"
	schematic_weight = 2
	source = {"/* OPEN MIC - outside broadcast, one-shot.
 *   openmic <NID>     hacked intercom
 * 60 s. The room goes live to every speaker on the deck.
 * Guests need not be told. Legal has been told not to ask.
 */
while (on_air) foreach (speaker on deck) speaker << room;"}

/area
	/// динамики палубы, пока отсек в эфире
	var/list/cyber_speakers

/singleton/cyber_script/protocol/emcon/mic/fire(obj/O, turf/T, area/A)
	A.cyber_mic_until = world.time + CYBER_MIC_TIME
	A.cyber_speakers = list()
	for (var/obj/item/device/radio/intercom/I in GLOB.listening_objects)
		if (I.z == T.z && isturf(I.loc) && get_area(I) != A)
			A.cyber_speakers += I
	addtimer(new Callback(src, PROC_REF(off_air), A), CYBER_MIC_TIME + 1)

/singleton/cyber_script/protocol/emcon/mic/proc/off_air(area/A)
	if (world.time >= A.cyber_mic_until)
		A.cyber_speakers = null

/mob/living/carbon/human/handle_message_mode(message_mode, message, verb, speaking, used_radios, alt_name)
	. = ..()
	var/area/A = get_area(src)
	if (!A || A.cyber_mic_until <= world.time || cyber_muted(src))
		return
	var/datum/language/L = speaking
	if (istype(L) && (L.flags & (SIGNLANG | NONVERBAL)))
		return
	cyber_on_air(A, message, verb, L)

/mob/living/carbon/human/proc/cyber_on_air(area/A, message, verb, datum/language/L)
	set waitfor = FALSE
	var/voice = GetVoice()
	for (var/mob/M in GLOB.player_list)
		if (M.z != z || get_area(M) == A || isghost(M))
			continue
		var/area/there = get_area(M)
		for (var/obj/item/device/radio/intercom/I in A.cyber_speakers)
			if (get_area(I) != there || get_dist(M, I) > CYBER_MIC_RANGE || !I.on)
				continue
			M.hear_radio(message, verb, L, "<span class='radio'><b>\[[I.name]\]</b> <span class='name'>", "</span> <span class='message'>", "</span></span>", src, 0, voice)
			break

#undef CYBER_TIE_STEP
#undef CYBER_TIE_SETTLE
#undef CYBER_PLANT_MAX
#undef CYBER_CLENCH_TIME
#undef CYBER_WIRE_ARM
#undef CYBER_MIST_TIME
#undef CYBER_MIST_RADIUS
#undef CYBER_MUTE_TIME
#undef CYBER_MIC_TIME
#undef CYBER_MIC_RANGE
