extends TTest


class Probe:
	extends TGameScreen
	var log: PackedStringArray = PackedStringArray()

	func _opened() -> void:
		log.append("opened:%s" % str(args.get("tag", "")))

	func _closing() -> void:
		log.append("closing:%s" % str(result))

	func _resumed(_child: TGameScreen, child_result: Variant) -> void:
		log.append("resumed:%s" % str(child_result))

	func _action(action_name: StringName) -> bool:
		log.append("action:%s" % action_name)
		return action_name == &"interact"


func run() -> void:
	_test_scale()
	await _test_layout()
	await _test_stack()
	_test_registry()
	_test_settings()


func _test_scale() -> void:
	var base: Vector2i = Vector2i(640, 360)
	var integer: TesseraScreenHost.ScaleMode = TesseraScreenHost.ScaleMode.INTEGER
	var fit: TesseraScreenHost.ScaleMode = TesseraScreenHost.ScaleMode.FIT
	check_eq(TesseraScreenHost.scale_for(Vector2(1280, 720), base, integer), 2.0, "scale: 2x at 1280x720")
	check_eq(TesseraScreenHost.scale_for(Vector2(1920, 1000), base, integer), 2.0, "scale: whole number in a maximized window")
	check_eq(TesseraScreenHost.scale_for(Vector2(1920, 1080), base, integer), 3.0, "scale: 3x at 1920x1080")
	check(is_equal_approx(TesseraScreenHost.scale_for(Vector2(1920, 1000), base, fit), 1000.0 / 360.0), "scale: fit uses the tighter side")
	check(is_equal_approx(TesseraScreenHost.scale_for(Vector2(400, 300), base, integer), 0.625), "scale: below 1x it fits instead of vanishing")
	check_eq(TesseraScreenHost.scale_for(Vector2(900, 1600), base, integer), 1.0, "scale: portrait keeps 1x")


func _test_layout() -> void:
	var host: TesseraScreenHost = TesseraScreenHost.new()
	root.add_child(host)
	host.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for entry: Array in [[Vector2(1280, 720), Rect2(0, 0, 1280, 720)], [Vector2(1920, 1000), Rect2(320, 140, 1280, 720)], [Vector2(700, 900), Rect2(30, 270, 640, 360)]]:
		host.size = entry[0]
		host.relayout()
		check(host.content_rect().is_equal_approx(entry[1]), "layout: %s shows the screen at %s (got %s)" % [entry[0], entry[1], host.content_rect()])
	check_eq(host.viewport.size, Vector2i(640, 360), "layout: the content always renders at the base size")
	host.scale_mode = TesseraScreenHost.ScaleMode.FIT
	host.size = Vector2(1920, 1000)
	host.relayout()
	check(is_equal_approx(host.content_rect().size.y, 1000.0) and absf(host.content_rect().get_center().x - 960.0) < 1.0, "layout: fit fills the height and stays centred")
	host.queue_free()
	await process_frame
	await _test_hd_layout()


## HD drawing (`canvas_items`): the content renders at the window's resolution but is laid out in
## base pixels, so a full-rect screen still measures 640x360 and sits where it did.
func _test_hd_layout() -> void:
	check_eq(TesseraScreenHost.resolution_scale_for(null), 1.0, "hd: no window draws at the base size")
	var host: TesseraScreenHost = TesseraScreenHost.new()
	root.add_child(host)
	host.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host.size = Vector2(640, 360)
	var screen: Control = Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.viewport.add_child(screen)
	host.resolution_scale_override = 3.0
	host.relayout()
	await process_frame
	check_eq(host.viewport.size, Vector2i(1920, 1080), "hd: the content renders at 3x")
	check_eq(host.viewport.size_2d_override, Vector2i(640, 360), "hd: but its 2D layout stays at the base size")
	check(screen.size.is_equal_approx(Vector2(640, 360)), "hd: a full-rect screen still measures 640x360 (got %s)" % screen.size)
	check(host.content_rect().is_equal_approx(Rect2(0, 0, 640, 360)), "hd: shown in the same place (got %s)" % host.content_rect())
	check(host.container.get_global_transform().get_scale().is_equal_approx(Vector2.ONE / 3.0), "hd: the bigger picture is scaled back to the window")
	host.resolution_scale_override = 1.0
	host.relayout()
	check(host.viewport.size == Vector2i(640, 360) and host.viewport.size_2d_override == Vector2i.ZERO, "hd: back to the base size when drawn at 1x")
	host.queue_free()
	await process_frame


