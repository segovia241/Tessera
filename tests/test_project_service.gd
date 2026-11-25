extends TTest

var base_dir: String = ""


func run() -> void:
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/project_service")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir)
	var registry := base_dir.path_join("projects.json")
	var projects_dir := base_dir.path_join("projects")
	_test_create_list_delete(registry, projects_dir)
	_test_minimal_sources(registry, projects_dir)
	_test_overlay_and_modules(registry, projects_dir)
	_test_bundles(registry, projects_dir)
	_test_defaults()
	TProjectService.delete_dir(base_dir)
	check(not DirAccess.dir_exists_absolute(base_dir), "test folder cleaned up")


func _test_create_list_delete(registry: String, projects_dir: String) -> void:
	var service := TProjectService.new(registry)
	check_eq(service.list_projects().size(), 0, "empty registry")
	check(not service.validate_name("  ").is_empty(), "blank name rejected")
	check(service.validate_name("Hero's Quest").is_empty(), "normal name accepted")
	var info := service.create_project("Hero's Quest", projects_dir)
	check(not info.is_empty(), "project created: " + service.last_error)
	var path := projects_dir.path_join("Hero's Quest")
	check_eq(String(info.get("path", "")), path, "project path")
	check(FileAccess.file_exists(path.path_join("project.godot")), "project.godot written")
	var text := FileAccess.get_file_as_string(path.path_join("project.godot"))
	check(text.contains("config/name=\"Hero's Quest\""), "project name in project.godot")
	check(not DirAccess.dir_exists_absolute(path.path_join(".godot")), "no .godot cache copied")
	_check_copied("res://templates/game_base", path)
	_check_copied("res://addons/tessera_runtime", path.path_join("addons/tessera_runtime"))
	check(not service.validate_destination("Hero's Quest", projects_dir).is_empty(), "existing folder rejected")
	check(service.create_project("Hero's Quest", projects_dir).is_empty(), "second create fails")
	service.create_project("Second", projects_dir)
	var reloaded := TProjectService.new(registry)
	var list := reloaded.list_projects()
	check_eq(list.size(), 2, "registry persisted")
	var zip_path := base_dir.path_join("exports/hero.zip")
	check_eq(reloaded.export_zip(path, zip_path), OK, "zip exported")
	var reader := ZIPReader.new()
	check_eq(reader.open(zip_path), OK, "zip opens")
	var files := reader.get_files()
	check(files.has("Hero's Quest/project.godot"), "zip has project.godot under the project folder")
	reader.close()
	check_eq(reloaded.delete_project(path), OK, "project deleted")
	check(not DirAccess.dir_exists_absolute(path), "folder removed")
	check_eq(reloaded.list_projects().size(), 1, "registry updated after delete")
	check(reloaded.delete_project(base_dir.path_join("exports")) != OK, "refuses to delete non-project folders")
	check(DirAccess.dir_exists_absolute(base_dir.path_join("exports")), "non-project folder kept")


func _check_copied(res_dir: String, dest: String) -> void:
	var dir := DirAccess.open(res_dir)
	if dir == null:
		return
	for file: String in dir.get_files():
		check(FileAccess.file_exists(dest.path_join(file)), "copied %s/%s" % [res_dir, file])
	for sub: String in dir.get_directories():
		if sub not in TProjectService.SKIPPED_DIRS:
			_check_copied(res_dir.path_join(sub), dest.path_join(sub))


func _test_minimal_sources(registry: String, projects_dir: String) -> void:
	var service := TProjectService.new(registry)
	service.base_sources = [["res://does/not/exist", "."]]
	var info := service.create_project("Bare", projects_dir)
	check(not info.is_empty(), "works with missing template sources")
	var text := FileAccess.get_file_as_string(projects_dir.path_join("Bare/project.godot"))
	check(text.contains("config/name=\"Bare\"") and text.contains("config_version=5"), "minimal project.godot generated")
	var file := base_dir.path_join("named.godot")
	TProjectService._write_text(file, "config_version=5\n\n[application]\n\nconfig/name=\"Old\"\nrun/main_scene=\"res://a.tscn\"\n\n[display]\n")
	TProjectService.write_project_name(file, "New \"One\"")
	var replaced := FileAccess.get_file_as_string(file)
	check(replaced.contains("config/name=\"New \\\"One\\\"\"") and not replaced.contains("Old") and replaced.contains("run/main_scene"), "name replaced in place")


func _test_overlay_and_modules(registry: String, projects_dir: String) -> void:
	var modules := TModuleRegistry.new("res://tests/fixtures/modules")
	check_eq(modules.modules.size(), 1, "fixture module discovered")
	check_eq(modules.editor_tabs().size(), 1, "module tab listed")
	var template := modules.find_template(&"sample_template")
	check(not template.is_empty(), "module template found")
	var service := TProjectService.new(registry)
	var info := service.create_project("Overlay", projects_dir, template.get("overlays", []))
	check(not info.is_empty(), "project with overlay created")
	check(FileAccess.file_exists(projects_dir.path_join("Overlay/OVERLAY.txt")), "overlay file copied")
	check(FileAccess.file_exists(projects_dir.path_join("Overlay/data/sample.json")), "overlay subfolder copied")
	check_eq(TModuleRegistry.new("res://does/not/exist").modules.size(), 0, "no modules when folder is absent")


func _test_bundles(registry: String, projects_dir: String) -> void:
	var bundles := base_dir.path_join("bundles")
	check_eq(TProjectService.write_bundles(["res://tests/fixtures/template_overlay"], bundles), OK, "bundle written")
	var zip := bundles.path_join(TProjectService.bundle_path_for("res://tests/fixtures/template_overlay").get_file())
	check(FileAccess.file_exists(zip), "bundle zip exists")
	var out := base_dir.path_join("extracted")
	check_eq(TProjectService.extract_zip(zip, out), OK, "bundle extracts")
	check(FileAccess.file_exists(out.path_join("data/sample.json")), "bundle keeps folders")


func _test_defaults() -> void:
	var dir := TProjectService.default_projects_dir()
	check(dir.ends_with(TProjectService.FOLDER_NAME), "desktop default folder is TesseraProjects: " + dir)
	check_eq(TProjectService.folder_name_for("a/b:c"), "a_b_c", "folder names are sanitized")
