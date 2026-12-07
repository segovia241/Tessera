class_name TProjectService
extends RefCounted
## Creates, lists, deletes and zips Tessera game projects, and keeps the recent-projects registry.
## A new project is templates/game_base plus addons/tessera_runtime, plus the overlays of a module
## template when one is chosen. Sources are read through DirAccess/FileAccess so they work from a
## .pck; in exported builds pre-packed zips under res://app/bundles/ are used when present.
## See docs/dev/UI.md.
@warning_ignore_start("integer_division")

const DEFAULT_REGISTRY: String = "user://projects.json"
const BASE_TEMPLATE: String = "res://templates/game_base"
const RUNTIME_ADDON: String = "res://addons/tessera_runtime"
const RUNTIME_DEST: String = "addons/tessera_runtime"
const BUNDLES_DIR: String = "res://app/bundles"
## The WebRTC plugin (webrtc-native), copied into the games of a template with `webrtc: true`. The
## app has it once `tools/build/fetch_webrtc_native.sh` has put it in the repository (ignored by
## git); without it such a project is made without internet rooms, as before.
const WEBRTC_SOURCE: String = "res://addons/webrtc_native"
const WEBRTC_DEST: String = "addons/webrtc_native"
const WEBRTC_EXTENSION: String = "webrtc_native.gdextension"
const SKIPPED_DIRS: Array[String] = [".godot", ".import", ".git"]
const TEMPLATE_MARKERS: Array[String] = [".gdignore"]
## The templates packed for builds without the source tree (`write_bundle`).
const BUNDLE_EXTENSION: String = ".tbundle"
const BUNDLE_MAGIC: String = "TESSERABUNDLE2"
const FOLDER_NAME: String = "TesseraProjects"
const NAME_MAX_LENGTH: int = 64
const DEFAULT_SIZE: Vector2i = Vector2i(640, 360)
const MIN_SIZE: Vector2i = Vector2i(160, 120)
const MAX_SIZE: Vector2i = Vector2i(3840, 2160)
const WINDOW_FIT: Vector2i = Vector2i(1280, 768)
## How a new project's game is drawn (Godot's `display/window/stretch/mode`): `HD` at the window's
## resolution, so pictures bigger than the game's pixels stay sharp (`canvas_items`, the default);
## `PIXEL` at the game's own resolution and then stretched, every pixel the same size (`viewport`).
enum DrawMode { HD, PIXEL }
const STRETCH_MODES: PackedStringArray = ["canvas_items", "viewport"]

var registry_path: String = DEFAULT_REGISTRY
var base_sources: Array = [[BASE_TEMPLATE, "."], [RUNTIME_ADDON, RUNTIME_DEST]]
var prefer_bundles: bool = not OS.has_feature("editor")
var last_error: String = ""

var _projects: Array[Dictionary] = []


func _init(p_registry_path: String = DEFAULT_REGISTRY) -> void:
	registry_path = p_registry_path
	load_registry()


static func is_mobile() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Where new projects go: the Documents folder's TesseraProjects; on a phone without access to shared
## folders (`TStorageAccess`), the app's own folder.
static func default_projects_dir() -> String:
	if is_mobile():
		var shared: String = TStorageAccess.shared_documents() if TStorageAccess.has_shared_access() else ""
		return shared.path_join(FOLDER_NAME) if not shared.is_empty() else ProjectSettings.globalize_path("user://projects")
	var docs: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs.is_empty():
		docs = OS.get_environment("HOME")
	if docs.is_empty():
		return ProjectSettings.globalize_path("user://projects")
	return docs.path_join(FOLDER_NAME)


static func default_exports_dir() -> String:
	if is_mobile():
		var shared: String = TStorageAccess.shared_downloads() if TStorageAccess.has_shared_access() else ""
		return shared if not shared.is_empty() else ProjectSettings.globalize_path("user://exports")
	var downloads: String = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if downloads.is_empty():
		return default_projects_dir().path_join("Exports")
	return downloads


