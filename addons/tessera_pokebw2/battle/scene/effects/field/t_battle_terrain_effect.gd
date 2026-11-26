class_name TBattleTerrainEffect
extends TBattleFieldEffect
## A terrain (Electric, Grassy, Misty, Psychic), made for Tessera since Black 2 / White 2 has none:
## `terrain.gdshader` lights the ground in perspective (`mode`: 0 a crackling grid, 1 swaying grass,
## 2 drifting fog, 3 ripples), with a wave that crosses the field and motes rising when it starts.
## It then stays on the ground at `rest_amount` until the terrain ends.

const SHADER: Shader = preload("res://addons/tessera_pokebw2/battle/scene/effects/field/terrain.gdshader")

@export_range(0, 3) var mode: int = 0
@export var color_a: Color = Color(1.0, 0.9, 0.3)
@export var color_b: Color = Color(1.0, 1.0, 0.85)
## The ground the shader covers, in the layout's coordinates (the top edge is the horizon).
@export var ground: Rect2 = Rect2(-320.0, 200.0, 1280.0, 320.0)
@export var rise_time: float = 0.5
@export var hold_time: float = 1.1
@export var settle_time: float = 0.6
@export var fall_time: float = 0.6
## How bright it stays while the terrain lasts.
@export_range(0.0, 1.0) var rest_amount: float = 0.3
@export var mote_count: int = 36
@export var mote_color: Color = Color(1.0, 1.0, 0.8)
@export var mote_speed: float = 70.0
@export var sound: AudioStream

var _rect: ColorRect = null
var _material: ShaderMaterial = null
var _motes: CPUParticles2D = null
var _clock: float = 0.0
var _amount: float = 0.0
var _pulse: float = 0.0
var _wave: float = 0.0


func _init() -> void:
	persistent = true
	group = &"terrain"


func amount() -> float:
	return _amount


func pulse() -> float:
	return _pulse


func setup(play_speed: float) -> void:
	super.setup(play_speed)
	var layer: Node2D = Node2D.new()
	layer.name = &"TerrainGround"
	_ground_layer(layer)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"mode", mode)
	_material.set_shader_parameter(&"color_a", color_a)
	_material.set_shader_parameter(&"color_b", color_b)
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.position = ground.position
	_rect.size = ground.size
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_rect)
	_motes = CPUParticles2D.new()
	_motes.emitting = false
	_motes.one_shot = true
	_motes.amount = maxi(1, mote_count)
	_motes.lifetime = 1.3
	_motes.explosiveness = 0.25
	_motes.speed_scale = speed
	_motes.texture = TBattleMechanicEffect.radial_texture(PackedFloat32Array([0.0, 0.4, 1.0]), PackedFloat32Array([1.0, 0.7, 0.0]), 16)
	_motes.material = TBattleMechanicEffect.additive()
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(300.0, 55.0)
	_motes.position = Vector2(320.0, 280.0)
	_motes.direction = Vector2(0.0, -1.0)
	_motes.spread = 18.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = mote_speed * 0.5
	_motes.initial_velocity_max = mote_speed
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.3
	_motes.color = mote_color
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)])
	_motes.color_ramp = fade
	add_child(_motes)


func _process(delta: float) -> void:
	if _material == null:
		return
	_clock += delta * speed
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"amount", _amount)
	_material.set_shader_parameter(&"pulse", _pulse)
	_material.set_shader_parameter(&"wave", _wave)


func start() -> void:
	_play_sound(sound)
	_motes.restart()
	_motes.emitting = true
	var rise: Tween = _tween()
	rise.set_parallel(true)
	rise.tween_property(self, "_amount", 1.0, rise_time)
	rise.tween_property(self, "_pulse", 1.0, rise_time * 0.6)
	rise.tween_property(self, "_wave", 1.0, rise_time + hold_time * 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(self, "_pulse", 0.0, hold_time).set_delay(rise_time)
	await rise.finished
	var settle: Tween = _tween()
	settle.tween_property(self, "_amount", rest_amount, settle_time)
	await settle.finished


func stop() -> void:
	var fall: Tween = _tween()
	fall.tween_property(self, "_amount", 0.0, fall_time)
	await fall.finished
	finished.emit()
	queue_free()
