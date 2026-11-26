class_name TSummaryMarkings
extends Control
## The six markings of a Pokémon (circle, triangle, square, heart, star, diamond). A click on one
## toggles it; with the pad the page enters it and `cursor` shows which one Interact toggles.

signal changed(markings: int)

## One button per marking, in the order of `TPokemon.MARKINGS`.
@export var buttons: Array[TextureButton] = []
## Textures by `<marking>_on` and `<marking>_off`.
@export var icons: TPartyTextureSet
## Placed over the marking the pad is on while editing.
@export var cursor: Control
## Where the cursor goes relative to the marking it is on.
@export var cursor_offset: Vector2 = Vector2(-1, -1)

var pokemon: TPokemon = null
var selected: int = 0
var editing: bool = false:
	set(value):
		editing = value
		_paint()


func _ready() -> void:
	for i: int in buttons.size():
		if buttons[i] != null:
			buttons[i].pressed.connect(toggle.bind(i))
	_paint()


func show_pokemon(value: TPokemon) -> void:
	pokemon = value
	_paint()


func move(step: int) -> void:
	if buttons.is_empty():
		return
	selected = posmod(selected + step, buttons.size())
	_paint()


func toggle(index: int = selected) -> void:
	if pokemon == null or index < 0 or index >= TPokemon.MARKINGS.size():
		return
	selected = index
	pokemon.set_marking(index, not pokemon.has_marking(index))
	_paint()
	changed.emit(pokemon.markings)


func _paint() -> void:
	for i: int in buttons.size():
		if buttons[i] == null or icons == null or i >= TPokemon.MARKINGS.size():
			continue
		var on: bool = pokemon != null and pokemon.has_marking(i)
		buttons[i].texture_normal = icons.find(TPokemon.MARKINGS[i] + ("_on" if on else "_off"))
	if cursor != null:
		cursor.visible = editing and selected < buttons.size() and buttons[selected] != null
		if cursor.visible:
			cursor.position = buttons[selected].position + cursor_offset
