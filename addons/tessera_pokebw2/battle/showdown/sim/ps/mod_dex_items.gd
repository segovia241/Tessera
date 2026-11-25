class_name PSDexItemsMod
extends RefCounted

static var EMPTY_ITEM: Variant = null

static func _static_init() -> void:
	EMPTY_ITEM = PSUtils.deepFreeze(PSItem.new({"name": "", "exists": false}))
