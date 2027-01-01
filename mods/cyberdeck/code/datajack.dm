// ---------------------------------------------------------------------------
// ДАТАДЖЕК -- предмет, который достаёт нейропорт (active/item).
// Втягивание/выдвижение и звуки обрабатывает сам аугмент, как у armblade.
// ---------------------------------------------------------------------------
/obj/item/cyber_datajack
	name = "neuroport datajack"
	desc = "A retractable fibre-optic cable running into the owner's forearm. Plug it into an APC to dive into the Web, or into an intercom to load a cracked channel key."
	// в руках (datajack.dmi, tools/hands.ps1) он часть руки: кабель выходит из гнезда на предплечье
	icon = CYBER_ITEM_ICON
	icon_state = "datajack"
	item_icons = list(
		slot_l_hand_str = 'mods/cyberdeck/icons/datajack.dmi',
		slot_r_hand_str = 'mods/cyberdeck/icons/datajack.dmi')
	item_state_slots = list(
		slot_l_hand_str = "datajack_l",
		slot_r_hand_str = "datajack_r")
	w_class = ITEM_SIZE_SMALL
	item_flags = ITEM_FLAG_NO_BLUDGEON
	var/mob/observer/cyberspace/session


// resolve_attackby вызывается только для соседних целей
/obj/item/cyber_datajack/resolve_attackby(atom/A, mob/user, click_params)
	if (istype(A, /obj/machinery/power/apc))
		try_jack_in(A, user)
		return TRUE
	if (istype(A, /obj/item/device/radio/intercom))
		use_on_intercom(A, user)
		return TRUE
	return ..()


/obj/item/cyber_datajack/proc/try_jack_in(obj/machinery/power/apc/APC, mob/user)
	var/mob/living/carbon/human/H = user
	if (!istype(H) || loc != H)
		return
	if (session)
		to_chat(H, SPAN_WARNING("You are already jacked in."))
		return
	if (!H.Adjacent(APC))
		return
	if (!H.get_neuroport())
		to_chat(H, SPAN_WARNING("Your neuroport is not responding."))
		return
	if (!H.get_cyberdeck())
		to_chat(H, SPAN_WARNING("The jack finds no working cyberdeck to handshake with."))
		return
	if (!H.client || H.stat)
		return
	H.visible_message(
		SPAN_NOTICE("[H] plugs a datajack into \the [APC]."),
		SPAN_NOTICE("You plug the datajack into \the [APC] and begin the handshake..."))
	if (!do_after(H, CYBER_JACK_DELAY, APC))
		return
	if (session || QDELETED(src) || loc != H || !H.client || !H.get_cyberdeck() || !H.get_neuroport())
		return
	var/mob/observer/cyberspace/C = new (get_turf(APC))
	if (!C.begin(H, APC, src))
		qdel(C)


// Если кабель уничтожен во время сессии -- обрыв связи
/obj/item/cyber_datajack/Destroy()
	if (session)
		var/mob/observer/cyberspace/S = session
		session = null
		S.jack = null
		S.jack_out(CYBER_EXIT_FORCED)
	return ..()
