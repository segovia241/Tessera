class_name BattleDexEntry
extends Resource

@export var id: StringName = &""
@export var name: String = ""
@export var num: int = 0
@export var gen: int = 0
@export var is_nonstandard: String = ""
@export var extra: Dictionary = {}
@export_storage var key_order: Dictionary = {}
@export_storage var raw_keys: PackedStringArray = PackedStringArray()


func get_id() -> StringName:
	if id.is_empty() and not resource_path.is_empty():
		return StringName(resource_path.get_file().get_basename())
	return id


func is_standard() -> bool:
	return is_nonstandard.is_empty()
