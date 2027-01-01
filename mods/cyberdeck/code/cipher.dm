// ---------------------------------------------------------------------------
// НЕИЗВЕСТНЫЙ КОД. Всё, что подобрано в Сети исходником (обрывки, код из военных
// хранилищ, лёд), -- шифровка: ни имени, ни вида, ни нужной мощности. Читает её только
// программа deckware (deckware.dm): Decode, труд CYBER_CIPHER_WORK на мощность деки и ботнета,
// без потолка скорости. Кабель нужен, чтобы начать. Потом это обычная схематика.
//  Шифровка одна на находку: все копии файла прочтутся разом.
// ---------------------------------------------------------------------------
#define CYBER_CIPHER_WORK   1200              // TFLOPS x секунды: десять минут голой деке, минута на двух консолях
#define CYBER_CIPHER_STEP   (3 SECONDS)

/datum/cyber_cipher
	var/singleton/cyber_script/script
	var/mark
	var/known = FALSE

/datum/cyber_cipher/New(singleton/cyber_script/S)
	..()
	script = S
	mark = uppertext(copytext(md5("\ref[src][world.time][rand(1, 99999)]"), 1, 5))

/datum/cyber_cipher/proc/label()
	return "UNKNOWN CODE [mark]"

/// Что видно, если открыть файл как текст.
/datum/cyber_cipher/proc/dump()
	var/list/lines = list()
	var/seed_text = "[mark][script.type]"
	for (var/i = 1 to 6)
		seed_text = md5(seed_text)
		lines += uppertext(seed_text)
	return jointext(lines, "\n")


// ---------------------------------------------------------------------------
// Файл на носителе
// ---------------------------------------------------------------------------
/datum/computer_file/data/cyber_schematic
	/// ещё не расшифровано; script_type тогда пуст
	var/datum/cyber_cipher/cipher

/datum/computer_file/data/cyber_schematic/clone(rename = 0)
	var/datum/computer_file/data/cyber_schematic/F = ..()
	F.cipher = cipher
	return F

/datum/computer_file/data/cyber_schematic/proc/lock(datum/cyber_cipher/C)
	cipher = C
	script_type = null
	filename = "unknown_[lowertext(C.mark)]"
	stored_data = replacetext(C.dump(), "\n", "\[br\]")

/// Исходник внутри; null, пока не прочитан. Заодно подхватывает расшифровку, сделанную с другой копии.
/datum/computer_file/data/cyber_schematic/proc/get_script()
	if (cipher && cipher.known)
		var/suffix = lowertext(cipher.mark)
		setup(cipher.script)
		filename = "[filename]_[suffix]"
		cipher = null
	return script_type ? GET_SINGLETON(script_type) : null


// ---------------------------------------------------------------------------
// Расшифровка
// ---------------------------------------------------------------------------
/obj/item/organ/internal/augment/active/cyberdeck
	var/datum/cyber_cipher/decoding
	var/decode_done = 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_denial(datum/cyber_cipher/C)
	if (!istype(C) || C.known)
		return "There is nothing to decode."
	if (decoding)
		return "The deck is already decoding [decoding.mark]."
	return null

/obj/item/organ/internal/augment/active/cyberdeck/proc/start_decode(datum/cyber_cipher/C)
	decoding = C
	decode_done = 0
	var/mob/living/carbon/human/H = wearer()
	if (H)
		playsound(H, 'sound/machines/quiet_double_beep.ogg', 30, FALSE)
	addtimer(new Callback(src, PROC_REF(decode_step)), CYBER_CIPHER_STEP)

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_step()
	if (QDELETED(src) || !decoding)
		return
	if (is_broken())
		decoding = null
		return
	if (!decoding.known)
		decode_done += total_power() * CYBER_CIPHER_STEP / 10
		wear_bots(CYBER_CIPHER_STEP)
		if (decode_done < CYBER_CIPHER_WORK)
			addtimer(new Callback(src, PROC_REF(decode_step)), CYBER_CIPHER_STEP)
			return
	var/datum/cyber_cipher/C = decoding
	decoding = null
	C.known = TRUE
	read_ciphers()
	var/mob/living/carbon/human/H = wearer()
	if (H)
		playsound(H, 'sound/machines/synth_yes.ogg', 35, FALSE)
		to_chat(H, "<span style='color: [CYBER_CIPHER_COLOR]; font-family: monospace; font-size: 120%;'><b>[C.mark] DECODED: [C.script.title()]</b></span>")
	cyber_log("decoded [C.script.name].", H)

/// Прочитанные шифровки в кэше становятся обычными схематиками.
/obj/item/organ/internal/augment/active/cyberdeck/proc/read_ciphers()
	for (var/i = 1 to length(loot))
		var/datum/cyber_cipher/C = loot[i]
		if (istype(C) && C.known)
			loot[i] = C.script

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_progress()
	return decoding ? clamp(round(100 * decode_done / CYBER_CIPHER_WORK), 0, 100) : 0

/obj/item/organ/internal/augment/active/cyberdeck/proc/decode_eta()
	return cyber_clock(max(0, CYBER_CIPHER_WORK - decode_done) / max(1, total_power()) * 10)

#undef CYBER_CIPHER_WORK
#undef CYBER_CIPHER_STEP
