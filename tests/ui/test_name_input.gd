extends TTest

const MODULE_BOOT: String = "res://addons/tessera_pokebw2/screens/name_input/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/name_input/bw2_name_input_screen.tscn"
const GENERIC_SCENE: String = "res://addons/tessera_runtime/screens/name_input/name_input_screen.tscn"
const SCRIPT: String = "res://addons/tessera_runtime/screens/name_input/t_name_input_screen.gd"
const BOX_ICON: String = "res://addons/tessera_pokebw2/art/bw2/ui/name_input/icon_box.png"

var results: Array = []
var closed_count: int = 0


func run() -> void:
	TGameScreens.close_all()
	TGameBoot.reset()
	TGameBoot.ensure()
	TNameInputScreen.forget_pages()
	_test_registered()
	_test_page()
	await _test_hides_pad()
	await _test_screen(true)
	if _has_module():
		await _test_screen(false)
		await _test_module_look()
	TGameScreens.close_all()
	TGameBoot.reset()
	TLocale.set_locale("en")
	await _stop_sounds()


func _stop_sounds() -> void:
	for node: Node in root.get_children():
		var player: AudioStreamPlayer = node as AudioStreamPlayer
		if player != null:
			player.stop()
			player.queue_free()
	await create_timer(0.3).timeout


func _has_module() -> bool:
	return ResourceLoader.exists(MODULE_BOOT)


func _tag(generic: bool) -> String:
	return "plain" if generic else "module"


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _type(screen: TNameInputScreen, character: String) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.unicode = character.unicode_at(0)
	screen._input(key)


func _key(screen: TNameInputScreen, keycode: Key) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = keycode
	screen._input(key)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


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
	target.notification(Control.NOTIFICATION_MOUSE_EXIT)


func _on_closed(value: Variant) -> void:
	closed_count += 1
	results.append(value)


func _open(generic: bool, screen_args: Dictionary, slide: bool = false) -> TNameInputScreen:
	var screen: TNameInputScreen = null
	if generic:
		screen = (load(GENERIC_SCENE) as PackedScene).instantiate() as TNameInputScreen
		if not slide:
			screen.slide_time = 0.0
		TGameScreens.push(self, screen, TNameInputScreen.SCREEN_ID, screen_args)
	else:
		screen = (load(TGameScreens.scene_path(TNameInputScreen.SCREEN_ID)) as PackedScene).instantiate() as TNameInputScreen
		if not slide:
			screen.slide_time = 0.0
		TGameScreens.push(self, screen, TNameInputScreen.SCREEN_ID, screen_args)
	screen.closed.connect(_on_closed)
	await _frames(3)
	return screen


func _last_result() -> Variant:
	return results[results.size() - 1] if not results.is_empty() else "<none>"


func _test_registered() -> void:
	check(TGameBoot.booted().has("res://addons/tessera_runtime/screens/name_input/tessera_boot.gd"), "boot: the runtime's text entry boot script ran")
	check(TGameScreens.has(TNameInputScreen.SCREEN_ID), "boot: name_input has a scene")
	var expected: String = MODULE_SCENE if _has_module() else GENERIC_SCENE
	check_eq(TGameScreens.scene_path(TNameInputScreen.SCREEN_ID), expected, "boot: the module's scene replaces the plain one when the module is present")


func _test_page() -> void:
	var page: TNameInputPage = TNameInputPage.new()
	page.rows = PackedStringArray(["ab ", "cd"])
	check_eq(page.row(0), "ab ", "page: rows are returned as written")
	check_eq(page.row(5), "", "page: a row past the end is empty")
	check(not page.has_shift() and page.row(1, true) == "cd", "page: without shift rows, shift changes nothing")
	page.shift_rows = PackedStringArray(["AB ", "CD"])
	check(page.has_shift() and page.row(1, true) == "CD", "page: shift rows are used while shifted")
	check(page.has_character("a") and page.has_character("D") and not page.has_character("z"), "page: knows its characters")


func _test_screen(generic: bool) -> void:
	var tag: String = _tag(generic)
	await _test_layout(generic, tag)
	await _test_pad(generic, tag)
	await _test_limits(generic, tag)
	await _test_confirm(generic, tag)
	await _test_pointer(generic, tag)
	await _test_keyboard(generic, tag)
	await _test_pages(generic, tag)
	await _test_field_and_picture(generic, tag)


