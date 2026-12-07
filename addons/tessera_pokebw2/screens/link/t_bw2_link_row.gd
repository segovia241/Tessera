class_name TBw2LinkRow
extends Button
## A row or a button of the connection screen (`TBw2LinkScreen`): a room found on the network, a
## player of the room, or one of the bar's buttons. The screen fills `name_label` and `detail_label`
## and shows `selected_frame` while the cursor is on it and `disabled_frame` while it cannot be
## pressed; any of them may be left empty.

@export var name_label: Label
@export var detail_label: Label
@export var selected_frame: CanvasItem
@export var disabled_frame: CanvasItem
## A text key the screen's hint shows while this is selected (on a screen with a hub).
@export var hint: String = ""


func set_texts(title: String, detail: String) -> void:
	if name_label != null:
		name_label.text = title
	if detail_label != null:
		detail_label.text = detail


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


func set_enabled(on: bool) -> void:
	disabled = not on
	if disabled_frame != null:
		disabled_frame.visible = not on
