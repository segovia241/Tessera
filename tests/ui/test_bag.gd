extends TTest

const PLAIN: String = "res://addons/tessera_runtime/screens/bag/bag_screen.tscn"
const POTION: StringName = &"test_bag_potion"
const BAND: StringName = &"test_bag_band"
const ROPE: StringName = &"test_bag_rope"
const KEY: StringName = &"test_bag_key"
const HEAL_EFFECT: StringName = &"test_bag_heal"

static var uses: int = 0
static var gives: int = 0

var bag: TBag = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	_test_boot()
	_register_items()
	await _test_field_pad()
	await _test_field_click()
	await _test_give_mode()
	await _test_choose_mode()
	await _test_art()
	_test_two_looks()
	await _test_long_list()
	await _test_own_screens()
	await _test_sounds()
	TItemUse.unregister(HEAL_EFFECT)
	TGameScreens.close_all()
	await _frames(2)


static func use_heal(_screen: TGameScreen, _item: TItem) -> bool:
	uses += 1
	return true


static func give_test(_screen: TGameScreen, _item: TItem) -> bool:
	gives += 1
	return true


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _press(screen: TGameScreen, button: int) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(button)
	event.pressed = true
	screen._unhandled_input(event)


func _answer(limit: int = 3000) -> void:
	var frames: int = 0
	var idle: int = 0
	while frames < limit and idle < 6:
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		if box != null:
			idle = 0
			if box.is_choosing() and box.text.is_finished():
				box._action(&"interact")
			elif box.text.is_finished() or box.text.is_prompting():
				box.press()
		else:
			idle += 1
		await physics_frame
		frames += 1


func _item(id: StringName, pocket: StringName) -> TItem:
	var item: TItem = TItem.new()
	item.id = id
	item.name = String(id).capitalize()
	item.description = "About " + String(id)
	item.pocket = pocket
	TItems.register(item)
	return item


func _register_items() -> void:
	_item(POTION, TItems.POCKET_ITEMS).field_effect = HEAL_EFFECT
	_item(BAND, TItems.POCKET_ITEMS)
	_item(ROPE, TItems.POCKET_ITEMS).field_effect = &"test_bag_nothing"
	var key: TItem = _item(KEY, TItems.POCKET_KEY_ITEMS)
	key.key_item = true
	key.registrable = true
	key.countable = false
	TItemUse.register(HEAL_EFFECT, use_heal)
	TItemUse.set_give_handler(give_test)


func _fresh_bag() -> TBag:
	bag = TBag.new()
	bag.add(POTION, 5)
	bag.add(BAND)
	bag.add(ROPE)
	bag.add(KEY)
	return bag


func _open(screen_args: Dictionary) -> TBagScreen:
	var screen: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	var all_args: Dictionary = {"bag": bag, "pockets": [TItems.POCKET_ITEMS, TItems.POCKET_KEY_ITEMS]}
	all_args.merge(screen_args, true)
	TGameScreens.push(self, screen, TBagScreen.SCREEN_ID, all_args)
	return screen


func _ids(screen: TBagScreen) -> Array[StringName]:
	var list: Array[StringName] = []
	for entry: TBagActionButton in screen.action_buttons:
		list.append(entry.action_id)
	return list


func _test_boot() -> void:
	check(TGameScreens.has(TBagScreen.SCREEN_ID), "boot: the bag screen is registered")
	var entry: TStartMenu.Entry = TStartMenu.entry(TBagScreen.SCREEN_ID)
	check(entry != null and entry.order == 30 and entry.screen_id == TBagScreen.SCREEN_ID, "boot: the in-game menu has the bag at order 30")
	check(entry != null and tr(entry.title_key) == "Bag", "boot: its title is translated")


