extends TTest

const ROWS: PackedStringArray = [
	"############",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"############",
]
const GAME: String = "net_test"


class Peer:
	extends RefCounted
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController
	var map_id: String = "a"
	var rejects: int = 0

	func on_reject(_cell: Vector2i, _flags: int) -> void:
		rejects += 1


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer


func run() -> void:
	_test_handshake()
	_test_accept_and_replicate()
	_test_reject_and_rollback()
	_test_simultaneous_claim()
	_test_mid_step_occupancy()
	_test_late_join_snapshot()
	_test_different_maps()
	_test_disconnect()
	_test_timeout()
	_test_npc_replication()
	_test_turns_and_bumps()
	_test_message_sizes()
	_test_channels()
	_test_unknown_map_refused()
	_test_snapshot_timeout()
	_test_player_identity()
	_test_npc_turns()
	_test_auth_slot_released()
	_test_host_world_flags()
	_test_enter_validation()
	_test_intent_speeds_and_holding()
	_test_idle_room_reuse()
	_test_client_turns()
	_test_entry_points()
	_teardown()


func _release(p: Peer) -> void:
	for obj: Object in [p.session, p.sync, p.world]:
		if obj == null:
			continue
		for sig: Dictionary in obj.get_signal_list():
			for c: Dictionary in obj.get_signal_connection_list(sig.name):
				obj.disconnect(sig.name, c.callable)
	p.sync.dispose()
	p.session.leave()


func _teardown() -> void:
	for p: Peer in peers:
		_release(p)
	peers.clear()
	host = null
	hub = null


func _make_world() -> TWorld:
	return TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 5)


func _setup(latency: int, npc: bool = false) -> void:
	_teardown()
	hub = TNetLoopback.new()
	hub.latency = latency
	host = _make_peer(npc)
	host.session.host(hub.create_server())
	host.sync.map_loader = func(id: String) -> TWorld: return _make_world() if id != "nowhere" else null
	host.actor.cell = Vector2i(1, 1)
	_add_local(host)
	host.sync.set_local(host.world, host.map_id, host.actor)


func _make_peer(npc: bool) -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = GAME
	p.session.players_pass_through = false
	p.sync = TNetWorldSync.new(p.session)
	p.sync.local_rejected.connect(p.on_reject)
	p.world = _make_world()
	if npc:
		var n: TActor = TActor.new(Vector2i(10, 5), TDir.LEFT)
		n.id = 50
		n.controller = TNpcController.new(TNpcController.ROUTE, 3, PackedInt32Array([TDir.LEFT, TDir.LEFT, TDir.RIGHT, TDir.RIGHT]))
		p.world.add_actor(n)
	p.controller = TPlayerController.new()
	p.actor = TActor.new(Vector2i(1, 1), TDir.DOWN)
	p.actor.id = 100
	p.actor.controller = p.controller
	peers.append(p)
	return p


func _add_local(p: Peer) -> void:
	p.actor.previous_cell = p.actor.cell
	p.actor.home_cell = p.actor.cell
	p.world.add_actor(p.actor)


func _join(peer_id: int, cell: Vector2i, map_id: String = "a", npc: bool = false) -> Peer:
	var p: Peer = _make_peer(npc)
	p.map_id = map_id
	p.actor.cell = cell
	_add_local(p)
	p.session.started.connect(func() -> void: p.sync.set_local(p.world, p.map_id, p.actor))
	p.session.join(hub.create_client(peer_id))
	return p


func _walk(p: Peer, dir: int) -> void:
	p.world.face(p.actor, dir)
	p.controller.set_input(dir, false)


func _tick(n: int = 1) -> void:
	for i: int in n:
		hub.advance()
		for p: Peer in peers:
			if p.session.is_active():
				p.session.poll()
			p.sync.pre_tick()
			p.world.tick()


func _settle(limit: int = 300) -> void:
	for p: Peer in peers:
		p.controller.set_input(TDir.NONE, false)
	_tick(limit)


func _player_cells(p: Peer) -> Dictionary:
	var out: Dictionary = {}
	if p.session.is_active():
		out[p.session.local_peer_id()] = [p.actor.cell, p.actor.facing]
	for id: int in p.sync.remote_peers():
		var a: TActor = p.sync.remote_actor(id)
		out[id] = [a.cell, a.facing]
	return out


func _same_state(group: Array[Peer], label: String) -> void:
	var ref: Dictionary = _player_cells(group[0])
	for i: int in range(1, group.size()):
		check_eq(_player_cells(group[i]), ref, "%s: peer %d matches authority" % [label, i])


