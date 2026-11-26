class_name TSummaryRow
extends Control
## One line of the summary: a name and a value of the Pokémon. `field` chooses the value, so a
## page shows other data by changing a property of a row, or by adding and removing rows.

enum Field { SPECIES, DEX_NUMBER, NICKNAME, LEVEL, HP, ABILITY, NATURE, ITEM, EXPERIENCE, TO_NEXT_LEVEL, FRIENDSHIP,
	BALL, OT_NAME, OT_ID, MET_DATE, MET_LOCATION, MET_LEVEL, EGG_DATE, EGG_LOCATION, CHARACTERISTIC, TERA_TYPE,
	DYNAMAX_LEVEL, GIGANTAMAX, POKERUS, GENDER, EV_TOTAL, ABILITY_DESCRIPTION }

## What the value shows.
@export var field: Field = Field.SPECIES
## Translation key of the name.
@export var name_key: String = ""
## Translation key of the name for a Pokémon hatched from an egg ("" keeps `name_key`).
@export var hatched_name_key: String = ""
## Hide the row when the Pokémon has no value for the field.
@export var hide_when_empty: bool = false
## Hide the row for a Pokémon hatched from an egg.
@export var hide_when_hatched: bool = false
## Shown when the field has no value and the row stays visible (a text or a translation key).
@export var empty_text: String = "-"
@export_group("Nodes")
@export var name_label: Label
@export var value_label: Label
@export_group("Look")
## Color of the value; transparent keeps the one the label has in the scene.
@export var value_color: Color = Color(0, 0, 0, 0)
## Color the value by the original trainer's gender (`OT_NAME`).
@export var color_by_trainer_gender: bool = false
@export var male_color: Color = Color8(13, 51, 255)
@export var female_color: Color = Color8(242, 26, 26)

var value_text: String = ""


func _ready() -> void:
	if name_label != null:
		name_label.text = name_key
	if value_label != null and value_color.a > 0.0:
		value_label.add_theme_color_override(&"font_color", value_color)


func show_pokemon(pokemon: TPokemon) -> void:
	if pokemon == null:
		return
	var hatched: bool = not pokemon.egg_date.is_empty() or not pokemon.egg_location.is_empty()
	value_text = text_of(pokemon, field)
	if hide_when_empty or hide_when_hatched:
		visible = not (hide_when_empty and value_text.is_empty()) and not (hide_when_hatched and hatched)
	if name_label != null:
		name_label.text = hatched_name_key if hatched and not hatched_name_key.is_empty() else name_key
	if value_label != null:
		value_label.text = value_text if not value_text.is_empty() else tr(empty_text)
		if color_by_trainer_gender:
			value_label.add_theme_color_override(&"font_color", female_color if pokemon.ot_gender == "F" else male_color)


## The text of `which` for `pokemon`, "" when it has none.
static func text_of(pokemon: TPokemon, which: Field) -> String:
	match which:
		Field.SPECIES:
			return pokemon.species_name()
		Field.DEX_NUMBER:
			return "%03d" % pokemon.dex_number()
		Field.NICKNAME:
			return pokemon.display_name()
		Field.LEVEL:
			return str(pokemon.level)
		Field.HP:
			return "%d/%d" % [pokemon.hp, pokemon.max_hp()]
		Field.ABILITY:
			return pokemon.ability_name()
		Field.ABILITY_DESCRIPTION:
			return TPokemonText.ability_description(pokemon.ability)
		Field.NATURE:
			return TPokemonText.nature_name(pokemon.nature)
		Field.ITEM:
			return pokemon.item_name()
		Field.EXPERIENCE:
			return TPokemonText.thousands(pokemon.experience)
		Field.TO_NEXT_LEVEL:
			return TPokemonText.thousands(pokemon.experience_to_next())
		Field.FRIENDSHIP:
			return str(pokemon.friendship)
		Field.BALL:
			var ball: BattleItem = BattleDex.get_item(pokemon.ball)
			return ball.name if ball != null else pokemon.ball
		Field.OT_NAME:
			return pokemon.ot_name
		Field.OT_ID:
			return "%05d" % pokemon.ot_id if not pokemon.ot_name.is_empty() else ""
		Field.MET_DATE:
			return TPokemonText.date(pokemon.met_date)
		Field.MET_LOCATION:
			return pokemon.met_location
		Field.MET_LEVEL:
			return str(pokemon.met_level) if pokemon.met_level > 0 else ""
		Field.EGG_DATE:
			return TPokemonText.date(pokemon.egg_date)
		Field.EGG_LOCATION:
			return pokemon.egg_location
		Field.CHARACTERISTIC:
			return TPokemonText.characteristic(pokemon)
		Field.TERA_TYPE:
			var types: PackedStringArray = pokemon.types()
			var tera: String = pokemon.tera_type if not pokemon.tera_type.is_empty() else (types[0] if not types.is_empty() else "")
			return TPokemonText.type_name(tera) if not tera.is_empty() else ""
		Field.DYNAMAX_LEVEL:
			return str(pokemon.dynamax_level)
		Field.GIGANTAMAX:
			return TPokemonText.translate("SUMMARY_YES" if pokemon.gigantamax else "SUMMARY_NO")
		Field.POKERUS:
			if pokemon.has_pokerus():
				return TPokemonText.translate("SUMMARY_POKERUS_ACTIVE")
			return TPokemonText.translate("SUMMARY_POKERUS_CURED") if pokemon.is_pokerus_cured() else ""
		Field.GENDER:
			return "♂" if pokemon.gender == "M" else ("♀" if pokemon.gender == "F" else "")
		Field.EV_TOTAL:
			return str(pokemon.ev_total())
	return ""
