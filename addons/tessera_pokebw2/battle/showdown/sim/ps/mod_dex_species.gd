class_name PSDexSpeciesMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var EMPTY_SPECIES: Variant = null

static func _static_init() -> void:
	EMPTY_SPECIES = PSUtils.deepFreeze(PSSpecies.new({"id": "", "name": "", "exists": false, "tier": "Illegal", "doublesTier": "Illegal", "natDexTier": "Illegal", "isNonstandard": "Custom"}))
