class_name TActionInput
extends TInputSource
## Reads the player's movement, run and interact through TGameInput, so the keyboard, gamepads and
## TesseraTouchPad all drive the player the same way.

var action_up: StringName = &"move_up"
var action_down: StringName = &"move_down"
var action_left: StringName = &"move_left"
var action_right: StringName = &"move_right"
var action_run: StringName = &"run"
var action_interact: StringName = &"interact"


func direction() -> int:
	if TGameInput.is_pressed(action_up):
		return TDir.UP
	if TGameInput.is_pressed(action_down):
		return TDir.DOWN
	if TGameInput.is_pressed(action_left):
		return TDir.LEFT
	if TGameInput.is_pressed(action_right):
		return TDir.RIGHT
	return TDir.NONE


func run_held() -> bool:
	return TGameInput.is_pressed(action_run)


func interact_pressed() -> bool:
	return TGameInput.is_just_pressed(action_interact)
