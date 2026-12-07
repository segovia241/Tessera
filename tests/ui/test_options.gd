extends TTest

const MODULE_BOOT: String = "res://addons/tessera_pokebw2/options/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn"
const GENERIC_SCENE: String = "res://addons/tessera_runtime/screens/options/options_screen.tscn"

var scratch: String = ""


func run() -> void:
	scratch = OS.get_environment("HOME").path_join(".cache/tessera_tests/options")
	_start_clean()
	_test_model()
	_test_builtin()
	_test_module()
	await _test_screen()
	await _test_pointer()
	await _test_pad(true)
	await _test_persistence()
	if _has_module():
		await _test_module_screen()
		await _test_pad(false)
	TGameScreens.close_all()
	TSettings.clear()
	TGameBoot.reset()
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")


func _start_clean() -> void:
	TGameScreens.close_all()
	TSettings.clear()
	TSettings.user_path = scratch.path_join("tessera_settings.cfg")
	DirAccess.remove_absolute(TSettings.user_path)
	TGameBoot.reset()
	TGameBoot.ensure()


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _open(generic: bool) -> TOptionsScreen:
	var screen: TOptionsScreen = null
	if generic:
		screen = (load(GENERIC_SCENE) as PackedScene).instantiate() as TOptionsScreen
		TGameScreens.push(self, screen, TOptionsScreen.SCREEN_ID)
	else:
		screen = TGameScreens.open(self, TOptionsScreen.SCREEN_ID) as TOptionsScreen
	await _frames(3)
	return screen


func _has_module() -> bool:
	return ResourceLoader.exists(MODULE_BOOT)


