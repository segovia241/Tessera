extends TTest
## Field obstacles in the runtime (TFieldObstacles): the waterfall behavior (water, carried down,
## not drawn as the water's surface), a swimmer blocked going up it and carried down it, the climb,
## pushing a `pushable` character (only while `can_push` says so, only where it can go, the pusher
## locked until it stops) and the interact handlers.

const LAND: int = 3
const WATER: int = 1
## Land on the left (x < 5) with the boulder; water on the right with a waterfall at x = 7, y = 2..4.
const BOULDER: Vector2i = Vector2i(2, 3)
const FALL_TOP: int = 2
const FALL_BOTTOM: int = 4
const FALL_X: int = 7


class Held:
	extends TInputSource
	var dir: int = TDir.NONE

	func direction() -> int:
		return dir


var _map: TesseraMap
var _player: TesseraPlayer
var _boulder: TesseraActor
var _input: Held = Held.new()
var _push_sound: AudioStream = AudioStreamWAV.new()
var _climb_sound: AudioStream = AudioStreamWAV.new()
var _land_sound: AudioStream = AudioStreamWAV.new()
var _descend_sound: AudioStream = AudioStreamWAV.new()
var _allow_push: bool = false


func run() -> void:
	time_limit = 60.0
	TGameBoot.ensure()
	_test_behavior()
	_build()
	await process_frame
	_shape_grid()
	TFieldObstacles.push_sound = _push_sound
	TFieldObstacles.climb_sound = _climb_sound
	TFieldObstacles.climb_land_sound = _land_sound
	TFieldObstacles.descend_sound = _descend_sound
	var saved_can_push: Callable = TFieldObstacles.can_push
	TFieldObstacles.can_push = func(_a: TActor) -> bool: return _allow_push
	await _test_push()
	await _test_waterfall()
	_test_interact()
	TFieldObstacles.can_push = saved_can_push
	_map.queue_free()
	await process_frame


func _test_behavior() -> void:
	var flags: int = TBehavior.flags(TBehavior.WATERFALL)
	check_eq(TBehavior.name_of(TBehavior.WATERFALL), "waterfall", "behavior: named waterfall")
	check(flags & TBehavior.F_WATER and flags & TBehavior.F_FORCE, "behavior: water that carries a swimmer")
	check_eq(TBehavior.force_dir(TBehavior.WATERFALL), TDir.DOWN, "behavior: down")
	var grid: TMapGrid = TMapGrid.new(Vector2i(2, 1), 16)
	grid.set_cell(Vector2i(0, 0), false, WATER, TBehavior.WATER)
	grid.set_cell(Vector2i(1, 0), false, WATER, TBehavior.WATERFALL)
	check(TWaterView.is_drawn(grid, Vector2i(0, 0)), "behavior: water is drawn as the surface")
	check(not TWaterView.is_drawn(grid, Vector2i(1, 0)), "behavior: a waterfall keeps its own tiles")
	check(TFieldObstacles.is_waterfall(grid, Vector2i(1, 0)) and not TFieldObstacles.is_waterfall(grid, Vector2i(0, 0)), "behavior: is_waterfall")


func _build() -> void:
	_map = TesseraMap.new()
	_map.name = &"Falls"
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = TScriptFixtures.tileset()
	_map.add_child(ground)
	for y: int in 8:
		for x: int in 10:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	_player = TesseraPlayer.new()
	_player.name = &"Player"
	_player.camera_follow = false
	_player.facing = TDir.RIGHT
	_player.position = TScriptFixtures.at(BOULDER + Vector2i.LEFT)
	_map.add_child(_player)
	_boulder = TScriptFixtures.actor("Boulder", BOULDER)
	_boulder.pushable = true
	_boulder.walk_area = Vector2i(0, 0)
	_map.add_child(_boulder)
	root.add_child(_map)
	_player.input_sources = [_input] as Array[TInputSource]


func _shape_grid() -> void:
	var g: TMapGrid = _map.grid
	for y: int in 8:
		for x: int in 10:
			var c: Vector2i = Vector2i(x, y)
			if x >= 5:
				var fall: bool = x == FALL_X and y >= FALL_TOP and y <= FALL_BOTTOM
				g.set_cell(c, false, WATER, TBehavior.WATERFALL if fall else TBehavior.WATER)
			else:
				g.set_cell(c, false, LAND, TBehavior.NORMAL)
	g.set_cell(Vector2i(0, 5), true, LAND, TBehavior.NORMAL)
	_map.world.place_actor(_player.actor, BOULDER + Vector2i.LEFT, TDir.RIGHT)
	_map.world.place_actor(_boulder.actor, BOULDER, TDir.DOWN)


func _ticks(n: int) -> void:
	for i: int in n:
		await physics_frame


func _until(done: Callable, limit: int = 240) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await physics_frame
	return done.call()


