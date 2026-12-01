class_name TSettings
extends RefCounted
## The player's options, kept apart from saves in `user_path`. Static, no autoload. A system
## defines an option with its default and how to apply it (`define`); `set_value` applies it,
## saves it and emits `events().changed`. Options belong to the player and the device, not to a
## save slot. `describe` adds what an options screen needs to show an option (title, kind, section,
## order, range or choices), so the screen is built from the definitions and a module's options
## appear without the runtime knowing them.
@warning_ignore_start("integer_division")

const AUDIO_MASTER: StringName = &"audio/master"
## The overall volume a game starts at (0 to 1), until the player changes it: low, as the owner set
## for Tessera's games.
const DEFAULT_MASTER_VOLUME: float = 0.1
const AUDIO_MUSIC: StringName = &"audio/music"
const AUDIO_SFX: StringName = &"audio/sfx"
const AUDIO_AMBIENCE: StringName = &"audio/ambience"
const AUDIO_UI: StringName = &"audio/ui"
const AUDIO_VOICE: StringName = &"audio/voice"
const AUDIO_MONO: StringName = &"audio/mono"
const DISPLAY_FULLSCREEN: StringName = &"display/fullscreen"
const DISPLAY_SCALE: StringName = &"display/scale"
const DISPLAY_WINDOW_SCALE: StringName = &"display/window_scale"
const TEXT_SPEED: StringName = &"text/speed"
const LANGUAGE: StringName = &"locale/language"
const SECTION: String = "settings"
const SECTION_AUDIO: StringName = &"audio"
const SECTION_DISPLAY: StringName = &"display"
const SECTION_GAME: StringName = &"game"
const TEXT_SLOW: int = 0
const TEXT_MID: int = 1
const TEXT_FAST: int = 2
## Prints each page at once, as soon as it opens.
const TEXT_INSTANT: int = 3
const WINDOW_SCALE_AUTO: int = 0
const MAX_WINDOW_SCALE: int = 6
const UNDEFINED_SECTION_ORDER: int = 1000

enum Kind { TOGGLE, SLIDER, CHOICE }


class Events:
	extends RefCounted
	signal changed(key: StringName, value: Variant)


## One value an option of kind `CHOICE` can take. The text shown is `label` when set (a name that
## is not translated, such as a language's own name), else `label_key` translated and formatted
## with `label_args`.
class Choice:
	extends RefCounted
	var value: Variant = null
	var label_key: String = ""
	var label_args: Dictionary = {}
	var label: String = ""

	func text() -> String:
		if not label.is_empty():
			return label
		return String(TranslationServer.translate(StringName(label_key))).format(label_args)


## What an options screen shows for a defined option.
class Option:
	extends RefCounted
	var key: StringName = &""
	var title_key: String = ""
	var hint_key: String = ""
	var kind: Kind = Kind.TOGGLE
	var section: StringName = &""
	var order: int = 0
	var min_value: float = 0.0
	var max_value: float = 1.0
	var step: float = 0.1
	var choices: Array[Choice] = []
	var choices_from: Callable = Callable()
	var visible_when: Callable = Callable()

	func is_visible() -> bool:
		return not visible_when.is_valid() or bool(visible_when.call())

	func set_range(low: float, high: float, by: float) -> Option:
		min_value = low
		max_value = high
		step = by
		return self

	func add_choice(choice_value: Variant, label_key: String, label_args: Dictionary = {}) -> Option:
		var choice: Choice = Choice.new()
		choice.value = choice_value
		choice.label_key = label_key
		choice.label_args = label_args
		choices.append(choice)
		return self

	func add_named_choice(choice_value: Variant, label: String) -> Option:
		var choice: Choice = Choice.new()
		choice.value = choice_value
		choice.label = label
		choices.append(choice)
		return self

	func hint(key_of_hint: String) -> Option:
		hint_key = key_of_hint
		return self

	func choice_list() -> Array[Choice]:
		if not choices_from.is_valid():
			return choices
		var list: Array[Choice] = []
		list.assign(choices_from.call())
		return list

	func choice_index(current: Variant) -> int:
		var list: Array[Choice] = choice_list()
		for i: int in list.size():
			if typeof(list[i].value) == typeof(current) and list[i].value == current:
				return i
		return -1


