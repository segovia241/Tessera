class_name TKuroniaDynamaxEffect
extends TBattleDynamaxEffect
## Kuronia's Dynamax, after the one of Pokémon Sword and Shield:
##   1. `begin`: the stage goes dark red and the Pokémon goes back to its Ball where it stands: it
##      turns to light, the light closes into a point and goes out (no Ball and no
##      beam show; the base effect's Ball growing on the ground is not played);
##   2. `burst`: the Ball, already huge, is thrown in an arc and opens in the air, and the Dynamax
##      energy starts to fill the screen (a wash of colour from red to pink, clouds, wide bands
##      that cross it, glowing sparks and lightning); the Pokémon comes out above the ground at its
##      usual size, in its own colours darkened (`dark_modulate`), and grows to the giant size in
##      steps (`growth_steps`), with a pause and a pulse of light behind it at each one; at its full
##      size it falls and lands as a heavy Pokémon sent out does, squashing for a moment; then it cries, the
##      energy is at its strongest and the Pokémon lights up, and the energy goes while the
##      electric clouds of the base effect start over its head.
## While it is Dynamaxed the Pokémon is shown through `body_modulate` (a foe's `foe_body_modulate`) with
## sparks rising around it (`aura_spark_count`), with no outline (`aura_width` 0, the owner's choice). The camera follows it (`focus_camera`). The HP boxes and the message window fade out
## while it plays (`hide_hp_boxes`, `hide_message_box`) and come back when the energy is out.
## `settle` and `shrink` are the base effect's.

@export_group("HP boxes")
@export var hide_hp_boxes: bool = true
@export var hide_message_box: bool = true
@export var hp_boxes_time: float = 0.2

@export_group("Camera")
## The camera goes to the Pokémon while it leaves and, for the player's, back to the default
## framing as the Ball is thrown, so the giant is seen whole when it grows and lands.
@export var focus_camera: bool = true
## A Pokémon on the far side keeps the focus until it has landed and the energy is out, so the giant
## is seen whole and the camera does not move while it grows (the default framing, where the
## camera goes back, is close and took the giant foe out of the picture behind the player's
## Pokémon). The giant is fitted to the focus (`TBattleEffects.dynamax_top_margin`).

@export_group("Leaving")
## The Pokémon's size when its light has closed into a point, just before it goes out.
@export_range(0.02, 1.0) var leave_size: float = 0.06

@export_group("Throw")
## How high the thrown Ball's arc goes over the straight line, in Pokémon heights.
@export var throw_arc: float = 0.6
@export var throw_turns: float = 2.0
## A foe's Ball comes from its trainer, who stands behind it out of the picture: it falls from above
## the foe (this many Pokémon heights over its feet) instead of being thrown from the side, as the
## player's comes from the player at the bottom left.
@export var foe_drop_height: float = 2.8
## The thrown Ball stays this far inside the stage (`stage`, the layout's size), so a far
## Pokémon's Ball is not thrown from out of the picture.
@export var throw_margin: float = 24.0
@export var stage: Vector2 = Vector2(640.0, 360.0)
## Empty: the battle's sound of a thrown Ball.
@export var sound_throw: AudioStream

@export_group("Growth")
## The Pokémon comes out at its usual size and grows to the giant one in this many equal steps.
@export var growth_steps: int = 3
## Its colours as it comes out and grows: its own, darkened towards the Dynamax colour. They turn
## to `body_modulate` as the energy goes out.
@export var dark_modulate: Color = Color(0.62, 0.16, 0.3)
@export var growth_time: float = 0.22
@export var growth_pause: float = 0.28
## How high over its place the Pokémon grows, in giant heights (less when that would take its top
## out of the stage).
@export var air_height: float = 0.2
## The light behind the Pokémon at each step.
@export var pulse_color: Color = Color(1.0, 0.45, 0.8)

@export_group("Landing")
@export var fall_time: float = 0.28
## How much the Pokémon squashes when it lands (0: nothing), and for how long.
@export_range(0.0, 0.5) var land_squash: float = 0.14
@export var land_time: float = 0.3
## The Pokémon lands as one sent out of its Ball does (`TBattleEffects._land`: the sound, the dust
## and the shake of the stage by its weight) as if it weighed this many kilos. `sound_land`, when
## given, is played instead, with none of that.
@export var landing_weight: float = 200.0
@export var sound_land: AudioStream

