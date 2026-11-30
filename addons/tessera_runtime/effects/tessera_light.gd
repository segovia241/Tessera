class_name TesseraLight
extends Node2D
## A light on a map for the screen effects' night (`TesseraScreenEffects`): a street lamp, a window.
## Place the node where the light is; at night the map around it keeps its own colours and takes the
## light's tint, fading out at `radius`. It does nothing by day or with the effects off.

const GROUP: StringName = &"tessera_lights"

## How far the light reaches, in map pixels.
@export var radius: float = 56.0
## The light's colour.
@export var colour: Color = Color(1.0, 0.86, 0.58)
## How strong it is at its centre (1: the map shows as by day there).
@export_range(0.0, 3.0) var energy: float = 1.0


func _enter_tree() -> void:
	add_to_group(GROUP)
