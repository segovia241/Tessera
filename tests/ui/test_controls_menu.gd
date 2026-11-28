extends TTest

const ROWS: PackedStringArray = [
	"######",
	"#....#",
	"#....#",
	"######",
]


class Sniffer:
	extends Node

	var count: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
			count += 1


var dir: String = ""
var sniffer: Sniffer


func run() -> void:
	var english: Translation = load("res://addons/tessera_runtime/i18n/runtime.en.translation") as Translation
	check(english != null and english.get_message(&"CONTROLS_TITLE") == &"Settings", "English strings exist")
	TLocale.register_csv("res://addons/tessera_runtime/i18n/runtime.csv")
	TLocale.set_locale("en")
	dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/controls_menu")
	DirAccess.make_dir_recursive_absolute(dir)
	for f: String in ["input.cfg", "touch.cfg"]:
		DirAccess.remove_absolute(dir.path_join(f))
	var map: TesseraMap = _make_map()
	var menu: TesseraControlsMenu = map.get_node("Controls") as TesseraControlsMenu
	sniffer = Sniffer.new()
	root.add_child(sniffer)
	root.add_child(map)
	await process_frame
	await process_frame
	var pc: TPlayerController = map.get_players()[0].player_controller
	_check_open_close(menu, pc)
	_check_key_capture(menu)
	_check_conflict_and_swap(menu)
	await _check_timeout_and_cancel(menu)
	_check_joypad_capture(menu)
	_check_reset(menu)
	_check_layout(menu)
	_check_save_load(menu)
	_check_touch(menu, map)
	await _check_language(menu)
	_check_tabs_and_diagram(menu)
	await _check_screen_sizes(menu)
	menu.close()
	await _check_hd(map, menu)
	map.queue_free()
	sniffer.queue_free()
	await process_frame
	for f: String in ["input.cfg", "touch.cfg"]:
		DirAccess.remove_absolute(dir.path_join(f))


func _make_map() -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.name = "Map"
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1 if ROWS[y][x] == "#" else 0, 0))
	var actors: Node2D = Node2D.new()
	actors.name = "Actors"
	map.add_child(actors)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = false
	player.position = Vector2(24, 32)
	actors.add_child(player)
	var ui: CanvasLayer = CanvasLayer.new()
	map.add_child(ui)
	var pad: TesseraTouchPad = TesseraTouchPad.new()
	pad.name = "TouchPad"
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(pad)
	var bindings: TInputBindings = TInputBindings.new()
	bindings.user_path = dir.path_join("input.cfg")
	var menu: TesseraControlsMenu = TesseraControlsMenu.new()
	menu.name = "Controls"
	menu.bindings = bindings
	menu.touch_config_path = dir.path_join("touch.cfg")
	map.add_child(menu)
	return map


func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	return ev


func _joy_button(index: JoyButton) -> InputEventJoypadButton:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.button_index = index
	ev.pressed = true
	return ev


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	return ev


func _action(name: StringName) -> InputEventAction:
	var ev: InputEventAction = InputEventAction.new()
	ev.action = name
	ev.pressed = true
	return ev


func _code(e: InputEvent) -> String:
	return TInputBindings.encode(e) if e != null else ""


