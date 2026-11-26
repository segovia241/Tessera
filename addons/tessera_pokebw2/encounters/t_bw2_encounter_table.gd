@tool
class_name TBw2EncounterTable
extends Resource
## The wild Pokémon of a place, in the shape of B2W2's encounter data (`EncData`, one entry of
## `res/field/encounters/<table>.json`): for each kind of encounter its rate and its slots. A map
## names its table by id ([member TBw2MapProperties.encounter_table], one per season in
## [member TBw2MapProperties.season_encounter_tables]); the id is the file name in
## `res://assets/encounters/` ([TBw2Encounters]).
##
## Grass, dark grass and shaking grass have 12 slots; Surf, rippling Surf and fishing 5. The chance of
## each slot is fixed by its position, as in B2W2 (`ODDS`). Walking in grass and surfing use the
## grass, dark grass and Surf rates as B2W2's rate settings (1 to 12, [constant RATE_CONFIGS]); the
## fishing rate is the chance in percent that something bites. 0: none of that kind here.

const GRASS: StringName = &"grass"
const DARK_GRASS: StringName = &"dark_grass"
const SHAKING_GRASS: StringName = &"shaking_grass"
const SURF: StringName = &"surf"
const RIPPLING_SURF: StringName = &"rippling_surf"
const FISHING: StringName = &"fishing"
const RIPPLING_FISHING: StringName = &"rippling_fishing"
const OLD_ROD: StringName = &"old_rod"
const GOOD_ROD: StringName = &"good_rod"
const SUPER_ROD: StringName = &"super_rod"

## The kinds in B2W2's order (`ENCTYPE_*`).
const KINDS: Array[StringName] = [GRASS, DARK_GRASS, SHAKING_GRASS, SURF, RIPPLING_SURF, FISHING, RIPPLING_FISHING]
## Kinds of other games kept for them (Emerald's three rods); B2W2 has one rod.
const EXTRA_KINDS: Array[StringName] = [OLD_ROD, GOOD_ROD, SUPER_ROD]

const SLOTS_12: int = 12
const SLOTS_5: int = 5
## Which odds each kind picks its slot with (`ENCOUNT_SLOT_RANDOMIZE_FUNCS`): 0 the 12 grass slots,
## 1 Surf, 2 fishing, 3 every slot alike (swarms).
const ODDS_GRASS: int = 0
const ODDS_SURF: int = 1
const ODDS_FISHING: int = 2
const ODDS_EVEN: int = 3
## The chance of each slot in percent, for each row the Lucky Encounter pass powers pick (row 0
## without one): `ENCOUNTRATE_RND12`, `ENCOUNTRATE_RND5T1` (Surf), `ENCOUNTRATE_RND5T2` (fishing).
const ODDS: Array[Array] = [
	[[20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1], [10, 10, 10, 10, 10, 10, 10, 10, 5, 5, 5, 5],
		[5, 5, 5, 5, 10, 10, 10, 10, 10, 10, 10, 10], [1, 1, 4, 4, 5, 5, 10, 10, 10, 10, 20, 20]],
	[[60, 30, 5, 4, 1], [50, 30, 10, 5, 5], [40, 30, 10, 10, 10], [30, 20, 10, 20, 20]],
	[[40, 40, 15, 4, 1], [40, 35, 15, 5, 5], [30, 30, 20, 10, 10], [20, 20, 20, 20, 20]],
]
## How the walking rate climbs for each rate setting 1..12 (`ENCOUNT_RATE_CONFIGS`):
## [increase, threshold, max, steps].
const RATE_CONFIGS: Array[Array] = [
	[3, 1, 13, 2], [3, 1, 19, 2], [2, 3, 13, 3], [2, 2, 19, 2], [5, 1, 31, 2], [5, 1, 31, 2],
	[2, 18, 7, 8], [2, 9, 7, 4], [2, 3, 13, 3], [1, 12, 7, 3], [1, 9, 7, 3], [2, 3, 13, 3],
]

@export_group("Rates")
## Rate setting of tall grass (1..12, `RATE_CONFIGS`). 0: no grass encounters.
@export_range(0, 12) var grass_rate: int = 0
## Rate setting of dark grass, where 40 % of encounters are double battles.
@export_range(0, 12) var dark_grass_rate: int = 0
## Shaking grass, dust clouds and flying shadows (not in Tessera yet): any value above 0 turns them on.
@export_range(0, 255) var shaking_grass_rate: int = 0
## Rate setting of Surf.
@export_range(0, 12) var surf_rate: int = 0
## Rippling water while surfing (not in Tessera yet).
@export_range(0, 255) var rippling_surf_rate: int = 0
## Chance in percent that a fish bites (not in Tessera yet; B2W2: 50).
@export_range(0, 100) var fishing_rate: int = 0
## Fishing in rippling water (always bites; not in Tessera yet).
@export_range(0, 255) var rippling_fishing_rate: int = 0

@export_group("Slots")
## Tall grass, 12 slots: 20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1 %.
@export var grass: Array[TBw2EncounterSlot] = []
## Dark grass, 12 slots, the same odds.
@export var dark_grass: Array[TBw2EncounterSlot] = []
## Shaking grass (and dust clouds, flying shadows), 12 slots, the same odds.
@export var shaking_grass: Array[TBw2EncounterSlot] = []
## Surf, 5 slots: 60, 30, 5, 4, 1 %.
@export var surf: Array[TBw2EncounterSlot] = []
## Rippling water while surfing, 5 slots, the same odds.
@export var rippling_surf: Array[TBw2EncounterSlot] = []
## Fishing, 5 slots: 40, 40, 15, 4, 1 %.
@export var fishing: Array[TBw2EncounterSlot] = []
## Fishing in rippling water, 5 slots, the same odds.
@export var rippling_fishing: Array[TBw2EncounterSlot] = []

