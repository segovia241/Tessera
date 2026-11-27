class_name TGodotText
extends RefCounted
## A Godot text scene or resource (`.tscn`, `.tres`) read as text, for the map editor: Tessera
## edits a project's maps without loading them (their `res://` paths are the project's, not
## Tessera's). It splits the file into sections (`[ext_resource ...]`, `[sub_resource ...]`,
## `[node ...]`, `[resource]`) with their header attributes and their properties as raw value
## text, and keeps every line, so a save rewrites only the properties that changed.

## One `[...]` section: its kind, its header attributes and its properties (raw value text).
class Section:
	extends RefCounted
	var kind: String = ""
	var attributes: Dictionary[String, String] = {}
	var properties: Dictionary[String, String] = {}
	## Line index of the header, and of the first line after the section.
	var start: int = 0
	var end: int = 0

	func attribute(key: String, fallback: String = "") -> String:
		return attributes.get(key, fallback)

	func property(key: String, fallback: String = "") -> String:
		return properties.get(key, fallback)

var path: String = ""
var lines: PackedStringArray = PackedStringArray()
var sections: Array[Section] = []

static var _header: RegEx = null
static var _attribute: RegEx = null
static var _property: RegEx = null


## Reads `file` (an absolute path); null when it cannot be read.
static func open(file: String) -> TGodotText:
	if not FileAccess.file_exists(file):
		return null
	var text: TGodotText = TGodotText.new()
	text.path = file
	text.parse(FileAccess.get_file_as_string(file))
	return text


func parse(source: String) -> void:
	if _header == null:
		_header = RegEx.create_from_string("^\\[(\\w+)(.*)\\]\\s*$")
		_attribute = RegEx.create_from_string("(\\w+)=(\"(?:[^\"\\\\]|\\\\.)*\"|[^\\s\\]]+)")
		_property = RegEx.create_from_string("^([A-Za-z0-9_/:.]+) = (.*)$")
	lines = source.split("\n")
	sections.clear()
	var current: Section = null
	var key: String = ""
	for i: int in lines.size():
		var line: String = lines[i]
		var header: RegExMatch = _header.search(line)
		if header != null:
			if current != null:
				current.end = i
			current = Section.new()
			current.kind = header.get_string(1)
			current.start = i
			for found: RegExMatch in _attribute.search_all(header.get_string(2)):
				current.attributes[found.get_string(1)] = _unquote(found.get_string(2))
			sections.append(current)
			key = ""
			continue
		if current == null:
			continue
		var property: RegExMatch = _property.search(line)
		if property != null:
			key = property.get_string(1)
			current.properties[key] = property.get_string(2)
		elif not key.is_empty() and not line.is_empty():
			current.properties[key] += "\n" + line
	if current != null:
		current.end = lines.size()


## Sets a one-line property of a section (`key = value`), adding it after the header when the
## section has none (after its `script` line when it has one, which Godot needs set first). Every
## other line stays as it was.
func set_property(section: Section, key: String, value: String) -> void:
	var at: int = -1
	for i: int in range(section.start + 1, section.end):
		if lines[i].begins_with(key + " = "):
			at = i
			break
	if at >= 0:
		lines[at] = "%s = %s" % [key, value]
	else:
		var insert_at: int = section.start + 1
		for i: int in range(section.start + 1, section.end):
			if lines[i].begins_with("script = "):
				insert_at = i + 1
		lines.insert(insert_at, "%s = %s" % [key, value])
		_shift_after(section, 1)
	section.properties[key] = value


## Inserts `new_lines` before line `at` and reads the text again (sections are new objects).
func insert_lines(at: int, new_lines: PackedStringArray) -> void:
	for i: int in new_lines.size():
		lines.insert(at + i, new_lines[i])
	parse("\n".join(lines))


## Writes the text back to `path` (or `to`). Returns an error.
func save(to: String = "") -> Error:
	var file: FileAccess = FileAccess.open(to if not to.is_empty() else path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	file.close()
	return OK


func _shift_after(changed: Section, by: int) -> void:
	changed.end += by
	for section: Section in sections:
		if section != changed and section.start > changed.start:
			section.start += by
			section.end += by


func of_kind(kind: String) -> Array[Section]:
	var out: Array[Section] = []
	for section: Section in sections:
		if section.kind == kind:
			out.append(section)
	return out


## The `[ext_resource]` with this id, or null.
func ext_resource(id: String) -> Section:
	for section: Section in sections:
		if section.kind == "ext_resource" and section.attribute("id") == id:
			return section
	return null


## The `[sub_resource]` with this id, or null.
func sub_resource(id: String) -> Section:
	for section: Section in sections:
		if section.kind == "sub_resource" and section.attribute("id") == id:
			return section
	return null


## The `[resource]` section of a `.tres`, or null.
func resource() -> Section:
	for section: Section in sections:
		if section.kind == "resource":
			return section
	return null


## The id inside `ExtResource("id")` / `SubResource("id")`, or "".
static func reference_id(value: String) -> String:
	var open_at: int = value.find("(\"")
	var close_at: int = value.rfind("\")")
	if open_at < 0 or close_at <= open_at:
		return ""
	return value.substr(open_at + 2, close_at - open_at - 2)


## A `Vector2i(x, y)` / `Vector2(x, y)` value, or `fallback`.
static func vector2i(value: String, fallback: Vector2i = Vector2i.ZERO) -> Vector2i:
	var inside: String = value.get_slice("(", 1).get_slice(")", 0)
	var parts: PackedStringArray = inside.split(",")
	if parts.size() != 2:
		return fallback
	return Vector2i(roundi(parts[0].to_float()), roundi(parts[1].to_float()))


## A quoted string value without its quotes and escapes.
static func string_value(value: String) -> String:
	return _unquote(value.strip_edges())


## The `res://` path of a project file as an absolute path inside `project_dir`.
static func project_file(project_dir: String, res_path: String) -> String:
	return project_dir.path_join(res_path.trim_prefix("res://"))


static func _unquote(value: String) -> String:
	if value.length() >= 2 and value.begins_with("\"") and value.ends_with("\""):
		return value.substr(1, value.length() - 2).c_unescape()
	return value