func _test_module_screen() -> void:
	check_eq(TGameScreens.scene_path(TOptionsScreen.SCREEN_ID), MODULE_SCENE, "module screen: the module's scene is the one options opens")
	var screen: TOptionsScreen = await _open(false)
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module screen: opening by id shows it")
	if screen == null:
		return
	check_eq(screen.get_script(), load("res://addons/tessera_runtime/screens/options/t_options_screen.gd"), "module screen: it runs the generic screen's script")
	check_eq(screen.option_rows.size(), TSettings.options().size(), "module screen: one row per described option")
	check_eq(screen.rows.get_child_count(), screen.option_rows.size(), "module screen: no section headers, as in B2W2")
	var music: TOptionRowSlider = screen.row_of(TSettings.AUDIO_MUSIC) as TOptionRowSlider
	check(music != null and music.size == Vector2(512, 48), "module screen: rows are B2W2 rows at 2x (%s)" % (music.size if music != null else Vector2.ZERO))
	var font: Font = music.title_label.get_theme_font(&"font")
	check(font != null and font.resource_path.ends_with("power_green_narrow.ttf"), "module screen: text uses the narrow menu font (%s)" % (font.resource_path if font != null else ""))
	check_eq(music.title_label.get_theme_font_size(&"font_size"), 24, "module screen: at twice its native size")
	check(music.title_label.material == null and music.title_label.uppercase, "module screen: plain labels in capitals, no shader")
	var cyan: Color = music.title_label.get_theme_color(&"font_color")
	check(music.get_script() == load("res://addons/tessera_runtime/screens/options/t_option_row_slider.gd"), "module screen: rows run the generic row scripts")
	music.slider.value = 0.6
	check(is_equal_approx(TAudio.volume(TAudio.MUSIC), 0.6) and music.value_label.text == "60%", "module screen: sliders work the same")
	var master: TOptionRow = screen.row_of(TSettings.AUDIO_MASTER)
	check(master.selected_frame.visible and not music.selected_frame.visible, "module screen: the selected row is the blue one")
	check(master.title_label.get_theme_color(&"font_color") == Color.WHITE and cyan != Color.WHITE, "module screen: its text turns white")
	_press(screen, TPad.DPAD_DOWN)
	check(music.selected_frame.visible and not master.selected_frame.visible, "module screen: the blue row follows the selection")
	check(music.title_label.get_theme_color(&"font_color") == Color.WHITE and master.title_label.get_theme_color(&"font_color") == cyan, "module screen: and so do the text colours")
	var output: TOptionRowChoice = screen.row_of(TSettings.AUDIO_MONO) as TOptionRowChoice
	screen.select_item(output)
	await _frames(3)
	check_eq(output.value_label.text, "Stereo", "module screen: a choice shows its value between the brackets")
	_click_on(output.next_button)
	check_eq(TSettings.value(TSettings.AUDIO_MONO), true, "module screen: a click on the right bracket goes to the next value")
	check_eq(output.value_label.text, "Mono", "module screen: the value follows")
	_click_on(output.previous_button)
	check_eq(TSettings.value(TSettings.AUDIO_MONO), false, "module screen: a click on the left bracket goes back")
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(TSettings.value(TSettings.AUDIO_MONO), true, "module screen: right changes the value")
	_press(screen, TPad.DPAD_LEFT)
	var scene_row: TOptionRowToggle = screen.row_of(&"pokebw2/battle_scene") as TOptionRowToggle
	screen.select_item(scene_row)
	await _frames(3)
	check_eq(scene_row.value_label.text, "OPTIONS_ON", "module screen: a toggle shows on between the brackets")
	_click_on(scene_row.toggle)
	check_eq(TSettings.value(&"pokebw2/battle_scene"), false, "module screen: a click on the value flips the toggle")
	check_eq(scene_row.value_label.text, "OPTIONS_OFF", "module screen: and shows off")
	_press(screen, TPad.A)
	check_eq(TSettings.value(&"pokebw2/battle_scene"), true, "module screen: interact flips it")
	TSettings.set_value(TSettings.LANGUAGE, "es")
	await _frames(1)
	check_eq(output.value_label.text, "Estéreo", "module screen: values follow the language")
	TSettings.set_value(TSettings.LANGUAGE, "en")
	screen.select_item(screen.reset_button)
	check(screen.reset_selected_frame.visible and not screen.back_selected_frame.visible, "module screen: the selected button is the blue hexagon")
	screen.select_item(screen.back_button)
	check(screen.back_selected_frame.visible and not screen.reset_selected_frame.visible, "module screen: the blue hexagon follows the selection")
	_click_on(screen.reset_button)
	check(is_equal_approx(TAudio.volume(TAudio.MUSIC), 1.0), "module screen: a click on reset restores the defaults")
	_click_on(screen.back_button)
	check(not TGameScreens.any_open(), "module screen: a click on back closes it")
	await _frames(2)
	var under: TGameScreen = TGameScreen.new()
	TGameScreens.push(self, under, &"test.under")
	screen = await _open(false)
	_click_on(screen.exit_button)
	check(not TGameScreens.any_open(), "module screen: a click on the cross closes every screen")
	await _frames(2)
	TGameScreens.push(self, TGameScreen.new(), &"test.under")
	screen = await _open(false)
	_press(screen, TPad.X)
	check(not TGameScreens.any_open(), "module screen: the menu button closes every screen too")
	await _frames(2)


