extends TTest


func run() -> void:
	TMapTravel.change_scenes = false
	check(TMapTravel.take_arrival().is_empty(), "nobody is arriving before the first travel")
	var map: TesseraMap3D = _make_map()
	root.add_child(map)
	await process_frame
	var player: TesseraActor3D = map.get_players()[0]
	check_eq(player.actor.cell, Vector2i(1, 2), "without an arrival the player starts where it was placed")
	check_eq(map.get_warps().size(), 2, "the map finds its warps")
	check(map.warp_at(Vector2i(2, 0)) == map.find_warp(&"North") and map.warp_at(Vector2i(3, 0)) == map.find_warp(&"North"), "a wide warp covers its cells")
	check(map.warp_at(Vector2i(1, 0)) == null, "and no others")
	var entered: Array[TesseraWarp3D] = []
	map.warp_entered.connect(func(w: TesseraWarp3D) -> void: entered.append(w))
	map.world.place_actor(player.actor, Vector2i(0, 3), TDir.DOWN)
	map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK)
	for i: int in 20:
		map.tick()
	check(entered.is_empty() and not TMapTravel.is_traveling(), "a warp without a target map is only an arrival point")
	map.world.place_actor(player.actor, Vector2i(3, 1), TDir.UP)
	check_eq(map.world.try_step(player.actor, TDir.UP, TMotion.WALK), TCollision.NONE, "the player walks onto the warp")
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
	var second: TesseraMap3D = _make_map()
	root.add_child(second)
	await process_frame
	var arrived: TesseraActor3D = second.get_players()[0]
	check_eq(arrived.actor.cell, Vector2i(3, 1), "the player comes in one cell inside from the warp, by the same column")
	check_eq(arrived.actor.facing, TDir.DOWN, "facing into the map")
	check(TMapTravel.take_arrival().is_empty(), "the arrival is used up")
	TMapTravel.arrival = {"warp": &"Nowhere"}
	var third: TesseraMap3D = _make_map()
	root.add_child(third)
	await process_frame
	check_eq(third.get_players()[0].actor.cell, Vector2i(1, 2), "an unknown warp leaves the player where it was placed")
	var loose: TesseraWarp3D = TesseraWarp3D.new()
	loose.name = "Same"
	check_eq(loose.destination_warp(), &"Same", "a warp without a target name goes to the warp of its own name")
	loose.size = Vector2i(0, -3)
	check_eq(loose.size, Vector2i.ONE, "a warp covers at least its own cell")
	loose.free()
	TMapTravel.origin = {"map": "res://addons/tessera_runtime/nodes/tessera_map_3d.gd", "warp": &"North"}
	var back: TWarp = TWarp.new(null, Vector2i(0, 0), Vector2i(2, 1), "res://fallback.tscn", &"In", TDir.DOWN, true)
	check(back.leads_out(), "a back warp leads out even without a target map")
	var warps: TMapWarps = TMapWarps.new()
	warps.add(back)
	TMapTravel.change_scenes = false
	var trip: TMapTravel = warps.travel(third, back, Vector2i(1, 0))
	check(trip != null and trip.map_path == "res://addons/tessera_runtime/nodes/tessera_map_3d.gd", "a back warp goes to the map the player came from")
	check_eq(TMapTravel.arrival.get("warp", &""), &"North", "at the warp the player left it by")
	await trip.tree_exited
	TMapTravel.origin = {}
	trip = warps.travel(third, back, Vector2i.ZERO)
	check(trip != null and trip.map_path == "res://fallback.tscn", "without an origin it uses its own target")
	await trip.tree_exited
	second.queue_free()
	third.queue_free()
	TMapTravel.change_scenes = true


func _make_map() -> TesseraMap3D:
	var lib: MeshLibrary = MeshLibrary.new()
	lib.create_item(0)
	lib.set_item_name(0, "grass")
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	var st: SurfaceTool = SurfaceTool.new()
	st.append_from(box, 0, Transform3D(Basis(), Vector3(0.0, 0.5, 0.0)))
	lib.set_item_mesh(0, st.commit())
	var map: TesseraMap3D = TesseraMap3D.new()
	map.resolution = TesseraMap3D.Resolution.GAME
	var gm: GridMap = GridMap.new()
	gm.name = "Terrain"
	gm.mesh_library = lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	map.add_child(gm)
	for z: int in 4:
		for x: int in 5:
			gm.set_cell_item(Vector3i(x, 0, z), 0)
	var north: TesseraWarp3D = TesseraWarp3D.new()
	north.name = "North"
	north.target_map = "res://other.tscn"
	north.target_warp = &"South"
	north.size = Vector2i(2, 1)
	north.arrival_facing = TDir.DOWN
	north.position = Vector3(2.5, 1.0, 0.5)
	map.add_child(north)
	var spot: TesseraWarp3D = TesseraWarp3D.new()
	spot.name = "Spot"
	spot.position = Vector3(1.5, 1.0, 3.5)
	map.add_child(spot)
	var player: TesseraActor3D = TesseraActor3D.new()
	player.is_player = true
	player.position = Vector3(1.5, 1.0, 2.5)
	map.add_child(player)
	return map
