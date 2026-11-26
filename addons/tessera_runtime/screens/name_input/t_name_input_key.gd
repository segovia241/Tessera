class_name TNameInputKey
extends BaseButton
## A key of the text entry keyboard: a character, one of the special keys or a page tab. The scene
## is free to draw it as it likes; the screen presses it with the pad, the pointer presses it as
## the button it is.

enum Kind { CHARACTER, DELETE, CONFIRM, SHIFT, SPACE, PAGE }

## What the key does. Character keys and page tabs are created by the screen; the special keys
## are placed in the board scene with their kind set.
@export var kind: Kind = Kind.CHARACTER
## Shows the key's character, or the name of a tab. Special keys keep the text of their scene.
@export var label: Label
## The lit look of the key, drawn over it: it pulses while the cursor is on the key, flashes
## when the key is pressed and stays on for the tab of the page shown and for shift while on.
@export var lit: CanvasItem

## The text of a special key: a translation key. Character keys and tabs take theirs from the
## page.
@export var title: String = ""

var character: String = ""
var page_index: int = -1


func _ready() -> void:
	if label != null and not title.is_empty():
		label.text = title


func show_character(value: String) -> void:
	character = value
	if label != null:
		label.text = "" if value == " " else value


func show_tab(index: int, tab_title: String) -> void:
	page_index = index
	if label != null:
		label.text = tab_title


func set_glow(amount: float) -> void:
	if lit == null:
		return
	lit.visible = amount > 0.0
	lit.modulate.a = clampf(amount, 0.0, 1.0)
