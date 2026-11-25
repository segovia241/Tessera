@tool
class_name TesseraMap3D
extends Node3D
## A grid map drawn in 3D with a GridMap, in the style of the DS games. Each GridMap column (x, z) is
## one map cell. Paint it tile by tile, like a 2D tile map:
## - Ground: its highest item without collision shapes. An item as tall as the cell is floor and
##   characters stand on its top; a shorter one, like a layer of tall grass, is stood in. Each level
##   above floor_height raises the elevation by one, so cliffs block like elevation changes.
## - Obstacles: items with collision shapes block every cell their shapes cover and leave the ground
##   under them as it was.
## - Tags: text in square brackets in the item name, or the whole name without brackets. A behavior name (tall_grass, water, ice,
##   ledge_down...) gives the cell that behavior, and "ramp" makes the cell a slope that joins the level
##   below with the level above. Example: "Pond [water]", "Stairs [ramp]".
## - Collision: an optional second GridMap named "Collision" overrides the terrain, like the Collision
##   layer of 2D maps: any item in a column blocks the cell, an item tagged "free" clears it, a tag
##   "elevation:N" sets the cell's elevation and a behavior tag its behavior. It is hidden while the
##   game runs.
## Obstacles block the cells whose centers are inside their shapes.
## - Ponds: ground items tagged "pond" are drawn over by pond water (TPondWater3D): one mesh with a round
##   shore, waves and, in game, the reflection of the scene. The terrain library's "tessera_pond" metadata
##   sets the grass texture of the shore ("ground"), the shore "radius" and the "reflection" amount.
## TesseraActor3D nodes below this node are registered when the map starts.

signal map_ready
## The player stepped on a warp that leads to another map, before the game travels there.
signal warp_entered(warp: TesseraWarp3D)

## WINDOW draws at the full window resolution with 4x antialiasing, and gives the window back as it was
## when the map leaves the tree. GAME draws at the project's own resolution, scaled up unfiltered.
enum Resolution { WINDOW, GAME }

const CAMERA_AIM: float = 0.25
const COLLISION_MAP_NAME: String = "Collision"
const ELEVATION_TAG: String = "elevation:"

## GridMap with the terrain. Empty uses the first GridMap child that is not the collision map.
@export var grid_map: GridMap
## GridMap that overrides collision. Empty uses a child GridMap named "Collision".
@export var collision_map: GridMap
## Keep the collision map visible while the game runs.
@export var show_collision_in_game: bool = false
## Elevation of the floor.
@export_range(1, 14) var default_elevation: int = TMapGrid.ELEVATION_DEFAULT
## Height of the floor in levels: 1 when the ground is a row of blocks on level 0.
@export var floor_height: float = 1.0
## Name, music, weather, rules and neighbours of the map.
@export var properties: TMapProperties
## Seed for NPC randomness.
@export var world_seed: int = 0

@export_group("Camera")
## Create a camera that follows the first player.
@export var camera_follow: bool = true
## Vertical field of view in degrees. The default is the BW2 field camera.
@export_range(5.0, 90.0) var camera_fov: float = 40.0
## Downward tilt of the camera in degrees. The default is the BW2 field camera.
@export_range(10.0, 89.0) var camera_pitch: float = 53.2
## Distance from the player to the camera, in cells. The default is the BW2 field camera.
@export_range(2.0, 60.0) var camera_distance: float = 14.8
## Size of one pixel of the character sheets, in sixteenths of a cell. The default is BW2's.
@export_range(0.1, 4.0) var sprite_texel: float = 0.875
## Narrow the field of view a little so each sheet pixel covers a whole number of screen pixels.
@export var sprite_pixel_perfect: bool = true
## Screen pixels per sheet pixel when `sprite_pixel_perfect` is on. 0 picks the whole number closest
## to the size the characters have with `camera_fov`.
@export_range(0, 12) var sprite_scale: int = 0
## Resolution the map is drawn at.
@export var resolution: Resolution = Resolution.WINDOW

