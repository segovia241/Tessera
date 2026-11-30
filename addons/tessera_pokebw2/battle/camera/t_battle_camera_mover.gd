class_name TBattleCameraMover
extends RefCounted
## `BtlvCamera_Update` of Black 2 / White 2 (`btlv_camera.c`), on a 2D state (focus x, focus y,
## zoom). `move_to` takes one linear step of (goal - start) / frames every `wait + 1` ticks; when the
## brake counter reaches 0 every remaining step is halved once, so a move takes 2 * frames - brake + 1
## steps when 0 < brake <= frames and `frames` steps otherwise; each value stops at its goal.
## `shake` adds a triangle wave on one axis in B2W2 world units, stepped by the same tick. One
## `tick` is one 60 Hz frame; nothing here allocates.

const MOVE: int = 1
const SHAKE: int = 4
const GLIDE: int = 8

var flags: int = 0
var wait: int = 0
var wait_reset: int = 0
var brake: int = 0
var steps_taken: int = 0
## World-unit offset of the shake: x for a sideways shake, y for a vertical one.
var shake_offset: Vector2 = Vector2.ZERO

var _value: PackedFloat64Array = PackedFloat64Array([320.0, 180.0, 1.0])
var _goal: PackedFloat64Array = PackedFloat64Array([320.0, 180.0, 1.0])
var _step: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0])
var _shake_step: Vector2 = Vector2.ZERO
var _shake_time: int = 0
var _shake_time_reset: int = 0
var _shake_wait: int = 0
var _shake_wait_reset: int = 0
var _shake_count: int = 0
var _glide_from: PackedFloat64Array = PackedFloat64Array([320.0, 180.0, 1.0])
var _glide_tick: int = 0
var _glide_ticks: int = 0


func state() -> Vector3:
	return Vector3(_value[0], _value[1], _value[2])


func goal() -> Vector3:
	return Vector3(_goal[0], _goal[1], _goal[2])


func is_moving() -> bool:
	return flags != 0


## `BtlvCamera_SetPosTarget`: a cut. A move in progress keeps stepping from here.
func cut(value: Vector3) -> void:
	for i: int in 3:
		_value[i] = value[i]


## `BtlvCamera_MoveTo`.
func move_to(value: Vector3, frames: int, value_wait: int, brake_frames: int) -> void:
	brake = brake_frames
	wait = value_wait
	wait_reset = value_wait
	steps_taken = 0
	var count: float = float(maxi(frames, 1))
	for i: int in 3:
		_goal[i] = value[i]
		_step[i] = (value[i] - _value[i]) / count
	flags |= MOVE


## A Tessera move for the idle wanders: from the state now to `value` in `ticks` ticks, easing in
## and out (smoothstep) instead of B2W2's linear steps and sudden brake.
func glide_to(value: Vector3, ticks: int) -> void:
	flags &= ~MOVE
	_glide_tick = 0
	_glide_ticks = maxi(ticks, 1)
	for i: int in 3:
		_glide_from[i] = _value[i]
		_goal[i] = value[i]
	flags |= GLIDE


## `BtlvCamera_Shake`: `count` full swings of 4 * `frames` steps of `amplitude` / `frames`, sideways
## for `dir` 1, vertical otherwise.
func shake(dir: int, amplitude: float, frames: int, value_wait: int, count: int) -> void:
	var length: int = maxi(frames, 1)
	_shake_time = length
	_shake_time_reset = length
	_shake_wait = 0
	_shake_wait_reset = value_wait
	_shake_count = count * 4
	shake_offset = Vector2.ZERO
	var step: float = amplitude / float(length)
	_shake_step = Vector2(step, 0.0) if dir == 1 else Vector2(0.0, step)
	flags |= SHAKE


func stop() -> void:
	flags = 0
	shake_offset = Vector2.ZERO
	for i: int in 3:
		_goal[i] = _value[i]


## Ends every move at its goal at once (playback without waiting).
func finish() -> void:
	if flags & (MOVE | GLIDE):
		for i: int in 3:
			_value[i] = _goal[i]
	flags = 0
	shake_offset = Vector2.ZERO


func tick() -> void:
	if flags == 0:
		return
	if flags & GLIDE:
		_glide_tick += 1
		var t: float = minf(float(_glide_tick) / float(_glide_ticks), 1.0)
		var eased: float = t * t * (3.0 - 2.0 * t)
		for i: int in 3:
			_value[i] = lerpf(_glide_from[i], _goal[i], eased)
		if _glide_tick >= _glide_ticks:
			flags &= ~GLIDE
	if (flags & ~GLIDE) == 0:
		return
	if wait != 0:
		wait -= 1
		return
	wait = wait_reset
	if brake != 0:
		brake -= 1
		if brake == 0:
			for i: int in 3:
				_step[i] *= 0.5
	if flags & MOVE:
		var done: bool = true
		for i: int in 3:
			if not _step_value(i):
				done = false
		steps_taken += 1
		if done:
			flags &= ~MOVE
	if flags & SHAKE:
		if _shake_tick():
			flags &= ~SHAKE


func _step_value(i: int) -> bool:
	var end: float = _goal[i]
	var tolerance: float = 0.000001 * (1.0 + absf(end))
	_value[i] += _step[i]
	if _step[i] < 0.0:
		if _value[i] <= end + tolerance:
			_value[i] = end
			return true
		return false
	if _value[i] >= end - tolerance:
		_value[i] = end
		return true
	return false


func _shake_tick() -> bool:
	if _shake_wait == 0:
		_shake_wait = _shake_wait_reset
		shake_offset += _shake_step
		_shake_time -= 1
		if _shake_time == 0:
			_shake_count -= 1
			_shake_time = _shake_time_reset
			if _shake_count & 1:
				_shake_step = -_shake_step
	else:
		_shake_wait -= 1
	if _shake_count != 0:
		return false
	shake_offset = Vector2.ZERO
	return true
