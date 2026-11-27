extends SceneTree

var _out: String = ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = _out.path_join("projects.json")
	app.projects_dir = _out
	root.add_child(app)
	for i: int in 10:
		await process_frame
	var template: Dictionary = app.modules.find_template(&"pokebw2")
	var name: String = "Play Check %d" % (Time.get_unix_time_from_system() as int)
	var info: Dictionary = app.service.create_project(name, _out, template.get("overlays", []), Vector2i.ZERO,
		template.get("screens", {}) as Dictionary, PackedStringArray(template.get("art", [])))
	print("PLAYCHECK created=", info.get("path", app.service.last_error))
	app.open_project(String(info.get("path", "")))
	for i: int in 30:
		await process_frame
	var editor: TEditorScreen = app.current_screen() as TEditorScreen
	print("PLAYCHECK editor=", editor != null, " button=", editor.play_button != null and not editor.play_button.disabled)
	editor.play_button.pressed.emit()
	var start: int = Time.get_ticks_msec()
	while editor.play_runner != null and editor.play_runner.poll() == TDemoRunner.State.IMPORTING and Time.get_ticks_msec() - start < 400000:
		await process_frame
	print("PLAYCHECK imported in ", (Time.get_ticks_msec() - start) / 1000, "s state=", editor.play_runner.state if editor.play_runner else -1)
	var pid: int = editor.play_runner._pid
	for i: int in 600:
		await process_frame
	var alive: bool = pid > 0 and OS.is_process_running(pid)
	print("PLAYCHECK game pid=", pid, " running after ~10s=", alive)
	if alive:
		OS.kill(pid)
	print("PLAYCHECK path=", info.get("path", ""))
	quit()