var grid: TMapGrid
var world: TWorld
var camera: Camera3D
var warps: TMapWarps = TMapWarps.new()

var _heights: PackedFloat32Array = PackedFloat32Array()
var _ponds: Dictionary[Vector2i, Vector2] = {}
var _water: MeshInstance3D
var _reflection: TWaterReflection3D
var _actor_nodes: Array[TesseraActor3D] = []
var _window_before: Array = []
var _players: Array[TesseraActor3D] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		build_grid()
		build_water()
		return
	TLocale.load_once()
	if resolution == Resolution.WINDOW:
		var root: Window = get_tree().root
		_window_before = [root.content_scale_mode, root.msaa_3d]
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.msaa_3d = Viewport.MSAA_4X
	build()


func _exit_tree() -> void:
	if _window_before.is_empty() or Engine.is_editor_hint():
		return
	var root: Window = get_tree().root
	root.content_scale_mode = _window_before[0]
	root.msaa_3d = _window_before[1]
	_window_before = []


func build() -> void:
	grid = build_grid()
	var col: GridMap = find_collision_map()
	if col != null and not show_collision_in_game:
		col.visible = false
	build_water()
	world = TWorld.new(grid, world_seed)
	world.players_pass_through = TWorld.project_players_pass_through()
	var nodes: Array[TesseraActor3D] = []
	_collect_actor_nodes(self, nodes)
	_collect_warps(self)
	_place_arrival(nodes, TMapTravel.take_arrival())
	for node: TesseraActor3D in nodes:
		register_actor_node(node)
	world.step_finished.connect(_check_warp)
	if camera_follow and not _players.is_empty():
		_create_camera()
	var music: AudioStream = get_properties().resolve_music()
	if is_inside_tree() and music != null:
		TMapMusic.play(get_tree(), music, get_properties().music_volume_db)
	map_ready.emit()


func get_warps() -> Array[TesseraWarp3D]:
	var out: Array[TesseraWarp3D] = []
	for warp: TWarp in warps.all():
		out.append(warp.node as TesseraWarp3D)
	return out


func find_warp(warp_name: StringName) -> TesseraWarp3D:
	var warp: TWarp = warps.named(warp_name)
	return warp.node as TesseraWarp3D if warp != null else null


func warp_at(cell: Vector2i) -> TesseraWarp3D:
	var warp: TWarp = warps.at(cell)
	return warp.node as TesseraWarp3D if warp != null else null


func _collect_warps(node: Node) -> void:
	for child: Node in node.get_children():
		if child is TesseraWarp3D:
			warps.add((child as TesseraWarp3D).to_warp(self))
		_collect_warps(child)


func _place_arrival(nodes: Array[TesseraActor3D], arrival: Dictionary) -> void:
	var warp: TWarp = warps.arrival(arrival)
	if warp == null:
		return
	for node: TesseraActor3D in nodes:
		if node.is_player:
			node.global_position = to_global(cell_to_local(warp.arrival_cell(arrival.get("offset", Vector2i.ZERO))))
			if warp.arrival_facing != TDir.NONE:
				node.facing = warp.arrival_facing
			return


func _check_warp(actor: TActor) -> void:
	var warp: TWarp = warps.should_travel(actor)
	if warp == null:
		return
	for player: TesseraActor3D in _players:
		if player.actor == actor and player.player_controller != null:
			player.player_controller.lock(self)
	warp_entered.emit(warp.node as TesseraWarp3D)
	warps.travel(self, warp, actor.cell)


func get_properties() -> TMapProperties:
	return properties if properties != null else TMapProperties.new()


func find_grid_map() -> GridMap:
	if grid_map != null:
		return grid_map
	for child: Node in get_children():
		if child is GridMap and child.name != COLLISION_MAP_NAME:
			return child as GridMap
	return null


