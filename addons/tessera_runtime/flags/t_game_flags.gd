class_name TGameFlags
extends RefCounted
## Game flags: what the save's flags, variables and texts mean. A definition names one value of
## `TSave.state()` (a flag `FLAG_X`, a variable `VAR_X` or a text `TEXT_X`) and gives it a kind,
## a default, a label and a section, so scripts keep using the same names (`setflag FLAG_X`) and the
## debug menu can show and change it. A value the save never set reads as its default, which the
## project setting `tessera/flags/<name>` overrides. Values belong to the save game, not to the
## device (that is `TSettings`). `events().changed` tells when any flag, variable or text changes.

const SETTING_PREFIX: String = "tessera/flags/"
const OWNER_RUNTIME: StringName = &"runtime"
const SECTION_PLAYER: String = "FLAGS_SECTION_PLAYER"
const RUNNING: StringName = &"FLAG_SYS_B_DASH"
const UNDEFINED_SECTION_ORDER: int = 1000
const DEFAULT_TEXT_LENGTH: int = 12
const RAW_MAX: int = 0xFFFF

enum Kind { SWITCH, NUMBER, CHOICE, TEXT }


class Events:
	extends RefCounted
	signal changed(name: StringName, value: Variant)
	signal reloaded()


## One value a `CHOICE` can take: `value` is what is stored, `label_key` the text shown.
class Choice:
	extends RefCounted
	var value: int = 0
	var label_key: String = ""

	func text() -> String:
		return String(TranslationServer.translate(StringName(label_key))) if not label_key.is_empty() else str(value)


## What a flag is: its kind, default, range or choices, label and section.
class Definition:
	extends RefCounted
	var name: StringName = &""
	var kind: int = Kind.SWITCH
	var base_default: Variant = false
	var label_key: String = ""
	var description_key: String = ""
	var section: String = ""
	var owner: StringName = OWNER_RUNTIME
	var order: int = 0
	var min_value: int = 0
	var max_value: int = RAW_MAX
	var step: int = 1
	var presets: PackedInt32Array = PackedInt32Array()
	var choices: Array[Choice] = []
	var max_length: int = DEFAULT_TEXT_LENGTH
	var registered: bool = true

	## The default: the project setting `tessera/flags/<name>` when it exists, else the definition's.
	func default_value() -> Variant:
		var setting: String = SETTING_PREFIX + String(name)
		var raw: Variant = ProjectSettings.get_setting(setting, base_default) if ProjectSettings.has_setting(setting) else base_default
		return coerce(raw)

	## `raw` as a value of this kind (numbers kept in range, choices among the values).
	func coerce(raw: Variant) -> Variant:
		match kind:
			Kind.SWITCH:
				return bool(raw) if raw is bool or raw is int or raw is float else false
			Kind.NUMBER:
				var number: int = int(raw) if raw is int or raw is float or raw is bool else int(base_default)
				return clampi(number, min_value, max_value)
			Kind.CHOICE:
				var chosen: int = int(raw) if raw is int or raw is float else int(base_default)
				if choices.is_empty() or has_choice(chosen):
					return chosen
				return int(base_default) if has_choice(int(base_default)) else choices[0].value
			Kind.TEXT:
				return str(raw) if raw != null else ""
		return raw

	func has_choice(value: int) -> bool:
		for choice: Choice in choices:
			if choice.value == value:
				return true
		return false

	func choice_text(value: int) -> String:
		for choice: Choice in choices:
			if choice.value == value:
				return choice.text()
		return str(value)

	func label() -> String:
		return String(TranslationServer.translate(StringName(label_key))) if not label_key.is_empty() else String(name)

	func description() -> String:
		return String(TranslationServer.translate(StringName(description_key))) if not description_key.is_empty() else ""


static var _definitions: Dictionary[StringName, Definition] = {}
static var _sections: Dictionary[String, int] = {}
static var _events: Events = null
static var _builtin_done: bool = false


static func events() -> Events:
	if _events == null:
		_events = Events.new()
	return _events


## The runtime's own flags: running needs the Running Shoes (`FLAG_SYS_B_DASH`, on by default).
static func ensure_builtin() -> void:
	if _builtin_done:
		return
	_builtin_done = true
	define_section(SECTION_PLAYER, 10)
	var running: Definition = define_switch(RUNNING, true, "FLAGS_RUNNING", SECTION_PLAYER, OWNER_RUNTIME)
	running.description_key = "FLAGS_RUNNING_INFO"


