extends TTest

const BW2_BAG: String = "res://addons/tessera_pokebw2/screens/bag/bw2_bag_screen.tscn"
const BW2_MENU: String = "res://addons/tessera_pokebw2/screens/start_menu/bw2_start_menu_screen.tscn"

var map: TesseraMap = null
var party: TParty = null
var bag: TBag = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	_test_boot()
	_fill()
	await _test_menu_from_map()
	await _test_give_from_party()
	await _test_give_from_bag()
	await _test_use_medicine()
	await _test_click()
	TGameScreens.close_all()
	for pad: int in [TPad.X, TPad.B, TPad.A, TPad.DPAD_DOWN]:
		_event(pad, false)
	if map != null:
		map.queue_free()
	await _frames(2)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _key(pad: int) -> void:
	_event(pad, true)
	await _frames(2)
	_event(pad, false)
	await _frames(2)


func _press(screen: TGameScreen, button: int) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(button)
	event.pressed = true
	screen._unhandled_input(event)


func _until_top(kind: Script, limit: int = 120) -> TGameScreen:
	var waited: int = 0
	while not is_instance_of(TGameScreens.top(), kind) and waited < limit:
		await _frames(1)
		waited += 1
	return TGameScreens.top()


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


func _fill() -> void:
	party = TParty.current()
	party.clear()
	for pokemon: TPokemon in TPartySamples.members():
		party.add(pokemon)
	bag = TBag.current()
	bag.clear()
	bag.add(&"oranberry", 3)
	bag.add(&"potion", 2)
	bag.add(&"leftovers")
	bag.add(&"pokeball", 5)
	bag.add(&"bicycle")


func _pocket(screen: TBagScreen, pocket: StringName) -> void:
	screen.show_pocket(screen.pocket_ids.find(pocket), 0)


func _row_of(screen: TBagScreen, id: StringName) -> TBagItemRow:
	for row: TBagItemRow in screen.item_rows:
		if row.item_id == id:
			return row
	return null


func _test_boot() -> void:
	check_eq(TGameScreens.scene_path(TBagScreen.SCREEN_ID), BW2_BAG, "boot: the module's bag replaces the plain one")
	check_eq(TGameScreens.scene_path(TStartMenu.SCREEN_ID), BW2_MENU, "boot: the module's in-game menu replaces the plain one")
	check(TItemUse.has_give_handler(), "boot: the module gives items to party members")
	check(TItemUse.can_use(TItems.item(&"potion")), "boot: a Potion can be used on the map")
	check(not TItemUse.can_use(TItems.item(&"repel")), "boot: a Repel cannot yet")


func _test_menu_from_map() -> void:
	map = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	await _frames(3)
	var player: TesseraPlayer = TScriptFixtures.player_of(map)
	var presses: int = 0
	while TGameScreens.any_open() and presses < 30:
		await _key(TPad.A)
		presses += 1
	await _frames(4)
	await _key(TPad.X)
	var menu: TStartMenuScreen = TGameScreens.top() as TStartMenuScreen
	check(menu != null and menu.scene_file_path == BW2_MENU, "menu: X on the map opens the B2W2 in-game menu")
	if menu == null:
		return
	check(not menu.opaque and TGameScreens.host().see_through, "menu: the map stays visible")
	check(player.player_controller.is_locked(), "menu: the player waits")
	var bag_index: int = -1
	for i: int in menu.entry_rows.size():
		if menu.entry_rows[i].entry.id == TBagScreen.SCREEN_ID:
			bag_index = i
	check(bag_index == 1, "menu: the bag is the entry after the party")
	check(menu.entry_rows[0].selected_frame.visible and not menu.entry_rows[1].selected_frame.visible, "menu: the selected entry shows its frame")
	await _key(TPad.DPAD_DOWN)
	check(menu.selected == 1 and menu.entry_rows[1].selected_frame.visible, "menu: down moves the selection")
	await _key(TPad.A)
	var screen: TBagScreen = await _until_top(TBagScreen) as TBagScreen
	check(screen != null and screen.scene_file_path == BW2_BAG, "menu: interact opens the B2W2 bag")
	if screen != null:
		check_eq(screen.tabs.size(), 5, "bag: five pockets")
		check(screen.current_art() == screen.art and screen.art.resource_path.ends_with("bw2_bag_boy.tres"), "bag: the boy's bag by default")
		check(screen.bag_picture.texture != null, "bag: the picture of the pocket")
		await _key(TPad.B)
		check(TGameScreens.top() == menu, "bag: cancel comes back to the menu")
	await _key(TPad.X)
	check(not TGameScreens.any_open(), "menu: X closes it")
	await _frames(4)


func _test_give_from_party() -> void:
	var screen: TPartyScreen = TGameScreens.open(self, &"party") as TPartyScreen
	_press(screen, TPad.A)
	screen.menu.choose(2)
	screen.menu.choose(0)
	var opened: TBagScreen = TGameScreens.top() as TBagScreen
	check(opened != null and opened.mode == TBagScreen.MODE_GIVE, "party give: Give opens the bag in give mode")
	if opened == null:
		return
	check(opened.prompt_label.visible, "party give: with its prompt")
	_pocket(opened, &"berries")
	_press(opened, TPad.A)
	await _frames(1)
	check_eq(party.at(0).item, "oranberry", "party give: the chosen item is held")
	check_eq(bag.count(&"oranberry"), 2, "party give: and leaves the bag")
	check_eq(bag.count(&"charcoal"), 1, "party give: the item it held goes into the bag")
	_press(screen, TPad.A)
	screen.menu.choose(2)
	screen.menu.choose(1)
	check(party.at(0).item.is_empty() and bag.count(&"oranberry") == 3, "party take: Take puts it back in the bag")
	TGameScreens.close_all()
	await _frames(2)


