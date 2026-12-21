@tool
class_name TesseraMap
extends Node2D
## A grid map. Paint it with child TileMapLayer nodes whose TileSet has the custom data layers
## `blocked` (bool), `elevation` (int) and `behavior` (String or int). Data layers, the TileMapLayers
## named "Collision" and "Behavior" (or in the group DATA_GROUP), painted with the data tile set
## ([TDataTiles]), override blocked, elevation and behavior per cell and are hidden in game. TileMapLayers with a z_index
## above 0 are treated as decoration drawn over actors and do not affect the grid, and so are layers in
## the group DECORATION_GROUP (the border drawn around a map, as in pokeemerald). The camera reaches as
## far as anything is drawn. TesseraActor
## nodes anywhere below this node are registered when the map starts. TesseraWarp nodes lead to other
## maps through TMapTravel. Maps listed in the properties' connections are drawn beside this one
## (TMapNeighbors, TMapStream) and the player walks into them without a fade.
@warning_ignore_start("integer_division")

signal map_ready
signal actor_interacted(actor_node: TesseraActor, target_node: TesseraActor, cell: Vector2i)
signal talk_started(session: TTalkSession, talker_node: TesseraActor, target_node: TesseraActor)
signal talk_ended(session: TTalkSession, talker_node: TesseraActor, target_node: TesseraActor)
## The player stepped on a warp that leads to another map, before the game travels there.
signal warp_entered(warp: TesseraWarp)

const COLLISION_LAYER_NAME: String = "Collision"
const BEHAVIOR_LAYER_NAME: String = "Behavior"
const DECORATION_GROUP: StringName = &"tessera_decoration"
const DATA_GROUP: StringName = &"tessera_data"
const DATA_BLOCKED: String = "blocked"
const DATA_ELEVATION: String = "elevation"
const DATA_BEHAVIOR: String = "behavior"
const DATA_FIELDS: String = "data_fields"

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
## Data layer for behaviors. Empty uses a child TileMapLayer named "Behavior".
@export var behavior_layer: TileMapLayer
## Keep the data layers (collision, behavior) visible while the game runs.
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
	TGameBoot.ensure()
	TTouchControls.ensure(get_tree())
	build()


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		if neighbors != null and not TMapTravel.switching:
			TMapStream.clear(get_tree())


func build() -> void:
	var cached: TMapGrid = TMapNeighbors.cached_grid(scene_path())
	grid = cached if cached != null else build_grid()
	world = TWorld.new(grid, world_seed)
	world.players_pass_through = TWorld.project_players_pass_through()
	world.interacted.connect(_on_interacted)
	TStepEffects.attach(self)
	TFieldObstacles.attach(self)
	talks = world.get_talks()
	talks.started.connect(_on_talk_started)
	talks.ended.connect(_on_talk_ended)
	if not show_collision_in_game:
		for data_layer: TileMapLayer in find_data_layers():
			data_layer.visible = false
	var nodes: Array[TesseraActor] = []
	_collect_actor_nodes(self, nodes)
	_collect_warps(self)
	var entry: int = _place_arrival(nodes, TMapTravel.take_arrival())
	for node: TesseraActor in nodes:
		register_actor_node(node)
	world.step_finished.connect(_check_warp)
	world.bumped.connect(_check_door)
	world.turned.connect(_check_arrow)
	if is_inside_tree() and get_properties().connections.is_empty():
		var drawn: Array[TileMapLayer] = []
		_collect_layers(self, drawn)
		TWaterView.attach(drawn, grid, self)
	if is_inside_tree() and not get_properties().connections.is_empty():
		neighbors = TMapNeighbors.new()
		add_child(neighbors, false, Node.INTERNAL_MODE_FRONT)
		neighbors.setup(self)
		neighbors.edges.attach(world)
		neighbors.changed.connect(_refresh_cameras)
	var allow_running: bool = get_properties().allow_running
	for player: TesseraPlayer in _players:
		player.map_allows_running = allow_running
	if is_inside_tree():
		if entry == TMapTravel.Entry.START and TSave.is_continuing(self):
			entry = TMapTravel.Entry.CONTINUE
		TSave.map_started(self)
		TMapMusic.play_for(self)
	map_ready.emit()
	if is_inside_tree():
		TMapTravel.enter(self, entry)
		TesseraNetwork.follow_into(self)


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


var _stairs_walker: int = TDir.NONE


