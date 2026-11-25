@tool
class_name TesseraActor3D
extends Node3D
## A character on a TesseraMap3D, drawn as a pixel sprite that always faces the camera. It uses the
## same 3 by 4 sheet and the same settings as TesseraActor (SETTINGS lists them), so a 2D map's
## characters become 3D ones without losing anything. Place it on the cell it starts on; the map snaps
## it to the grid.

## The settings a TesseraActor and a TesseraActor3D share, with the same names and meanings.
const SETTINGS: Array[StringName] = [&"sheet", &"facing", &"elevation", &"solid", &"turns_to_talker", &"actor_id",
	&"movement", &"walk_area", &"directions", &"bump", &"route", &"clockwise", &"patrol", &"speed"]

## Character sheet: 3 columns by 4 rows of equal frames.
@export var sheet: Texture2D:
	set(value):
		sheet = value
		_refresh_editor()
## Direction the character faces when the map starts.
@export_enum("Down:1", "Up:2", "Left:3", "Right:4") var facing: int = TDir.DOWN:
	set(value):
		facing = value
		_refresh_editor()
## Controlled by the local player through the game actions.
@export var is_player: bool = false
## Starting elevation. -1 takes it from the map cell.
@export_range(-1, 15) var elevation: int = -1
## Solid actors block others and are blocked by them.
@export var solid: bool = true
## Turn to face whoever talks to it.
@export var turns_to_talker: bool = true
## Fixed actor id. 0 assigns one automatically.
@export var actor_id: int = 0

@export_group("Movement")
## How the character moves on its own, as in TesseraActor: Face stays, Look around turns at random,
## Wander steps at random, Back and forth paces from its start, Rotate spins, Route walks a list of
## steps, Swing turns a full circle one way then the other, Patrol walks a BW2 route.
@export var movement: TesseraActor.Movement = TesseraActor.Movement.FACE
## How far it may go from its starting cell on each axis. -1 means no limit, 0 locks the axis.
@export var walk_area: Vector2i = Vector2i(-1, -1)
## Directions Look around turns to and Wander steps in.
@export_flags("Down", "Up", "Left", "Right") var directions: int = 15
## Wander steps into walls and other characters and stops only at the walk area edge.
@export var bump: bool = false
## Route steps as letters U, D, L, R (for Route), or the first letter is the starting direction for
## Back and forth.
@export var route: String = ""
## Rotate turns clockwise when on, counterclockwise when off.
@export var clockwise: bool = true
## The BW2 route of Patrol (14 to 37), as in TesseraActor.
@export_range(14, 37) var patrol: int = 14
## Step speed for its own movement.
@export_enum("Walk slow:0", "Walk:1", "Run:2") var speed: int = TMotion.WALK

var actor: TActor
var map: TesseraMap3D
var player_controller: TPlayerController
var input_source: TActionInput

const SHADER: Shader = preload("res://addons/tessera_runtime/maps/t_actor_3d.gdshader")

var _sprite: MeshInstance3D
var _material: ShaderMaterial

static var _shadow_mesh: QuadMesh


func _ready() -> void:
	_ensure_sprite()
	_refresh_editor()


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and map != null:
		map.unregister_actor_node(self)


func create_actor(p_map: TesseraMap3D) -> TActor:
	map = p_map
	var a: TActor = TActor.new(p_map.local_to_cell(p_map.to_local(global_position)), facing)
	a.id = actor_id
	a.elevation = elevation
	a.walk_area = walk_area
	a.solid = solid
	a.is_player = is_player
	if is_player:
		player_controller = TPlayerController.new()
		input_source = TActionInput.new()
		a.controller = player_controller
	else:
		a.controller = TNpcController.from_settings(movement, p_map.world_seed * 7919 + actor_id * 31 + a.cell.x * 1031 + a.cell.y,
			facing, directions, bump, route, clockwise, patrol, speed)
	if not turns_to_talker:
		a.add_component(TTalkTarget.NAME, TTalkTarget.new(false))
	return a


func bind(p_map: TesseraMap3D, p_actor: TActor) -> void:
	map = p_map
	actor = p_actor
	_ensure_sprite()
	_material.set_shader_parameter("texel", p_map.sprite_texel / 16.0)
	_material.set_shader_parameter("snap", p_map.sprite_pixel_perfect)


func poll_input() -> void:
	if player_controller == null:
		return
	player_controller.set_input(input_source.direction(), input_source.run_held())
	if input_source.interact_pressed() and not actor.is_moving() and not player_controller.is_locked():
		map.world.interact(actor)


func sync_view() -> void:
	if actor == null or map == null:
		return
	position = map.pixel_to_local(actor.pixel, actor.size) + Vector3(0.0, -actor.jump_offset / 16.0, 0.0)
	_apply_frame(actor.facing, _step_column())


func _step_column() -> int:
	if not actor.is_moving() or actor.sliding:
		return 0
	if actor.motion_frame <= actor.motion_length() / 2:
		return 1 + (actor.step_count & 1)
	return 0


func _ensure_sprite() -> void:
	if _sprite != null:
		return
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_sprite = MeshInstance3D.new()
	_sprite.mesh = quad
	_sprite.material_override = _material
	_sprite.extra_cull_margin = 4.0
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sprite, false, Node.INTERNAL_MODE_FRONT)
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.mesh = _shadow()
	shadow.position = Vector3(0.0, 1.0 / 16.0, -2.5 / 16.0)
	shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow, false, Node.INTERNAL_MODE_FRONT)


static func _shadow() -> QuadMesh:
	if _shadow_mesh != null:
		return _shadow_mesh
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var half: PackedInt32Array = [3, 5, 6, 7, 7, 7, 6, 5, 3]
	for row: int in half.size():
		for x: int in range(8 - half[row], 8 + half[row]):
			img.set_pixel(x, 4 + row, Color(0.26, 0.26, 0.26, 19.0 / 31.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.size = Vector2.ONE
	_shadow_mesh.material = mat
	return _shadow_mesh


func _apply_frame(dir: int, column: int) -> void:
	_material.set_shader_parameter("sheet", sheet)
	_sprite.visible = sheet != null
	if sheet == null:
		return
	var frame: Vector2 = Vector2(sheet.get_width() / 3.0, sheet.get_height() / 4.0)
	_material.set_shader_parameter("region", Vector4(column * frame.x, clampi(dir - 1, 0, 3) * frame.y, frame.x, frame.y))


func _refresh_editor() -> void:
	if not is_inside_tree():
		return
	_ensure_sprite()
	_apply_frame(facing, 0)
