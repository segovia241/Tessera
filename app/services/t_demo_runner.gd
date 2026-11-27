class_name TDemoRunner
extends RefCounted
## Runs a module demo: copies the demo's template into a project of its own, with the chosen scene as
## its main scene. Where the engine binary can run other projects (the editor on a desktop), it then
## imports it and starts the game, each in a separate engine process. Elsewhere (Android, iOS, an
## exported app) the project is left in a folder the Godot project manager can open, to be played from
## there. The demo project is rebuilt from the sources every time, so it always shows the current
## templates; unchanged files are not imported again.

enum State { IDLE, IMPORTING, RUNNING }

const FOLDER: String = "demos"
const SHARED_FOLDER: String = "TesseraProjects"

var service: TProjectService
var demos_dir: String = ""
var state: State = State.IDLE
var last_error: String = ""

var _pid: int = -1
var _project: String = ""
var _scene: String = ""


func _init(p_service: TProjectService, p_demos_dir: String = "") -> void:
	service = p_service
	demos_dir = p_demos_dir if not p_demos_dir.is_empty() else OS.get_user_data_dir().path_join(FOLDER)


static func can_launch() -> bool:
	return OS.has_feature("editor") and not TProjectService.is_mobile()


static func shared_dir(fallback: String) -> String:
	var docs: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if not docs.is_empty():
		var dir: String = docs.path_join(SHARED_FOLDER)
		if DirAccess.make_dir_recursive_absolute(dir) == OK and DirAccess.dir_exists_absolute(dir):
			return dir
	return fallback


func project_dir(demo: Dictionary) -> String:
	return demos_dir.path_join(String(demo.get("id", "demo")))


func prepare(demo: Dictionary, overlays: Array, scene: String = "") -> String:
	return build(project_dir(demo), demo, overlays, scene)


func export_to(parent_dir: String, demo: Dictionary, overlays: Array, scene: String) -> String:
	var folder: String = TProjectService.folder_name_for(String(demo.get("name", "Demo")))
	return build(parent_dir.path_join(folder if not folder.is_empty() else "Demo"), demo, overlays, scene)


func build(dest: String, demo: Dictionary, overlays: Array, scene: String) -> String:
	last_error = ""
	var err: Error = DirAccess.make_dir_recursive_absolute(dest)
	var sources: Array = service.base_sources.duplicate()
	sources.append_array(overlays)
	for pair: Array in sources:
		if err != OK:
			break
		err = service.copy_source(String(pair[0]), dest if String(pair[1]) in [".", ""] else dest.path_join(String(pair[1])))
	if err == OK:
		err = TProjectService.write_project_name(dest.path_join("project.godot"), String(demo.get("name", "Demo")))
	if err == OK:
		err = TProjectService.write_project_settings(dest.path_join("project.godot"), "tessera", {"debug/menu": "true"})
	if err == OK:
		TScreenEject.eject(dest, TScreenEject.screens_for(demo.get("screens", {}) as Dictionary), PackedStringArray(demo.get("art", [])))
	if err == OK and not scene.is_empty():
		err = TProjectService.write_project_settings(dest.path_join("project.godot"), "application", {"run/main_scene": "\"%s\"" % scene})
	if err != OK:
		last_error = error_string(err)
		return ""
	return dest


func start(project: String, scene: String) -> bool:
	if state == State.IMPORTING:
		return false
	_project = project
	_scene = scene
	_pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", project, "--import"])
	state = State.IMPORTING if _pid > 0 else State.IDLE
	return _pid > 0


func poll() -> State:
	if state != State.IDLE and _pid > 0 and not OS.is_process_running(_pid):
		if state == State.IMPORTING:
			var args: PackedStringArray = ["--path", _project]
			if not _scene.is_empty():
				args.append(_scene)
			_pid = OS.create_process(OS.get_executable_path(), args)
			state = State.RUNNING if _pid > 0 else State.IDLE
		else:
			state = State.IDLE
	return state
