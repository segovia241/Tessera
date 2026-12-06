class_name TMapDelete
extends RefCounted
## Deleting a map without breaking the project. Every text file of the project (maps, resources,
## scripts, data, the addons' scripts) is searched for the map: its path, its uid and its name as
## scripts write it (`MAP_ROUTE_101`). What points at it is of two kinds:
## - cleaned on deleting: another map's connection to it (taken away, `TMapConnections.write`), the
##   lists of maps a network room shares (`shared_maps`), the map groups (`data/map_groups.json`) and
##   the regions (`data/regions.json`);
## - in the way: anything else (a warp's target, a dive or surface map, a script's `warp(MAP_X)`, the
##   intro's start map, a respawn...). While one is left the map is not deleted, and each is listed
##   (file, line, text) so it can be changed first.
## The map's own files go to the project's trash (`TRASH_DIR/<time>/`, ignored by Godot), not away:
## its scene, its script file and its wild encounter tables when no other map uses them.

const TRASH_DIR: String = ".tessera_trash"
const TEXT_EXTENSIONS: PackedStringArray = ["tscn", "tres", "pks", "json", "gd", "cfg", "godot"]
const SKIPPED_DIRS: PackedStringArray = [".godot", ".git", TRASH_DIR, "assets/audio/loop_work"]
const GROUPS_FILE: String = "data/map_groups.json"
const REGIONS_FILE: String = "data/regions.json"
const ENCOUNTERS_DIR: String = "assets/encounters"

const KIND_CONNECTION: StringName = &"connection"
const KIND_SHARED: StringName = &"shared"
const KIND_GROUP: StringName = &"group"
const KIND_REGION: StringName = &"region"
const KIND_BLOCKING: StringName = &"blocking"


## A place that points at the map: its file (in the project), line (from 1) and text, and its kind.
class Reference:
	extends RefCounted
	var file: String = ""
	var line: int = 0
	var text: String = ""
	var kind: StringName = KIND_BLOCKING

	func blocks() -> bool:
		return kind == KIND_BLOCKING

	## What the place is, as a text key: a warp, a dive or surface map, a script, the intro's start
	## map, a respawn, or something else.
	func what() -> String:
		if text.contains("target_map"):
			return "APP_MAPS_REF_WARP"
		if text.contains("dive_map") or text.contains("emerge_map"):
			return "APP_MAPS_REF_DIVE"
		if text.contains("start_map") or text.contains("fallback_map"):
			return "APP_MAPS_REF_START"
		if text.contains("setrespawn"):
			return "APP_MAPS_REF_RESPAWN"
		if file.get_extension() == "pks":
			return "APP_MAPS_REF_SCRIPT"
		return "APP_MAPS_REF_OTHER"


## What deleting gave: `ok`, the references in the way (when not ok), what was cleaned, the files moved
## and the trash folder they went to.
class Result:
	extends RefCounted
	var ok: bool = false
	var error: String = ""
	var blocking: Array[Reference] = []
	var cleaned: Array[Reference] = []
	var moved: PackedStringArray = PackedStringArray()
	var trash: String = ""


## The name scripts give the map (`MAP_ROUTE_101` for `res://maps/route_101.tscn`).
static func script_name(res_path: String) -> String:
	return "MAP_" + res_path.get_file().get_basename().to_upper()