func _check_open_close(menu: TesseraControlsMenu, pc: TPlayerController) -> void:
	check(not menu.is_open() and menu.open_button.visible, "menu starts closed with its corner button")
	check_eq(menu.root_control.mouse_filter, Control.MOUSE_FILTER_IGNORE, "closed menu lets input through")
	check_eq(menu.open_button.focus_mode, Control.FOCUS_NONE, "corner button never takes focus")
	menu.open_button.pressed.emit()
	check(menu.is_open(), "corner button opens the menu")
	check(pc.is_locked_by(menu), "player locked while open")
	check_eq(root.gui_get_focus_owner(), menu.slot_buttons[TPad.A * 2], "first slot focused for keyboard and gamepad")
	root.push_input(_action(&"ui_cancel"))
	check(not menu.is_open(), "one Escape closes")
	check(not pc.is_locked(), "player unlocked after closing")
	check(root.gui_get_focus_owner() == null, "focus released after closing")
	check_eq(TGameInput.buttons(menu.toggle_action), PackedInt32Array([TPad.PLUS]), "pause is the plus button")
	root.push_input(_action(TPad.action(TPad.PLUS)))
	check(menu.is_open(), "the pause action opens the menu")
	var cutscene: RefCounted = RefCounted.new()
	pc.lock(cutscene)
	root.push_input(_action(TPad.action(TPad.PLUS)))
	check(not menu.is_open(), "the pause action closes the menu")
	check(pc.is_locked_by(cutscene) and not pc.is_locked_by(menu), "other locks are kept")
	pc.unlock(cutscene)
	menu.open()


func _check_key_capture(menu: TesseraControlsMenu) -> void:
	menu.select_tab(TesseraControlsMenu.Tab.KEYBOARD)
	menu.slot_buttons[TPad.Y * 2 + 1].pressed.emit()
	check(menu.is_capturing() and menu.prompt.visible, "tapping a slot starts capture")
	var before: int = sniffer.count
	root.push_input(_key(KEY_P, false))
	check(menu.is_capturing(), "key releases are ignored")
	root.push_input(_key(KEY_P))
	check(not menu.is_capturing() and not menu.prompt.visible, "a key press ends capture")
	check_eq(_code(menu.slot_event(TPad.Y, 1)), "key:%d" % KEY_P, "the key goes into the second slot")
	check_eq(menu.slot_text(TPad.Y, 1), menu.short_text(TInputBindings.event_text(menu.slot_event(TPad.Y, 1))), "slot shows the key name")
	check_eq(sniffer.count, before, "captured keys never reach the game")
	check(InputMap.action_has_event(TPad.action(TPad.Y), _key(KEY_P)), "the input map follows at once")


func _check_conflict_and_swap(menu: TesseraControlsMenu) -> void:
	var a_old: String = _code(menu.slot_event(TPad.A, 0))
	var z: InputEvent = menu.slot_event(TPad.B, 0)
	check_eq(_code(z), "key:%d" % KEY_Z, "B starts on Z")
	var before: int = sniffer.count
	menu.start_capture(TPad.A, 0)
	root.push_input(_key(KEY_Z))
	check(menu.is_confirming() and menu.prompt_confirm.visible, "a used key asks before swapping")
	check_eq(menu.pending_conflicts(), PackedInt32Array([TPad.B]), "the conflict names B")
	check_eq(_code(menu.slot_event(TPad.A, 0)), a_old, "nothing changes before confirming")
	check_eq(root.gui_get_focus_owner(), menu.prompt_confirm, "swap focused")
	root.push_input(_action(&"ui_cancel"))
	check(not menu.is_confirming() and menu.is_open(), "Escape cancels the prompt, not the menu")
	check_eq(_code(menu.slot_event(TPad.A, 0)), a_old, "cancel keeps the bindings")
	menu.start_capture(TPad.A, 0)
	root.push_input(_key(KEY_Z))
	menu.prompt_confirm.pressed.emit()
	check_eq(_code(menu.slot_event(TPad.A, 0)), "key:%d" % KEY_Z, "A takes Z")
	check_eq(_code(menu.slot_event(TPad.B, 0)), a_old, "B takes A's old key")
	check(menu.bindings.conflicts(_key(KEY_Z)).size() == 1, "Z is used once")
	check_eq(sniffer.count, before, "keys pressed in the prompt never reach the game")
	menu.start_capture(TPad.A, 1)
	root.push_input(_key(KEY_Z))
	check(not menu.is_confirming(), "moving a key within one button needs no prompt")
	check_eq(_code(menu.slot_event(TPad.A, 1)), "key:%d" % KEY_Z, "Z moves to the second slot")
	check(_code(menu.slot_event(TPad.A, 0)) != "key:%d" % KEY_Z, "and leaves the first slot")


