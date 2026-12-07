class_name TTitleScreen
extends TGameScreen
## The title of the game (screen id `title`). Everything shown is in the scene: its
## `AnimationPlayer` holds the intro cinematic, the entrance of the title, the looping title and
## the way out, and a game maker replaces art, timing and music there. This script only plays them
## in order: any press skips the intro (and the entrance), a press on the title leaves to
## `next_screen`, and after `idle_seconds` on the title the intro plays again. When the player has
## an animation named `RESET` it is applied before each animation starts, so each one only keys
## what it changes.

signal phase_changed(phase: Phase)

enum Phase { NONE, INTRO, ENTER, TITLE, LEAVE }

const SCREEN_ID: StringName = &"title"
const RESET_ANIMATION: StringName = &"RESET"

## Holds the animations named below. An animation that does not exist is skipped.
@export var animations: AnimationPlayer
## The cinematic played first (logos, copyright, intro scenes). Any press skips it.
@export var intro_animation: StringName = &"intro"
## How the title appears. A press skips it.
@export var enter_animation: StringName = &"title_enter"
## The title waiting for a press. Make it loop.
@export var title_animation: StringName = &"title"
## Played after the press, before the next screen opens (a fade out).
@export var leave_animation: StringName = &"title_leave"
## Played when the title shows again after the screen it opened closes (a menu drawn over the
## title, cancelled), in place of the entrance. Empty, or missing, plays the entrance again.
@export var return_animation: StringName = &""
## The screen opened after the press.
@export var next_screen: StringName = &"title_menu"
## Seconds on the title without a press after which the intro plays again. 0 never replays it.
@export var idle_seconds: float = 0.0
## The game actions that skip the intro and the entrance.
@export var skip_actions: Array[StringName] = [&"interact", &"cancel", &"pause", &"menu"]
## The game actions that leave the title.
@export var press_actions: Array[StringName] = [&"interact", &"pause"]
## Played when a press leaves the title (a button, a click or a tap), on the UI bus.
@export var press_sound: AudioStream

var phase: Phase = Phase.NONE
var idle_time: float = 0.0
var intro_plays: int = 0


func _opened() -> void:
	TGameBoot.begin()
	if animations != null and not animations.animation_finished.is_connected(_on_animation_finished):
		animations.animation_finished.connect(_on_animation_finished)
	if args.get("skip_intro", false) == true:
		show_title()
	else:
		play_intro()


func _resumed(_child: TGameScreen, _child_result: Variant) -> void:
	_set_phase(Phase.ENTER)
	if return_animation == &"" or not _play(return_animation):
		show_title()


func _action(action_name: StringName) -> bool:
	if phase == Phase.TITLE:
		if press_actions.has(action_name):
			press()
	elif skip_actions.has(action_name):
		press()
	return true


func _input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var pressed: bool = mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if touch != null and touch.pressed and not Input.is_emulating_mouse_from_touch():
		pressed = true
	if pressed:
		press()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if phase != Phase.TITLE or idle_seconds <= 0.0 or is_closing or not is_top():
		return
	idle_time += delta
	if idle_time >= idle_seconds:
		play_intro()


## What any button, click or tap does: skips the intro or the entrance, or leaves the title.
func press() -> void:
	match phase:
		Phase.INTRO:
			show_title()
		Phase.ENTER:
			loop_title()
		Phase.TITLE:
			leave()


func play_intro() -> void:
	intro_plays += 1
	_set_phase(Phase.INTRO)
	if not _play(intro_animation):
		show_title()


func show_title() -> void:
	_set_phase(Phase.ENTER)
	if not _play(enter_animation):
		loop_title()


func loop_title() -> void:
	idle_time = 0.0
	_set_phase(Phase.TITLE)
	_play(title_animation)


func leave() -> void:
	_set_phase(Phase.LEAVE)
	TAudio.play_ui(press_sound)
	if not _play(leave_animation):
		_open_next()


func _set_phase(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)


func _play(animation: StringName) -> bool:
	if animations == null:
		return false
	if animations.has_animation(RESET_ANIMATION):
		animations.play(RESET_ANIMATION)
		animations.advance(0.0)
	if animation == &"" or not animations.has_animation(animation):
		animations.stop()
		return false
	animations.play(animation)
	animations.advance(0.0)
	return true


func _on_animation_finished(animation: StringName) -> void:
	if is_closing:
		return
	if phase == Phase.INTRO and animation == intro_animation:
		show_title()
	elif phase == Phase.ENTER and (animation == enter_animation or animation == return_animation):
		loop_title()
	elif phase == Phase.LEAVE and animation == leave_animation:
		_open_next()


func _open_next() -> void:
	if next_screen == &"" or open(next_screen) == null:
		loop_title()
