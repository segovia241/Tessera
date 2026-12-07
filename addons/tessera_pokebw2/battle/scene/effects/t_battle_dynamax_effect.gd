class_name TBattleDynamaxEffect
extends TBattleMechanicEffect
## Dynamax and Gigantamax transition, a port of NoomEngine's `DynamaxEffect`. The presenter calls it
## around its messages:
##   1. `begin()`: the stage fades to dark red, the Pokémon turns red and goes into its Poké Ball
##      along a beam of light, red energy falls on the Ball, which grows huge and shakes.
##   2. `burst(grow)`: the Ball is thrown back and bursts; `grow` (the giant size and the Gigantamax
##      form) is called and the Pokémon comes out giant, losing a red glow, under electric clouds.
##   3. `settle()`: the light comes back; the effect stays as an aura while the Dynamax lasts (a
##      pulsing red outline and small electric clouds over the head).
##   4. `shrink(restore)`: red energy wraps it, `restore` (normal size and form) is called, it
##      shrinks, the clouds dissolve and the effect frees itself.
## The aura frees itself when the Pokémon leaves the slot or faints without an end event.
@warning_ignore_start("integer_division")

const PHASE_NONE: StringName = &""
const PHASE_DARKEN: StringName = &"darken"
const PHASE_RECALL: StringName = &"recall"
const PHASE_CHARGE: StringName = &"charge"
const PHASE_THROW: StringName = &"throw"
const PHASE_GIANT: StringName = &"giant"
const PHASE_SETTLE: StringName = &"settle"
const PHASE_AURA: StringName = &"aura"
const PHASE_SHRINK: StringName = &"shrink"
const PHASE_DONE: StringName = &"done"

@export var gigantamax: bool = false

@export_group("Recall")
@export var recall_color: Color = Color(1.0, 0.16, 0.2)
@export var recall_time: float = 0.6
@export var beam_width: float = 7.0
@export var ball_texture: Texture2D
## Frames in the Ball sheet (the first one is shown); 0 counts them as NoomEngine does: frames are
## half as wide as the sheet is tall.
@export var ball_frames: int = 0
@export var ball_scale: float = 1.0

@export_group("Charge")
@export var charge_time: float = 1.8
@export var energy_colors: Gradient
@export var ray_count: int = 26
@export var ray_time: float = 0.5
@export var ray_length: float = 1.5
@export var ray_width: float = 3.0
@export var ray_spin: float = 0.45
@export var ball_grow: float = 5.0
@export var ball_shake: float = 4.0
@export var glow_color: Color = Color(1.0, 0.14, 0.2)

## Set before `burst` when the battle already threw the Ball (`TBattleEffects.dynamax_ball`, a
## trainer's Pokémon): an effect that honours it opens the Ball at once instead of throwing its own.
var ball_thrown: bool = false

@export_group("Appear")
@export var throw_time: float = 0.45
@export var appear_time: float = 0.75
@export var flash_time: float = 0.45
@export var shockwave_time: float = 0.75
@export var red_glow_time: float = 1.1
@export_range(0.0, 1.0) var red_glow: float = 0.85
@export var hold_time: float = 0.9

@export_group("Clouds")
@export var cloud_count: int = 12
@export var cloud_count_top: int = 6
@export var cloud_size: float = 0.16
## Half axes of the ring in Pokémon widths (x) and heights (y).
@export var cloud_ring: Vector2 = Vector2(0.8, 0.12)
@export var cloud_height: float = 0.02
@export var cloud_max_width: float = 220.0
@export var cloud_dark: Color = Color(0.3, 0.17, 0.19)
@export var cloud_light: Color = Color(0.66, 0.48, 0.5)
@export var cloud_glow: Color = Color(1.0, 0.18, 0.22, 0.5)
@export var cloud_drift: float = 0.25
@export var cloud_bob: float = 3.0
@export var bolt_color: Color = Color(1.0, 0.32, 0.36)
@export var bolt_rate: float = 7.0
@export var bolt_life: float = 0.24
@export var bolt_width: float = 3.0
## Drawn clouds and bolts instead of the shapes made in code: a strip of `cloud_frames` clouds in
## greys (tinted by `cloud_light`, or `gmax_cloud_light`), a strip of `bolt_frames` bolts (tinted by
## `bolt_color`) and, over them, the bolts' untinted core. Drawn at a whole number of the Pokémon's
## pixels (`art_scale` stage units, 2 for 1:1 on the screen); a bolt hangs from a cloud and is never turned.
@export var cloud_sprites: Texture2D
@export var cloud_frames: int = 1
@export var bolt_sprites: Texture2D
@export var bolt_core: Texture2D
@export var bolt_frames: int = 1
@export_range(1, 6) var art_scale: int = 2