## The map's own files that go with it (project paths, "res://..."): its scene, its script file and
## its encounter tables, each only when nothing else names it.
static func own_files(project_dir: String, res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray([res_path])
	var text: String = FileAccess.get_file_as_string(_disk(project_dir, res_path))
	var script_file: String = _property(text, "script_file")
	if not script_file.is_empty() and FileAccess.file_exists(_disk(project_dir, script_file)) and _not_named_elsewhere(project_dir, script_file, [res_path]):
		out.append(script_file)
	for table: String in tables_of(text):
		var table_path: String = "res://" + ENCOUNTERS_DIR.path_join(table + ".tres")
		if not out.has(table_path) and FileAccess.file_exists(_disk(project_dir, table_path)) and _table_unused(project_dir, table, res_path):
			out.append(table_path)
	return out


## The wild encounter tables a map file names (`encounter_table`, `season_encounter_tables`).
static func tables_of(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for line: String in text.split("\n"):
		var clean: String = line.strip_edges()
		if clean.begins_with("encounter_table = ") or clean.begins_with("season_encounter_tables = "):
			for found: RegExMatch in RegEx.create_from_string("&?\"([^\"]+)\"").search_all(clean):
				if not out.has(found.get_string(1)):
					out.append(found.get_string(1))
	return out


## Everything in the project that points at the map, but for its own files.
static func references(project_dir: String, res_path: String) -> Array[Reference]:
	var out: Array[Reference] = []
	var own: PackedStringArray = own_files(project_dir, res_path)
	var needles: PackedStringArray = PackedStringArray([res_path])
	var uid: String = _uid(project_dir, res_path)
	if not uid.is_empty():
		needles.append(uid)
	var name_pattern: RegEx = RegEx.create_from_string("\\b%s\\b" % script_name(res_path))
	for file: String in text_files(project_dir):
		if own.has(file):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(_disk(project_dir, file)).split("\n")
		for i: int in lines.size():
			var line: String = lines[i]
			var hit: bool = name_pattern.search(line) != null
			for needle: String in needles:
				hit = hit or line.contains(needle)
			if not hit:
				continue
			var found: Reference = Reference.new()
			found.file = file
			found.line = i + 1
			found.text = line.strip_edges().left(160)
			found.kind = _kind_of(file, line, res_path)
			out.append(found)
	return out


## Deletes the map when nothing is in the way: cleans what points at it, moves its files to the
## trash. Never the project's only map.
static func delete(project_dir: String, res_path: String) -> Result:
	var result: Result = Result.new()
	if not FileAccess.file_exists(_disk(project_dir, res_path)):
		result.error = "missing"
		return result
	if TEditorMap.list(project_dir).size() <= 1:
		result.error = "last"
		return result
	var found: Array[Reference] = references(project_dir, res_path)
	for place: Reference in found:
		if place.blocks():
			result.blocking.append(place)
	if not result.blocking.is_empty():
		result.error = "used"
		return result
	var files: PackedStringArray = own_files(project_dir, res_path)
	for place: Reference in found:
		result.cleaned.append(place)
	_clean_connections(project_dir, res_path, found)
	_clean_shared(project_dir, res_path, found)
	_clean_groups(project_dir, res_path)
	_clean_regions(project_dir, res_path)
	result.trash = project_dir.path_join(TRASH_DIR).path_join(Time.get_datetime_string_from_system(false, false).replace(":", "-"))
	_ensure_trash(project_dir)
	for file: String in files:
		var from: String = _disk(project_dir, file)
		var to: String = result.trash.path_join(file.trim_prefix("res://"))
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		if DirAccess.rename_absolute(from, to) == OK:
			result.moved.append(file)
			for extra: String in [".import", ".uid"]:
				if FileAccess.file_exists(from + extra):
					DirAccess.rename_absolute(from + extra, to + extra)
	result.ok = result.moved.has(res_path)
	if not result.ok:
		result.error = "move"
	return result


## The project's text files (as "res://..." paths), the skipped folders left out.
static func text_files(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	_collect(project_dir, "", out)
	return out


static func _collect(project_dir: String, relative: String, out: PackedStringArray) -> void:
	var dir: String = project_dir.path_join(relative)
	for file: String in DirAccess.get_files_at(dir):
		if TEXT_EXTENSIONS.has(file.get_extension().to_lower()):
			out.append("res://" + relative.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		var inner: String = relative.path_join(sub)
		if sub.begins_with(".") or SKIPPED_DIRS.has(inner):
			continue
		_collect(project_dir, inner, out)


static func _kind_of(file: String, line: String, res_path: String) -> StringName:
	var clean: String = line.strip_edges()
	if file == "res://" + GROUPS_FILE:
		return KIND_GROUP
	if file == "res://" + REGIONS_FILE:
		return KIND_REGION
	if file.get_extension() == "tscn":
		if clean == "map = \"%s\"" % res_path:
			return KIND_CONNECTION
		if clean.begins_with("shared_maps = "):
			return KIND_SHARED
	return KIND_BLOCKING


static func _clean_connections(project_dir: String, res_path: String, found: Array[Reference]) -> void:
	var done: PackedStringArray = PackedStringArray()
	for place: Reference in found:
		if place.kind != KIND_CONNECTION or done.has(place.file):
			continue
		done.append(place.file)
		var other: TEditorMap = TEditorMap.load_from(project_dir, place.file)
		if other == null:
			continue
		var kept: Array[TMapConnections.Link] = []
		for link: TMapConnections.Link in TMapConnections.read(other):
			if link.map != res_path:
				kept.append(link)
		TMapConnections.write(other, kept)


static func _clean_shared(project_dir: String, res_path: String, found: Array[Reference]) -> void:
	var done: PackedStringArray = PackedStringArray()
	for place: Reference in found:
		if place.kind != KIND_SHARED or done.has(place.file):
			continue
		done.append(place.file)
		var path: String = _disk(project_dir, place.file)
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			if lines[i].strip_edges().begins_with("shared_maps = ") and lines[i].contains(res_path):
				lines[i] = lines[i].replace("\"%s\", " % res_path, "").replace(", \"%s\"" % res_path, "").replace("\"%s\"" % res_path, "")
		var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if out != null:
			out.store_string("\n".join(lines))
			out.close()


static func _clean_groups(project_dir: String, res_path: String) -> void:
	var path: String = project_dir.path_join(GROUPS_FILE)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not parsed is Dictionary:
		return
	for group: Variant in (parsed as Dictionary).get("groups", []) as Array:
		if group is Dictionary and (group as Dictionary).get("maps") is Array:
			((group as Dictionary)["maps"] as Array).erase(res_path)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out != null:
		out.store_string(JSON.stringify(parsed, "\t"))
		out.close()


static func _clean_regions(project_dir: String, res_path: String) -> void:
	if not FileAccess.file_exists(project_dir.path_join(REGIONS_FILE)):
		return
	var data: Dictionary = TRegions.read(project_dir)
	if not TRegions.of_map(res_path, data).is_empty():
		TRegions.set_map(data, res_path, "")
		TRegions.write(project_dir, data)


static func _ensure_trash(project_dir: String) -> void:
	var trash: String = project_dir.path_join(TRASH_DIR)
	DirAccess.make_dir_recursive_absolute(trash)
	if not FileAccess.file_exists(trash.path_join(".gdignore")):
		var ignore: FileAccess = FileAccess.open(trash.path_join(".gdignore"), FileAccess.WRITE)
		if ignore != null:
			ignore.close()


## Whether no text file but those in `except` names a project file.
static func _not_named_elsewhere(project_dir: String, file: String, except: PackedStringArray) -> bool:
	for other: String in text_files(project_dir):
		if except.has(other):
			continue
		if FileAccess.get_file_as_string(_disk(project_dir, other)).contains(file):
			return false
	return true


## Whether no other map names the encounter table `table`.
static func _table_unused(project_dir: String, table: String, res_path: String) -> bool:
	for other: String in TEditorMap.list(project_dir):
		if other != res_path and tables_of(FileAccess.get_file_as_string(_disk(project_dir, other))).has(table):
			return false
	return true


static func _uid(project_dir: String, res_path: String) -> String:
	var head: String = FileAccess.get_file_as_string(_disk(project_dir, res_path)).get_slice("\n", 0)
	var found: RegExMatch = RegEx.create_from_string("uid=\"(uid://[^\"]+)\"").search(head)
	return found.get_string(1) if found != null else ""


## A property's string value in a map file's text ("" when it has none).
static func _property(text: String, key: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("(?m)^%s = &?\"([^\"]*)\"$" % key).search(text)
	return found.get_string(1) if found != null else ""


static func _disk(project_dir: String, res_path: String) -> String:
	return project_dir.path_join(res_path.trim_prefix("res://"))
