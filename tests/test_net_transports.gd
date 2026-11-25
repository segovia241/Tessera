extends TTest

const ROWS: PackedStringArray = [
	"##########",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"##########",
]
const GAME := "net_transport_test"
const TIMEOUT_MS := 5000
const PORT_MIN := 41000
const PORT_MAX := 60000


class EnetEnd:
	extends RefCounted
	var transport: TNetEnetTransport
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController


func run() -> void:
	_test_invite_round_trip()
	_test_invite_rejections()
	_test_signaling_wrong_type()
	_test_webrtc_unavailable()
	_test_enet_session()
	await _test_network_node()


func _offer() -> Dictionary:
	return {
		"type": "offer",
		"peer_id": 123456789,
		"game": GAME,
		"sdp": "v=0\r\no=- 4611731400430051336 2 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\na=group:BUNDLE 0\r\n".repeat(6),
		"candidates": [
			["0", 0, "candidate:1 1 udp 2122260223 192.168.1.20 54321 typ host"],
			["0", 0, "candidate:2 1 udp 1686052607 203.0.113.7 54321 typ srflx raddr 192.168.1.20 rport 54321"],
		],
	}


func _test_invite_round_trip() -> void:
	var offer: Dictionary = _offer()
	var code: String = TNetInviteCode.encode(offer)
	check(code.begins_with(TNetInviteCode.PREFIX), "code starts with the prefix")
	for i: int in range(TNetInviteCode.PREFIX.length(), code.length()):
		if not TNetInviteCode.ALPHABET.contains(code[i]):
			check(false, "code uses only base64url characters")
			break
	check(code.length() < String(offer["sdp"]).length(), "a repetitive offer compresses below its SDP size")
	check_eq(TNetInviteCode.decode(code), offer, "offer survives a round trip")
	var answer: Dictionary = offer.duplicate(true)
	answer["type"] = "answer"
	answer["peer_id"] = 2
	answer["candidates"] = []
	check_eq(TNetInviteCode.decode(TNetInviteCode.encode(answer)), answer, "answer without candidates survives")
	var pasted: String = "Join my game: " + code.substr(0, 20) + "\n " + code.substr(20) + "  "
	check_eq(TNetInviteCode.decode(pasted), offer, "surrounding text, spaces and line breaks are ignored")


func _envelope(raw: PackedByteArray) -> String:
	var compressed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var packed := PackedByteArray()
	packed.resize(8)
	packed.encode_u32(0, raw.size())
	packed.encode_u32(4, TNetInviteCode.checksum(compressed))
	packed.append_array(compressed)
	return TNetInviteCode.PREFIX + TNetCodec.to_base64url(packed)