func _test_stack() -> void:
	var opened: Array[TGameScreen] = []
	var closed: Array[Variant] = []
	var on_opened: Callable = func(screen: TGameScreen) -> void: opened.append(screen)
	var on_closed: Callable = func(_screen: TGameScreen, value: Variant) -> void: closed.append(value)
	TGameScreens.events().screen_opened.connect(on_opened)
	TGameScreens.events().screen_closed.connect(on_closed)
	var first: Probe = Probe.new()
	TGameScreens.push(self, first, &"first", {"tag": "a"})
	check(TGameScreens.top() == first and TGameScreens.is_open(&"first") and first.is_top(), "stack: the screen is on top")
	check(first.get_viewport() == TGameScreens.host().viewport, "stack: screens live in the host's viewport")
	check_eq(first.size, Vector2(640, 360), "stack: a screen fills the base resolution")
	var second: Probe = Probe.new()
	TGameScreens.push(self, second, &"second", {"tag": "b"})
	check(not first.visible and second.visible, "stack: an opaque screen hides the one under it")
	check(TGameScreens.top() == second and not first.is_top(), "stack: the new screen is on top")
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	second._unhandled_input(press)
	first._unhandled_input(press)
	check_eq(second.log, PackedStringArray(["opened:b", "action:interact"]), "stack: the top screen gets the game action")
	check_eq(first.log, PackedStringArray(["opened:a"]), "stack: screens under the top one get no input")
	var got: Array[Variant] = []
	second.closed.connect(func(value: Variant) -> void: got.append(value))
	second.close("done")
	check_eq(got, ["done"] as Array[Variant], "stack: closed carries the result")
	check(first.visible and TGameScreens.top() == first, "stack: the screen under comes back")
	check_eq(first.log, PackedStringArray(["opened:a", "resumed:done"]), "stack: it is told the child's result")
	var cancel: InputEventAction = InputEventAction.new()
	cancel.action = TPad.action(TPad.B)
	cancel.pressed = true
	first._unhandled_input(cancel)
	check(not TGameScreens.any_open() and first.is_closing, "stack: cancel closes a screen by default")
	check_eq(opened.size(), 2, "stack: screen_opened for each")
	check_eq(closed, ["done", null] as Array[Variant], "stack: screen_closed for each, with results")
	var lower: Probe = Probe.new()
	var upper: Probe = Probe.new()
	upper.opaque = false
	TGameScreens.push(self, lower, &"lower")
	TGameScreens.push(self, upper, &"upper")
	check(lower.visible and upper.visible, "stack: a screen that is not opaque keeps the one under visible")
	var raised: Control = Control.new()
	raised.z_index = 30
	lower.add_child(raised)
	check(upper.z_index - lower.z_index == TGameScreens.SCREEN_Z_STEP and lower.z_index + raised.z_index < upper.z_index, "stack: a screen draws over the one under it, also over what is raised inside it")
	check(not TGameScreens.host().see_through, "stack: with an opaque screen open the host covers the window")
	var overlay: Probe = Probe.new()
	overlay.opaque = false
	TGameScreens.close(lower)
	TGameScreens.push(self, overlay, &"overlay")
	check(TGameScreens.host().see_through and TGameScreens.host().viewport.transparent_bg, "stack: with only a screen that is not opaque, the map shows through the host")
	TGameScreens.close(overlay)
	lower = Probe.new()
	upper = Probe.new()
	upper.opaque = false
	TGameScreens.push(self, lower, &"lower")
	TGameScreens.push(self, upper, &"upper")
	TGameScreens.close(lower, 7)
	check(not TGameScreens.any_open() and upper.is_closing, "stack: closing a screen closes those above it")
	var chooser: Probe = Probe.new()
	TGameScreens.push(self, chooser, &"chooser")
	var follow: Array[Probe] = []
	chooser.closed.connect(func(_value: Variant) -> void:
		var next: Probe = Probe.new()
		follow.append(next)
		TGameScreens.push(self, next, &"follow"))
	chooser.close(1)
	check(follow.size() == 1 and TGameScreens.top() == follow[0], "stack: a screen opened when another closes stays open")
	if not follow.is_empty():
		follow[0].close()
	check(not TGameScreens.any_open(), "stack: and closes normally")
	TGameScreens.events().screen_opened.disconnect(on_opened)
	TGameScreens.events().screen_closed.disconnect(on_closed)
	await process_frame
	await process_frame


