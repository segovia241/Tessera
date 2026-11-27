extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/app/capture_marts_tab.gd -- <project> <out.png>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = args[1].get_base_dir().path_join("projects.json")
	root.add_child(app)
	for i: int in 10:
		await process_frame
	app.open_project(args[0])
	for i: int in 40:
		await process_frame
	var editor: TEditorScreen = app.current_screen() as TEditorScreen
	editor.show_tab_id(&"marts")
	for i: int in 30:
		await process_frame
	root.get_texture().get_image().save_png(args[1])
	quit()
