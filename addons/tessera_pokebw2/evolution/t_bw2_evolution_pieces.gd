class_name TBw2EvolutionPieces
extends RefCounted
## The pieces of B2W2's evolution scene (`shinka_demo_view.c`), frame by frame as the original: the
## 96-pixel sprite is cut in 18 by 18 pieces that fly up two a frame into a spinning helix (they
## turn white there), the old form's pieces give way to the new one's two a frame from the middle
## rows out, and the pieces fly back home two a frame from the last. Positions are in the scene's 3D
## units (the sprite is `SPRITE_WIDTH` wide, the camera 100 units away); `project` gives the screen.
@warning_ignore_start("integer_division")

const SPRITE_WIDTH: float = 36.397023
const SPRITE_PIXELS: int = 96
const ROWS: int = 18
const COLUMNS: int = 18
const TURN_PIECES: int = COLUMNS * 3
const HELIX_HEIGHT: float = 44.0
const HELIX_TOP: float = 22.0
const HELIX_RADIUS_MIN: float = 10.0
const HELIX_RADIUS_MAX: float = 20.0
const ARRIVED_DIST_SQ: float = 0x11ac / 4096.0
const FULL_TURN: int = 0x10000
const START_SPEED: int = 0x600
const SPEED_STEP: int = 0x20
const SPEED_UP_FRAMES: int = 100
const SLOW_FROM: int = 200
const SLOW_TO: int = 240
const HIDE_AFTER: int = 30
const CAMERA_Z: float = 100.0
const FOV_TAN: float = 0.36397023
## Where the pieces sit (`EvolutionDemoView_SetPiecesPosition(view, 0, FX32_CONST(-0.5), 0)`).
const OFFSET: Vector3 = Vector3(0.0, -0.5, 0.0)
## The white fade, as the palette fade: 0 (colors) to 31 (white), one step a frame.
const WHITE: int = 31

enum Move { START, GATHER, SPIN, RETURN, DONE }
enum Piece { WAIT, GATHER, SPIN, RETURN, HOME }
enum State { IDLE, GATHERED, WHITENING, WHITE_DONE, RETURNED, UNWHITENING }


class Bit:
	extends RefCounted
	var pos: Vector3 = Vector3.ZERO
	var prev: Vector3 = Vector3.ZERO
	var home: Vector3 = Vector3.ZERO
	var target: Vector3 = Vector3.ZERO
	var velocity: Vector3 = Vector3.ZERO
	var angle: int = 0
	var height: float = 0.0
	var radius: float = 0.0
	var state: int = Piece.WAIT
	var frame: int = 0
	## The old form's piece (0) or 1 shown; the new form's piece shown (`new_alpha`).
	var old_shown: bool = true
	var new_shown: bool = false
	var row: int = 0
	var column: int = 0


var bits: Array[Bit] = []
var move: int = Move.START
var state: int = State.IDLE
var angle: int = 0
var angle_speed: int = 0
var frame: int = 0
var fade: int = WHITE
var fade_step: int = 0
var hide_back: Vector2i = Vector2i(COLUMNS - 1, ROWS / 2 - 1)
var hide_front: Vector2i = Vector2i(0, ROWS / 2)
## Stopped by B: no more swapping of forms is wanted by the caller (the original lets it go on).
var cancelled: bool = false


func _init() -> void:
	var size: float = SPRITE_WIDTH / COLUMNS
	var left: float = -SPRITE_WIDTH / 2.0 + size / 2.0
	var top: float = SPRITE_WIDTH / 2.0 - size / 2.0
	for row: int in ROWS:
		for column: int in COLUMNS:
			var bit: Bit = Bit.new()
			bit.row = row
			bit.column = column
			bit.home = Vector3(left + size * column, top - size * row, 0.0)
			bit.pos = bit.home
			_aim(bit)
			bits.append(bit)


