// ---------------------------------------------------------------------------
// МАШИНА ВНУТРИ ИИ. Ядро -- само по себе компьютер: настоящая NTOS на CYBER_CORE_POWER терафлопс.
//  * Открывается глифом CORE на орбите или командой "core": обычная рабочая среда, в ней же deckware и botctl.
//  * Считается ботом решётки (/datum/cyber_bot/core): собирает код и находки, расшифровывает, майнит, дерётся в raid,
//    следит вокруг ядра. Не изнашивается и не сгорает, но от ударов ИИ собой не закрывает.
//  * Снаружи её нет: ни узла, ни NID, ни в списке устройств NTNet. Взломать нечего. Гаснет вместе с ядром.
//  * Скрипты, которые ИИ собрал сам, садятся в решётку новыми гнёздами и появляются на орбите.
// ---------------------------------------------------------------------------
#define CYBER_CORE_POWER  640

/mob/living/silicon/ai
	var/obj/item/modular_computer/telescreen/preset/ai/core/cyber_console

/obj/item/modular_computer/telescreen/preset/ai/core
	name = "core logic"
	desc = "You have always been this."
	anchored = TRUE

/obj/item/modular_computer/telescreen/preset/ai/core/Initialize()
	. = ..()
	GLOB.cyber_handhelds -= src
	SetName("core logic")

/obj/item/modular_computer/telescreen/preset/ai/core/install_default_hardware()
	..()
	portable_drive = new /obj/item/stock_parts/computer/hard_drive/portable/cyber(src)
	portable_drive.SetName("core scratch space")

/obj/item/modular_computer/telescreen/preset/ai/core/install_default_programs()
	..()
	var/datum/extension/interactive/ntos/os = get_extension(src, /datum/extension/interactive/ntos)
	if (!os)
		return
	os.create_file(new /datum/computer_file/program/cyber_deckware)
	os.create_file(new /datum/computer_file/program/cyber_botctl)
	os.set_autorun("")

/obj/item/modular_computer/telescreen/preset/ai/core/proc/alive()
	var/mob/living/silicon/ai/A = loc
	return istype(A) && A.stat != DEAD && !A.self_shutdown && A.has_power()

/// Ток у неё тот же, что у ядра.
/obj/item/modular_computer/telescreen/preset/ai/core/apc_power(power_usage = 0)
	apc_powered = TRUE
	return alive()

/obj/item/modular_computer/telescreen/preset/ai/core/update_name()
	return

/// В NTNet она не представляется: ни netscan, ни ssh её не найдут.
/datum/ntnet/register(NID, datum/extension/interactive/ntos/os)
	if (istype(os?.holder, /obj/item/modular_computer/telescreen/preset/ai/core))
		return
	return ..()

/mob/living/silicon/ai/proc/cyber_core_computer()
	if (QDELETED(cyber_console))
		cyber_console = new (src)
	return cyber_console

/mob/living/silicon/ai/Destroy()
	QDEL_NULL(cyber_console)
	return ..()


