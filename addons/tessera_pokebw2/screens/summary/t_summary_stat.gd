class_name TSummaryStat
extends Control
## One stat of the summary: its name and its value in the current view (the stat, its IV with the
## Judge's rating, or its EV). The name takes `plus_color` for the stat the nature raises and
## `minus_color` for the one it lowers.

enum View { STATS, IVS, EVS }

## "hp", "atk", "def", "spa", "spd" or "spe".
@export var stat: String = "hp"
@export var name_label: Label
@export var value_label: Label
## Shows the Judge's rating in the IV view.
@export var judge_label: Label
## Color of the name, and of the stat the nature raises and the one it lowers.
@export var normal_color: Color = Color.WHITE
@export var plus_color: Color = Color8(255, 150, 160)
@export var minus_color: Color = Color8(130, 200, 255)
## What `show_pokemon` shows (a stats page changes it with `show_view`).
@export var view: View = View.STATS
## The HP shows what is left too ("113/153") in the stat view.
@export var show_current_hp: bool = true

var value: int = 0


func _ready() -> void:
	if name_label != null:
		name_label.text = TPokemonText.STAT_KEYS.get(stat, stat)


func show_pokemon(pokemon: TPokemon) -> void:
	show_view(pokemon, view)


func show_view(pokemon: TPokemon, which: View) -> void:
	if pokemon == null:
		return
	view = which
	var text: String = ""
	var rating: String = ""
	if view == View.IVS:
		value = int(pokemon.ivs.get(stat, 0))
		text = str(value)
		rating = TPokemonText.judge(value)
	elif view == View.EVS:
		value = int(pokemon.evs.get(stat, 0))
		text = str(value)
	else:
		value = pokemon.stat(stat)
		text = "%d/%d" % [pokemon.hp, value] if stat == "hp" and show_current_hp else str(value)
	if value_label != null:
		value_label.text = text
	if judge_label != null:
		judge_label.text = rating
		judge_label.visible = not rating.is_empty()
	if name_label != null:
		var nature: BattleNature = pokemon.dex_nature()
		var look: Color = normal_color
		if view == View.STATS and nature != null and nature.plus != nature.minus:
			if nature.plus == stat:
				look = plus_color
			elif nature.minus == stat:
				look = minus_color
		name_label.add_theme_color_override(&"font_color", look)
