class_name TKuroniaZPowerEffect
extends TBattleMechanicEffect
## Kuronia's Z-Power, after the one of Pokémon Sun and Moon. `z_power` plays:
##   1. the whole background turns to a blue sky over a floor of light, and pink sparks float;
##   2. needles of yellow light fall on the Pokémon from all around and long sweeps of light curl
##      around it and go into it, one after another, as it takes their colour;
##   3. a burst of light, and the Z-Power symbol (`symbol_texture`) shows over the Pokémon, then
##      fades;
##   4. the Pokémon is left tinted yellow (`halo_tint`, no outline: `halo_width` 0, the owner's choice)
##      with sparks rising around it (`spark_count`). The effect stays so (the sky, the tint and the
##      sparks) while the messages are read, and goes when it is told to (`end`, which
##      `TBattleEffects.z_power_end` calls after the messages), when a move starts or after
##      `stay_time` seconds.
## The HP boxes and the message window fade out for the first three steps (`hide_hp_boxes`,
## `hide_message_box`).
@warning_ignore_start("integer_division")

const HALO_SHADER: Shader = preload("res://addons/tessera_kuronia/screens/battle/kuronia_halo.gdshader")

@export_group("HP boxes")
@export var hide_hp_boxes: bool = true
@export var hide_message_box: bool = true
@export var hp_boxes_time: float = 0.2

@export_group("Sky")
@export var sky_time: float = 0.35
@export var sky_top: Color = Color(0.04, 0.16, 0.7)
@export var sky_middle: Color = Color(0.1, 0.45, 0.95)
@export var sky_floor: Color = Color(0.45, 0.95, 1.0)
@export var floor_light: Color = Color(0.9, 1.0, 1.0)
@export var mote_count: int = 46
@export var mote_color: Color = Color(1.0, 0.6, 0.9)

@export_group("Charge")
@export var charge_time: float = 2.2
@export var ray_colors: Gradient
@export var ray_count: int = 34
## Needles of light that fall on the Pokémon from all around, turning.
@export var ray_time: float = 0.5
@export var ray_length: float = 1.6
@export var ray_width: float = 5.0
@export var ray_spin: float = 0.6
## Long sweeps that curl around the Pokémon and go into it: how many, the seconds each takes,
## the seconds between one and the next, and their width at the middle.
@export var sweep_count: int = 8
@export var sweep_time: float = 0.75
@export var sweep_gap: float = 0.1
@export var sweep_width: float = 18.0
## How much of the rays' colour the Pokémon takes as it charges.
@export_range(0.0, 1.0) var charge_tint: float = 0.6
@export var charge_color: Color = Color(1.0, 0.92, 0.2)

@export_group("Burst")
@export var flash_time: float = 0.4
@export_range(0.0, 1.0) var flash_strength: float = 0.9
## The symbol over the Pokémon, at a whole number of the Pokémon's own pixels, this many seconds.
@export var symbol_texture: Texture2D
@export_range(1, 6) var symbol_scale: int = 3
@export var symbol_time: float = 0.9

@export_group("Halo")
@export var halo_color: Color = Color(1.0, 0.9, 0.1)
## The outline's width around the Pokémon; 0 draws none, only the tint.
@export var halo_width: float = 0.0
## How much of `halo_color` washes over the Pokémon's own colours.
@export_range(0.0, 1.0) var halo_tint: float = 0.4
## Sparks of `spark_color` that rise around the Pokémon while it is tinted.
@export var spark_count: int = 18
@export var spark_color: Color = Color(1.0, 0.92, 0.3)
@export var spark_size: float = 2.0
@export var halo_pulse: float = 1.4
## Seconds the sky and the halo stay when no move starts.
@export var stay_time: float = 8.0
@export var end_time: float = 0.35

@export_group("Sounds")
@export var sound_charge: AudioStream
@export var sound_burst: AudioStream

var _sky: float = 0.0
var _rays: float = 0.0
var _charged: float = 0.0
var _flash: float = 0.0
var _halo: float = 0.0
var _lasting: bool = false
var _ending: bool = false
var _stayed: float = 0.0
var _ghost: Sprite2D = null
var _symbol: Sprite2D = null
var _dot: Texture2D = null
var _motes: PackedVector3Array = PackedVector3Array()
var _sparks: PackedVector3Array = PackedVector3Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _effects: TBattleEffects = null


