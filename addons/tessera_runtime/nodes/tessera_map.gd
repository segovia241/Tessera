@tool
class_name TesseraMap
extends Node2D
## A grid map. Paint it with child TileMapLayer nodes whose TileSet has the custom data layers
## `blocked` (bool), `elevation` (int) and `behavior` (String or int). An optional TileMapLayer named
## "Collision" overrides blocked and elevation per cell and is hidden in game. TileMapLayers with a z_index
## above 0 are treated as decoration drawn over actors and do not affect the grid, and so are layers in
## the group DECORATION_GROUP (the border drawn around a map, as in pokeemerald). The camera reaches as
## far as anything is drawn. TesseraActor
## nodes anywhere below this node are registered when the map starts. TesseraWarp nodes lead to other
## maps through TMapTravel. Maps listed in the properties' connections are drawn beside this one
## (TMapNeighbors, TMapStream) and the player walks into them without a fade.

signal map_ready
signal actor_interacted(actor_node: TesseraActor, target_node: TesseraActor, cell: Vector2i)
signal talk_started(session: TTalkSession, talker_node: TesseraActor, target_node: TesseraActor)
signal talk_ended(session: TTalkSession, talker_node: TesseraActor, target_node: TesseraActor)
## The player stepped on a warp that leads to another map, before the game travels there.
signal warp_entered(warp: TesseraWarp)

const COLLISION_LAYER_NAME: String = "Collision"
const DECORATION_GROUP: StringName = &"tessera_decoration"
const DATA_BLOCKED: String = "blocked"
const DATA_ELEVATION: String = "elevation"
const DATA_BEHAVIOR: String = "behavior"

## Elevation of cells whose tiles define none. 3 is the usual ground level.
@export_range(0, 15) var default_elevation: int = TMapGrid.ELEVATION_DEFAULT
## Name, music, weather, rules and neighbours of the map, usually a .tres next to the scene.
@export var properties: TMapProperties
## Whole-number zoom of the player's camera: 2 shows half as many tiles, each pixel still drawn as a
## square of screen pixels.
@export_range(1, 4) var camera_zoom: int = 1
## Cells the camera may show past everything the map draws, for a border drawn around it (as a texture,
## not tiles, so it costs nothing to draw).
@export_range(0, 64) var camera_margin: int = 0
## Seed for NPC randomness. Equal seeds give equal NPC movement on every peer.
@export var world_seed: int = 0
## Advance the world every physics tick. Turn off to drive TWorld.tick yourself.
@export var auto_tick: bool = true
## Layer that overrides collision data. Empty uses a child TileMapLayer named "Collision".
@export var collision_layer: TileMapLayer
## Keep the collision override layer visible while the game runs.
@export var show_collision_in_game: bool = false
## Draw blocked cells, elevations and behaviors over the map in the editor.
@export var show_collision_overlay: bool = false:
	set(value):
		show_collision_overlay = value
		_update_overlay()

var grid: TMapGrid
var world: TWorld
var talks: TTalk
var warps: TMapWarps = TMapWarps.new()
var neighbors: TMapNeighbors

var _actor_nodes: Array[TesseraActor] = []
var _players: Array[TesseraPlayer] = []
var _nodes_by_id: Dictionary[int, TesseraActor] = {}
var _overlay: Node2D

static var _default_properties: TMapProperties


func _ready() -> void:
	if Engine.is_editor_hint():
		_update_overlay()
		return
	TLocale.load_once()
	build()
	_ready_view()


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		TesseraWorldView.detach(self)
		if neighbors != null and not TMapTravel.switching:
			TMapStream.clear(get_tree())


func _attach_world_view() -> void:
	TesseraWorldView.attach(self)


func _ready_view() -> void:
	if TesseraWorldView.is_handing_over(get_tree()):
		TesseraWorldView.take_over(self)
	else:
		_attach_world_view.call_deferred()