## A group of options with its own header on the options screen.
class OptionSection:
	extends RefCounted
	var id: StringName = &""
	var title_key: String = ""
	var order: int = 0


static var user_path: String = "user://tessera_settings.cfg"
## Whether the display options (fullscreen, window size) change the window. The Tessera app turns
## it off: its window is the editor's, and a game's options must not make it fullscreen.
static var controls_window: bool = true

static var _defaults: Dictionary[StringName, Variant] = {}
static var _appliers: Dictionary[StringName, Callable] = {}
static var _values: Dictionary[StringName, Variant] = {}
static var _getters: Dictionary[StringName, Callable] = {}
static var _setters: Dictionary[StringName, Callable] = {}
static var _options: Dictionary[StringName, Option] = {}
static var _sections: Dictionary[StringName, OptionSection] = {}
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


## Makes a defined option read and write its value somewhere else (`getter() -> Variant`,
## `setter(value)`), such as the language `TLocale` keeps. It is not stored in the options file.
static func bind(key: StringName, getter: Callable, setter: Callable) -> void:
	_getters[key] = getter
	_setters[key] = setter


## Tells options screens how to show a defined option. Returns the `Option` to complete:
## `set_range` for a slider, `add_choice` for a choice, `hint`, `visible_when`.
static func describe(key: StringName, title_key: String, kind: Kind, section_id: StringName, order: int = 0) -> Option:
	var item: Option = Option.new()
	item.key = key
	item.title_key = title_key
	item.kind = kind
	item.section = section_id
	item.order = order
	_options[key] = item
	return item


static func undescribe(key: StringName) -> void:
	_options.erase(key)


static func option(key: StringName) -> Option:
	return _options.get(key)


## Adds or replaces a section of the options screen.
static func define_section(id: StringName, title_key: String, order: int = 0) -> OptionSection:
	var item: OptionSection = OptionSection.new()
	item.id = id
	item.title_key = title_key
	item.order = order
	_sections[id] = item
	return item


static func section(id: StringName) -> OptionSection:
	return _sections.get(id)


## The sections that have at least one option to show, by `order` and then by id. An option whose
## section was never defined still gets one, titled with the section id.
static func sections(only_visible: bool = true) -> Array[OptionSection]:
	var list: Array[OptionSection] = []
	var seen: Dictionary[StringName, bool] = {}
	for item: Option in _options.values():
		if seen.has(item.section) or not is_defined(item.key) or (only_visible and not item.is_visible()):
			continue
		seen[item.section] = true
		if not _sections.has(item.section):
			define_section(item.section, String(item.section), UNDEFINED_SECTION_ORDER)
		list.append(_sections[item.section])
	list.sort_custom(func(a: OptionSection, b: OptionSection) -> bool:
		return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return list


## The described options of a section (of every section when `section_id` is empty), by `order`
## and then by key.
static func options(section_id: StringName = &"", only_visible: bool = true) -> Array[Option]:
	var list: Array[Option] = []
	for item: Option in _options.values():
		if not is_defined(item.key) or (only_visible and not item.is_visible()):
			continue
		if section_id == &"" or item.section == section_id:
			list.append(item)
	list.sort_custom(func(a: Option, b: Option) -> bool:
		return a.order < b.order if a.order != b.order else String(a.key) < String(b.key))
	return list


static func is_defined(key: StringName) -> bool:
	return _defaults.has(key)


static func keys() -> Array[StringName]:
	return _defaults.keys()


static func default_value(key: StringName) -> Variant:
	return _defaults.get(key)


static func value(key: StringName, fallback: Variant = null) -> Variant:
	_load_once()
	if _getters.has(key):
		return _getters[key].call()
	if _values.has(key) and (not _defaults.has(key) or typeof(_values[key]) == typeof(_defaults[key])):
		return _values[key]
	return _defaults.get(key, fallback)


static func set_value(key: StringName, new_value: Variant, save: bool = true) -> void:
	_load_once()
	if _setters.has(key):
		_setters[key].call(new_value)
		_events.changed.emit(key, value(key))
		return
	_values[key] = new_value
	_apply(key)
	if save:
		save_user()
	_events.changed.emit(key, value(key))


static func reset(key: StringName, save: bool = true) -> void:
	if _setters.has(key):
		_setters[key].call(_defaults.get(key))
		_events.changed.emit(key, value(key))
		return
	_values.erase(key)
	_apply(key)
	if save:
		save_user()
	_events.changed.emit(key, value(key))


static func reset_all() -> void:
	_values.clear()
	for key: StringName in _defaults:
		if _setters.has(key):
			continue
		_apply(key)
		_events.changed.emit(key, value(key))
	save_user()


## Resets the options an options screen shows (the described, visible ones) and saves once. Bound
## options, such as the language, keep their value.
static func reset_described() -> void:
	for item: Option in options():
		if not _setters.has(item.key):
			reset(item.key, false)
	save_user()


## Defines the options every game has: bus volumes, stereo or mono, fullscreen, window size,
## screen scale, text speed and language, and describes them for the options screen.
static func ensure_builtin() -> void:
	if _builtin:
		return
	_builtin = true
	TAudio.ensure_buses()
	define(AUDIO_MASTER, DEFAULT_MASTER_VOLUME, func(level: Variant) -> void: TAudio.set_volume(TAudio.MASTER, float(level)))
	define(AUDIO_MUSIC, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.MUSIC, float(level)))
	define(AUDIO_SFX, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.SFX, float(level)))
	define(AUDIO_AMBIENCE, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.AMBIENCE, float(level)))
	define(AUDIO_UI, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.UI, float(level)))
	define(AUDIO_VOICE, 1.0, func(level: Variant) -> void: TAudio.set_volume(TAudio.VOICE, float(level)))
	define(AUDIO_MONO, false, func(on: Variant) -> void: TAudio.set_mono(bool(on)))
	define(DISPLAY_FULLSCREEN, false, _apply_fullscreen)
	define(DISPLAY_WINDOW_SCALE, WINDOW_SCALE_AUTO, _apply_window_scale)
	define(DISPLAY_SCALE, int(TesseraScreenHost.ScaleMode.INTEGER), _apply_scale)
	define(TEXT_SPEED, TEXT_MID)
	define(LANGUAGE, TLocale.SYSTEM)
	bind(LANGUAGE, TLocale.current, TLocale.set_locale)
	_describe_builtin()
	TWindowKeys.install()