func _test_field_pad() -> void:
	_fresh_bag()
	var screen: TBagScreen = _open({"pocket": TItems.POCKET_ITEMS})
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	check_eq(screen.tabs.size(), 2, "field: one tab per pocket asked for")
	check_eq(screen.current_pocket(), TItems.POCKET_ITEMS, "field: it opens on the pocket asked for")
	check_eq(screen.item_rows.size(), 3, "field: the pocket's items are listed")
	check_eq(screen.item_rows[0].count_label.text, "×5", "field: with their quantity")
	check_eq(screen.item_rows[0].name_label.text, "Test Bag Potion", "field: and their name")
	check_eq(screen.description_label.text, "About test_bag_potion", "field: the selected item's description")
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.description_label.text, "About test_bag_band", "field: down selects the next item")
	check_eq(bag.cursor(TItems.POCKET_ITEMS), 1, "field: the bag remembers the cursor")
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.current_pocket(), TItems.POCKET_KEY_ITEMS, "field: right shows the next pocket")
	check(screen.tabs[1].is_current and not screen.tabs[0].is_current, "field: the tab follows")
	_press(screen, TPad.DPAD_LEFT)
	check(screen.current_pocket() == TItems.POCKET_ITEMS and screen.selected == 1, "field: left comes back, on the remembered item")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.A)
	check(screen.state == TBagScreen.State.ACTIONS, "field: interact opens the item's menu")
	check_eq(_ids(screen), [&"use", &"give", &"toss", &"cancel"] as Array[StringName], "field: Use, Give, Toss, Cancel")
	_press(screen, TPad.A)
	await _frames(1)
	check(uses == 1 and bag.count(POTION) == 4, "field: Use runs the effect and takes one")
	check(screen.state == TBagScreen.State.ITEMS and screen.selected == 0, "field: and comes back to the list")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	_press(screen, TPad.A)
	await _frames(1)
	check(TGameScreens.top() is TMessageScreen, "field: an item with no use here says so")
	await _answer()
	check(bag.count(ROPE) == 1 and screen.is_top() and screen.state == TBagScreen.State.ITEMS, "field: nothing is used")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.A)
	check_eq(_ids(screen), [&"give", &"toss", &"cancel"] as Array[StringName], "field: an item without a use has no Use")
	_press(screen, TPad.A)
	await _frames(1)
	check(gives == 1 and bag.count(BAND) == 0, "field: a given item leaves the bag")
	check_eq(screen.item_rows.size(), 2, "field: and the list")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	check(screen.state == TBagScreen.State.QUANTITY and screen.quantity_panel.visible, "field: Toss asks how many")
	check_eq(screen.quantity_label.text, "×1", "field: starting at one")
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_RIGHT)
	check_eq(screen.quantity, 4, "field: up adds one, right goes to the most there is")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	await _frames(1)
	check(TGameScreens.top() is TMessageScreen, "field: it asks before tossing")
	await _answer()
	check_eq(bag.count(POTION), 1, "field: yes tosses that many")
	check(screen.state == TBagScreen.State.ITEMS, "field: back to the list")
	_press(screen, TPad.DPAD_RIGHT)
	_press(screen, TPad.A)
	check_eq(_ids(screen), [&"register", &"cancel"] as Array[StringName], "field: a key item can only be registered")
	check_eq(screen.action_buttons[0].title_label.text, "BAG_ACTION_REGISTER", "field: Register")
	_press(screen, TPad.A)
	await _answer()
	check(bag.is_registered(KEY), "field: Register registers it")
	check(screen.item_rows[0].registered_mark.visible, "field: the row shows the mark")
	_press(screen, TPad.A)
	check_eq(screen.action_buttons[0].title_label.text, "BAG_ACTION_DESELECT", "field: then it offers Deselect")
	_press(screen, TPad.B)
	check(screen.state == TBagScreen.State.ITEMS and screen.is_top(), "field: cancel closes the item's menu")
	_press(screen, TPad.B)
	check_eq(results, [null] as Array[Variant], "field: cancel closes the bag with null")
	await _frames(2)


func _test_field_click() -> void:
	_fresh_bag()
	var screen: TBagScreen = _open({"pocket": TItems.POCKET_ITEMS})
	screen.tabs[1].button.pressed.emit()
	check_eq(screen.current_pocket(), TItems.POCKET_KEY_ITEMS, "click: a tab shows its pocket")
	screen.previous_pocket_button.pressed.emit()
	check_eq(screen.current_pocket(), TItems.POCKET_ITEMS, "click: the arrow buttons change pocket")
	screen.item_rows[1].button.pressed.emit()
	check(screen.state == TBagScreen.State.ACTIONS and screen.selected == 0, "click: a row opens its menu")
	check_eq(screen.action_item, BAND, "click: for that item")
	screen.action_buttons[screen.action_buttons.size() - 1].button.pressed.emit()
	check(screen.state == TBagScreen.State.ITEMS and screen.selected == 1, "click: Cancel comes back to the row")
	screen.item_rows[0].button.pressed.emit()
	screen.action_buttons[2].button.pressed.emit()
	check(screen.state == TBagScreen.State.QUANTITY, "click: Toss")
	screen.quantity_more.pressed.emit()
	screen.quantity_more.pressed.emit()
	screen.quantity_less.pressed.emit()
	check_eq(screen.quantity, 2, "click: the quantity buttons")
	screen.quantity_ok.pressed.emit()
	await _frames(1)
	await _answer()
	check_eq(bag.count(POTION), 3, "click: OK tosses")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	screen.close_button.pressed.emit()
	check_eq(results, [null] as Array[Variant], "click: the close button closes it")
	await _frames(2)


