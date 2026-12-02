class_name TMapScreenColours
extends Node2D
## The game's colours over a map in the map editor: the screen effects the game draws over its maps
## (`TesseraScreenEffects`, `screen_effects.gdshader`) at an hour chosen in the editor, with the
## light the map's properties give it (outdoors the hour's tint and cloud shadows, a cave its tint
## and darker corners, indoors neither), colour, bloom and vignette, as the game sets them. How each
## looks comes from the project's own effects scene (its copy of `TScreenEffects.SCENE`; the app's
## when it cannot be read). Not drawn: the weather's mood (it depends on the game's weather), the
## lamps and lit windows (nodes the editor does not run). A map whose properties turn
## `screen_effects` off gets none. `TMapView` puts it over the map and its events, under the grid
## and the cursor, and places it on its view (`place`).

## The hours the editor shows (dawn, day, dusk, night), as the debug menu's Effects entry.
const HOURS: PackedFloat32Array = [6.0, 12.0, 18.0, 22.0]
## How many times a second the clouds are drawn again so they drift.
const FRAME_STEP: float = 1.0 / 20.0

## The hour the map is shown at (0.0 to 24.0).
var hour: float = 12.0
## The map's light, `TMapProperties.Light` settled by its kind.
var light: TMapProperties.Light = TMapProperties.Light.OUTDOORS
var screen: ColorRect = null
var screen_material: ShaderMaterial = null
## The effects scene's values (`TesseraScreenEffects`), read once.
var look: TesseraScreenEffects = null
var _clock: float = 0.0
var _since: float = 0.0
var _clouds: bool = false


## The colours for `map` at `p_hour`, null when its properties turn the screen effects off or the
## effects scene cannot be read.
static func make(map: TEditorMap, p_hour: float) -> TMapScreenColours:
	if map == null:
		return null
	var properties: TMapPropertiesText = TMapPropertiesText.new(map)
	if properties.raw("screen_effects") == "false":
		return null
	var fx: TesseraScreenEffects = _load_look(map.project_dir)
	if fx == null or fx.screen == null or not (fx.screen.material is ShaderMaterial):
		return null
	var colours: TMapScreenColours = TMapScreenColours.new()
	colours.name = "ScreenColours"
	colours.look = fx
	colours.hour = p_hour
	colours.light = light_of(properties.raw("light"), properties.raw("kind"))
	colours._build()
	return colours


## A map's light from its properties' raw values (`light`, `kind`), as `TMapProperties.resolved_light`.
static func light_of(raw_light: String, raw_kind: String) -> TMapProperties.Light:
	var properties: TMapProperties = TMapProperties.new()
	properties.light = (raw_light.to_int() if raw_light.is_valid_int() else 0) as TMapProperties.Light
	properties.kind = (raw_kind.to_int() if raw_kind.is_valid_int() else 0) as TMapProperties.Kind
	return properties.resolved_light()


