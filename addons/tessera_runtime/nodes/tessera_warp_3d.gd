@tool
class_name TesseraWarp3D
extends Node3D
## A way out of a TesseraMap3D: when the player steps on one of its cells, the game travels to another
## map and the player comes in at the warp named `target_warp` there. Place it on its first cell, like
## a character; `size` makes it cover more cells to the east and south, for wide exits. A warp is also
## where the player comes in when another map sends them to it.

## The map scene the warp leads to. Empty makes it an arrival point only.
@export_file("*.tscn") var target_map: String = ""
## Name of the warp node the player comes in at in that map. Empty uses this warp's own name.
@export var target_warp: StringName = &""
## Cells the warp covers, from the cell it is placed on.
@export var size: Vector2i = Vector2i.ONE:
	set(value):
		size = value.max(Vector2i.ONE)
## Direction the player faces when coming in at this warp. The player appears one cell that way from
## the warp, so walking back takes them out again. None leaves them on the warp.
@export_enum("None:0", "Down:1", "Up:2", "Left:3", "Right:4") var arrival_facing: int = TDir.NONE
## Lead back to the map and warp the player came from, like pokeemerald's dynamic warps; `target_map`
## and `target_warp` are used when the player did not come from another map.
@export var back: bool = false


func to_warp(map: TesseraMap3D) -> TWarp:
	return TWarp.new(self, map.local_to_cell(map.to_local(global_position)), size, target_map, target_warp, arrival_facing, back)


func destination_warp() -> StringName:
	return target_warp if target_warp != &"" else name