func build() -> void:
	var cached: TMapGrid = TMapNeighbors.cached_grid(scene_path())
	grid = cached if cached != null else build_grid()
	world = TWorld.new(grid, world_seed)
	world.players_pass_through = TWorld.project_players_pass_through()
	world.interacted.connect(_on_interacted)
	talks = world.get_talks()
	talks.started.connect(_on_talk_started)
	talks.ended.connect(_on_talk_ended)
	var col: TileMapLayer = find_collision_layer()
	if col != null and not show_collision_in_game:
		col.visible = false
	var nodes: Array[TesseraActor] = []
	_collect_actor_nodes(self, nodes)
	_collect_warps(self)
	_place_arrival(nodes, TMapTravel.take_arrival())
	for node: TesseraActor in nodes:
		register_actor_node(node)
	world.step_finished.connect(_check_warp)
	world.bumped.connect(_check_door)
	if is_inside_tree() and not get_properties().connections.is_empty():
		neighbors = TMapNeighbors.new()
		add_child(neighbors, false, Node.INTERNAL_MODE_FRONT)
		neighbors.setup(self)
		neighbors.changed.connect(_refresh_cameras)
		world.register_move_resolver(_walk_off_edge)
	var allow_running: bool = get_properties().allow_running
	for player: TesseraPlayer in _players:
		player.map_allows_running = allow_running
	if is_inside_tree():
		TSave.map_started(self)
		TMapMusic.play_for(self)
	map_ready.emit()


func find_warp(warp_name: StringName) -> TesseraWarp:
	var warp: TWarp = warps.named(warp_name)
	return warp.node as TesseraWarp if warp != null else null


func warp_at(cell: Vector2i) -> TesseraWarp:
	var warp: TWarp = warps.at(cell)
	return warp.node as TesseraWarp if warp != null else null


func _collect_warps(node: Node) -> void:
	for child: Node in node.get_children():
		if child is TesseraWarp:
			warps.add((child as TesseraWarp).to_warp(self))
		if not (child is TesseraMap):
			_collect_warps(child)


func _place_arrival(nodes: Array[TesseraActor], arrival: Dictionary) -> void:
	var connection: Dictionary = TMapTravel.take_connection(scene_path())
	var cell: Vector2i = Vector2i.ZERO
	var facing: int = TDir.NONE
	if not connection.is_empty():
		cell = connection.cell
		facing = connection.facing
	else:
		var warp: TWarp = warps.arrival(arrival)
		if warp == null:
			return
		cell = warp.arrival_cell(arrival.get("offset", Vector2i.ZERO))
		facing = warp.arrival_facing
	for node: TesseraActor in nodes:
		if node is TesseraPlayer:
			node.global_position = to_global(node.position_for_pixel(cell * get_tile_size()))
			if facing != TDir.NONE:
				node.facing = facing
			return


func _check_warp(actor: TActor) -> void:
	if actor.is_player and neighbors != null and not grid.is_inside(actor.cell):
		_cross(actor)
		return
	_take_warp(actor, warps.should_travel(actor), actor.cell)


func _walk_off_edge(_world: TWorld, actor: TActor, _dir: int, dest: Vector2i, flags: int) -> int:
	if flags & TCollision.OUT_OF_BOUNDS == 0 or not actor.is_player or neighbors == null:
		return flags
	var span: TMapNeighbors.Span = neighbors.span_at(dest)
	if span == null or span.grid.is_blocked(span.to_neighbor(dest)):
		return flags
	return TCollision.NONE


func _cross(actor: TActor) -> void:
	var span: TMapNeighbors.Span = neighbors.span_at(actor.cell)
	if span == null:
		return
	TMapTravel.connection = {"map": span.map, "cell": span.to_neighbor(actor.cell), "facing": actor.facing}
	TMapNeighbors.remember(scene_path(), null, grid)
	neighbors.stream.shift(-span.origin, get_tile_size())
	TMapTravel.switch_now(self, span.packed, span.take_instance())


## Clears the decoration layers (the border) over `area`, where a neighbour map is drawn instead.
func clear_decoration(area: Rect2i) -> void:
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers, true)
	for layer: TileMapLayer in layers:
		if not layer.is_in_group(DECORATION_GROUP):
			continue
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				layer.erase_cell(Vector2i(x, y))


func _check_door(actor: TActor, dir: int, _flags: int) -> void:
	_take_warp(actor, warps.door_ahead(actor, dir), actor.cell + TDir.vector(dir))


func _take_warp(actor: TActor, warp: TWarp, cell: Vector2i) -> void:
	if warp == null:
		return
	var node: TesseraPlayer = node_for_actor(actor) as TesseraPlayer
	if node != null and node.player_controller != null:
		node.player_controller.lock(self)
	warp_entered.emit(warp.node as TesseraWarp)
	warps.travel(self, warp, cell)


