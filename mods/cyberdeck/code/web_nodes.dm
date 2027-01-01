// ---------------------------------------------------------------------------
// РЕЕСТР УЗЛОВ. Раннер видит и трогает ТОЛЬКО те объекты, для которых есть подтип
// /singleton/cyber_node. Вентиляция, грядки, автоматы и прочее сюда не попадают.
// Узлы -- это /obj (интерком, например, предмет, а не машина). Новая поддержка =
// новый подтип, без правок ядра.
// Узел виден только после PING (10 с), после соединения или если на нём прокси.
// ---------------------------------------------------------------------------
/singleton/cyber_node
	var/name = "device"
	var/desc = "A networked device."
	/// Состояние иконки в cyberweb.dmi (node_*). У узлов с NID иконки нет: вместо неё подпись.
	var/glyph = "node_generic"
	var/color = CYBER_COLOR_NODE
	var/list/machine_types = list()
	var/list/exclude_types = list()
	var/priority = 0
	/// 1-3: влияет на шанс установки прокси на этот узел
	var/security = 1
	/// Можно ли поставить на узел прокси (консоль или APC)
	var/proxy_host = FALSE


/singleton/cyber_node/proc/matches(obj/O)
	for (var/path in exclude_types)
		if (istype(O, path))
			return FALSE
	for (var/path in machine_types)
		if (istype(O, path))
			return TRUE
	return FALSE


/// Иконка узла в текущем состоянии.
/singleton/cyber_node/proc/status_state(obj/O)
	return glyph


/// Подпись вместо иконки: NID устройства в сети (мод ntnet, например AL1234), если он есть.
/// Через vars, чтобы мод собирался и без ntnet.
/singleton/cyber_node/proc/label(obj/O)
	if ("NTNet_id" in O.vars)
		var/id = O.vars["NTNet_id"]
		if (istext(id) && length(id))
			return id
	return null


/// Мёртвый узел (нет питания/сломан): виден, но тускл и недоступен.
/singleton/cyber_node/proc/is_dead(obj/O)
	var/obj/machinery/M = O
	return istype(M) && M.inoperable()


/// null -- можно работать; текст -- причина отказа.
/singleton/cyber_node/proc/denial(mob/observer/cyberspace/user, obj/O)
	return null


/// Работа с узлом после соединения. По умолчанию -- тот же путь, что у ИИ.
/singleton/cyber_node/proc/interact(mob/observer/cyberspace/user, obj/O)
	O.attack_ai(user)


/singleton/cyber_node/proc/describe(obj/O)
	var/id = label(O)
	return "[name][id ? " [id]" : ""]: [O.name]. [desc] Security rating [security]."


// ---------------------------------------------------------------------------
// ПОДТИПЫ
// ---------------------------------------------------------------------------
/singleton/cyber_node/gateway
	name = "Gateway"
	desc = "A door controller."
	glyph = "node_door"
	machine_types = list(/obj/machinery/door/airlock, /obj/machinery/door/blast)
	exclude_types = list(/obj/machinery/door/window)      // дверца на стойке -- тоже airlock, но в Сети её нет
	security = 2

/singleton/cyber_node/gateway/status_state(obj/O)
	var/obj/machinery/door/D = O
	return D.density ? "node_door" : "node_door_open"


// Камера: сессия переносит зрение раннера на камеру
/singleton/cyber_node/optic
	name = "Optic"
	desc = "A camera. A link lets you look through it."
	glyph = "node_camera"
	machine_types = list(/obj/machinery/camera)
	security = 1

/singleton/cyber_node/optic/is_dead(obj/O)
	var/obj/machinery/camera/C = O
	return !C.can_use()

/singleton/cyber_node/optic/interact(mob/observer/cyberspace/user, obj/O)
	user.start_device_session(O)


// Интерком: слух вокруг него и речь через него
/singleton/cyber_node/intercom
	name = "Intercom"
	desc = "An intercom. A link lets you hear its surroundings and speak through it."
	glyph = "node_intercom"
	machine_types = list(/obj/item/device/radio/intercom)
	security = 1

/singleton/cyber_node/intercom/is_dead(obj/O)
	var/obj/item/device/radio/intercom/I = O
	return !I.on

/singleton/cyber_node/intercom/interact(mob/observer/cyberspace/user, obj/O)
	user.start_device_session(O)


/singleton/cyber_node/sentry
	name = "Sentry"
	desc = "A turret or its control node."
	glyph = "node_turret"
	machine_types = list(/obj/machinery/porta_turret, /obj/machinery/turretid)
	security = 3


/singleton/cyber_node/terminal
	name = "Terminal"
	desc = "A computer console. Can host a proxy."
	glyph = "node_console"
	machine_types = list(/obj/machinery/computer)
	security = 2
	proxy_host = TRUE


/singleton/cyber_node/apc
	name = "Power node"
	desc = "An area power controller. A proxy here covers the whole compartment."
	glyph = "node_power"
	machine_types = list(/obj/machinery/power/apc)
	security = 2
	proxy_host = TRUE

// Запертый APC не пускает не-силикона: открыть его можно, только поставив прокси на него самого
/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/O)
	var/obj/machinery/power/apc/A = O
	if (A.locked && !A.emagged)
		return "The control panel is locked. The APC itself has to be broken into first."


/singleton/cyber_node/grid
	name = "Grid node"
	desc = "A power storage or shield system."
	glyph = "node_power"
	machine_types = list(/obj/machinery/power/smes, /obj/machinery/power/shield_generator)
	security = 3


/singleton/cyber_node/environment
	name = "Environment node"
	desc = "An atmospheric or fire alarm."
	glyph = "node_alarm"
	machine_types = list(/obj/machinery/alarm, /obj/machinery/firealarm)
	security = 1


/singleton/cyber_node/switch_node
	name = "Switch"
	desc = "A button or switch."
	glyph = "node_switch"
	machine_types = list(/obj/machinery/button, /obj/machinery/light_switch)
	security = 1


/singleton/cyber_node/comms
	name = "Comms node"
	desc = "Telecommunications equipment."
	glyph = "node_comms"
	machine_types = list(/obj/machinery/telecomms)
	security = 3
