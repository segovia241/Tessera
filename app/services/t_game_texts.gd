class_name TGameTexts
extends RefCounted
## A game project's own texts: `res://i18n/game.csv` (`keys,en,es,...`, the translation Godot builds
## for the game when the project is imported). The editor writes a key's text in each language here
## so what it makes (a trainer's lines) speaks every language of the game. Rows and columns are kept
## in their order; a key is added at the end.

const FILE: String = "res://i18n/game.csv"


static func path(project_dir: String) -> String:
	return TGodotText.project_file(project_dir, FILE)


## The languages of the game (the CSV's columns after `keys`); `["en"]` when it has none.
static func languages(project_dir: String) -> PackedStringArray:
	var rows: Array[PackedStringArray] = _read(project_dir)
	var out: PackedStringArray = PackedStringArray()
	if not rows.is_empty():
		for i: int in range(1, rows[0].size()):
			out.append(rows[0][i])
	return out if not out.is_empty() else PackedStringArray(["en"])


## A key's text in each language (`{"en": "...", "es": "..."}`; empty when the key is not there).
static func texts(project_dir: String, key: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var rows: Array[PackedStringArray] = _read(project_dir)
	if rows.is_empty() or key.is_empty():
		return out
	for row: PackedStringArray in rows:
		if row.size() > 0 and row[0] == key:
			for i: int in range(1, rows[0].size()):
				out[rows[0][i]] = row[i] if i < row.size() else ""
	return out


## Sets a key's text in one language (adds the key, the file or the language when missing).
static func set_text(project_dir: String, key: String, language: String, text: String) -> Error:
	var values: Dictionary[String, String] = texts(project_dir, key)
	values[language] = text
	return set_texts(project_dir, key, values)


## Sets a key's texts (`{language: text}`); the other languages of the row keep theirs.
static func set_texts(project_dir: String, key: String, values: Dictionary[String, String]) -> Error:
	var rows: Array[PackedStringArray] = _read(project_dir)
	if rows.is_empty():
		rows.append(PackedStringArray(["keys", "en"]))
	var header: PackedStringArray = rows[0]
	for language: String in values:
		if not header.has(language):
			header.append(language)
	rows[0] = header
	var at: int = -1
	for i: int in range(1, rows.size()):
		if rows[i].size() > 0 and rows[i][0] == key:
			at = i
	var row: PackedStringArray = rows[at] if at >= 0 else PackedStringArray([key])
	row.resize(header.size())
	for i: int in range(1, header.size()):
		if values.has(header[i]):
			row[i] = values[header[i]]
	if at >= 0:
		rows[at] = row
	else:
		rows.append(row)
	return _write(project_dir, rows)


## Removes keys and their texts.
static func remove(project_dir: String, keys: PackedStringArray) -> Error:
	var rows: Array[PackedStringArray] = _read(project_dir)
	if rows.is_empty():
		return OK
	var kept: Array[PackedStringArray] = [rows[0]]
	for i: int in range(1, rows.size()):
		if rows[i].size() == 0 or not keys.has(rows[i][0]):
			kept.append(rows[i])
	return _write(project_dir, kept)


static func _read(project_dir: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var file: FileAccess = FileAccess.open(path(project_dir), FileAccess.READ)
	if file == null:
		return rows
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		rows.append(row)
	file.close()
	return rows


static func _write(project_dir: String, rows: Array[PackedStringArray]) -> Error:
	DirAccess.make_dir_recursive_absolute(path(project_dir).get_base_dir())
	var file: FileAccess = FileAccess.open(path(project_dir), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	for row: PackedStringArray in rows:
		file.store_csv_line(row)
	file.close()
	return OK
