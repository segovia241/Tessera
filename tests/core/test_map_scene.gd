extends TTest


func run() -> void:
	var packed: PackedScene = _make_scene()
	check(packed != null, "scene packs")
	var map: TesseraMap = packed.instantiate() as TesseraMap
	check(map != null, "scene instantiates as TesseraMap")
	root.add_child(map)
	await process_frame
	_check_grid(map)
	_check_actors(map)
	await _check_player(map)
	map.queue_free()
	await process_frame
	ProjectSettings.set_setting(TWorld.PLAYERS_PASS_THROUGH_SETTING, false)
	var off: TesseraMap = packed.instantiate() as TesseraMap
	root.add_child(off)
	await process_frame
	check(off.world != null and not off.world.players_pass_through, "a map built with the setting off keeps players solid")
	off.queue_free()
	await process_frame
	ProjectSettings.set_setting(TWorld.PLAYERS_PASS_THROUGH_SETTING, null)


func _make_tileset(tile_size: int) -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(tile_size, tile_size)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "elevation")
	ts.set_custom_data_layer_type(1, TYPE_INT)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(2, "behavior")
	ts.set_custom_data_layer_type(2, TYPE_STRING)
	var img: Image = Image.create(tile_size * 5, tile_size, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(tile_size, tile_size)
	ts.add_source(source, 0)
	var specs: Array = [[false, 3, ""], [true, 3, ""], [false, 4, ""], [false, 3, "tall_grass"]]
	for i: int in specs.size():
		var coords: Vector2i = Vector2i(i, 0)
		source.create_tile(coords)
		var data: TileData = source.get_tile_data(coords, 0)
		data.set_custom_data("blocked", specs[i][0])
		data.set_custom_data("elevation", specs[i][1])
		data.set_custom_data("behavior", specs[i][2])
	source.create_tile(Vector2i(4, 0))
	return ts


func _make_collision_tileset(tile_size: int) -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(tile_size, tile_size)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "elevation")
	ts.set_custom_data_layer_type(1, TYPE_INT)
	var img: Image = Image.create(tile_size * 2, tile_size, false, Image.FORMAT_RGBA8)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(tile_size, tile_size)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("blocked", false)
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("elevation", 0)
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("elevation", 3)
	return ts


func _make_scene() -> PackedScene:
	var map: TesseraMap = TesseraMap.new()
	map.name = "Map"
	map.auto_tick = false
	map.world_seed = 9
	var ts: TileSet = _make_tileset(16)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 6:
		for x: int in 8:
			var atlas: Vector2i = Vector2i(0, 0)
			if x == 0 or y == 0 or x == 7 or y == 5:
				atlas = Vector2i(1, 0)
			elif x == 6 and y == 1:
				atlas = Vector2i(2, 0)
			ground.set_cell(Vector2i(x, y), 0, atlas)
	var overlay: TileMapLayer = TileMapLayer.new()
	overlay.name = "Grass"
	overlay.tile_set = ts
	map.add_child(overlay)
	overlay.set_cell(Vector2i(3, 3), 0, Vector2i(3, 0))
	overlay.set_cell(Vector2i(6, 1), 0, Vector2i(4, 0))
	overlay.set_cell(Vector2i(1, 1), 0, Vector2i(4, 0))
	var overhead: TileMapLayer = TileMapLayer.new()
	overhead.name = "Overhead"
	overhead.z_index = 1
	overhead.tile_set = ts
	map.add_child(overhead)
	overhead.set_cell(Vector2i(2, 2), 0, Vector2i(1, 0))
	var collision: TileMapLayer = TileMapLayer.new()
	collision.name = "Collision"
	collision.tile_set = _make_collision_tileset(16)
	map.add_child(collision)
	collision.set_cell(Vector2i(0, 2), 0, Vector2i(0, 0))
	collision.set_cell(Vector2i(4, 4), 0, Vector2i(1, 0))
	var actors: Node2D = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var npc: TesseraActor = TesseraActor.new()
	npc.name = "Npc"
	npc.actor_id = 5
	npc.movement = TesseraActor.Movement.LOOK_AROUND
	npc.position = Vector2(5 * 16 + 8, 2 * 16 + 16)
	actors.add_child(npc)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = true
	player.position = Vector2(2 * 16 + 8, 4 * 16 + 16)
	player.facing = TDir.RIGHT
	actors.add_child(player)
	for node: Node in [ground, overlay, overhead, collision, actors, npc, player]:
		node.owner = map
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(map)
	map.free()
	return packed if err == OK else null


