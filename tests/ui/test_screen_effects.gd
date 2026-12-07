extends TTest
## The screen effects (`TScreenEffects`, `TesseraScreenEffects`): on by default, a setting each that
## the debug menu's Effects section switches (not on the options screen), and the layer giving the
## shader each effect's strength only while it is on. How they look is checked on captures
## (`~/.cache/tessera_tests/threads/fx.gd`).


func run() -> void:
	TSettings.user_path = "user://test_screen_effects.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TSettings.user_path))
	TGameBoot.ensure()
	await process_frame
	await process_frame
	check(TScreenEffects.is_on(TScreenEffects.ENABLED) and TScreenEffects.is_on(TScreenEffects.CLOUDS), "the effects are on by default")
	check(TSettings.option(TScreenEffects.ENABLED) == null and TSettings.option(TScreenEffects.CLOUDS) == null, "they are not on the options screen")
	check(TStartMenu.entry(&"effects") == null, "nor in the start menu")
	var entries: Array[TDebugMenu.Entry] = []
	for entry: TDebugMenu.Entry in TDebugMenu.entries(false):
		if entry.section == TScreenEffects.DEBUG_SECTION:
			entries.append(entry)
	check_eq(entries.size(), 9, "nine entries in the debug menu's Effects section: four effects, the master switch, the hour's light, the weather's mood, the hour and the weather")
	var layer: TesseraScreenEffects = TScreenEffects.node()
	check(layer != null and layer.is_inside_tree() and layer.layer == 1, "the effects layer sits just over the map")
	var material: ShaderMaterial = layer.screen.material as ShaderMaterial if layer != null else null
	check(material != null and not layer.visible, "hidden without a map")
	check(material != null and is_equal_approx(float(material.get_shader_parameter(&"cloud_strength")), layer.cloud_strength), "the shader gets the clouds")
	var bloom: TDebugMenu.Entry = TDebugMenu.entry(&"effects_bloom")
	check(bloom != null and str(bloom.status.call()) == TDebugBuiltin.on_off(true), "an entry shows its state")
	if bloom != null:
		bloom.action.call()
	check(not TScreenEffects.is_on(TScreenEffects.BLOOM) and float(material.get_shader_parameter(&"bloom_strength")) == 0.0, "choosing it switches the effect off, at no cost")
	check(float(material.get_shader_parameter(&"saturation")) > 1.0, "the others stay")
	TScreenEffects.toggle(TScreenEffects.ENABLED)
	check(float(material.get_shader_parameter(&"cloud_strength")) == 0.0 and is_equal_approx(float(material.get_shader_parameter(&"saturation")), 1.0), "the master switch off: the game as drawn")
	TScreenEffects.toggle(TScreenEffects.ENABLED)
	TScreenEffects.toggle(TScreenEffects.BLOOM)
	check(TScreenEffects.is_on(TScreenEffects.ENABLED) and TScreenEffects.is_on(TScreenEffects.BLOOM), "and back on")
	_test_hour(layer)
	_test_windows(layer, material)
	_test_scene_setting()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TSettings.user_path))


