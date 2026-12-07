class_name TGameScreens
extends RefCounted
## The stack of game screens. Static, no autoload. A screen id maps to a scene: systems register a
## default (`register`), and a game replaces any of them with the project setting
## `tessera/screens/<id>` without touching code. `open` shows the scene in one shared
## `TesseraScreenHost` on a `CanvasLayer`, over the map; the local players cannot move while a
## screen is open.

const SETTING_PREFIX: String = "tessera/screens/"
const LAYER: int = 60
const LAYER_NAME: StringName = &"TesseraScreens"
## Each screen of the stack is drawn this much higher (`z_index`) than the one under it, so it covers
## all of that one, also the parts raised inside it (a group of sprites standing in front of one
## another). A screen's own `z_index` values stay under it.
const SCREEN_Z_STEP: int = 100


class Events:
	extends RefCounted
	signal screen_opened(screen: TGameScreen)
	signal screen_closed(screen: TGameScreen, result: Variant)


static var _defaults: Dictionary[StringName, String] = {}
static var _stack: Array[TGameScreen] = []
static var _layer: CanvasLayer = null
static var _host: TesseraScreenHost = null
static var _locked: Array[TPlayerController] = []
static var _events: Events = Events.new()
static var _closed_frame: int = -100
## Scenes of the screens kept loaded once used or warmed, so opening one again only instances it
## (a freed screen would otherwise drop its scene and the next open reads it from disk again).
static var _scenes: Dictionary[String, PackedScene] = {}
static var _warming: Dictionary[String, bool] = {}


static func events() -> Events:
	return _events


## Sets the default scene of a screen id. A later call replaces it (a module's own version).
static func register(id: StringName, p_scene_path: String) -> void:
	_defaults[id] = p_scene_path


static func unregister(id: StringName) -> void:
	_defaults.erase(id)


static func ids() -> Array[StringName]:
	return _defaults.keys()


static func has(id: StringName) -> bool:
	return not scene_path(id).is_empty()


## The scene a screen id opens: the project's override, else the registered default.
static func scene_path(id: StringName) -> String:
	var override: String = str(ProjectSettings.get_setting(SETTING_PREFIX + String(id), ""))
	if not override.is_empty():
		return override
	return _defaults.get(id, "")


## The scene at `path`, loaded once and kept.
static func scene_of(path: String) -> PackedScene:
	if _scenes.has(path):
		return _scenes[path]
	var packed: PackedScene = load(path) as PackedScene
	if packed != null:
		_scenes[path] = packed
	return packed


## Loads the scenes of every registered screen ahead, one a frame on the main thread (as
## pokeemerald spreads its work in one-step-a-frame tasks), so a screen's first opening finds its
## scene in memory. `TGameBoot` calls it after the boot.
static func warm() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for id: StringName in _defaults:
		var path: String = scene_path(id)
		if not path.is_empty() and not _scenes.has(path):
			_warming[path] = true
	if not _warming.is_empty() and not tree.process_frame.is_connected(_warm_step):
		tree.process_frame.connect(_warm_step)


## Loads at once the scenes `warm` has not loaded yet.
static func warm_now() -> void:
	while not _warming.is_empty():
		_warm_step()


## Loads scenes `warm` has not loaded yet for up to `budget_msec` milliseconds (at least one).
static func warm_for(budget_msec: int) -> void:
	var start: int = Time.get_ticks_msec()
	while not _warming.is_empty():
		_warm_step()
		if Time.get_ticks_msec() - start >= budget_msec:
			return


## Whether `warm` still has scenes to load.
static func is_warming() -> bool:
	return not _warming.is_empty()


static func _warm_step() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if _warming.is_empty():
		if tree != null and tree.process_frame.is_connected(_warm_step):
			tree.process_frame.disconnect(_warm_step)
		return
	var path: String = _warming.keys()[0]
	_warming.erase(path)
	if ResourceLoader.exists(path):
		scene_of(path)


static func stack() -> Array[TGameScreen]:
	_prune()
	return _stack.duplicate()


static func top() -> TGameScreen:
	_prune()
	return _stack[_stack.size() - 1] if not _stack.is_empty() else null


static func is_open(id: StringName) -> bool:
	_prune()
	for screen: TGameScreen in _stack:
		if screen.screen_id == id:
			return true
	return false


static func any_open() -> bool:
	_prune()
	return not _stack.is_empty()


## Whether an open screen freezes the field (`TGameScreen.pauses_field`).
static func field_paused() -> bool:
	_prune()
	for screen: TGameScreen in _stack:
		if screen.pauses_field:
			return true
	return false


## True for a couple of frames after the last screen closed, so the press that closed it does not
## also act on the map (reopen the menu, start a talk).
static func just_closed() -> bool:
	return Engine.get_process_frames() - _closed_frame <= 2


static func host() -> TesseraScreenHost:
	return _host if _host != null and is_instance_valid(_host) else null


