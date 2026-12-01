class_name TSpeciesFiles
extends RefCounted
## The species data a project changes, as the editor's Creatures module edits it: one JSON file per
## species in the project's `data/species/` (`TSpeciesOverrides.DIR`, which the game reads), holding
## only the fields the project changes. The original values come from Tessera's own data (the Dex and
## B2W2's tables), which the editor only reads: nothing is ever written outside the project.

const STATS: PackedStringArray = ["hp", "atk", "def", "spa", "spd", "spe"]
## The learnset's lists in the files and the letter of each in the Dex's sources ("9L24", "5M").
const LEARN_KINDS: Dictionary[String, String] = {"levelup": "L", "tm": "M", "egg": "E", "tutor": "T"}
## Every field the Creatures module edits on a species (Restore original removes them).
const FIELDS: PackedStringArray = ["types", "base_stats", "abilities", "catch_rate", "base_exp", "growth", "ev_yield",
	"gender", "gender_ratio", "height_m", "weight_kg", "egg_groups", "learnset", "prevo", "evos", "evo_type", "evo_level",
	"evo_item", "evo_move", "evo_condition"]
## How a species evolves, kept on it.
const EVOLUTION_FIELDS: PackedStringArray = ["prevo", "evos", "evo_type", "evo_level", "evo_item", "evo_move", "evo_condition"]
## A new species' fields when it copies none.
const NEW_SPECIES: Dictionary = {"types": ["Normal"], "base_stats": {"hp": 50, "atk": 50, "def": 50, "spa": 50, "spd": 50, "spe": 50},
	"abilities": {"0": "runaway"}, "catch_rate": 45, "base_exp": 64, "growth": "medium",
	"ev_yield": {"hp": 1, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}, "gender": "", "gender_ratio": {"M": 0.5, "F": 0.5},
	"height_m": 1.0, "weight_kg": 10.0, "egg_groups": ["Field"], "learnset": {"levelup": [[1, "tackle"], [1, "growl"]], "tm": [], "egg": [], "tutor": []},
	"prevo": "", "evos": [], "evo_type": "", "evo_level": 0, "evo_item": "", "evo_move": "", "evo_condition": ""}
const EGG_GROUPS: PackedStringArray = ["Monster", "Water 1", "Bug", "Flying", "Field", "Fairy", "Grass", "Human-Like",
	"Water 3", "Mineral", "Amorphous", "Water 2", "Ditto", "Dragon", "Undiscovered"]


static func folder(project_dir: String) -> String:
	return TGodotText.project_file(project_dir, TSpeciesOverrides.DIR)


static func file(project_dir: String, id: String) -> String:
	return folder(project_dir).path_join(BattleUtils.to_id(id) + ".json")


## What the project changes on a species (empty when nothing).
static func read(project_dir: String, id: String) -> Dictionary:
	var path: String = file(project_dir, id)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


## Writes what the project changes on a species; nothing left removes its file.
static func write(project_dir: String, id: String, data: Dictionary) -> Error:
	var path: String = file(project_dir, id)
	if data.is_empty():
		return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK
	DirAccess.make_dir_recursive_absolute(folder(project_dir))
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data, "\t", false))
	out.close()
	return OK


## Sets (or with `null`, removes) one field the project changes on a species.
static func set_field(project_dir: String, id: String, key: String, p_value: Variant) -> Error:
	var data: Dictionary = read(project_dir, id)
	if p_value == null:
		data.erase(key)
	else:
		data[key] = p_value
	return write(project_dir, id, data)


## Removes fields the project changes, back to Tessera's values.
static func restore(project_dir: String, id: String, keys: PackedStringArray) -> Error:
	var data: Dictionary = read(project_dir, id)
	for key: String in keys:
		data.erase(key)
	return write(project_dir, id, data)


## The species as Tessera has it, unchanged by any project (null when Tessera has none).
static func original(species_name: String) -> BattleSpecies:
	return BattleDex.get_species(species_name)


## A field's value as the game will see it: the project's, else Tessera's (a new species' file
## holds every field; one missing there gets the new species' default).
static func value(project_dir: String, species_name: String, key: String) -> Variant:
	var data: Dictionary = read(project_dir, species_name)
	if data.has(key):
		return data[key]
	if bool(data.get("new", false)):
		return NEW_SPECIES.get(key)
	return original_value(species_name, key)


## Whether `species_name` is a species of the project's own (made in the Creatures module).
static func is_new(project_dir: String, species_name: String) -> bool:
	return bool(read(project_dir, species_name).get("new", false))


