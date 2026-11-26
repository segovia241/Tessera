extends TTest

var base_dir: String = ""


func run() -> void:
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/demos")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir)
	var registry: TModuleRegistry = TModuleRegistry.new()
	var demos: Array[Dictionary] = registry.demos()
	check(TAppModule.new().demos().is_empty(), "a module offers no demos unless it says so")
	check(not demos.is_empty(), "the modules of this build offer demos")
	var service: TProjectService = TProjectService.new(base_dir.path_join("projects.json"))
	var runner: TDemoRunner = TDemoRunner.new(service, base_dir.path_join("demos"))
	check_eq(runner.state, TDemoRunner.State.IDLE, "a new runner is idle")
	check_eq(runner.poll(), TDemoRunner.State.IDLE, "and stays idle until something starts")
	for demo: Dictionary in demos:
		var label: String = String(demo.get("name", ""))
		check(not label.is_empty() and not String(demo.get("description", "")).is_empty(), "demo %s has a name and a description" % label)
		var template: Dictionary = registry.find_template(StringName(demo.get("template", "")))
		check(not template.is_empty(), "demo %s names a project template of the build" % label)
		var project: String = runner.prepare(demo, template.get("overlays", []))
		check(not project.is_empty(), "demo %s is copied to a project of its own: %s" % [label, runner.last_error])
		check(FileAccess.file_exists(project.path_join("project.godot")), "with its project.godot")
		check(DirAccess.dir_exists_absolute(project.path_join("addons/tessera_runtime")), "and the runtime")
		check(service.list_projects().is_empty(), "without adding it to the recent projects")
		check(not (demo.get("scenes", []) as Array).is_empty(), "demo %s has scenes to play" % label)
		for entry: Dictionary in demo.get("scenes", []):
			var file: String = project.path_join(String(entry.get("scene", "")).trim_prefix("res://"))
			check(FileAccess.file_exists(file), "scene %s exists in the demo project" % String(entry.get("name", "")))
			for dep: String in _dependencies(file):
				check(FileAccess.file_exists(project.path_join(dep.trim_prefix("res://"))), "%s is in the demo project" % dep)
		check(not runner.prepare(demo, template.get("overlays", [])).is_empty(), "preparing it again over itself works")
		var settings: ConfigFile = ConfigFile.new()
		check(settings.load(project.path_join("project.godot")) == OK and settings.get_value("tessera", "debug/menu", false) == true, "the demo project keeps the debug menu in any build")
	var dialog: TDemoDialog = TDemoDialog.new(demos)
	var scenes: int = 0
	for demo: Dictionary in demos:
		scenes += (demo.get("scenes", []) as Array).size()
	check_eq(dialog.scene_buttons.size(), scenes, "the dialog has one button per scene")
	var asked: Array = []
	var as_project: Array = []
	dialog.play_requested.connect(func(demo: Dictionary, scene: Dictionary) -> void: asked.append([demo, scene]))
	dialog.project_requested.connect(func(demo: Dictionary, scene: Dictionary) -> void: as_project.append([demo, scene]))
	dialog.scene_buttons[0].pressed.emit()
	check(asked.size() == 1 and asked[0][1] == (demos[0].scenes as Array)[0], "pressing it asks to play that scene inside Tessera")
	check_eq(dialog.project_buttons.size(), demos.size(), "each demo can also be opened as a project")
	dialog.project_buttons[0].pressed.emit()
	check(as_project.size() == 1 and as_project[0][1] == (demos[0].scenes as Array)[0], "which uses its first scene")
	dialog.free()
	_test_runner_main_scene(runner, demos, registry)
	_test_playable_copies(demos)
	await _test_session()
	await _test_export_on_devices_that_cannot_launch()
	TProjectService.delete_dir(base_dir)


func _test_playable_copies(demos: Array[Dictionary]) -> void:
	for demo: Dictionary in demos:
		for entry: Dictionary in demo.get("scenes", []):
			if not entry.has("play"):
				continue
			var path: String = String(entry.play)
			check(ResourceLoader.exists(path), "the playable copy of %s is part of Tessera" % String(entry.name))
			var scene: PackedScene = load(path) as PackedScene
			var map: Node = scene.instantiate() if scene != null else null
			check(map is TesseraMap, "and is a map")
			if map == null:
				continue
			check(map.get_node_or_null("UI/TouchPad") is TesseraTouchPad, "with a touch pad for phones")
			for warp: Node in map.find_children("*", "", true, false):
				if warp is TesseraWarp:
					var target: String = String(warp.get("target_map"))
					check(target.is_empty() or ResourceLoader.exists(target), "whose warps lead to maps Tessera has (%s)" % target)
			for dep: String in _dependencies(ProjectSettings.globalize_path(path)):
				check(ResourceLoader.exists(dep), "%s needs %s, which Tessera has" % [String(entry.name), dep])
			map.free()


