class_name TWaterReflection3D
extends Node
## A flat reflection for pond water: the scene seen by a mirror of the current camera across the water
## plane, drawn into a small SubViewport that the water shader samples by screen position. The ground
## and the water go in GROUND_LAYER, which the mirror camera does not see (from below they would cover
## everything). The mirror keeps a right-handed basis, so its image is flipped and the shader reads it
## with u reversed.

const GROUND_LAYER: int = 1 << 9
const SCALE: float = 0.5

var height: float = 0.0
var materials: Dictionary[ShaderMaterial, float] = {}

var _view: SubViewport
var _camera: Camera3D


func _ready() -> void:
	_view = SubViewport.new()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_camera.current = true
	process_priority = 1000
	for m: ShaderMaterial in materials:
		m.set_shader_parameter("reflection", _view.get_texture())
		m.set_shader_parameter("reflectivity", materials[m])


func _exit_tree() -> void:
	for m: ShaderMaterial in materials:
		m.set_shader_parameter("reflectivity", 0.0)


func _process(_delta: float) -> void:
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam == null:
		return
	if _view.world_3d != vp.find_world_3d():
		_view.world_3d = vp.find_world_3d()
	var size: Vector2i = Vector2i((vp.get_visible_rect().size * SCALE).max(Vector2(16, 16)))
	if _view.size != size:
		_view.size = size
	_camera.projection = cam.projection
	_camera.fov = cam.fov
	_camera.size = cam.size
	_camera.near = cam.near
	_camera.far = cam.far
	_camera.keep_aspect = cam.keep_aspect
	_camera.environment = cam.environment
	_camera.cull_mask = cam.cull_mask & ~GROUND_LAYER
	_camera.global_transform = mirror(cam.global_transform, height)


static func mirror(t: Transform3D, h: float) -> Transform3D:
	var p: Vector3 = t.origin
	p.y = 2.0 * h - p.y
	var y: Vector3 = t.basis.y
	y.y = -y.y
	var z: Vector3 = t.basis.z
	z.y = -z.y
	return Transform3D(Basis(y.cross(z).normalized(), y.normalized(), z.normalized()), p)
