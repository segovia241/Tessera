class_name TAvatar
extends Control
## Rounded square with the initial of [member text], colored by a stable hash of the text. Used as
## the thumbnail of projects that have no icon.

## Text whose first letter is shown; also picks the color.
@export var text: String = "": set = set_text
## Side length in pixels.
@export var side: int = 48: set = set_side


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_text(value: String) -> void:
	text = value
	queue_redraw()


func set_side(value: int) -> void:
	side = value
	custom_minimum_size = Vector2(side, side)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var count: int = maxi(1, get_theme_constant(&"avatar_count", TTokens.COLORS_TYPE))
	var index: int = absi(text.strip_edges().to_lower().hash()) % count
	var fill: Color = get_theme_color(StringName("avatar_%d" % index), TTokens.COLORS_TYPE)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(side * 0.28))
	box.anti_aliasing = true
	box.corner_detail = 8
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2(side, side))
	draw_style_box(box, rect)
	var initial: String = text.strip_edges().left(1).to_upper()
	if initial.is_empty():
		return
	var font: Font = get_theme_font(&"font", TTokens.TITLE)
	var font_size: int = int(side * 0.46)
	var text_size: Vector2 = font.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: float = (side - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
	draw_string(font, Vector2((side - text_size.x) / 2.0, baseline), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
