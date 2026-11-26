extends TTest
## Two players on one map over ENet on this machine, each with its own followers: every peer sees the
## other player's followers walk behind its remote actor, hide while that player swims and come out
## again when it lands, and change when that player's line changes.

const ROWS: PackedStringArray = [
	"##############",
	"#............#",
	"#.......~~~..#",
	"#.......~~~..#",
	"#............#",
	"##############",
]
const GAME: String = "net_followers_test"
const SOURCE: StringName = &"test.net_followers"
const META: StringName = &"test_follower_looks"
const STRIPS: String = "res://addons/tessera_pokebw2/art/pokemon/overworld/"
const PORT_MIN: int = 28000
const PORT_MAX: int = 29999
const TIMEOUT_MS: int = 8000

var host_map: TesseraMap = null
var guest_map: TesseraMap = null
var host_net: TesseraNetwork = null
var guest_net: TesseraNetwork = null
var holder: Node = null


static func looks_source(map: TesseraMap) -> Array:
	var out: Array = []
	if not map.has_meta(META):
		return out
	for path: String in map.get_meta(META) as PackedStringArray:
		var spec: TFollowers.Spec = TFollowers.Spec.new()
		spec.key = path
		spec.sheet_path = path
		spec.flags = TFollowers.FLAG_STRIP | TFollowers.FLAG_IDLE
		out.append(spec)
	return out


func run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	TFollowers.register_source(SOURCE, looks_source)
	host_map = _make_map("Town", Vector2i(2, 1), PackedStringArray([STRIPS + "pikachu/normal.png"]))
	guest_map = _make_map("Town", Vector2i(2, 4), PackedStringArray([STRIPS + "eevee/shiny.png", STRIPS + "lucario/normal.png"]))
	holder = Node.new()
	root.add_child(holder)
	for m: TesseraMap in [host_map, guest_map]:
		var side: Node = Node.new()
		holder.add_child(side)
		side.add_child(m)
	await process_frame
	host_net = host_map.get_node("Network") as TesseraNetwork
	guest_net = guest_map.get_node("Network") as TesseraNetwork
	check(TFollowers.of(host_map) != null and TFollowers.of(host_map).extras.size() == 1, "the host has one follower")
	check(TFollowers.of(guest_map) != null and TFollowers.of(guest_map).extras.size() == 2, "the guest has two")
	if not await _connect():
		_teardown()
		return
	await _test_lines()
	await _test_walk()
	await _test_swim()
	await _test_change()
	await _test_surfing_flag()
	_teardown()


func _connect() -> bool:
	var port: int = 0
	for attempt: int in 10:
		host_net.port = randi_range(PORT_MIN, PORT_MAX)
		if host_net.host_enet() == OK:
			port = host_net.port
			break
	check(port > 0, "the host opens a session")
	if port == 0:
		return false
	guest_net.port = port
	check_eq(guest_net.join_enet("127.0.0.1"), OK, "the guest starts joining")
	var joined: bool = await _wait_until(func() -> bool:
		return guest_net.is_online() and not guest_net.sync.is_waiting_snapshot() \
			and host_net.remote_node(_guest_id()) != null and guest_net.remote_node(TNetSession.AUTHORITY) != null)
	check(joined, "the guest joins and both see each other")
	return joined


func _test_lines() -> void:
	var guest_id: int = _guest_id()
	var ready: bool = await _wait_until(func() -> bool:
		return _remote_count(host_net, guest_id) == 2 and _remote_count(guest_net, TNetSession.AUTHORITY) == 1)
	check(ready, "each peer shows the other's followers")
	var on_host: TFollowers = host_net.remote_followers(guest_id)
	var on_guest: TFollowers = guest_net.remote_followers(TNetSession.AUTHORITY)
	if on_host == null or on_guest == null:
		return
	check(on_host.extras[0].sheet == TFollowers.load_sheet(STRIPS + "eevee/shiny.png", TFollowers.FLAG_STRIP), "the host sees the guest's shiny Eevee first")
	check(on_host.extras[1].sheet == TFollowers.load_sheet(STRIPS + "lucario/normal.png", TFollowers.FLAG_STRIP), "then its Lucario")
	check(on_guest.extras[0].sheet == TFollowers.load_sheet(STRIPS + "pikachu/normal.png", TFollowers.FLAG_STRIP), "the guest sees the host's Pikachu")
	check(on_host.extras[0].idle_animation, "remote followers step in place too")
	check(on_host.head == host_net.remote_node(guest_id), "the line walks behind the guest's remote actor")
	check(on_host.extras.all(func(n: TesseraActor) -> bool: return n.actor.follower), "remote followers never block anyone")
	check(TFollowers.of(host_map).extras.size() == 1, "and the host's own line is apart from it")


