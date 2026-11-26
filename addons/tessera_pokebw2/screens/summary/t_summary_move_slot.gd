class_name TSummaryMoveSlot
extends BaseButton
## One move in the list of the moves page: its type, name and PP. `cursor_frame` shows while it is
## the selected move and `marked_frame` while it waits to change places with another.

@export var type_badge: TPokemonBadge
@export var category_badge: TPokemonBadge
@export var name_label: Label
@export var pp_label: Label
@export var cursor_frame: Control
@export var marked_frame: Control
## Translation key with `{pp}` and `{max}`.
@export var pp_key: String = "SUMMARY_PP"
## Shown as the name and the PP of a slot without a move.
@export var empty_text: String = "-----"
@export var empty_pp_text: String = "--"

var move_id: String = ""
var index: int = 0


func show_move(pokemon: TPokemon, at: int) -> void:
	index = at
	var known: bool = pokemon != null and at >= 0 and at < pokemon.moves.size()
	move_id = pokemon.moves[at] if known else ""
	var entry: BattleMove = BattleDex.get_move(move_id) if known else null
	if name_label != null:
		name_label.text = pokemon.move_name(at) if known else empty_text
	if pp_label != null:
		pp_label.text = tr(pp_key).format({"pp": pokemon.move_pp[at] if at < pokemon.move_pp.size() else 0, "max": pokemon.move_max_pp(at)}) if known else empty_pp_text
	if type_badge != null:
		type_badge.visible = entry != null
		if entry != null:
			type_badge.show_type(entry.get_type_name())
	if category_badge != null:
		category_badge.visible = entry != null
		if entry != null:
			category_badge.show_category(entry.category)


func set_selected(value: bool) -> void:
	if cursor_frame != null:
		cursor_frame.visible = value


func set_marked(value: bool) -> void:
	if marked_frame != null:
		marked_frame.visible = value
