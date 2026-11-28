extends TTest

const SLOW: int = 0
const FAST: int = 2


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/script/settings.cfg")
	TGameBoot.ensure()
	TMessage.set_style(null)
	_test_parser()
	_test_format()
	await _test_printing()
	await _test_speed_up()
	await _test_bw2_speeds()
	await _test_paging()
	await _test_codes()
	await _test_tap()
	await _test_choices_pad()
	await _test_choices_click()
	await _test_api()
	await _test_module_style()
	_release_all()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _sync() -> void:
	await physics_frame


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _press(pad: int) -> void:
	_event(pad, true)
	await _frames(2)
	_event(pad, false)
	await _frames(2)


func _release_all() -> void:
	for pad: int in [TPad.A, TPad.B, TPad.DPAD_UP, TPad.DPAD_DOWN]:
		_event(pad, false)


func _click(point: Vector2, down: bool = true) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = point
	event.global_position = point
	TGameScreens.host().viewport.push_input(event)


func _until_printed(screen: TMessageScreen, limit: int = 2000) -> int:
	var frames: int = 0
	while frames < limit and not screen.text.is_finished() and not screen.text.is_prompting():
		await physics_frame
		frames += 1
	return frames


func _test_parser() -> void:
	var ops: Array[TMessageParser.Op] = TMessageParser.parse("Hi\\nyou\\pNew{PAUSE 12}{WAIT}{COLOR RED}{SHADOW LIGHT_RED}x{FONT_SMALL}{UNKNOWN}")
	var kinds: PackedInt32Array = PackedInt32Array()
	for op: TMessageParser.Op in ops:
		kinds.append(op.kind)
	var c: int = TMessageParser.CHAR
	check_eq(kinds.slice(0, 10), PackedInt32Array([c, c, TMessageParser.NEWLINE, c, c, c, TMessageParser.PAGE, c, c, c]), "parser: line break and page")
	check_eq(kinds.slice(10, 15), PackedInt32Array([TMessageParser.PAUSE, TMessageParser.WAIT, TMessageParser.COLOR, TMessageParser.SHADOW, c]), "parser: pause, wait, colours")
	check_eq(ops[10].number, 12, "parser: pause frames")
	check_eq(ops[12].name, "RED", "parser: colour name")
	check_eq(ops[13].name, "LIGHT_RED", "parser: shadow name")
	check_eq(TMessageParser.plain("a{FONT_SMALL}b{UNKNOWN}"), "ab{UNKNOWN}", "parser: GBA codes are dropped, unknown ones stay")
	check_eq(TMessageParser.plain("a{PAUSE_30}b{COLOR_BLUE}c"), "abc", "parser: underscore form of the codes")
	check_eq(TMessageParser.plain("one\ntwo\n\nthree\fend\n"), "one two three end", "parser: real newlines, empty line and form feed")
	check_eq(TMessageParser.parse("a\\lb")[1].kind, TMessageParser.NEWLINE, "parser: \\l is a line break")


func _test_format() -> void:
	TMessage.player_name = ""
	check_eq(TMessage.format("Hi, {PLAYER}!"), "Hi, Player!", "format: default player name")
	TMessage.player_name = "Noa"
	TMessage.set_text_var("STR_VAR_1", "Potion")
	check_eq(TMessage.format("{PLAYER} got {STR_VAR_1}{STR_VAR_2}. {OTHER}"), "Noa got Potion. {OTHER}", "format: name, buffers, unknown kept")
	TMessage.register_placeholder("RIVAL", func() -> String: return "Hugh")
	check_eq(TMessage.format("{RIVAL}"), "Hugh", "format: registered placeholder")
	TMessage.unregister_placeholder("RIVAL")
	check_eq(TMessage.format("MESSAGE_YES"), "Yes", "format: a translation key is translated")
	check_eq(TMessage.format("NOT_A_KEY_AT_ALL"), "NOT_A_KEY_AT_ALL", "format: an unknown key stays")
	check_eq(TMessage.format("YES"), "YES", "format: plain upper case words are not keys")
	TMessage.player_name = ""
	TMessage.clear_text_vars()