## Places a section (a translation key) among the others; lower `order` first.
static func define_section(section: String, order: int) -> void:
	_sections[section] = order


static func define_switch(name: StringName, default: bool, label_key: String, section: String, owner: StringName) -> Definition:
	return _define(name, Kind.SWITCH, default, label_key, section, owner)


static func define_number(name: StringName, default: int, min_value: int, max_value: int, label_key: String, section: String, owner: StringName) -> Definition:
	var item: Definition = _define(name, Kind.NUMBER, default, label_key, section, owner)
	item.min_value = mini(min_value, max_value)
	item.max_value = maxi(min_value, max_value)
	item.base_default = clampi(default, item.min_value, item.max_value)
	return item


## `choices` maps each stored value to the translation key of its label, in the order shown.
static func define_choice(name: StringName, default: int, choices: Dictionary[int, String], label_key: String, section: String, owner: StringName) -> Definition:
	var item: Definition = _define(name, Kind.CHOICE, default, label_key, section, owner)
	for flag_value: int in choices:
		var choice: Choice = Choice.new()
		choice.value = flag_value
		choice.label_key = choices[flag_value]
		item.choices.append(choice)
	if not item.choices.is_empty():
		item.min_value = item.choices[0].value
		item.max_value = item.choices[0].value
	for choice: Choice in item.choices:
		item.min_value = mini(item.min_value, choice.value)
		item.max_value = maxi(item.max_value, choice.value)
	return item


static func define_text(name: StringName, default: String, label_key: String, section: String, owner: StringName, max_length: int = DEFAULT_TEXT_LENGTH) -> Definition:
	var item: Definition = _define(name, Kind.TEXT, default, label_key, section, owner)
	item.max_length = max_length
	return item


static func _define(name: StringName, kind: int, default: Variant, label_key: String, section: String, owner: StringName) -> Definition:
	var item: Definition = Definition.new()
	item.name = name
	item.kind = kind
	item.base_default = default
	item.label_key = label_key
	item.section = section
	item.owner = owner
	var existing: Definition = _definitions.get(name)
	item.order = existing.order if existing != null else _definitions.size()
	_definitions[name] = item
	return item


static func undefine(name: StringName) -> void:
	_definitions.erase(name)


## Forgets every definition and section; the runtime's come back on the next lookup.
static func clear() -> void:
	_definitions.clear()
	_sections.clear()
	_builtin_done = false


static func is_defined(name: StringName) -> bool:
	ensure_builtin()
	return _definitions.has(name)


static func definition(name: StringName) -> Definition:
	ensure_builtin()
	return _definitions.get(name)


## The definition of `name`, or one made for a value nobody defined (a flag, a 16-bit variable or
## a text the scripts set), with the kind given.
static func describe(name: StringName, kind: int) -> Definition:
	var found: Definition = definition(name)
	if found != null:
		return found
	var raw: Definition = Definition.new()
	raw.name = name
	raw.kind = kind
	raw.registered = false
	match kind:
		Kind.SWITCH:
			raw.base_default = false
		Kind.TEXT:
			raw.base_default = ""
		_:
			raw.base_default = 0
	raw.min_value = 0
	raw.max_value = RAW_MAX
	return raw


## Every definition, by section order and then by the order they were defined.
static func definitions() -> Array[Definition]:
	ensure_builtin()
	var list: Array[Definition] = []
	list.assign(_definitions.values())
	list.sort_custom(_before)
	return list


static func _before(a: Definition, b: Definition) -> bool:
	var sa: int = section_order(a.section)
	var sb: int = section_order(b.section)
	if sa != sb:
		return sa < sb
	if a.section != b.section:
		return a.section < b.section
	return a.order < b.order


static func section_order(section: String) -> int:
	return _sections.get(section, UNDEFINED_SECTION_ORDER)


## The sections that have definitions, in order.
static func sections() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for item: Definition in definitions():
		if not found.has(item.section):
			found.append(item.section)
	return found


static func in_section(section: String) -> Array[Definition]:
	var list: Array[Definition] = []
	for item: Definition in definitions():
		if item.section == section:
			list.append(item)
	return list


## The default of a defined switch; false for anything else.
static func default_flag(name: StringName) -> bool:
	var item: Definition = definition(name)
	return item != null and item.kind == Kind.SWITCH and bool(item.default_value())


## The default of a defined number or choice, else `fallback`.
static func default_number(name: StringName, fallback: int) -> int:
	var item: Definition = definition(name)
	if item == null or (item.kind != Kind.NUMBER and item.kind != Kind.CHOICE):
		return fallback
	return int(item.default_value())


