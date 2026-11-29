extends TTest
## Stair warps (pokeemerald's MB_NON_ANIMATED_DOOR, the stairs inside houses): stepping onto one takes
## it; arriving at one puts the player on the stairs, hidden while the screen fades in, and then walks
## them one step off (down by default), as `Task_ExitNonAnimDoor` does.


func run() -> void:
	TMapTravel.change_scenes = false
	TMapTravel.cancel()
	var map: TesseraMap = _make_map()
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	var entered: Array[TesseraWarp] = []
	map.warp_entered.connect(func(w: TesseraWarp) -> void: entered.append(w))
	map.world.place_actor(player.actor, Vector2i(3, 2), TDir.UP)
	map.world.try_step(player.actor, TDir.UP, TMotion.WALK)
	for i: int in 24:
		map.tick()
	check(entered.size() == 1 and entered[0].name == &"Stairs", "stepping onto the stairs takes them")
	check_eq(TMapTravel.arrival.get("warp", &""), &"Upstairs", "to the warp they name")
	TMapTravel.active = null
	map.queue_free()
	await process_frame
	TMapTravel.arrival = {"warp": &"Stairs"}
	var travel: TMapTravel = TMapTravel.new()
	TMapTravel.active = travel
	root.add_child(travel)
	var upstairs: TesseraMap = _make_map()
	root.add_child(upstairs)
	await process_frame
	await process_frame
	var arrived: TesseraPlayer = upstairs.get_players()[0]
	check_eq(arrived.actor.cell, Vector2i(3, 1), "arriving at stairs puts the player on them")
	check_eq(arrived.actor.facing, TDir.DOWN, "facing down, the way off them")
	check(not arrived.visible, "hidden while the screen fades in")
	check(arrived.player_controller.is_locked(), "the controls wait for the step off")
	var waited: int = 0
	while is_instance_valid(travel) and waited < 120:
		upstairs.tick()
		await process_frame
		waited += 1
	for i: int in 30:
		upstairs.tick()
		await process_frame
	check(arrived.visible, "shown once the fade is over")
	check_eq(arrived.actor.cell, Vector2i(3, 2), "then walks one step off the stairs")
	check(not arrived.player_controller.is_locked(), "and is free again")
	upstairs.queue_free()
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
	for y: int in 5:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	var stairs: TesseraWarp = TesseraWarp.new()
	stairs.name = "Stairs"
	stairs.kind = TesseraWarp.Kind.STAIRS
	stairs.target_map = "res://upstairs.tscn"
	stairs.target_warp = &"Upstairs"
	stairs.position = Vector2(3 * 16 + 8, 1 * 16 + 8)
	map.add_child(stairs)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.position = Vector2(1 * 16 + 8, 3 * 16 + 16)
	map.add_child(player)
	return map
