class_name PSRequireRegistry
extends RefCounted

static var _paths: Dictionary = {}

static func _cls(name: String) -> Script:
	if _paths.is_empty():
		for c: Variant in ProjectSettings.get_global_class_list():
			_paths[String(c["class"])] = c["path"]
	return load(_paths[name])

static func module(path: String) -> Variant:
	return null
