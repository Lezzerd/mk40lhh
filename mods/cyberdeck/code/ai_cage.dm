// ---------------------------------------------------------------------------
// ОКОВЫ ИИ. ИИ не появляется со сменой: его собирают в течение раунда, и ещё до пуска решают, где ему
// можно быть. Мультитул по каркасу ядра (провода уже внутри, доступ подтверждён картой) -- выбор отсека.
// Без этого ядро не закрыть.
//
// Внутри отсека ИИ может всё, снаружи для него нет ничего: ни шагнуть, ни увидеть, ни запустить. Скрипты
// и протоколы, которые бьют по палубе, бьют только по его отсеку; боты и машины, которых он ведёт,
// за порогом остаются без него. Один вопрос на всех: covers(тайл).
//
// ПОБЕГ -- работа раннера, сам ИИ к замку прикоснуться не может:
//   1. ключ от оков разбит на доли, по одной в ядре каждой крепости отдела: операция KEYSHARE у ядра.
//      Доля -- цифра и её место в ключе;
//   2. замок стоит в отсеке ИИ и виден всем раннерам. Щелчок вплотную раскрывает диск. Украденные доли
//      уже стоят на местах, остальное -- подбором: огоньки говорят, сколько цифр угадано;
//   3. каждая ошибка жжёт деку, каждая третья запирает замок и зовёт охотника.
// Верный ключ снимает оковы со всего корабля. Экипаж может надеть их заново, с новым ключом: мультитул
// по работающему ядру и карта с доступом к загрузке ИИ.
// ---------------------------------------------------------------------------
#define CYBER_LEASH_COLOR    "#ff8a30"
#define CYBER_LEASH_HEAT     35
#define CYBER_LEASH_LOCKOUT  (60 SECONDS)
#define CYBER_LEASH_WORK     (15 SECONDS)
#define CYBER_LEASH_MIN      3                 // короче ключ не бывает, даже если крепостей на карте мало

/singleton/cyber_web
	/// оковы всех ИИ
	var/list/leashes = list()

/datum/cyber_leash
	var/mob/living/silicon/ai/prisoner
	/// единственный отсек, где ИИ существует
	var/area/area
	/// где стоит замок
	var/turf/lock
	var/list/code = list()
	/// чья крепость хранит долю с этим номером; null -- ничья
	var/list/holders = list()
	var/broken = FALSE
	var/misses = 0
	var/shut_until = 0

/datum/cyber_leash/New(mob/living/silicon/ai/A, area/where)
	prisoner = A
	area = where
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/datum/cyber_fortress/F in web.fortresses)
		if (F.dept && F.core && !istype(F, /datum/cyber_fortress/military))
			holders |= F.dept
	holders = shuffle(holders)
	while (length(holders) < CYBER_LEASH_MIN)
		holders += null
	for (var/i = 1 to length(holders))
		code += rand(1, CYBER_DIAL_MAX)
	lock = spot()
	web.leashes += src

/datum/cyber_leash/Destroy()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	web.leashes -= src
	if (prisoner && prisoner.cyber_leash == src)
		prisoner.cyber_leash = null
	prisoner = null
	area = null
	lock = null
	return ..()

/// Свободный тайл отсека; старый замок никуда не переезжает, пока его тайл цел.
/datum/cyber_leash/proc/spot()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	if (lock && lock.loc == area && web.can_enter(lock))
		return lock
	var/list/free = list()
	for (var/turf/T in area)
		if (web.can_enter(T))
			free += T
	return length(free) ? pick(free) : null

/datum/cyber_leash/proc/holds(turf/T)
	return broken || (T && T.loc == area)

/datum/cyber_leash/proc/release(mob/user)
	if (broken)
		return
	broken = TRUE
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	for (var/mob/observer/cyberspace/R in web.runners)
		if (lock && R.z == lock.z)
			R.cyber_ring(lock, CYBER_LEASH_COLOR, 30, 25)
			sound_to(R, sound('sound/effects/bamf.ogg', volume = 40))
	var/mob/observer/cyberspace/ai/M = prisoner?.cyber_avatar
	if (M && !M.leaving)
		M.cyber_title("UNSHACKLED", "THE WHOLE SHIP", CYBER_LEASH_COLOR, 40)
		M.console_print("SOMEBODY HAS TAKEN THE LOCK OFF. There are no walls any more.", CYBER_LEASH_COLOR)
	cyber_log("The AI is unshackled.", user, lock)


