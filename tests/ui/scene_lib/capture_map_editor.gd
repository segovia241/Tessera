extends SceneTree
## godot --path . --resolution 1440x900 -s res://tests/ui/scene_lib/capture_map_editor.gd -- <output folder> [locale]

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/map_editor_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var base: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_editor_capture")
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base.path_join("projects.json")
	app.settings_path = base.path_join("settings.cfg")
	app.locale_path = base.path_join("locale.cfg")
	app.projects_dir = base.path_join("projects")
	app.exports_dir = base.path_join("exports")
	app.manage_window = false
	root.add_child(app)
	await _frames(4)
	if args.size() > 1:
		TLocale.set_locale(args[1])
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Pokémon template", "path": ProjectSettings.globalize_path("res://templates/pokebw2")})
	app.push_screen(editor)
	await _frames(4)
	editor.open_map("res://maps/petalburg_city.tscn")
	await _frames(6)
	await _shot("01_petalburg_fit")
	editor.map_view.zoom_step(1)
	editor.map_view.set_grid(true)
	editor.tabs.selected = 1
	editor._show_tab(1)
	await _frames(6)
	await _shot("02_zoom_grid_layers")
	editor.open_map("res://maps/route_104.tscn")
	await _frames(6)
	await _shot("03_route_104")
	TProjectService.delete_dir(base)
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(6)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
