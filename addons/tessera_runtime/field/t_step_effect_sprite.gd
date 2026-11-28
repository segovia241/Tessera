class_name TStepEffectSprite
extends Sprite2D
## One step effect playing on a cell (`TStepEffects`): its frames once, then gone, or, with `hold`,
## its last frame while the character stays on the cell. Its origin is the bottom of the cell, so the
## map's y-sort puts it with the characters: just in front of the one on the cell, or just behind.

const FRONT_NUDGE: float = 0.5

var effect: TStepEffects.Effect = null
var actor: TActor = null
var cell: Vector2i = Vector2i.ZERO
var time: float = 0.0


func setup(p_effect: TStepEffects.Effect, p_actor: TActor, p_cell: Vector2i, map: TesseraMap) -> void:
	effect = p_effect
	actor = p_actor
	cell = p_cell
	texture = effect.texture
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	region_enabled = true
	var tile: float = float(map.get_tile_size())
	position = map.cell_to_local(cell) + Vector2(tile / 2.0, tile + (FRONT_NUDGE if effect.front else -FRONT_NUDGE))
	offset = Vector2(-effect.frame_size.x / 2.0, -effect.frame_size.y)
	_show(0)


func _process(delta: float) -> void:
	time += delta
	var frame_index: int = int(time / effect.seconds)
	if frame_index < effect.frames:
		_show(frame_index)
		return
	if effect.hold and actor != null and actor.cell == cell:
		_show(effect.frames - 1)
		return
	queue_free()


func _show(p_frame: int) -> void:
	region_rect = Rect2(Vector2(p_frame * effect.frame_size.x, 0), Vector2(effect.frame_size))
