@tool
class_name TesseraPlayer
extends TesseraActor
## The player character. Reads the move_up, move_down, move_left, move_right, run and interact game
## actions through TGameInput (keyboard, gamepads and TesseraTouchPad alike), and can follow it with
## a camera.

## Allow running while the run action is held (also needs the map to allow it and the game flag
## `FLAG_SYS_B_DASH`, the Running Shoes, which is on by default).
@export var can_run: bool = true:
	set(value):
		can_run = value
		_apply_running()
## Create a Camera2D that follows the player, limited to the map.
@export var camera_follow: bool = true
## Start a talk session (TesseraMap.talk_started) when interact faces a character and something
## listens to talk_started. The session locks this player until TesseraMap.end_talk.
@export var talk_on_interact: bool = true
## Open the in-game menu (screen id `start_menu`) when the `menu` game action is pressed while
## the player stands free: not moving, not locked, no screen open.
@export var menu_on_action: bool = true

var map_allows_running: bool = true:
	set(value):
		map_allows_running = value
		_apply_running()
var player_controller: TPlayerController
var input_sources: Array[TInputSource] = []
var camera: Camera2D


func create_actor(p_map: TesseraMap) -> TActor:
	var a: TActor = super.create_actor(p_map)
	a.is_player = true
	return a


func _make_controller(_seed: int) -> TController:
	player_controller = TPlayerController.new()
	var flag_events: TGameFlags.Events = TGameFlags.events()
	if not flag_events.changed.is_connected(_on_game_flag_changed):
		flag_events.changed.connect(_on_game_flag_changed)
		flag_events.reloaded.connect(_apply_running)
	_apply_running()
	return player_controller


func _apply_running() -> void:
	if player_controller != null:
		player_controller.can_run = can_run and map_allows_running and TGameFlags.flag(TGameFlags.RUNNING)


func _on_game_flag_changed(flag_name: StringName, _value: Variant) -> void:
	if flag_name == TGameFlags.RUNNING:
		_apply_running()


func bind(p_map: TesseraMap, p_actor: TActor) -> void:
	super.bind(p_map, p_actor)
	if input_sources.is_empty():
		input_sources.append(TActionInput.new())
	if camera_follow and camera == null:
		_create_camera()


func poll_input() -> void:
	if player_controller == null:
		return
	var dir: int = TDir.NONE
	var run: bool = false
	var sneak: bool = false
	var interact: bool = false
	for source: TInputSource in input_sources:
		if dir == TDir.NONE:
			dir = source.direction()
		run = run or source.run_held()
		sneak = sneak or source.sneak_held()
		interact = source.interact_pressed() or interact
	player_controller.set_input(dir, run, sneak)
	if menu_on_action and TGameInput.is_just_pressed(&"menu") and can_open_menu():
		TGameScreens.open(get_tree(), TStartMenu.SCREEN_ID)
		return
	if interact and actor != null and not actor.is_moving() and not player_controller.is_locked():
		var target: TActor = map.world.interact(actor)
		if target != null and talk_on_interact and map.handles_talk():
			map.begin_talk(actor, target)
		elif target == null and not TSurf.on_interact(self):
			TFieldObstacles.on_interact(self)


func can_open_menu() -> bool:
	return actor != null and not actor.is_moving() and player_controller != null \
		and not player_controller.is_locked() and not TGameScreens.any_open() and not TGameScreens.just_closed() \
		and TGameScreens.has(TStartMenu.SCREEN_ID)


## Keeps the camera inside everything the map draws, its connected neighbours included.
func apply_camera_limits() -> void:
	var g: TMapGrid = map.grid if map != null else null
	if camera == null or g == null:
		return
	var drawn: Rect2i = map.drawn_rect()
	var top_left: Vector2 = map.to_global(Vector2(drawn.position * g.tile_size))
	var bottom_right: Vector2 = map.to_global(Vector2(drawn.end * g.tile_size))
	camera.limit_left = int(top_left.x)
	camera.limit_top = int(top_left.y)
	camera.limit_right = int(bottom_right.x)
	camera.limit_bottom = int(bottom_right.y)


func _create_camera() -> void:
	camera = Camera2D.new()
	camera.position = Vector2(0, -tile_size() / 2.0)
	camera.zoom = Vector2.ONE * map.camera_zoom
	apply_camera_limits()
	add_child(camera, false, Node.INTERNAL_MODE_BACK)
	camera.make_current()
