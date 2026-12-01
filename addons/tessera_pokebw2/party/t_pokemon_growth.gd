class_name TPokemonGrowth
extends RefCounted
## Experience curves: the six official ones and which each species uses (`data/growth_rates.json`,
## curve name to species ids; species not listed are `medium`; the project's own `growth`,
## `TSpeciesOverrides`, first).

const DATA_PATH: String = "res://addons/tessera_pokebw2/party/data/growth_rates.json"
const MEDIUM: String = "medium"
const CURVES: PackedStringArray = ["medium", "fast", "slow", "parabolic", "erratic", "fluctuating"]

static var _curves: Dictionary[String, String] = {}
static var _loaded: bool = false


## The curve of a species (a Showdown name or id); a form without its own entry uses its base's.
static func curve_of(species: String) -> String:
	var own: String = str(TSpeciesOverrides.data(species).get("growth", ""))
	if CURVES.has(own):
		return own
	_load()
	var id: String = BattleUtils.to_id(species)
	if _curves.has(id):
		return _curves[id]
	if species.contains("-"):
		var base: String = BattleUtils.to_id(species.get_slice("-", 0))
		if _curves.has(base):
			return _curves[base]
	var entry: BattleSpecies = BattleDex.get_species(id)
	if entry != null and not entry.base_species.is_empty():
		return _curves.get(BattleUtils.to_id(entry.base_species), MEDIUM)
	return MEDIUM


## Total experience needed to be at `level` with `curve`.
static func experience_for(curve: String, level: int) -> int:
	if level <= 1:
		return 0
	var n: float = float(mini(level, TPokemon.MAX_LEVEL))
	var cube: float = n * n * n
	match curve:
		"fast":
			return int(floorf(4.0 * cube / 5.0))
		"slow":
			return int(floorf(5.0 * cube / 4.0))
		"parabolic":
			return int(floorf(6.0 * cube / 5.0 - 15.0 * n * n + 100.0 * n - 140.0))
		"erratic":
			if n <= 50.0:
				return int(floorf(cube * (100.0 - n) / 50.0))
			if n <= 68.0:
				return int(floorf(cube * (150.0 - n) / 100.0))
			if n <= 98.0:
				return int(floorf(cube * floorf((1911.0 - 10.0 * n) / 3.0) / 500.0))
			return int(floorf(cube * (160.0 - n) / 100.0))
		"fluctuating":
			if n <= 15.0:
				return int(floorf(cube * (floorf((n + 1.0) / 3.0) + 24.0) / 50.0))
			if n <= 36.0:
				return int(floorf(cube * (n + 14.0) / 50.0))
			return int(floorf(cube * (floorf(n / 2.0) + 32.0) / 50.0))
	return int(cube)


## The level `total` experience gives with `curve`.
static func level_for(curve: String, total: int) -> int:
	var level: int = 1
	while level < TPokemon.MAX_LEVEL and total >= experience_for(curve, level + 1):
		level += 1
	return level


static func release() -> void:
	_curves.clear()
	_loaded = false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(DATA_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not data is Dictionary:
		return
	for curve: Variant in (data as Dictionary).keys():
		var ids: Variant = (data as Dictionary)[curve]
		if ids is Array:
			for id: Variant in ids as Array:
				_curves[str(id)] = str(curve)
