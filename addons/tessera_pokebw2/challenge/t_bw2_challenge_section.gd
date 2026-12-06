class_name TBw2ChallengeSection
extends TSaveSection
## What a challenge run keeps in the save besides its flags (`TBw2Nuzlocke`, `TBw2Randomizer`): the
## capture zones visited and the ones whose encounter is used, the Pokémon that died, how many times the
## whole party fell and whether the player dropped the rules. The save section `pokebw2.challenge`;
## `shared()` is the registered one. Its summary `{"areas", "dead", "failed"}` is small enough for a
## Continue screen.
##
## - `visited`: the capture zones (`TBw2CaptureZones`) the player has been in.
## - `areas`: capture zone to `{"species", "result", "shiny"}`; `result` is
##   `RESULT_PENDING` while the battle runs, then `RESULT_CAUGHT`, `RESULT_FLED` (the player ran, or the
##   wild one fled), `RESULT_DEFEATED` or `RESULT_LOST`.
## - `graveyard`: one entry per Pokémon that died, in order: `{"species", "nickname", "level", "area",
##   "foe"}`.
## - `wipes`: times the whole party fell under the Nuzlocke; `failed`: the player turned the rules off
##   after one.
## Signals: `encounter_recorded(area, species, result)` whenever an area's entry is written,
## `pokemon_died(pokemon)` when a Pokémon is marked dead.

signal encounter_recorded(area: String, species: String, result: StringName)
signal pokemon_died(pokemon: TPokemon)

const ID: StringName = &"pokebw2.challenge"
const VERSION: int = 1
const RESULT_PENDING: StringName = &"pending"
const RESULT_CAUGHT: StringName = &"caught"
const RESULT_FLED: StringName = &"fled"
const RESULT_DEFEATED: StringName = &"defeated"
const RESULT_LOST: StringName = &"lost"

static var _shared: TBw2ChallengeSection = null

var visited: Dictionary[String, bool] = {}
var areas: Dictionary[String, Dictionary] = {}
var wipes: int = 0
var graveyard: Array[Dictionary] = []
var failed: bool = false


func _init() -> void:
	id = ID
	version = VERSION


static func shared() -> TBw2ChallengeSection:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TBw2ChallengeSection = TSave.get_section(ID) as TBw2ChallengeSection
		if existing != null:
			_shared = existing
		else:
			_shared = TBw2ChallengeSection.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TBw2ChallengeSection: could not register (%s)" % error_string(error))
	return _shared


func mark_visited(zone: String) -> void:
	if not zone.is_empty():
		visited[zone] = true


func is_used(area: String) -> bool:
	return areas.has(area)


func area_result(area: String) -> StringName:
	return StringName(str((areas.get(area, {}) as Dictionary).get("result", "")))


## Writes the area's encounter (`species` met there) with `result`.
func record(area: String, species: String, result: StringName, shiny: bool = false) -> void:
	areas[area] = {"species": species, "result": String(result), "shiny": shiny}
	encounter_recorded.emit(area, species, result)


## Updates the result of an area already recorded (the battle's end).
func finish(area: String, result: StringName) -> void:
	if not areas.has(area):
		return
	var entry: Dictionary = areas[area]
	entry["result"] = String(result)
	encounter_recorded.emit(area, str(entry.get("species", "")), result)


func bury(pokemon: TPokemon, area: String, foe: String) -> void:
	graveyard.append({"species": pokemon.species, "nickname": pokemon.nickname, "level": pokemon.level, "area": area, "foe": foe})
	pokemon_died.emit(pokemon)


func reset() -> void:
	visited.clear()
	areas.clear()
	graveyard.clear()
	wipes = 0
	failed = false


func write() -> Dictionary:
	return {"visited": visited.keys(), "areas": areas.duplicate(true), "graveyard": graveyard.duplicate(true), "wipes": wipes, "failed": failed}


func read(data: Dictionary) -> void:
	reset()
	var seen: Variant = data.get("visited")
	if seen is Array:
		for zone: Variant in seen as Array:
			if zone is String:
				visited[str(zone)] = true
	wipes = int(data.get("wipes", 0)) if data.get("wipes") is int or data.get("wipes") is float else 0
	var saved: Variant = data.get("areas")
	if saved is Dictionary:
		for key: Variant in saved as Dictionary:
			var entry: Variant = (saved as Dictionary)[key]
			if entry is Dictionary:
				areas[str(key)] = (entry as Dictionary).duplicate()
	var dead: Variant = data.get("graveyard")
	if dead is Array:
		for entry: Variant in dead as Array:
			if entry is Dictionary:
				graveyard.append((entry as Dictionary).duplicate())
	failed = bool(data.get("failed", false)) if data.get("failed") is bool else false


func summary() -> Dictionary:
	return {"areas": areas.size(), "dead": graveyard.size(), "failed": failed}
