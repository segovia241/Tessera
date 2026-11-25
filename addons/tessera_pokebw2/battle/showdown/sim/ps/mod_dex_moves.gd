class_name PSDexMovesMod
extends RefCounted

static var EMPTY_MOVE: Variant = null

static func _static_init() -> void:
	EMPTY_MOVE = PSUtils.deepFreeze(PSDataMove.new({"name": "", "exists": false}))
