@warning_ignore_start("integer_division")
class_name TBattleBallGauge
extends Control
## A side's party gauge at a trainer battle's start, as B2W2's `btlv_b_gauge.c`: a bar and six
## balls, one for each place of the party (one that can fight, one with a status, a fainted one or
## an empty place). The scene places the bar and the balls where they rest (`ball_gauge_foe.tscn`,
## `ball_gauge_player.tscn`, in the DS's pixels, drawn at x2 by the HUD); `slide_in` brings them
## from off the screen as the game does (`BtlvBGauge_SlideTask`): the bar at once and each ball
## `ball_delay` frames after the one before, all moving `ball_speed` pixels a frame and rolling, each
## ball past its place by `overshoot` pixels times its number; once all are there they come back
## `bounce_speed` pixels a frame. Each ball stops on its cell and plays `stop_sound`
## (`empty_sound` for an empty place). The game takes it away at once (`BtlvEffect_DelBallGauge`).

signal finished

enum State { EMPTY, ABLE, FAINTED, STATUS }

## The balls, first place first, each a Sprite2D of `ball_gauge_balls.png` (25 frames).
@export var balls: Array[Sprite2D] = []
## The bar the balls lie on.
@export var bar: Node2D = null
## True for the foe's side: it slides in from the left and its balls roll backwards.
@export var from_left: bool = false
## How far off its place everything starts, in the DS's pixels (`0x80`).
@export var slide_from: float = 128.0
@export var ball_delay: int = 6
@export var ball_speed: float = 12.0
@export var bar_speed: float = 16.0
@export var overshoot: float = 2.0
@export var bounce_speed: float = 2.0
## Frames each cell of a ball's roll shows (462.nanr).
@export var roll_frames: int = 4
## The first cell of each state's roll in the sheet: able, with a status, fainted; and the empty cell.
@export var able_cell: int = 0
@export var status_cell: int = 8
@export var fainted_cell: int = 16
@export var empty_cell: int = 24
@export var start_sound: AudioStream = null
@export var stop_sound: AudioStream = null
@export var empty_sound: AudioStream = null
## How loud the start and the balls play. Measured against the battle music in DeSmuME: the DS
## plays SEQ_SE_TB_KARA's peak 1.4 dB over the music's average and SEQ_SE_TB_START's 2.7 dB under
## it, where the sound files peak at 0 dB and the music averages -16.5 dB.
@export var start_volume_db: float = -17.5
@export var stop_volume_db: float = -15.0
## Frames a second the slide runs at (B2W2's battle: 60).
@export var steps_per_second: float = 60.0

var _rest: Array[Vector2] = []
var _bar_rest: Vector2 = Vector2.ZERO
var _states: Array[int] = []
var _wait: Array[int] = []
var _speed: Array[float] = []
var _end: Array[float] = []
var _age: Array[int] = []
var _bouncing: bool = false
var _busy: bool = false
var _clock: float = 0.0
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for ball: Sprite2D in balls:
		_rest.append(ball.position if ball != null else Vector2.ZERO)
	if bar != null:
		_bar_rest = bar.position
	for i: int in 3:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		if AudioServer.get_bus_index(TBattleMechanicEffect.SFX_BUS) >= 0:
			player.bus = TBattleMechanicEffect.SFX_BUS
		add_child(player)
		_players.append(player)
	set_process(false)


func is_busy() -> bool:
	return _busy


## Shows the gauge with `states` (a `State` for each place, six at most; places past them are
## empty) and slides it in; `finished` comes once everything rests.
func slide_in(states: Array[int]) -> void:
	_states.clear()
	_wait.clear()
	_speed.clear()
	_end.clear()
	_age.clear()
	var direction: float = 1.0 if from_left else -1.0
	for i: int in balls.size():
		var state: int = states[i] if i < states.size() else State.EMPTY
		_states.append(state)
		_wait.append((i + 1) * ball_delay)
		_speed.append(ball_speed * direction)
		_end.append(_rest[i].x + overshoot * (i + 1) * direction)
		_age.append(0)
		var ball: Sprite2D = balls[i]
		if ball != null:
			ball.position = Vector2(_rest[i].x - slide_from * direction, _rest[i].y)
			ball.frame = _rolling_cell(i)
	if bar != null:
		bar.position = Vector2(_bar_rest.x - slide_from * direction, _bar_rest.y)
	visible = true
	_bouncing = false
	_busy = true
	_clock = 0.0
	_play(start_sound, 2, start_volume_db)
	set_process(true)


## Takes the gauge away at once.
func clear() -> void:
	set_process(false)
	visible = false
	if _busy:
		_busy = false
		finished.emit()


func _process(delta: float) -> void:
	_clock += delta * steps_per_second
	while _clock >= 1.0 and _busy:
		_clock -= 1.0
		_step()


func _step() -> void:
	var moving: bool = false
	if not _bouncing:
		var direction: float = 1.0 if from_left else -1.0
		if bar != null and not is_equal_approx(bar.position.x, _bar_rest.x):
			moving = true
			bar.position.x = move_toward(bar.position.x, _bar_rest.x, bar_speed)
		for i: int in balls.size():
			var ball: Sprite2D = balls[i]
			if ball == null:
				continue
			if _wait[i] > 0:
				moving = true
				_wait[i] -= 1
			elif _speed[i] != 0.0:
				moving = true
				ball.position.x += _speed[i]
				_age[i] += 1
				ball.frame = _rolling_cell(i)
				if (ball.position.x - _end[i]) * direction >= 0.0:
					ball.position.x = _end[i]
					_speed[i] = 0.0
					ball.frame = _resting_cell(_states[i])
					_play(empty_sound if _states[i] == State.EMPTY else stop_sound, _next_player, stop_volume_db)
					_next_player ^= 1
		if not moving:
			_bouncing = true
		return
	for i: int in balls.size():
		var ball: Sprite2D = balls[i]
		if ball != null and not is_equal_approx(ball.position.x, _rest[i].x):
			moving = true
			ball.position.x = move_toward(ball.position.x, _rest[i].x, bounce_speed)
	if not moving:
		_busy = false
		set_process(false)
		finished.emit()


func _rolling_cell(index: int) -> int:
	var state: int = _states[index]
	if state == State.EMPTY:
		return empty_cell
	var turn: int = (_age[index] / maxi(roll_frames, 1)) % 8
	if from_left:
		turn = (8 - turn) % 8
	return _resting_cell(state) + turn


func _resting_cell(state: int) -> int:
	match state:
		State.ABLE:
			return able_cell
		State.STATUS:
			return status_cell
		State.FAINTED:
			return fainted_cell
	return empty_cell


## Plays `sound` on player `index` (0 and 1 the balls', 2 the start's) at `volume_db`, cutting
## what it played.
func _play(sound: AudioStream, index: int, volume_db: float) -> void:
	if sound == null or index >= _players.size():
		return
	_players[index].stream = sound
	_players[index].volume_db = volume_db
	_players[index].play()