func _check_timeout_and_cancel(menu: TesseraControlsMenu) -> void:
	var y1: String = _code(menu.slot_event(TPad.Y, 1))
	menu.start_capture(TPad.Y, 1)
	root.push_input(_key(KEY_ESCAPE))
	check(not menu.is_capturing() and menu.is_open(), "Escape cancels capture and keeps the menu open")
	check_eq(_code(menu.slot_event(TPad.Y, 1)), y1, "cancel keeps the binding")
	menu.start_capture(TPad.Y, 1)
	menu.prompt_cancel.pressed.emit()
	check(not menu.is_capturing(), "the cancel button stops capture")
	menu.start_capture(TPad.Y, 1)
	await create_timer(TesseraControlsMenu.CAPTURE_SECONDS + 0.3).timeout
	check(not menu.is_capturing(), "capture times out")
	check(menu.status_label.visible, "the timeout is reported")


func _check_joypad_capture(menu: TesseraControlsMenu) -> void:
	menu.select_tab(TesseraControlsMenu.Tab.GAMEPAD)
	check_eq(menu.kind(), TInputBindings.JOYPAD, "gamepad tab edits gamepad inputs")
	menu.start_capture(TPad.L, 1)
	root.push_input(_key(KEY_K))
	check(menu.is_capturing(), "keys are ignored while capturing gamepad inputs")
	root.push_input(_joy_axis(JOY_AXIS_RIGHT_X, 0.3))
	check(menu.is_capturing(), "small stick moves are ignored")
	root.push_input(_joy_button(JOY_BUTTON_MISC1))
	check_eq(_code(menu.slot_event(TPad.L, 1)), "joy_button:%d" % JOY_BUTTON_MISC1, "joypad button captured")
	menu.start_capture(TPad.DPAD_UP, 1)
	root.push_input(_joy_axis(JOY_AXIS_RIGHT_X, -0.9))
	check(menu.is_confirming(), "a used stick direction asks first")
	check_eq(menu.pending_conflicts(), PackedInt32Array([TPad.RSTICK_LEFT]), "the conflict names the right stick")
	menu.confirm_swap()
	check_eq(_code(menu.slot_event(TPad.DPAD_UP, 1)), "joy_axis:%d:-" % JOY_AXIS_RIGHT_X, "stick direction captured")
	check(menu.slot_event(TPad.RSTICK_LEFT, 0) == null, "the other button loses it when there was nothing to swap")
	menu.start_capture(TPad.ZL, 0)
	root.push_input(_key(KEY_ESCAPE))
	check(not menu.is_capturing(), "Escape cancels gamepad capture")


func _check_reset(menu: TesseraControlsMenu) -> void:
	var b: TInputBindings = menu.bindings
	menu.slot_buttons[TPad.DPAD_UP * 2].grab_focus()
	check_eq(menu.selected_id, TPad.DPAD_UP, "focusing a row selects its button")
	menu.reset_button.pressed.emit()
	check(not b.is_overridden(TPad.DPAD_UP, TInputBindings.JOYPAD), "reset brings the button back")
	check_eq(_code(b.events(TPad.DPAD_UP, TInputBindings.JOYPAD)[0]), _code(b.default_events(TPad.DPAD_UP, TInputBindings.JOYPAD)[0]), "reset uses the default")
	check(b.is_overridden(TPad.A, TInputBindings.KEYBOARD), "other buttons keep their changes")
	menu.reset_all_button.pressed.emit()
	for id: int in TPad.COUNT:
		for k: int in [TInputBindings.KEYBOARD, TInputBindings.JOYPAD]:
			if b.is_overridden(id, k):
				check(false, "reset all clears %s" % TPad.label(id))
	check_eq(_code(b.events(TPad.B, TInputBindings.KEYBOARD)[0]), "key:%d" % KEY_Z, "B is on Z again")


