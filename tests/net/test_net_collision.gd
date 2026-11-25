extends TTest

const OPEN: PackedStringArray = [
	"################",
	"#..............#",
	"#..............#",
	"#..............#",
	"#....vvvv......#",
	"#..............#",
	"#..............#",
	"#~~~~~.........#",
	"#~~~~~.........#",
	"#..sHBBH.......#",
	"#..............#",
	"################",
]
const FUZZ: PackedStringArray = [
	"##########",
	"#........#",
	"#..#.....#",
	"#........#",
	"#.vv..#v.#",
	"#........#",
	"##########",
]
const SPAWN: PackedStringArray = [
	"#########",
	"#.~~v~~.#",
	"#.~#.#~.#",
	"#.~HHH~.#",
	"#.......#",
	"#########",
]
const GAME: String = "net_collision"


class Peer:
	extends RefCounted
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController
	var map_id: String = "a"
	var rejects: int = 0
	var bumps: int = 0

	func on_reject(_cell: Vector2i, _flags: int) -> void:
		rejects += 1

	func on_bumped(a: TActor, _dir: int, _flags: int) -> void:
		if a == actor:
			bumps += 1


class NpcSpec:
	extends RefCounted
	var id: int = 0
	var cell: Vector2i = Vector2i.ZERO
	var facing: int = TDir.DOWN
	var solid: bool = true
	var walk_area: Vector2i = Vector2i(-1, -1)
	var kind: int = -1
	var directions: PackedInt32Array = TNpcController.ALL_DIRECTIONS


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer
var rows: PackedStringArray = OPEN
var npc_specs: Array[NpcSpec] = []
var pass_through: bool = false


func run() -> void:
	_test_player_blocks_player()
	_test_host_and_guest_block()
	_test_previous_cell_blocks()
	_test_claim_guest_wins_over_host()
	_test_claim_host_wins_over_guest()
	_test_claim_guest_against_guest()
	_test_head_on_adjacent()
	_test_head_on_walking()
	_test_npc_blocks_player()
	_test_npc_takes_predicted_cell()
	_test_npc_blocked_by_player()
	_test_non_solid_npc()
	_test_npc_walk_area()
	_test_ledge_jump()
	_test_ledge_landing_occupied()
	_test_ledge_landing_taken_on_authority()
	_test_spawn_avoids_jump_landing()
	_test_bridge_elevation()
	_test_npc_bridge_elevation()
	_test_lagging_step_on_bridge()
	_test_swimming_rollback()
	_test_latency_jitter()
	_test_leave_mid_step()
	_test_drop_mid_step()
	_test_pass_same_cell()
	_test_pass_head_on()
	_test_pass_npc_still_blocked()
	_test_pass_disconnect_stacked()
	_test_pass_adopts_host_value()
	_test_spawn_legal_cells()
	_test_spawn_prefers_cell_without_players()
	_test_pass_latency_jitter()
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
	rows = OPEN
	npc_specs.clear()
	pass_through = false


func _npc(id: int, cell: Vector2i, kind: int = -1, solid: bool = true) -> NpcSpec:
	var s: NpcSpec = NpcSpec.new()
	s.id = id
	s.cell = cell
	s.kind = kind
	s.solid = solid
	npc_specs.append(s)
	return s


func _make_world() -> TWorld:
	var w: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(rows), 5)
	for s: NpcSpec in npc_specs:
		var n: TActor = TActor.new(s.cell, s.facing)
		n.id = s.id
		n.solid = s.solid
		n.walk_area = s.walk_area
		n.home_cell = s.cell
		if s.kind >= 0:
			n.controller = TNpcController.new(s.kind, s.id * 7919, s.directions)
		w.add_actor(n)
	return w


func _setup(latency: int, host_cell: Vector2i = Vector2i(1, 1), jitter: int = 0) -> void:
	hub = TNetLoopback.new()
	hub.latency = latency
	hub.set_jitter(jitter, 77)
	host = _make_peer()
	host.session.host(hub.create_server())
	host.sync.map_loader = func(_id: String) -> TWorld: return _make_world()
	host.actor.cell = host_cell
	_add_local(host)
	host.sync.set_local(host.world, host.map_id, host.actor)


func _make_peer() -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = GAME
	p.session.players_pass_through = pass_through
	p.sync = TNetWorldSync.new(p.session)
	p.sync.local_rejected.connect(p.on_reject)
	p.world = _make_world()
	p.world.bumped.connect(p.on_bumped)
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


func _join(peer_id: int, cell: Vector2i, swimming: bool = false) -> Peer:
	var p: Peer = _make_peer()
	p.actor.cell = cell
	p.actor.swimming = swimming
	_add_local(p)
	p.session.started.connect(func() -> void: p.sync.set_local(p.world, p.map_id, p.actor))
	p.session.join(hub.create_client(peer_id))
	return p


func _walk(p: Peer, dir: int, run_held: bool = false) -> void:
	p.world.face(p.actor, dir)
	p.controller.set_input(dir, run_held)


func _stop(p: Peer) -> void:
	p.controller.set_input(TDir.NONE, false)


func _tick(n: int = 1) -> void:
	for i: int in n:
		hub.advance()
		for p: Peer in peers:
			if p.session.is_active():
				p.session.poll()
			p.sync.pre_tick()
			p.world.tick()


func _settle(limit: int = 120) -> void:
	for p: Peer in peers:
		_stop(p)
	_tick(limit)


func _online(group: Array[Peer]) -> Array[Peer]:
	var out: Array[Peer] = []
	for p: Peer in group:
		if p.session.is_online():
			out.append(p)
	return out


func _actor_of(p: Peer, peer_id: int) -> TActor:
	if p.session.local_peer_id() == peer_id:
		return p.actor
	return p.sync.remote_actor(peer_id)


func _player_cells(p: Peer) -> Dictionary:
	var out: Dictionary = {}
	out[p.session.local_peer_id()] = [p.actor.cell, p.actor.facing, p.actor.swimming, p.actor.elevation]
	for id: int in p.sync.remote_peers():
		var a: TActor = p.sync.remote_actor(id)
		out[id] = [a.cell, a.facing, a.swimming, a.elevation]
	return out


func _npc_cells(p: Peer) -> Dictionary:
	var out: Dictionary = {}
	for s: NpcSpec in npc_specs:
		var a: TActor = p.world.get_actor(s.id)
		out[s.id] = [a.cell, a.facing, a.elevation] if a != null else []
	return out