func _test_handshake() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	var bad: TNetSession = TNetSession.new()
	bad.game_id = "other_game"
	var reasons: Array[String] = []
	bad.failed.connect(func(r: String) -> void: reasons.append(r))
	bad.join(hub.create_client(9))
	for i: int in 40:
		hub.advance()
		host.session.poll()
		a.session.poll()
		if bad.is_active():
			bad.poll()
	check(a.session.is_online(), "client with the same game id joins")
	check_eq(host.session.players().size(), 2, "host lists itself and the client")
	check_eq(a.session.players().size(), 2, "client lists host and itself")
	check_eq(reasons, ["different game"] as Array[String], "different game id is rejected")
	check(not host.session.players().has(9), "rejected peer never joins")
	check(not a.sync.is_waiting_snapshot(), "client entered")


func _test_accept_and_replicate() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(30)
	check(not a.sync.is_waiting_snapshot(), "client a got its snapshot")
	check_eq(a.sync.remote_peers().size(), 2, "client a sees host and b")
	_walk(a, TDir.RIGHT)
	_tick(1)
	check(a.actor.is_moving(), "local step starts with no input lag")
	check_eq(a.actor.cell, Vector2i(4, 3), "local actor already owns the destination")
	a.controller.set_input(TDir.NONE, false)
	_tick(2)
	check(not host.sync.remote_actor(2).is_moving(), "authority has not seen the step before the latency")
	_tick(2)
	check(host.sync.remote_actor(2).is_moving(), "authority applies the step after the latency")
	_settle(40)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(4, 3), "authority moved a")
	check_eq(b.sync.remote_actor(2).cell, Vector2i(4, 3), "b sees a moved")
	check_eq(host.sync.intents_accepted, 1, "one intent accepted")
	_same_state([host, a, b], "after a walk")


func _test_reject_and_rollback() -> void:
	_setup(6)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(3, 5))
	_tick(40)
	var blocker: TActor = TActor.new(Vector2i(5, 3))
	host.world.add_actor(blocker)
	a.controller.set_input(TDir.RIGHT, true)
	_tick(30)
	a.controller.set_input(TDir.NONE, false)
	_settle(60)
	check(host.sync.intents_rejected >= 1, "authority rejected the step into the hidden blocker")
	check(a.rejects >= 1, "client received a reject")
	check_eq(a.actor.cell, Vector2i(4, 3), "client rolled back to the last accepted cell")
	check_eq(host.sync.remote_actor(2).cell, Vector2i(4, 3), "authority keeps a before the blocker")
	check_eq(b.sync.remote_actor(2).cell, Vector2i(4, 3), "b never saw the rejected steps")
	check_eq(a.world.occupants(Vector2i(6, 3)).size(), 0, "no ghost occupancy after rollback")
	_same_state([host, a, b], "after rollback")


func _test_simultaneous_claim() -> void:
	_setup(4)
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(40)
	a.controller.set_input(TDir.RIGHT, false)
	b.controller.set_input(TDir.LEFT, false)
	a.world.face(a.actor, TDir.RIGHT)
	b.world.face(b.actor, TDir.LEFT)
	_tick(1)
	check(a.actor.is_moving() and b.actor.is_moving(), "both start the step locally")
	a.controller.set_input(TDir.NONE, false)
	b.controller.set_input(TDir.NONE, false)
	_settle(80)
	var target: Vector2i = Vector2i(5, 3)
	var winners: int = 0
	for a2: TActor in host.world.occupants(target):
		winners += 1
	check_eq(winners, 1, "exactly one player owns the contested cell on the authority")
	check_eq(host.sync.remote_actor(2).cell, target, "lowest peer id wins a same-tick claim")
	check_eq(host.sync.remote_actor(3).cell, Vector2i(6, 3), "the other player is rolled back")
	check_eq(b.actor.cell, Vector2i(6, 3), "loser's local actor rolled back")
	check_eq(b.rejects, 1, "loser got exactly one reject")
	check_eq(a.rejects, 0, "winner got no reject")
	_same_state([host, a, b], "after a contested cell")


func _test_mid_step_occupancy() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(2, 3))
	_tick(30)
	_walk(a, TDir.RIGHT)
	_tick(1)
	a.controller.set_input(TDir.NONE, false)
	_tick(3)
	var on_host: TActor = host.sync.remote_actor(2)
	check(on_host.is_moving(), "a is mid-step on the authority")
	check(on_host.occupies(Vector2i(3, 3)) and on_host.occupies(Vector2i(4, 3)), "mid-step actor holds both cells")
	b.world.force_step(b.actor, TDir.RIGHT, TMotion.WALK)
	_tick(4)
	check_eq(b.rejects, 1, "entering the previous cell of a moving player is rejected")
	_settle(40)
	check_eq(b.actor.cell, Vector2i(2, 3), "b stays outside")
	check_eq(host.sync.remote_actor(3).cell, Vector2i(2, 3), "authority keeps b outside")
	_tick(2)
	_walk(b, TDir.RIGHT)
	_tick(1)
	b.controller.set_input(TDir.NONE, false)
	_settle(40)
	check_eq(host.sync.remote_actor(3).cell, Vector2i(3, 3), "the cell is free once the step ends")
	_same_state([host, a, b], "after mid-step block")


