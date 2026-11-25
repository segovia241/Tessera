@tool
class_name TesseraPlayer
extends TesseraActor
## The player character. Reads Godot input actions (move_up, move_down, move_left, move_right,
## run, interact) and any TesseraTouchPad in the scene, and can follow it with a camera.

## Allow running while the run action is held.
@export var can_run: bool = true:
	set(value):
		can_run = value
		if player_controller != null:
			player_controller.can_run = value
## Create a Camera2D that follows the player, limited to the map.
@export var camera_follow: bool = true
## Touch pad to read. Empty uses the first TesseraTouchPad found in the scene.
@export var touch_pad: NodePath

var player_controller: TPlayerController
var input_sources: Array[TInputSource] = []
var camera: Camera2D


func _make_controller(_seed: int) -> TController:
	player_controller = TPlayerController.new()
	player_controller.can_run = can_run
	return player_controller


func bind(p_map: TesseraMap, p_actor: TActor) -> void:
	super.bind(p_map, p_actor)
	if input_sources.is_empty():
		input_sources.append(TActionInput.new())
		var pad: Node = get_node_or_null(touch_pad) if not touch_pad.is_empty() else null
		if pad == null:
			pad = get_tree().get_first_node_in_group(TesseraTouchPad.GROUP) if is_inside_tree() else null
		if pad is TesseraTouchPad:
			input_sources.append((pad as TesseraTouchPad).source)
	if camera_follow and camera == null:
		_create_camera()


func poll_input() -> void:
	if player_controller == null:
		return
	var dir: int = TDir.NONE
	var run: bool = false
	var interact: bool = false
	for source: TInputSource in input_sources:
		if dir == TDir.NONE:
			dir = source.direction()
		run = run or source.run_held()
		interact = source.interact_pressed() or interact
	player_controller.set_input(dir, run)
	if interact and actor != null and not actor.is_moving() and not player_controller.is_locked():
		map.world.interact(actor)


func _create_camera() -> void:
	camera = Camera2D.new()
	camera.position = Vector2(0, -tile_size() / 2.0)
	var g: TMapGrid = map.grid
	if g != null:
		var top_left: Vector2 = map.to_global(Vector2(g.rect.position * g.tile_size))
		var bottom_right: Vector2 = map.to_global(Vector2(g.rect.end * g.tile_size))
		camera.limit_left = int(top_left.x)
		camera.limit_top = int(top_left.y)
		camera.limit_right = int(bottom_right.x)
		camera.limit_bottom = int(bottom_right.y)
	add_child(camera, false, Node.INTERNAL_MODE_BACK)
	camera.make_current()
