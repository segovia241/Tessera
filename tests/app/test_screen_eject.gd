extends TTest

const NOT_COPIED: Array[StringName] = [&"debug"]


func run() -> void:
	_test_manifest()
	_test_project()


func _module_screens() -> Dictionary:
	var module: TAppModule = load("res://app/modules/pokebw2/module.gd").new() as TAppModule
	return module.project_templates()[0].get("screens", {}) as Dictionary


func _test_manifest() -> void:
	TGameBoot.ensure()
	var expected: Dictionary = TScreenEject.screens_for(_module_screens())
	for id: StringName in TGameScreens.ids():
		if NOT_COPIED.has(id):
			continue
		check(expected.has(String(id)), "every registered screen is copied into projects: add '%s' to the module's SCREENS or TScreenEject.RUNTIME_SCREENS" % id)
		if expected.has(String(id)):
			check_eq(expected[String(id)], TGameScreens.scene_path(id), "the copied scene of '%s' is the one the game registers" % id)


func _test_project() -> void:
	var parent: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/screen_eject")
	TProjectService.delete_dir(parent)
	DirAccess.make_dir_recursive_absolute(parent)
	var service: TProjectService = TProjectService.new()
	service.prefer_bundles = false
	var module: TAppModule = load("res://app/modules/pokebw2/module.gd").new() as TAppModule
	var template: Dictionary = module.project_templates()[0]
	var made: Dictionary = service.create_project("Eject", parent, template["overlays"], Vector2i.ZERO, template["screens"], PackedStringArray(template["art"]))
	check(not made.is_empty(), "project created (%s)" % service.last_error)
	if made.is_empty():
		return
	var dir: String = str(made["path"])
	var config: ConfigFile = ConfigFile.new()
	check_eq(config.load(dir.path_join("project.godot")), OK, "project.godot loads")
	for id: String in ["party", "summary", "options", "start_menu", "message"]:
		var scene: String = str(config.get_value("tessera", "screens/" + id, ""))
		check(scene.begins_with("res://screens/%s/" % id), "%s points at the project's copy (%s)" % [id, scene])
		check(FileAccess.file_exists(dir.path_join(scene.trim_prefix("res://"))), "%s: the copied scene exists" % id)
	check(not config.has_section_key("tessera", "screens/debug"), "the debug menu is not copied")
	var party: String = dir.path_join("screens/party")
	var scripts: int = 0
	for file: String in DirAccess.get_files_at(party):
		if file.get_extension() == "gd":
			scripts += 1
	check_eq(scripts, 0, "scripts stay in the addon")
	var text: String = FileAccess.get_file_as_string(party.path_join("party_screen.tscn"))
	check(not text.contains("uid=\"uid://"), "copies carry no UID of the originals")
	check(text.contains("res://addons/tessera_pokebw2/screens/party/t_party_screen.gd"), "the scene still runs the addon's script")
	check(text.contains("res://screens/party/party_plate.tscn") and not text.contains("res://addons/tessera_pokebw2/screens/party/party_plate.tscn"), "parts of the screen point at their copies")
	check(text.contains("res://screens/art/bw2/ui/party/"), "art points at the project's copy")
	check(FileAccess.file_exists(dir.path_join("screens/art/bw2/ui/party/background.png")), "the art is copied")
	TProjectService.delete_dir(parent)