func _test_layout(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 5})
	check(screen != null and screen.is_top(), "%s layout: the screen opens" % tag)
	check_eq(screen.get_script(), load(SCRIPT), "%s layout: it runs the runtime's script" % tag)
	check_eq(screen.offered.size(), 4, "%s layout: four pages are offered by default" % tag)
	check_eq(screen.tab_keys.size(), 4, "%s layout: one tab per page" % tag)
	check_eq(screen.current_page().id, &"upper", "%s layout: it opens on the first page" % tag)
	check_eq(screen.board.character_keys.size(), 65, "%s layout: the letter page has 5 rows of 13 keys" % tag)
	check_eq(screen.slot_nodes.size(), 5, "%s layout: one slot per character of the maximum length" % tag)
	check(screen.slots.visible and not screen.field.visible, "%s layout: a short text is shown as slots" % tag)
	check(screen.selected_item() == screen.key_of("A"), "%s layout: the cursor starts on the first key" % tag)
	check_eq(screen.prompt_label.text, "What is your name?", "%s layout: the default prompt is shown translated" % tag)
	check(screen.cursor != null and screen.cursor.visible and screen.cursor.get_global_rect().intersects(screen.key_of("A").get_global_rect()), "%s layout: the cursor node is over the selected key" % tag)
	check(screen.picture_button == null or not screen.picture_button.visible, "%s layout: no picture button without a picture" % tag)
	var rows: Dictionary[int, int] = {}
	for key: TNameInputKey in screen.board.character_keys:
		var y: int = roundi(key.get_global_rect().position.y)
		rows[y] = int(rows.get(y, 0)) + 1
	check_eq(rows.size(), 5, "%s layout: the keys are laid out in five rows (%s)" % [tag, rows])
	var inside: bool = true
	for item: Control in screen.items:
		inside = inside and Rect2(0, 0, 640, 360).encloses(item.get_global_rect())
	check(inside, "%s layout: every key is inside the 640x360 screen" % tag)
	var font_ok: String = ""
	for page: TNameInputPage in screen.offered:
		screen.switch_page(screen.offered.find(page))
		for key: TNameInputKey in screen.board.character_keys:
			if key.character != " " and not key.label.get_theme_font(&"font").has_char(key.character.unicode_at(0)):
				font_ok += key.character
	check_eq(font_ok, "", "%s layout: the key font has every character of every page" % tag)
	TLocale.set_locale("es")
	await _frames(2)
	check_eq(screen.prompt_label.text, "¿Cómo te llamas?", "%s layout: the prompt follows the language" % tag)
	TLocale.set_locale("en")
	screen.close()
	await _frames(2)


