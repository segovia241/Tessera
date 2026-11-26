class_name TSummaryMoveDetail
extends Control
## The details of one move: category, power, accuracy and its description.

@export var category_badge: TPokemonBadge
@export var power_label: Label
@export var accuracy_label: Label
@export var description_label: Label
## Shown for a move without power or that never misses.
@export var none_text: String = "-"

var move_id: String = ""


func show_move(pokemon: TPokemon, index: int) -> void:
	var known: bool = pokemon != null and index >= 0 and index < pokemon.moves.size()
	move_id = pokemon.moves[index] if known else ""
	var entry: BattleMove = BattleDex.get_move(move_id) if known else null
	if category_badge != null:
		category_badge.visible = entry != null
		if entry != null:
			category_badge.show_category(entry.category)
	if power_label != null:
		power_label.text = str(entry.base_power) if entry != null and entry.base_power > 0 else none_text
	if accuracy_label != null:
		accuracy_label.text = str(entry.accuracy) if entry != null and not entry.always_hits else none_text
	if description_label != null:
		description_label.text = TPokemonText.move_description(move_id) if entry != null else ""
