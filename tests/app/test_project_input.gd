extends TTest

const EXTRA_SECTION: String = "custom_section"


func run() -> void:
	var own_project: PackedByteArray = FileAccess.get_file_as_bytes("res://project.godot")
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/project_input")
	TProjectService.delete_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var file: String = TProjectInput.file_of(dir)
	_make_fixture(file)
	var original: ConfigFile = ConfigFile.new()
	check_eq(original.load(file), OK, "fixture loads")
	_check_load(dir)
	_check_round_trip(dir, file, original)
	_check_validation(dir, file)
	_check_missing(dir)
	await _check_screen(dir, file)
	TProjectService.delete_dir(dir)
	check(FileAccess.get_file_as_bytes("res://project.godot") == own_project, "the app never rewrites its own project.godot")


func _make_fixture(file: String) -> void:
	var text: String = FileAccess.get_file_as_string("res://templates/game_base/project.godot")
	check(not text.is_empty(), "template project.godot readable")
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.parse(text), OK, "template parses")
	cfg.set_value(EXTRA_SECTION, "answer", 42)
	cfg.set_value(EXTRA_SECTION, "list", PackedStringArray(["a", "b,c"]))
	var custom_key: InputEventKey = InputEventKey.new()
	custom_key.physical_keycode = KEY_F5
	cfg.set_value("input", "custom_action", {"deadzone": 0.4, "events": [custom_key]})
	var mouse: InputEventMouseButton = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	var a_entry: Dictionary = cfg.get_value("input", "pad_a", {"deadzone": 0.2, "events": []})
	var events: Array = (a_entry.get("events", []) as Array).duplicate()
	events.append(mouse)
	cfg.set_value("input", "pad_a", {"deadzone": a_entry.get("deadzone", 0.2), "events": events})
	if cfg.has_section_key("input", "pad_rstick_up"):
		cfg.erase_section_key("input", "pad_rstick_up")
	check_eq(cfg.save(file), OK, "fixture written")


func _code(e: InputEvent) -> String:
	return TInputBindings.encode(e) if e != null else ""


func _check_load(dir: String) -> void:
	var input: TProjectInput = TProjectInput.new()
	check_eq(input.load_project(dir), OK, "project input loads")
	check(input.is_loaded(), "loaded")
	var defaults: TInputBindings = TInputBindings.new()
	for id: int in [TPad.A, TPad.B, TPad.DPAD_UP]:
		for k: int in [TInputBindings.KEYBOARD, TInputBindings.JOYPAD]:
			var expected: Array[InputEvent] = defaults.default_events(id, k)
			if not expected.is_empty():
				check_eq(_code(input.event_at(id, k, 0)), _code(expected[0]), "%s first slot read" % TPad.label(id))
	check(input.event_at(TPad.RSTICK_UP, TInputBindings.JOYPAD, 0) != null, "missing actions fall back to built-in defaults")
	check_eq(input.game_actions.get(&"interact", PackedInt32Array()), PackedInt32Array([TPad.A]), "interact defaults to A")
	check_eq(input.game_actions.get(&"pause", PackedInt32Array()), PackedInt32Array([TPad.PLUS]), "pause defaults to +")
	check_eq(TProjectInput.mask_of(input.touch_visible), TesseraTouchPad.DEFAULT_BUTTONS, "on-screen defaults match the pad")
	check_eq(input.joypad_layout, TInputBindings.NINTENDO, "Nintendo layout by default")
	check_eq(input.render_mode, TesseraWorldView.HD, "HD menus by default")
	check(input.validate().is_empty(), "template defaults are valid: %s" % ", ".join(input.validate()))


