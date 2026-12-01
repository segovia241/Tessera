class_name TGameBoot
extends RefCounted
## Starts the game systems once per run. Every area that has something to register (screens,
## options, save sections, menu entries) ships a `tessera_boot.gd` in its folder, a script with
## `static func boot() -> void`; `ensure()` finds them under `res://addons/` (up to `MAX_DEPTH`
## folders deep) and calls each, the runtime's first. No area edits a shared list, and a module is
## booted only when its folder is in the build. `TesseraMap` and the first game screen call
## `ensure()`.
##
## An area whose boot script names a class that takes long to compile (the battle simulator and
## everything that names it) ships a `tessera_late_boot.gd` instead. `begin()` runs the plain boot
## scripts at once and compiles the late ones on a loader thread, so the first screen shows while
## they compile; their `boot()` runs on the main thread when every one is loaded, in path order,
## after all the plain ones. `ensure()` finishes them at once, waiting for the thread if it is still
## loading them. The screens are warmed (`TGameScreens.warm`) after the late boot scripts ran.
## While the loader thread compiles, a script the main thread loads for the first time waits for
## it (opening Options at the title menu stalled 2.2 s), so `begin()` first loads the scenes of the
## screens reached before the game starts: `loading`, the title menu and what its entries open.

const ROOT: String = "res://addons"
const RUNTIME: String = "res://addons/tessera_runtime"
const SCRIPT_NAME: String = "tessera_boot"
const LATE_SCRIPT_NAME: String = "tessera_late_boot"
const MAX_DEPTH: int = 4

static var _done: bool = false
static var _late_done: bool = false
static var _late_threaded: bool = false
static var _late: PackedStringArray = PackedStringArray()
static var _booted: PackedStringArray = PackedStringArray()


## Runs every boot script, the late ones included, and returns when all have run.
static func ensure() -> void:
	_boot_plain()
	_finish_late()


## Runs the plain boot scripts and starts compiling the late ones on a loader thread; they run
## when loaded (`is_complete()`), or at once when something calls `ensure()` before.
static func begin() -> void:
	_boot_plain()
	if _late_done or _late_threaded:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or _late.is_empty():
		_finish_late()
		return
	_load_title_screens()
	for path: String in _late:
		if ResourceLoader.load_threaded_request(path, "", true) != OK:
			_finish_late()
			return
	_late_threaded = true
	tree.process_frame.connect(_poll_late)


## Waits for the loader thread still compiling the late boot scripts and runs them: the game is
## closing (`TGameQuit`). Quitting with the load half done reports every resource the scripts
## preload as failed, and their `boot()` is what registers what they free at exit.
static func stop_loading() -> void:
	if _late_threaded:
		_finish_late()


## Whether every boot script, the late ones included, has run.
static func is_complete() -> bool:
	return _done and _late_done


## The boot scripts that ran, in order.
static func booted() -> PackedStringArray:
	return _booted.duplicate()


## Forgets that the boot ran (tests).
static func reset() -> void:
	_done = false
	_late_done = false
	_booted.clear()
	_late.clear()


static func _boot_plain() -> void:
	if _done:
		return
	_done = true
	TSettings.ensure_builtin()
	var found: PackedStringArray = PackedStringArray()
	var late: PackedStringArray = PackedStringArray()
	_scan(ROOT, 0, found, late)
	for path: String in _ordered(found):
		_run(path, load(path) as GDScript)
	_late = _ordered(late)


## Loads the scenes of the screens the player reaches before the late boot scripts are done: the
## loading screen, the title menu and what its entries open (Options, a module's own).
static func _load_title_screens() -> void:
	var ids: Array[StringName] = [TGameLoading.SCREEN_ID, TTitleMenu.SCREEN_ID]
	for entry: TTitleMenu.Entry in TTitleMenu.entries(false):
		if entry.screen_id != &"":
			ids.append(entry.screen_id)
	for id: StringName in ids:
		var path: String = TGameScreens.scene_path(id)
		if not path.is_empty() and ResourceLoader.exists(path):
			TGameScreens.scene_of(path)


static func _poll_late() -> void:
	for path: String in _late:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_finish_late()


static func _finish_late() -> void:
	if _late_done:
		return
	_late_done = true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.process_frame.is_connected(_poll_late):
		tree.process_frame.disconnect(_poll_late)
	for path: String in _late:
		var script: GDScript = null
		if _late_threaded:
			script = ResourceLoader.load_threaded_get(path) as GDScript
		else:
			script = load(path) as GDScript
		_run(path, script)
	_late_threaded = false
	TGameScreens.warm()


static func _run(path: String, script: GDScript) -> void:
	if script == null or not script.has_method(&"boot"):
		push_warning("TGameBoot: %s has no static boot()" % path)
		return
	script.call(&"boot")
	_booted.append(path)


static func _ordered(paths: PackedStringArray) -> PackedStringArray:
	var sorted: PackedStringArray = paths.duplicate()
	sorted.sort()
	var ordered: PackedStringArray = PackedStringArray()
	for path: String in sorted:
		if path.begins_with(RUNTIME + "/"):
			ordered.append(path)
	for path: String in sorted:
		if not path.begins_with(RUNTIME + "/"):
			ordered.append(path)
	return ordered


static func _scan(dir: String, depth: int, found: PackedStringArray, late: PackedStringArray) -> void:
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return
	for file: String in access.get_files():
		var name: String = file.trim_suffix(".remap")
		if name.get_extension() != "gd" and name.get_extension() != "gdc":
			continue
		var base: String = name.get_basename()
		var path: String = dir.path_join(base + ".gd")
		if base == SCRIPT_NAME and not found.has(path):
			found.append(path)
		elif base == LATE_SCRIPT_NAME and not late.has(path):
			late.append(path)
	if depth >= MAX_DEPTH:
		return
	for sub: String in access.get_directories():
		if not sub.begins_with("."):
			_scan(dir.path_join(sub), depth + 1, found, late)
