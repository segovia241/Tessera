class_name TMessageChoice
extends Control
## One row of the choices of a message box: a cursor that shows on the selected row and the text
## of the option. Pointing at it selects it and a click or tap picks it.

signal hovered(index: int)
signal picked(index: int)

## Shown only while this row is the selected one.
@export var cursor: TextureRect
## The text of the option.
@export var label: TMessageText

var index: int = 0
var selected: bool = false


func setup(row: int, text: String, style: TMessageStyle) -> void:
	index = row
	if cursor != null:
		cursor.texture = style.cursor
		if style.cursor != null:
			cursor.custom_minimum_size = style.cursor.get_size() * style.pixel_scale
	if label != null:
		label.instant = true
		label.apply_style(style)
		label.set_message(text)
	set_selected(false)
	update_minimum_size()


func set_selected(on: bool) -> void:
	selected = on
	if cursor != null:
		cursor.self_modulate.a = 1.0 if on else 0.0


func option_text() -> String:
	return label.shown_text() if label != null else ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		hovered.emit(index)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered.emit(index)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			hovered.emit(index)
			picked.emit(index)
			accept_event()
	elif event is InputEventScreenTouch:
		if (event as InputEventScreenTouch).pressed:
			hovered.emit(index)
			picked.emit(index)
			accept_event()