func _converged(label: String) -> void:
	var group: Array[Peer] = _online(peers)
	var ref: Dictionary = _player_cells(host)
	var npcs: Dictionary = _npc_cells(host)
	for p: Peer in group:
		if p == host:
			continue
		check_eq(_player_cells(p), ref, "%s: peer %d players match the authority" % [label, p.session.local_peer_id()])
		check_eq(_npc_cells(p), npcs, "%s: peer %d NPCs match the authority" % [label, p.session.local_peer_id()])
	for p: Peer in group:
		_check_world(p, label)


func _check_world(p: Peer, label: String) -> void:
	var w: TWorld = p.world
	var id: int = p.session.local_peer_id()
	var ghosts: int = 0
	for c: Vector2i in w._occupancy:
		for other: TActor in w._occupancy[c]:
			if other.removed or w.get_actor(other.id) != other \
					or not (other.footprint_has(other.cell, c) or other.footprint_has(other.previous_cell, c)):
				ghosts += 1
	check_eq(ghosts, 0, "%s: peer %d has no ghost occupancy" % [label, id])
	var missing: int = 0
	var overlaps: int = 0
	var actors: Array[TActor] = w.get_actors()
	for i: int in actors.size():
		var a: TActor = actors[i]
		if not (w.occupants(a.cell) as Array).has(a):
			missing += 1
		if not a.solid:
			continue
		for j: int in range(i + 1, actors.size()):
			var b: TActor = actors[j]
			if b.solid and a.cell == b.cell and TWorld.elevations_compatible(a.elevation, b.elevation) \
					and not w.passes_through(a, b):
				overlaps += 1
	check_eq(missing, 0, "%s: peer %d occupancy holds every actor" % [label, id])
	check_eq(overlaps, 0, "%s: peer %d has no overlapping actors" % [label, id])


func _total_rejects() -> int:
	var n: int = 0
	for p: Peer in peers:
		n += p.rejects
	return n


func _count_remote_speed(p: Peer, peer_id: int, speed: int, log: Array[int]) -> void:
	p.world.step_started.connect(func(a: TActor, _from: Vector2i, _dir: int, s: int) -> void:
		if s == speed and a == p.sync.remote_actor(peer_id):
			log.append(peer_id))


func _test_player_blocks_player() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(3, 2))
	var b: Peer = _join(3, Vector2i(5, 2))
	_tick(40)
	var seen_on_b: Array[int] = []
	var seen_on_host: Array[int] = []
	_count_remote_speed(b, 2, TMotion.IN_PLACE_SLOW, seen_on_b)
	_count_remote_speed(host, 2, TMotion.IN_PLACE_SLOW, seen_on_host)
	_walk(a, TDir.RIGHT)
	_tick(40)
	check_eq(a.actor.cell, Vector2i(4, 2), "a walks up to b")
	check(a.bumps >= 1, "a bumps into b on its own world")
	_settle()
	for p: Peer in [host, a, b]:
		var occ: Array = p.world.occupants(Vector2i(5, 2))
		check(occ.size() == 1 and occ[0] == _actor_of(p, 3), "only b holds its cell on peer %d" % p.session.local_peer_id())
	check_eq(host.sync.intents_rejected, 0, "a visible player blocks without any rollback")
	check(seen_on_host.size() >= 1, "the authority plays a's bump")
	check(seen_on_b.size() >= 1, "b sees a's bump")
	check_eq(host.sync.remote_actor(2).facing, TDir.RIGHT, "a faces b on the authority")
	_converged("player blocks player")
	_teardown()


func _test_host_and_guest_block() -> void:
	_setup(3, Vector2i(3, 3))
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(8, 1))
	_tick(40)
	var seen: Array[int] = []
	_count_remote_speed(a, 1, TMotion.IN_PLACE_SLOW, seen)
	_walk(host, TDir.RIGHT)
	_tick(20)
	check_eq(host.actor.cell, Vector2i(3, 3), "the host cannot walk into a guest")
	check(host.bumps >= 1, "the host bumps into the guest")
	check(seen.size() >= 1, "the guest sees the host bump")
	_settle()
	_walk(a, TDir.LEFT)
	_tick(20)
	check_eq(a.actor.cell, Vector2i(4, 3), "a guest cannot walk into the host")
	check(a.bumps >= 1, "the guest bumps into the host")
	_settle()
	check_eq(host.sync.intents_rejected, 0, "no rollback when both see each other")
	check_eq(host.actor.facing, TDir.RIGHT, "host faces the guest")
	check_eq(host.sync.remote_actor(2).facing, TDir.LEFT, "guest faces the host")
	_converged("host and guest block")
	_teardown()


func _test_previous_cell_blocks() -> void:
	_setup(3, Vector2i(3, 1))
	var a: Peer = _join(2, Vector2i(4, 1))
	var b: Peer = _join(3, Vector2i(4, 2))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_tick(1)
	_stop(a)
	_tick(4)
	var on_host: TActor = host.sync.remote_actor(2)
	check(on_host.is_moving(), "a is mid-step on the authority")
	check(host.world.check_step(host.actor, TDir.RIGHT, TMotion.WALK) & TCollision.ACTOR != 0,
		"the host cannot enter a's previous cell")
	_walk(host, TDir.RIGHT)
	_tick(2)
	var on_b: TActor = b.sync.remote_actor(2)
	check(on_b.is_moving() and on_b.occupies(Vector2i(4, 1)) and on_b.occupies(Vector2i(5, 1)),
		"b's copy of a holds both cells mid-step")
	_walk(b, TDir.UP)
	_tick(2)
	check(b.bumps >= 1, "b bumps into a's previous cell")
	_settle()
	check_eq(host.actor.cell, Vector2i(3, 1), "host stayed out of the previous cell")
	check_eq(b.actor.cell, Vector2i(4, 2), "b stayed out of the previous cell")
	check_eq(host.sync.intents_rejected, 0, "previous-cell blocking needed no rollback")
	_converged("previous cell")
	_teardown()


