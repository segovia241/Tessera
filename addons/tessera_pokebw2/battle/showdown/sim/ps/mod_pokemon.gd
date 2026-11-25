class_name PSPokemonMod
extends RefCounted

static var RESTORATIVE_BERRIES: Variant = null

static func _static_init() -> void:
	RESTORATIVE_BERRIES = JSSet.new(["leppaberry", "aguavberry", "enigmaberry", "figyberry", "iapapaberry", "magoberry", "sitrusberry", "wikiberry", "oranberry"])
