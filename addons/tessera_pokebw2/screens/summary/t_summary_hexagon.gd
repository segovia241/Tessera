class_name TSummaryHexagon
extends Control
## A radar chart with one corner per stat, drawn around the center of the node: the outline, the
## rings and the area of the values.

## The stats clockwise from the top.
@export var order: PackedStringArray = ["hp", "atk", "def", "spe", "spd", "spa"]
@export var radius: float = 34.0
## The smallest area shown, as a part of the radius, so a zero is still a visible point.
@export var minimum: float = 0.08
@export var rings: int = 2
@export var back_color: Color = Color8(227, 232, 238)
@export var line_color: Color = Color8(160, 172, 186)
@export var area_color: Color = Color(0.18, 0.66, 0.94, 0.75)
@export var area_line_color: Color = Color8(29, 95, 158)

var values: Dictionary[String, float] = {}
var maximum: float = 1.0


func show_values(by_stat: Dictionary[String, float], top: float) -> void:
	values = by_stat
	maximum = maxf(1.0, top)
	queue_redraw()


## Where the corner of `stat` is at `amount` (0..1) of the radius, in this node's coordinates.
func corner(stat: String, amount: float = 1.0) -> Vector2:
	var index: int = maxi(0, order.find(stat))
	var angle: float = -PI / 2.0 + TAU * float(index) / float(maxi(1, order.size()))
	return size / 2.0 + Vector2(cos(angle), sin(angle)) * radius * amount


func _draw() -> void:
	if order.size() < 3:
		return
	var outline: PackedVector2Array = PackedVector2Array()
	for stat: String in order:
		outline.append(corner(stat))
	draw_colored_polygon(outline, back_color)
	for ring: int in range(1, rings + 1):
		var points: PackedVector2Array = PackedVector2Array()
		for stat: String in order:
			points.append(corner(stat, float(ring) / float(rings + 1)))
		points.append(points[0])
		draw_polyline(points, line_color, 1.0)
	for stat: String in order:
		draw_line(size / 2.0, corner(stat), line_color, 1.0)
	outline.append(outline[0])
	draw_polyline(outline, line_color, 1.0)
	var area: PackedVector2Array = PackedVector2Array()
	for stat: String in order:
		area.append(corner(stat, clampf(float(values.get(stat, 0.0)) / maximum, minimum, 1.0)))
	draw_colored_polygon(area, area_color)
	area.append(area[0])
	draw_polyline(area, area_line_color, 1.0)