func find_collision_map() -> GridMap:
	if collision_map != null:
		return collision_map
	return get_node_or_null(NodePath(COLLISION_MAP_NAME)) as GridMap


func build_grid() -> TMapGrid:
	var gm: GridMap = find_grid_map()
	var cells: Array[Vector3i] = gm.get_used_cells() if gm != null else []
	var area: Rect2i = Rect2i()
	for i: int in cells.size():
		var c: Vector2i = Vector2i(cells[i].x, cells[i].z)
		area = Rect2i(c, Vector2i.ONE) if i == 0 else area.merge(Rect2i(c, Vector2i.ONE))
	if cells.is_empty():
		area = Rect2i(0, 0, 1, 1)
	var g: TMapGrid = TMapGrid.new(area.size, 16, area.position, default_elevation)
	_ponds.clear()
	_heights.resize(area.size.x * area.size.y)
	_heights.fill(0.0)
	var top_level: PackedInt32Array = PackedInt32Array()
	top_level.resize(_heights.size())
	top_level.fill(-2147483648)
	var blocked: PackedByteArray = PackedByteArray()
	blocked.resize(_heights.size())
	if gm == null:
		return g
	var lib: MeshLibrary = gm.mesh_library
	var unit: Vector3 = gm.cell_size
	for cell: Vector3i in cells:
		var item: int = gm.get_cell_item(cell)
		if lib == null or item == GridMap.INVALID_CELL_ITEM:
			continue
		var c: Vector2i = Vector2i(cell.x, cell.z)
		var i: int = g.index_of(c)
		if not lib.get_item_shapes(item).is_empty():
			_mark_shapes(g, blocked, gm, cell, item)
			continue
		if cell.y < top_level[i]:
			continue
		top_level[i] = cell.y
		var mesh: Mesh = lib.get_item_mesh(item)
		var top: float = mesh.get_aabb().end.y if mesh != null else 0.0
		var behavior: int = TBehavior.NORMAL
		var ramp: bool = false
		for tag: String in item_tags(lib.get_item_name(item)):
			if tag == "ramp":
				ramp = true
			elif TBehavior.from_value(tag) != TBehavior.NORMAL:
				behavior = TBehavior.from_value(tag)
		if item_tags(lib.get_item_name(item)).has("pond"):
			_ponds[c] = Vector2(cell.y * unit.y + top, unit.y - top)
		else:
			_ponds.erase(c)
		if ramp:
			_heights[i] = (cell.y + 0.5) * unit.y
			g.set_cell(c, false, TMapGrid.ELEVATION_TRANSITION, behavior)
			continue
		_heights[i] = cell.y * unit.y + (unit.y if top >= unit.y * 0.95 else 0.0)
		g.set_cell(c, false, _elevation_for_height(_heights[i] / unit.y), behavior)
	_apply_collision_map(g, blocked)
	for i: int in blocked.size():
		if blocked[i] != 0:
			var c: Vector2i = Vector2i(i % area.size.x, i / area.size.x) + area.position
			g.set_cell(c, true, g.elevation_at(c), g.behavior_at(c))
	return g


func build_water() -> void:
	if _water != null:
		_water.queue_free()
		_water = null
	if _reflection != null:
		_reflection.queue_free()
		_reflection = null
	if _ponds.is_empty():
		return
	var gm: GridMap = find_grid_map()
	var info: Dictionary = gm.mesh_library.get_meta(TTileLibrary3D.POND, {}) if gm.mesh_library != null else {}
	var radius: float = info.get("radius", TPondWater3D.RADIUS)
	var mat: ShaderMaterial = TPondWater3D.material(info.get("ground") as Texture2D, radius)
	_water = MeshInstance3D.new()
	_water.mesh = TPondWater3D.mesh(_ponds, radius)
	_water.material_override = mat
	_water.layers = TWaterReflection3D.GROUND_LAYER
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water, false, Node.INTERNAL_MODE_BACK)
	var amount: float = info.get("reflection", 0.0)
	if amount > 0.0 and not Engine.is_editor_hint() and is_inside_tree():
		_reflection = TWaterReflection3D.new()
		_reflection.height = _ponds.values()[0].x + TPondWater3D.LIFT / TPondWater3D.UNIT
		_reflection.materials[mat] = amount
		add_child(_reflection, false, Node.INTERNAL_MODE_BACK)


