class_name TRegions
extends RefCounted
## The project's regions and the maps each holds, kept in `res://data/regions.json`:
## `{"regions": [{"id": "kanto", "name": "Kanto", "maps": ["res://maps/route_1.tscn", ...], ...}]}`.
## A map is in one region at most. Modules keep their own fields on a region (the Pokémon module's
## `evolution_forms`: which regional forms evolve there). The editor's Regions module and the map
## properties' Region field write the file (`write`, `assign`); the game reads it once (`load_file`)
## and asks for the region of the map the player is on (`current`).

const PATH: String = "res://data/regions.json"

static var _data: Dictionary = {}
static var _loaded: bool = false
## Tests set it to stand for the current map's region (its id); "" uses the current map.
static var current_override: String = ""


## Reads the file of a project (its folder, or "res://" in the game). An empty list when it is missing.
static func read(project_dir: String = "res://") -> Dictionary:
	var path: String = project_dir.path_join("data/regions.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var out: Dictionary = parsed as Dictionary if parsed is Dictionary else {}
	if not out.get("regions") is Array:
		out["regions"] = []
	return out


## Writes the file of a project.
static func write(project_dir: String, data: Dictionary) -> Error:
	var path: String = project_dir.path_join("data/regions.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	if project_dir == "res://":
		forget()
	return OK


## The regions in `data` (or the game's), in order.
static func regions(data: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Variant in (data if not data.is_empty() else load_file()).get("regions", []):
		if entry is Dictionary:
			out.append(entry as Dictionary)
	return out


## The region with `id`, {} when there is none.
static func region(id: String, data: Dictionary = {}) -> Dictionary:
	for found: Dictionary in regions(data):
		if str(found.get("id", "")) == id:
			return found
	return {}


## The region holding the map `res_path`, {} when it is in none.
static func of_map(res_path: String, data: Dictionary = {}) -> Dictionary:
	for found: Dictionary in regions(data):
		if (found.get("maps", []) as Array).has(res_path):
			return found
	return {}


## Puts the map `res_path` in region `id` ("" for none), out of any other, and writes the project's
## file.
static func assign(project_dir: String, res_path: String, id: String) -> Error:
	var data: Dictionary = read(project_dir)
	set_map(data, res_path, id)
	return write(project_dir, data)


## Puts the map in region `id` ("" for none) in `data`, out of any other.
static func set_map(data: Dictionary, res_path: String, id: String) -> void:
	for found: Dictionary in regions(data):
		var maps: Array = found.get("maps", []) as Array
		maps.erase(res_path)
		if str(found.get("id", "")) == id:
			maps.append(res_path)
		found["maps"] = maps


## A new region named `region_name` in `data`, with an id made from it (unique); returns the id.
static func add(data: Dictionary, region_name: String) -> String:
	var base: String = region_name.strip_edges().to_lower().replace(" ", "_").validate_filename()
	if base.is_empty():
		base = "region"
	var id: String = base
	var n: int = 2
	while not region(id, data).is_empty():
		id = "%s_%d" % [base, n]
		n += 1
	(data["regions"] as Array).append({"id": id, "name": region_name.strip_edges(), "maps": []})
	return id


## The game's regions, read once.
static func load_file() -> Dictionary:
	if not _loaded:
		_data = read("res://")
		_loaded = true
	return _data


## Uses `data` as the game's regions instead of the file (tests).
static func use(data: Dictionary) -> void:
	_data = data
	_loaded = true


## Forgets what was read (the file changed).
static func forget() -> void:
	_data = {}
	_loaded = false


## The region of the map the player is on, {} when it is in none.
static func current() -> Dictionary:
	if not current_override.is_empty():
		return region(current_override)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null or scene.scene_file_path.is_empty():
		return {}
	return of_map(scene.scene_file_path)
