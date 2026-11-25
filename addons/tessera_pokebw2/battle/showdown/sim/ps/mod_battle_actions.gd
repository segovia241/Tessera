class_name PSBattleActionsMod
extends RefCounted

static var CHOOSABLE_TARGETS: Variant = null

static func _static_init() -> void:
	CHOOSABLE_TARGETS = JSSet.new(["normal", "any", "adjacentAlly", "adjacentAllyOrSelf", "adjacentFoe"])
