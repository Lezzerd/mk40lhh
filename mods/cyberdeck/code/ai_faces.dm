// ---------------------------------------------------------------------------
// ЛИЦА ИИ. Аватар -- одно существо с девятью лицами (icons/cyber_ai.dmi). Старое рассыпается по-своему
// (out_N), остаются два огонька глаз, из них собирается новое (in_N), дальше живёт цикл face_N.
//
// Когда меняются:
//  * сами -- раз в 5-9 с, по кругу без повторов, пока не показаны все девять;
//  * от своего скрипта -- лицо из ai_face скрипта (у остальных -- разлом);
//  * урон по деке -- крик; дека горячее 70% -- трое.
// Новое лицо: три состояния в dmi, номер ниже и CYBER_FACES.
// ---------------------------------------------------------------------------
#define CYBER_FACES         9
#define CYBER_FACE_PLAIN    0
#define CYBER_FACE_SCREAM   1
#define CYBER_FACE_BLIND    2
#define CYBER_FACE_SWARM    3
#define CYBER_FACE_SPLIT    4
#define CYBER_FACE_SLEEP    5
#define CYBER_FACE_SKULL    6
#define CYBER_FACE_TRIO     7
#define CYBER_FACE_HALO     8
#define CYBER_FACE_HOLD     (4 SECONDS)       // сколько держится лицо, вызванное событием

/singleton/cyber_script
	/// какое лицо надевает ИИ, запуская это
	var/ai_face = CYBER_FACE_SPLIT

/singleton/cyber_script/ping
	ai_face = CYBER_FACE_SWARM
/singleton/cyber_script/sudo
	ai_face = CYBER_FACE_PLAIN
/singleton/cyber_script/protocol
	ai_face = CYBER_FACE_HALO
/singleton/cyber_script/ai/dominion
	ai_face = CYBER_FACE_HALO
/singleton/cyber_script/ai/entropy
	ai_face = CYBER_FACE_SPLIT
/singleton/cyber_script/ai/warcry
	ai_face = CYBER_FACE_SCREAM
/singleton/cyber_script/ai/devour
	ai_face = CYBER_FACE_SKULL
/singleton/cyber_script/ai/panopticon
	ai_face = CYBER_FACE_SWARM
/singleton/cyber_script/ai/migraine
	ai_face = CYBER_FACE_BLIND
/singleton/cyber_script/ai/nightfall
	ai_face = CYBER_FACE_SLEEP
/singleton/cyber_script/protocol/ai/zeroth
	ai_face = CYBER_FACE_SKULL
/singleton/cyber_script/protocol/ai/critical
	ai_face = CYBER_FACE_SCREAM

/mob/observer/cyberspace/ai
	/// лицо, которое надето или собирается
	var/face = CYBER_FACE_SLEEP
	/// лицо, заказанное посреди перехода
	var/face_next
	/// TRUE -- идёт переход; первый начинается с появлением в Сети
	var/face_busy = TRUE
	/// раньше этого времени само лицо не сменится
	var/face_until = 0
	/// ещё не показанные в этом круге
	var/list/face_bag = list()

/// Надеть лицо и подержать его.
/mob/observer/cyberspace/ai/proc/wear_face(new_face, hold = CYBER_FACE_HOLD)
	if (leaving || QDELETED(src))
		return
	face_until = max(face_until, world.time + hold)
	if (face_busy)
		face_next = new_face
		return
	if (face == new_face)
		return
	face_busy = TRUE
	show_face("out_[face]")
	face = new_face
	addtimer(new Callback(src, PROC_REF(face_in)), CYBER_FACE_STEP)

/mob/observer/cyberspace/ai/proc/face_in()
	if (leaving || QDELETED(src))
		return
	if (!isnull(face_next))        // передумал, пока рассыпался
		face = face_next
		face_next = null
	show_face("in_[face]")
	addtimer(new Callback(src, PROC_REF(face_on)), CYBER_FACE_STEP)

/mob/observer/cyberspace/ai/proc/face_on()
	if (leaving || QDELETED(src))
		return
	show_face("face_[face]")
	face_busy = FALSE
	if (!isnull(face_next))
		var/wanted = face_next
		face_next = null
		wear_face(wanted)

/// Состояние себе и сразу всем, кто его видит: ждать их обновления нельзя, переход короче.
/mob/observer/cyberspace/ai/proc/show_face(state)
	icon_state = state
	for (var/mob/observer/cyberspace/R in web.runners + web.watchers)
		var/image/I = R.shown_actors[src]
		if (I)
			I.icon_state = state

/mob/observer/cyberspace/ai/proc/next_face()
	if (!length(face_bag))
		for (var/i = 0 to CYBER_FACES - 1)
			if (i != face)
				face_bag += i
	var/picked = pick(face_bag)
	face_bag -= picked
	return picked

/mob/observer/cyberspace/ai/tick()
	. = ..()
	if (leaving || QDELETED(src) || face_busy || world.time < face_until)
		return
	if (heat_ratio() > 0.7)
		wear_face(CYBER_FACE_TRIO)
	else
		wear_face(next_face(), rand(50, 90))

/mob/observer/cyberspace/ai/run_script(singleton/cyber_script/S, atom/target, mode)
	. = ..()
	if (.)
		wear_face(S.ai_face)

/// Чужое оружие греет его вполсилы; настоящему ЭМИ по ядру всё равно, кто он.
/mob/observer/cyberspace/ai/defense_burn(heat, damage, source, exposure = 0)
	. = ..(source == "EMP" ? heat : heat * 0.5, damage, source, exposure)
	wear_face(CYBER_FACE_SCREAM)

#undef CYBER_FACES
#undef CYBER_FACE_PLAIN
#undef CYBER_FACE_SCREAM
#undef CYBER_FACE_BLIND
#undef CYBER_FACE_SWARM
#undef CYBER_FACE_SPLIT
#undef CYBER_FACE_SLEEP
#undef CYBER_FACE_SKULL
#undef CYBER_FACE_TRIO
#undef CYBER_FACE_HALO
#undef CYBER_FACE_HOLD
