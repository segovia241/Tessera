@tool
class_name TesseraMap3D
extends TesseraMap
## A map played as any TesseraMap and seen in 3D, as Black 2 and White 2's field: the ground, the trees
## and the buildings are 3D models and the characters stand on them as pictures that face the camera.
##
## It is a TesseraMap: the player, the other characters, the warps, the scripts and the followers are
## the same 2D nodes, placed on the map's cells (16 pixels a cell). What changes is where the cells come
## from and what is drawn:
## - `terrain` gives every cell its height, whether it blocks and its behavior, instead of tile layers.
## - The models go under a child `Node3D` named "Models", scaled so that a cell is one unit (1/16 for
##   B2W2's models, which measure a cell as 16 units).
## - While the game runs the 2D nodes are not drawn; a TMapView3D (`view`) shows the characters on the
##   3D ground and follows the player with B2W2's camera.
##
## Without `terrain` it is a plain TesseraMap.
@warning_ignore_start("integer_division")

const MODELS_NAME: String = "Models"

## Heights, collisions and behaviors of every cell.
@export var terrain: TModelTerrain3D
## Draw the models as the DS drew them: exact texels, vertex colors as the baked light, unshaded.
@export var ds_materials: bool = true

@export_group("Camera 3D")
## Vertical field of view, B2W2's: 40 degrees. With `sprite_pixel_perfect` it is adjusted a little so
## that one pixel of a character is a whole number of screen pixels.
@export_range(5.0, 90.0) var camera_fov: float = 40.0
## How far the camera looks down, B2W2's: 53.2 degrees.
@export_range(10.0, 89.0) var camera_pitch: float = 53.2
## Distance from the camera to the player in cells, B2W2's: 14.8.
@export_range(2.0, 60.0) var camera_distance: float = 14.8
## Size of one pixel of a character, in sixteenths of a cell. B2W2 draws its 32-pixel characters 28
## units tall on 16-unit cells: 0.875.
@export_range(0.1, 4.0) var sprite_texel: float = 0.875
## Keep every pixel of a character the same size on screen.
@export var sprite_pixel_perfect: bool = true
## Screen pixels for one pixel of a character; 0 takes the nearest to `camera_fov`.
@export_range(0, 12) var sprite_scale: int = 0

var view: TMapView3D


func _ready() -> void:
	if ds_materials:
		apply_ds_materials()
	super._ready()


func has_terrain() -> bool:
	return terrain != null and terrain.is_complete()


func find_models() -> Node3D:
	return get_node_or_null(NodePath(MODELS_NAME)) as Node3D


func build() -> void:
	super.build()
	if not has_terrain() or not is_inside_tree():
		return
	visible = false
	view = TMapView3D.new()
	view.name = "View3D"
	add_child(view, false, Node.INTERNAL_MODE_BACK)
	view.setup(self)


func build_grid() -> TMapGrid:
	if not has_terrain():
		return super.build_grid()
	var area: Rect2i = terrain.area
	var g: TMapGrid = TMapGrid.new(area.size, 16, area.position, default_elevation)
	for i: int in terrain.cell_count():
		var c: Vector2i = Vector2i(i % area.size.x, i / area.size.x) + area.position
		g.set_cell(c, terrain.blocked[i] != 0, default_elevation, terrain.behaviors[i])
	return g


func has_ground_view() -> bool:
	return view != null and view.camera != null


func ground_view() -> Basis:
	return view.ground_view() if has_ground_view() else Basis.IDENTITY


## Height of the ground at the center of a cell, in cells.
func height_at(cell: Vector2i) -> float:
	if not has_terrain() or not terrain.area.has_point(cell):
		return 0.0
	var at: Vector2i = cell - terrain.area.position
	return terrain.heights[at.x + terrain.area.size.x * at.y]


## Height of the ground at a point given in cells (a cell's center is at its number plus a half),
## between the heights of the cells around it, so a character climbs a slope smoothly.
func height_at_point(point: Vector2) -> float:
	var base: Vector2 = point - Vector2(0.5, 0.5)
	var cell: Vector2i = Vector2i(floori(base.x), floori(base.y))
	var t: Vector2 = base - Vector2(cell)
	var top: float = lerpf(_height_near(cell), _height_near(cell + Vector2i.RIGHT), t.x)
	var bottom: float = lerpf(_height_near(cell + Vector2i.DOWN), _height_near(cell + Vector2i.ONE), t.x)
	return lerpf(top, bottom, t.y)


func _height_near(cell: Vector2i) -> float:
	if not has_terrain():
		return 0.0
	return height_at(cell.clamp(terrain.area.position, terrain.area.end - Vector2i.ONE))


## Replaces the materials of the models with the DS material (TModelMaterial3D), with the texture wrap
## modes `terrain.wraps` names. Returns how many surfaces it set.
func apply_ds_materials() -> int:
	var models: Node3D = find_models()
	if models == null:
		return 0
	var made: Dictionary[Material, ShaderMaterial] = {}
	var count: int = 0
	for found: Node in models.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = found as MeshInstance3D
		if instance.mesh == null:
			continue
		var wraps: Dictionary = {}
		if terrain != null:
			wraps = terrain.wraps.get(_model_path(instance, models), {})
		for surface: int in instance.mesh.get_surface_count():
			var base: BaseMaterial3D = instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if base == null:
				continue
			if not made.has(base):
				made[base] = TModelMaterial3D.from(base, wraps)
			instance.set_surface_override_material(surface, made[base])
			count += 1
	return count


func _model_path(node: Node, models: Node3D) -> String:
	var at: Node = node
	while at != null and at != models:
		if at.scene_file_path != "":
			return at.scene_file_path
		at = at.get_parent()
	return ""