func _test_printing() -> void:
	var screen: TMessageScreen = TMessage.open(self, "Hello", {"speed": SLOW})
	check(screen != null and TGameScreens.top() == screen, "printing: the message screen opens on top")
	if screen == null:
		return
	check(not screen.opaque, "printing: the map stays visible under the box")
	check(screen.frame.visible and not screen.choice_frame.visible and not screen.arrow.visible, "printing: only the text window shows")
	check_eq(screen.frame.size, Vector2(640, 96), "printing: the window spans the bottom of the screen")
	check_eq(screen.text.shown_text(), "", "printing: nothing printed before the first frame")
	await _sync()
	await _frames(1)
	check_eq(screen.text.shown_text(), "H", "printing: first letter on the first frame")
	await _frames(8)
	check_eq(screen.text.shown_text(), "H", "printing: slow waits 8 frames")
	await _frames(1)
	check_eq(screen.text.shown_text(), "He", "printing: second letter 9 frames later")
	TMessage.open(self, "Hello", {"speed": FAST})
	await _sync()
	await _frames(1)
	check_eq(screen.text.shown_text(), "H", "printing: a new text starts over")
	await _frames(4)
	check_eq(screen.text.shown_text(), "Hel", "printing: fast prints a letter every 2 frames")
	TSettings.set_value(TSettings.TEXT_SPEED, FAST, false)
	screen.speed_override = -1
	check_eq(screen.text_speed(), FAST, "printing: the speed is the player's option")
	TSettings.set_value(TSettings.TEXT_SPEED, 1, false)
	check_eq(screen.text_speed(), 1, "printing: the option is read each frame")
	var printed: Array[bool] = [false]
	screen.printed.connect(func() -> void: printed[0] = true)
	await _until_printed(screen)
	await _frames(1)
	check(screen.is_printed() and printed[0], "printing: printed fires when the text ends")
	check(TMessage.is_open(), "printing: the box waits for a press")
	await _press(TPad.A)
	check(not TMessage.is_open() and not TGameScreens.any_open(), "printing: interact closes it")


func _shown_after(text: String, speed: int, frames: int) -> int:
	var screen: TMessageScreen = TMessage.open(self, text, {"speed": speed})
	await _sync()
	await _frames(frames)
	var shown: int = screen.text.shown_text().length()
	screen.close()
	await _frames(2)
	return shown


func _test_bw2_speeds() -> void:
	TMessage.set_style(TBw2MessageStyle.build())
	var text: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZABCDEFGHIJ"
	check_eq(await _shown_after(text, SLOW, 8), 3, "pokebw2 speeds: slow prints a letter every 4 frames (3 in the 9 frames from the opening one)")
	check_eq(await _shown_after(text, 1, 8), 5, "pokebw2 speeds: mid prints a letter every 2 frames (5 in 9)")
	check_eq(await _shown_after(text, FAST, 8), 18, "pokebw2 speeds: fast prints 2 letters a frame (18 in 9)")
	check_eq(await _shown_after(text, TSettings.TEXT_INSTANT, 1), text.length(), "instant: the whole page on the first frame")
	var paged: TMessageScreen = TMessage.open(self, "First page.\\pSecond page.", {"speed": TSettings.TEXT_INSTANT})
	await _sync()
	await _frames(1)
	check_eq(paged.text.shown_text(), "First page.", "instant: stops at the page break")
	paged.close()
	await _frames(2)
	var option: TSettings.Option = TSettings.option(TSettings.TEXT_SPEED)
	var labels: PackedStringArray = PackedStringArray()
	for choice: TSettings.Choice in option.choices:
		labels.append(choice.label_key)
	check(labels.has("OPTIONS_TEXT_INSTANT") and labels.size() == 4, "instant: the fourth choice in the options")
	TMessage.set_style(null)


func _test_speed_up() -> void:
	_event(TPad.A, true)
	await _frames(2)
	var screen: TMessageScreen = TMessage.open(self, "ABCDEFGHIJKLMNOP", {"speed": SLOW})
	await _sync()
	await _frames(12)
	check(not screen.text.sped_up, "speed up: a button held since before the box does nothing")
	check_eq(screen.text.shown_text().length(), 2, "speed up: slow speed before the press")
	_event(TPad.A, false)
	_event(TPad.B, true)
	await _frames(2)
	check(screen.text.sped_up, "speed up: a new press speeds the text up")
	var start: int = screen.text.shown_text().length()
	await _frames(5)
	check_eq(screen.text.shown_text().length(), start + 5, "speed up: a letter per frame while held")
	_event(TPad.B, false)
	await _frames(2)
	start = screen.text.shown_text().length()
	await _frames(6)
	check(screen.text.shown_text().length() <= start + 1, "speed up: back to the option's speed when released")
	screen.text.skip()
	check(screen.text.is_finished(), "speed up: skip prints the rest")
	screen.close()
	await _frames(2)


