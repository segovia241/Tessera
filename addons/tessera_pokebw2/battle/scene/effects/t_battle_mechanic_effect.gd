class_name TBattleMechanicEffect
extends Node2D
## Base of the mechanic transitions ported from NoomEngine (`TBattleMegaEffect`,
## `TBattleDynamaxEffect`). The node is added to the slot's layout as its last child and draws in
## front of every Pokémon; `setup` adds sibling layers behind the slots (the stage fade) and right
## behind the Pokémon. Everything is drawn in the layout's coordinates, so the battle camera moves
## it with the stage. `speed` scales every duration, as in `TBattleEffects`. The effect's own
## lights are smooth gradients (linear filter); the copies of pixel art it shows stay sharp.

signal finished

const OUTLINE_SHADER: Shader = preload("res://addons/tessera_pokebw2/battle/scene/effects/outline.gdshader")
const SILHOUETTE_SHADER: Shader = preload("res://addons/tessera_pokebw2/battle/scene/effects/silhouette.gdshader")
const SFX_BUS: StringName = &"SFX"

@export_group("Darken")
@export var dim_color: Color = Color(0.03, 0.05, 0.14)
@export_range(0.0, 1.0) var dim_amount: float = 0.75
@export var others_modulate: Color = Color(0.3, 0.33, 0.46)
@export var dim_time: float = 0.35
@export var undim_time: float = 0.5

var slot: TBattleSlot = null
var speed: float = 1.0
## The Pokémon's box in the layout's coordinates.
var box: Rect2 = Rect2()

var _space: Node2D = null
var _time: float = 0.0
var _dim: float = 0.0
var _fade_layer: Node2D = null
var _back: Node2D = null
var _layers: Array[Node2D] = []
var _dimmed: Array[TBattleSlot] = []
var _sfx: AudioStreamPlayer = null


func _exit_tree() -> void:
	for layer: Node2D in _layers:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
	_layers.clear()
	for other: TBattleSlot in _dimmed:
		if is_instance_valid(other):
			other.modulate = Color.WHITE
	_dimmed.clear()
	if slot != null and is_instance_valid(slot):
		set_silhouette(0.0, Color.WHITE)


func _draw() -> void:
	_draw_layer(self, true)


func _draw_layer(_layer: Node2D, _front: bool) -> void:
	pass


func _setup_base(target: TBattleSlot, play_speed: float) -> void:
	slot = target
	speed = play_speed if play_speed > 0.0 else 1.0
	_space = get_parent() as Node2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_fade_layer = _sibling(&"EffectFade", _first_slot_index())
	_fade_layer.draw.connect(_draw_fade)
	_back = _sibling(&"EffectBack", slot.get_index())
	_back.draw.connect(_draw_layer.bind(_back, false))
	_sfx = _player(0.0)
	box = slot_box()


func _sibling(layer_name: StringName, index: int) -> Node2D:
	var layer: Node2D = Node2D.new()
	layer.name = layer_name
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_space.add_child(layer)
	_space.move_child(layer, index)
	_layers.append(layer)
	return layer


func _first_slot_index() -> int:
	for child: Node in _space.get_children():
		if child is TBattleSlot:
			return child.get_index()
	return 0


