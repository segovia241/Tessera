class_name TBw2Pointer
extends RefCounted
## How the New Game rules screen's parts tell a mouse from a finger: a mouse moving over a part
## selects it (hover), a finger does not, so the first tap selects and the second one chooses.


## Whether `event` is a real mouse moving (not the mouse Godot makes from a touch).
static func is_hover(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	return motion != null and motion.device != InputEvent.DEVICE_ID_EMULATION
