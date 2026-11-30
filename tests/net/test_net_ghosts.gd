extends TTest
## Each player plays their own game (`TesseraNetwork.separate_games`: `TNetWorldSync.ghost_players`
## on, `replicate_npcs` off): the other players are ghosts (`TActor.ghost`) on every world, the
## authority checks their steps against the map only, each game's characters are its own (not
## moved by the host, not blocked by ghosts), and a ghost hides nothing from a trainer.

const ROWS: PackedStringArray = [
	"##########",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"##########",
]
const GAME: String = "net_ghosts"
const NPC_ID: int = 7


class Peer:
	extends RefCounted
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController
	var rejects: int = 0

	func on_reject(_cell: Vector2i, _flags: int) -> void:
		rejects += 1


var hub: TNetLoopback
var peers: Array[Peer] = []


func run() -> void:
	_test_ghost_rule()
	_test_steps_through_the_hosts_characters()
	_test_characters_are_each_games_own()
	_test_sight()


func _test_ghost_rule() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	var npc: TActor = TActor.new(Vector2i(3, 1), TDir.DOWN)
	var ghost: TActor = TActor.new(Vector2i(2, 1), TDir.RIGHT)
	ghost.is_player = true
	ghost.ghost = true
	world.players_pass_through = false
	world.add_actor(npc)
	world.add_actor(ghost)
	check(world.passes_through(ghost, npc) and world.passes_through(npc, ghost), "a ghost passes through characters and they through it")
	check_eq(world.try_step(ghost, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "a ghost walks into a character's cell")
	world.tick()
	var plain: TActor = TActor.new(Vector2i(4, 1), TDir.LEFT)
	world.add_actor(plain)
	check(world.try_step(plain, TDir.LEFT, TMotion.WALK) != TCollision.NONE, "characters still block each other")


func _test_steps_through_the_hosts_characters() -> void:
	_setup()
	var host: Peer = peers[0]
	_add_npc(host.world, Vector2i(3, 2))
	var guest: Peer = _join(2, Vector2i(1, 2))
	_tick(60)
	check(guest.session.is_online(), "the guest is online")
	var on_host: TActor = host.sync.remote_actor(guest.session.local_peer_id())
	var on_guest: TActor = guest.sync.remote_actor(TNetSession.AUTHORITY)
	check(on_host != null and on_host.ghost, "the guest is a ghost on the host")
	check(on_guest != null and on_guest.ghost, "the host is a ghost on the guest")
	check(not host.actor.ghost and not guest.actor.ghost, "each game's own player is not")
	for i: int in 3:
		guest.world.face(guest.actor, TDir.RIGHT)
		guest.controller.set_input(TDir.RIGHT, false)
		_tick(20)
	guest.controller.set_input(TDir.NONE, false)
	_tick(60)
	check(guest.actor.cell.y == 2 and guest.actor.cell.x > 3, "the guest walks over the cell of a character only the host has (%s)" % guest.actor.cell)
	check_eq(guest.rejects, 0, "and the host accepts every step")
	check_eq(on_host.cell if on_host != null else Vector2i(-1, -1), guest.actor.cell, "the host sees it there")
	_teardown()


func _test_characters_are_each_games_own() -> void:
	_setup()
	var host: Peer = peers[0]
	var npc_host: TActor = _add_npc(host.world, Vector2i(6, 3))
	var guest: Peer = _join(2, Vector2i(1, 1))
	var npc_guest: TActor = _add_npc(guest.world, Vector2i(6, 3))
	_tick(60)
	host.world.try_step(npc_host, TDir.UP, TMotion.WALK)
	_tick(30)
	check_eq(npc_host.cell, Vector2i(6, 2), "the host moves its character")
	check_eq(npc_guest.cell, Vector2i(6, 3), "the guest's copy stays where its own game has it")
	var ghost: TActor = guest.sync.remote_actor(TNetSession.AUTHORITY)
	guest.world.place_actor(ghost, Vector2i(5, 3), TDir.DOWN)
	check_eq(guest.world.try_step(npc_guest, TDir.LEFT, TMotion.WALK), TCollision.NONE, "a character walks into the cell where a ghost stands")
	_teardown()


func _test_sight() -> void:
	var world: TWorld = TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	var trainer: TActor = TActor.new(Vector2i(1, 1), TDir.RIGHT)
	world.add_actor(trainer)
	var ghost: TActor = TActor.new(Vector2i(3, 1), TDir.DOWN)
	ghost.is_player = true
	ghost.ghost = true
	world.add_actor(ghost)
	check(TBw2Trainers.sees(world, trainer, Vector2i(5, 1), 5), "a ghost in between hides nothing from a trainer")
	var pokemon: TActor = TActor.new(Vector2i(2, 1), TDir.RIGHT)
	pokemon.follower = true
	world.add_actor(pokemon)
	check(TBw2Trainers.sees(world, trainer, Vector2i(5, 1), 5), "nor does the Pokémon walking behind a player")
	var npc: TActor = TActor.new(Vector2i(4, 1), TDir.DOWN)
	world.add_actor(npc)
	check(not TBw2Trainers.sees(world, trainer, Vector2i(5, 1), 5), "a character in between still does")


func _setup() -> void:
	hub = TNetLoopback.new()
	hub.latency = 2
	peers.clear()
	var host: Peer = _make_peer(Vector2i(1, 4))
	host.session.host(hub.create_server())
	host.sync.map_loader = func(_id: String) -> TWorld: return TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	host.sync.set_local(host.world, "a", host.actor)


func _teardown() -> void:
	for p: Peer in peers:
		p.session.leave()
	peers.clear()


func _make_peer(cell: Vector2i) -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = GAME
	p.sync = TNetWorldSync.new(p.session)
	p.sync.replicate_npcs = false
	p.sync.ghost_players = true
	p.sync.local_rejected.connect(p.on_reject)
	p.world = TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	p.world.players_pass_through = false
	p.controller = TPlayerController.new()
	p.actor = TActor.new(cell, TDir.DOWN)
	p.actor.id = 100
	p.actor.controller = p.controller
	p.actor.previous_cell = cell
	p.actor.home_cell = cell
	p.world.add_actor(p.actor)
	peers.append(p)
	return p


func _join(peer_id: int, cell: Vector2i) -> Peer:
	var p: Peer = _make_peer(cell)
	p.session.started.connect(func() -> void: p.sync.set_local(p.world, "a", p.actor))
	p.session.join(hub.create_client(peer_id))
	return p


func _add_npc(world: TWorld, cell: Vector2i) -> TActor:
	var npc: TActor = TActor.new(cell, TDir.DOWN)
	npc.id = NPC_ID
	world.add_actor(npc)
	return npc


func _tick(n: int) -> void:
	for i: int in n:
		hub.advance()
		for p: Peer in peers:
			if p.session.is_active():
				p.session.poll()
			p.sync.pre_tick()
			p.world.tick()