func _test_paging() -> void:
	var words: PackedStringArray = PackedStringArray()
	for i: int in 60:
		words.append("word%d" % i)
	var screen: TMessageScreen = TMessage.open(self, " ".join(words) + "\\pSecond page.", {"speed": FAST})
	var rows: int = screen.text.visible_lines()
	check(rows >= 2, "paging: the window holds at least two lines (%d)" % rows)
	await _until_printed(screen)
	check(screen.text.state == TMessageText.PROMPT_SCROLL, "paging: a full window waits to scroll")
	await _frames(1)
	check(screen.arrow.visible, "paging: the arrow shows while it waits")
	var lines: PackedStringArray = screen.text.shown_lines()
	check_eq(lines.size(), rows, "paging: every line is used")
	var width: float = screen.text.size.x
	var font: Font = screen.text.text_font()
	var fits: bool = true
	for line: String in lines:
		fits = fits and font.get_string_size(line.strip_edges(false, true), HORIZONTAL_ALIGNMENT_LEFT, -1, screen.text.font_size()).x <= width + 1.0
		fits = fits and not line.begins_with(" ")
	check(fits, "paging: lines are broken between words to fit the window")
	check(lines[0].begins_with("word0 word1"), "paging: the text starts on the first line")
	var arrow_y: float = screen.arrow.position.y
	var moved: bool = false
	for i: int in 30:
		await _frames(1)
		moved = moved or screen.arrow.position.y != arrow_y
	check(moved, "paging: the arrow bounces")
	check_eq(screen.text.shown_lines().size(), rows, "paging: nothing more is printed while it waits")
	var second: String = lines[1]
	await _press(TPad.A)
	await _until_printed(screen)
	check(not screen.arrow.visible or screen.text.is_prompting(), "paging: the arrow hides while printing")
	check_eq(screen.text.shown_lines()[0], second, "paging: a press scrolls one line up")
	check_eq(screen.text.shown_lines().size(), rows, "paging: and prints the next line")
	var guard: int = 0
	while screen.text.state != TMessageText.PROMPT_PAGE and guard < 80:
		await _press(TPad.B)
		await _until_printed(screen)
		guard += 1
	check(screen.text.state == TMessageText.PROMPT_PAGE, "paging: the end of a page waits (cancel advances too)")
	check(screen.text.shown_text().ends_with("word59"), "paging: the whole first page was shown")
	await _press(TPad.A)
	await _until_printed(screen)
	check_eq(screen.text.shown_lines(), PackedStringArray(["Second page."]), "paging: a new page clears the window")
	await _frames(1)
	check(screen.is_printed() and not screen.arrow.visible, "paging: no arrow at the end of the text")
	await _press(TPad.B)
	check(not TMessage.is_open(), "paging: cancel closes the box at the end")


func _test_codes() -> void:
	var style: TMessageStyle = TMessage.style()
	var screen: TMessageScreen = TMessage.open(self, "A{PAUSE 20}B{WAIT}C{COLOR RED}D", {"speed": FAST})
	await _sync()
	await _frames(1)
	check_eq(screen.text.shown_text(), "A", "codes: before the pause")
	await _frames(15)
	check_eq(screen.text.shown_text(), "A", "codes: the pause holds the text")
	await _frames(12)
	check_eq(screen.text.shown_text(), "AB", "codes: then it goes on")
	await _frames(10)
	check(screen.text.state == TMessageText.WAITING and screen.text.shown_text() == "AB", "codes: {WAIT} waits for a press")
	check(not screen.arrow.visible, "codes: {WAIT} shows no arrow")
	await _press(TPad.A)
	await _until_printed(screen)
	check_eq(screen.text.shown_text(), "ABCD", "codes: the press goes on")
	check_eq(screen.text._colors[screen.text._colors.size() - 1], style.colors["RED"], "codes: {COLOR RED} colours the letters after it")
	check_eq(screen.text._colors[0], style.text_color, "codes: letters before keep the style's colour")
	screen.close()
	await _frames(2)


func _test_tap() -> void:
	var screen: TMessageScreen = TMessage.open(self, "First.\\pSecond.", {"speed": FAST})
	await _until_printed(screen)
	check(screen.text.state == TMessageText.PROMPT_PAGE, "tap: waiting at the end of the page")
	_click(Vector2(320, 100), true)
	await _frames(2)
	_click(Vector2(320, 100), false)
	await _until_printed(screen)
	check_eq(screen.text.shown_text(), "Second.", "tap: a click anywhere moves the text on")
	await _frames(2)
	_click(Vector2(200, 320), true)
	_click(Vector2(200, 320), false)
	await _frames(3)
	check(not TMessage.is_open(), "tap: a click on the box closes it at the end")


