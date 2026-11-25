class_name TPad
extends RefCounted
## The virtual controller every device feeds: the buttons of a Switch controller (Home and Capture
## excluded, they are system buttons). Each button is the input action returned by action(id).

const A := 0
const B := 1
const X := 2
const Y := 3
const L := 4
const R := 5
const ZL := 6
const ZR := 7
const PLUS := 8
const MINUS := 9
const LSTICK_CLICK := 10
const RSTICK_CLICK := 11
const DPAD_UP := 12
const DPAD_DOWN := 13
const DPAD_LEFT := 14
const DPAD_RIGHT := 15
const LSTICK_UP := 16
const LSTICK_DOWN := 17
const LSTICK_LEFT := 18
const LSTICK_RIGHT := 19
const RSTICK_UP := 20
const RSTICK_DOWN := 21
const RSTICK_LEFT := 22
const RSTICK_RIGHT := 23
const COUNT := 24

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