func get_ponds() -> Dictionary[Vector2i, Vector2]:
	return _ponds


static func item_tags(item_name: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var from: int = item_name.find("[")
	while from >= 0:
		var to: int = item_name.find("]", from)
		if to < 0:
			break
		for tag: String in item_name.substr(from + 1, to - from - 1).split(" ", false):
			out.append(tag.to_lower())
		from = item_name.find("[", to)
	if out.is_empty() and not item_name.contains("["):
		out.append(item_name.strip_edges().to_lower())
	return out


func _apply_collision_map(g: TMapGrid, blocked: PackedByteArray) -> void:
	var col: GridMap = find_collision_map()
	if col == null or col.mesh_library == null:
		return
	for cell: Vector3i in col.get_used_cells():
		var c: Vector2i = Vector2i(cell.x, cell.z)
		var i: int = g.index_of(c)
		if i < 0:
			continue
		var elevation: int = g.elevation_at(c)
		var behavior: int = g.behavior_at(c)
		var free: bool = false
		for tag: String in item_tags(col.mesh_library.get_item_name(col.get_cell_item(cell))):
			if tag == "free":
				free = true
			elif tag.begins_with(ELEVATION_TAG):
				elevation = clampi(tag.trim_prefix(ELEVATION_TAG).to_int(), 0, 15)
			elif tag == TBehavior.name_of(TBehavior.NORMAL) or TBehavior.from_value(tag) != TBehavior.NORMAL:
				behavior = TBehavior.from_value(tag)
		blocked[i] = 0 if free else 1
		g.set_cell(c, g.is_blocked(c), elevation, behavior)


func height_at(cell: Vector2i) -> float:
	var i: int = grid.index_of(cell) if grid != null else -1
	return _heights[i] if i >= 0 else 0.0


func cell_to_local(cell: Vector2i) -> Vector3:
	var unit: Vector3 = _unit()
	return Vector3((cell.x + 0.5) * unit.x, height_at(cell), (cell.y + 0.5) * unit.z)


func local_to_cell(point: Vector3) -> Vector2i:
	var unit: Vector3 = _unit()
	return Vector2i(floori(point.x / unit.x), floori(point.z / unit.z))


func pixel_to_local(pixel: Vector2i, size: Vector2i) -> Vector3:
	var unit: Vector3 = _unit()
	var t: float = grid.tile_size
	var x: float = (pixel.x / t + size.x * 0.5) * unit.x
	var z: float = (pixel.y / t + 0.5) * unit.z
	var fx: float = pixel.x / t
	var fz: float = pixel.y / t
	var base: Vector2i = Vector2i(floori(fx), floori(fz))
	var h: float = height_at(base)
	if fx > base.x:
		h = lerpf(h, height_at(base + Vector2i.RIGHT), fx - base.x)
	elif fz > base.y:
		h = lerpf(h, height_at(base + Vector2i.DOWN), fz - base.y)
	return Vector3(x, h, z)


func register_actor_node(node: TesseraActor3D) -> TActor:
	if world == null or _actor_nodes.has(node):
		return node.actor
	var actor: TActor = node.create_actor(self)
	if world.add_actor(actor) == null:
		return null
	node.bind(self, actor)
	_actor_nodes.append(node)
	if actor.is_player:
		_players.append(node)
	node.sync_view()
	return actor


func unregister_actor_node(node: TesseraActor3D) -> void:
	if not _actor_nodes.has(node):
		return
	_actor_nodes.erase(node)
	_players.erase(node)
	if node.actor != null and world != null:
		world.remove_actor(node.actor.id)


func get_players() -> Array[TesseraActor3D]:
	return _players


func tick() -> void:
	for player: TesseraActor3D in _players:
		player.poll_input()
	world.tick()
	for node: TesseraActor3D in _actor_nodes:
		node.sync_view()
	if camera != null:
		_follow(_players[0])


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or world == null:
		return
	tick()


func _create_camera() -> void:
	camera = Camera3D.new()
	camera.fov = camera_fov
	camera.rotation_degrees = Vector3(-camera_pitch, 0.0, 0.0)
	add_child(camera, false, Node.INTERNAL_MODE_BACK)
	camera.make_current()
	_follow(_players[0])


func _follow(target: TesseraActor3D) -> void:
	var pitch: float = deg_to_rad(camera_pitch)
	var aim: Vector3 = target.position + Vector3(0.0, CAMERA_AIM, 0.0)
	camera.position = aim + Vector3(0.0, sin(pitch), cos(pitch)) * camera_distance
	camera.fov = _snapped_fov(_screen_lines())


func _screen_lines() -> float:
	var vp: Viewport = camera.get_viewport()
	if vp is Window:
		var w: Window = vp as Window
		if w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT and w.content_scale_size.y > 0:
			return w.content_scale_size.y
		return w.size.y
	return vp.get_visible_rect().size.y


func _snapped_fov(lines: float) -> float:
	var texel: float = sprite_texel / 16.0
	var depth: float = camera_distance + CAMERA_AIM * sin(deg_to_rad(camera_pitch))
	var exact: float = texel * lines / (2.0 * depth * tan(deg_to_rad(camera_fov) / 2.0))
	if not sprite_pixel_perfect or lines <= 0.0 or exact <= 0.0:
		return camera_fov
	var low: int = maxi(1, floori(exact))
	var k: int = low if absf(log(exact / low)) <= absf(log((low + 1) / exact)) else low + 1
	if sprite_scale > 0:
		k = sprite_scale
	return rad_to_deg(2.0 * atan(texel * lines / (2.0 * depth * k)))


func _unit() -> Vector3:
	var gm: GridMap = find_grid_map()
	return gm.cell_size if gm != null else Vector3.ONE


func _elevation_for_height(levels: float) -> int:
	return clampi(default_elevation + roundi(levels - floor_height), 1, 14)


func _mark_shapes(g: TMapGrid, blocked: PackedByteArray, gm: GridMap, cell: Vector3i, item: int) -> void:
	var shapes: Array = gm.mesh_library.get_item_shapes(item)
	var center: Vector3 = gm.map_to_local(cell)
	var basis: Basis = gm.get_basis_with_orthogonal_index(gm.get_cell_item_orientation(cell))
	var unit: Vector3 = gm.cell_size
	for s: int in range(0, shapes.size() - 1, 2):
		var shape: Shape3D = shapes[s] as Shape3D
		if shape == null:
			continue
		var xf: Transform3D = Transform3D(basis, center) * (shapes[s + 1] as Transform3D)
		var box: AABB = xf * shape.get_debug_mesh().get_aabb()
		var from: Vector2i = Vector2i(floori(box.position.x / unit.x - 0.5) + 1, floori(box.position.z / unit.z - 0.5) + 1)
		var to: Vector2i = Vector2i(ceili(box.end.x / unit.x - 0.5), ceili(box.end.z / unit.z - 0.5))
		for z: int in range(from.y, to.y):
			for x: int in range(from.x, to.x):
				var i: int = g.index_of(Vector2i(x, z))
				if i >= 0:
					blocked[i] = 1


func _collect_actor_nodes(node: Node, out: Array[TesseraActor3D]) -> void:
	for child: Node in node.get_children():
		if child is TesseraActor3D:
			out.append(child as TesseraActor3D)
		_collect_actor_nodes(child, out)
