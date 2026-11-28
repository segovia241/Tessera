extends TTest
## Arrow warps (pokeemerald's MB_SOUTH_ARROW_WARP, the mats of a house's exit): stepping onto one does
## nothing; pressing its direction standing on it takes it; arriving at one puts the player on it,
## keeping the way they faced.


func run() -> void:
	TMapTravel.change_scenes = false
	TMapTravel.cancel()
	var map: TesseraMap = _make_map()
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	var entered: Array[TesseraWarp] = []
	map.warp_entered.connect(func(w: TesseraWarp) -> void: entered.append(w))
	map.world.place_actor(player.actor, Vector2i(3, 2), TDir.DOWN)
	map.world.try_step(player.actor, TDir.DOWN, TMotion.WALK)
	for i: int in 24:
		map.tick()
	check(player.actor.cell == Vector2i(3, 3) and entered.is_empty(), "stepping onto the mat does not take it")
	Input.action_press(TPad.action(TPad.DPAD_LEFT))
	for i: int in 12:
		map.tick()
	Input.action_release(TPad.action(TPad.DPAD_LEFT))
	check(entered.is_empty(), "pressing another way does not take it")
	map.world.place_actor(player.actor, Vector2i(3, 3), TDir.UP)
	Input.action_press(TPad.action(TPad.DPAD_DOWN))
	for i: int in 12:
		map.tick()
	Input.action_release(TPad.action(TPad.DPAD_DOWN))
	check(entered.size() == 1 and entered[0].name == &"Mat", "pressing down standing on it takes it, even turning")
	check_eq(TMapTravel.arrival.get("warp", &""), &"Out", "to the warp it names")
	check_eq(TMapTravel.arrival.get("facing", -1), TDir.DOWN, "carrying the way the player faced")
	TMapTravel.active = null
	map.queue_free()
	await process_frame
	TMapTravel.arrival = {"warp": &"Mat", "facing": TDir.UP}
	var inside: TesseraMap = _make_map()
	root.add_child(inside)
	await process_frame
	var arrived: TesseraPlayer = inside.get_players()[0]
	check_eq(arrived.actor.cell, Vector2i(3, 3), "arriving at an arrow warp puts the player on it")
	check_eq(arrived.actor.facing, TDir.UP, "facing the way they came in")
	inside.queue_free()
	TMapTravel.cancel()
	TMapTravel.change_scenes = true
	await process_frame


func _make_map() -> TesseraMap:
	var ts: TileSet = TileSet.new()
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	atlas.create_tile(Vector2i(0, 0))
	var map: TesseraMap = TesseraMap.new()
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 4:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	var mat: TesseraWarp = TesseraWarp.new()
	mat.name = "Mat"
	mat.kind = TesseraWarp.Kind.ARROW
	mat.arrow_direction = TDir.DOWN
	mat.target_map = "res://house.tscn"
	mat.target_warp = &"Out"
	mat.position = Vector2(3 * 16 + 8, 3 * 16 + 8)
	map.add_child(mat)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.position = Vector2(1 * 16 + 8, 1 * 16 + 16)
	map.add_child(player)
	return map