func _test_claim_guest_wins_over_host() -> void:
	_setup(4, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	var c: Peer = _join(4, Vector2i(10, 1))
	_tick(40)
	_walk(b, TDir.LEFT)
	_tick(1)
	_stop(b)
	_tick(3)
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_settle()
	check_eq(host.sync.remote_actor(3).cell, Vector2i(5, 3), "the intent processed first wins the cell")
	check_eq(host.actor.cell, Vector2i(4, 3), "the host is blocked and stays")
	check_eq(host.actor.facing, TDir.RIGHT, "the host faces the cell it tried")
	check_eq(b.rejects, 0, "the winner is never rolled back")
	_converged("guest wins over host")
	_teardown()


func _test_claim_host_wins_over_guest() -> void:
	_setup(4, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	var c: Peer = _join(4, Vector2i(10, 1))
	_tick(40)
	var bumps_on_c: Array[int] = []
	_count_remote_speed(c, 3, TMotion.IN_PLACE_SLOW, bumps_on_c)
	_walk(b, TDir.LEFT)
	_tick(1)
	_stop(b)
	_tick(2)
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_settle()
	check_eq(host.actor.cell, Vector2i(5, 3), "the host started first and owns the cell")
	check_eq(b.rejects, 1, "the guest is rolled back once")
	check_eq(b.actor.cell, Vector2i(6, 3), "the guest is back on its cell")
	check_eq(b.actor.facing, TDir.LEFT, "the rolled back guest faces where it tried to go")
	check(not b.actor.is_moving() or TMotion.is_in_place(b.actor.motion), "the rolled back guest is not stuck mid-step")
	check(bumps_on_c.size() >= 1, "the others see the loser bump")
	_converged("host wins over guest")
	_walk(b, TDir.UP)
	_tick(1)
	_stop(b)
	_settle()
	check_eq(host.sync.remote_actor(3).cell, Vector2i(6, 2), "the loser walks on normally")
	_converged("loser walks on")
	_teardown()


func _test_claim_guest_against_guest() -> void:
	_setup(5)
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_walk(b, TDir.LEFT)
	_tick(1)
	_stop(a)
	_stop(b)
	_settle()
	check_eq(host.sync.remote_actor(2).cell, Vector2i(5, 3), "the lower peer id wins a same-tick claim")
	check_eq(b.rejects, 1, "the loser is rolled back once")
	check_eq(a.rejects, 0, "the winner is not rolled back")
	check_eq(b.actor.facing, TDir.LEFT, "the loser faces the contested cell")
	_converged("guest against guest")
	_teardown()


func _offline_head_on(cell_a: Vector2i, cell_b: Vector2i) -> Array:
	var w: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(OPEN), 5)
	var pa: TPlayerController = TPlayerController.new()
	var pb: TPlayerController = TPlayerController.new()
	var a: TActor = TActor.new(cell_a, TDir.DOWN)
	var b: TActor = TActor.new(cell_b, TDir.DOWN)
	a.controller = pa
	b.controller = pb
	w.add_actor(a)
	w.add_actor(b)
	w.face(a, TDir.RIGHT)
	w.face(b, TDir.LEFT)
	pa.set_input(TDir.RIGHT, false)
	pb.set_input(TDir.LEFT, false)
	TCoreFixtures.run_ticks(w, 20)
	pa.set_input(TDir.NONE, false)
	pb.set_input(TDir.NONE, false)
	TCoreFixtures.run_ticks(w, 60)
	return [a.cell, a.facing, b.cell, b.facing]


func _test_head_on_adjacent() -> void:
	var offline: Array = _offline_head_on(Vector2i(4, 3), Vector2i(5, 3))
	_setup(4, Vector2i(9, 1))
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(5, 3))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_walk(b, TDir.LEFT)
	_tick(20)
	_settle()
	var net: Array = [host.sync.remote_actor(2).cell, host.sync.remote_actor(2).facing,
		host.sync.remote_actor(3).cell, host.sync.remote_actor(3).facing]
	check_eq(net, offline, "adjacent guests stepping into each other end as offline")
	check_eq(_total_rejects(), 0, "a head-on swap is blocked locally with no rollback")
	_converged("guest head-on")
	_teardown()
	offline = _offline_head_on(Vector2i(6, 3), Vector2i(7, 3))
	_setup(4, Vector2i(6, 3))
	var g: Peer = _join(2, Vector2i(7, 3))
	_tick(40)
	_walk(host, TDir.RIGHT)
	_walk(g, TDir.LEFT)
	_tick(20)
	_settle()
	net = [host.actor.cell, host.actor.facing, host.sync.remote_actor(2).cell, host.sync.remote_actor(2).facing]
	check_eq(net, offline, "host and guest stepping into each other end as offline")
	check_eq(_total_rejects(), 0, "host-guest head-on needs no rollback")
	_converged("host head-on")
	_teardown()


func _test_head_on_walking() -> void:
	for latency: int in [2, 7]:
		_setup(latency, Vector2i(1, 5))
		var a: Peer = _join(2, Vector2i(2, 3))
		var b: Peer = _join(3, Vector2i(13, 3))
		var c: Peer = _join(4, Vector2i(7, 1))
		_tick(50)
		_walk(a, TDir.RIGHT)
		_walk(b, TDir.LEFT)
		var passed: int = 0
		for i: int in 160:
			_tick(1)
			var pa: TActor = host.sync.remote_actor(2)
			var pb: TActor = host.sync.remote_actor(3)
			if pa.cell.x >= pb.cell.x or pa.occupies(pb.cell) or pb.occupies(pa.cell):
				passed += 1
		check_eq(passed, 0, "latency %d: on the authority players walking head-on never meet or pass" % latency)
		_settle(200)
		var ha: TActor = host.sync.remote_actor(2)
		var hb: TActor = host.sync.remote_actor(3)
		check(ha.cell.x < hb.cell.x, "latency %d: a stays left of b" % latency)
		check_eq(hb.cell.x - ha.cell.x, 1, "latency %d: they end face to face" % latency)
		_converged("walking head-on latency %d" % latency)
		_teardown()


func _test_npc_blocks_player() -> void:
	_npc(50, Vector2i(8, 5), TNpcController.FACE)
	_setup(3)
	var a: Peer = _join(2, Vector2i(6, 5))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_tick(50)
	_settle()
	check_eq(a.actor.cell, Vector2i(7, 5), "a walks up to the NPC and stops")
	check(a.bumps >= 1, "a bumps into the NPC")
	check_eq(host.sync.intents_rejected, 0, "a visible NPC needs no rollback")
	_converged("npc blocks player")
	_teardown()