func _check_layout(menu: TesseraControlsMenu) -> void:
	var b: TInputBindings = menu.bindings
	check_eq(b.joypad_layout, TInputBindings.NINTENDO, "Nintendo layout by default")
	check(menu.layout_button.visible, "layout toggle on the gamepad tab")
	var nintendo_text: String = menu.layout_button.text
	menu.layout_button.pressed.emit()
	check_eq(b.joypad_layout, TInputBindings.POSITIONAL_XBOX, "toggle switches to Xbox-style")
	check(menu.layout_button.text != nintendo_text, "toggle label follows")
	check_eq(_code(menu.slot_event(TPad.A, 0)), "joy_button:%d" % JOY_BUTTON_A, "A sits on the bottom face button")


func _check_save_load(menu: TesseraControlsMenu) -> void:
	menu.select_tab(TesseraControlsMenu.Tab.KEYBOARD)
	menu.start_capture(TPad.X, 1)
	root.push_input(_key(KEY_O))
	check(FileAccess.file_exists(menu.bindings.user_path), "changes saved at once")
	var other: TInputBindings = TInputBindings.new()
	other.user_path = menu.bindings.user_path
	check(other.load_user(), "saved file loads")
	check_eq(_code(other.events(TPad.X, TInputBindings.KEYBOARD)[1]), "key:%d" % KEY_O, "binding survives a reload")
	check_eq(other.joypad_layout, TInputBindings.POSITIONAL_XBOX, "layout survives a reload")
	menu.set_joypad_layout(TInputBindings.NINTENDO)
	menu.reset_all()
	other.load_user()
	check(not other.is_overridden(TPad.X, TInputBindings.KEYBOARD), "reset all is saved too")


func _check_touch(menu: TesseraControlsMenu, map: TesseraMap) -> void:
	var pad: TesseraTouchPad = TTouchControls.pad(map.get_tree()) if TTouchControls.wanted() else map.find_child("TouchPad", true, false) as TesseraTouchPad
	check(pad != null and menu.touch_pad == pad, "menu finds the touch pad (the game's one on a touch screen)")
	var base: float = pad.button_radius
	menu.select_tab(TesseraControlsMenu.Tab.OPTIONS)
	check(menu.options_box.visible and not menu.diagram.is_visible_in_tree(), "options tab shows the touch options")
	menu.touch_mode_buttons[TesseraControlsMenu.TouchMode.ALWAYS].pressed.emit()
	check(pad.visible, "always shows the pad")
	menu.touch_mode_buttons[TesseraControlsMenu.TouchMode.NEVER].pressed.emit()
	check(not pad.visible, "never hides the pad")
	var a_before: Vector2 = pad.button_position(TPad.A)
	menu.touch_size_buttons[2].pressed.emit()
	check(is_equal_approx(pad.touch_scale, TesseraTouchPad.SIZE_SCALES[2]), "large size sets the pad scale")
	check(is_equal_approx(pad.button_radius, base), "the menu no longer rewrites the pad radii")
	check(pad.button_position(TPad.A) != a_before, "the pad relayouts with the new scale")
	menu.touch_size_buttons[0].pressed.emit()
	check(is_equal_approx(pad.touch_scale, TesseraTouchPad.SIZE_SCALES[0]), "sizes do not compound")
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load(menu.touch_config_path), OK, "touch options saved")
	check_eq(int(cfg.get_value("touch", "mode", -1)), TesseraControlsMenu.TouchMode.NEVER, "mode saved")
	check_eq(int(cfg.get_value("touch", "size", -1)), 0, "size saved")
	menu.touch_mode = TesseraControlsMenu.TouchMode.AUTO
	menu.touch_size = 1
	menu.load_touch_settings()
	check(menu.touch_mode == TesseraControlsMenu.TouchMode.NEVER and menu.touch_size == 0, "touch options load back")
	menu.set_touch_mode(TesseraControlsMenu.TouchMode.AUTO)
	menu.set_touch_size(1)