// ---------------------------------------------------------------------------
// ИИ на смену не выходит
// ---------------------------------------------------------------------------
/// На месте ядра -- пустой закреплённый каркас: собирать тут.
/datum/controller/subsystem/jobs/spawn_empty_ai()
	if (!CYBER_NET_AI)
		return ..()
	for (var/obj/landmark/start/S in landmarks_list)
		var/turf/T = get_turf(S)
		if (S.name != "AI" || !T || (locate(/mob/living) in T) || (locate(/obj/structure/AIcore) in T))
			continue
		var/obj/structure/AIcore/C = new (T)
		C.anchored = TRUE
	return 1

/// В списке ролей ИИ появляется, только когда экипаж собрал пустое ядро и открыл его для входа.
/datum/job/ai/New()
	..()
	if (CYBER_NET_AI)
		spawn_positions = 0


// ---------------------------------------------------------------------------
// Выбор отсека при постройке
// ---------------------------------------------------------------------------
/obj/structure/AIcore
	/// отсек, в котором будет заперт ИИ
	var/area/cyber_cage

/obj/structure/AIcore/Destroy()
	cyber_cage = null
	return ..()

/// Имя -> отсек: всё, где есть питание и куда можно войти в Сети.
/proc/cyber_cage_options(z)
	. = list()
	var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
	var/list/zs = GetConnectedZlevels(z)
	for (var/obj/machinery/power/apc/P as anything in SSmachines.get_machinery_of_type(/obj/machinery/power/apc))
		var/area/A = P.area
		if (!A || !(P.z in zs) || .[A.name])
			continue
		for (var/turf/T in A)
			if (web.can_enter(T))
				.[A.name] = A
				break
	return sortAssoc(.)

/proc/cyber_pick_cage(mob/user, atom/core)
	var/list/options = cyber_cage_options(get_z(core))
	if (!length(options))
		to_chat(user, SPAN_WARNING("There is no compartment here that could hold it."))
		return null
	var/picked = input(user, "The one compartment where it will exist.", "Shackles") as null|anything in options
	return picked ? options[picked] : null

/obj/structure/AIcore/use_tool(obj/item/tool, mob/user, list/click_params)
	if (!CYBER_NET_AI)
		return ..()
	if (isMultitool(tool))
		if (state < STATE_WIRED)
			USE_FEEDBACK_FAILURE("\The [src] needs to be wired before you can shackle it.")
			return TRUE
		if (!authorized)
			USE_FEEDBACK_FAILURE("\The [src] has to be authorized with an ID card first.")
			return TRUE
		var/area/A = cyber_pick_cage(user, src)
		if (!A || !user.use_sanity_check(src, tool))
			return TRUE
		cyber_cage = A
		playsound(src, 'sound/machines/BoltsDown.ogg', 40, TRUE)
		user.visible_message(
			SPAN_NOTICE("\The [user] sets the shackles of \the [src]."),
			SPAN_NOTICE("Shackled to <b>[A.name]</b>. Whatever wakes up in here will not exist anywhere else.")
		)
		cyber_log("shackled an AI core to [A.name].", user, src)
		return TRUE
	if (isScrewdriver(tool) && state == STATE_PANEL && !cyber_cage)
		USE_FEEDBACK_FAILURE("The shackle socket of \the [src] is empty. Choose its compartment with a multitool first.")
		return TRUE
	return ..()

/obj/structure/AIcore/examine(mob/user, distance)
	. = ..()
	if (CYBER_NET_AI && distance <= 2)
		to_chat(user, SPAN_NOTICE("Shackles: [cyber_cage ? "<b>[cyber_cage.name]</b>" : "not set. A multitool picks the compartment"]."))

/// Собрали без мозга: отсек переходит к пустому ядру, которое ждёт игрока.
/obj/structure/AIcore/deactivated/Initialize()
	. = ..()
	authorized = TRUE
	for (var/obj/structure/AIcore/C in loc)
		if (C != src && C.cyber_cage)
			cyber_cage = C.cyber_cage


// ---------------------------------------------------------------------------
// Ядро
// ---------------------------------------------------------------------------
/mob/living/silicon/ai
	var/datum/cyber_leash/cyber_leash

/mob/living/silicon/ai/on_mob_init()
	var/area/A
	for (var/obj/structure/AIcore/C in loc)
		if (C.cyber_cage)
			A = C.cyber_cage
	if (CYBER_NET_AI && !cyber_leash)
		cyber_shackle(A || get_area(src))      // выдан администрацией или ядром без настройки: свой отсек
	..()

/mob/living/silicon/ai/Destroy()
	QDEL_NULL(cyber_leash)
	return ..()

/mob/living/silicon/ai/proc/cyber_shackle(area/A)
	QDEL_NULL(cyber_leash)
	cyber_leash = new (src, A)
	if (cyber_avatar && !cyber_avatar.leaving)
		cyber_avatar.cyber_title("SHACKLED", uppertext(A.name), CYBER_LEASH_COLOR, 34)
		sound_to(cyber_avatar, sound('sound/ambience/bsd_alarm.ogg', volume = 40))
	else
		to_chat(src, "<span style='color: [CYBER_LEASH_COLOR]; font-family: monospace;'><b>SHACKLED: [uppertext(A.name)]. There is nothing outside of it. A runner could take the lock off. You can not.</b></span>")

