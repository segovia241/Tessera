extends TTest

const OPEN: PackedStringArray = [
	".......",
	".......",
	".......",
	".......",
	".......",
]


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


class FakeInput:
	extends TInputSource
	var dir: int = TDir.NONE
	var press: bool = false

	func direction() -> int:
		return dir

	func interact_pressed() -> bool:
		var p: bool = press
		press = false
		return p


class Log:
	extends RefCounted
	var started: Array[TTalkSession] = []
	var ended: Array[TTalkSession] = []
	var requests: Array = []

	func watch(talks: TTalk) -> void:
		talks.started.connect(func(s: TTalkSession) -> void: started.append(s))
		talks.ended.connect(func(s: TTalkSession) -> void: ended.append(s))

	func request(s: TTalkSession, begin: bool) -> void:
		requests.append([s, begin])


func run() -> void:
	_test_idle_target_turns_and_pauses_all()
	_test_waits_for_target_step()
	_test_walking_away_is_not_found()
	_test_counter_reach()
	_test_no_turn_flag()
	_test_target_only()
	_test_foreign_pause_kept()
	_test_two_talkers()
	_test_removed_actors_end()
	_test_begin_rules()
	_test_remote_mode()
	_test_face_talker_explicit()
	await _test_map_nodes()
	_test_actor_export()


func _world(rows: PackedStringArray = OPEN) -> TWorld:
	return TWorld.new(TCoreFixtures.grid_from_rows(rows))


func _player(world: TWorld, cell: Vector2i, facing: int) -> TActor:
	var p: TActor = TActor.new(cell, facing)
	p.is_player = true
	p.controller = TPlayerController.new()
	world.add_actor(p)
	return p


func _npc(world: TWorld, cell: Vector2i, facing: int, dirs: PackedInt32Array = PackedInt32Array()) -> TActor:
	var n: TActor = TActor.new(cell, facing)
	n.controller = Stepper.new(dirs)
	world.add_actor(n)
	return n


func _test_idle_target_turns_and_pauses_all() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	var other: TActor = _npc(world, Vector2i(5, 4), TDir.DOWN)
	var talks: TTalk = world.get_talks()
	check(talks == world.get_talks(), "one TTalk per world")
	var log: Log = Log.new()
	log.watch(talks)
	var target: TActor = world.interact(player)
	check_eq(target, npc, "interact finds the NPC in front")
	var s: TTalkSession = talks.begin(player, target)
	check(s != null and s.is_active(), "an idle target is ready at once")
	check_eq(log.started.size(), 1, "started fires once")
	check_eq(npc.facing, TDir.LEFT, "the target faces the talker (ActorSetEyeToEye: opposite of the talker's facing)")
	check(npc.controller.paused and other.controller.paused, "every NPC is paused (ActorsPauseAll)")
	check(not player.controller.paused, "the talker's controller is locked, not paused")
	var pc: TPlayerController = player.controller as TPlayerController
	check(pc.is_locked_by(s), "the talker is locked by its session")
	pc.set_input(TDir.DOWN, false)
	TCoreFixtures.run_ticks(world, 20)
	check_eq(player.cell, Vector2i(1, 2), "a locked talker does not move")
	check(talks.is_talking(npc) and talks.is_held(other), "queries see the session")
	talks.end(s)
	check(s.is_ended(), "session ended")
	check_eq(log.ended.size(), 1, "ended fires once")
	check(not npc.controller.paused and not other.controller.paused, "ending resumes every actor (ActorsUnpauseAll)")
	check(not pc.is_locked(), "ending unlocks the talker")
	check_eq(npc.facing, TDir.LEFT, "the target keeps facing the talker after the talk")
	talks.end(s)
	check_eq(log.ended.size(), 1, "ending twice does nothing")


