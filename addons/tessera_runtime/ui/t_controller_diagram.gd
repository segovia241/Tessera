class_name TControllerDiagram
extends Control
## Drawing of a Switch-style controller (two side pads around a screen) used by the controls
## menu. Highlights one pad button and reports taps on buttons. No textures are needed.

signal button_tapped(id: int)

const DESIGN: Vector2 = Vector2(160.0, 124.0)
const LEFT_COLOR: Color = Color(0.0, 0.62, 0.86, 1.0)
const RIGHT_COLOR: Color = Color(0.93, 0.33, 0.31, 1.0)
const BODY_COLOR: Color = Color(0.2, 0.21, 0.24, 1.0)
const SCREEN_COLOR: Color = Color(0.07, 0.08, 0.1, 1.0)
const KEY_COLOR: Color = Color(0.14, 0.15, 0.17, 1.0)
const KEY_TEXT: Color = Color(0.9, 0.92, 0.95, 1.0)
const HIGHLIGHT: Color = Color(1.0, 0.85, 0.25, 1.0)

var highlighted: int = -1:
	set(value):
		if highlighted != value:
			highlighted = value
			queue_redraw()

var dimmed: PackedInt32Array = PackedInt32Array():
	set(value):
		dimmed = value
		queue_redraw()

var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(60, 32)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()
		queue_redraw()


func _fit() -> void:
	_scale = maxf(0.01, minf(size.x / DESIGN.x, size.y / DESIGN.y))
	_origin = (size - DESIGN * _scale) / 2.0


static func shapes() -> Dictionary:
	return {
		TPad.ZL: [Vector2(26, 6), Vector2(34, 6), 0],
		TPad.L: [Vector2(26, 15), Vector2(36, 6), 0],
		TPad.ZR: [Vector2(134, 6), Vector2(34, 6), 0],
		TPad.R: [Vector2(134, 15), Vector2(36, 6), 0],
		TPad.MINUS: [Vector2(42, 30), Vector2(4.5, 0), 1],
		TPad.PLUS: [Vector2(118, 30), Vector2(4.5, 0), 1],
		TPad.LSTICK_CLICK: [Vector2(26, 48), Vector2(5, 0), 1],
		TPad.LSTICK_UP: [Vector2(26, 40), Vector2(3, 0), 2],
		TPad.LSTICK_DOWN: [Vector2(26, 56), Vector2(3, 0), 2],
		TPad.LSTICK_LEFT: [Vector2(18, 48), Vector2(3, 0), 2],
		TPad.LSTICK_RIGHT: [Vector2(34, 48), Vector2(3, 0), 2],
		TPad.DPAD_UP: [Vector2(26, 76), Vector2(5, 0), 1],
		TPad.DPAD_DOWN: [Vector2(26, 96), Vector2(5, 0), 1],
		TPad.DPAD_LEFT: [Vector2(16, 86), Vector2(5, 0), 1],
		TPad.DPAD_RIGHT: [Vector2(36, 86), Vector2(5, 0), 1],
		TPad.X: [Vector2(134, 38), Vector2(5, 0), 1],
		TPad.B: [Vector2(134, 58), Vector2(5, 0), 1],
		TPad.Y: [Vector2(124, 48), Vector2(5, 0), 1],
		TPad.A: [Vector2(144, 48), Vector2(5, 0), 1],
		TPad.RSTICK_CLICK: [Vector2(134, 86), Vector2(5, 0), 1],
		TPad.RSTICK_UP: [Vector2(134, 78), Vector2(3, 0), 2],
		TPad.RSTICK_DOWN: [Vector2(134, 94), Vector2(3, 0), 2],
		TPad.RSTICK_LEFT: [Vector2(126, 86), Vector2(3, 0), 2],
		TPad.RSTICK_RIGHT: [Vector2(142, 86), Vector2(3, 0), 2],
	}


func button_center(id: int) -> Vector2:
	var s: Dictionary = shapes()
	if not s.has(id):
		return Vector2.ZERO
	return _origin + (s[id][0] as Vector2) * _scale


func button_at(local: Vector2) -> int:
	var p: Vector2 = (local - _origin) / _scale
	var best: int = -1
	var best_distance: float = 14.0
	var s: Dictionary = shapes()
	for id: int in s:
		var spec: Array = s[id]
		var center: Vector2 = spec[0]
		var d: float
		if int(spec[2]) == 0:
			var half: Vector2 = (spec[1] as Vector2) / 2.0
			var q: Vector2 = (p - center).abs() - half
			d = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
		else:
			d = p.distance_to(center)
		if d < best_distance:
			best_distance = d
			best = id
	return best