func _test_pad(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 8})
	_press(screen, TPad.A)
	check_eq(screen.text, "A", "%s pad: interact writes the key under the cursor" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	check(screen.selected_item() == screen.key_of("B"), "%s pad: right moves to the next key" % tag)
	_press(screen, TPad.A)
	check_eq(screen.text, "AB", "%s pad: and interact writes it" % tag)
	check_eq(screen.slot_nodes[1].character_label.text, "B", "%s pad: the slot shows the character" % tag)
	check(screen.slot_nodes[2].caret.visible and not screen.slot_nodes[1].caret.visible, "%s pad: the mark is on the next position" % tag)
	_press(screen, TPad.DPAD_LEFT)
	_press(screen, TPad.DPAD_LEFT)
	check(screen.selected_item() == screen.key_of("."), "%s pad: left from the first key wraps to the end of the row" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	check(screen.selected_item() == screen.key_of("A"), "%s pad: right from the last key wraps to the start" % tag)
	_press(screen, TPad.DPAD_DOWN)
	check(screen.selected_item() == screen.key_of("K"), "%s pad: down moves to the row below" % tag)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	check(screen.selected_item() == screen.tab_keys[0], "%s pad: up from the first row wraps to the bottom row" % tag)
	_press(screen, TPad.DPAD_DOWN)
	check(screen.selected_item() == screen.key_of("A"), "%s pad: and down from the bottom row wraps to the first" % tag)
	screen.select_item(screen.key_of("8"))
	_press(screen, TPad.DPAD_DOWN)
	var below: TNameInputKey = screen.selected_item() as TNameInputKey
	check(below != null and below.kind != TNameInputKey.Kind.CHARACTER and below.kind != TNameInputKey.Kind.PAGE, "%s pad: down from the last row of keys lands on a wide key" % tag)
	_press(screen, TPad.DPAD_UP)
	check(screen.selected_item() == screen.key_of("8"), "%s pad: going back up returns to the column it came from" % tag)
	_press(screen, TPad.B)
	check_eq(screen.text, "A", "%s pad: cancel deletes the last character" % tag)
	_press(screen, TPad.B)
	_press(screen, TPad.B)
	check(screen.text.is_empty() and screen.is_top(), "%s pad: cancel on an empty text does not close the screen" % tag)
	_press(screen, TPad.X)
	check_eq(screen.current_page().id, &"lower", "%s pad: menu shows the next page" % tag)
	check(screen.selected_item() == screen.tab_keys[1], "%s pad: and puts the cursor on its tab" % tag)
	check(screen.tab_keys[1].lit.visible and not screen.tab_keys[0].lit.visible, "%s pad: the tab of the page shown is lit" % tag)
	_press(screen, TPad.A)
	check_eq(screen.current_page().id, &"lower", "%s pad: interact on the tab of the page shown changes nothing" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	_press(screen, TPad.A)
	check_eq(screen.current_page().id, &"symbols", "%s pad: interact on another tab shows its page" % tag)
	_press(screen, TPad.X)
	check_eq(screen.current_page().id, &"qwerty", "%s pad: menu again reaches the last page" % tag)
	check_eq(screen.board.character_keys.size(), 27, "%s pad: the qwerty page has 10, 9 and 8 keys" % tag)
	var shift: TNameInputKey = screen.key_of_kind(TNameInputKey.Kind.SHIFT)
	check(shift != null and shift.visible, "%s pad: the qwerty page has a shift key" % tag)
	check(screen.key_of("q") != null and screen.key_of("Q") == null, "%s pad: it starts in lower case" % tag)
	screen.select_item(shift)
	_press(screen, TPad.A)
	check(screen.shifted and screen.key_of("Q") != null and screen.key_of("q") == null, "%s pad: shift switches the keys to capitals" % tag)
	check(shift.lit.visible or screen.selected_item() == shift, "%s pad: shift stays lit while on" % tag)
	check(screen.selected_item() == shift, "%s pad: the cursor stays on shift" % tag)
	screen.select_item(screen.key_of("G"))
	_press(screen, TPad.DPAD_DOWN)
	var under: TNameInputKey = screen.selected_item() as TNameInputKey
	check(under != null and under.kind == TNameInputKey.Kind.CHARACTER and "VB".contains(under.character), "%s pad: down on the staggered rows goes to the key below (%s)" % [tag, under.character if under != null else ""])
	_press(screen, TPad.DPAD_UP)
	check(screen.selected_item() == screen.key_of("G"), "%s pad: and up returns to the same key" % tag)
	_press(screen, TPad.A)
	check_eq(screen.text, "G", "%s pad: capitals are written while shifted" % tag)
	screen.select_item(screen.key_of_kind(TNameInputKey.Kind.SPACE))
	_press(screen, TPad.A)
	check_eq(screen.text, "G ", "%s pad: the space key writes a space" % tag)
	_press(screen, TPad.X)
	check_eq(screen.current_page().id, &"upper", "%s pad: menu on the last page goes back to the first" % tag)
	check(not screen.shifted, "%s pad: shift is off on a page without shift" % tag)
	screen.select_item(screen.key_of("A"))
	_press(screen, TPad.PLUS)
	var confirm: TNameInputKey = screen.selected_item() as TNameInputKey
	check(confirm != null and confirm.kind == TNameInputKey.Kind.CONFIRM, "%s pad: pause puts the cursor on the confirm key" % tag)
	screen.select_item(screen.key_of("Z"))
	screen.select_item(screen.board.character_keys[7 + 26])
	_press(screen, TPad.A)
	check_eq(screen.text, "G  ", "%s pad: a blank key writes a space" % tag)
	screen.close()
	await _frames(2)
	screen = await _open(generic, {"max_length": 8}, true)
	_press(screen, TPad.X)
	check(screen.is_switching and screen.current_page().id == &"upper", "%s pad: with the slide, the page changes after the keys leave" % tag)
	_press(screen, TPad.A)
	check(screen.text.is_empty(), "%s pad: nothing is written while the keys slide" % tag)
	await create_timer(0.6).timeout
	check(not screen.is_switching and screen.current_page().id == &"lower", "%s pad: the slide ends on the new page" % tag)
	check(is_equal_approx(screen.board.sliding.modulate.a, 1.0), "%s pad: the keys are fully shown again" % tag)
	screen.close()
	await _frames(2)


func _test_limits(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 3, "text": "ABCDE"})
	check_eq(screen.text, "ABC", "%s limits: the starting text is cut to the maximum length" % tag)
	check(not screen.has_room(), "%s limits: a full text has no room" % tag)
	_press(screen, TPad.A)
	check_eq(screen.text, "ABC", "%s limits: a full text takes no more characters" % tag)
	var confirm: TNameInputKey = screen.selected_item() as TNameInputKey
	check(confirm != null and confirm.kind == TNameInputKey.Kind.CONFIRM, "%s limits: the cursor goes to the confirm key when full" % tag)
	_press(screen, TPad.B)
	screen.select_item(screen.key_of("Z"))
	_press(screen, TPad.A)
	check_eq(screen.text, "ABZ", "%s limits: after deleting there is room again" % tag)
	confirm = screen.selected_item() as TNameInputKey
	check(confirm != null and confirm.kind == TNameInputKey.Kind.CONFIRM, "%s limits: writing the last character moves the cursor to confirm" % tag)
	_press(screen, TPad.A)
	await _frames(2)
	check_eq(_last_result(), "ABZ", "%s limits: confirm closes with the text as the result" % tag)
	check(not TGameScreens.any_open(), "%s limits: and the screen is closed" % tag)
	screen = await _open(generic, {"max_length": 0})
	check(screen.is_unlimited() and screen.has_room(), "%s limits: a maximum length of 0 is no limit" % tag)
	for i: int in 60:
		screen.type_character("W")
	check_eq(screen.text.length(), 60, "%s limits: an unlimited text keeps growing" % tag)
	check(screen.selected_item() == screen.key_of("A"), "%s limits: and the cursor never jumps to confirm" % tag)
	screen.close()
	await _frames(2)


func _test_confirm(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 7})
	var before: int = closed_count
	check(not screen.confirm(), "%s confirm: an empty text is not accepted" % tag)
	check(screen.is_top() and closed_count == before, "%s confirm: the screen stays open" % tag)
	check_eq(screen.prompt_label.text, "Please enter a name.", "%s confirm: and it says why" % tag)
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.prompt_label.text, "What is your name?", "%s confirm: the next input shows the prompt again" % tag)
	screen.type_character(" ")
	check(not screen.confirm(), "%s confirm: only spaces counts as empty" % tag)
	screen.close()
	await _frames(2)
	check(_last_result() == null, "%s confirm: closing from code gives a null result" % tag)
	screen = await _open(generic, {"max_length": 7, "default": "Nate"})
	screen.confirm()
	await _frames(2)
	check_eq(_last_result(), "Nate", "%s confirm: an empty text gives the default text" % tag)
	screen = await _open(generic, {"max_length": 7, "allow_empty": true, "text": "Rex"})
	check_eq(screen.text, "Rex", "%s confirm: the starting text is shown" % tag)
	_press(screen, TPad.B)
	_press(screen, TPad.B)
	_press(screen, TPad.B)
	_press(screen, TPad.PLUS)
	_press(screen, TPad.A)
	await _frames(2)
	check_eq(_last_result(), "", "%s confirm: an empty text is the result when it is allowed" % tag)
	screen = await _open(generic, {"max_length": 7, "allow_cancel": true, "text": "A"})
	_press(screen, TPad.B)
	check(screen.is_top() and screen.text.is_empty(), "%s confirm: with cancel allowed, cancel still deletes first" % tag)
	_press(screen, TPad.B)
	await _frames(2)
	check(_last_result() == null and not TGameScreens.any_open(), "%s confirm: cancel on an empty text closes with null when allowed" % tag)
	screen = await _open(generic, {"prompt": "NAME_INPUT_PROMPT_NICKNAME", "prompt_args": {"name": "Snivy"}, "max_length": 10})
	check_eq(screen.prompt_label.text, "Snivy's nickname?", "%s confirm: the prompt takes its placeholders from the args" % tag)
	check_eq(screen.slot_nodes.size(), 10, "%s confirm: ten characters still use slots" % tag)
	screen.close()
	await _frames(2)
	screen = await _open(generic, {"max_length": 7, "max_digits": 2, "text": "Ab123"})
	check(not screen.confirm(), "%s confirm: more digits than max_digits is not accepted" % tag)
	check_eq(screen.prompt_label.text, "A name can have at most 2 digits.", "%s confirm: and it says how many are allowed" % tag)
	screen.delete_last()
	check(screen.confirm(), "%s confirm: max_digits digits are accepted" % tag)
	await _frames(2)
	check_eq(_last_result(), "Ab12", "%s confirm: with the text written" % tag)
	screen = await _open(generic, {"max_length": 7, "text": "Bad"})
	screen.blocked_words = PackedStringArray(["BAD"])
	var blocked_before: int = closed_count
	check(not screen.confirm() and closed_count == blocked_before, "%s confirm: a blocked word is not accepted, whatever its case" % tag)
	screen.type_character("a")
	check(screen.confirm(), "%s confirm: a text that only contains it is" % tag)
	await _frames(2)
	screen = await _open(generic, {"max_length": 7, "text": "Ab"})
	check(screen.toggle_last_case() and screen.text == "AB", "%s case: the last letter turns into a capital" % tag)
	check(screen.toggle_last_case() and screen.text == "Ab", "%s case: and back" % tag)
	_press(screen, TPad.R)
	check_eq(screen.text, "AB", "%s case: R does it" % tag)
	screen.type_character("1")
	check(not screen.toggle_last_case() and screen.text == "AB1", "%s case: a digit has no other case" % tag)
	screen.close()
	await _frames(2)


