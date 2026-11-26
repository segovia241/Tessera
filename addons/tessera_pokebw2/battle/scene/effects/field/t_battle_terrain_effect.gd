class_name TBattleTerrainEffect
extends TBattleRoomEffect
## A terrain starting (Electric, Grassy, Misty, Psychic), made for Tessera since Black 2 / White 2
## has none. It plays like the rooms (`TBattleRoomEffect`): everything fades to black, the stage is
## replaced by a full-screen background with the Pokémon standing on it, it is held, and the same
## fades bring the stage back. The background is not a picture but `terrain.gdshader`, after the
## user's references (the terrains of the 3DS games): a bright, hazy field of the terrain's colour
## with a glowing band on the horizon and a soft light on the floor, plus a detail by `mode`: 0
## a crackling grid on the floor in perspective, 1 grass swaying on the floor and faint vines on
## the wall, 2 drifting fog, 3 ripples. Over the Pokémon, a layer of light (`TerrainFront`, additive, under the black of the
## fades) plays the terrain's own effects: 0 and 1 motes rising from the floor, 2 banks of fog
## crossing and sparkles, 3 diamonds floating up. What lies on the floor is drawn under the
## Pokémon instead (`TerrainFloor`, inside the room's layer): the rings of 3. It uses nothing of the backdrop and leaves nothing behind.

const SHADER: Shader = preload("res://addons/tessera_pokebw2/battle/scene/effects/field/terrain.gdshader")

@export_range(0, 3) var mode: int = 0
@export var color_a: Color = Color(1.0, 0.9, 0.3)
@export var color_b: Color = Color(1.0, 1.0, 0.85)
## The area the shader fills, in the layout's coordinates, and where the wall meets the floor
## (0 top, 1 bottom).
@export var area: Rect2 = Rect2(-320.0, -120.0, 1280.0, 640.0)
@export_range(0.0, 1.0) var horizon: float = 0.42
## The screen the effects are spread over, in the layout's coordinates.
@export var screen: Rect2 = Rect2(0.0, 0.0, 640.0, 360.0)
## How many pieces the effects have (leaves, sparkles, diamonds...) and how strong they are.
@export var piece_count: int = 28
@export_range(0.0, 1.0) var effect_strength: float = 1.0
@export var mote_color: Color = Color(1.0, 1.0, 0.8)
@export var mote_speed: float = 0.45

var _material: ShaderMaterial = null
var _clock: float = 0.0
var _front: Node2D = null
var _floor: Node2D = null
var _pieces: PackedVector3Array = PackedVector3Array()
var _phases: PackedFloat32Array = PackedFloat32Array()
var _dot: Texture2D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(play_speed: float) -> void:
	super.setup(play_speed)
	_rng.seed = 23 + mode
	_dot = TBattleMechanicEffect.radial_texture(PackedFloat32Array([0.0, 0.35, 1.0]), PackedFloat32Array([1.0, 0.6, 0.0]), 64)
	for i: int in maxi(1, piece_count):
		_pieces.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf_range(0.5, 1.0)))
		_phases.append(_rng.randf())
	_front = Node2D.new()
	_front.name = &"TerrainFront"
	_front.show_behind_parent = true
	_front.material = TBattleMechanicEffect.additive()
	_front.draw.connect(_draw_front)
	add_child(_front)


func front_active() -> bool:
	return _front != null and showing_room()


func _process(delta: float) -> void:
	super._process(delta)
	if _material == null:
		return
	var step: float = delta * speed
	_clock += step
	_material.set_shader_parameter(&"clock", _clock)
	_front.queue_redraw()
	if _floor != null:
		_floor.queue_redraw()


func _piece_point(index: int, fall: float, sway: float) -> Vector2:
	var piece: Vector3 = _pieces[index]
	var life: float = fposmod(_clock * fall * piece.z + _phases[index], 1.0)
	var x: float = piece.x + sin(_clock * 1.6 + _phases[index] * TAU) * sway
	return screen.position + Vector2(fposmod(x, 1.0), life) * screen.size


func _draw_front() -> void:
	if not showing_room():
		return
	var strength: float = effect_strength
	match mode:
		0, 1:
			_draw_motes(strength)
		2:
			_draw_misty(strength)
		_:
			_draw_psychic(strength)


