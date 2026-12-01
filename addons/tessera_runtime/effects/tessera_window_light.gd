@tool
class_name TesseraWindowLight
extends Node2D
## A lit window or glass door on a map for the screen effects (`TesseraScreenEffects`): the glass,
## a rectangle of `size` map pixels from the node's position, glows in `colour` with a halo around
## it, and throws a soft pool of light on the ground in front of the building (from `drop` pixels
## under the glass, where the wall meets the ground), as a shop's windows do at night. How lit it is follows the hour: faint by day (the effects' `window_day`), full once the
## lamps are fully on. Not in pokebw2, whose windows do not light up; a map without these nodes
## looks as before. It does nothing with the effects' light of the hour off.

const GROUP: StringName = &"tessera_window_lights"

## The glass, in map pixels from the node's position (its top-left corner).
@export var size: Vector2 = Vector2(16.0, 12.0):
	set(value):
		size = value
		queue_redraw()
## The light's colour.
@export var colour: Color = Color(1.0, 0.84, 0.52)
## How much the glass brightens its own picture, keeping its drawing (0: only the halo and the
## ground light).
@export_range(0.0, 2.0) var glow: float = 0.6
## How far the halo around the glass reaches, in map pixels (0: none).
@export_range(0.0, 64.0) var halo: float = 8.0
## Map pixels from the bottom of the glass down to the ground in front of the building, where the
## pool of light starts.
@export_range(0.0, 64.0) var drop: float = 3.0
## How far the pool of light reaches over the ground, in map pixels (0: none).
@export_range(0.0, 128.0) var throw_length: float = 18.0
## How much wider than the glass the pool is, for each pixel it reaches.
@export_range(0.0, 2.0) var throw_spread: float = 0.6
## How strong the pool of light is.
@export_range(0.0, 3.0) var throw_energy: float = 1.0


func _enter_tree() -> void:
	add_to_group(GROUP)


## The glass's rectangle in the coordinates of `map`.
func glass_in(map: Node2D) -> Rect2:
	var from: Vector2 = map.to_local(global_position)
	var to: Vector2 = map.to_local(global_position + size * global_scale)
	return Rect2(from, to - from).abs()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(colour, 0.35))
		draw_rect(Rect2(Vector2.ZERO, size), colour, false, 1.0)
