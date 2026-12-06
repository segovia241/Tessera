class_name TBw2Pokedex
extends TSaveSection
## The player's Pokédex record: which species were seen and caught, with the forms, genders and
## shininess seen, and how many of each were caught and defeated. The save section
## `pokebw2.pokedex` (`shared()` is the registered one); its summary `{"seen", "caught"}` is what the
## title menu's `TBw2PokedexSavePreview` shows. The Pokédex screen is not made yet.
##
## When a species counts, as La Base de Sky (Essentials v21, `Player::Pokedex`, `Battle#pbSetSeen`,
## `pbSetCaught`, `pbRecordAndStoreCaughtPokemon`, `pbAddPokemon`, `PokemonEvolutionScene`,
## `PokemonTrade_Scene`):
## - seen: a foe sent out or changing form in front of the player (`TBw2BattleEvents.foe_seen`);
## - caught: a Pokémon caught (seen, owned, its caught count up one);
## - owned without a capture: a gift (`givemon`), an evolution, a fusion, a trade (`register_owned`);
## - defeated: a foe fainted (`TBw2BattleEvents.foe_defeated`), counted per species.
## Species are kept by their base species' id (`raichu` for Raichu of Alola); forms by the form's
## Showdown id, a form only in battle (a Mega) by the form it changes from. pokebw2 keeps the same
## record in `pokedex_savedata.c` (seen, caught, forms and genders seen per species), not read here.

signal changed

const ID: StringName = &"pokebw2.pokedex"
const VERSION: int = 1
const KEY_SEEN: String = "seen"
const KEY_CAUGHT: String = "caught"
const KEY_FORMS: String = "forms"
const KEY_CAUGHT_COUNTS: String = "caught_counts"
const KEY_DEFEATED_COUNTS: String = "defeated_counts"
## What `form_bits` holds for each form: seen as a male (or genderless), as a female, and each shiny.
const SEEN_MALE: int = 1
const SEEN_FEMALE: int = 2
const SEEN_SHINY_MALE: int = 4
const SEEN_SHINY_FEMALE: int = 8

## Forms that exist only in battle (Showdown's `battleOnly`, not kept in the Dex data): the
## Pokédex records the species they change from.
const BATTLE_FORMS: PackedStringArray = ["Mega", "Primal", "Gmax"]

static var _shared: TBw2Pokedex = null

var seen: Dictionary[String, bool] = {}
var caught: Dictionary[String, bool] = {}
## Base species id to {form id: `SEEN_*` bits}.
var forms: Dictionary[String, Dictionary] = {}
var caught_counts: Dictionary[String, int] = {}
var defeated_counts: Dictionary[String, int] = {}


func _init() -> void:
	id = ID
	version = VERSION


## The registered section, created and registered on first use.
static func shared() -> TBw2Pokedex:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TBw2Pokedex = TSave.get_section(ID) as TBw2Pokedex
		if existing != null:
			_shared = existing
		else:
			_shared = TBw2Pokedex.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TBw2Pokedex: could not register the Pokédex section (%s)" % error_string(error))
	return _shared


## The key a species is kept by: its base species' Showdown id ("" for an unknown species).
static func key_of(species_name: String) -> String:
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		return ""
	return BattleUtils.to_id(entry.base_species if not entry.base_species.is_empty() else entry.name)


## The form a species is recorded as: its own id, or the form a battle-only form changes from.
static func form_of(species_name: String) -> String:
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		return ""
	if not entry.changes_from.is_empty():
		return BattleUtils.to_id(entry.changes_from)
	for battle_form: String in BATTLE_FORMS:
		if entry.forme.begins_with(battle_form):
			return BattleUtils.to_id(entry.base_species)
	return BattleUtils.to_id(entry.name)


## Records `species_name` as seen, with the gender ("M", "F", "N") and shininess it was seen with.
func register_seen(species_name: String, gender: String = "N", shiny: bool = false) -> void:
	var key: String = key_of(species_name)
	if key.is_empty():
		return
	var form: String = form_of(species_name)
	var bits: Dictionary = forms.get(key, {})
	var bit: int = SEEN_FEMALE if gender == "F" else SEEN_MALE
	if shiny:
		bit <<= 2
	var before: int = int(bits.get(form, 0))
	if seen.has(key) and before & bit != 0:
		return
	seen[key] = true
	bits[form] = before | bit
	forms[key] = bits
	changed.emit()


