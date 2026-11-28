class_name PSModsRegistry
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

const MODS: Array = []

static var _paths: Dictionary = {}

static func _cls(name: String) -> Script:
	if _paths.is_empty():
		for c: Variant in ProjectSettings.get_global_class_list():
			_paths[String(c["class"])] = c["path"]
	return load(_paths[name])

static func table(mod: String, data_type: String) -> Variant:
	return null
