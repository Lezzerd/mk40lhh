// ---------------------------------------------------------------------------
// ГОЛОГРАММА ДЕКИ в реальном мире: вместо меню над головой хозяина (и только у него на
// экране) раскрываются гнёзда. Чип в руке + гнездо -- вставить; пустая рука + гнездо --
// вынуть; Shift + гнездо -- прочесть исходник. Рядом висит всё, что дека держит:
// бэкдоры поблизости, украденные файлы, исходники с дискеты в руке.
// ---------------------------------------------------------------------------
#define CYBER_HOLO_IDLE   (30 SECONDS)
#define CYBER_HOLO_COLOR  "#5fe8ff"

/obj/item/organ/internal/augment/active/cyberdeck
	var/image/holo
	var/list/holo_parts = list()
	var/mob/living/carbon/human/holo_user
	var/client/holo_client
	var/holo_until = 0
	var/holo_look

/obj/item/organ/internal/augment/active/cyberdeck/Destroy()
	holo_close()
	return ..()

/obj/item/organ/internal/augment/active/cyberdeck/activate()
	if (!can_activate())
		return
	if (holo)
		holo_close()
	else
		holo_open(owner)

/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_open(mob/living/carbon/human/H)
	if (holo || !istype(H) || !H.client)
		return
	holo_user = H
	holo_client = H.client
	holo_until = world.time + CYBER_HOLO_IDLE
	holo = image(loc = H)
	holo.plane = HUD_PLANE
	holo.layer = HUD_ABOVE_ITEM_LAYER
	holo.appearance_flags = KEEP_APART | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	holo_client.images += holo
	holo_build(TRUE)
	sound_to(H, sound('sound/machines/quiet_double_beep.ogg', volume = 30))
	addtimer(new Callback(src, PROC_REF(holo_tick)), 5)

/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_close()
	if (!holo)
		return
	if (holo_client)
		holo_client.images -= holo
	holo.vis_contents.Cut()
	QDEL_NULL_LIST(holo_parts)
	holo_parts = list()
	holo = null
	holo_user = null
	holo_client = null
	holo_look = null

/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_tick()
	if (!holo)
		return
	if (QDELETED(holo_user) || holo_user.client != holo_client || world.time > holo_until || holo_user.incapacitated() || holo_user.get_cyberdeck() != src)
		holo_close()
		return
	holo_build()
	addtimer(new Callback(src, PROC_REF(holo_tick)), 5)

/// Дискета с исходниками в руках хозяина.
/obj/item/organ/internal/augment/active/cyberdeck/proc/held_drive()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = holo_user.get_active_hand()
	if (!istype(drive))
		drive = holo_user.get_inactive_hand()
	return istype(drive) ? drive : null

/// Перестроить, если изменилось содержимое.
/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_build(opening = FALSE)
	var/list/near = list()
	for (var/datum/cyber_backdoor/B in backdoors)
		if (!QDELETED(B.target) && get_z(B.target) == holo_user.z && get_dist(holo_user, get_turf(B.target)) <= 9)
			near += B
	var/list/sources = list()
	var/obj/item/stock_parts/computer/hard_drive/portable/drive = held_drive()
	if (drive && !compiling)
		for (var/datum/computer_file/data/cyber_schematic/F in drive.stored_files)
			sources += F
	var/list/key = list(round(heat / max_heat * 6), length(loot), compiling ? round(compile_left / 100) : 0)
	for (var/singleton/cyber_script/S in scripts)
		key += scripts.Find(S)
		key += S.type
	for (var/datum/D in near + sources)
		key += "\ref[D]"
	var/look = jointext(key, "|")
	if (look == holo_look)
		return
	holo_look = look
	holo.vis_contents.Cut()
	QDEL_NULL_LIST(holo_parts)
	holo_parts = list()
	// ядро: цветом греется вместе с декой
	holo_part("holo_core", BlendRGB(CYBER_HOLO_COLOR, "#ff5a2a", clamp(heat / max_heat, 0, 1)), "core", 0, 42, null, opening)
	var/rx = 100 + max(0, script_bays - 6) * 14
	var/ry = 72 + max(0, script_bays - 6) * 12
	for (var/i = 1 to script_bays)
		var/singleton/cyber_script/S = scripts[i]
		var/angle = -80 + 160 * (i - 1) / max(1, script_bays - 1)      // дуга над головой
		var/obj/screen/cyber_petal/P = holo_part("holo_bay", S ? S.hand_color : CYBER_COLOR_DEAD, i, round(sin(angle) * rx), 30 + round(cos(angle) * ry), S ? S.name : null, opening)
		if (S)
			P.overlays += image(CYBER_ICON, S.hand)
	var/list/extra = list()
	for (var/datum/cyber_backdoor/B in near)
		extra += B
	extra += sources
	if (length(loot))
		extra += "loot"
	var/n = length(extra)
	for (var/i = 1 to n)
		var/E = extra[i]
		var/px = round((i - (n + 1) / 2) * 44)
		if (istype(E, /datum/cyber_backdoor))
			var/datum/cyber_backdoor/B = E
			holo_part("backdoor", "#ffd23f", B, px, ry + 68, B.target.name, opening)
		else if (E == "loot")
			holo_part("crystal", "#ffd23f", E, px, ry + 68, "[length(loot)]", opening)
		else
			var/datum/computer_file/data/cyber_schematic/F = E
			holo_part("schematic", "#5affc8", F, px, ry + 68, F.filename, opening)

