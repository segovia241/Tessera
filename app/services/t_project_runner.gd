class_name TProjectRunner
extends RefCounted
## Plays a project from the editor (the ▶ button): imports it and starts its game, each in a separate
## engine process. Only where the engine binary can run other projects (the editor on a desktop);
## elsewhere (Android, iOS, an exported app) `can_launch` is false and the project is played from Godot.
## The game starts only after an import that ended well (exit code 0). The engine sometimes crashes
## while importing a project for the first time and does not the next time, so a failed import is run
## again `import_retries` times; then the state is `FAILED` and the game is not started.

enum State { IDLE, IMPORTING, RUNNING, FAILED }

var service: TProjectService
var state: State = State.IDLE
## Times a failed import is run again before giving up.
var import_retries: int = 1
## The exit code of the last import (0: it ended well; -1: none ended yet).
var import_exit_code: int = -1
## The engine and the arguments before the project's own; tests point them at a stand-in process.
var executable: String = OS.get_executable_path()
var import_args: PackedStringArray = ["--headless", "--path", "{project}", "--import"]

var _pid: int = -1
var _retries_left: int = 0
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
	_retries_left = import_retries
	import_exit_code = -1
	return _start_import()


## The state now; moves on when the running process has ended: from an import that ended well to the
## game, from one that failed to another import or to `FAILED`. `FAILED` stays until `start`.
func poll() -> State:
	if (state == State.IMPORTING or state == State.RUNNING) and _pid > 0 and not OS.is_process_running(_pid):
		if state == State.IMPORTING:
			import_exit_code = OS.get_process_exit_code(_pid)
			if import_exit_code == 0:
				_start_game()
			elif _retries_left > 0:
				_retries_left -= 1
				if not _start_import():
					state = State.FAILED
			else:
				state = State.FAILED
		else:
			state = State.IDLE
	return state


func _start_import() -> bool:
	var args: PackedStringArray = []
	for arg: String in import_args:
		args.append(_project if arg == "{project}" else arg)
	_pid = OS.create_process(executable, args)
	state = State.IMPORTING if _pid > 0 else State.IDLE
	return _pid > 0


func _start_game() -> void:
	var args: PackedStringArray = ["--path", _project]
	if not _scene.is_empty():
		args.append(_scene)
	_pid = OS.create_process(executable, args)
	state = State.RUNNING if _pid > 0 else State.IDLE