func _check_round_trip(dir: String, file: String, original: ConfigFile) -> void:
	var input: TProjectInput = TProjectInput.new()
	input.load_project(dir)
	var p: InputEventKey = InputEventKey.new()
	p.physical_keycode = KEY_P
	input.bind(TPad.Y, TInputBindings.KEYBOARD, p, 1)
	var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	input.unbind(TPad.ZR, TInputBindings.JOYPAD, 0)
	input.bind(TPad.R, TInputBindings.JOYPAD, trigger, 1)
	input.set_action_buttons(&"interact", PackedInt32Array([TPad.A, TPad.X]))
	input.set_action_buttons(&"jump", PackedInt32Array([TPad.Y]))
	input.set_touch_visible(TPad.Y, true)
	input.set_touch_visible(TPad.MINUS, false)
	input.set_joypad_layout(TInputBindings.POSITIONAL_XBOX)
	input.set_render_mode("pixel")
	check_eq(input.save(), OK, "save works: %s" % input.last_error)
	check(not FileAccess.file_exists(file + TProjectInput.TEMP_SUFFIX), "no temporary file left")
	var again: TProjectInput = TProjectInput.new()
	check_eq(again.load_project(dir), OK, "saved file loads")
	check_eq(_code(again.event_at(TPad.Y, TInputBindings.KEYBOARD, 1)), "key:%d" % KEY_P, "key binding round trip")
	check_eq(_code(again.event_at(TPad.R, TInputBindings.JOYPAD, 1)), "joy_axis:%d:+" % JOY_AXIS_TRIGGER_RIGHT, "axis binding round trip")
	check(again.event_at(TPad.ZR, TInputBindings.JOYPAD, 0) == null, "cleared slot stays clear")
	check_eq(again.game_actions.get(&"interact", PackedInt32Array()), PackedInt32Array([TPad.A, TPad.X]), "action table round trip")
	check_eq(again.game_actions.get(&"jump", PackedInt32Array()), PackedInt32Array([TPad.Y]), "new action kept")
	check(again.touch_visible.has(TPad.Y) and not again.touch_visible.has(TPad.MINUS), "on-screen buttons round trip")
	check_eq(again.joypad_layout, TInputBindings.POSITIONAL_XBOX, "gamepad layout round trip")
	check_eq(again.render_mode, TesseraWorldView.PIXEL, "render mode round trip")
	var saved: ConfigFile = ConfigFile.new()
	check_eq(saved.load(file), OK, "saved file parses")
	check_eq(TGameInput.parse_buttons(saved.get_value("tessera", "input/game_actions/interact")), PackedInt32Array([TPad.A, TPad.X]), "action stored as a list TGameInput reads")
	check_eq(int(saved.get_value("tessera", "input/touch/visible_buttons", 0)), TProjectInput.mask_of(again.touch_visible), "on-screen buttons stored as the pad's bit mask")
	check_eq(str(saved.get_value("tessera", "input/joypad_layout", "")), "POSITIONAL_XBOX", "layout stored as TInputBindings reads it")
	check_eq(str(saved.get_value("tessera", "ui/render_mode", "")), "pixel", "render mode stored as the runtime reads it")
	var a_entry: Dictionary = saved.get_value("input", "pad_a")
	var has_mouse: bool = false
	for e: Variant in a_entry.get("events", []):
		has_mouse = has_mouse or e is InputEventMouseButton
	check(has_mouse, "other events of a pad action are kept")
	check_eq(float(saved.get_value("input", "pad_lstick_up", {}).get("deadzone", 0.0)), float(original.get_value("input", "pad_lstick_up", {"deadzone": TInputBindings.STICK_DEADZONE}).get("deadzone")), "deadzone kept")
	for section: String in original.get_sections():
		for key: String in original.get_section_keys(section):
			if section == "input" and TPad.from_action(StringName(key)) >= 0:
				continue
			if section == "tessera" and (key.begins_with("input/") or key.begins_with("ui/")):
				continue
			check(saved.has_section_key(section, key), "%s/%s kept" % [section, key])
			if saved.has_section_key(section, key):
				check(var_to_str(saved.get_value(section, key)) == var_to_str(original.get_value(section, key)), "%s/%s unchanged" % [section, key])
	var text: String = FileAccess.get_file_as_string(file)
	check(text.begins_with("config_version=5"), "config_version stays the first line")


func _check_validation(dir: String, file: String) -> void:
	var before: String = FileAccess.get_file_as_string(file)
	var input: TProjectInput = TProjectInput.new()
	input.load_project(dir)
	var z: InputEvent = input.event_at(TPad.B, TInputBindings.KEYBOARD, 0)
	input.bind(TPad.A, TInputBindings.KEYBOARD, z, 0)
	check(not input.validate().is_empty(), "the same key on two buttons is an error")
	check(input.conflicts(z, TInputBindings.KEYBOARD, TPad.A) == PackedInt32Array([TPad.B]), "conflicts names the other button")
	check_eq(input.save(), ERR_INVALID_DATA, "invalid data is not saved")
	check(not input.last_error.is_empty(), "error message set")
	check_eq(FileAccess.get_file_as_string(file), before, "file untouched after a refused save")
	var wrong: InputEventJoypadButton = InputEventJoypadButton.new()
	input.bind(TPad.X, TInputBindings.KEYBOARD, wrong, 0)
	check(input.event_at(TPad.X, TInputBindings.KEYBOARD, 0) is InputEventKey, "gamepad input refused in a keyboard slot")
	input.reset(TPad.A)
	check(input.validate().is_empty(), "reset clears the conflict")
	input.set_action_buttons(&"bad name", PackedInt32Array([TPad.A]))
	check(not input.validate().is_empty(), "invalid action names are errors")


func _check_missing(dir: String) -> void:
	var input: TProjectInput = TProjectInput.new()
	check(input.load_project(dir.path_join("nope")) != OK, "missing project fails")
	check(not input.last_error.is_empty() and not input.is_loaded(), "missing project reports an error")
	check_eq(input.save(), ERR_INVALID_DATA, "nothing to save")


