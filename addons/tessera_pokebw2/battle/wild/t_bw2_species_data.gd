class_name TBw2SpeciesData
extends RefCounted
## What the wild battle formulas read from Black 2 / White 2's personal data and the Dex does not
## have: catch rate, base experience and effort value yield, per Showdown species id
## (`data/species.json`, built by `tools/pokebw2/battle/build_wild_species.gd`). A form uses its base
## species; a species B2W2 does not have gets `DEFAULT_CATCH_RATE`, `DEFAULT_BASE_EXP` and no EVs.
## The project's own values (`TSpeciesOverrides`: `catch_rate`, `base_exp`, `ev_yield`) come first.

const DATA_PATH: String = "res://addons/tessera_pokebw2/battle/wild/data/species.json"
const DEFAULT_CATCH_RATE: int = 45
const DEFAULT_BASE_EXP: int = 64
const EV_STATS: PackedStringArray = ["hp", "atk", "def", "spa", "spd", "spe"]

static var _rows: Dictionary = {}
static var _loaded: bool = false


static func catch_rate(species: String) -> int:
	var own: Dictionary = TSpeciesOverrides.data(species)
	if own.has("catch_rate"):
		return int(own["catch_rate"])
	var found: Array = row(species)
	return int(found[0]) if not found.is_empty() else DEFAULT_CATCH_RATE


static func base_exp(species: String) -> int:
	var own: Dictionary = TSpeciesOverrides.data(species)
	if own.has("base_exp"):
		return int(own["base_exp"])
	var found: Array = row(species)
	return int(found[1]) if not found.is_empty() else DEFAULT_BASE_EXP


## The EVs a defeated Pokémon of `species` gives, by stat id (`hp`, `atk`, `def`, `spa`, `spd`, `spe`).
static func ev_yield(species: String) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var own: Dictionary = TSpeciesOverrides.data(species)
	if own.has("ev_yield"):
		for stat: String in EV_STATS:
			result[stat] = int((own["ev_yield"] as Dictionary).get(stat, 0))
		return result
	var found: Array = row(species)
	for i: int in EV_STATS.size():
		result[EV_STATS[i]] = int(found[2 + i]) if found.size() > 2 + i else 0
	return result


## The species' row, its base species' row for a form, or an empty array.
static func row(species: String) -> Array:
	_load()
	var id: String = BattleUtils.to_id(species)
	if _rows.has(id):
		return _rows[id]
	var entry: BattleSpecies = BattleDex.get_species(id)
	if entry != null and not entry.base_species.is_empty():
		var base: String = BattleUtils.to_id(entry.base_species)
		if _rows.has(base):
			return _rows[base]
	if species.contains("-"):
		var prefix: String = BattleUtils.to_id(species.get_slice("-", 0))
		if _rows.has(prefix):
			return _rows[prefix]
	return []


static func has_species(species: String) -> bool:
	return not row(species).is_empty()


static func release() -> void:
	_rows = {}
	_loaded = false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		_rows = parsed as Dictionary
