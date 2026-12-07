class_name TTouchControls
extends RefCounted
## The game's one on-screen controller (a `TesseraTouchPad`), kept for the whole run: the global scene
## touch_controls.tscn (`TesseraTouchLayer`), a layer above the screens and the travel fade with the
## pad anchored to the game picture. New projects have it as the autoload `TesseraTouchControls`; in
## older ones the first map or screen adds it.
## Being one for the whole game, a finger held on it keeps the player walking from map to map and it
## is there on every screen (menus, battles, messages). Maps start it (`TesseraMap`); a pad placed in
## a map scene (older projects) hands over to it. On a touch screen it is always shown; elsewhere only
## with `tessera/input/touch/show_without_touchscreen`.

const LAYER: int = 110
const LAYER_NAME: StringName = &"TesseraTouchControls"
const PAD_NAME: StringName = &"TouchPad"
const FORCE_SETTING: String = "tessera/input/touch/show_without_touchscreen"
const SCENE: String = "res://addons/tessera_runtime/input/touch_controls.tscn"

## The player's choice that forces the pad (`MODE_SHOWN`, `MODE_HIDDEN`) or leaves it to the device
## (`MODE_AUTO`: a touch screen or `FORCE_SETTING`). It is the controls menu's "Show on-screen
## controls" (`TesseraControlsMenu.TouchMode`, same values, same file); the debug menu's "Touch pad"
## entry changes it too.
const MODE_AUTO: int = 0
const MODE_SHOWN: int = 1
const MODE_HIDDEN: int = 2
const MODE_SECTION: String = "touch"
const MODE_KEY: String = "mode"

## Where the choice is saved, shared with the controls menu.
static var config_path: String = "user://tessera_touch.cfg"
static var _mode: int = -1

## Why the pad is hidden now (`hide_for`), e.g. &"battle": a screen played by touching it.
static var hidden_by: Dictionary[StringName, bool] = {}
## The layer made by `ensure` until it is in the tree (it is added at the end of the frame).
static var _pending: TesseraTouchLayer = null


## Whether the game shows an on-screen controller here.
static func wanted() -> bool:
	var mode: int = forced_mode()
	if mode == MODE_SHOWN:
		return true
	if mode == MODE_HIDDEN:
		return false
	return DisplayServer.is_touchscreen_available() or bool(ProjectSettings.get_setting(FORCE_SETTING, false))


## The forced mode: `MODE_AUTO`, `MODE_SHOWN` or `MODE_HIDDEN`, read once from `config_path`.
static func forced_mode() -> int:
	if _mode < 0:
		var cfg: ConfigFile = ConfigFile.new()
		_mode = MODE_AUTO
		if cfg.load(config_path) == OK:
			_mode = clampi(int(cfg.get_value(MODE_SECTION, MODE_KEY, MODE_AUTO)), MODE_AUTO, MODE_HIDDEN)
	return _mode


## Forces the pad shown or hidden (or back to the device's choice), saves it in `config_path` and
## shows or hides the pad at once.
static func set_forced_mode(tree: SceneTree, mode: int) -> void:
	_mode = clampi(mode, MODE_AUTO, MODE_HIDDEN)
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(config_path)
	cfg.set_value(MODE_SECTION, MODE_KEY, _mode)
	cfg.save(config_path)
	var made: TesseraTouchPad = ensure(tree)
	if made != null and wanted():
		made.visible = true
	_refresh(tree)


## Reads the choice again from `config_path` next time (the controls menu saved a new one).
static func forget_mode() -> void:
	_mode = -1


## The game's pad, made on first use under the root of `tree`; null where none is wanted.
static func ensure(tree: SceneTree) -> TesseraTouchPad:
	if tree == null or tree.root == null or not wanted():
		return null
	var layer: TesseraTouchLayer = tree.root.get_node_or_null(NodePath(String(LAYER_NAME))) as TesseraTouchLayer
	if layer == null and _pending != null and is_instance_valid(_pending) and not _pending.is_queued_for_deletion():
		layer = _pending
	if layer == null:
		layer = (load(SCENE) as PackedScene).instantiate() as TesseraTouchLayer
		layer.name = LAYER_NAME
		_pending = layer
		tree.root.add_child.call_deferred(layer)
	var made: TesseraTouchPad = layer.get_node(NodePath(String(PAD_NAME))) as TesseraTouchPad
	made.global = true
	return made


## Whether the pad shows: wanted here and nothing hides it.
static func shown() -> bool:
	return wanted() and hidden_by.is_empty()


## Hides the pad while `reason` lasts (a battle, whose menus and messages are touched directly),
## releasing what it held; `show_for` with the same reason brings it back once no reason is left.
static func hide_for(tree: SceneTree, reason: StringName) -> void:
	hidden_by[reason] = true
	_refresh(tree)


static func show_for(tree: SceneTree, reason: StringName) -> void:
	hidden_by.erase(reason)
	_refresh(tree)


static func _refresh(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var layer: CanvasLayer = tree.root.get_node_or_null(NodePath(String(LAYER_NAME))) as CanvasLayer
	if layer == null:
		return
	var show: bool = shown()
	if layer.visible and not show:
		var held: TesseraTouchPad = layer.get_node_or_null(NodePath(String(PAD_NAME))) as TesseraTouchPad
		if held != null:
			held.release_all()
	layer.visible = show


## The game's pad, or null when it has not been made.
static func pad(tree: SceneTree) -> TesseraTouchPad:
	if tree == null or tree.root == null:
		return null
	var layer: CanvasLayer = tree.root.get_node_or_null(NodePath(String(LAYER_NAME))) as CanvasLayer
	if layer == null or not layer.visible:
		return null
	return layer.get_node_or_null(NodePath(String(PAD_NAME))) as TesseraTouchPad
