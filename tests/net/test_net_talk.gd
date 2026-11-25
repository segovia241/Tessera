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
const GAME: String = "net_talk_test"
const NPC_ID: int = 50
const FAR_ID: int = 51


class Stepper:
	extends TController
	var dirs: PackedInt32Array = PackedInt32Array()
	var index: int = 0
	var go: bool = false

	func _init(p_dirs: PackedInt32Array = PackedInt32Array()) -> void:
		dirs = p_dirs

	func update(world: TWorld, actor: TActor) -> void:
		if not go or actor.is_moving() or index >= dirs.size():
			return
		if world.try_step(actor, dirs[index], TMotion.WALK) == TCollision.NONE:
			index += 1


class Peer:
	extends RefCounted
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController
	var started: Array[TTalkSession] = []
	var ended: Array[TTalkSession] = []

	func on_started(s: TTalkSession) -> void:
		started.append(s)

	func on_ended(s: TTalkSession) -> void:
		ended.append(s)

	func npc() -> TActor:
		return world.get_actor(NPC_ID)

	func talks() -> TTalk:
		return world.get_talks()


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer


func run() -> void:
	_test_client_talk_turns_and_pauses_on_authority()
	_test_mid_step_target()
	_test_two_clients_same_npc()
	_test_refused_out_of_reach()
	_test_leaving_mid_talk()
	_test_host_talk_and_offline_rules()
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


func _make_peer(npc_dirs: PackedInt32Array) -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = GAME
	p.session.players_pass_through = false
	p.sync = TNetWorldSync.new(p.session)
	p.world = _make_world()
	var n: TActor = TActor.new(Vector2i(5, 3), TDir.DOWN)
	n.id = NPC_ID
	n.controller = Stepper.new(npc_dirs)
	p.world.add_actor(n)
	var far: TActor = TActor.new(Vector2i(10, 5), TDir.DOWN)
	far.id = FAR_ID
	far.controller = Stepper.new()
	p.world.add_actor(far)
	p.controller = TPlayerController.new()
	p.actor = TActor.new(Vector2i(1, 1), TDir.DOWN)
	p.actor.id = 100
	p.actor.controller = p.controller
	p.talks().started.connect(p.on_started)
	p.talks().ended.connect(p.on_ended)
	peers.append(p)
	return p


func _add_local(p: Peer, cell: Vector2i, facing: int) -> void:
	p.actor.cell = cell
	p.actor.previous_cell = cell
	p.actor.home_cell = cell
	p.actor.facing = facing
	p.actor.movement_dir = facing
	p.world.add_actor(p.actor)


func _setup(latency: int, npc_dirs: PackedInt32Array = PackedInt32Array()) -> void:
	_teardown()
	hub = TNetLoopback.new()
	hub.latency = latency
	host = _make_peer(npc_dirs)
	host.session.host(hub.create_server())
	host.sync.map_loader = func(_id: String) -> TWorld: return _make_world()
	_add_local(host, Vector2i(1, 1), TDir.DOWN)
	host.sync.set_local(host.world, "a", host.actor)


func _join(peer_id: int, cell: Vector2i, facing: int, npc_dirs: PackedInt32Array = PackedInt32Array()) -> Peer:
	var p: Peer = _make_peer(npc_dirs)
	_add_local(p, cell, facing)
	p.session.started.connect(func() -> void: p.sync.set_local(p.world, "a", p.actor))
	p.session.join(hub.create_client(peer_id))
	return p


func _tick(n: int = 1) -> void:
	for i: int in n:
		hub.advance()
		for p: Peer in peers:
			if p.session.is_active():
				p.session.poll()
			p.sync.pre_tick()
			p.world.tick()


func _host_session(peer_id: int) -> TTalkSession:
	var remote: TActor = host.sync.remote_actor(peer_id)
	return host.talks().session_for(remote) if remote != null else null


func _test_client_talk_turns_and_pauses_on_authority() -> void:
	_setup(3)
	var a: Peer = _join(2, Vector2i(4, 3), TDir.RIGHT)
	var b: Peer = _join(3, Vector2i(8, 1), TDir.DOWN)
	_tick(30)
	check(not host.talks().pause_all and not a.talks().pause_all, "online worlds pause only the target")
	var target: TActor = a.world.interact(a.actor)
	check_eq(target, a.npc(), "the client finds the NPC copy in front")
	var bytes: int = a.session.bytes_sent
	var packets: int = a.session.packets_sent
	var s: TTalkSession = a.talks().begin(a.actor, target)
	check(s != null and s.remote and s.is_waiting(), "a client session waits for the authority")
	check_eq(a.session.packets_sent - packets, 1, "one packet asks to talk")
	check_eq(a.session.bytes_sent - bytes, TNetWorldSync.SIZE_TALK, "a talk request is 8 bytes")
	check(a.controller.is_locked(), "the client player is locked at once")
	_tick(20)
	var hs: TTalkSession = _host_session(2)
	check(hs != null and hs.is_active() and hs.peer == 2, "the authority runs the talk for peer 2")
	check(host.npc().controller.paused, "the authority pauses the NPC")
	check(not host.world.get_actor(FAR_ID).controller.paused, "and only that NPC")
	check_eq(host.npc().facing, TDir.LEFT, "the authority turns the NPC toward the talker")
	check_eq(a.npc().facing, TDir.LEFT, "the talker sees it turn")
	check_eq(b.npc().facing, TDir.LEFT, "so does everyone else")
	check(s.is_active() and a.started.size() == 1, "the client session starts after the authority's answer")
	check_eq(host.started.size(), 1, "the authority's TTalk started a peer session")
	check(b.started.is_empty() and b.talks().sessions().is_empty(), "other clients run no session")
	a.talks().end(s)
	check(not a.controller.is_locked(), "ending frees the client player")
	_tick(20)
	check_eq(_host_session(2), null, "the authority ends its session")
	check(not host.npc().controller.paused, "and resumes the NPC")
	check(a.npc().controller.paused, "client copies stay driven by the authority")
	check_eq(a.ended.size(), 1, "the client saw one end")