func register_pokemon_seen(pokemon: TPokemon) -> void:
	if pokemon != null and not pokemon.egg:
		register_seen(pokemon.species, pokemon.gender, pokemon.shiny)


## A Pokémon caught: seen, owned and counted.
func register_caught(pokemon: TPokemon) -> void:
	if pokemon == null or pokemon.egg:
		return
	register_owned(pokemon)
	var key: String = key_of(pokemon.species)
	if not key.is_empty():
		caught_counts[key] = int(caught_counts.get(key, 0)) + 1


## A Pokémon the player came to own without catching it (a gift, an evolution, a trade): seen and
## owned, not counted as caught.
func register_owned(pokemon: TPokemon) -> void:
	if pokemon == null or pokemon.egg:
		return
	register_pokemon_seen(pokemon)
	var key: String = key_of(pokemon.species)
	if key.is_empty() or caught.has(key):
		return
	caught[key] = true
	changed.emit()


## Marks a species seen or owned by name (the script commands, the debug menu).
func set_species(species_name: String, owned: bool) -> bool:
	var key: String = key_of(species_name)
	if key.is_empty():
		return false
	register_seen(species_name)
	if owned and not caught.has(key):
		caught[key] = true
		changed.emit()
	return true


func register_defeated(species_name: String) -> void:
	var key: String = key_of(species_name)
	if not key.is_empty():
		defeated_counts[key] = int(defeated_counts.get(key, 0)) + 1


func is_seen(species_name: String) -> bool:
	return seen.has(key_of(species_name))


func is_caught(species_name: String) -> bool:
	return caught.has(key_of(species_name))


func seen_count() -> int:
	return seen.size()


func caught_count() -> int:
	return caught.size()


## The ids of the species owned (what the capture's "already caught" reads).
func caught_species() -> Array:
	return caught.keys()


## How many of a species were caught and defeated.
func times_caught(species_name: String) -> int:
	return int(caught_counts.get(key_of(species_name), 0))


func times_defeated(species_name: String) -> int:
	return int(defeated_counts.get(key_of(species_name), 0))


## The `SEEN_*` bits of a form (its Showdown name), 0 when never seen.
func form_bits(species_name: String) -> int:
	var bits: Dictionary = forms.get(key_of(species_name), {})
	return int(bits.get(form_of(species_name), 0))


func reset() -> void:
	seen.clear()
	caught.clear()
	forms.clear()
	caught_counts.clear()
	defeated_counts.clear()
	changed.emit()


func write() -> Dictionary:
	return {KEY_SEEN: seen.keys(), KEY_CAUGHT: caught.keys(), KEY_FORMS: forms.duplicate(true),
		KEY_CAUGHT_COUNTS: caught_counts.duplicate(), KEY_DEFEATED_COUNTS: defeated_counts.duplicate()}


func read(data: Dictionary) -> void:
	seen.clear()
	caught.clear()
	forms.clear()
	caught_counts.clear()
	defeated_counts.clear()
	_read_keys(data.get(KEY_SEEN), seen)
	_read_keys(data.get(KEY_CAUGHT), caught)
	var saved_forms: Variant = data.get(KEY_FORMS)
	if saved_forms is Dictionary:
		for key: Variant in saved_forms as Dictionary:
			var bits: Variant = (saved_forms as Dictionary)[key]
			if not bits is Dictionary:
				continue
			var clean: Dictionary = {}
			for form: Variant in bits as Dictionary:
				var value: Variant = (bits as Dictionary)[form]
				if value is int or value is float:
					clean[str(form)] = int(value)
			forms[str(key)] = clean
	_read_counts(data.get(KEY_CAUGHT_COUNTS), caught_counts)
	_read_counts(data.get(KEY_DEFEATED_COUNTS), defeated_counts)
	changed.emit()


func summary() -> Dictionary:
	return {TBw2PokedexSavePreview.SUMMARY_SEEN: seen_count(), TBw2PokedexSavePreview.SUMMARY_CAUGHT: caught_count()}


static func _read_keys(value: Variant, into: Dictionary[String, bool]) -> void:
	if value is Array or value is PackedStringArray:
		for entry: Variant in value:
			if entry is String or entry is StringName:
				into[String(entry)] = true


static func _read_counts(value: Variant, into: Dictionary[String, int]) -> void:
	if value is Dictionary:
		for key: Variant in value as Dictionary:
			var count: Variant = (value as Dictionary)[key]
			if count is int or count is float:
				into[str(key)] = int(count)
