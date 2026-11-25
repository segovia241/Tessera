class_name PSDeferredHandler
extends RefCounted

var table: String
var id: String
var path: Array
var _real: JSFunction
var _resolved: bool = false


func _init(t: String, i: String, p: Array) -> void:
	table = t
	id = i
	path = p


func run(this_arg: Variant, ...args: Array) -> Variant:
	if not _resolved:
		_resolved = true
		var res: Variant = BattleDex._fetch(table, id)
		if res != null:
			var target: Variant = PSDexBridge.entry_data(table, res)
			for k: Variant in path:
				target = target[k] if (target is Dictionary and target.has(k)) or (target is Array and k < target.size()) else null
				if target == null:
					break
			if target is JSFunction:
				_real = target
	if _real == null:
		return null
	return _real.invoke(this_arg, args)
