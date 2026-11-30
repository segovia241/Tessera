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
	check_eq(entries.size(), 5, "five entries in the debug menu's Effects section")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TSettings.user_path))