## A game may name its own effects scene (`tessera/effects/scene`); Kuronia's is the runtime's with a
## darker night.
func _test_scene_setting() -> void:
	var before: Variant = ProjectSettings.get_setting(TScreenEffects.SCENE_SETTING, "")
	check_eq(TScreenEffects.scene_path(), TScreenEffects.SCENE, "without the setting the runtime's scene")
	ProjectSettings.set_setting(TScreenEffects.SCENE_SETTING, "res://no_such_effects.tscn")
	check_eq(TScreenEffects.scene_path(), TScreenEffects.SCENE, "a scene that is not there falls back to the runtime's")
	var kuronia: String = "res://addons/tessera_kuronia/effects/kuronia_screen_effects.tscn"
	ProjectSettings.set_setting(TScreenEffects.SCENE_SETTING, kuronia)
	check_eq(TScreenEffects.scene_path(), kuronia, "the setting's scene is used")
	ProjectSettings.set_setting(TScreenEffects.SCENE_SETTING, before)
	var base: TesseraScreenEffects = (load(TScreenEffects.SCENE) as PackedScene).instantiate() as TesseraScreenEffects
	var own: TesseraScreenEffects = (load(kuronia) as PackedScene).instantiate() as TesseraScreenEffects
	check(own != null and own.day_tint.sample(0.0).get_luminance() < base.day_tint.sample(0.0).get_luminance() - 0.15, "Kuronia's night is darker")
	check(own != null and is_equal_approx(own.day_tint.sample(0.5).get_luminance(), base.day_tint.sample(0.5).get_luminance()), "and its noon the same")
	check(own != null and own.saturation <= 1.05 and own.bloom_threshold >= 0.8 and own.bloom_strength <= 0.6,
		"Kuronia's noon stays near the art as drawn: little saturation and a bloom only on the brightest parts")
	check(own != null and own.weather_moods.size() == base.weather_moods.size(), "and it has its own mood for every weather the runtime has")
	base.free()
	if own != null:
		own.free()


func _test_hour(layer: TesseraScreenEffects) -> void:
	check_eq(int(TSettings.value(TDayTime.HOUR)), TDayTime.REAL, "the hour is the device's by default")
	var seen: Array[int] = []
	for i: int in TDayTime.FIXED_HOURS.size() + 1:
		TDayTime.cycle()
		seen.append(int(TSettings.value(TDayTime.HOUR)))
	check_eq(seen, [6, 12, 18, 22, TDayTime.REAL] as Array[int], "the debug entry goes through 6, 12, 18, 22 and back to the real time")
	TSettings.set_value(TDayTime.HOUR, 22, false)
	check(is_equal_approx(TDayTime.hour(), 22.0) and TDayTime.status() == "22:00", "a fixed hour is the hour")
	var noon: Color = layer.day_tint.sample(12.0 / 24.0)
	var night: Color = layer.day_tint.sample(22.0 / 24.0)
	check(noon.is_equal_approx(Color.WHITE), "noon leaves the map as it is")
	check(night.get_luminance() < layer.lights_full and night.b > night.r, "night is dark and blue, dark enough for the lights to be full")
	layer.call("_process", 0.5)
	check(float(layer.get("_clock")) > 0.0, "the effects' clock runs")
	check(layer.underground_tint.get_luminance() < 0.8, "caves take their own darker tint instead of the hour's")
	var props: TMapProperties = TMapProperties.new()
	check_eq(props.resolved_light(), TMapProperties.Light.OUTDOORS, "a map is lit as outdoors by default")
	props.kind = TMapProperties.Kind.INDOOR
	check_eq(props.resolved_light(), TMapProperties.Light.INDOORS, "an indoor map as indoors")
	props.kind = TMapProperties.Kind.UNDERGROUND
	check_eq(props.resolved_light(), TMapProperties.Light.CAVE, "an underground map as a cave")
	props.light = TMapProperties.Light.OUTDOORS
	check_eq(props.resolved_light(), TMapProperties.Light.OUTDOORS, "and the map's own choice wins over its kind")
	check(props.screen_effects, "screen effects are drawn on a map unless its properties say no")
	var rain: TScreenWeatherMood = null
	var seen_moods: Array[int] = []
	for mood: TScreenWeatherMood in layer.weather_moods:
		seen_moods.append(int(mood.weather))
		if mood.weather == TMapProperties.Weather.RAIN:
			rain = mood
	check(seen_moods.size() == 11 and not seen_moods.has(int(TMapProperties.Weather.NONE)) and not seen_moods.has(int(TMapProperties.Weather.CLEAR)),
		"a mood for each weather but none and clear")
	check(rain != null and rain.saturation < 1.0 and rain.bloom < 0.5 and rain.tint.get_luminance() < 0.9, "rain mutes the colours and the glow and darkens the map")
	var sunny: TScreenWeatherMood = null
	for mood: TScreenWeatherMood in layer.weather_moods:
		if mood.weather == TMapProperties.Weather.HARSH_SUN:
			sunny = mood
	check(sunny != null and is_equal_approx(sunny.sun, 1.0) and sunny.tint.is_equal_approx(Color.WHITE) and is_zero_approx(rain.sun),
		"harsh sun brings the effects' sunlight with no tint; rain brings none")
	check(TScreenEffects.draws_sun(), "and the weather's own yellow tint stays out while the effects draw the sun")
	var snowy: TScreenMapTone = null
	for tone: TScreenMapTone in layer.map_tones:
		if tone.tone == TMapProperties.Tone.SNOW:
			snowy = tone
	check(snowy != null and snowy.bloom <= 0.2 and snowy.brightness < 1.0 and snowy.contrast > 1.0,
		"the snow tone keeps little of the glow, darkens a little and raises the contrast")
	check_eq(int(TMapProperties.new().tone), int(TMapProperties.Tone.NONE), "a map has no tone unless it is given one")
	var lamp: TesseraLight = TesseraLight.new()
	root.add_child(lamp)
	check(lamp.is_in_group(TesseraLight.GROUP), "a light joins the lights' group")
	lamp.queue_free()
	TSettings.set_value(TDayTime.HOUR, TDayTime.REAL, false)


