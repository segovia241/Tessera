class_name TTrainerFiles
extends RefCounted
## The trainers of a project as the editor's Trainers module edits them: one JSON file each in the
## project's `data/trainers/` (`TBw2Trainers.DIR`, which the game reads), named by the trainer's id.
## A trainer: `name`, `class` (a `TBw2TrainerClasses` id), `double`, `money`, `intro`, `defeat` and
## `party`, up to six Pokémon (`{species, level, item, ability, gender, difficulty, moves}`;
## "Species level" entries of older files read as such).

const MAX_PARTY: int = 6


static func folder(project_dir: String) -> String:
	return TGodotText.project_file(project_dir, TBw2Trainers.DIR)


static func file(project_dir: String, id: String) -> String:
	return folder(project_dir).path_join(id + ".json")


## The project's trainer ids, sorted.
static func ids(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for name: String in DirAccess.get_files_at(folder(project_dir)):
		if name.get_extension() == "json":
			out.append(name.get_basename())
	out.sort()
	return out


## A trainer as written, its party's entries as Pokémon fields; empty when there is none.
static func read(project_dir: String, id: String) -> Dictionary:
	var path: String = file(project_dir, id)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed as Dictionary
	var party: Array = []
	for entry: Variant in data.get("party", []) as Array:
		party.append(pokemon_fields(entry))
	data["party"] = party
	return data


## A party entry as Pokémon fields ("Species level" becomes `{species, level}`).
static func pokemon_fields(entry: Variant) -> Dictionary:
	if entry is Dictionary:
		return (entry as Dictionary).duplicate(true)
	var parts: PackedStringArray = str(entry).strip_edges().rsplit(" ", true, 1)
	var level: int = parts[1].to_int() if parts.size() > 1 and parts[1].is_valid_int() else 5
	return {"species": parts[0], "level": level}


static func write(project_dir: String, id: String, data: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(folder(project_dir))
	var out: FileAccess = FileAccess.open(file(project_dir, id), FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data, "\t", false))
	out.close()
	return OK


## A free id from a name ("Youngster Joey": "youngster_joey", then "youngster_joey_2"…).
static func free_id(project_dir: String, from_name: String) -> String:
	var base: String = from_name.to_snake_case().validate_filename().replace(" ", "_")
	if base.is_empty():
		base = "trainer"
	var id: String = base
	var n: int = 2
	while FileAccess.file_exists(file(project_dir, id)):
		id = "%s_%d" % [base, n]
		n += 1
	return id


## Makes a trainer named `trainer_name` of class `class_id` with no Pokémon; returns its id.
static func create(project_dir: String, trainer_name: String, class_id: String = "youngster") -> String:
	var id: String = free_id(project_dir, trainer_name)
	var money: int = int(TBw2TrainerClasses.data(class_id).get("money", TBw2WildBattle.DEFAULT_MONEY_BASE))
	write(project_dir, id, {"name": trainer_name, "class": class_id, "double": false, "money": money, "intro": "", "defeat": "", "party": []})
	return id


## Copies a trainer under a new id ("<name> copy"); returns it, "" when there is nothing to copy.
static func copy_of(project_dir: String, id: String) -> String:
	var data: Dictionary = read(project_dir, id)
	if data.is_empty():
		return ""
	var copy_id: String = free_id(project_dir, id + "_copy")
	write(project_dir, copy_id, data)
	return copy_id


static func remove(project_dir: String, id: String) -> Error:
	return DirAccess.remove_absolute(file(project_dir, id))
