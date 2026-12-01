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


## A field's value as the game will see it: the project's, else Tessera's.
static func value(project_dir: String, species_name: String, key: String) -> Variant:
	var data: Dictionary = read(project_dir, species_name)
	if data.has(key):
		return data[key]
	return original_value(species_name, key)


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