static func folder_name_for(project_name: String) -> String:
	var out: String = ""
	for ch: String in project_name.strip_edges():
		if ch in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"] or ch.unicode_at(0) < 32:
			out += "_"
		else:
			out += ch
	out = out.strip_edges().trim_suffix(".")
	return out


func validate_name(project_name: String) -> String:
	var clean: String = project_name.strip_edges()
	if clean.is_empty():
		return tr("APP_ERR_NAME_EMPTY")
	if clean.length() > NAME_MAX_LENGTH:
		return tr("APP_ERR_NAME_LONG").format({"max": NAME_MAX_LENGTH})
	if folder_name_for(clean).is_empty() or folder_name_for(clean).begins_with("."):
		return tr("APP_ERR_NAME_CHARS")
	return ""


func destination_for(project_name: String, parent_dir: String) -> String:
	return parent_dir.path_join(folder_name_for(project_name))


func validate_destination(project_name: String, parent_dir: String) -> String:
	if parent_dir.strip_edges().is_empty():
		return tr("APP_ERR_FOLDER_EMPTY")
	var dest: String = destination_for(project_name, parent_dir)
	if DirAccess.dir_exists_absolute(dest) and not _is_dir_empty(dest):
		return tr("APP_ERR_FOLDER_EXISTS")
	return ""


func validate_size(size: Vector2i) -> String:
	if size.x < MIN_SIZE.x or size.y < MIN_SIZE.y or size.x > MAX_SIZE.x or size.y > MAX_SIZE.y:
		return tr("APP_ERR_SIZE").format({"min": "%d x %d" % [MIN_SIZE.x, MIN_SIZE.y], "max": "%d x %d" % [MAX_SIZE.x, MAX_SIZE.y]})
	return ""


## Makes a project: the base sources, then `overlays` ([source, folder] pairs), then takes away the
## files `remove` names (paths in the project: a template drops what it does not use from the base).
func create_project(project_name: String, parent_dir: String, overlays: Array = [], size: Vector2i = Vector2i.ZERO, screens: Dictionary = {}, art: PackedStringArray = PackedStringArray(), settings: Dictionary = {}, remove: PackedStringArray = PackedStringArray(), draw_mode: DrawMode = DrawMode.HD) -> Dictionary:
	last_error = validate_name(project_name)
	if last_error.is_empty():
		last_error = validate_destination(project_name, parent_dir)
	if last_error.is_empty() and size != Vector2i.ZERO:
		last_error = validate_size(size)
	if not last_error.is_empty():
		return {}
	var dest: String = destination_for(project_name, parent_dir)
	var created: bool = not DirAccess.dir_exists_absolute(dest)
	var err: Error = DirAccess.make_dir_recursive_absolute(dest)
	if err != OK:
		last_error = tr("APP_ERR_MAKE_FOLDER").format({"error": error_string(err)})
		return {}
	var sources: Array = base_sources.duplicate()
	sources.append_array(overlays)
	for pair: Array in sources:
		var target: String = dest if String(pair[1]) in [".", ""] else dest.path_join(String(pair[1]))
		err = copy_source(String(pair[0]), target)
		if err != OK:
			last_error = tr("APP_ERR_COPY").format({"path": String(pair[0]), "error": error_string(err)})
			_discard_partial(dest, created)
			return {}
	for unused: String in remove:
		if not unused.is_empty() and not ".." in unused.split("/") and FileAccess.file_exists(dest.path_join(unused)):
			DirAccess.remove_absolute(dest.path_join(unused))
	err = write_project_name(dest.path_join("project.godot"), project_name.strip_edges())
	if err == OK and size != Vector2i.ZERO:
		err = write_project_size(dest.path_join("project.godot"), size)
	for section: Variant in settings:
		if err == OK:
			err = write_project_settings(dest.path_join("project.godot"), str(section), settings[section] as Dictionary)
	if err == OK:
		err = write_draw_mode(dest.path_join("project.godot"), draw_mode)
	if err == OK:
		err = register_extensions(dest)
	if err == OK:
		TScreenEject.eject(dest, TScreenEject.screens_for(screens), art)
	if err != OK:
		last_error = tr("APP_ERR_WRITE_PROJECT").format({"error": error_string(err)})
		_discard_partial(dest, created)
		return {}
	return register(dest, project_name.strip_edges())


