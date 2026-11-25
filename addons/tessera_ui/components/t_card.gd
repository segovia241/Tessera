class_name TCard
extends PanelContainer
## Rounded surface that groups content. When [member clickable] is on it reacts to hover, press
## and keyboard activation and emits [signal pressed] on a tap (drags are ignored so it can live
## inside a ScrollContainer on touch screens).

signal pressed

const TAP_SLOP: float = 12.0

## Makes the card react to taps and emit [signal pressed].
@export var clickable: bool = false: set = set_clickable

var variation_normal: StringName = TTokens.CARD
var variation_hover: StringName = TTokens.CARD_HOVER
var variation_pressed: StringName = TTokens.CARD_PRESSED

var _hovered: bool = false
var _pressing: bool = false
var _press_position: Vector2 = Vector2.ZERO


func _init() -> void:
	theme_type_variation = variation_normal
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)
	set_clickable(clickable)


func set_variations(normal: StringName, hover: StringName, pressed_variation: StringName) -> void:
	variation_normal = normal
	variation_hover = hover
	variation_pressed = pressed_variation
	_refresh()


func set_clickable(value: bool) -> void:
	clickable = value
	mouse_filter = Control.MOUSE_FILTER_PASS if value else Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL if value else Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
	_refresh()


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_pressing = true
			_press_position = mb.position
		else:
			var was_pressing: bool = _pressing
			_pressing = false
			if was_pressing and mb.position.distance_to(_press_position) <= TAP_SLOP \
					and Rect2(Vector2.ZERO, size).has_point(mb.position):
				pressed.emit()
		_refresh()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and _pressing and mm.position.distance_to(_press_position) > TAP_SLOP:
		_pressing = false
		_refresh()
		return
	if event.is_action_pressed(&"ui_accept") and has_focus():
		accept_event()
		pressed.emit()


func _on_hover(inside: bool) -> void:
	_hovered = inside
	if not inside:
		_pressing = false
	_refresh()


func _refresh() -> void:
	var v: StringName = variation_normal
	if clickable:
		if _pressing:
			v = variation_pressed
		elif _hovered or has_focus():
			v = variation_hover
	if theme_type_variation != v:
		theme_type_variation = v
