class_name TSummaryMemoLine
extends Control
## One sentence of the trainer memo with a value of the Pokémon inside it ("Naive nature.",
## "Met at Lv. 5."). The sentence is a translation with `{value}`; what comes before and after the
## value goes to `prefix_label` and `suffix_label`, so the value can have its own color.

## What the value is.
@export var field: TSummaryRow.Field = TSummaryRow.Field.NATURE
## Translation key of the sentence, with `{value}`. Empty shows the value alone.
@export var sentence_key: String = ""
## Sentence for a Pokémon hatched from an egg ("" keeps `sentence_key`).
@export var hatched_sentence_key: String = ""
## Hide the line when the Pokémon has no value for the field.
@export var hide_when_empty: bool = true
## Hide the line for a Pokémon hatched from an egg.
@export var hide_when_hatched: bool = false
## Color of the value; transparent keeps the one the label has in the scene.
@export var value_color: Color = Color(0, 0, 0, 0)
@export var prefix_label: Label
@export var value_label: Label
@export var suffix_label: Label

var value_text: String = ""


func _ready() -> void:
	if value_label != null and value_color.a > 0.0:
		value_label.add_theme_color_override(&"font_color", value_color)


func show_pokemon(pokemon: TPokemon) -> void:
	if pokemon == null:
		return
	var hatched: bool = not pokemon.egg_date.is_empty() or not pokemon.egg_location.is_empty()
	value_text = TSummaryRow.text_of(pokemon, field)
	visible = not (hide_when_empty and value_text.is_empty()) and not (hide_when_hatched and hatched)
	var key: String = hatched_sentence_key if hatched and not hatched_sentence_key.is_empty() else sentence_key
	var sentence: String = tr(key) if not key.is_empty() else "{value}"
	var at: int = sentence.find("{value}")
	var before: String = sentence.substr(0, at) if at >= 0 else sentence
	var after: String = sentence.substr(at + 7) if at >= 0 else ""
	if prefix_label != null:
		prefix_label.text = before
		prefix_label.visible = not before.is_empty()
	if value_label != null:
		value_label.text = value_text
	if suffix_label != null:
		suffix_label.text = after
		suffix_label.visible = not after.is_empty()