func _check_grid(map: TesseraMap) -> void:
	var g: TMapGrid = map.grid
	check(g != null and map.world != null, "grid and world built on ready")
	check_eq(g.rect, Rect2i(0, 0, 8, 6), "grid rect from used cells")
	check_eq(g.tile_size, 16, "tile size from TileSet")
	check(g.is_blocked(Vector2i(0, 0)), "wall tile blocked")
	check(not g.is_blocked(Vector2i(1, 1)), "floor passable")
	check_eq(g.elevation_at(Vector2i(6, 1)), 4, "elevation custom data")
	check_eq(g.elevation_at(Vector2i(1, 1)), 3, "unpainted elevation on upper layer keeps default")
	check(not g.is_blocked(Vector2i(1, 1)), "decoration tile passable")
	check_eq(g.behavior_at(Vector2i(3, 3)), TBehavior.TALL_GRASS, "behavior from upper layer string")
	check(not g.is_blocked(Vector2i(2, 2)), "overhead layer ignored")
	check(not g.is_blocked(Vector2i(0, 2)), "collision layer clears block")
	check_eq(g.elevation_at(Vector2i(0, 2)), 0, "collision layer sets elevation")
	check(g.is_blocked(Vector2i(4, 4)), "collision layer adds block")
	check(not (map.find_collision_layer() as TileMapLayer).visible, "collision layer hidden in game")


func _check_actors(map: TesseraMap) -> void:
	var npc: TesseraActor = map.get_node("Actors/Npc") as TesseraActor
	var player: TesseraPlayer = map.get_node("Actors/Player") as TesseraPlayer
	check(npc.actor != null and player.actor != null, "actor nodes registered")
	check_eq(map.world.actor_count(), 2, "two actors in world")
	check_eq(npc.actor.id, 5, "fixed id kept")
	check_eq(npc.actor.cell, Vector2i(5, 2), "npc cell from position")
	check_eq(player.actor.cell, Vector2i(2, 4), "player cell from position")
	check(npc.actor.controller is TNpcController, "npc controller")
	check(player.actor.controller is TPlayerController, "player controller")
	check(player.camera != null, "camera created")
	check_eq(player.camera.limit_right, 128, "camera limited to map")
	check_eq(map.node_for_actor(npc.actor), npc, "node lookup")
	check(player.actor.is_player, "the player node's actor is a player")
	check(not npc.actor.is_player, "an NPC node's actor is not a player")
	check_eq(map.world.players_pass_through, TWorld.project_players_pass_through(), "the map world reads the project setting")
	ProjectSettings.set_setting(TWorld.PLAYERS_PASS_THROUGH_SETTING, false)
	check(not TWorld.project_players_pass_through(), "the project setting turns pass-through off")
	ProjectSettings.set_setting(TWorld.PLAYERS_PASS_THROUGH_SETTING, null)
	check(TWorld.project_players_pass_through(), "a missing setting means on")


class FakeInput:
	extends TInputSource
	var dir: int = TDir.NONE

	func direction() -> int:
		return dir


func _check_player(map: TesseraMap) -> void:
	var player: TesseraPlayer = map.get_node("Actors/Player") as TesseraPlayer
	check(player.input_sources.size() == 1 and player.input_sources[0] is TActionInput, "player reads TGameInput by default")
	var fake: FakeInput = FakeInput.new()
	player.input_sources.clear()
	player.input_sources.append(fake)
	fake.dir = TDir.RIGHT
	var start: Vector2 = player.position
	map.tick()
	check_eq(player.actor.cell, Vector2i(3, 4), "player steps right")
	check_eq(player.position, start + Vector2(1, 0), "node moved one pixel")
	for i: int in 15:
		map.tick()
	check_eq(player.position, start + Vector2(16, 0), "node at next cell")
	fake.dir = TDir.UP
	for i: int in 16:
		map.tick()
	check_eq(player.actor.cell, Vector2i(3, 3), "walked onto grass")
	check(map.grid.is_tall_grass(player.actor.cell), "grass query")
	var hits: Array = []
	map.actor_interacted.connect(func(a: TesseraActor, t: TesseraActor, _c: Vector2i) -> void: hits.append([a, t]))
	fake.dir = TDir.NONE
	map.world.place_actor(player.actor, Vector2i(4, 2), TDir.RIGHT)
	map.world.interact(player.actor)
	check_eq(hits.size(), 1, "interaction signal")
	check(hits.size() == 1 and hits[0][1] == map.get_node("Actors/Npc"), "interaction target node")
	var npc: TesseraActor = map.get_node("Actors/Npc") as TesseraActor
	npc.queue_free()
	await process_frame
	check_eq(map.world.actor_count(), 1, "freed node leaves the world")