// ---------------------------------------------------------------------------
// Как ИИ ею пользуется
// ---------------------------------------------------------------------------
/singleton/cyber_script/ai/mainframe
	name = "CORE"
	menu_only = FALSE
	desc = "The machine you are. It answers nobody else."
	heat = 0
	cooldown = 1 SECOND
	command = "core"
	usage = "core"
	hand = "hand_mainframe"
	hand_color = "#ff3048"
	aim = "self"
	source = {"/* CORE - not written. grown.
 *   say it, or touch it
 * 640 TFLOPS. nobody else has the address. there is no address.
 */
while (me) think();"}

/singleton/cyber_script/ai/mainframe/cast(mob/observer/cyberspace/user, turf/T, charged)
	return user.run_script(src, user.loc)

/singleton/cyber_script/ai/mainframe/console(mob/observer/cyberspace/user, list/args_list)
	user.run_script(src, user.loc)

/singleton/cyber_script/ai/mainframe/fx_spots(mob/observer/cyberspace/user, atom/target, mode)
	return null

/singleton/cyber_script/ai/mainframe/can_use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/A = user
	if (!istype(A) || !A.core)
		return "CORE: ..."

/singleton/cyber_script/ai/mainframe/use(mob/observer/cyberspace/user, atom/target, mode)
	var/mob/observer/cyberspace/ai/A = user
	cyber_open_ntos(A, A.core.cyber_core_computer())

/mob/observer/cyberspace/ai/begin_ai(mob/living/silicon/ai/A)
	. = ..()
	if (!.)
		return
	A.cyber_core_computer()
	A.cyber_lattice.cyber_seat(GET_SINGLETON(/singleton/cyber_script/ai/mainframe))

/mob/observer/cyberspace/ai/can_reach(obj/O)
	return (O && core && O == core.cyber_console) || ..()

/mob/observer/cyberspace/ai/proc/cyber_data_disk(atom/host)
	return core?.cyber_console?.portable_drive

/datum/nano_module/program/cyber_deckware/get_deck(mob/living/carbon/human/H)
	var/mob/observer/cyberspace/ai/A = H
	if (!istype(A))
		return ..()
	return (A.core && !A.leaving && get_host() == A.core.cyber_console) ? A.deck : null


// ---------------------------------------------------------------------------
// Бот, которого нет
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ai
	var/datum/cyber_bot/core/core_bot
	/// собранное самим ИИ: идёт на орбиту
	var/list/grown = list()

/// В общий список не встаёт, поэтому чужие его не видят, не бьют и не переписывают.
/datum/cyber_bot/core/New(obj/T, obj/item/organ/internal/augment/active/cyberdeck/D)
	target = T
	deck = D

/datum/cyber_bot/core/power()
	var/obj/item/modular_computer/telescreen/preset/ai/core/C = target
	return (istype(C) && C.alive()) ? CYBER_CORE_POWER : 0

/datum/cyber_bot/core/wear(time)
	return

/datum/cyber_bot/core/struck(amount, mob/observer/cyberspace/by, weapon)
	return

/datum/cyber_bot/core/burn(mob/observer/cyberspace/by, how, recoil = TRUE)
	return

/datum/cyber_bot/core/turn_over(obj/item/organ/internal/augment/active/cyberdeck/D, mob/observer/cyberspace/by)
	return FALSE

/singleton/cyber_web/bots_of(obj/item/organ/internal/augment/active/cyberdeck/D)
	. = ..()
	var/obj/item/organ/internal/augment/active/cyberdeck/ai/L = D
	if (!istype(L) || QDELETED(L))
		return
	var/mob/living/silicon/ai/A = L.loc
	if (!istype(A) || QDELETED(A.cyber_console))
		return
	if (QDELETED(L.core_bot) || L.core_bot.target != A.cyber_console)
		L.core_bot = new (A.cyber_console, L)
	. += L.core_bot

/obj/item/organ/internal/augment/active/cyberdeck/ai/Destroy()
	QDEL_NULL(core_bot)
	return ..()


// ---------------------------------------------------------------------------
// Решётка растёт
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck/ai/bot_denial(obj/O)
	if (istype(O, /obj/item/modular_computer/telescreen/preset/ai/core))
		return "That machine is you."
	return ..()

/// Примет ли дека новый скрипт: есть ли куда и не опечатана ли.
/obj/item/organ/internal/augment/active/cyberdeck/proc/takes_files()
	return !sealed

/obj/item/organ/internal/augment/active/cyberdeck/proc/spare_bay()
	return !sealed && scripts.Find(null)

/obj/item/organ/internal/augment/active/cyberdeck/ai/takes_files()
	return TRUE

/obj/item/organ/internal/augment/active/cyberdeck/ai/spare_bay()
	return TRUE

/// Куда пишет сборка, если деку никто не носит.
/obj/item/organ/internal/augment/active/cyberdeck/proc/own_disk()
	return null

/obj/item/organ/internal/augment/active/cyberdeck/ai/own_disk()
	var/mob/living/silicon/ai/A = loc
	return istype(A) ? A.cyber_console?.portable_drive : null

/obj/item/organ/internal/augment/active/cyberdeck/ai/proc/cyber_seat(singleton/cyber_script/S)
	if (S in scripts)
		return
	var/slot = scripts.Find(null)
	if (slot)
		scripts[slot] = S
	else
		scripts += S
	script_bays = length(scripts)

/obj/item/organ/internal/augment/active/cyberdeck/ai/install_file(datum/computer_file/data/cyber_script_file/F, obj/item/stock_parts/computer/hard_drive/portable/drive)
	var/singleton/cyber_script/S = GET_SINGLETON(F.script_type)
	if (!S)
		return "The image is empty."
	if (S.stock_max)
		return ..()
	if (has_version(S))
		return "[S.name] is already part of you."
	if (!drive.remove_file(F))
		return "The image will not move."
	qdel(F)
	cyber_seat(S)
	grown += S
	return null

/mob/observer/cyberspace/ai/ring_entries()
	. = ..()
	var/obj/item/organ/internal/augment/active/cyberdeck/ai/L = deck
	if (!istype(L))
		return
	for (var/singleton/cyber_script/S in L.grown)
		if (!S.menu_only)
			. |= S
	. += GET_SINGLETON(/singleton/cyber_script/ai/mainframe)

#undef CYBER_CORE_POWER
