class_name TBw2EncounterImport
extends RefCounted
## Turns other games' encounter data into [TBw2EncounterTable]s. The data is the game maker's own
## (Tessera ships no game data): pokebw2's `res/field/encounters/<table>.json` (one table for the
## year or one per season, each field the same for both versions or one per version) and
## pokeemerald's `src/data/wild_encounters.json`. Species constants (`SPECIES_MR_MIME`) become
## Showdown names through the battle dex. The command line tool is
## `tools/pokebw2/import_encounters.gd`.

const SEASONS: PackedStringArray = ["spring", "summer", "autumn", "winter"]
const ALL_YEAR: String = "all_year"
const BLACK2: String = "black2"
const WHITE2: String = "white2"
## B2W2's rate settings the Emerald importer gives grass and Surf (the ones most B2W2 routes use:
## 1, a climb to 13 %; 10, a climb to 7 %), and the fishing chance (B2W2: 50 %).
const EMERALD_GRASS_RATE: int = 1
const EMERALD_SURF_RATE: int = 10
const EMERALD_FISHING_RATE: int = 50
const EMERALD_ROD_SLOTS: Dictionary[StringName, Vector2i] = {
	TBw2EncounterTable.OLD_ROD: Vector2i(0, 2),
	TBw2EncounterTable.GOOD_ROD: Vector2i(2, 5),
	TBw2EncounterTable.SUPER_ROD: Vector2i(5, 10),
}


