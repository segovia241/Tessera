@tool
class_name TesseraScriptTrigger
extends Node2D
## Cells that run an event script when the player finishes a step on them (pokeemerald's coord
## events). Place it on its first cell anywhere under a TesseraMap; `size` makes it cover more
## cells to the right and down. The script runs with nobody talked to: use `lockall`.

## The script to run: a label of the map's script file, or "res://file.pks:Label".
@export var script_label: String = ""
## Cells the trigger covers, from the cell it is placed on.
@export var size: Vector2i = Vector2i.ONE:
	set(value):
		size = value.max(Vector2i.ONE)
		queue_redraw()
## Only run while this variable equals `trigger_value`. Empty always runs. The script changes the
## variable so it does not run again.
@export var trigger_var: String = ""
@export var trigger_value: int = 0
## Do not run once this flag is set. The script sets it to run only once.
@export var done_flag: String = ""


func first_cell(map: TesseraMap) -> Vector2i:
	return map.local_to_cell(map.to_local(global_position))


func covers(map: TesseraMap, cell: Vector2i) -> bool:
	return Rect2i(first_cell(map), size).has_point(cell)


func can_trigger() -> bool:
	if script_label.is_empty():
		return false
	if not done_flag.is_empty() and TScript.get_flag(done_flag):
		return false
	return trigger_var.is_empty() or TScript.get_var(trigger_var) == trigger_value


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var tile: float = 16.0
	draw_rect(Rect2(Vector2(-tile / 2.0, -tile / 2.0), Vector2(size) * tile), Color(0.3, 0.85, 0.4, 0.35))
