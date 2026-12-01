extends SceneTree
## Converts the generated parts of NoomEngine's battle export (`export/combate`) into
## `res://addons/tessera_pokebw2/battle/showdown/`. Usage:
## `godot --headless --path . -s res://tools/pokebw2/battle/import_showdown_export.gd -- <path to export/combate>`
## Then `tools/pokebw2/battle/trim_species_data.gd` takes out what Tessera does not use and
## `godot --headless --path . --import` registers the classes and UIDs. See docs/dev/pokebw2/BATTLE_PORT.md.

const TYPER: GDScript = preload("res://tools/pokebw2/battle/gdscript_typer.gd")
const OLD_ROOT: String = "res://combate/"
const NEW_ROOT: String = "res://addons/tessera_pokebw2/battle/showdown/"
const SCRIPT_DIRS: PackedStringArray = ["sim/ps", "dex"]
const DATA_DIR: String = "dex_data"
const INDEX_FILE: String = "dex_data/index.res"
const INDEX_SCRIPT: String = "sim/hand/ps_dex_index.gd"
const UID_SEED: String = "tessera_showdown:"
## Put on every converted script: warnings that are how the code was translated from Showdown's
## JavaScript (callbacks keep Showdown's full signatures, parameters named as BattleMove's fields,
## ternaries between JS values of any type), not mistakes.
const TRANSLATED_WARNINGS: String = '@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")'

var _source: String = ""
var _uid_map: Dictionary[String, String] = {}
var _md5_map: Dictionary[String, String] = {}
var _produced: Dictionary[String, bool] = {}
var _written: int = 0
var _unchanged: int = 0
var _errors: int = 0
var _uid_regex: RegEx = RegEx.create_from_string("uid=\"(uid://[a-z0-9]+)\"")


class ScriptRedirect:
	extends ResourceFormatLoader
	var from: String = ""
	var to: String = ""

	func _init(from_path: String, to_path: String) -> void:
		from = from_path
		to = to_path

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray(["gd"])

	func _recognize_path(path: String, _type: StringName) -> bool:
		return path == from

	func _handles_type(type: StringName) -> bool:
		return type == &"Script" or type == &"GDScript" or type == &""

	func _get_resource_type(path: String) -> String:
		return "GDScript" if path == from else ""

	func _load(_path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
		return load(to)


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NEW_ROOT + "dex_data/species_source.json"))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --headless --path . -s res://tools/pokebw2/battle/import_showdown_export.gd -- <export/combate>")
		quit(2)
		return
	_source = args[0].simplify_path()
	if not DirAccess.dir_exists_absolute(_source.path_join("sim/ps")) or not FileAccess.file_exists(_source.path_join(INDEX_FILE)):
		printerr("import_showdown_export: %s is not an export/combate folder" % _source)
		quit(2)
		return
	if not FileAccess.file_exists(NEW_ROOT + INDEX_SCRIPT):
		printerr("import_showdown_export: the hand-written runtime is missing (%s)" % (NEW_ROOT + INDEX_SCRIPT))
		quit(2)
		return
	var started: int = Time.get_ticks_msec()
	_build_uid_map()
	_convert_scripts()
	_convert_data()
	_convert_index()
	_remove_stale()
	print("import_showdown_export: %d files written, %d unchanged, %d errors (%.1f s)" % [_written, _unchanged,
		_errors, (Time.get_ticks_msec() - started) / 1000.0])
	quit(1 if _errors > 0 else 0)


static func uid_for(path: String) -> String:
	var digest: PackedByteArray = (UID_SEED + path).md5_buffer()
	return ResourceUID.id_to_text(digest.decode_s64(0) & 0x7FFFFFFFFFFFFFFF)


static func _is_generated(relative: String) -> bool:
	if relative.begins_with(DATA_DIR + "/"):
		return true
	for directory: String in SCRIPT_DIRS:
		if relative.begins_with(directory + "/"):
			return true
	return false