func setup(target: TBattleSlot, play_speed: float) -> void:
	_setup_base(target, play_speed)
	dim_amount = 0.0
	_rng.seed = 41 + slot.index + (5 if slot.near else 0)
	_dot = radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.75, 0.0]), 64)
	if ray_colors == null:
		ray_colors = Gradient.new()
		ray_colors.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		ray_colors.colors = PackedColorArray([Color(1.0, 0.85, 0.05), Color(1.0, 0.95, 0.35), Color(1.0, 0.7, 0.0)])
	_fade_layer.draw.connect(_draw_sky)
	_ghost = _make_ghost(self)
	(_ghost.material as ShaderMaterial).shader = HALO_SHADER
	for i: int in maxi(0, mote_count):
		_motes.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.3, 1.0), _rng.randf()))
	for i: int in maxi(0, spark_count):
		_sparks.append(Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf_range(0.5, 1.0), _rng.randf()))
	var above: Node = _space
	while above != null and not (above is TBattleScene):
		above = above.get_parent()
	var scene: TBattleScene = above as TBattleScene
	if scene != null and scene.presenter != null:
		_effects = scene.presenter.effects


func _exit_tree() -> void:
	super._exit_tree()
	_show_boxes(1.0, 0.0)
	if _effects != null and is_instance_valid(_effects) and _effects.effect_started.is_connected(_on_effect):
		_effects.effect_started.disconnect(_on_effect)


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


## Plays the whole transition on `target` and stays as its halo until its move starts.
func z_power(target: TBattleSlot, play_speed: float) -> void:
	setup(target, play_speed)
	_show_boxes(0.0, hp_boxes_time)
	box = slot_box()
	var opening: Tween = _tween()
	opening.tween_property(self, "_sky", 1.0, maxf(0.05, sky_time))
	await opening.finished
	_play_sound(sound_charge)
	var tinted: Callable = func(amount: float) -> void: set_silhouette(amount, charge_color)
	var charging: Tween = _tween()
	charging.set_parallel(true)
	charging.tween_property(self, "_rays", 1.0, maxf(0.05, charge_time * 0.2))
	charging.tween_property(self, "_charged", charge_time, maxf(0.05, charge_time))
	charging.tween_method(tinted, 0.0, charge_tint, maxf(0.05, charge_time))
	await charging.finished
	_play_sound(sound_burst)
	_flash = 1.0
	_rays = 0.0
	_ghost.visible = true
	var white: Callable = _silhouette_step(Color.WHITE)
	var burst: Tween = _tween()
	burst.set_parallel(true)
	burst.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	burst.tween_method(white, 1.0, 0.0, maxf(0.05, flash_time))
	burst.tween_property(self, "_halo", 1.0, maxf(0.05, flash_time))
	if symbol_texture != null:
		var pixel: float = 1.0
		if slot.sprite != null:
			pixel = maxf(0.01, absf((_space.get_global_transform().affine_inverse() * slot.sprite.get_global_transform()).get_scale().x))
		_symbol = Sprite2D.new()
		_symbol.texture = symbol_texture
		_symbol.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_symbol.position = box.get_center()
		_symbol.scale = Vector2.ONE * pixel * maxi(1, symbol_scale)
		_symbol.modulate.a = 0.0
		add_child(_symbol)
		var shown: float = maxf(0.2, symbol_time)
		burst.tween_property(_symbol, "modulate:a", 1.0, shown * 0.15)
		burst.tween_property(_symbol, "modulate:a", 0.0, shown * 0.3).set_delay(shown * 0.7)
	await burst.finished
	set_silhouette(0.0, Color.WHITE)
	if _symbol != null:
		_symbol.queue_free()
		_symbol = null
	_show_boxes(1.0, hp_boxes_time)
	_lasting = true
	if _effects != null:
		_effects.effect_started.connect(_on_effect)
	finished.emit()