func _test_npc_takes_predicted_cell() -> void:
	_npc(51, Vector2i(7, 6))
	_setup(5)
	var a: Peer = _join(2, Vector2i(5, 6))
	var b: Peer = _join(3, Vector2i(10, 1))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_tick(1)
	_stop(a)
	check_eq(host.world.try_step(host.world.get_actor(51), TDir.LEFT, TMotion.WALK), TCollision.NONE,
		"the NPC claims the cell first on the authority")
	_settle()
	check_eq(a.rejects, 1, "a client cannot walk into an NPC the authority has in the way")
	check_eq(a.actor.cell, Vector2i(5, 6), "a is rolled back")
	check_eq(a.actor.facing, TDir.RIGHT, "a faces the NPC")
	check_eq(a.world.get_actor(51).cell, Vector2i(6, 6), "a's copy of the NPC is where the authority has it")
	_converged("npc takes predicted cell")
	_teardown()


func _test_npc_blocked_by_player() -> void:
	var s: NpcSpec = _npc(52, Vector2i(10, 3), TNpcController.ROUTE)
	s.directions = PackedInt32Array([TDir.UP, TDir.DOWN])
	s.facing = TDir.UP
	_setup(3)
	host.world.get_actor(52).controller.paused = true
	var a: Peer = _join(2, Vector2i(10, 2))
	_tick(40)
	host.world.get_actor(52).controller.paused = false
	_tick(300)
	check_eq(host.world.get_actor(52).cell, Vector2i(10, 3), "the NPC cannot walk into the player on the authority")
	check_eq(a.world.get_actor(52).cell, Vector2i(10, 3), "nor on the client")
	check(a.world.get_actor(52).controller.paused, "the client's NPC copy only follows the authority")
	_converged("npc blocked by player")
	_teardown()


func _test_non_solid_npc() -> void:
	_npc(53, Vector2i(12, 5), TNpcController.FACE, false)
	_setup(3)
	var a: Peer = _join(2, Vector2i(11, 5))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_tick(20)
	_stop(a)
	_settle()
	check_eq(a.actor.cell, Vector2i(13, 5), "a walks through a non-solid NPC")
	check_eq(host.sync.remote_actor(2).cell, Vector2i(13, 5), "the authority agrees")
	check_eq(host.sync.intents_rejected, 0, "no rollback for a non-solid NPC")
	_converged("non-solid npc")
	_teardown()


func _test_npc_walk_area() -> void:
	var s: NpcSpec = _npc(54, Vector2i(12, 2), TNpcController.WANDER)
	s.walk_area = Vector2i(1, 1)
	_setup(3)
	var a: Peer = _join(2, Vector2i(10, 2))
	var b: Peer = _join(3, Vector2i(13, 1))
	_tick(40)
	var outside: int = 0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 900:
		if i % 20 == 0:
			var dirs: PackedInt32Array = [TDir.NONE, TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]
			_walk(a, dirs[rng.randi_range(0, 4)])
		_tick(1)
		for p: Peer in [host, a, b]:
			var n: TActor = p.world.get_actor(54)
			if absi(n.cell.x - 12) > 1 or absi(n.cell.y - 2) > 1:
				outside += 1
	check_eq(outside, 0, "the NPC never leaves its walk area on any peer")
	host.world.get_actor(54).controller.paused = true
	_settle(200)
	_converged("npc walk area")
	_teardown()


func _test_ledge_jump() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(6, 3))
	var b: Peer = _join(3, Vector2i(10, 6))
	_tick(40)
	_walk(a, TDir.DOWN)
	_tick(1)
	_stop(a)
	check_eq(a.actor.motion, TMotion.JUMP_FAR, "a jumps the ledge locally")
	_tick(8)
	var on_b: TActor = b.sync.remote_actor(2)
	check_eq(on_b.motion, TMotion.JUMP_FAR, "b sees the jump")
	_settle()
	for p: Peer in [host, a, b]:
		var occ: Array = p.world.occupants(Vector2i(6, 5))
		check(occ.size() == 1 and occ[0] == _actor_of(p, 2), "the landing cell holds a on peer %d" % p.session.local_peer_id())
		check_eq(p.world.occupants(Vector2i(6, 4)).size(), 0, "the ledge cell is free on peer %d" % p.session.local_peer_id())
		check_eq(p.world.occupants(Vector2i(6, 3)).size(), 0, "the origin is free on peer %d" % p.session.local_peer_id())
	check_eq(host.sync.intents_rejected, 0, "the jump was accepted")
	_converged("ledge jump")
	_teardown()


func _test_ledge_landing_occupied() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(7, 3))
	var b: Peer = _join(3, Vector2i(7, 5))
	_tick(40)
	_walk(a, TDir.DOWN)
	_tick(10)
	_settle()
	check_eq(a.actor.cell, Vector2i(7, 3), "no jump onto an occupied landing cell")
	check(a.bumps >= 1, "a bumps instead")
	check_eq(host.sync.intents_rejected, 0, "blocked locally, no rollback")
	_converged("occupied landing")
	_teardown()


func _test_ledge_landing_taken_on_authority() -> void:
	_setup(4, Vector2i(8, 6))
	var a: Peer = _join(2, Vector2i(8, 3))
	var b: Peer = _join(3, Vector2i(12, 1))
	_tick(40)
	_walk(a, TDir.DOWN)
	_tick(1)
	_stop(a)
	_tick(2)
	_walk(host, TDir.UP)
	_tick(1)
	_stop(host)
	_settle(160)
	check_eq(host.actor.cell, Vector2i(8, 5), "the host took the landing cell first")
	check_eq(a.rejects, 1, "the jump onto a landing the authority has taken is rolled back")
	check_eq(a.actor.cell, Vector2i(8, 3), "a is back above the ledge")
	check_eq(a.actor.facing, TDir.DOWN, "a faces the ledge")
	_converged("landing taken")
	_teardown()


