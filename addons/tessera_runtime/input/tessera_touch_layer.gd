class_name TesseraTouchLayer
extends CanvasLayer
## The game's on-screen controller as one global scene (touch_controls.tscn, the autoload
## `TesseraTouchControls` of new projects; `TTouchControls.ensure` adds it in older ones): a layer
## above the screens and the travel fade with the pad anchored to the whole game picture, which
## Godot's stretch settings scale with everything else. It lives for the whole run.


@onready var pad: TesseraTouchPad = $TouchPad as TesseraTouchPad


func _ready() -> void:
	name = TTouchControls.LAYER_NAME
	visible = TTouchControls.wanted()
	pad.global = true