func _gui_input(event: InputEvent) -> void:
	var pos: Vector2 = Vector2.INF
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null and touch.pressed:
		pos = touch.position
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		pos = mouse.position
	if pos == Vector2.INF:
		return
	var id: int = button_at(pos)
	if id >= 0:
		highlighted = id
		button_tapped.emit(id)
		accept_event()


func _draw() -> void:
	draw_set_transform(_origin, 0.0, Vector2(_scale, _scale))
	_rounded(Rect2(4, 18, 46, 102), 22, LEFT_COLOR.darkened(0.15))
	_rounded(Rect2(110, 18, 46, 102), 22, RIGHT_COLOR.darkened(0.15))
	_rounded(Rect2(8, 2, 40, 22), 9, LEFT_COLOR.darkened(0.45))
	_rounded(Rect2(112, 2, 40, 22), 9, RIGHT_COLOR.darkened(0.45))
	_rounded(Rect2(4, 22, 46, 98), 20, LEFT_COLOR)
	_rounded(Rect2(110, 22, 46, 98), 20, RIGHT_COLOR)
	_rounded(Rect2(50, 22, 60, 98), 6, BODY_COLOR)
	_rounded(Rect2(55, 30, 50, 82), 3, SCREEN_COLOR)
	var s: Dictionary = shapes()
	for stick: int in [TPad.LSTICK_CLICK, TPad.RSTICK_CLICK]:
		var c: Vector2 = s[stick][0]
		draw_circle(c, 10.5, KEY_COLOR.darkened(0.3))
		draw_circle(c, 8.0, KEY_COLOR)
	var font: Font = get_theme_default_font()
	for id: int in s:
		var spec: Array = s[id]
		var center: Vector2 = spec[0]
		var on: bool = id == highlighted
		var faded: bool = dimmed.has(id)
		var kind: int = int(spec[2])
		if kind == 0:
			var r: Rect2 = Rect2(center - (spec[1] as Vector2) / 2.0, spec[1])
			_rounded(r, 3, HIGHLIGHT if on else KEY_COLOR)
		elif kind == 1:
			var radius: float = (spec[1] as Vector2).x
			draw_circle(center, radius, HIGHLIGHT if on else (KEY_COLOR.lightened(0.08) if not faded else KEY_COLOR.darkened(0.2)))
		else:
			var dir: Vector2 = (center - (s[TPad.LSTICK_CLICK if id <= TPad.LSTICK_RIGHT else TPad.RSTICK_CLICK][0] as Vector2)).normalized()
			_arrow(center, dir, HIGHLIGHT if on else KEY_TEXT.darkened(0.4))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if font == null:
		return
	for id: int in s:
		var spec: Array = s[id]
		var kind: int = int(spec[2])
		var text: String = _short_label(id)
		if kind == 2 or text.is_empty():
			continue
		var fs: int = roundi((6.0 if kind == 0 or text.length() > 1 else 7.0) * _scale)
		if fs < 5:
			continue
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var color: Color = Color.BLACK if id == highlighted else KEY_TEXT
		var at: Vector2 = _origin + (spec[0] as Vector2) * _scale
		draw_string(font, at + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _short_label(id: int) -> String:
	match id:
		TPad.A: return "A"
		TPad.B: return "B"
		TPad.X: return "X"
		TPad.Y: return "Y"
		TPad.L: return "L"
		TPad.R: return "R"
		TPad.ZL: return "ZL"
		TPad.ZR: return "ZR"
		TPad.PLUS: return "+"
		TPad.MINUS: return "-"
	return ""


func _arrow(center: Vector2, dir: Vector2, color: Color) -> void:
	var side: Vector2 = Vector2(-dir.y, dir.x)
	var tip: Vector2 = center + dir * 2.5
	var points: PackedVector2Array = PackedVector2Array([tip, center - dir * 1.5 + side * 2.5, center - dir * 1.5 - side * 2.5])
	draw_colored_polygon(points, color)


func _rounded(rect: Rect2, radius: float, color: Color) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.corner_detail = 6
	box.anti_aliasing = _scale >= 2.0
	draw_style_box(box, rect)
