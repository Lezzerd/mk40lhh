// ---------------------------------------------------------------------------
// ЛОДАУТ. Вкладка Augments строится из подтипов /datum/gear/augment; установку в
// нужную конечность делает базовый spawn_in_storage_or_drop (get_valid_parent_organ,
// surgery_configure, replaced, onRoundstart), поэтому достаточно указать path.
// ---------------------------------------------------------------------------
/datum/gear/augment/cyberdeck
	display_name = "cyberdeck"
	path = /obj/item/organ/internal/augment/active/cyberdeck/dais
	cost = 4

/datum/gear/augment/neuroport
	display_name = "neuroport"
	path = /obj/item/organ/internal/augment/active/item/neuroport
	cost = 3
