class_name TGameBoot
extends RefCounted
## Starts the game systems once per run. Every area that has something to register (screens,
## options, save sections, menu entries) ships a `tessera_boot.gd` in its folder, a script with
## `static func boot() -> void`; `ensure()` finds them under `res://addons/` (up to `MAX_DEPTH`
## folders deep) and calls each, the runtime's first. No area edits a shared list, and a module is
## booted only when its folder is in the build. `TesseraMap` and the first game screen call
## `ensure()`.

const ROOT: String = "res://addons"
const RUNTIME: String = "res://addons/tessera_runtime"
const SCRIPT_NAME: String = "tessera_boot"
const MAX_DEPTH: int = 4

static var _done: bool = false
static var _booted: PackedStringArray = PackedStringArray()


static func ensure() -> void:
	if _done:
		return
	_done = true
	_fill_phone_screen()
	TSettings.ensure_builtin()
	var found: PackedStringArray = PackedStringArray()
	_scan(ROOT, 0, found)
	found.sort()
	var ordered: PackedStringArray = PackedStringArray()
	for path: String in found:
		if path.begins_with(RUNTIME + "/"):
			ordered.append(path)
	for path: String in found:
		if not path.begins_with(RUNTIME + "/"):
			ordered.append(path)
	for path: String in ordered:
		var script: GDScript = load(path) as GDScript
		if script == null or not script.has_method(&"boot"):
			push_warning("TGameBoot: %s has no static boot()" % path)
			continue
		script.call(&"boot")
		_booted.append(path)
	TGameScreens.warm()


## On a phone or tablet the 16:9 game view fills the screen's height (or width) by a fraction
## instead of the nearest whole number, which left wide bands around it; the menus already did.
static func _fill_phone_screen() -> void:
	if not OS.has_feature("mobile"):
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


## The boot scripts that ran, in order.
static func booted() -> PackedStringArray:
	return _booted.duplicate()


## Forgets that the boot ran (tests).
static func reset() -> void:
	_done = false
	_booted.clear()


static func _scan(dir: String, depth: int, found: PackedStringArray) -> void:
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return
	for file: String in access.get_files():
		var name: String = file.trim_suffix(".remap")
		if name.get_basename() == SCRIPT_NAME and (name.get_extension() == "gd" or name.get_extension() == "gdc"):
			var path: String = dir.path_join(SCRIPT_NAME + ".gd")
			if not found.has(path):
				found.append(path)
	if depth >= MAX_DEPTH:
		return
	for sub: String in access.get_directories():
		if not sub.begins_with("."):
			_scan(dir.path_join(sub), depth + 1, found)
