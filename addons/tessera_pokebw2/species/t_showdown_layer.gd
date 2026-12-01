class_name TShowdownLayer
extends RefCounted
## What Tessera keeps from Pokémon Showdown's species over PokéAPI's data (`FILE`; see
## docs/dev/pokebw2/SPECIES_LAYER.md). Three parts:
## - `names`: PokéAPI's names (of a variety, a form or a species) whose Showdown name the rules of
##   `showdown_name` do not give; "" for one Tessera does not use (Koraidon's ride modes).
## - `overrides`: by Showdown id, Showdown's own keys and values laid over what PokéAPI gives: every
##   key where Showdown's species differs from what `TSpeciesBuilder` makes of PokéAPI, but the data
##   PokéAPI has newer (`extract_showdown_layer.gd`); `null` takes a key away. Any key of Showdown's
##   species data can go here: one Tessera's `BattleSpecies` does not know goes to its `extra` and
##   reaches the battle simulator as it is, so a new Showdown mechanic needs data here, not code.
## - `own`: by Showdown id, whole species entries in Showdown's form for the forms PokéAPI does not
##   have (Ogerpon's Terastal forms, the totems, the flavours of Alcremie that Gigantamax uses).

const FILE: String = "res://addons/tessera_pokebw2/species/showdown_layer.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			_data = parsed as Dictionary
	return _data


static func forget() -> void:
	_data = {}


static func names() -> Dictionary:
	return data().get("names", {}) as Dictionary


static func overrides(showdown_id: String) -> Dictionary:
	return (data().get("overrides", {}) as Dictionary).get(showdown_id, {}) as Dictionary


static func own() -> Dictionary:
	return data().get("own", {}) as Dictionary


## Showdown's name of a PokéAPI species (its slug and English name): `names`, else the English name.
static func species_name(slug: String, english: String) -> String:
	var mapped: Variant = names().get(slug)
	return str(mapped) if mapped != null and not str(mapped).is_empty() else english


## Showdown's name of a PokéAPI variety or form `api_name` of species `species_slug` (whose
## Showdown name is `species_shown`): `names` first ("" when Tessera does not use it); the
## species' own name for its default; else the species' name and the rest of the PokéAPI name in
## title case ("charizard-mega-x" → "Charizard-Mega-X").
static func showdown_name(api_name: String, species_slug: String, species_shown: String, is_default: bool) -> String:
	if names().has(api_name):
		return str(names()[api_name])
	if is_default:
		return species_shown
	if not api_name.begins_with(species_slug + "-"):
		return title(api_name)
	return species_shown + "-" + title(api_name.substr(species_slug.length() + 1))


## "mega-x" → "Mega-X".
static func title(slug: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for part: String in slug.split("-", false):
		parts.append(part.capitalize().replace(" ", ""))
	return "-".join(parts)


## `raw` (a species in Showdown's form) with the layer's overrides for `showdown_id` laid over it:
## each key's value replaces PokéAPI's whole (a dictionary too: the abilities are Showdown's all),
## `null` takes the key away.
static func apply(showdown_id: String, raw: Dictionary) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	var layer: Dictionary = overrides(showdown_id)
	for key: Variant in layer:
		if layer[key] == null:
			out.erase(key)
		else:
			out[key] = layer[key].duplicate(true) if layer[key] is Dictionary or layer[key] is Array else layer[key]
	return out