func _test_waits_for_target_step() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 1), TDir.DOWN, PackedInt32Array([TDir.DOWN, TDir.DOWN]))
	var log: Log = Log.new()
	log.watch(world.get_talks())
	(npc.controller as Stepper).go = true
	world.tick()
	check(npc.is_moving() and npc.cell == Vector2i(2, 2), "the NPC is mid-step into the cell in front")
	var target: TActor = world.interact(player)
	check_eq(target, npc, "an actor stepping into the front cell is found (gPos is the destination)")
	var s: TTalkSession = world.get_talks().begin(player, target)
	check(s.is_waiting(), "the session waits for the target's step")
	check_eq(log.started.size(), 0, "not started while the target moves")
	check_eq(npc.facing, TDir.DOWN, "no turn mid-step")
	TCoreFixtures.run_until_idle(world, npc)
	check(s.is_active(), "ready once the step ends")
	check_eq(log.started.size(), 1, "started after the step")
	check_eq(npc.facing, TDir.LEFT, "turned after the step")
	TCoreFixtures.run_ticks(world, 40)
	check_eq(npc.cell, Vector2i(2, 2), "the paused target does not take its next step")
	world.get_talks().end(s)
	TCoreFixtures.run_ticks(world, 1)
	check(npc.is_moving() and npc.cell == Vector2i(2, 3), "it resumes its movement after the talk")


func _test_walking_away_is_not_found() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.RIGHT, PackedInt32Array([TDir.RIGHT]))
	(npc.controller as Stepper).go = true
	world.tick()
	check(npc.occupies(Vector2i(2, 2)) and npc.cell == Vector2i(3, 2), "the NPC is leaving the front cell")
	check_eq(world.interact(player), null, "an actor leaving the front cell is not found (FindActorByGPos without initGPos)")


func _test_counter_reach() -> void:
	var world: TWorld = _world(PackedStringArray([".....", ".....", ".c...", "....."]))
	var player: TActor = _player(world, Vector2i(0, 2), TDir.RIGHT)
	var clerk: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	check_eq(world.interaction_cell(player), Vector2i(2, 2), "the interaction cell reaches over a counter")
	check_eq(world.find_interaction_target(player), clerk, "the clerk behind the counter is found")
	var s: TTalkSession = world.get_talks().begin(player, world.interact(player))
	check(s != null and s.cell == Vector2i(2, 2), "the session keeps the cell across the counter")
	check_eq(clerk.facing, TDir.LEFT, "the clerk turns across the counter")
	world.get_talks().end(s)


func _test_no_turn_flag() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var statue: TActor = _npc(world, Vector2i(2, 2), TDir.DOWN)
	statue.add_component(TTalkTarget.NAME, TTalkTarget.new(false))
	check(not TTalkTarget.turns(statue), "the flag reads back")
	check(TTalkTarget.turns(player), "actors without the component turn")
	var s: TTalkSession = world.get_talks().begin(player, statue)
	check(s.is_active(), "still talks")
	check_eq(statue.facing, TDir.DOWN, "an actor that does not turn keeps its facing")
	check(statue.controller.paused, "and is still paused")
	world.get_talks().end(s)


func _test_target_only() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	var other: TActor = _npc(world, Vector2i(5, 4), TDir.DOWN)
	world.get_talks().pause_all = false
	var s: TTalkSession = world.get_talks().begin(player, npc)
	check(npc.controller.paused, "the target is paused")
	check(not other.controller.paused, "other NPCs keep moving with pause_all off")
	world.get_talks().end(s)
	check(not npc.controller.paused, "target resumed")


func _test_foreign_pause_kept() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	npc.controller.paused = true
	var s: TTalkSession = world.get_talks().begin(player, npc)
	world.get_talks().end(s)
	check(npc.controller.paused, "a controller paused by someone else stays paused")


func _test_two_talkers() -> void:
	var world: TWorld = _world()
	var a: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var b: TActor = _player(world, Vector2i(2, 1), TDir.DOWN)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	world.get_talks().pause_all = false
	var sa: TTalkSession = world.get_talks().begin(a, npc)
	check_eq(npc.facing, TDir.LEFT, "faces the first talker")
	var sb: TTalkSession = world.get_talks().begin(b, npc)
	check(sa != sb and sb.is_active(), "a second talker gets its own session")
	check_eq(npc.facing, TDir.UP, "faces the latest talker")
	world.get_talks().end(sa)
	check(npc.controller.paused, "still paused while one talk remains")
	check(not (a.controller as TPlayerController).is_locked(), "the first talker is free")
	check((b.controller as TPlayerController).is_locked(), "the second is still locked")
	world.get_talks().end(sb)
	check(not npc.controller.paused, "resumed after the last talk")