## The helix place of a piece and its first step toward it (`EvolutionDemoPieces_Start`).
func _aim(bit: Bit) -> void:
	var turn: int = bit.row / 3
	var index: int = 0
	var half: int = COLUMNS / 2
	var left_half: bool = bit.column < half
	var column: int = bit.column if left_half else bit.column - half
	index = column * 6 + (bit.row % 3) * 2 + (0 if left_half else 1)
	bit.angle = (index << 16) / TURN_PIECES
	bit.height = HELIX_TOP - turn * (HELIX_HEIGHT / 6.0) - index * (HELIX_HEIGHT / 6.0 / TURN_PIECES)
	var y: float = bit.height
	bit.radius = HELIX_RADIUS_MIN + (HELIX_RADIUS_MAX - HELIX_RADIUS_MIN) * y * y / HELIX_HEIGHT / HELIX_HEIGHT * 2.0 * 2.0
	var a: float = TAU * bit.angle / FULL_TURN
	bit.target = Vector3(bit.radius * cos(a), bit.height, bit.radius * sin(a))
	var delta: Vector3 = bit.target - bit.pos
	var dist_xz: float = Vector2(delta.x, delta.z).length()
	var dist_y: float = absf(delta.y)
	bit.velocity.x = delta.x / dist_xz if dist_xz > 1.0 else delta.x
	bit.velocity.z = delta.z / dist_xz if dist_xz > 1.0 else delta.z
	bit.velocity.y = delta.y / dist_y if dist_y > 1.0 else delta.y


## Starts white and fades to the colors (`EvolutionDemoView_UnwhitenPieces`).
func unwhiten() -> void:
	state = State.UNWHITENING
	fade = WHITE
	fade_step = -1


func is_idle() -> bool:
	return state == State.IDLE


func is_returned() -> bool:
	return state == State.RETURNED


func is_moving() -> bool:
	return move == Move.GATHER or move == Move.SPIN


## One frame (`EvolutionDemoView_RunPieces` and `EvolutionDemoPieces_Update`).
func step(moving: bool) -> void:
	if moving:
		_move()
		if state == State.GATHERED:
			state = State.WHITENING
			fade_step = 1
	_update_fade()


func _update_fade() -> void:
	if fade_step != 0:
		fade = clampi(fade + fade_step, 0, WHITE)
		if (fade_step > 0 and fade == WHITE) or (fade_step < 0 and fade == 0):
			fade_step = 0
	if state == State.WHITENING and fade_step == 0:
		state = State.WHITE_DONE
	elif state == State.UNWHITENING and fade_step == 0:
		state = State.IDLE


func _spin_pos(bit: Bit) -> Vector3:
	var a: float = TAU * ((bit.angle + angle) % FULL_TURN) / FULL_TURN
	return Vector3(bit.radius * cos(a), bit.height, -bit.radius * sin(a))


func _move() -> void:
	angle = (angle + angle_speed) % FULL_TURN
	for bit: Bit in bits:
		bit.prev = bit.pos
	match move:
		Move.START:
			move = Move.GATHER
			frame = 0
			angle_speed = START_SPEED
		Move.GATHER:
			_gather()
		Move.SPIN:
			_spin()
		Move.RETURN:
			_return()


func _gather() -> void:
	var done: bool = true
	var free: int = 2
	for bit: Bit in bits:
		match bit.state:
			Piece.WAIT:
				if free > 0:
					free -= 1
					bit.frame = 0
					bit.state = Piece.GATHER
				done = false
			Piece.GATHER:
				if bit.frame == 0:
					bit.pos += bit.velocity
					bit.frame += 1
				else:
					var delta: Vector3 = bit.target - bit.pos
					var sq_xz: float = delta.x * delta.x + delta.z * delta.z
					var sq_y: float = delta.y * delta.y
					if sq_xz < ARRIVED_DIST_SQ and sq_y < ARRIVED_DIST_SQ:
						bit.pos = _spin_pos(bit)
						bit.frame = 0
						bit.state = Piece.SPIN
					else:
						if sq_xz < ARRIVED_DIST_SQ:
							bit.pos.x = bit.target.x
							bit.pos.z = bit.target.z
						else:
							var inv: float = 1.0 / sqrt(sq_xz)
							bit.pos.x += (bit.pos.x - bit.prev.x) * 0.1 + delta.x * inv * 0.875
							bit.pos.z += (bit.pos.z - bit.prev.z) * 0.1 + delta.z * inv * 0.875
						if sq_y < ARRIVED_DIST_SQ and sq_xz >= ARRIVED_DIST_SQ:
							bit.pos.y = bit.target.y
						else:
							bit.pos.y += (bit.pos.y - bit.prev.y) * 0.1 + (0.875 if delta.y >= 0.0 else -0.875)
						bit.frame += 1
				done = false
			Piece.SPIN:
				bit.pos = _spin_pos(bit)
	if done:
		move = Move.SPIN
		if state != State.GATHERED and state != State.WHITENING:
			state = State.GATHERED


