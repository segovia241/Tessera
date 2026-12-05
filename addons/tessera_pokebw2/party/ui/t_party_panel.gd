class_name TPartyPanel
extends Control
## The party being played, one `TPartyPlate` each, for a screen that shows it beside something else
## (an in-game menu with the party at its side). It fills `plates` in order from `TParty.current()`
## when it enters the tree and again whenever a screen closes (the party screen may have switched or
## healed them); the plates past the party are hidden, or shown empty with `show_empty`.

## The plates, first to last.
@export var plates: Array[TPartyPlate] = []
## Shows the plates past the party as empty plates instead of hiding them.
@export var show_empty: bool = false


func _ready() -> void:
	refresh()


func _enter_tree() -> void:
	if not TGameScreens.events().screen_closed.is_connected(_on_screen_closed):
		TGameScreens.events().screen_closed.connect(_on_screen_closed)


func _exit_tree() -> void:
	if TGameScreens.events().screen_closed.is_connected(_on_screen_closed):
		TGameScreens.events().screen_closed.disconnect(_on_screen_closed)


## Shows the party as it is now.
func refresh() -> void:
	var members: Array[TPokemon] = TParty.current().members
	for i: int in plates.size():
		var plate: TPartyPlate = plates[i]
		if plate == null:
			continue
		var member: TPokemon = members[i] if i < members.size() else null
		plate.leader = i == 0
		plate.visible = member != null or show_empty
		plate.show_pokemon(member, i)


func _on_screen_closed(_screen: TGameScreen, _result: Variant) -> void:
	if is_inside_tree():
		refresh()