func _player(volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(SFX_BUS) >= 0:
		player.bus = SFX_BUS
	player.volume_db = volume_db
	add_child(player)
	return player


func _play_sound(stream: AudioStream) -> void:
	if stream == null or _sfx == null:
		return
	_sfx.stream = stream
	_sfx.play()


func _tween() -> Tween:
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	return tween


func _hold(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var tween: Tween = _tween()
	tween.tween_interval(seconds)
	await tween.finished


func _redraw() -> void:
	queue_redraw()
	if _back != null:
		_back.queue_redraw()
	if _fade_layer != null:
		_fade_layer.queue_redraw()


func slot_box() -> Rect2:
	var shown: Rect2 = slot.visible_rect()
	if shown.size.x <= 0.0 or shown.size.y <= 0.0:
		return Rect2(slot.position - Vector2(40.0, 80.0), Vector2(80.0, 80.0))
	return _space.get_global_transform().affine_inverse() * shown


func set_silhouette(amount: float, color: Color) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		return
	var material: ShaderMaterial = sprite.material as ShaderMaterial
	if amount <= 0.0:
		if material != null and material.shader == SILHOUETTE_SHADER:
			sprite.material = null
		return
	if material == null or material.shader != SILHOUETTE_SHADER:
		material = ShaderMaterial.new()
		material.shader = SILHOUETTE_SHADER
		sprite.material = material
	material.set_shader_parameter(&"flat_color", color)
	material.set_shader_parameter(&"amount", amount)


func _silhouette_step(color: Color) -> Callable:
	return func(amount: float) -> void: set_silhouette(amount, color)


func darken() -> void:
	_dimmed.clear()
	for child: Node in _space.get_children():
		var other: TBattleSlot = child as TBattleSlot
		if other != null and other != slot:
			_dimmed.append(other)
	var duration: float = maxf(0.01, dim_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_dim", dim_amount, duration)
	for other: TBattleSlot in _dimmed:
		tween.tween_property(other, "modulate", others_modulate, duration)
	await tween.finished


func _undim(tween: Tween) -> void:
	var duration: float = maxf(0.01, undim_time)
	tween.tween_property(self, "_dim", 0.0, duration)
	for other: TBattleSlot in _dimmed:
		if is_instance_valid(other):
			tween.tween_property(other, "modulate", Color.WHITE, duration)


func _draw_fade() -> void:
	if _dim <= 0.0:
		return
	var center: Vector2 = box.get_center()
	_fade_layer.draw_rect(Rect2(center - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(dim_color.r, dim_color.g, dim_color.b, _dim))


func _make_ghost(parent: Node2D) -> Sprite2D:
	var ghost: Sprite2D = Sprite2D.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = OUTLINE_SHADER
	ghost.material = material
	ghost.visible = false
	parent.add_child(ghost)
	return ghost


func _sync_ghost(ghost: Sprite2D) -> ShaderMaterial:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or sprite.texture == null or not sprite.visible:
		ghost.texture = null
		return null
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.frame = sprite.frame
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.region_enabled = sprite.region_enabled
	ghost.region_rect = sprite.region_rect
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_transform = sprite.global_transform
	var texture_size: Vector2 = sprite.texture.get_size()
	var cell: Rect2 = Rect2()
	if sprite.region_enabled:
		cell = sprite.region_rect
	else:
		var columns: int = maxi(1, sprite.hframes)
		var frame_size: Vector2 = texture_size / Vector2(columns, maxi(1, sprite.vframes))
		cell = Rect2(Vector2(sprite.frame % columns, sprite.frame / columns) * frame_size, frame_size)
	var material: ShaderMaterial = ghost.material as ShaderMaterial
	material.set_shader_parameter(&"frame_uv", Vector4(cell.position.x / texture_size.x, cell.position.y / texture_size.y, cell.end.x / texture_size.x, cell.end.y / texture_size.y))
	var quad_position: Vector2 = sprite.offset - (cell.size * 0.5 if sprite.centered else Vector2.ZERO)
	material.set_shader_parameter(&"quad_center", quad_position + cell.size * 0.5)
	material.set_shader_parameter(&"flip_x", -1.0 if sprite.flip_h else 1.0)
	return material


func _draw_ray(layer: Node2D, tail: Vector2, head: Vector2, color: Color, width: float) -> void:
	var steps: int = 8
	for j: int in steps:
		var from: float = float(j) / steps
		var to: float = float(j + 1) / steps
		layer.draw_line(tail.lerp(head, from), tail.lerp(head, to), Color(color.r, color.g, color.b, color.a * to), width * (0.3 + 0.9 * to), true)
	layer.draw_line(tail.lerp(head, 0.7), head, Color(1.0, 1.0, 1.0, color.a * 0.9), width * 0.45, true)


func _draw_falling_rays(layer: Node2D, target: Vector2, size: float, amount: float, colors: Gradient, count: int, fall_time: float, length: float, width: float, spin: float, far_factor: float, near_factor: float) -> void:
	var total: int = maxi(4, count)
	for wave: int in 2:
		for i: int in total:
			var k: float = float(i) / total
			var phase: float = fposmod(_time / maxf(0.05, fall_time) + k * 0.5 + wave * 0.5, 1.0)
			var direction: Vector2 = Vector2.from_angle(TAU * (k + wave * 0.5 / total) + _time * spin)
			direction.y *= 0.75
			var far: float = size * far_factor
			var head: float = lerpf(far, size * near_factor, phase * phase)
			var tail: float = minf(far * 1.1, head + size * length * (1.0 - 0.4 * phase))
			var color: Color = colors.sample(k)
			color.a = amount * sin(phase * PI)
			_draw_ray(layer, target + direction * tail, target + direction * head, color, width)


static func radial_texture(offsets: PackedFloat32Array, alphas: PackedFloat32Array, pixels: int) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = offsets
	var colors: PackedColorArray = PackedColorArray()
	for alpha: float in alphas:
		colors.append(Color(1.0, 1.0, 1.0, alpha))
	gradient.colors = colors
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = pixels
	texture.height = pixels
	return texture


static func additive() -> CanvasItemMaterial:
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material