func _test_late_join_snapshot() -> void:
	_setup(3, true)
	var a: Peer = _join(2, Vector2i(3, 3), "a", true)
	_tick(30)
	a.controller.set_input(TDir.DOWN, false)
	_tick(20)
	a.controller.set_input(TDir.NONE, false)
	host.controller.set_input(TDir.RIGHT, false)
	_tick(10)
	host.controller.set_input(TDir.NONE, false)
	_tick(70)
	var c: Peer = _join(4, Vector2i(3, 3), "a", true)
	_tick(20)
	check(not c.sync.is_waiting_snapshot(), "late joiner got a snapshot")
	check_eq(c.actor.cell, Vector2i(3, 3), "late joiner keeps its free spawn cell")
	check_eq(c.sync.remote_actor(2).cell, a.actor.cell, "late joiner sees a where it is")
	check_eq(c.sync.remote_actor(1).cell, host.actor.cell, "late joiner sees the host where it is")
	check_eq(c.world.get_actor(50).cell, host.world.get_actor(50).cell, "late joiner sees the NPC where it is")
	_settle(10)
	_same_state([host, a, c], "after late join")
	var d: Peer = _join(5, a.actor.cell, "a")
	_tick(30)
	check(d.actor.cell != a.actor.cell, "a spawn on an occupied cell moves to a free one")
	check_eq(host.sync.remote_actor(5).cell, d.actor.cell, "authority and joiner agree on the spawn")


func _test_different_maps() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(5, 3), "a")
	var b: Peer = _join(3, Vector2i(4, 3), "b")
	_tick(30)
	check_eq(host.sync.room_ids().size(), 2, "authority keeps one room per map")
	check_eq(a.sync.remote_peers().size(), 1, "a only sees the host on map a")
	check_eq(b.sync.remote_peers().size(), 0, "b is alone on map b")
	_walk(b, TDir.RIGHT)
	_tick(1)
	b.controller.set_input(TDir.NONE, false)
	_settle(40)
	check_eq(b.rejects, 0, "a player on another map does not block")
	check_eq(host.sync.remote_actor(3).cell, Vector2i(5, 3), "b entered the cell a holds on map a")
	check_eq(host.sync.room_world("b").occupants(Vector2i(5, 3)).size(), 1, "map b room holds only b")
	check_eq(host.world.occupants(Vector2i(5, 3)).size(), 1, "map a room holds only a")
	b.sync.set_local(b.world, "a", b.actor)
	_tick(30)
	check_eq(host.sync.peer_map(3), "a", "b moved to map a")
	check(not host.sync.room_ids().has("b"), "empty secondary room is closed")
	check(b.actor.cell != Vector2i(5, 3), "b spawned beside a, not on it")
	check_eq(a.sync.remote_peers().size(), 2, "a now sees b")
	_same_state([host, a, b], "after map change")


func _test_disconnect() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(5, 3))
	_tick(30)
	var left: Array[int] = []
	host.session.player_left.connect(func(id: int) -> void: left.append(id))
	b.controller.set_input(TDir.RIGHT, false)
	_tick(4)
	b.session.leave()
	_tick(20)
	check_eq(left, [3] as Array[int], "authority reports the player left")
	check(host.sync.remote_actor(3) == null, "authority removed the actor")
	check_eq(host.world.occupants(Vector2i(5, 3)).size(), 0, "its cell is free")
	check_eq(host.world.occupants(Vector2i(6, 3)).size(), 0, "its step destination is free")
	check(a.sync.remote_actor(3) == null, "other clients removed the actor")
	check_eq(a.world.occupants(Vector2i(6, 3)).size(), 0, "other clients freed its cells")
	check_eq(b.world.actor_count(), 1, "the leaver keeps only its own actor")
	check(b.actor.controller.paused == false, "the leaver plays on alone")
	host.session.leave()
	_tick(10)
	check(not a.session.is_active(), "client notices the host closing")
	check_eq(a.sync.remote_peers().size(), 0, "client drops every remote actor")
	check_eq(a.world.actor_count(), 1, "client is back to single player")