@export_group("Gigantamax")
@export var gmax_cloud_dark: Color = Color(0.28, 0.07, 0.2)
@export var gmax_cloud_light: Color = Color(0.78, 0.4, 0.66)
@export var gmax_cloud_glow: Color = Color(1.0, 0.2, 0.75, 0.55)
@export var gmax_bolt_color: Color = Color(1.0, 0.32, 0.92)
@export var gmax_swirl: float = 1.5
@export_range(0.0, 0.9) var gmax_spiral: float = 0.4

@export_group("Aura")
@export var aura_color: Color = Color(1.0, 0.14, 0.2)
@export var aura_width: float = 3.0
@export var aura_pulse: float = 1.2
@export_range(0.0, 1.0) var aura_clouds: float = 0.45
@export var aura_bolt_rate: float = 1.0

@export_group("Shrink")
@export var shrink_time: float = 0.9

@export_group("Sounds")
@export var sound_recall: AudioStream
@export var sound_charge: AudioStream
@export var sound_burst: AudioStream
@export var sound_thunder: AudioStream
@export var sound_shrink: AudioStream


class Puff:
	var ring: int = 0
	var angle: float = 0.0
	var radius: float = 1.0
	var size: float = 1.0
	var phase: float = 0.0
	var k: float = 0.0
	var parts: PackedVector3Array = PackedVector3Array()
	var position: Vector2 = Vector2.ZERO
	var in_front: bool = false
	var shown_size: float = 1.0
	var frame: int = 0


class Bolt:
	var points: PackedVector2Array = PackedVector2Array()
	var frame: int = 0
	var flip: bool = false
	var branch: PackedVector2Array = PackedVector2Array()
	var life: float = 0.0
	var full_life: float = 0.0
	var flicker: float = 0.0


var _phase: StringName = PHASE_NONE
var _mon: TBattleState.Mon = null
var _beam: float = 0.0
var _rays: float = 0.0
var _energy: float = 0.0
var _flash: float = 0.0
var _shock: float = -1.0
var _clouds: float = 0.0
var _cloud_scale: float = 1.0
var _bolt_rate_now: float = 0.0
var _bolt_budget: float = 0.0
var _aura: float = 0.0
var _charge: float = 0.0
var _ball_position: Vector2 = Vector2.ZERO
var _head: Vector2 = Vector2.ZERO
var _ring: Vector2 = Vector2.ZERO
var _puffs: Array[Puff] = []
var _bolts: Array[Bolt] = []
var _bolts_seen: int = 0
var _ball: Sprite2D = null
var _ball_glow: Sprite2D = null
var _ghost: Sprite2D = null
var _aura_layer: Node2D = null
var _thunder: AudioStreamPlayer = null
var _dot: Texture2D = null
var _puff_texture: Texture2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	dim_color = Color(0.24, 0.02, 0.05)
	dim_amount = 0.7
	others_modulate = Color(0.45, 0.22, 0.25)
	dim_time = 0.4
	undim_time = 0.6


func setup(target: TBattleSlot, play_speed: float, is_gigantamax: bool = false) -> void:
	_setup_base(target, play_speed)
	gigantamax = is_gigantamax
	_mon = slot.mon
	if energy_colors == null:
		energy_colors = default_colors()
	_rng.seed = 7 + slot.index + (3 if slot.near else 0)
	_dot = radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.75, 0.0]), 64)
	_puff_texture = radial_texture(PackedFloat32Array([0.0, 0.55, 0.8, 1.0]), PackedFloat32Array([1.0, 0.92, 0.45, 0.0]), 64)
	_aura_layer = _sibling(&"EffectAura", slot.get_index() + 1)
	_ghost = _make_ghost(_aura_layer)
	_make_puffs()
	_thunder = _player(-6.0)


