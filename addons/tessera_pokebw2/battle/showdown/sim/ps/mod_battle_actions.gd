class_name PSBattleActionsMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var CHOOSABLE_TARGETS: Variant = null

static func _static_init() -> void:
	CHOOSABLE_TARGETS = JSSet.new(["normal", "any", "adjacentAlly", "adjacentAllyOrSelf", "adjacentFoe"])
