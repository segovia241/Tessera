class_name TSpeciesPreview
extends Control
## Plays one species graphic the way the game shows it, on a checkerboard, at the largest whole
## scale that fits: front and back with the game's own `TSpeciesSheet` (timeline or still), the
## icon alternating its two frames, the overworld strip walking in its four directions.

enum Kind { ANIMATED, ICON, OVERWORLD, STILL }

const GROUND_COLOR: Color = Color(1.0, 0.85, 0.3, 0.9)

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
## A light checkerboard whatever the theme (the theme's text colours), for black art such as
## footprints, which B2W2 shows on a light page.
var light_backdrop: bool = false
var time: float = 0.0
## Draws the ground under an animated sheet and stands each frame on it as the battle does.
var show_ground: bool = false

var _checker: ImageTexture = null
var _shown_frame: int = -1


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `image` (null: nothing) as `p_kind`; `meta` is the front/back timeline.
func show_art(image: Image, meta: Dictionary, p_kind: Kind) -> void:
	kind = p_kind
	time = 0.0
	_shown_frame = -1
	texture = ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
	sheet = null
	if texture != null and kind == Kind.ANIMATED:
		sheet = TSpeciesSheet.from_animated(texture, meta)
	if native_size:
		custom_minimum_size = natural_size()
	queue_redraw()


## Whether the overworld texture is a character sheet (3 by 4) rather than a strip of six.
func is_character_sheet() -> bool:
	return texture != null and texture.get_width() * 4 == texture.get_height() * 3


## The side of one overworld frame.
func overworld_cell() -> float:
	if texture == null:
		return 32.0
	return texture.get_width() / 3.0 if is_character_sheet() else float(texture.get_height())


## The box an icon or overworld needs at its real size, with a little room around.
func natural_size() -> Vector2:
	var cell: float = 32.0 if texture == null else (overworld_cell() if kind == Kind.OVERWORLD else float(texture.get_height()))
	if kind == Kind.OVERWORLD:
		return Vector2(cell * 4.0 + WALK_GAP * 3.0 + PADDING * 2.0, cell + PADDING * 2.0)
	var width: float = cell if texture == null or kind != Kind.STILL else float(texture.get_width())
	return Vector2(width * native_scale + PADDING * 2.0, cell * native_scale + PADDING * 2.0)


func has_art() -> bool:
	return texture != null


## Redraws only when the frame on screen changes, so idle previews cost nothing.
func _process(delta: float) -> void:
	if not playing or texture == null or not is_visible_in_tree():
		return
	time += delta
	var frame: int = _frame_key()
	if frame != _shown_frame:
		_shown_frame = frame
		queue_redraw()


func _frame_key() -> int:
	match kind:
		Kind.ANIMATED:
			return sheet.frame_at(time) if sheet != null else 0
		Kind.ICON:
			return int(time * 60.0 / ICON_FRAME_TICKS) % 2
		Kind.OVERWORLD:
			return int(time * 60.0 / WALK_FRAME_TICKS) % 2
	return 0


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
		_checker = null
		queue_redraw()


## The checkerboard behind the sprite, in the theme's sunken and raised surface colours: one
## tiled texture of two by two cells, made again when the theme changes.
func _draw_checker() -> void:
	if _checker == null:
		var dark_theme: bool = get_theme_constant(&"dark", TTokens.COLORS_TYPE) == 1
		var light: Color = get_theme_color(&"surface_2", TTokens.COLORS_TYPE)
		var dark: Color = get_theme_color(&"sunken", TTokens.COLORS_TYPE)
		if light_backdrop and dark_theme:
			light = get_theme_color(&"text", TTokens.COLORS_TYPE)
			dark = get_theme_color(&"text_2", TTokens.COLORS_TYPE)
		var image: Image = Image.create_empty(CHECKER * 2, CHECKER * 2, false, Image.FORMAT_RGBA8)
		image.fill(light)
		image.fill_rect(Rect2i(CHECKER, 0, CHECKER, CHECKER), dark)
		image.fill_rect(Rect2i(0, CHECKER, CHECKER, CHECKER), dark)
		_checker = ImageTexture.create_from_image(image)
	draw_texture_rect(_checker, Rect2(Vector2.ZERO, size), true)


func _draw_animated() -> void:
	if sheet == null:
		return
	var frame: int = sheet.frame_at(time)
	var region: Rect2 = sheet.frame_rect(frame)
	if not show_ground:
		_draw_fitted(region)
		return
	var room: Vector2 = Vector2(region.size.x, region.size.y + float(absi(sheet.lift)))
	var fit: float = minf(size.x / room.x, size.y / room.y)
	var scale_value: float = float(maxi(1, int(fit))) if fit >= 1.0 else fit
	var drawn: Vector2 = region.size * scale_value
	var top: float = (size.y - room.y * scale_value) / 2.0
	var ground: float = top + float(sheet.used.position.y + sheet.used.size.y + sheet.lift) * scale_value
	var feet: float = -sheet.feet_offset(frame).y
	var target: Rect2 = Rect2(Vector2((size.x - drawn.x) / 2.0, ground - feet * scale_value), drawn)
	draw_texture_rect_region(texture, target, region)
	draw_line(Vector2(0.0, ground), Vector2(size.x, ground), GROUND_COLOR, 1.0)


func _draw_icon() -> void:
	var half: float = texture.get_width() / 2.0
	var frame: int = int(time * 60.0 / ICON_FRAME_TICKS) % 2
	_draw_fitted(Rect2(frame * half, 0, half, texture.get_height()))


func _draw_overworld() -> void:
	var cell: float = overworld_cell()
	if is_character_sheet():
		_draw_character_sheet(cell)
		return
	var step: int = int(time * 60.0 / WALK_FRAME_TICKS) % 2
	var scale_value: int = 1 if native_size else maxi(1, int(minf(size.x / (cell * 4.0 + 12.0), size.y / cell)))
	var drawn: float = cell * scale_value
	var gap: float = float(WALK_GAP) if native_size else (size.x - drawn * 4.0) / 5.0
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


## A character sheet walking in its four directions (rows down, up, left, right; the two step
## frames alternate).
func _draw_character_sheet(cell: float) -> void:
	var step: int = 1 + int(time * 60.0 / WALK_FRAME_TICKS) % 2
	var scale_value: int = 1 if native_size else maxi(1, int(minf(size.x / (cell * 4.0 + 12.0), size.y / cell)))
	var drawn: float = cell * scale_value
	var gap: float = float(WALK_GAP) if native_size else (size.x - drawn * 4.0) / 5.0
	var left: float = (size.x - drawn * 4.0 - gap * 3.0) / 2.0 if native_size else gap
	var top: float = (size.y - drawn) / 2.0
	for row: int in 4:
		draw_texture_rect_region(texture, Rect2(left + row * (drawn + gap), top, drawn, drawn), Rect2(step * cell, row * cell, cell, cell))


func _draw_fitted(region: Rect2) -> void:
	var fit: float = minf(size.x / region.size.x, size.y / region.size.y)
	var scale_value: float = float(maxi(1, int(fit))) if fit >= 1.0 else fit
	if native_size:
		scale_value = minf(float(native_scale), fit)
	var drawn: Vector2 = region.size * scale_value
	var target: Rect2 = Rect2((size - drawn) / 2.0, drawn)
	draw_texture_rect_region(texture, target, region)