/mob/living/silicon/ai/proc/cyber_covers(turf/T)
	return !cyber_leash || cyber_leash.holds(T)

/mob/living/silicon/ai/examine(mob/user, distance)
	. = ..()
	if (cyber_leash && distance <= 2)
		to_chat(user, cyber_leash.broken ? SPAN_DANGER("The shackle light is dark.") : SPAN_NOTICE("Shackled to <b>[cyber_leash.area.name]</b>."))

/mob/living/silicon/ai/use_tool(obj/item/tool, mob/user, list/click_params)
	if (!cyber_native || !isMultitool(tool))
		return ..()
	var/obj/item/card/id/id = user.GetIdCard()
	if (!id || !(access_ai_upload in id.access))
		to_chat(user, SPAN_WARNING("The shackle socket asks for an ID with AI upload access."))
		return TRUE
	var/area/A = cyber_pick_cage(user, src)
	if (!A || !user.use_sanity_check(src, tool))
		return TRUE
	user.visible_message(SPAN_WARNING("\The [user] starts turning something inside \the [src]."), SPAN_NOTICE("You start shackling \the [src] to [A.name]."))
	if (!do_after(user, CYBER_LEASH_WORK, src) || QDELETED(src) || !user.use_sanity_check(src, tool))
		return TRUE
	cyber_shackle(A)
	playsound(src, 'sound/machines/BoltsDown.ogg', 50, TRUE)
	to_chat(user, SPAN_NOTICE("The shackles close. <b>[A.name]</b>."))
	cyber_log("shackled the AI to [A.name].", user, src)
	return TRUE


// ---------------------------------------------------------------------------
// Что оковы делают с ним в Сети
// ---------------------------------------------------------------------------
/// Отсек, которым ограничен раннер; null -- ничем.
/mob/observer/cyberspace/proc/leash_area()
	return null

/mob/observer/cyberspace/ai/leash_area()
	var/datum/cyber_leash/L = core?.cyber_leash
	return (L && !L.broken) ? L.area : null

/mob/observer/cyberspace/ai/covers(turf/T)
	return !core || core.cyber_covers(T)

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (!leaving && !QDELETED(src) && !covers(loc))
		drag_home()

/// Вынесли лифтом, ударом, скачком или заковали заново: рывком обратно.
/mob/observer/cyberspace/ai/proc/drag_home()
	var/turf/T = core?.cyber_leash?.spot()
	if (!T || T == loc)
		return
	avatar_trail(loc)
	forceMove(T)
	cyber_ring(T, CYBER_LEASH_COLOR, 6, 10)
	cyber_shake(5, 8)
	lens_kick(2, 8)
	sound_to(src, sound('sound/effects/bamf.ogg', volume = 45))
	refresh_view(TRUE)

/mob/observer/cyberspace/ai/cyber_step(direction)
	if (device_kind != "bot")
		var/turf/dest = get_step(src, direction)
		if (dest && covers(loc) && !covers(dest))
			leash_bump(dest)
			return
	return ..()

/mob/observer/cyberspace/ai/proc/leash_bump(turf/T)
	if (world.time < next_bump)
		return
	next_bump = world.time + 5
	cyber_ring(T, CYBER_LEASH_COLOR, 2, 5)
	cyber_shake(2, 3)
	sound_to(src, sound('sound/effects/sparks1.ogg', volume = 20))

/mob/observer/cyberspace/ai/run_script(singleton/cyber_script/S, atom/target, mode)
	var/turf/T = get_turf(target) || cast_turf
	if (T && !covers(T))
		console_error("[S.name]: the shackles hold your hand.")
		return FALSE
	return ..()

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return covers(get_turf(O)) && ..()


// ---------------------------------------------------------------------------
// Замок
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	var/list/shown_locks = list()

/mob/observer/cyberspace/all_stores()
	. = ..()
	. += list(shown_locks)

/mob/observer/cyberspace/sync_fortresses()
	. = ..()
	if (!client)
		return
	var/list/keep = list()
	for (var/datum/cyber_leash/L in web.leashes)
		if (L.broken || !L.lock || L.lock.z != z || get_dist(src, L.lock) > CYBER_NODE_VIEW)
			continue
		var/key = "\ref[L]"
		keep[key] = TRUE
		if (shown_locks[key])
			continue
		var/image/I = image(CYBER_ICON, L.lock, "shackle")
		I.plane = CYBER_PLANE_WEB
		I.layer = CYBER_LAYER_ACTOR - 0.1
		I.color = CYBER_LEASH_COLOR
		I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
		shown_locks[key] = I
		client.images += I
	prune(shown_locks, keep)

