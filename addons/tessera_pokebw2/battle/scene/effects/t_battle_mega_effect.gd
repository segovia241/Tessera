class_name TBattleMegaEffect
extends TBattleMechanicEffect
## Mega Evolution transition, in three steps the presenter calls around its message. It started
## as a port of NoomEngine's `MegaEvolutionEffect` and was redrawn after the user's references:
##   1. `darken()`: the stage and the other Pokémon go dark.
##   2. `envelop(swap)`: rings of light orbit the Pokémon and long sweeps cross the screen towards
##      it, all of them bands that end in fine points; needles of light fall on it, beams rise
##      from the ground behind it and sparkles and small diamonds float around. The Pokémon gets
##      a light outline and turns into a white silhouette inside a halo; `swap` (the change to
##      the Mega form) is called then, with a flash, a shockwave and needles outwards.
##   3. `restore()`: the light comes back and the effect frees itself.
## The same script plays Primal Reversion and Mega Rayquaza from their own scenes: other colours
## and, for the primal ones, an icon (`symbol_texture`) over the Pokémon when the light bursts.
@warning_ignore_start("integer_division")

@export_group("Wrap")
@export var charge_time: float = 2.4
@export var colors: Gradient
@export var ray_count: int = 28
@export var ray_time: float = 0.55
@export var ray_length: float = 1.6
@export var ray_width: float = 3.0
@export var ray_spin: float = 0.6
@export var comet_count: int = 6
## Rings of light around the Pokémon: how many, their width at the middle and how fast they turn.
@export var trail_count: int = 5
@export var trail_width: float = 7.0
@export var trail_spin: float = 2.6
## Long sweeps of light that cross the screen: their width at the middle.
@export var sweep_width: float = 14.0
## Beams rising from the ground behind the Pokémon.
@export var pillar_count: int = 9
@export var pillar_width: float = 0.11
@export var pillar_height: float = 2.4
## Four-point sparkles and small diamonds floating around.
@export var sparkle_count: int = 22
@export var diamond_count: int = 14
@export var sparkle_size: float = 14.0
@export var tint_color: Color = Color(0.75, 0.7, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0)
@export var outline_width: float = 3.0
## Radius of the halo around the white silhouette at the end, in Pokémon sizes.
@export var orb_cover: float = 1.5
## An opaque sphere that hides the Pokémon under the halo, as in NoomEngine (off: the white
## silhouette stays in view).
@export var orb_solid: bool = false
@export var orb_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var halo_color: Color = Color(1.0, 1.0, 1.0, 1.0)

@export_group("Burst")
@export var burst_rays: int = 40
@export var flash_time: float = 0.4
@export var shockwave_time: float = 0.6
@export var reveal_time: float = 0.65
@export var burst_time: float = 0.7
@export var flash_color: Color = Color(1.0, 1.0, 1.0)
@export_range(0.0, 1.0) var flash_strength: float = 0.7

@export_group("Symbol")
## An icon shown over the Pokémon when the light bursts, cut to its used pixels and kept sharp.
@export var symbol_texture: Texture2D
## A character drawn instead when there is no icon (empty: none).
@export var symbol: String = ""
@export var symbol_font: Font
@export var symbol_color: Color = Color(1.0, 1.0, 1.0)
@export var symbol_glow: Color = Color(0.4, 0.7, 1.0)
## Height of the symbol in Pokémon sizes.
@export var symbol_size: float = 1.1
@export var symbol_time: float = 1.0

@export_group("Sounds")
@export var sound_charge: AudioStream
@export var sound_burst: AudioStream

