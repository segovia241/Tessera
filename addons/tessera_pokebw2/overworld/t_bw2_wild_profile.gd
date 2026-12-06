class_name TBw2WildProfile
extends RefCounted
## How a species moves and behaves when it is out on the map (`TBw2WildOverworld`): walking,
## flying, surfing or floating; ignoring, fleeing from, approaching or charging the player;
## asleep at night or not. A game sets it per species in `file` (`{"pidgey": {"locomotion": "walk", "behavior": "flee", "sleeps": false}}`,
## written by the species editor); a species it does not name gets a default from its data:
## - Flying type: flies (over trees and water, in a wider area, high above its shadow);
## - the Levitate ability: floats (over ground and water, a little above its shadow);
## - out on water: surfs (its `surf` sheet when it has one);
## - anything else walks.
## A walking or floating Pokémon can come out of grass, a surfing one only of water; a flier of
## either.

enum Locomotion { WALK, FLY, SURF, FLOAT }
## What it does when it notices the player (Legends: Arceus' temperaments, Sword and Shield's
## reactions): nothing, runs away, comes closer, or charges.
enum Behavior { IGNORE, FLEE, APPROACH, AGGRESSIVE }

const BEHAVIOR_NAMES: PackedStringArray = ["ignore", "flee", "approach", "aggressive"]
## Types that are awake at night (the rest may be found asleep).
const NOCTURNAL_TYPES: PackedStringArray = ["Ghost", "Dark"]
const FLEE_SPEED: int = 60
const FLEE_TOTAL: int = 350
const AGGRESSIVE_TOTAL: int = 400
const APPROACH_TOTAL: int = 330

## The game's profiles file; tests point it elsewhere.
static var file: String = "res://data/overworld_profiles.json"
const NAMES: PackedStringArray = ["walk", "fly", "surf", "float"]

static var _file: Dictionary = {}
static var _loaded: bool = false


## The locomotion of `species` coming out on water (`on_water`) or on land.
static func locomotion(species: String, on_water: bool) -> Locomotion:
	var chosen: int = configured(species)
	if chosen >= 0:
		return _fit(chosen as Locomotion, on_water)
	return default_locomotion(species, on_water)


## The locomotion `species` gets from its data alone (no game file). Out on water every Pokémon is
## in the water (a Wingull or a Ducklett too: a flier over water looked lifted off it); on land
## Flying types fly and Levitate floats. The game's file can still set a flier over water.
static func default_locomotion(species: String, on_water: bool) -> Locomotion:
	var entry: BattleSpecies = BattleDex.get_species(species)
	var data: BattleSpecies = entry.resolved() if entry != null else null
	if data == null or on_water:
		return Locomotion.SURF if on_water else Locomotion.WALK
	if data.get_type_names().has("Flying"):
		return Locomotion.FLY
	for slot: String in data.abilities:
		var ability: BattleAbility = data.abilities[slot]
		if ability != null and String(ability.get_id()) == "levitate":
			return Locomotion.FLOAT
	return Locomotion.SURF if on_water else Locomotion.WALK


## What `species` does when it notices the player: the game's `behavior` in `file`, else from its
## data: Dragon types and strong attackers (Attack its best stat, base total 400 or more) charge;
## small fast ones (Speed 60 or more, total 350 or less) flee; small Field and Fairy egg group ones
## (total 330 or less) come closer; the rest ignore the player.
static func behavior(species: String) -> Behavior:
	if not _loaded:
		load_file()
	var entry: Variant = _file.get(BattleUtils.to_id(species))
	if entry is Dictionary:
		var set_value: int = BEHAVIOR_NAMES.find(str((entry as Dictionary).get("behavior", "")))
		if set_value >= 0:
			return set_value as Behavior
	return default_behavior(species)


