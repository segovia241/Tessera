class_name TBattleMegaEffect
extends TBattleMechanicEffect
## Mega Evolution transition, a port of NoomEngine's `MegaEvolutionEffect`, in three steps the
## presenter calls around its message:
##   1. `darken()`: the stage and the other Pokémon go dark.
##   2. `envelop(swap)`: coloured trails orbit the Pokémon, comets and ordered rays fall on it, it
##      gets a light outline, turns white and a sphere of light covers it; `swap` (the change to
##      the Mega form) is called under the light, then a flash, a shockwave and rays outwards.
##   3. `restore()`: the light comes back and the effect frees itself.
## The same script plays Primal Reversion and Mega Rayquaza from their own scenes: other colours
## and a symbol that shines over the Pokémon when the light bursts: an icon (`symbol_texture`, the
## primal icons) or a character (`symbol`, Rayquaza's delta).

@export_group("Wrap")
@export var charge_time: float = 2.4
@export var colors: Gradient
@export var ray_count: int = 28
@export var ray_time: float = 0.55
@export var ray_length: float = 1.6
@export var ray_width: float = 3.0
@export var ray_spin: float = 0.6
@export var comet_count: int = 6
@export var trail_count: int = 4
@export var trail_width: float = 5.0
@export var tint_color: Color = Color(0.75, 0.7, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0)
@export var outline_width: float = 2.0
## Radius of the sphere of light at the end, in Pokémon sizes (1 = it just covers it).
@export var orb_cover: float = 2.3
@export var orb_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var halo_color: Color = Color(1.0, 1.0, 1.0, 1.0)

@export_group("Burst")
@export var burst_rays: int = 40
@export var flash_time: float = 0.4
@export var shockwave_time: float = 0.6
@export var reveal_time: float = 0.65
@export var burst_time: float = 0.7
@export var flash_color: Color = Color(1.0, 1.0, 1.0)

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


func setup(target: TBattleSlot, play_speed: float) -> void:
	_setup_base(target, play_speed)
	if colors == null:
		colors = default_colors()
	_ghost = _make_ghost(self)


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
	_orb = Sprite2D.new()
	_orb.texture = radial_texture(PackedFloat32Array([0.0, 0.62, 0.8, 1.0]), PackedFloat32Array([1.0, 1.0, 0.6, 0.0]), 128)
	_orb.modulate = orb_color
	_orb.position = center
	_orb.scale = Vector2.ZERO
	add_child(_orb)
	_orb_halo = Sprite2D.new()
	_orb_halo.texture = radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.75, 0.0]), 128)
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
		var material: ShaderMaterial = _sync_ghost(_ghost)
		if material != null:
			material.set_shader_parameter(&"tint", tint_color)
			material.set_shader_parameter(&"tint_amount", _tint)
			material.set_shader_parameter(&"glow", outline_color)
			material.set_shader_parameter(&"amount", _outline)
			material.set_shader_parameter(&"width", outline_width)
	if _symbol_sprite != null:
		_place_symbol_sprite()
	_redraw()


func _draw_layer(layer: Node2D, front: bool) -> void:
	if box.size == Vector2.ZERO:
		return
	var size: float = maxf(box.size.x, box.size.y)
	var center: Vector2 = box.get_center()
	if _trail_alpha > 0.0:
		_draw_trails(layer, front, center, size)
	if not front:
		return
	if _comet_time >= 0.0:
		_draw_comets(layer, center, size)
	if _rays > 0.0:
		_draw_falling_rays(layer, center, size, _rays, colors, ray_count, ray_time, ray_length, ray_width, ray_spin, 3.2, 0.25)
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
		layer.draw_arc(center, radius, 0.0, TAU, 72, ring, 14.0 * (1.0 - _shock) + 2.0, true)
		layer.draw_arc(center, radius * 0.8, 0.0, TAU, 72, Color(1.0, 1.0, 1.0, (1.0 - _shock) * 0.8), 6.0 * (1.0 - _shock) + 1.0, true)
	if _flash > 0.0:
		layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(flash_color.r, flash_color.g, flash_color.b, _flash * 0.85))
	if _symbol > 0.0 and symbol_texture == null:
		_draw_symbol(layer, center, size)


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


func _draw_trails(layer: Node2D, front: bool, center: Vector2, size: float) -> void:
	var total: int = maxi(1, trail_count)
	var steps: int = 40
	for i: int in total:
		var k: float = float(i) / total
		var radius_x: float = size * (1.25 - 0.55 * _progress) * (1.0 - 0.1 * k)
		var radius_y: float = radius_x * (0.28 + 0.12 * k)
		var tilt: float = -0.45 + 0.3 * k
		var spin: float = _time * (3.5 + 2.5 * k) + k * TAU
		var arc: float = PI * (1.1 + 0.7 * _progress)
		for j: int in steps:
			var from: float = float(j) / steps
			var to: float = float(j + 1) / steps
			var angle_from: float = spin + arc * from
			var angle_to: float = spin + arc * to
			if (sin((angle_from + angle_to) * 0.5) > 0.0) != front:
				continue
			var point_from: Vector2 = center + Vector2(cos(angle_from) * radius_x, sin(angle_from) * radius_y).rotated(tilt)
			var point_to: Vector2 = center + Vector2(cos(angle_to) * radius_x, sin(angle_to) * radius_y).rotated(tilt)
			var color: Color = colors.sample(fposmod(k + from * 0.7 + _time * 0.2, 1.0))
			color.a = _trail_alpha * from
			var width: float = trail_width * (0.3 + 1.2 * from) * (1.0 - 0.3 * k)
			layer.draw_line(point_from, point_to, color, width, true)
			if from > 0.75:
				layer.draw_line(point_from, point_to, Color(1.0, 1.0, 1.0, _trail_alpha * (from - 0.75) * 4.0), width * 0.4, true)


func _draw_comets(layer: Node2D, center: Vector2, size: float) -> void:
	var total: int = _comet_starts.size()
	var steps: int = 24
	for i: int in total:
		var life: float = (_comet_time - 0.08 * i) / maxf(0.1, charge_time * 0.55)
		if life <= 0.0 or life >= 1.6:
			continue
		var head: float = clampf(life, 0.0, 1.0)
		var tail: float = clampf(life - 0.45, 0.0, 1.0)
		var hue: float = float(i) / maxi(1, total)
		for j: int in steps:
			var point_from: Vector2 = _comet_point(_comet_starts[i], lerpf(tail, head, float(j) / steps), center, size)
			var point_to: Vector2 = _comet_point(_comet_starts[i], lerpf(tail, head, float(j + 1) / steps), center, size)
			var f: float = float(j + 1) / steps
			var color: Color = colors.sample(fposmod(hue + f * 0.3, 1.0))
			color.a = f * (1.0 - clampf(life - 1.0, 0.0, 0.6) / 0.6)
			layer.draw_line(point_from, point_to, color, 2.0 + 9.0 * f, true)
			if f > 0.7:
				layer.draw_line(point_from, point_to, Color(1.0, 1.0, 1.0, color.a), 2.0 + 3.0 * f, true)


func _comet_point(start: Vector2, u: float, center: Vector2, size: float) -> Vector2:
	var eased: float = 1.0 - pow(1.0 - u, 2.0)
	var angle: float = (start - center).angle() + 2.0 * eased
	var distance: float = lerpf((start - center).length(), size * 1.1, eased)
	return center + Vector2(cos(angle) * distance, sin(angle) * distance * 0.55)
