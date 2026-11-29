@tool
class_name TesseraWarp
extends Node2D
## A way out of a TesseraMap: the game travels to another map and the player comes in at the warp named
## `target_warp` there. A STEP warp is taken by finishing a step on one of its cells (stairs, map
## exits); a DOOR warp sits on a blocked cell and is taken by walking into it; an ARROW warp (the mats
## at the exit of a house, pokeemerald's MB_SOUTH_ARROW_WARP) is taken by standing on it and pressing
## `arrow_direction`: stepping onto it does nothing, so arriving on it is safe. A STAIRS warp (the
## stairs of houses, pokeemerald's MB_NON_ANIMATED_DOOR) is taken by stepping onto it, like STEP; the
## player coming in at one appears on the stairs, hidden while the screen fades in, and then walks
## one step off them towards `arrival_facing` (down when None), as `Task_ExitNonAnimDoor` does. Place
## it on its first cell; `size` makes it cover more cells to the right and down, for wide exits. A warp
## is also where the player comes in when another map sends them to it.

enum Kind { STEP, DOOR, ARROW, STAIRS }

## How the player takes the warp.
@export var kind: Kind = Kind.STEP
## The map scene the warp leads to. Empty makes it an arrival point only.
@export_file("*.tscn") var target_map: String = ""
## Name of the warp node the player comes in at in that map. Empty uses this warp's own name.
@export var target_warp: StringName = &""
## Cells the warp covers, from the cell it is placed on.
@export var size: Vector2i = Vector2i.ONE:
	set(value):
		size = value.max(Vector2i.ONE)
		queue_redraw()
## The direction that takes an ARROW warp.
@export_enum("Down:1", "Up:2", "Left:3", "Right:4") var arrow_direction: int = TDir.DOWN
## Direction the player faces when coming in at this warp. The player appears one cell that way from
## the warp, so walking back takes them out again. None leaves them on the warp.
@export_enum("None:0", "Down:1", "Up:2", "Left:3", "Right:4") var arrival_facing: int = TDir.NONE
## Lead back to the map and warp the player came from, like pokeemerald's dynamic warps; `target_map`
## and `target_warp` are used when the player did not come from another map.
@export var back: bool = false


func to_warp(map: TesseraMap) -> TWarp:
	return TWarp.new(self, map.local_to_cell(map.to_local(global_position)), size, target_map, target_warp, arrival_facing, back, kind == Kind.DOOR,
			arrow_direction if kind == Kind.ARROW else TDir.NONE, kind == Kind.STAIRS)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var t: float = 16.0
	draw_rect(Rect2(Vector2(-t / 2.0, -t / 2.0), Vector2(size) * t), Color(0.3, 0.6, 1.0, 0.35))