@export_group("Energy")
## How strong the energy is while the Pokémon grows (1 as it cries), and how long it then takes
## to go.
@export_range(0.0, 1.0) var growing_energy: float = 0.6
@export var release_time: float = 2.0
## The colours the screen is washed with, at the top and at the bottom, and how much.
@export var wash_top: Color = Color(0.8, 0.04, 0.22)
@export var wash_bottom: Color = Color(1.0, 0.25, 0.8)
@export_range(0.0, 1.0) var wash_amount: float = 0.62
@export var energy_cloud_count: int = 22
@export var energy_cloud_light: Color = Color(1.0, 0.4, 0.8)
@export var energy_cloud_dark: Color = Color(0.8, 0.05, 0.3)
@export var streak_count: int = 18
@export var streak_color: Color = Color(1.0, 0.2, 0.75)
@export var streak_width: float = 30.0
@export var mote_count: int = 150
@export var mote_color: Color = Color(1.0, 0.55, 0.95)
@export var spark_bolts: int = 4
## The Pokémon's colours while it is Dynamaxed: the player's (`body_modulate`) and a foe's, stronger
## (`foe_body_modulate`, the owner asked for more on the foe, 2026-12-06).
@export var body_modulate: Color = Color(1.0, 0.62, 0.78)
@export var foe_body_modulate: Color = Color(1.0, 0.4, 0.6)
## Sparks that rise around the Pokémon while it is Dynamaxed (the Gigantamax ones in
## `gmax_bolt_color`).
@export var aura_spark_count: int = 16
@export var aura_spark_color: Color = Color(1.0, 0.3, 0.5)
@export var aura_spark_size: float = 2.5

var _energy_light: float = 0.0
var _aura_sparks: PackedVector3Array = PackedVector3Array()
## Whether the Pokémon Gigantamaxed. Kuronia shows it with the Dynamax's own look (the owner's
## choice, 2026-12-06): the base effect's purple, swirling Gigantamax clouds are not used.
var gmax_form: bool = false
var _pulse: float = 0.0
var _streaks: PackedVector3Array = PackedVector3Array()
var _motes: PackedVector3Array = PackedVector3Array()


func _init() -> void:
	super._init()
	dim_color = Color(0.32, 0.02, 0.12)
	dim_amount = 0.6
	others_modulate = Color(0.6, 0.3, 0.4)
	aura_width = 0.0


func setup(target: TBattleSlot, play_speed: float, is_gigantamax: bool = false) -> void:
	super.setup(target, play_speed, false)
	gmax_form = is_gigantamax
	for i: int in maxi(0, streak_count):
		_streaks.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.7, 1.5), _rng.randf()))
	for i: int in maxi(0, mote_count):
		_motes.append(Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.4, 1.0), _rng.randf()))
	for i: int in maxi(0, aura_spark_count):
		_aura_sparks.append(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.5, 1.0), _rng.randf()))


func _exit_tree() -> void:
	super._exit_tree()
	_show_boxes(1.0, 0.0)


func darken_stage() -> void:
	_show_boxes(0.0, hp_boxes_time)
	var camera: TBattleCamera = _camera()
	if focus_camera and camera != null:
		await camera.focus(slot)
	await super.darken_stage()


func _release_camera() -> void:
	var camera: TBattleCamera = _camera()
	if focus_camera and camera != null:
		camera.release()


## The battle's effects (the presenter's), or null: their sounds of a Ball and of a landing.
func _effects() -> TBattleEffects:
	var above: Node = _space
	while above != null and not (above is TBattleScene):
		above = above.get_parent()
	var scene: TBattleScene = above as TBattleScene
	return scene.presenter.effects if scene != null and scene.presenter != null else null


## The battle's camera (the presenter's), or null.
func _camera() -> TBattleCamera:
	var above: Node = _space
	while above != null and not (above is TBattleScene):
		above = above.get_parent()
	var scene: TBattleScene = above as TBattleScene
	return scene.presenter.camera if scene != null and scene.presenter != null else null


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