func _check_screen(dir: String, file: String) -> void:
	var english: Translation = load("res://app/i18n/app.en.translation") as Translation
	if english != null:
		TranslationServer.add_translation(english)
	TranslationServer.set_locale("en")
	for size: Vector2i in [Vector2i(360, 800), Vector2i(1280, 720)]:
		var tag: String = "%dx%d" % [size.x, size.y]
		var vp: SubViewport = SubViewport.new()
		vp.size = size
		root.add_child(vp)
		var host: Control = Control.new()
		host.theme = TUi.load_theme(false)
		host.set_anchors_preset(Control.PRESET_FULL_RECT)
		host.size = Vector2(size)
		vp.add_child(host)
		var overlay: Control = Control.new()
		overlay.add_to_group(TUi.OVERLAY_GROUP)
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var screen: TProjectControlsScreen = TProjectControlsScreen.new(null, {"name": "Fixture", "path": dir})
		host.add_child(screen)
		host.add_child(overlay)
		await process_frame
		await process_frame
		check(screen.input.is_loaded(), "%s: screen loads the project" % tag)
		check(screen.save_button.disabled, "%s: nothing to save at first" % tag)
		check_eq(screen.slot_text(TPad.Y, 1), "P", "%s: slots show the saved keys" % tag)
		screen.slot_buttons[TPad.X * 2 + 1].pressed.emit()
		await process_frame
		check(screen.is_capturing() and screen.capture_dialog != null, "%s: slot opens the capture dialog" % tag)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_U
		key.pressed = true
		vp.push_input(key)
		check(not screen.is_capturing(), "%s: a key ends capture" % tag)
		check_eq(_code(screen.input.event_at(TPad.X, TInputBindings.KEYBOARD, 1)), "key:%d" % KEY_U, "%s: key captured" % tag)
		check(screen.dirty and not screen.save_button.disabled, "%s: change marks the page dirty" % tag)
		screen.show_page(1)
		check(screen.action_pickers.has(&"interact"), "%s: action pickers built" % tag)
		var picker: OptionButton = screen.action_pickers[&"interact"][1] as OptionButton
		picker.select(TPad.B + 1)
		picker.item_selected.emit(TPad.B + 1)
		check(screen.input.game_actions[&"interact"].has(TPad.B), "%s: picker edits the action" % tag)
		screen.show_page(0)
		screen.kind_tabs.selected = 1
		screen.kind_tabs.selected_changed.emit(1)
		await process_frame
		check(screen.layout_box.is_visible_in_tree(), "%s: layout choice on the gamepad tab" % tag)
		check_eq(screen.layout_tabs.selected, TInputBindings.POSITIONAL_XBOX, "%s: saved layout shown" % tag)
		screen.layout_tabs.selected = TInputBindings.NINTENDO
		screen.layout_tabs.selected_changed.emit(TInputBindings.NINTENDO)
		check_eq(screen.input.joypad_layout, TInputBindings.NINTENDO, "%s: layout edited" % tag)
		screen.kind_tabs.selected = 0
		screen.kind_tabs.selected_changed.emit(0)
		var backspace: InputEventKey = InputEventKey.new()
		backspace.physical_keycode = KEY_BACKSPACE
		screen.assign(TPad.Y, TInputBindings.KEYBOARD, 0, backspace)
		await process_frame
		var slot: Button = screen.slot_buttons[TPad.Y * 2]
		check_eq(slot.text, TInputBindings.event_text(backspace), "%s: slot shows Backspace" % tag)
		check(TUiFit.text_fits(slot), "%s: Backspace fits its slot (%d px)" % [tag, slot.size.x])
		screen.show_page(2)
		check_eq(screen.render_tabs.selected, 1, "%s: saved render mode shown" % tag)
		screen.render_tabs.selected = 0
		screen.render_tabs.selected_changed.emit(0)
		check_eq(screen.input.render_mode, TesseraWorldView.HD, "%s: render mode edited" % tag)
		screen.touch_checks[TPad.L].button_pressed = true
		check(screen.input.touch_visible.has(TPad.L), "%s: checkbox edits on-screen buttons" % tag)
		for b: Control in [screen.save_button, screen.slot_buttons[0], screen.reset_buttons[0]]:
			check(b.get_global_rect().size.y >= TTokens.TOUCH_MIN, "%s: touch target" % tag)
		check(host.get_global_rect().grow(0.5).encloses(screen.save_button.get_global_rect()), "%s: save button on screen" % tag)
		check_eq(screen.save(), OK, "%s: page saves" % tag)
		var again: TProjectInput = TProjectInput.new()
		again.load_project(dir)
		check_eq(_code(again.event_at(TPad.X, TInputBindings.KEYBOARD, 1)), "key:%d" % KEY_U, "%s: saved from the page" % tag)
		check(again.touch_visible.has(TPad.L), "%s: on-screen buttons saved from the page" % tag)
		check(again.joypad_layout == TInputBindings.NINTENDO and again.render_mode == TesseraWorldView.HD, "%s: layout and render mode saved from the page" % tag)
		again.set_joypad_layout(TInputBindings.POSITIONAL_XBOX)
		again.set_render_mode(TesseraWorldView.PIXEL)
		again.save()
		check(screen.handle_back() == false, "%s: back leaves when saved" % tag)
		vp.queue_free()
		await process_frame
