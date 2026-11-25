class_name PSDexSpeciesMod
extends RefCounted

static var EMPTY_SPECIES: Variant = null

static func _static_init() -> void:
	EMPTY_SPECIES = PSUtils.deepFreeze(PSSpecies.new({"id": "", "name": "", "exists": false, "tier": "Illegal", "doublesTier": "Illegal", "natDexTier": "Illegal", "isNonstandard": "Custom"}))
