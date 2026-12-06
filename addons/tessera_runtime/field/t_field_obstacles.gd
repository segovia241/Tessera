class_name TFieldObstacles
extends RefCounted
## The generic parts of the obstacles a game puts on its maps: a `pushable` character the player
## pushes one cell by walking into it (a Strength boulder), a waterfall (`TBehavior.WATERFALL`) that
## carries a swimmer down and is climbed only with `climb`, and what interact does when it finds
## nobody and no water to surf (`add_interact`). Which Pokémon, which question and when pushing is
## allowed are a module's: it sets `can_push` and the sounds and registers its interact handlers.
## Attached to every map's world by `TesseraMap.build` (a move resolver).

## The pushed character's step: B2W2's `ACMD_WALK_16F` (`EventStrengthRock_Push_Callback`).
const PUSH_STEP: int = TMotion.WALK
## The player's step while pushing: `ACMD_STAY_WALK_8F`, walking in place.
const PUSHER_STEP: int = TMotion.IN_PLACE_FAST
## One cell of the climb up a waterfall.
const CLIMB_STEP: int = TMotion.WALK

## `can_push.call(actor: TActor) -> bool`: whether `actor` may push now. Empty: nobody pushes.
static var can_push: Callable = Callable()
## Played when a push starts.
static var push_sound: AudioStream
## Played when the climb up a waterfall starts, when it ends on the water above, and when a swimmer is
## carried onto a waterfall from above.
static var climb_sound: AudioStream
static var climb_land_sound: AudioStream
static var descend_sound: AudioStream

static var _interact: Array[Callable] = []
static var _climbing: Dictionary[int, bool] = {}
static var _pushes: Dictionary[int, Array] = {}


static func attach(map: TesseraMap) -> void:
	if map == null or map.world == null:
		return
	var world: TWorld = map.world
	world.register_move_resolver(resolve)
	world.step_finished.connect(_on_step_finished)
	world.cell_entered.connect(_on_cell_entered.bind(world))


## `handler.call(player: TesseraPlayer) -> bool` runs when interact finds no character and no water to
## surf on; true when it used the press. Handlers run in the order they were added.
static func add_interact(handler: Callable) -> void:
	if handler.is_valid() and not _interact.has(handler):
		_interact.append(handler)


static func remove_interact(handler: Callable) -> void:
	_interact.erase(handler)


static func on_interact(player: TesseraPlayer) -> bool:
	if player == null or player.map == null or player.actor == null:
		return false
	for handler: Callable in _interact:
		if handler.is_valid() and handler.call(player) == true:
			return true
	return false


static func is_waterfall(grid: TMapGrid, cell: Vector2i) -> bool:
	if not grid.is_inside(cell):
		return false
	var behavior_flags: int = grid.behavior_flags_at(cell)
	return (behavior_flags & TBehavior.F_WATER) != 0 and (behavior_flags & TBehavior.F_FORCE) != 0


## The waterfall cell a swimmer standing still faces against its fall, or (-1, -1).
static func waterfall_ahead(world: TWorld, actor: TActor) -> Vector2i:
	var none: Vector2i = Vector2i(-1, -1)
	if world == null or actor == null or not actor.swimming or actor.is_moving():
		return none
	var front: Vector2i = actor.cell + TDir.vector(actor.facing)
	if not is_waterfall(world.grid, front):
		return none
	if actor.facing != TDir.opposite(TBehavior.force_dir(world.grid.behavior_at(front))):
		return none
	return front


static func is_climbing(actor: TActor) -> bool:
	return actor != null and _climbing.has(actor.get_instance_id())


## The pushable character `actor` would push walking `dir`, or null.
static func pushed_by(world: TWorld, actor: TActor, dir: int) -> TActor:
	if world == null or actor == null or actor.swimming:
		return null
	var other: TActor = world.actor_at(actor.cell + TDir.vector(dir), actor.elevation, actor)
	if other == null or not other.pushable or other.is_moving():
		return null
	return other