func _check_language(menu: TesseraControlsMenu) -> void:
	menu.select_tab(TesseraControlsMenu.Tab.OPTIONS)
	check(menu.language_codes.size() >= 3 and menu.language_codes[0] == TLocale.SYSTEM, "language list starts with the system language")
	check(menu.language_codes.has("en") and menu.language_codes.has("es"), "English and Spanish listed: %s" % ", ".join(menu.language_codes))
	var es: int = menu.language_codes.find("es")
	if es < 0:
		return
	check_eq(menu.language_buttons[es].text, TLocale.language_name("es"), "languages use their own names")
	menu.language_buttons[es].pressed.emit()
	await process_frame
	check_eq(TLocale.current(), "es", "the selector calls TLocale")
	check(TranslationServer.get_locale().begins_with("es"), "Spanish is active")
	check_eq(menu.close_button.text, "Cerrar", "the menu retranslates at once")
	check_eq(menu.tab_buttons[TesseraControlsMenu.Tab.OPTIONS].text, "Opciones", "tabs retranslate")
	check(menu.language_buttons[es].button_pressed, "the chosen language is marked")
	var cfg: ConfigFile = ConfigFile.new()
	check(cfg.load(TLocale.user_path) == OK and cfg.get_value("locale", "code", "") == "es", "the choice is saved by TLocale")
	menu.language_buttons[0].pressed.emit()
	check_eq(TLocale.current(), TLocale.SYSTEM, "system language can be chosen again")
	TLocale.set_locale("en")
	menu.retranslate()
	check_eq(menu.close_button.text, "Close", "back to English")


func _check_hd(map: TesseraMap, menu: TesseraControlsMenu) -> void:
	var previous_size: Vector2i = root.size
	root.size = Vector2i(1920, 1080)
	current_scene = map
	var view: TesseraWorldView = TesseraWorldView.attach(map)
	check(view != null, "HD view attaches to the current map")
	if view == null:
		return
	view.device_scale_override = 2.0
	view.base_size = Vector2i(256, 192)
	view.relayout()
	await process_frame
	await process_frame
	check_eq(view.viewport.size, Vector2i(256, 192), "the world keeps its base resolution")
	check_eq(view.world_scale, 5, "the world scales by a whole number")
	check_eq(view.world_rect, Rect2i(320, 60, 1280, 960), "the world is centered in landscape")
	check_eq(root.get_visible_rect().size, Vector2(960, 540), "the UI root is the window in dp")
	check(TesseraWorldView.is_hd(menu), "menus know they are HD")
	check(is_equal_approx(menu.metrics.dp, 1.0), "HD menus are sized in dp (%f)" % menu.metrics.dp)
	check_eq(menu.metrics.font_size, 16, "HD text is 16 dp")
	check_eq(menu.root_control.size, Vector2(960, 540), "the menu covers the whole window")
	menu.open()
	await process_frame
	await process_frame
	var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var issues: PackedStringArray = TUiFit.problems(menu.overlay, screen)
	check(issues.is_empty(), "HD: nothing cut or outside: %s" % "; ".join(issues))
	for b: Button in [menu.close_button, menu.slot_buttons[0], menu.tab_buttons[0]]:
		check(b.size.y >= 48.0, "HD: touch target is 48 dp")
	menu.close()
	root.size = Vector2i(1080, 1920)
	await process_frame
	check_eq(view.world_scale, 4, "portrait scale")
	check_eq(view.world_rect.position.y, 0, "portrait keeps the world at the top")
	ProjectSettings.set_setting(TesseraWorldView.SETTING, TesseraWorldView.PIXEL)
	check(not TesseraWorldView.can_attach(map), "pixel mode never attaches")
	ProjectSettings.set_setting(TesseraWorldView.SETTING, null)
	TesseraWorldView.detach(map)
	await process_frame
	check(TesseraWorldView.active(self) == null, "detach removes the view")
	check(not TesseraWorldView.is_hd(menu), "menus are back in pixel mode")
	check_eq(map.visibility_layer, 1, "the map's visibility layer is restored")
	current_scene = null
	root.size = previous_size


