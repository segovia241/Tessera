extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_flags.gd -- <output folder>

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/flags/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TGameBoot.ensure()
	TSave.new_game()
	TranslationServer.set_locale("en")
	var state: TGameState = TSave.state()
	state.set_flag(&"FLAG_BADGE01_GET")
	state.set_flag(&"FLAG_BADGE02_GET")
	state.set_flag(&"FLAG_MET_BIANCA")
	state.set_flag(&"FLAG_HIDE_ROUTE_19_POTION")
	state.set_var(&"VAR_ROUTE_20_STATE", 3)
	state.set_text(&"TEXT_RIVAL_NAME", "Hugh")
	var map: TesseraMap = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(6)
	TGameScreens.close_all()
	await _frames(3)
	var flags: TDebugMenu.Entry = TDebugMenu.entry(TDebugFlags.ENTRY)
	TGameScreens.open(self, TDebugMenu.SCREEN_ID)
	await _shot("flags_debug_menu")
	TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: flags})
	await _shot("flags_menu")
	var top: Array[TDebugMenu.Entry] = flags.children()
	var badges: TDebugMenu.Entry = _named(top, "Badges")
	if badges != null:
		TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: badges})
		await _shot("flags_badges")
		TGameScreens.close(TGameScreens.top())
	var field: TDebugMenu.Entry = _named(top, "Field")
	if field != null:
		TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: field})
		await _shot("flags_field")
		TGameScreens.close(TGameScreens.top())
	var scripts: TDebugMenu.Entry = _named(top, "Script flags")
	if scripts != null:
		TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: scripts})
		await _shot("flags_scripts")
		var number: TDebugMenu.Entry = _named(scripts.children(), "VAR_ROUTE_20_STATE")
		if number != null:
			TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: number})
			await _shot("flags_number")
	quit()


func _named(entries: Array[TDebugMenu.Entry], title: String) -> TDebugMenu.Entry:
	for entry: TDebugMenu.Entry in entries:
		if entry.text() == title:
			return entry
	return null


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(12)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