static func default_colors() -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.2, 0.25), Color(1.0, 0.45, 0.4), Color(0.85, 0.1, 0.3)])
	return gradient


func _make_puffs() -> void:
	_puffs.clear()
	for ring: int in 2:
		var total: int = maxi(0, cloud_count if ring == 0 else cloud_count_top)
		for i: int in total:
			var puff: Puff = Puff.new()
			for j: int in _rng.randi_range(3, 4):
				puff.parts.append(Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.35, 0.2), _rng.randf_range(0.55, 1.0)))
			puff.ring = ring
			puff.angle = TAU * float(i) / maxi(1, total) + _rng.randf_range(-0.2, 0.2)
			puff.radius = _rng.randf_range(0.85, 1.12)
			puff.size = _rng.randf_range(0.75, 1.25)
			puff.phase = _rng.randf() * TAU
			puff.k = float(i) / maxi(1, total)
			puff.frame = _rng.randi_range(0, maxi(1, cloud_frames) - 1)
			_puffs.append(puff)


func _ball_frame_count() -> int:
	if ball_frames > 0 or ball_texture == null:
		return maxi(1, ball_frames)
	if ball_texture.get_width() < ball_texture.get_height():
		return 1
	return maxi(1, ball_texture.get_width() / maxi(1, ball_texture.get_height() / 2))


func begin() -> void:
	await darken_stage()
	await recall()
	await charge()


func darken_stage() -> void:
	_phase = PHASE_DARKEN
	await darken()


