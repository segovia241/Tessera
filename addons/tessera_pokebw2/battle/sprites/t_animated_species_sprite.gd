class_name TAnimatedSpeciesSprite
extends Sprite2D
## A species in battle, a typed port of NoomEngine's `AnimatedSpeciesSprite`: plays a
## `TSpeciesSheet` frame by frame with its timeline and keeps the Pokémon's feet on the node origin.
## With a still sheet it is a plain sprite. It only processes while an animation can advance
## (playing, visible, more than one frame). In the editor it shows its saved sample texture.
## Each frame is shown as a region clipped to its cell (`region_filter_clip_enabled`): sheet cells
## touch each other, and at non-integer scales a plain hframes/vframes sprite samples a row of the
## neighbouring cell (a stray line above the head).

@export var playing: bool = true:
	set(value):
		playing = value
		_update_processing()
## Multiplies the animation speed.
@export var speed: float = 1.0
## Copies this sprite's frame (see `TSpeciesShadow`); usually a child drawn behind it.
@export var shadow: TSpeciesShadow

## Texture pixels of the Pokémon under the ground: the rows below the feet line moved up by this
## are not drawn. B2W2's ground hides what sinks into it (Dig; the sprite is a polygon in the 3D
## stage, behind the ground's own once below it).
var sunk: float = 0.0:
	set(value):
		if is_equal_approx(sunk, value):
			return
		sunk = value
		_show(shown_frame)

var sheet: TSpeciesSheet = null
## Complete loops of the animation since the last `setup` or `restart`.
var loops: int = 0
## The sheet cell on screen.
var shown_frame: int = 0

var _time: float = 0.0
var _cycle: float = 0.0


func _ready() -> void:
	_update_processing()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_processing()


## Shows `value` from its first frame with the feet on the origin (plus `extra_offset` for still
## sheets). A null sheet clears the sprite.
func setup(value: TSpeciesSheet, extra_offset: Vector2 = Vector2.ZERO) -> void:
	sheet = value
	frame = 0
	hframes = 1
	vframes = 1
	centered = false
	region_filter_clip_enabled = true
	_time = 0.0
	loops = 0
	if sheet == null:
		texture = null
		region_enabled = false
		_cycle = 0.0
	else:
		texture = sheet.texture
		region_enabled = true
		offset = sheet.feet_offset() + (Vector2.ZERO if sheet.animated else extra_offset)
		_cycle = maxf(0.001, sheet.cycle_time())
	_show(0)
	playing = true
	sync_shadow()


func is_animated() -> bool:
	return sheet != null and sheet.animated


## How much bigger than the texture the sheet wants to be shown (2 for DS sheets, else 1).
func sheet_scale() -> float:
	return sheet.display_scale if sheet != null else 1.0


## On-screen size of the visible Pokémon.
func visible_size() -> Vector2:
	if sheet == null:
		return Vector2.ZERO
	return Vector2(sheet.used.size) * scale


## The box the Pokémon uses over its whole animation, in this node's coordinates.
func used_rect() -> Rect2:
	if sheet == null:
		return get_rect()
	return Rect2(offset + Vector2(sheet.used.position), Vector2(sheet.used.size))


## Center of the visible Pokémon, in the parent's coordinates.
func visible_center() -> Vector2:
	if sheet == null:
		return position
	var box: Rect2i = sheet.used
	return position + (offset + Vector2(box.position) + Vector2(box.size) / 2.0) * scale


func _process(delta: float) -> void:
	_time += delta * speed
	var shown: int = sheet.frame_at(_time)
	if shown != shown_frame:
		_show(shown)
		if shadow != null:
			shadow.region_rect = sheet.frame_rect(shown)
			shadow.offset = offset
	loops = int(_time / _cycle)


## Back to the first frame, starting the animation again.
func restart() -> void:
	_time = 0.0
	loops = 0
	_show(0)
	sync_shadow()


## Stops the animation on the current frame (its region can then be cropped while fainting).
func freeze() -> void:
	playing = false
	sync_shadow()


func _show(index: int) -> void:
	shown_frame = index
	if sheet != null:
		region_rect = sheet.frame_rect(index)
		if sheet.animated:
			offset.y = sheet.feet_offset(index).y
		if sunk > 0.0:
			region_rect.size.y = clampf(-offset.y - sunk, 0.0, region_rect.size.y)


## Makes `shadow` copy this sprite again (after changing texture, region or offset by hand).
func sync_shadow() -> void:
	if shadow != null:
		shadow.copy_from(self)


func _update_processing() -> void:
	set_process(playing and sheet != null and sheet.frames > 1 and is_visible_in_tree())
