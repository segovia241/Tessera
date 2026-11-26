class_name TScreenEject
extends RefCounted
## Gives a new project its own copy of the game screens, so the game owns their design. For each
## screen id, the folder of its scene inside the project's addons (`res://addons/...`) is copied to
## `res://screens/<id>/` with its scenes, resources and art, but not its scripts, which stay in the
## addon so behaviour keeps coming from Tessera. Art folders a module names are copied the same
## way. Inside the copies, every `res://` path to a copied file is rewritten to the copy and every
## UID is dropped (the copies get their own), and the project setting `tessera/screens/<id>` points
## the screen at its copy. It works on the project's own files, never on Tessera's.

const SCREENS_DIR: String = "res://screens"
const ART_DIR: String = "res://screens/art"
const SETTINGS_SECTION: String = "tessera"
const SETTING_PREFIX: String = "screens/"
const SKIPPED_EXTENSIONS: PackedStringArray = ["gd", "uid", "import"]
const TEXT_EXTENSIONS: PackedStringArray = ["tscn", "tres"]
## The screens of the runtime, copied into every project unless a module gives its own.
const RUNTIME_SCREENS: Dictionary[String, String] = {
	"options": "res://addons/tessera_runtime/screens/options/options_screen.tscn",
	"start_menu": "res://addons/tessera_runtime/screens/start_menu/start_menu_screen.tscn",
	"message": "res://addons/tessera_runtime/message/message_screen.tscn",
	"name_input": "res://addons/tessera_runtime/screens/name_input/name_input_screen.tscn",
	"gender_select": "res://addons/tessera_runtime/screens/gender_select/gender_select_screen.tscn",
	"title": "res://addons/tessera_runtime/screens/title/title_screen.tscn",
	"title_menu": "res://addons/tessera_runtime/screens/title_menu/title_menu_screen.tscn",
	"save": "res://addons/tessera_runtime/screens/save/save_screen.tscn",
	"bag": "res://addons/tessera_runtime/screens/bag/bag_screen.tscn",
	"place_name": "res://addons/tessera_runtime/screens/place_name/place_name_popup.tscn",
}


## `screens` maps screen ids to scene paths (a module's override the runtime's); `art` lists
## `res://` folders copied to `ART_DIR`. Returns the settings written (id -> new scene path).
static func eject(project_dir: String, screens: Dictionary, art: PackedStringArray) -> Dictionary:
	var moves: Dictionary[String, String] = {}
	var scenes: Dictionary[String, String] = {}
	for id: Variant in screens:
		var scene: String = str(screens[id])
		if not FileAccess.file_exists(_absolute(project_dir, scene)):
			continue
		var from_dir: String = scene.get_base_dir()
		if not moves.has(from_dir):
			moves[from_dir] = SCREENS_DIR.path_join(str(id))
		scenes[str(id)] = moves[from_dir].path_join(scene.get_file())
	for dir: String in art:
		if DirAccess.dir_exists_absolute(_absolute(project_dir, dir)):
			moves[dir] = ART_DIR.path_join(dir.trim_suffix("/").get_file())
	var copies: Dictionary[String, String] = {}
	for from_dir: String in moves:
		_list(project_dir, from_dir, moves[from_dir], copies)
	for from_path: String in copies:
		var target: String = _absolute(project_dir, copies[from_path])
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if from_path.get_extension() in TEXT_EXTENSIONS:
			var text: String = FileAccess.get_file_as_string(_absolute(project_dir, from_path))
			var out: FileAccess = FileAccess.open(target, FileAccess.WRITE)
			if out == null:
				continue
			out.store_string(rewrite(text, copies))
			out.close()
		else:
			DirAccess.copy_absolute(_absolute(project_dir, from_path), target)
	var values: Dictionary = {}
	for id: String in scenes:
		values[SETTING_PREFIX + id] = "\"%s\"" % scenes[id]
	if not values.is_empty():
		TProjectService.write_project_settings(project_dir.path_join("project.godot"), SETTINGS_SECTION, values)
	return scenes


## `text` with every path in `copies` replaced by its copy and every UID removed.
static func rewrite(text: String, copies: Dictionary[String, String]) -> String:
	var paths: RegEx = RegEx.create_from_string("res://[^\"\\s]+")
	var uids: RegEx = RegEx.create_from_string(" uid=\"uid://[a-z0-9]+\"")
	var out: String = uids.sub(text, "", true)
	var found: Array[RegExMatch] = paths.search_all(out)
	for index: int in range(found.size() - 1, -1, -1):
		var path: String = found[index].get_string()
		if copies.has(path):
			out = out.substr(0, found[index].get_start()) + copies[path] + out.substr(found[index].get_end())
	return out


## The screens a project gets: the runtime's, replaced by a module's with the same id.
static func screens_for(module_screens: Dictionary) -> Dictionary:
	var all: Dictionary = {}
	for id: String in RUNTIME_SCREENS:
		all[id] = RUNTIME_SCREENS[id]
	for id: Variant in module_screens:
		all[str(id)] = module_screens[id]
	return all


static func _list(project_dir: String, from_dir: String, to_dir: String, copies: Dictionary[String, String]) -> void:
	var absolute: String = _absolute(project_dir, from_dir)
	for file: String in DirAccess.get_files_at(absolute):
		if file.get_extension() in SKIPPED_EXTENSIONS:
			continue
		copies[from_dir.path_join(file)] = to_dir.path_join(file)
	for sub: String in DirAccess.get_directories_at(absolute):
		_list(project_dir, from_dir.path_join(sub), to_dir.path_join(sub), copies)


static func _absolute(project_dir: String, res_path: String) -> String:
	return project_dir.path_join(res_path.trim_prefix("res://"))
