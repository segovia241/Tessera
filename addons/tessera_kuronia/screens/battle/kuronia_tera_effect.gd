class_name TKuroniaTeraEffect
extends TBattleMechanicEffect
## Kuronia's Terastallization, after the one of Pokémon Scarlet and Violet. `terastallize` plays:
##   1. the stage goes dark; light comes up from the ground under the Pokémon, which lights up,
##      and sparks rise around it;
##   2. crystals (`crystal_texture`) come out of the ground in two steps: two of them, half way;
##      then those grow whole while two more come out;
##   3. the crystals break, their pieces fly, and the Pokémon is left crystallized: its own
##      picture in the colour of its Tera type, in facets that shine (`kuronia_tera_crystal.gdshader`,
##      drawn over it);
##   The crystals and the crystallized picture are drawn right over their own Pokémon, under
##   the Pokémon that stand in front of it.
##   4. the light comes back. The effect stays, keeping that look, until the Pokémon leaves the
##      field, faints or is no longer Terastallized.
## The HP boxes and the message window fade out while it plays (`hide_hp_boxes`,
## `hide_message_box`).
@warning_ignore_start("integer_division")

const CRYSTAL_SHADER: Shader = preload("res://addons/tessera_kuronia/screens/battle/kuronia_tera_crystal.gdshader")

@export_group("HP boxes")
@export var hide_hp_boxes: bool = true
@export var hide_message_box: bool = true
@export var hp_boxes_time: float = 0.2

@export_group("Light")
@export var light_time: float = 0.9
@export var light_color: Color = Color(0.85, 0.95, 1.0)
@export var mote_count: int = 70
## Thin lights that rise from the ground under the Pokémon.
@export var ground_rays: int = 11
## The sparks: some white, the others of these colours.
@export var mote_colors: Gradient

@export_group("Crystals")
## A crystal's picture, standing on its base. It is shown at `crystal_scale` times the size of
## the Pokémon's own pixels and comes out of the ground from its top.
@export var crystal_texture: Texture2D
@export_range(1, 4) var crystal_scale: int = 2
## Where each crystal stands, in Pokémon widths from its middle (x) and heights under its feet
## (y), and how much of it shows at the end (z). The first two come out first.
@export var crystal_places: PackedVector3Array = PackedVector3Array([Vector3(-0.3, 0.04, 1.0), Vector3(0.3, 0.04, 1.0), Vector3(-0.04, 0.1, 0.8), Vector3(0.12, 0.14, 0.62)])
## How much of the first crystals shows after the first step.
@export_range(0.0, 1.0) var first_step: float = 0.5
@export var grow_time: float = 0.35
@export var step_pause: float = 0.3
@export var hold_time: float = 0.45
## The colours of the pieces the crystals break into.
@export var crystal_light: Color = Color(0.94, 0.98, 1.0)
@export var crystal_shade: Color = Color(0.79, 0.74, 0.95)
## How much of the Tera type's colour the crystals take.
@export_range(0.0, 1.0) var crystal_tint: float = 0.12

@export_group("Break")
@export var break_time: float = 0.7
@export var shard_count: int = 28
@export var flash_time: float = 0.35
@export_range(0.0, 1.0) var flash_strength: float = 0.6

@export_group("Crystallized")
## How much of the Tera type's colour the Pokémon takes and how light its facets are.
@export_range(0.0, 1.0) var body_tint: float = 0.55
@export_range(0.0, 1.0) var body_facets: float = 0.3

@export_group("Sounds")
@export var sound_light: AudioStream
@export var sound_break: AudioStream