func _test_timeout() -> void:
	_setup(1)
	host.session.peer_timeout_ticks = 30
	var a: Peer = _join(2, Vector2i(3, 3))
	a.session.peer_timeout_ticks = 30
	_tick(20)
	hub.drop(2)
	_tick(40)
	check(host.sync.remote_actor(2) == null, "silent peer is dropped after the timeout")
	check_eq(host.world.occupants(Vector2i(3, 3)).size(), 0, "dropped peer frees its cell")
	var ended: Array[String] = []
	var b: Peer = _join(3, Vector2i(5, 3))
	b.session.peer_timeout_ticks = 30
	b.session.ended.connect(func(r: String) -> void: ended.append(r))
	_tick(20)
	hub.drop(1)
	_tick(40)
	check_eq(ended, ["connection lost"] as Array[String], "client notices a silent host")


func _test_npc_replication() -> void:
	_setup(5, true)
	var a: Peer = _join(2, Vector2i(3, 1), "a", true)
	_tick(30)
	check(a.world.get_actor(50).controller.paused, "client NPC copies are driven by the authority")
	var host_npc: TActor = host.world.get_actor(50)
	var cells: Array[Vector2i] = []
	for i: int in 300:
		_tick(1)
		if not host_npc.is_moving():
			cells.append(host_npc.cell)
	host_npc.controller.paused = true
	_tick(60)
	check(cells.any(func(c: Vector2i) -> bool: return c != Vector2i(10, 5)), "authority NPC moved")
	check_eq(a.world.get_actor(50).cell, host_npc.cell, "client NPC ends where the authority's is")
	host.session.leave()
	_tick(10)
	check(not a.world.get_actor(50).controller.paused, "NPC copies resume when the session ends")


func _test_turns_and_bumps() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(1, 3))
	var b: Peer = _join(3, Vector2i(5, 3))
	_tick(30)
	a.controller.set_input(TDir.UP, false)
	_tick(4)
	a.controller.set_input(TDir.NONE, false)
	_tick(10)
	check_eq(b.sync.remote_actor(2).facing, TDir.UP, "turns replicate")
	a.controller.set_input(TDir.LEFT, false)
	_tick(10)
	a.controller.set_input(TDir.NONE, false)
	_tick(40)
	check_eq(b.sync.remote_actor(2).facing, TDir.LEFT, "bumps replicate facing")
	check_eq(b.sync.remote_actor(2).cell, Vector2i(1, 3), "bumps do not move")
	check_eq(a.rejects, 0, "turns and bumps are never rejected")


func _test_message_sizes() -> void:
	_setup(0)
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(10)
	var turn_count: int = a.session.packets_sent
	var turn_bytes: int = a.session.bytes_sent
	a.world.face(a.actor, TDir.RIGHT)
	check_eq(a.session.packets_sent - turn_count, 1, "a scripted turn sends one packet")
	check_eq(a.session.bytes_sent - turn_bytes, TNetWorldSync.SIZE_TURN, "a turn intent is 4 bytes")
	var before: int = a.session.bytes_sent
	var count: int = a.session.packets_sent
	a.controller.set_input(TDir.RIGHT, false)
	_tick(1)
	a.controller.set_input(TDir.NONE, false)
	_tick(1)
	check_eq(a.session.packets_sent - count, 1, "one packet per step")
	check_eq(a.session.bytes_sent - before, TNetWorldSync.SIZE_INTENT, "a step intent is 13 bytes")
	_settle(30)
	var idle_before: int = a.session.packets_sent
	_tick(59)
	check(a.session.packets_sent - idle_before <= 1, "standing still sends at most a keepalive per second")


func _test_channels() -> void:
	_setup(1)
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(10)
	var got: Array[PackedByteArray] = []
	check_eq(host.session.register_channel(TNetSession.CHANNEL_CUSTOM_START, func(from: int, p: PackedByteArray) -> void:
		if from == 2:
			got.append(p)), OK, "module channel registers")
	check_eq(host.session.register_channel(TNetSession.CHANNEL_CUSTOM_START, func(_f: int, _p: PackedByteArray) -> void: pass),
		ERR_ALREADY_EXISTS, "a channel id has one owner")
	check_eq(host.session.register_channel(TNetSession.CHANNEL_SESSION, func(_f: int, _p: PackedByteArray) -> void: pass),
		ERR_INVALID_PARAMETER, "the session channel is reserved")
	a.session.send_to_authority(PackedByteArray([TNetSession.CHANNEL_CUSTOM_START, 7, 8]))
	_tick(3)
	check_eq(got.size(), 1, "module message delivered")
	if got.size() == 1:
		check_eq(got[0], PackedByteArray([TNetSession.CHANNEL_CUSTOM_START, 7, 8]), "payload intact")


