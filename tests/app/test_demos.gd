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
	var dialog: TDemoDialog = TDemoDialog.new(demos)
	var scenes: int = 0
	for demo: Dictionary in demos:
		scenes += (demo.get("scenes", []) as Array).size()
	check_eq(dialog.scene_buttons.size(), scenes, "the dialog has one button per scene")
	var asked: Array = []
	dialog.play_requested.connect(func(demo: Dictionary, scene: String) -> void: asked.append([demo, scene]))
	dialog.scene_buttons[0].pressed.emit()
	check(asked.size() == 1 and asked[0][1] == String((demos[0].scenes as Array)[0].scene), "pressing it asks to play that scene")
	dialog.free()
	TProjectService.delete_dir(base_dir)


func _dependencies(scene_file: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var regex: RegEx = RegEx.new()
	regex.compile("path=\"(res://[^\"]+)\"")
	for m: RegExMatch in regex.search_all(FileAccess.get_file_as_string(scene_file)):
		out.append(m.get_string(1))
	return out