func _place_arrival(nodes: Array[TesseraActor], arrival: Dictionary) -> int:
	var connection: Dictionary = TMapTravel.take_connection(scene_path())
	var cell: Vector2i = Vector2i.ZERO
	var facing: int = TDir.NONE
	var entry: int = TMapTravel.Entry.CONNECTION
	if not connection.is_empty():
		cell = connection.cell
		facing = connection.facing
	else:
		var warp: TWarp = warps.arrival(arrival)
		if warp == null:
			return TMapTravel.Entry.START
		cell = warp.arrival_cell(arrival.get("offset", Vector2i.ZERO))
		facing = warp.stairs_exit() if warp.stairs else warp.arrival_facing
		if facing == TDir.NONE:
			facing = int(arrival.get("facing", TDir.NONE))
		entry = TMapTravel.Entry.WARP
		if warp.stairs:
			_stairs_walker = facing
	for node: TesseraActor in nodes:
		if node is TesseraPlayer:
			if bool(connection.get("running", false)):
				node.continue_running()
			node.global_position = to_global(node.position_for_pixel(cell * get_tile_size()))
			if facing != TDir.NONE:
				node.facing = facing
			if _stairs_walker != TDir.NONE:
				_walk_off_stairs.call_deferred(node as TesseraPlayer, _stairs_walker)
				_stairs_walker = TDir.NONE
			break
	return entry


## pokeemerald's `Task_ExitNonAnimDoor`: hidden on the stairs while the screen fades in, then one
## step off them, the controls held until it is done.
func _walk_off_stairs(player: TesseraPlayer, dir: int) -> void:
	player.visible = false
	var travel: TMapTravel = TMapTravel.active
	var lock: bool = player.player_controller != null
	if lock:
		player.player_controller.lock(self)
	if travel != null and is_instance_valid(travel):
		await travel.tree_exiting
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	player.visible = true
	if player.actor != null and world != null:
		world.try_step(player.actor, dir, TMotion.WALK)
		while is_instance_valid(player) and player.actor != null and player.actor.is_moving():
			await get_tree().process_frame
	if lock and is_instance_valid(player) and player.player_controller != null:
		player.player_controller.unlock(self)


func _check_warp(actor: TActor) -> void:
	if actor.is_player and neighbors != null and not grid.is_inside(actor.cell):
		_cross(actor)
		return
	_take_warp(actor, warps.should_travel(actor), actor.cell)


func _cross(actor: TActor) -> void:
	var span: TMapNeighbors.Span = neighbors.span_at(actor.cell)
	if span == null:
		return
	var crossing: TesseraActor = node_for_actor(actor)
	TMapTravel.connection = {"map": span.map, "cell": span.to_neighbor(actor.cell), "facing": actor.facing,
		"running": crossing != null and crossing.is_shown_running()}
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
	var arrow: TWarp = warps.arrow_here(actor, dir)
	if arrow != null:
		_take_warp(actor, arrow, actor.cell)
		return
	_take_warp(actor, warps.door_ahead(actor, dir), actor.cell + TDir.vector(dir))


func _check_arrow(actor: TActor, dir: int) -> void:
	if actor.is_moving() and actor.motion_from != actor.motion_to:
		return
	var node: TesseraPlayer = node_for_actor(actor) as TesseraPlayer
	if node == null or node.player_controller == null or node.player_controller.is_locked():
		return
	_take_warp(actor, warps.arrow_here(actor, dir), actor.cell)


func _take_warp(actor: TActor, warp: TWarp, cell: Vector2i) -> void:
	if warp == null:
		return
	var node: TesseraPlayer = node_for_actor(actor) as TesseraPlayer
	if node != null and node.player_controller != null:
		node.player_controller.lock(self)
	warp_entered.emit(warp.node as TesseraWarp)
	warps.travel(self, warp, cell)
	if not TMapTravel.arrival.is_empty():
		TMapTravel.arrival["facing"] = actor.facing


## The characters of the map that are registered now.
func actor_nodes() -> Array[TesseraActor]:
	return _actor_nodes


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
	var data_layers: Array[TileMapLayer] = find_data_layers()
	for layer: TileMapLayer in layers:
		var used: Rect2i = layer.get_used_rect()
		if used.size != Vector2i.ZERO and not data_layers.has(layer):
			area = used if area.size == Vector2i.ZERO else area.merge(used)
	return area


func find_collision_layer() -> TileMapLayer:
	if collision_layer != null:
		return collision_layer
	return find_child(COLLISION_LAYER_NAME, true, false) as TileMapLayer


func find_behavior_layer() -> TileMapLayer:
	if behavior_layer != null:
		return behavior_layer
	return find_child(BEHAVIOR_LAYER_NAME, true, false) as TileMapLayer


## The data layers in the order they apply: the collision layer, the behavior layer, then the layers
## in the group DATA_GROUP in tree order.
func find_data_layers() -> Array[TileMapLayer]:
	var out: Array[TileMapLayer] = []
	for layer: TileMapLayer in [find_collision_layer(), find_behavior_layer()]:
		if layer != null and not out.has(layer):
			out.append(layer)
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers, true)
	for layer: TileMapLayer in layers:
		if layer.is_in_group(DATA_GROUP) and not out.has(layer):
			out.append(layer)
	return out