func _on_effect(kind: StringName, _slot: TBattleSlot) -> void:
	if kind == &"move" or kind == &"hit":
		end()


## The sky and the halo go, and the effect frees itself.
func end() -> void:
	if _ending:
		return
	_ending = true
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_sky", 0.0, maxf(0.05, end_time))
	tween.tween_property(self, "_halo", 0.0, maxf(0.05, end_time))
	await tween.finished
	queue_free()


func _process(delta: float) -> void:
	if slot == null:
		return
	if not is_instance_valid(slot):
		queue_free()
		return
	_time += delta * speed
	box = slot_box()
	if _lasting and not _ending:
		_stayed += delta
		var sprite: Sprite2D = slot.sprite
		if _stayed >= stay_time or sprite == null or not sprite.visible:
			end()
	if _ghost.visible:
		var shader_material: ShaderMaterial = _sync_ghost(_ghost)
		if shader_material != null:
			var amount: float = _halo * (0.7 + 0.3 * sin(_time * TAU * halo_pulse))
			shader_material.set_shader_parameter(&"glow", halo_color)
			shader_material.set_shader_parameter(&"amount", amount)
			shader_material.set_shader_parameter(&"tint", halo_color)
			shader_material.set_shader_parameter(&"tint_amount", amount * halo_tint)
			shader_material.set_shader_parameter(&"width", halo_width)
	_redraw()


## Long sweeps of light, as in the Mega Evolution of the base battle: each comes from outside the
## screen, curls around the Pokémon and goes into it, fine at both ends; they keep coming, one
## after another, while it charges.
func _draw_sweeps(layer: Node2D, center: Vector2, size: float) -> void:
	var total: int = maxi(1, sweep_count)
	var steps: int = 22
	var period: float = maxf(0.1, sweep_time)
	for i: int in total:
		var since: float = _charged - sweep_gap * i
		if since <= 0.0:
			continue
		var turn: float = floorf(since / (period * 1.7))
		var life: float = since / period - turn * 1.7
		var head: float = clampf(life, 0.0, 1.0)
		var tail: float = clampf(life - 0.6, 0.0, 1.0)
		var fade: float = (1.0 - clampf(life - 1.0, 0.0, 0.6) / 0.6) * _rays
		var hue: float = fposmod(float(i) / total + turn * 0.37, 1.0)
		var start: Vector2 = center + Vector2.from_angle(TAU * float(i) / total + 0.3 + turn * 0.9) * size * 5.0
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in steps + 1:
			var f: float = float(j) / steps
			var shape: float = pow(sin(PI * f), 0.8)
			var color: Color = ray_colors.sample(fposmod(hue + f * 0.45, 1.0))
			color.a = shape * fade
			points.append(_sweep_point(start, lerpf(tail, head, f), center, size))
			widths.append(sweep_width * shape)
			tints.append(color)
		_draw_glow_ribbon(layer, points, widths, tints, 0.3)


func _sweep_point(start: Vector2, along: float, center: Vector2, size: float) -> Vector2:
	var eased: float = 1.0 - pow(1.0 - along, 2.0)
	var angle: float = (start - center).angle() + 2.0 * eased
	var distance: float = lerpf((start - center).length(), size * 0.08, eased)
	return center + Vector2(cos(angle) * distance, sin(angle) * distance * 0.55)