func _files(relative_dir: String, extension: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var base: String = _source.path_join(relative_dir)
	for file: String in DirAccess.get_files_at(base):
		if file.get_extension() == extension:
			result.append(relative_dir.path_join(file))
	for directory: String in DirAccess.get_directories_at(base):
		result.append_array(_files(relative_dir.path_join(directory), extension))
	result.sort()
	return result


func _all_files(relative_dir: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var base: String = _source.path_join(relative_dir)
	for file: String in DirAccess.get_files_at(base):
		result.append(relative_dir.path_join(file) if not relative_dir.is_empty() else file)
	for directory: String in DirAccess.get_directories_at(base):
		result.append_array(_all_files(relative_dir.path_join(directory) if not relative_dir.is_empty() else directory))
	return result


func _build_uid_map() -> void:
	for relative: String in _all_files(""):
		if relative.ends_with(".gd.uid"):
			var old_uid: String = FileAccess.get_file_as_string(_source.path_join(relative)).strip_edges()
			var script_path: String = relative.trim_suffix(".uid")
			if _is_generated(script_path):
				_uid_map[old_uid] = uid_for(NEW_ROOT + script_path)
			elif FileAccess.file_exists(NEW_ROOT + relative):
				_uid_map[old_uid] = FileAccess.get_file_as_string(NEW_ROOT + relative).strip_edges()
		elif relative.ends_with(".tres"):
			var header: String = _first_line(_source.path_join(relative))
			var found: RegExMatch = _uid_regex.search(header)
			if found != null:
				_uid_map[found.get_string(1)] = uid_for(NEW_ROOT + relative)


static func _first_line(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file.get_line() if file != null else ""


func _convert_scripts() -> void:
	var models: Dictionary[String, Object] = {}
	var classes: Dictionary = {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		classes[String(entry["class"])] = true
	for directory: String in SCRIPT_DIRS:
		for relative: String in _files(directory, "gd"):
			var text: String = FileAccess.get_file_as_string(_source.path_join(relative)).replace(OLD_ROOT, NEW_ROOT)
			var model: Object = TYPER.analyze(text)
			models[relative] = model
			var class_text: String = model.get("class_name_text")
			if not class_text.is_empty():
				classes[class_text] = true
	var forced: Dictionary = {}
	for relative: String in models:
		TYPER.value_call_names(models[relative], classes, forced)
	for relative: String in models:
		_write(relative, with_translated_warnings(TYPER.emit(models[relative], forced)))
		_write(relative + ".uid", uid_for(NEW_ROOT + relative) + "\n")


func _convert_data() -> void:
	for relative: String in _files(DATA_DIR, "tres"):
		var source_path: String = _source.path_join(relative)
		var text: String = FileAccess.get_file_as_string(source_path).replace(OLD_ROOT, NEW_ROOT)
		var matches: Array[RegExMatch] = _uid_regex.search_all(text)
		for index: int in range(matches.size() - 1, -1, -1):
			var found: RegExMatch = matches[index]
			var old_uid: String = found.get_string(1)
			if not _uid_map.has(old_uid):
				_error("%s: unknown %s" % [relative, old_uid])
				continue
			text = text.substr(0, found.get_start(1)) + _uid_map[old_uid] + text.substr(found.get_end(1))
		_write(relative, text)
		_md5_map[FileAccess.get_md5(source_path)] = FileAccess.get_md5(NEW_ROOT + relative)


func _convert_index() -> void:
	var redirect: ScriptRedirect = ScriptRedirect.new(OLD_ROOT + INDEX_SCRIPT, NEW_ROOT + INDEX_SCRIPT)
	ResourceLoader.add_resource_format_loader(redirect, true)
	var index: Resource = ResourceLoader.load(_source.path_join(INDEX_FILE), "", ResourceLoader.CACHE_MODE_IGNORE)
	if index == null or not (index.get("tables") is Dictionary):
		ResourceLoader.remove_resource_format_loader(redirect)
		_error("cannot read %s" % _source.path_join(INDEX_FILE))
		return
	ResourceLoader.remove_resource_format_loader(redirect)
	var tables: Dictionary = index.get("tables")
	var stale: int = 0
	for table: Variant in tables:
		var entries: Dictionary = tables[table]
		for id: Variant in entries:
			var entry: Array = entries[id]
			var old_md5: String = String(entry[2])
			if old_md5.is_empty():
				continue
			if _md5_map.has(old_md5):
				entry[2] = _md5_map[old_md5]
			else:
				stale += 1
	if stale > 0:
		print("import_showdown_export: %d index entries do not match any .tres (they load from their .tres)" % stale)
	var fresh: Resource = (load(NEW_ROOT + INDEX_SCRIPT) as GDScript).new()
	fresh.set("tables", tables)
	var temporary: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/showdown_index.res")
	DirAccess.make_dir_recursive_absolute(temporary.get_base_dir())
	var error: Error = ResourceSaver.save(fresh, temporary, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_error("cannot save the index (%s)" % error_string(error))
		return
	ResourceSaver.set_uid(temporary, ResourceUID.text_to_id(uid_for(NEW_ROOT + INDEX_FILE)))
	_write_bytes(INDEX_FILE, FileAccess.get_file_as_bytes(temporary))
	DirAccess.remove_absolute(temporary)


func _remove_stale() -> void:
	var removed: int = 0
	for directory: String in SCRIPT_DIRS + PackedStringArray([DATA_DIR]):
		removed += _remove_stale_in(NEW_ROOT + directory, directory)
	if removed > 0:
		print("import_showdown_export: %d stale files removed" % removed)


func _remove_stale_in(path: String, relative: String) -> int:
	var removed: int = 0
	for file: String in DirAccess.get_files_at(path):
		if not _produced.has(relative.path_join(file)):
			DirAccess.remove_absolute(path.path_join(file))
			removed += 1
	for directory: String in DirAccess.get_directories_at(path):
		removed += _remove_stale_in(path.path_join(directory), relative.path_join(directory))
	return removed


## `text` with `TRANSLATED_WARNINGS` after its header (class_name, extends, doc comment).
static func with_translated_warnings(text: String) -> String:
	if text.contains(TRANSLATED_WARNINGS):
		return text
	var lines: PackedStringArray = text.split("\n")
	var at: int = 0
	while at < lines.size() and (lines[at].begins_with("class_name") or lines[at].begins_with("extends") or lines[at].begins_with("@tool") or lines[at].begins_with("##")):
		at += 1
	lines.insert(at, TRANSLATED_WARNINGS)
	return "\n".join(lines)


func _write(relative: String, text: String) -> void:
	_write_bytes(relative, text.to_utf8_buffer())


func _write_bytes(relative: String, bytes: PackedByteArray) -> void:
	_produced[relative] = true
	var path: String = NEW_ROOT + relative
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == bytes:
		_unchanged += 1
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_error("cannot write %s" % path)
		return
	file.store_buffer(bytes)
	_written += 1


func _error(message: String) -> void:
	_errors += 1
	printerr("import_showdown_export: " + message)
