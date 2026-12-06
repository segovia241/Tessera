extends TTest

const APP_CSV: String = "res://app/i18n/app.csv"
const RUNTIME_CSV: String = "res://addons/tessera_runtime/i18n/runtime.csv"
const GAME_CSV: String = "res://templates/game_base/i18n/game.csv"
const MODULE_CSVS: PackedStringArray = ["res://addons/tessera_pokebw2/i18n/pokebw2.csv"]
const GAME_PROJECT: String = "res://templates/game_base/project.godot"
const SCAN_ROOTS: PackedStringArray = ["res://app", "res://addons/tessera_runtime", "res://addons/tessera_ui", "res://templates", "res://addons/tessera_pokebw2"]

var tables: Dictionary[String, Dictionary] = {}
var headers: Dictionary[String, PackedStringArray] = {}
var used: Dictionary[String, bool] = {}
var prefixes: PackedStringArray = PackedStringArray()
var key_regex: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")
var placeholder_regex: RegEx = RegEx.create_from_string("\\{[a-z_][a-z0-9_]*\\}")
var literal_regex: RegEx = RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
var base_dir: String = ""


func run() -> void:
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/i18n")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir)
	for path: String in [APP_CSV, RUNTIME_CSV, GAME_CSV]:
		_check_csv(path)
	for path: String in _module_csvs():
		_check_csv(path)
	_check_cross_tables()
	_check_registration()
	_scan_sources()
	_check_unused()
	_test_locale()
	await _test_live_switch()
	TLocale.user_path = base_dir.path_join("reset.cfg")
	TLocale.set_locale("en")
	TProjectService.delete_dir(base_dir)