func _test_push() -> void:
	var world: TWorld = _map.world
	var a: TActor = _player.actor
	var rock: TActor = _boulder.actor
	check(rock.pushable, "push: the node's pushable reaches its actor")
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.ACTOR, "push: not allowed yet, the boulder blocks")
	_allow_push = true
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.PUSH, "push: allowed, walking into it pushes")
	rock.pushable = false
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.ACTOR, "push: a character that is not pushable blocks")
	rock.pushable = true
	_input.dir = TDir.RIGHT
	await _ticks(2)
	_input.dir = TDir.NONE
	check(rock.is_moving() and rock.motion == TFieldObstacles.PUSH_STEP, "push: the boulder walks")
	check_eq(a.cell, BOULDER + Vector2i.LEFT, "push: the player stays")
	check(_player.player_controller.is_locked(), "push: the player is locked while it moves")
	check(TAudio.last_sfx() == _push_sound, "push: the push sound is asked for")
	check(await _until(func() -> bool: return not rock.is_moving()), "push: the boulder stops")
	check_eq(rock.cell, BOULDER + Vector2i.RIGHT, "push: one cell on")
	await _ticks(1)
	check(not _player.player_controller.is_locked(), "push: the player is free once it stops")
	world.place_actor(rock, Vector2i(4, 3), TDir.DOWN)
	world.place_actor(a, Vector2i(3, 3), TDir.RIGHT)
	check_eq(world.resolve_move(a, TDir.RIGHT), TCollision.ACTOR, "push: not into the water")
	world.place_actor(rock, Vector2i(0, 4), TDir.DOWN)
	world.place_actor(a, Vector2i(0, 3), TDir.DOWN)
	check_eq(world.resolve_move(a, TDir.DOWN), TCollision.ACTOR, "push: not into a blocked cell")
	_allow_push = false
	check_eq(world.resolve_move(a, TDir.DOWN), TCollision.ACTOR, "push: not when no longer allowed")
	world.place_actor(rock, BOULDER, TDir.DOWN)


func _test_waterfall() -> void:
	var world: TWorld = _map.world
	var a: TActor = _player.actor
	world.place_actor(a, Vector2i(FALL_X, FALL_BOTTOM + 1), TDir.UP)
	a.swimming = true
	check_eq(TFieldObstacles.waterfall_ahead(world, a), Vector2i(FALL_X, FALL_BOTTOM), "waterfall: ahead of the swimmer")
	check(world.resolve_move(a, TDir.UP) & TCollision.BLOCKED, "waterfall: a swimmer cannot swim up it")
	world.face(a, TDir.LEFT)
	check_eq(TFieldObstacles.waterfall_ahead(world, a), Vector2i(-1, -1), "waterfall: not when facing elsewhere")
	world.face(a, TDir.UP)
	var climbed: Array[bool] = []
	_climb(climbed)
	check(TFieldObstacles.is_climbing(a), "waterfall: climbing")
	check(await _until(func() -> bool: return not climbed.is_empty(), 400), "waterfall: the climb ends")
	check(not climbed.is_empty() and climbed[0], "waterfall: climbed")
	check_eq(a.cell, Vector2i(FALL_X, FALL_TOP - 1), "waterfall: on the water above it")
	check(a.swimming and not TFieldObstacles.is_climbing(a), "waterfall: still surfing, no longer climbing")
	check(TAudio.last_sfx() == _land_sound, "waterfall: the landing sound is asked for")
	await _ticks(3)
	check(not _player.player_controller.is_locked(), "waterfall: free after the climb")
	_input.dir = TDir.DOWN
	check(await _until(func() -> bool: return a.cell.y >= FALL_TOP, 120), "waterfall: swims down onto it")
	_input.dir = TDir.NONE
	check(TAudio.last_sfx() == _descend_sound, "waterfall: the sound of going down")
	check(await _until(func() -> bool: return a.cell.y > FALL_BOTTOM and not a.is_moving(), 300), "waterfall: carried down without holding (%s)" % str(a.cell))
	check_eq(a.cell, Vector2i(FALL_X, FALL_BOTTOM + 1), "waterfall: stops on the water below")
	a.swimming = false


func _climb(out: Array[bool]) -> void:
	out.append(await TFieldObstacles.climb(_player))


func _test_interact() -> void:
	var calls: Array[TesseraPlayer] = []
	var handler: Callable = func(p: TesseraPlayer) -> bool:
		calls.append(p)
		return true
	TFieldObstacles.add_interact(handler)
	check(TFieldObstacles.on_interact(_player), "interact: a handler takes the press")
	check_eq(calls.size(), 1, "interact: once")
	TFieldObstacles.remove_interact(handler)
	calls.clear()
	check(not TFieldObstacles.on_interact(_player) or calls.is_empty(), "interact: removed")