func get_properties() -> TMapProperties:
	if properties != null:
		return properties
	if _default_properties == null:
		_default_properties = TMapProperties.new()
	return _default_properties


func scene_path() -> String:
	if scene_file_path != "":
		return scene_file_path
	return owner.scene_file_path if owner != null else ""


func get_tile_size() -> int:
	if grid != null:
		return grid.tile_size
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers)
	for layer: TileMapLayer in layers:
		if layer.tile_set != null:
			return layer.tile_set.tile_size.x
	return 16


func _refresh_cameras() -> void:
	for player: TesseraPlayer in _players:
		player.apply_camera_limits()


func drawn_rect() -> Rect2i:
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers, true)
	var area: Rect2i = grid.rect if grid != null else Rect2i()
	if neighbors != null:
		for s: TMapNeighbors.Span in neighbors.spans:
			area = area.merge(s.rect)
	area = area.grow(camera_margin)
	for layer: TileMapLayer in layers:
		var used: Rect2i = layer.get_used_rect()
		if used.size != Vector2i.ZERO and layer != find_collision_layer():
			area = used if area.size == Vector2i.ZERO else area.merge(used)
	return area


func find_collision_layer() -> TileMapLayer:
	if collision_layer != null:
		return collision_layer
	return find_child(COLLISION_LAYER_NAME, true, false) as TileMapLayer


func build_grid() -> TMapGrid:
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers)
	var col: TileMapLayer = find_collision_layer()
	var area: Rect2i = Rect2i()
	var first: bool = true
	for layer: TileMapLayer in layers:
		var used: Rect2i = layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		area = used if first else area.merge(used)
		first = false
	if first:
		area = Rect2i(0, 0, 1, 1)
	var g: TMapGrid = TMapGrid.new(area.size, get_tile_size_from(layers), area.position, default_elevation)
	for layer: TileMapLayer in layers:
		if layer != col and layer.z_index <= 0:
			_apply_layer(g, layer, false)
	if col != null:
		_apply_layer(g, col, true)
	return g


func register_actor_node(node: TesseraActor) -> TActor:
	if world == null or _actor_nodes.has(node):
		return node.actor
	var actor: TActor = node.create_actor(self)
	if world.add_actor(actor) == null:
		return null
	node.bind(self, actor)
	_actor_nodes.append(node)
	_nodes_by_id[actor.id] = node
	if node is TesseraPlayer:
		_players.append(node as TesseraPlayer)
	node.sync_view()
	return actor


func unregister_actor_node(node: TesseraActor) -> void:
	if not _actor_nodes.has(node):
		return
	_actor_nodes.erase(node)
	if node is TesseraPlayer:
		_players.erase(node as TesseraPlayer)
	if node.actor != null:
		_nodes_by_id.erase(node.actor.id)
		if world != null:
			world.remove_actor(node.actor.id)


func attach_actor_node(node: TesseraActor, actor: TActor) -> void:
	if world == null or actor == null or _actor_nodes.has(node) or world.get_actor(actor.id) != actor:
		return
	node.bind(self, actor)
	_actor_nodes.append(node)
	_nodes_by_id[actor.id] = node
	node.sync_view()


func detach_actor_node(node: TesseraActor) -> void:
	if not _actor_nodes.has(node):
		return
	_actor_nodes.erase(node)
	if node is TesseraPlayer:
		_players.erase(node as TesseraPlayer)
	if node.actor != null and _nodes_by_id.get(node.actor.id) == node:
		_nodes_by_id.erase(node.actor.id)


func get_players() -> Array[TesseraPlayer]:
	return _players


func node_for_actor(actor: TActor) -> TesseraActor:
	if actor == null:
		return null
	return _nodes_by_id.get(actor.id)


func cell_to_local(cell: Vector2i) -> Vector2:
	return Vector2(cell * get_tile_size())


func local_to_cell(point: Vector2) -> Vector2i:
	var t: float = get_tile_size()
	return Vector2i(floori(point.x / t), floori(point.y / t))


func tick() -> void:
	for player: TesseraPlayer in _players:
		player.poll_input()
	world.tick()
	for node: TesseraActor in _actor_nodes:
		node.sync_view()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or world == null or not auto_tick:
		return
	tick()


