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
	filters = list(filter(type = "bloom", size = 2, offset = 1, alpha = 150))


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
	color = "#6fb7ff"
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE

/obj/screen/cyber_dust/Initialize()
	. = ..()
	screen_loc = "[rand(1, 15)],[rand(1, 15)]"
	alpha = rand(60, 170)
	var/dx = rand(-48, 48)
	var/dy = rand(-48, 48)
	animate(src, pixel_x = dx, pixel_y = dy, alpha = rand(30, 140), time = rand(70, 150), loop = -1, easing = SINE_EASING)
	animate(pixel_x = -dx, pixel_y = -dy, alpha = rand(60, 170), time = rand(70, 150), easing = SINE_EASING)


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
	plane = HUD_PLANE
	layer = HUD_ABOVE_ITEM_LAYER
	mouse_opacity = MOUSE_OPACITY_UNCLICKABLE
	maptext_width = 260
	maptext_height = 120

/obj/screen/cyber_text/banner
	screen_loc = "WEST+1,NORTH"
	maptext_height = 32

/obj/screen/cyber_text/banner/Initialize()
	. = ..()
	maptext = "<span style='font-family: monospace; font-size: 7px; color: #00e5ff;'>THE WEB // IHARA-GRUBB INTERFACE<br>&gt; SESSION [rand(1000, 9999)]-[rand(100, 999)] // LINK STABLE</span>"
	animate(src, alpha = 150, time = 9, loop = -1)
	animate(alpha = 255, time = 9)

/obj/screen/cyber_text/status
	screen_loc = "WEST+1,NORTH-4"


// ---------------------------------------------------------------------------
// Кнопки HUD (по образу кнопок аугментов: рамка + глиф + подпись)
// ---------------------------------------------------------------------------
/obj/screen/cyber_button
	name = "button"
	icon = CYBER_ICON
	icon_state = "btn_frame"
	plane = HUD_PLANE
	layer = HUD_ITEM_LAYER
	color = CYBER_COLOR_NODE
	maptext_width = 32
	maptext_height = 12
	maptext_y = -11
	/// "script" / "exit" / "emergency"
	var/action_id = "script"
	var/slot = 0

/obj/screen/cyber_button/Click()
	var/mob/observer/cyberspace/C = usr
	if (istype(C))
		C.hud_press(action_id, slot)
	return TRUE

/obj/screen/cyber_button/proc/set_look(new_state, new_color, label)
	icon_state = new_state
	color = new_color
	maptext = "<center><span style='font-family: monospace; font-size: 5px; color: [new_color];'>[label]</span></center>"

/obj/screen/cyber_button/script_slot
	action_id = "script"

/obj/screen/cyber_button/script_slot/one
	slot = 1
	screen_loc = "CENTER-1,SOUTH+2"

/obj/screen/cyber_button/script_slot/two
	slot = 2
	screen_loc = "CENTER,SOUTH+2"

/obj/screen/cyber_button/script_slot/three
	slot = 3
	screen_loc = "CENTER+1,SOUTH+2"

/obj/screen/cyber_button/exit
	name = "Jack out"
	action_id = "exit"
	icon_state = "btn_exit"
	screen_loc = "EAST-1,CENTER+1"

/obj/screen/cyber_button/exit/Initialize()
	. = ..()
	set_look("btn_exit", CYBER_COLOR_NODE, "JACK OUT")

/// Появляется, пока идёт сессия с камерой или интеркомом
/obj/screen/cyber_button/stop
	name = "Stop device session"
	action_id = "stop"
	screen_loc = "EAST-1,CENTER-1"

/obj/screen/cyber_button/stop/Initialize()
	. = ..()
	set_look("btn_stop", CYBER_COLOR_PROXY, "STOP")

/obj/screen/cyber_button/emergency
	name = "Emergency disconnect"
	action_id = "emergency"
	screen_loc = "EAST-1,CENTER"

/obj/screen/cyber_button/emergency/Initialize()
	. = ..()
	set_look("btn_emerg", CYBER_COLOR_BREACHED, "EMERG.")