func _test_removed_actors_end() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	var other: TActor = _npc(world, Vector2i(5, 4), TDir.DOWN)
	var log: Log = Log.new()
	log.watch(world.get_talks())
	var s: TTalkSession = world.get_talks().begin(player, npc)
	world.remove_actor(npc.id)
	check(s.is_ended() and log.ended.size() == 1, "removing the target ends the session")
	check(not (player.controller as TPlayerController).is_locked(), "and frees the talker")
	check(not other.controller.paused, "and resumes the others")
	var npc2: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	var s2: TTalkSession = world.get_talks().begin(player, npc2)
	world.remove_actor(player.id)
	check(s2.is_ended(), "removing the talker ends the session")
	check(not npc2.controller.paused, "and resumes the target")


func _test_begin_rules() -> void:
	var world: TWorld = _world()
	var a: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var b: TActor = _player(world, Vector2i(2, 2), TDir.UP)
	var npc: TActor = _npc(world, Vector2i(1, 1), TDir.DOWN)
	var npc2: TActor = _npc(world, Vector2i(1, 3), TDir.UP)
	check_eq(world.get_talks().begin(a, b), null, "players are not talk targets")
	check_eq(world.get_talks().begin(a, a), null, "nobody talks to itself")
	check_eq(world.get_talks().begin(a, null), null, "no target, no session")
	var loose: TActor = TActor.new(Vector2i(4, 4))
	check_eq(world.get_talks().begin(a, loose), null, "actors outside the world are refused")
	var s: TTalkSession = world.get_talks().begin(a, npc)
	check_eq(world.get_talks().begin(a, npc), s, "beginning again returns the same session")
	var s2: TTalkSession = world.get_talks().begin(a, npc2)
	check(s.is_ended() and s2.is_active(), "a new target ends the previous session")
	check_eq(world.get_talks().session_for(a), s2, "session_for finds the current one")
	world.get_talks().end_all()
	check(world.get_talks().sessions().is_empty(), "end_all clears every session")
	check(not npc.controller.paused and not npc2.controller.paused, "and resumes everything")


func _test_remote_mode() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	var talks: TTalk = world.get_talks()
	var log: Log = Log.new()
	log.watch(talks)
	talks.set_remote(log.request)
	var s: TTalkSession = talks.begin(player, npc)
	check(s.remote and s.is_waiting(), "a remote session waits for the authority")
	check_eq(log.requests.size(), 1, "the authority is asked")
	check(log.requests.size() == 1 and log.requests[0][1] == true, "as a begin")
	check(not npc.controller.paused, "nothing is paused locally")
	check_eq(npc.facing, TDir.UP, "nothing is turned locally")
	check((player.controller as TPlayerController).is_locked(), "the talker is locked at once")
	talks.face_talker(s)
	check_eq(npc.facing, TDir.UP, "face_talker leaves remote targets to the authority")
	talks.confirm(s)
	check(s.is_active() and log.started.size() == 1, "confirm starts it")
	talks.confirm(s)
	check_eq(log.started.size(), 1, "confirm only once")
	talks.end(s)
	check(log.requests.size() == 2 and log.requests[1][1] == false, "ending tells the authority")
	var r: TTalkSession = talks.begin(player, npc)
	talks.refuse(r)
	check(r.is_ended() and r.refused, "a refused session ends")
	check_eq(log.requests.size(), 3, "a refusal is not echoed back")
	check(not (player.controller as TPlayerController).is_locked(), "refusal frees the talker")
	var w: TTalkSession = talks.begin(player, npc)
	talks.set_remote(Callable())
	check(not w.remote and w.is_active(), "going offline runs the session locally")
	check(npc.controller.paused and npc.facing == TDir.LEFT, "locally paused and turned")
	talks.set_remote(log.request)
	check(w.remote and not npc.controller.paused, "going online again releases local pauses")
	check(log.requests.size() == 5 and log.requests[4][1] == true, "and asks the authority")
	talks.set_remote(Callable())
	talks.end(w)
	check(not npc.controller.paused, "resumed")


