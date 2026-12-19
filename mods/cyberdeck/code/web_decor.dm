// ---------------------------------------------------------------------------
// ДЕКОР ВЕБА. Чистая атмосфера: ничего не хранится и не занимает карту.
// Для каждого видимого тайла по детерминированному хэшу координат решается, будет
// ли на нём декор, поэтому картина стабильна между заходами. Добавить декор =
// новый подтип /singleton/cyber_decor.
// ---------------------------------------------------------------------------
/// Детерминированный псевдослучайный 0..999 по тайлу и "соли". Числа держим < 2^24.
/proc/cyber_hash(turf/T, salt = 0)
	var/h = (T.x * 331 + T.y * 7919 + T.z * 104729 + salt * 65537) % 65521
	h = (h * 251 + 9973) % 65521
	return h % 1000


/singleton/cyber_decor
	var/state = "mote"
	var/color = CYBER_COLOR_NODE
	/// Шанс на тайл в промилле
	var/chance = 20
	var/salt = 1
	var/layer = CYBER_LAYER_DECOR
	var/alpha = 200
	/// Меньше число = проверяется раньше
	var/order = 10

/// Подходит ли тайл.
/singleton/cyber_decor/proc/applies(turf/T, area/A)
	return TRUE

/// Создать image (loc = T). Доп. стилизация -- в подтипах.
/singleton/cyber_decor/proc/make(turf/T, area/A)
	var/image/I = image(CYBER_ICON, T, state)
	I.plane = CYBER_PLANE_WEB
	I.layer = layer
	I.color = color
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	return I

/// Выбирает декор для тайла (первый сработавший по order) или null.
/proc/cyber_pick_decor(turf/T, area/A)
	var/singleton/cyber_decor/best
	for (var/singleton/cyber_decor/D in GET_SINGLETON_SUBTYPE_LIST(/singleton/cyber_decor))
		if (best && D.order >= best.order)
			continue
		if (cyber_hash(T, D.salt) < D.chance && D.applies(T, A))
			best = D
	return best


/// Парящие частицы данных.
/singleton/cyber_decor/mote
	state = "mote"
	chance = 55
	salt = 3
	order = 50
	alpha = 170

/// Шум/сбой сигнала.
/singleton/cyber_decor/glitch
	state = "glitch"
	color = "#ff2fd6"
	chance = 14
	salt = 5
	order = 30
	alpha = 140

/// Слабая руна на полу.
/singleton/cyber_decor/sigil
	state = "sigil"
	color = "#6cf0ff"
	chance = 9
	salt = 7
	order = 20
	alpha = 120

/// Световой столп данных.
/singleton/cyber_decor/pillar
	state = "pillar"
	color = "#7dffb0"
	chance = 5
	salt = 11
	order = 10
	alpha = 190

/// Заброшенный сегмент: в техтоннелях Веб "мёртв" и мерцает.
/singleton/cyber_decor/husk
	state = "husk"
	color = "#9a6bff"
	chance = 90
	salt = 13
	order = 15
	alpha = 150

/singleton/cyber_decor/husk/applies(turf/T, area/A)
	return A && findtext("[A.type]", "/area/maintenance") == 1


/// Подписи секторов: названия областей парящим текстом.
/singleton/cyber_decor/tag
	state = ""
	color = "#7fdcff"
	chance = 1001   // срабатывает по сетке (см. applies), а не по случайности
	salt = 17
	order = 5
	alpha = 150

/singleton/cyber_decor/tag/applies(turf/T, area/A)
	if (!A || !A.name || findtext("[A.type]", "/area/space") == 1)
		return FALSE
	return ((T.x % 7) == 0) && ((T.y % 5) == 0)

// у подписи нет случайности: срабатывает по сетке
/singleton/cyber_decor/tag/make(turf/T, area/A)
	var/image/I = image(loc = T)
	I.plane = CYBER_PLANE_WEB
	I.layer = CYBER_LAYER_DECOR
	I.alpha = alpha
	I.mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	I.maptext_width = 128
	I.maptext_height = 16
	I.maptext_x = -48
	I.maptext_y = 10
	I.maptext = "<span style='font-family: monospace; font-size: 5px; color: [color];'>// [uppertext(A.name)]</span>"
	return I
