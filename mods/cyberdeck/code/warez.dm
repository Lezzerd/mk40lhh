// ---------------------------------------------------------------------------
// WAREZ -- только тексты: чужие скрипты подписаны релиз-группой, автором и его почерком. Никакой графики: ни логотипов,
// ни полос, ни подписей на ядрах и экранах. Не расширять без просьбы.
//  * у кодов ИИ подписи нет -- и это страшнее;
//  * софт сисопа лицензионный, сухой, с копирайтом DAIS;
//  * названия групп и ников выдуманы; настоящих не брать.
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Релизы: кто собрал скрипт и что приписал
// ---------------------------------------------------------------------------
/singleton/cyber_script
	/// релиз-группа; пусто -- файл без подписи
	var/crew
	var/cracker
	var/greet

/// Исходник вместе с подписью: его показывают осмотр чипа, deckware и ладонь.
/singleton/cyber_script/proc/nfo()
	if (maker && !crew)
		return "(c) [maker]. All rights reserved.\nproduct .... [name]\ntype ....... [stock_max ? "burns after use" : "stays in deck"]\n----------------\n[source]"
	if (!crew)
		return source
	return "-=\[ [crew] \]=-\nrelease .... [name][maker ? "\nfor ........ [maker]" : ""]\ncracker .... [cracker]\ntype ....... [stock_max ? "burns after use" : "stays in deck"]\n----------------\n[source]\n----------------\n[greet]"

/singleton/cyber_script/ping
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: everybody who not sleep"
/singleton/cyber_script/parry
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: my fencing teacher"
/singleton/cyber_script/shiv
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: block four, second floor"
/singleton/cyber_script/lance
	crew = "NIGHT SHIFT"
	cracker = "sVeTkA"
	greet = "GrEeTz: girl from shop nine"
/singleton/cyber_script/breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: NIGHT SHIFT. no greetz: TERRA"
/singleton/cyber_script/hard_breach
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: accounting, for the list of serials"
/singleton/cyber_script/aegis
	crew = "TSEH 3"
	cracker = "ligovka^3"
	greet = "greetz: people who we do not name"
/singleton/cyber_script/proxy
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: everybody who still seed"
/singleton/cyber_script/backdoor
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: player two"
/singleton/cyber_script/tapeworm
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: canteen of the dome"
/singleton/cyber_script/hook
	crew = "KUPOL"
	cracker = "06orpeb"
	greet = "greetz: fishermen. there is no fish here"
/singleton/cyber_script/sudo
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: who turn the sound ON"
/singleton/cyber_script/logic_bomb
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: nobody. last layer i did not test"
/singleton/cyber_script/turncoat
	crew = "KUZNYA"
	cracker = "MACTEP"
	greet = "greetz: customs"
/singleton/cyber_script/protocol
	crew = "GOOD MANNERS"
	cracker = "v3rn1s4zh"
	greet = "thank you for using our software. please come again"
// чужое оружие ИИ подписи не имеет
/singleton/cyber_script/protocol/ai
	crew = null

/singleton/cyber_script/tech/nfo()
	return "(c) DAIS. Licensed to this vessel. Single seat.\nUnauthorised copies report themselves.\n----------------\n[source]"

/singleton/cyber_script/sysop_lift/nfo()
	return "(c) DAIS. Licensed to this vessel. Single seat.\n----------------\n[source]"

/// Новые имена -- поверх прежних команд: старые тоже работают.
/proc/cyber_release_command(cmd)
	var/static/list/releases = list(
		"crack"      = "breach",
		"serial"     = "breach hard",
		"keygen"     = "sudo",
		"seed"       = "install proxy",
		"trainer"    = "install backdoor",
		"matryoshka" = "bomb",
		"zatochka"   = "shiv",
		"shilo"      = "lance",
		"krysha"     = "aegis",
		"perekup"    = "turncoat",
		"friendship" = "druzhba")
	return releases[cmd]

