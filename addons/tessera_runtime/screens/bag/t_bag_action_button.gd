class_name TBagActionButton
extends Control
## One entry of the bag's item menu (Use, Give, Toss, Register, Cancel). Clicking `button` runs it.

signal chosen(entry: TBagActionButton)

@export var button: BaseButton
@export var title_label: Label
## Visible while the entry is selected. Without it the screen's cursor marks it.
@export var selected_frame: CanvasItem

var action_id: StringName = &""


func setup(id: StringName, title_key: String) -> void:
	action_id = id
	if title_label != null:
		title_label.text = title_key
	set_selected(false)
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


func _on_pressed() -> void:
	chosen.emit(self)
