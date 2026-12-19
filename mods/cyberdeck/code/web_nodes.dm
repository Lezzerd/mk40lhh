// ---------------------------------------------------------------------------
// РЕЕСТР УЗЛОВ. Раннер видит и трогает ТОЛЬКО ту машинерию, для которой есть
// подтип /singleton/cyber_node. Вентиляция, грядки, автоматы и прочее сюда не
// попадают -- их просто нет в Вебе. Новая поддержка = новый подтип (без правок ядра).
// ---------------------------------------------------------------------------
/singleton/cyber_node
	var/name = "device"
	var/desc = "A networked device."
	/// Состояние иконки в cyberweb.dmi (node_*)
	var/glyph = "node_generic"
	var/color = CYBER_COLOR_NODE
	/// Какие типы машин покрывает (istype)
	var/list/machine_types = list()
	var/list/exclude_types = list()
	/// При пересечении нескольких узлов побеждает больший priority
	var/priority = 0
	/// 1-3: влияет на шанс взлома (Breach)
	var/security = 1


/singleton/cyber_node/proc/matches(obj/machinery/M)
	for (var/path in exclude_types)
		if (istype(M, path))
			return FALSE
	for (var/path in machine_types)
		if (istype(M, path))
			return TRUE
	return FALSE


/// Иконка узла в текущем состоянии.
/singleton/cyber_node/proc/status_state(obj/machinery/M)
	return glyph


/// Мёртвый узел (нет питания/сломан): виден, но тускл и недоступен.
/singleton/cyber_node/proc/is_dead(obj/machinery/M)
	return M.inoperable()


/// null -- можно работать; текст -- причина отказа. breached = узел взломан.
/singleton/cyber_node/proc/denial(mob/observer/cyberspace/user, obj/machinery/M, breached)
	return null


/// Эффекты успешного взлома и его окончания (по умолчанию нет).
/singleton/cyber_node/proc/on_breach(obj/machinery/M)
	return

/singleton/cyber_node/proc/on_breach_end(obj/machinery/M)
	return


/// Сама работа с узлом. Для раннера -- тот же путь, что у ИИ.
/singleton/cyber_node/proc/interact(mob/observer/cyberspace/user, obj/machinery/M)
	M.attack_ai(user)


/singleton/cyber_node/proc/describe(obj/machinery/M)
	return "[name]: [M.name]. [desc] Security rating [security]."


// ---------------------------------------------------------------------------
// ПОДТИПЫ
// ---------------------------------------------------------------------------
/singleton/cyber_node/gateway
	name = "Gateway"
	desc = "A door controller."
	glyph = "node_door"
	machine_types = list(/obj/machinery/door/airlock, /obj/machinery/door/blast)
	security = 2

/singleton/cyber_node/gateway/status_state(obj/machinery/M)
	var/obj/machinery/door/D = M
	return D.density ? "node_door" : "node_door_open"

/singleton/cyber_node/gateway/denial(mob/observer/cyberspace/user, obj/machinery/M, breached)
	if (breached)
		return null
	var/obj/machinery/door/airlock/A = M
	if (istype(A) && !A.canAIControl())
		return "Connection refused: the gateway's network link is severed."


/singleton/cyber_node/optic
	name = "Optic"
	desc = "A camera."
	glyph = "node_camera"
	machine_types = list(/obj/machinery/camera)
	security = 1


/singleton/cyber_node/sentry
	name = "Sentry"
	desc = "A turret or its control node."
	glyph = "node_turret"
	machine_types = list(/obj/machinery/porta_turret, /obj/machinery/turretid)
	security = 3


/singleton/cyber_node/terminal
	name = "Terminal"
	desc = "A computer console."
	glyph = "node_console"
	machine_types = list(/obj/machinery/computer)
	security = 2


/singleton/cyber_node/apc
	name = "Power node"
	desc = "An area power controller."
	glyph = "node_power"
	machine_types = list(/obj/machinery/power/apc)
	security = 2
	/// Какое значение locked было до взлома (apc -> locked)
	var/list/saved_lock = list()

/singleton/cyber_node/apc/denial(mob/observer/cyberspace/user, obj/machinery/M, breached)
	if (breached)
		return null
	var/obj/machinery/power/apc/A = M
	if (A.aidisabled)
		return "Connection refused: remote control is disabled."
	if (A.locked && !A.emagged)
		return "Control panel is locked. A breach is required."

// Взлом снимает замок панели (иначе APC не пустит не-силикона), по окончании возвращает
/singleton/cyber_node/apc/on_breach(obj/machinery/M)
	var/obj/machinery/power/apc/A = M
	saved_lock[A] = A.locked
	A.locked = FALSE

/singleton/cyber_node/apc/on_breach_end(obj/machinery/M)
	var/obj/machinery/power/apc/A = M
	if (!isnull(saved_lock[A]))
		A.locked = saved_lock[A]
		saved_lock -= A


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

/singleton/cyber_node/environment/denial(mob/observer/cyberspace/user, obj/machinery/M, breached)
	if (breached)
		return null
	var/obj/machinery/alarm/A = M
	if (istype(A) && A.aidisabled)
		return "Connection refused: remote control is disabled."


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
