class_name TBattleMessageBox
extends PanelContainer
## The battle's message line. `menu_space` is an empty node under the text that keeps it clear of
## the command row while that is open. A message is typed out at the player's text speed, as pokebw2's battle
## text is; A, B or a tap finishes it at once. A tap or click on a typed message emits `advanced`
## (the presenter uses it to skip a wait).

signal advanced
signal typed

const PROMPT_SHADOW: Color = Color(0.06, 0.07, 0.1, 1.0)
## Where the box stands while a menu row shows: right above the row (offsets from the bottom), its
## text clear of the Back button at the row's left end.
const ABOVE_ROW_TOP: float = -150.0
const ABOVE_ROW_BOTTOM: float = -104.0
const ABOVE_ROW_LEFT_MARGIN: float = 136.0

@export var label: Label
@export var menu_space: Control

var _typing: bool = false
var _home: Vector2 = Vector2.ZERO
var _wait: int = 0


func _ready() -> void:
	if label != null:
		label.text = tr(StringName(label.text))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_home = Vector2(offset_top, offset_bottom)
	reserve_menu_space(false)
	set_process(false)


## Shows `p_text`, typed letter by letter unless `at_once` or the text speed is instant.
func show_text(p_text: String, at_once: bool = false) -> void:
	if label == null:
		return
	label.text = p_text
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


## Moves the box right above the command, move or target row while one shows: it draws no panel
## there, so the row's plates stand on the battle field and the prompt keeps only its shadow.
func reserve_menu_space(on: bool) -> void:
	if menu_space != null:
		menu_space.visible = false
	if on:
		var bare: StyleBoxEmpty = StyleBoxEmpty.new()
		bare.content_margin_left = ABOVE_ROW_LEFT_MARGIN
		add_theme_stylebox_override(&"panel", bare)
		offset_top = ABOVE_ROW_TOP
		offset_bottom = ABOVE_ROW_BOTTOM
		if label != null:
			label.add_theme_color_override(&"font_shadow_color", PROMPT_SHADOW)
			label.add_theme_constant_override(&"shadow_offset_x", 1)
			label.add_theme_constant_override(&"shadow_offset_y", 1)
	else:
		set_text_hidden(false)
		remove_theme_stylebox_override(&"panel")
		if _home != Vector2.ZERO:
			offset_top = _home.x
			offset_bottom = _home.y
		if label != null:
			label.remove_theme_color_override(&"font_shadow_color")
			label.remove_theme_constant_override(&"shadow_offset_x")
			label.remove_theme_constant_override(&"shadow_offset_y")


func _gui_input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if (touch != null and touch.pressed) or (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT):
		if _typing:
			finish_typing()
		else:
			advanced.emit()
		accept_event()


## Keeps the text but draws none of it (the line over a menu row in doubles).
func set_text_hidden(off: bool) -> void:
	if label != null:
		label.self_modulate.a = 0.0 if off else 1.0
