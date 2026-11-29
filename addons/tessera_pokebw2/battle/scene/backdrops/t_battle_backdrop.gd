@tool
class_name TBattleBackdrop
extends Node2D
## A battle's background as a scene of its own, put in the stage under the platforms and the
## Pokémon: anything from one colour or one picture to a scene full of detail with its own
## animations. It is drawn as it is, never resized: its origin is the screen's top left corner (the
## screen is 640x360) and it must fill `area`, the part of the stage the battle camera can show
## when it pans and zooms (1280x640 from (-320, -120)), so a picture for it is drawn that big.
##
## `fill` is laid over `area` (a ColorRect for a plain colour). `image` is a picture at its own
## size, centred on the screen; one smaller than `area` leaves the stage uncovered where the
## camera goes, and the editor warns of it. More nodes can be added freely.

const SCREEN_SIZE: Vector2 = Vector2(640.0, 360.0)

## The stage rectangle the battle camera can show (the camera's `bounds`).
@export var area: Rect2 = Rect2(-320.0, -120.0, 1280.0, 640.0):
	set(value):
		area = value
		arrange()
@export var fill: Control:
	set(value):
		fill = value
		arrange()
@export var image: Sprite2D:
	set(value):
		image = value
		arrange()

func _ready() -> void:
	arrange()


## Lays `fill` and `image` out over the stage.
func arrange() -> void:
	if fill != null:
		fill.position = area.position
		fill.size = area.size
	if image != null:
		image.centered = true
		image.position = SCREEN_SIZE * 0.5
	update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = PackedStringArray()
	if image != null and image.texture != null:
		var needed: Vector2 = needed_size()
		var size: Vector2 = image.texture.get_size() * image.scale.abs()
		if size.x < needed.x or size.y < needed.y:
			warnings.append("The picture is %dx%d: it needs %dx%d to cover what the battle camera shows." % [int(size.x), int(size.y), int(needed.x), int(needed.y)])
	return warnings


## The size a picture centred on the screen needs to cover `area`.
func needed_size() -> Vector2:
	var centre: Vector2 = SCREEN_SIZE * 0.5
	return Vector2(maxf(centre.x - area.position.x, area.end.x - centre.x), maxf(centre.y - area.position.y, area.end.y - centre.y)) * 2.0
