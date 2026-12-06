class_name TBw2DexList
extends RefCounted
## What the Pokédex screen lists and shows, apart from the player's record (`TBw2Pokedex`):
## - the National order, `NATIONAL_FILE` ([number, Showdown id, name] for 1025 base species, written
##   by `tools/pokebw2/pokedex/build_national.gd`);
## - each species' entry: category, text (per language), height and weight, from the game's
##   `data/pokedex/entries.json`, else the template's (Black 2 / White 2's texts for the first 649,
##   NoomEngine's after them; `tools/pokebw2/import_species_extras.py`). The Creatures editor
##   writes the game's file.
## Filters: `ALL`, `SEEN`, `CAUGHT` (`filtered`).

const NATIONAL_FILE: String = "res://addons/tessera_pokebw2/pokedex/national.json"
const ENTRIES_FILE: String = "res://data/pokedex/entries.json"
const TEMPLATE_ENTRIES_FILE: String = "res://templates/pokebw2/data/pokedex/entries.json"
const ALL: int = 0
const SEEN: int = 1
const CAUGHT: int = 2
## What a row shows: never seen, seen, caught.
const UNKNOWN: int = 0
const STATE_SEEN: int = 1
const STATE_CAUGHT: int = 2

static var _national: Array[Dictionary] = []
static var _entries: Dictionary = {}
static var _entries_loaded: bool = false


## Every species in National order: {num, id, name}.
static func national() -> Array[Dictionary]:
	if _national.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NATIONAL_FILE))
		if parsed is Array:
			for item: Variant in parsed as Array:
				var row: Array = item as Array
				if row != null and row.size() >= 3:
					_national.append({"num": int(row[0]), "id": str(row[1]), "name": str(row[2])})
	return _national


## The species of `list` that `filter` keeps in `dex`; with `query`, only names that contain it.
static func filtered(list: Array[Dictionary], dex: TBw2Pokedex, filter: int, query: String = "") -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	var needle: String = query.strip_edges().to_lower()
	for item: Dictionary in list:
		var id: String = str(item.get("id", ""))
		if filter == SEEN and not dex.is_seen(id):
			continue
		if filter == CAUGHT and not dex.is_caught(id):
			continue
		if not needle.is_empty() and not (dex.is_seen(id) and str(item.get("name", "")).to_lower().contains(needle)):
			continue
		kept.append(item)
	return kept


## What `dex` knows of species `id`: `UNKNOWN`, `STATE_SEEN` or `STATE_CAUGHT`.
static func state_of(dex: TBw2Pokedex, id: String) -> int:
	if dex.is_caught(id):
		return STATE_CAUGHT
	return STATE_SEEN if dex.is_seen(id) else UNKNOWN


## The entry of species `id`: {category, text (per language), height, weight, ...}; empty without one.
static func entry(id: String) -> Dictionary:
	if not _entries_loaded:
		_entries_loaded = true
		for path: String in [ENTRIES_FILE, TEMPLATE_ENTRIES_FILE]:
			if FileAccess.file_exists(path):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
				if parsed is Dictionary:
					_entries = parsed as Dictionary
					break
	var found: Variant = _entries.get(id, {})
	return found as Dictionary if found is Dictionary else {}


## `value` (a text per language, or a plain text) in the game's language, else English.
static func localized(value: Variant) -> String:
	if value is Dictionary:
		var texts: Dictionary = value as Dictionary
		var language: String = TranslationServer.get_locale().get_slice("_", 0)
		return str(texts.get(language, texts.get("en", "")))
	return str(value) if value != null else ""


static func forget() -> void:
	_national.clear()
	_entries.clear()
	_entries_loaded = false
