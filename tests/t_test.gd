class_name TTest
extends SceneTree

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	await process_frame
	await run()
	print("%s: %d checks, %d failures" % [get_script().resource_path.get_file(), _checks, _failures])
	quit(1 if _failures > 0 else 0)


func run() -> void:
	pass


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [label, str(expected), str(actual)])