func _test_give_mode() -> void:
	_fresh_bag()
	var screen: TBagScreen = _open({"mode": TBagScreen.MODE_GIVE, "pokemon": 0, "pocket": TItems.POCKET_KEY_ITEMS})
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	check(screen.prompt_label.visible and screen.prompt_label.text == "BAG_PROMPT_GIVE", "give: the prompt says what for")
	_press(screen, TPad.A)
	await _frames(1)
	check(TGameScreens.top() is TMessageScreen, "give: a key item cannot be held")
	await _answer()
	check(results.is_empty() and bag.count(KEY) == 1, "give: and nothing leaves")
	_press(screen, TPad.DPAD_LEFT)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	check_eq(results, [String(BAND)] as Array[Variant], "give: interact closes with the item id")
	check_eq(bag.count(BAND), 0, "give: the item leaves the bag")
	await _frames(2)
	_fresh_bag()
	var clicked: TBagScreen = _open({"mode": TBagScreen.MODE_GIVE, "pokemon": 0})
	var got: Array[Variant] = []
	clicked.closed.connect(func(value: Variant) -> void: got.append(value))
	clicked.item_rows[0].button.pressed.emit()
	check(got == ([String(POTION)] as Array[Variant]) and bag.count(POTION) == 4, "give: a click gives too")
	await _frames(2)


func _test_choose_mode() -> void:
	_fresh_bag()
	var screen: TBagScreen = _open({"mode": TBagScreen.MODE_CHOOSE, "prompt": "BAG_PROMPT_GIVE", "pockets": [TItems.POCKET_KEY_ITEMS]})
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	check_eq(screen.tabs.size(), 1, "choose: only the pockets asked for")
	check_eq(screen.prompt_label.text, "BAG_PROMPT_GIVE", "choose: the prompt comes from args")
	_press(screen, TPad.A)
	check(results == ([String(KEY)] as Array[Variant]) and bag.count(KEY) == 1, "choose: it closes with the id and keeps the item")
	await _frames(2)
	var clicked: TBagScreen = _open({"mode": TBagScreen.MODE_CHOOSE, "pocket": TItems.POCKET_ITEMS})
	var got: Array[Variant] = []
	clicked.closed.connect(func(value: Variant) -> void: got.append(value))
	clicked.item_rows[2].button.pressed.emit()
	check_eq(got, [String(ROPE)] as Array[Variant], "choose: a click chooses")
	await _frames(2)
	var cancelled: TBagScreen = _open({"mode": TBagScreen.MODE_CHOOSE})
	var none: Array[Variant] = []
	cancelled.closed.connect(func(value: Variant) -> void: none.append(value))
	_press(cancelled, TPad.B)
	check_eq(none, [null] as Array[Variant], "choose: cancel gives null")
	await _frames(2)


func _test_art() -> void:
	_fresh_bag()
	var first: TBagArt = TBagArt.new()
	var second: TBagArt = TBagArt.new()
	var red: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var blue: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var green: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	first.open[TItems.POCKET_ITEMS] = red
	second.open[TItems.POCKET_ITEMS] = blue
	second.open[TItems.POCKET_KEY_ITEMS] = green
	second.normal[TItems.POCKET_ITEMS] = red
	var screen: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	screen.art = first
	screen.second_art = second
	TSave.state().set_var(&"player_gender", 1)
	TGameScreens.push(self, screen, TBagScreen.SCREEN_ID, {"bag": bag, "pockets": [TItems.POCKET_ITEMS, TItems.POCKET_KEY_ITEMS], "pocket": TItems.POCKET_ITEMS})
	check(screen.bag_picture.texture == blue, "art: the game state picks the second look")
	_press(screen, TPad.DPAD_RIGHT)
	check(screen.bag_picture.texture == green, "art: the picture changes with the pocket")
	screen.close()
	await _frames(2)
	TSave.state().set_var(&"player_gender", 0)
	var boy: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	boy.art = first
	boy.second_art = second
	TGameScreens.push(self, boy, TBagScreen.SCREEN_ID, {"bag": bag, "pocket": TItems.POCKET_ITEMS})
	check(boy.bag_picture.texture == red, "art: the first look otherwise")
	boy.close()
	await _frames(2)
	var forced: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	forced.art = first
	forced.second_art = second
	forced.look = TBagScreen.Look.SECOND
	TGameScreens.push(self, forced, TBagScreen.SCREEN_ID, {"bag": bag, "pocket": TItems.POCKET_ITEMS})
	check(forced.bag_picture.texture == blue, "art: the exported look wins over the game state")
	forced.close()
	await _frames(2)


