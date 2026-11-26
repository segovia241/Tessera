class_name TSpeciesShadow
extends Sprite2D
## A Pokémon's battle shadow, as in B2W2 and NoomEngine's `SpeciesShadow` (mcss.c: the same sprite
## with the black palette at half opacity, laid back from the feet): a copy of its sprite (same
## frame, region and offset) in translucent black. Put it as a child of the sprite with
## `show_behind_parent`, so it follows the sprite's position, scale and fades; its own transform is
## the look: `scale.y` squashes it (0.65 near, 0.36 far in NoomEngine), `skew` leans it (42° and 38°),
## `self_modulate` is its color (black at 48 %). It never processes: the sprite pushes changes.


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
