class_name TActionInput
extends TInputSource
## Reads Godot input actions. Missing move actions fall back to the ui_* actions.

var action_up: StringName = &"move_up"
var action_down: StringName = &"move_down"
var action_left: StringName = &"move_left"
var action_right: StringName = &"move_right"
var action_run: StringName = &"run"
var action_interact: StringName = &"interact"

var _up: StringName
var _down: StringName
var _left: StringName
var _right: StringName


func _init() -> void:
	_up = action_up if InputMap.has_action(action_up) else &"ui_up"
	_down = action_down if InputMap.has_action(action_down) else &"ui_down"
	_left = action_left if InputMap.has_action(action_left) else &"ui_left"
	_right = action_right if InputMap.has_action(action_right) else &"ui_right"


func direction() -> int:
	if Input.is_action_pressed(_up):
		return TDir.UP
	if Input.is_action_pressed(_down):
		return TDir.DOWN
	if Input.is_action_pressed(_left):
		return TDir.LEFT
	if Input.is_action_pressed(_right):
		return TDir.RIGHT
	return TDir.NONE


func run_held() -> bool:
	return InputMap.has_action(action_run) and Input.is_action_pressed(action_run)


func interact_pressed() -> bool:
	if InputMap.has_action(action_interact):
		return Input.is_action_just_pressed(action_interact)
	return Input.is_action_just_pressed(&"ui_accept")