## Motes of light rising from the floor, as the terrains had at first.
func _draw_motes(strength: float) -> void:
	for i: int in _pieces.size():
		var z: float = _pieces[i].z
		var life: float = fposmod(_clock * mote_speed * z + _phases[i], 1.0)
		var floor_y: float = screen.position.y + screen.size.y * (0.55 + 0.45 * _pieces[i].y)
		var spot: Vector2 = Vector2(screen.position.x + fposmod(_pieces[i].x + sin(_clock * 1.4 + _phases[i] * TAU) * 0.012, 1.0) * screen.size.x, floor_y - life * screen.size.y * 0.45)
		var glow: float = 9.0 * z
		var alpha: float = sin(PI * life) * strength
		_front.draw_texture_rect(_dot, Rect2(spot - Vector2(glow, glow), Vector2(glow, glow) * 2.0), false, Color(mote_color.r, mote_color.g, mote_color.b, alpha))


func _draw_misty(strength: float) -> void:
	for i: int in _pieces.size():
		var z: float = _pieces[i].z
		if i % 4 == 0:
			var along: float = fposmod(_clock * 0.07 * z + _phases[i], 1.0)
			var center: Vector2 = screen.position + Vector2(along * 1.5 - 0.25, 0.35 + 0.6 * _pieces[i].y) * screen.size
			var size: Vector2 = Vector2(210.0, 64.0) * z
			_front.draw_texture_rect(_dot, Rect2(center - size, size * 2.0), false, Color(1.0, 0.82, 0.93, 0.22 * sin(PI * along) * strength))
			continue
		var spot: Vector2 = screen.position + Vector2(_pieces[i].x, _pieces[i].y) * screen.size + Vector2(sin(_clock * 0.8 + _phases[i] * TAU) * 14.0, -fposmod(_clock * 9.0 * z, 30.0))
		var twinkle: float = pow(0.5 + 0.5 * sin(_clock * 4.0 * z + _phases[i] * TAU), 4.0)
		var radius: float = 8.0 * z * twinkle
		if radius < 0.6:
			continue
		var color: Color = Color(1.0, 0.95, 1.0, twinkle * strength)
		var thin: float = radius * 0.18
		_front.draw_colored_polygon(PackedVector2Array([spot + Vector2(0.0, -radius), spot + Vector2(thin, 0.0), spot + Vector2(0.0, radius), spot + Vector2(-thin, 0.0)]), color)
		_front.draw_colored_polygon(PackedVector2Array([spot + Vector2(-radius, 0.0), spot + Vector2(0.0, -thin), spot + Vector2(radius, 0.0), spot + Vector2(0.0, thin)]), color)


func _draw_psychic(strength: float) -> void:
	for i: int in _pieces.size():
		if i % 2 == 1:
			continue
		var z: float = _pieces[i].z
		var life: float = fposmod(_clock * 0.22 * z + _phases[i], 1.0)
		var spot: Vector2 = screen.position + Vector2(_pieces[i].x + sin(_clock + _phases[i] * TAU) * 0.03, 1.0 - life) * screen.size
		var turn: float = _clock * 2.0 + _phases[i] * TAU
		var long: Vector2 = Vector2.from_angle(turn) * 8.0 * z
		var wide: Vector2 = long.orthogonal() * 0.55
		var alpha: float = sin(PI * life) * strength
		_front.draw_texture_rect(_dot, Rect2(spot - Vector2(14.0, 14.0) * z, Vector2(28.0, 28.0) * z), false, Color(0.8, 0.4, 1.0, alpha * 0.6))
		_front.draw_colored_polygon(PackedVector2Array([spot + long, spot + wide, spot - long, spot - wide]), Color(1.0, 0.85, 1.0, alpha))


func _show_room() -> void:
	super._show_room()
	_floor = Node2D.new()
	_floor.name = &"TerrainFloor"
	_floor.material = TBattleMechanicEffect.additive()
	_floor.draw.connect(_draw_floor)
	_room.add_child(_floor)


func floor_layer() -> Node2D:
	return _floor


func _draw_floor() -> void:
	if mode != 3 or not showing_room():
		return
	var middle: Vector2 = screen.position + screen.size * Vector2(0.5, 0.72)
	for ring: int in 4:
		var grow: float = fposmod(_clock * 0.45 + ring * 0.25, 1.0)
		var radius: float = 30.0 + grow * 330.0
		var alpha: float = (1.0 - grow) * 0.7 * effect_strength
		_floor.draw_set_transform(middle, 0.0, Vector2(1.0, 0.32))
		_floor.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(0.9, 0.55, 1.0, alpha * 0.4), 9.0, true)
		_floor.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, Color(1.0, 0.85, 1.0, alpha), 2.5, true)
	_floor.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _make_background() -> CanvasItem:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"mode", mode)
	_material.set_shader_parameter(&"color_a", color_a)
	_material.set_shader_parameter(&"color_b", color_b)
	_material.set_shader_parameter(&"horizon", horizon)
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.position = area.position
	rect.size = area.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
