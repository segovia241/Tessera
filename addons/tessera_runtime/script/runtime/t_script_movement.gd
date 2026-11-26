class_name TScriptMovement
extends RefCounted
## The movement steps of `applymovement` and `moves(...)`: pokeemerald's names (walk_left,
## jump_2_down, face_player, delay_16...) carried out with the grid motions of `TMotion`. Steps
## ignore collisions, as script movement does in pokeemerald. Names of pokeemerald that have no
## counterpart here (bike tricks, affine animations, emotes, diagonal walks) are accepted and do
## nothing; `register` adds or replaces a step.

const MOTIONS: Array[Array] = [
	["walk_in_place_slow_", TMotion.IN_PLACE_SLOW],
	["walk_in_place_faster_", TMotion.IN_PLACE_FASTER],
	["walk_in_place_fast_", TMotion.IN_PLACE_FAST],
	["walk_in_place_", TMotion.IN_PLACE],
	["walk_slow_", TMotion.WALK_SLOW],
	["walk_faster_", TMotion.FASTER],
	["walk_fast_", TMotion.FAST],
	["walk_", TMotion.WALK],
	["player_run_", TMotion.RUN],
	["slide_", TMotion.FASTEST],
	["ride_water_current_", TMotion.CURRENT],
	["jump_special_", TMotion.HOP],
	["jump_in_place_", TMotion.JUMP_IN_PLACE],
	["jump_2_", TMotion.JUMP_FAR],
	["jump_", TMotion.JUMP],
]
const DIRECTIONS: Dictionary[String, int] = {"down": TDir.DOWN, "up": TDir.UP, "left": TDir.LEFT, "right": TDir.RIGHT}
const WALK_PREFIXES: PackedStringArray = ["walk_", "walk_slow_", "walk_fast_", "walk_faster_"]

static var _custom: Dictionary[String, Callable] = {}


## Adds a step: `handler` is `func(ctx: TScriptContext, run: TScriptContext.MovementRun) -> void`.
## Set `run.wait` to make the character wait frames before its next step.
static func register(step: String, handler: Callable) -> void:
	_custom[step] = handler


static func unregister(step: String) -> void:
	_custom.erase(step)


static func is_known(step: String) -> bool:
	return _custom.has(step) or is_supported(step) or TScript.is_movement_name(step)


## A step this class carries out itself.
static func is_supported(step: String) -> bool:
	if step.begins_with("delay_"):
		return step.trim_prefix("delay_").is_valid_int()
	if step == "set_invisible" or step == "set_visible" or step == "lock_facing_direction" or step == "unlock_facing_direction":
		return true
	if step.begins_with("face_"):
		return _face_direction(null, null, step) != -1
	return not _motion_of(step).is_empty()


static func apply(ctx: TScriptContext, run: TScriptContext.MovementRun, step: String) -> void:
	if _custom.has(step):
		_custom[step].call(ctx, run)
		return
	var node: TesseraActor = run.node
	var actor: TActor = node.actor
	var world: TWorld = ctx.map.world
	if step.begins_with("delay_"):
		run.wait = maxi(0, step.trim_prefix("delay_").to_int() - 1)
		return
	match step:
		"set_invisible":
			node.visible = false
			return
		"set_visible":
			node.visible = true
			return
		"lock_facing_direction":
			run.facing_locked = true
			return
		"unlock_facing_direction":
			run.facing_locked = false
			return
	if step.begins_with("face_"):
		var facing: int = _face_direction(ctx, node, step)
		if TDir.is_valid(facing):
			world.face(actor, facing)
		return
	var motion: Array = _motion_of(step)
	if motion.is_empty():
		return
	var kept: int = actor.facing
	world.force_step(actor, int(motion[1]), int(motion[0]))
	if run.facing_locked:
		actor.facing = kept
	if int(motion[2]) != TDir.NONE:
		run.steps.insert(run.index, "face_" + TDir.name_of(int(motion[2])))


## Steps to walk from `from` to `to`: one axis, then the other (`axis` 0 goes sideways first).
static func walk_route(from: Vector2i, to: Vector2i, axis: int, speed: int) -> PackedStringArray:
	var prefix: String = WALK_PREFIXES[clampi(speed, 0, WALK_PREFIXES.size() - 1)]
	var delta: Vector2i = to - from
	var sideways: PackedStringArray = PackedStringArray()
	for i: int in absi(delta.x):
		sideways.append(prefix + ("right" if delta.x > 0 else "left"))
	var upright: PackedStringArray = PackedStringArray()
	for i: int in absi(delta.y):
		upright.append(prefix + ("down" if delta.y > 0 else "up"))
	return sideways + upright if axis == 0 else upright + sideways


## Steps to walk next to `goal` and look at it: the shorter axis first, to arrive facing it.
static func approach_route(from: Vector2i, goal: Vector2i, speed: int) -> PackedStringArray:
	var delta: Vector2i = from - goal
	var side: Vector2i = Vector2i(signi(delta.x), 0) if absi(delta.x) >= absi(delta.y) else Vector2i(0, signi(delta.y))
	if side == Vector2i.ZERO:
		side = Vector2i(0, 1)
	var out: PackedStringArray = walk_route(from, goal + side, 1 if side.x != 0 else 0, speed)
	out.append("face_player")
	return out


static func _motion_of(step: String) -> Array:
	for entry: Array in MOTIONS:
		var prefix: String = entry[0]
		if not step.begins_with(prefix):
			continue
		var rest: String = step.substr(prefix.length())
		if DIRECTIONS.has(rest):
			return [entry[1], DIRECTIONS[rest], TDir.NONE]
		var parts: PackedStringArray = rest.split("_")
		if int(entry[1]) == TMotion.JUMP_IN_PLACE and parts.size() == 2 and DIRECTIONS.has(parts[0]) and DIRECTIONS.has(parts[1]):
			return [entry[1], DIRECTIONS[parts[0]], DIRECTIONS[parts[1]]]
		return []
	return []


static func _face_direction(ctx: TScriptContext, node: TesseraActor, step: String) -> int:
	var rest: String = step.trim_prefix("face_")
	if DIRECTIONS.has(rest):
		return DIRECTIONS[rest]
	if rest != "player" and rest != "away_player" and rest != "original_direction":
		return -1
	if ctx == null or node == null:
		return TDir.NONE
	if rest == "original_direction":
		return node.facing
	var player: TesseraPlayer = ctx.player()
	if player == null or player.actor == null or player == node:
		return TDir.NONE
	var toward: int = facing_toward(node.actor.cell, player.actor.cell)
	return toward if rest == "player" else TDir.opposite(toward)


## The direction to look from `from` at `to`: along the axis they are farther apart on.
static func facing_toward(from: Vector2i, to: Vector2i) -> int:
	var delta: Vector2i = to - from
	if delta == Vector2i.ZERO:
		return TDir.NONE
	if absi(delta.x) > absi(delta.y):
		return TDir.RIGHT if delta.x > 0 else TDir.LEFT
	return TDir.DOWN if delta.y > 0 else TDir.UP
