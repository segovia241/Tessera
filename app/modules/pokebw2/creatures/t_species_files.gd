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
	"evo_item", "evo_move", "evo_condition", "evo_region", "required_item", TBw2Fusion.FIELD]
## How a species evolves, kept on it.
const EVOLUTION_FIELDS: PackedStringArray = ["prevo", "evos", "evo_type", "evo_level", "evo_item", "evo_move", "evo_condition", "evo_region"]
## A new species' fields when it copies none.
const NEW_SPECIES: Dictionary = {"types": ["Normal"], "base_stats": {"hp": 50, "atk": 50, "def": 50, "spa": 50, "spd": 50, "spe": 50},
	"abilities": {"0": "runaway"}, "catch_rate": 45, "base_exp": 64, "growth": "medium",
	"ev_yield": {"hp": 1, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}, "gender": "", "gender_ratio": {"M": 0.5, "F": 0.5},
	"height_m": 1.0, "weight_kg": 10.0, "egg_groups": ["Field"], "learnset": {"levelup": [[1, "tackle"], [1, "growl"]], "tm": [], "egg": [], "tutor": []},
	"prevo": "", "evos": [], "evo_type": "", "evo_level": 0, "evo_item": "", "evo_move": "", "evo_condition": ""}
## What PokéAPI's data of a form brings to one Tessera has (`sync_forms`): its battle numbers.
const FORM_FIELDS: PackedStringArray = ["types", "base_stats", "abilities", "height_m", "weight_kg"]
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
## holds every field, or its whole Showdown entry when it came from PokéAPI; one missing there gets
## the new species' default).
static func value(project_dir: String, species_name: String, key: String) -> Variant:
	var data: Dictionary = read(project_dir, species_name)
	if data.has(key):
		return data[key]
	if data.get("showdown") is Dictionary:
		var built: Variant = value_of(TSpeciesOverrides.from_showdown(species_name, data["showdown"] as Dictionary), species_name, key)
		if built != null:
			return built
	if bool(data.get("new", false)):
		return NEW_SPECIES.get(key)
	return original_value(species_name, key)


## Whether `species_name` is a species of the project's own (made in the Creatures module).
static func is_new(project_dir: String, species_name: String) -> bool:
	return bool(read(project_dir, species_name).get("new", false))


## The project's own species, as `TSpeciesArt.species_index` lists species (name, number, forms: a
## form brought from PokéAPI goes under its species), sorted by number.
static func new_species(project_dir: String) -> Array:
	var out: Array = []
	var forms: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder(project_dir)):
		return out
	for file_name: String in DirAccess.get_files_at(folder(project_dir)):
		if file_name.get_extension() != "json":
			continue
		var data: Dictionary = read(project_dir, file_name.get_basename())
		if bool(data.get("new", false)):
			var shown: String = str(data.get("name", file_name.get_basename()))
			var raw: Dictionary = data.get("showdown", {}) as Dictionary
			if not str(raw.get("baseSpecies", "")).is_empty() and str(raw["baseSpecies"]) != shown:
				forms.append({"base": str(raw["baseSpecies"]), "form": {"name": shown, "forme": str(raw.get("forme", "")), "gender": ""}})
				continue
			out.append({"name": shown, "num": int(data.get("num", 0)), "forms": [{"name": shown, "forme": "", "gender": ""}]})
	for form: Dictionary in forms:
		for entry: Variant in out:
			if (entry as Dictionary)["name"] == form["base"]:
				((entry as Dictionary)["forms"] as Array).append(form["form"])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["num"]) < int(b["num"]) if int(a["num"]) != int(b["num"]) else str(a["name"]) < str(b["name"]))
	return out


## The project's own forms of species it does not make (Kyurem-Mega): {base, form: {name, forme,
## gender}} each, for `TSpeciesArt.species_index` to list under Tessera's species.
static func own_forms_of_others(project_dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder(project_dir)):
		return out
	for file_name: String in DirAccess.get_files_at(folder(project_dir)):
		if file_name.get_extension() != "json":
			continue
		var data: Dictionary = read(project_dir, file_name.get_basename())
		var raw: Dictionary = data.get("showdown", {}) as Dictionary if data.get("showdown") is Dictionary else {}
		var base: String = str(raw.get("baseSpecies", ""))
		var shown: String = str(data.get("name", raw.get("name", "")))
		if bool(data.get("new", false)) and not base.is_empty() and base != shown and not is_new(project_dir, base):
			out.append({"base": base, "form": {"name": shown, "forme": str(raw.get("forme", "")), "gender": ""}})
	return out


