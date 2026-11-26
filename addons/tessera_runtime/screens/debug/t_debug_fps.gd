class_name TDebugFps
extends CanvasLayer
## The frames-per-second counter the debug menu shows over the game.

const TEXT_KEY: StringName = &"DEBUG_FPS_VALUE"

## Shows the counter.
@export var label: Label
## Seconds between updates.
@export var interval: float = 0.5

var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or label == null:
		return
	_wait = interval
	label.text = tr(TEXT_KEY).format({"fps": roundi(Engine.get_frames_per_second())})