func _test_session() -> void:
	var demos: Array[Dictionary] = TModuleRegistry.new().demos()
	var path: String = String((demos[0].scenes as Array)[0].play)
	check(TDemoSession.start(self, "res://does/not/exist.tscn") == null, "a missing demo scene is refused")
	var session: TDemoSession = TDemoSession.start(self, path, "res://tests/fixtures/demo_return.tscn")
	check(session != null and TDemoSession.active == session, "a demo session starts")
	check(TDemoSession.start(self, path) == null, "and only one at a time")
	for i: int in 4:
		await process_frame
	check(current_scene is TesseraMap, "the demo map replaces the current scene")
	check(session.exit_button != null and session.exit_button.is_visible_in_tree(), "with a button to leave on top")
	check(not quit_on_go_back, "back on Android leaves the demo instead of quitting")
	session.leave()
	for i: int in 4:
		await process_frame
	check(TDemoSession.active == null, "leaving ends the session")
	check(current_scene != null and current_scene.name == &"DemoReturn", "and goes back to the app")
	check(not is_instance_valid(session), "without leaving the layer behind")
	check(not TMapTravel.is_traveling(), "or a travel in progress")


func _test_runner_main_scene(runner: TDemoRunner, demos: Array[Dictionary], registry: TModuleRegistry) -> void:
	var demo: Dictionary = demos[0]
	var overlays: Array = registry.find_template(StringName(demo.get("template", ""))).get("overlays", [])
	var scene: String = String((demo.scenes as Array)[-1].scene)
	var project: String = runner.export_to(base_dir.path_join("shared"), demo, overlays, scene)
	check_eq(project, base_dir.path_join("shared").path_join(TProjectService.folder_name_for(String(demo.name))), "an exported demo is a folder named after it")
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load(project.path_join("project.godot")), OK, "with a project.godot")
	check_eq(String(cfg.get_value("application", "run/main_scene", "")), scene, "whose main scene is the chosen map")
	check(scene != "res://addons/tessera_runtime/screens/title/title_boot.tscn", "a demo opens its own scene, not the title new projects start on")
	check(not FileAccess.file_exists(project.path_join(".gdignore")), "and nothing that hides it from Godot")
	var first: String = String((demo.scenes as Array)[0].scene)
	runner.export_to(base_dir.path_join("shared"), demo, overlays, first)
	check_eq(cfg.load(project.path_join("project.godot")), OK, "exporting again reuses the folder")
	check_eq(String(cfg.get_value("application", "run/main_scene", "")), first, "with the new map as main scene")
	check(TDemoRunner.shared_dir(base_dir.path_join("fallback")) != "", "there is always a folder to export to")


func _test_export_on_devices_that_cannot_launch() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(360, 800)
	root.add_child(viewport)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base_dir.path_join("app/projects.json")
	app.settings_path = base_dir.path_join("app/settings.cfg")
	app.locale_path = base_dir.path_join("app/locale.cfg")
	app.projects_dir = base_dir.path_join("app/projects")
	app.manage_window = false
	viewport.add_child(app)
	for i: int in 3:
		await process_frame
	var screen: TProjectManagerScreen = app.current_screen() as TProjectManagerScreen
	check(screen.demos_button != null and screen.demos_button.is_visible_in_tree(), "the demos button shows even where demos cannot be launched")
	screen.demo_launch = false
	screen.demo_export_dir = base_dir.path_join("device")
	var demo: Dictionary = app.modules.demos()[0]
	var scene: String = String((demo.scenes as Array)[0].scene)
	check(screen.play_demo(demo, scene), "choosing a demo there copies it instead of launching it")
	for i: int in 3:
		await process_frame
	var project: String = base_dir.path_join("device").path_join(TProjectService.folder_name_for(String(demo.name)))
	check(FileAccess.file_exists(project.path_join("project.godot")), "the demo project is in the export folder")
	check(not app.service.find_project(project).is_empty(), "and in the list of projects")
	check(screen.demo_runner.state == TDemoRunner.State.IDLE, "no engine process was started")
	var shown: Array[Node] = app.overlay.find_children("*", "TDemoExportedDialog", true, false)
	check(shown.size() == 1, "a dialog tells where the project is")
	if shown.size() == 1:
		var exported: TDemoExportedDialog = shown[0] as TDemoExportedDialog
		check_eq(exported.path_label.text, project, "with its path")
		var problems: PackedStringArray = TUiFit.problems(exported.panel, Rect2(Vector2.ZERO, Vector2(viewport.size)))
		check(problems.is_empty(), "and fits a phone screen: %s" % ", ".join(problems))
	viewport.queue_free()
	await process_frame


func _dependencies(scene_file: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var regex: RegEx = RegEx.new()
	regex.compile("path=\"(res://[^\"]+)\"")
	for m: RegExMatch in regex.search_all(FileAccess.get_file_as_string(scene_file)):
		out.append(m.get_string(1))
	return out