func _test_model() -> void:
	var applied: Array[Variant] = []
	TSettings.define(&"test/volume", 0.5, func(value: Variant) -> void: applied.append(value))
	TSettings.define(&"test/mode", 1)
	TSettings.define(&"test/flag", false)
	TSettings.define(&"test/hidden", true)
	TSettings.define_section(&"test", "TEST_SECTION", 500)
	var mode: TSettings.Option = TSettings.describe(&"test/mode", "TEST_MODE", TSettings.Kind.CHOICE, &"test", 20)
	mode.add_choice(0, "TEST_A").add_choice(1, "TEST_B").add_choice(2, "TEST_N", {"n": 3})
	var volume: TSettings.Option = TSettings.describe(&"test/volume", "TEST_VOLUME", TSettings.Kind.SLIDER, &"test", 10).set_range(0.0, 2.0, 0.25).hint("TEST_HINT")
	var hidden: TSettings.Option = TSettings.describe(&"test/hidden", "TEST_HIDDEN", TSettings.Kind.TOGGLE, &"test", 5)
	hidden.visible_when = func() -> bool: return false
	TSettings.describe(&"test/flag", "TEST_FLAG", TSettings.Kind.TOGGLE, &"loose", 1)
	TSettings.describe(&"test/undefined", "TEST_UNDEFINED", TSettings.Kind.TOGGLE, &"test", 1)
	var keys: Array[StringName] = []
	for option: TSettings.Option in TSettings.options(&"test"):
		keys.append(option.key)
	check_eq(keys, [&"test/volume", &"test/mode"] as Array[StringName], "model: a section lists its visible, defined options by order")
	check_eq(TSettings.options(&"test", false).size(), 3, "model: hidden options are listed on request")
	check(TSettings.option(&"test/volume") == volume and volume.hint_key == "TEST_HINT" and volume.max_value == 2.0 and volume.step == 0.25, "model: a slider keeps its range and hint")
	check_eq(mode.choice_index(1), 1, "model: the index of a choice")
	check_eq(mode.choice_index(7), -1, "model: an unknown value is no choice")
	check_eq(mode.choice_index(1.0), -1, "model: a value of another type is no choice")
	check_eq(mode.choice_list()[1].label_key, "TEST_B", "model: choices keep their label keys")
	var ids: Array[StringName] = []
	for section: TSettings.OptionSection in TSettings.sections():
		ids.append(section.id)
	check(ids.find(&"test") >= 0 and ids.find(&"loose") > ids.find(&"test"), "model: an undefined section goes last (%s)" % str(ids))
	check(ids.find(&"audio") == 0, "model: sections are sorted by order (%s)" % str(ids))
	check_eq(TSettings.section(&"loose").title_key, "loose", "model: an undefined section is titled with its id")
	var stored: Dictionary[String, int] = {"value": 4}
	TSettings.define(&"test/bound", 0)
	TSettings.bind(&"test/bound", func() -> Variant: return stored["value"], func(value: Variant) -> void: stored["value"] = int(value))
	check_eq(TSettings.value(&"test/bound"), 4, "model: a bound option reads its getter")
	TSettings.set_value(&"test/bound", 9)
	check_eq(stored["value"], 9, "model: a bound option writes through its setter")
	var file: ConfigFile = ConfigFile.new()
	file.load(TSettings.user_path)
	check(not file.has_section_key(TSettings.SECTION, "test/bound"), "model: a bound option is not stored in the options file")
	TSettings.set_value(&"test/volume", 1.5)
	TSettings.describe(&"test/bound", "TEST_BOUND", TSettings.Kind.CHOICE, &"test", 30)
	TSettings.reset_described()
	check_eq(TSettings.value(&"test/volume"), 0.5, "model: reset_described restores a described option")
	check_eq(applied[applied.size() - 1], 0.5, "model: and applies it")
	check_eq(stored["value"], 9, "model: reset_described leaves bound options alone")
	TSettings.reset(&"test/bound")
	check_eq(stored["value"], 0, "model: reset on a bound option writes its default")
	for key: StringName in [&"test/volume", &"test/mode", &"test/flag", &"test/hidden", &"test/undefined", &"test/bound"]:
		TSettings.undescribe(key)
	check_eq(TSettings.options(&"test").size(), 0, "model: undescribe removes an option from the screen")


