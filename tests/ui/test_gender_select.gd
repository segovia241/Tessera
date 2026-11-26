extends TTest

const MODULE_BOOT: String = "res://addons/tessera_pokebw2/screens/gender_select/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/gender_select/bw2_gender_select_screen.tscn"
const GENERIC_SCENE: String = "res://addons/tessera_runtime/screens/gender_select/gender_select_screen.tscn"
const SCRIPT: String = "res://addons/tessera_runtime/screens/gender_select/t_gender_select_screen.gd"
const WAIT_LIMIT: float = 6.0

var results: Array = []


func run() -> void:
	TGameScreens.close_all()
	TGameBoot.reset()
	TGameBoot.ensure()
	_test_registered()
	await _test_screen(true)
	if _has_module():
		await _test_screen(false)
		await _test_module_look()
	TGameScreens.close_all()
	TGameBoot.reset()
	TLocale.set_locale("en")
	for node: Node in root.get_children():
		var player: AudioStreamPlayer = node as AudioStreamPlayer
		if player != null:
			player.stop()
			player.queue_free()
	await create_timer(0.3).timeout


func _has_module() -> bool:
	return ResourceLoader.exists(MODULE_BOOT)


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _key_press(screen: TGameScreen, button: int) -> bool:
	for event: InputEvent in InputMap.action_get_events(TPad.action(button)):
		var bound: InputEventKey = event as InputEventKey
		if bound == null:
			continue
		var key: InputEventKey = InputEventKey.new()
		key.keycode = bound.keycode
		key.physical_keycode = bound.physical_keycode
		key.pressed = true
		screen._unhandled_input(key)
		return true
	return false


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _until(screen: TGenderSelectScreen, wanted: TGenderSelectScreen.State) -> bool:
	var started: int = Time.get_ticks_msec()
	while is_instance_valid(screen) and screen.state != wanted and Time.get_ticks_msec() - started < int(WAIT_LIMIT * 1000.0):
		await process_frame
	return is_instance_valid(screen) and screen.state == wanted


func _click_on(target: Control) -> void:
	target.notification(Control.NOTIFICATION_MOUSE_ENTER)
	var at: Vector2 = target.get_global_rect().get_center()
	var viewport: SubViewport = TGameScreens.host().viewport
	viewport.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	viewport.push_input(motion, true)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		viewport.push_input(click, true)


func _on_closed(value: Variant) -> void:
	results.append(value)


func _open(generic: bool, screen_args: Dictionary) -> TGenderSelectScreen:
	var path: String = GENERIC_SCENE if generic else TGameScreens.scene_path(TGenderSelectScreen.SCREEN_ID)
	var screen: TGenderSelectScreen = (load(path) as PackedScene).instantiate() as TGenderSelectScreen
	TGameScreens.push(self, screen, TGenderSelectScreen.SCREEN_ID, screen_args)
	screen.closed.connect(_on_closed)
	await _frames(2)
	return screen


func _last_result() -> Variant:
	return results[results.size() - 1] if not results.is_empty() else "<none>"


func _option(id: StringName, title: String) -> TGenderOption:
	var option: TGenderOption = TGenderOption.new()
	option.id = id
	option.title_key = title
	return option


func _test_registered() -> void:
	check(TGameBoot.booted().has("res://addons/tessera_runtime/screens/gender_select/tessera_boot.gd"), "boot: the runtime's gender selection boot script ran")
	var expected: String = MODULE_SCENE if _has_module() else GENERIC_SCENE
	check_eq(TGameScreens.scene_path(TGenderSelectScreen.SCREEN_ID), expected, "boot: the module's scene replaces the plain one when the module is present")