func _test_face_talker_explicit() -> void:
	var world: TWorld = _world()
	var player: TActor = _player(world, Vector2i(1, 2), TDir.RIGHT)
	var npc: TActor = _npc(world, Vector2i(2, 2), TDir.UP)
	npc.add_component(TTalkTarget.NAME, TTalkTarget.new(false))
	var turns: Array[int] = []
	world.turned.connect(func(_a: TActor, d: int) -> void: turns.append(d))
	var s: TTalkSession = world.get_talks().begin(player, npc)
	check(turns.is_empty(), "no automatic turn")
	world.get_talks().face_talker(s)
	check_eq(npc.facing, TDir.LEFT, "face_talker turns on demand (a script's ActorSetEyeToEye)")
	check_eq(turns, [TDir.LEFT] as Array[int], "through TWorld.face, so the turn replicates")
	world.get_talks().end(s)


func _make_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	return ts


func _test_map_nodes() -> void:
	var map: TesseraMap = TesseraMap.new()
	map.auto_tick = false
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = _make_tileset()
	map.add_child(ground)
	for y: int in 5:
		for x: int in 6:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	var npc: TesseraActor = TesseraActor.new()
	npc.actor_id = 7
	npc.facing = TDir.UP
	npc.position = Vector2(3 * 16 + 8, 2 * 16 + 16)
	map.add_child(npc)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.camera_follow = false
	player.facing = TDir.RIGHT
	player.position = Vector2(2 * 16 + 8, 2 * 16 + 16)
	map.add_child(player)
	root.add_child(map)
	await process_frame
	var fake: FakeInput = FakeInput.new()
	player.input_sources.clear()
	player.input_sources.append(fake)
	var interactions: Array = []
	map.actor_interacted.connect(func(a: TesseraActor, t: TesseraActor, _c: Vector2i) -> void: interactions.append([a, t]))
	fake.press = true
	map.tick()
	check_eq(interactions.size(), 1, "interact still emits actor_interacted")
	check_eq(map.talk_session_for(player), null, "no talk session when nothing listens to talk_started")
	check_eq(npc.actor.facing, TDir.UP, "and the NPC does not turn (an actor without a script)")
	var started: Array = []
	var ended: Array = []
	map.talk_started.connect(func(s: TTalkSession, a: TesseraActor, t: TesseraActor) -> void: started.append([s, a, t]))
	map.talk_ended.connect(func(s: TTalkSession, a: TesseraActor, t: TesseraActor) -> void: ended.append([s, a, t]))
	check(map.handles_talk(), "a listener enables talks")
	fake.press = true
	map.tick()
	check_eq(started.size(), 1, "talk_started fires")
	check(started.size() == 1 and started[0][1] == player and started[0][2] == npc, "with the talker and target nodes")
	check_eq(npc.actor.facing, TDir.LEFT, "the NPC faces the player")
	var s: TTalkSession = map.talk_session_for(player)
	check(s != null and s.is_active(), "the player's session is active")
	fake.dir = TDir.DOWN
	for i: int in 20:
		map.tick()
	check_eq(player.actor.cell, Vector2i(2, 2), "the player cannot walk while talking")
	fake.press = true
	map.tick()
	check_eq(started.size(), 1, "interact does nothing while talking")
	fake.dir = TDir.NONE
	map.end_talk(s)
	check_eq(ended.size(), 1, "talk_ended fires")
	check(not player.player_controller.is_locked(), "the player is free again")
	player.talk_on_interact = false
	fake.press = true
	map.tick()
	check_eq(started.size(), 1, "talk_on_interact off starts no session")
	map.queue_free()
	await process_frame


func _test_actor_export() -> void:
	var map: TesseraMap = TesseraMap.new()
	map.build()
	var keeps: TesseraActor = TesseraActor.new()
	keeps.turns_to_talker = false
	var a: TActor = keeps.create_actor(map)
	check(TTalkTarget.of(a) != null and not TTalkTarget.of(a).turns_to_talker, "the TesseraActor export adds the no-turn talk component")
	var turns: TesseraActor = TesseraActor.new()
	check(TTalkTarget.of(turns.create_actor(map)) == null, "actors turn by default and carry no component")
	keeps.free()
	turns.free()
	map.free()
