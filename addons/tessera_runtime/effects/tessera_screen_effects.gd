class_name TesseraScreenEffects
extends CanvasLayer
## The map's screen effects, a layer just over the map and under every screen, message and menu
## (they stay sharp): `screen` is a full-screen rect whose material is `screen_effects.gdshader`.
## Which effects are on is kept in the settings (`TScreenEffects`, switched from the debug menu's
## Effects section); how each looks is this scene's: the exported values below, to tune in the editor. It shows only
## over a map (`TesseraMap` as the current scene) with no screen covering it.
##
## - Light of the hour: the map takes the tint of `day_tint` at the hour `TDayTime` gives (dawn,
##   day, dusk, night), and the colour boost eases as the tint darkens (`tint_calm`) so dusk and
##   night do not glare. As it gets dark the map's `TesseraLight` nodes come on: around each the
##   map keeps its colours. Which light a map gets is its properties' (`TMapProperties.light`, by
##   default from its kind): outdoors the hour's tint and cloud shadows, indoors neither, and a
##   cave `underground_tint` at any hour with a stronger vignette. Indoors the bloom keeps only
##   `indoor_bloom` of its strength (none by default). A map whose properties turn
##   `screen_effects` off gets nothing at all.
## - Lit windows: a map's `TesseraWindowLight` nodes glow and throw their light on the ground, at
##   `window_day` of their strength by day and full once the lamps are fully on (`night`).
## - Weather: outdoors, the map's weather (`TWeather.current`) brings its mood (`weather_moods`, a
##   `TScreenWeatherMood` each): rain mutes the colours and the glow under an even sky, harsh sun
##   brings the sunlight (the midtones rise and warm a little, as pokeemerald's drought tables do,
##   breathing slowly, with faint rays from the top left), fog flattens the contrast. Moods blend over `weather_blend_seconds`.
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
@export_group("Light of the hour")
## The map's tint through the day: the gradient's left end is midnight, its middle noon.
@export var day_tint: Gradient
## Lights are off while the tint is brighter than `lights_from` and full once it is as dark as
## `lights_full` (the tint's brightness, 0 to 1).
@export_range(0.0, 1.0) var lights_from: float = 0.9
@export_range(0.0, 1.0) var lights_full: float = 0.68
## How much of the colour boost (saturation and contrast over 1) a fully dark tint takes away.
@export_range(0.0, 1.0) var tint_calm: float = 0.85
## How lit the windows (`TesseraWindowLight`) are by day; at night they are fully lit.
@export_range(0.0, 1.0) var window_day: float = 0.2
## Cloud shadows weaken by this much at night.
@export_range(0.0, 1.0) var night_cloud_fade: float = 0.75
## The tint of maps lit as a cave, whatever the hour, and how much stronger the vignette is there:
## a cave is darker than the open air.
@export var underground_tint: Color = Color(0.62, 0.64, 0.76)
@export_range(0.0, 1.0) var underground_vignette: float = 0.3
@export_group("Map tones")
## What each tone of a map (`TMapProperties.tone`) does to the effects, with any light and weather,
## on top of the weather's mood; a tone not listed changes nothing.
@export var map_tones: Array[TScreenMapTone] = []
@export_group("Weather")
## What each weather does to the effects outdoors; a weather not listed changes nothing.
@export var weather_moods: Array[TScreenWeatherMood] = []
## Seconds a mood takes to give way to the next one.
@export_range(0.0, 10.0) var weather_blend_seconds: float = 1.5
## The sunlight of a mood with `sun` (harsh sun): how much the midtones rise, their warmth, how much
## of it breathes away and back every `sun_period` seconds, and how strong the rays are.
@export_range(0.0, 2.0) var sun_lift: float = 0.42
@export var sun_warmth: Color = Color(1.0, 0.93, 0.84)
@export_range(0.0, 1.0) var sun_breath: float = 0.2
@export_range(0.5, 30.0) var sun_period: float = 5.0
@export_range(0.0, 0.5) var sun_rays: float = 0.1
@export_group("Colour")
@export var saturation: float = 1.1
@export var contrast: float = 1.0
@export var brightness: float = 1.0
@export_group("Bloom")
@export var bloom_strength: float = 1.2
@export_range(0.0, 1.0) var bloom_threshold: float = 0.66
@export var bloom_radius: float = 5.0
## How much of the bloom maps lit as indoors keep: their floors and walls are light almost
## everywhere, past the threshold, and the glow washes them out.
@export_range(0.0, 1.0) var indoor_bloom: float = 0.0
@export_group("Vignette")
@export_range(0.0, 1.0) var vignette_strength: float = 0.32
@export_group("")