var _mon: TBattleState.Mon = null
var _type_color: Color = Color.WHITE
var _light: float = 0.0
var _grow: float = 0.0
var _grow_late: float = 0.0
var _pixel: float = 1.0
var _stones: Array[Sprite2D] = []
var _break: float = -1.0
var _flash: float = 0.0
var _shown: float = 0.0
var _lasting: bool = false
var _over: Sprite2D = null
var _near: Node2D = null
var _dot: Texture2D = null
var _shards: PackedVector3Array = PackedVector3Array()
var _motes: PackedVector3Array = PackedVector3Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(target: TBattleSlot, play_speed: float) -> void:
	_setup_base(target, play_speed)
	_mon = slot.mon
	_rng.seed = 23 + slot.index + (5 if slot.near else 0)
	_dot = radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.75, 0.0]), 64)
	if mote_colors == null:
		mote_colors = Gradient.new()
		mote_colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		mote_colors.colors = PackedColorArray([Color(0.4, 0.95, 1.0), Color(0.75, 0.6, 1.0), Color(1.0, 0.85, 0.5)])
	_over = Sprite2D.new()
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = CRYSTAL_SHADER
	_over.material = shader_material
	_over.visible = false
	_near = _sibling(&"EffectTera", slot.get_index() + 1)
	_near.add_child(_over)
	if crystal_texture != null:
		for i: int in crystal_places.size():
			var stone: Sprite2D = Sprite2D.new()
			stone.texture = crystal_texture
			stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			stone.centered = false
			stone.region_enabled = true
			stone.flip_h = i % 2 == 1
			stone.visible = false
			_near.add_child(stone)
			_stones.append(stone)
	for i: int in maxi(0, shard_count):
		_shards.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 0.4), _rng.randf()))
	for i: int in maxi(0, mote_count):
		_motes.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.4, 1.0), _rng.randf()))


func _exit_tree() -> void:
	super._exit_tree()
	_show_boxes(1.0, 0.0)


func _show_boxes(alpha: float, seconds: float) -> void:
	if _space == null or not is_instance_valid(_space):
		return
	var boxes: Array[CanvasItem] = TKuroniaMegaEffect.hud_parts(_space, hide_hp_boxes, hide_message_box)
	if seconds <= 0.0 or not is_inside_tree():
		for shown: CanvasItem in boxes:
			shown.modulate.a = alpha
		return
	if boxes.is_empty():
		return
	var tween: Tween = _tween()
	tween.set_parallel(true)
	for shown: CanvasItem in boxes:
		tween.tween_property(shown, ^"modulate:a", alpha, seconds)


