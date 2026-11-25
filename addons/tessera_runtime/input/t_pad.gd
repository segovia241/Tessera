class_name TPad
extends RefCounted
## The virtual controller every device feeds: the buttons of a Switch controller (Home and Capture
## excluded, they are system buttons). Each button is the input action returned by action(id).

const A: int = 0
const B: int = 1
const X: int = 2
const Y: int = 3
const L: int = 4
const R: int = 5
const ZL: int = 6
const ZR: int = 7
const PLUS: int = 8
const MINUS: int = 9
const LSTICK_CLICK: int = 10
const RSTICK_CLICK: int = 11
const DPAD_UP: int = 12
const DPAD_DOWN: int = 13
const DPAD_LEFT: int = 14
const DPAD_RIGHT: int = 15
const LSTICK_UP: int = 16
const LSTICK_DOWN: int = 17
const LSTICK_LEFT: int = 18
const LSTICK_RIGHT: int = 19
const RSTICK_UP: int = 20
const RSTICK_DOWN: int = 21
const RSTICK_LEFT: int = 22
const RSTICK_RIGHT: int = 23
const COUNT: int = 24

const _ACTIONS: Array[StringName] = [
	&"pad_a", &"pad_b", &"pad_x", &"pad_y", &"pad_l", &"pad_r", &"pad_zl", &"pad_zr",
	&"pad_plus", &"pad_minus", &"pad_lstick_click", &"pad_rstick_click",
	&"pad_dpad_up", &"pad_dpad_down", &"pad_dpad_left", &"pad_dpad_right",
	&"pad_lstick_up", &"pad_lstick_down", &"pad_lstick_left", &"pad_lstick_right",
	&"pad_rstick_up", &"pad_rstick_down", &"pad_rstick_left", &"pad_rstick_right",
]
const _LABELS: PackedStringArray = [
	"A", "B", "X", "Y", "L", "R", "ZL", "ZR", "+", "−", "L stick click", "R stick click",
	"D-pad ↑", "D-pad ↓", "D-pad ←", "D-pad →",
	"L stick ↑", "L stick ↓", "L stick ←", "L stick →",
	"R stick ↑", "R stick ↓", "R stick ←", "R stick →",
]
const _NAMES: PackedStringArray = [
	"A", "B", "X", "Y", "L", "R", "ZL", "ZR", "PLUS", "MINUS", "LSTICK_CLICK", "RSTICK_CLICK",
	"DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT",
	"LSTICK_UP", "LSTICK_DOWN", "LSTICK_LEFT", "LSTICK_RIGHT",
	"RSTICK_UP", "RSTICK_DOWN", "RSTICK_LEFT", "RSTICK_RIGHT",
]


static func is_valid(id: int) -> bool:
	return id >= 0 and id < COUNT


static func action(id: int) -> StringName:
	return _ACTIONS[id] if is_valid(id) else &""


static func label(id: int) -> String:
	if not is_valid(id):
		return ""
	if id < LSTICK_CLICK:
		return _LABELS[id]
	return String(TranslationServer.translate(StringName("INPUT_PAD_" + _NAMES[id])))


static func constant_name(id: int) -> String:
	return _NAMES[id] if is_valid(id) else ""


static func from_action(action_name: StringName) -> int:
	return _ACTIONS.find(action_name)


static func from_label(text: String) -> int:
	var t: String = text.strip_edges()
	if t.is_valid_int():
		var n: int = t.to_int()
		return n if is_valid(n) else -1
	if t == "-":
		return MINUS
	var i: int = _LABELS.find(t)
	if i >= 0:
		return i
	i = _NAMES.find(t.to_upper())
	if i >= 0:
		return i
	return _ACTIONS.find(StringName(t.to_lower()))


static func is_stick(id: int) -> bool:
	return id >= LSTICK_UP and id <= RSTICK_RIGHT


static func is_dpad(id: int) -> bool:
	return id >= DPAD_UP and id <= DPAD_RIGHT