var _material: ShaderMaterial = null
var _wanted: bool = false
var _clock: float = 0.0
var _last_origin: Vector2 = Vector2.ZERO
var _has_origin: bool = false
var _shift: Vector2 = Vector2.ZERO
var _clouds_on: bool = false
var _day_on: bool = false
var _colour_on: bool = false
var _vignette_on: bool = false
var _bloom_on: bool = false
var _weather_on: bool = false
## The mood showing now, blended toward the weather's: tint, then clouds, saturation, contrast,
## brightness, bloom and sun.
var _mood_tint: Color = Color.WHITE
var _mood: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 0.0])
var _last_delta: float = 0.0
const MAX_LIGHTS: int = 16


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
	_clouds_on = clouds
	_colour_on = colour
	_vignette_on = vignette
	_bloom_on = bloom
	_weather_on = on and TScreenEffects.is_on(TScreenEffects.WEATHER)
	_day_on = on and TScreenEffects.is_on(TScreenEffects.DAY_TIME)
	_wanted = clouds or colour or bloom or vignette or _day_on or _weather_on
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
	_last_delta = delta
	if not get_tree().paused:
		_clock += delta
	_update()


func _update() -> void:
	var shown_map: TesseraMap = get_tree().current_scene as TesseraMap
	var shown: bool = _wanted and shown_map != null and shown_map.get_properties().screen_effects and not _covered()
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
	_material.set_shader_parameter(&"view_origin", origin)
	_material.set_shader_parameter(&"stretch", stretch_of(get_viewport()))
	_material.set_shader_parameter(&"cloud_time", _clock)
	_material.set_shader_parameter(&"ground_3d", shown_map.has_ground_view())
	if shown_map.has_ground_view():
		_material.set_shader_parameter(&"ground_view", shown_map.ground_view())
	_light(get_tree().current_scene as TesseraMap, origin, view.get_scale())


## How `viewport`'s picture is stretched onto the window (canvas_items): offset in x, y and scale
## in z, w. The shader reads the screen in the window's pixels and turns them into the game's with
## it, so lamps, windows and clouds stay on the map at any window size (a 1280x720 window, a phone).
static func stretch_of(viewport: Viewport) -> Vector4:
	if viewport == null:
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var final: Transform2D = viewport.get_final_transform()
	return Vector4(final.origin.x, final.origin.y, final.get_scale().x, final.get_scale().y)


## Sets the map's light: the hour's tint outdoors, the cave's tint, the night and the lights near
## the view.
func _light(map: TesseraMap, origin: Vector2, zoom: Vector2) -> void:
	var lit: TMapProperties.Light = map.get_properties().resolved_light() if map != null else TMapProperties.Light.INDOORS
	var outdoors: bool = lit == TMapProperties.Light.OUTDOORS
	var tint: Color = Color.WHITE
	if _day_on and outdoors and day_tint != null:
		tint = day_tint.sample(fposmod(TDayTime.hour(), 24.0) / 24.0)
	_blend_mood(map if outdoors and _weather_on else null, map)
	tint = Color(tint.r * _mood_tint.r, tint.g * _mood_tint.g, tint.b * _mood_tint.b)
	var underground: bool = _day_on and lit == TMapProperties.Light.CAVE
	if underground:
		tint = underground_tint
	_material.set_shader_parameter(&"vignette", (vignette_strength + (underground_vignette if underground else 0.0)) if _vignette_on else 0.0)
	var night: float = 0.0
	if tint != Color.WHITE:
		night = clampf((lights_from - tint.get_luminance()) / maxf(lights_from - lights_full, 0.01), 0.0, 1.0)
	_material.set_shader_parameter(&"day_tint", Vector3(tint.r, tint.g, tint.b))
	_material.set_shader_parameter(&"night", night)
	_material.set_shader_parameter(&"cloud_strength", cloud_strength * _mood[0] * (1.0 - night * night_cloud_fade) if _clouds_on and outdoors else 0.0)
	var calm: float = clampf((1.0 - tint.get_luminance()) / maxf(1.0 - lights_full, 0.01), 0.0, 1.0) * tint_calm
	_material.set_shader_parameter(&"saturation", (lerpf(saturation, 1.0, calm) if _colour_on else 1.0) * _mood[1])
	_material.set_shader_parameter(&"contrast", (lerpf(contrast, 1.0, calm) if _colour_on else 1.0) * _mood[2])
	_material.set_shader_parameter(&"brightness", (brightness if _colour_on else 1.0) * _mood[3])
	var bloom_share: float = indoor_bloom if lit == TMapProperties.Light.INDOORS else 1.0
	_material.set_shader_parameter(&"bloom_strength", bloom_strength * _mood[4] * bloom_share if _bloom_on else 0.0)
	_material.set_shader_parameter(&"sun", _mood[5] * (1.0 - night))
	_material.set_shader_parameter(&"sun_lift", sun_lift)
	_material.set_shader_parameter(&"sun_warmth", Vector3(sun_warmth.r, sun_warmth.g, sun_warmth.b))
	_material.set_shader_parameter(&"sun_breath", sun_breath)
	_material.set_shader_parameter(&"sun_period", sun_period)
	_material.set_shader_parameter(&"sun_rays", sun_rays)
	var centre: Vector2 = (origin + get_viewport().get_visible_rect().size * 0.5) / zoom
	_windows(map if _day_on else null, centre, night)
	if night <= 0.0:
		_material.set_shader_parameter(&"light_count", 0)
		return
	var found_lights: Array[Array] = []
	for node: Node in get_tree().get_nodes_in_group(TesseraLight.GROUP):
		var lamp: TesseraLight = node as TesseraLight
		if lamp != null and lamp.is_visible_in_tree() and map.is_ancestor_of(lamp):
			var at: Vector2 = map.to_local(lamp.global_position)
			found_lights.append([at.distance_squared_to(centre), Vector3(at.x, at.y, lamp.radius), lamp.colour * lamp.energy])
	found_lights.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var places: PackedVector3Array = PackedVector3Array()
	var colours: PackedVector3Array = PackedVector3Array()
	for i: int in MAX_LIGHTS:
		if i < found_lights.size():
			var colour: Color = found_lights[i][2]
			places.append(found_lights[i][1] as Vector3)
			colours.append(Vector3(colour.r, colour.g, colour.b))
		else:
			places.append(Vector3(0.0, 0.0, 1.0))
			colours.append(Vector3.ZERO)
	_material.set_shader_parameter(&"light_count", mini(found_lights.size(), MAX_LIGHTS))
	_material.set_shader_parameter(&"lights", places)
	_material.set_shader_parameter(&"light_colours", colours)