func _check_tabs_and_diagram(menu: TesseraControlsMenu) -> void:
	menu.select_tab(TesseraControlsMenu.Tab.KEYBOARD)
	root.push_input(_action(TPad.action(TPad.R)))
	check_eq(menu.current_tab, TesseraControlsMenu.Tab.GAMEPAD, "R moves to the next tab")
	root.push_input(_action(TPad.action(TPad.L)))
	check_eq(menu.current_tab, TesseraControlsMenu.Tab.KEYBOARD, "L moves back")
	check(menu.tab_buttons[0].button_pressed and not menu.tab_buttons[1].button_pressed and not menu.tab_buttons[2].button_pressed, "only the current tab is marked")
	var d: TControllerDiagram = menu.diagram
	for id: int in [TPad.A, TPad.ZR, TPad.DPAD_LEFT, TPad.PLUS, TPad.LSTICK_CLICK]:
		check_eq(d.button_at(d.button_center(id)), id, "diagram hit test finds %s" % TPad.label(id))
	d.button_tapped.emit(TPad.X)
	check_eq(root.gui_get_focus_owner(), menu.slot_buttons[TPad.X * 2], "tapping the diagram focuses that row")
	check_eq(d.highlighted, TPad.X, "diagram highlights the selected button")


func _check_screen_sizes(_menu: TesseraControlsMenu) -> void:
	for s: Vector2i in [Vector2i(256, 192), Vector2i(144, 256), Vector2i(1280, 720)]:
		var vp: SubViewport = SubViewport.new()
		vp.size = s
		root.add_child(vp)
		var bindings: TInputBindings = TInputBindings.new()
		bindings.user_path = dir.path_join("input.cfg")
		var menu: TesseraControlsMenu = TesseraControlsMenu.new()
		menu.bindings = bindings
		menu.touch_config_path = dir.path_join("touch.cfg")
		vp.add_child(menu)
		await process_frame
		menu.open()
		await process_frame
		await process_frame
		var tag: String = "%dx%d" % [s.x, s.y]
		var r: Rect2 = Rect2(Vector2.ZERO, Vector2(s)).grow(0.5)
		check(r.encloses(menu.close_button.get_global_rect()), "%s: close button on screen" % tag)
		check(r.encloses(menu.reset_all_button.get_global_rect()), "%s: footer on screen" % tag)
		check(menu.list_scroll.size.y >= menu.metrics.touch * 2, "%s: list has room" % tag)
		check(menu.diagram.size.x > 0.0 and menu.diagram.size.y > 0.0, "%s: diagram drawn" % tag)
		for b: Button in [menu.close_button, menu.slot_buttons[0], menu.tab_buttons[0], menu.reset_all_button]:
			check(b.size.y >= menu.metrics.touch, "%s: touch target height" % tag)
		for tab: int in [TesseraControlsMenu.Tab.KEYBOARD, TesseraControlsMenu.Tab.GAMEPAD, TesseraControlsMenu.Tab.OPTIONS]:
			menu.select_tab(tab)
			await process_frame
			var issues: PackedStringArray = TUiFit.problems(menu.overlay, Rect2(Vector2.ZERO, Vector2(s)))
			check(issues.is_empty(), "%s tab %d: nothing cut or outside: %s" % [tag, tab, "; ".join(issues)])
		menu.select_tab(TesseraControlsMenu.Tab.KEYBOARD)
		check_eq(menu._body.vertical, s.x <= s.y, "%s: diagram beside the list in landscape" % tag)
		menu.close()
		vp.queue_free()
		await process_frame
