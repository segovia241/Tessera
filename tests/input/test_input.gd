extends TTest

const CSV_PATH: String = "res://addons/tessera_runtime/i18n/runtime.csv"
const TEMPLATE_PATH: String = "res://templates/game_base/project.godot"

var _translations: Array[Translation] = []


func run() -> void:
	_load_translations()
	_check_pad()
	_check_ensure_actions()
	_check_defaults()
	_check_layout()
	_check_bind()
	_check_save_load()
	_check_project_defaults()
	_check_event_text()
	_check_game_input()
	_check_template()
	await _check_touch_pad()
	await _check_touch_scale()
	await _check_touch_global()
	_check_safe_area()
	for t: Translation in _translations:
		TranslationServer.remove_translation(t)


func _load_translations() -> void:
	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	check(file != null, "runtime translations exist")
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	check_eq(header, PackedStringArray(["keys", "en", "es"]), "translation header")
	var en: Translation = Translation.new()
	en.locale = "en"
	var es: Translation = Translation.new()
	es.locale = "es"
	var rows: int = 0
	var placeholder: RegEx = RegEx.create_from_string("\\{[a-z_]+\\}")
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		check_eq(row.size(), 3, "translation row %s has three cells" % row[0])
		if row.size() != 3:
			continue
		if row[0].begins_with("INPUT_"):
			rows += 1
			var a: Array = placeholder.search_all(row[1]).map(func(m: RegExMatch) -> String: return m.get_string())
			var b: Array = placeholder.search_all(row[2]).map(func(m: RegExMatch) -> String: return m.get_string())
			check_eq(b, a, "%s keeps its placeholders in Spanish" % row[0])
			check(not row[2].is_empty(), "%s has Spanish" % row[0])
		en.add_message(row[0], row[1])
		es.add_message(row[0], row[2])
	check(rows > 20, "input translations listed")
	for t: Translation in [en, es]:
		TranslationServer.add_translation(t)
		_translations.append(t)
	TranslationServer.set_locale("en")


func _codes(list: Array[InputEvent]) -> PackedStringArray:
	var codes: PackedStringArray = PackedStringArray()
	for e: InputEvent in list:
		codes.append(TInputBindings.encode(e))
	return codes


func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	return e


func _check_pad() -> void:
	check_eq(TPad.COUNT, 24, "24 pad buttons")
	check_eq(TPad.action(TPad.A), &"pad_a", "action name of A")
	check_eq(TPad.action(TPad.DPAD_UP), &"pad_dpad_up", "action name of d-pad up")
	check_eq(TPad.action(TPad.LSTICK_UP), &"pad_lstick_up", "action name of left stick up")
	check_eq(TPad.action(TPad.RSTICK_RIGHT), &"pad_rstick_right", "action name of the last button")
	check_eq(TPad.action(99), &"", "no action for unknown ids")
	for id: int in TPad.COUNT:
		check_eq(TPad.from_action(TPad.action(id)), id, "from_action round trip %d" % id)
	check_eq(TPad.from_action(&"jump"), -1, "unknown action")
	check_eq(TPad.label(TPad.ZL), "ZL", "ZL label")
	check_eq(TPad.label(TPad.PLUS), "+", "plus label")
	check_eq(TPad.label(TPad.MINUS), "−", "minus label")
	check_eq(TPad.label(TPad.LSTICK_UP), "L stick ↑", "stick label")
	TranslationServer.set_locale("es")
	check_eq(TPad.label(TPad.DPAD_UP), "Cruceta ↑", "labels are translated")
	TranslationServer.set_locale("en")
	check(TPad.is_stick(TPad.LSTICK_LEFT) and TPad.is_stick(TPad.RSTICK_RIGHT), "stick ids")
	check(not TPad.is_stick(TPad.DPAD_UP) and not TPad.is_stick(TPad.LSTICK_CLICK), "not stick ids")
	check_eq(TPad.from_label("+"), TPad.PLUS, "from label +")
	check_eq(TPad.from_label("-"), TPad.MINUS, "from ascii minus")
	check_eq(TPad.from_label("dpad_up"), TPad.DPAD_UP, "from constant name")
	check_eq(TPad.from_label("pad_zr"), TPad.ZR, "from action name")
	check_eq(TPad.from_label("3"), TPad.Y, "from id text")


func _check_ensure_actions() -> void:
	var shared: TInputBindings = TInputBindings.shared()
	check(shared == TInputBindings.shared(), "one shared instance")
	for id: int in TPad.COUNT:
		check(InputMap.has_action(TPad.action(id)), "action %s exists" % TPad.action(id))
	check_eq(InputMap.action_get_deadzone(&"pad_lstick_up"), TInputBindings.STICK_DEADZONE, "stick deadzone")
	check_eq(InputMap.action_get_deadzone(&"pad_rstick_left"), TInputBindings.STICK_DEADZONE, "right stick deadzone")
	check(is_equal_approx(InputMap.action_get_deadzone(&"pad_zl"), TInputBindings.TRIGGER_DEADZONE), "trigger deadzone")