func _check_csv(path: String) -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	check(not bytes.is_empty(), "%s exists" % path)
	check(bytes.get_string_from_utf8().to_utf8_buffer() == bytes, "%s is valid UTF-8" % path)
	check(bytes.size() < 3 or not (bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF), "%s has no BOM" % path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	headers[path] = header
	check(header.size() >= 2 and header[0] == "keys" and header[1] == "en", "%s header starts with keys,en" % path)
	var locales: PackedStringArray = PackedStringArray()
	for i: int in range(1, header.size()):
		check(not header[i].is_empty() and not locales.has(header[i]), "%s column %d is a new locale" % [path, i])
		locales.append(header[i])
	var rows: Dictionary = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		var key: String = row[0]
		check(row.size() == header.size(), "%s %s has %d cells" % [path, key, header.size()])
		check(key_regex.search(key) != null, "%s key %s is UPPER_SNAKE" % [path, key])
		check(not rows.has(key), "%s key %s is unique" % [path, key])
		var expected: PackedStringArray = _placeholders(row[1] if row.size() > 1 else "")
		for i: int in range(1, mini(row.size(), header.size())):
			check(not row[i].strip_edges().is_empty(), "%s %s has text for %s" % [path, key, header[i]])
			check_eq(_placeholders(row[i]), expected, "%s %s placeholders in %s" % [path, key, header[i]])
		rows[key] = row
		var prefix: String = key.get_slice("_", 0) + "_"
		if not prefixes.has(prefix):
			prefixes.append(prefix)
	tables[path] = rows
	check(rows.size() > 0, "%s has rows" % path)


func _placeholders(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for m: RegExMatch in placeholder_regex.search_all(text):
		if not out.has(m.get_string()):
			out.append(m.get_string())
	out.sort()
	return out


func _module_csvs() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path: String in MODULE_CSVS:
		if FileAccess.file_exists(path):
			out.append(path)
	return out


func _module_csv_for(path: String) -> String:
	for csv: String in _module_csvs():
		var module_id: String = csv.get_file().get_basename()
		for root: String in [csv.get_base_dir().get_base_dir(), "res://templates/" + module_id, "res://app/modules/" + module_id]:
			if path.begins_with(root + "/"):
				return csv
	return ""


func _check_cross_tables() -> void:
	var app_rows: Dictionary = tables.get(APP_CSV, {})
	var runtime_rows: Dictionary = tables.get(RUNTIME_CSV, {})
	var game_rows: Dictionary = tables.get(GAME_CSV, {})
	for key: String in app_rows:
		check(key.begins_with("APP_") or key.begins_with("UI_"), "app key %s uses APP_ or UI_" % key)
		check(not runtime_rows.has(key), "%s is only in app.csv" % key)
	for key: String in runtime_rows:
		check(not (key.begins_with("APP_") or key.begins_with("UI_") or key.begins_with("GAME_")), "runtime key %s has a runtime prefix" % key)
	for key: String in game_rows:
		check(key.begins_with("GAME_"), "game key %s uses GAME_" % key)
	check_eq(headers.get(APP_CSV, PackedStringArray()), headers.get(RUNTIME_CSV, PackedStringArray()), "app and runtime have the same languages")
	for csv: String in _module_csvs():
		for key: String in tables.get(csv, {}):
			check(not runtime_rows.has(key) and not app_rows.has(key) and not game_rows.has(key), "module key %s is only in %s" % [key, csv.get_file()])
			check(not (key.begins_with("APP_") or key.begins_with("UI_") or key.begins_with("GAME_")), "module key %s has a module prefix" % key)
		check_eq(headers.get(csv, PackedStringArray()), headers.get(RUNTIME_CSV, PackedStringArray()), "%s has the runtime's languages" % csv.get_file())


func _check_registration() -> void:
	var listed: PackedStringArray = ProjectSettings.get_setting(TLocale.SETTINGS_KEY, PackedStringArray())
	var all_csvs: PackedStringArray = PackedStringArray([APP_CSV, RUNTIME_CSV, GAME_CSV])
	all_csvs.append_array(_module_csvs())
	for csv: String in all_csvs:
		var cfg: ConfigFile = ConfigFile.new()
		check_eq(cfg.load(csv + ".import"), OK, "%s.import exists" % csv)
		var dest: Array = cfg.get_value("deps", "dest_files", [])
		var header: PackedStringArray = headers.get(csv, PackedStringArray())
		check_eq(dest.size(), header.size() - 1, "%s is imported with one translation per column" % csv)
		for path: Variant in dest:
			if csv == GAME_CSV:
				check(str(path).begins_with("res://i18n/game."), "%s is imported inside the game project" % path)
			else:
				check(ResourceLoader.exists(str(path)), "%s exists" % path)
	for path: String in ["res://app/i18n/app.en.translation", "res://addons/tessera_runtime/i18n/runtime.en.translation"]:
		check(listed.has(path), "project.godot registers %s" % path)
	for csv: String in _module_csvs():
		var module_translation: String = csv.get_basename() + ".en.translation"
		check(listed.has(module_translation), "project.godot registers %s" % module_translation)
	for path: String in listed:
		check(not path.begins_with("res://templates/"), "the app does not register game translations (%s)" % path)
	_check_move_names(listed)
	var game_project: ConfigFile = ConfigFile.new()
	check_eq(game_project.load(GAME_PROJECT), OK, "template project.godot parses")
	var game_listed: PackedStringArray = game_project.get_value("internationalization", "locale/translations", PackedStringArray())
	for path: String in ["res://addons/tessera_runtime/i18n/runtime.en.translation", "res://i18n/game.en.translation"]:
		check(game_listed.has(path), "the game template registers %s" % path)
	for path: String in game_listed:
		check(path.begins_with("res://addons/tessera_runtime/i18n/runtime.") or path.begins_with("res://i18n/game."), "game translation %s comes from runtime.csv or game.csv" % path)


## The move names (`moves.csv`) are registered in the app and in every game the Pokémon module makes.
func _check_move_names(listed: PackedStringArray) -> void:
	var module: Script = load("res://app/modules/pokebw2/module.gd") as Script
	if module == null:
		return
	var settings: Dictionary = module.get_script_constant_map().get("SETTINGS", {}) as Dictionary
	var game_list: String = str((settings.get("internationalization", {}) as Dictionary).get("locale/translations", ""))
	for language: String in ["en", "es"]:
		var path: String = "res://addons/tessera_pokebw2/i18n/moves.%s.translation" % language
		check(listed.has(path), "project.godot registers %s" % path)
		check(game_list.contains("\"%s\"" % path), "a Pokémon game registers %s" % path)
		check(ResourceLoader.exists(path), "%s exists" % path)


func _allowed_tables(path: String) -> PackedStringArray:
	var module_csv: String = _module_csv_for(path)
	if not module_csv.is_empty() and path.begins_with("res://app/"):
		return PackedStringArray([APP_CSV, RUNTIME_CSV, module_csv])
	if not module_csv.is_empty():
		return PackedStringArray([RUNTIME_CSV, module_csv])
	if path.begins_with("res://addons/tessera_runtime/"):
		return PackedStringArray([RUNTIME_CSV])
	if path.begins_with("res://templates/"):
		return PackedStringArray([RUNTIME_CSV, GAME_CSV])
	return PackedStringArray([APP_CSV, RUNTIME_CSV])


func _scan_sources() -> void:
	var files: PackedStringArray = PackedStringArray()
	for root_dir: String in SCAN_ROOTS:
		_collect(root_dir, files)
	check(files.size() > 20, "sources found")
	var found: int = 0
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		var allowed: PackedStringArray = _allowed_tables(path)
		for m: RegExMatch in literal_regex.search_all(text):
			var literal: String = m.get_string(1)
			var percent: int = literal.find("%")
			var dynamic: bool = literal.ends_with("_") or percent > 0
			var key: String = literal.left(percent) if percent > 0 else literal
			if not _is_key_like(key, dynamic):
				continue
			found += 1
			if dynamic:
				var matched: bool = false
				for table: String in allowed:
					for k: String in tables.get(table, {}):
						if k.begins_with(key):
							matched = true
							used[k] = true
				check(matched, "%s: dynamic key prefix %s matches keys in %s" % [path, key, ", ".join(allowed)])
				continue
			var exists: bool = false
			for table: String in allowed:
				if (tables.get(table, {}) as Dictionary).has(key):
					exists = true
			used[key] = true
			check(exists, "%s: key %s exists in %s" % [path, key, ", ".join(allowed)])
	check(found > 100, "keys found in sources (%d)" % found)


func _is_key_like(text: String, dynamic: bool) -> bool:
	var probe: String = text + "X" if dynamic else text
	if key_regex.search(probe) == null:
		return false
	return prefixes.has(text.get_slice("_", 0) + "_")


func _collect(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file: String in dir.get_files():
		if file.get_extension() in ["gd", "tscn"]:
			out.append(dir_path.path_join(file))
	for sub: String in dir.get_directories():
		if not sub.begins_with("."):
			_collect(dir_path.path_join(sub), out)


func _check_unused() -> void:
	for table: String in tables:
		var unused: PackedStringArray = PackedStringArray()
		for key: String in tables[table]:
			if not used.has(key):
				unused.append(key)
		if table == APP_CSV:
			check(unused.is_empty(), "app.csv has no unused keys (%s)" % ", ".join(unused))
		elif not unused.is_empty():
			print("test_i18n: %s keys not referenced in code: %s" % [table.get_file(), ", ".join(unused)])


func _test_locale() -> void:
	var codes: PackedStringArray = TLocale.available()
	check(codes.has("en") and codes.has("es"), "available languages include en and es (%s)" % ", ".join(codes))
	check_eq(codes[0], "en", "English is listed first")
	var columns: PackedStringArray = headers.get(RUNTIME_CSV, PackedStringArray()).slice(1)
	for c: String in columns:
		check(codes.has(c), "the %s column is an available language" % c)
	check_eq(TLocale.language_name("en"), "English", "English name")
	check_eq(TLocale.language_name("es"), "Español", "Spanish native name")
	var before: int = TranslationServer.get_translations().size()
	TLocale.register_csv(RUNTIME_CSV)
	TLocale.register_project_translations()
	check_eq(TranslationServer.get_translations().size(), before, "registering twice adds nothing")
	var path: String = base_dir.path_join("nested/locale.cfg")
	TLocale.user_path = path
	TLocale.set_locale("es")
	check_eq(TLocale.current(), "es", "choice is Spanish")
	check_eq(TLocale.active(), "es", "Spanish applied")
	check_eq(TranslationServer.translate(&"NET_REASON_GAME"), &"es otro juego", "runtime text in Spanish")
	check_eq(TLocale.language_name(""), "Sistema", "System option translated")
	check(FileAccess.file_exists(path), "choice saved")
	TranslationServer.set_locale("en")
	TLocale.load_user()
	check_eq(TLocale.current(), "es", "saved choice loaded")
	check_eq(TLocale.active(), "es", "saved choice applied")
	TLocale.set_locale("es_MX")
	check_eq(TLocale.active(), "es", "a regional code falls back to its language")
	TLocale.set_locale("xx")
	check_eq(TLocale.active(), TLocale.FALLBACK, "an unknown language falls back to English")
	TLocale.set_locale("")
	check_eq(TLocale.current(), "", "system choice")
	check_eq(TLocale.active(), TLocale.resolve(""), "system language applied")
	check(codes.has(TLocale.active()), "the system language resolves to an available one")
	TLocale.load_user()
	check_eq(TLocale.current(), "", "system choice persisted")
	TLocale.user_path = base_dir.path_join("missing.cfg")
	TLocale.load_user()
	check_eq(TLocale.current(), "", "no file means system")
	TLocale.set_locale("en")


func _frames(n: int = 3) -> void:
	for i: int in n:
		await process_frame


func _test_live_switch() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base_dir.path_join("projects.json")
	app.settings_path = base_dir.path_join("settings.cfg")
	app.locale_path = base_dir.path_join("app_locale.cfg")
	app.projects_dir = base_dir.path_join("projects")
	app.manage_window = false
	viewport.add_child(app)
	await _frames()
	var manager: TProjectManagerScreen = app.current_screen() as TProjectManagerScreen
	check_eq(manager.count_label.text, "Start something new", "manager in English")
	app.open_settings()
	await _frames()
	var settings: TSettingsScreen = app.current_screen() as TSettingsScreen
	var subtitle: Label = settings.about_item._subtitle_label
	var title: Label = settings.find_children("*", "TAppBar", true, false)[0]._title_label
	check(subtitle.text.begins_with("Grid RPG maker"), "about line in English")
	check_eq(title.atr(title.text), "Settings", "title in English")
	var es_index: int = settings.language_codes.find("es")
	check(es_index > 0, "Spanish is offered")
	check_eq(settings.language_picker.get_item_text(es_index), "Español", "Spanish shown by its own name")
	settings.language_picker.select(es_index)
	settings.language_picker.item_selected.emit(es_index)
	await _frames()
	check_eq(TLocale.current(), "es", "picker sets the language")
	check(subtitle.text.begins_with("Creador de RPG"), "about line switches to Spanish (%s)" % subtitle.text)
	check_eq(title.atr(title.text), "Ajustes", "title renders in Spanish")
	check_eq(manager.count_label.text, "Empieza algo nuevo", "hidden screens follow the language")
	var saved: ConfigFile = ConfigFile.new()
	check_eq(saved.load(app.locale_path), OK, "language saved")
	check_eq(str(saved.get_value("locale", "code", "")), "es", "Spanish persisted")
	settings.language_picker.select(0)
	settings.language_picker.item_selected.emit(0)
	await _frames()
	check_eq(TLocale.current(), "", "back to the system language")
	viewport.queue_free()
	await _frames()
