class_name TMapConverter3D
extends RefCounted
## Turns a finished 2D map (TesseraMap) into a 3D one (TesseraMap3D) without losing what the 2D map
## already decides, so a map can be laid out quickly in 2D and given the 3D look later:
## - Terrain: each cell's 2D tile picks a 3D tile through `rules` (TTileRules3D), painted with
##   TTerrain3D and the 3D tile library, at the level of the cell's 2D elevation.
## - Collision, elevation and behavior stay exactly as in 2D: after painting, every cell where the 3D
##   terrain would differ gets an item in the "Collision" GridMap that sets the 2D values back.
## - Events: characters (TesseraActor, TesseraPlayer) become TesseraActor3D with all their settings,
##   warps (TesseraWarp) become TesseraWarp3D, and the map keeps its properties and seed. Other
##   nodes that are not 2D drawing (UI layers, menus, the touch pad, network) are copied as they are.
## `mismatches` lists the cells whose 3D values still differ after the conversion (none when it worked).

const TERRAIN_NAME: String = "Terrain"
const ACTORS_NAME: String = "Actors"
const OVERRIDE_PREFIX: String = "Override"

var library: MeshLibrary
var rules: TTileRules3D
var sky: Color = Color(0.5161, 0.7742, 0.9677)
var mismatches: Array[Vector2i] = []

var _override_items: Dictionary[String, int] = {}
var _overrides: MeshLibrary


func _init(p_library: MeshLibrary, p_rules: TTileRules3D) -> void:
	library = p_library
	rules = p_rules


func convert(source: TesseraMap) -> TesseraMap3D:
	var grid: TMapGrid = source.build_grid()
	var map: TesseraMap3D = TesseraMap3D.new()
	map.name = source.name
	map.properties = source.properties
	map.world_seed = source.world_seed
	map.default_elevation = source.default_elevation
	var terrain: GridMap = _grid_map(map, TERRAIN_NAME, library)
	_overrides = MeshLibrary.new()
	_override_items.clear()
	var collision: GridMap = _grid_map(map, TesseraMap3D.COLLISION_MAP_NAME, _overrides)
	var land: TTerrain3D = TTerrain3D.new(library)
	var ids: Dictionary[Vector2i, String] = _tile_ids(source)
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			var rule: Dictionary = rules.rule_for(cell, ids.get(cell, ""), TBehavior.name_of(grid.behavior_at(cell)))
			land.paint(cell, String(rule.get("ground", rules.default_ground)), level_for(grid.elevation_at(cell), source.default_elevation))
			for o: Dictionary in TTileRules3D.objects_of(rule):
				var at: Array = o.at
				land.set_object(cell + Vector2i(int(at[0]), int(at[1])), String(o.object))
	for cell: Vector2i in land.objects.keys():
		if not land.has(cell):
			land.objects.erase(cell)
	land.apply(terrain)
	_restore_2d_values(map, grid, collision)
	_copy_events(source, map, land)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "Environment"
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = sky
	_own(map, map, env)
	return map


static func level_for(elevation: int, default_elevation: int) -> int:
	if elevation == TMapGrid.ELEVATION_TRANSITION or elevation == TMapGrid.ELEVATION_MULTI_LEVEL:
		return 0
	return maxi(0, elevation - default_elevation)


func _restore_2d_values(map: TesseraMap3D, grid: TMapGrid, collision: GridMap) -> void:
	var seen: TMapGrid = map.build_grid()
	mismatches.clear()
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			var blocked: bool = grid.is_blocked(cell)
			var elevation: int = grid.elevation_at(cell)
			var behavior: int = grid.behavior_at(cell)
			if seen.is_inside(cell) and seen.is_blocked(cell) == blocked and seen.elevation_at(cell) == elevation \
					and seen.behavior_at(cell) == behavior:
				continue
			var tags: PackedStringArray = PackedStringArray()
			if not blocked:
				tags.append("free")
			tags.append(TesseraMap3D.ELEVATION_TAG + str(elevation))
			tags.append(TBehavior.name_of(behavior))
			collision.set_cell_item(Vector3i(cell.x, 0, cell.y), _override_item(" ".join(tags), blocked))
	var after: TMapGrid = map.build_grid()
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not after.is_inside(cell) or after.is_blocked(cell) != grid.is_blocked(cell) \
					or after.elevation_at(cell) != grid.elevation_at(cell) or after.behavior_at(cell) != grid.behavior_at(cell):
				mismatches.append(cell)


