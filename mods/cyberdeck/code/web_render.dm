// ---------------------------------------------------------------------------
// РЕНДЕР ВЕБА. Два опциональных рендерера (подключаются только аватару через
// mob/AddRenderer): пустота (плоскость 13) и содержимое Веба (плоскость 14, с
// bloom-свечением). Они лежат над игровой сценой и под HUD, поэтому всё, что
// нарисовано на этих плоскостях, полностью скрывает реальный мир для раннера
// и не существует ни для кого другого.
// ---------------------------------------------------------------------------
/atom/movable/renderer/cyber_void
	name = "Cyberspace Void"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_VOID
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL


/atom/movable/renderer/cyber_web
	name = "Cyberspace Web"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_WEB
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL

/atom/movable/renderer/cyber_web/Initialize(mapload, mob/owner)
	. = ..()
	// неоновое свечение всей плоскости разом (дешевле, чем фильтры на каждом спрайте)
	filters = list(filter(type = "bloom", size = 2, offset = 1, alpha = 110))


/// Текст Веба (NID-подписи, имена отсеков): отдельная плоскость без bloom -- чёткие буквы.
/atom/movable/renderer/cyber_text
	name = "Cyberspace Text"
	group = RENDER_GROUP_SCENE
	plane = CYBER_PLANE_TEXT
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	renderer_flags = RENDERER_FLAG_OPTIONAL


// ---------------------------------------------------------------------------
// Корабль под Сетью. Пустота закрывает его целиком, но клиент всё равно собирал бы его каждый кадр вместе со
// светом, размытием и бликами ламп. Пока раннер в Сети, эти слои не выводятся. Мышь ловят клетки экрана
// (click_catcher), ей корабль не нужен.
// ---------------------------------------------------------------------------
/mob/observer/cyberspace/proc/show_ship(show)
	if (!client)
		return
	for (var/atom/movable/renderer/R as anything in renderer_plane_map)
		if (!R.relay || R.group != RENDER_GROUP_SCENE || R.plane >= CYBER_PLANE_VOID || R.plane == BLACKNESS_PLANE)
			continue
		if (show)
			client.screen |= R.relay
		else
			client.screen -= R.relay

/// Привязать картинку. К предмету -- через его тайл: сам предмет за стеной раннеру не виден, и картинка пропала бы вместе с ним.
/mob/observer/cyberspace/proc/pin(image/I, atom/at)
	var/turf/T = isobj(at) ? get_turf(at) : null
	var/atom/holder = T || at
	if (I.loc != holder)
		I.loc = holder
	var/dx = T ? at.pixel_x + at.pixel_w : 0
	var/dy = T ? at.pixel_y + at.pixel_z : 0
	if (I.pixel_w != dx)
		I.pixel_w = dx
	if (I.pixel_z != dy)
		I.pixel_z = dy


// ---------------------------------------------------------------------------
// Пустота: тайловый чёрно-синий фон на весь экран
// ---------------------------------------------------------------------------
/obj/screen/cyber_void
	name = ""
	icon = CYBER_ICON
	icon_state = "void"
	screen_loc = "WEST,SOUTH to EAST,NORTH"
	plane = CYBER_PLANE_VOID
	layer = 1
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE


// Пыль данных: медленно дрейфующие точки на экране (анимация целиком на клиенте)
/obj/screen/cyber_dust
	name = ""
	icon = CYBER_ICON
	icon_state = "dust"
	plane = CYBER_PLANE_VOID
	layer = 2
	color = "#7aa6c0"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/screen/cyber_dust/Initialize()
	. = ..()
	scatter(15, 15)
	alpha = rand(60, 170)
	var/dx = rand(-48, 48)
	var/dy = rand(-48, 48)
	animate(src, pixel_x = dx, pixel_y = dy, alpha = rand(30, 140), time = rand(70, 150), loop = -1, easing = SINE_EASING)
	animate(pixel_x = -dx, pixel_y = -dy, alpha = rand(60, 170), time = rand(70, 150), easing = SINE_EASING)

/// Разбросать по экрану реального размера (раньше пыль жила только в левых 15x15 клетках).
/obj/screen/cyber_dust/proc/scatter(view_w, view_h)
	screen_loc = "[rand(1, max(1, view_w))],[rand(1, max(1, view_h))]"