func _test_registry() -> void:
	TGameScreens.register(&"test.probe", "res://tests/fixtures/missing_a.tscn")
	check_eq(TGameScreens.scene_path(&"test.probe"), "res://tests/fixtures/missing_a.tscn", "registry: the registered default")
	ProjectSettings.set_setting(TGameScreens.SETTING_PREFIX + "test.probe", "res://tests/fixtures/missing_b.tscn")
	check_eq(TGameScreens.scene_path(&"test.probe"), "res://tests/fixtures/missing_b.tscn", "registry: the project setting replaces it")
	ProjectSettings.set_setting(TGameScreens.SETTING_PREFIX + "test.probe", null)
	check_eq(TGameScreens.scene_path(&"test.probe"), "res://tests/fixtures/missing_a.tscn", "registry: back to the default without the setting")
	TGameScreens.unregister(&"test.probe")
	check(not TGameScreens.has(&"test.probe"), "registry: unknown ids have no scene")


func _test_settings() -> void:
	TSettings.clear()
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/settings/tessera_settings.cfg")
	DirAccess.remove_absolute(TSettings.user_path)
	var applied: Array[Variant] = []
	var changes: Array[StringName] = []
	var on_changed: Callable = func(key: StringName, _value: Variant) -> void: changes.append(key)
	TSettings.events().changed.connect(on_changed)
	TSettings.define(&"test/level", 3, func(value: Variant) -> void: applied.append(value))
	check_eq(applied, [3] as Array[Variant], "settings: defining applies the default")
	TSettings.set_value(&"test/level", 5)
	check_eq(TSettings.value(&"test/level"), 5, "settings: the new value")
	check_eq(applied, [3, 5] as Array[Variant], "settings: setting applies it")
	check_eq(changes, [&"test/level"] as Array[StringName], "settings: changed is emitted")
	TSettings.clear()
	TSettings.define(&"test/level", 3, func(value: Variant) -> void: applied.append(value))
	check_eq(TSettings.value(&"test/level"), 5, "settings: saved values come back")
	check_eq(applied[applied.size() - 1], 5, "settings: and are applied when the option is defined")
	TSettings.reset(&"test/level")
	check_eq(TSettings.value(&"test/level"), 3, "settings: reset gives the default")
	TSettings.ensure_builtin()
	check(AudioServer.get_bus_index(TAudio.MUSIC) >= 0 and AudioServer.get_bus_index(TAudio.AMBIENCE) >= 0 and AudioServer.get_bus_index(TAudio.VOICE) >= 0, "settings: the audio buses exist")
	TSettings.set_value(TSettings.AUDIO_MUSIC, 0.5)
	check(is_equal_approx(TAudio.volume(TAudio.MUSIC), 0.5), "settings: the music volume is applied to its bus")
	TSettings.set_value(TSettings.AUDIO_AMBIENCE, 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(TAudio.AMBIENCE)), "settings: volume 0 mutes the bus")
	TSettings.reset_all()
	check(is_equal_approx(TAudio.volume(TAudio.MUSIC), 1.0), "settings: reset_all restores every option")
	TSettings.events().changed.disconnect(on_changed)
	TSettings.clear()
	DirAccess.remove_absolute(TSettings.user_path)