func _test_builtin() -> void:
	var ids: Array[StringName] = []
	for section: TSettings.OptionSection in TSettings.sections():
		ids.append(section.id)
	check_eq(ids.slice(0, 3), [TSettings.SECTION_AUDIO, TSettings.SECTION_DISPLAY, TSettings.SECTION_GAME] as Array[StringName], "builtin: sound, display and game sections")
	var volumes: Array[StringName] = [TSettings.AUDIO_MASTER, TSettings.AUDIO_MUSIC, TSettings.AUDIO_SFX, TSettings.AUDIO_AMBIENCE, TSettings.AUDIO_UI, TSettings.AUDIO_VOICE]
	var audio: Array[TSettings.Option] = TSettings.options(TSettings.SECTION_AUDIO)
	check_eq(audio.size(), 7, "builtin: six volumes and the sound output")
	for i: int in volumes.size():
		check(audio[i].key == volumes[i] and audio[i].kind == TSettings.Kind.SLIDER, "builtin: %s is a slider" % volumes[i])
	TSettings.set_value(TSettings.AUDIO_VOICE, 0.3)
	check(is_equal_approx(TAudio.volume(TAudio.VOICE), 0.3), "builtin: the voice volume reaches its bus")
	TSettings.set_value(TSettings.AUDIO_MONO, true)
	check(TAudio.is_mono(), "builtin: mono output adds the mix to the master bus")
	TSettings.set_value(TSettings.AUDIO_MONO, false)
	check(not TAudio.is_mono(), "builtin: stereo output removes it")
	var display: Array[StringName] = []
	for option: TSettings.Option in TSettings.options(TSettings.SECTION_DISPLAY):
		display.append(option.key)
	check_eq(display, [TSettings.DISPLAY_FULLSCREEN, TSettings.DISPLAY_WINDOW_SCALE, TSettings.DISPLAY_SCALE] as Array[StringName], "builtin: fullscreen, window size and screen scale")
	var window_scale: Array[TSettings.Choice] = TSettings.option(TSettings.DISPLAY_WINDOW_SCALE).choice_list()
	check(window_scale.size() == 5 and window_scale[0].value == TSettings.WINDOW_SCALE_AUTO and window_scale[4].value == 4, "builtin: window sizes are automatic and whole multiples")
	check_eq(window_scale[2].text(), "x2", "builtin: a window size is named by its multiple")
	check_eq(TSettings.option(TSettings.TEXT_SPEED).choice_list().size(), 4, "builtin: four text speeds, the last instant")
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_MID, "builtin: text speed starts at mid")
	var languages: Array[TSettings.Choice] = TSettings.option(TSettings.LANGUAGE).choice_list()
	var codes: Array[Variant] = []
	for choice: TSettings.Choice in languages:
		codes.append(choice.value)
	check(codes.size() >= 3 and codes[0] == "" and codes.has("en") and codes.has("es"), "builtin: languages are the system's and the available ones (%s)" % str(codes))
	check_eq(languages[codes.find("es")].text(), "Español", "builtin: a language is shown with its own name")
	check_eq(TSettings.value(TSettings.LANGUAGE), "en", "builtin: the language option reads the current choice")
	TSettings.set_value(TSettings.LANGUAGE, "es")
	check(TLocale.current() == "es" and TranslationServer.get_locale() == "es", "builtin: the language option changes the language")
	TSettings.set_value(TSettings.LANGUAGE, "en")
	check(TGameScreens.has(TOptionsScreen.SCREEN_ID), "builtin: the options screen is registered")
	var entry: TStartMenu.Entry = TStartMenu.entry(TOptionsScreen.SCREEN_ID)
	check(entry != null and entry.order == 90 and entry.screen_id == TOptionsScreen.SCREEN_ID and entry.title_key == "OPTIONS_TITLE", "builtin: the start menu has the options entry at 90")


func _test_module() -> void:
	if not ResourceLoader.exists(MODULE_BOOT):
		return
	check(TGameBoot.booted().has(MODULE_BOOT), "module: its boot script ran")
	var sections: Array[TSettings.OptionSection] = TSettings.sections()
	var last: TSettings.OptionSection = sections[sections.size() - 1]
	check(last.id == &"pokebw2.battle" and last.title_key == "OPTIONS_SECTION_BATTLE", "module: its section comes after the runtime's")
	var battle: Array[TSettings.Option] = TSettings.options(&"pokebw2.battle")
	check(battle.size() == 2 and battle[0].key == &"pokebw2/battle_scene" and battle[0].kind == TSettings.Kind.TOGGLE, "module: battle scene is a toggle")
	check(battle.size() == 2 and battle[1].key == &"pokebw2/battle_style" and battle[1].choice_list().size() == 2, "module: battle style has two choices")
	check_eq(TSettings.value(&"pokebw2/battle_scene"), true, "module: battle scene starts on")
	check_eq(TSettings.value(&"pokebw2/battle_style"), 0, "module: battle style starts as shift")
	check_eq(battle[1].choice_list()[1].text(), "Set", "module: its choices are translated")


