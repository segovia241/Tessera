class_name TesseraScreenEffects
extends CanvasLayer
## The map's screen effects, a layer just over the map and under every screen, message and menu
## (they stay sharp): `screen` is a full-screen rect whose material is `screen_effects.gdshader`.
## Which effects are on is kept in the settings (`TScreenEffects`, switched from the debug menu's
## Effects section); how each looks is this scene's: the exported values below, to tune in the editor. It shows only
## over a map (`TesseraMap` as the current scene) with no screen covering it.
##
## - Cloud shadows: soft shapes of a noise texture drift over the ground; they are placed in map
##   pixels (the camera's position and zoom are given to the shader), so they stay put while the
##   player walks, also across connected maps (`rebase_pixels`).
## - Colour: saturation, contrast and brightness.
## - Bloom: the parts brighter than a threshold glow around.
## - Vignette: the corners darken.
##
## The game is drawn at its base resolution and stretched, so every effect works on game pixels.

@export var screen: ColorRect
@export_group("Cloud shadows")
@export_range(0.0, 1.0) var cloud_strength: float = 0.5
## Map pixels one tile of the noise covers.
@export var cloud_scale: float = 520.0
## How much sky is clear (higher: fewer shadows) and how soft their edges are.
@export_range(0.0, 1.0) var cloud_cover: float = 0.54
@export_range(0.005, 0.5) var cloud_softness: float = 0.07
## Map pixels a second the shadows drift.
@export var cloud_wind: Vector2 = Vector2(9.0, 4.0)
@export var cloud_tint: Color = Color(0.6, 0.62, 0.7)
## A camera move longer than this in one frame, in screen pixels, is not the player walking but
## the map's coordinates starting again (walking into a connected map makes it the current one, a
## warp): the shadows keep their place on the screen through it instead of jumping.
@export var rebase_pixels: float = 40.0
@export_group("Colour")
@export var saturation: float = 1.3
@export var contrast: float = 1.08
@export var brightness: float = 1.03
@export_group("Bloom")
@export var bloom_strength: float = 1.2
@export_range(0.0, 1.0) var bloom_threshold: float = 0.66
@export var bloom_radius: float = 5.0
@export_group("Vignette")
@export_range(0.0, 1.0) var vignette_strength: float = 0.32
@export_group("")

var _material: ShaderMaterial = null
var _wanted: bool = false
var _clock: float = 0.0
var _last_origin: Vector2 = Vector2.ZERO
var _has_origin: bool = false
var _shift: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = screen.material as ShaderMaterial if screen != null else null
	refresh()


## Reads the player's choices again and sets the shader.
func refresh() -> void:
	if _material == null:
		visible = false
		return
	var on: bool = TScreenEffects.is_on(TScreenEffects.ENABLED)
	var clouds: bool = on and TScreenEffects.is_on(TScreenEffects.CLOUDS)
	var colour: bool = on and TScreenEffects.is_on(TScreenEffects.COLOUR)
	var bloom: bool = on and TScreenEffects.is_on(TScreenEffects.BLOOM)
	var vignette: bool = on and TScreenEffects.is_on(TScreenEffects.VIGNETTE)
	_wanted = clouds or colour or bloom or vignette
	_material.set_shader_parameter(&"cloud_strength", cloud_strength if clouds else 0.0)
	_material.set_shader_parameter(&"cloud_scale", cloud_scale)
	_material.set_shader_parameter(&"cloud_cover", cloud_cover)
	_material.set_shader_parameter(&"cloud_softness", cloud_softness)
	_material.set_shader_parameter(&"cloud_wind", cloud_wind)
	_material.set_shader_parameter(&"cloud_tint", Vector3(cloud_tint.r, cloud_tint.g, cloud_tint.b))
	_material.set_shader_parameter(&"saturation", saturation if colour else 1.0)
	_material.set_shader_parameter(&"contrast", contrast if colour else 1.0)
	_material.set_shader_parameter(&"brightness", brightness if colour else 1.0)
	_material.set_shader_parameter(&"bloom_strength", bloom_strength if bloom else 0.0)
	_material.set_shader_parameter(&"bloom_threshold", bloom_threshold)
	_material.set_shader_parameter(&"bloom_radius", bloom_radius)
	_material.set_shader_parameter(&"vignette", vignette_strength if vignette else 0.0)
	_update()


func _process(delta: float) -> void:
	if not get_tree().paused:
		_clock += delta
	_update()


func _update() -> void:
	var shown: bool = _wanted and get_tree().current_scene is TesseraMap and not _covered()
	visible = shown
	if not shown or _material == null:
		return
	var view: Transform2D = get_viewport().get_canvas_transform()
	var origin: Vector2 = -view.origin
	if _has_origin and origin.distance_to(_last_origin) > rebase_pixels:
		_shift += _last_origin - origin
	_last_origin = origin
	_has_origin = true
	_material.set_shader_parameter(&"world_offset", origin + _shift)
	_material.set_shader_parameter(&"world_scale", view.get_scale())
	_material.set_shader_parameter(&"cloud_time", _clock)


## Whether a screen that fills the view is open (a battle, the bag): nothing of the map shows.
func _covered() -> bool:
	for open_screen: TGameScreen in TGameScreens.stack():
		if open_screen.opaque:
			return true
	return false
