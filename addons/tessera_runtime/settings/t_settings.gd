class_name TSettings
extends RefCounted
## The player's options, kept apart from saves in `user_path`. Static, no autoload. A system
## defines an option with its default and how to apply it (`define`); `set_value` applies it,
## saves it and emits `events().changed`. Options belong to the player and the device, not to a
## save slot.

const AUDIO_MASTER: StringName = &"audio/master"
const AUDIO_MUSIC: StringName = &"audio/music"
const AUDIO_SFX: StringName = &"audio/sfx"
const AUDIO_AMBIENCE: StringName = &"audio/ambience"
const AUDIO_UI: StringName = &"audio/ui"
const AUDIO_VOICE: StringName = &"audio/voice"
const DISPLAY_FULLSCREEN: StringName = &"display/fullscreen"
const DISPLAY_SCALE: StringName = &"display/scale"
const TEXT_SPEED: StringName = &"text/speed"
const SECTION: String = "settings"


class Events:
	extends RefCounted
	signal changed(key: StringName, value: Variant)


static var user_path: String = "user://tessera_settings.cfg"

static var _defaults: Dictionary[StringName, Variant] = {}
static var _appliers: Dictionary[StringName, Callable] = {}
static var _values: Dictionary[StringName, Variant] = {}
static var _loaded: bool = false
static var _builtin: bool = false
static var _events: Events = Events.new()


static func events() -> Events:
	return _events


## Registers an option. Its saved value (or `default`) is applied at once with `apply(value)`.
static func define(key: StringName, default: Variant, apply: Callable = Callable()) -> void:
	_load_once()
	_defaults[key] = default
	if apply.is_valid():
		_appliers[key] = apply
	else:
		_appliers.erase(key)
	_apply(key)


static func is_defined(key: StringName) -> bool:
	return _defaults.has(key)


static func keys() -> Array[StringName]:
	return _defaults.keys()


static func default_value(key: StringName) -> Variant:
	return _defaults.get(key)


static func value(key: StringName, fallback: Variant = null) -> Variant:
	_load_once()
	if _values.has(key) and (not _defaults.has(key) or typeof(_values[key]) == typeof(_defaults[key])):
		return _values[key]
	return _defaults.get(key, fallback)


static func set_value(key: StringName, new_value: Variant, save: bool = true) -> void:
	_load_once()
	_values[key] = new_value
	_apply(key)
	if save:
		save_user()
	_events.changed.emit(key, value(key))


static func reset(key: StringName) -> void:
	_values.erase(key)
	_apply(key)
	save_user()
	_events.changed.emit(key, value(key))


static func reset_all() -> void:
	_values.clear()
	for key: StringName in _defaults:
		_apply(key)
		_events.changed.emit(key, value(key))
	save_user()


## Defines the options every game has: bus volumes, fullscreen, screen scale and text speed.
static func ensure_builtin() -> void:
	if _builtin:
		return
	_builtin = true
	TAudio.ensure_buses()
	define(AUDIO_MASTER, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.MASTER, float(level)))
	define(AUDIO_MUSIC, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.MUSIC, float(level)))
	define(AUDIO_SFX, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.SFX, float(level)))
	define(AUDIO_AMBIENCE, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.AMBIENCE, float(level)))
	define(AUDIO_UI, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.UI, float(level)))
	define(AUDIO_VOICE, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.VOICE, float(level)))
	define(DISPLAY_FULLSCREEN, false, _apply_fullscreen)
	define(DISPLAY_SCALE, int(TesseraScreenHost.ScaleMode.INTEGER), _apply_scale)
	define(TEXT_SPEED, 1)


static func load_user() -> void:
	_loaded = true
	_values.clear()
	var file: ConfigFile = ConfigFile.new()
	if file.load(user_path) != OK or not file.has_section(SECTION):
		return
	for key: String in file.get_section_keys(SECTION):
		_values[StringName(key)] = file.get_value(SECTION, key)


static func save_user() -> Error:
	var file: ConfigFile = ConfigFile.new()
	for key: StringName in _values:
		file.set_value(SECTION, String(key), _values[key])
	DirAccess.make_dir_recursive_absolute(user_path.get_base_dir())
	return file.save(user_path)


## Forgets everything (tests).
static func clear() -> void:
	_defaults.clear()
	_appliers.clear()
	_values.clear()
	_loaded = false
	_builtin = false


static func _load_once() -> void:
	if not _loaded:
		load_user()


static func _apply(key: StringName) -> void:
	var apply: Callable = _appliers.get(key, Callable())
	if apply.is_valid():
		apply.call(value(key))


static func _apply_fullscreen(on: Variant) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var wanted: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if bool(on) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() == wanted:
		return
	if bool(on) or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(wanted)


static func _apply_scale(mode: Variant) -> void:
	var host: TesseraScreenHost = TGameScreens.host()
	if host != null:
		host.scale_mode = int(mode) as TesseraScreenHost.ScaleMode
