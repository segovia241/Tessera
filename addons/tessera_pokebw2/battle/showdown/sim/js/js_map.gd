class_name JSMap
extends PSObject

var _d: Dictionary = {}


func _init(p_entries: Variant = null) -> void:
	if p_entries != null and not JS.nullish(p_entries):
		for e: Variant in JS.iter(p_entries):
			set_(e[0], e[1])


func get_(k: Variant) -> Variant:
	var e: Variant = _d.get(_k(k))
	return e[1] if e != null else null


func set_(k: Variant, v: Variant) -> JSMap:
	_d[_k(k)] = [k, v]
	return self


func has(k: Variant) -> bool:
	return _d.has(_k(k))


func delete(k: Variant) -> bool:
	return _d.erase(_k(k))


func clear() -> void:
	_d.clear()


var size: int:
	get:
		return _d.size()


func keys() -> Array:
	return _d.values().map(func(e: Array) -> Variant: return e[0])


func values() -> Array:
	return _d.values().map(func(e: Array) -> Variant: return e[1])


func entries() -> Array:
	return _d.values().map(func(e: Array) -> Array: return [e[0], e[1]])


func forEach(f: Variant) -> void:
	for e: Variant in entries():
		JS.call_fn(f, null, [e[1], e[0], self])


func _js_iter() -> Array:
	return entries()


static func _k(k: Variant) -> Variant:
	if typeof(k) == TYPE_OBJECT and k != null:
		return k.get_instance_id()
	if typeof(k) == TYPE_FLOAT:
		return JS.num(k)
	if typeof(k) == TYPE_STRING_NAME:
		return String(k)
	return k
