class_name TTouchInput
extends TInputSource
## Input state written by an on-screen control such as TesseraTouchPad.

var held_direction: int = TDir.NONE
var run: bool = false
var _interact_queued: bool = false


func queue_interact() -> void:
	_interact_queued = true


func direction() -> int:
	return held_direction


func run_held() -> bool:
	return run


func interact_pressed() -> bool:
	var pressed: bool = _interact_queued
	_interact_queued = false
	return pressed