func _test_mid_step_target() -> void:
	_setup(3, PackedInt32Array([TDir.LEFT, TDir.UP]))
	var a: Peer = _join(2, Vector2i(3, 3), TDir.RIGHT, PackedInt32Array([TDir.LEFT, TDir.UP]))
	_tick(30)
	(host.npc().controller as Stepper).go = true
	_tick(1)
	check(host.npc().is_moving() and host.npc().cell == Vector2i(4, 3), "the authority NPC steps toward the talker")
	var s: TTalkSession = a.talks().begin(a.actor, a.npc())
	_tick(6)
	var hs: TTalkSession = _host_session(2)
	check(hs != null and hs.is_waiting(), "the authority waits for the NPC's step")
	check(s.is_waiting(), "the client is still waiting")
	_tick(30)
	check(hs.is_active() and s.is_active(), "both start once the step ends")
	check_eq(host.npc().cell, Vector2i(4, 3), "the NPC stops after its step")
	check_eq(host.npc().facing, TDir.LEFT, "and faces the talker")
	check(a.npc().cell == Vector2i(4, 3) and a.npc().facing == TDir.LEFT, "the client copy agrees")
	_tick(40)
	check_eq(host.npc().cell, Vector2i(4, 3), "the paused NPC takes no further step")
	a.talks().end(s)
	_tick(40)
	check_eq(host.npc().cell, Vector2i(4, 2), "it resumes its route after the talk")
	check_eq(a.npc().cell, Vector2i(4, 2), "on every peer")


func _test_two_clients_same_npc() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(4, 3), TDir.RIGHT)
	var b: Peer = _join(3, Vector2i(5, 2), TDir.DOWN)
	_tick(30)
	var sa: TTalkSession = a.talks().begin(a.actor, a.npc())
	_tick(10)
	check_eq(host.npc().facing, TDir.LEFT, "the NPC faces the first talker")
	var sb: TTalkSession = b.talks().begin(b.actor, b.npc())
	_tick(10)
	check(sa.is_active() and sb.is_active(), "both players talk to the same NPC")
	check_eq(host.npc().facing, TDir.UP, "the NPC faces the latest talker")
	check(a.npc().facing == TDir.UP and b.npc().facing == TDir.UP, "every peer agrees")
	a.talks().end(sa)
	_tick(10)
	check(host.npc().controller.paused, "the NPC stays paused while one talk remains")
	check(sb.is_active(), "the other talk goes on")
	b.talks().end(sb)
	_tick(10)
	check(not host.npc().controller.paused, "resumed after the last talk ends")
	check(host.talks().sessions().is_empty(), "no session left on the authority")


func _test_refused_out_of_reach() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(4, 3), TDir.RIGHT)
	_tick(30)
	var s: TTalkSession = a.talks().begin(a.actor, a.world.get_actor(FAR_ID))
	check(s != null and s.is_waiting(), "the client asks")
	_tick(10)
	check(s.is_ended() and s.refused, "the authority refuses a target out of reach")
	check(a.started.is_empty(), "the refused talk never started")
	check(not a.controller.is_locked(), "and the player is free")
	check(host.talks().sessions().is_empty(), "the authority holds nothing")
	check(not host.world.get_actor(FAR_ID).controller.paused, "nor pauses the far NPC")


func _test_leaving_mid_talk() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(4, 3), TDir.RIGHT)
	_tick(30)
	var s: TTalkSession = a.talks().begin(a.actor, a.npc())
	_tick(10)
	check(host.npc().controller.paused and s.is_active(), "talking")
	a.session.leave()
	_tick(10)
	check(host.talks().sessions().is_empty(), "a player leaving ends its talk on the authority")
	check(not host.npc().controller.paused, "and the NPC resumes")
	check(s.is_active() and not s.remote, "offline, the client keeps its talk locally")
	check(a.npc().controller.paused and a.npc().facing == TDir.LEFT, "and holds its own NPC")
	check(a.talks().pause_all, "with its offline rule back")
	a.talks().end(s)
	check(not a.npc().controller.paused, "then resumes it")


func _test_host_talk_and_offline_rules() -> void:
	_setup(2)
	var a: Peer = _join(2, Vector2i(8, 1), TDir.DOWN)
	_tick(30)
	host.world.place_actor(host.actor, Vector2i(5, 2), TDir.DOWN)
	_tick(5)
	var s: TTalkSession = host.talks().begin(host.actor, host.npc())
	check(s != null and s.is_active() and not s.remote, "the host talks locally")
	check_eq(host.npc().facing, TDir.UP, "the NPC turns toward the host")
	check(not host.world.get_actor(FAR_ID).controller.paused, "online the host pauses only the target")
	_tick(10)
	check_eq(a.npc().facing, TDir.UP, "clients see the turn")
	check(a.talks().sessions().is_empty(), "clients run no session for the host's talk")
	host.talks().end(s)
	host.session.leave()
	_tick(10)
	check(host.talks().pause_all, "the host gets pause_all back offline")
	var off: TTalkSession = host.talks().begin(host.actor, host.npc())
	check(host.world.get_actor(FAR_ID).controller.paused, "offline every NPC pauses again")
	host.talks().end(off)