/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_part(state, col, payload, px, py, label, opening)
	var/obj/screen/cyber_petal/P = new
	P.user = holo_user
	P.icon_state = state
	P.color = col
	P.payload = payload
	P.on_click = new Callback(src, PROC_REF(holo_click))
	if (label)
		P.maptext = "<center>[cyber_mt(label, col, 6)]</center>"
	holo_parts += P
	holo.vis_contents += P
	if (opening)
		P.fly_to(px, py, length(holo_parts) / 2)
	else
		P.pixel_x = px
		P.pixel_y = py
	return P

/obj/item/organ/internal/augment/active/cyberdeck/proc/holo_click(payload, list/mods)
	var/mob/living/carbon/human/H = holo_user
	if (!H || H.incapacitated())
		return
	holo_until = world.time + CYBER_HOLO_IDLE
	if (payload == "core")
		to_chat(H, SPAN_NOTICE(status_text()))
		to_chat(H, cyber_listing("DECK.ROM", cyber_firmware(), CYBER_HOLO_COLOR))
		return
	if (payload == "loot")
		H.cyber_write_loot()
		return
	if (istype(payload, /datum/cyber_backdoor))
		var/datum/cyber_backdoor/B = payload
		var/singleton/cyber_web/web = GET_SINGLETON(/singleton/cyber_web)
		if (!web.ntnet_on(H.z))
			to_chat(H, SPAN_WARNING("NO CARRIER."))
			return
		holo_close()
		if (QDELETED(B))
			return
		if (B.active_until > world.time)
			B.open_menu(H)
		else
			B.activate(H)
		return
	if (istype(payload, /datum/computer_file/data/cyber_schematic))
		H.cyber_compile_file(payload)
		return
	var/slot = payload
	var/singleton/cyber_script/S = scripts[slot]
	if (mods["shift"])
		if (S)
			to_chat(H, cyber_listing("[S.name].NSC", S.source, S.hand_color))
		return
	var/obj/item/cyber_script_chip/chip = H.get_active_hand()
	if (!istype(chip))
		if (S)
			eject_script(slot)
			sound_to(H, sound('sound/machines/click.ogg', volume = 40))
			holo_build()
		return
	if (!H.unEquip(chip))
		return
	if (S)
		eject_script(slot)
	scripts[slot] = chip.script
	qdel(chip)
	sound_to(H, sound('sound/machines/BoltsDown.ogg', volume = 30))
	holo_build()

/// Чип приложили к виску: раскрыть деку.
/obj/item/organ/internal/augment/active/cyberdeck/proc/install_script(obj/item/cyber_script_chip/chip, mob/user)
	if (!holo)
		holo_open(user)

#undef CYBER_HOLO_IDLE
#undef CYBER_HOLO_COLOR
