extends TTest


func run() -> void:
	TMapTravel.change_scenes = false
	check(TMapTravel.take_arrival().is_empty(), "nobody is arriving before the first travel")
	var map: TesseraMap = _make_map()
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	check_eq(player.actor.cell, Vector2i(1, 2), "without an arrival the player starts where it was placed")
	check_eq(map.warps.all().size(), 3, "the map finds its warps")
	check(map.warp_at(Vector2i(2, 0)) == map.find_warp(&"North") and map.warp_at(Vector2i(3, 0)) == map.find_warp(&"North"), "a wide warp covers its cells")
	check(map.warp_at(Vector2i(1, 0)) == null, "and no others")
	var entered: Array[TesseraWarp] = []
	map.warp_entered.connect(func(w: TesseraWarp) -> void: entered.append(w))
	map.world.place_actor(player.actor, Vector2i(0, 3), TDir.DOWN)
	map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK)
	for i: int in 20:
		map.tick()
	check(entered.is_empty() and not TMapTravel.is_traveling(), "a warp without a target map is only an arrival point")
	map.world.place_actor(player.actor, Vector2i(4, 2), TDir.UP)
	Input.action_press(TPad.action(TPad.DPAD_UP))
	for i: int in 20:
		map.tick()
	Input.action_release(TPad.action(TPad.DPAD_UP))
	check_eq(player.actor.cell, Vector2i(4, 2), "a door blocks like a wall")
	check_eq(entered.size(), 1, "and walking into it takes the door")
	check(entered.size() == 1 and entered[0].name == &"Door", "that door")
	check_eq(TMapTravel.arrival.get("warp", &""), &"Inside", "into the warp it names")
	await TMapTravel.active.tree_exited
	entered.clear()
	player.player_controller.unlock(map)
	map.world.place_actor(player.actor, Vector2i(3, 1), TDir.UP)
	check_eq(map.world.try_step(player.actor, TDir.UP, TMotion.WALK), TCollision.NONE, "the player walks onto a step warp")
	for i: int in 20:
		map.tick()
	check_eq(entered.size(), 1, "stepping on a warp is announced once")
	check(TMapTravel.is_traveling(), "and the game starts to travel")
	check(player.player_controller.is_locked(), "with the player locked meanwhile")
	check_eq(TMapTravel.arrival.get("warp", &""), &"South", "the arrival names the warp of the other map")
	check_eq(TMapTravel.arrival.get("offset", Vector2i.ZERO), Vector2i(1, 0), "and the cell of the warp that was stepped on")
	var travel: TMapTravel = TMapTravel.active
	check_eq(travel.map_path, "res://other.tscn", "the travel knows the map it goes to")
	await travel.tree_exited
	check(not TMapTravel.is_traveling(), "the travel ends after fading back in")
	map.queue_free()
	await process_frame
	TMapTravel.arrival = {"warp": &"North", "offset": Vector2i(1, 0)}
	var second: TesseraMap = _make_map()
	root.add_child(second)
	await process_frame
	var arrived: TesseraPlayer = second.get_players()[0]
	check_eq(arrived.actor.cell, Vector2i(3, 1), "the player comes in one cell inside from the warp, by the same column")
	check_eq(arrived.actor.facing, TDir.DOWN, "facing into the map")
	check(TMapTravel.take_arrival().is_empty(), "the arrival is used up")
	TMapTravel.arrival = {"warp": &"Nowhere"}
	var third: TesseraMap = _make_map()
	root.add_child(third)
	await process_frame
	check_eq(third.get_players()[0].actor.cell, Vector2i(1, 2), "an unknown warp leaves the player where it was placed")
	var loose: TesseraWarp = TesseraWarp.new()
	loose.name = "Same"
	check_eq(loose.to_warp(third).target_warp, &"Same", "a warp without a target name goes to the warp of its own name")
	loose.size = Vector2i(0, -3)
	check_eq(loose.size, Vector2i.ONE, "a warp covers at least its own cell")
	loose.free()
	TMapTravel.origin = {"map": "res://addons/tessera_runtime/nodes/tessera_map.gd", "warp": &"North"}
	var back: TWarp = TWarp.new(null, Vector2i(0, 0), Vector2i(2, 1), "res://fallback.tscn", &"In", TDir.DOWN, true)
	check(back.leads_out(), "a back warp leads out even without a target map")
	var warps: TMapWarps = TMapWarps.new()
	warps.add(back)
	var trip: TMapTravel = warps.travel(third, back, Vector2i(1, 0))
	check(trip != null and trip.map_path == "res://addons/tessera_runtime/nodes/tessera_map.gd", "a back warp goes to the map the player came from")
	check_eq(TMapTravel.arrival.get("warp", &""), &"North", "at the warp the player left it by")
	await trip.tree_exited
	TMapTravel.origin = {}
	trip = warps.travel(third, back, Vector2i.ZERO)
	check(trip != null and trip.map_path == "res://fallback.tscn", "without an origin it uses its own target")
	await trip.tree_exited
	second.queue_free()
	third.queue_free()
	TMapTravel.change_scenes = true


func _make_map() -> TesseraMap:
	var ts: TileSet = TileSet.new()
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	atlas.create_tile(Vector2i(0, 0))
	atlas.create_tile(Vector2i(1, 0))
	atlas.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	var map: TesseraMap = TesseraMap.new()
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 4:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	ground.set_cell(Vector2i(4, 1), 0, Vector2i(1, 0))
	_warp(map, "North", Vector2i(2, 0), Vector2i(2, 1), "res://other.tscn", &"South", TesseraWarp.Kind.STEP)
	_warp(map, "Spot", Vector2i(1, 3), Vector2i.ONE, "", &"", TesseraWarp.Kind.STEP)
	_warp(map, "Door", Vector2i(4, 1), Vector2i.ONE, "res://house.tscn", &"Inside", TesseraWarp.Kind.DOOR)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.position = Vector2(1 * 16 + 8, 2 * 16 + 16)
	map.add_child(player)
	return map


func _warp(map: TesseraMap, warp_name: String, cell: Vector2i, size: Vector2i, target: String, target_warp: StringName, kind: TesseraWarp.Kind) -> void:
	var w: TesseraWarp = TesseraWarp.new()
	w.name = warp_name
	w.target_map = target
	w.target_warp = target_warp
	w.size = size
	w.kind = kind
	w.arrival_facing = TDir.DOWN
	w.position = Vector2(cell.x * 16 + 8, cell.y * 16 + 8)
	map.add_child(w)