## Whether the game runs in a window the player can resize or make fullscreen (desktop).
static func has_window() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web")


## The largest whole-number scale of the base resolution that fits the screen the window is on.
static func max_window_scale() -> int:
	if DisplayServer.get_name() == "headless":
		return 4
	var base: Vector2i = TesseraScreenHost.project_size()
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	return clampi(mini(usable.x / base.x, usable.y / base.y), 1, MAX_WINDOW_SCALE)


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
	_getters.clear()
	_setters.clear()
	_options.clear()
	_sections.clear()
	_loaded = false
	_builtin = false


static func _describe_builtin() -> void:
	define_section(SECTION_AUDIO, "OPTIONS_SECTION_AUDIO", 10)
	define_section(SECTION_DISPLAY, "OPTIONS_SECTION_DISPLAY", 20)
	define_section(SECTION_GAME, "OPTIONS_SECTION_GAME", 30)
	describe(AUDIO_MASTER, "OPTIONS_AUDIO_MASTER", Kind.SLIDER, SECTION_AUDIO, 10).hint("OPTIONS_HINT_AUDIO_MASTER")
	describe(AUDIO_MUSIC, "OPTIONS_AUDIO_MUSIC", Kind.SLIDER, SECTION_AUDIO, 20).hint("OPTIONS_HINT_AUDIO_MUSIC")
	describe(AUDIO_SFX, "OPTIONS_AUDIO_SFX", Kind.SLIDER, SECTION_AUDIO, 30).hint("OPTIONS_HINT_AUDIO_SFX")
	describe(AUDIO_AMBIENCE, "OPTIONS_AUDIO_AMBIENCE", Kind.SLIDER, SECTION_AUDIO, 40).hint("OPTIONS_HINT_AUDIO_AMBIENCE")
	describe(AUDIO_UI, "OPTIONS_AUDIO_UI", Kind.SLIDER, SECTION_AUDIO, 50).hint("OPTIONS_HINT_AUDIO_UI")
	describe(AUDIO_VOICE, "OPTIONS_AUDIO_VOICE", Kind.SLIDER, SECTION_AUDIO, 60).hint("OPTIONS_HINT_AUDIO_VOICE")
	var output: Option = describe(AUDIO_MONO, "OPTIONS_AUDIO_OUTPUT", Kind.CHOICE, SECTION_AUDIO, 70).hint("OPTIONS_HINT_AUDIO_OUTPUT")
	output.add_choice(false, "OPTIONS_AUDIO_STEREO").add_choice(true, "OPTIONS_AUDIO_MONO")
	var fullscreen: Option = describe(DISPLAY_FULLSCREEN, "OPTIONS_DISPLAY_FULLSCREEN", Kind.TOGGLE, SECTION_DISPLAY, 10).hint("OPTIONS_HINT_DISPLAY_FULLSCREEN")
	fullscreen.visible_when = has_window
	var window_scale: Option = describe(DISPLAY_WINDOW_SCALE, "OPTIONS_DISPLAY_WINDOW_SCALE", Kind.CHOICE, SECTION_DISPLAY, 20).hint("OPTIONS_HINT_DISPLAY_WINDOW_SCALE")
	window_scale.choices_from = _window_scale_choices
	window_scale.visible_when = has_window
	var scale: Option = describe(DISPLAY_SCALE, "OPTIONS_DISPLAY_SCALE", Kind.CHOICE, SECTION_DISPLAY, 30).hint("OPTIONS_HINT_DISPLAY_SCALE")
	scale.add_choice(int(TesseraScreenHost.ScaleMode.INTEGER), "OPTIONS_SCALE_INTEGER").add_choice(int(TesseraScreenHost.ScaleMode.FIT), "OPTIONS_SCALE_FIT")
	var speed: Option = describe(TEXT_SPEED, "OPTIONS_TEXT_SPEED", Kind.CHOICE, SECTION_GAME, 10).hint("OPTIONS_HINT_TEXT_SPEED")
	speed.add_choice(TEXT_SLOW, "OPTIONS_TEXT_SLOW").add_choice(TEXT_MID, "OPTIONS_TEXT_MID").add_choice(TEXT_FAST, "OPTIONS_TEXT_FAST").add_choice(TEXT_INSTANT, "OPTIONS_TEXT_INSTANT")
	var language: Option = describe(LANGUAGE, "OPTIONS_LANGUAGE", Kind.CHOICE, SECTION_GAME, 20).hint("OPTIONS_HINT_LANGUAGE")
	language.choices_from = _language_choices


