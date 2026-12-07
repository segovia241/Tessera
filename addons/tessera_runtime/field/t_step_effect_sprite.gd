class_name TStepEffectSprite
extends Sprite2D
## One step effect playing on a cell (`TStepEffects`): its frames once, then gone, or, with `hold`,
## its last frame while the character stays on the cell, or, with `linger`, its last frame fading out
## for that many seconds. With `turn` it is centred on the cell and turned the way the character walks;
## with `directions` it shows the sheet's row for that way; with `on_arrival` it waits, unseen, until
## the character has walked onto the cell. Its origin is the bottom of the cell, so the
## map's y-sort puts it with the characters: just in front of the one on the cell, or, for an effect
## drawn behind, sorted as if a cell higher (drawn in the same place), so it stays under a character
## still stepping down into the cell (a ripple under a surfer).

const FRONT_NUDGE: float = 0.5

var effect: TStepEffects.Effect = null
var actor: TActor = null
var cell: Vector2i = Vector2i.ZERO
var time: float = 0.0
## The sheet's row shown (`directions`: down, up, left, right).
var row: int = 0


func setup(p_effect: TStepEffects.Effect, p_actor: TActor, p_cell: Vector2i, map: TesseraMap) -> void:
	effect = p_effect
	actor = p_actor
	cell = p_cell
	texture = effect.texture
	self_modulate = effect.color
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	region_enabled = true
	var tile: float = float(map.get_tile_size())
	position = map.cell_to_local(cell) + Vector2(tile / 2.0, tile + (FRONT_NUDGE if effect.front else -FRONT_NUDGE))
	offset = Vector2(-effect.frame_size.x / 2.0, -effect.frame_size.y)
	if not effect.front:
		position.y -= tile
		offset.y += tile
	if effect.turn:
		position = map.cell_to_local(cell) + Vector2(tile / 2.0, tile / 2.0)
		offset = -Vector2(effect.frame_size) / 2.0
		rotation = turn_of(actor.facing if actor != null else TDir.DOWN)
	if effect.directions:
		row = clampi((actor.facing if actor != null else TDir.DOWN) - 1, 0, 3)
	visible = not effect.on_arrival
	offset += effect.shift
	_show(0)


## The turn of a sheet drawn facing down for a character facing `dir`.
static func turn_of(dir: int) -> float:
	match dir:
		TDir.UP:
			return PI
		TDir.LEFT:
			return PI / 2.0
		TDir.RIGHT:
			return -PI / 2.0
	return 0.0


func _process(delta: float) -> void:
	if effect.on_arrival and actor != null and actor.is_moving() and actor.cell == cell and actor.motion_to == cell:
		visible = false
		return
	visible = true
	time += delta
	var frame_index: int = int(time / effect.seconds)
	if frame_index < effect.frames:
		_show(frame_index)
		return
	if effect.hold and actor != null and actor.cell == cell:
		_show(effect.frames - 1)
		return
	var past: float = time - effect.frames * effect.seconds
	if past < effect.linger:
		_show(effect.frames - 1)
		modulate.a = 1.0 - past / effect.linger
		return
	queue_free()


func _show(p_frame: int) -> void:
	region_rect = Rect2(Vector2(p_frame * effect.frame_size.x, row * effect.frame_size.y), Vector2(effect.frame_size))