## The first Pokédex number after every species of Tessera and the project.
static func next_number(project_dir: String) -> int:
	var top: int = 0
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		top = maxi(top, int((entry as Dictionary).get("num", 0)))
	return top + 1


## Why a new species cannot be called `species_name` (a text key), or "" when it can: the project
## has one of that name (its species list, `TSpeciesArt.species_index`, or one of its own). A
## species Tessera has and the project removed can be made again; the changes the project had kept
## for it are replaced.
static func name_problem(project_dir: String, species_name: String) -> String:
	var id: String = BattleUtils.to_id(species_name)
	if id.is_empty():
		return "APP_CREATURES_NEW_NAME_EMPTY"
	if in_project(project_dir, species_name) or is_new(project_dir, species_name):
		return "APP_CREATURES_NEW_NAME_TAKEN"
	return ""


## Whether the project's species list (`TSpeciesArt.species_index`) has `species_name`.
static func in_project(project_dir: String, species_name: String) -> bool:
	var id: String = BattleUtils.to_id(species_name)
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		if BattleUtils.to_id(str((entry as Dictionary).get("name", ""))) == id:
			return true
	return false


## Tessera's or the project's name of a species from PokéAPI's ("mr-mime" → "Mr. Mime"), else the
## name capitalized.
static func name_from_api(project_dir: String, api_name: String) -> String:
	var id: String = BattleUtils.to_id(api_name)
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		if BattleUtils.to_id(str((entry as Dictionary).get("name", ""))) == id:
			return str((entry as Dictionary)["name"])
	var dex: BattleSpecies = BattleDex.get_species(id)
	return dex.name if dex != null else api_name.capitalize().replace(" ", "-")


## Writes PokéAPI's data of a species the project has (`TPokeApi.to_fields`): each field that
## differs from Tessera's is written, each that equals it (`same`) is left to Tessera, and so are a
## learnset PokéAPI only has part of (`learnset_within`) and an evolution item that is one of the
## species' ways (`evo_item_options`). Returns the fields written.
static func sync(project_dir: String, species_name: String, api_fields: Dictionary) -> PackedStringArray:
	var data: Dictionary = read(project_dir, species_name)
	var written: PackedStringArray = PackedStringArray()
	var own: bool = bool(data.get("new", false))
	for key: String in api_fields:
		if not FIELDS.has(key):
			continue
		var tessera: Variant = original_value(species_name, key)
		if not own and (same(key, api_fields[key], tessera)
				or (key == "learnset" and learnset_within(api_fields[key] as Dictionary, tessera as Dictionary))
				or (key == "evo_item" and (api_fields.get("evo_item_options", []) as Array).has(BattleUtils.to_id(str(tessera))))):
			data.erase(key)
			continue
		data[key] = api_fields[key]
		written.append(key)
	write(project_dir, species_name, data)
	return written


## Makes the species and forms `TSpeciesBuilder` built from PokéAPI (`entries`: Showdown id to entry)
## species of the project's own: one file each, with `new`, its name and number and the whole entry
## (`showdown`); the species' own file also gets `extras` (B2W2's data the entry lacks: catch rate,
## base experience, EVs, growth). Returns the species' name, or "" when the project has that name.
static func create_from_builder(project_dir: String, entries: Dictionary, extras: Dictionary) -> String:
	var base: String = ""
	for id: String in entries:
		var raw: Dictionary = entries[id] as Dictionary
		if str(raw.get("baseSpecies", "")).is_empty() or raw.get("baseSpecies") == raw.get("name"):
			base = str(raw.get("name", ""))
	if base.is_empty() or not name_problem(project_dir, base).is_empty():
		return ""
	for id: String in entries:
		var raw: Dictionary = entries[id] as Dictionary
		var shown: String = str(raw.get("name", id))
		var data: Dictionary = {"new": true, "name": shown, "num": int(raw.get("num", 0)), "showdown": raw}
		if shown == base:
			for key: String in extras:
				if key in ["catch_rate", "base_exp", "ev_yield", "growth"]:
					data[key] = extras[key]
		write(project_dir, shown, data)
	return base