## The background: a sky from `sky_top` to `sky_floor`, and a floor of light under the Pokémon.
func _draw_sky() -> void:
	if _sky <= 0.0 or box.size == Vector2.ZERO:
		return
	var center: Vector2 = box.get_center()
	var far: float = 4000.0
	var size: float = maxf(box.size.x, box.size.y)
	var horizon: float = box.end.y - size * 0.35
	var top: Color = Color(sky_top.r, sky_top.g, sky_top.b, _sky)
	var middle: Color = Color(sky_middle.r, sky_middle.g, sky_middle.b, _sky)
	var floor_tone: Color = Color(sky_floor.r, sky_floor.g, sky_floor.b, _sky)
	_fade_layer.draw_rect(Rect2(center.x - far, horizon - far, far * 2.0, far - size * 2.0), top)
	_fade_layer.draw_polygon(PackedVector2Array([Vector2(center.x - far, horizon - size * 2.0), Vector2(center.x + far, horizon - size * 2.0), Vector2(center.x + far, horizon), Vector2(center.x - far, horizon)]), PackedColorArray([top, top, middle, middle]))
	_fade_layer.draw_polygon(PackedVector2Array([Vector2(center.x - far, horizon), Vector2(center.x + far, horizon), Vector2(center.x + far, horizon + size * 0.5), Vector2(center.x - far, horizon + size * 0.5)]), PackedColorArray([middle, middle, floor_tone, floor_tone]))
	_fade_layer.draw_rect(Rect2(center.x - far, horizon + size * 0.5, far * 2.0, far), floor_tone)
	for band: int in 3:
		var wide: float = size * (5.0 - band)
		var tall: float = size * (0.1 + 0.05 * band)
		var middle_y: float = horizon + size * (0.05 + 0.3 * band) + sin(_time * 0.7 + band) * size * 0.02
		_fade_layer.draw_texture_rect(_dot, Rect2(center.x - wide, middle_y - tall, wide * 2.0, tall * 2.0), false, Color(floor_light.r, floor_light.g, floor_light.b, _sky * 0.75))


func _draw_layer(layer: Node2D, front: bool) -> void:
	if box.size == Vector2.ZERO:
		return
	var center: Vector2 = box.get_center()
	var size: float = maxf(box.size.x, box.size.y)
	if not front:
		if _sky > 0.0:
			for i: int in _motes.size():
				var mote: Vector3 = _motes[i]
				var rise: float = fposmod(_time * mote.y * 0.18 + mote.z, 1.0)
				var spot: Vector2 = Vector2(center.x + mote.x * size * 3.2 + sin(_time + i) * 8.0, box.end.y + size * 0.6 - rise * size * 3.0)
				var radius: float = 3.0 + 7.0 * mote.y * mote.z
				var alpha: float = _sky * sin(PI * rise)
				layer.draw_texture_rect(_dot, Rect2(spot - Vector2(radius, radius) * 2.0, Vector2(radius, radius) * 4.0), false, Color(mote_color.r, mote_color.g, mote_color.b, alpha * 0.7))
				layer.draw_circle(spot, radius * 0.4, Color(1.0, 1.0, 1.0, alpha), true, -1.0, true)
		if _rays > 0.0:
			_draw_falling_rays(layer, center, size, _rays, ray_colors, ray_count, ray_time, ray_length, ray_width, ray_spin, 3.2, 0.1)
		return
	if _halo > 0.0:
		_draw_sparks(layer)
	if _rays > 0.0:
		_draw_sweeps(layer, center, size)
	if _flash > 0.0:
		var glow: float = size * (0.8 + 1.4 * (1.0 - _flash))
		layer.draw_texture_rect(_dot, Rect2(center - Vector2(glow, glow), Vector2(glow, glow) * 2.0), false, Color(1.0, 1.0, 1.0, _flash))
		layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(1.0, 1.0, 1.0, _flash * flash_strength * 0.6))


## Sparks that rise from the Pokémon's feet to over its head and fade, while it is tinted.
func _draw_sparks(layer: Node2D) -> void:
	for i: int in _sparks.size():
		var spark: Vector3 = _sparks[i]
		var rise: float = fposmod(_time * spark.y * 0.55 + spark.z, 1.0)
		var spot: Vector2 = Vector2(box.get_center().x + spark.x * box.size.x + sin(_time * 3.0 + i) * 2.0, box.end.y - rise * box.size.y * 1.15)
		var alpha: float = _halo * sin(PI * rise)
		var radius: float = spark_size * (0.6 + 0.6 * spark.y)
		layer.draw_texture_rect(_dot, Rect2(spot - Vector2(radius, radius) * 2.5, Vector2(radius, radius) * 5.0), false, Color(spark_color.r, spark_color.g, spark_color.b, alpha * 0.6))
		layer.draw_circle(spot, radius * 0.5, Color(1.0, 1.0, 0.9, alpha), true, -1.0, true)
