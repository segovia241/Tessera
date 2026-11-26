class_name TDebugFlags
extends RefCounted
## The debug menu's "Flags" entry: every `TGameFlags` section, each listing its flags with their
## current value. A switch flips when chosen; a number opens steps, minimum, maximum, presets and
## its default; a choice lists its values; a text opens the text entry. "Set by scripts" lists the
## save's flags, variables and texts nobody defined, so they can be seen and changed too, and
## every section has "Reset to default".

const ENTRY: StringName = &"flags"
const ORDER: int = 35
const SECTION_DEFINED: String = "DEBUG_FLAGS_DEFINED"
const SECTION_SCRIPTS: String = "DEBUG_FLAGS_SCRIPTS"
const SECTION_RAW_FLAGS: String = "DEBUG_FLAGS_RAW_FLAGS"
const SECTION_RAW_VARS: String = "DEBUG_FLAGS_RAW_VARS"
const SECTION_RAW_TEXTS: String = "DEBUG_FLAGS_RAW_TEXTS"
const STEPS: PackedInt32Array = [-10, -1, 1, 10]
const AUTO_PRESETS: PackedInt32Array = [1, 5, 10, 50, 100, 1000]
const MAX_AUTO_PRESETS: int = 4
const CHANGED_MARK: String = " *"
const NAME_INPUT: StringName = &"name_input"


static func register() -> void:
	var entry: TDebugMenu.Entry = TDebugMenu.register_menu(ENTRY, "DEBUG_FLAGS", TDebugBuiltin.SECTION_GAME, root_entries, ORDER)
	entry.status = root_status


static func text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(StringName(key))).format(values)


static func root_status() -> String:
	return str(TGameFlags.definitions().size())


static func root_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for section: String in TGameFlags.sections():
		var entry: TDebugMenu.Entry = menu_keyed(section, section_entries.bind(section))
		entry.status = section_status.bind(section)
		entry.section = SECTION_DEFINED
		list.append(entry)
	var scripts: TDebugMenu.Entry = menu_keyed("DEBUG_FLAGS_SCRIPT_VALUES", script_entries)
	scripts.status = script_status
	scripts.section = SECTION_SCRIPTS
	list.append(scripts)
	return list


## "2/8" for a section of switches (how many are on), else how many flags it has.
static func section_status(section: String) -> String:
	var items: Array[TGameFlags.Definition] = TGameFlags.in_section(section)
	var on: int = 0
	for item: TGameFlags.Definition in items:
		if item.kind != TGameFlags.Kind.SWITCH:
			return str(items.size())
		if TGameFlags.flag(item.name):
			on += 1
	return "%d/%d" % [on, items.size()]


static func section_entries(section: String) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for item: TGameFlags.Definition in TGameFlags.in_section(section):
		list.append(entry_for(item))
	list.append(menu_keyed("DEBUG_FLAGS_RESET", reset_entries.bind(section)))
	return list


## The row of one flag: what choosing it does depends on its kind.
static func entry_for(item: TGameFlags.Definition) -> TDebugMenu.Entry:
	var entry: TDebugMenu.Entry = null
	match item.kind:
		TGameFlags.Kind.NUMBER:
			entry = titled(item, Callable())
			entry.entries_from = number_entries.bind(item.name, item.kind)
		TGameFlags.Kind.CHOICE:
			entry = titled(item, Callable())
			entry.entries_from = choice_entries.bind(item.name, item.kind)
		TGameFlags.Kind.TEXT:
			entry = titled(item, edit_text.bind(item.name, item.kind))
		_:
			entry = titled(item, toggle.bind(item.name, item.kind))
	entry.status = value_status.bind(item.name, item.kind)
	return entry


static func titled(item: TGameFlags.Definition, action: Callable) -> TDebugMenu.Entry:
	if item.label_key.is_empty():
		return TDebugMenu.make_named(String(item.name), action)
	return TDebugMenu.make(item.label_key, action)


