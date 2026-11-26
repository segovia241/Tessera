class_name TSpeciesPreview
extends Control
## Plays one species graphic the way the game shows it, on a checkerboard, at the largest whole
## scale that fits: front and back with the game's own `TSpeciesSheet` (timeline or still), the
## icon alternating its two frames, the overworld strip walking in its four directions.

enum Kind { ANIMATED, ICON, OVERWORLD }

const ICON_FRAME_TICKS: int = 12
const WALK_FRAME_TICKS: int = 8
const CHECKER: int = 8
const CHECKER_LIGHT: Color = Color(0.22, 0.22, 0.25, 1)
const CHECKER_DARK: Color = Color(0.17, 0.17, 0.2, 1)

var kind: Kind = Kind.ANIMATED
var texture: Texture2D = null
var sheet: TSpeciesSheet = null
var playing: bool = true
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
	queue_redraw()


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


func _draw_checker() -> void:
	var columns: int = ceili(size.x / CHECKER)
	var rows: int = ceili(size.y / CHECKER)
	for y: int in rows:
		for x: int in columns:
			draw_rect(Rect2(x * CHECKER, y * CHECKER, CHECKER, CHECKER), CHECKER_LIGHT if (x + y) % 2 == 0 else CHECKER_DARK)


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
	var scale_value: int = maxi(1, int(minf(size.x / (cell * 4.0 + 12.0), size.y / cell)))
	var drawn: float = cell * scale_value
	var gap: float = (size.x - drawn * 4.0) / 5.0
	var top: float = (size.y - drawn) / 2.0
	for direction: int in 4:
		var column: int = mini(direction, 2) * 2 + step
		var target: Rect2 = Rect2(gap + direction * (drawn + gap), top, drawn, drawn)
		if direction == 3:
			draw_set_transform(Vector2(target.end.x, target.position.y), 0.0, Vector2(-1, 1))
			draw_texture_rect_region(texture, Rect2(Vector2.ZERO, target.size), Rect2(column * cell, 0, cell, cell))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect_region(texture, target, Rect2(column * cell, 0, cell, cell))


func _draw_fitted(region: Rect2) -> void:
	var fit: float = minf(size.x / region.size.x, size.y / region.size.y)
	var scale_value: float = float(maxi(1, int(fit))) if fit >= 1.0 else fit
	var drawn: Vector2 = region.size * scale_value
	var target: Rect2 = Rect2((size - drawn) / 2.0, drawn)
	draw_texture_rect_region(texture, target, region)
