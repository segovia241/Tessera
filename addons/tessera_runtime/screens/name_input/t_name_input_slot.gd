class_name TNameInputSlot
extends Control
## One character position of the text being written, shown while the text has a short maximum
## length: its character, its underscore and the mark of the position being written.

## Shows the character written at this position.
@export var character_label: Label
## The underscore of a position that is not the one being written.
@export var bar: CanvasItem
## Shown instead of `bar` on the position the next character goes to.
@export var caret: CanvasItem


func show_slot(character: String, current: bool) -> void:
	if character_label != null:
		character_label.text = character
	if caret != null:
		caret.visible = current
	if bar != null:
		bar.visible = not current or caret == null
