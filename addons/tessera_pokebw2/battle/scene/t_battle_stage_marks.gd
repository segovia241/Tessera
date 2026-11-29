class_name TBattleStageMarks
extends Control
## A stat's stage as six marks: a triangle pointing up for each stage gained, one pointing down for
## each stage lost, and a dot for the rest. The triangles are alive: all of them, in every row at
## once (the beat comes from the engine's clock), brighten and step one pixel the way they point
## (up for a rise, down for a drop), then settle back. Drawn in whole pixels, so it stays pixel art.

const MARKS: int = 6
const TRIANGLE_ROWS: int = 4

@export_range(-6, 6) var value: int = 0:
	set(new_value):
		value = clampi(new_value, -MARKS, MARKS)
		set_process(value != 0)
		queue_redraw()
@export var up_color: Color = Color(0.93, 0.2, 0.44, 1)
@export var down_color: Color = Color(0.24, 0.62, 0.94, 1)
@export var dot_color: Color = Color(0.9, 0.9, 0.92, 1)
## The distance between two marks' centres.
@export var spacing: int = 10
## How long one beat lasts, in seconds, and the part of it the triangles spend lit and stepped.
@export var beat: float = 0.8
@export_range(0.0, 1.0) var lit_part: float = 0.45
## How much lighter the triangles are while lit (0 keeps their colour) and their tips at rest.
@export_range(0.0, 1.0) var light_amount: float = 0.55
@export_range(0.0, 1.0) var tip_amount: float = 0.3

var _lit: bool = false


func _ready() -> void:
	set_process(value != 0)


func _get_minimum_size() -> Vector2:
	return Vector2(float(spacing * MARKS), float(TRIANGLE_ROWS * 2 + 1))


func _process(_delta: float) -> void:
	var lit: bool = fposmod(float(Time.get_ticks_msec()) / 1000.0, beat) < beat * lit_part
	if lit != _lit:
		_lit = lit
		queue_redraw()


func _draw() -> void:
	var top: float = floorf((size.y - float(TRIANGLE_ROWS)) / 2.0)
	var rising: bool = value > 0
	var color: Color = up_color if rising else down_color
	for i: int in MARKS:
		var center: float = float(spacing * i) + float(spacing) / 2.0
		if i >= absi(value):
			draw_rect(Rect2(center - 1.0, top + 1.0, 2.0, 2.0), dot_color)
			continue
		var lit: bool = _lit
		var shift: float = (-1.0 if rising else 1.0) if lit else 0.0
		var body: Color = color.lightened(light_amount) if lit else color
		for row: int in TRIANGLE_ROWS:
			var half: float = float(row if rising else TRIANGLE_ROWS - 1 - row)
			var is_tip: bool = half == 0.0
			draw_rect(Rect2(center - half - 1.0, top + float(row) + shift, half * 2.0 + 2.0, 1.0),
					body.lightened(tip_amount) if is_tip and not lit else body)
