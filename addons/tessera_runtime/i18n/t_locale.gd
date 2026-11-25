class_name TLocale
extends RefCounted
## Language of the game or app. The languages are the columns of the translation CSVs registered in
## the project settings; the player's choice is saved in [member user_path]. Games load it when the
## first [TesseraMap] starts.

const DEFAULT_PATH: String = "user://tessera_locale.cfg"
const FALLBACK: String = "en"
const SYSTEM: String = ""
const NAME_KEY: StringName = &"LOCALE_NATIVE_NAME"
const SYSTEM_KEY: StringName = &"LOCALE_SYSTEM"
const SETTINGS_KEY: String = "internationalization/locale/translations"

static var user_path: String = DEFAULT_PATH
static var _choice: String = SYSTEM
static var _loaded: bool = false


static func available() -> PackedStringArray:
	register_project_translations()
	var found: PackedStringArray = PackedStringArray()
	for locale: String in TranslationServer.get_loaded_locales():
		var code: String = TranslationServer.standardize_locale(locale)
		if not found.has(code):
			found.append(code)
	found.sort()
	if found.has(FALLBACK):
		found.remove_at(found.find(FALLBACK))
		found.insert(0, FALLBACK)
	return found


static func current() -> String:
	return _choice


static func active() -> String:
	return TranslationServer.get_locale()


static func set_locale(code: String) -> void:
	_choice = _normalize(code)
	_apply()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("locale", "code", _choice)
	DirAccess.make_dir_recursive_absolute(user_path.get_base_dir())
	cfg.save(user_path)


static func load_user() -> void:
	_loaded = true
	var cfg: ConfigFile = ConfigFile.new()
	_choice = SYSTEM
	if cfg.load(user_path) == OK:
		_choice = _normalize(str(cfg.get_value("locale", "code", SYSTEM)))
	_apply()


static func load_once() -> void:
	if not _loaded:
		load_user()


static func language_name(code: String) -> String:
	if code == SYSTEM:
		return String(TranslationServer.translate(SYSTEM_KEY))
	for t: Translation in TranslationServer.find_translations(code, true):
		var native: String = String(t.get_message(NAME_KEY))
		if not native.is_empty():
			return native
	var english: String = TranslationServer.get_language_name(code)
	return english if not english.is_empty() else code


static func resolve(code: String) -> String:
	var codes: PackedStringArray = available()
	var wanted: String = TranslationServer.standardize_locale(code if code != SYSTEM else OS.get_locale())
	if codes.has(wanted):
		return wanted
	var language: String = OS.get_locale_language() if code == SYSTEM else wanted.get_slice("_", 0)
	if codes.has(language):
		return language
	return FALLBACK


static func register_project_translations() -> void:
	var paths: PackedStringArray = ProjectSettings.get_setting(SETTINGS_KEY, PackedStringArray())
	var sources: PackedStringArray = PackedStringArray()
	for path: String in paths:
		_add(path)
		var source: String = _source_of(path)
		if not source.is_empty() and not sources.has(source):
			sources.append(source)
	for source: String in sources:
		register_csv(source)


static func register_csv(csv_path: String) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(csv_path + ".import") != OK:
		return
	for path: Variant in cfg.get_value("deps", "dest_files", []):
		_add(str(path))


static func _add(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var t: Translation = load(path) as Translation
	if t != null and not TranslationServer.get_translations().has(t):
		TranslationServer.add_translation(t)


static func _source_of(translation_path: String) -> String:
	if translation_path.get_extension() != "translation":
		return ""
	var base: String = translation_path.get_basename()
	var dot: int = base.rfind(".")
	if dot <= base.rfind("/"):
		return ""
	return base.left(dot) + ".csv"


static func _normalize(code: String) -> String:
	var clean: String = code.strip_edges()
	return SYSTEM if clean.is_empty() else TranslationServer.standardize_locale(clean)


static func _apply() -> void:
	TranslationServer.set_locale(resolve(_choice))