func _test_screen() -> void:
	var screen: TOptionsScreen = await _open(true)
	check(screen != null and screen.is_top(), "screen: it opens by id")
	if screen == null:
		return
	check_eq(screen.option_rows.size(), TSettings.options().size(), "screen: one row per described option")
	check_eq(screen.items.size(), screen.option_rows.size() + 2, "screen: the rows, reset and back can be selected")
	var headers: int = 0
	for child: Node in screen.rows.get_children():
		if child is TOptionSectionHeader:
			headers += 1
	check_eq(headers, TSettings.sections().size(), "screen: one header per section")
	var music: TOptionRowSlider = screen.row_of(TSettings.AUDIO_MUSIC) as TOptionRowSlider
	check(music != null and music.title_label.text == "OPTIONS_AUDIO_MUSIC", "screen: a volume is a slider row with its title")
	check(is_equal_approx(music.slider.value, 1.0) and music.value_label.text == "100%", "screen: the slider shows the current value")
	music.slider.value = 0.4
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MUSIC)), 0.4), "screen: moving the slider sets the option")
	check(is_equal_approx(TAudio.volume(TAudio.MUSIC), 0.4), "screen: and applies it at once")
	check_eq(music.value_label.text, "40%", "screen: the value label follows")
	var fullscreen: TOptionRowToggle = screen.row_of(TSettings.DISPLAY_FULLSCREEN) as TOptionRowToggle
	check(fullscreen != null and not fullscreen.toggle.button_pressed and fullscreen.value_label.text == "OPTIONS_OFF", "screen: fullscreen is a toggle row, off")
	fullscreen.toggle.button_pressed = true
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), true, "screen: the toggle sets the option")
	check_eq(fullscreen.value_label.text, "OPTIONS_ON", "screen: and its label says on")
	var scale: TOptionRowChoice = screen.row_of(TSettings.DISPLAY_SCALE) as TOptionRowChoice
	check(scale != null and scale.value_label.text == "Sharp pixels", "screen: scale is a choice row showing its value")
	scale.next_button.pressed.emit()
	check_eq(TSettings.value(TSettings.DISPLAY_SCALE), int(TesseraScreenHost.ScaleMode.FIT), "screen: next goes to the next choice")
	check_eq(TGameScreens.host().scale_mode, TesseraScreenHost.ScaleMode.FIT, "screen: the host relayouts with the new scale mode")
	check_eq(scale.value_label.text, "Fill the window", "screen: the choice label follows")
	scale.previous_button.pressed.emit()
	check_eq(TGameScreens.host().scale_mode, TesseraScreenHost.ScaleMode.INTEGER, "screen: previous goes back")
	scale.previous_button.pressed.emit()
	check_eq(TSettings.value(TSettings.DISPLAY_SCALE), int(TesseraScreenHost.ScaleMode.FIT), "screen: choices go around the ends")
	TSettings.set_value(TSettings.AUDIO_SFX, 0.2)
	check(is_equal_approx((screen.row_of(TSettings.AUDIO_SFX) as TOptionRowSlider).slider.value, 0.2), "screen: a change made elsewhere reaches the row")
	var language: TOptionRowChoice = screen.row_of(TSettings.LANGUAGE) as TOptionRowChoice
	check_eq(language.value_label.text, "English", "screen: the language row shows the current one")
	language.next_button.pressed.emit()
	check_eq(TLocale.current(), "es", "screen: next on the language row changes the language")
	await _frames(1)
	check_eq(language.value_label.text, "Español", "screen: the language row follows")
	check_eq((screen.row_of(TSettings.TEXT_SPEED) as TOptionRowChoice).value_label.text, "Media", "screen: other rows are shown in the new language")
	check_eq(music.value_label.text, "40 %", "screen: built texts too")
	TSettings.set_value(TSettings.LANGUAGE, "en")
	await _frames(1)
	screen.reset_button.pressed.emit()
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MUSIC)), 1.0) and is_equal_approx(TAudio.volume(TAudio.MUSIC), 1.0), "screen: reset restores the defaults")
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), false, "screen: reset turns fullscreen off")
	check(is_equal_approx(music.slider.value, 1.0) and not fullscreen.toggle.button_pressed and scale.value_label.text == "Sharp pixels", "screen: the rows show the defaults")
	check_eq(TLocale.current(), "en", "screen: reset keeps the language")
	var closed: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: closed.append(value))
	screen.back_button.pressed.emit()
	check(closed.size() == 1 and not TGameScreens.any_open(), "screen: back closes it")
	await _frames(2)


func _click_on(target: Control) -> void:
	target.notification(Control.NOTIFICATION_MOUSE_ENTER)
	_click(target.get_global_rect().get_center())
	target.notification(Control.NOTIFICATION_MOUSE_EXIT)


func _click(at: Vector2) -> void:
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


