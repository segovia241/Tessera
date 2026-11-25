class_name TesseraTouchPad
extends Control
## On-screen direction pad with interact (A) and run (B) buttons for touch screens. Place it in a
## CanvasLayer with full-rect anchors; TesseraPlayer finds it automatically.

const GROUP := &"tessera_touch_pad"

## Show the pad even without a touch screen (for testing on desktop).
@export var show_without_touchscreen: bool = false
## Radius of the direction pad in pixels.
@export var pad_radius: float = 26.0
## Radius of each button in pixels.
@export var button_radius: float = 11.0
## Distance from the screen edges in pixels.
@export var margin: float = 8.0

var source: TTouchInput = TTouchInput.new()

var _pad_touch: int = -1
var _run_touch: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = show_without_touchscreen or DisplayServer.is_touchscreen_available()


func _pad_center() -> Vector2:
	return Vector2(margin + pad_radius, size.y - margin - pad_radius)


func _interact_center() -> Vector2:
	return Vector2(size.x - margin - button_radius, size.y - margin - button_radius * 2.5)


func _run_center() -> Vector2:
	return Vector2(size.x - margin - button_radius * 3.2, size.y - margin - button_radius)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed:
			if p.distance_to(_pad_center()) <= pad_radius * 1.4:
				_pad_touch = touch.index
				_update_direction(p)
			elif p.distance_to(_interact_center()) <= button_radius * 1.4:
				source.queue_interact()
			elif p.distance_to(_run_center()) <= button_radius * 1.4:
				_run_touch = touch.index
				source.run = true
		else:
			if touch.index == _pad_touch:
				_pad_touch = -1
				source.held_direction = TDir.NONE
			if touch.index == _run_touch:
				_run_touch = -1
				source.run = false
		queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _pad_touch:
			_update_direction(get_global_transform_with_canvas().affine_inverse() * drag.position)
			queue_redraw()


func _update_direction(p: Vector2) -> void:
	var v: Vector2 = p - _pad_center()
	if v.length() < pad_radius * 0.25:
		source.held_direction = TDir.NONE
	elif absf(v.x) > absf(v.y):
		source.held_direction = TDir.RIGHT if v.x > 0.0 else TDir.LEFT
	else:
		source.held_direction = TDir.DOWN if v.y > 0.0 else TDir.UP


func _draw() -> void:
	var base := Color(1, 1, 1, 0.25)
	var lit := Color(1, 1, 1, 0.5)
	var c: Vector2 = _pad_center()
	draw_circle(c, pad_radius, base)
	for d: int in range(TDir.DOWN, TDir.RIGHT + 1):
		var v := Vector2(TDir.vector(d))
		draw_circle(c + v * pad_radius * 0.6, pad_radius * 0.28, lit if source.held_direction == d else base)
	draw_circle(_interact_center(), button_radius, base)
	draw_circle(_run_center(), button_radius, lit if source.run else base)
