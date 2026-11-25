class_name TProjectInput
extends RefCounted
## Input defaults of a game project, read from and written to its project.godot: two keyboard and
## two gamepad inputs for each virtual controller button (the [code][input][/code] section), the
## game action to button table, the on-screen buttons shown by default, the gamepad layout and how
## the in-game menus are drawn (HD or pixel art). Everything else in the
## file is kept. Saving validates first and writes a temporary file that replaces the original.

const FILE_NAME: String = "project.godot"
const TEMP_SUFFIX: String = ".tessera_tmp"
const INPUT_SECTION: String = "input"
const SETTINGS_SECTION: String = "tessera"
const GAME_ACTION_PREFIX: String = "input/game_actions/"
const TOUCH_VISIBLE_KEY: String = "input/touch/visible_buttons"
const LAYOUT_KEY: String = "input/joypad_layout"
const RENDER_MODE_KEY: String = "ui/render_mode"
const LAYOUT_NAMES: PackedStringArray = ["NINTENDO", "POSITIONAL_XBOX"]
const SLOTS: int = 2

var project_path: String = ""
var last_error: String = ""
var game_actions: Dictionary[StringName, PackedInt32Array] = {}
var touch_visible: PackedInt32Array = PackedInt32Array()
var joypad_layout: int = TInputBindings.NINTENDO
var render_mode: String = TesseraWorldView.HD

static var _builtin: TInputBindings

var _cfg: ConfigFile
var _slots: Array[Array] = []
var _extra: Array[Array] = []
var _deadzones: PackedFloat32Array = PackedFloat32Array()


static func file_of(path: String) -> String:
	return path.path_join(FILE_NAME)


func load_project(path: String) -> Error:
	project_path = path
	last_error = ""
	_cfg = ConfigFile.new()
	var err: Error = _cfg.load(file_of(path))
	if err != OK:
		last_error = tr("APP_CONTROLS_ERR_READ").format({"path": file_of(path), "error": error_string(err)})
		return err
	_slots.clear()
	_extra.clear()
	_deadzones.resize(TPad.COUNT)
	for id: int in TPad.COUNT:
		var keys: Array = [null, null]
		var pads: Array = [null, null]
		var extra: Array = []
		_deadzones[id] = default_deadzone(id)
		var action: String = String(TPad.action(id))
		if _cfg.has_section_key(INPUT_SECTION, action):
			var entry: Variant = _cfg.get_value(INPUT_SECTION, action)
			if entry is Dictionary:
				_deadzones[id] = float((entry as Dictionary).get("deadzone", _deadzones[id]))
				_fill(entry.get("events", []), keys, pads, extra)
		else:
			_fill(default_events(id, TInputBindings.KEYBOARD) + default_events(id, TInputBindings.JOYPAD), keys, pads, extra)
		_slots.append([keys, pads])
		_extra.append(extra)
	game_actions.clear()
	for action: String in TGameInput.actions():
		game_actions[StringName(action)] = _setting_buttons(GAME_ACTION_PREFIX + action, TGameInput.default_buttons(StringName(action)))
	if _cfg.has_section(SETTINGS_SECTION):
		for key: String in _cfg.get_section_keys(SETTINGS_SECTION):
			if key.begins_with(GAME_ACTION_PREFIX):
				var action_name: StringName = StringName(key.trim_prefix(GAME_ACTION_PREFIX))
				game_actions[action_name] = _setting_buttons(key, PackedInt32Array())
	touch_visible = default_touch_visible()
	if _cfg.has_section_key(SETTINGS_SECTION, TOUCH_VISIBLE_KEY):
		var value: Variant = _cfg.get_value(SETTINGS_SECTION, TOUCH_VISIBLE_KEY)
		touch_visible = ids_of_mask(int(value)) if value is int else TGameInput.parse_buttons(value)
	joypad_layout = parse_layout(_cfg.get_value(SETTINGS_SECTION, LAYOUT_KEY, LAYOUT_NAMES[TInputBindings.NINTENDO]))
	render_mode = parse_render_mode(_cfg.get_value(SETTINGS_SECTION, RENDER_MODE_KEY, TesseraWorldView.HD))
	return OK


static func parse_layout(value: Variant) -> int:
	if value is int:
		return clampi(value, TInputBindings.NINTENDO, TInputBindings.POSITIONAL_XBOX)
	var i: int = LAYOUT_NAMES.find(str(value).strip_edges().to_upper())
	return i if i >= 0 else TInputBindings.NINTENDO