func _test_walk() -> void:
	var guest_id: int = _guest_id()
	var player: TesseraPlayer = guest_map.get_players()[0]
	var start: Vector2i = player.actor.cell
	for i: int in 2:
		await _wait_until(func() -> bool: return not player.actor.is_moving())
		check_eq(guest_map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "the guest walks right")
	var remote: TActor = host_net.sync.remote_actor(guest_id)
	var line: TFollowers = host_net.remote_followers(guest_id)
	var arrived: bool = await _wait_until(func() -> bool:
		return remote.cell == start + Vector2i(2, 0) and not remote.is_moving() \
			and line.extras[0].actor.cell == start + Vector2i(1, 0) and not line.extras[0].actor.is_moving())
	check(arrived, "on the host the guest's first follower takes the cell the guest left (at %s, guest %s)" % [str(line.extras[0].actor.cell), str(remote.cell)])
	check_eq(line.extras[1].actor.cell, start, "and the second the first's")
	var own: TFollowers = TFollowers.of(guest_map)
	check_eq(own.extras[0].actor.cell, start + Vector2i(1, 0), "the guest sees its own line the same way")


func _test_swim() -> void:
	var guest_id: int = _guest_id()
	var player: TesseraPlayer = guest_map.get_players()[0]
	for dir: int in [TDir.UP, TDir.RIGHT, TDir.RIGHT, TDir.RIGHT]:
		await _wait_until(func() -> bool: return not player.actor.is_moving())
		guest_map.world.try_step(player.actor, dir, TMotion.WALK)
	await _wait_until(func() -> bool: return host_net.sync.remote_actor(guest_id).cell == Vector2i(7, 3) and not player.actor.is_moving())
	check_eq(player.actor.cell, Vector2i(7, 3), "the guest walks to the shore")
	await _settle(20)
	check_eq(guest_map.world.try_step(player.actor, TDir.RIGHT, TMotion.HOP), TCollision.NONE, "the guest jumps into the water")
	var line: TFollowers = host_net.remote_followers(guest_id)
	var hidden: bool = await _wait_until(func() -> bool:
		return host_net.sync.remote_actor(guest_id).swimming and line.extras.all(func(n: TesseraActor) -> bool: return not n.visible))
	check(hidden, "on the host the guest's followers hide while it swims")
	check(TFollowers.of(guest_map).extras.all(func(n: TesseraActor) -> bool: return not n.visible), "and on the guest too")
	await _settle(40)
	check_eq(guest_map.world.try_step(player.actor, TDir.LEFT, TMotion.HOP), TCollision.NONE, "the guest jumps out on the shore")
	var shown: bool = await _wait_until(func() -> bool:
		return not host_net.sync.remote_actor(guest_id).swimming and line.extras.all(func(n: TesseraActor) -> bool: return n.visible))
	check(shown, "its followers come out again on the host")
	check(line.extras.all(func(n: TesseraActor) -> bool: return not host_map.grid.is_water(n.actor.cell)), "beside it, on land")


func _test_change() -> void:
	var guest_id: int = _guest_id()
	guest_map.set_meta(META, PackedStringArray([STRIPS + "gengar/normal.png"]))
	TFollowers.of(guest_map).refresh()
	var changed: bool = await _wait_until(func() -> bool: return _remote_count(host_net, guest_id) == 1)
	check(changed, "when the guest's line changes the host's view of it changes")
	var line: TFollowers = host_net.remote_followers(guest_id)
	check(line != null and line.extras[0].sheet == TFollowers.load_sheet(STRIPS + "gengar/normal.png", TFollowers.FLAG_STRIP), "to the new follower")


func _test_surfing_flag() -> void:
	var node: TesseraActor = host_net.remote_node(_guest_id())
	var line: TFollowers = host_net.remote_followers(_guest_id())
	node.set_surfing(true)
	await _settle(2)
	check(line.extras.all(func(n: TesseraActor) -> bool: return not n.visible), "a remote player whose actor surfs hides its followers")
	node.set_surfing(false)
	await _settle(2)
	check(line.extras.all(func(n: TesseraActor) -> bool: return n.visible), "and shows them when it stops")


func _teardown() -> void:
	TFollowers.unregister_source(SOURCE)
	if host_net != null:
		host_net.leave()
	if guest_net != null:
		guest_net.leave()
	if holder != null:
		holder.queue_free()


func _guest_id() -> int:
	return guest_net.session.local_peer_id()


func _remote_count(net: TesseraNetwork, peer: int) -> int:
	var line: TFollowers = net.remote_followers(peer)
	return line.extras.size() if line != null else -1


func _settle(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _wait_until(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await physics_frame
		if done.call():
			return true
	return false


func _make_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(1, "behavior")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(48, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	source.create_tile(Vector2i(2, 0))
	source.get_tile_data(Vector2i(2, 0), 0).set_custom_data("behavior", "water")
	return ts


func _make_map(map_name: String, player_cell: Vector2i, looks: PackedStringArray) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = map_name
	map.set_meta(META, looks)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = _make_tileset()
	map.add_child(ground)
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			var c: String = ROWS[y][x]
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1 if c == "#" else (2 if c == "~" else 0), 0))
	var actors: Node2D = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = false
	player.menu_on_action = false
	player.facing = TDir.RIGHT
	player.position = Vector2(player_cell.x * 16 + 8, player_cell.y * 16 + 16)
	actors.add_child(player)
	var entry: Marker2D = Marker2D.new()
	entry.position = Vector2(player_cell.x * 16 + 8, player_cell.y * 16 + 16)
	entry.add_to_group(TesseraNetwork.ENTRY_GROUP)
	actors.add_child(entry)
	var net: TesseraNetwork = TesseraNetwork.new()
	net.name = "Network"
	net.command_line = false
	net.use_upnp = false
	net.game_id = GAME
	map.add_child(net)
	return map
