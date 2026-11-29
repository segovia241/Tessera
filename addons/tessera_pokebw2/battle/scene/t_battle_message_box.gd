class_name TBattleMessageBox
extends PanelContainer
## The battle's message line, inside the bottom bar. `menu_space` is an empty node under the text
## (unused by this layout). A message is typed out at the player's text speed, as pokebw2's battle
## text is; A, B or a tap finishes it at once. A tap or click on a typed message emits `advanced`
## (the presenter uses it to skip a wait).

signal advanced
signal typed
## The text was replaced (also by an empty one).
signal text_changed

@export var label: Label
@export var menu_space: Control

var _typing: bool = false
var _wait: int = 0


func _ready() -> void:
	if label != null:
		label.text = tr(StringName(label.text))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	reserve_menu_space(false)
	set_process(false)


## Shows `p_text`, typed letter by letter unless `at_once` or the text speed is instant.
func show_text(p_text: String, at_once: bool = false) -> void:
	if label == null:
		return
	label.text = p_text
	text_changed.emit()
	_typing = not at_once and not p_text.is_empty() and _speed() < TSettings.TEXT_INSTANT
	label.visible_characters = 0 if _typing else -1
	_wait = 0
	set_process(_typing)


func is_typing() -> bool:
	return _typing


func finish_typing() -> void:
	if not _typing:
		return
	_typing = false
	set_process(false)
	if label != null:
		label.visible_characters = -1
	typed.emit()


func _speed() -> int:
	return int(TSettings.value(TSettings.TEXT_SPEED, TSettings.TEXT_MID))


func _process(_delta: float) -> void:
	if not _typing:
		return
	if TGameInput.is_just_pressed(&"interact") or TGameInput.is_just_pressed(&"cancel"):
		finish_typing()
		return
	if _wait > 0:
		_wait -= 1
		return
	var step: int = TBw2MessageStyle.CHAR_FRAMES[clampi(_speed(), 0, TBw2MessageStyle.CHAR_FRAMES.size() - 1)]
	label.visible_characters += maxi(1, -step)
	_wait = maxi(0, step)
	if label.visible_characters >= label.get_total_character_count():
		finish_typing()


func text() -> String:
	return label.text if label != null else ""


## Hides the text while the command, move or target menu fills the bottom bar (the text is kept).
func reserve_menu_space(on: bool) -> void:
	if menu_space != null:
		menu_space.visible = false
	if label != null:
		label.visible = not on


func _gui_input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if (touch != null and touch.pressed) or (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT):
		if _typing:
			finish_typing()
		else:
			advanced.emit()
		accept_event()
