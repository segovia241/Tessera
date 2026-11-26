@tool
class_name TesseraEvent
extends Node
## Gives a character an event script. Add it as a child of a TesseraActor: talking to the
## character runs the script. Its fields are the ones of an object event in pokeemerald.

## The script to run: a label of the map's script file (the `script_file` of its
## TesseraMapScripts), or "res://file.pks:Label" for a script of another file.
@export var script_label: String = "":
	set(value):
		script_label = value
		update_configuration_warnings()
## What the character says when it has no script: a text or a translation key.
@export_multiline var message: String = ""
## Number scripts use for this character (`applymovement(3, ...)`, `removeobject(3)`). 0 leaves
## it without one; scripts can still use the name of the character's node.
@export_range(0, 254) var local_id: int = 0
## When this flag is set the character does not come out. `removeobject` sets it.
@export var event_flag: String = ""


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var map: TesseraMap = TesseraMapScripts.map_of(self)
	if map != null:
		TesseraMapScripts.of(map, true).add_event(self)


func has_script() -> bool:
	return not script_label.is_empty() or not message.is_empty()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	if not (get_parent() is TesseraActor):
		warnings.append("TesseraEvent must be a child of a TesseraActor.")
	return warnings
