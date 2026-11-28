class_name TBw2Followers
extends RefCounted
## The party's Pokémon that walk behind the player (as in HeartGold and SoulSilver; Black 2 and
## White 2 have none): the first party members that have HP and are not eggs, up to the option
## `COUNT` (0 to 6, in the options screen and the debug menu). They are a source of `TFollowers`,
## after the companion, and use their species' overworld sheet (female and shiny when there is
## one, else the nearest; a form without a sheet uses its base species). Maps whose
## `TBw2MapProperties.party_followers` is off show none. Talking to one runs `TBw2FollowerTalk`.

const COUNT: StringName = &"pokebw2/followers"
const DEFAULT_COUNT: int = 1
const MAX_COUNT: int = 6
const SOURCE: StringName = &"pokebw2.party"
const OPTION_ORDER: int = 40
const MESSAGE_KEY: String = "FOLLOWER_POKEMON_HAPPY"
const SHEET_DIRS: PackedStringArray = ["res://assets/pokemon/overworld", "res://addons/tessera_pokebw2/art/pokemon/overworld"]
const NORMAL: String = "normal.png"
const SHINY: String = "shiny.png"
const FEMALE: String = "female.png"
const FEMALE_SHINY: String = "female_shiny.png"

static var _party: TParty = null


static func define() -> void:
	TSettings.define(COUNT, DEFAULT_COUNT, apply_count)
	var option: TSettings.Option = TSettings.describe(COUNT, "OPTIONS_FOLLOWERS", TSettings.Kind.CHOICE, TSettings.SECTION_GAME, OPTION_ORDER).hint("OPTIONS_HINT_FOLLOWERS")
	option.add_choice(0, "OPTIONS_FOLLOWERS_NONE")
	for n: int in range(1, MAX_COUNT + 1):
		option.add_named_choice(n, str(n))
	TFollowers.register_source(SOURCE, specs)
	watch_party()
	if not TGameScreens.events().screen_closed.is_connected(on_screen_closed):
		TGameScreens.events().screen_closed.connect(on_screen_closed)


## How many party Pokémon may follow (the option).
static func count() -> int:
	return clampi(int(TSettings.value(COUNT, DEFAULT_COUNT)), 0, MAX_COUNT)


static func set_count(value: int) -> void:
	TSettings.set_value(COUNT, clampi(value, 0, MAX_COUNT))


static func apply_count(_value: Variant) -> void:
	TFollowers.refresh_current()


static func watch_party() -> void:
	var party: TParty = TParty.current()
	if party == _party:
		return
	if _party != null and _party.changed.is_connected(on_party_changed):
		_party.changed.disconnect(on_party_changed)
	_party = party
	_party.changed.connect(on_party_changed)


static func on_party_changed() -> void:
	TFollowers.refresh_current()


static func on_screen_closed(_screen: TGameScreen, _result: Variant) -> void:
	TFollowers.refresh_current()


## The party members that come out: with HP and not eggs, the first `limit` of them.
static func eligible(members: Array[TPokemon], limit: int) -> Array[TPokemon]:
	var out: Array[TPokemon] = []
	for pokemon: TPokemon in members:
		if out.size() >= limit:
			break
		if pokemon == null or pokemon.is_fainted() or pokemon.egg:
			continue
		out.append(pokemon)
	return out


## The file of an overworld variant (shiny, female): `normal.png`, `shiny.png`, `female.png`,
## `female_shiny.png`.
static func variant_file(variant: Vector2i) -> String:
	if variant.y == 1:
		return FEMALE_SHINY if variant.x == 1 else FEMALE
	return SHINY if variant.x == 1 else NORMAL


## The overworld sheet of a species: `<dir>/<species id>/normal.png` (also shiny, female and
## female_shiny), looked up in the game's assets first; "" when there is none.
static func sheet_path(species: String, shiny: bool = false, female: bool = false, base_species: String = "") -> String:
	var ids: PackedStringArray = [BattleUtils.to_id(species)]
	if not base_species.is_empty() and BattleUtils.to_id(base_species) != ids[0]:
		ids.append(BattleUtils.to_id(base_species))
	var names: PackedStringArray = PackedStringArray()
	for variant: Vector2i in TSpeciesSheets.variant_order(shiny, female):
		names.append(variant_file(variant))
	for id: String in ids:
		for file: String in names:
			for dir: String in SHEET_DIRS:
				var path: String = dir.path_join(id).path_join(file)
				if ResourceLoader.exists(path):
					return path
	return ""


static func sheet_path_for(pokemon: TPokemon) -> String:
	return sheet_path(pokemon.species, pokemon.shiny, pokemon.gender == "F", pokemon.base_species())


static func message_for(pokemon: TPokemon) -> String:
	return TranslationServer.translate(MESSAGE_KEY).format({"name": pokemon.display_name()})


## The source of `TFollowers`: one follower per eligible party member with a sheet.
static func specs(map: TesseraMap) -> Array:
	var out: Array = []
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	if props != null and not props.party_followers:
		return out
	watch_party()
	for pokemon: TPokemon in eligible(TParty.current().members, count()):
		var path: String = sheet_path_for(pokemon)
		if path.is_empty():
			continue
		var spec: TFollowers.Spec = TFollowers.Spec.new()
		spec.key = pokemon
		spec.sheet_path = path
		spec.flags = TFollowers.FLAG_STRIP | TFollowers.FLAG_IDLE
		spec.message = message_for(pokemon)
		spec.script_label = TBw2FollowerTalk.SCRIPT
		spec.node_name = "FollowerPokemon"
		out.append(spec)
	return out
