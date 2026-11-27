class_name TBw2WildProfile
extends RefCounted
## How a species moves when it is out on the map (`TBw2WildOverworld`): walking, flying, swimming,
## diving or floating. A game sets it per species in `file` (`{"pidgey": {"locomotion": "walk"}}`,
## written by the species editor); a species it does not name gets a default from its data:
## - Flying type: flies (over trees and water, in a wider area, high above its shadow);
## - the Levitate ability: floats (over ground and water, a little above its shadow);
## - out on water: Water 2 egg group (fish) dive, seen as a shadow under the surface; the rest swim;
## - anything else walks.
## A walking or floating Pokémon can come out of grass, a swimming or diving one only of water; a
## flier of either.

enum Locomotion { WALK, FLY, SWIM, DIVE, FLOAT }

## The game's profiles file; tests point it elsewhere.
static var file: String = "res://data/overworld_profiles.json"
const NAMES: PackedStringArray = ["walk", "fly", "swim", "dive", "float"]

static var _file: Dictionary = {}
static var _loaded: bool = false


## The locomotion of `species` coming out on water (`on_water`) or on land.
static func locomotion(species: String, on_water: bool) -> Locomotion:
	var chosen: int = configured(species)
	if chosen >= 0:
		return _fit(chosen as Locomotion, on_water)
	var entry: BattleSpecies = BattleDex.get_species(species)
	var data: BattleSpecies = entry.resolved() if entry != null else null
	if data == null:
		return Locomotion.SWIM if on_water else Locomotion.WALK
	if data.get_type_names().has("Flying"):
		return Locomotion.FLY
	for slot: String in data.abilities:
		var ability: BattleAbility = data.abilities[slot]
		if ability != null and String(ability.get_id()) == "levitate":
			return Locomotion.FLOAT
	if on_water:
		return Locomotion.DIVE if data.egg_groups.has("Water 2") else Locomotion.SWIM
	return Locomotion.WALK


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


## What a set locomotion becomes where the Pokémon comes out: a swimmer or diver on land walks, a
## walker on water swims.
static func _fit(chosen: Locomotion, on_water: bool) -> Locomotion:
	if on_water and chosen == Locomotion.WALK:
		return Locomotion.SWIM
	if not on_water and (chosen == Locomotion.SWIM or chosen == Locomotion.DIVE):
		return Locomotion.WALK
	return chosen


## The sheet state a locomotion draws with: floating uses the flying sheet when there is one.
static func art_state(species: String, value: Locomotion) -> TBw2OverworldArt.State:
	match value:
		Locomotion.FLY:
			return TBw2OverworldArt.State.FLY
		Locomotion.SWIM:
			return TBw2OverworldArt.State.SWIM
		Locomotion.DIVE:
			return TBw2OverworldArt.State.DIVE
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
		Locomotion.SWIM, Locomotion.DIVE:
			return grid.is_water(cell) and not grid.is_blocked(cell)
		Locomotion.FLOAT:
			return not grid.is_blocked(cell) and (grid.is_water(cell) or TBw2Encounters.has_encounters(grid.behavior_at(cell)))
	return not grid.is_blocked(cell) and not grid.is_water(cell) and TBw2Encounters.has_encounters(grid.behavior_at(cell))
