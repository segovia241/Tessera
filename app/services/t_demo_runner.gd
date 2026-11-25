class_name TDemoRunner
extends RefCounted
## Runs a module demo: copies the demo's template into a project of its own, imports it and starts the
## game on the chosen scene, each in a separate engine process. Only where the engine binary can run
## projects, which an exported app cannot. The demo project is rebuilt from the sources on every run,
## so it always shows the current templates; unchanged files are not imported again.

enum State { IDLE, IMPORTING, RUNNING }

const FOLDER: String = "demos"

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


static func can_run() -> bool:
	return OS.has_feature("editor") and not TProjectService.is_mobile()


func project_dir(demo: Dictionary) -> String:
	return demos_dir.path_join(String(demo.get("id", "demo")))


func prepare(demo: Dictionary, overlays: Array) -> String:
	last_error = ""
	var dest: String = project_dir(demo)
	var err: Error = DirAccess.make_dir_recursive_absolute(dest)
	var sources: Array = service.base_sources.duplicate()
	sources.append_array(overlays)
	for pair: Array in sources:
		if err != OK:
			break
		err = service.copy_source(String(pair[0]), dest if String(pair[1]) in [".", ""] else dest.path_join(String(pair[1])))
	if err == OK:
		err = TProjectService.write_project_name(dest.path_join("project.godot"), String(demo.get("name", "Demo")))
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
			_pid = OS.create_process(OS.get_executable_path(), ["--path", _project, _scene])
			state = State.RUNNING if _pid > 0 else State.IDLE
		else:
			state = State.IDLE
	return state
