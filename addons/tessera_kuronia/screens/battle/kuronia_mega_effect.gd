class_name TKuroniaMegaEffect
extends TBattleMegaEffect
## Kuronia's Mega Evolution, after the one of Pokémon Legends: Z-A. `envelop` plays, in order:
##   1. a glint on the Pokémon;
##   2. bands of coloured light that orbit it closer and closer until they close into a sphere of
##      moving light that hides it;
##   3. the sphere turns to stone (`stone_texture`);
##   4. the stone cracks all over at once and light comes out of the cracks, more and more, with
##      beams of light behind it;
##   5. `swap` (the change to the Mega form) is called and the stone breaks into its pieces, with
##      a flash, and the Pokémon comes out of the light; then a symbol (`symbol_texture`) fades
##      in over it and rises as it fades out.
## The same script plays Kuronia's Primal Reversions and Mega Rayquaza from their own scenes, with
## other colours and symbols.
## `darken` and `restore` are the base effect's. The parts of the base effect it does not show
## (rings, sweeps, pillars, the halo) keep their properties, unused, except `colors` (the light,
## from the first bands to the closed sphere), `trail_count`, `trail_width` and `trail_spin` (the
## bands) and the Burst group.

const STONE_SHADER: Shader = preload("res://addons/tessera_kuronia/screens/battle/kuronia_mega_stone.gdshader")

@export_group("HP boxes")
## The HP boxes fade out while the effect plays and come back when the symbol has gone.
@export var hide_hp_boxes: bool = true
## The message window fades out and comes back with them.
@export var hide_message_box: bool = true
@export var hp_boxes_time: float = 0.2

@export_group("Glint")
## Length of the longest needle of the first glint, in sphere radii, and how many there are.
@export var glint_size: float = 0.6
@export var glint_needles: int = 14

@export_group("Sphere")
## Radius of the sphere, in times the side of a square as large as the Pokémon's box. The Pokémon fades into the
## sphere as it closes, its shadow too, so the sphere may be smaller than it.
@export var sphere_cover: float = 0.45
## The sphere stands on the ground, at the Pokémon's feet: how much of its radius goes under it.
@export var sphere_sink: float = 0.08
## How coloured the bands that wrap the Pokémon and cross the sphere are (0: white).
@export_range(0.0, 1.0) var wrap_saturation: float = 0.6
## The colours of the glint and of the bands, run through again and again. Empty: every colour.
@export var band_colors: Gradient
## The sphere of light, from top to bottom: as it closes and before it turns to stone.
@export var sphere_top_start: Color = Color(0.78, 0.3, 0.82)
@export var sphere_bottom_start: Color = Color(0.72, 0.9, 1.0)
@export var sphere_top_end: Color = Color(0.5, 0.88, 1.0)
@export var sphere_bottom_end: Color = Color(0.45, 0.95, 0.68)
## Bands of light that cross the closed sphere, and their width in sphere radii.
@export var band_count: int = 12
@export var band_width: float = 0.3
@export var band_tilt: float = -0.5
@export var band_spin: float = 5.0

@export_group("Symbol")
## How far above the Pokémon's middle the symbol shows, in Pokémon heights.
@export var symbol_lift: float = 0.2
## How much higher it has risen by the time it has faded, in Pokémon heights.
@export var symbol_rise: float = 0.3
## Seconds after the stone breaks before the symbol fades in (`symbol_time` counts from then).
@export var symbol_delay: float = 0.3

@export_group("Stone")
## The stone's picture, cracks included (its lightest pixels: `kuronia_mega_stone.gdshader`).
## It is shown at a whole number of the Pokémon's own pixels, and the sphere takes its size.
## Empty: the stone and its cracks are drawn.
@export var stone_texture: Texture2D
## The picture's colour is multiplied by this one; `stone_color` is then the stone's colour as
## seen, for the sphere that turns into it and for its pieces.
@export var stone_tint: Color = Color.WHITE
@export var stone_color: Color = Color(0.86, 0.75, 0.75)
@export var stone_shade: Color = Color(0.5, 0.4, 0.44)
@export var crack_color: Color = Color(1.0, 0.55, 0.15)
@export var crack_core: Color = Color(1.0, 0.95, 0.6)
## Cracks that leave the first point; each one forks once and reaches the edge.
@export var crack_branches: int = 7
@export var beam_count: int = 12
@export var beam_color: Color = Color(1.0, 0.7, 0.25)
@export var shatter_time: float = 0.7

