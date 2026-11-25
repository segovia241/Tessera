class_name PSDexConditionsMod
extends RefCounted

static var EMPTY_CONDITION: Variant = null

static func _static_init() -> void:
	EMPTY_CONDITION = PSUtils.deepFreeze(PSCondition.new({"name": "", "exists": false}))
