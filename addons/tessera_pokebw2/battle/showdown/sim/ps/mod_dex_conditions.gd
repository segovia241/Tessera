class_name PSDexConditionsMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var EMPTY_CONDITION: Variant = null

static func _static_init() -> void:
	EMPTY_CONDITION = PSUtils.deepFreeze(PSCondition.new({"name": "", "exists": false}))
