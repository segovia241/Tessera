class_name TBattleMessageBox
extends PanelContainer
## The battle's message line. `menu_space` is an empty node that keeps text clear of the command
## menu while it is open. A tap or click emits `advanced` (the presenter uses it to skip a wait).

signal advanced

@export var label: Label
@export var menu_space: Control


func _ready() -> void:
	if label != null:
		label.text = tr(StringName(label.text))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	reserve_menu_space(false)


func show_text(p_text: String) -> void:
	if label != null:
		label.text = p_text


func text() -> String:
	return label.text if label != null else ""


func reserve_menu_space(on: bool) -> void:
	if menu_space != null:
		menu_space.visible = on


func _gui_input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if (touch != null and touch.pressed) or (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT):
		advanced.emit()
		accept_event()
