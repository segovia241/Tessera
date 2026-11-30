class_name TTitleBoot
extends Node
## The main scene of a game that starts on its title: boots the game systems and opens the screen
## `screen_id`. Set `title_boot.tscn` as the project's main scene. The late boot scripts compile on
## a loader thread while the title shows (`TGameBoot.begin`).

## The screen opened when the game starts.
@export var screen_id: StringName = &"title"


func _ready() -> void:
	TLocale.load_once()
	TGameBoot.begin()
	TGameScreens.open.call_deferred(get_tree(), screen_id)