func _test_invite_rejections() -> void:
	var code: String = TNetInviteCode.encode(_offer())
	var garbage: PackedStringArray = [
		"",
		"hello",
		"T1.",
		"T1.AAAA",
		"T1.!!!!!!!!!!!!",
		"T2." + code.substr(3),
		code.substr(0, code.length() / 2),
		TNetInviteCode.PREFIX + TNetCodec.to_base64url("not an invite code at all".to_utf8_buffer()),
	]
	var flipped: String = code.substr(0, 20) + ("B" if code[20] == "A" else "A") + code.substr(21)
	garbage.append(flipped)
	for g: String in garbage:
		check(TNetInviteCode.decode(g).is_empty(), "rejects %s" % g.left(24))
	var bad_kind := StreamPeerBuffer.new()
	bad_kind.put_u8(7)
	bad_kind.put_u32(1)
	TNetCodec.put_str8(bad_kind, GAME)
	TNetCodec.put_str16(bad_kind, "v=0")
	bad_kind.put_u8(0)
	check(TNetInviteCode.decode(_envelope(bad_kind.data_array)).is_empty(), "rejects an unknown kind")
	var no_sdp := StreamPeerBuffer.new()
	no_sdp.put_u8(TNetInviteCode.KIND_OFFER)
	no_sdp.put_u32(1)
	TNetCodec.put_str8(no_sdp, GAME)
	no_sdp.put_u16(0)
	no_sdp.put_u8(0)
	check(TNetInviteCode.decode(_envelope(no_sdp.data_array)).is_empty(), "rejects a code without SDP")
	var cut := StreamPeerBuffer.new()
	cut.put_u8(TNetInviteCode.KIND_OFFER)
	cut.put_u32(1)
	TNetCodec.put_str8(cut, GAME)
	TNetCodec.put_str16(cut, "v=0")
	cut.put_u8(3)
	TNetCodec.put_str8(cut, "0")
	check(TNetInviteCode.decode(_envelope(cut.data_array)).is_empty(), "rejects truncated candidates")
	check(TNetInviteCode.decode(_envelope(PackedByteArray([TNetInviteCode.KIND_OFFER]))).is_empty(), "rejects a one-byte payload")
	var sig := TNetInviteSignaling.new()
	var got: Array[Dictionary] = []
	var statuses: Array[String] = []
	sig.received.connect(func(b: Dictionary) -> void: got.append(b))
	sig.status_changed.connect(func(t: String) -> void: statuses.append(t))
	check_eq(sig.submit("garbage"), ERR_INVALID_DATA, "signaling refuses garbage")
	check_eq(got.size(), 0, "garbage is never delivered")
	check_eq(statuses.size(), 1, "garbage reports a status")
	check_eq(sig.submit(code), OK, "signaling accepts a valid code")
	check(got.size() == 1 and got[0] == _offer(), "valid code delivered as a blob")
	var sent: Array[String] = []
	sig.code_ready.connect(func(_id: int, c: String) -> void: sent.append(c))
	sig.send(5, _offer())
	check(sent.size() == 1 and TNetInviteCode.decode(sent[0]) == _offer(), "send produces a decodable code")


func _test_signaling_wrong_type() -> void:
	var offer_code: String = TNetInviteCode.encode(_offer())
	var answer: Dictionary = _offer()
	answer["type"] = "answer"
	var answer_code: String = TNetInviteCode.encode(answer)
	var host := TNetWebRtcTransport.new()
	host.game_id = GAME
	host.is_host = true
	(host.signaling as TNetInviteSignaling).submit(offer_code)
	check(host.status.contains("answer code"), "host refuses an invite code where an answer is expected")
	(host.signaling as TNetInviteSignaling).submit(answer_code)
	check(host.status.contains("open invite"), "host refuses an answer for an invite it never made")
	check(host.peer == null, "host stays without a peer")
	var joiner := TNetWebRtcTransport.new()
	joiner.game_id = GAME
	(joiner.signaling as TNetInviteSignaling).submit(answer_code)
	check(joiner.status.contains("invite code"), "joiner refuses an answer code")
	var other: Dictionary = _offer()
	other["game"] = "another_game"
	(joiner.signaling as TNetInviteSignaling).submit(TNetInviteCode.encode(other))
	check(joiner.status.contains("another game"), "joiner refuses a code of another game")
	check(joiner.peer == null, "joiner stays without a peer")


func _test_webrtc_unavailable() -> void:
	if TNetWebRtcTransport.is_supported():
		print("test_net_transports: webrtc-native is installed, skipping the unavailable checks")
		return
	var t := TNetWebRtcTransport.new()
	var created: Array[MultiplayerPeer] = []
	t.peer_created.connect(func(p: MultiplayerPeer) -> void: created.append(p))
	check(not t.is_available(), "WebRTC reports unavailable without the extension")
	check(t.unavailable_reason().contains("webrtc-native"), "the reason names the extension")
	check_eq(t.host(), ERR_UNAVAILABLE, "host refuses")
	check_eq(t.join(), ERR_UNAVAILABLE, "join refuses")
	check_eq(t.invite(), 0, "no invite without a session")
	check_eq(t.status, t.unavailable_reason(), "status explains why")
	(t.signaling as TNetInviteSignaling).submit(TNetInviteCode.encode(_offer()))
	check(t.peer == null and created.is_empty(), "a pasted invite does not touch WebRTC")
	t.poll()
	t.close()
	var node := TesseraNetwork.new()
	check(not node.webrtc_available(), "the network node reports WebRTC unavailable")
	check_eq(node.host_webrtc(), ERR_UNAVAILABLE, "the network node refuses to host with WebRTC")
	check(node.transport == null and not node.session.is_active(), "the network node stays idle")
	node.free()


