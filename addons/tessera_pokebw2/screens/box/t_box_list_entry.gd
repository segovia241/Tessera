class_name TBoxListEntry
extends Control
## One box in the storage screen's list of boxes (`TBoxScreen.box_list_entry`): its name, how many
## Pokémon it holds, a bar that fills with them and a frame on the box under the list's cursor.
## Every part is optional; restyle it in its scene.

@export var name_label: Label
## Written with `count_format` (`{count}`, `{size}`).
@export var count_label: Label
@export var count_format: String = "{count}/{size}"
## Its width goes from 0 to `fill_width` as the box fills.
@export var fill: Control
@export var fill_width: float = 64.0
## Shown on the box under the cursor.
@export var current_frame: CanvasItem


func show_box(box_name: String, count: int, capacity: int) -> void:
	if name_label != null:
		name_label.text = box_name
	if count_label != null:
		count_label.text = count_format.format({"count": count, "size": capacity})
	if fill != null:
		fill.size.x = roundf(fill_width * float(count) / float(maxi(1, capacity)))
		fill.visible = count > 0
	set_current(false)


func set_current(on: bool) -> void:
	if current_frame != null:
		current_frame.visible = on
