class_name TMapCanvas
extends PanelContainer
## Placeholder map viewport of the editor: a sunken area with a tile grid. Draws only when resized
## or when the theme changes.

## Size of one grid cell in pixels.
@export var cell_size: int = 32


func _init() -> void:
	theme_type_variation = TTokens.MAP_AREA
	mouse_filter = Control.MOUSE_FILTER_PASS


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var line: Color = get_theme_color(&"grid_line", TTokens.COLORS_TYPE)
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = float(cell_size)
	while x < size.x:
		points.append(Vector2(x, 0))
		points.append(Vector2(x, size.y))
		x += cell_size
	var y: float = float(cell_size)
	while y < size.y:
		points.append(Vector2(0, y))
		points.append(Vector2(size.x, y))
		y += cell_size
	if not points.is_empty():
		draw_multiline(points, line, 1.0)