func _test_unknown_map_refused() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3), "nowhere")
	var failures: Array[String] = []
	a.sync.enter_failed.connect(func(m: String, r: String) -> void: failures.append(m + "|" + r))
	_tick(20)
	check_eq(failures.size(), 1, "the client gets one refusal for a map the host cannot load")
	if failures.size() == 1:
		check(failures[0].begins_with("nowhere|") and failures[0].contains("does not have the map nowhere"),
			"the refusal names the map (%s)" % failures[0])
	check(not a.sync.is_waiting_snapshot(), "the client stops waiting for a snapshot")
	check(not a.controller.paused, "the client's player can move again")
	check(a.sync.local_world() == null, "the client left the map it could not enter")
	check(host.sync.remote_actor(2) == null, "the authority spawned nothing for the refused map")
	check(not host.sync.room_ids().has("nowhere"), "the authority opened no room for it")
	a.sync.set_local(a.world, "a", a.actor)
	_tick(20)
	check(not a.sync.is_waiting_snapshot() and host.sync.remote_actor(2) != null, "the client can still enter a known map")
	check_eq(failures.size(), 1, "no further refusal")


func _test_snapshot_timeout() -> void:
	_setup(1)
	host.session.unregister_channel(TNetSession.CHANNEL_WORLD)
	var a: Peer = _join(2, Vector2i(3, 3))
	a.sync.snapshot_timeout_ticks = 30
	var failures: Array[String] = []
	a.sync.enter_failed.connect(func(_m: String, r: String) -> void: failures.append(r))
	_tick(20)
	check(a.sync.is_waiting_snapshot(), "the client waits while the authority is silent")
	check(failures.is_empty(), "no failure before the timeout")
	_tick(30)
	check_eq(failures.size(), 1, "the client gives up after the snapshot timeout")
	if failures.size() == 1:
		check(failures[0].contains("in time"), "the reason says the host did not answer in time")
	check(not a.sync.is_waiting_snapshot() and not a.controller.paused, "the client plays on after the timeout")
	_tick(60)
	check_eq(failures.size(), 1, "the timeout fires once")


func _test_player_identity() -> void:
	check_eq(TNetSession.sanitize_name("  Ash\u0007\nKetchum\u202e  "), "AshKetchum", "control and bidi characters are removed")
	check_eq(TNetSession.sanitize_name("x".repeat(100)).length(), TNetSession.NAME_MAX_LENGTH, "names are cut to the limit")
	check_eq(TNetSession.sanitize_name("\t\n", "Player 7"), "Player 7", "an empty name falls back")
	check_eq(TNetSession.sanitize_appearance("res://chars/red.png"), "res://chars/red.png", "a res:// sheet is kept")
	for bad: String in ["user://red.png", "/etc/passwd", "res://", "res://../x.png", "res://a\nb.png",
			"res://" + "a".repeat(TNetSession.APPEARANCE_MAX_LENGTH) + ".png", "http://x/y.png"]:
		check_eq(TNetSession.sanitize_appearance(bad), "", "appearance %s is refused" % bad.left(30).c_escape())
	_setup(2)
	host.session.leave()
	host.session.player_name = "Host\u0001Name"
	host.session.player_appearance = "res://chars/host.png"
	host.session.host(hub.create_server())
	host.sync.set_local(host.world, host.map_id, host.actor)
	var a: Peer = _join(2, Vector2i(3, 3))
	a.session.player_name = "  Gu\nest  "
	a.session.player_appearance = "res://chars/guest.png"
	var b: Peer = _join(3, Vector2i(6, 3))
	b.session.player_name = "B".repeat(60)
	b.session.player_appearance = "user://cheat.png"
	_tick(30)
	check_eq(host.session.player_name_of(1), "HostName", "the host sanitizes its own name")
	check_eq(host.session.player_name_of(2), "Guest", "the host sanitizes a client's name")
	check_eq(host.session.player_name_of(3), "B".repeat(TNetSession.NAME_MAX_LENGTH), "a long name is cut")
	check_eq(host.session.appearance_of(2), "res://chars/guest.png", "the host knows a client's appearance")
	check_eq(host.session.appearance_of(3), "", "a non res:// appearance is dropped")
	for p: Peer in [a, b]:
		check_eq(p.session.player_name_of(1), "HostName", "clients see the host's name")
		check_eq(p.session.appearance_of(1), "res://chars/host.png", "clients see the host's appearance")
	check_eq(b.session.player_name_of(2), "Guest", "a later client gets earlier names from the peer list")
	check_eq(b.session.appearance_of(2), "res://chars/guest.png", "and their appearance")
	check_eq(a.session.player_name_of(3), "B".repeat(TNetSession.NAME_MAX_LENGTH), "an earlier client learns a newcomer's name")
	check_eq(a.session.appearance_of(3), "", "and its empty appearance")
	check_eq(a.session.appearance_of(2), "res://chars/guest.png", "a client knows its own appearance")
	b.session.leave()
	_tick(10)
	check_eq(a.session.appearance_of(3), "", "a leaver's appearance is forgotten")
	check_eq(a.session.player_name_of(3), "", "and its name")


