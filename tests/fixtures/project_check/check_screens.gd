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
	var start: String = str(ProjectSettings.get_setting("tessera/game/start", ""))
	var start_scene: PackedScene = load(start) as PackedScene if not start.is_empty() else null
	if start_scene != null:
		var map: Node = start_scene.instantiate()
		root.add_child(map)
		current_scene = map
		for i: int in 6:
			await process_frame
		TGameScreens.close_all()
		errors.take()
		for entry: TDebugMenu.Entry in TDebugBuiltin.screen_entries():
			var said: Variant = entry.action.call()
			for i: int in 8:
				await process_frame
			var found: PackedStringArray = errors.take()
			var shown: bool = TGameScreens.any_open() or TPlaceName.popup() != null or _overlay_count() > 0
			if not shown or not found.is_empty():
				print("FAIL debug '", entry.text(), "' ", said, " ", found)
				bad += 1
			else:
				print("OK   debug '", entry.text(), "'")
			TGameScreens.close_all()
			for i: int in 400:
				if TPlaceName.popup() == null and _overlay_count() == 0:
					break
				await process_frame
			errors.take()
		bad += await _check_flags(errors)
	else:
		print("FAIL no start map (", start, ")")
		bad += 1
	print("DONE bad=", bad)
	quit()


func _check_flags(errors: Errors) -> int:
	var flags: TDebugMenu.Entry = TDebugMenu.entry(&"flags")
	if flags == null:
		print("FAIL debug 'Flags' is not registered")
		return 1
	var bad: int = 0
	var menus: Array[TDebugMenu.Entry] = [flags]
	var seen: int = 0
	while not menus.is_empty() and seen < 60:
		var menu: TDebugMenu.Entry = menus.pop_front()
		seen += 1
		var screen: TGameScreen = TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: menu})
		for i: int in 4:
			await process_frame
		for child: TDebugMenu.Entry in menu.children():
			child.status_text()
			if child.is_menu():
				menus.append(child)
		var found: PackedStringArray = errors.take()
		if screen == null or not found.is_empty():
			print("FAIL debug flags '", menu.text(), "' ", found)
			bad += 1
		TGameScreens.close_all()
		for i: int in 2:
			await process_frame
	if bad == 0:
		print("OK   debug flags (", seen, " menus)")
	return bad


func _overlay_count() -> int:
	var count: int = 0
	for node: Node in root.find_children("*", "TBw2SeasonBanner", true, false):
		if not node.is_queued_for_deletion():
			count += 1
	return count
