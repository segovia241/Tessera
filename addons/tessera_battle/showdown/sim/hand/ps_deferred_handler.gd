class_name PSDeferredHandler
extends RefCounted

var table: String = ""
var id: String = ""
var path: Array = []
var _real: JSFunction
var _resolved: bool = false


func _init(entry_table: String, entry_id: String, handler_path: Array) -> void:
	table = entry_table
	id = entry_id
	path = handler_path


func run(this_arg: Variant, ...args: Array) -> Variant:
	if not _resolved:
		_resolved = true
		var resource: BattleDexEntry = BattleDex._fetch(table, id)
		if resource != null:
			var target: Variant = PSDexBridge.entry_data(table, resource)
			for key: Variant in path:
				target = target[key] if (target is Dictionary and (target as Dictionary).has(key)) \
					or (target is Array and key < (target as Array).size()) else null
				if target == null:
					break
			if target is JSFunction:
				_real = target
	if _real == null:
		return null
	return _real.invoke(this_arg, args)
