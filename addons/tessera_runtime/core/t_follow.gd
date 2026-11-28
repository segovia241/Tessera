class_name TFollow
extends TActorComponent
## Makes an actor walk behind a leader, as Black 2 / White 2's MOVE_CODE_FOLLOW_PLAYER: each time
## the leader changes cell, the follower steps onto the cell it left, at the leader's speed
## (running becomes a fast walk), and catches up one speed faster when two or more steps behind.
## A leader that jumped two cells is followed with a jump, a leader that appeared far away is
## followed by appearing on the cell it left. The actor needs no controller; give it this
## component (name `NAME`) and keep it right after its leader in the world's order
## (`TWorld.order_after`) so both step on the same tick.
@warning_ignore_start("integer_division")

const NAME: StringName = &"follow"
const SLIDE_BIT: int = 1 << 8
const MOTION_MASK: int = 0xFF
const CATCH_UP_BEHIND: int = 2

var leader: TActor = null
var enabled: bool = true
var hidden: bool = false
var suspended: bool = false

var _last: Vector2i = Vector2i.ZERO
var _queue: Array[Vector3i] = []


func start(p_leader: TActor) -> void:
	leader = p_leader
	reset()


func reset() -> void:
	_queue.clear()
	if leader != null:
		_last = leader_cell()


func leader_cell() -> Vector2i:
	return leader.motion_to if leader.is_moving() else leader.cell


func last_cell() -> Vector2i:
	return _last


func pending() -> Array[Vector3i]:
	return _queue.duplicate()


func restore(last: Vector2i, queue: Array[Vector3i]) -> void:
	_last = last
	_queue = queue.duplicate()


func tick(world: TWorld, actor: TActor) -> void:
	if leader == null or leader.removed:
		return
	var at: Vector2i = leader_cell()
	if suspended:
		hidden = true
		_last = at
		_queue.clear()
		if actor.cell != leader.cell and not actor.is_moving():
			world.place_actor(actor, leader.cell, leader.facing)
		return
	if at != _last:
		var motion: int = leader.motion if leader.is_moving() else TMotion.WALK
		if leader.sliding:
			motion |= SLIDE_BIT
		_queue.append(Vector3i(_last.x, _last.y, motion))
		_last = at
	if actor.is_moving() or not enabled:
		return
	while not _queue.is_empty():
		var entry: Vector3i = _queue.pop_front()
		var target: Vector2i = Vector2i(entry.x, entry.y)
		var d: Vector2i = target - actor.cell
		if d == Vector2i.ZERO:
			continue
		hidden = false
		var distance: int = absi(d.x) + absi(d.y)
		if distance == 1:
			actor.sliding = (entry.z & SLIDE_BIT) != 0
			world.force_step(actor, TDir.from_vector(d), step_motion(entry.z & MOTION_MASK, _queue.size()))
			return
		if distance == 2 and (d.x == 0 or d.y == 0):
			actor.sliding = false
			world.force_step(actor, TDir.from_vector(d / 2), TMotion.JUMP_FAR)
			return
		world.place_actor(actor, target, actor.facing)


## The motion a follower uses for a step the leader made with `leader_motion`, when `behind` more
## steps are waiting (FieldActorMove_GetPlayerCopyAcmd; catching up as NoomEngine does).
static func step_motion(leader_motion: int, behind: int) -> int:
	if leader_motion == TMotion.CURRENT:
		return TMotion.CURRENT
	var speeds: PackedInt32Array = [TMotion.WALK_SLOW, TMotion.WALK, TMotion.FAST, TMotion.FASTER]
	var speed: int = 2
	match leader_motion:
		TMotion.WALK_SLOW:
			speed = 0
		TMotion.WALK:
			speed = 1
		TMotion.RUN, TMotion.FAST:
			speed = 2
		TMotion.FASTER, TMotion.FASTEST:
			speed = 3
	if behind >= CATCH_UP_BEHIND and speed < 3:
		speed += 1
	return speeds[speed]
