class_name TWaveformView
extends Control
## A sound's waveform with a loop marked on it (the music loop tool): the loop's start and end as
## two lines, the part that loops shaded, and the place being heard. A left click moves the start,
## a right click the end.

## A marker moved by a click: `which` is "start" or "end", `seconds` where it went.
signal marker_moved(which: String, seconds: float)

const BUCKETS: int = 1200

var length: float = 0.0
var start: float = 0.0
var end: float = 0.0
## The place being heard in seconds (-1 for none).
var cursor: float = -1.0
var _peaks: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	custom_minimum_size = Vector2(0, 160)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Takes the peaks of a sound (stereo frames at `rate`).
func set_sound(frames: PackedVector2Array, rate: float) -> void:
	length = float(frames.size()) / rate if rate > 0.0 else 0.0
	_peaks = PackedFloat32Array()
	_peaks.resize(BUCKETS)
	if not frames.is_empty():
		var per: float = float(frames.size()) / float(BUCKETS)
		for b: int in BUCKETS:
			var from: int = int(b * per)
			var to: int = mini(frames.size(), maxi(from + 1, int((b + 1) * per)))
			var peak: float = 0.0
			for i: int in range(from, to, maxi(1, floori((to - from) / 64.0))):
				peak = maxf(peak, maxf(absf(frames[i].x), absf(frames[i].y)))
			_peaks[b] = peak
	queue_redraw()


func set_loop(p_start: float, p_end: float) -> void:
	start = p_start
	end = p_end
	queue_redraw()


func set_cursor(seconds: float) -> void:
	cursor = seconds
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or length <= 0.0:
		return
	var seconds: float = clampf(click.position.x / maxf(1.0, size.x) * length, 0.0, length)
	if click.button_index == MOUSE_BUTTON_LEFT:
		marker_moved.emit("start", seconds)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		marker_moved.emit("end", seconds)
		accept_event()


func _draw() -> void:
	var back: Color = get_theme_color(&"background", &"TWaveformView") if has_theme_color(&"background", &"TWaveformView") else Color(0.08, 0.08, 0.1)
	draw_rect(Rect2(Vector2.ZERO, size), back)
	if length <= 0.0 or _peaks.is_empty():
		return
	var middle: float = size.y * 0.5
	var loop_rect: Rect2 = Rect2(_x(start), 0.0, maxf(0.0, _x(end) - _x(start)), size.y)
	draw_rect(loop_rect, Color(0.85, 0.25, 0.3, 0.14))
	var step: float = size.x / float(_peaks.size())
	var wave: Color = Color(0.75, 0.77, 0.82)
	for b: int in _peaks.size():
		var h: float = maxf(1.0, _peaks[b] * middle * 0.95)
		var x: float = b * step
		var inside: bool = x >= loop_rect.position.x and x <= loop_rect.end.x
		draw_line(Vector2(x, middle - h), Vector2(x, middle + h), wave if inside else wave.darkened(0.45), maxf(1.0, step))
	draw_line(Vector2(_x(start), 0.0), Vector2(_x(start), size.y), Color(0.3, 0.85, 0.45), 2.0)
	draw_line(Vector2(_x(end), 0.0), Vector2(_x(end), size.y), Color(0.95, 0.35, 0.35), 2.0)
	if cursor >= 0.0:
		draw_line(Vector2(_x(cursor), 0.0), Vector2(_x(cursor), size.y), Color(1.0, 1.0, 1.0, 0.8), 1.0)


func _x(seconds: float) -> float:
	return clampf(seconds / length, 0.0, 1.0) * size.x if length > 0.0 else 0.0