func _test_pointer(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 6})
	var key: TNameInputKey = screen.key_of("C")
	var hover: InputEventMouseMotion = InputEventMouseMotion.new()
	hover.position = key.get_global_rect().get_center()
	screen._input(hover)
	check(screen.selected_item() == key, "%s pointer: pointing at a key puts the cursor on it" % tag)
	_click_on(key)
	check_eq(screen.text, "C", "%s pointer: a click on a key writes it" % tag)
	_click_on(screen.key_of("Ñ"))
	check_eq(screen.text, "CÑ", "%s pointer: accented and Spanish keys too" % tag)
	_click_on(screen.key_of_kind(TNameInputKey.Kind.DELETE))
	check_eq(screen.text, "C", "%s pointer: a click on delete deletes" % tag)
	_click_on(screen.tab_keys[1])
	check_eq(screen.current_page().id, &"lower", "%s pointer: a click on a tab shows its page" % tag)
	_click_on(screen.key_of("m"))
	_click_on(screen.key_of("w"))
	check_eq(screen.text, "Cmw", "%s pointer: the new page's keys are written" % tag)
	_click_on(screen.tab_keys[3])
	_click_on(screen.key_of_kind(TNameInputKey.Kind.SHIFT))
	_click_on(screen.key_of("Q"))
	check_eq(screen.text, "CmwQ", "%s pointer: shift and a key by click" % tag)
	_click_on(screen.key_of_kind(TNameInputKey.Kind.CONFIRM))
	await _frames(2)
	check_eq(_last_result(), "CmwQ", "%s pointer: a click on confirm closes with the text" % tag)
	check(not TGameScreens.any_open(), "%s pointer: and the screen is closed" % tag)


