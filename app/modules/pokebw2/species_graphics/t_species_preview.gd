class_name TSpeciesPreview
extends Control
## Plays one species graphic the way the game shows it, on a checkerboard, at the largest whole
## scale that fits: front and back with the game's own `TSpeciesSheet` (timeline or still), the
## icon alternating its two frames, the overworld strip walking in its four directions.

enum Kind { ANIMATED, ICON, OVERWORLD, STILL }

const ICON_FRAME_TICKS: int = 12
## Space around a sprite shown at its own size (icon and overworld).
const PADDING: int = 6
const WALK_GAP: int = 6
const WALK_FRAME_TICKS: int = 8
const CHECKER: int = 8

var kind: Kind = Kind.ANIMATED
var texture: Texture2D = null
var sheet: TSpeciesSheet = null
var playing: bool = true
## Icon and overworld are shown at their real size, in a box just around them.
var native_size: bool = false
## Whole scale for a native-size graphic (the 16 px footprint reads better at 2x).
var native_scale: int = 1
var time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `image` (null: nothing) as `p_kind`; `meta` is the front/back timeline.
func show_art(image: Image, meta: Dictionary, p_kind: Kind) -> void:
	kind = p_kind
	time = 0.0
	texture = ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
	sheet = null
	if texture != null and kind == Kind.ANIMATED:
		sheet = TSpeciesSheet.from_animated(texture, meta)
	if native_size:
		custom_minimum_size = natural_size()
	queue_redraw()


## The box an icon or overworld needs at its real size, with a little room around.
func natural_size() -> Vector2:
	var cell: float = 32.0 if texture == null else float(texture.get_height())
	if kind == Kind.OVERWORLD:
		return Vector2(cell * 4.0 + WALK_GAP * 3.0 + PADDING * 2.0, cell + PADDING * 2.0)
	var width: float = cell if texture == null or kind != Kind.STILL else float(texture.get_width())
	return Vector2(width * native_scale + PADDING * 2.0, cell * native_scale + PADDING * 2.0)


func has_art() -> bool:
	return texture != null


func _process(delta: float) -> void:
	if playing and texture != null:
		time += delta
		queue_redraw()


func _draw() -> void:
	_draw_checker()
	if texture == null:
		return
	match kind:
		Kind.ANIMATED:
			_draw_animated()
		Kind.ICON:
			_draw_icon()
		Kind.OVERWORLD:
			_draw_overworld()
		Kind.STILL:
			_draw_fitted(Rect2(Vector2.ZERO, texture.get_size()))


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


## The checkerboard behind the sprite, in the theme's sunken and raised surface colours.
func _draw_checker() -> void:
	var light: Color = get_theme_color(&"surface_2", TTokens.COLORS_TYPE)
	var dark: Color = get_theme_color(&"sunken", TTokens.COLORS_TYPE)
	var columns: int = ceili(size.x / CHECKER)
	var rows: int = ceili(size.y / CHECKER)
	for y: int in rows:
		for x: int in columns:
			draw_rect(Rect2(x * CHECKER, y * CHECKER, CHECKER, CHECKER), light if (x + y) % 2 == 0 else dark)


func _draw_animated() -> void:
	if sheet == null:
		return
	var region: Rect2 = sheet.frame_rect(sheet.frame_at(time))
	_draw_fitted(region)


func _draw_icon() -> void:
	var half: float = texture.get_width() / 2.0
	var frame: int = int(time * 60.0 / ICON_FRAME_TICKS) % 2
	_draw_fitted(Rect2(frame * half, 0, half, texture.get_height()))


func _draw_overworld() -> void:
	var cell: float = texture.get_height()
	var step: int = int(time * 60.0 / WALK_FRAME_TICKS) % 2
	var scale_value: int = 1 if native_size else maxi(1, int(minf(size.x / (cell * 4.0 + 12.0), size.y / cell)))
	var drawn: float = cell * scale_value
	var gap: float = WALK_GAP if native_size else (size.x - drawn * 4.0) / 5.0
	var left: float = (size.x - drawn * 4.0 - gap * 3.0) / 2.0 if native_size else gap
	var top: float = (size.y - drawn) / 2.0
	for direction: int in 4:
		var column: int = mini(direction, 2) * 2 + step
		var target: Rect2 = Rect2(left + direction * (drawn + gap), top, drawn, drawn)
		if direction == 3:
			draw_set_transform(Vector2(target.end.x, target.position.y), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(texture, Rect2(Vector2.ZERO, target.size), Rect2(column * cell, 0, cell, cell))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(texture, target, Rect2(column * cell, 0, cell, cell))


func _draw_fitted(region: Rect2) -> void:
	var fit: float = minf(size.x / region.size.x, size.y / region.size.y)
	var scale_value: float = float(maxi(1, int(fit))) if fit >= 1.0 else fit
	if native_size:
		scale_value = minf(float(native_scale), fit)
	var drawn: Vector2 = region.size * scale_value
	var target: Rect2 = Rect2((size - drawn) / 2.0, drawn)
	draw_texture_rect_region(texture, target, region)
