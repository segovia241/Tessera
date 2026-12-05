class_name TBw2GenderTint
extends Node
## Tints `target` by the player's gender (the save's `player_gender`, `TBw2PlayerLook`): `boy_color`
## or `girl_color` as its `modulate`, when it enters the tree. A grey picture shared by both players
## (a menu's background) takes each one's colour.

## What is tinted. Empty: the parent.
@export var target: CanvasItem
@export var boy_color: Color = Color(0.78, 0.88, 1.0)
@export var girl_color: Color = Color(1.0, 0.82, 0.88)


func _ready() -> void:
	apply()


## Tints `target` for the player of the game being played.
func apply() -> void:
	var tinted: CanvasItem = target if target != null else get_parent() as CanvasItem
	if tinted != null:
		tinted.modulate = color_for(is_girl())


## Whether the player of the game being played is a girl.
static func is_girl() -> bool:
	return TSave.state() != null and TSave.state().get_var(TBw2PlayerLook.GENDER_VAR) == 1


func color_for(girl: bool) -> Color:
	return girl_color if girl else boy_color
