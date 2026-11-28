class_name TBw2SeasonBanner
extends Control
## The season banner of Black 2 / White 2 (`src/ov035/event_season_banner.c`): a black screen with
## the name of the season that fades in from black, stays and leaves. When several seasons went by,
## each one shows in turn up to the new one; the ones in between are shorter and fade to black, the
## last one blends into the map. States `INIT`, `LOAD`, `FADE_IN`, `STAY`, `FADE_OUT`, `END`; each
## lasts its duration + 1 frame (B2W2 moves on when `duration < timer`). The field banner runs at the
## field's 30 frames per second (one frame every two physics ticks) and A skips the stay; the
## standalone one (game start) runs at 60. The scene is the design: the script reaches its nodes only
## through the exported properties.
@warning_ignore_start("integer_division")

signal finished
signal state_changed(state: int, season: int)

enum Type { FIELD, STANDALONE }
enum State { INIT, LOAD, FADE_IN, STAY, FADE_OUT, END }

const PHYSICS_FPS: int = 60

## The node faded and blended (its modulate). Empty: this one.
@export var fade_target: CanvasItem
## Shows the season's picture.
@export var picture: TextureRect
## Pictures of spring, summer, autumn and winter.
@export var pictures: Array[Texture2D] = []

@export_group("Timing")
## Banner frames per second on a map and at the game start.
@export var field_fps: int = 30
@export var standalone_fps: int = 60
@export var field_fade_in: int = 10
@export var field_stay: int = 60
@export var field_stay_between: int = 30
@export var field_fade_out: int = 20
@export var field_fade_out_between: int = 10
@export var standalone_fade_in: int = 30
@export var standalone_stay: int = 120
@export var standalone_fade_out: int = 60

var type: Type = Type.FIELD
var first_season: int = 0
var last_season: int = 0
var season: int = 0
var state: State = State.INIT
var timer: int = 0
var duration: int = 0
var cancelled: bool = false
var done: bool = false
## Advance with the physics ticks. Off: call [method tick] or [method step] (tests).
var auto_advance: bool = true
var frames: int = 0
var ticks: int = 0
## [state, season, banner frame it started at] of every state, in order.
var history: Array[PackedInt32Array] = []

var _started: bool = false


## Shows seasons from `first` to `last` (B2W2 is given the season before `first`, since LOAD moves
## to the next one).
func setup(first: int, last: int, banner_type: Type = Type.FIELD) -> void:
	type = banner_type
	first_season = posmod(first, 4)
	last_season = posmod(last, 4)
	season = posmod(first_season - 1, 4)
	state = State.INIT
	timer = 0
	frames = 0
	ticks = 0
	done = false
	cancelled = false
	history.clear()
	_started = true
	_set_brightness(-16)
	_set_alpha(1.0)
	_process_state(State.INIT)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _started:
		_set_brightness(-16)


func _physics_process(_delta: float) -> void:
	if auto_advance and _started and not done:
		tick()


func fps() -> int:
	return standalone_fps if type == Type.STANDALONE else field_fps


## One physics tick: the banner advances one frame every 60 / fps ticks.
func tick() -> void:
	ticks += 1
	if ticks % maxi(1, PHYSICS_FPS / maxi(1, fps())) == 0:
		step()


## One banner frame (`EventSeasonBanner_Callback`).
func step() -> void:
	if done:
		return
	frames += 1
	match state:
		State.FADE_IN, State.FADE_OUT:
			_update_fx()
		State.END:
			_end()
			return
	if type == Type.FIELD and TGameInput.is_just_pressed(&"interact"):
		cancelled = true
	timer += 1
	var next_state: State = _next_state()
	if next_state != state:
		_process_state(next_state)


## Skips the stay of this season and the ones left, as pressing A.
func skip() -> void:
	if type == Type.FIELD:
		cancelled = true


func fade_in_time() -> int:
	return standalone_fade_in if type == Type.STANDALONE else field_fade_in


func fade_out_time() -> int:
	if type == Type.STANDALONE:
		return standalone_fade_out
	return field_fade_out if season == last_season else field_fade_out_between


func stay_time() -> int:
	if type == Type.STANDALONE:
		return standalone_stay
	return field_stay if season == last_season else field_stay_between


## Opacity over the map (1 covers it) and brightness (0 black, 1 normal).
func opacity() -> float:
	return _target().modulate.a


func brightness() -> float:
	return _target().modulate.r


func _next_state() -> State:
	match state:
		State.INIT:
			return State.LOAD
		State.LOAD:
			return State.FADE_IN
		State.FADE_IN:
			if duration < timer:
				return State.STAY
		State.STAY:
			if duration < timer or cancelled:
				return State.FADE_OUT
		State.FADE_OUT:
			if duration < timer:
				return State.END if season == last_season else State.LOAD
	return state


func _process_state(new_state: State) -> void:
	match new_state:
		State.LOAD:
			season = posmod(season + 1, 4)
			if picture != null:
				picture.texture = pictures[season] if season < pictures.size() else null
		State.FADE_IN:
			_set_brightness(-16)
			duration = fade_in_time()
		State.STAY:
			duration = stay_time()
		State.FADE_OUT:
			duration = fade_out_time()
	state = new_state
	timer = 0
	history.append(PackedInt32Array([int(new_state), season, frames]))
	state_changed.emit(int(new_state), season)


func _update_fx() -> void:
	var t: float = float(timer) / float(maxi(1, duration))
	if state == State.FADE_IN:
		_set_brightness(int(t * 16.0 - 16.0))
	elif type == Type.FIELD and season == last_season:
		_set_brightness(0)
		_set_alpha(float(16 - int(t * 16.0)) / 16.0)
	else:
		_set_brightness(int(0.0 - t * 16.0))


func _set_brightness(b: int) -> void:
	var v: float = float(16 + clampi(b, -16, 0)) / 16.0
	var target: CanvasItem = _target()
	target.modulate = Color(v, v, v, target.modulate.a)


func _set_alpha(a: float) -> void:
	var target: CanvasItem = _target()
	target.modulate.a = a


func _target() -> CanvasItem:
	return fade_target if fade_target != null else self


func _end() -> void:
	done = true
	visible = false
	finished.emit()