func _test_keyboard(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 8})
	_key(screen, KEY_ENTER)
	check(screen.is_top() and screen.text.is_empty() and screen.message.is_empty(), "%s keyboard: Enter before typing is left to the pad" % tag)
	for character: String in ["H", "o", "l", "a", " ", "ñ", "Á", "¿"]:
		_type(screen, character)
	check_eq(screen.text, "Hola ñÁ¿", "%s keyboard: typing writes characters of any offered page" % tag)
	check_eq(screen.current_page().id, &"upper", "%s keyboard: without changing the page shown" % tag)
	_type(screen, "x")
	check_eq(screen.text, "Hola ñÁ¿", "%s keyboard: a full text takes no more" % tag)
	_key(screen, KEY_BACKSPACE)
	_key(screen, KEY_BACKSPACE)
	check_eq(screen.text, "Hola ñ", "%s keyboard: Backspace deletes" % tag)
	_type(screen, "ж")
	_type(screen, "\t")
	check_eq(screen.text, "Hola ñ", "%s keyboard: characters that are on no offered page are ignored" % tag)
	var held: InputEventKey = InputEventKey.new()
	held.pressed = true
	held.unicode = "z".unicode_at(0)
	held.ctrl_pressed = true
	screen._input(held)
	check_eq(screen.text, "Hola ñ", "%s keyboard: shortcuts with Control are not typed" % tag)
	_key(screen, KEY_ENTER)
	await _frames(2)
	check_eq(_last_result(), "Hola ñ", "%s keyboard: Enter after typing accepts the text" % tag)
	screen = await _open(generic, {"max_length": 8})
	screen.keyboard_typing = false
	_type(screen, "a")
	_key(screen, KEY_BACKSPACE)
	check(screen.text.is_empty(), "%s keyboard: typing can be turned off" % tag)
	screen.close()
	await _frames(2)