func _make_side() -> EnetEnd:
	var s := EnetEnd.new()
	s.transport = TNetEnetTransport.new()
	s.transport.use_upnp = false
	s.session = TNetSession.new()
	s.session.game_id = GAME
	s.session.connect_timeout_ticks = 100000
	s.session.peer_timeout_ticks = 100000
	s.sync = TNetWorldSync.new(s.session)
	s.world = TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	s.controller = TPlayerController.new()
	s.actor = TActor.new(Vector2i(1, 1), TDir.DOWN)
	s.actor.controller = s.controller
	s.world.add_actor(s.actor)
	return s


func _random_port() -> int:
	return randi_range(PORT_MIN, PORT_MAX)


func _poll(sides: Array[EnetEnd]) -> void:
	for s: EnetEnd in sides:
		s.transport.poll()
		if s.session.is_active():
			s.session.poll()
		s.sync.pre_tick()
		s.world.tick()
	OS.delay_msec(1)


func _poll_until(sides: Array[EnetEnd], done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		_poll(sides)
		if done.call():
			return true
	return false


func _test_enet_session() -> void:
	var host: EnetEnd = _make_side()
	var port: int = 0
	for attempt: int in 10:
		var p: int = _random_port()
		if host.transport.host(p, 4, "127.0.0.1") == OK:
			port = p
			break
	check(port > 0, "ENet host opens a localhost port")
	if port == 0:
		return
	check(not host.transport.upnp_busy, "UPnP is not attempted when disabled")
	check_eq(host.session.host(host.transport.peer), OK, "session hosts on the ENet peer")
	host.sync.set_local(host.world, "a", host.actor)
	var client: EnetEnd = _make_side()
	client.actor.cell = Vector2i(4, 2)
	client.world.place_actor(client.actor, Vector2i(4, 2))
	client.session.started.connect(func() -> void: client.sync.set_local(client.world, "a", client.actor))
	check_eq(client.transport.join("127.0.0.1:%d" % port), OK, "ENet client starts connecting")
	check_eq(client.transport.port, port, "the port is parsed from the address")
	check_eq(client.session.join(client.transport.peer), OK, "session joins on the ENet peer")
	var sides: Array[EnetEnd] = [host, client]
	var joined: bool = _poll_until(sides, func() -> bool:
		return client.session.is_online() and not client.sync.is_waiting_snapshot() \
			and host.sync.remote_actor(client.session.local_peer_id()) != null)
	check(joined, "client completes the handshake and gets its snapshot")
	if not joined:
		_close(sides)
		return
	var id: int = client.session.local_peer_id()
	check_eq(host.session.players().size(), 2, "host lists both players")
	check_eq(host.session.player_name_of(id), "Player", "host knows the client's name")
	check(client.sync.remote_actor(TNetSession.AUTHORITY) != null, "client sees the host's actor")
	check_eq(host.sync.remote_actor(id).cell, Vector2i(4, 2), "host spawned the client where it stands")
	client.world.face(client.actor, TDir.RIGHT)
	client.controller.set_input(TDir.RIGHT, false)
	_poll([client])
	client.controller.set_input(TDir.NONE, false)
	check(client.actor.is_moving(), "client starts its step at once")
	var stepped: bool = _poll_until(sides, func() -> bool:
		var a: TActor = host.sync.remote_actor(id)
		return host.sync.intents_accepted == 1 and a != null and a.cell == Vector2i(5, 2) and not a.is_moving() \
			and not client.actor.is_moving())
	check(stepped, "host accepts the step intent over ENet")
	check_eq(host.sync.intents_rejected, 0, "no intent rejected")
	check_eq(client.actor.cell, Vector2i(5, 2), "client keeps its accepted cell")
	client.session.leave()
	client.transport.close()
	var left: bool = _poll_until([host], func() -> bool: return host.session.players().size() == 1)
	check(left, "host notices the client leaving")
	check(host.sync.remote_actor(id) == null, "host removed the client's actor")
	_close(sides)


func _close(sides: Array[EnetEnd]) -> void:
	for s: EnetEnd in sides:
		for c: Dictionary in s.session.started.get_connections():
			s.session.started.disconnect(c.callable)
		s.sync.dispose()
		s.session.leave()
		s.transport.close()


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("blocked", false)
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	return ts


func _make_map(map_name: String, player_cell: Vector2i) -> TesseraMap:
	var map := TesseraMap.new()
	map.name = map_name
	var ground := TileMapLayer.new()
	ground.tile_set = _make_tileset()
	map.add_child(ground)
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1 if ROWS[y][x] == "#" else 0, 0))
	var actors := Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	map.add_child(actors)
	var player := TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = false
	player.position = Vector2(player_cell.x * 16 + 8, player_cell.y * 16 + 16)
	actors.add_child(player)
	var net := TesseraNetwork.new()
	net.name = "Network"
	net.command_line = false
	net.use_upnp = false
	net.game_id = GAME
	map.add_child(net)
	return map