var _glint: float = 0.0
var _wrap: float = 0.0
var _ball: float = 0.0
var _stone: float = 0.0
var _crack: float = 0.0
var _beams: float = 0.0
var _shatter: float = -1.0
var _center: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _heart: Vector2 = Vector2.ZERO
var _solid: Node2D = null
var _stone_sprite: Sprite2D = null
var _stone_light: Sprite2D = null
var _stone_scale: float = 1.0
var _glow: Node2D = null
var _crack_lines: Array[PackedVector2Array] = []
var _cells: Array[PackedVector2Array] = []


func setup(target: TBattleSlot, play_speed: float) -> void:
	super.setup(target, play_speed)
	_solid = Node2D.new()
	_solid.name = "Solid"
	_solid.draw.connect(_draw_solid)
	add_child(_solid)
	if stone_texture != null:
		_stone_sprite = _make_stone(false)
	_glow = Node2D.new()
	_glow.name = "Glow"
	_glow.material = additive()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	if stone_texture != null:
		_stone_light = _make_stone(true)
	_build_cracks()


func _make_stone(light: bool) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = STONE_SHADER
	shader_material.set_shader_parameter(&"only_cracks", light)
	shader_material.set_shader_parameter(&"crack_color", crack_color)
	shader_material.set_shader_parameter(&"core_color", crack_core)
	sprite.texture = stone_texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shader_material.set_shader_parameter(&"tint", stone_tint)
	sprite.material = shader_material
	sprite.visible = false
	add_child(sprite)
	return sprite


func _exit_tree() -> void:
	if slot != null and is_instance_valid(slot):
		if slot.sprite != null:
			slot.sprite.self_modulate.a = 1.0
		if slot.shadow != null:
			slot.shadow.self_modulate.a = 1.0
	super._exit_tree()
	_show_boxes(1.0, 0.0)


func darken() -> void:
	_show_boxes(0.0, hp_boxes_time)
	await super.darken()


## The HP box of every slot of `space` (the battle's layout) and the message window of its scene.
static func hud_parts(space: Node, hp_boxes: bool, message_box: bool) -> Array[CanvasItem]:
	var parts: Array[CanvasItem] = []
	if hp_boxes:
		for child: Node in space.get_children():
			var other: TBattleSlot = child as TBattleSlot
			if other != null and other.hp_box != null and is_instance_valid(other.hp_box):
				parts.append(other.hp_box)
	if message_box:
		var above: Node = space
		while above != null and not (above is TBattleScene):
			above = above.get_parent()
		var scene: TBattleScene = above as TBattleScene
		if scene != null and scene.presenter != null and scene.presenter.message_box != null:
			parts.append(scene.presenter.message_box)
	return parts


## Every slot's HP box and the message window to `alpha`, in `seconds`.
func _show_boxes(alpha: float, seconds: float) -> void:
	if _space == null or not is_instance_valid(_space):
		return
	var boxes: Array[CanvasItem] = hud_parts(_space, hide_hp_boxes, hide_message_box)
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