func _test_give_from_bag() -> void:
	var screen: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID) as TBagScreen
	_pocket(screen, TItems.POCKET_ITEMS)
	screen.select_item(_row_of(screen, &"leftovers"))
	_press(screen, TPad.A)
	var ids: Array[StringName] = []
	for entry: TBagActionButton in screen.action_buttons:
		ids.append(entry.action_id)
	check_eq(ids, [&"give", &"toss", &"cancel"] as Array[StringName], "bag give: Leftovers can be given or tossed")
	_press(screen, TPad.A)
	var chooser: TPartyScreen = await _until_top(TPartyScreen, 10) as TPartyScreen
	check(chooser != null and chooser.mode == TPartyScreen.Mode.CHOOSE, "bag give: Give asks for a Pokémon")
	if chooser == null:
		return
	_press(chooser, TPad.A)
	await _until_top(TMessageScreen, 30)
	check(TGameScreens.top() is TMessageScreen, "bag give: a message tells what happened")
	await _answer()
	check_eq(party.at(0).item, "leftovers", "bag give: the Pokémon holds it")
	check(bag.count(&"leftovers") == 0 and screen.is_top() and screen.state == TBagScreen.State.ITEMS, "bag give: it left the bag")
	_pocket(screen, &"medicine")
	_press(screen, TPad.A)
	screen.action_buttons[1].button.pressed.emit()
	var again: TPartyScreen = await _until_top(TPartyScreen, 10) as TPartyScreen
	if again != null:
		_press(again, TPad.A)
	await _answer()
	check_eq(party.at(0).item, "potion", "bag give: giving to a holder switches the items when the player agrees")
	check(bag.count(&"leftovers") == 1 and bag.count(&"potion") == 1, "bag give: the old item comes back to the bag")
	party.at(0).item = ""
	bag.add(&"potion")
	TGameScreens.close_all()
	await _frames(2)


func _test_use_medicine() -> void:
	var pokemon: TPokemon = party.at(0)
	pokemon.hp = 1
	pokemon.status = ""
	var screen: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID, {"pocket": "medicine"}) as TBagScreen
	_press(screen, TPad.A)
	check_eq(screen.action_buttons[0].action_id, &"use", "use: a Potion has Use")
	_press(screen, TPad.A)
	var chooser: TPartyScreen = await _until_top(TPartyScreen, 10) as TPartyScreen
	check(chooser != null, "use: it asks for a Pokémon")
	if chooser != null:
		_press(chooser, TPad.A)
	await _until_top(TMessageScreen, 30)
	check(TGameScreens.top() is TMessageScreen, "use: a message tells what happened")
	await _answer()
	check_eq(pokemon.hp, 21, "use: the Potion restores 20 HP")
	check_eq(bag.count(&"potion"), 1, "use: and one is gone")
	chooser = await _until_top(TPartyScreen, 30) as TPartyScreen
	check(chooser != null, "use: with more Potions the party stays open to use another")
	if chooser != null:
		_press(chooser, TPad.B)
	await _until_top(TBagScreen, 30)
	await _frames(4)
	_pocket(screen, TItems.POCKET_ITEMS)
	screen.select_item(_row_of(screen, &"pokeball"))
	_press(screen, TPad.A)
	check(screen.action_buttons.size() > 0 and screen.action_buttons[0].action_id != &"use", "use: a Poké Ball has no Use on the map")
	_press(screen, TPad.B)
	TGameScreens.close_all()
	await _frames(2)


func _test_click() -> void:
	var screen: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID, {"pocket": "items"}) as TBagScreen
	screen.tabs[4].button.pressed.emit()
	check_eq(screen.current_pocket(), TItems.POCKET_KEY_ITEMS, "click: a pocket picture shows its pocket")
	screen.next_pocket_button.pressed.emit()
	check_eq(screen.current_pocket(), TItems.POCKET_ITEMS, "click: the arrows go round")
	screen.item_rows[0].button.pressed.emit()
	check(screen.state == TBagScreen.State.ACTIONS, "click: a row opens its menu")
	screen.action_buttons[screen.action_buttons.size() - 1].button.pressed.emit()
	check(screen.state == TBagScreen.State.ITEMS, "click: Cancel closes it")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	screen.close_button.pressed.emit()
	check_eq(results, [null] as Array[Variant], "click: the back button closes the bag")
	await _frames(2)
	var chooser: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID, {"mode": "choose", "pocket": "berries"}) as TBagScreen
	var chosen: Array[Variant] = []
	chooser.closed.connect(func(value: Variant) -> void: chosen.append(value))
	chooser.item_rows[0].button.pressed.emit()
	check_eq(chosen, ["oranberry"] as Array[Variant], "click: choose mode returns the item id")
	await _frames(2)
