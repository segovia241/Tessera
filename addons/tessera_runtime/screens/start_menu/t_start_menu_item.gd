class_name TStartMenuItem
extends Resource
## An entry only one in-game menu scene has (`TStartMenuScreen.own_entries`), so a game can add a row
## to its own menu without registering it for every menu (`TStartMenu`). It opens `screen_id`; while
## no scene is registered for that id, choosing it does nothing.

@export var id: StringName = &""
## The row's text: a translation key.
@export var title_key: String = ""
@export var screen_id: StringName = &""
## A texture path the row may show.
@export var icon: String = ""


func to_entry() -> TStartMenu.Entry:
	var made: TStartMenu.Entry = TStartMenu.Entry.new()
	made.id = id
	made.title_key = title_key
	made.screen_id = screen_id
	made.icon = icon
	return made
