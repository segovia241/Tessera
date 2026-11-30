class_name TBw2LinkRow
extends Button
## A row or a button of the connection screen (`TBw2LinkScreen`): a room found on the network, a
## player of the room, or one of the bar's buttons. The screen fills `name_label` and `detail_label`
## and shows `selected_frame` while the cursor is on it; any of them may be left empty.

@export var name_label: Label
@export var detail_label: Label
@export var selected_frame: CanvasItem


func set_texts(title: String, detail: String) -> void:
	if name_label != null:
		name_label.text = title
	if detail_label != null:
		detail_label.text = detail


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on