## The project's own species, as `TSpeciesArt.species_index` lists species (name, number, one
## form), sorted by number.
static func new_species(project_dir: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(folder(project_dir)):
		return out
	for file_name: String in DirAccess.get_files_at(folder(project_dir)):
		if file_name.get_extension() != "json":
			continue
		var data: Dictionary = read(project_dir, file_name.get_basename())
		if bool(data.get("new", false)):
			var shown: String = str(data.get("name", file_name.get_basename()))
			out.append({"name": shown, "num": int(data.get("num", 0)), "forms": [{"name": shown, "forme": "", "gender": ""}]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["num"]) < int(b["num"]) if int(a["num"]) != int(b["num"]) else str(a["name"]) < str(b["name"]))
	return out


## The first Pokédex number after every species of Tessera and the project.
static func next_number(project_dir: String) -> int:
	var top: int = 0
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		top = maxi(top, int((entry as Dictionary).get("num", 0)))
	return top + 1


## Why a new species cannot be called `species_name` (a text key), or "" when it can.
static func name_problem(project_dir: String, species_name: String) -> String:
	var id: String = BattleUtils.to_id(species_name)
	if id.is_empty():
		return "APP_CREATURES_NEW_NAME_EMPTY"
	if original(species_name) != null or FileAccess.file_exists(file(project_dir, species_name)):
		return "APP_CREATURES_NEW_NAME_TAKEN"
	return ""


## Makes a species of the project's own: every field of `copy_of` (a species' values as the game
## sees them, but not how it evolves) or `NEW_SPECIES`, with its name and number. Returns its
## name, or "" when the name cannot be used (`name_problem`).
static func create(project_dir: String, species_name: String, num: int, copy_of: String = "") -> String:
	var shown: String = species_name.strip_edges()
	if not name_problem(project_dir, shown).is_empty():
		return ""
	var data: Dictionary = NEW_SPECIES.duplicate(true)
	if not copy_of.is_empty():
		for key: String in FIELDS:
			if not EVOLUTION_FIELDS.has(key):
				var copied: Variant = value(project_dir, copy_of, key)
				if copied != null:
					data[key] = copied.duplicate(true) if copied is Dictionary or copied is Array else copied
	data["new"] = true
	data["name"] = shown
	data["num"] = num
	write(project_dir, shown, data)
	return shown


## Deletes a species of the project's own, and takes it out of the evolutions of the others.
static func delete(project_dir: String, species_name: String) -> void:
	if not is_new(project_dir, species_name):
		return
	var prevo: String = str(value(project_dir, species_name, "prevo"))
	if not prevo.is_empty():
		var evos: Array = (value(project_dir, prevo, "evos") as Array).duplicate()
		evos.erase(species_name)
		set_field(project_dir, prevo, "evos", evos)
	DirAccess.remove_absolute(file(project_dir, species_name))


## A field's value as Tessera has it, in the files' form.
static func original_value(species_name: String, key: String) -> Variant:
	var species: BattleSpecies = original(species_name)
	if species == null:
		return null
	var resolved: BattleSpecies = species.resolved()
	match key:
		"types":
			return resolved.get_type_names()
		"base_stats":
			var stats: Dictionary = {}
			for stat: String in STATS:
				stats[stat] = int(resolved.base_stats.get(stat, 1))
			return stats
		"abilities":
			var abilities: Dictionary = {}
			for slot: String in resolved.abilities:
				var ability: BattleAbility = resolved.abilities[slot]
				if ability != null:
					abilities[slot] = String(ability.get_id())
			return abilities
		"height_m":
			return species.height_m
		"weight_kg":
			return species.weight_kg
		"gender":
			return species.gender
		"gender_ratio":
			return species.gender_ratio.duplicate()
		"egg_groups":
			return Array(species.egg_groups)
		"catch_rate":
			return TBw2SpeciesData.catch_rate(species_name)
		"base_exp":
			return TBw2SpeciesData.base_exp(species_name)
		"ev_yield":
			return TBw2SpeciesData.ev_yield(species_name)
		"growth":
			return TPokemonGrowth.curve_of(species_name)
		"learnset":
			return learnset_lists(species)
		"evos":
			return Array(species.evos)
	return species.get(key)


## A species' learnset in the files' form: of each kind (level up, TM, egg, tutor), the moves of the
## newest generation that has that kind, as `TPokemon.level_up_moves` reads level up (a move's first
## level there). Level up sorted by level, the rest by id.
static func learnset_lists(species: BattleSpecies) -> Dictionary:
	var learnset: Dictionary[StringName, PackedStringArray] = species.get_learnset()
	var out: Dictionary = {}
	for kind: String in LEARN_KINDS:
		var found: Array = []
		for generation: int in range(9, 0, -1):
			var prefix: String = "%d%s" % [generation, LEARN_KINDS[kind]]
			for move_id: StringName in learnset:
				for source: String in learnset[move_id]:
					if source.begins_with(prefix):
						if kind == "levelup":
							found.append([int(source.substr(prefix.length())), String(move_id)])
						else:
							found.append(String(move_id))
						break
			if not found.is_empty():
				break
		if kind == "levelup":
			found.sort_custom(func(a: Array, b: Array) -> bool:
				return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and str(a[1]) < str(b[1])))
		else:
			found.sort()
		out[kind] = found
	return out