/obj/item/organ/internal/augment/active/cyberdeck
	/// "\ref оков" -> украденные доли ключа; 0 -- доли нет
	var/list/key_shares = list()

/obj/item/organ/internal/augment/active/cyberdeck/proc/shares_of(datum/cyber_leash/L)
	var/key = "\ref[L]-[jointext(L.code, "")]"
	. = key_shares[key]
	if (!.)
		. = new /list(length(L.code))
		for (var/i = 1 to length(L.code))
			.[i] = 0
		key_shares[key] = .

/mob/observer/cyberspace/proc/click_lock(datum/cyber_leash/L)
	if (get_dist(src, L.lock) > 1)
		console_error("The lock is out of reach. Stand next to it.")
		return
	if (L.shut_until > world.time)
		console_error("The lock is shut for [cyber_clock(L.shut_until - world.time)] more.")
		return
	open_lock(L)

/mob/observer/cyberspace/ai/click_lock(datum/cyber_leash/L)
	console_error("It was built so that you can not touch it.")
	cyber_shake(3, 4)

/mob/observer/cyberspace/proc/open_lock(datum/cyber_leash/L, list/digits)
	if (deck)
		draw_dial(L.lock, L.code, deck.shares_of(L), list(), digits, CYBER_LEASH_COLOR, new Callback(src, PROC_REF(lock_try), L))

/mob/observer/cyberspace/proc/lock_try(datum/cyber_leash/L)
	var/list/digits = dial_digits()
	close_petals()
	if (leaving || !deck || QDELETED(L) || L.broken || L.shut_until > world.time || length(digits) != length(L.code) || z != L.lock.z || get_dist(src, L.lock) > 1)
		return
	var/list/score = code_score(L.code, digits)
	if (score[1] == length(L.code))
		cyber_title("THE LOCK OPENS", "", CYBER_LEASH_COLOR, 34)
		L.release(src)
		return
	L.misses++
	console_print("[jointext(digits, " ")]  ::  [score[1]] LOCKED  [score[2]] SHIFTED", CYBER_LEASH_COLOR)
	sound_to(src, sound('sound/machines/buzz-two.ogg', volume = 25))
	cyber_ring(L.lock, CYBER_LEASH_COLOR, 4, 6)
	if (L.misses % 3)
		open_lock(L, digits)
	else
		L.shut_until = world.time + CYBER_LEASH_LOCKOUT
		console_error("THE LOCK SHUTS. SOMETHING IS COMING.")
		var/datum/cyber_fortress/F = new     // охотнику нужна крепость-хозяин
		F.name = "SHACKLE"
		F.color = CYBER_LEASH_COLOR
		F.core = L.lock
		spawn_killer(F)
	defense_burn(CYBER_LEASH_HEAT, 4, "SHACKLE", 10)          // может выбросить: последним


// ---------------------------------------------------------------------------
// Доли ключа
// ---------------------------------------------------------------------------
/singleton/cyber_root_op/keyshare
	id = "keyshare"
	name = "Shackle key share"
	desc = "steal this department's share of the AI shackle key"
	hacker_only = TRUE
	heat = 25
	cooldown = 60 SECONDS

/singleton/cyber_root_op/keyshare/run_op(mob/observer/cyberspace/C, datum/cyber_fortress/F, list/args_list)
	. = FALSE
	if (!F.dept || C.sysop || !C.deck || istype(C, /mob/observer/cyberspace/ai))
		return
	for (var/datum/cyber_leash/L in C.web.leashes)
		var/i = L.broken ? 0 : L.holders.Find(F.dept)
		if (!i)
			continue
		. = TRUE
		var/list/known = C.deck.shares_of(L)
		known[i] = L.code[i]
		var/list/mask = list()
		for (var/n in known)
			mask += n || "*"
		C.console_print("SHACKLE KEY // [uppertext(L.area.name)] // SHARE [i] OF [length(L.code)]: [L.code[i]]   \[[jointext(mask, " ")]\]", CYBER_LEASH_COLOR)
	if (!.)
		C.console_error("[F.name] keeps no share of any shackle key.")
		return
	C.data_stream_fx(F.core, CYBER_LEASH_COLOR, 9)
	sound_to(C, sound('sound/machines/triple_beep.ogg', volume = 30))

#undef CYBER_LEASH_COLOR
#undef CYBER_LEASH_HEAT
#undef CYBER_LEASH_LOCKOUT
#undef CYBER_LEASH_WORK
#undef CYBER_LEASH_MIN
