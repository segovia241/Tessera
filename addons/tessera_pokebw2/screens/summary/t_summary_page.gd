class_name TSummaryPage
extends Control
## One page of the summary screen. The scene holds the parts (rows, bars, pictures, badges...);
## every node in `parts` with a `show_pokemon(pokemon)` method is filled when the Pokémon changes,
## so adding, removing or moving a part needs no code. A page with something to operate (markings,
## moves) extends this and overrides `can_enter`, `enter`, `leave`, `page_action` and
## `overview_action`.

@warning_ignore("unused_signal")
signal action_done(id: StringName, data: Variant)

## Translation key of the page name.
@export var title_key: String = ""
## The parts filled with the Pokémon (anything with `show_pokemon`).
@export var parts: Array[Node] = []
## Translation key of what Interact does on this page from the overview ("" when nothing).
@export var enter_key: String = ""
## Translation key of what Menu (X) does on this page ("" when nothing).
@export var extra_key: String = ""

var pokemon: TPokemon = null
## The pad is operating this page (not the overview).
var entered: bool = false


func show_pokemon(value: TPokemon) -> void:
	pokemon = value
	for part: Node in parts:
		if part != null and part.has_method(&"show_pokemon"):
			part.call(&"show_pokemon", value)
	_shown()


## The page was filled with `pokemon`.
func _shown() -> void:
	pass


## Interact from the overview enters the page.
func can_enter() -> bool:
	return false


func enter() -> void:
	entered = true


func leave() -> void:
	entered = false


## A game action while the page is entered. Return false to go back to the overview.
func page_action(_action: StringName) -> bool:
	return true


## A game action in the overview that the screen does not use itself. True when used.
func overview_action(_action: StringName) -> bool:
	return false