func _check_defaults() -> void:
	var b: TInputBindings = TInputBindings.new()
	b.ensure_actions()
	var kb: int = TInputBindings.KEYBOARD
	var joy: int = TInputBindings.JOYPAD
	check_eq(_codes(b.events(TPad.A, kb)), PackedStringArray(["key:%d" % KEY_X, "key:%d" % KEY_ENTER]), "A keys")
	check_eq(_codes(b.events(TPad.B, kb)), PackedStringArray(["key:%d" % KEY_Z, "key:%d" % KEY_BACKSPACE]), "B keys")
	check_eq(_codes(b.events(TPad.DPAD_UP, kb)), PackedStringArray(["key:%d" % KEY_UP]), "arrows on the d-pad")
	check_eq(_codes(b.events(TPad.LSTICK_LEFT, kb)), PackedStringArray(["key:%d" % KEY_A]), "WASD on the left stick")
	check_eq(_codes(b.events(TPad.RSTICK_DOWN, kb)), PackedStringArray(["key:%d" % KEY_K]), "IJKL on the right stick")
	check_eq(_codes(b.events(TPad.PLUS, kb)), PackedStringArray(["key:%d" % KEY_ESCAPE]), "Escape on plus")
	check_eq(_codes(b.events(TPad.MINUS, kb)), PackedStringArray(["key:%d" % KEY_TAB, "key:%d" % KEY_M]), "Tab and M on minus")
	check_eq(_codes(b.events(TPad.A, joy)), PackedStringArray(["joy_button:1"]), "A on the right face button")
	check_eq(_codes(b.events(TPad.B, joy)), PackedStringArray(["joy_button:0"]), "B on the bottom face button")
	check_eq(_codes(b.events(TPad.X, joy)), PackedStringArray(["joy_button:3"]), "X on the top face button")
	check_eq(_codes(b.events(TPad.Y, joy)), PackedStringArray(["joy_button:2"]), "Y on the left face button")
	check_eq(_codes(b.events(TPad.ZR, joy)), PackedStringArray(["joy_axis:5:+"]), "ZR on the right trigger")
	check_eq(_codes(b.events(TPad.PLUS, joy)), PackedStringArray(["joy_button:6"]), "plus on start")
	check_eq(_codes(b.events(TPad.MINUS, joy)), PackedStringArray(["joy_button:4"]), "minus on back")
	check_eq(_codes(b.events(TPad.LSTICK_UP, joy)), PackedStringArray(["joy_axis:1:-"]), "left stick up")
	check_eq(_codes(b.events(TPad.RSTICK_RIGHT, joy)), PackedStringArray(["joy_axis:2:+"]), "right stick right")
	for kind: int in TInputBindings.KIND_COUNT:
		var seen: Dictionary[String, int] = {}
		for id: int in TPad.COUNT:
			check(not b.events(id, kind).is_empty(), "%s has a default of kind %d" % [TPad.action(id), kind])
			for code: String in _codes(b.events(id, kind)):
				check(not seen.has(code), "%s used once (%s)" % [code, TPad.action(id)])
				seen[code] = id
	check_eq(b.events(99, kb).size(), 0, "no events for unknown ids")


func _check_layout() -> void:
	var b: TInputBindings = TInputBindings.new()
	b.ensure_actions()
	check_eq(b.joypad_layout, TInputBindings.NINTENDO, "Nintendo layout by default")
	var fired: Array[int] = [0]
	b.changed.connect(func() -> void: fired[0] += 1)
	b.joypad_layout = TInputBindings.POSITIONAL_XBOX
	check_eq(fired[0], 1, "layout change emits changed")
	var joy: int = TInputBindings.JOYPAD
	check_eq(_codes(b.events(TPad.A, joy)), PackedStringArray(["joy_button:0"]), "positional A on the bottom button")
	check_eq(_codes(b.events(TPad.B, joy)), PackedStringArray(["joy_button:1"]), "positional B on the right button")
	check_eq(_codes(b.events(TPad.X, joy)), PackedStringArray(["joy_button:2"]), "positional X on the left button")
	check_eq(_codes(b.events(TPad.Y, joy)), PackedStringArray(["joy_button:3"]), "positional Y on the top button")
	check_eq(_codes(b.events(TPad.L, joy)), PackedStringArray(["joy_button:9"]), "shoulders keep their place")
	var south: InputEventJoypadButton = InputEventJoypadButton.new()
	south.button_index = JOY_BUTTON_A
	south.pressed = true
	check(InputMap.event_is_action(south, &"pad_a"), "Input Map follows the layout")
	b.joypad_layout = TInputBindings.NINTENDO
	check(InputMap.event_is_action(south, &"pad_b"), "Nintendo layout: the bottom button is B")
	check(not InputMap.event_is_action(south, &"pad_a"), "Nintendo layout: the bottom button is not A")
	TInputBindings.shared().ensure_actions()