func _test_pointer() -> void:
	var screen: TOptionsScreen = await _open(true)
	if screen == null:
		return
	var music: TOptionRowSlider = screen.row_of(TSettings.AUDIO_MUSIC) as TOptionRowSlider
	var hover: InputEventMouseMotion = InputEventMouseMotion.new()
	hover.position = music.get_global_rect().get_center()
	screen._input(hover)
	check(screen.selected_item() == music, "pointer: pointing at a row selects it")
	check_eq(screen.hint_label.text, "OPTIONS_HINT_AUDIO_MUSIC", "pointer: and shows its hint")
	var output: TOptionRowChoice = screen.row_of(TSettings.AUDIO_MONO) as TOptionRowChoice
	screen.select_item(output)
	await _frames(3)
	screen.select(0, false)
	_click_on(output.next_button)
	check_eq(TSettings.value(TSettings.AUDIO_MONO), true, "pointer: a click on next changes a choice")
	check(screen.selected_item() == output, "pointer: the clicked row is selected")
	var slider_rect: Rect2 = music.slider.get_global_rect()
	_click(Vector2(slider_rect.position.x + slider_rect.size.x * 0.25, slider_rect.get_center().y))
	var level: float = float(TSettings.value(TSettings.AUDIO_MUSIC))
	check(level > 0.05 and level < 0.5, "pointer: a click on a slider moves it there (%s)" % level)
	_click_on(screen.back_button)
	check(not TGameScreens.any_open(), "pointer: a click on back closes the screen")
	TSettings.reset_described()
	await _frames(2)


func _test_pad(generic: bool) -> void:
	var screen: TOptionsScreen = await _open(generic)
	if screen == null:
		return
	var master: TOptionRowSlider = screen.row_of(TSettings.AUDIO_MASTER) as TOptionRowSlider
	check(screen.selected == 0 and screen.selected_item() == master, "pad: the first row starts selected")
	check_eq(screen.hint_label.text, "OPTIONS_HINT_AUDIO_MASTER", "pad: its hint is shown")
	if screen.cursor != null:
		check(screen.cursor.visible and screen.cursor.get_global_rect().encloses(master.get_global_rect()), "pad: the cursor frames the selected row")
	else:
		check(master.selected_frame != null and master.selected_frame.visible, "pad: the selected row is highlighted")
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MASTER)), TSettings.DEFAULT_MASTER_VOLUME), "pad: the overall volume starts at 10%")
	TSettings.set_value(TSettings.AUDIO_MASTER, 1.0, false)
	_press(screen, TPad.DPAD_LEFT)
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MASTER)), 0.9), "pad: left lowers a slider one step")
	_press(screen, TPad.DPAD_RIGHT)
	_press(screen, TPad.DPAD_RIGHT)
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MASTER)), 1.0), "pad: right raises it up to its maximum")
	_press(screen, TPad.A)
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_MASTER)), 1.0), "pad: interact leaves a slider alone")
	_press(screen, TPad.DPAD_DOWN)
	check(screen.selected == 1 and screen.hint_label.text == "OPTIONS_HINT_AUDIO_MUSIC", "pad: down selects the next row")
	_press(screen, TPad.LSTICK_UP)
	check_eq(screen.selected, 0, "pad: the stick moves the selection too")
	var fullscreen: TOptionRow = screen.row_of(TSettings.DISPLAY_FULLSCREEN)
	screen.select_item(fullscreen)
	_press(screen, TPad.A)
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), true, "pad: interact flips a toggle")
	_press(screen, TPad.DPAD_LEFT)
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), false, "pad: left turns a toggle off")
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(TSettings.value(TSettings.DISPLAY_FULLSCREEN), true, "pad: right turns it on")
	TSettings.set_value(TSettings.DISPLAY_FULLSCREEN, false)
	screen.select_item(screen.row_of(TSettings.TEXT_SPEED))
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_FAST, "pad: right goes to the next choice")
	_press(screen, TPad.A)
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_INSTANT, "pad: interact goes on to the next choice")
	_press(screen, TPad.A)
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_SLOW, "pad: interact goes on, around the end")
	_press(screen, TPad.DPAD_LEFT)
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_INSTANT, "pad: left goes back, around to the last")
	var last_row: TOptionRow = screen.option_rows[screen.option_rows.size() - 1]
	screen.select_item(last_row)
	await _frames(3)
	check(screen.scroll.get_global_rect().grow(1.0).encloses(last_row.get_global_rect()), "pad: the list scrolls to the selected row")
	check(screen.scroll.scroll_vertical > 0, "pad: the list is scrolled (%d)" % screen.scroll.scroll_vertical)
	_press(screen, TPad.DPAD_DOWN)
	check(screen.selected_item() == screen.reset_button and screen.hint_label.text == "", "pad: down from the last row reaches reset")
	screen.reset_hint_key = "TEST_RESET_HINT"
	screen.back_hint_key = "TEST_BACK_HINT"
	screen._selection_changed()
	check_eq(screen.hint_label.text, "TEST_RESET_HINT", "hint: the reset button shows its hint when one is set")
	screen.select_item(screen.back_button)
	check_eq(screen.hint_label.text, "TEST_BACK_HINT", "hint: the back button shows its hint when one is set")
	screen.reset_hint_key = ""
	screen.back_hint_key = ""
	screen.select_item(screen.reset_button)
	check_eq(screen.hint_label.text, "", "hint: without keys the buttons show nothing")
	_press(screen, TPad.DPAD_RIGHT)
	check(screen.selected_item() == screen.back_button, "pad: right goes from reset to back")
	_press(screen, TPad.DPAD_RIGHT)
	check(screen.selected_item() == screen.back_button, "pad: right on the last button stays")
	_press(screen, TPad.DPAD_LEFT)
	check(screen.selected_item() == screen.reset_button, "pad: left goes back to reset")
	_press(screen, TPad.A)
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_MID, "pad: interact on reset restores the defaults")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.selected, 0, "pad: down from the last item wraps to the first")
	_press(screen, TPad.DPAD_UP)
	check(screen.selected_item() == screen.back_button, "pad: up from the first item wraps to the last")
	_press(screen, TPad.A)
	check(not TGameScreens.any_open(), "pad: interact on back closes the screen")
	await _frames(2)
	screen = await _open(generic)
	_press(screen, TPad.B)
	check(not TGameScreens.any_open(), "pad: cancel closes the screen")
	await _frames(2)