func _test_two_looks() -> void:
	var row: TBagItemRow = TBagItemRow.new()
	var normal: Control = Control.new()
	var chosen: Control = Control.new()
	var dark_name: Label = Label.new()
	var light_name: Label = Label.new()
	var dark_count: Label = Label.new()
	var light_count: Label = Label.new()
	row.add_child(normal)
	row.add_child(chosen)
	normal.add_child(dark_name)
	normal.add_child(dark_count)
	chosen.add_child(light_name)
	chosen.add_child(light_count)
	row.name_label = dark_name
	row.count_label = dark_count
	row.more_name_labels = [light_name]
	row.more_count_labels = [light_count]
	row.normal_frame = normal
	row.selected_frame = chosen
	get_root().add_child(row)
	row.setup(POTION, TItems.item(POTION), 5, false)
	check(dark_name.text == light_name.text and light_name.text == "Test Bag Potion", "two looks: both name labels show the item")
	check(light_count.text == dark_count.text and light_count.text == "×5", "two looks: both count labels show the quantity")
	check(normal.visible and not chosen.visible, "two looks: a row not selected shows its normal look")
	row.set_selected(true)
	check(chosen.visible and not normal.visible, "two looks: a selected row shows only its selected look")
	row.free()
	var entry: TBagActionButton = TBagActionButton.new()
	var dark_title: Label = Label.new()
	var light_title: Label = Label.new()
	var plain: Control = Control.new()
	var lit: Control = Control.new()
	entry.add_child(plain)
	entry.add_child(lit)
	entry.title_label = dark_title
	entry.more_title_labels = [light_title]
	entry.normal_frame = plain
	entry.selected_frame = lit
	entry.setup(TBagScreen.ACTION_USE, "BAG_ACTION_USE")
	check(light_title.text == "BAG_ACTION_USE" and dark_title.text == "BAG_ACTION_USE", "two looks: both menu labels show the entry")
	check(plain.visible and not lit.visible, "two looks: a menu entry not selected shows its normal look")
	entry.set_selected(true)
	check(lit.visible and not plain.visible, "two looks: a selected menu entry shows only its selected look")
	entry.free()
	dark_title.free()
	light_title.free()


func _test_long_list() -> void:
	_fresh_bag()
	for i: int in 24:
		var id: StringName = StringName("test_bag_long_%02d" % i)
		_item(id, TItems.POCKET_ITEMS)
		bag.add(id)
	var screen: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	var above: Control = Control.new()
	var below: Control = Control.new()
	screen.add_child(above)
	screen.add_child(below)
	screen.more_above = above
	screen.more_below = below
	screen.beside_row_panels = [screen.action_panel as Control]
	screen.beside_row_offset = 3.0
	screen.beside_row_limits = Vector2(10, 350)
	TGameScreens.push(self, screen, TBagScreen.SCREEN_ID, {"bag": bag, "pockets": [TItems.POCKET_ITEMS], "pocket": TItems.POCKET_ITEMS})
	await _frames(4)
	check(not above.visible and below.visible, "long list: at the top only the mark below shows")
	screen.select(screen.items.size() - 1)
	await _frames(4)
	check(above.visible and not below.visible, "long list: at the end only the mark above shows")
	screen.select(screen.items.size() - 3)
	await _frames(4)
	var row: TBagItemRow = screen.selected_row()
	var row_top: float = row.get_global_rect().position.y - screen.get_global_rect().position.y
	screen.open_actions(row.item_id)
	await _frames(3)
	var panel: Control = screen.action_panel as Control
	var top: float = panel.global_position.y - screen.get_global_rect().position.y
	var height: float = maxf(panel.size.y, panel.get_combined_minimum_size().y)
	var expected: float = clampf(row_top + 3.0, 10.0, maxf(10.0, 350.0 - height))
	check(absf(top - expected) < 0.5, "long list: the item's menu opens beside its row (%s, %s)" % [top, expected])
	screen.close()
	await _frames(2)


func _test_own_screens() -> void:
	var own: TGameScreen = TGameScreen.new()
	own.name = "OwnParty"
	var packed: PackedScene = PackedScene.new()
	packed.pack(own)
	own.free()
	var host: TGameScreen = TGameScreen.new()
	host.own_screens = {&"test_bag_own": packed}
	TGameScreens.push(self, host, &"test_bag_host")
	var opened: TGameScreen = host.open(&"test_bag_own", {"mode": "choose"})
	check(opened != null and opened.name.begins_with("OwnParty") and opened.screen_id == &"test_bag_own", "own screens: a screen opens its own scene for an id")
	check(opened != null and str(opened.args.get("mode", "")) == "choose", "own screens: with the arguments given")
	TGameScreens.close(host)
	await _frames(2)