func _test_spawn_avoids_jump_landing() -> void:
	_npc(56, Vector2i(6, 3))
	_setup(2)
	var c: Peer = _join(2, Vector2i(10, 1))
	var d: Peer = _join(3, Vector2i(12, 6))
	d.map_id = "b"
	_tick(40)
	var wb: TWorld = host.sync.room_world("b")
	check(wb != null, "the authority opened room b for d")
	if wb == null:
		_teardown()
		return
	var npc: TActor = wb.get_actor(56)
	check_eq(wb.try_step(npc, TDir.DOWN, TMotion.JUMP_FAR), TCollision.NONE, "the NPC jumps the ledge in room b")
	var landing: Vector2i = Vector2i(6, 5)
	check(wb.jumper_landing_at(landing) == npc, "the landing is reserved during the first half")
	c.world = _make_world()
	c.actor = TActor.new(landing, TDir.DOWN)
	c.actor.id = 100
	c.actor.controller = c.controller
	_add_local(c)
	c.sync.set_local(c.world, "b", c.actor)
	_tick(2)
	var on_host: TActor = host.sync.remote_actor(2)
	check_eq(host.sync.peer_map(2), "b", "c entered room b")
	check(on_host != null and on_host.cell != landing, "a player never spawns on a reserved jump landing")
	check(npc.is_moving() and npc.cell != landing, "the NPC was still in the first half of its jump")
	_tick(60)
	check_eq(npc.cell, landing, "the NPC lands")
	check(on_host != null and on_host.cell != npc.cell, "the NPC and the new player never share a cell")
	check_eq(c.actor.cell, on_host.cell if on_host != null else landing, "c is where the authority spawned it")
	check_eq(c.world.get_actor(56).cell, landing, "c sees the NPC on the landing")
	check_eq(d.sync.remote_actor(2).cell, c.actor.cell, "d sees c where the authority has it")
	_teardown()


func _test_bridge_elevation() -> void:
	_setup(3, Vector2i(4, 9))
	var a: Peer = _join(2, Vector2i(10, 1))
	_tick(40)
	_walk(host, TDir.RIGHT)
	_tick(17)
	_tick(15)
	_stop(host)
	_settle()
	check_eq(host.actor.cell, Vector2i(6, 9), "host stands on the bridge")
	check_eq(host.actor.elevation, 4, "host is on top of the bridge")
	check_eq(a.sync.remote_actor(1).elevation, 4, "a replicated step keeps the bridge elevation")
	var c: Peer = _join(3, Vector2i(6, 8))
	_tick(40)
	check_eq(c.sync.remote_actor(1).elevation, 4, "a late joiner sees the host on top of the bridge")
	check_eq(c.actor.elevation, 3, "the late joiner is on the ground")
	_walk(c, TDir.DOWN)
	_tick(1)
	_stop(c)
	_settle()
	check_eq(c.rejects, 0, "walking under a player on the bridge is not rolled back")
	check_eq(host.sync.remote_actor(3).cell, Vector2i(6, 9), "the authority lets the ground player under the bridge")
	check_eq(c.actor.cell, Vector2i(6, 9), "the client agrees")
	_converged("bridge under")
	var d: Peer = _join(4, Vector2i(7, 9))
	_tick(40)
	check_eq(d.actor.elevation, 4, "d is on the raised path")
	_walk(d, TDir.LEFT)
	_tick(20)
	_settle()
	check_eq(d.actor.cell, Vector2i(7, 9), "a player on the bridge blocks another on the bridge")
	check(d.bumps >= 1, "d bumps")
	check_eq(d.rejects, 0, "same elevation blocks the same on both sides")
	_converged("bridge top")
	_teardown()


func _test_npc_bridge_elevation() -> void:
	_npc(55, Vector2i(7, 9))
	_setup(3)
	var n: TActor = host.world.get_actor(55)
	check_eq(n.elevation, 4, "the NPC starts on the raised path")
	var route: PackedInt32Array = [TDir.LEFT, TDir.LEFT, TDir.LEFT, TDir.LEFT, TDir.LEFT, TDir.DOWN,
		TDir.RIGHT, TDir.RIGHT, TDir.RIGHT, TDir.RIGHT, TDir.UP]
	for i: int in route.size():
		check_eq(host.world.try_step(n, route[i], TMotion.WALK), TCollision.NONE, "NPC route step %d is free" % i)
		_tick(17)
	check_eq(n.cell, Vector2i(6, 9), "the NPC came back under the bridge")
	check_eq(n.elevation, 3, "the NPC is under the bridge on the authority")
	var c: Peer = _join(2, Vector2i(7, 9))
	_tick(40)
	check_eq(c.world.get_actor(55).elevation, 3, "a late joiner sees the NPC under the bridge")
	check_eq(c.actor.elevation, 4, "the late joiner is on the raised path")
	_walk(c, TDir.LEFT)
	_tick(1)
	_stop(c)
	_settle()
	check_eq(c.rejects, 0, "walking over the NPC under the bridge is not rolled back")
	check_eq(c.bumps, 0, "the client does not bump into the NPC under the bridge")
	check_eq(host.sync.remote_actor(2).cell, Vector2i(6, 9), "the authority lets the player over the NPC")
	check_eq(c.actor.cell, Vector2i(6, 9), "the client agrees")
	_converged("npc under bridge")
	_teardown()


func _test_lagging_step_on_bridge() -> void:
	_setup(3, Vector2i(4, 9))
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_tick(30)
	check_eq(host.actor.cell, Vector2i(5, 9), "the host walked onto the bridge")
	check_eq(host.actor.elevation, 4, "the host is on top of the bridge")
	var c: Peer = _join(2, Vector2i(10, 1))
	_tick(40)
	var copy: TActor = c.sync.remote_actor(1)
	check_eq(copy.elevation, 4, "the late joiner sees the host on top of the bridge")
	c.world.place_actor(copy, Vector2i(6, 8))
	check_eq(copy.elevation, 3, "the client's copy is out of place on the ground")
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_tick(4)
	check(copy.is_moving() and copy.motion_from == Vector2i(5, 9), "the lagging copy is put back on the origin and steps")
	check_eq(copy.elevation, 4, "the lagging copy takes the authority's bridge elevation")
	_settle()
	check_eq(host.actor.cell, Vector2i(6, 9), "the host is still on the bridge")
	_converged("lagging step on bridge")
	_teardown()


func _test_swimming_rollback() -> void:
	_setup(4, Vector2i(7, 8))
	var a: Peer = _join(2, Vector2i(5, 8), true)
	var b: Peer = _join(3, Vector2i(12, 1))
	_tick(40)
	check(host.sync.remote_actor(2).swimming, "a swims on the authority")
	check(b.sync.remote_actor(2).swimming, "b sees a swimming")
	_walk(a, TDir.RIGHT)
	_tick(1)
	_stop(a)
	check_eq(a.actor.motion, TMotion.HOP, "a hops out of the water locally")
	check(not a.actor.swimming, "a is on foot locally")
	_tick(2)
	_walk(host, TDir.LEFT)
	_tick(1)
	_stop(host)
	_settle()
	check_eq(a.rejects, 1, "the hop onto a cell the host took is rolled back")
	check_eq(a.actor.cell, Vector2i(5, 8), "a is back in the water")
	check(a.actor.swimming, "a swims again after the rollback")
	_converged("swim rollback")
	_walk(a, TDir.LEFT)
	_tick(1)
	_stop(a)
	_settle()
	check_eq(host.sync.remote_actor(2).cell, Vector2i(4, 8), "a can still swim after the rollback")
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_settle()
	_walk(a, TDir.RIGHT)
	_tick(17)
	_stop(a)
	_tick(1)
	_walk(a, TDir.RIGHT)
	_tick(1)
	_stop(a)
	_settle()
	check_eq(host.sync.remote_actor(2).cell, Vector2i(6, 8), "a leaves the water")
	check(not host.sync.remote_actor(2).swimming, "on foot on the authority")
	check(not b.sync.remote_actor(2).swimming, "on foot for the others")
	_converged("swim out")
	_teardown()


