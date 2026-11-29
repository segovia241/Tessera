class_name TWarp
extends RefCounted
## A warp placed on a map's cells, read from a TesseraWarp node: the cells it covers from `first`, where
## it leads and how the player comes in at it.
## A `door` warp is taken by walking into its cell instead of stepping on it. An `arrow` warp (a
## direction) is taken by standing on it and pressing that direction; stepping onto it does nothing. A `back` warp leads to the
## map and warp the player last came from, like pokeemerald's dynamic warps,
## and to `target_map` when there is none.

var node: Node
var name: StringName = &""
var first: Vector2i = Vector2i.ZERO
var size: Vector2i = Vector2i.ONE
var target_map: String = ""
var target_warp: StringName = &""
var arrival_facing: int = TDir.NONE
var back: bool = false
var door: bool = false
## Stairs: the player comes in on the warp itself and walks one step off it (`arrival_facing`, down
## by default) once the screen has faded in.
var stairs: bool = false
var arrow: int = TDir.NONE


func _init(p_node: Node = null, p_first: Vector2i = Vector2i.ZERO, p_size: Vector2i = Vector2i.ONE, p_target_map: String = "",
		p_target_warp: StringName = &"", p_arrival_facing: int = TDir.NONE, p_back: bool = false, p_door: bool = false, p_arrow: int = TDir.NONE, p_stairs: bool = false) -> void:
	node = p_node
	name = p_node.name if p_node != null else &""
	first = p_first
	size = p_size.max(Vector2i.ONE)
	target_map = p_target_map
	target_warp = p_target_warp if p_target_warp != &"" else name
	arrival_facing = p_arrival_facing
	back = p_back
	door = p_door
	stairs = p_stairs
	arrow = p_arrow


func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			out.append(first + Vector2i(x, y))
	return out


func leads_out() -> bool:
	return not target_map.is_empty() or back


func arrival_cell(offset: Vector2i) -> Vector2i:
	var on: Vector2i = first + offset.clamp(Vector2i.ZERO, size - Vector2i.ONE)
	return on if stairs else on + TDir.vector(arrival_facing)


## The way the player walks off stairs after coming in on them.
func stairs_exit() -> int:
	return arrival_facing if arrival_facing != TDir.NONE else TDir.DOWN