func _test_choices_pad() -> void:
	var screen: TMessageScreen = TMessage.open(self, "Pick one.", {"speed": FAST, "hold": true})
	await _until_printed(screen)
	await _frames(2)
	var presses: Array[int] = [0]
	screen.pressed.connect(func() -> void: presses[0] += 1)
	await _press(TPad.A)
	check(TMessage.is_open() and presses[0] == 1 and screen.presses == 1, "choices: a held box reports presses instead of closing")
	var got: Array[int] = []
	screen.chosen.connect(func(value: int) -> void: got.append(value))
	screen.ask(PackedStringArray(["Water", "Fire", "Grass"]), 1, 127)
	await _frames(2)
	check(screen.choice_frame.visible and screen.choice_count() == 3, "choices: one row per option")
	check_eq(screen.choice(2).option_text(), "Grass", "choices: rows show their text")
	check_eq(screen.selected_choice(), 1, "choices: the cursor starts on the default")
	check(screen.choice(1).selected and not screen.choice(0).selected, "choices: only the selected row shows the cursor")
	var frame_rect: Rect2 = screen.choice_frame.get_global_rect()
	check(frame_rect.size.x >= 80 and frame_rect.size.y >= screen.choice(0).size.y * 3, "choices: the window holds its rows (%s)" % frame_rect)
	check(frame_rect.end.y <= screen.frame.get_global_rect().position.y + 0.5 and frame_rect.end.x <= 640.0, "choices: the window sits over the text window")
	await _press(TPad.DPAD_DOWN)
	check_eq(screen.selected_choice(), 2, "choices: down moves the cursor")
	await _press(TPad.DPAD_DOWN)
	check_eq(screen.selected_choice(), 0, "choices: it wraps around")
	await _press(TPad.DPAD_UP)
	check_eq(screen.selected_choice(), 2, "choices: up wraps too")
	await _press(TPad.A)
	check_eq(got, [2] as Array[int], "choices: interact picks the selected one")
	check(not screen.is_choosing() and not screen.choice_frame.visible and screen.choice_count() == 0, "choices: the list goes away")
	screen.ask(PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"]), 0, 127)
	await _frames(1)
	check_eq(screen.choice(0).option_text(), "Yes", "choices: options are translated")
	await _press(TPad.B)
	check_eq(got, [2, 127] as Array[int], "choices: cancel gives the cancel value")
	screen.ask(PackedStringArray(["A", "B"]), 0, -1)
	await _press(TPad.B)
	check(screen.is_choosing(), "choices: cancel does nothing without a cancel value")
	screen.close()
	await _frames(2)


func _test_choices_click() -> void:
	var screen: TMessageScreen = TMessage.open(self, "", {"hold": true})
	await _frames(2)
	check(not screen.frame.visible, "click: no text window for an empty text")
	var got: Array[int] = []
	screen.chosen.connect(func(value: int) -> void: got.append(value))
	screen.ask(PackedStringArray(["One", "Two", "Three"]), 0, 127)
	await _frames(3)
	var target: Vector2 = screen.choice(2).get_global_rect().get_center()
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = target
	motion.global_position = target
	TGameScreens.host().viewport.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	TGameScreens.host().viewport.push_input(motion)
	await _frames(2)
	check_eq(screen.selected_choice(), 2, "click: pointing at a row selects it")
	_click(target, true)
	_click(target, false)
	await _frames(2)
	check_eq(got, [2] as Array[int], "click: a click on a row picks it")
	screen.ask(PackedStringArray(["One", "Two"]), 0, 127)
	await _frames(3)
	_click(Vector2(100, 100), true)
	_click(Vector2(100, 100), false)
	await _frames(2)
	check(screen.is_choosing(), "click: a click outside the rows picks nothing")
	screen.close()
	await _frames(2)


func _show(text: String, done: Array[bool]) -> void:
	await TMessage.show(self, text, {"speed": FAST})
	done[0] = true


func _ask(text: String, out: Array[int]) -> void:
	var yes: bool = await TMessage.ask(self, text, true, {"speed": FAST})
	out.append(1 if yes else 0)


func _choose(out: Array[int]) -> void:
	out.append(await TMessage.choose(self, "Which?", PackedStringArray(["a", "b", "c"]), 0, 9, {"speed": FAST}))


func _test_api() -> void:
	var done: Array[bool] = [false]
	_show("Hi {PLAYER}.", done)
	var screen: TMessageScreen = TMessage.box()
	await _until_printed(screen)
	check_eq(screen.text.shown_text(), "Hi Player.", "api: show prints the formatted text")
	await _frames(2)
	check(not done[0], "api: show waits for the player")
	await _press(TPad.A)
	check(done[0] and not TMessage.is_open(), "api: show returns when the box closes")
	var answers: Array[int] = []
	_ask("Sure?", answers)
	screen = TMessage.box()
	await _until_printed(screen)
	await _frames(3)
	check(screen.is_choosing() and screen.choice_count() == 2 and screen.choice(0).option_text() == "Yes", "api: ask shows Yes and No under the text")
	check_eq(screen.text.shown_text(), "Sure?", "api: the question stays while choosing")
	await _press(TPad.A)
	check_eq(answers, [1] as Array[int], "api: ask returns true for Yes")
	check(not TMessage.is_open(), "api: the box closes after the answer")
	_ask("Sure?", answers)
	screen = TMessage.box()
	await _until_printed(screen)
	await _frames(3)
	await _press(TPad.B)
	check_eq(answers, [1, 0] as Array[int], "api: cancel answers No")
	var picks: Array[int] = []
	_choose(picks)
	screen = TMessage.box()
	await _until_printed(screen)
	await _frames(3)
	await _press(TPad.DPAD_DOWN)
	await _press(TPad.A)
	check_eq(picks, [1] as Array[int], "api: choose returns the index")
	_choose(picks)
	screen = TMessage.box()
	await _until_printed(screen)
	await _frames(3)
	await _press(TPad.B)
	check_eq(picks, [1, 9] as Array[int], "api: choose returns the cancel value")
	check(not TGameScreens.any_open(), "api: nothing is left open")


func _test_module_style() -> void:
	var style: TMessageStyle = TBw2MessageStyle.build()
	check(style.frame != null and style.choice_frame != null and style.arrow != null and style.cursor != null, "module: the Emerald graphics load")
	check(style.font != null and style.font_size == 24 and style.shadow_offset == Vector2i(2, 2), "module: the Power Green font at twice its size, with a shadow of one font pixel")
	check_eq(Vector2i(style.frame.get_size()), Vector2i(40, 24), "module: the dialogue frame sheet")
	TMessage.set_style(style)
	var screen: TMessageScreen = TMessage.open(self, "Hello there!\\nSecond line.\\lThird line.", {"speed": FAST})
	check(screen.frame.texture == style.frame and screen.text.text_font() == style.font, "module: the screen wears the style")
	check_eq(screen.text.visible_lines(), 2, "module: two lines, as in Emerald")
	check_eq(screen.frame.content_rect(), Rect2(32, 16, 576, 64), "module: the text area inside the frame")
	await _until_printed(screen)
	check_eq(screen.text.shown_lines(), PackedStringArray(["Hello there!", "Second line."]), "module: two lines printed, then it waits")
	check(screen.text.state == TMessageText.PROMPT_SCROLL, "module: \\l waits and scrolls")
	await _frames(1)
	check(screen.arrow.visible and screen.arrow.texture == style.arrow, "module: Emerald's arrow")
	var expected: Vector2 = screen.text.global_position + screen.text.cursor_position()
	check(absf(screen.arrow.global_position.x - expected.x) < 0.5, "module: the arrow follows the text")
	_event(TPad.A, true)
	var scrolling: int = 0
	for i: int in 40:
		await _frames(1)
		if screen.text.state == TMessageText.SCROLLING:
			scrolling += 1
		elif scrolling > 0:
			break
	_event(TPad.A, false)
	check_eq(scrolling, 4, "module: a line of 32 pixels scrolls at 8 pixels a frame")
	await _until_printed(screen)
	check_eq(screen.text.shown_lines(), PackedStringArray(["Second line.", "Third line."]), "module: the text moved up one line")
	screen.ask(PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"]), 0, 1)
	await _frames(2)
	check_eq(screen.choice_frame.size, Vector2(112, 96), "module: the Yes/No window is Emerald's 7x6 tiles at 2x")
	check_eq(screen.choice_frame.get_global_rect().end, Vector2(592, 264), "module: at Emerald's place over the text window")
	screen.close()
	TMessage.set_style(null)
	await _frames(2)
