class_name TBw2GenderIcons
extends Node
## A girl's icons for an in-game menu: when the player is a girl (the save's `player_gender`,
## `TBw2PlayerLook`), `girl_icons` and `girl_selected_icons` take the place of the menu's own by
## entry id, as Black 2's field menu gives her her own Bag and Pokédex (`FIELD_MENU_ICON_FILES`).
## Put it inside the menu screen: it changes the icons before the rows are made.

## The menu whose icons change. Empty: the parent.
@export var menu: TStartMenuScreen
@export var girl_icons: Dictionary[StringName, Texture2D] = {}
@export var girl_selected_icons: Dictionary[StringName, Texture2D] = {}


func _ready() -> void:
	apply()


func apply() -> void:
	var target: TStartMenuScreen = menu if menu != null else get_parent() as TStartMenuScreen
	if target == null or not TBw2GenderTint.is_girl():
		return
	for id: StringName in girl_icons:
		target.entry_icons[id] = girl_icons[id]
	for id: StringName in girl_selected_icons:
		target.entry_selected_icons[id] = girl_selected_icons[id]