func envelop(swap: Callable) -> void:
	box = slot_box()
	_center = box.get_center()
	_radius = sqrt(maxf(1.0, box.size.x * box.size.y)) * sphere_cover
	if _stone_sprite != null:
		var pixel: float = 1.0
		if slot.sprite != null:
			pixel = maxf(0.01, absf((_space.get_global_transform().affine_inverse() * slot.sprite.get_global_transform()).get_scale().x))
		_stone_scale = maxf(1.0, roundf(_radius * 2.0 / (stone_texture.get_width() * pixel))) * pixel
		_radius = stone_texture.get_width() * 0.5 * _stone_scale
	_heart = _center
	_center = Vector2(_center.x, box.end.y - _radius * (1.0 - sphere_sink))
	_play_sound(sound_charge)
	var charge: float = maxf(0.1, charge_time)
	var white: Callable = _silhouette_step(Color.WHITE)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_progress", 1.0, charge * 0.8)
	tween.tween_property(self, "_glint", 1.0, charge * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_glint", 0.0, charge * 0.18).set_delay(charge * 0.2)
	tween.tween_property(self, "_wrap", 1.0, charge * 0.45).set_delay(charge * 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "_ball", 1.0, charge * 0.22).set_delay(charge * 0.36)
	tween.tween_method(white, 0.0, 1.0, charge * 0.15).set_delay(charge * 0.4)
	tween.tween_property(self, "_stone", 1.0, charge * 0.12).set_delay(charge * 0.7)
	tween.tween_property(self, "_crack", 1.0, charge * 0.16).from(0.2).set_delay(charge * 0.84)
	tween.tween_property(self, "_beams", 1.0, charge * 0.16).set_delay(charge * 0.84)
	await tween.finished
	if swap.is_valid():
		swap.call()
	set_silhouette(1.0, Color.WHITE)
	box = slot_box()
	_play_sound(sound_burst)
	_shatter = 0.0
	_burst = 0.0
	_flash = 1.0
	_shock = 0.0
	var burst: Tween = _tween()
	burst.set_parallel(true)
	burst.tween_property(self, "_shatter", 1.0, maxf(0.05, shatter_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_beams", 0.0, maxf(0.05, shatter_time))
	burst.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	burst.tween_property(self, "_shock", 1.0, maxf(0.05, shockwave_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_property(self, "_burst", 1.0, maxf(0.05, burst_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_method(white, 1.0, 0.0, maxf(0.05, reveal_time))
	if has_symbol():
		_make_symbol_sprite()
		var shown: float = maxf(0.2, symbol_time)
		var wait: float = maxf(0.0, symbol_delay)
		burst.tween_property(self, "_symbol", 1.0, shown * 0.15).set_delay(wait)
		burst.tween_property(self, "_symbol_grow", 1.0, shown * 0.6).set_delay(wait + shown * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		burst.tween_property(self, "_symbol", 0.0, shown * 0.45).set_delay(wait + shown * 0.55)
	await burst.finished
	_symbol = 0.0
	if _symbol_sprite != null:
		_symbol_sprite.queue_free()
		_symbol_halo.queue_free()
		_symbol_sprite = null
		_symbol_halo = null
	_show_boxes(1.0, hp_boxes_time)
	set_silhouette(0.0, Color.WHITE)
	_shatter = -1.0
	_ball = 0.0
	_stone = 0.0
	_crack = 0.0
	_wrap = 0.0
	_shock = -1.0
	_burst = -1.0


func rays_active() -> bool:
	return _beams > 0.0 or (_burst >= 0.0 and _burst < 1.0)


func _process(delta: float) -> void:
	super._process(delta)
	if _solid != null:
		_solid.queue_redraw()
		_glow.queue_redraw()
	var seen: float = 1.0 - _ball if _shatter < 0.0 else 1.0
	if slot.sprite != null:
		slot.sprite.self_modulate.a = seen
	if slot.shadow != null:
		slot.shadow.self_modulate.a = seen
	if _stone_sprite != null:
		_place_stone(_stone_sprite, 1.0)
		_place_stone(_stone_light, 0.7 + 0.3 * sin(_time * 9.0))


## The symbol over the Pokémon's head, at a whole number of the Pokémon's own pixels. It fades in
## where it is, then rises as it fades out.
func _place_symbol_sprite() -> void:
	var pixel: float = _stone_scale / maxf(1.0, roundf(_stone_scale))
	var height: float = maxf(box.size.x, box.size.y) * symbol_size
	var factor: float = maxf(1.0, roundf(height / maxf(1.0, _symbol_sprite.texture.get_height()) / pixel)) * pixel
	var spot: Vector2 = box.get_center() - Vector2(0.0, box.size.y * (symbol_lift + symbol_rise * _symbol_grow))
	_symbol_sprite.position = spot
	_symbol_sprite.scale = Vector2(factor, factor)
	_symbol_sprite.modulate.a = _symbol
	_symbol_halo.position = spot
	_symbol_halo.scale = Vector2.ONE * height * 2.2 / 128.0
	_symbol_halo.modulate.a = _symbol * 0.8


func _place_stone(sprite: Sprite2D, light: float) -> void:
	sprite.visible = _stone > 0.0 and _shatter < 0.25
	if not sprite.visible:
		return
	var broken: float = maxf(0.0, _shatter)
	sprite.position = _center
	sprite.scale = Vector2.ONE * _stone_scale * (1.0 + 0.5 * broken)
	var shader_material: ShaderMaterial = sprite.material as ShaderMaterial
	shader_material.set_shader_parameter(&"opacity", clampf(_stone * (1.0 - broken * 4.0) * light, 0.0, 1.0))
	shader_material.set_shader_parameter(&"cracked", 1.0 if _crack > 0.0 else 0.0)
	shader_material.set_shader_parameter(&"glow", _crack)


func _draw_layer(layer: Node2D, front: bool) -> void:
	if _radius <= 0.0:
		return
	if _wrap > 0.0 and _ball < 1.0 and _shatter < 0.0:
		_draw_wrap(layer, front)
	if not front:
		if _beams > 0.0:
			_draw_beams(layer)
		return
	if _glint > 0.0:
		_draw_glint(layer)


## A colour of the glint and the bands at `turn` (any number; it goes round every 1), as strong
## as `strength` (0: white).
func _band_color(turn: float, strength: float) -> Color:
	if band_colors == null:
		return Color.from_hsv(fposmod(turn, 1.0), strength, 1.0)
	return Color.WHITE.lerp(band_colors.sample(fposmod(turn, 1.0)), clampf(strength * 1.5, 0.0, 1.0))


## The first glint: needles of light of every colour and of uneven lengths that flicker around a
## small bright point.
func _draw_glint(layer: Node2D) -> void:
	var light: float = minf(1.0, _glint * 1.4)
	var halo: Color = _band_color(_time * 0.5, 0.5)
	halo.a = 0.22 * light
	layer.draw_circle(_heart, _radius * 0.2 * _glint, halo, true, -1.0, true)
	var total: int = maxi(4, glint_needles)
	for i: int in total:
		var chance: float = fposmod(i * 0.618, 1.0)
		var direction: Vector2 = Vector2.from_angle(TAU * i / total + chance * 0.5 + _time * 0.8)
		var reach: float = _radius * glint_size * (0.3 + 0.7 * chance * chance) * _glint * (0.7 + 0.3 * sin(_time * 17.0 + i * 2.4))
		var color: Color = _band_color(chance + _time * 0.5, 0.65)
		color.a = light
		_draw_ray(layer, _heart + direction * _radius * 0.02, _heart + direction * reach, color, _radius * 0.03)
	layer.draw_circle(_heart, _radius * 0.06 * _glint, Color(1.0, 1.0, 1.0, 0.9 * light), true, -1.0, true)


## The bands of light around the Pokémon: wide and flat at first, they close in, turn rounder
## and longer, and end on the sphere.
func _draw_wrap(layer: Node2D, front: bool) -> void:
	var light: float = minf(1.0, _wrap * 4.0) * (1.0 - _ball)
	var total: int = maxi(1, trail_count)
	var steps: int = 30
	for i: int in total:
		var k: float = float(i) / total
		var radius_x: float = _radius * lerpf(2.2, 1.02, _wrap) * (1.0 - 0.1 * k)
		var radius_y: float = radius_x * lerpf(0.18, 0.2 + 0.75 * k, _wrap)
		var tilt: float = -0.6 + 1.2 * k
		var turn: float = (_time * trail_spin * (1.0 + 0.4 * k) + k * TAU) * (1.0 if i % 2 == 0 else -1.0)
		var arc: float = PI * lerpf(0.5, 1.9, _wrap)
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in steps + 1:
			var f: float = float(j) / steps
			var angle: float = turn + arc * f
			var shape: float = pow(sin(PI * f), 0.75)
			var color: Color = _band_color(k * 0.9 + f * 0.6 + _time * 0.25, wrap_saturation)
			color.a = light * shape if (sin(angle) > 0.0) == front else 0.0
			points.append(_center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y).rotated(tilt))
			widths.append(trail_width * (1.0 + 1.5 * _wrap) * shape)
			tints.append(color)
		_draw_glow_ribbon(layer, points, widths, tints, 0.15)


func _draw_beams(layer: Node2D) -> void:
	var total: int = maxi(1, beam_count)
	for i: int in total:
		var k: float = float(i) / total
		var direction: Vector2 = Vector2.from_angle(TAU * k + 0.2)
		var pulse: float = 0.7 + 0.3 * sin(_time * 6.0 + k * 20.0)
		var color: Color = Color(beam_color.r, beam_color.g, beam_color.b, _beams * 0.9)
		_draw_ray(layer, _center + direction * _radius * 0.7, _center + direction * _radius * (1.2 + 2.6 * _beams * pulse), color, _radius * 0.16)


func _draw_solid() -> void:
	if _ball <= 0.0 or _radius <= 0.0:
		return
	var turned: float = clampf((_progress - 0.45) / 0.4, 0.0, 1.0)
	var top: Color = sphere_top_start.lerp(sphere_top_end, turned).lerp(stone_color.lightened(0.1), _stone)
	var bottom: Color = sphere_bottom_start.lerp(sphere_bottom_end, turned).lerp(stone_color.darkened(0.12), _stone)
	if _shatter >= 0.0:
		_draw_shards(top.lerp(bottom, 0.5))
		return
	if _stone_sprite != null and _stone >= 1.0:
		return
	var radius: float = _radius * (0.55 + 0.45 * _ball)
	var points: PackedVector2Array = PackedVector2Array()
	var tints: PackedColorArray = PackedColorArray()
	for i: int in 48:
		var angle: float = TAU * i / 48.0
		var tint: Color = top.lerp(bottom, 0.5 + 0.5 * sin(angle))
		tint.a = _ball
		points.append(_center + Vector2.from_angle(angle) * radius)
		tints.append(tint)
	_solid.draw_polygon(points, tints)
	if _stone > 0.0 and _stone_sprite == null:
		_solid.draw_arc(_center, radius * 0.93, 0.0, TAU, 64, Color(stone_shade.r, stone_shade.g, stone_shade.b, 0.3 * _stone), radius * 0.14, true)
	if _stone < 1.0:
		_draw_bands(_solid, radius, (1.0 - _stone) * _ball)
	if _crack > 0.0 and _stone_sprite == null:
		_draw_cracks(_solid, radius, Color(stone_shade.r, stone_shade.g, stone_shade.b, 1.0), maxf(2.0, radius * 0.04))
		_draw_cracks(_solid, radius, crack_color, maxf(1.0, radius * 0.018))


## Bands of light on the sphere: the near half of circles around a tilted axis, with patches of
## light that run along them.
func _draw_bands(layer: Node2D, radius: float, alpha: float) -> void:
	var total: int = maxi(1, band_count)
	var steps: int = 24
	var up: Vector2 = Vector2.UP.rotated(band_tilt)
	for i: int in total:
		var k: float = (float(i) + 0.5) / total
		var latitude: float = lerpf(-1.2, 1.2, k)
		var across: float = radius * cos(latitude)
		var middle: Vector2 = _center + up * radius * sin(latitude) * 0.95
		var spin: float = _time * (band_spin + 2.0 * sin(k * 9.0)) + k * 11.0
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		for j: int in steps + 1:
			var f: float = float(j) / steps
			var angle: float = PI * f
			var shape: float = sin(PI * f)
			var streak: float = 0.5 + 0.5 * sin(angle * 3.0 - spin)
			points.append(middle + Vector2(cos(angle) * across, sin(angle) * across * 0.32).rotated(band_tilt))
			widths.append(radius * band_width * shape * (0.3 + 0.7 * streak))
			var tint: Color = _band_color(k * 1.7 + f * 0.3 + _time * 0.15, wrap_saturation * 0.35 * (1.0 - streak))
			tint.a = alpha * shape * (0.2 + 0.8 * streak)
			tints.append(tint)
		_draw_ribbon(layer, points, widths, tints)


func _draw_cracks(layer: Node2D, radius: float, color: Color, width: float) -> void:
	for line: PackedVector2Array in _crack_lines:
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in line:
			points.append(_center + point * radius)
		layer.draw_polyline(points, color, width, true)


## The stone's pieces after it breaks: they fly apart, turn, fall and fade.
func _draw_shards(base: Color) -> void:
	for i: int in _cells.size():
		var cell: PackedVector2Array = _cells[i]
		var middle: Vector2 = Vector2.ZERO
		for point: Vector2 in cell:
			middle += point
		middle /= cell.size()
		var chance: float = fposmod(i * 0.37, 1.0)
		var away: Vector2 = middle.normalized() * _radius * 2.4 * _shatter * (0.6 + 0.4 * chance) + Vector2(0.0, _radius * 0.8 * _shatter * _shatter)
		var turn: float = (fposmod(i * 0.61, 1.0) - 0.5) * 3.0 * _shatter
		var points: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in cell:
			points.append(_center + middle * _radius + (point - middle).rotated(turn) * _radius * (1.0 - 0.3 * _shatter) + away)
		var color: Color = base.darkened(0.14 * chance)
		color.a = 1.0 - _shatter * _shatter
		_solid.draw_colored_polygon(points, color)


func _draw_glow() -> void:
	if _radius <= 0.0:
		return
	if _ball > 0.0 and _stone < 1.0 and _shatter < 0.0:
		var lit: float = _ball * (1.0 - _stone)
		var radius: float = _radius * (0.55 + 0.45 * _ball)
		var around: Color = sphere_top_start.lerp(sphere_top_end, clampf((_progress - 0.45) / 0.4, 0.0, 1.0))
		_glow.draw_circle(_center, radius * 1.1, Color(around.r, around.g, around.b, 0.22 * lit), true, -1.0, true)
		_glow.draw_arc(_center, radius, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.3 * lit), radius * 0.07, true)
		_draw_bands(_glow, radius, 0.45 * lit)
	if _stone > 0.0 and _shatter < 0.0:
		var sheen: float = 0.5 * _stone * (1.0 - _crack)
		_draw_sparkle(_glow, _center + Vector2(0.38, 0.05) * _radius, _radius * 0.3 * (0.7 + 0.3 * sin(_time * 5.0)), Color(1.0, 0.95, 0.8, sheen))
		_draw_sparkle(_glow, _center + Vector2(-0.3, -0.42) * _radius, _radius * 0.2 * (0.7 + 0.3 * sin(_time * 4.0 + 2.0)), Color(1.0, 0.85, 0.95, sheen))
	if _crack > 0.0 and _shatter < 0.0:
		if _stone_sprite == null:
			_draw_cracks(_glow, _radius, Color(crack_color.r, crack_color.g, crack_color.b, 0.12 + 0.3 * _crack), _radius * (0.05 + 0.1 * _crack))
			_draw_cracks(_glow, _radius, Color(crack_core.r, crack_core.g, crack_core.b, 0.5 + 0.5 * _crack), maxf(1.0, _radius * 0.012))
		for i: int in 18:
			var chance: float = fposmod(i * 0.618, 1.0)
			var rise: float = fposmod(_time * (0.3 + 0.4 * chance) + chance, 1.0)
			var spot: Vector2 = _center + Vector2((chance * 2.0 - 1.0) * 1.25, 0.9 - rise * 1.9) * _radius
			_glow.draw_circle(spot, _radius * 0.025 * (0.5 + chance), Color(crack_core.r, crack_core.g, crack_core.b, _crack * sin(PI * rise)), true, -1.0, true)
		for i: int in (_crack_lines.size() if _stone_sprite == null else 0):
			var from: Vector2 = _crack_lines[i][0]
			var pulse: float = 0.7 + 0.3 * sin(_time * 9.0 + i * 1.7)
			var out: Vector2 = from.normalized() if from.length() > 0.2 else Vector2.from_angle(i * 2.4)
			var start: Vector2 = _center + from * _radius
			_draw_ray(_glow, start, start + out * _radius * (0.1 + 0.4 * _crack) * pulse, Color(crack_color.r, crack_color.g, crack_color.b, _crack * 0.7), _radius * 0.03)
	if _shatter >= 0.0 and _shatter < 1.0:
		_glow.draw_circle(_center, _radius * (0.5 + 0.8 * _shatter), Color(1.0, 1.0, 1.0, (1.0 - _shatter) * 0.45), true, -1.0, true)
	if _burst >= 0.0 and _burst < 1.0:
		var total: int = maxi(4, burst_rays)
		for i: int in total:
			var k: float = float(i) / total
			var direction: Vector2 = Vector2.from_angle(TAU * k)
			var head: float = _radius * (0.4 + 5.0 * _burst)
			var tail: float = maxf(_radius * 0.3, head - _radius * 2.6 * (1.0 - _burst * 0.5))
			var color: Color = colors.sample(k)
			color.a = 1.0 - _burst
			_draw_ray(_glow, _center + direction * tail, _center + direction * head, color, ray_width * 1.5)
	if _shock >= 0.0 and _shock < 1.0:
		_glow.draw_arc(_center, _radius * (0.6 + 4.0 * _shock), 0.0, TAU, 72, Color(1.0, 1.0, 1.0, (1.0 - _shock) * 0.8), 8.0 * (1.0 - _shock) + 1.0, true)
	if _flash > 0.0:
		_glow.draw_rect(Rect2(_center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(flash_color.r, flash_color.g, flash_color.b, _flash * flash_strength))


## The cracks, in a circle of radius 1: from one point near the middle to a ring of forks, from
## each fork to the edge and to the next fork. The pieces between them are `_cells`.
func _build_cracks() -> void:
	_crack_lines.clear()
	_cells.clear()
	var total: int = maxi(4, crack_branches)
	var hub: Vector2 = Vector2(_rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.05, 0.15))
	var forks: PackedVector2Array = PackedVector2Array()
	var ends: PackedVector2Array = PackedVector2Array()
	for i: int in total:
		var angle: float = TAU * (i + _rng.randf_range(-0.25, 0.25)) / total
		forks.append(hub + Vector2.from_angle(angle) * _rng.randf_range(0.38, 0.52))
		ends.append(Vector2.from_angle(angle + _rng.randf_range(-0.15, 0.15)))
	for i: int in total:
		var next: int = (i + 1) % total
		_add_crack(hub, forks[i])
		_add_crack(forks[i], ends[i])
		_add_crack(forks[i], forks[next])
		_cells.append(PackedVector2Array([hub, forks[i], forks[next]]))
		var rim: PackedVector2Array = PackedVector2Array([forks[i], ends[i]])
		var from_angle: float = ends[i].angle()
		var to_angle: float = ends[next].angle()
		if to_angle < from_angle:
			to_angle += TAU
		for j: int in range(1, 5):
			rim.append(Vector2.from_angle(lerpf(from_angle, to_angle, j / 5.0)))
		rim.append(ends[next])
		rim.append(forks[next])
		_cells.append(rim)


func _add_crack(from: Vector2, to: Vector2) -> void:
	var side: Vector2 = (to - from).orthogonal().normalized()
	_crack_lines.append(PackedVector2Array([
		from,
		from.lerp(to, 0.33) + side * _rng.randf_range(-0.04, 0.04),
		from.lerp(to, 0.66) + side * _rng.randf_range(-0.04, 0.04),
		to,
	]))