func _override_item(tags: String, blocked: bool) -> int:
	if _override_items.has(tags):
		return _override_items[tags]
	var id: int = _overrides.get_last_unused_item_id()
	_overrides.create_item(id)
	_overrides.set_item_name(id, "%s [%s]" % [OVERRIDE_PREFIX, tags])
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.2, 0.2, 0.45) if blocked else Color(0.2, 1.0, 0.4, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.9, 0.2, 0.9)
	box.material = mat
	_overrides.set_item_mesh(id, box)
	_override_items[tags] = id
	return id


func _tile_ids(source: TesseraMap) -> Dictionary[Vector2i, String]:
	var out: Dictionary[Vector2i, String] = {}
	var collision: TileMapLayer = source.find_collision_layer()
	for layer: TileMapLayer in source.find_children("*", "TileMapLayer", true, false):
		if layer == collision or layer.z_index > 0:
			continue
		for cell: Vector2i in layer.get_used_cells():
			if out.has(cell):
				continue
			out[cell] = rules.tile_id(layer, cell)
	return out


func _copy_events(source: TesseraMap, map: TesseraMap3D, land: TTerrain3D) -> void:
	var actors: Node3D = Node3D.new()
	actors.name = ACTORS_NAME
	_own(map, map, actors)
	for node: Node in source.get_children():
		if node is TileMapLayer:
			continue
		_copy_node(node, source, map, actors, land)


func _copy_node(node: Node, source: TesseraMap, map: TesseraMap3D, actors: Node3D, land: TTerrain3D) -> void:
	if node is TesseraActor:
		var actor: TesseraActor = node as TesseraActor
		var copy: TesseraActor3D = TesseraActor3D.new()
		copy.name = actor.name
		for property: StringName in TesseraActor3D.SETTINGS:
			copy.set(property, actor.get(property))
		copy.is_player = actor is TesseraPlayer
		var cell: Vector2i = actor.cell_for_local(_local_in(source, actor))
		copy.position = Vector3(cell.x + 0.5, land.level_of(cell) + 1.0, cell.y + 0.5)
		_own(map, actors, copy)
	elif node is TesseraWarp:
		var warp: TesseraWarp = node as TesseraWarp
		var copy: TesseraWarp3D = TesseraWarp3D.new()
		copy.name = warp.name
		copy.target_map = warp.target_map
		copy.target_warp = warp.target_warp
		copy.size = warp.size
		copy.arrival_facing = warp.arrival_facing
		copy.back = warp.back
		var cell: Vector2i = source.local_to_cell(_local_in(source, warp))
		copy.position = Vector3(cell.x + 0.5, land.level_of(cell) + 1.0, cell.y + 0.5)
		_own(map, map, copy)
	elif node is Node2D:
		for child: Node in node.get_children():
			_copy_node(child, source, map, actors, land)
	else:
		var copy: Node = node.duplicate()
		_own(map, map, copy)
		for child: Node in copy.find_children("*", "", true, false):
			child.owner = map


func _local_in(source: TesseraMap, node: Node2D) -> Vector2:
	var xf: Transform2D = Transform2D.IDENTITY
	var n: Node = node
	while n != null and n != source:
		if n is Node2D:
			xf = (n as Node2D).transform * xf
		n = n.get_parent()
	return xf.origin


func _grid_map(map: TesseraMap3D, grid_name: String, lib: MeshLibrary) -> GridMap:
	var gm: GridMap = GridMap.new()
	gm.name = grid_name
	gm.mesh_library = lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	_own(map, map, gm)
	return gm


func _own(map: TesseraMap3D, parent: Node, node: Node) -> void:
	parent.add_child(node)
	node.owner = map