static func parse_render_mode(value: Variant) -> String:
	var text: String = str(value).strip_edges().to_lower()
	return text if TesseraWorldView.MODES.has(text) else TesseraWorldView.HD


func set_joypad_layout(value: int) -> void:
	joypad_layout = clampi(value, TInputBindings.NINTENDO, TInputBindings.POSITIONAL_XBOX)


func set_render_mode(value: String) -> void:
	render_mode = parse_render_mode(value)


static func default_events(id: int, kind: int) -> Array[InputEvent]:
	if _builtin == null:
		_builtin = TInputBindings.new()
	return _builtin.default_events(id, kind)


static func default_deadzone(id: int) -> float:
	if TPad.is_stick(id):
		return TInputBindings.STICK_DEADZONE
	if id == TPad.ZL or id == TPad.ZR:
		return TInputBindings.TRIGGER_DEADZONE
	return TInputBindings.BUTTON_DEADZONE


static func default_touch_visible() -> PackedInt32Array:
	return ids_of_mask(TesseraTouchPad.DEFAULT_BUTTONS)


static func ids_of_mask(mask: int) -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for id: int in TPad.COUNT:
		if mask & (1 << id) != 0:
			ids.append(id)
	return ids


static func mask_of(ids: PackedInt32Array) -> int:
	var mask: int = 0
	for id: int in ids:
		if TPad.is_valid(id):
			mask |= 1 << id
	return mask


static func kind_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return TInputBindings.KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return TInputBindings.JOYPAD
	return -1


func _fill(list: Array, keys: Array, pads: Array, extra: Array) -> void:
	for e: Variant in list:
		var ev: InputEvent = e as InputEvent
		if ev == null:
			continue
		var k: int = kind_of(ev)
		var target: Array = keys if k == TInputBindings.KEYBOARD else (pads if k == TInputBindings.JOYPAD else [])
		if k < 0:
			extra.append(ev)
			continue
		var placed: bool = false
		for s: int in SLOTS:
			if target[s] == null:
				target[s] = ev
				placed = true
				break
		if not placed:
			extra.append(ev)


func _setting_buttons(key: String, fallback: PackedInt32Array) -> PackedInt32Array:
	if _cfg == null or not _cfg.has_section_key(SETTINGS_SECTION, key):
		return fallback.duplicate()
	return TGameInput.parse_buttons(_cfg.get_value(SETTINGS_SECTION, key))


func is_loaded() -> bool:
	return _cfg != null and _slots.size() == TPad.COUNT


func event_at(id: int, kind: int, slot: int) -> InputEvent:
	if not is_loaded() or id < 0 or id >= TPad.COUNT or slot < 0 or slot >= SLOTS:
		return null
	return (_slots[id][kind] as Array)[slot]


func bind(id: int, kind: int, event: InputEvent, slot: int) -> void:
	if not is_loaded() or id < 0 or id >= TPad.COUNT or slot < 0 or slot >= SLOTS:
		return
	if event != null and kind_of(event) != kind:
		return
	(_slots[id][kind] as Array)[slot] = event


func unbind(id: int, kind: int, slot: int) -> void:
	bind(id, kind, null, slot)


func reset(id: int) -> void:
	if not is_loaded():
		return
	var keys: Array = [null, null]
	var pads: Array = [null, null]
	_fill(default_events(id, TInputBindings.KEYBOARD) + default_events(id, TInputBindings.JOYPAD), keys, pads, [])
	_slots[id] = [keys, pads]


func conflicts(event: InputEvent, kind: int, except_id: int = -1) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if event == null or not is_loaded():
		return result
	for id: int in TPad.COUNT:
		if id == except_id:
			continue
		for s: int in SLOTS:
			var e: InputEvent = event_at(id, kind, s)
			if e != null and TesseraControlsMenu.same_input(e, event):
				result.append(id)
				break
	return result


func slot_of(id: int, kind: int, event: InputEvent) -> int:
	for s: int in SLOTS:
		var e: InputEvent = event_at(id, kind, s)
		if e != null and TesseraControlsMenu.same_input(e, event):
			return s
	return -1


