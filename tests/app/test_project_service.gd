extends TTest

var base_dir: String = ""


func run() -> void:
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/project_service")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir)
	var registry: String = base_dir.path_join("projects.json")
	var projects_dir: String = base_dir.path_join("projects")
	_test_create_list_delete(registry, projects_dir)
	_test_minimal_sources(registry, projects_dir)
	_test_overlay_and_modules(registry, projects_dir)
	_test_bundles(registry, projects_dir)
	_test_defaults()
	_test_size(registry, projects_dir)
	_test_links(registry, projects_dir)
	_test_partial_failure(registry, projects_dir)
	_test_webrtc(registry, projects_dir)
	TProjectService.delete_dir(base_dir)
	check(not DirAccess.dir_exists_absolute(base_dir), "test folder cleaned up")


func _test_size(registry: String, projects_dir: String) -> void:
	var service: TProjectService = TProjectService.new(registry)
	var base: Vector2i = TProjectService.read_project_size("res://templates/game_base/project.godot")
	check_eq(base, TProjectService.DEFAULT_SIZE, "the base template uses the default resolution")
	check(not service.validate_size(Vector2i(10, 10)).is_empty(), "a tiny resolution is rejected")
	check(service.validate_size(Vector2i(256, 192)).is_empty(), "a small pixel-art resolution is accepted")
	check(service.create_project("Tiny", projects_dir, [], Vector2i(10, 10)).is_empty(), "and stops the project from being created")
	check(not DirAccess.dir_exists_absolute(projects_dir.path_join("Tiny")), "without leaving a folder")
	var info: Dictionary = service.create_project("Sized", projects_dir, [], Vector2i(256, 192))
	check(not info.is_empty(), "a project is created with its own resolution: " + service.last_error)
	var file: String = projects_dir.path_join("Sized/project.godot")
	check_eq(TProjectService.read_project_size(file), Vector2i(256, 192), "the resolution is in its project.godot")
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load(file), OK, "which still parses")
	check_eq(int(cfg.get_value("display", "window/size/window_width_override", 0)), 1024, "the window is a whole multiple of it")
	check_eq(int(cfg.get_value("display", "window/size/window_height_override", 0)), 768, "in both axes")
	check_eq(String(cfg.get_value("application", "config/name", "")), "Sized", "and the name is still there")
	check_eq(TProjectService.window_size_for(Vector2i(640, 360)), Vector2i(1280, 720), "640x360 opens at twice its size")
	var plain: Dictionary = service.create_project("Plain", projects_dir)
	check_eq(TProjectService.read_project_size(String(plain.get("path", "")).path_join("project.godot")), base, "without a resolution the template's stays")
	var plain_file: String = String(plain.get("path", "")).path_join("project.godot")
	check_eq(TProjectService.read_draw_mode("res://templates/game_base/project.godot"), TProjectService.DrawMode.HD, "the base template draws at the screen's resolution")
	check_eq(TProjectService.read_draw_mode(plain_file), TProjectService.DrawMode.HD, "a new project draws in HD by default")
	check(FileAccess.get_file_as_string(plain_file).contains("window/stretch/mode=\"canvas_items\""), "written as Godot's canvas_items stretch")
	var pixel: Dictionary = service.create_project("Pixel", projects_dir, [], Vector2i.ZERO, {}, PackedStringArray(), {}, PackedStringArray(), TProjectService.DrawMode.PIXEL)
	var pixel_file: String = String(pixel.get("path", "")).path_join("project.godot")
	check_eq(TProjectService.read_draw_mode(pixel_file), TProjectService.DrawMode.PIXEL, "the pixel drawing can be chosen")
	var pixel_cfg: ConfigFile = ConfigFile.new()
	check(pixel_cfg.load(pixel_file) == OK and String(pixel_cfg.get_value("display", "window/stretch/mode", "")) == "viewport", "as Godot's viewport stretch, once, in a file that still parses")
	check_eq(FileAccess.get_file_as_string(pixel_file).count("window/stretch/mode="), 1, "the setting is replaced, not added twice")
	service.delete_project(projects_dir.path_join("Sized"))
	service.delete_project(projects_dir.path_join("Plain"))
	service.delete_project(projects_dir.path_join("Pixel"))