## Lists the project's GDExtensions (the WebRTC plugin) in `.godot/extension_list.cfg`, as the Godot
## editor does on its first import, so the game loads them without being opened in it first.
static func register_extensions(dest: String) -> Error:
	var extension: String = WEBRTC_DEST.path_join(WEBRTC_EXTENSION)
	if not FileAccess.file_exists(dest.path_join(extension)):
		return OK
	var err: Error = DirAccess.make_dir_recursive_absolute(dest.path_join(".godot"))
	if err != OK:
		return err
	return _write_text(dest.path_join(".godot/extension_list.cfg"), "res://%s\n" % extension)


static func _discard_partial(dest: String, created: bool) -> void:
	if created:
		delete_dir(dest)
	else:
		clear_dir(dest)


func copy_source(res_dir: String, target_dir: String) -> Error:
	if prefer_bundles:
		var bundle: String = bundle_path_for(res_dir)
		if FileAccess.file_exists(bundle):
			return extract_bundle(bundle, target_dir)
	if not DirAccess.dir_exists_absolute(res_dir):
		return OK
	return copy_dir(res_dir, target_dir, TEMPLATE_MARKERS)


static func bundle_path_for(res_dir: String) -> String:
	return BUNDLES_DIR.path_join(res_dir.trim_prefix("res://").trim_suffix("/").replace("/", "__") + BUNDLE_EXTENSION)


static func copy_dir(from_dir: String, to_dir: String, skip_files: Array[String] = []) -> Error:
	var dir: DirAccess = DirAccess.open(from_dir)
	if dir == null:
		return DirAccess.get_open_error()
	dir.include_hidden = true
	var err: Error = DirAccess.make_dir_recursive_absolute(to_dir)
	if err != OK:
		return err
	for file: String in dir.get_files():
		if dir.is_link(file) or file in skip_files:
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(from_dir.path_join(file))
		if bytes.is_empty() and FileAccess.get_open_error() != OK:
			return FileAccess.get_open_error()
		var out: FileAccess = FileAccess.open(to_dir.path_join(file), FileAccess.WRITE)
		if out == null:
			return FileAccess.get_open_error()
		out.store_buffer(bytes)
		out.close()
	for sub: String in dir.get_directories():
		if sub in SKIPPED_DIRS or dir.is_link(sub):
			continue
		err = copy_dir(from_dir.path_join(sub), to_dir.path_join(sub), skip_files)
		if err != OK:
			return err
	return OK


static func write_project_name(project_file: String, project_name: String) -> Error:
	var escaped: String = project_name.replace("\\", "\\\\").replace("\"", "\\\"")
	if not FileAccess.file_exists(project_file):
		var text: String = "config_version=5\n\n[application]\n\nconfig/name=\"%s\"\nconfig/features=PackedStringArray(\"4.7\", \"GL Compatibility\")\n\n[rendering]\n\nrenderer/rendering_method=\"gl_compatibility\"\nrenderer/rendering_method.mobile=\"gl_compatibility\"\n" % escaped
		return _write_text(project_file, text)
	return write_project_settings(project_file, "application", {"config/name": "\"%s\"" % escaped})


static func write_project_size(project_file: String, size: Vector2i) -> Error:
	var window: Vector2i = window_size_for(size)
	return write_project_settings(project_file, "display", {
		"window/size/viewport_width": str(size.x), "window/size/viewport_height": str(size.y),
		"window/size/window_width_override": str(window.x), "window/size/window_height_override": str(window.y)})


static func write_draw_mode(project_file: String, mode: DrawMode) -> Error:
	return write_project_settings(project_file, "display", {"window/stretch/mode": "\"%s\"" % STRETCH_MODES[int(mode)]})