func _raw_enter(p: Peer, map_id: String, cell: Vector2i, size: Vector2i, flags: int) -> void:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(TNetSession.CHANNEL_WORLD)
	b.put_u8(TNetWorldSync.MSG_ENTER)
	b.put_u8(77)
	b.put_16(cell.x)
	b.put_16(cell.y)
	b.put_u8(TDir.DOWN)
	b.put_u8(size.x)
	b.put_u8(size.y)
	b.put_u8(flags)
	TNetCodec.put_str8(b, map_id)
	p.session.send_to_authority(b.data_array)


func _raw_intent(p: Peer, seq: int, from: Vector2i, dir: int, speed: int) -> void:
	var b: PackedByteArray = PackedByteArray()
	b.resize(TNetWorldSync.SIZE_INTENT)
	b[0] = TNetSession.CHANNEL_WORLD
	b[1] = TNetWorldSync.MSG_INTENT
	b[2] = p.sync._epoch
	b.encode_u16(3, seq)
	b.encode_s16(7, from.x)
	b.encode_s16(9, from.y)
	b[11] = dir
	b[12] = speed
	p.session.send_to_authority(b)


func _test_npc_turns() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(20)
	var npc: TActor = TActor.new(Vector2i(8, 4), TDir.DOWN)
	npc.id = 51
	npc.controller = TNpcController.new(TNpcController.LOOK_AROUND, 7)
	host.world.add_actor(npc)
	var copy: TActor = TActor.new(Vector2i(8, 4), TDir.DOWN)
	copy.id = 51
	a.world.add_actor(copy)
	var host_turns: int = 0
	var copy_turns: int = 0
	var last_host: int = npc.facing
	var last_copy: int = copy.facing
	for i: int in 900:
		_tick(1)
		if npc.facing != last_host:
			host_turns += 1
			last_host = npc.facing
		if copy.facing != last_copy:
			copy_turns += 1
			last_copy = copy.facing
	npc.controller.paused = true
	_tick(5)
	check(host_turns >= 2, "the authority NPC looks around (%d turns)" % host_turns)
	check(copy_turns >= 2, "the client copy turns too (%d turns)" % copy_turns)
	check_eq(copy.facing, npc.facing, "the client copy faces where the authority NPC faces")
	check_eq(copy.cell, Vector2i(8, 4), "turning does not move the copy")
	host.world.face(host.actor, TDir.LEFT)
	_tick(5)
	check_eq(a.sync.remote_actor(1).facing, TDir.LEFT, "the host player's turns in place replicate")


func _test_auth_slot_released() -> void:
	_setup(1)
	host.session.leave()
	host.session.max_players = 2
	host.session.connect_timeout_ticks = 60
	host.session.host(hub.create_server())
	host.sync.set_local(host.world, host.map_id, host.actor)
	var hs: StreamPeerBuffer = StreamPeerBuffer.new()
	hs.put_u8(TNetSession.MAGIC)
	hs.put_u16(TNetSession.PROTOCOL_VERSION)
	TNetCodec.put_str8(hs, GAME)
	TNetCodec.put_str8(hs, "Stuck")
	TNetCodec.put_str8(hs, "")
	var stuck: SceneMultiplayer = SceneMultiplayer.new()
	stuck.auth_callback = func(_id: int, _data: PackedByteArray) -> void: pass
	stuck.auth_timeout = 30.0
	stuck.peer_authenticating.connect(func(id: int) -> void: stuck.send_auth(id, hs.data_array))
	stuck.multiplayer_peer = hub.create_client(9)
	for i: int in 10:
		hub.advance()
		host.session.poll()
		stuck.poll()
	var full: Array[String] = []
	var late: TNetSession = TNetSession.new()
	late.game_id = GAME
	late.failed.connect(func(r: String) -> void: full.append(r))
	late.join(hub.create_client(3))
	for i: int in 20:
		hub.advance()
		host.session.poll()
		stuck.poll()
		if late.is_active():
			late.poll()
	check_eq(full, ["session full"] as Array[String], "a join stuck in the handshake holds its slot meanwhile")
	var deadline: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline and host.session._pending_names.has(9):
		hub.advance()
		host.session.poll()
		stuck.poll()
		OS.delay_msec(5)
	check(not host.session._pending_names.has(9), "the host forgets a join whose handshake timed out")
	stuck.multiplayer_peer = null
	stuck.auth_callback = Callable()
	for c: Dictionary in stuck.peer_authenticating.get_connections():
		stuck.peer_authenticating.disconnect(c.callable)
	var b: Peer = _join(4, Vector2i(5, 3))
	_tick(20)
	check(b.session.is_online() and not b.sync.is_waiting_snapshot(), "the freed slot can be used by another player")