## Every press sounds, by touch as by the pad: the cursor and the pocket move, an item and its menu
## are chosen, the menu is left. Kuronia's bag has the Options screen's sounds.
func _test_sounds() -> void:
	_fresh_bag()
	var screen: TBagScreen = (load(PLAIN) as PackedScene).instantiate() as TBagScreen
	var sounds: Array[AudioStreamWAV] = [AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new()]
	screen.move_sound = sounds[0]
	screen.choose_sound = sounds[1]
	screen.cancel_sound = sounds[2]
	TGameScreens.push(self, screen, TBagScreen.SCREEN_ID, {"bag": bag, "pockets": [TItems.POCKET_ITEMS, TItems.POCKET_KEY_ITEMS], "pocket": TItems.POCKET_ITEMS})
	await _frames(1)
	screen.tabs[1].button.pressed.emit()
	check(TAudio.last_ui() == sounds[0], "sounds: touching a pocket's tab")
	_press(screen, TPad.DPAD_LEFT)
	check(TAudio.last_ui() == sounds[0] and screen.current_pocket() == TItems.POCKET_ITEMS, "sounds: left changes pocket with the cursor's sound")
	TAudio.play_ui(sounds[2])
	screen.item_rows[1].button.pressed.emit()
	check(TAudio.last_ui() == sounds[1] and screen.state == TBagScreen.State.ACTIONS, "sounds: touching an item chooses it with the choose sound")
	screen.action_buttons[screen.action_buttons.size() - 1].button.pressed.emit()
	check(TAudio.last_ui() == sounds[2] and screen.state == TBagScreen.State.ITEMS, "sounds: Cancel in its menu plays the cancel sound")
	screen.item_rows[0].button.pressed.emit()
	_press(screen, TPad.B)
	check(TAudio.last_ui() == sounds[2] and screen.state == TBagScreen.State.ITEMS, "sounds: B leaves the menu with the cancel sound")
	screen.item_rows[0].button.pressed.emit()
	screen.action_buttons[2].button.pressed.emit()
	TAudio.play_ui(sounds[2])
	screen.quantity_more.pressed.emit()
	check(TAudio.last_ui() == sounds[0] and screen.quantity == 2, "sounds: the toss count changing")
	screen.close_button.pressed.emit()
	check(TAudio.last_ui() == sounds[2] and screen.state == TBagScreen.State.ITEMS, "sounds: the close button leaves the count with the cancel sound")
	TGameScreens.close_all()
	await _frames(2)
	const KURONIA: String = "res://addons/tessera_kuronia/screens/bag/kuronia_bag_screen.tscn"
	if FileAccess.file_exists(KURONIA):
		var text: String = FileAccess.get_file_as_string(KURONIA)
		var same: bool = true
		for pair: Array in [["move_sound", "select1.ogg"], ["choose_sound", "decide1.ogg"], ["cancel_sound", "cancel1.ogg"], ["close_sound", "cancel1.ogg"]]:
			var id: String = "snd_" + str(pair[1]).get_basename()
			same = same and text.contains("\n%s = ExtResource(\"%s\")" % [pair[0], id]) and text.contains("se/%s\" id=\"%s\"" % [pair[1], id])
		check(same, "sounds: Kuronia's bag has the Options screen's sounds (select1, decide1, cancel1)")
		var art: TBagArt = load("res://addons/tessera_kuronia/screens/bag/kuronia_bag_pockets.tres") as TBagArt
		var pictured: bool = true
		for pocket_id: StringName in [&"items", &"medicine", &"tms_hms", &"berries", &"key_items"]:
			var picture: Texture2D = art.picture(pocket_id, false)
			pictured = pictured and picture != null and picture.get_size() == Vector2(32, 24) and art.picture(pocket_id, true) == picture
		check(pictured, "kuronia: every pocket has its 32x24 battle-bag style icon, the same open and closed")
		var kuronia_screen: Node = (load(KURONIA) as PackedScene).instantiate()
		var labels: Array[Node] = kuronia_screen.find_children("*", "Label", true, false)
		var shadowed: int = 0
		for node: Node in labels:
			var label: Label = node as Label
			if label.label_settings != null and label.label_settings.stacked_shadow_count > 0:
				shadowed += 1
		check(labels.size() > 20 and shadowed == labels.size(), "kuronia: every text of the bag has a shadow (%d of %d)" % [shadowed, labels.size()])
		kuronia_screen.free()
