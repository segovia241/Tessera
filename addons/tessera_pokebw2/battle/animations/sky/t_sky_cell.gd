@tool
class_name TSkyCell
extends Sprite2D
## One cel of a Pokémon Essentials battle animation (`TSkyMoveAnimation`): a pattern of the
## animation's sheet (`frame`), or, with `role`, the user's or the target's own sprite. Its position
## is in Essentials' 512x384 screen, where the user stands on (128, 224) and the target on
## (384, 96); position, scale, rotation, flip, frame, visibility and opacity (`modulate`) are the
## sprite's own properties, so the animation plays in the editor as it is.

const SHADERS: Array[Shader] = [
	preload("res://addons/tessera_pokebw2/battle/animations/sky/sky_cell_mix.gdshader"),
	preload("res://addons/tessera_pokebw2/battle/animations/sky/sky_cell_add.gdshader"),
	preload("res://addons/tessera_pokebw2/battle/animations/sky/sky_cell_sub.gdshader"),
]
const ROLE_USER: int = 1
const ROLE_TARGET: int = 2

## 0 normal, 1 additive, 2 subtractive.
@export_range(0, 2) var blend: int = 0:
	set(value):
		blend = value
		_refresh()
## The colour blended into the cel by its alpha.
@export var tint: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(value):
		tint = value
		_refresh()
## Red, green and blue added (-1 to 1) and, in w, how grey.
@export var tone: Vector4 = Vector4.ZERO:
	set(value):
		tone = value
		_refresh()
## Degrees the sheet's hue is turned.
@export var hue: float = 0.0:
	set(value):
		hue = value
		_refresh()
## 0 behind everything, 1 in front of everything, 2 just behind its focus, 3 just in front of it.
@export_range(0, 3) var priority: int = 1
## What the cel follows: 1 the target, 2 the user, 3 the line from the user to the target, 4 the
## screen.
@export_range(1, 4) var focus: int = 4
## 0 a cel of the sheet, 1 the user's own sprite, 2 the target's.
@export_range(0, 2) var role: int = 0


func _ready() -> void:
	_refresh()


func is_behind() -> bool:
	return priority == 0 or priority == 2


func _refresh() -> void:
	if blend == 0 and tint.a <= 0.0 and tone == Vector4.ZERO and hue == 0.0:
		if material != null:
			material = null
		return
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material == null:
		shader_material = ShaderMaterial.new()
		material = shader_material
	var shader: Shader = SHADERS[clampi(blend, 0, 2)]
	if shader_material.shader != shader:
		shader_material.shader = shader
	shader_material.set_shader_parameter(&"tint", tint)
	shader_material.set_shader_parameter(&"tone", tone)
	shader_material.set_shader_parameter(&"hue", hue)
