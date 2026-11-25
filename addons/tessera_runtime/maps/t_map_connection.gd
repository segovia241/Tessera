@tool
class_name TMapConnection
extends Resource
## An edge of a map that leads into a neighbouring map, like the connections of porymap. The
## neighbour lies past the given side of this map, shifted along that side by [member offset] tiles.

## Side of this map the neighbour touches, a TDir value.
@export_enum("Down:1", "Up:2", "Left:3", "Right:4") var side: int = TDir.DOWN
## Tiles the neighbour is shifted along the side (right for up/down, down for left/right).
@export var offset: int = 0
## The neighbouring map scene.
@export_file("*.tscn") var map: String = ""
