extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_debug_screens.gd -- <output folder>

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/debug_screens/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TGameBoot.ensure()
	TSave.new_game()
	var map: TesseraMap = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(6)
	TGameScreens.close_all()
	await _frames(3)
	TGameScreens.open(self, TDebugMenu.SCREEN_ID)
	await _shot("debug_menu")
	TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: TDebugMenu.entry(TDebugBuiltin.SCREENS)})
	await _shot("debug_open_screen")
	TGameScreens.close_all()
	for entry: TDebugMenu.Entry in TDebugBuiltin.screen_entries():
		if entry.text() == "summary":
			entry.action.call()
	await _shot("debug_summary")
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(12)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