static func _window_scale_choices() -> Array[Choice]:
	var list: Option = Option.new()
	list.add_choice(WINDOW_SCALE_AUTO, "OPTIONS_WINDOW_SCALE_AUTO")
	var current: int = int(value(DISPLAY_WINDOW_SCALE, WINDOW_SCALE_AUTO))
	for factor: int in range(1, maxi(max_window_scale(), current) + 1):
		list.add_choice(factor, "OPTIONS_WINDOW_SCALE_VALUE", {"scale": factor})
	return list.choices


static func _language_choices() -> Array[Choice]:
	var list: Option = Option.new()
	list.add_choice(TLocale.SYSTEM, String(TLocale.SYSTEM_KEY))
	for code: String in TLocale.available():
		list.add_named_choice(code, TLocale.language_name(code))
	return list.choices


static func _load_once() -> void:
	if not _loaded:
		load_user()


static func _apply(key: StringName) -> void:
	var apply: Callable = _appliers.get(key, Callable())
	if apply.is_valid():
		apply.call(value(key))


static func _apply_fullscreen(on: Variant) -> void:
	if not controls_window or DisplayServer.get_name() == "headless" or OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var wanted: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if bool(on) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() == wanted:
		return
	if bool(on) or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(wanted)


static func _apply_window_scale(factor: Variant) -> void:
	var times: int = int(factor)
	if not controls_window or times <= WINDOW_SCALE_AUTO or DisplayServer.get_name() == "headless" or not has_window():
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var wanted: Vector2i = TesseraScreenHost.project_size() * times
	if tree.root.size == wanted:
		return
	tree.root.size = wanted
	tree.root.move_to_center()


static func _apply_scale(mode: Variant) -> void:
	var host: TesseraScreenHost = TGameScreens.host()
	if host != null:
		host.scale_mode = int(mode) as TesseraScreenHost.ScaleMode