func is_data_layer(layer: TileMapLayer) -> bool:
	return find_data_layers().has(layer)


func build_grid() -> TMapGrid:
	var layers: Array[TileMapLayer] = []
	_collect_layers(self, layers)
	var data_layers: Array[TileMapLayer] = find_data_layers()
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
		if not data_layers.has(layer) and layer.z_index <= 0:
			_apply_layer(g, layer, false)
	for layer: TileMapLayer in data_layers:
		_apply_layer(g, layer, true)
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
	world.others_paused = TGameScreens.field_paused()
	world.tick()
	for node: TesseraActor in _actor_nodes:
		node.sync_view()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or world == null or not auto_tick:
		return
	tick()


func _on_interacted(actor: TActor, target: TActor, cell: Vector2i) -> void:
	actor_interacted.emit(node_for_actor(actor), node_for_actor(target), cell)


## Whether the map is seen through a 3D camera instead of the 2D one (TesseraMap3D), so what is drawn
## over the screen and must lie on the ground (cloud shadows) asks `ground_view` where each pixel is.
func has_ground_view() -> bool:
	return false


## From a pixel of the game's screen, as (x, y, 1), to the place on the ground it shows, in the map's
## pixels: divide the result's x and y by its z.
func ground_view() -> Basis:
	return Basis.IDENTITY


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
		if override and data.has_custom_data(DATA_FIELDS):
			var fields: int = int(data.get_custom_data(DATA_FIELDS))
			if fields & TDataTiles.FIELD_BLOCKED and data.has_custom_data(DATA_BLOCKED):
				blocked = bool(data.get_custom_data(DATA_BLOCKED))
			if fields & TDataTiles.FIELD_ELEVATION and data.has_custom_data(DATA_ELEVATION):
				elevation = clampi(int(data.get_custom_data(DATA_ELEVATION)), 0, 15)
			if fields & TDataTiles.FIELD_BEHAVIOR and data.has_custom_data(DATA_BEHAVIOR):
				behavior = TBehavior.from_value(data.get_custom_data(DATA_BEHAVIOR))
			g.set_cell(cell, blocked, elevation, behavior)
			continue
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
		_collect_layers(self, layers, true)
		for layer: TileMapLayer in layers:
			if not layer.changed.is_connected(_overlay.queue_redraw):
				layer.changed.connect(_overlay.queue_redraw)
	_overlay.visible = show_collision_overlay
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	if not show_collision_overlay:
		return
	draw_data_overlay(_overlay, build_grid(), default_elevation)


## Draws the grid the way the editor overlay shows it, with the pictures of the data tiles: a cell
## with a behavior shows its behavior tile (with a red cross when it is also blocked and its
## elevation when it is not `base_elevation`), any other blocked cell or cell off the base elevation
## shows its collision tile.
static func draw_data_overlay(canvas: CanvasItem, g: TMapGrid, base_elevation: int) -> void:
	var t: int = g.tile_size
	var behaviors: Texture2D = TDataTiles.atlas(t, TDataTiles.SOURCE_BEHAVIOR)
	var collision: Texture2D = TDataTiles.atlas(t, TDataTiles.SOURCE_COLLISION)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = maxi(t * 7 / 16, 6)
	var size: Vector2 = Vector2(t, t)
	for y: int in range(g.rect.position.y, g.rect.end.y):
		for x: int in range(g.rect.position.x, g.rect.end.x):
			var c: Vector2i = Vector2i(x, y)
			var r: Rect2 = Rect2(Vector2(c * t), size)
			var behavior: int = g.behavior_at(c)
			var blocked: bool = g.is_blocked(c)
			var e: int = g.elevation_at(c)
			if behavior != TBehavior.NORMAL and TBehavior.is_registered(behavior):
				canvas.draw_texture_rect_region(behaviors, r, Rect2(Vector2(TDataTiles.behavior_coords(behavior) * t), size))
				if blocked:
					canvas.draw_line(r.position, r.end, TDataTiles.BLOCKED_COLOR)
					canvas.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), TDataTiles.BLOCKED_COLOR)
				if e != base_elevation:
					var number: String = str(e)
					var at: Vector2 = r.end - Vector2(font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 1, 1)
					canvas.draw_string_outline(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, Color.BLACK)
					canvas.draw_string(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.YELLOW)
			elif blocked or e != base_elevation:
				canvas.draw_texture_rect_region(collision, r, Rect2(Vector2(TDataTiles.collision_coords(blocked, e) * t), size))