func _test_pages(generic: bool, tag: String) -> void:
	var screen: TNameInputScreen = await _open(generic, {"max_length": 4, "pages": [&"symbols"]})
	check_eq(screen.offered.size(), 1, "%s pages: args.pages picks pages by id" % tag)
	check_eq(screen.tab_keys.size(), 0, "%s pages: a single page shows no tabs" % tag)
	_type(screen, "a")
	check(screen.text.is_empty(), "%s pages: typing a character of a page that is not offered does nothing" % tag)
	_type(screen, "?")
	check_eq(screen.text, "?", "%s pages: typing one of the offered page works" % tag)
	_press(screen, TPad.X)
	check_eq(screen.current_page().id, &"symbols", "%s pages: menu does nothing with one page" % tag)
	screen.close()
	await _frames(2)
	var digits: TNameInputPage = TNameInputPage.new()
	digits.id = &"digits"
	digits.tab_label = "123"
	digits.rows = PackedStringArray(["123", "456", "789", "0"])
	screen = await _open(generic, {"max_length": 4, "pages": [digits, &"lower"], "page": &"lower"})
	check_eq(screen.offered.size(), 2, "%s pages: args.pages takes page resources and ids together" % tag)
	check_eq(screen.current_page().id, &"lower", "%s pages: args.page chooses the page shown first" % tag)
	check_eq(screen.tab_keys[0].label.text, "123", "%s pages: the tab shows the page's label" % tag)
	_click_on(screen.tab_keys[0])
	check_eq(screen.board.character_keys.size(), 10, "%s pages: a page made in code shows its own keys" % tag)
	check(screen.selected_item() == screen.tab_keys[0], "%s pages: the cursor stays on the tab" % tag)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.A)
	check_eq(screen.text, "0", "%s pages: the cursor moves over rows of any length" % tag)
	screen.close()
	await _frames(2)
	TNameInputScreen.forget_pages()
	screen = await _open(generic, {"remember": &"player"})
	screen.switch_page(2)
	screen.close()
	await _frames(2)
	screen = await _open(generic, {"remember": &"player"})
	check_eq(screen.current_page().id, &"symbols", "%s pages: the page is remembered under args.remember" % tag)
	screen.close()
	await _frames(2)
	screen = await _open(generic, {"remember": &"box"})
	check_eq(screen.current_page().id, &"upper", "%s pages: each name remembers its own page" % tag)
	screen.close()
	await _frames(2)
	TNameInputScreen.forget_pages()