func _host_answer(flags: int) -> Array:
	var link: TNetLoopback = TNetLoopback.new()
	var answer: StreamPeerBuffer = StreamPeerBuffer.new()
	answer.put_u8(TNetSession.MAGIC)
	answer.put_u16(TNetSession.PROTOCOL_VERSION)
	TNetCodec.put_str8(answer, GAME)
	answer.put_u8(TNetSession.AUTH_OK)
	if flags >= 0:
		answer.put_u8(flags)
	var fake: SceneMultiplayer = SceneMultiplayer.new()
	fake.auth_callback = func(id: int, _data: PackedByteArray) -> void:
		fake.send_auth(id, answer.data_array)
		fake.complete_auth(id)
	fake.multiplayer_peer = link.create_server()
	var joiner: TNetSession = TNetSession.new()
	joiner.game_id = GAME
	joiner.players_pass_through = flags != 0
	var reasons: Array[String] = []
	joiner.failed.connect(func(r: String) -> void: reasons.append(r))
	joiner.join(link.create_client(2))
	for i: int in 20:
		link.advance()
		fake.poll()
		if joiner.is_active():
			joiner.poll()
	var through: bool = joiner.players_pass_through
	var got: Array[String] = reasons.duplicate()
	joiner.leave()
	fake.multiplayer_peer = null
	fake.auth_callback = Callable()
	return [got, through]


func _test_host_world_flags() -> void:
	var malformed: String = String(TranslationServer.translate(TNetSession.reason_key(TNetSession.AUTH_MALFORMED)))
	var short: Array = _host_answer(-1)
	check_eq(short[0], [malformed] as Array[String], "an OK answer without the world flags byte fails as malformed")
	var off: Array = _host_answer(0)
	check_eq(off[0], [] as Array[String], "a flags byte of 0 is accepted")
	check(not off[1], "a flags byte of 0 turns pass-through off")
	var on: Array = _host_answer(TNetSession.WORLD_FLAG_PLAYERS_PASS_THROUGH)
	check_eq(on[0], [] as Array[String], "the pass-through bit is accepted")
	check(on[1], "the pass-through bit turns pass-through on")


func _test_enter_validation() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(20)
	var on_host: TActor = host.sync.remote_actor(2)
	a.session.send_to_authority(PackedByteArray([TNetSession.CHANNEL_WORLD, TNetWorldSync.MSG_ENTER, 1]))
	var cut: StreamPeerBuffer = StreamPeerBuffer.new()
	cut.put_data(PackedByteArray([TNetSession.CHANNEL_WORLD, TNetWorldSync.MSG_ENTER, 1, 0, 0, 0, 0, 1, 1, 1, 0, 40]))
	cut.put_data("ab".to_utf8_buffer())
	a.session.send_to_authority(cut.data_array)
	_tick(5)
	check(host.sync.remote_actor(2) == on_host and on_host.cell == Vector2i(3, 3), "short or cut enter messages are ignored")
	_raw_enter(a, "a", Vector2i(8, 4), Vector2i(1, 1), TNetWorldSync.FLAG_SWIMMING)
	_tick(5)
	check(host.sync.remote_actor(2) == on_host, "entering the same map again keeps the actor")
	check_eq(on_host.cell, Vector2i(3, 3), "entering the same map again does not teleport")
	check(not on_host.swimming, "entering the same map again does not change swimming")
	_raw_enter(a, "b", Vector2i(4, 2), Vector2i(200, 200), TNetWorldSync.FLAG_SWIMMING)
	_tick(5)
	var in_b: TActor = host.sync.remote_actor(2)
	check(in_b != null and host.sync.peer_map(2) == "b", "a new map is entered at the claimed cell")
	if in_b != null:
		check_eq(in_b.size, host.actor.size, "the footprint is the host player's, not the claimed one")
		check(not in_b.swimming, "swimming is only kept on water")
	var refused: Array[String] = []
	a.sync.enter_failed.connect(func(_m: String, r: String) -> void: refused.append(r))
	var real_cell: Vector2i = a.actor.cell
	a.actor.cell = Vector2i(300, 300)
	a.sync.set_local(a.world, "c", a.actor)
	a.actor.cell = real_cell
	_tick(10)
	check(host.sync.peer_map(2) == "" and host.sync.remote_actor(2) == null, "no free cell near the claim: no spawn")
	check(refused.size() >= 1 and refused[refused.size() - 1].contains("no free place"), "the client is told there is no place (%s)" % str(refused))