func _check_bind() -> void:
	var b: TInputBindings = TInputBindings.new()
	b.ensure_actions()
	var kb: int = TInputBindings.KEYBOARD
	var fired: Array[int] = [0]
	b.changed.connect(func() -> void: fired[0] += 1)
	check_eq(b.conflicts(_key(KEY_X)), PackedInt32Array([TPad.A]), "X belongs to A")
	check_eq(b.conflicts(_key(KEY_P)), PackedInt32Array(), "P is free")
	b.bind(TPad.Y, kb, _key(KEY_P), 1)
	check_eq(_codes(b.events(TPad.Y, kb)), PackedStringArray(["key:%d" % KEY_V, "key:%d" % KEY_P]), "second slot bound")
	check(b.is_overridden(TPad.Y, kb), "override recorded")
	check_eq(b.conflicts(_key(KEY_P)), PackedInt32Array([TPad.Y]), "P now belongs to Y")
	check(InputMap.event_is_action(_key(KEY_P), &"pad_y"), "Input Map updated")
	b.bind(TPad.Y, kb, _key(KEY_X), 0)
	check_eq(_codes(b.events(TPad.Y, kb)), PackedStringArray(["key:%d" % KEY_X, "key:%d" % KEY_P]), "first slot replaced")
	check_eq(b.conflicts(_key(KEY_X)), PackedInt32Array([TPad.A, TPad.Y]), "conflict listed for both buttons")
	b.bind(TPad.Y, kb, _key(KEY_P), 0)
	check_eq(_codes(b.events(TPad.Y, kb)), PackedStringArray(["key:%d" % KEY_P]), "binding moves instead of duplicating")
	var before: int = fired[0]
	var pad_button: InputEventJoypadButton = InputEventJoypadButton.new()
	pad_button.button_index = JOY_BUTTON_X
	b.bind(TPad.Y, kb, pad_button, 0)
	check_eq(fired[0], before, "a gamepad event is not bound to the keyboard")
	b.bind(TPad.Y, TInputBindings.JOYPAD, pad_button, 0)
	check_eq(_codes(b.events(TPad.Y, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:2"]), "gamepad slot bound")
	var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_Y
	stick.axis_value = -0.8
	b.bind(TPad.X, TInputBindings.JOYPAD, stick, 1)
	check_eq(_codes(b.events(TPad.X, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:3", "joy_axis:3:-"]), "axis bound by direction")
	check_eq(b.conflicts(stick), PackedInt32Array([TPad.X, TPad.RSTICK_UP]), "axis conflicts")
	b.unbind(TPad.Y, kb, 0)
	check_eq(b.events(TPad.Y, kb).size(), 0, "unbound")
	check(not InputMap.event_is_action(_key(KEY_P), &"pad_y"), "unbound key leaves the Input Map")
	b.unbind(TPad.Y, kb, 5)
	b.reset(TPad.Y)
	check_eq(_codes(b.events(TPad.Y, kb)), PackedStringArray(["key:%d" % KEY_V]), "reset restores the default")
	check(not b.is_overridden(TPad.Y, kb), "reset clears the override")
	b.bind(TPad.A, kb, _key(KEY_O), 0)
	b.reset_all()
	check_eq(_codes(b.events(TPad.A, kb)), PackedStringArray(["key:%d" % KEY_X, "key:%d" % KEY_ENTER]), "reset_all")
	check_eq(_codes(b.events(TPad.X, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:3"]), "reset_all on gamepads")
	check(fired[0] >= 8, "changes emit changed")
	TInputBindings.shared().ensure_actions()


func _scratch_path() -> String:
	var cache: String = OS.get_environment("XDG_CACHE_HOME")
	if cache.is_empty():
		cache = OS.get_environment("HOME").path_join(".cache")
	var dir: String = cache.path_join("tessera_tests")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join("test_input_bindings.cfg")


func _check_save_load() -> void:
	var path: String = _scratch_path()
	DirAccess.remove_absolute(path)
	var b: TInputBindings = TInputBindings.new()
	b.user_path = path
	b.ensure_actions()
	check(not b.load_user(), "missing file loads nothing")
	var kb: int = TInputBindings.KEYBOARD
	b.bind(TPad.A, kb, _key(KEY_O), 1)
	b.unbind(TPad.L, kb, 0)
	var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	b.bind(TPad.R, TInputBindings.JOYPAD, trigger, 1)
	b.joypad_layout = TInputBindings.POSITIONAL_XBOX
	check_eq(b.save_user(), OK, "saved")
	check(FileAccess.file_exists(path), "file written to the injected path")
	var c: TInputBindings = TInputBindings.new()
	c.user_path = path
	check(c.load_user(), "loaded")
	c.ensure_actions()
	check_eq(_codes(c.events(TPad.A, kb)), PackedStringArray(["key:%d" % KEY_X, "key:%d" % KEY_O]), "keyboard override kept")
	check_eq(c.events(TPad.L, kb).size(), 0, "unbound slot kept")
	check_eq(_codes(c.events(TPad.R, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:10", "joy_axis:5:+"]), "gamepad override kept")
	check_eq(c.joypad_layout, TInputBindings.POSITIONAL_XBOX, "layout kept")
	check_eq(_codes(c.events(TPad.B, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:1"]), "layout applied after load")
	check(not c.is_overridden(TPad.B, kb), "untouched buttons stay on defaults")
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("bindings", "pad_a/keyboard", PackedStringArray(["key:%d" % KEY_U, "joy_button:1", "bogus", "key:-4"]))
	cfg.set_value("bindings", "pad_nothing/keyboard", PackedStringArray(["key:%d" % KEY_U]))
	cfg.set_value("settings", "joypad_layout", "SOMETHING")
	cfg.save(path)
	check(c.load_user(), "reloaded")
	check_eq(_codes(c.events(TPad.A, kb)), PackedStringArray(["key:%d" % KEY_U]), "invalid entries skipped")
	check_eq(c.joypad_layout, TInputBindings.NINTENDO, "unknown layout falls back")
	DirAccess.remove_absolute(path)
	TInputBindings.shared().ensure_actions()


func _check_project_defaults() -> void:
	var setting: String = "input/pad_y"
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_MISC1
	ProjectSettings.set_setting(setting, {"deadzone": 0.4, "events": [_key(KEY_P, false), button]})
	var b: TInputBindings = TInputBindings.new()
	b.ensure_actions()
	check_eq(_codes(b.events(TPad.Y, TInputBindings.KEYBOARD)), PackedStringArray(["key:%d" % KEY_P]), "project keyboard default")
	check_eq(_codes(b.default_events(TPad.Y, TInputBindings.JOYPAD)), PackedStringArray(["joy_button:15"]), "project gamepad default")
	check(is_equal_approx(InputMap.action_get_deadzone(&"pad_y"), 0.4), "project deadzone")
	ProjectSettings.set_setting(setting, null)
	TInputBindings.shared().ensure_actions()
	check(InputMap.event_is_action(_key(KEY_V), &"pad_y"), "shared bindings restored")


func _check_event_text() -> void:
	check_eq(TInputBindings.event_text(_key(KEY_Z)), "Z", "key text")
	check_eq(TInputBindings.event_text(_key(KEY_ENTER)), "Enter", "enter text")
	check_eq(TInputBindings.event_text(_key(KEY_UP)), "↑", "arrow text")
	var jb: InputEventJoypadButton = InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	check_eq(TInputBindings.event_text(jb), "Joypad A/Cross/B", "joypad button text")
	jb.button_index = JOY_BUTTON_DPAD_LEFT
	check_eq(TInputBindings.event_text(jb), "D-pad ←", "d-pad text")
	var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_Y
	jm.axis_value = -1.0
	check_eq(TInputBindings.event_text(jm), "Left stick ↑", "stick text")
	jm.axis = JOY_AXIS_TRIGGER_LEFT
	jm.axis_value = 1.0
	check_eq(TInputBindings.event_text(jm), "Joypad LT/L2/ZL", "trigger text")
	TranslationServer.set_locale("es")
	check_eq(TInputBindings.event_text(jm), "Mando LT/L2/ZL", "event text translated")
	TranslationServer.set_locale("en")
	var mb: InputEventMouseButton = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_RIGHT
	check_eq(TInputBindings.event_text(mb), "Right click", "mouse text")
	check_eq(TInputBindings.event_text(null), "", "no event")


func _check_game_input() -> void:
	TGameInput.reload()
	check_eq(TGameInput.buttons(&"interact"), PackedInt32Array([TPad.A]), "interact on A")
	check_eq(TGameInput.buttons(&"cancel"), PackedInt32Array([TPad.B]), "cancel on B")
	check_eq(TGameInput.buttons(&"run"), PackedInt32Array([TPad.B]), "run on B")
	check_eq(TGameInput.buttons(&"menu"), PackedInt32Array([TPad.X]), "menu on X")
	check_eq(TGameInput.buttons(&"pause"), PackedInt32Array([TPad.PLUS]), "pause on plus")
	check_eq(TGameInput.buttons(&"multiplayer_menu"), PackedInt32Array([TPad.MINUS]), "multiplayer menu on minus")
	check_eq(TGameInput.buttons(&"move_up"), PackedInt32Array([TPad.DPAD_UP, TPad.LSTICK_UP]), "move up on d-pad and stick")
	check_eq(TGameInput.buttons(&"nothing"), PackedInt32Array(), "unknown action")
	check(not TGameInput.is_pressed(&"nothing"), "unknown action never pressed")
	var names: PackedStringArray = TGameInput.actions()
	for n: String in ["move_up", "move_down", "move_left", "move_right", "interact", "cancel", "run", "menu", "pause", "multiplayer_menu"]:
		check(names.has(n), "built-in action %s" % n)
	var path: String = TGameInput.SETTING_PREFIX + "interact"
	ProjectSettings.set_setting(path, ["X", "pad_y", 0, "nonsense"])
	ProjectSettings.set_setting(TGameInput.SETTING_PREFIX + "dash", PackedStringArray(["R", "ZR"]))
	TGameInput.reload()
	check_eq(TGameInput.buttons(&"interact"), PackedInt32Array([TPad.X, TPad.Y, TPad.A]), "project override")
	check_eq(TGameInput.buttons(&"dash"), PackedInt32Array([TPad.R, TPad.ZR]), "project-only action")
	check(TGameInput.actions().has("dash"), "project-only action listed")
	TGameInput.register(&"jump", PackedInt32Array([TPad.Y, TPad.Y, 77]))
	check_eq(TGameInput.buttons(&"jump"), PackedInt32Array([TPad.Y]), "registered action")
	check_eq(TGameInput.default_buttons(&"jump"), PackedInt32Array([TPad.Y]), "registered default")
	check(TGameInput.actions().has("jump"), "registered action listed")
	ProjectSettings.set_setting(TGameInput.SETTING_PREFIX + "jump", ["L"])
	TGameInput.reload()
	check_eq(TGameInput.buttons(&"jump"), PackedInt32Array([TPad.L]), "project overrides a registered action")
	for p: String in [path, TGameInput.SETTING_PREFIX + "dash", TGameInput.SETTING_PREFIX + "jump"]:
		ProjectSettings.set_setting(p, null)
	TGameInput.reload()
	check_eq(TGameInput.buttons(&"interact"), PackedInt32Array([TPad.A]), "default after removing the override")
	check(not TGameInput.actions().has("dash"), "project-only action removed")


func _check_template() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load(TEMPLATE_PATH), OK, "template project loads")
	var fresh: TInputBindings = TInputBindings.new()
	for id: int in TPad.COUNT:
		var key: String = String(TPad.action(id))
		check(cfg.has_section_key("input", key), "template defines %s" % key)
		var data: Dictionary = cfg.get_value("input", key, {})
		var kb: PackedStringArray = PackedStringArray()
		var joy: PackedStringArray = PackedStringArray()
		for e: InputEvent in data.get("events", []):
			if TInputBindings.kind_of(e) == TInputBindings.KEYBOARD:
				kb.append(TInputBindings.encode(e))
			else:
				joy.append(TInputBindings.encode(e))
		check_eq(kb, _codes(fresh.default_events(id, TInputBindings.KEYBOARD)), "template keys of %s" % key)
		check_eq(joy, _codes(fresh.default_events(id, TInputBindings.JOYPAD)), "template gamepad of %s" % key)
		check(is_equal_approx(float(data.get("deadzone", 0.0)), fresh._deadzones[id]), "template deadzone of %s" % key)
	for old: String in ["move_up", "run", "interact", "multiplayer_menu"]:
		check(not cfg.has_section_key("input", old), "template has no %s action" % old)


func _flush() -> void:
	Input.flush_buffered_events()


func _parse(e: InputEvent) -> void:
	Input.parse_input_event(e)
	_flush()


func _touch(index: int, p: Vector2, pressed: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.position = p
	e.pressed = pressed
	root.push_input(e, true)
	_flush()


func _emulated_click(p: Vector2, pressed: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	e.position = p
	e.global_position = p
	root.push_input(e, true)
	_flush()


func _drag(index: int, p: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = p
	root.push_input(e, true)
	_flush()


func _check_touch_pad() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.show_without_touchscreen = true
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pad)
	await process_frame
	check(pad.visible and pad.size.x > 0.0, "pad visible with a size")
	for id: int in [TPad.A, TPad.B, TPad.X, TPad.PLUS, TPad.MINUS, TPad.DPAD_UP, TPad.DPAD_RIGHT]:
		check(pad.button_position(id) != Vector2.INF, "%s shown by default" % TPad.action(id))
	for id: int in [TPad.Y, TPad.L, TPad.ZR, TPad.LSTICK_UP, TPad.RSTICK_CLICK]:
		check(pad.button_position(id) == Vector2.INF, "%s hidden by default" % TPad.action(id))
	var rect: Rect2 = Rect2(Vector2.ZERO, pad.size)
	for id: int in TPad.COUNT:
		var p: Vector2 = pad.button_position(id)
		check(p == Vector2.INF or rect.has_point(p), "%s inside the screen" % TPad.action(id))

	var key: InputEventKey = TInputBindings.shared().events(TPad.A, TInputBindings.KEYBOARD)[0].duplicate()
	key.pressed = true
	_parse(key)
	check(Input.is_action_pressed(&"pad_a"), "key presses pad_a")
	check(TGameInput.is_pressed(&"interact") and TGameInput.is_just_pressed(&"interact"), "key interacts")
	var released_key: InputEventKey = key.duplicate()
	released_key.pressed = false
	_parse(released_key)
	check(not Input.is_action_pressed(&"pad_a"), "key release")
	check(TGameInput.is_just_released(&"interact"), "key just released")

	_touch(0, pad.button_position(TPad.A), true)
	check(pad.is_held(TPad.A), "touch holds A")
	check(Input.is_action_pressed(&"pad_a"), "touch presses pad_a like the key")
	check(TGameInput.is_pressed(&"interact") and TGameInput.is_just_pressed(&"interact"), "touch interacts")
	check(is_equal_approx(Input.get_action_strength(&"pad_a"), 1.0), "full strength")
	_touch(1, pad.button_position(TPad.DPAD_RIGHT), true)
	check(Input.is_action_pressed(&"pad_dpad_right") and TGameInput.is_pressed(&"move_right"), "second finger on the d-pad")
	check(Input.is_action_pressed(&"pad_a"), "first finger still holds A")
	_drag(1, pad.button_position(TPad.DPAD_UP))
	check(Input.is_action_pressed(&"pad_dpad_up") and not Input.is_action_pressed(&"pad_dpad_right"), "drag changes direction")
	_touch(0, pad.button_position(TPad.A), false)
	check(not Input.is_action_pressed(&"pad_a") and not pad.is_held(TPad.A), "lifting the first finger releases A")
	check(TGameInput.is_just_released(&"interact"), "touch release is a just release")
	check(Input.is_action_pressed(&"pad_dpad_up"), "the other finger keeps the d-pad")
	_touch(1, pad.button_position(TPad.DPAD_UP), false)
	check(not Input.is_action_pressed(&"pad_dpad_up") and not TGameInput.is_pressed(&"move_up"), "d-pad released")
	_touch(2, Vector2(pad.size.x * 0.5, 4.0), true)
	for id: int in TPad.COUNT:
		check(not Input.is_action_pressed(TPad.action(id)), "touch on empty space presses nothing (%s)" % TPad.action(id))
	_touch(2, Vector2(pad.size.x * 0.5, 4.0), false)

	var stick_bits: int = 0xF << TPad.LSTICK_UP
	pad.visible_buttons = (TesseraTouchPad.DEFAULT_BUTTONS & ~(0xF << TPad.DPAD_UP)) | stick_bits
	check(pad.button_position(TPad.DPAD_UP) == Vector2.INF, "d-pad hidden")
	var right: Vector2 = pad.button_position(TPad.LSTICK_RIGHT)
	check(right != Vector2.INF, "left stick shown")
	var center: Vector2 = right - Vector2(pad.stick_radius * pad.unit() * 0.8, 0.0)
	_touch(3, center, true)
	check(not Input.is_action_pressed(&"pad_lstick_right"), "stick at rest")
	_drag(3, center + Vector2(pad.stick_radius * pad.unit(), 0.0))
	check(Input.is_action_pressed(&"pad_lstick_right") and TGameInput.is_pressed(&"move_right"), "stick pushed right")
	check(is_equal_approx(Input.get_action_strength(&"pad_lstick_right"), 1.0), "stick full strength")
	_drag(3, center + Vector2(pad.stick_radius * pad.unit() * 0.75, 0.0))
	var touch_strength: float = Input.get_action_strength(&"pad_lstick_right")
	check(absf(touch_strength - 0.5) < 0.04, "stick strength past the deadzone (%f)" % touch_strength)
	_drag(3, center + Vector2(pad.stick_radius * pad.unit() * 0.3, 0.0))
	check(not Input.is_action_pressed(&"pad_lstick_right"), "inside the deadzone counts as released")
	_drag(3, center + Vector2(0.0, -pad.stick_radius * pad.unit() * 2.0))
	check(Input.is_action_pressed(&"pad_lstick_up") and TGameInput.is_pressed(&"move_up"), "stick up")
	_touch(3, center, false)
	check(not Input.is_action_pressed(&"pad_lstick_up"), "stick released")
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = 0.75
	_parse(motion)
	var joy_strength: float = Input.get_action_strength(&"pad_lstick_right")
	check(absf(joy_strength - touch_strength) < 0.04, "touch stick matches a gamepad stick (%f, %f)" % [touch_strength, joy_strength])
	var rest: InputEventJoypadMotion = InputEventJoypadMotion.new()
	rest.axis = JOY_AXIS_LEFT_X
	rest.axis_value = 0.0
	_parse(rest)

	_touch(4, pad.button_position(TPad.B), true)
	check(Input.is_action_pressed(&"pad_b") and TGameInput.is_pressed(&"run"), "B held for running")
	pad.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_flush()
	check(not Input.is_action_pressed(&"pad_b") and not pad.is_held(TPad.B), "focus loss releases")
	_touch(4, pad.button_position(TPad.B), false)
	_touch(5, pad.button_position(TPad.X), true)
	check(Input.is_action_pressed(&"pad_x"), "X held")
	pad.visible = false
	_flush()
	check(not Input.is_action_pressed(&"pad_x"), "hiding the pad releases")
	layer.queue_free()
	await process_frame


func _check_touch_scale() -> void:
	ProjectSettings.set_setting(TesseraTouchPad.VISIBLE_SETTING, (1 << TPad.A) | (1 << TPad.Y) | (0xF << TPad.DPAD_UP))
	var from_project: TesseraTouchPad = TesseraTouchPad.new()
	check_eq(from_project.visible_buttons, (1 << TPad.A) | (1 << TPad.Y) | (0xF << TPad.DPAD_UP), "the pad reads the project's visible buttons")
	from_project.free()
	ProjectSettings.set_setting(TesseraTouchPad.VISIBLE_SETTING, PackedStringArray(["B", "X"]))
	var from_labels: TesseraTouchPad = TesseraTouchPad.new()
	check_eq(from_labels.visible_buttons, (1 << TPad.B) | (1 << TPad.X), "button lists work too")
	from_labels.free()
	ProjectSettings.set_setting(TesseraTouchPad.VISIBLE_SETTING, null)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.show_without_touchscreen = true
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pad)
	await process_frame
	check_eq(pad.visible_buttons, TesseraTouchPad.DEFAULT_BUTTONS, "built-in buttons without a project setting")
	var a: Vector2 = pad.button_position(TPad.A)
	var corner: Vector2 = Vector2(pad.size)
	pad.set_size_preset(2)
	check(is_equal_approx(pad.touch_scale, TesseraTouchPad.SIZE_SCALES[2]), "size preset sets the scale")
	check(is_equal_approx(pad.button_radius, 24.0), "radii stay as exported")
	var a_large: Vector2 = pad.button_position(TPad.A)
	check(a_large.distance_to(corner) > a.distance_to(corner) * 1.2, "a large pad sits further from the corner")
	_touch(0, a_large, true)
	check(pad.is_held(TPad.A), "the large pad maps touches")
	_touch(0, a_large, false)
	check(not Input.is_action_pressed(&"pad_a"), "released")
	pad.touch_scale = 1.0
	check(pad.button_position(TPad.A).is_equal_approx(a), "back to the medium layout")
	layer.queue_free()
	await process_frame


func _check_touch_global() -> void:
	var layer: TesseraTouchLayer = (load(TTouchControls.SCENE) as PackedScene).instantiate() as TesseraTouchLayer
	root.add_child(layer)
	await process_frame
	var pad: TesseraTouchPad = layer.pad
	check(pad.global and is_equal_approx(pad.unit(), pad.touch_scale), "global pad: sized in game pixels")
	check_eq(pad.size, root.get_visible_rect().size, "global pad: anchored to the whole game picture")
	var right: Vector2 = pad.button_position(TPad.DPAD_RIGHT)
	check(right != Vector2.INF and right.x < root.get_visible_rect().size.x * 0.5, "global pad: the d-pad on the left")
	_touch(5, right, true)
	check(pad.is_held(TPad.DPAD_RIGHT), "global pad: a touch holds right")
	root.size_changed.emit()
	await process_frame
	check(pad.is_held(TPad.DPAD_RIGHT), "global pad: a resize that changes nothing keeps it held")
	check(pad.button_position(TPad.DPAD_RIGHT).is_equal_approx(right), "global pad: and in its place")
	_touch(5, right, false)
	check(not pad.is_held(TPad.DPAD_RIGHT), "global pad: lifting the finger releases it")
	var was_visible: bool = layer.visible
	_touch(5, right, true)
	TTouchControls.hide_for(self, &"test")
	_flush()
	check(not layer.visible and not pad.is_held(TPad.DPAD_RIGHT), "hide_for: hides the pad and lets go of what it held")
	check(not Input.is_action_pressed(TPad.action(TPad.DPAD_RIGHT)), "hide_for: the direction is released")
	TTouchControls.hide_for(self, &"other")
	TTouchControls.show_for(self, &"test")
	check(not layer.visible, "show_for: stays hidden while another reason lasts")
	TTouchControls.show_for(self, &"other")
	check_eq(layer.visible, was_visible, "show_for: back once no reason is left")
	var touch_path: String = TTouchControls.config_path
	TTouchControls.config_path = OS.get_user_data_dir().path_join("test_touch_pad_mode.cfg")
	TTouchControls.forget_mode()
	TTouchControls.set_forced_mode(self, TTouchControls.MODE_HIDDEN)
	check(not TTouchControls.wanted() and not layer.visible, "forced hidden: the pad goes at once")
	TTouchControls.set_forced_mode(self, TTouchControls.MODE_SHOWN)
	check(TTouchControls.wanted() and layer.visible and pad.visible, "forced shown: the pad shows without a touch screen")
	TTouchControls.set_forced_mode(self, TTouchControls.MODE_AUTO)
	check_eq(layer.visible, was_visible, "forced mode back to auto: the device decides again")
	DirAccess.remove_absolute(TTouchControls.config_path)
	TTouchControls.config_path = touch_path
	TTouchControls.forget_mode()
	_touch(5, right, false)
	var behind: Button = Button.new()
	behind.position = Vector2.ZERO
	behind.size = root.get_visible_rect().size
	var pressed_behind: Array[bool] = [false]
	behind.button_down.connect(func() -> void: pressed_behind[0] = true)
	root.add_child(behind)
	await process_frame
	var a_spot: Vector2 = pad.button_position(TPad.A)
	_touch(0, a_spot, true)
	_emulated_click(a_spot, true)
	_emulated_click(a_spot, false)
	_touch(0, a_spot, false)
	check(not pressed_behind[0], "a touch on the pad does not press the button drawn under it (the click Godot makes from it is kept)")
	_emulated_click(Vector2(root.get_visible_rect().size.x * 0.5, 20), true)
	_emulated_click(Vector2(root.get_visible_rect().size.x * 0.5, 20), false)
	check(pressed_behind[0], "a touch away from the pad still reaches the screen")
	behind.queue_free()
	var menu: TGameScreen = TGameScreen.new()
	TGameScreens.push(self, menu, &"test_menu")
	check(not TTouchControls.shown(), "a screen hides the pad while it is open (it is touched instead)")
	var talk: TGameScreen = TGameScreen.new()
	talk.keeps_touch_pad = true
	TGameScreens.close(menu)
	await process_frame
	check(TTouchControls.shown() == TTouchControls.wanted(), "the pad comes back when the screen closes")
	TGameScreens.push(self, talk, &"test_talk")
	check(TTouchControls.shown() == TTouchControls.wanted(), "a screen with keeps_touch_pad (map messages) keeps it")
	TGameScreens.close(talk)
	await process_frame
	var message: TGameScreen = (load("res://addons/tessera_runtime/message/message_screen.tscn") as PackedScene).instantiate() as TGameScreen
	check(message != null and message.keeps_touch_pad, "the map's message screen keeps the pad")
	if message != null:
		message.free()
	layer.queue_free()
	await process_frame


func _check_safe_area() -> void:
	var game: Rect2 = Rect2(0, 0, 640, 360)
	var stretch: Transform2D = Transform2D(0.0, Vector2(2.5, 2.5), 0.0, Vector2(200, 0))
	check(TesseraTouchPad.safe_part(game, Rect2(116, 0, 1884, 900), stretch).is_equal_approx(game), "safe area: a cutout left of the game's picture takes nothing from it")
	var inside: Rect2 = TesseraTouchPad.safe_part(game, Rect2(250, 0, 1750, 900), stretch)
	check(is_equal_approx(inside.position.x, 20.0) and is_equal_approx(inside.end.x, 640.0), "safe area: a cutout over the picture counts in game pixels (%s)" % inside)
