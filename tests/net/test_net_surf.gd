extends TTest
## Surf over the network: two TesseraNetwork nodes in one process on the in-memory loopback, the
## host as Nate and the guest as Rosa (`TesseraNetwork.wear`). The host surfs before the guest joins
## (the snapshot carries it), then the guest surfs and lands (the steps carry it); each peer draws
## the other on the water with the other's own surf sheet.

const NATE: String = "res://templates/pokebw2/assets/bw2/characters/nate.png"
const ROSA: String = "res://templates/pokebw2/assets/bw2/characters/rosa.png"
const GAME: String = "net_surf_test"
const LAND_ELEVATION: int = 3
const WATER_ELEVATION: int = 1
const LIMIT: int = 600

var hub: TNetLoopback


func run() -> void:
	time_limit = 60.0
	TGameBoot.ensure()
	hub = TNetLoopback.new()
	physics_frame.connect(_advance)
	await _test_surf_sync()
	physics_frame.disconnect(_advance)


func _advance() -> void:
	hub.advance()


func _tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	for layer: Array in [["blocked", TYPE_BOOL], ["elevation", TYPE_INT], ["behavior", TYPE_STRING]]:
		var index: int = ts.get_custom_data_layers_count()
		ts.add_custom_data_layer()
		ts.set_custom_data_layer_name(index, layer[0])
		ts.set_custom_data_layer_type(index, layer[1])
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("elevation", LAND_ELEVATION)
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("behavior", "normal")
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("elevation", WATER_ELEVATION)
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("behavior", "water")
	return ts


func _make_map(player_cell: Vector2i) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = &"Bay"
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = _tileset()
	map.add_child(ground)
	for y: int in 7:
		for x: int in 10:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1 if x >= 5 else 0, 0))
	var actors: Node2D = Node2D.new()
	actors.name = &"Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.camera_follow = false
	player.facing = TDir.RIGHT
	player.position = Vector2(player_cell.x * 16 + 8, player_cell.y * 16 + 16)
	player.sheet = load(NATE) as Texture2D
	actors.add_child(player)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = &"Network"
	net.command_line = false
	net.use_upnp = false
	net.game_id = GAME
	map.add_child(net)
	return map


func _until(done: Callable) -> bool:
	for i: int in LIMIT:
		if done.call():
			return true
		await physics_frame
	return done.call()


func _test_surf_sync() -> void:
	var host_map: TesseraMap = _make_map(Vector2i(4, 3))
	var guest_map: TesseraMap = _make_map(Vector2i(4, 1))
	var holder: Node = Node.new()
	root.add_child(holder)
	for m: TesseraMap in [host_map, guest_map]:
		var side: Node = Node.new()
		holder.add_child(side)
		side.add_child(m)
	await process_frame
	var host_net: TesseraNetwork = host_map.get_node("Network") as TesseraNetwork
	var guest_net: TesseraNetwork = guest_map.get_node("Network") as TesseraNetwork
	var host_player: TesseraPlayer = host_map.get_players()[0]
	var guest_player: TesseraPlayer = guest_map.get_players()[0]
	check(host_net.wear(NATE), "the host wears Nate")
	check(guest_net.wear(ROSA), "the guest wears Rosa")
	check(not host_net.wear("res://tests/net/test_net_surf.gd"), "a script is not a sheet to wear")
	check(guest_player.sheet == load(ROSA), "the guest's own player is Rosa")
	check(guest_player.resolved_surf_sheet() != null and guest_player.resolved_surf_sheet().resource_path.ends_with("rosa_surf.png"), "Rosa's surf sheet is found beside her sheet")
	check(host_player.resolved_surf_sheet() != null and host_player.resolved_surf_sheet().resource_path.ends_with("nate_surf.png"), "Nate's surf sheet is found beside his sheet")
	check_eq(host_net.start_with_peer(hub.create_server(), true), OK, "the host opens the session")
	var host_surfed: bool = await TSurf.start(host_player)
	check(host_surfed and host_player.actor.swimming, "the host surfs before the guest joins")
	check_eq(guest_net.start_with_peer(hub.create_client(2), false), OK, "the guest joins")
	var joined: bool = await _until(func() -> bool:
		return guest_net.is_online() and not guest_net.sync.is_waiting_snapshot() \
			and host_net.remote_node(2) != null and guest_net.remote_node(TNetSession.AUTHORITY) != null)
	check(joined, "both peers see each other")
	if not joined:
		host_net.leave()
		guest_net.leave()
		holder.queue_free()
		return
	var host_seen: TesseraActor = guest_net.remote_node(TNetSession.AUTHORITY)
	var guest_seen: TesseraActor = host_net.remote_node(2)
	check(guest_seen.sheet == load(ROSA), "the host sees Rosa")
	check(host_seen.sheet == load(NATE), "the guest sees Nate")
	await _until(func() -> bool: return host_seen.is_surfing())
	check(host_seen.actor.swimming and host_seen.is_surfing() and host_seen.is_riding(), "the guest sees the host surfing from the snapshot")
	check_eq(host_seen.actor.cell, Vector2i(5, 3), "on the host's water cell")
	check(host_seen.resolved_surf_sheet() != null and host_seen.resolved_surf_sheet().resource_path.ends_with("nate_surf.png"), "the guest draws the host with Nate's surf sheet")
	check(host_seen.is_surf_mount_shown(), "the guest draws the host's mount")
	var guest_events: Array[bool] = []
	guest_seen.surfing_changed.connect(func(on: bool) -> void: guest_events.append(on))
	var guest_surfed: bool = await TSurf.start(guest_player)
	check(guest_surfed and guest_player.actor.swimming, "the guest surfs")
	var seen_surfing: bool = await _until(func() -> bool:
		return guest_seen.is_surfing() and not guest_seen.actor.is_moving() and guest_seen.actor.cell == Vector2i(5, 1))
	check(seen_surfing, "the host sees the guest hop onto the water")
	check(guest_seen.is_riding() and guest_seen.resolved_surf_sheet() != null \
		and guest_seen.resolved_surf_sheet().resource_path.ends_with("rosa_surf.png"), "the host draws the guest with Rosa's surf sheet")
	check(guest_seen.is_surf_mount_shown(), "the host draws the guest's mount")
	check_eq(host_net.sync.intents_rejected, 0, "the host accepted every surf step")
	check_eq(guest_map.world.check_step(guest_player.actor, TDir.LEFT, TMotion.HOP), TCollision.NONE, "the guest can land")
	guest_map.world.try_step(guest_player.actor, TDir.LEFT, TMotion.HOP)
	var landed: bool = await _until(func() -> bool:
		return not guest_seen.is_surfing() and not guest_seen.actor.is_moving() and guest_seen.actor.cell == Vector2i(4, 1))
	check(landed, "the host sees the guest land")
	check(not guest_seen.is_riding() and not guest_seen.is_surf_mount_shown(), "the guest's mount is gone on the host")
	check_eq(guest_events, [true, false] as Array[bool], "surfing_changed on the host's node of the guest")
	check(host_seen.is_surfing(), "the guest still sees the host surfing")
	host_net.leave()
	guest_net.leave()
	holder.queue_free()
	await process_frame
