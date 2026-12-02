class_name TCredits
extends RefCounted
## The project's credits, kept in `res://data/credits.json`: the people (or groups) whose work the
## game uses, each with the list of what is used of theirs:
## `{"people": [{"name": "Ana", "uses": ["Battle sprites of generation 6", "Route 1 music"]}]}`.
## The editor's Credits module writes it (`write`); a game reads it once (`load_file`, `people`) to
## show it.

const PATH: String = "res://data/credits.json"

static var _data: Dictionary = {}
static var _loaded: bool = false


## Reads the file of a project (its folder, or "res://" in the game). No people when it is missing.
static func read(project_dir: String = "res://") -> Dictionary:
	var path: String = project_dir.path_join("data/credits.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var out: Dictionary = parsed as Dictionary if parsed is Dictionary else {}
	if not out.get("people") is Array:
		out["people"] = []
	return out


## Writes the file of a project.
static func write(project_dir: String, data: Dictionary) -> Error:
	var path: String = project_dir.path_join("data/credits.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t", false) + "\n")
	file.close()
	if project_dir == "res://":
		forget()
	return OK


## The people in `data` (or the game's), in order, each {name, uses}.
static func people(data: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Variant in (data if not data.is_empty() else load_file()).get("people", []):
		if entry is Dictionary:
			var person: Dictionary = entry as Dictionary
			if not person.get("uses") is Array:
				person["uses"] = []
			out.append(person)
	return out


## What is used of a person's work.
static func uses_of(person: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for use: Variant in person.get("uses", []):
		out.append(str(use))
	return out


## The game's credits, read once.
static func load_file() -> Dictionary:
	if not _loaded:
		_data = read("res://")
		_loaded = true
	return _data


## Forgets what was read (the file changed).
static func forget() -> void:
	_data = {}
	_loaded = false
