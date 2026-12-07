class_name TPlayerController
extends TController
## Input-agnostic player movement. Each tick, set `held_dir` and `run_held` (or call set_input)
## before TWorld.tick. Changing direction while standing turns in place; walking into an obstacle
## walks in place slowly and emits TWorld.bumped; ledges are jumped; special collision results are
## passed to handlers registered with register_special.

const NOT_MOVING: int = 0
const TURN_DIRECTION: int = 1
const MOVING: int = 2

var held_dir: int = TDir.NONE
var run_held: bool = false
## Held to sneak: walking at `sneak_speed`, unnoticed by wild Pokémon that watch for the player
## (`is_sneaking`). Running wins over it.
var sneak_held: bool = false
var sneak_speed: int = TMotion.WALK_SLOW
var can_run: bool = true
var locked: bool = false
var walk_speed: int = TMotion.WALK
var run_speed: int = TMotion.RUN
var swim_speed: int = TMotion.FAST
## The surfing speed while the run button is held, when `swim_run_allowed` says so.
var swim_run_speed: int = TMotion.FASTER
## Whether holding the run button speeds up surfing: `func() -> bool`. Empty: never, as in B2W2
## (`FieldPlayerGrid_UpdateSurfMove`: always `ACMD_WALK_4F`) and pokeemerald (surfing walks fast).
static var swim_run_allowed: Callable = Callable()
var slide_speed: int = TMotion.FAST
var turn_speed: int = TMotion.IN_PLACE_FAST
var bump_speed: int = TMotion.IN_PLACE_SLOW
var running_state: int = NOT_MOVING
var controllable: bool = true
var slide_stopped: bool = false

var _special_handlers: Dictionary[int, Callable] = {}
var _lock_owners: Dictionary[int, bool] = {}


func _init() -> void:
	register_special(TCollision.LEDGE_JUMP, _handle_ledge_jump)
	register_special(TCollision.LEAVE_WATER, _handle_leave_water)
	register_special(TCollision.PUSH, _handle_push)


func set_input(dir: int, run: bool, sneak: bool = false) -> void:
	held_dir = dir if TDir.is_valid(dir) else TDir.NONE
	run_held = run
	sneak_held = sneak


## Whether the player sneaks now: the sneak button held, not running, not surfing.
func is_sneaking(actor: TActor) -> bool:
	return sneak_held and not run_held and (actor == null or not actor.swimming)


func lock(owner: Object) -> void:
	_lock_owners[owner.get_instance_id()] = true


func unlock(owner: Object) -> void:
	_lock_owners.erase(owner.get_instance_id())


func is_locked() -> bool:
	return locked or not _lock_owners.is_empty()


func is_locked_by(owner: Object) -> bool:
	return _lock_owners.has(owner.get_instance_id())


func register_special(result: int, handler: Callable) -> void:
	_special_handlers[result] = handler


func unregister_special(result: int) -> void:
	_special_handlers.erase(result)


func has_special(result: int) -> bool:
	return _special_handlers.has(result)


func update(world: TWorld, actor: TActor) -> void:
	var direction: int = TDir.NONE if is_locked() else held_dir
	if actor.is_moving():
		if actor.motion != bump_speed or not _try_interrupt_bump(world, actor, direction):
			return
		if is_locked():
			running_state = NOT_MOVING
			return
	if _try_forced_movement(world, actor):
		return
	if direction == TDir.NONE:
		running_state = NOT_MOVING
	elif direction != actor.movement_dir and running_state == NOT_MOVING and not _runs_through_turn(world, actor):
		running_state = TURN_DIRECTION
		world.force_step(actor, direction, turn_speed)
	else:
		running_state = MOVING
		_moving(world, actor, direction)
	if running_state == MOVING:
		controllable = false


func handle_result(world: TWorld, actor: TActor, dir: int, result: int) -> bool:
	var handler: Callable = _special_handlers.get(result, Callable())
	if handler.is_valid():
		return handler.call(self, world, actor, dir)
	return false


func _try_interrupt_bump(world: TWorld, actor: TActor, direction: int) -> bool:
	if direction == TDir.NONE or direction == actor.movement_dir:
		return false
	world.cancel_motion(actor)
	return true


func _moving(world: TWorld, actor: TActor, direction: int) -> void:
	var result: int = world.resolve_move(actor, direction)
	if result != TCollision.NONE:
		if TCollision.is_special(result) and handle_result(world, actor, direction, result):
			return
		world.bump(actor, direction, result, bump_speed)
		return
	actor.sliding = false
	slide_stopped = false
	if actor.swimming:
		world.force_step(actor, direction, swim_run_speed if run_held and swims_faster() else swim_speed)
	elif run_held and _can_run_here(world, actor):
		world.force_step(actor, direction, run_speed)
	else:
		world.force_step(actor, direction, sneak_speed if sneak_held else walk_speed)


## Whether the run button makes surfing faster now (`swim_run_allowed`).
static func swims_faster() -> bool:
	return swim_run_allowed.is_valid() and bool(swim_run_allowed.call())


func _try_forced_movement(world: TWorld, actor: TActor) -> bool:
	if controllable:
		return false
	var behavior: int = world.grid.behavior_at(actor.cell)
	var f: int = TBehavior.flags(behavior)
	var dir: int = TDir.NONE
	var speed: int = walk_speed
	var slide: bool = false
	if f & TBehavior.F_SLIDE:
		if not slide_stopped:
			dir = actor.movement_dir
			speed = slide_speed
			slide = true
	elif f & TBehavior.F_FORCE:
		dir = TBehavior.force_dir(behavior)
	if not TDir.is_valid(dir):
		actor.sliding = false
		return false
	var result: int = world.resolve_move(actor, dir)
	if result != TCollision.NONE:
		actor.sliding = false
		if slide:
			slide_stopped = true
			return false
		if TCollision.is_special(result) and handle_result(world, actor, dir, result):
			running_state = MOVING
			return true
		return false
	running_state = MOVING
	actor.sliding = slide
	world.force_step(actor, dir, speed)
	return true


func _can_run_here(world: TWorld, actor: TActor) -> bool:
	return can_run and not (world.grid.behavior_flags_at(actor.cell) & TBehavior.F_NO_RUN)


func _runs_through_turn(world: TWorld, actor: TActor) -> bool:
	return run_held and not actor.swimming and _can_run_here(world, actor)


func _handle_ledge_jump(_controller: TPlayerController, world: TWorld, actor: TActor, dir: int) -> bool:
	world.force_step(actor, dir, TMotion.JUMP_FAR)
	return true


func _handle_push(_controller: TPlayerController, world: TWorld, actor: TActor, dir: int) -> bool:
	return TFieldObstacles.push(world, actor, dir)


func _handle_leave_water(_controller: TPlayerController, world: TWorld, actor: TActor, dir: int) -> bool:
	world.force_step(actor, dir, TMotion.HOP)
	return true
