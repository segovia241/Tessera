class_name JSSet
extends RefCounted

var _d: Dictionary = {}


func _init(items: Variant = null) -> void:
	if items != null and not JS.nullish(items):
		for x: Variant in JS.iter(items):
			add(x)


func add(v: Variant) -> JSSet:
	var k: Variant = JSMap._k(v)
	if not _d.has(k):
		_d[k] = v
	return self


func has(v: Variant) -> bool:
	return _d.has(JSMap._k(v))


func delete(v: Variant) -> bool:
	return _d.erase(JSMap._k(v))


func clear() -> void:
	_d.clear()


var size: int:
	get:
		return _d.size()


func values() -> Array:
	return _d.values()


func keys() -> Array:
	return _d.values()


func forEach(f: Variant) -> void:
	for v: Variant in values():
		JS.call_fn(f, null, [v, v, self])


func _js_iter() -> Array:
	return values()