func begin() -> void:
	await darken_stage()
	await recall()


## `offset`, given in the layout's coordinates, in those of the Pokémon's sprite.
func _sprite_offset(offset: Vector2) -> Vector2:
	var holder: Node2D = slot.sprite.get_parent() as Node2D
	if holder == null:
		return offset
	return (_space.get_global_transform().affine_inverse() * holder.get_global_transform()).affine_inverse().basis_xform(offset)


## The Pokémon goes back to its Ball where it stands: it turns to light, the light closes into a
## point at its middle, and the point goes out. No Ball and no beam show. The Ball
## and its glow are made here for the throw; the glow is the light the Pokémon turns into.
func recall() -> void:
	_phase = PHASE_RECALL
	box = slot_box()
	var middle: Vector2 = box.get_center()
	_ball_position = Vector2(middle.x, box.end.y - minf(box.size.y * 0.22, 26.0))
	_ball_glow = Sprite2D.new()
	_ball_glow.texture = _dot
	_ball_glow.material = additive()
	_ball_glow.modulate = Color.WHITE
	_ball_glow.position = middle
	_ball_glow.scale = Vector2.ZERO
	add_child(_ball_glow)
	_ball = Sprite2D.new()
	_ball.texture = ball_texture
	_ball.hframes = _ball_frame_count()
	_ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ball.modulate.a = 0.0
	add_child(_ball)
	_play_sound(sound_recall)
	var sprite: Sprite2D = slot.sprite
	var duration: float = maxf(0.1, recall_time)
	var glow_size: float = maxf(box.size.x, box.size.y) / 64.0
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_method(_silhouette_step(Color.WHITE), 0.0, 1.0, duration * 0.3)
	tween.tween_property(_ball_glow, "scale", Vector2.ONE * glow_size * 1.3, duration * 0.35).set_delay(duration * 0.1)
	tween.tween_property(_ball_glow, "scale", Vector2.ONE * glow_size * 0.25, duration * 0.4).set_delay(duration * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_ball_glow, "scale", Vector2.ZERO, duration * 0.12).set_delay(duration * 0.88)
	if sprite == null:
		await tween.finished
		return
	var full: Vector2 = sprite.scale
	var place: Vector2 = sprite.position
	var alpha: float = sprite.modulate.a
	var inward: Vector2 = _sprite_offset(middle - _space.get_global_transform().affine_inverse() * sprite.get_global_transform().origin) * (1.0 - leave_size)
	tween.tween_property(sprite, "scale", full * leave_size, duration * 0.4).set_delay(duration * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position", place + inward, duration * 0.4).set_delay(duration * 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "modulate:a", 0.0, duration * 0.08).set_delay(duration * 0.8)
	await tween.finished
	sprite.visible = false
	sprite.scale = full
	sprite.position = place
	sprite.modulate.a = alpha
	set_silhouette(0.0, Color.WHITE)
	_ball_glow.modulate = glow_color


func burst(grow: Callable = Callable()) -> void:
	_phase = PHASE_THROW
	_rays = 0.0
	if slot.near:
		_release_camera()
	var side: float = -1.0 if slot.near else 1.0
	var big: float = ball_grow * ball_scale
	var from: Vector2 = _ball_position + Vector2(side * maxf(box.size.x, 80.0) * 1.4, maxf(box.size.y, 60.0) * 0.5)
	var top: Vector2 = _ball_position + Vector2(0.0, -maxf(box.size.y, 60.0) * 1.1)
	var arc: float = maxf(box.size.y, 60.0) * throw_arc
	if not slot.near:
		from = _ball_position + Vector2(0.0, -maxf(box.size.y, 60.0) * foe_drop_height)
		arc = 0.0
	_ball.scale = Vector2(big, big)
	_ball.rotation = 0.0
	_ball.modulate = Color(1.0, 0.62, 0.66, 1.0)
	_ball_glow.scale = Vector2.ONE * big * 0.9
	if ball_thrown:
		from = _ball_position
		top = _ball_position
		arc = 0.0
		_ball.visible = false
	var inside: Rect2 = Rect2(Vector2.ONE * throw_margin, stage - Vector2.ONE * throw_margin * 2.0)
	var fly: Callable = func(along: float) -> void:
		var spot: Vector2 = from.lerp(top, along) + Vector2(0.0, -arc * sin(PI * along))
		if inside.size.x > 0.0 and inside.size.y > 0.0:
			spot = spot.clamp(inside.position, inside.end)
		_ball.position = spot
		_ball.rotation = side * TAU * throw_turns * along
		_ball_glow.position = spot
	fly.call(0.0)
	var effects: TBattleEffects = _effects()
	if not ball_thrown:
		_play_sound(sound_throw if sound_throw != null or effects == null else effects.ball_throw_sound)
		var throw: Tween = _tween()
		throw.set_parallel(true)
		throw.tween_method(fly, 0.0, 1.0, maxf(0.05, throw_time)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		throw.tween_property(self, "_energy_light", growing_energy * 0.5, maxf(0.05, throw_time))
		await throw.finished
	_phase = PHASE_GIANT
	if grow.is_valid():
		grow.call()
	var sprite: Sprite2D = slot.sprite
	var target: Vector2 = slot.full_scale()
	_play_sound(sound_burst)
	_ball.visible = false
	_flash = 1.0
	_pulse = 1.0
	var opening: Tween = _tween()
	opening.set_parallel(true)
	opening.tween_property(_ball_glow, "modulate:a", 0.0, maxf(0.05, flash_time))
	opening.tween_property(self, "_flash", 0.0, maxf(0.05, flash_time))
	opening.tween_property(self, "_energy_light", growing_energy, maxf(0.05, flash_time))
	if sprite != null:
		sprite.visible = true
		sprite.modulate = dark_modulate
		sprite.scale = target
		box = slot_box()
		var place: Vector2 = sprite.position
		var lift: float = clampf(box.position.y - throw_margin * 0.25, 0.0, box.size.y * air_height)
		sprite.position = place + _sprite_offset(Vector2(0.0, -lift))
		var usual: float = 1.0 / maxf(1.0, slot.size_factor)
		var steps: int = maxi(1, growth_steps)
		sprite.scale = target * usual
		var first: Tween = _tween()
		first.tween_property(self, "_pulse", 0.0, maxf(0.05, growth_pause))
		await first.finished
		for i: int in steps:
			_pulse = 1.0
			var step: Tween = _tween()
			step.set_parallel(true)
			step.tween_property(sprite, "scale", target * lerpf(usual, 1.0, float(i + 1) / steps), maxf(0.02, growth_time)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			step.tween_property(self, "_pulse", 0.0, maxf(0.05, growth_time + growth_pause))
			await step.finished
		sprite.scale = target
		var fall: Tween = _tween()
		fall.tween_property(sprite, "position", place, maxf(0.02, fall_time)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await fall.finished
		if sound_land != null or effects == null:
			_play_sound(sound_land)
		else:
			effects._land(_space, slot, landing_weight, true)
		_pulse = 1.0
		var flat: Vector2 = Vector2(target.x * (1.0 + land_squash), target.y * (1.0 - land_squash))
		var land: Tween = _tween()
		land.tween_property(sprite, "scale", flat, maxf(0.02, land_time * 0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		land.tween_property(sprite, "scale", target, maxf(0.02, land_time * 0.7)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		land.parallel().tween_property(self, "_energy_light", 1.0, maxf(0.02, land_time))
		await land.finished
	box = slot_box()
	_update_head()
	if slot.mon != null:
		TBw2Cries.play(slot.mon.species)
	var duration: float = maxf(0.1, release_time)
	var out: Tween = _tween()
	out.set_parallel(true)
	out.tween_property(self, "_pulse", 0.0, duration * 0.3)
	out.tween_property(self, "_energy_light", 0.0, duration * 0.5).set_delay(duration * 0.5)
	out.tween_property(self, "_clouds", 1.0, duration * 0.7)
	out.tween_property(self, "_bolt_rate_now", bolt_rate, duration * 0.5)
	if sprite != null:
		slot.body_tint = _body_colour()
		out.tween_property(sprite, "modulate", _body_colour(), duration * 0.5).set_delay(duration * 0.1)
	await out.finished
	_energy_light = 0.0
	if not slot.near:
		_release_camera()
	_show_boxes(1.0, hp_boxes_time)
	await _hold(hold_time)


## A Pokémon that comes out already Dynamaxed (a raid) has Kuronia's Dynamax colours at once.
func appear_giant() -> void:
	super.appear_giant()
	slot.body_tint = _body_colour()
	if slot.sprite != null:
		slot.sprite.modulate = _body_colour()


## The colour of this slot's Pokémon while Dynamaxed: the player's or a foe's.
func _body_colour() -> Color:
	return body_modulate if slot != null and slot.near else foe_body_modulate


func _draw_layer(layer: Node2D, front: bool) -> void:
	if _energy_light > 0.0 and box.size != Vector2.ZERO:
		_draw_energy(layer, front)
	super._draw_layer(layer, front)
	if front and _aura > 0.0 and box.size != Vector2.ZERO:
		_draw_aura_sparks(layer)


## Sparks that rise from the giant's feet to over its head and fade, while it is Dynamaxed.
func _draw_aura_sparks(layer: Node2D) -> void:
	var colour: Color = gmax_bolt_color if gigantamax else aura_spark_color
	for i: int in _aura_sparks.size():
		var spark: Vector3 = _aura_sparks[i]
		var rise: float = fposmod(_time * spark.y * 0.4 + spark.z, 1.0)
		var spot: Vector2 = Vector2(box.get_center().x + spark.x * box.size.x + sin(_time * 2.5 + i) * 3.0, box.end.y - rise * box.size.y * 1.1)
		var alpha: float = _aura * sin(PI * rise)
		var radius: float = aura_spark_size * (0.6 + 0.6 * spark.y)
		layer.draw_texture_rect(_dot, Rect2(spot - Vector2(radius, radius) * 2.5, Vector2(radius, radius) * 5.0), false, Color(colour.r, colour.g, colour.b, alpha * 0.6))
		layer.draw_circle(spot, radius * 0.5, Color(1.0, 0.92, 0.95, alpha), true, -1.0, true)


## The Dynamax energy: behind the Pokémon, the wash of colour, the clouds and the light of each
## step; in front, the bands that cross the screen, the sparks and the lightning.
func _draw_energy(layer: Node2D, front: bool) -> void:
	var light: float = _energy_light
	var center: Vector2 = box.get_center()
	var size: float = maxf(box.size.x, box.size.y)
	var reach: float = size * 1.8
	if not front:
		var far: float = 4000.0
		var top: Color = Color(wash_top.r, wash_top.g, wash_top.b, wash_amount * light)
		var bottom: Color = Color(wash_bottom.r, wash_bottom.g, wash_bottom.b, wash_amount * light)
		layer.draw_polygon(PackedVector2Array([center + Vector2(-far, -size * 1.5), center + Vector2(far, -size * 1.5), center + Vector2(far, size * 1.2), center + Vector2(-far, size * 1.2)]), PackedColorArray([top, top, bottom, bottom]))
		layer.draw_rect(Rect2(center + Vector2(-far, -far), Vector2(far * 2.0, far - size * 1.5)), top)
		layer.draw_rect(Rect2(center + Vector2(-far, size * 1.2), Vector2(far * 2.0, far)), bottom)
		var clouds: int = maxi(0, energy_cloud_count)
		for i: int in clouds:
			var chance: float = fposmod(i * 0.618, 1.0)
			var angle: float = TAU * i / maxi(1, clouds) + _time * 0.3 * (1.0 if i % 2 == 0 else -1.0)
			var spot: Vector2 = center + Vector2(cos(angle) * reach * (0.5 + 0.6 * chance), sin(angle) * reach * 0.5 * (0.5 + 0.5 * chance))
			var radius: float = size * (0.4 + 0.45 * chance)
			var tone: Color = energy_cloud_dark.lerp(energy_cloud_light, chance)
			layer.draw_texture_rect(_puff_texture, Rect2(spot - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, Color(tone.r, tone.g, tone.b, 0.5 * light))
		if _pulse > 0.0:
			var glow: float = size * (0.9 + 0.7 * (1.0 - _pulse))
			layer.draw_texture_rect(_dot, Rect2(center - Vector2(glow, glow), Vector2(glow, glow) * 2.0), false, Color(pulse_color.r, pulse_color.g, pulse_color.b, _pulse * 0.9))
			layer.draw_texture_rect(_dot, Rect2(center - Vector2(glow, glow) * 0.5, Vector2(glow, glow)), false, Color(1.0, 1.0, 1.0, _pulse * 0.6))
		return
	for i: int in _streaks.size():
		var streak: Vector3 = _streaks[i]
		var along: float = fposmod(_time * streak.y * 1.1 + streak.z, 1.0)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var middle: Vector2 = center + Vector2(lerpf(-reach, reach, along) * side, streak.x * box.size.y * 0.8)
		var length: float = reach * 0.9 * streak.y
		var slant: Vector2 = Vector2(1.0, -0.14 * side).normalized()
		var points: PackedVector2Array = PackedVector2Array()
		var widths: PackedFloat32Array = PackedFloat32Array()
		var thin: PackedFloat32Array = PackedFloat32Array()
		var tints: PackedColorArray = PackedColorArray()
		var lights: PackedColorArray = PackedColorArray()
		for j: int in 9:
			var f: float = j / 8.0
			var torn: float = 0.75 + 0.25 * sin(f * 23.0 + streak.z * 40.0)
			var shape: float = pow(sin(PI * f), 0.6)
			var alpha: float = light * sin(PI * along)
			points.append(middle + slant * length * (f - 0.5) + Vector2(0.0, sin(f * 9.0 + streak.z * 20.0) * streak_width * 0.3))
			widths.append(streak_width * streak.y * shape * torn)
			thin.append(streak_width * 0.25 * streak.y * shape)
			tints.append(Color(streak_color.r, streak_color.g, streak_color.b, 0.8 * alpha))
			lights.append(Color(1.0, 0.75, 0.95, 0.7 * alpha * shape))
		_draw_ribbon(layer, points, widths, tints)
		_draw_ribbon(layer, points, thin, lights)
	for i: int in _motes.size():
		var mote: Vector3 = _motes[i]
		var rise: float = fposmod(_time * mote.y * 0.6 + mote.z, 1.0)
		var spot: Vector2 = Vector2(center.x + mote.x * reach * 1.2 + sin(_time * 2.0 + i) * 6.0, box.end.y + size * 0.4 - rise * size * 2.2)
		var radius: float = 2.0 + 6.0 * mote.y * mote.z
		var alpha: float = light * sin(PI * rise)
		layer.draw_texture_rect(_dot, Rect2(spot - Vector2(radius, radius) * 2.5, Vector2(radius, radius) * 5.0), false, Color(mote_color.r, mote_color.g, mote_color.b, alpha * 0.55))
		layer.draw_circle(spot, radius * 0.55, Color(1.0, 1.0, 1.0, alpha), true, -1.0, true)
		if i % 7 == 0:
			_draw_sparkle(layer, spot, radius * 2.8, Color(1.0, 1.0, 1.0, alpha))
	var flicker: int = int(_time / 0.12)
	for i: int in maxi(0, spark_bolts):
		var seeded: RandomNumberGenerator = RandomNumberGenerator.new()
		seeded.seed = flicker * 31 + i * 7
		if seeded.randf() > 0.6:
			continue
		var spot: Vector2 = center + Vector2(seeded.randf_range(-1.0, 1.0) * reach, -size * seeded.randf_range(0.3, 1.0))
		var points: PackedVector2Array = PackedVector2Array([spot])
		for j: int in 6:
			spot += Vector2(seeded.randf_range(-0.25, 0.25), seeded.randf_range(0.05, 0.3)) * size
			points.append(spot)
		layer.draw_polyline(points, Color(streak_color.r, streak_color.g, streak_color.b, 0.5 * light), 5.0, true)
		layer.draw_polyline(points, Color(1.0, 1.0, 1.0, light), 1.5, true)
