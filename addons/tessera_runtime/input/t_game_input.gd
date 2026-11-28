class_name TGameInput
extends RefCounted
## Game actions (move_up, interact, run, menu...) mapped to TPad buttons. It reads only the pad_*
## actions, so keyboard, gamepad and touch behave the same. Override a mapping with the project
## setting tessera/input/game_actions/<name> (an array of TPad labels or ids); modules add their own
## actions with register().

const SETTING_PREFIX: String = "tessera/input/game_actions/"

static var _registered: Dictionary[StringName, PackedInt32Array] = {}
static var _order: Array[StringName] = []
static var _buttons: Dictionary[StringName, PackedInt32Array] = {}
static var _resolved: bool = false


static func buttons(game_action: StringName) -> PackedInt32Array:
	_resolve()
	if _buttons.has(game_action):
		return _buttons[game_action]
	return PackedInt32Array()


static func is_pressed(game_action: StringName) -> bool:
	_resolve()
	if not _buttons.has(game_action):
		return false
	var list: PackedInt32Array = _buttons[game_action]
	for id: int in list:
		if Input.is_action_pressed(TPad.action(id)):
			return true
	return false


static func is_just_pressed(game_action: StringName) -> bool:
	_resolve()
	if not _buttons.has(game_action):
		return false
	var list: PackedInt32Array = _buttons[game_action]
	for id: int in list:
		if Input.is_action_just_pressed(TPad.action(id)):
			return true
	return false


static func is_just_released(game_action: StringName) -> bool:
	_resolve()
	if not _buttons.has(game_action):
		return false
	var list: PackedInt32Array = _buttons[game_action]
	var released: bool = false
	for id: int in list:
		var action: StringName = TPad.action(id)
		if Input.is_action_pressed(action):
			return false
		if Input.is_action_just_released(action):
			released = true
	return released


static func strength(game_action: StringName) -> float:
	_resolve()
	if not _buttons.has(game_action):
		return 0.0
	var list: PackedInt32Array = _buttons[game_action]
	var best: float = 0.0
	for id: int in list:
		best = maxf(best, Input.get_action_strength(TPad.action(id)))
	return best


static func is_event_pressed(game_action: StringName, event: InputEvent) -> bool:
	_resolve()
	if not _buttons.has(game_action):
		return InputMap.has_action(game_action) and event.is_action_pressed(game_action)
	var list: PackedInt32Array = _buttons[game_action]
	for id: int in list:
		if event.is_action_pressed(TPad.action(id)):
			return true
	return false


static func register(game_action: StringName, p_default_buttons: PackedInt32Array) -> void:
	_ensure_builtin()
	var clean: PackedInt32Array = PackedInt32Array()
	for id: int in p_default_buttons:
		if TPad.is_valid(id) and not clean.has(id):
			clean.append(id)
	if not _registered.has(game_action):
		_order.append(game_action)
	_registered[game_action] = clean
	_resolved = false


static func actions() -> PackedStringArray:
	_resolve()
	var names: PackedStringArray = PackedStringArray()
	for game_action: StringName in _buttons:
		names.append(String(game_action))
	return names


static func default_buttons(game_action: StringName) -> PackedInt32Array:
	_ensure_builtin()
	if _registered.has(game_action):
		return _registered[game_action]
	return PackedInt32Array()


static func reload() -> void:
	_resolved = false
	_resolve()


static func parse_buttons(value: Variant) -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	if not (value is Array or value is PackedStringArray or value is PackedInt32Array or value is PackedInt64Array):
		return ids
	for item: Variant in value:
		var id: int = -1
		if item is int:
			id = item
		elif item is String or item is StringName:
			id = TPad.from_label(str(item))
		if TPad.is_valid(id) and not ids.has(id):
			ids.append(id)
	return ids


static func _ensure_builtin() -> void:
	if not _order.is_empty():
		return
	_add_builtin(&"move_up", PackedInt32Array([TPad.DPAD_UP, TPad.LSTICK_UP]))
	_add_builtin(&"move_down", PackedInt32Array([TPad.DPAD_DOWN, TPad.LSTICK_DOWN]))
	_add_builtin(&"move_left", PackedInt32Array([TPad.DPAD_LEFT, TPad.LSTICK_LEFT]))
	_add_builtin(&"move_right", PackedInt32Array([TPad.DPAD_RIGHT, TPad.LSTICK_RIGHT]))
	_add_builtin(&"interact", PackedInt32Array([TPad.A]))
	_add_builtin(&"cancel", PackedInt32Array([TPad.B]))
	_add_builtin(&"run", PackedInt32Array([TPad.B]))
	_add_builtin(&"menu", PackedInt32Array([TPad.X]))
	_add_builtin(&"pause", PackedInt32Array([TPad.PLUS]))
	_add_builtin(&"multiplayer_menu", PackedInt32Array([TPad.MINUS]))


static func _add_builtin(game_action: StringName, ids: PackedInt32Array) -> void:
	_order.append(game_action)
	_registered[game_action] = ids


static func _resolve() -> void:
	if _resolved:
		return
	_resolved = true
	_ensure_builtin()
	TInputBindings.shared()
	_buttons.clear()
	for game_action: StringName in _order:
		_buttons[game_action] = _project_buttons(game_action, _registered[game_action])
	for property: Dictionary in ProjectSettings.get_property_list():
		var path: String = property.get("name", "")
		if not path.begins_with(SETTING_PREFIX):
			continue
		var game_action: StringName = StringName(path.trim_prefix(SETTING_PREFIX))
		if not _buttons.has(game_action):
			_buttons[game_action] = parse_buttons(ProjectSettings.get_setting(path))


static func _project_buttons(game_action: StringName, fallback: PackedInt32Array) -> PackedInt32Array:
	var path: String = SETTING_PREFIX + String(game_action)
	if not ProjectSettings.has_setting(path):
		return fallback
	return parse_buttons(ProjectSettings.get_setting(path))
