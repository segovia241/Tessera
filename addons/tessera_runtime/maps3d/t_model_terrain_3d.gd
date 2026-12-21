class_name TModelTerrain3D
extends Resource
## The ground of a TesseraModelMap3D: one entry per map cell, row by row from the first cell of `area`.

## Map cells the terrain covers.
@export var area: Rect2i = Rect2i(0, 0, 1, 1)
## Height of the ground at the center of each cell, in cells.
@export var heights: PackedFloat32Array = PackedFloat32Array()
## 1 where the cell blocks movement, 0 where characters can stand.
@export var blocked: PackedInt32Array = PackedInt32Array()
## Behavior id of each cell (TBehavior).
@export var behaviors: PackedInt32Array = PackedInt32Array()
## Texture wrap modes that are not plain repeat, by model path and material name: [horizontal, vertical]
## as glTF sampler values (10497 repeat, 33071 clamp, 33648 mirror).
@export var wraps: Dictionary = {}


func cell_count() -> int:
	return area.size.x * area.size.y


func is_complete() -> bool:
	var count: int = cell_count()
	return count > 0 and heights.size() == count and blocked.size() == count and behaviors.size() == count
