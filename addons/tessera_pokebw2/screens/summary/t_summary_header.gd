class_name TSummaryHeader
extends Control
## The identity bar of the summary: the ball, the name, the shiny star, the gender, the level, the
## status icon (fainted first, then the status, then "PKRS" with Pokérus), the face of a cured
## Pokérus and the dex number. Every node is optional: remove one and it is simply not shown.

@export_group("Nodes")
@export var ball_icon: TextureRect
@export var name_label: Label
@export var shiny_icon: Control
@export var cured_icon: Control
@export var gender_label: Label
@export var level_label: Label
@export var status_icon: TextureRect
@export var number_label: Label
@export_group("Look")
## Ball icons by item id.
@export var balls: TPartyTextureSet
## Status icons by key (`brn`, `par`, `slp`, `frz`, `psn`, `tox`, `fnt`, `pkrs`).
@export var status_icons: TPartyTextureSet
@export var male_material: Material
@export var female_material: Material
## Translation keys with `{level}` and `{number}`.
@export var level_key: String = "SUMMARY_LEVEL"
@export var number_key: String = "SUMMARY_NUMBER"

var status_shown: String = ""


func show_pokemon(pokemon: TPokemon) -> void:
	if pokemon == null:
		return
	if ball_icon != null and balls != null:
		ball_icon.texture = balls.find(pokemon.ball)
	if name_label != null:
		name_label.text = pokemon.display_name()
	if shiny_icon != null:
		shiny_icon.visible = pokemon.shiny
	if cured_icon != null:
		cured_icon.visible = pokemon.is_pokerus_cured() and not pokemon.egg
	if gender_label != null:
		gender_label.text = "♂" if pokemon.gender == "M" else ("♀" if pokemon.gender == "F" else "")
		gender_label.material = female_material if pokemon.gender == "F" else male_material
	if level_label != null:
		level_label.text = tr(level_key).format({"level": pokemon.level})
	if number_label != null:
		number_label.text = tr(number_key).format({"number": "%03d" % pokemon.dex_number()})
	status_shown = pokemon.status_key()
	if status_icon != null:
		var icon: Texture2D = status_icons.find(status_shown) if status_icons != null and not status_shown.is_empty() else null
		status_icon.texture = icon
		status_icon.visible = icon != null
