extends TTest

const SHELL: String = "/bin/sh"


func run() -> void:
	var dir: String = ProjectSettings.globalize_path("user://test_project_runner")
	DirAccess.make_dir_recursive_absolute(dir)
	var count_file: String = dir.path_join("imports")
	var flag_file: String = dir.path_join("flag")

	var runner: TProjectRunner = _runner("exit 0")
	check(runner.start(dir, ""), "an import starts")
	check_eq(runner.state, TProjectRunner.State.IMPORTING, "importing first")
	_wait_past(runner, TProjectRunner.State.IMPORTING)
	check_eq(runner.import_exit_code, 0, "an import that ends well has code 0")
	check(runner.state == TProjectRunner.State.RUNNING or runner.state == TProjectRunner.State.IDLE, "after a good import the game starts")

	DirAccess.remove_absolute(count_file)
	runner = _runner("echo x >> '%s'; kill -ABRT $$" % count_file)
	runner.start(dir, "")
	_wait_past(runner, TProjectRunner.State.IMPORTING)
	check_eq(runner.state, TProjectRunner.State.FAILED, "an import that crashes twice ends in FAILED, without the game")
	check_eq(runner.import_exit_code, 134, "the code of the crashed import is kept (134: aborted)")
	check_eq(_lines(count_file), 2, "a crashed import is run once more")
	check_eq(runner.poll(), TProjectRunner.State.FAILED, "FAILED stays until the next start")

	DirAccess.remove_absolute(flag_file)
	runner = _runner("if [ -f '%s' ]; then exit 0; fi; touch '%s'; kill -SEGV $$" % [flag_file, flag_file])
	runner.start(dir, "")
	_wait_past(runner, TProjectRunner.State.IMPORTING)
	check_eq(runner.import_exit_code, 0, "the second import ended well")
	check(runner.state != TProjectRunner.State.FAILED, "a crash once, then a good import: the game starts")

	DirAccess.remove_absolute(count_file)
	runner = _runner("echo x >> '%s'; exit 3" % count_file)
	runner.import_retries = 0
	runner.start(dir, "")
	_wait_past(runner, TProjectRunner.State.IMPORTING)
	check_eq(runner.state, TProjectRunner.State.FAILED, "without retries one failed import is FAILED")
	check_eq(_lines(count_file), 1, "without retries the import runs once")
	check(runner.start(dir, ""), "a FAILED runner starts again")
	_wait_past(runner, TProjectRunner.State.IMPORTING)

	DirAccess.remove_absolute(count_file)
	DirAccess.remove_absolute(flag_file)


func _runner(script: String) -> TProjectRunner:
	var runner: TProjectRunner = TProjectRunner.new()
	runner.executable = SHELL
	runner.import_args = PackedStringArray(["-c", script])
	return runner


func _wait_past(runner: TProjectRunner, from: TProjectRunner.State) -> void:
	var waited: int = 0
	while runner.poll() == from and waited < 10000:
		OS.delay_msec(20)
		waited += 20


func _lines(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	return FileAccess.get_file_as_string(path).strip_edges().split("\n").size()
