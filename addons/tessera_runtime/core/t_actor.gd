class_name TActor
extends RefCounted
## Grid state of one character. The footprint `size` grows right and up from `cell` (bottom-left
## anchor). While a step is in progress the actor occupies both `cell` and `previous_cell`.

var id: int = 0
var cell: Vector2i = Vector2i.ZERO
var previous_cell: Vector2i = Vector2i.ZERO
var home_cell: Vector2i = Vector2i.ZERO
var facing: int = TDir.DOWN
var movement_dir: int = TDir.DOWN
var elevation: int = -1
var draw_elevation: int = TMapGrid.ELEVATION_DEFAULT
var size: Vector2i = Vector2i.ONE
var walk_area: Vector2i = Vector2i(-1, -1)
var solid: bool = true
var is_player: bool = false
var follower: bool = false
## Passes through every other actor and is passed through by them: only the map stops it. Another
## player of a multiplayer session where each one plays their own game (`TesseraNetwork.separate_games`)
## is a ghost, so it never gets in the way of this game's characters, events or trainers.
var ghost: bool = false
var swimming: bool = false
var sliding: bool = false
## The player moves it one cell by walking into it while pushing is allowed ([TFieldObstacles]).
var pushable: bool = false
var controller: TController = null
var components: Array[TActorComponent] = []
var component_names: Dictionary[StringName, TActorComponent] = {}
var pixel: Vector2i = Vector2i.ZERO
var jump_offset: int = 0
var motion: int = -1
var motion_frame: int = 0
## Frames of the motion advanced per tick (below 1 on soft ground: `TWorld.step_rate`).
var motion_rate: float = 1.0
## What is left of `motion_rate` towards the next frame.
var motion_carry: float = 0.0
var motion_dir: int = TDir.NONE
var motion_from: Vector2i = Vector2i.ZERO
var motion_to: Vector2i = Vector2i.ZERO
var origin_pixel: Vector2i = Vector2i.ZERO
var step_count: int = 0
var removed: bool = false


func _init(p_cell: Vector2i = Vector2i.ZERO, p_facing: int = TDir.DOWN) -> void:
	cell = p_cell
	previous_cell = p_cell
	home_cell = p_cell
	facing = p_facing
	movement_dir = p_facing


func is_moving() -> bool:
	return motion >= 0


func motion_length() -> int:
	return TMotion.length(motion)


func footprint_has(anchor: Vector2i, c: Vector2i) -> bool:
	return c.x >= anchor.x and c.x < anchor.x + size.x and c.y <= anchor.y and c.y > anchor.y - size.y


func occupies(c: Vector2i) -> bool:
	return footprint_has(cell, c) or footprint_has(previous_cell, c)


func front_cell() -> Vector2i:
	return cell + TDir.vector(facing)


func add_component(component_name: StringName, component: TActorComponent) -> void:
	remove_component(component_name)
	components.append(component)
	component_names[component_name] = component


func remove_component(component_name: StringName) -> void:
	var old: TActorComponent = component_names.get(component_name)
	if old != null:
		components.erase(old)
		component_names.erase(component_name)


func get_component(component_name: StringName) -> TActorComponent:
	return component_names.get(component_name)
