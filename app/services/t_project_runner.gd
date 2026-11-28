class_name TProjectRunner
extends RefCounted
## Plays a project from the editor (the ▶ button): imports it and starts its game, each in a separate
## engine process. Only where the engine binary can run other projects (the editor on a desktop);
## elsewhere (Android, iOS, an exported app) `can_launch` is false and the project is played from Godot.

enum State { IDLE, IMPORTING, RUNNING }

var service: TProjectService
var state: State = State.IDLE

var _pid: int = -1
var _project: String = ""
var _scene: String = ""


func _init(p_service: TProjectService = null) -> void:
	service = p_service


static func can_launch() -> bool:
	return OS.has_feature("editor") and not TProjectService.is_mobile()


## Imports `project`, then starts it (from `scene`, else its main scene). False when it could not start.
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