func set_action_buttons(action: StringName, ids: PackedInt32Array) -> void:
	var clean: PackedInt32Array = PackedInt32Array()
	for id: int in ids:
		if id >= 0 and id < TPad.COUNT and not clean.has(id):
			clean.append(id)
	game_actions[action] = clean


func set_touch_visible(id: int, shown: bool) -> void:
	if id < 0 or id >= TPad.COUNT:
		return
	var i: int = touch_visible.find(id)
	if shown and i < 0:
		touch_visible.append(id)
		touch_visible.sort()
	elif not shown and i >= 0:
		touch_visible.remove_at(i)


func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	if not is_loaded():
		errors.append(tr("APP_CONTROLS_ERR_NOT_LOADED"))
		return errors
	for kind: int in [TInputBindings.KEYBOARD, TInputBindings.JOYPAD]:
		var seen: Dictionary[String, int] = {}
		for id: int in TPad.COUNT:
			for s: int in SLOTS:
				var e: InputEvent = event_at(id, kind, s)
				if e == null:
					continue
				if kind_of(e) != kind:
					errors.append(tr("APP_CONTROLS_ERR_WRONG_KIND").format({"button": TPad.label(id)}))
					continue
				var key: String = _event_key(e)
				if seen.has(key) and seen[key] != id:
					errors.append(tr("APP_CONTROLS_ERR_DUPLICATE").format({"input": TInputBindings.event_text(e), "first": TPad.label(seen[key]), "second": TPad.label(id)}))
				elif not seen.has(key):
					seen[key] = id
	for action: StringName in game_actions:
		if not String(action).is_valid_ascii_identifier():
			errors.append(tr("APP_CONTROLS_ERR_ACTION_NAME").format({"action": action}))
		for id: int in game_actions[action]:
			if id < 0 or id >= TPad.COUNT:
				errors.append(tr("APP_CONTROLS_ERR_UNKNOWN_BUTTON").format({"action": String(action)}))
	for id: int in touch_visible:
		if id < 0 or id >= TPad.COUNT:
			errors.append(tr("APP_CONTROLS_ERR_UNKNOWN_TOUCH"))
	return errors


static func _event_key(e: InputEvent) -> String:
	var key: InputEventKey = e as InputEventKey
	if key != null:
		return "k%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	var button: InputEventJoypadButton = e as InputEventJoypadButton
	if button != null:
		return "b%d" % button.button_index
	var motion: InputEventJoypadMotion = e as InputEventJoypadMotion
	if motion != null:
		return "a%d%s" % [motion.axis, "+" if motion.axis_value > 0.0 else "-"]
	return e.as_text()


func save() -> Error:
	last_error = ""
	var errors: PackedStringArray = validate()
	if not errors.is_empty():
		last_error = errors[0]
		return ERR_INVALID_DATA
	for id: int in TPad.COUNT:
		var events: Array[InputEvent] = []
		for kind: int in [TInputBindings.KEYBOARD, TInputBindings.JOYPAD]:
			for s: int in SLOTS:
				var e: InputEvent = event_at(id, kind, s)
				if e != null:
					events.append(e)
		for e: InputEvent in _extra[id]:
			events.append(e)
		_cfg.set_value(INPUT_SECTION, String(TPad.action(id)), {"deadzone": _deadzones[id], "events": events})
	for action: StringName in game_actions:
		_cfg.set_value(SETTINGS_SECTION, GAME_ACTION_PREFIX + String(action), _names_of(game_actions[action]))
	_cfg.set_value(SETTINGS_SECTION, TOUCH_VISIBLE_KEY, mask_of(touch_visible))
	_cfg.set_value(SETTINGS_SECTION, LAYOUT_KEY, LAYOUT_NAMES[joypad_layout])
	_cfg.set_value(SETTINGS_SECTION, RENDER_MODE_KEY, render_mode)
	var target: String = file_of(project_path)
	var temp: String = target + TEMP_SUFFIX
	var err: Error = _cfg.save(temp)
	if err == OK:
		var check: ConfigFile = ConfigFile.new()
		err = check.load(temp)
	if err == OK:
		err = DirAccess.rename_absolute(temp, target)
	if err != OK:
		DirAccess.remove_absolute(temp)
		last_error = tr("APP_CONTROLS_ERR_SAVE").format({"path": target, "error": error_string(err)})
	return err


static func _names_of(ids: PackedInt32Array) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for id: int in ids:
		names.append(TPad.constant_name(id))
	return names