func _test_field_and_picture(generic: bool, tag: String) -> void:
	var picture: Texture2D = load(BOX_ICON) as Texture2D if ResourceLoader.exists(BOX_ICON) else PlaceholderTexture2D.new()
	var screen: TNameInputScreen = await _open(generic, {"max_length": 60, "text": "Hi", "picture": picture, "picture_text": "Box 1"})
	check(screen.field.visible and not screen.slots.visible, "%s field: a long text is shown in the field" % tag)
	check_eq(screen.field_label.text, "Hi", "%s field: with the starting text" % tag)
	check_eq(screen.counter_label.text, "2/60", "%s field: and a counter" % tag)
	check(screen.counter_label.visible, "%s field: the counter is visible" % tag)
	check(is_equal_approx(screen.field_label.position.x, 0.0), "%s field: a text that fits is not moved" % tag)
	check_eq(screen.picture_rect.texture, picture, "%s picture: the texture is shown" % tag)
	check(screen.picture_button.visible, "%s picture: its button is there" % tag)
	_click_on(screen.picture_button)
	check_eq(screen.text, "Box 1", "%s picture: pressing the picture writes its text" % tag)
	for i: int in 50:
		screen.type_character("W")
	await _frames(2)
	check_eq(screen.counter_label.text, "55/60", "%s field: the counter follows the text" % tag)
	check(screen.field_label.position.x < 0.0, "%s field: a text that does not fit moves left" % tag)
	var end: float = screen.field_label.position.x + screen.field_label.size.x
	check(end <= screen.field.size.x and end > screen.field.size.x * 0.5, "%s field: so its end stays in view (%s of %s)" % [tag, end, screen.field.size.x])
	check(screen.field.clip_contents, "%s field: the field clips what does not fit" % tag)
	screen.close()
	await _frames(2)
	var holder_scene: PackedScene = PackedScene.new()
	var made: ColorRect = ColorRect.new()
	made.name = "Made"
	holder_scene.pack(made)
	made.free()
	screen = await _open(generic, {"max_length": 0, "picture": holder_scene})
	check(screen.picture_holder.has_node("Made"), "%s picture: a scene is added to the picture holder" % tag)
	check_eq(screen.counter_label.text, "0", "%s field: an unlimited text counts without a total" % tag)
	screen.close()
	await _frames(2)


func _test_module_look() -> void:
	var screen: TNameInputScreen = TGameScreens.open(self, TNameInputScreen.SCREEN_ID, {"max_length": 7}) as TNameInputScreen
	await _frames(3)
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module look: opening by id shows the module's scene")
	if screen == null:
		return
	screen.slide_time = 0.0
	var key: TNameInputKey = screen.key_of("A")
	check_eq(key.size, Vector2(32, 48), "module look: keys are B2W2 keys at 2x")
	check_eq(key.get_global_rect().position, Vector2(112, 72), "module look: the first key is where B2W2 has it")
	var font: Font = key.label.get_theme_font(&"font")
	check(font != null and font.resource_path.ends_with("power_clear.ttf"), "module look: keys use the DS text font (%s)" % (font.resource_path if font != null else ""))
	check_eq(key.label.get_theme_font_size(&"font_size"), 26, "module look: at twice its native size")
	check(key.label.material == null, "module look: no shader on the text")
	check_eq(screen.tab_keys[0].get_global_rect(), Rect2(112, 312, 48, 48), "module look: tabs are B2W2 tabs at 2x")
	var delete: TNameInputKey = screen.key_of_kind(TNameInputKey.Kind.DELETE)
	check_eq(delete.get_global_rect(), Rect2(304, 312, 112, 48), "module look: delete is where B2W2 has it")
	check(screen.sound_cursor != null and screen.sound_accept != null and screen.sound_error != null, "module look: it has the B2W2 sounds")
	check_eq(screen.slot_nodes.size(), 7, "module look: seven slots for a player name")
	var slots_rect: Rect2 = screen.slot_nodes[0].get_global_rect().merge(screen.slot_nodes[6].get_global_rect())
	check(is_equal_approx(slots_rect.get_center().x, 320.0), "module look: short names are centred as in B2W2 (%s)" % slots_rect.get_center().x)
	screen.switch_page(2)
	check(screen.key_of("♂") != null and screen.key_of("♪") != null, "module look: the symbol page is the module's own")
	screen.switch_page(3)
	check_eq(screen.key_of("q").get_global_rect().position, Vector2(144, 120), "module look: the qwerty rows are where B2W2 has them")
	screen.close()
	await _frames(2)


func _test_hides_pad() -> void:
	TGameScreens.open(self, TNameInputScreen.SCREEN_ID, {"max_length": 7})
	await process_frame
	check(TTouchControls.hidden_by.has(TNameInputScreen.HIDES_PAD), "the on-screen pad hides while a name is written")
	TGameScreens.close_all()
	await process_frame
	await process_frame
	check(not TTouchControls.hidden_by.has(TNameInputScreen.HIDES_PAD), "and comes back after")