func _test_screen(generic: bool) -> void:
	var tag: String = "plain" if generic else "module"
	var screen: TGenderSelectScreen = await _open(generic, {})
	check(screen != null and screen.is_top(), "%s: the screen opens" % tag)
	check_eq(screen.get_script(), load(SCRIPT), "%s: it runs the runtime's script" % tag)
	check_eq(screen.offered.size(), 2, "%s: two choices by default" % tag)
	check_eq(screen.shown.size(), 2, "%s: one option node per choice" % tag)
	check_eq(screen.offered[0].id, &"boy", "%s: the first choice is the boy" % tag)
	check_eq(screen.prompt_label.text, "GENDER_SELECT_PROMPT", "%s: the prompt is the default key" % tag)
	check(not screen.confirm_box.visible, "%s: the yes / no question is hidden" % tag)
	if not generic:
		_press(screen, TPad.DPAD_RIGHT)
		_press(screen, TPad.A)
		check(screen.front == 0 and screen.state == TGenderSelectScreen.State.OPENING, "%s: input waits for the opening" % tag)
	check(await _until(screen, TGenderSelectScreen.State.CHOOSING), "%s: the opening ends ready to choose" % tag)
	check_eq(screen.front, 0, "%s: the first choice starts in front" % tag)
	check_eq(screen.shown[0].pose, TGenderSelectOption.Pose.FRONT, "%s: its option is in the front pose" % tag)
	check_eq(screen.shown[1].pose, TGenderSelectOption.Pose.BACK, "%s: the other is in the back pose" % tag)
	_press(screen, TPad.DPAD_LEFT)
	check_eq(screen.front, 0, "%s: left on the first choice does nothing" % tag)
	_press(screen, TPad.B)
	check(screen.is_top() and screen.state == TGenderSelectScreen.State.CHOOSING, "%s: cancel does nothing while choosing" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.front, 1, "%s: right brings the second choice to the front" % tag)
	check_eq(screen.shown[1].pose, TGenderSelectOption.Pose.FRONT, "%s: its option takes the front pose" % tag)
	check(await _until(screen, TGenderSelectScreen.State.CHOOSING), "%s: and it can be chosen once it is there" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.front, 1, "%s: right on the last choice does nothing" % tag)
	_press(screen, TPad.DPAD_LEFT)
	check_eq(screen.front, 0, "%s: left goes back to the first" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.A)
	check_eq(screen.state, TGenderSelectScreen.State.DECIDING, "%s: interact chooses the choice in front" % tag)
	check_eq(screen.shown[0].pose, TGenderSelectOption.Pose.CHOSEN, "%s: its option takes the chosen pose" % tag)
	check_eq(screen.shown[1].pose, TGenderSelectOption.Pose.DISMISSED, "%s: the other is dismissed" % tag)
	check(await _until(screen, TGenderSelectScreen.State.CONFIRMING), "%s: then the question is asked" % tag)
	check(screen.confirm_box.visible, "%s: the yes / no box is shown" % tag)
	check_eq(screen.confirm_label.text, "So, you're a boy, are you?", "%s: with the question of the choice" % tag)
	TLocale.set_locale("es")
	await _frames(2)
	check_eq(screen.confirm_label.text, "Entonces, eres un chico, ¿verdad?", "%s: which follows the language" % tag)
	TLocale.set_locale("en")
	await _frames(2)
	check(screen.answer_yes, "%s: yes is selected first" % tag)
	check(screen.confirm_cursor.visible and screen.confirm_cursor.get_global_rect().intersects(screen.yes_button.get_global_rect()), "%s: the cursor is on yes" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	await _frames(2)
	check(not screen.answer_yes and screen.confirm_cursor.get_global_rect().intersects(screen.no_button.get_global_rect()), "%s: a direction moves the cursor to no" % tag)
	_press(screen, TPad.A)
	check_eq(screen.state, TGenderSelectScreen.State.RETURNING, "%s: no goes back to the choice" % tag)
	check(not screen.confirm_box.visible and screen.is_top(), "%s: the question is hidden and the screen stays open" % tag)
	check(await _until(screen, TGenderSelectScreen.State.CHOOSING), "%s: and the choice can be made again" % tag)
	check_eq(screen.front, 0, "%s: starting from the first choice" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.A)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	check_eq(screen.confirm_label.text, "So, you're a girl, are you?", "%s: the second choice asks its own question" % tag)
	_press(screen, TPad.B)
	check_eq(screen.state, TGenderSelectScreen.State.RETURNING, "%s: cancel on the question answers no" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.DPAD_RIGHT)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.A)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	_press(screen, TPad.A)
	await _frames(2)
	check_eq(_last_result(), &"girl", "%s: yes closes with the id of the choice" % tag)
	check(not TGameScreens.any_open(), "%s: and the screen is closed" % tag)
	screen = await _open(generic, {"confirm": false, "selected": &"girl", "prompt": "GENDER_SELECT_CONFIRM_GIRL"})
	check_eq(screen.prompt_label.text, "GENDER_SELECT_CONFIRM_GIRL", "%s: args.prompt replaces the prompt" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	check_eq(screen.front, 1, "%s: args.selected chooses who starts in front" % tag)
	_press(screen, TPad.A)
	await _until(screen, TGenderSelectScreen.State.DONE)
	await _frames(2)
	check_eq(_last_result(), &"girl", "%s: without the question, choosing closes at once" % tag)
	screen = await _open(generic, {"allow_cancel": true})
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.B)
	await _frames(2)
	check(_last_result() == null and not TGameScreens.any_open(), "%s: with cancel allowed, cancel closes with null" % tag)
	screen = await _open(generic, {})
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_click_on(screen.shown[1].button)
	check_eq(screen.front, 1, "%s: a click on a choice brings it to the front" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_click_on(screen.shown[1].button)
	check_eq(screen.state, TGenderSelectScreen.State.DECIDING, "%s: a click on the choice in front chooses it" % tag)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	_click_on(screen.no_button)
	check_eq(screen.state, TGenderSelectScreen.State.RETURNING, "%s: a click on no goes back" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_click_on(screen.shown[0].button)
	check_eq(screen.state, TGenderSelectScreen.State.DECIDING, "%s: a click on the one already in front chooses it" % tag)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	_click_on(screen.yes_button)
	await _frames(2)
	check_eq(_last_result(), &"boy", "%s: a click on yes closes with the choice" % tag)
	var custom: Array[TGenderOption] = [_option(&"a", "GENDER_SELECT_BOY"), _option(&"b", "GENDER_SELECT_GIRL"), _option(&"c", "GENDER_SELECT_YES")]
	screen = await _open(generic, {"options": custom})
	check_eq(screen.offered.size(), 3 if generic else 2, "%s: args.options replaces the choices, as many as the scene can show" % tag)
	check_eq(screen.offered[0].id, &"a", "%s: with their own ids" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.DPAD_RIGHT)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	_press(screen, TPad.A)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	check_eq(screen.confirm_label.text, "Girl: is that right?", "%s: a choice without its own question uses the default one" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check_eq(_last_result(), &"b", "%s: and its id is the result" % tag)
	screen = await _open(generic, {})
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	check(_key_press(screen, TPad.DPAD_RIGHT), "%s: the right key of the d-pad has a keyboard key" % tag)
	check_eq(screen.front, 1, "%s: that key brings the second choice to the front" % tag)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	check(_key_press(screen, TPad.A), "%s: A has a keyboard key" % tag)
	check_eq(screen.state, TGenderSelectScreen.State.DECIDING, "%s: that key chooses" % tag)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	_key_press(screen, TPad.A)
	await _frames(2)
	check_eq(_last_result(), &"girl", "%s: and answers yes from the keyboard" % tag)
	if generic:
		screen = await _open(generic, {"options": custom, "confirm": false})
		check_eq((screen.shown[2].title_label.text), "GENDER_SELECT_YES", "plain: an added option shows its title key")
		check(screen.shown[2].get_parent() == screen.option_holder, "plain: options are added to the holder")
		screen.wrap = true
		await _until(screen, TGenderSelectScreen.State.CHOOSING)
		_press(screen, TPad.DPAD_LEFT)
		check_eq(screen.front, 2, "plain: with wrap, left from the first goes to the last")
		check(screen.shown[2].selected_frame.visible and not screen.shown[0].selected_frame.visible, "plain: the frame marks the choice in front")
		await _until(screen, TGenderSelectScreen.State.CHOOSING)
		_press(screen, TPad.A)
		await _until(screen, TGenderSelectScreen.State.DONE)
		await _frames(2)
		check_eq(_last_result(), &"c", "plain: the third choice can be made")


func _test_module_look() -> void:
	var screen: TGenderSelectScreen = TGameScreens.open(self, TGenderSelectScreen.SCREEN_ID, {}) as TGenderSelectScreen
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module look: opening by id shows the module's scene")
	if screen == null:
		return
	var boy: TGenderSelectOption = screen.shown[0]
	var girl: TGenderSelectOption = screen.shown[1]
	check(boy.has_timeline() and girl.has_timeline(), "module look: both options have the B2W2 timeline")
	check(boy.picture_rect.texture != null and boy.picture_rect.texture.resource_path.ends_with("boy.png"), "module look: the boy's picture comes from his option")
	check(girl.dim_picture_rect.texture != null and girl.dim_picture_rect.texture.resource_path.ends_with("girl_dim.png"), "module look: and the girl's dim picture from hers")
	check(not boy.is_settled(), "module look: the opening animation plays first")
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	var boy_body: Node2D = boy.picture_rect.get_parent() as Node2D
	var girl_body: Node2D = girl.picture_rect.get_parent() as Node2D
	check(boy_body.position.is_equal_approx(Vector2(112, 128)), "module look: the boy in front is where B2W2 has him (%s)" % boy_body.position)
	check(girl_body.position.is_equal_approx(Vector2(240, 96)) and girl_body.scale.is_equal_approx(Vector2(0.75, 0.75)), "module look: the girl behind is smaller (%s %s)" % [girl_body.position, girl_body.scale])
	check(boy.picture_rect.visible and not boy.dim_picture_rect.visible, "module look: the one in front is lit")
	check(girl.dim_picture_rect.visible and not girl.picture_rect.visible, "module look: the one behind is dim")
	_press(screen, TPad.DPAD_RIGHT)
	await _until(screen, TGenderSelectScreen.State.CHOOSING)
	check(girl_body.position.is_equal_approx(Vector2(208, 128)) and girl.picture_rect.visible, "module look: the girl in front is where B2W2 has her (%s)" % girl_body.position)
	_press(screen, TPad.A)
	await _until(screen, TGenderSelectScreen.State.CONFIRMING)
	check(girl_body.position.is_equal_approx(Vector2(160, 128)), "module look: the chosen one moves to the centre (%s)" % girl_body.position)
	check(is_zero_approx(boy_body.modulate.a), "module look: the other fades away")
	var font: Font = screen.confirm_label.get_theme_font(&"font")
	check(font != null and font.resource_path.ends_with("power_clear.ttf") and screen.confirm_label.get_theme_font_size(&"font_size") == 26, "module look: text uses the DS font at twice its size")
	check(screen.sound_open != null and screen.sound_move != null and screen.sound_decide != null, "module look: it has the B2W2 sounds")
	screen.close()
	await _frames(2)
