// ---------------------------------------------------------------------------
// ФИРМЫ. Чужая версия скрипта, кода или протокола -- подтип оригинала (versions.dm):
//   maker     кто выпустил; виден после расшифровки в deckware и в .NFO. О повадке игра молчит;
//   base      оригинал. Две версии одного скрипта в гнёзда одной деки не встают;
//   hand_color  цвет версии: значок тот же, что у оригинала, перекрашен целиком.
// botctl с завода умеет только код с common = TRUE (SEED и SERIAL). Всему остальному -- своему и чужому -- деку
// учит первый же файл .NSX, а его собирают из найденного в Сети исходника.
// Дека фирмы -- decks.dm.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/maker
	/// тип оригинала; пусто -- это он и есть
	var/base
	/// код, который любая дека собирает с завода
	var/common = FALSE

/singleton/cyber_script/proxy
	common = TRUE
/singleton/cyber_script/hard_breach
	common = TRUE

/singleton/cyber_script/proc/title()
	return maker ? "[name] ([maker])" : name

/// Отказ оригинала, но под именем версии.
/singleton/cyber_script/proc/own_words(text)
	if (!base)
		return text
	var/singleton/cyber_script/B = GET_SINGLETON(base)
	return replacetext(text, B.name, name)

/singleton/cyber_script/proc/same_line(singleton/cyber_script/S)
	return istype(S) && (base || type) == (S.base || S.type)

/// Матрица, которая красит готовый значок в цвет версии; у оригиналов -- null.
/proc/cyber_glyph_tint(entry)
	var/singleton/cyber_script/S = entry
	if (!istype(S) || !S.base)
		return null
	var/static/list/tints = list()
	. = tints[S.hand_color]
	if (.)
		return
	var/r = hex2num(copytext(S.hand_color, 2, 4)) / 255
	var/g = hex2num(copytext(S.hand_color, 4, 6)) / 255
	var/b = hex2num(copytext(S.hand_color, 6, 8)) / 255
	. = list(0.45 * r, 0.45 * g, 0.45 * b, 0.65 * r, 0.65 * g, 0.65 * b, 0.35 * r, 0.35 * g, 0.35 * b)
	tints[S.hand_color] = .

/obj/item/organ/internal/augment/active/cyberdeck
	/// код, которому деку научили: его она умеет собирать
	var/list/known_code = list()

/// Есть ли в деке скрипт этой линейки: оригинал или любая версия.
/obj/item/organ/internal/augment/active/cyberdeck/proc/has_line(path)
	for (var/singleton/cyber_script/S in loaded())
		if (istype(S, path))
			return S

/// Занято ли гнездо этой же линейкой.
/obj/item/organ/internal/augment/active/cyberdeck/proc/has_version(singleton/cyber_script/N)
	for (var/singleton/cyber_script/S in scripts)
		if (S.same_line(N))
			return TRUE

/// Какой код эта дека может заказать ботнету.
/obj/item/organ/internal/augment/active/cyberdeck/proc/buildable()
	. = list()
	for (var/singleton/cyber_script/S in cyber_code_list())
		if (S.common || endless || (S in known_code))
			. += S
