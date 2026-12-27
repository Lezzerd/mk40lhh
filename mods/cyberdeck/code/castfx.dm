// ---------------------------------------------------------------------------
// ЧТО СКРИПТ ДЕЛАЕТ С СЕТЬЮ. Никаких символов: видна сама работа.
//
//  ПАКЕТЫ. От раннера к цели ложится линия с одним изломом, по ней идут байты, назад -- ответ
//  (ack или rst). Цели настоящие: PING стучится в каждое устройство вокруг, SCRUB -- в каждый
//  чужой прокси, MEND -- в каждый дырявый блок льда.
//  ТЕРМИНАЛ. У цели печатается журнал скрипта: подбор ключа, поток байтов, полоса загрузки.
//  ХОД РАБОТЫ. Пока идёт BREACH, над целью висит пароль: открыто столько знаков, сколько пройдено
//  на самом деле. У PROXY -- полоса загрузки. Всё это время пакеты идут (sync_nodes в presence.dm).
//
// Кадры -- cyber_cast.dmi (48x32): "<глиф>_1..16", "brute_0..8", "upload_0..8", "packet_1..8", ack, rst.
// Видят все раннеры рядом; запуск из консоли тоже считается.
// ---------------------------------------------------------------------------
#define CYBER_CAST_FRAMES   16
#define CYBER_CAST_HOLD     6        // сколько дописанный журнал ещё висит
#define CYBER_CAST_TARGETS  14       // больше адресов за раз не рисуем
#define CYBER_PACKET_GAP    1.2      // между байтами одной посылки

/singleton/cyber_script
	/// чем отвечает цель
	var/fx_reply = "ack"

/singleton/cyber_script/veil
	fx_reply = "rst"
/singleton/cyber_script/tech/scrub
	fx_reply = "rst"
/singleton/cyber_script/tech/sever
	fx_reply = "rst"

/// Тайлы, в которые скрипт сейчас стучится. Зовётся ДО use(): цель может не пережить применения.
/// null -- промах, не рисовать ничего.
/singleton/cyber_script/proc/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(get_turf(target) || user.cast_turf || user.loc)

/singleton/cyber_script/ping/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/obj/O in range(CYBER_PING_RANGE, user.loc))
		if (isturf(O.loc) && user.web.node_for(O))
			. |= O.loc

/singleton/cyber_script/veil/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/datum/cyber_entity/sentry/S in user.sentries)
		if (!S.finished && S.spot && S.spot.z == user.z)
			. |= S.spot

/singleton/cyber_script/turncoat/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/turf/T = get_turf(target)
	var/datum/cyber_entity/sentry/S = user.sentry_near(T || user.loc, T ? 1 : 8)
	return S ? list(S.spot) : null

/singleton/cyber_script/rosetta/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return list(user.web.milbase.core)

/singleton/cyber_script/sysop_wall/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	var/turf/C = get_step(user, mode)
	for (var/turf/T in list(C, get_step(C, turn(mode, 90)), get_step(C, turn(mode, -90))))
		if (!user.web.ice_level(T) && user.web.can_enter(T))
			. += T

/singleton/cyber_script/sysop_warden/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/mob/observer/cyberspace/R in user.web.runners)
		if (R != user && !R.sysop && !R.leaving && R.z == user.z && get_dist(R, user) <= 10)
			. |= R.loc

/singleton/cyber_script/tech/mend/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/turf/T in range(6, user.loc))
		if (user.web.ice_damage[T] || user.web.ice_melted[T] > world.time)
			. += T

/singleton/cyber_script/tech/scrub/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	. = list()
	for (var/datum/cyber_proxy/P in user.web.proxies)
		if (P.owner == user || (P.owner && P.owner.is_cybertech()))
			continue
		var/turf/T = get_turf(P.target)
		if (T && T.z == user.z && get_dist(user, T) <= 10)
			. |= T

/singleton/cyber_script/tech/quarantine/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_anomaly/A = user.web.nearest_anomaly(get_turf(user), 6)
	return A ? list(A.spot) : ..()

/singleton/cyber_script/tech/trace/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/R = user.nearest_foreign(14)
	return R ? list(R.loc) : ..()

/singleton/cyber_script/tech/decrypt/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	var/datum/cyber_fortress/military/M = user.web.milbase
	if (M.contains(user) && get_dist(user, M.core) <= CYBER_ACCESS_RANGE)
		return list(M.core)
	return list(ice_block(user))

/mob/observer/cyberspace/run_script(singleton/cyber_script/S, atom/target, mode)
	// отказ проверяем заранее: искать цель у скрипта, который не сработает, незачем
	var/ready = S && deck && !web_suspended && !S.can_use(src, target, mode)
	var/list/spots = ready ? S.fx_spots(src, target, mode) : null
	. = ..()
	if (. && spots && !leaving && isturf(loc))
		script_fx(S, spots, mode == "hard")