func _spin() -> void:
	if frame < SPEED_UP_FRAMES:
		angle_speed += SPEED_STEP
	if frame >= SLOW_FROM and frame < SLOW_TO:
		angle_speed -= SPEED_STEP
	for bit: Bit in bits:
		bit.pos = _spin_pos(bit)
	if state == State.WHITE_DONE and frame >= HIDE_AFTER:
		_swap_next()
	if hide_back.y < 0 and hide_front.y >= ROWS and frame >= SLOW_TO:
		move = Move.RETURN
		frame = 0
	else:
		frame += 1


## Hides the next old piece from each end of the middle and shows the new form's there.
func _swap_next() -> void:
	if hide_back.y >= 0 and hide_back.x >= 0:
		_swap(hide_back.y, hide_back.x)
		if hide_back.x - 1 < 0:
			hide_back = Vector2i(COLUMNS - 1, hide_back.y - 1)
		else:
			hide_back.x -= 1
	if hide_front.y < ROWS and hide_front.x < COLUMNS:
		_swap(hide_front.y, hide_front.x)
		if hide_front.x + 1 >= COLUMNS:
			hide_front = Vector2i(0, hide_front.y + 1)
		else:
			hide_front.x += 1


func _swap(row: int, column: int) -> void:
	var bit: Bit = bits[row * COLUMNS + column]
	bit.old_shown = false
	bit.new_shown = true


func _return() -> void:
	var done: bool = true
	var free: int = 2
	for i: int in range(bits.size() - 1, -1, -1):
		var bit: Bit = bits[i]
		match bit.state:
			Piece.SPIN:
				if free > 0:
					free -= 1
					bit.frame = 0
					bit.state = Piece.RETURN
				else:
					bit.pos = _spin_pos(bit)
				done = false
			Piece.RETURN:
				if bit.frame == 0:
					bit.pos = _spin_pos(bit)
					var delta: Vector3 = bit.pos - bit.prev
					var sq_xz: float = delta.x * delta.x + delta.z * delta.z
					var step_xz: Vector2 = Vector2(delta.x, delta.z)
					if sq_xz > 1.0:
						step_xz = step_xz / sqrt(sq_xz)
					var step_y: float = delta.y
					if delta.y * delta.y > 1.0:
						step_y = 1.0 if delta.y >= 0.0 else -1.0
					bit.pos += Vector3(step_xz.x, step_y, step_xz.y)
					bit.frame += 1
				else:
					var home: Vector3 = bit.home - bit.pos
					var sq_xz: float = home.x * home.x + home.z * home.z
					var sq_y: float = home.y * home.y
					if sq_xz < ARRIVED_DIST_SQ and sq_y < ARRIVED_DIST_SQ:
						bit.pos = bit.home
						bit.frame = 0
						bit.state = Piece.HOME
					else:
						var step_xz: Vector2 = Vector2(home.x, home.z)
						if sq_xz > 1.0:
							step_xz = step_xz / sqrt(sq_xz)
						var step_y: float = home.y
						if sq_y > 1.0:
							step_y = 1.0 if home.y >= 0.0 else -1.0
						bit.pos += Vector3(step_xz.x, step_y, step_xz.y)
				done = false
	if done:
		move = Move.DONE
		state = State.RETURNED


## Where a point of the pieces' space lands on the 256x192 screen, and its scale (pixels per unit).
static func project(point: Vector3) -> Vector3:
	var world: Vector3 = point + OFFSET
	var depth: float = maxf(1.0, CAMERA_Z - world.z)
	var per_unit: float = 96.0 / (FOV_TAN * depth)
	return Vector3(128.0 + world.x * per_unit, 96.0 - world.y * per_unit, per_unit)
