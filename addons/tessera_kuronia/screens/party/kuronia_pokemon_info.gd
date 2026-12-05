class_name TKuroniaPokemonInfo
extends Control
## Quick facts of one Pokémon for Kuronia's party screen: its types, ability, held item, the
## experience left to the next level and its moves with their PP. `show_pokemon` fills the nodes it was given; an egg or no Pokémon hides
## `content`.

## Everything that is hidden without a Pokémon to show.
@export var content: Control
@export var type_badges: Array[TPokemonBadge] = []
@export var ability_label: Label
@export var item_label: Label
## The experience left to the next level, and the bar of the way there: its width goes from 0 to
## `exp_fill_width`.
@export var to_next_label: Label
@export var exp_fill: Control
@export var exp_fill_width: float = 166.0
## One label per move slot, and its PP beside it.
@export var move_labels: Array[Label] = []
@export var pp_labels: Array[Label] = []
@export_group("Texts")
@export var none_key: String = "SUMMARY_NONE"
@export var pp_key: String = "SUMMARY_PP"
## Written in a move slot the Pokémon does not use.
@export var empty_move: String = "-"


func show_pokemon(pokemon: TPokemon) -> void:
	var shown: bool = pokemon != null and not pokemon.egg
	if content != null:
		content.visible = shown
	if not shown:
		return
	var types: PackedStringArray = pokemon.types()
	for i: int in type_badges.size():
		if type_badges[i] == null:
			continue
		type_badges[i].visible = i < types.size()
		if i < types.size():
			type_badges[i].show_type(types[i])
	_write(ability_label, pokemon.ability_name())
	_write(item_label, tr(none_key) if pokemon.item.is_empty() else pokemon.item_name())
	_write(to_next_label, str(pokemon.experience_to_next()))
	if exp_fill != null:
		exp_fill.size.x = roundf(exp_fill_width * pokemon.experience_progress())
	for i: int in move_labels.size():
		var known: bool = i < pokemon.moves.size()
		_write(move_labels[i], pokemon.move_name(i) if known else empty_move)
		if i < pp_labels.size():
			var left: int = pokemon.move_pp[i] if known and i < pokemon.move_pp.size() else 0
			_write(pp_labels[i], tr(pp_key).format({"pp": left, "max": pokemon.move_max_pp(i)}) if known else "")


func _write(label: Label, text: String) -> void:
	if label == null:
		return
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
