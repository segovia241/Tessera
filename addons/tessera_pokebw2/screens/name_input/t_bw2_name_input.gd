class_name TBw2NameInput
extends RefCounted
## The text entry's Pokémon pictures: `pokemon` (a `TPokemon`, its icon with its shininess and
## gender) and `species` (a species name or id). Pressing the picture writes the species name, and
## the prompt's `{name}` is the Pokémon's current name.

const POKEMON: String = "pokemon"
const SPECIES: String = "species"
const PICTURE_SCENE: String = "res://addons/tessera_pokebw2/party/ui/pokemon_picture_large.tscn"
const NICKNAME_PROMPT: String = "NAME_INPUT_PROMPT_NICKNAME"


static func register() -> void:
	TNameInput.register_picture_source(POKEMON, pokemon_picture)
	TNameInput.register_picture_source(SPECIES, species_picture)


## A nickname for `pokemon`, with its icon. Empty or cancelled leaves the species name.
static func ask_nickname(tree: SceneTree, pokemon: TPokemon) -> TGameScreen:
	return TGameScreens.open(tree, TNameInputScreen.SCREEN_ID, {"prompt": NICKNAME_PROMPT, "max_length": TNameInput.NICKNAME_MAX_LENGTH, "text": pokemon.nickname, "default": pokemon.species_name(), POKEMON: pokemon, "remember": "nickname"})


static func pokemon_picture(value: Variant) -> Dictionary:
	var pokemon: TPokemon = value as TPokemon
	if pokemon == null:
		return {}
	var picture: TPokemonPicture = _make_picture()
	picture.species = pokemon.species
	picture.shiny = pokemon.shiny
	picture.female = pokemon.gender == "F"
	return {"node": picture, "text": pokemon.species_name(), "name": pokemon.display_name()}


static func species_picture(value: Variant) -> Dictionary:
	var entry: BattleSpecies = BattleDex.get_species(str(value))
	if entry == null:
		return {}
	var picture: TPokemonPicture = _make_picture()
	picture.species = entry.name
	return {"node": picture, "text": entry.name, "name": entry.name}


static func _make_picture() -> TPokemonPicture:
	var picture: TPokemonPicture = (load(PICTURE_SCENE) as PackedScene).instantiate() as TPokemonPicture
	picture.kind = TPokemonPicture.Kind.ICON
	picture.animated = true
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	return picture
