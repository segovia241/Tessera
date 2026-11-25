class_name TSaveSection
extends RefCounted
## One part of a save file, owned by one game system. Register it with [method TSave.register_section].
## [member id] names it in the file: prefix the ids of module sections with the module name, like
## `mymodule.party`. Raise [member version] when the shape returned by [method write] changes and convert
## older data in [method migrate]. Values must be plain data (numbers, strings, vectors, arrays,
## dictionaries); objects are never stored.

var id: StringName = &""
var version: int = 1


func reset() -> void:
	pass


func write() -> Dictionary:
	return {}


func read(_data: Dictionary) -> void:
	pass


func migrate(data: Dictionary, _from_version: int) -> Dictionary:
	return data


func summary() -> Dictionary:
	return {}
