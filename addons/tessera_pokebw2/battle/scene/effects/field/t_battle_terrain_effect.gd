class_name TBattleTerrainEffect
extends TBattleRoomEffect
## A terrain starting (Electric, Grassy, Misty, Psychic), made for Tessera since Black 2 / White 2
## has none. It plays like the rooms (`TBattleRoomEffect`): everything fades to black, the stage is
## replaced by a full-screen background with the Pokémon standing on it, it is held, and the same
## fades bring the stage back. The background is not a picture but `terrain.gdshader`: a wall and
## a floor in perspective, as Trick Room's grid, drawn by `mode` (0 a crackling grid, 1 swaying
## grass, 2 drifting fog, 3 ripples) in the terrain's colours. It uses nothing of the backdrop and
## leaves nothing behind.

const SHADER: Shader = preload("res://addons/tessera_pokebw2/battle/scene/effects/field/terrain.gdshader")

@export_range(0, 3) var mode: int = 0
@export var color_a: Color = Color(1.0, 0.9, 0.3)
@export var color_b: Color = Color(1.0, 1.0, 0.85)
## The area the shader fills, in the layout's coordinates, and where the wall meets the floor
## (0 top, 1 bottom).
@export var area: Rect2 = Rect2(-320.0, -120.0, 1280.0, 640.0)
@export_range(0.0, 1.0) var horizon: float = 0.42

var _material: ShaderMaterial = null
var _clock: float = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if _material != null:
		_clock += delta * speed
		_material.set_shader_parameter(&"clock", _clock)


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