func _test_windows(layer: TesseraScreenEffects, material: ShaderMaterial) -> void:
	var map: TesseraMap = TesseraMap.new()
	map.position = Vector2(40.0, 20.0)
	root.add_child(map)
	var window: TesseraWindowLight = TesseraWindowLight.new()
	window.position = Vector2(96.0, 48.0)
	window.size = Vector2(16.0, 12.0)
	window.colour = Color(0.4, 0.8, 1.0)
	map.add_child(window)
	check(window.is_in_group(TesseraWindowLight.GROUP), "a lit window joins its group")
	check(window.glass_in(map).is_equal_approx(Rect2(96.0, 48.0, 16.0, 12.0)), "its glass is in map pixels")
	layer.call("_windows", map, Vector2.ZERO, 0.0)
	check_eq(int(material.get_shader_parameter(&"window_count")), 1, "the shader gets the map's lit window")
	var glasses: PackedVector4Array = material.get_shader_parameter(&"windows") as PackedVector4Array
	check(glasses.size() == 16 and glasses[0].is_equal_approx(Vector4(96.0, 48.0, 16.0, 12.0)), "with its glass")
	check(is_equal_approx(float(material.get_shader_parameter(&"window_strength")), layer.window_day) and layer.window_day < 0.5,
		"by day it is faintly lit")
	layer.call("_windows", map, Vector2.ZERO, 1.0)
	check(is_equal_approx(float(material.get_shader_parameter(&"window_strength")), 1.0), "at night fully")
	map.properties = TMapProperties.new()
	map.properties.kind = TMapProperties.Kind.INDOOR
	layer.call("_light", map, Vector2.ZERO, Vector2.ONE)
	check(is_equal_approx(float(material.get_shader_parameter(&"bloom_strength")), layer.bloom_strength * layer.indoor_bloom) and layer.indoor_bloom < 0.5,
		"indoors the bloom keeps only its indoor share: light floors would wash out")
	map.properties.kind = TMapProperties.Kind.TOWN
	layer.call("_light", map, Vector2.ZERO, Vector2.ONE)
	check(float(material.get_shader_parameter(&"bloom_strength")) > float(layer.bloom_strength) * 0.5, "outdoors it is whole")
	layer.call("_windows", null, Vector2.ZERO, 1.0)
	check_eq(int(material.get_shader_parameter(&"window_count")), 0, "with the light of the hour off there are none")
	check(TesseraScreenEffects.stretch_of(null) == Vector4(0.0, 0.0, 1.0, 1.0), "no stretch without a viewport")
	var stretch: Vector4 = TesseraScreenEffects.stretch_of(root)
	var final: Transform2D = root.get_final_transform()
	check(stretch == Vector4(final.origin.x, final.origin.y, final.get_scale().x, final.get_scale().y) and stretch.z > 0.0,
		"the stretch from the game's pixels to the window's, for the shader to put the lights on the map at any window size")
	map.queue_free()
