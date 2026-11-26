class_name TTest
extends SceneTree

const DEFAULT_TIME_LIMIT: float = 120.0
const TIME_LIMIT_ENV: String = "TESSERA_TEST_TIME_LIMIT"

var time_limit: float = DEFAULT_TIME_LIMIT

var _failures: int = 0
var _checks: int = 0
var _done: bool = false
var _errors: ScriptErrorCounter
var _started_ms: int = 0


class ScriptErrorCounter:
	extends Logger

	var _count: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			_mutex.lock()
			_count += 1
			_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func count() -> int:
		_mutex.lock()
		var n: int = _count
		_mutex.unlock()
		return n


func _initialize() -> void:
	_errors = ScriptErrorCounter.new()
	OS.add_logger(_errors)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	var env_limit: String = OS.get_environment(TIME_LIMIT_ENV)
	if env_limit.is_valid_float() and env_limit.to_float() > 0.0:
		time_limit = env_limit.to_float()
	_started_ms = Time.get_ticks_msec()
	process_frame.connect(_watch_time_limit)
	await process_frame
	await run()
	_finish(true)


func run() -> void:
	pass


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [label, str(expected), str(actual)])


## The limit counts real time, so it holds under `--fixed-fps`, where game time runs ahead of the
## clock while a worker thread (the battle simulator) computes; `time_limit` may be raised in `run()`.
func _watch_time_limit() -> void:
	if not _done and Time.get_ticks_msec() - _started_ms > int(time_limit * 1000.0):
		_on_time_limit()


func _on_time_limit() -> void:
	if _done:
		return
	push_error("FAIL: run() did not finish within %.0f s" % time_limit)
	_finish(false)


func _finish(completed: bool) -> void:
	if _done:
		return
	_done = true
	var script_errors: int = _errors.count()
	OS.remove_logger(_errors)
	var status: String = "" if completed else ", timed out"
	print("%s: %d checks, %d failures, %d script errors%s" % [get_script().resource_path.get_file(), _checks,
		_failures, script_errors, status])
	quit(1 if _failures > 0 or script_errors > 0 or not completed else 0)