var _progress: float = 0.0
var _trail_alpha: float = 0.0
var _comet_time: float = -1.0
var _rays: float = 0.0
var _burst: float = -1.0
var _flash: float = 0.0
var _shock: float = -1.0
var _tint: float = 0.0
var _outline: float = 0.0
var _symbol: float = 0.0
var _symbol_grow: float = 0.0
var _symbol_sprite: Sprite2D = null
var _symbol_halo: Sprite2D = null
var _ghost: Sprite2D = null
var _orb: Sprite2D = null
var _orb_halo: Sprite2D = null
var _comet_starts: PackedVector2Array = PackedVector2Array()
var _sparks: PackedVector3Array = PackedVector3Array()
var _spark_phases: PackedFloat32Array = PackedFloat32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(target: TBattleSlot, play_speed: float) -> void:
	_setup_base(target, play_speed)
	if colors == null:
		colors = default_colors()
	_ghost = _make_ghost(self)
	material = additive()
	_back.material = additive()
	_rng.seed = 11 + slot.index + (5 if slot.near else 0)
	_sparks.clear()
	_spark_phases.clear()
	for i: int in maxi(0, sparkle_count) + maxi(0, diamond_count):
		_sparks.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 0.7), _rng.randf_range(0.45, 1.0)))
		_spark_phases.append(_rng.randf())


static func default_colors() -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	gradient.colors = PackedColorArray([Color(0.35, 1.0, 0.95), Color(0.3, 0.55, 1.0), Color(0.75, 0.35, 1.0), Color(1.0, 0.4, 0.8), Color(1.0, 0.95, 0.45)])
	return gradient