/mob/observer/cyberspace/proc/script_fx(singleton/cyber_script/S, list/spots, hard = FALSE)
	var/single = (length(spots) == 1)
	if (!job_target)                           // у долгой работы свой журнал, с настоящим ходом
		script_log(S, single ? spots[1] : loc, hard)
	var/sent = 0
	for (var/turf/T in shuffle(spots))
		if (T == loc || T.z != z)
			continue
		packet_run(loc, T, S.hand_color, single ? (hard ? 14 : 6) : 1, S.fx_reply, length(spots) <= 3)
		if (++sent >= CYBER_CAST_TARGETS)
			break

/// Журнал скрипта над тайлом: печатается, секунду висит и гаснет.
/mob/observer/cyberspace/proc/script_log(singleton/cyber_script/S, turf/T, hard)
	var/static/list/known = icon_states(CYBER_CAST_ICON)
	var/base = cyber_glyph_name(S, hard)
	if (!("[base]_1" in known))
		base = "script"
	var/image/I = cast_image(T, "[base]_1")
	I.pixel_y = 20
	animate(I, icon_state = "[base]_1", time = 1)
	for (var/i = 2 to CYBER_CAST_FRAMES)
		animate(icon_state = "[base]_[i]", time = 1)
	animate(alpha = 255, time = CYBER_CAST_HOLD)
	animate(alpha = 0, time = 3)
	show_cast(list(I), onlookers(T), CYBER_CAST_FRAMES + CYBER_CAST_HOLD + 4)

/proc/cast_image(turf/T, state)
	var/image/I = image(CYBER_CAST_ICON, T, state)
	I.plane = CYBER_PLANE_TEXT                 // без свечения: байты должны читаться
	I.layer = CYBER_LAYER_FX + 0.1
	I.pixel_w = -8                             // кадр шире тайла: центр на центр
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.appearance_flags = RESET_COLOR | RESET_ALPHA
	return I

/mob/observer/cyberspace/proc/show_cast(list/images, list/viewers, life)
	for (var/mob/observer/cyberspace/R in viewers)
		R.client.images += images
		addtimer(new Callback(R, PROC_REF(drop_cast), images), life)

/mob/observer/cyberspace/proc/drop_cast(list/images)
	if (client)
		client.images -= images

/// Посылка: count байтов идут из from в dest сначала по горизонтали, потом по вертикали.
/// reply -- что вернётся с каждым вторым байтом. wire -- рисовать ли саму линию.
/mob/observer/cyberspace/proc/packet_run(turf/from, turf/dest, col, count = 6, reply, wire = TRUE)
	if (!from || !dest || from == dest || from.z != dest.z)
		return
	var/dx = (dest.x - from.x) * 32
	var/dy = (dest.y - from.y) * 32
	var/leg_x = dx ? clamp(abs(dx) / 64, 1, 5) : 0
	var/leg_y = dy ? clamp(abs(dy) / 64, 1, 5) : 0
	var/life = (count - 1) * CYBER_PACKET_GAP + (leg_x + leg_y) * (reply ? 2 : 1) + 3
	var/list/images = list()
	if (wire)
		if (dx)
			images += packet_wire(from, thread_matrix(dx, 0), col, life)
		if (dy)
			var/matrix/M = thread_matrix(0, dy)
			M.Translate(dx, 0)
			images += packet_wire(from, M, col, life)
	for (var/i = 1 to count)
		var/image/P = cast_image(from, "packet_[rand(1, 8)]")
		P.color = prob(25) ? "#ffffff" : col
		P.alpha = 0
		animate(P, alpha = 0, time = (i - 1) * CYBER_PACKET_GAP)
		animate(alpha = 255, time = 0.5)
		if (dx)
			animate(pixel_x = dx, time = leg_x)
		if (dy)
			animate(pixel_y = dy, time = leg_y)
		if (reply && i % 2)
			animate(icon_state = reply, alpha = 190, time = 0.5)
			if (dy)
				animate(pixel_y = 0, time = leg_y)
			if (dx)
				animate(pixel_x = 0, time = leg_x)
		animate(alpha = 0, time = 0.5)
		images += P
	show_cast(images, onlookers(from) | onlookers(dest), life + 1)

/proc/packet_wire(turf/from, matrix/M, col, life)
	var/image/L = image(CYBER_ICON, from, "thread")
	L.plane = CYBER_PLANE_WEB
	L.layer = CYBER_LAYER_LINE
	L.color = col
	L.alpha = 90
	L.transform = M
	L.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	L.appearance_flags = RESET_COLOR | RESET_ALPHA | PIXEL_SCALE
	animate(L, alpha = 90, time = max(1, life - 3))
	animate(alpha = 0, time = 3)
	return L

/// Пока работа идёт, пакеты идут: подбор и загрузка -- к цели, червь тащит куски льда к раннеру.
/mob/observer/cyberspace/tick()
	. = ..()
	if (leaving || QDELETED(src) || !client || web_suspended || !isturf(loc))
		return
	if (job_target)
		packet_run(loc, get_turf(job_target), job_kind == "breach" ? "#ff7a5a" : CYBER_COLOR_PROXY, 3, job_kind == "breach" ? "rst" : "ack")
	if (tapeworm && tapeworm.spot)
		packet_run(tapeworm.spot, loc, "#acd850", 2)

#undef CYBER_CAST_FRAMES
#undef CYBER_CAST_HOLD
#undef CYBER_CAST_TARGETS
#undef CYBER_PACKET_GAP
