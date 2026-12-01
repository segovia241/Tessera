class_name TTitleBoot
extends Node
## The main scene of a game that starts on its title: boots the game systems and opens the screen
## `screen_id`. Set `title_boot.tscn` as the project's main scene. Only the plain boot scripts run
## here (`TGameBoot.begin`); the late ones load behind the loading screen (`TGameLoading`).

## The screen opened when the game starts.
@export var screen_id: StringName = &"title"


func _ready() -> void:
	TLocale.load_once()
	TGameBoot.begin()
	TGameScreens.open.call_deferred(get_tree(), screen_id)