func envelop(swap: Callable) -> void:
	box = slot_box()
	var size: float = maxf(box.size.x, box.size.y)
	var center: Vector2 = box.get_center()
	_play_sound(sound_charge)
	_comet_starts.clear()
	var comets: int = maxi(0, comet_count)
	for i: int in comets:
		_comet_starts.append(center + Vector2.from_angle(TAU * float(i) / maxi(1, comets) + 0.3) * size * 5.0)
	_comet_time = 0.0
	if orb_solid:
		_orb = Sprite2D.new()
		_orb.texture = radial_texture(PackedFloat32Array([0.0, 0.62, 0.8, 1.0]), PackedFloat32Array([1.0, 1.0, 0.6, 0.0]), 128)
		_orb.modulate = orb_color
		_orb.position = center
		_orb.scale = Vector2.ZERO
		add_child(_orb)
	_orb_halo = Sprite2D.new()
	_orb_halo.texture = radial_texture(PackedFloat32Array([0.0, 0.3, 1.0]), PackedFloat32Array([0.9, 0.5, 0.0]), 128)
	_orb_halo.material = additive()
	_orb_halo.modulate = halo_color
	_orb_halo.position = center
	_orb_halo.scale = Vector2.ZERO
	add_child(_orb_halo)
	_ghost.visible = true
	var charge: float = maxf(0.1, charge_time)
	var cover: float = size * orb_cover / 128.0
	var white: Callable = _silhouette_step(Color.WHITE)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_progress", 1.0, charge).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "_comet_time", charge, charge)
	tween.tween_property(self, "_trail_alpha", 1.0, charge * 0.25)
	tween.tween_property(self, "_rays", 1.0, charge * 0.3)
	tween.tween_property(self, "_tint", 0.55, charge * 0.4).set_delay(charge * 0.1)
	tween.tween_property(self, "_outline", 1.0, charge * 0.3).set_delay(charge * 0.1)
	tween.tween_method(white, 0.0, 1.0, charge * 0.4).set_delay(charge * 0.45)
	tween.tween_property(_orb_halo, "scale", Vector2(cover, cover) * 1.6, charge * 0.6).set_delay(charge * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _orb != null:
		tween.tween_property(_orb, "scale", Vector2(cover, cover), charge * 0.45).set_delay(charge * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	if swap.is_valid():
		swap.call()
	set_silhouette(1.0, Color.WHITE)
	box = slot_box()
	_play_sound(sound_burst)
	_burst = 0.0
	_rays = 0.0
	_flash = 1.0
	_shock = 0.0
	var reveal: float = maxf(0.05, reveal_time)
	var burst: Tween = _tween()
	burst.set_parallel(true)
	if _orb != null:
		burst.tween_property(_orb, "scale", _orb.scale * 2.2, burst_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		burst.tween_property(_orb, "modulate:a", 0.0, burst_time)
	burst.tween_property(_orb_halo, "scale", _orb_halo.scale * 2.5, burst_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	burst.tween_property(_orb_halo, "modulate:a", 0.0, burst_time)
	burst.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	burst.tween_property(self, "_shock", 1.0, maxf(0.05, shockwave_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_trail_alpha", 0.0, burst_time * 0.6)
	burst.tween_property(self, "_burst", 1.0, burst_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_tint", 0.0, reveal)
	burst.tween_property(self, "_outline", 0.0, reveal * 1.3)
	burst.tween_method(white, 1.0, 0.0, reveal)
	if has_symbol():
		_make_symbol_sprite()
		var shown: float = maxf(0.2, symbol_time)
		burst.tween_property(self, "_symbol", 1.0, shown * 0.2)
		burst.tween_property(self, "_symbol_grow", 1.0, shown).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		burst.tween_property(self, "_symbol", 0.0, shown * 0.35).set_delay(shown * 0.65)
	await burst.finished
	_symbol = 0.0
	if _symbol_sprite != null:
		_symbol_sprite.queue_free()
		_symbol_halo.queue_free()
		_symbol_sprite = null
		_symbol_halo = null
	set_silhouette(0.0, Color.WHITE)
	_ghost.visible = false
	_comet_time = -1.0
	_shock = -1.0
	_burst = -1.0


func restore() -> void:
	var tween: Tween = _tween()
	tween.set_parallel(true)
	_undim(tween)
	await tween.finished
	finished.emit()
	queue_free()


func play(swap: Callable) -> void:
	await darken()
	await envelop(swap)
	await restore()


func rays_active() -> bool:
	return _rays > 0.0 or (_burst >= 0.0 and _burst < 1.0)


func _process(delta: float) -> void:
	if slot == null:
		return
	_time += delta * speed
	if _ghost.visible:
		var shader_material: ShaderMaterial = _sync_ghost(_ghost)
		if shader_material != null:
			shader_material.set_shader_parameter(&"tint", tint_color)
			shader_material.set_shader_parameter(&"tint_amount", _tint)
			shader_material.set_shader_parameter(&"glow", outline_color)
			shader_material.set_shader_parameter(&"amount", _outline)
			shader_material.set_shader_parameter(&"width", outline_width)
	if _symbol_sprite != null:
		_place_symbol_sprite()
	_redraw()


func _draw_layer(layer: Node2D, front: bool) -> void:
	if box.size == Vector2.ZERO:
		return
	var size: float = maxf(box.size.x, box.size.y)
	var center: Vector2 = box.get_center()
	if _trail_alpha > 0.0:
		if not front:
			_draw_pillars(layer, size)
		_draw_rings(layer, front, center, size)
	if not front:
		return
	if _comet_time >= 0.0:
		_draw_sweeps(layer, center, size)
	if _rays > 0.0:
		_draw_falling_rays(layer, center, size, _rays, colors, ray_count, ray_time, ray_length, ray_width, ray_spin, 3.2, 0.25)
	if _trail_alpha > 0.0:
		_draw_sparks(layer, center, size)
	if _burst >= 0.0 and _burst < 1.0:
		var total: int = maxi(4, burst_rays)
		for i: int in total:
			var k: float = float(i) / total
			var direction: Vector2 = Vector2.from_angle(TAU * k)
			direction.y *= 0.75
			var head: float = size * (0.3 + 4.0 * _burst)
			var tail: float = maxf(size * 0.2, head - size * 2.0 * (1.0 - _burst * 0.5))
			var color: Color = colors.sample(k)
			color.a = 1.0 - _burst
			_draw_ray(layer, center + direction * tail, center + direction * head, color, ray_width * 1.5)
	if _shock >= 0.0 and _shock < 1.0:
		var radius: float = size * (0.4 + 3.2 * _shock)
		var ring: Color = colors.sample(fposmod(_shock * 1.5, 1.0))
		ring.a = 1.0 - _shock
		layer.draw_arc(center, radius, 0.0, TAU, 72, ring, 10.0 * (1.0 - _shock) + 1.0, true)
		layer.draw_arc(center, radius * 0.8, 0.0, TAU, 72, Color(1.0, 1.0, 1.0, (1.0 - _shock) * 0.8), 4.0 * (1.0 - _shock) + 1.0, true)
	if _flash > 0.0:
		layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(flash_color.r, flash_color.g, flash_color.b, _flash * flash_strength))
	if _symbol > 0.0 and symbol_texture == null:
		_draw_symbol(layer, center, size)


## Rings of light orbiting the Pokémon: each is an arc of an ellipse whose width and light go to
## zero at both ends. The far half of every ring is drawn behind the Pokémon.
func _draw_rings(layer: Node2D, front: bool, center: Vector2, size: float) -> void:
	var total: int = maxi(1, trail_count)
	var steps: int = 36
	for i: int in total:
		var k: float = float(i) / total
		var radius_x: float = size * (1.35 - 0.5 * _progress) * (1.0 - 0.12 * k)
		var radius_y: float = radius_x * (0.24 + 0.14 * k)
		var tilt: float = -0.5 + 0.9 * k + 0.12 * sin(_time * 1.3 + k * 5.0)
		var turn: float = (_time * trail_spin * (1.0 + 0.45 * k) + k * TAU) * (1.0 if i % 2 == 0 else -1.0)
		var arc: float = PI * (0.9 + 0.7 * _progress)
		var lift: Vector2 = Vector2(0.0, size * (0.25 - 0.5 * k))
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in steps + 1:
			var f: float = float(j) / steps
			var angle: float = turn + arc * f
			var shape: float = pow(sin(PI * f), 0.75)
			var color: Color = colors.sample(fposmod(k + f * 0.6 + _time * 0.15, 1.0))
			color.a = _trail_alpha * shape if (sin(angle) > 0.0) == front else 0.0
			points.append(center + lift + Vector2(cos(angle) * radius_x, sin(angle) * radius_y).rotated(tilt))
			widths.append(trail_width * shape * (1.0 - 0.3 * k))
			tints.append(color)
		_draw_glow_ribbon(layer, points, widths, tints)


## Long sweeps that come from outside the screen and curl towards the Pokémon, fine at both ends.
func _draw_sweeps(layer: Node2D, center: Vector2, size: float) -> void:
	var total: int = _comet_starts.size()
	var steps: int = 22
	for i: int in total:
		var life: float = (_comet_time - 0.08 * i) / maxf(0.1, charge_time * 0.55)
		if life <= 0.0 or life >= 1.6:
			continue
		var head: float = clampf(life, 0.0, 1.0)
		var tail: float = clampf(life - 0.6, 0.0, 1.0)
		var fade: float = 1.0 - clampf(life - 1.0, 0.0, 0.6) / 0.6
		var hue: float = float(i) / maxi(1, total)
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in steps + 1:
			var f: float = float(j) / steps
			var shape: float = pow(sin(PI * f), 0.8)
			var color: Color = colors.sample(fposmod(hue + f * 0.45, 1.0))
			color.a = shape * fade
			points.append(_comet_point(_comet_starts[i], lerpf(tail, head, f), center, size))
			widths.append(sweep_width * shape)
			tints.append(color)
		_draw_glow_ribbon(layer, points, widths, tints, 0.3)


## Beams that rise from the ground behind the Pokémon and end in a point.
func _draw_pillars(layer: Node2D, size: float) -> void:
	var total: int = maxi(0, pillar_count)
	var ground: float = box.end.y
	for i: int in total:
		var k: float = (float(i) + 0.5) / total
		var x: float = box.get_center().x + (k - 0.5) * size * 1.7
		var pulse: float = 0.6 + 0.4 * sin(_time * 3.1 + k * 17.0)
		var height: float = size * pillar_height * (0.45 + 0.55 * sin(PI * k)) * pulse * (0.3 + 0.7 * _progress)
		var color: Color = colors.sample(fposmod(k + _time * 0.1, 1.0))
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in 5:
			var f: float = float(j) / 4.0
			points.append(Vector2(x, ground - height * f))
			widths.append(size * pillar_width * (1.0 - f))
			tints.append(Color(color.r, color.g, color.b, _trail_alpha * 0.55 * (1.0 - f * 0.7)))
		_draw_ribbon(layer, points, widths, tints)


## Sparkles and diamonds floating up around the Pokémon; they fly outwards when the light bursts.
func _draw_sparks(layer: Node2D, center: Vector2, size: float) -> void:
	var stars: int = maxi(0, sparkle_count)
	var spread: float = 1.0 + (2.5 * _burst if _burst >= 0.0 else 0.0)
	for i: int in _sparks.size():
		var spark: Vector3 = _sparks[i]
		var life: float = fposmod(_time * (0.25 + 0.2 * spark.z) + _spark_phases[i], 1.0)
		var spot: Vector2 = center + Vector2(spark.x * size * 1.5, spark.y * size * 0.9 - life * size * 0.5) * spread
		var alpha: float = sin(PI * life) * _trail_alpha
		if i < stars:
			var twinkle: float = 0.55 + 0.45 * sin(_time * 9.0 + _spark_phases[i] * TAU)
			_draw_sparkle(layer, spot, sparkle_size * spark.z * twinkle, Color(1.0, 1.0, 1.0, alpha))
		else:
			var color: Color = colors.sample(_spark_phases[i])
			color.a = alpha * 0.9
			_draw_diamond(layer, spot, sparkle_size * 0.6 * spark.z, _time * 2.0 + _spark_phases[i] * TAU, color)


func _comet_point(start: Vector2, u: float, center: Vector2, size: float) -> Vector2:
	var eased: float = 1.0 - pow(1.0 - u, 2.0)
	var angle: float = (start - center).angle() + 2.0 * eased
	var distance: float = lerpf((start - center).length(), size * 1.1, eased)
	return center + Vector2(cos(angle) * distance, sin(angle) * distance * 0.55)


func has_symbol() -> bool:
	return symbol_texture != null or not symbol.is_empty()


func symbol_shown() -> bool:
	return _symbol > 0.0


func _make_symbol_sprite() -> void:
	if symbol_texture == null:
		return
	var icon: AtlasTexture = AtlasTexture.new()
	icon.atlas = symbol_texture
	var image: Image = symbol_texture.get_image()
	var used: Rect2i = image.get_used_rect() if image != null else Rect2i()
	icon.region = Rect2(used) if used.size.x > 0 and used.size.y > 0 else Rect2(Vector2.ZERO, symbol_texture.get_size())
	_symbol_halo = Sprite2D.new()
	_symbol_halo.texture = radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.75, 0.0]), 128)
	_symbol_halo.material = additive()
	_symbol_halo.modulate = Color(symbol_glow.r, symbol_glow.g, symbol_glow.b, 0.0)
	add_child(_symbol_halo)
	_symbol_sprite = Sprite2D.new()
	_symbol_sprite.texture = icon
	_symbol_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_symbol_sprite.modulate.a = 0.0
	add_child(_symbol_sprite)


func _place_symbol_sprite() -> void:
	var center: Vector2 = box.get_center()
	var height: float = maxf(box.size.x, box.size.y) * symbol_size * (0.7 + 0.3 * _symbol_grow)
	var factor: float = height / maxf(1.0, _symbol_sprite.texture.get_height())
	_symbol_sprite.position = center
	_symbol_sprite.scale = Vector2(factor, factor)
	_symbol_sprite.modulate.a = _symbol
	_symbol_halo.position = center
	_symbol_halo.scale = Vector2.ONE * height * 2.2 / 128.0
	_symbol_halo.modulate.a = _symbol * 0.8


func _draw_symbol(layer: Node2D, center: Vector2, size: float) -> void:
	var font: Font = symbol_font if symbol_font != null else ThemeDB.fallback_font
	if font == null:
		return
	var font_size: int = maxi(8, int(size * symbol_size * (0.7 + 0.3 * _symbol_grow)))
	var text_size: Vector2 = font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var origin: Vector2 = center + Vector2(-text_size.x * 0.5, -text_size.y * 0.5 + font.get_ascent(font_size))
	var outline: int = maxi(2, font_size / 8)
	layer.draw_string_outline(font, origin, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, outline * 2, Color(symbol_glow.r, symbol_glow.g, symbol_glow.b, _symbol * 0.35))
	layer.draw_string_outline(font, origin, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, outline, Color(symbol_glow.r, symbol_glow.g, symbol_glow.b, _symbol))
	layer.draw_string(font, origin, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(symbol_color.r, symbol_color.g, symbol_color.b, _symbol))