## The seasons a pokebw2 file has: `["all_year"]` or the four seasons.
static func pokebw2_seasons(data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if data.has(ALL_YEAR):
		found.append(ALL_YEAR)
		return found
	for season: String in SEASONS:
		if data.has(season):
			found.append(season)
	return found


## One season of a pokebw2 table, for `version` ("black2" or "white2").
static func from_pokebw2(data: Dictionary, season: String = ALL_YEAR, version: String = BLACK2) -> TBw2EncounterTable:
	var part: Variant = data.get(season)
	if not part is Dictionary:
		return null
	var entry: Dictionary = part
	var table: TBw2EncounterTable = TBw2EncounterTable.new()
	var rates: Variant = _versioned(entry.get("rates", {}), version)
	if rates is Dictionary:
		for kind: StringName in TBw2EncounterTable.KINDS:
			table.set_rate(kind, int((rates as Dictionary).get(String(kind), 0)))
	for kind: StringName in TBw2EncounterTable.KINDS:
		var list: Variant = _versioned(entry.get(String(kind), []), version)
		table.set_slots(kind, _pokebw2_slots(list))
	table.source = "pokebw2 %s %s" % [season, version]
	return table


static func _versioned(value: Variant, version: String) -> Variant:
	if value is Dictionary and (value as Dictionary).has(BLACK2):
		return (value as Dictionary).get(version, (value as Dictionary)[BLACK2])
	return value


static func _pokebw2_slots(list: Variant) -> Array[TBw2EncounterSlot]:
	var slots: Array[TBw2EncounterSlot] = []
	if not list is Array:
		return slots
	for item: Variant in list:
		if not item is Array or (item as Array).size() < 3:
			continue
		var row: Array = item
		var form: int = int(row[3]) if row.size() > 3 else 0
		var name: String = species_name(str(row[0]), form)
		slots.append(TBw2EncounterSlot.make(name, maxi(int(row[1]), 1), maxi(int(row[2]), 1), form))
	return slots


## A species constant ("SPECIES_BASCULIN") and B2W2 form number as a Showdown name
## ("Basculin-Blue-Striped" for form 1); "" for `SPECIES_NONE` and unknown species.
static func species_name(constant: String, form: int = 0) -> String:
	var text: String = constant.strip_edges()
	if text.begins_with("SPECIES_"):
		text = text.substr(8)
	if text.is_empty() or text == "NONE" or text == "0":
		return ""
	var entry: BattleSpecies = BattleDex.get_species(BattleUtils.to_id(text))
	if entry == null:
		push_warning("TBw2EncounterImport: unknown species %s" % constant)
		return ""
	if form > 0 and form != TBw2EncounterSlot.FORM_RANDOM:
		var forms: PackedStringArray = TBw2WildPokemon.form_names(entry.name)
		if form < forms.size():
			return forms[form]
	return entry.name


## The table of a pokeemerald map: land Pokémon of `land_map`, water and fishing of `water_map`
## (the same map when empty). Null when neither is found.
static func from_emerald(data: Dictionary, land_map: String, water_map: String = "", grass_rate: int = EMERALD_GRASS_RATE, surf_rate: int = EMERALD_SURF_RATE) -> TBw2EncounterTable:
	var land: Dictionary = emerald_entry(data, land_map)
	var water: Dictionary = emerald_entry(data, water_map if not water_map.is_empty() else land_map)
	if land.is_empty() and water.is_empty():
		return null
	var table: TBw2EncounterTable = TBw2EncounterTable.new()
	var land_mons: Array[TBw2EncounterSlot] = _emerald_slots(land.get("land_mons", {}))
	if not land_mons.is_empty():
		table.grass = land_mons
		table.grass_rate = grass_rate
	var water_mons: Array[TBw2EncounterSlot] = _emerald_slots(water.get("water_mons", {}))
	if not water_mons.is_empty():
		table.surf = water_mons
		table.surf_rate = surf_rate
	var fishing: Array[TBw2EncounterSlot] = _emerald_slots(water.get("fishing_mons", {}))
	for kind: StringName in EMERALD_ROD_SLOTS:
		var span: Vector2i = EMERALD_ROD_SLOTS[kind]
		table.set_slots(kind, fishing.slice(span.x, span.y))
	if fishing.size() >= 10:
		table.fishing = fishing.slice(5, 10)
		table.fishing_rate = EMERALD_FISHING_RATE
	table.source = "pokeemerald %s%s" % [land_map, "" if water_map.is_empty() or water_map == land_map else " + " + water_map]
	return table


## The `wild_encounters.json` entry of `map` ("MAP_ROUTE102"), or empty.
static func emerald_entry(data: Dictionary, map: String) -> Dictionary:
	for group: Variant in data.get("wild_encounter_groups", []):
		if not group is Dictionary:
			continue
		for entry: Variant in (group as Dictionary).get("encounters", []):
			if entry is Dictionary and str((entry as Dictionary).get("map", "")) == map:
				return entry
	return {}


static func _emerald_slots(part: Variant) -> Array[TBw2EncounterSlot]:
	var slots: Array[TBw2EncounterSlot] = []
	if not part is Dictionary:
		return slots
	for mon: Variant in (part as Dictionary).get("mons", []):
		if not mon is Dictionary:
			continue
		var info: Dictionary = mon
		slots.append(TBw2EncounterSlot.make(species_name(str(info.get("species", ""))), int(info.get("min_level", 1)), int(info.get("max_level", 1))))
	return slots


## The wild held items of pokebw2's species (`res/pokemon/<species>/data.json`, `held_items`) as
## {Showdown species id: [common, rare, very rare] Showdown item ids}, what
## [member TBw2WildPokemon.held_items] reads from `held_items.json`.
static func pokebw2_held_items(pokemon_dir: String) -> Dictionary:
	var result: Dictionary = {}
	for folder: String in DirAccess.get_directories_at(pokemon_dir):
		var path: String = pokemon_dir.path_join(folder).path_join("data.json")
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary or not (data as Dictionary).get("held_items") is Dictionary:
			continue
		var held: Dictionary = (data as Dictionary)["held_items"]
		var items: Array[String] = []
		var any: bool = false
		for key: String in ["common", "rare", "very_rare"]:
			var item: String = item_id(str(held.get(key, "")))
			any = any or not item.is_empty()
			items.append(item)
		if not any:
			continue
		var species: BattleSpecies = BattleDex.get_species(BattleUtils.to_id(folder))
		result[BattleUtils.to_id(species.name) if species != null else BattleUtils.to_id(folder)] = items
	return result


## "ITEM_LIGHT_BALL" as Showdown's "lightball"; "" for `ITEM_NONE`.
static func item_id(constant: String) -> String:
	var text: String = constant.strip_edges()
	if text.begins_with("ITEM_"):
		text = text.substr(5)
	if text.is_empty() or text == "NONE":
		return ""
	return BattleUtils.to_id(text)