## Gives the shader the lit windows of `map` nearest to `centre` (none without a map) and how lit
## they are at this `night`.
func _windows(map: TesseraMap, centre: Vector2, night: float) -> void:
	var found: Array[Array] = []
	if map != null:
		for node: Node in get_tree().get_nodes_in_group(TesseraWindowLight.GROUP):
			var window: TesseraWindowLight = node as TesseraWindowLight
			if window != null and window.is_visible_in_tree() and map.is_ancestor_of(window):
				var glass: Rect2 = window.glass_in(map)
				found.append([glass.get_center().distance_squared_to(centre), window, glass])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var count: int = mini(found.size(), MAX_LIGHTS)
	var glasses: PackedVector4Array = PackedVector4Array()
	var colours: PackedVector4Array = PackedVector4Array()
	var shapes: PackedVector4Array = PackedVector4Array()
	var drops: PackedFloat32Array = PackedFloat32Array()
	for i: int in MAX_LIGHTS:
		if i < count:
			var window: TesseraWindowLight = found[i][1] as TesseraWindowLight
			var glass: Rect2 = found[i][2] as Rect2
			glasses.append(Vector4(glass.position.x, glass.position.y, glass.size.x, glass.size.y))
			colours.append(Vector4(window.colour.r, window.colour.g, window.colour.b, window.glow))
			shapes.append(Vector4(window.halo, window.throw_length, window.throw_spread, window.throw_energy))
			drops.append(window.drop)
		else:
			glasses.append(Vector4.ZERO)
			colours.append(Vector4.ZERO)
			shapes.append(Vector4.ZERO)
			drops.append(0.0)
	_material.set_shader_parameter(&"window_count", count)
	_material.set_shader_parameter(&"window_strength", lerpf(window_day, 1.0, night))
	_material.set_shader_parameter(&"windows", glasses)
	_material.set_shader_parameter(&"window_colours", colours)
	_material.set_shader_parameter(&"window_shapes", shapes)
	_material.set_shader_parameter(&"window_drops", drops)


## Moves the mood showing toward the one of `map`'s weather (none: no mood) times the tone of
## `toned` (the map shown, whatever its light), at the blend's pace.
func _blend_mood(map: TesseraMap, toned: TesseraMap = null) -> void:
	var target_tint: Color = Color.WHITE
	var target: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 0.0])
	if map != null:
		var weather: int = TWeather.current(map)
		for mood: TScreenWeatherMood in weather_moods:
			if mood != null and int(mood.weather) == weather:
				target_tint = mood.tint
				target = PackedFloat32Array([mood.clouds, mood.saturation, mood.contrast, mood.brightness, mood.bloom, mood.sun])
	if toned != null:
		var wanted: TMapProperties.Tone = toned.get_properties().tone
		for tone: TScreenMapTone in map_tones:
			if tone != null and tone.tone == wanted and wanted != TMapProperties.Tone.NONE:
				target_tint = Color(target_tint.r * tone.tint.r, target_tint.g * tone.tint.g, target_tint.b * tone.tint.b)
				target[0] *= tone.clouds
				target[1] *= tone.saturation
				target[2] *= tone.contrast
				target[3] *= tone.brightness
				target[4] *= tone.bloom
	var pace: float = 1.0 if weather_blend_seconds <= 0.0 else clampf(_last_delta / weather_blend_seconds, 0.0, 1.0)
	_mood_tint = Color(move_toward(_mood_tint.r, target_tint.r, pace), move_toward(_mood_tint.g, target_tint.g, pace), move_toward(_mood_tint.b, target_tint.b, pace))
	for i: int in _mood.size():
		_mood[i] = move_toward(_mood[i], target[i], pace * 2.0)


## Whether a screen that fills the view is open (a battle, the bag): nothing of the map shows.
func _covered() -> bool:
	for open_screen: TGameScreen in TGameScreens.stack():
		if open_screen.opaque:
			return true
	return false