## The move resolver: swimming up a waterfall is blocked unless climbing (and a climber is not carried
## down); walking into a pushable character that can move on gives `TCollision.PUSH`.
static func resolve(world: TWorld, actor: TActor, dir: int, dest: Vector2i, flags: int) -> int:
	if actor.swimming:
		if is_climbing(actor):
			if is_waterfall(world.grid, actor.cell) and dir == TBehavior.force_dir(world.grid.behavior_at(actor.cell)):
				return flags | TCollision.BLOCKED
			return flags
		if is_waterfall(world.grid, dest) and dir == TDir.opposite(TBehavior.force_dir(world.grid.behavior_at(dest))):
			return flags | TCollision.BLOCKED
		return flags
	if flags != TCollision.ACTOR or not actor.is_player or not can_push.is_valid():
		return flags
	var other: TActor = pushed_by(world, actor, dir)
	if other == null or can_push.call(actor) != true:
		return flags
	var ahead: int = world.check_move(other, dir) & ~TCollision.OUT_OF_RANGE
	if ahead != TCollision.NONE or world.grid.behavior_flags_at(other.cell + TDir.vector(dir)) & TBehavior.F_FORCE:
		return flags
	return TCollision.PUSH


## Pushes the character in front of `actor` one cell: it walks (`PUSH_STEP`), the pusher walks in place
## (`PUSHER_STEP`) and stays locked until the pushed one stops. True when it did.
static func push(world: TWorld, actor: TActor, dir: int) -> bool:
	var other: TActor = pushed_by(world, actor, dir)
	if other == null:
		return false
	world.force_step(other, dir, PUSH_STEP)
	world.force_step(actor, dir, PUSHER_STEP)
	var controller: TPlayerController = actor.controller as TPlayerController
	if controller != null:
		var owner: TFieldObstacles = TFieldObstacles.new()
		controller.lock(owner)
		_pushes[other.get_instance_id()] = [controller, owner]
	TAudio.play_sfx(push_sound)
	return true


static func is_pushing(actor: TActor) -> bool:
	if actor == null or actor.controller == null:
		return false
	for entry: Array in _pushes.values():
		if entry[0] == actor.controller:
			return true
	return false


## Climbs the waterfall `player` faces: one `CLIMB_STEP` a cell up it until the water above, the
## player locked meanwhile. Returns once on the water above; false when there is no waterfall ahead.
static func climb(player: TesseraActor) -> bool:
	if player == null or player.map == null or player.actor == null or not player.is_inside_tree():
		return false
	var world: TWorld = player.map.world
	var actor: TActor = player.actor
	if waterfall_ahead(world, actor) == Vector2i(-1, -1):
		return false
	var id: int = actor.get_instance_id()
	_climbing[id] = true
	var owner: TFieldObstacles = TFieldObstacles.new()
	var controller: TPlayerController = actor.controller as TPlayerController
	if controller != null:
		controller.lock(owner)
	TAudio.play_sfx(climb_sound)
	var dir: int = actor.facing
	var tree: SceneTree = player.get_tree()
	while is_instance_valid(player) and player.actor == actor:
		if world.try_step(actor, dir, CLIMB_STEP) != TCollision.NONE:
			break
		while is_instance_valid(player) and actor.is_moving():
			await tree.physics_frame
		if not is_waterfall(world.grid, actor.cell):
			break
	TAudio.play_sfx(climb_land_sound)
	_climbing.erase(id)
	if controller != null:
		controller.unlock(owner)
	return true


static func _on_step_finished(actor: TActor) -> void:
	var id: int = actor.get_instance_id()
	if not _pushes.has(id):
		return
	var entry: Array = _pushes[id]
	_pushes.erase(id)
	(entry[0] as TPlayerController).unlock(entry[1] as Object)


static func _on_cell_entered(actor: TActor, cell: Vector2i, _behavior: int, world: TWorld) -> void:
	if not actor.swimming or is_climbing(actor) or not is_waterfall(world.grid, cell):
		return
	if not is_waterfall(world.grid, actor.previous_cell):
		TAudio.play_sfx(descend_sound)