## The value as shown at the right of a row, with a mark when it is not the default.
static func value_status(name: StringName, kind: int) -> String:
	var shown: String = TGameFlags.value_text(name, kind)
	return shown + CHANGED_MARK if TGameFlags.is_changed(name, kind) else shown


static func said(name: StringName, kind: int) -> String:
	return text("DEBUG_FLAGS_NOW", {"name": String(name), "value": TGameFlags.value_text(name, kind)})


static func toggle(name: StringName, kind: int) -> String:
	TGameFlags.set_value(name, not bool(TGameFlags.value(name, kind)), kind)
	return said(name, kind)


static func set_to(name: StringName, kind: int, new_value: Variant) -> String:
	TGameFlags.set_value(name, new_value, kind)
	return said(name, kind)


static func change_number(name: StringName, kind: int, step: int) -> String:
	return set_to(name, kind, int(TGameFlags.value(name, kind)) + step)


static func reset_value(name: StringName, kind: int) -> String:
	TGameFlags.reset(name, kind)
	return said(name, kind)


## The first row of an editor: the flag's name; choosing it shows its description.
static func info_entry(item: TGameFlags.Definition) -> TDebugMenu.Entry:
	var entry: TDebugMenu.Entry = TDebugMenu.make_named(String(item.name), describe.bind(item.name, item.kind))
	entry.status = default_status.bind(item.name, item.kind)
	return entry


static func describe(name: StringName, kind: int) -> String:
	var item: TGameFlags.Definition = TGameFlags.describe(name, kind)
	var info: String = item.description()
	return info if not info.is_empty() else text("DEBUG_FLAGS_NO_INFO", {"name": String(name)})


static func default_status(name: StringName, kind: int) -> String:
	var item: TGameFlags.Definition = TGameFlags.describe(name, kind)
	return text("DEBUG_FLAGS_DEFAULT_IS", {"value": TGameFlags.format_value(item, item.default_value())})


static func number_entries(name: StringName, kind: int) -> Array[TDebugMenu.Entry]:
	var item: TGameFlags.Definition = TGameFlags.describe(name, kind)
	var list: Array[TDebugMenu.Entry] = [info_entry(item)]
	for step: int in STEPS:
		var entry: TDebugMenu.Entry = TDebugMenu.make("DEBUG_FLAGS_STEP", change_number.bind(name, kind, step * item.step), {"step": "%+d" % (step * item.step)})
		entry.status = value_status.bind(name, kind)
		list.append(entry)
	list.append(TDebugMenu.make("DEBUG_FLAGS_MIN", set_to.bind(name, kind, item.min_value), {"value": item.min_value}))
	list.append(TDebugMenu.make("DEBUG_FLAGS_MAX", set_to.bind(name, kind, item.max_value), {"value": item.max_value}))
	for preset: int in presets_of(item):
		list.append(TDebugMenu.make("DEBUG_FLAGS_SET_TO", set_to.bind(name, kind, preset), {"value": preset}))
	list.append(reset_entry(item))
	return list


## The definition's presets, or a few round values inside its range.
static func presets_of(item: TGameFlags.Definition) -> PackedInt32Array:
	if not item.presets.is_empty():
		return item.presets
	var out: PackedInt32Array = PackedInt32Array()
	for preset: int in AUTO_PRESETS:
		if preset > item.min_value and preset < item.max_value and out.size() < MAX_AUTO_PRESETS:
			out.append(preset)
	return out


static func choice_entries(name: StringName, kind: int) -> Array[TDebugMenu.Entry]:
	var item: TGameFlags.Definition = TGameFlags.describe(name, kind)
	var list: Array[TDebugMenu.Entry] = [info_entry(item)]
	for choice: TGameFlags.Choice in item.choices:
		var entry: TDebugMenu.Entry = TDebugMenu.make_named(choice.text(), set_to.bind(name, kind, choice.value))
		entry.status = chosen_status.bind(name, kind, choice.value)
		list.append(entry)
	list.append(reset_entry(item))
	return list