## Plays the whole transition on `target` for a Tera type of `color`, and stays as the Pokémon's
## crystallized look.
func terastallize(target: TBattleSlot, play_speed: float, color: Color) -> void:
	setup(target, play_speed)
	_type_color = color
	_show_boxes(0.0, hp_boxes_time)
	await darken()
	box = slot_box()
	_play_sound(sound_light)
	var white: Callable = _silhouette_step(Color.WHITE)
	var lighting: Tween = _tween()
	lighting.set_parallel(true)
	lighting.tween_property(self, "_light", 1.0, maxf(0.05, light_time)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lighting.tween_method(white, 0.0, 1.0, maxf(0.05, light_time * 0.8)).set_delay(light_time * 0.2)
	await lighting.finished
	if slot.sprite != null:
		_pixel = maxf(0.01, absf((_space.get_global_transform().affine_inverse() * slot.sprite.get_global_transform()).get_scale().x))
	var first: Tween = _tween()
	first.tween_property(self, "_grow", first_step, maxf(0.05, grow_time)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await first.finished
	await _hold(step_pause)
	var second: Tween = _tween()
	second.set_parallel(true)
	second.tween_property(self, "_grow", 1.0, maxf(0.05, grow_time)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	second.tween_property(self, "_grow_late", 1.0, maxf(0.05, grow_time)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await second.finished
	await _hold(hold_time)
	_play_sound(sound_break)
	_break = 0.0
	_flash = 1.0
	_shown = 1.0
	_over.visible = true
	set_silhouette(0.0, Color.WHITE)
	var breaking: Tween = _tween()
	breaking.set_parallel(true)
	breaking.tween_property(self, "_break", 1.0, maxf(0.05, break_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	breaking.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	breaking.tween_property(self, "_light", 0.0, maxf(0.05, break_time))
	await breaking.finished
	_break = -1.0
	_grow = 0.0
	_grow_late = 0.0
	var back: Tween = _tween()
	back.set_parallel(true)
	_undim(back)
	await back.finished
	_dimmed.clear()
	_show_boxes(1.0, hp_boxes_time)
	_lasting = true
	finished.emit()


func _gone() -> bool:
	var sprite: Sprite2D = slot.sprite
	return slot.mon != _mon or _mon == null or _mon.tera_type.is_empty() or _mon.fainted or sprite == null or not sprite.visible or sprite.modulate.a < 0.02


func _process(delta: float) -> void:
	if slot == null:
		return
	if not is_instance_valid(slot):
		queue_free()
		return
	_time += delta * speed
	if _lasting and _gone():
		queue_free()
		return
	if _over.visible:
		_place_over()
	_place_stones()
	if not _lasting:
		box = slot_box()
	_redraw()


## The crystals, as much out of the ground as they have grown.
func _place_stones() -> void:
	if _stones.is_empty():
		return
	var colour: Color = Color.WHITE.lerp(_type_color.lightened(0.5), crystal_tint)
	var size: Vector2 = crystal_texture.get_size()
	var grain: float = _pixel * maxi(1, crystal_scale)
	for i: int in _stones.size():
		var stone: Sprite2D = _stones[i]
		var place: Vector3 = crystal_places[i]
		var out: float = clampf((_grow if i < 2 else _grow_late) * place.z, 0.0, 1.0)
		stone.visible = out > 0.0 and _break < 0.0 and not _lasting
		if not stone.visible:
			continue
		var shown: float = floorf(size.y * out)
		stone.region_rect = Rect2(0.0, 0.0, size.x, shown)
		stone.scale = Vector2(grain, grain)
		stone.position = Vector2(box.get_center().x + place.x * box.size.x - size.x * 0.5 * grain, box.end.y + place.y * box.size.y - shown * grain)
		stone.modulate = colour


## The crystallized picture over the Pokémon's own: the same frame, at the same place.
func _place_over() -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or sprite.texture == null or not sprite.visible:
		_over.texture = null
		return
	_over.texture = sprite.texture
	_over.hframes = sprite.hframes
	_over.vframes = sprite.vframes
	_over.frame = sprite.frame
	_over.centered = sprite.centered
	_over.offset = sprite.offset
	_over.flip_h = sprite.flip_h
	_over.region_enabled = sprite.region_enabled
	_over.region_rect = sprite.region_rect
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.global_transform = sprite.global_transform
	var shader_material: ShaderMaterial = _over.material as ShaderMaterial
	shader_material.set_shader_parameter(&"type_color", _type_color)
	shader_material.set_shader_parameter(&"amount", _shown * sprite.modulate.a * sprite.self_modulate.a * slot.modulate.a)
	shader_material.set_shader_parameter(&"tint", body_tint)
	shader_material.set_shader_parameter(&"facets", body_facets)
	var origin: Vector2 = sprite.region_rect.position if sprite.region_enabled else Vector2.ZERO
	if not sprite.region_enabled:
		var columns: int = maxi(1, sprite.hframes)
		var cell: Vector2 = sprite.texture.get_size() / Vector2(columns, maxi(1, sprite.vframes))
		origin = Vector2(sprite.frame % columns, sprite.frame / columns) * cell
	shader_material.set_shader_parameter(&"frame_origin", origin)


func _draw_layer(layer: Node2D, front: bool) -> void:
	if box.size == Vector2.ZERO or _lasting:
		return
	var center: Vector2 = box.get_center()
	var feet: Vector2 = Vector2(center.x, box.end.y)
	var size: float = maxf(box.size.x, box.size.y)
	if not front:
		if _light > 0.0:
			var wide: float = size * 1.1
			var tall: float = size * 0.22
			layer.draw_texture_rect(_dot, Rect2(feet - Vector2(wide, tall), Vector2(wide, tall) * 2.0), false, Color(light_color.r, light_color.g, light_color.b, _light))
			layer.draw_texture_rect(_dot, Rect2(feet - Vector2(wide, tall) * 0.6, Vector2(wide, tall) * 1.2), false, Color(1.0, 1.0, 1.0, _light))
			for i: int in maxi(0, ground_rays):
				var k: float = (float(i) + 0.5) / maxi(1, ground_rays)
				var flicker: float = 0.6 + 0.4 * sin(_time * 5.0 + k * 31.0)
				var foot: Vector2 = feet + Vector2((k - 0.5) * size * 1.5, 0.0)
				var height: float = size * (0.35 + 0.6 * sin(PI * k)) * _light * flicker
				var points: PackedVector2Array = PackedVector2Array()
				var widths: PackedFloat32Array = PackedFloat32Array()
				var tints: PackedColorArray = PackedColorArray()
				for j: int in 5:
					var f: float = j / 4.0
					points.append(foot + Vector2(0.0, -height * f))
					widths.append(size * 0.07 * (1.0 - f))
					tints.append(Color(light_color.r, light_color.g, light_color.b, 0.55 * _light * (1.0 - f)))
				_draw_ribbon(layer, points, widths, tints)
		return
	if _light > 0.0:
		_draw_motes(layer, center, feet, size)
	if _break >= 0.0 and _break < 1.0:
		_draw_shards(layer, center, size)
	if _flash > 0.0:
		layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(1.0, 1.0, 1.0, _flash * flash_strength))


func _draw_motes(layer: Node2D, center: Vector2, feet: Vector2, size: float) -> void:
	for i: int in _motes.size():
		var mote: Vector3 = _motes[i]
		var rise: float = fposmod(_time * mote.y * 0.55 + mote.z, 1.0)
		var spot: Vector2 = Vector2(center.x + mote.x * size * 1.3 + sin(_time * 2.0 + i) * 5.0, feet.y - rise * size * 2.0)
		var radius: float = 1.5 + 4.0 * mote.y * mote.z
		var alpha: float = _light * sin(PI * rise)
		var tone: Color = Color.WHITE if i % 3 == 0 else mote_colors.sample(mote.z)
		layer.draw_texture_rect(_dot, Rect2(spot - Vector2(radius, radius) * 2.5, Vector2(radius, radius) * 5.0), false, Color(tone.r, tone.g, tone.b, alpha * 0.6))
		layer.draw_circle(spot, radius * 0.5, Color(1.0, 1.0, 1.0, alpha), true, -1.0, true)
		if i % 6 == 0:
			_draw_sparkle(layer, spot, radius * 2.6, Color(1.0, 1.0, 1.0, alpha))


func _crystal_tone(base: Color, light: float) -> Color:
	return base.lerp(_type_color, crystal_tint).lightened(light)


## The pieces of the broken crystals: they fly out, turn, fall and fade.
func _draw_shards(layer: Node2D, center: Vector2, size: float) -> void:
	for i: int in _shards.size():
		var shard: Vector3 = _shards[i]
		var start: Vector2 = center + Vector2(shard.x * size * 0.6, shard.y * size * 0.6)
		var away: Vector2 = (start - center).normalized() * size * (0.6 + 1.8 * shard.z) * _break + Vector2(0.0, size * 0.9 * _break * _break)
		var turn: float = (shard.z - 0.5) * 9.0 * _break + shard.z * TAU
		var reach: float = size * (0.04 + 0.07 * shard.z) * (1.0 - 0.4 * _break)
		var spot: Vector2 = start + away
		var tone: Color = _crystal_tone(crystal_light if i % 2 == 0 else crystal_shade, 0.1)
		tone.a = 1.0 - _break * _break
		layer.draw_colored_polygon(PackedVector2Array([spot + Vector2.from_angle(turn) * reach, spot + Vector2.from_angle(turn + 2.3) * reach * 0.7, spot + Vector2.from_angle(turn + 4.1) * reach * 0.8]), tone)