## The draw mode written in a project (`HD` when the setting is missing or unknown, Godot's own
## default being `disabled`, which a Tessera project never uses).
static func read_draw_mode(project_file: String) -> DrawMode:
	var section: String = ""
	for raw: String in FileAccess.get_file_as_string(project_file).split("\n"):
		var l: String = raw.strip_edges()
		if l.begins_with("[") and l.ends_with("]"):
			section = l
		elif section == "[display]" and l.begins_with("window/stretch/mode="):
			return DrawMode.PIXEL if l.get_slice("=", 1).strip_edges().trim_prefix("\"").trim_suffix("\"") == STRETCH_MODES[int(DrawMode.PIXEL)] else DrawMode.HD
	return DrawMode.HD


static func window_size_for(size: Vector2i) -> Vector2i:
	return size * maxi(1, mini(WINDOW_FIT.x / maxi(size.x, 1), WINDOW_FIT.y / maxi(size.y, 1)))


static func read_project_size(project_file: String) -> Vector2i:
	var size: Vector2i = Vector2i.ZERO
	var section: String = ""
	for raw: String in FileAccess.get_file_as_string(project_file).split("\n"):
		var l: String = raw.strip_edges()
		if l.begins_with("[") and l.ends_with("]"):
			section = l
		elif section == "[display]" and l.begins_with("window/size/viewport_width="):
			size.x = int(l.get_slice("=", 1))
		elif section == "[display]" and l.begins_with("window/size/viewport_height="):
			size.y = int(l.get_slice("=", 1))
	return size


static func write_project_settings(project_file: String, section: String, values: Dictionary) -> Error:
	var lines: PackedStringArray = FileAccess.get_file_as_string(project_file).split("\n")
	var header: String = "[%s]" % section
	for key: String in values:
		var line: String = "%s=%s" % [key, values[key]]
		var current: String = ""
		var header_index: int = -1
		var done: bool = false
		for i: int in lines.size():
			var l: String = lines[i].strip_edges()
			if l.begins_with("[") and l.ends_with("]"):
				current = l
				if current == header:
					header_index = i
			elif current == header and l.begins_with(key + "="):
				lines[i] = line
				done = true
				break
		if done:
			continue
		if header_index < 0:
			lines.append("")
			lines.append(header)
			lines.append("")
			lines.append(line)
		else:
			lines.insert(header_index + 1, line)
			lines.insert(header_index + 1, "")
	return _write_text(project_file, "\n".join(lines))


static func _write_text(path: String, text: String) -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	f.close()
	return OK


static func _is_dir_empty(path: String) -> bool:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return true
	dir.include_hidden = true
	return dir.get_files().is_empty() and dir.get_directories().is_empty()


static func is_project_dir(path: String) -> bool:
	return FileAccess.file_exists(path.path_join("project.godot"))


func load_registry() -> void:
	_projects.clear()
	if not FileAccess.file_exists(registry_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(registry_path))
	if not data is Dictionary:
		return
	var list: Variant = (data as Dictionary).get("projects", [])
	if not list is Array:
		return
	for entry: Variant in list:
		if entry is Dictionary and (entry as Dictionary).has("path"):
			var e: Dictionary = entry as Dictionary
			_projects.append({
				"name": String(e.get("name", String(e["path"]).get_file())),
				"path": String(e["path"]),
				"last_opened": int(e.get("last_opened", 0)),
			})


func save_registry() -> Error:
	DirAccess.make_dir_recursive_absolute(registry_path.get_base_dir())
	return _write_text(registry_path, JSON.stringify({"version": 1, "projects": _projects}, "\t"))


func list_projects(include_missing: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for p: Dictionary in _projects:
		if include_missing or is_project_dir(p["path"]):
			result.append(p.duplicate())
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["last_opened"]) > int(b["last_opened"]))
	return result


func find_project(path: String) -> Dictionary:
	for p: Dictionary in _projects:
		if p["path"] == path:
			return p.duplicate()
	return {}


