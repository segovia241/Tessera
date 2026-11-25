extends SceneTree

const SIZES: Dictionary = {
	"phone": [Vector2i(360, 800), 2],
	"desktop": [Vector2i(1280, 720), 1],
}

var out_dir: String = ""
var work_dir: String = ""


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture.gd needs a display: run without --headless")
		quit(1)
		return
	out_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/screens")
	work_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/capture")
	TProjectService.delete_dir(work_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_seed_projects()
	await process_frame
	for mode: StringName in [TAppSettings.MODE_LIGHT, TAppSettings.MODE_DARK]:
		for size_name: String in SIZES:
			await _capture_all(mode, size_name)
	TProjectService.delete_dir(work_dir)
	print("Screens saved to ", out_dir)
	quit(0)


func _seed_projects() -> void:
	var service: TProjectService = TProjectService.new(work_dir.path_join("projects.json"))
	var now: int = int(Time.get_unix_time_from_system())
	var seeds: Array = [["Crystal Caves", 300], ["Harbor Town Quest", 7200], ["Moonlit Forest", 90000], ["Sky Islands", 400000], ["Untitled Dungeon", 3000000]]
	for s: Array in seeds:
		service.create_project(String(s[0]), work_dir.path_join("projects"))
	for p: Dictionary in service._projects:
		for s: Array in seeds:
			if p["name"] == s[0]:
				p["last_opened"] = now - int(s[1])
	service.save_registry()


func _make_app(mode: StringName, size_name: String) -> Array:
	var spec: Array = SIZES[size_name]
	var logical: Vector2i = spec[0]
	var factor: int = spec[1]
	var viewport: SubViewport = SubViewport.new()
	viewport.size = logical * factor
	viewport.size_2d_override = logical
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	root.add_child(viewport)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = work_dir.path_join("projects.json")
	app.projects_dir = work_dir.path_join("projects")
	app.exports_dir = work_dir.path_join("exports")
	var settings: TAppSettings = TAppSettings.new(work_dir.path_join("settings_%s.cfg" % mode))
	settings.theme_mode = mode
	app.settings = settings
	app.manage_window = false
	viewport.add_child(app)
	return [viewport, app]


func _shot(viewport: SubViewport, file: String) -> void:
	await create_timer(0.35).timeout
	for i: int in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.save_png(out_dir.path_join(file + ".png"))


func _capture_all(mode: StringName, size_name: String) -> void:
	var prefix: String = "%s_%s_" % [size_name, mode]
	var made: Array = _make_app(mode, size_name)
	var viewport: SubViewport = made[0]
	var app: TesseraApp = made[1]
	await _shot(viewport, prefix + "1_projects")
	var manager: TProjectManagerScreen = app.current_screen() as TProjectManagerScreen
	var dialog: TCreateProjectDialog = manager.show_create_dialog()
	await _shot(viewport, prefix + "2_new_project")
	dialog.name_field.text = ""
	dialog.validate()
	await _shot(viewport, prefix + "3_new_project_error")
	dialog.close()
	var first: String = String(app.service.list_projects()[0]["path"])
	var confirm: TConfirmDialog = manager.confirm_delete(first)
	await _shot(viewport, prefix + "4_confirm_delete")
	confirm.close()
	manager.export_project(first)
	await _shot(viewport, prefix + "5_toast")
	for child: Node in app.overlay.get_children():
		child.queue_free()
	app.open_project(first)
	await _shot(viewport, prefix + "6_editor")
	var editor: TEditorScreen = app.current_screen() as TEditorScreen
	if editor.split.is_phone:
		editor.split.set_side_open(true)
		await _shot(viewport, prefix + "7_editor_sheet")
	app.pop_screen()
	app.open_settings()
	await _shot(viewport, prefix + "8_settings")
	viewport.queue_free()
	var empty: Array = _make_app(mode, size_name)
	var empty_app: TesseraApp = empty[1]
	empty_app.service.registry_path = work_dir.path_join("none.json")
	empty_app.service.load_registry()
	(empty_app.current_screen() as TProjectManagerScreen).refresh()
	await _shot(empty[0], prefix + "0_empty")
	(empty[0] as SubViewport).queue_free()
	await process_frame
