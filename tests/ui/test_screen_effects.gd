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
	check_eq(entries.size(), 8, "eight entries in the debug menu's Effects section: four effects, the master switch, the hour's light, the weather's mood and the hour")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TSettings.user_path))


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
	var lamp: TesseraLight = TesseraLight.new()
	root.add_child(lamp)
	check(lamp.is_in_group(TesseraLight.GROUP), "a light joins the lights' group")
	lamp.queue_free()
	TSettings.set_value(TDayTime.HOUR, TDayTime.REAL, false)