func _on_interacted(actor: TActor, target: TActor, cell: Vector2i) -> void:
	actor_interacted.emit(node_for_actor(actor), node_for_actor(target), cell)


func handles_talk() -> bool:
	return not talk_started.get_connections().is_empty()


func begin_talk(talker: TActor, target: TActor) -> TTalkSession:
	if talks == null:
		return null
	return talks.begin(talker, target)


func end_talk(session: TTalkSession) -> void:
	if talks != null:
		talks.end(session)


func talk_session_for(node: TesseraActor) -> TTalkSession:
	if talks == null or node == null or node.actor == null:
		return null
	return talks.session_for(node.actor)


func _on_talk_started(session: TTalkSession) -> void:
	if session.peer == 0:
		talk_started.emit(session, node_for_actor(session.talker), node_for_actor(session.target))


func _on_talk_ended(session: TTalkSession) -> void:
	if session.peer == 0:
		talk_ended.emit(session, node_for_actor(session.talker), node_for_actor(session.target))


static func get_tile_size_from(layers: Array[TileMapLayer]) -> int:
	for layer: TileMapLayer in layers:
		if layer.tile_set != null:
			return layer.tile_set.tile_size.x
	return 16


static func _apply_layer(g: TMapGrid, layer: TileMapLayer, override: bool) -> void:
	for cell: Vector2i in layer.get_used_cells():
		var data: TileData = layer.get_cell_tile_data(cell)
		if data == null:
			continue
		var blocked: bool = g.is_blocked(cell)
		var elevation: int = g.elevation_at(cell)
		var behavior: int = g.behavior_at(cell)
		if data.has_custom_data(DATA_BLOCKED):
			var b: bool = bool(data.get_custom_data(DATA_BLOCKED))
			blocked = b if override else (blocked or b)
		if data.has_custom_data(DATA_ELEVATION):
			var e: int = clampi(int(data.get_custom_data(DATA_ELEVATION)), 0, 15)
			if override or e != TMapGrid.ELEVATION_TRANSITION:
				elevation = e
		if data.has_custom_data(DATA_BEHAVIOR):
			var id: int = TBehavior.from_value(data.get_custom_data(DATA_BEHAVIOR))
			if id != TBehavior.NORMAL:
				behavior = id
		g.set_cell(cell, blocked, elevation, behavior)


func _collect_layers(node: Node, out: Array[TileMapLayer], with_decoration: bool = false) -> void:
	for child: Node in node.get_children():
		if child is TileMapLayer and (with_decoration or not child.is_in_group(DECORATION_GROUP)):
			out.append(child as TileMapLayer)
		if not (child is TesseraMap):
			_collect_layers(child, out, with_decoration)


func _collect_actor_nodes(node: Node, out: Array[TesseraActor]) -> void:
	for child: Node in node.get_children():
		if child is TesseraActor:
			out.append(child as TesseraActor)
		if not (child is TesseraMap):
			_collect_actor_nodes(child, out)


func _update_overlay() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _overlay == null:
		_overlay = Node2D.new()
		_overlay.z_index = 100
		_overlay.draw.connect(_draw_overlay)
		add_child(_overlay, false, Node.INTERNAL_MODE_BACK)
		var layers: Array[TileMapLayer] = []
		_collect_layers(self, layers)
		for layer: TileMapLayer in layers:
			if not layer.changed.is_connected(_overlay.queue_redraw):
				layer.changed.connect(_overlay.queue_redraw)
	_overlay.visible = show_collision_overlay
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	if not show_collision_overlay:
		return
	var g: TMapGrid = build_grid()
	var t: int = g.tile_size
	var font: Font = ThemeDB.fallback_font
	for y: int in range(g.rect.position.y, g.rect.end.y):
		for x: int in range(g.rect.position.x, g.rect.end.x):
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = Rect2(Vector2(c * t), Vector2(t, t))
			if g.is_blocked(c):
				_overlay.draw_rect(r, Color(1, 0, 0, 0.35))
			elif g.behavior_at(c) != TBehavior.NORMAL:
				_overlay.draw_rect(r, Color(0, 0.6, 1, 0.3))
			var e: int = g.elevation_at(c)
			if e != default_elevation:
				_overlay.draw_string(font, r.position + Vector2(2, t - 3), str(e), HORIZONTAL_ALIGNMENT_LEFT,
					-1, maxi(t / 2, 6), Color.YELLOW)