func register(path: String, project_name: String = "") -> Dictionary:
	var now: int = int(Time.get_unix_time_from_system())
	for p: Dictionary in _projects:
		if p["path"] == path:
			if not project_name.is_empty():
				p["name"] = project_name
			p["last_opened"] = now
			save_registry()
			return p.duplicate()
	var entry: Dictionary = {"name": project_name if not project_name.is_empty() else path.get_file(), "path": path, "last_opened": now}
	_projects.append(entry)
	save_registry()
	return entry.duplicate()


func touch(path: String) -> void:
	register(path)


func forget(path: String) -> void:
	for i: int in range(_projects.size() - 1, -1, -1):
		if _projects[i]["path"] == path:
			_projects.remove_at(i)
	save_registry()


func delete_project(path: String) -> Error:
	if not is_project_dir(path):
		forget(path)
		last_error = tr("APP_ERR_NOT_PROJECT")
		return ERR_FILE_NOT_FOUND
	var err: Error = delete_dir(path)
	if err != OK:
		last_error = tr("APP_ERR_DELETE").format({"error": error_string(err)})
		return err
	forget(path)
	return OK


static func delete_dir(path: String) -> Error:
	var err: Error = clear_dir(path)
	if err != OK:
		return err
	return DirAccess.remove_absolute(path)


static func clear_dir(path: String) -> Error:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return DirAccess.get_open_error()
	dir.include_hidden = true
	for file: String in dir.get_files():
		var err: Error = DirAccess.remove_absolute(path.path_join(file))
		if err != OK:
			return err
	for sub: String in dir.get_directories():
		var err: Error
		if dir.is_link(sub):
			err = DirAccess.remove_absolute(path.path_join(sub))
		else:
			err = delete_dir(path.path_join(sub))
		if err != OK:
			return err
	return OK


func export_zip(project_path: String, zip_path: String) -> Error:
	if not DirAccess.dir_exists_absolute(project_path):
		last_error = tr("APP_ERR_NO_PROJECT_FOLDER")
		return ERR_FILE_NOT_FOUND
	DirAccess.make_dir_recursive_absolute(zip_path.get_base_dir())
	var err: Error = zip_dir(project_path, zip_path, project_path.get_file())
	if err != OK:
		last_error = tr("APP_ERR_ZIP").format({"error": error_string(err)})
	return err


func default_zip_path(project_path: String) -> String:
	var base: String = default_exports_dir().path_join(project_path.get_file())
	var candidate: String = base + ".zip"
	var n: int = 2
	while FileAccess.file_exists(candidate):
		candidate = "%s (%d).zip" % [base, n]
		n += 1
	return candidate


static func zip_dir(source_dir: String, zip_path: String, root_name: String = "", skip_files: Array[String] = []) -> Error:
	var packer: ZIPPacker = ZIPPacker.new()
	var err: Error = packer.open(zip_path)
	if err != OK:
		return err
	err = _zip_add(packer, source_dir, root_name, skip_files)
	packer.close()
	return err


static func _zip_add(packer: ZIPPacker, dir_path: String, prefix: String, skip_files: Array[String] = []) -> Error:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return DirAccess.get_open_error()
	dir.include_hidden = true
	for file: String in dir.get_files():
		if dir.is_link(file) or file in skip_files:
			continue
		var source: FileAccess = FileAccess.open(dir_path.path_join(file), FileAccess.READ)
		if source == null:
			return FileAccess.get_open_error()
		var bytes: PackedByteArray = source.get_buffer(source.get_length())
		var read_err: Error = source.get_error()
		source.close()
		if read_err != OK and read_err != ERR_FILE_EOF:
			return read_err
		var err: Error = packer.start_file(prefix.path_join(file) if not prefix.is_empty() else file)
		if err != OK:
			return err
		err = packer.write_file(bytes)
		packer.close_file()
		if err != OK:
			return err
	for sub: String in dir.get_directories():
		if sub in SKIPPED_DIRS or dir.is_link(sub):
			continue
		var err: Error = _zip_add(packer, dir_path.path_join(sub), prefix.path_join(sub) if not prefix.is_empty() else sub, skip_files)
		if err != OK:
			return err
	return OK