/// Размер экрана клиента в тайлах: list(ширина, высота).
/proc/cyber_view_size(client/C)
	if (!C)
		return list(15, 15)
	var/list/sz = getviewsize(C.view)
	return list(max(1, sz[1]), max(1, sz[2]))


// Подложка под пустотой: один экранный объект в центре, растянутый transform'ом далеко за
// края экрана. Сетка "WEST,SOUTH to EAST,NORTH" покрывает только целые тайлы обзора, а при
// растяжке окна клиент дорисовывает неполные тайлы по краям -- там проглядывал реальный мир.
// transform не расширяет границы карты (в отличие от screen_loc за краем), поэтому HUD не едет.
// Цвет-матрица с одной константной строкой делает спрайт сплошным цветом фона.
/obj/screen/cyber_void/backdrop
	screen_loc = "CENTER"
	layer = 0
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR

/obj/screen/cyber_void/backdrop/Initialize()
	. = ..()
	color = list(0, 0, 0, 0, 0, 0, 0, 0, 0, 3 / 255, 6 / 255, 12 / 255)
	transform = matrix(80, 0, 0, 0, 80, 0)


// ---------------------------------------------------------------------------
// Глитч-рамка: анимированный оверлей на весь экран (поверх Веба, под кнопками HUD).
// Спрайт задан в CYBER_GLITCH_W x CYBER_GLITCH_H, поэтому его растягивают на размер вида
// клиента (fit). Масштаб идёт вокруг центра иконки, отсюда компенсирующий сдвиг.
// ---------------------------------------------------------------------------
/obj/screen/cyber_glitch
	name = ""
	icon = CYBER_GLITCH_ICON
	icon_state = "border"
	screen_loc = "WEST,SOUTH"
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER
	alpha = 200
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	var/last_view

/obj/screen/cyber_glitch/proc/fit(client/C)
	if (!C || C.view == last_view)
		return
	last_view = C.view
	var/list/vs = getviewsize(C.view)
	var/sx = vs[1] * world.icon_size / CYBER_GLITCH_W
	var/sy = vs[2] * world.icon_size / CYBER_GLITCH_H
	transform = matrix(sx, 0, (sx - 1) * CYBER_GLITCH_W / 2, 0, sy, (sy - 1) * CYBER_GLITCH_H / 2)


// ---------------------------------------------------------------------------
// Текстовые панели HUD (maptext)
// ---------------------------------------------------------------------------
/obj/screen/cyber_text
	name = ""
	icon = null   // иначе наследуется screen1.dmi, и пустое состояние рисуется серым квадратом
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	maptext_width = 260
	maptext_height = 120

/obj/screen/cyber_text/banner
	screen_loc = "WEST+1,NORTH-1"
	maptext_height = 48

/obj/screen/cyber_text/banner/Initialize()
	. = ..()
	alpha = 0

/obj/screen/cyber_text/status
	screen_loc = "WEST+1,NORTH-9"
	maptext_height = 224


// ---------------------------------------------------------------------------
// Значки у машины, в которой сидит раннер: шнур возврата и голос бота (puppets.dm)
// ---------------------------------------------------------------------------
/obj/screen/cyber_button
	name = "button"
	icon = CYBER_ICON
	icon_state = "hand_cord"
	plane = HUD_PLANE
	layer = HUD_ITEM_LAYER
	color = CYBER_COLOR_NODE
	maptext_width = 32
	maptext_height = 12
	maptext_y = -11
	var/action_id = "stop"
	var/slot = 0

/obj/screen/cyber_button/Click()
	var/mob/observer/cyberspace/C = usr
	if (istype(C))
		C.hud_press(action_id, slot)
	return TRUE

/obj/screen/cyber_button/proc/set_look(new_state, new_color, label)
	var/new_text = label ? "<center>[cyber_mt(label, new_color, 6)]</center>" : null
	if (icon_state == new_state && color == new_color && maptext == new_text)
		return   // HUD обновляется каждый тик: не гоняем одинаковые appearance клиенту
	icon_state = new_state
	color = new_color
	maptext = new_text

/// Шнур под ботом: щелчок возвращает в Веб
/obj/screen/cyber_button/stop
	name = "cord"
	screen_loc = "CENTER,CENTER-1"

/obj/screen/cyber_button/stop/Initialize()
	. = ..()
	set_look("hand_cord", "#ff5a4a")
