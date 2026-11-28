class_name PSDexItemsMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var EMPTY_ITEM: Variant = null

static func _static_init() -> void:
	EMPTY_ITEM = PSUtils.deepFreeze(PSItem.new({"name": "", "exists": false}))