func _test_create_list_delete(registry: String, projects_dir: String) -> void:
	var service: TProjectService = TProjectService.new(registry)
	check_eq(service.list_projects().size(), 0, "empty registry")
	check(not service.validate_name("  ").is_empty(), "blank name rejected")
	check(service.validate_name("Hero's Quest").is_empty(), "normal name accepted")
	var info: Dictionary = service.create_project("Hero's Quest", projects_dir)
	check(not info.is_empty(), "project created: " + service.last_error)
	var path: String = projects_dir.path_join("Hero's Quest")
	check_eq(String(info.get("path", "")), path, "project path")
	check(FileAccess.file_exists(path.path_join("project.godot")), "project.godot written")
	var text: String = FileAccess.get_file_as_string(path.path_join("project.godot"))
	check(text.contains("config/name=\"Hero's Quest\""), "project name in project.godot")
	check(not DirAccess.dir_exists_absolute(path.path_join(".godot")), "no .godot cache copied")
	_check_copied("res://templates/game_base", path)
	_check_copied("res://addons/tessera_runtime", path.path_join("addons/tessera_runtime"))
	var game_project: ConfigFile = ConfigFile.new()
	check_eq(game_project.load(path.path_join("project.godot")), OK, "new project.godot parses")
	check_eq(int(game_project.get_value("debug", "gdscript/warnings/untyped_declaration", 0)), 2, "a new project rejects untyped declarations")
	check_eq(int(game_project.get_value("debug", "gdscript/warnings/inferred_declaration", 0)), 2, "and inferred ones")
	var rules: Dictionary = game_project.get_value("debug", "gdscript/warnings/directory_rules", {})
	check(rules.get("res://addons/tessera_runtime", 0) == 1 and rules.get("res://addons", 1) == 0, "for the runtime, not for other addons")
	check_eq(int(ProjectSettings.get_setting("debug/gdscript/warnings/inferred_declaration", 0)), 2, "Tessera itself rejects inferred declarations")
	check_eq(int(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration", 0)), 2, "and untyped ones")
	check_eq(int((ProjectSettings.get_setting("debug/gdscript/warnings/directory_rules", {}) as Dictionary).get("res://addons", 0)), 1, "in its addons too")
	var main_scene: String = String(game_project.get_value("application", "run/main_scene", ""))
	check_eq(main_scene, "res://addons/tessera_runtime/screens/title/title_boot.tscn", "a new project starts on the title")
	check(FileAccess.file_exists(path.path_join(main_scene.trim_prefix("res://"))), "and has the boot scene that opens it")
	var start: String = String(game_project.get_value("tessera", "game/start", ""))
	check_eq(start, "res://maps/start_map.tscn", "New Game goes to the demo map")
	check(FileAccess.file_exists(path.path_join(start.trim_prefix("res://"))), "which the project has")
	var translations: PackedStringArray = game_project.get_value("internationalization", "locale/translations", PackedStringArray())
	check(translations.has("res://addons/tessera_runtime/i18n/runtime.en.translation"), "new project registers the runtime translations")
	check(translations.has("res://i18n/game.en.translation"), "new project registers the game translations")
	for file: String in ["addons/tessera_runtime/i18n/runtime.csv", "addons/tessera_runtime/i18n/runtime.csv.import", "i18n/game.csv", "i18n/game.csv.import"]:
		check(FileAccess.file_exists(path.path_join(file)), "new project has %s" % file)
	check(not service.validate_destination("Hero's Quest", projects_dir).is_empty(), "existing folder rejected")
	check(service.create_project("Hero's Quest", projects_dir).is_empty(), "second create fails")
	service.create_project("Second", projects_dir)
	var reloaded: TProjectService = TProjectService.new(registry)
	var list: Array[Dictionary] = reloaded.list_projects()
	check_eq(list.size(), 2, "registry persisted")
	var zip_path: String = base_dir.path_join("exports/hero.zip")
	check_eq(reloaded.export_zip(path, zip_path), OK, "zip exported")
	var reader: ZIPReader = ZIPReader.new()
	check_eq(reader.open(zip_path), OK, "zip opens")
	var files: PackedStringArray = reader.get_files()
	check(files.has("Hero's Quest/project.godot"), "zip has project.godot under the project folder")
	reader.close()
	check_eq(reloaded.delete_project(path), OK, "project deleted")
	check(not DirAccess.dir_exists_absolute(path), "folder removed")
	check_eq(reloaded.list_projects().size(), 1, "registry updated after delete")
	check(reloaded.delete_project(base_dir.path_join("exports")) != OK, "refuses to delete non-project folders")
	check(DirAccess.dir_exists_absolute(base_dir.path_join("exports")), "non-project folder kept")


func _check_copied(res_dir: String, dest: String) -> void:
	var dir: DirAccess = DirAccess.open(res_dir)
	if dir == null:
		return
	dir.include_hidden = true
	for file: String in dir.get_files():
		if file in TProjectService.TEMPLATE_MARKERS and res_dir.begins_with("res://templates/"):
			check(not FileAccess.file_exists(dest.path_join(file)), "%s marks the template for Tessera but is not copied" % file)
			continue
		check(FileAccess.file_exists(dest.path_join(file)), "copied %s/%s" % [res_dir, file])
	for sub: String in dir.get_directories():
		if sub not in TProjectService.SKIPPED_DIRS:
			_check_copied(res_dir.path_join(sub), dest.path_join(sub))


func _test_minimal_sources(registry: String, projects_dir: String) -> void:
	var service: TProjectService = TProjectService.new(registry)
	service.base_sources = [["res://does/not/exist", "."]]
	var info: Dictionary = service.create_project("Bare", projects_dir)
	check(not info.is_empty(), "works with missing template sources")
	var text: String = FileAccess.get_file_as_string(projects_dir.path_join("Bare/project.godot"))
	check(text.contains("config/name=\"Bare\"") and text.contains("config_version=5"), "minimal project.godot generated")
	var file: String = base_dir.path_join("named.godot")
	TProjectService._write_text(file, "config_version=5\n\n[application]\n\nconfig/name=\"Old\"\nrun/main_scene=\"res://a.tscn\"\n\n[display]\n")
	TProjectService.write_project_name(file, "New \"One\"")
	var replaced: String = FileAccess.get_file_as_string(file)
	check(replaced.contains("config/name=\"New \\\"One\\\"\"") and not replaced.contains("Old") and replaced.contains("run/main_scene"), "name replaced in place")


func _test_overlay_and_modules(registry: String, projects_dir: String) -> void:
	var modules: TModuleRegistry = TModuleRegistry.new("res://tests/fixtures/modules", "")
	check_eq(modules.modules.size(), 1, "fixture module discovered")
	check_eq(modules.editor_tabs().size(), 1, "module tab listed")
	var template: Dictionary = modules.find_template(&"sample_template")
	check(not template.is_empty(), "module template found")
	var service: TProjectService = TProjectService.new(registry)
	var info: Dictionary = service.create_project("Overlay", projects_dir, template.get("overlays", []))
	check(not info.is_empty(), "project with overlay created")
	check(FileAccess.file_exists(projects_dir.path_join("Overlay/OVERLAY.txt")), "overlay file copied")
	check(FileAccess.file_exists(projects_dir.path_join("Overlay/data/sample.json")), "overlay subfolder copied")
	check_eq(TModuleRegistry.new("res://does/not/exist", "").modules.size(), 0, "no modules when folder is absent")
	var from_addons: TModuleRegistry = TModuleRegistry.new("res://does/not/exist", "res://tests/fixtures/addon_modules")
	check(from_addons.modules.size() == 1 and from_addons.modules[0].id == &"sample_addon", "an addon's own app module (app/module.gd) is found, an addon without one skipped")
	check(not from_addons.find_template(&"sample_addon_template").is_empty(), "with its project template")


## A template with `webrtc: true` gets the WebRTC plugin as an overlay and the project lists it as a
## GDExtension; without the plugin in the app, the project is made without it.
func _test_webrtc(registry: String, projects_dir: String) -> void:
	var registry_modules: TModuleRegistry = TModuleRegistry.new()
	var kuronia: Dictionary = registry_modules.find_template(&"kuronia")
	if not kuronia.is_empty():
		var pairs: Array = (kuronia.get("overlays", []) as Array).filter(func(pair: Array) -> bool: return pair[0] == TProjectService.WEBRTC_SOURCE)
		check_eq(pairs.size(), 1, "Kuronia's template asks for the WebRTC plugin")
	var plugin: String = base_dir.path_join("plugin/webrtc_native")
	DirAccess.make_dir_recursive_absolute(plugin)
	_write(plugin.path_join(TProjectService.WEBRTC_EXTENSION), "[configuration]\n")
	var service: TProjectService = TProjectService.new(registry)
	var info: Dictionary = service.create_project("Online", projects_dir, [[plugin, TProjectService.WEBRTC_DEST]])
	var dest: String = projects_dir.path_join("Online")
	check(not info.is_empty() and FileAccess.file_exists(dest.path_join(TProjectService.WEBRTC_DEST).path_join(TProjectService.WEBRTC_EXTENSION)),
		"the plugin is copied into the game")
	check_eq(FileAccess.get_file_as_string(dest.path_join(".godot/extension_list.cfg")).strip_edges(),
		"res://addons/webrtc_native/webrtc_native.gdextension", "and listed as an extension, as the editor's import does")
	info = service.create_project("Offline", projects_dir, [["res://does/not/exist", TProjectService.WEBRTC_DEST]])
	check(not info.is_empty() and not FileAccess.file_exists(projects_dir.path_join("Offline/.godot/extension_list.cfg")),
		"without the plugin the project is made without it")


func _test_bundles(registry: String, projects_dir: String) -> void:
	var bundles: String = base_dir.path_join("bundles")
	check_eq(TProjectService.write_bundles(["res://tests/fixtures/template_overlay"], bundles), OK, "bundle written")
	var zip: String = bundles.path_join(TProjectService.bundle_path_for("res://tests/fixtures/template_overlay").get_file())
	check(FileAccess.file_exists(zip) and zip.ends_with(TProjectService.BUNDLE_EXTENSION), "bundle file exists")
	var out: String = base_dir.path_join("extracted")
	check_eq(TProjectService.extract_bundle(zip, out), OK, "bundle extracts")
	check_eq(FileAccess.get_file_as_string(out.path_join("data/sample.json")), FileAccess.get_file_as_string("res://tests/fixtures/template_overlay/data/sample.json"), "bundle keeps each file's bytes")
	check(FileAccess.file_exists(out.path_join("data/sample.json")), "bundle keeps folders")


func _test_defaults() -> void:
	var dir: String = TProjectService.default_projects_dir()
	check(dir.ends_with(TProjectService.FOLDER_NAME), "desktop default folder is TesseraProjects: " + dir)
	check_eq(TProjectService.folder_name_for("a/b:c"), "a_b_c", "folder names are sanitized")


func _test_links(registry: String, projects_dir: String) -> void:
	var service: TProjectService = TProjectService.new(registry)
	var target: String = base_dir.path_join("link_target")
	DirAccess.make_dir_recursive_absolute(target.path_join("inner"))
	_write(target.path_join("keep.txt"), "keep")
	_write(target.path_join("inner/deep.txt"), "deep")
	var info: Dictionary = service.create_project("Linked", projects_dir)
	check(not info.is_empty(), "linked project created: " + service.last_error)
	var path: String = projects_dir.path_join("Linked")
	var runtime: String = path.path_join("addons/tessera_runtime")
	check_eq(TProjectService.delete_dir(runtime), OK, "runtime copy removed before linking")
	var dir: DirAccess = DirAccess.open(path)
	check_eq(dir.create_link(target, runtime), OK, "folder link created")
	check_eq(dir.create_link(target.path_join("keep.txt"), path.path_join("keep_link.txt")), OK, "file link created")
	check(dir.is_link("addons/tessera_runtime"), "runtime is a link")
	var copy: String = base_dir.path_join("linked_copy")
	check_eq(TProjectService.copy_dir(path, copy), OK, "copy with links succeeds")
	check(not DirAccess.dir_exists_absolute(copy.path_join("addons/tessera_runtime")), "linked folder not copied")
	check(not FileAccess.file_exists(copy.path_join("keep_link.txt")), "linked file not copied")
	check(FileAccess.file_exists(copy.path_join("project.godot")), "regular files copied")
	var zip_path: String = base_dir.path_join("exports/linked.zip")
	check_eq(service.export_zip(path, zip_path), OK, "zip with links exported")
	var reader: ZIPReader = ZIPReader.new()
	if reader.open(zip_path) == OK:
		var files: PackedStringArray = reader.get_files()
		check(files.has("Linked/project.godot"), "zip has regular files")
		check(not files.has("Linked/addons/tessera_runtime/keep.txt") and not files.has("Linked/keep_link.txt"), "zip skips links")
		reader.close()
	check_eq(service.delete_project(path), OK, "project with links deleted")
	check(not DirAccess.dir_exists_absolute(path), "project folder removed")
	check(FileAccess.file_exists(target.path_join("keep.txt")), "link target file survives")
	check(FileAccess.file_exists(target.path_join("inner/deep.txt")), "link target subfolder survives")
	var dangling: String = base_dir.path_join("dangling")
	DirAccess.make_dir_recursive_absolute(dangling)
	DirAccess.open(dangling).create_link(base_dir.path_join("missing"), dangling.path_join("broken"))
	check_eq(TProjectService.delete_dir(dangling), OK, "folder with a dangling link deleted")
	check(not DirAccess.dir_exists_absolute(dangling), "dangling folder removed")
	TProjectService.delete_dir(copy)


func _test_partial_failure(registry: String, projects_dir: String) -> void:
	var service: TProjectService = TProjectService.new(registry)
	var bad: String = base_dir.path_join("bad_overlay")
	DirAccess.make_dir_recursive_absolute(bad)
	var secret: String = bad.path_join("secret.txt")
	_write(secret, "secret")
	OS.execute("chmod", ["000", secret])
	if FileAccess.open(secret, FileAccess.READ) != null:
		print("test_project_service: files stay readable after chmod (root?), skipping failure checks")
		OS.execute("chmod", ["644", secret])
		return
	var overlays: Array = [[bad, "extra"]]
	check(service.create_project("Broken", projects_dir, overlays).is_empty(), "copy failure reported")
	check(service.last_error.begins_with("Could not copy"), "copy failure explained")
	check(not DirAccess.dir_exists_absolute(projects_dir.path_join("Broken")), "partial project removed")
	check(service.validate_destination("Broken", projects_dir).is_empty(), "retry not blocked")
	var prior: String = projects_dir.path_join("Prior")
	DirAccess.make_dir_recursive_absolute(prior)
	check(service.create_project("Prior", projects_dir, overlays).is_empty(), "copy failure into an empty folder")
	check(DirAccess.dir_exists_absolute(prior), "existing empty folder kept")
	check(DirAccess.get_files_at(prior).is_empty() and DirAccess.get_directories_at(prior).is_empty(), "existing folder emptied again")
	check(TProjectService.zip_dir(bad, base_dir.path_join("exports/bad.zip")) != OK, "unreadable file fails the zip")
	OS.execute("chmod", ["644", secret])
	check(not service.create_project("Broken", projects_dir, overlays).is_empty(), "retry succeeds: " + service.last_error)
	check(FileAccess.file_exists(projects_dir.path_join("Broken/extra/secret.txt")), "retry copied the overlay")


func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