@export_group("Other games")
## Emerald's Old Rod (2 slots: 70, 30 %), Good Rod (3: 60, 20, 20 %) and Super Rod (5: 40, 40, 15,
## 4, 1 %), kept by the Emerald importer. Not used by B2W2's rules.
@export var old_rod: Array[TBw2EncounterSlot] = []
@export var good_rod: Array[TBw2EncounterSlot] = []
@export var super_rod: Array[TBw2EncounterSlot] = []
## Where the table came from (the importer writes it).
@export var source: String = ""


func slots(kind: StringName) -> Array[TBw2EncounterSlot]:
	match kind:
		GRASS:
			return grass
		DARK_GRASS:
			return dark_grass
		SHAKING_GRASS:
			return shaking_grass
		SURF:
			return surf
		RIPPLING_SURF:
			return rippling_surf
		FISHING:
			return fishing
		RIPPLING_FISHING:
			return rippling_fishing
		OLD_ROD:
			return old_rod
		GOOD_ROD:
			return good_rod
		SUPER_ROD:
			return super_rod
	return []


func set_slots(kind: StringName, list: Array[TBw2EncounterSlot]) -> void:
	match kind:
		GRASS:
			grass = list
		DARK_GRASS:
			dark_grass = list
		SHAKING_GRASS:
			shaking_grass = list
		SURF:
			surf = list
		RIPPLING_SURF:
			rippling_surf = list
		FISHING:
			fishing = list
		RIPPLING_FISHING:
			rippling_fishing = list
		OLD_ROD:
			old_rod = list
		GOOD_ROD:
			good_rod = list
		SUPER_ROD:
			super_rod = list


## The rate of `kind` as B2W2 stores it (`EncData.userData`).
func rate(kind: StringName) -> int:
	match kind:
		GRASS:
			return grass_rate
		DARK_GRASS:
			return dark_grass_rate
		SHAKING_GRASS:
			return shaking_grass_rate
		SURF:
			return surf_rate
		RIPPLING_SURF:
			return rippling_surf_rate
		FISHING:
			return fishing_rate
		RIPPLING_FISHING:
			return rippling_fishing_rate
	return 0


func set_rate(kind: StringName, value: int) -> void:
	match kind:
		GRASS:
			grass_rate = value
		DARK_GRASS:
			dark_grass_rate = value
		SHAKING_GRASS:
			shaking_grass_rate = value
		SURF:
			surf_rate = value
		RIPPLING_SURF:
			rippling_surf_rate = value
		FISHING:
			fishing_rate = value
		RIPPLING_FISHING:
			rippling_fishing_rate = value


## How many slots `kind` has (12 or 5; the Emerald rods 2, 3 and 5).
static func slot_count(kind: StringName) -> int:
	match kind:
		GRASS, DARK_GRASS, SHAKING_GRASS:
			return SLOTS_12
		OLD_ROD:
			return 2
		GOOD_ROD:
			return 3
	return SLOTS_5


## Which odds `kind` uses (`FieldEncount_PrepareActiveSlots`).
static func odds_index(kind: StringName) -> int:
	match kind:
		SURF, RIPPLING_SURF:
			return ODDS_SURF
		FISHING, RIPPLING_FISHING, SUPER_ROD:
			return ODDS_FISHING
	return ODDS_GRASS


## The chance in percent of each slot of `kind` (`lucky` is the Lucky Encounter row, 0 without one).
static func odds(kind: StringName, lucky: int = 0) -> PackedInt32Array:
	match kind:
		OLD_ROD:
			return PackedInt32Array([70, 30])
		GOOD_ROD:
			return PackedInt32Array([60, 20, 20])
	var rows: Array = ODDS[odds_index(kind)]
	return PackedInt32Array(rows[clampi(lucky, 0, rows.size() - 1)])


## `[increase, threshold, max, steps]` for a rate setting 1..12; settings out of range use the first
## (`EncSys_GetEncountRateConfig`).
static func rate_config(setting: int) -> PackedInt32Array:
	var index: int = setting - 1
	if index < 0 or index >= RATE_CONFIGS.size():
		index = 0
	return PackedInt32Array(RATE_CONFIGS[index])


## The slots of `kind` padded to its size with empty slots, as B2W2 copies them.
func full_slots(kind: StringName) -> Array[TBw2EncounterSlot]:
	var list: Array[TBw2EncounterSlot] = []
	var source_slots: Array[TBw2EncounterSlot] = slots(kind)
	for i: int in slot_count(kind):
		var slot: TBw2EncounterSlot = source_slots[i] if i < source_slots.size() else null
		list.append(slot if slot != null else TBw2EncounterSlot.new())
	return list


func has_kind(kind: StringName) -> bool:
	if rate(kind) <= 0 and kind not in EXTRA_KINDS:
		return false
	for slot: TBw2EncounterSlot in slots(kind):
		if slot != null and not slot.is_empty():
			return true
	return false