## The project's effects scene made once to read its values; the app's own when the project has none
## or it cannot be loaded.
static func _load_look(project_dir: String) -> TesseraScreenEffects:
	var own: String = project_dir.path_join(TScreenEffects.SCENE.trim_prefix("res://"))
	var scene: PackedScene = null
	if FileAccess.file_exists(own):
		scene = ResourceLoader.load(own, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if scene == null:
		scene = load(TScreenEffects.SCENE) as PackedScene
	if scene == null:
		return null
	return scene.instantiate() as TesseraScreenEffects


func _build() -> void:
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.name = "Drawn"
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	screen_material = (look.screen.material as ShaderMaterial).duplicate() as ShaderMaterial
	screen = ColorRect.new()
	screen.name = "Screen"
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = screen_material
	add_child(screen)
	set_hour(hour)


## Shows the map at `p_hour`: the hour's tint outdoors, darker at night with fewer cloud shadows and
## calmer colours, as `TesseraScreenEffects._light` sets them.
func set_hour(p_hour: float) -> void:
	hour = p_hour
	var outdoors: bool = light == TMapProperties.Light.OUTDOORS
	var underground: bool = light == TMapProperties.Light.CAVE
	var tint: Color = Color.WHITE
	if outdoors and look.day_tint != null:
		tint = look.day_tint.sample(fposmod(hour, 24.0) / 24.0)
	if underground:
		tint = look.underground_tint
	var night: float = 0.0
	if tint != Color.WHITE:
		night = clampf((look.lights_from - tint.get_luminance()) / maxf(look.lights_from - look.lights_full, 0.01), 0.0, 1.0)
	var calm: float = clampf((1.0 - tint.get_luminance()) / maxf(1.0 - look.lights_full, 0.01), 0.0, 1.0) * look.tint_calm
	_clouds = outdoors and look.cloud_strength > 0.0
	var m: ShaderMaterial = screen_material
	m.set_shader_parameter(&"cloud_strength", look.cloud_strength * (1.0 - night * look.night_cloud_fade) if _clouds else 0.0)
	m.set_shader_parameter(&"cloud_scale", look.cloud_scale)
	m.set_shader_parameter(&"cloud_cover", look.cloud_cover)
	m.set_shader_parameter(&"cloud_softness", look.cloud_softness)
	m.set_shader_parameter(&"cloud_wind", look.cloud_wind)
	m.set_shader_parameter(&"cloud_tint", Vector3(look.cloud_tint.r, look.cloud_tint.g, look.cloud_tint.b))
	m.set_shader_parameter(&"day_tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter(&"night", night)
	m.set_shader_parameter(&"light_count", 0)
	m.set_shader_parameter(&"window_count", 0)
	m.set_shader_parameter(&"sun", 0.0)
	m.set_shader_parameter(&"saturation", lerpf(look.saturation, 1.0, calm))
	m.set_shader_parameter(&"contrast", lerpf(look.contrast, 1.0, calm))
	m.set_shader_parameter(&"brightness", look.brightness)
	m.set_shader_parameter(&"bloom_strength", look.bloom_strength * (look.indoor_bloom if light == TMapProperties.Light.INDOORS else 1.0))
	m.set_shader_parameter(&"bloom_threshold", look.bloom_threshold)
	m.set_shader_parameter(&"vignette", look.vignette_strength + (look.underground_vignette if underground else 0.0))
	if screen != null:
		screen.queue_redraw()


## Covers `view` (a `TMapView`) and gives the shader where the map is on the screen: a map pixel at
## the view's `offset` and `zoom`, so the clouds stay on the ground and the bloom reaches as far as
## in the game; the vignette and the rays around the view, not the window.
func place(view: Control, offset: Vector2, zoom: float) -> void:
	screen.position = Vector2.ZERO
	screen.size = view.size
	var to_screen: Transform2D = view.get_viewport().get_final_transform() * view.get_global_transform_with_canvas()
	var pixels: float = to_screen.get_scale().x * zoom
	var origin: Vector2 = to_screen * offset
	var drawn: Vector2 = Vector2(view.get_viewport().size)
	var corner: Vector2 = to_screen * Vector2.ZERO
	var far: Vector2 = to_screen * view.size
	screen_material.set_shader_parameter(&"world_offset", -origin)
	screen_material.set_shader_parameter(&"view_origin", -origin)
	screen_material.set_shader_parameter(&"world_scale", Vector2(pixels, pixels))
	screen_material.set_shader_parameter(&"bloom_radius", look.bloom_radius * pixels)
	screen_material.set_shader_parameter(&"area", Vector4(corner.x / drawn.x, corner.y / drawn.y, (far.x - corner.x) / drawn.x, (far.y - corner.y) / drawn.y))


func _process(delta: float) -> void:
	if not _clouds or not is_visible_in_tree():
		return
	_clock += delta
	_since += delta
	if _since >= FRAME_STEP:
		_since = 0.0
		screen_material.set_shader_parameter(&"cloud_time", _clock)
		screen.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and look != null and is_instance_valid(look):
		look.free()
