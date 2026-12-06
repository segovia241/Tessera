class_name TBagActionButton
extends Control
## One entry of the bag's item menu (Use, Give, Toss, Register, Cancel). Clicking `button` runs it.

signal chosen(entry: TBagActionButton)

@export var button: BaseButton
@export var title_label: Label
## Visible while the entry is selected. Without it the screen's cursor marks it.
@export var selected_frame: CanvasItem
## Visible while the entry is not selected (a design whose selected look has its own text).
@export var normal_frame: CanvasItem
## More labels that show the entry's text, as `title_label`.
@export var more_title_labels: Array[Label] = []

var action_id: StringName = &""


func setup(id: StringName, title_key: String) -> void:
	action_id = id
	var labels: Array[Label] = [title_label]
	labels.append_array(more_title_labels)
	for label: Label in labels:
		if label != null:
			label.text = title_key
	set_selected(false)
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on
	if normal_frame != null:
		normal_frame.visible = not on


func _on_pressed() -> void:
	chosen.emit(self)