## Brings PokéAPI's forms of a species the project has (`entries` from `TSpeciesBuilder`, the species
## itself left to `sync`): a form Tessera has gets each battle field that differs from Tessera's
## written to the project (`FORM_FIELDS`); one Tessera lacks becomes the project's own, whole
## (`showdown`). Returns {written: [form names with fields written], added: [form names added]}.
static func sync_forms(project_dir: String, species_name: String, entries: Dictionary) -> Dictionary:
	var written: PackedStringArray = PackedStringArray()
	var added: PackedStringArray = PackedStringArray()
	for id: String in entries:
		var raw: Dictionary = entries[id] as Dictionary
		var shown: String = str(raw.get("name", id))
		if shown == species_name or bool(raw.get("isCosmeticForme", false)):
			continue
		var tessera: BattleSpecies = BattleDex.get_species(id)
		if tessera == null:
			if not in_project(project_dir, shown) and read(project_dir, shown).is_empty():
				write(project_dir, shown, {"new": true, "name": shown, "num": int(raw.get("num", 0)), "showdown": raw})
				added.append(shown)
			continue
		var built: BattleSpecies = TSpeciesOverrides.from_showdown(id, raw)
		var fields: Dictionary = {}
		for key: String in FORM_FIELDS:
			fields[key] = value_of(built, shown, key)
		if not sync(project_dir, shown, fields).is_empty():
			written.append(shown)
	return {"written": written, "added": added}


## Whether every move of learnset `inner` is in `outer` (each kind, a level-up move at the same
## level). A sync keeps Tessera's learnset when PokéAPI's only lacks some of its moves: both are the
## newest game's, and Showdown's has the moves later updates added.
static func learnset_within(inner: Dictionary, outer: Dictionary) -> bool:
	var a: Dictionary = _normal("learnset", inner) as Dictionary
	var b: Dictionary = _normal("learnset", outer) as Dictionary
	for kind: String in LEARN_KINDS:
		for entry: Variant in a.get(kind, []):
			if not (b.get(kind, []) as Array).has(entry):
				return false
	return true


## Whether two values of a field are the same data for the game: lists of a learnset in any order,
## a 50/50 gender ratio written or left empty, numbers as numbers, items and moves by id ("Twin
## Beam", "twinbeam"), species by their base ("Wooper-Paldea", "Wooper"; "Oinkologne-F" with
## "Oinkologne"), and of an evolution's condition only the time of day `TBw2Evolution` reads.
static func same(key: String, a: Variant, b: Variant) -> bool:
	return JSON.stringify(_normal(key, a), "", true) == JSON.stringify(_normal(key, b), "", true)


## The species a form belongs to ("Wooper-Paldea" → "Wooper"; "Ho-Oh" stays).
static func base_name(species_name: String) -> String:
	var dex: BattleSpecies = BattleDex.get_species(species_name)
	if dex != null and not dex.base_species.is_empty():
		return dex.base_species
	return species_name


static func _normal(key: String, item: Variant) -> Variant:
	if item == null:
		return null
	match key:
		"gender_ratio":
			var ratio: Dictionary = item as Dictionary
			return {} if ratio.is_empty() or (is_equal_approx(float(ratio.get("M", 0.5)), 0.5) and is_equal_approx(float(ratio.get("F", 0.5)), 0.5)) else {"F": snappedf(float(ratio.get("F", 0)), 0.001)}
		"learnset":
			var lists: Dictionary = {}
			for kind: String in LEARN_KINDS:
				var entries: Array = []
				for entry: Variant in (item as Dictionary).get(kind, []):
					entries.append("%d|%s" % [int((entry as Array)[0]), str((entry as Array)[1])] if entry is Array else str(entry))
				entries.sort()
				lists[kind] = entries
			return lists
		"base_stats", "ev_yield":
			var numbers: Dictionary = {}
			for stat: String in STATS:
				numbers[stat] = int((item as Dictionary).get(stat, 0))
			return numbers
		"height_m", "weight_kg":
			return snappedf(float(item), 0.1)
		"evo_level", "catch_rate", "base_exp":
			return int(item)
		"evo_item", "evo_move":
			return BattleUtils.to_id(str(item))
		"egg_groups", "types":
			var sorted_names: Array = Array(item).duplicate() if not item is PackedStringArray else Array(item)
			if key == "egg_groups":
				sorted_names.sort()
			return sorted_names
		"prevo":
			return base_name(str(item))
		"evos":
			var bases: Array = []
			for each: Variant in item:
				if not bases.has(base_name(str(each))):
					bases.append(base_name(str(each)))
			bases.sort()
			return bases
		"evo_condition":
			var condition: String = str(item).to_lower()
			return "night" if condition.contains("night") else ("day" if condition.contains("day") else "")
	if item is PackedStringArray:
		return Array(item)
	return item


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