func _test_intent_speeds_and_holding() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(20)
	var on_host: TActor = host.sync.remote_actor(2)
	a.world.force_step(a.actor, TDir.RIGHT, TMotion.FASTEST)
	_settle(30)
	check_eq(a.rejects, 1, "a speed players cannot use is rejected")
	check_eq(on_host.cell, Vector2i(3, 3), "the authority did not move")
	check_eq(a.actor.cell, Vector2i(3, 3), "the client rolled back")
	_raw_intent(a, 100, Vector2i(3, 3), TDir.RIGHT, TMotion.WALK)
	_raw_intent(a, 101, Vector2i(4, 3), TDir.RIGHT, TMotion.WALK)
	_tick(3)
	check(on_host.is_moving() and on_host.motion_from == Vector2i(3, 3), "the first step runs")
	_tick(8)
	check_eq(on_host.motion_from, Vector2i(3, 3), "a second intent does not cut the step short")
	_tick(30)
	check(not on_host.is_moving() and on_host.cell == Vector2i(5, 3), "the held intent runs after the first step")
	check_eq(host.sync.intents_accepted, 2, "both held and first intents are accepted")
	var rejected_before: int = host.sync.intents_rejected
	for i: int in 7:
		_raw_intent(a, 200 + i, Vector2i(5 + i, 3), TDir.RIGHT, TMotion.WALK)
	_tick(3)
	check(host.sync.intents_rejected > rejected_before, "a burst beyond max_held_intents is rejected")
	_settle(120)
	check(on_host.cell.x <= 5 + 1 + host.sync.max_held_intents, "the burst never runs more steps than allowed")


func _test_idle_room_reuse() -> void:
	_setup(2)
	var loads: Array[String] = []
	host.sync.map_loader = func(id: String) -> TWorld:
		loads.append(id)
		return _make_world()
	var a: Peer = _join(2, Vector2i(3, 3), "b")
	_tick(20)
	a.sync.set_local(a.world, "a", a.actor)
	_tick(20)
	check(not host.sync.room_ids().has("b") and host.sync.idle_room_ids().has("b"), "an empty room is kept idle")
	a.sync.set_local(a.world, "b", a.actor)
	_tick(20)
	check_eq(loads, ["b"] as Array[String], "re-entering an idle room does not rebuild the map")
	check(host.sync.room_ids().has("b"), "the idle room is active again")
	a.sync.set_local(a.world, "a", a.actor)
	host.sync.room_keep_ticks = 10
	_tick(30)
	check(not host.sync.idle_room_ids().has("b"), "idle rooms expire")


func _test_client_turns() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(7, 3))
	_tick(20)
	a.world.face(a.actor, TDir.UP)
	_tick(6)
	check_eq(host.sync.remote_actor(2).facing, TDir.UP, "a client's scripted turn reaches the authority")
	check_eq(b.sync.remote_actor(2).facing, TDir.UP, "and the other clients")
	_walk(a, TDir.RIGHT)
	_tick(1)
	a.controller.set_input(TDir.NONE, false)
	_tick(2)
	a.world.face(a.actor, TDir.DOWN)
	_tick(4)
	check_eq(host.sync.remote_actor(2).facing, TDir.RIGHT, "a turn sent during a step waits for the step")
	_settle(40)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(4, 3), "the step was accepted")
	check_eq(host.sync.remote_actor(2).facing, TDir.DOWN, "the turn applies after the step, in order")
	check_eq(b.sync.remote_actor(2).facing, TDir.DOWN, "others end with the same facing")
	check_eq(a.rejects, 0, "turns are never rejected")


func _test_entry_points() -> void:
	_setup(2)
	host.sync.set_entry_points("b", [Vector2i(8, 4)] as Array[Vector2i])
	var a: Peer = _join(2, Vector2i(3, 3))
	_tick(20)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(3, 3), "joining trusts the cell by default")
	a.world.place_actor(a.actor, Vector2i(2, 2))
	a.sync.set_local(a.world, "b", a.actor)
	_tick(20)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(8, 4), "a map change lands on a declared entry point")
	check_eq(a.actor.cell, Vector2i(8, 4), "the client is moved there by the snapshot")
	a.world.place_actor(a.actor, Vector2i(5, 5))
	a.sync.set_local(a.world, "a", a.actor)
	_tick(20)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(5, 5), "a map without entry points trusts the cell")
	host.sync.entry_radius = 1
	a.world.place_actor(a.actor, Vector2i(7, 3))
	a.sync.set_local(a.world, "b", a.actor)
	_tick(20)
	check_eq(host.sync.remote_actor(2).cell, Vector2i(7, 3), "a cell within entry_radius of an entry point is kept")
	host.sync.restrict_join_entry = true
	var c: Peer = _join(4, Vector2i(1, 1), "b")
	_tick(20)
	var on_host: TActor = host.sync.remote_actor(4)
	check(on_host != null and on_host.cell == Vector2i(8, 4), "restrict_join_entry also applies to joining")
	check_eq(c.actor.cell, Vector2i(8, 4), "the joiner is moved to the entry point")