func _test_latency_jitter() -> void:
	for round: int in 2:
		rows = FUZZ
		_setup(3 + round * 3, Vector2i(1, 1), 5 + round * 4)
		var guests: Array[Peer] = [_join(2, Vector2i(8, 1)), _join(3, Vector2i(1, 5)), _join(4, Vector2i(8, 5)),
			_join(5, Vector2i(4, 3))]
		_tick(80)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 1234 + round
		var dirs: PackedInt32Array = [TDir.NONE, TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]
		var host_overlaps: int = 0
		var jumps: Array[int] = []
		host.world.step_started.connect(func(_a: TActor, _from: Vector2i, _dir: int, speed: int) -> void:
			if speed == TMotion.JUMP_FAR:
				jumps.append(speed))
		for i: int in 1200:
			for p: Peer in peers:
				if rng.randi_range(0, 9) == 0:
					_walk(p, dirs[rng.randi_range(0, 4)], rng.randi_range(0, 1) == 1)
			_tick(1)
			var actors: Array[TActor] = host.world.get_actors()
			for x: int in actors.size():
				for y: int in range(x + 1, actors.size()):
					if actors[x].occupies(actors[y].cell) or actors[y].occupies(actors[x].cell):
						host_overlaps += 1
		_settle(240)
		check_eq(host_overlaps, 0, "round %d: players never share a cell on the authority" % round)
		check(_total_rejects() > 0, "round %d: latency and jitter produced rollbacks" % round)
		check(host.sync.intents_accepted > 100, "round %d: players kept moving" % round)
		check(jumps.size() > 0, "round %d: players jumped ledges" % round)
		_converged("jitter round %d" % round)
		_teardown()


func _test_leave_mid_step() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(40)
	_walk(b, TDir.RIGHT)
	_tick(6)
	check(host.sync.remote_actor(3).is_moving(), "b is mid-step on the authority")
	b.session.leave()
	_tick(4)
	check(a.sync.remote_actor(3) != null and a.sync.remote_actor(3).is_moving(), "a still sees b mid-step")
	_tick(10)
	for p: Peer in [host, a]:
		for cell: Vector2i in [Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3)]:
			check_eq(p.world.occupants(cell).size(), 0, "cell %s is released on peer %d" % [str(cell), p.session.local_peer_id()])
	check(a.sync.remote_actor(3) == null, "a dropped b")
	_converged("leave mid-step")
	_walk(a, TDir.RIGHT)
	_tick(60)
	_settle()
	check(host.sync.remote_actor(2).cell.x >= 7, "a walks through the released cells")
	check_eq(a.rejects, 0, "no ghost blocks a")
	_converged("after leave")
	_teardown()


