class_name TesseraTouchLayer
extends CanvasLayer
## The game's on-screen controller as one global scene (touch_controls.tscn, the autoload
## `TesseraTouchControls` of new projects; `TTouchControls.ensure` adds it in older ones). It draws in
## the screen's own pixels: each frame this layer undoes the window's scaling, and its pad is laid out
## from the physical screen and its safe area on a phone (from the window on a desktop), sized in the
## screen's density-independent pixels. Nothing the game does moves or resizes it: the title, maps,
## battles and menus scaling the window differently, or the window growing as the system bars hide.


@onready var pad: TesseraTouchPad = $TouchPad as TesseraTouchPad


func _ready() -> void:
	TGameBoot.fill_phone_screen()
	name = TTouchControls.LAYER_NAME
	layer = TTouchControls.LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = TTouchControls.wanted()
	pad.global = true
	pad.show_without_touchscreen = true
	pad.position = Vector2.ZERO
	pad.visible = true
	_follow()
	pad._relayout()


func _process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	var root: Window = get_tree().root
	var to_window: Transform2D = root.get_final_transform().affine_inverse()
	if transform != to_window:
		transform = to_window
	var window: Vector2 = Vector2(root.size)
	if pad.size != window:
		pad.size = window