static func extract_zip(zip_path: String, target_dir: String) -> Error:
	var reader: ZIPReader = ZIPReader.new()
	var err: Error = reader.open(zip_path)
	if err != OK:
		return err
	for entry: String in reader.get_files():
		if entry.ends_with("/") or entry.begins_with("/") or ".." in entry.split("/") or entry.get_file() in TEMPLATE_MARKERS:
			continue
		var out_path: String = target_dir.path_join(entry)
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			reader.close()
			return FileAccess.get_open_error()
		f.store_buffer(reader.read_file(entry))
		f.close()
	reader.close()
	return OK


static func write_bundles(sources: Array, bundles_dir: String) -> Error:
	DirAccess.make_dir_recursive_absolute(bundles_dir)
	for res_dir: String in sources:
		var name: String = bundle_path_for(res_dir).get_file()
		var err: Error = write_bundle(res_dir, bundles_dir.path_join(name))
		if err != OK:
			return err
	return OK


## Packs the files under `source_dir` (not SKIPPED_DIRS, not TEMPLATE_MARKERS) into one bundle file:
## `BUNDLE_MAGIC`, then for each file its relative path (u32 length and UTF-8) and its bytes (u64
## length and data), then a zero length; the whole stream compressed with zstd. Read front to back
## in one pass (`extract_bundle`); a zip's reader looks every entry up from the start of its index,
## which made a 14000-file template take hours on a phone.
static func write_bundle(source_dir: String, bundle_path: String) -> Error:
	var out: FileAccess = FileAccess.open_compressed(bundle_path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if out == null:
		return FileAccess.get_open_error()
	out.store_buffer(BUNDLE_MAGIC.to_ascii_buffer())
	var err: Error = _bundle_add(out, source_dir, "")
	out.store_32(0)
	out.close()
	return err


static func _bundle_add(out: FileAccess, dir_path: String, prefix: String) -> Error:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return DirAccess.get_open_error()
	dir.include_hidden = true
	for file: String in dir.get_files():
		if dir.is_link(file) or file in TEMPLATE_MARKERS:
			continue
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(dir_path.path_join(file))
		if bytes.is_empty() and FileAccess.get_open_error() != OK:
			return FileAccess.get_open_error()
		var path: PackedByteArray = prefix.path_join(file).to_utf8_buffer() if not prefix.is_empty() else file.to_utf8_buffer()
		out.store_32(path.size())
		out.store_buffer(path)
		out.store_64(bytes.size())
		out.store_buffer(bytes)
	for sub: String in dir.get_directories():
		if sub in SKIPPED_DIRS or dir.is_link(sub):
			continue
		var err: Error = _bundle_add(out, dir_path.path_join(sub), prefix.path_join(sub) if not prefix.is_empty() else sub)
		if err != OK:
			return err
	return OK


## Writes the files of a bundle (`write_bundle`) under `target_dir`, in one pass.
static func extract_bundle(bundle_path: String, target_dir: String) -> Error:
	var source: FileAccess = FileAccess.open_compressed(bundle_path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if source == null:
		return FileAccess.get_open_error()
	if source.get_buffer(BUNDLE_MAGIC.length()).get_string_from_ascii() != BUNDLE_MAGIC:
		source.close()
		return ERR_FILE_UNRECOGNIZED
	var made: Dictionary[String, bool] = {}
	while true:
		var path_length: int = source.get_32()
		if path_length == 0 or source.eof_reached():
			break
		var entry: String = source.get_buffer(path_length).get_string_from_utf8()
		var bytes: PackedByteArray = source.get_buffer(source.get_64())
		if entry.is_empty() or entry.begins_with("/") or ".." in entry.split("/"):
			continue
		var out_path: String = target_dir.path_join(entry)
		var folder: String = out_path.get_base_dir()
		if not made.has(folder):
			DirAccess.make_dir_recursive_absolute(folder)
			made[folder] = true
		var out: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		if out == null:
			source.close()
			return FileAccess.get_open_error()
		out.store_buffer(bytes)
		out.close()
	source.close()
	return OK