func _test_drop_mid_step() -> void:
	_setup(3)
	host.session.peer_timeout_ticks = 90
	var a: Peer = _join(2, Vector2i(3, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(40)
	_walk(b, TDir.RIGHT)
	_tick(6)
	hub.drop(3)
	_tick(150)
	check(host.sync.remote_actor(3) == null, "the authority dropped the silent player")
	check(a.sync.remote_actor(3) == null, "the others dropped it too")
	for p: Peer in [host, a]:
		for cell: Vector2i in [Vector2i(6, 3), Vector2i(7, 3)]:
			check_eq(p.world.occupants(cell).size(), 0, "cell %s is released on peer %d after a drop" % [str(cell), p.session.local_peer_id()])
	peers.erase(b)
	_converged("drop mid-step")
	_release(b)
	_teardown()


func _no_slow_bumps(group: Array[Peer], peer_ids: Array[int]) -> Array[int]:
	var log: Array[int] = []
	for p: Peer in group:
		for id: int in peer_ids:
			if id != p.session.local_peer_id():
				_count_remote_speed(p, id, TMotion.IN_PLACE_SLOW, log)
	return log


func _test_pass_same_cell() -> void:
	pass_through = true
	_setup(5)
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(6, 3))
	_tick(40)
	check(host.world.players_pass_through and a.world.players_pass_through and b.world.players_pass_through,
		"pass-through is on in every world")
	var seen: Array[int] = _no_slow_bumps([host, a, b], [2, 3])
	_walk(a, TDir.RIGHT)
	_walk(b, TDir.LEFT)
	_tick(1)
	_stop(a)
	_stop(b)
	_settle()
	var target: Vector2i = Vector2i(5, 3)
	for p: Peer in [host, a, b]:
		var id: int = p.session.local_peer_id()
		check(_actor_of(p, 2).cell == target and _actor_of(p, 3).cell == target, "same cell: both players on it on peer %d" % id)
		var occ: Array = p.world.occupants(target)
		check(occ.size() == 2 and occ.has(_actor_of(p, 2)) and occ.has(_actor_of(p, 3)), "same cell: both listed on peer %d" % id)
	check_eq(_total_rejects(), 0, "same cell: no rollback")
	check_eq(a.bumps + b.bumps, 0, "same cell: nobody bumps locally")
	check_eq(seen.size(), 0, "same cell: no bump is replicated")
	check_eq(host.sync.intents_rejected, 0, "same cell: the authority accepts both")
	_converged("pass same cell")
	_walk(a, TDir.UP)
	_tick(1)
	_stop(a)
	_settle()
	check_eq(host.sync.remote_actor(2).cell, Vector2i(5, 2), "the stacked player walks off")
	for p: Peer in [host, a, b]:
		check_eq(p.world.occupants(target), [_actor_of(p, 3)], "the other stays listed on peer %d" % p.session.local_peer_id())
	_converged("pass same cell, one walks off")
	_teardown()
	pass_through = true
	_setup(4, Vector2i(4, 3))
	var g: Peer = _join(2, Vector2i(6, 3))
	_tick(40)
	_walk(g, TDir.LEFT)
	_tick(1)
	_stop(g)
	_tick(2)
	_walk(host, TDir.RIGHT)
	_tick(1)
	_stop(host)
	_settle()
	check(host.actor.cell == target and host.sync.remote_actor(2).cell == target, "host and guest claim the same cell and both get it")
	check_eq(_total_rejects() + host.bumps + g.bumps, 0, "host and guest: no rollback and no bump")
	_converged("pass host and guest same cell")
	_teardown()


func _test_pass_head_on() -> void:
	pass_through = true
	_setup(4, Vector2i(9, 1))
	var a: Peer = _join(2, Vector2i(4, 3))
	var b: Peer = _join(3, Vector2i(5, 3))
	_tick(40)
	var seen: Array[int] = _no_slow_bumps([host, a, b], [2, 3])
	_walk(a, TDir.RIGHT)
	_walk(b, TDir.LEFT)
	_tick(16)
	_settle()
	check_eq(host.sync.remote_actor(2).cell, Vector2i(5, 3), "head-on: a passes through b")
	check_eq(host.sync.remote_actor(3).cell, Vector2i(4, 3), "head-on: b passes through a")
	check_eq(_total_rejects() + a.bumps + b.bumps + seen.size(), 0, "head-on: no rollback and no bump")
	_converged("pass head-on")
	_teardown()
	for latency: int in [2, 7]:
		pass_through = true
		_setup(latency, Vector2i(1, 5))
		var c: Peer = _join(2, Vector2i(2, 3))
		var d: Peer = _join(3, Vector2i(13, 3))
		_tick(50)
		_walk(c, TDir.RIGHT)
		_walk(d, TDir.LEFT)
		_tick(11 * 16)
		_settle(120)
		check_eq(host.sync.remote_actor(2).cell, Vector2i(13, 3), "latency %d: c walks through d to the far side" % latency)
		check_eq(host.sync.remote_actor(3).cell, Vector2i(2, 3), "latency %d: d walks through c to the far side" % latency)
		check_eq(_total_rejects(), 0, "latency %d: walking through needs no rollback" % latency)
		_converged("pass walking head-on latency %d" % latency)
		_teardown()


func _test_pass_npc_still_blocked() -> void:
	pass_through = true
	_npc(50, Vector2i(8, 5), TNpcController.FACE)
	var s: NpcSpec = _npc(52, Vector2i(10, 3), TNpcController.ROUTE)
	s.directions = PackedInt32Array([TDir.UP, TDir.DOWN])
	s.facing = TDir.UP
	_setup(3, Vector2i(11, 2))
	host.world.get_actor(52).controller.paused = true
	var a: Peer = _join(2, Vector2i(6, 5))
	var b: Peer = _join(3, Vector2i(10, 2))
	_tick(40)
	_walk(a, TDir.RIGHT)
	_tick(50)
	_settle()
	check_eq(a.actor.cell, Vector2i(7, 5), "an NPC still blocks a player")
	check(a.bumps >= 1, "the player bumps into the NPC")
	check_eq(host.sync.intents_rejected, 0, "a visible NPC needs no rollback")
	_walk(host, TDir.LEFT)
	_tick(1)
	_stop(host)
	_settle()
	check_eq(host.actor.cell, Vector2i(10, 2), "the host stacks on b")
	host.world.get_actor(52).controller.paused = false
	_tick(300)
	for p: Peer in [host, a, b]:
		check_eq(p.world.get_actor(52).cell, Vector2i(10, 3), "a stack of players blocks the NPC on peer %d" % p.session.local_peer_id())
	_converged("pass npc blocked")
	_teardown()


func _stack_two(a: Peer, b: Peer, cell: Vector2i) -> void:
	var from: Vector2i = b.actor.cell
	_walk(b, TDir.from_vector(cell - from))
	_tick(1)
	_stop(b)
	_settle()
	check_eq(host.sync.remote_actor(3).cell, cell, "b stacks on a")
	check_eq(host.sync.remote_actor(2).cell, cell, "a is under b")


func _test_pass_disconnect_stacked() -> void:
	for drop: bool in [false, true]:
		pass_through = true
		_npc(57, Vector2i(5, 2), TNpcController.FACE)
		_setup(3)
		if drop:
			host.session.peer_timeout_ticks = 90
		var a: Peer = _join(2, Vector2i(5, 3))
		var b: Peer = _join(3, Vector2i(6, 3))
		var c: Peer = _join(4, Vector2i(10, 1))
		_tick(40)
		var cell: Vector2i = Vector2i(5, 3)
		_stack_two(a, b, cell)
		var label: String = "drop" if drop else "leave"
		if drop:
			hub.drop(3)
			_tick(150)
			peers.erase(b)
		else:
			b.session.leave()
			_tick(20)
		for p: Peer in [host, a, c]:
			var id: int = p.session.local_peer_id()
			check(p.sync.remote_actor(3) == null, "%s: peer %d dropped b" % [label, id])
			check_eq(p.world.occupants(cell), [_actor_of(p, 2)], "%s: a keeps its occupancy on peer %d" % [label, id])
			var npc: TActor = p.world.get_actor(57)
			check_eq(p.world.check_move(npc, TDir.DOWN) & TCollision.ACTOR, TCollision.ACTOR, "%s: the NPC still sees a on peer %d" % [label, id])
		_converged("%s stacked" % label)
		if drop:
			_release(b)
		_teardown()


func _test_pass_adopts_host_value() -> void:
	for host_value: bool in [true, false]:
		pass_through = host_value
		_setup(3, Vector2i(4, 3))
		pass_through = not host_value
		var a: Peer = _join(2, Vector2i(5, 3))
		var label: String = "host %s" % ("on" if host_value else "off")
		check_eq(a.world.players_pass_through, true, "%s: the client's world starts with its own default" % label)
		a.world.players_pass_through = not host_value
		_tick(40)
		check_eq(a.session.players_pass_through, host_value, "%s: the client adopts the host's value" % label)
		check_eq(a.world.players_pass_through, host_value, "%s: the client's world follows the host" % label)
		check_eq(host.world.players_pass_through, host_value, "%s: the host's world uses its own value" % label)
		_walk(a, TDir.LEFT)
		_tick(1)
		_stop(a)
		_settle()
		check_eq(a.actor.cell, Vector2i(4, 3) if host_value else Vector2i(5, 3), "%s: the client walks as the host rules" % label)
		check_eq(a.rejects, 0, "%s: prediction matches validation, no rollback" % label)
		_converged("adopt %s" % label)
		a.session.leave()
		_tick(5)
		check_eq(a.world.players_pass_through, not host_value, "%s: leaving restores the client's own value" % label)
		_teardown()


func _test_spawn_legal_cells() -> void:
	rows = SPAWN
	_npc(60, Vector2i(4, 2))
	_setup(2, Vector2i(7, 4))
	var a: Peer = _join(2, Vector2i(4, 2))
	_tick(40)
	var cell: Vector2i = host.sync.remote_actor(2).cell
	check_eq(cell, Vector2i(2, 4), "the spawn skips water, the ledge, walls and the raised level")
	var g: TMapGrid = host.world.grid
	check(not g.is_water(cell) and not g.is_blocked(cell) and TBehavior.ledge_dir(g.behavior_at(cell)) == TDir.NONE,
		"the spawn cell is plain ground")
	check_eq(a.actor.cell, cell, "the client is placed there too")
	var w: Peer = _join(3, Vector2i(4, 2), true)
	_tick(40)
	var wc: Vector2i = host.sync.remote_actor(3).cell
	check(g.is_water(wc), "a swimmer may spawn on water (%s)" % str(wc))
	check(host.sync.remote_actor(3).swimming, "and keeps swimming there")
	check(w.actor.swimming and w.actor.cell == wc, "the swimmer agrees")
	var l: Peer = _join(4, Vector2i(4, 1))
	_tick(40)
	var lc: Vector2i = host.sync.remote_actor(4).cell
	check(TBehavior.ledge_dir(g.behavior_at(lc)) == TDir.NONE and not g.is_water(lc), "a claim on a ledge never spawns on a ledge or water (%s)" % str(lc))
	check(not host.world.is_elevation_mismatch(3, lc), "the spawn keeps the ground level (%s)" % str(lc))
	var q: Peer = _join(5, Vector2i(4, 3))
	_tick(40)
	var qc: Vector2i = host.sync.remote_actor(5).cell
	check_eq(qc, Vector2i(4, 3), "a claim on the raised level is kept")
	check_eq(host.sync.remote_actor(5).elevation, 4, "at its level")
	_converged("legal spawns")
	_teardown()


func _test_spawn_prefers_cell_without_players() -> void:
	for value: bool in [true, false]:
		pass_through = value
		_setup(2, Vector2i(5, 3))
		host.sync.spawn_search_radius = 1
		var a: Peer = _join(2, Vector2i(5, 3))
		_tick(40)
		var label: String = "on" if value else "off"
		var ac: Vector2i = host.sync.remote_actor(2).cell
		check(ac != Vector2i(5, 3) and maxi(absi(ac.x - 5), absi(ac.y - 3)) == 1, "%s: a cell without a player is preferred" % label)
		host.sync.spawn_search_radius = 0
		var refused: Array[String] = []
		var b: Peer = _join(3, Vector2i(5, 3))
		b.sync.enter_failed.connect(func(_m: String, r: String) -> void: refused.append(r))
		_tick(40)
		if value:
			check_eq(host.sync.remote_actor(3).cell if host.sync.remote_actor(3) != null else Vector2i(-1, -1), Vector2i(5, 3),
				"on: with nothing else free the player spawns on another player")
			check_eq(b.actor.cell, Vector2i(5, 3), "on: the client agrees")
		else:
			check(host.sync.remote_actor(3) == null and refused.size() == 1, "off: a player-occupied cell is never a spawn")
		_teardown()
	pass_through = true
	_npc(62, Vector2i(5, 3))
	_setup(2, Vector2i(10, 1))
	host.sync.spawn_search_radius = 0
	var refused2: Array[String] = []
	var c: Peer = _join(2, Vector2i(5, 3))
	c.sync.enter_failed.connect(func(_m: String, r: String) -> void: refused2.append(r))
	_tick(40)
	check(host.sync.remote_actor(2) == null and refused2.size() == 1, "on: an NPC's cell is never a spawn")
	_teardown()


func _test_pass_latency_jitter() -> void:
	for round: int in 2:
		pass_through = true
		rows = FUZZ
		var n1: NpcSpec = _npc(70, Vector2i(5, 1), TNpcController.WANDER)
		n1.walk_area = Vector2i(2, 1)
		var n2: NpcSpec = _npc(71, Vector2i(3, 5), TNpcController.WANDER)
		n2.walk_area = Vector2i(2, 0)
		_setup(3 + round * 3, Vector2i(1, 1), 5 + round * 4)
		var guests: Array[Peer] = [_join(2, Vector2i(8, 1)), _join(3, Vector2i(1, 5)), _join(4, Vector2i(8, 5)),
			_join(5, Vector2i(4, 3))]
		_tick(80)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 4321 + round
		var dirs: PackedInt32Array = [TDir.NONE, TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]
		var npc_overlaps: int = 0
		var player_overlaps: int = 0
		var jumps: Array[int] = []
		host.world.step_started.connect(func(_a: TActor, _from: Vector2i, _dir: int, speed: int) -> void:
			if speed == TMotion.JUMP_FAR:
				jumps.append(speed))
		for i: int in 1200:
			for p: Peer in peers:
				if rng.randi_range(0, 9) == 0:
					_walk(p, dirs[rng.randi_range(0, 4)], rng.randi_range(0, 1) == 1)
			_tick(1)
			var actors: Array[TActor] = host.world.get_actors()
			for x: int in actors.size():
				for y: int in range(x + 1, actors.size()):
					var ax: TActor = actors[x]
					var ay: TActor = actors[y]
					if ax.occupies(ay.cell) or ay.occupies(ax.cell):
						if ax.is_player and ay.is_player:
							player_overlaps += 1
						else:
							npc_overlaps += 1
		for id: int in [70, 71]:
			host.world.get_actor(id).controller.paused = true
		_settle(240)
		check_eq(npc_overlaps, 0, "pass round %d: an NPC never shares a cell with anyone on the authority" % round)
		check(player_overlaps > 0, "pass round %d: players walked through each other (%d)" % [round, player_overlaps])
		check(host.sync.intents_accepted > 100, "pass round %d: players kept moving" % round)
		check(jumps.size() > 0, "pass round %d: players jumped ledges" % round)
		_converged("pass jitter round %d" % round)
		_teardown()
