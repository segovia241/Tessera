class_name TInputBindings
extends RefCounted
## Which keys and gamepad controls press each TPad button. Defaults come from the pad_* actions of
## the project's Input Map (built-in ones when the project does not define them); the player's
## changes are saved apart in user://tessera_input.cfg. Use TInputBindings.shared().
@warning_ignore_start("integer_division")

signal changed

const KEYBOARD: int = 0
const JOYPAD: int = 1
const KIND_COUNT: int = 2
const SLOTS: int = 2

const NINTENDO: int = 0
const POSITIONAL_XBOX: int = 1

const USER_PATH: String = "user://tessera_input.cfg"
const LAYOUT_SETTING: String = "tessera/input/joypad_layout"
const BUTTON_DEADZONE: float = 0.2
const TRIGGER_DEADZONE: float = 0.3
const STICK_DEADZONE: float = 0.5

const _KIND_NAMES: PackedStringArray = ["keyboard", "joypad"]
const _LAYOUT_NAMES: PackedStringArray = ["NINTENDO", "POSITIONAL_XBOX"]
const _KEY_DEFAULTS: Array = [
	[KEY_X, KEY_ENTER], [KEY_Z, KEY_BACKSPACE], [KEY_C], [KEY_V], [KEY_Q], [KEY_E], [KEY_1], [KEY_3],
	[KEY_ESCAPE], [KEY_TAB, KEY_M], [KEY_F], [KEY_G],
	[KEY_UP], [KEY_DOWN], [KEY_LEFT], [KEY_RIGHT],
	[KEY_W], [KEY_S], [KEY_A], [KEY_D],
	[KEY_I], [KEY_K], [KEY_J], [KEY_L],
]
const _JOYPAD_DEFAULTS: PackedStringArray = [
	"joy_button:1", "joy_button:0", "joy_button:3", "joy_button:2", "joy_button:9", "joy_button:10",
	"joy_axis:4:+", "joy_axis:5:+", "joy_button:6", "joy_button:4", "joy_button:7", "joy_button:8",
	"joy_button:11", "joy_button:12", "joy_button:13", "joy_button:14",
	"joy_axis:1:-", "joy_axis:1:+", "joy_axis:0:-", "joy_axis:0:+",
	"joy_axis:3:-", "joy_axis:3:+", "joy_axis:2:-", "joy_axis:2:+",
]
const _FACE_SWAP: PackedInt32Array = [1, 0, 3, 2]
const _BUTTON_NAMES: PackedStringArray = [
	"A/Cross/B", "B/Circle/A", "X/Square/Y", "Y/Triangle/X", "Back/Select/−", "Guide/PS/Home",
	"Start/Options/+", "", "", "LB/L1/L", "RB/R1/R", "", "", "", "", "Share/Mic/Capture",
]
const _BUTTON_KEYS: Dictionary[int, StringName] = {
	JOY_BUTTON_LEFT_STICK: &"INPUT_LEFT_STICK_CLICK", JOY_BUTTON_RIGHT_STICK: &"INPUT_RIGHT_STICK_CLICK",
	JOY_BUTTON_DPAD_UP: &"INPUT_PAD_DPAD_UP", JOY_BUTTON_DPAD_DOWN: &"INPUT_PAD_DPAD_DOWN",
	JOY_BUTTON_DPAD_LEFT: &"INPUT_PAD_DPAD_LEFT", JOY_BUTTON_DPAD_RIGHT: &"INPUT_PAD_DPAD_RIGHT",
	JOY_BUTTON_TOUCHPAD: &"INPUT_JOYPAD_TOUCHPAD",
}
const _AXIS_KEYS: Array[StringName] = [
	&"INPUT_LEFT_STICK_LEFT", &"INPUT_LEFT_STICK_RIGHT", &"INPUT_LEFT_STICK_UP", &"INPUT_LEFT_STICK_DOWN",
	&"INPUT_RIGHT_STICK_LEFT", &"INPUT_RIGHT_STICK_RIGHT", &"INPUT_RIGHT_STICK_UP", &"INPUT_RIGHT_STICK_DOWN",
]
const _TRIGGER_NAMES: PackedStringArray = ["LT/L2/ZL", "RT/R2/ZR"]
const _ARROW_TEXT: Dictionary[int, String] = {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→"}

static var _shared: TInputBindings

## Where load_user and save_user read and write the player's bindings.
var user_path: String = USER_PATH
## Physical position of the A button on gamepads: NINTENDO (right face button) or POSITIONAL_XBOX
## (bottom face button). Defaults to the tessera/input/joypad_layout project setting.
var joypad_layout: int:
	get:
		return _layout_override if _layout_override >= 0 else _project_layout()
	set(value):
		_layout_override = clampi(value, NINTENDO, POSITIONAL_XBOX)
		_apply_all()
		changed.emit()

var _layout_override: int = -1
var _defaults: Array[Array] = []
var _extra: Array[Array] = []
var _deadzones: PackedFloat32Array = PackedFloat32Array()
var _overrides: Dictionary[int, Array] = {}


static func shared() -> TInputBindings:
	if _shared == null:
		_shared = TInputBindings.new()
		if not Engine.is_editor_hint():
			_shared.load_user()
		_shared.ensure_actions()
	return _shared


func ensure_actions() -> void:
	_ensure_defaults()
	for id: int in TPad.COUNT:
		var action: StringName = TPad.action(id)
		if not InputMap.has_action(action):
			InputMap.add_action(action, _deadzones[id])
		else:
			InputMap.action_set_deadzone(action, _deadzones[id])
		_apply(id)


func events(id: int, kind: int) -> Array[InputEvent]:
	if not TPad.is_valid(id) or kind < 0 or kind >= KIND_COUNT:
		return []
	return _effective(id, kind).duplicate()


func default_events(id: int, kind: int) -> Array[InputEvent]:
	if not TPad.is_valid(id) or kind < 0 or kind >= KIND_COUNT:
		return []
	return _default(id, kind)


func is_overridden(id: int, kind: int) -> bool:
	return _overrides.has(id * KIND_COUNT + kind)


func bind(id: int, kind: int, event: InputEvent, slot: int = 0) -> void:
	if not TPad.is_valid(id) or slot < 0 or slot >= SLOTS:
		return
	var e: InputEvent = canonical(event)
	if e == null or kind_of(e) != kind:
		return
	var list: Array[InputEvent] = _effective(id, kind).duplicate()
	var code: String = encode(e)
	for i: int in list.size():
		if encode(list[i]) == code:
			if i == slot:
				return
			list.remove_at(i)
			break
	if slot < list.size():
		list[slot] = e
	else:
		list.append(e)
	_set_override(id, kind, list)


func unbind(id: int, kind: int, slot: int) -> void:
	if not TPad.is_valid(id) or kind < 0 or kind >= KIND_COUNT:
		return
	var list: Array[InputEvent] = _effective(id, kind).duplicate()
	if slot < 0 or slot >= list.size():
		return
	list.remove_at(slot)
	_set_override(id, kind, list)


func conflicts(event: InputEvent) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var e: InputEvent = canonical(event)
	if e == null:
		return found
	var kind: int = kind_of(e)
	var code: String = encode(e)
	for id: int in TPad.COUNT:
		for bound: InputEvent in _effective(id, kind):
			if encode(bound) == code:
				found.append(id)
				break
	return found


func reset(id: int) -> void:
	if not TPad.is_valid(id):
		return
	for kind: int in KIND_COUNT:
		_overrides.erase(id * KIND_COUNT + kind)
	_apply(id)
	changed.emit()


func reset_all() -> void:
	_overrides.clear()
	_apply_all()
	changed.emit()


func load_user() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(user_path) != OK:
		return false
	_overrides.clear()
	_layout_override = _parse_layout(cfg.get_value("settings", "joypad_layout", -1))
	if cfg.has_section("bindings"):
		for key: String in cfg.get_section_keys("bindings"):
			var parts: PackedStringArray = key.split("/")
			if parts.size() != 2:
				continue
			var id: int = TPad.from_action(StringName(parts[0]))
			var kind: int = _KIND_NAMES.find(parts[1])
			if id < 0 or kind < 0:
				continue
			var list: Array[InputEvent] = []
			var value: Variant = cfg.get_value("bindings", key, PackedStringArray())
			if value is PackedStringArray or value is Array:
				for item: Variant in value:
					var e: InputEvent = decode(str(item))
					if e != null and kind_of(e) == kind and list.size() < SLOTS:
						list.append(e)
			_overrides[id * KIND_COUNT + kind] = list
	_apply_all()
	changed.emit()
	return true


func save_user() -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	if _layout_override >= 0:
		cfg.set_value("settings", "joypad_layout", _LAYOUT_NAMES[_layout_override])
	var keys: Array = _overrides.keys()
	keys.sort()
	for key: int in keys:
		var codes: PackedStringArray = PackedStringArray()
		for e: InputEvent in _overrides[key]:
			codes.append(encode(e))
		cfg.set_value("bindings", "%s/%s" % [TPad.action(key / KIND_COUNT), _KIND_NAMES[key % KIND_COUNT]], codes)
	return cfg.save(user_path)


static func kind_of(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return KEYBOARD
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return JOYPAD
	return -1


static func canonical(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: int = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return _key(code) if code != KEY_NONE else null
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = InputEventMouseButton.new()
		mb.button_index = (event as InputEventMouseButton).button_index
		return mb
	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = (event as InputEventJoypadButton).button_index
		return jb
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if is_zero_approx(motion.axis_value):
			return null
		var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
		jm.device = -1
		jm.axis = motion.axis
		jm.axis_value = signf(motion.axis_value)
		return jm
	return null


static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		return "key:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return "joy_button:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event as InputEventJoypadMotion
		return "joy_axis:%d:%s" % [jm.axis, "-" if jm.axis_value < 0.0 else "+"]
	return ""


static func decode(code: String) -> InputEvent:
	var parts: PackedStringArray = code.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	var n: int = parts[1].to_int()
	match parts[0]:
		"key":
			return _key(n) if n > 0 else null
		"mouse":
			if n <= 0 or n > MOUSE_BUTTON_XBUTTON2:
				return null
			var mb: InputEventMouseButton = InputEventMouseButton.new()
			mb.button_index = n as MouseButton
			return mb
		"joy_button":
			if n < 0 or n >= JOY_BUTTON_SDL_MAX:
				return null
			var jb: InputEventJoypadButton = InputEventJoypadButton.new()
			jb.device = -1
			jb.button_index = n as JoyButton
			return jb
		"joy_axis":
			if n < 0 or n >= JOY_AXIS_SDL_MAX or parts.size() != 3 or (parts[2] != "-" and parts[2] != "+"):
				return null
			var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
			jm.device = -1
			jm.axis = n as JoyAxis
			jm.axis_value = -1.0 if parts[2] == "-" else 1.0
			return jm
	return null


static func event_text(event: InputEvent) -> String:
	if event == null:
		return ""
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: int = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if _ARROW_TEXT.has(code):
			return _ARROW_TEXT[code]
		if key.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
			var local: int = DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
			if local != KEY_NONE:
				code = local
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				return _tr(&"INPUT_MOUSE_LEFT")
			MOUSE_BUTTON_RIGHT:
				return _tr(&"INPUT_MOUSE_RIGHT")
			MOUSE_BUTTON_MIDDLE:
				return _tr(&"INPUT_MOUSE_MIDDLE")
		return _tr(&"INPUT_MOUSE_BUTTON_NUMBER").format({"number": mb.button_index})
	if event is InputEventJoypadButton:
		var index: int = (event as InputEventJoypadButton).button_index
		if _BUTTON_KEYS.has(index):
			return _tr(_BUTTON_KEYS[index])
		if index >= 0 and index < _BUTTON_NAMES.size():
			return _tr(&"INPUT_JOYPAD_BUTTON").format({"name": _BUTTON_NAMES[index]})
		if index >= JOY_BUTTON_PADDLE1 and index <= JOY_BUTTON_PADDLE4:
			return _tr(&"INPUT_JOYPAD_PADDLE").format({"number": index - JOY_BUTTON_PADDLE1 + 1})
		return _tr(&"INPUT_JOYPAD_BUTTON_NUMBER").format({"number": index})
	if event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event as InputEventJoypadMotion
		var i: int = jm.axis * 2 + (1 if jm.axis_value > 0.0 else 0)
		if jm.axis >= 0 and i < _AXIS_KEYS.size():
			return _tr(_AXIS_KEYS[i])
		if jm.axis == JOY_AXIS_TRIGGER_LEFT or jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			return _tr(&"INPUT_JOYPAD_BUTTON").format({"name": _TRIGGER_NAMES[jm.axis - JOY_AXIS_TRIGGER_LEFT]})
		return _tr(&"INPUT_JOYPAD_AXIS_NUMBER").format({"number": jm.axis})
	return event.as_text()


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))


static func _key(code: int) -> InputEventKey:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = code as Key
	return key


static func _parse_layout(value: Variant) -> int:
	if value is String or value is StringName:
		return _LAYOUT_NAMES.find(str(value).to_upper())
	if value is int and (value == NINTENDO or value == POSITIONAL_XBOX):
		return value
	return -1


func _project_layout() -> int:
	var layout: int = _parse_layout(ProjectSettings.get_setting(LAYOUT_SETTING, NINTENDO))
	return layout if layout >= 0 else NINTENDO


func _ensure_defaults() -> void:
	if not _defaults.is_empty():
		return
	_deadzones.resize(TPad.COUNT)
	for id: int in TPad.COUNT:
		var keyboard: Array[InputEvent] = []
		var joypad: Array[InputEvent] = []
		var extra: Array[InputEvent] = []
		var setting: String = "input/" + String(TPad.action(id))
		var deadzone: float = _builtin_deadzone(id)
		if ProjectSettings.has_setting(setting) and ProjectSettings.get_setting(setting) is Dictionary:
			var data: Dictionary = ProjectSettings.get_setting(setting)
			deadzone = float(data.get("deadzone", deadzone))
			var list: Variant = data.get("events", [])
			if list is Array:
				for item: Variant in list:
					var e: InputEvent = item as InputEvent
					if e == null:
						continue
					var kind: int = kind_of(e)
					var c: InputEvent = canonical(e)
					if kind == KEYBOARD and c != null and keyboard.size() < SLOTS:
						keyboard.append(c)
					elif kind == JOYPAD and c != null and joypad.size() < SLOTS:
						joypad.append(c)
					elif kind < 0:
						extra.append(e)
		else:
			for code: int in _KEY_DEFAULTS[id]:
				keyboard.append(_key(code))
			joypad.append(decode(_JOYPAD_DEFAULTS[id]))
		_defaults.append([keyboard, joypad])
		_extra.append(extra)
		_deadzones[id] = deadzone


func _builtin_deadzone(id: int) -> float:
	if TPad.is_stick(id):
		return STICK_DEADZONE
	if id == TPad.ZL or id == TPad.ZR:
		return TRIGGER_DEADZONE
	return BUTTON_DEADZONE


func _default(id: int, kind: int) -> Array[InputEvent]:
	_ensure_defaults()
	var source: Array[InputEvent] = _defaults[id][kind]
	var list: Array[InputEvent] = []
	var swap: bool = kind == JOYPAD and joypad_layout == POSITIONAL_XBOX
	for e: InputEvent in source:
		var jb: InputEventJoypadButton = e as InputEventJoypadButton
		if swap and jb != null and jb.button_index < _FACE_SWAP.size():
			var swapped: InputEventJoypadButton = InputEventJoypadButton.new()
			swapped.device = -1
			swapped.button_index = _FACE_SWAP[jb.button_index] as JoyButton
			list.append(swapped)
		else:
			list.append(e)
	return list


func _effective(id: int, kind: int) -> Array[InputEvent]:
	var key: int = id * KIND_COUNT + kind
	if _overrides.has(key):
		return _overrides[key]
	return _default(id, kind)


func _set_override(id: int, kind: int, list: Array[InputEvent]) -> void:
	_overrides[id * KIND_COUNT + kind] = list
	_apply(id)
	changed.emit()


func _apply(id: int) -> void:
	var action: StringName = TPad.action(id)
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	for kind: int in KIND_COUNT:
		for e: InputEvent in _effective(id, kind):
			InputMap.action_add_event(action, e)
	for e: InputEvent in _extra[id]:
		InputMap.action_add_event(action, e)


func _apply_all() -> void:
	_ensure_defaults()
	for id: int in TPad.COUNT:
		_apply(id)