## The behavior `species` gets from its data alone (no game file).
static func default_behavior(species: String) -> Behavior:
	var found: BattleSpecies = BattleDex.get_species(species)
	var data: BattleSpecies = found.resolved() if found != null else null
	if data == null:
		return Behavior.IGNORE
	var stats: Dictionary[String, int] = data.base_stats
	var total: int = 0
	var best: String = "hp"
	for stat: String in stats:
		total += stats[stat]
		if stats[stat] > stats.get(best, 0):
			best = stat
	if data.get_type_names().has("Dragon") or (best == "atk" and total >= AGGRESSIVE_TOTAL):
		return Behavior.AGGRESSIVE
	if stats.get("spe", 0) >= FLEE_SPEED and total <= FLEE_TOTAL:
		return Behavior.FLEE
	if total <= APPROACH_TOTAL and (data.egg_groups.has("Field") or data.egg_groups.has("Fairy")):
		return Behavior.APPROACH
	return Behavior.IGNORE


## Whether `species` may be found asleep at night: the game's `sleeps` in `file`, else every
## species but Ghost and Dark types.
static func sleeps_at_night(species: String) -> bool:
	if not _loaded:
		load_file()
	var entry: Variant = _file.get(BattleUtils.to_id(species))
	if entry is Dictionary and (entry as Dictionary).has("sleeps"):
		return bool((entry as Dictionary)["sleeps"])
	return default_sleeps(species)


## Whether `species` sleeps at night by its data alone (no game file).
static func default_sleeps(species: String) -> bool:
	var found: BattleSpecies = BattleDex.get_species(species)
	var data: BattleSpecies = found.resolved() if found != null else null
	if data == null:
		return true
	for type_name: String in data.get_type_names():
		if NOCTURNAL_TYPES.has(type_name):
			return false
	return true


## The locomotion the game sets for `species` in `file`, or -1.
static func configured(species: String) -> int:
	if not _loaded:
		load_file()
	var entry: Variant = _file.get(BattleUtils.to_id(species))
	if entry is Dictionary:
		return NAMES.find(str((entry as Dictionary).get("locomotion", "")))
	return -1


## Reads `file` again (after the editor writes it).
static func load_file() -> void:
	_loaded = true
	_file = {}
	if FileAccess.file_exists(file):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		if parsed is Dictionary:
			_file = parsed


## What a set locomotion becomes where the Pokémon comes out: a surfer on land walks, a walker on
## water surfs.
static func _fit(chosen: Locomotion, on_water: bool) -> Locomotion:
	if on_water and chosen == Locomotion.WALK:
		return Locomotion.SURF
	if not on_water and chosen == Locomotion.SURF:
		return Locomotion.WALK
	return chosen


## The sheet state a locomotion draws with: floating uses the flying sheet when there is one.
static func art_state(species: String, value: Locomotion) -> TBw2OverworldArt.State:
	match value:
		Locomotion.FLY:
			return TBw2OverworldArt.State.FLY
		Locomotion.SURF:
			return TBw2OverworldArt.State.SURF
		Locomotion.FLOAT:
			return TBw2OverworldArt.State.FLY if TBw2OverworldArt.has_state(species, TBw2OverworldArt.State.FLY) else TBw2OverworldArt.State.WALK
	return TBw2OverworldArt.State.WALK


## Whether a Pokémon of this locomotion may be on `cell`.
static func fits(value: Locomotion, grid: TMapGrid, cell: Vector2i) -> bool:
	if not grid.is_inside(cell):
		return false
	match value:
		Locomotion.FLY:
			return true
		Locomotion.SURF:
			return grid.is_water(cell) and not grid.is_blocked(cell)
		Locomotion.FLOAT:
			return not grid.is_blocked(cell) and (grid.is_water(cell) or TBw2Encounters.has_encounters(grid.behavior_at(cell)))
	return not grid.is_blocked(cell) and not grid.is_water(cell) and TBw2Encounters.has_encounters(grid.behavior_at(cell))