static func chosen_status(name: StringName, kind: int, choice: int) -> String:
	return text("DEBUG_FLAGS_CURRENT") if int(TGameFlags.value(name, kind)) == choice else ""


static func reset_entry(item: TGameFlags.Definition) -> TDebugMenu.Entry:
	return TDebugMenu.make("DEBUG_FLAGS_RESET_TO", reset_value.bind(item.name, item.kind), {"value": TGameFlags.format_value(item, item.default_value())})


## Opens the text entry over the menu; the text accepted becomes the value.
static func edit_text(name: StringName, kind: int) -> String:
	var item: TGameFlags.Definition = TGameFlags.describe(name, kind)
	var tree: SceneTree = TDebugMenu.tree()
	if tree == null or not TGameScreens.has(NAME_INPUT):
		return text("DEBUG_NO_SCREEN", {"screen": String(NAME_INPUT)})
	var screen: TGameScreen = TGameScreens.open(tree, NAME_INPUT, {
		"prompt": "DEBUG_FLAGS_TEXT_PROMPT",
		"prompt_args": {"name": item.label()},
		"text": str(TGameFlags.value(name, kind)),
		"max_length": item.max_length,
		"allow_empty": true,
		"allow_cancel": true,
	})
	if screen != null:
		screen.closed.connect(apply_text.bind(name, kind))
	return ""


static func apply_text(result: Variant, name: StringName, kind: int) -> void:
	if result is String:
		TGameFlags.set_value(name, result, kind)


static func reset_entries(section: String) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for item: TGameFlags.Definition in TGameFlags.in_section(section):
		if not TGameFlags.is_stored(item.name, item.kind) and not TGameFlags.is_changed(item.name, item.kind):
			continue
		var entry: TDebugMenu.Entry = TDebugMenu.make("DEBUG_FLAGS_RESET_ONE", reset_value.bind(item.name, item.kind), {"name": item.label()})
		entry.status = value_status.bind(item.name, item.kind)
		list.append(entry)
	if list.is_empty():
		list.append(TDebugMenu.make("DEBUG_FLAGS_ALL_DEFAULT", Callable()))
		return list
	list.append(TDebugMenu.make("DEBUG_FLAGS_RESET_SECTION", reset_section.bind(section)))
	return list


static func reset_section(section: String) -> String:
	for item: TGameFlags.Definition in TGameFlags.in_section(section):
		TGameFlags.reset(item.name, item.kind)
	return text("DEBUG_FLAGS_SECTION_RESET")


static func script_status() -> String:
	return str(TGameFlags.undefined_flags().size() + TGameFlags.undefined_vars().size() + TGameFlags.undefined_texts().size())


## What the save holds that no definition names: flags that are on, variables and texts.
static func script_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	_add_raw(list, TGameFlags.undefined_flags(), TGameFlags.Kind.SWITCH, SECTION_RAW_FLAGS)
	_add_raw(list, TGameFlags.undefined_vars(), TGameFlags.Kind.NUMBER, SECTION_RAW_VARS)
	_add_raw(list, TGameFlags.undefined_texts(), TGameFlags.Kind.TEXT, SECTION_RAW_TEXTS)
	if list.is_empty():
		list.append(TDebugMenu.make("DEBUG_FLAGS_NO_SCRIPT_VALUES", Callable()))
	return list


static func _add_raw(list: Array[TDebugMenu.Entry], names: PackedStringArray, kind: int, section: String) -> void:
	for name: String in names:
		var entry: TDebugMenu.Entry = entry_for(TGameFlags.describe(StringName(name), kind))
		entry.section = section
		list.append(entry)


static func menu_keyed(title_key: String, entries_from: Callable) -> TDebugMenu.Entry:
	var entry: TDebugMenu.Entry = TDebugMenu.make(title_key, Callable())
	entry.entries_from = entries_from
	return entry
