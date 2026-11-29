class_name TSpeciesShadow
extends Sprite2D
## A Pokémon's battle shadow, as in B2W2 and NoomEngine's `SpeciesShadow` (mcss.c: the same sprite
## with the black palette at half opacity, laid back from the feet): a copy of its sprite (same
## frame, region and offset) in translucent black. Put it as a child of the sprite with
## `show_behind_parent`, so it follows the sprite's position, scale and fades; its own transform is
## the look: from the same origin (the feet), `skew` leans it right and `scale.y` lays it back,
## and `species_shadow.gdshader` paints it in one shadow tone. It never processes: the sprite pushes changes.

## How far the shadow sits from the feet, in screen pixels (the sprite's parent), whatever the
## sprite's scale.
@export var shift: Vector2 = Vector2(5, -5)


func copy_from(source: Sprite2D) -> void:
	frame = 0
	texture = source.texture
	centered = source.centered
	offset = source.offset
	hframes = source.hframes
	vframes = source.vframes
	frame = source.frame
	region_enabled = source.region_enabled
	region_rect = source.region_rect
	region_filter_clip_enabled = source.region_filter_clip_enabled
	flip_h = source.flip_h
	flip_v = source.flip_v
	visible = texture != null


## Places the shadow `shift` screen pixels from the feet for a sprite drawn at `parent_scale`.
func fit_to(parent_scale: Vector2) -> void:
	if is_zero_approx(parent_scale.x) or is_zero_approx(parent_scale.y):
		return
	position = shift / parent_scale