func _test_persistence() -> void:
	var screen: TOptionsScreen = await _open(true)
	if screen == null:
		return
	(screen.row_of(TSettings.AUDIO_AMBIENCE) as TOptionRowSlider).slider.value = 0.3
	(screen.row_of(TSettings.TEXT_SPEED) as TOptionRowChoice).next_button.pressed.emit()
	(screen.row_of(TSettings.AUDIO_MONO) as TOptionRowChoice).next_button.pressed.emit()
	screen.close()
	await _frames(2)
	var file: ConfigFile = ConfigFile.new()
	check_eq(file.load(TSettings.user_path), OK, "persistence: the options file is written")
	check(is_equal_approx(float(file.get_value(TSettings.SECTION, String(TSettings.AUDIO_AMBIENCE), 1.0)), 0.3), "persistence: it holds the changed volume")
	check(not file.has_section_key(TSettings.SECTION, String(TSettings.LANGUAGE)), "persistence: the language stays in the locale file")
	check(not file.has_section_key(TSettings.SECTION, String(TSettings.AUDIO_MUSIC)), "persistence: untouched options are not written")
	TAudio.set_volume(TAudio.AMBIENCE, 1.0)
	TAudio.set_mono(false)
	TSettings.clear()
	TGameBoot.reset()
	TGameBoot.ensure()
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_AMBIENCE)), 0.3), "persistence: the volume comes back in a new run")
	check(is_equal_approx(TAudio.volume(TAudio.AMBIENCE), 0.3), "persistence: and is applied to its bus")
	check_eq(TSettings.value(TSettings.TEXT_SPEED), TSettings.TEXT_FAST, "persistence: the text speed comes back")
	check(TAudio.is_mono(), "persistence: the sound output comes back")
	screen = await _open(true)
	check(is_equal_approx((screen.row_of(TSettings.AUDIO_AMBIENCE) as TOptionRowSlider).slider.value, 0.3), "persistence: the screen shows the saved value")
	screen.reset_options()
	screen.close()
	await _frames(2)
	TSettings.clear()
	TGameBoot.reset()
	TGameBoot.ensure()
	check(is_equal_approx(float(TSettings.value(TSettings.AUDIO_AMBIENCE)), 1.0) and not TAudio.is_mono(), "persistence: a reset is saved too")
