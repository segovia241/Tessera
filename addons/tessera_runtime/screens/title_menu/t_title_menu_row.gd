class_name TTitleMenuRow
extends Control
## One entry of the title menu. The scene is free to lay it out; a click or tap on it emits
## `pressed`. The row of Continue may hold `previews`, where the save's previews are placed.

signal pressed

## Shows the entry's name.
@export var title_label: Label
## Shown only while the row is the selected one. Optional: the screen's cursor marks it too.
@export var selected_frame: CanvasItem
## Shown only while the row is not the selected one (a frame the selected one replaces).
@export var idle_frame: CanvasItem
## Shown while the entry says it is new.
@export var new_mark: CanvasItem
## Where the previews of the save go, when this is the row of Continue.
@export var previews: Container

var entry: TTitleMenu.Entry = null
var is_selected: bool = false


func setup(shown: TTitleMenu.Entry) -> void:
	entry = shown
	if title_label != null:
		title_label.text = shown.title_key
	if new_mark != null:
		new_mark.visible = shown.shows_new()
	set_selected(is_selected)


func set_selected(on: bool) -> void:
	is_selected = on
	if selected_frame != null:
		selected_frame.visible = on
	if idle_frame != null:
		idle_frame.visible = not on


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