func _wait_until(done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await physics_frame
		if done.call():
			return true
	return false


func _test_network_node() -> void:
	var host_map: TesseraMap = _make_map("Town", Vector2i(1, 1))
	var client_map: TesseraMap = _make_map("Town", Vector2i(4, 3))
	var holder := Node.new()
	root.add_child(holder)
	for m: TesseraMap in [host_map, client_map]:
		var side := Node.new()
		holder.add_child(side)
		side.add_child(m)
	await process_frame
	var host_net := host_map.get_node("Network") as TesseraNetwork
	var client_net := client_map.get_node("Network") as TesseraNetwork
	check(host_net.map == host_map, "network node finds its map")
	check_eq(client_net.map_id(), host_net.map_id(), "both peers name the map the same")
	check(host_net.process_physics_priority < host_map.process_physics_priority, "network runs before the map")
	var spawned: Array[TesseraActor] = []
	host_net.remote_player_spawned.connect(func(_id: int, n: TesseraActor) -> void: spawned.append(n))
	var port: int = 0
	for attempt: int in 10:
		host_net.port = _random_port()
		if host_net.host_enet() == OK:
			port = host_net.port
			break
	check(port > 0 and host_net.is_host(), "network node hosts with ENet")
	if port == 0:
		holder.queue_free()
		return
	client_net.port = port
	client_net.player_name = "Guest"
	check_eq(client_net.join_enet("127.0.0.1"), OK, "network node starts joining")
	var joined: bool = await _wait_until(func() -> bool:
		return client_net.is_online() and not client_net.sync.is_waiting_snapshot() and spawned.size() == 1)
	check(joined, "client node joins and the host spawns its actor node")
	if not joined:
		host_net.leave()
		client_net.leave()
		holder.queue_free()
		return
	var id: int = client_net.session.local_peer_id()
	var on_host: TesseraActor = host_net.remote_node(id)
	check(on_host != null and on_host.get_parent() == host_map.get_node("Actors"), "remote player node sits beside the player")
	check(on_host != null and host_map.node_for_actor(on_host.actor) == on_host, "remote node is bound to the map")
	check_eq(host_net.session.player_name_of(id), "Guest", "host shows the client's name")
	check(client_net.remote_node(TNetSession.AUTHORITY) != null, "client shows the host as a remote node")
	var client_player: TesseraPlayer = client_map.get_players()[0]
	check_eq(client_map.world.try_step(client_player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "client steps")
	var target: Vector2 = host_map.to_global(on_host.position_for_pixel(Vector2i(5, 3) * 16))
	var moved: bool = await _wait_until(func() -> bool:
		return on_host.actor.cell == Vector2i(5, 3) and not on_host.actor.is_moving() \
			and on_host.global_position == target)
	check(moved, "the host's remote node walks to the accepted cell")
	client_net.leave()
	var gone: bool = await _wait_until(func() -> bool: return host_net.remote_node(id) == null)
	check(gone, "host removes the node when the client leaves")
	check_eq(host_map.world.actor_count(), 1, "host world is back to its own player")
	check_eq(client_map.world.actor_count(), 1, "client world is back to its own player")
	host_net.leave()
	holder.queue_free()
	await process_frame