func recall() -> void:
	_phase = PHASE_RECALL
	box = slot_box()
	_ball_position = Vector2(box.get_center().x, box.end.y - minf(box.size.y * 0.22, 26.0))
	_ball_glow = Sprite2D.new()
	_ball_glow.texture = _dot
	_ball_glow.material = additive()
	_ball_glow.modulate = glow_color
	_ball_glow.position = _ball_position
	_ball_glow.scale = Vector2.ZERO
	add_child(_ball_glow)
	_ball = Sprite2D.new()
	_ball.texture = ball_texture
	_ball.hframes = _ball_frame_count()
	_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ball.position = _ball_position
	_ball.scale = Vector2(ball_scale, ball_scale)
	_ball.modulate.a = 0.0
	add_child(_ball)
	_play_sound(sound_recall)
	var sprite: Sprite2D = slot.sprite
	var duration: float = maxf(0.1, recall_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(_ball, "modulate:a", 1.0, duration * 0.25)
	tween.tween_property(self, "_beam", 1.0, duration * 0.3)
	tween.tween_method(_silhouette_step(recall_color), 0.0, 1.0, duration * 0.35)
	tween.tween_property(_ball_glow, "scale", Vector2.ONE * 0.8, duration * 0.6)
	tween.tween_property(self, "_beam", 0.0, duration * 0.25).set_delay(duration * 0.75)
	if sprite == null:
		await tween.finished
		return
	var full: Vector2 = sprite.scale
	var alpha: float = sprite.modulate.a
	tween.tween_property(sprite, "scale", full * 0.05, duration * 0.55).set_delay(duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "modulate:a", 0.0, duration * 0.3).set_delay(duration * 0.6)
	await tween.finished
	sprite.visible = false
	sprite.scale = full
	sprite.modulate.a = alpha
	set_silhouette(0.0, recall_color)


func charge() -> void:
	_phase = PHASE_CHARGE
	_play_sound(sound_charge)
	var duration: float = maxf(0.1, charge_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_rays", 1.0, duration * 0.25)
	tween.tween_property(self, "_charge", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_ball_glow, "scale", Vector2.ONE * ball_grow * ball_scale * 0.9, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(_ball, "modulate", Color(1.0, 0.62, 0.66), duration)
	await tween.finished


func burst(grow: Callable = Callable()) -> void:
	_phase = PHASE_THROW
	_rays = 0.0
	var rise: Vector2 = Vector2(0.0, -maxf(box.size.y, 60.0) * 1.3)
	var throw: Tween = _tween()
	throw.set_parallel(true)
	throw.tween_property(_ball, "position", _ball_position + rise, throw_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	throw.tween_property(_ball, "scale", _ball.scale * 0.45, throw_time)
	throw.tween_property(_ball, "rotation", -TAU * 1.5, throw_time)
	throw.tween_property(_ball_glow, "position", _ball_position + rise, throw_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	throw.tween_property(_ball_glow, "scale", _ball_glow.scale * 0.5, throw_time)
	await throw.finished
	_phase = PHASE_GIANT
	if grow.is_valid():
		grow.call()
	var sprite: Sprite2D = slot.sprite
	var target: Vector2 = slot.full_scale()
	if sprite != null:
		sprite.visible = true
		sprite.modulate = slot.body_tint
		sprite.scale = target
	box = slot_box()
	_update_head()
	_play_sound(sound_burst)
	_ball.visible = false
	_flash = 1.0
	_shock = 0.0
	set_silhouette(1.0, recall_color)
	var red: Callable = _silhouette_step(recall_color)
	var duration: float = maxf(0.1, appear_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	if sprite != null:
		sprite.scale = target * 0.12
		tween.tween_property(sprite, "scale", target, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(red, 1.0, red_glow, duration * 0.5)
	tween.tween_method(red, red_glow, 0.0, maxf(0.05, red_glow_time)).set_delay(duration * 0.5)
	tween.tween_property(_ball_glow, "modulate:a", 0.0, duration * 0.5)
	tween.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	tween.tween_property(self, "_shock", 1.0, maxf(0.05, shockwave_time)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_clouds", 1.0, duration * 1.2).set_delay(duration * 0.3)
	tween.tween_property(self, "_bolt_rate_now", bolt_rate, duration).set_delay(duration * 0.5)
	tween.tween_property(self, "_aura", 1.0, duration).set_delay(duration * 0.6)
	await tween.finished
	set_silhouette(0.0, recall_color)
	_shock = -1.0
	_ghost.visible = true
	await _hold(hold_time)


## Starts as the aura, with no transition: a Pokémon that comes out already Dynamaxed (a raid).
func appear_giant() -> void:
	_phase = PHASE_AURA
	box = slot_box()
	_update_head()
	_clouds = 1.0
	_cloud_scale = aura_clouds
	_bolt_rate_now = aura_bolt_rate
	_aura = 1.0
	_ghost.visible = true


func settle() -> void:
	_phase = PHASE_SETTLE
	var duration: float = maxf(0.01, undim_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	_undim(tween)
	tween.tween_property(self, "_cloud_scale", aura_clouds, duration)
	tween.tween_property(self, "_bolt_rate_now", aura_bolt_rate, duration)
	await tween.finished
	_dimmed.clear()
	if is_instance_valid(_ball):
		_ball.queue_free()
		_ball_glow.queue_free()
	_phase = PHASE_AURA


func shrink(restore: Callable = Callable()) -> void:
	_phase = PHASE_SHRINK
	_play_sound(sound_shrink)
	var red: Callable = _silhouette_step(recall_color)
	var duration: float = maxf(0.1, shrink_time)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(self, "_energy", 1.0, duration * 0.3)
	tween.tween_method(red, 0.0, 0.9, duration * 0.35)
	tween.tween_property(self, "_clouds", 0.0, duration * 0.6)
	tween.tween_property(self, "_cloud_scale", aura_clouds * 1.8, duration * 0.6)
	tween.tween_property(self, "_bolt_rate_now", 0.0, duration * 0.2)
	tween.tween_property(self, "_aura", 0.0, duration * 0.35)
	await tween.finished
	_ghost.visible = false
	var sprite: Sprite2D = slot.sprite
	var factor: float = maxf(1.0, slot.size_factor)
	if restore.is_valid():
		restore.call()
	var back: Tween = _tween()
	back.set_parallel(true)
	if sprite != null:
		var target: Vector2 = slot.full_scale()
		sprite.scale = target * factor
		set_silhouette(0.9, recall_color)
		back.tween_property(sprite, "scale", target, duration * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		back.tween_property(sprite, "modulate", slot.body_tint, duration * 0.6)
	back.tween_property(self, "_energy", 0.0, duration * 0.6).set_delay(duration * 0.3)
	back.tween_method(red, 0.9, 0.0, duration * 0.4).set_delay(duration * 0.5)
	await back.finished
	set_silhouette(0.0, recall_color)
	_phase = PHASE_DONE
	finished.emit()
	queue_free()


func play(grow: Callable = Callable()) -> void:
	await begin()
	await burst(grow)
	await settle()


func phase() -> StringName:
	return _phase


func rays_active() -> bool:
	return _rays > 0.0 or _energy > 0.0


func clouds_visible() -> int:
	return _puffs.size() if _clouds > 0.05 and _body_alpha() > 0.0 else 0


func cloud_scale() -> float:
	return _cloud_scale


func bolts_active() -> int:
	return _bolts.size()


func bolts_seen() -> int:
	return _bolts_seen


func shown_ball_scale() -> float:
	return _ball.scale.x if is_instance_valid(_ball) and _ball.visible else 0.0


func aura_on() -> bool:
	return _ghost != null and _ghost.visible and _aura > 0.0


func _gone() -> bool:
	var sprite: Sprite2D = slot.sprite
	return slot.mon != _mon or not slot.giant or sprite == null or not sprite.visible or sprite.modulate.a < 0.02


func _process(delta: float) -> void:
	if slot == null:
		return
	if not is_instance_valid(slot):
		queue_free()
		return
	var step: float = delta * speed
	_time += step
	if _phase == PHASE_AURA and _gone():
		queue_free()
		return
	var sprite: Sprite2D = slot.sprite
	if sprite != null and sprite.visible and (_phase == PHASE_GIANT or _phase == PHASE_SETTLE or _phase == PHASE_AURA or _phase == PHASE_SHRINK):
		box = slot_box()
		_update_head()
	if _phase == PHASE_CHARGE and _ball != null:
		var grown: float = lerpf(1.0, ball_grow, _charge) * ball_scale
		_ball.scale = Vector2(grown, grown)
		var half: float = _ball.texture.get_height() * 0.5 if _ball.texture != null else 8.0
		var jitter: Vector2 = Vector2(sin(_time * 47.0), cos(_time * 39.0)) * ball_shake * _charge
		_ball.position = _ball_position + Vector2(0.0, -half * (grown - ball_scale)) + jitter
		_ball.rotation = sin(_time * 28.0) * 0.18 * _charge
		_ball_glow.position = _ball.position
	_place_puffs()
	_update_bolts(step)
	if _ghost.visible:
		var shader_material: ShaderMaterial = _sync_ghost(_ghost)
		if shader_material != null:
			var glow: Color = gmax_bolt_color.lerp(aura_color, 0.5) if gigantamax else aura_color
			var amount: float = _aura * (0.65 + 0.35 * sin(_time * TAU * aura_pulse)) * sprite.modulate.a * slot.modulate.a
			shader_material.set_shader_parameter(&"glow", glow)
			shader_material.set_shader_parameter(&"amount", amount)
			shader_material.set_shader_parameter(&"tint", glow)
			shader_material.set_shader_parameter(&"tint_amount", amount * 0.12)
			shader_material.set_shader_parameter(&"width", aura_width)
	_redraw()


func _update_head() -> void:
	var width: float = minf(box.size.x * cloud_ring.x * 2.0, cloud_max_width)
	_ring = Vector2(width * 0.5, maxf(8.0, box.size.y * cloud_ring.y))
	_head = Vector2(box.get_center().x, box.position.y + box.size.y * cloud_height)


func _body_alpha() -> float:
	var sprite: Sprite2D = slot.sprite
	if sprite != null and sprite.visible:
		return sprite.modulate.a
	return 1.0 if _phase == PHASE_GIANT or _phase == PHASE_SETTLE else 0.0


func _place_puffs() -> void:
	if _clouds <= 0.0:
		return
	for puff: Puff in _puffs:
		var angle: float = puff.angle
		var radius: float = puff.radius
		var size: float = puff.size
		if gigantamax:
			angle += _time * gmax_swirl * (1.0 if puff.ring == 0 else 1.3)
			var inward: float = fposmod(puff.k + _time * 0.18, 1.0)
			radius *= 1.0 - gmax_spiral * inward
			size *= 1.0 - 0.35 * inward
		else:
			angle += _time * cloud_drift * (1.0 if puff.ring == 0 else -1.0)
		var axes: Vector2 = _ring * _cloud_scale * (1.0 if puff.ring == 0 else 0.62)
		var lift: float = (-_ring.y * 1.6 if puff.ring == 1 else 0.0) * _cloud_scale
		lift -= (1.0 - _cloud_scale) * _ring.y * 1.5
		var bob: float = sin(_time * 1.7 + puff.phase) * cloud_bob * _cloud_scale
		puff.position = _head + Vector2(cos(angle) * axes.x * radius, sin(angle) * axes.y * radius + lift + bob)
		puff.in_front = sin(angle) > 0.0 or (puff.ring == 1 and sin(angle) > -0.3)
		puff.shown_size = size


func _update_bolts(step: float) -> void:
	var kept: Array[Bolt] = []
	for bolt: Bolt in _bolts:
		bolt.life -= step
		if bolt.life > 0.0:
			kept.append(bolt)
	_bolts = kept
	if _clouds <= 0.05 or _puffs.is_empty() or _bolt_rate_now <= 0.0:
		return
	_bolt_budget += step * _bolt_rate_now
	while _bolt_budget >= 1.0:
		_bolt_budget -= 1.0
		_spawn_bolt()


func _spawn_bolt() -> void:
	var first: int = _rng.randi_range(0, _puffs.size() - 1)
	var from: Vector2 = _puffs[first].position - _head
	var to: Vector2 = Vector2.ZERO
	if _rng.randf() < 0.6:
		to = _puffs[(first + _rng.randi_range(1, 3)) % _puffs.size()].position - _head
	else:
		to = from + Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.6, 1.2)) * _ring.x * 0.5 * _cloud_scale
	var bolt: Bolt = Bolt.new()
	bolt.points = _jagged(from, to)
	if _rng.randf() < 0.45 and bolt.points.size() > 3:
		var fork: Vector2 = bolt.points[bolt.points.size() / 2]
		bolt.branch = _jagged(fork, fork + (to - from).rotated(_rng.randf_range(-0.9, 0.9)) * 0.45)
	bolt.frame = _rng.randi_range(0, maxi(1, bolt_frames) - 1)
	bolt.flip = _rng.randf() < 0.5
	if bolt_sprites != null:
		bolt.points = PackedVector2Array([from])
		bolt.branch = PackedVector2Array()
	bolt.life = bolt_life * _rng.randf_range(0.7, 1.3)
	bolt.full_life = bolt.life
	bolt.flicker = _rng.randf() * 100.0
	_bolts.append(bolt)
	_bolts_seen += 1
	if sound_thunder != null and not _thunder.playing and (_phase == PHASE_GIANT or _phase == PHASE_SETTLE):
		_thunder.stream = sound_thunder
		_thunder.play()


func _jagged(from: Vector2, to: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([from])
	var total: int = _rng.randi_range(5, 8)
	var span: Vector2 = to - from
	var normal: Vector2 = span.orthogonal().normalized()
	for k: int in range(1, total):
		points.append(from + span * (float(k) / total) + normal * _rng.randf_range(-0.2, 0.2) * span.length())
	points.append(to)
	return points


func _draw_layer(layer: Node2D, front: bool) -> void:
	if box.size == Vector2.ZERO:
		return
	var size: float = maxf(box.size.x, box.size.y)
	var body: float = _body_alpha()
	if _clouds > 0.0 and body > 0.0:
		_draw_clouds(layer, front, body)
	if not front:
		return
	if body > 0.0:
		_draw_bolts(layer, body)
	if _beam > 0.0:
		var center: Vector2 = box.get_center()
		layer.draw_line(_ball_position, center, Color(recall_color.r, recall_color.g, recall_color.b, _beam * 0.35), beam_width * 3.0 * _beam, true)
		layer.draw_line(_ball_position, center, Color(recall_color.r, recall_color.g, recall_color.b, _beam), beam_width * _beam, true)
		layer.draw_line(_ball_position, center, Color(1.0, 1.0, 1.0, _beam), beam_width * 0.35 * _beam, true)
	var ray_amount: float = maxf(_rays, _energy)
	if ray_amount > 0.0:
		var to_ball: bool = _rays > 0.0 and is_instance_valid(_ball)
		var target: Vector2 = _ball.position if to_ball else box.get_center()
		_draw_falling_rays(layer, target, maxf(size, 60.0) * (1.0 if _rays > 0.0 else 0.7), ray_amount, energy_colors, ray_count, ray_time, ray_length, ray_width, ray_spin, 3.0, 0.2)
	if _shock >= 0.0 and _shock < 1.0:
		var origin: Vector2 = Vector2(box.get_center().x, box.end.y - box.size.y * 0.3)
		var radius: float = size * (0.3 + 2.4 * _shock)
		var ring: Color = energy_colors.sample(_shock)
		ring.a = 1.0 - _shock
		layer.draw_arc(origin, radius, 0.0, TAU, 72, ring, 16.0 * (1.0 - _shock) + 2.0, true)
		layer.draw_arc(origin, radius * 0.82, 0.0, TAU, 72, Color(1.0, 1.0, 1.0, (1.0 - _shock) * 0.7), 6.0 * (1.0 - _shock) + 1.0, true)
	if _flash > 0.0:
		layer.draw_rect(Rect2(box.get_center() - Vector2(4000.0, 4000.0), Vector2(8000.0, 8000.0)), Color(1.0, 0.86, 0.86, _flash * 0.85))


func _draw_clouds(layer: Node2D, front: bool, body: float) -> void:
	var dark: Color = gmax_cloud_dark if gigantamax else cloud_dark
	var light: Color = gmax_cloud_light if gigantamax else cloud_light
	var glow: Color = gmax_cloud_glow if gigantamax else cloud_glow
	var width: float = _ring.x * 2.0 * cloud_size * _cloud_scale
	var alpha: float = _clouds * body
	if cloud_sprites != null:
		_draw_cloud_sprites(layer, front, light, glow, alpha)
		return
	for puff: Puff in _puffs:
		if puff.in_front != front:
			continue
		var radius: float = width * puff.shown_size * (0.6 + 0.4 * _clouds)
		layer.draw_texture_rect(_dot, Rect2(puff.position + Vector2(0.0, radius * 0.35) - Vector2(radius, radius) * 1.5, Vector2(radius, radius) * 3.0), false, Color(glow.r, glow.g, glow.b, glow.a * alpha))
		for part: Vector3 in puff.parts:
			var part_center: Vector2 = puff.position + Vector2(part.x * radius, part.y * radius)
			var part_radius: float = radius * part.z
			layer.draw_texture_rect(_puff_texture, Rect2(part_center - Vector2(part_radius, part_radius), Vector2(part_radius, part_radius) * 2.0), false, Color(dark.r, dark.g, dark.b, alpha))
			var light_radius: float = part_radius * 0.6
			var light_center: Vector2 = part_center + Vector2(-part_radius * 0.15, -part_radius * 0.3)
			layer.draw_texture_rect(_puff_texture, Rect2(light_center - Vector2(light_radius, light_radius), Vector2(light_radius, light_radius) * 2.0), false, Color(light.r, light.g, light.b, alpha * 0.8))


func _draw_bolts(layer: Node2D, body: float) -> void:
	var color: Color = gmax_bolt_color if gigantamax else bolt_color
	var thickness: float = maxf(0.5, _cloud_scale)
	if bolt_sprites != null:
		_draw_bolt_sprites(layer, color, body)
		return
	for bolt: Bolt in _bolts:
		var left: float = bolt.life / maxf(0.01, bolt.full_life)
		var flick: float = 1.0 if sin(_time * 70.0 + bolt.flicker) > -0.3 else 0.35
		var alpha: float = clampf(left * 1.6, 0.0, 1.0) * flick * body * clampf(_clouds * 1.5, 0.0, 1.0)
		_draw_bolt_path(layer, bolt.points, color, alpha, bolt_width * thickness)
		_draw_bolt_path(layer, bolt.branch, color, alpha, bolt_width * 0.6 * thickness)
		var tip: Vector2 = _head + bolt.points[bolt.points.size() - 1]
		var spark: float = 7.0 * thickness * alpha
		layer.draw_line(tip - Vector2(spark, 0.0), tip + Vector2(spark, 0.0), Color(1.0, 1.0, 1.0, alpha), 2.0, true)
		layer.draw_line(tip - Vector2(0.0, spark), tip + Vector2(0.0, spark), Color(1.0, 1.0, 1.0, alpha), 2.0, true)
		layer.draw_texture_rect(_dot, Rect2(tip - Vector2(spark, spark) * 1.5, Vector2(spark, spark) * 3.0), false, Color(color.r, color.g, color.b, alpha * 0.6))


func _draw_bolt_path(layer: Node2D, path: PackedVector2Array, color: Color, alpha: float, width: float) -> void:
	if path.size() < 2:
		return
	var points: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in path:
		points.append(_head + point)
	layer.draw_polyline(points, Color(color.r, color.g, color.b, alpha * 0.3), width * 3.0, true)
	layer.draw_polyline(points, Color(color.r, color.g, color.b, alpha), width, true)
	layer.draw_polyline(points, Color(1.0, 1.0, 1.0, alpha), maxf(1.0, width * 0.4), true)


## The size of one pixel of the drawn clouds and bolts in the stage's units: `art_scale` (2, one
## pixel of the 640x360 screen, as the stage is drawn at half its size).
func _art_pixel() -> float:
	return float(maxi(1, art_scale))


func _draw_cloud_sprites(layer: Node2D, front: bool, light: Color, glow: Color, alpha: float) -> void:
	var frames: int = maxi(1, cloud_frames)
	var cell: Vector2 = Vector2(cloud_sprites.get_width() / frames, cloud_sprites.get_height())
	var size: Vector2 = cell * _art_pixel()
	for puff: Puff in _puffs:
		if puff.in_front != front:
			continue
		var corner: Vector2 = (puff.position - size * 0.5).round()
		layer.draw_texture_rect(_dot, Rect2(puff.position - size * 0.75, size * 1.5), false, Color(glow.r, glow.g, glow.b, glow.a * alpha * 0.6))
		layer.draw_texture_rect_region(cloud_sprites, Rect2(corner, size), Rect2(Vector2(cell.x * (puff.frame % frames), 0.0), cell), Color(light.r, light.g, light.b, alpha))


func _draw_bolt_sprites(layer: Node2D, color: Color, body: float) -> void:
	var frames: int = maxi(1, bolt_frames)
	var cell: Vector2 = Vector2(bolt_sprites.get_width() / frames, bolt_sprites.get_height())
	var size: Vector2 = cell * _art_pixel()
	for bolt: Bolt in _bolts:
		var left: float = bolt.life / maxf(0.01, bolt.full_life)
		var flick: float = 1.0 if sin(_time * 70.0 + bolt.flicker) > -0.3 else 0.35
		var alpha: float = clampf(left * 1.6, 0.0, 1.0) * flick * body * clampf(_clouds * 1.5, 0.0, 1.0)
		var top: Vector2 = (_head + bolt.points[0] - Vector2(size.x * 0.5, 0.0)).round()
		var region: Rect2 = Rect2(Vector2(cell.x * (bolt.frame % frames), 0.0), cell)
		var shown: Rect2 = Rect2(top + Vector2(size.x, 0.0), Vector2(-size.x, size.y)) if bolt.flip else Rect2(top, size)
		layer.draw_texture_rect(_dot, Rect2(top + size * Vector2(0.5, 0.5) - size * 0.9, size * 1.8), false, Color(color.r, color.g, color.b, alpha * 0.35))
		layer.draw_texture_rect_region(bolt_sprites, shown, region, Color(color.r, color.g, color.b, alpha))
		if bolt_core != null:
			layer.draw_texture_rect_region(bolt_core, shown, region, Color(1.0, 1.0, 1.0, alpha))