## The default of a defined text, else `fallback`.
static func default_text(name: StringName, fallback: String) -> String:
	var item: Definition = definition(name)
	if item == null or item.kind != Kind.TEXT:
		return fallback
	return str(item.default_value())


static func flag(name: StringName) -> bool:
	return TSave.state().flag(name)


static func number(name: StringName) -> int:
	var item: Definition = definition(name)
	var stored: int = TSave.state().get_var(name)
	return int(item.coerce(stored)) if item != null and item.kind == Kind.NUMBER else stored


static func text(name: StringName) -> String:
	return TSave.state().get_text(name)


## The current value of `name` as its kind: bool, int or String.
static func value(name: StringName, kind: int = -1) -> Variant:
	var item: Definition = definition(name)
	var as_kind: int = item.kind if item != null else kind
	match as_kind:
		Kind.NUMBER:
			return number(name)
		Kind.CHOICE:
			return TSave.state().get_var(name)
		Kind.TEXT:
			return text(name)
	return flag(name)


## Changes `name` in the save (kept in range for numbers).
static func set_value(name: StringName, new_value: Variant, kind: int = -1) -> void:
	var item: Definition = describe(name, kind if kind >= 0 else Kind.SWITCH)
	var state: TGameState = TSave.state()
	var coerced: Variant = item.coerce(new_value)
	match item.kind:
		Kind.NUMBER, Kind.CHOICE:
			state.set_var(name, int(coerced))
		Kind.TEXT:
			state.set_text(name, str(coerced))
		_:
			state.set_flag(name, bool(coerced))


## Forgets the save's value, so `name` reads as its default again.
static func reset(name: StringName, kind: int = -1) -> void:
	var item: Definition = describe(name, kind if kind >= 0 else Kind.SWITCH)
	var state: TGameState = TSave.state()
	match item.kind:
		Kind.NUMBER, Kind.CHOICE:
			state.forget_var(name)
		Kind.TEXT:
			state.forget_text(name)
		_:
			state.forget_flag(name)


## Whether the save holds a value of its own for `name`.
static func is_stored(name: StringName, kind: int = -1) -> bool:
	var item: Definition = describe(name, kind if kind >= 0 else Kind.SWITCH)
	var state: TGameState = TSave.state()
	match item.kind:
		Kind.NUMBER, Kind.CHOICE:
			return state.has_var(name)
		Kind.TEXT:
			return state.has_text(name)
	return state.has_flag(name)


## Whether `name` differs from its default.
static func is_changed(name: StringName, kind: int = -1) -> bool:
	var item: Definition = describe(name, kind if kind >= 0 else Kind.SWITCH)
	return value(name, item.kind) != item.default_value()


## How the value of `name` reads in a menu: on/off, the number, the choice's label or the text.
static func value_text(name: StringName, kind: int = -1) -> String:
	var item: Definition = describe(name, kind if kind >= 0 else Kind.SWITCH)
	return format_value(item, value(name, item.kind))


static func format_value(item: Definition, shown: Variant) -> String:
	match item.kind:
		Kind.SWITCH:
			return String(TranslationServer.translate(&"DEBUG_ON" if bool(shown) else &"DEBUG_OFF"))
		Kind.CHOICE:
			return item.choice_text(int(shown))
		Kind.TEXT:
			var said: String = str(shown)
			return "\"%s\"" % said if not said.is_empty() else String(TranslationServer.translate(&"FLAGS_EMPTY_TEXT"))
	return str(shown)


## Flags the save has on that nobody defined (what scripts set), sorted.
static func undefined_flags() -> PackedStringArray:
	return _undefined(TSave.state().flag_names())


## Variables the save holds that nobody defined, sorted.
static func undefined_vars() -> PackedStringArray:
	return _undefined(TSave.state().var_names())


## Texts the save holds that nobody defined, sorted.
static func undefined_texts() -> PackedStringArray:
	return _undefined(TSave.state().text_names())


static func _undefined(names: Array[StringName]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for name: StringName in names:
		if not is_defined(name):
			out.append(String(name))
	out.sort()
	return out


## Called by `TGameState` when a value changes.
static func notify_changed(name: StringName, new_value: Variant) -> void:
	events().changed.emit(name, new_value)


## Called by `TGameState` when the whole state is replaced (new game, loaded save).
static func notify_reloaded() -> void:
	events().reloaded.emit()
