class_name KuroniaUiPillButton
extends Button
## Kuronia's pill button (the save screen's "Guardar tu progreso"): a white pill that turns dark with
## a cursor on its left while it is the selected item. A touch presses it as any button.
## The look is the scene's (`Normal` and `Selected` hold the pill, the text and the cursor); this
## script only puts `text_key` in both texts when it is not empty. Instance the scene, set `text_key`,
## and give the screen's `*_selected_frame` the `Selected` node.

## The translation key shown on the pill. Empty keeps the scene's sample text.
@export var text_key: String = ""
## The texts of the normal and of the selected pill.
@export var labels: Array[Label] = []


func _ready() -> void:
	if text_key.is_empty():
		return
	for label: Label in labels:
		if label != null:
			label.text = text_key