## Opens the screen `id` on top of the stack. Null when the id has no scene or the scene's root is
## not a `TGameScreen`.
static func open(tree: SceneTree, id: StringName, screen_args: Dictionary = {}) -> TGameScreen:
	var path: String = scene_path(id)
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("TGameScreens: no scene for screen '%s'" % id)
		return null
	var packed: PackedScene = scene_of(path)
	var screen: TGameScreen = packed.instantiate() as TGameScreen if packed != null else null
	if screen == null:
		push_warning("TGameScreens: the root of %s is not a TGameScreen" % path)
		return null
	return push(tree, screen, id, screen_args)


## Puts an already built screen on the stack (tests, screens made in code).
static func push(tree: SceneTree, screen: TGameScreen, id: StringName = &"", screen_args: Dictionary = {}) -> TGameScreen:
	_prune()
	_ensure_host(tree)
	if _stack.is_empty():
		_lock_players(tree)
	screen.screen_id = id
	screen.args = screen_args
	_stack.append(screen)
	screen.z_index = SCREEN_Z_STEP * (_stack.size() - 1)
	_host.viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.visible = true
	_refresh_visibility()
	screen._opened()
	TAudio.play_ui(screen.open_sound)
	if screen.music != null:
		TMapMusic.play(tree, screen.music)
	_events.screen_opened.emit(screen)
	return screen


## Closes `screen` and every screen above it. `closed(result)` is emitted on each.
static func close(screen: TGameScreen, value: Variant = null) -> void:
	_prune()
	var index: int = _stack.find(screen)
	if index < 0:
		return
	var leaving_list: Array[TGameScreen] = _stack.slice(index)
	_stack.resize(index)
	for i: int in range(leaving_list.size() - 1, -1, -1):
		var leaving: TGameScreen = leaving_list[i]
		leaving.is_closing = true
		leaving.result = value if leaving == screen else null
		leaving._closing()
	TAudio.play_ui(screen.close_sound)
	for i: int in range(leaving_list.size() - 1, -1, -1):
		var leaving: TGameScreen = leaving_list[i]
		leaving.closed.emit(leaving.result)
		_events.screen_closed.emit(leaving, leaving.result)
		leaving.queue_free()
	_prune()
	if _stack.size() > index:
		_refresh_visibility()
		return
	_refresh_visibility()
	if _stack.is_empty():
		_closed_frame = Engine.get_process_frames()
		_unlock_players()
		if _layer != null and is_instance_valid(_layer):
			_layer.visible = false
	else:
		_stack[_stack.size() - 1]._resumed(screen, value)


## Closes the menus on top, down to the topmost `menu_base` screen (kept open), or every screen
## when there is none: what a menu's "close all" button does (from a battle it goes back to the
## battle, from the field to the map).
static func close_menus() -> void:
	_prune()
	for i: int in range(_stack.size() - 1, -1, -1):
		if _stack[i].menu_base:
			if i + 1 < _stack.size():
				close(_stack[i + 1])
			return
	close_all()


static func close_all() -> void:
	_prune()
	if not _stack.is_empty():
		close(_stack[0])


static func _prune() -> void:
	var kept: Array[TGameScreen] = []
	for screen: TGameScreen in _stack:
		if is_instance_valid(screen) and not screen.is_queued_for_deletion():
			kept.append(screen)
	_stack = kept


static func _ensure_host(tree: SceneTree) -> void:
	if _layer != null and is_instance_valid(_layer) and _layer.is_inside_tree() and _layer.get_tree() == tree:
		return
	_layer = CanvasLayer.new()
	_layer.name = LAYER_NAME
	_layer.layer = LAYER
	tree.root.add_child(_layer)
	_host = TesseraScreenHost.new()
	_host.name = &"Host"
	_host.base_size = TesseraScreenHost.project_size()
	TTouchControls.ensure(tree)
	if TSettings.is_defined(TSettings.DISPLAY_SCALE):
		_host.scale_mode = int(TSettings.value(TSettings.DISPLAY_SCALE)) as TesseraScreenHost.ScaleMode
	_layer.add_child(_host)


static func _refresh_visibility() -> void:
	var covered: bool = false
	for i: int in range(_stack.size() - 1, -1, -1):
		_stack[i].visible = not covered
		covered = covered or _stack[i].opaque
	if _host != null and is_instance_valid(_host):
		_host.see_through = not covered


static func _lock_players(tree: SceneTree) -> void:
	_locked.clear()
	var scene: Node = tree.current_scene
	if scene == null:
		return
	for node: Node in scene.find_children("*", "TesseraPlayer", true, false):
		var player: TesseraPlayer = node as TesseraPlayer
		if player != null and player.player_controller != null:
			player.player_controller.lock(_events)
			_locked.append(player.player_controller)


static func _unlock_players() -> void:
	for controller: TPlayerController in _locked:
		if controller != null:
			controller.unlock(_events)
	_locked.clear()
