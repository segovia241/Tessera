extends SceneTree


class Errors:
	extends Logger
	var lines: PackedStringArray = PackedStringArray()
	var mutex: Mutex = Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		mutex.lock()
		lines.append("%s %s (%s:%d %s)" % [code, rationale, file.get_file(), line, function])
		mutex.unlock()

	func take() -> PackedStringArray:
		mutex.lock()
		var out: PackedStringArray = lines.duplicate()
		lines.clear()
		mutex.unlock()
		return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var errors: Errors = Errors.new()
	OS.add_logger(errors)
	TGameBoot.ensure()
	print("BOOT errors: ", errors.take())
	var ids: Array[StringName] = TGameScreens.ids()
	ids.sort()
	print("SCREENS: ", ids)
	var bad: int = 0
	for id: StringName in ids:
		var path: String = TGameScreens.scene_path(id)
		var packed: PackedScene = load(path) as PackedScene
		var probe: Node = packed.instantiate() if packed != null else null
		var is_screen: bool = probe is TGameScreen
		var screen: Node = null
		if probe != null and not is_screen:
			root.add_child(probe)
			screen = probe
		elif probe != null:
			probe.free()
			screen = TGameScreens.open(self, id)
		for i: int in 8:
			await process_frame
		var found: PackedStringArray = errors.take()
		if screen != null and not is_screen:
			screen.queue_free()
		if screen == null:
			print("FAIL ", id, " did not open (", path, ") ", found)
			bad += 1
		elif not found.is_empty():
			print("FAIL ", id, " (", path, "): ", "\n    ".join(found))
			bad += 1
		else:
			print("OK   ", id, " (", path, ")")
		TGameScreens.close_all()
		for i: int in 3:
			await process_frame
		errors.take()
	print("DONE bad=", bad)
	quit()
