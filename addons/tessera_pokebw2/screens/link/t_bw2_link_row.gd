class_name TBw2LinkRow
extends Button
## A row or a button of the connection screen (`TBw2LinkScreen`): a room found on the network, a
## player of the room, or one of the bar's buttons. The screen fills `name_label` and `detail_label`
## and shows `selected_frame` while the cursor is on it and `disabled_frame` while it cannot be
## used; any of them may be left empty. A row that cannot be used stays pressable (`unavailable`):
## the screen answers it with its refusal sound, as the C-Gear does (SEQ_SE_SYS_100).

@export var name_label: Label
@export var detail_label: Label
@export var selected_frame: CanvasItem
@export var disabled_frame: CanvasItem
## A text key the screen's hint shows while this is selected (on a screen with a hub).
@export var hint: String = ""

var unavailable: bool = false


func set_texts(title: String, detail: String) -> void:
	if name_label != null:
		name_label.text = title
	if detail_label != null:
		detail_label.text = detail


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


func set_enabled(on: bool) -> void:
	unavailable = not on
	if disabled_frame != null:
		disabled_frame.visible = not on