## The Mega Evolutions of `base` as the game will have them: Tessera's Mega forms and the project's
## own, each {name, item (the stone's name), own (made by the project)}.
static func megas_of(project_dir: String, base: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var species: BattleSpecies = original(base)
	if species != null and not is_new(project_dir, base):
		for form_name: String in species.other_formes:
			var form: BattleSpecies = original(form_name)
			if form != null and form.forme.begins_with("Mega"):
				out.append({"name": form.name, "item": str(read(project_dir, form.name).get("required_item", form.required_item)), "own": false})
	if not DirAccess.dir_exists_absolute(folder(project_dir)):
		return out
	for file_name: String in DirAccess.get_files_at(folder(project_dir)):
		if file_name.get_extension() != "json":
			continue
		var data: Dictionary = read(project_dir, file_name.get_basename())
		var raw: Dictionary = data.get("showdown", {}) as Dictionary if data.get("showdown") is Dictionary else {}
		if bool(data.get("new", false)) and str(raw.get("baseSpecies", "")) == base and str(raw.get("forme", "")).begins_with("Mega"):
			var shown: String = str(data.get("name", raw.get("name", "")))
			out.append({"name": shown, "item": mega_item(project_dir, shown), "own": true})
	return out


## The stone a Mega form of the project's own Mega Evolves with.
static func mega_item(project_dir: String, form_name: String) -> String:
	var data: Dictionary = read(project_dir, form_name)
	var raw: Dictionary = data.get("showdown", {}) as Dictionary if data.get("showdown") is Dictionary else {}
	return str(data.get("required_item", raw.get("requiredItem", "")))


## Whether a form exists only in battle (a Mega, Primal or Gigantamax form, or one the Dex marks
## `battleOnly`: Necrozma-Ultra, Aegislash-Blade...): it never leaves battle, so it learns nothing.
static func is_battle_only(project_dir: String, species_name: String) -> bool:
	var data: Dictionary = read(project_dir, species_name)
	var forme: String = ""
	var battle_only: bool = false
	if data.get("showdown") is Dictionary:
		forme = str((data["showdown"] as Dictionary).get("forme", ""))
		battle_only = (data["showdown"] as Dictionary).has("battleOnly")
	else:
		var species: BattleSpecies = original(species_name)
		if species == null:
			return false
		forme = species.forme
		battle_only = species.extra.has("battleOnly")
	return battle_only or forme.begins_with("Mega") or forme.begins_with("Primal") or forme == "Gmax"


## Whether a form learns its species' moves (it has no list of its own, in Tessera or the project).
static func inherits_learnset(project_dir: String, species_name: String) -> bool:
	var data: Dictionary = read(project_dir, species_name)
	if data.has("learnset"):
		return false
	if data.get("showdown") is Dictionary:
		return not (data["showdown"] as Dictionary).has("learnset")
	var species: BattleSpecies = original(species_name)
	return species != null and species.learnset.is_empty() and species.learnset_data.is_empty()


## Whether `species_name` is a Mega form (Tessera's or the project's).
static func is_mega(project_dir: String, species_name: String) -> bool:
	var data: Dictionary = read(project_dir, species_name)
	if data.get("showdown") is Dictionary:
		return str((data["showdown"] as Dictionary).get("forme", "")).begins_with("Mega")
	var species: BattleSpecies = original(species_name)
	return species != null and species.forme.begins_with("Mega")


## Makes a Mega form of the project's own for `base` (`suffix` "Mega", "Mega-X"...) that Mega Evolves
## with `item` (a stone's name), starting with the base's types, stats and abilities. Returns its name,
## "" when the name is taken.
static func add_mega(project_dir: String, base: String, suffix: String, item: String) -> String:
	var forme: String = suffix.strip_edges()
	if forme.is_empty():
		forme = "Mega"
	var shown: String = "%s-%s" % [base, forme]
	if not name_problem(project_dir, shown).is_empty():
		return ""
	var abilities: Dictionary = {}
	var ability_ids: Dictionary = value(project_dir, base, "abilities") as Dictionary
	for slot: Variant in ability_ids:
		var ability: BattleAbility = BattleDex.get_ability(str(ability_ids[slot]))
		abilities[str(slot)] = ability.name if ability != null else str(ability_ids[slot])
	var stats: Dictionary = value(project_dir, base, "base_stats") as Dictionary
	var raw: Dictionary = {"num": number_of(project_dir, base), "name": shown, "baseSpecies": base, "forme": forme,
		"types": value(project_dir, base, "types"), "baseStats": stats.duplicate(), "abilities": abilities,
		"heightm": float(value(project_dir, base, "height_m")), "weightkg": float(value(project_dir, base, "weight_kg")),
		"eggGroups": value(project_dir, base, "egg_groups"), "requiredItem": item}
	var gender: String = str(value(project_dir, base, "gender"))
	if not gender.is_empty():
		raw["gender"] = gender
	write(project_dir, shown, {"new": true, "name": shown, "num": int(raw["num"]), "showdown": raw})
	return shown


## Sets the stone a Mega form Mega Evolves with (Tessera's own stone again removes the change).
static func set_mega_item(project_dir: String, form_name: String, item: String) -> Error:
	var form: BattleSpecies = original(form_name)
	if form != null and not is_new(project_dir, form_name) and BattleUtils.to_id(form.required_item) == BattleUtils.to_id(item):
		return set_field(project_dir, form_name, "required_item", null)
	return set_field(project_dir, form_name, "required_item", item)


## The Pokédex number of a species (Tessera's or the project's).
static func number_of(project_dir: String, species_name: String) -> int:
	var data: Dictionary = read(project_dir, species_name)
	if data.has("num"):
		return int(data["num"])
	var species: BattleSpecies = original(species_name)
	return species.num if species != null else 0


## The fusions of a base species as the game will have them (`TBw2Fusion`): the project's list when
## it has one, else Tessera's.
static func fusions_of(project_dir: String, base: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var data: Dictionary = read(project_dir, base)
	var list: Variant = data.get(TBw2Fusion.FIELD) if data.has(TBw2Fusion.FIELD) else TBw2Fusion.table().get(base, [])
	for fusion: Variant in list as Array if list is Array else []:
		if fusion is Dictionary:
			out.append((fusion as Dictionary).duplicate(true))
	return out


## Writes the whole list of a species' fusions to the project.
static func write_fusions(project_dir: String, base: String, fusions: Array[Dictionary]) -> Error:
	return set_field(project_dir, base, TBw2Fusion.FIELD, fusions)


## The fusion a species is the result of, {base, partner, item} ({} when none).
static func fused_from(project_dir: String, species_name: String) -> Dictionary:
	var bases: PackedStringArray = PackedStringArray(TBw2Fusion.table().keys())
	var base: String = base_name(species_name)
	if not bases.has(base):
		bases.append(base)
	for candidate: String in bases:
		for fusion: Dictionary in fusions_of(project_dir, candidate):
			if str(fusion.get("result", "")) == species_name:
				return {"base": candidate, "partner": str(fusion.get("partner", "")), "item": str(fusion.get("item", ""))}
	return {}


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
	return value_of(original(species_name), species_name, key)


## A field of `species` in the files' form (`species_name` for B2W2's tables).
static func value_of(species: BattleSpecies, species_name: String, key: String) -> Variant:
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
		"evo_region":
			return str(species.extra.get("evoRegion", ""))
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
