class_name PSDexAbilitiesMod
extends RefCounted

static var EMPTY_ABILITY: Variant = null

static func _static_init() -> void:
	EMPTY_ABILITY = PSUtils.deepFreeze(PSAbility.new({"id": "", "name": "", "exists": false}))
