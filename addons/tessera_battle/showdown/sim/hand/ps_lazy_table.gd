class_name PSLazyTable
extends RefCounted

var _ids: Variant = null
var _id_set: Dictionary = {}
var _loader: Callable
var _all_ids: Callable
var _cache: Dictionary = {}
var _deleted: Dictionary = {}
var _extra: Array = []
var loaded_count: int = 0


func _init(loader: Callable, ids: Variant = null, all_ids: Callable = Callable()) -> void:
	_loader = loader
	_ids = ids
	_all_ids = all_ids
	if ids is Array:
		for id: Variant in ids:
			_id_set[String(id)] = true


func _js_get(k: Variant) -> Variant:
	var id: String = String(k)
	if _cache.has(id):
		return _cache[id]
	if _deleted.has(id):
		return null
	if _ids is Array and not _known(id):
		return null
	var v: Variant = _loader.call(id)
	_cache[id] = v
	loaded_count += 1
	return v


func _known(id: String) -> bool:
	return _id_set.has(id)


func _js_has(k: Variant) -> bool:
	return _js_get(k) != null


func _js_set(k: Variant, v: Variant) -> void:
	var id: String = String(k)
	_cache[id] = v
	_deleted.erase(id)
	if _ids is Array and not _known(id):
		_extra.append(id)
		_id_set[id] = true


func _js_del(k: Variant) -> void:
	var id: String = String(k)
	_cache.erase(id)
	_deleted[id] = true


func _js_keys() -> Array:
	var exact: bool = _ids is Array
	if _ids == null:
		_ids = _all_ids.call() if _all_ids.is_valid() else []
		for id: Variant in _ids:
			_id_set[String(id)] = true
	var out: Array = []
	for id: Variant in (_ids as Array) + _extra:
		if _deleted.has(id):
			continue
		if _cache.has(id):
			if _cache[id] != null:
				out.append(id)
		elif exact or _js_get(id) != null:
			out.append(id)
	return out


func has(k: Variant) -> bool:
	return _js_has(k)


func get_entry(k: Variant) -> Variant:
	return _js_get(k)
