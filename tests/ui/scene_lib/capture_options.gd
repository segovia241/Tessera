extends SceneTree
## Shows the options screen and the debug menu through the shared `TesseraScreenHost` and saves a
## PNG of each state (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_options.gd -- <output folder>
## `options*.png` are the screen the id `options` opens (the module's when it is in the build),
## `plain*.png` the runtime's own scene, `debug*.png` the debug menu. Options and saves go to a
## scratch folder.

const PLAIN_SCENE: String = "res://addons/tessera_runtime/screens/options/options_screen.tscn"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/options")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	await _options("options", TGameScreens.open(self, TOptionsScreen.SCREEN_ID) as TOptionsScreen)
	if TGameScreens.scene_path(TOptionsScreen.SCREEN_ID) != PLAIN_SCENE:
		var plain: TOptionsScreen = (load(PLAIN_SCENE) as PackedScene).instantiate() as TOptionsScreen
		TGameScreens.push(self, plain, TOptionsScreen.SCREEN_ID)
		await _options("plain", plain)
	var debug: TDebugScreen = TDebugMenu.open(self) as TDebugScreen
	await _shot("debug")
	debug.run(TDebugMenu.entry(TDebugBuiltin.FPS))
	debug.run(TDebugMenu.entry(TDebugBuiltin.SAVE))
	debug.select_item(debug.row_of(TDebugBuiltin.FPS))
	await _shot("debug_fps")
	debug.run(TDebugMenu.entry(TDebugBuiltin.FPS))
	debug.run(TDebugMenu.entry(TDebugBuiltin.LANGUAGE))
	await _shot("debug_language")
	TGameScreens.close_all()
	TSettings.clear()
	TDebugMenu.clear()
	DirAccess.remove_absolute(TSettings.user_path)
	quit()


func _options(prefix: String, options: TOptionsScreen) -> void:
	await _shot(prefix)
	_press(options, TPad.DPAD_DOWN)
	_press(options, TPad.DPAD_LEFT)
	_press(options, TPad.DPAD_LEFT)
	_press(options, TPad.DPAD_LEFT)
	await _shot(prefix + "_volume")
	options.select_item(options.row_of(TSettings.DISPLAY_FULLSCREEN))
	await _shot(prefix + "_display")
	options.select_item(options.option_rows[options.option_rows.size() - 1])
	await _shot(prefix + "_end")
	TSettings.set_value(TSettings.LANGUAGE, "es")
	options.select_item(options.row_of(TSettings.DISPLAY_SCALE))
	await _shot(prefix + "_es")
	TSettings.set_value(TSettings.LANGUAGE, "en")
	TSettings.set_value(TSettings.DISPLAY_SCALE, int(TesseraScreenHost.ScaleMode.FIT))
	root.size = Vector2i(1100, 700)
	await _shot(prefix + "_fit")
	TSettings.reset_described()
	root.size = Vector2i(1280, 720)
	options.select_item(options.back_button)
	await _shot(prefix + "_back")
	options.close()


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _shot(name: String) -> void:
	for i: int in 20:
		await process_frame
	var host: TesseraScreenHost = TGameScreens.host()
	print("%s: window %s content %s scale %s" % [name, root.size, host.content_rect(), host.content_scale])
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_invisible():
		print("%s: the window is not being drawn (locked or hidden session); saving the host's content scaled instead" % name)
		image = host.viewport.get_texture().get_image()
		var shown: Vector2i = Vector2i(host.content_rect().size)
		image.resize(shown.x, shown.y, Image.INTERPOLATE_NEAREST)
	image.save_png(out.path_join(name + ".png"))
