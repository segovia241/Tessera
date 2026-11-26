extends TTest

const PATH: String = "res://tests/inventory.pks"

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var used: Array[StringName] = []


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu/settings.cfg")
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu/saves")
	TGameBoot.ensure()
	TMessage.set_style(null)
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	TSave.new_game()
	_define()
	_test_registry()
	_test_bag()
	_test_limits()
	_test_sort_and_move()
	_test_registered()
	_test_money()
	_test_section()
	await _test_use()
	await _test_commands()
	TGameScreens.close_all()
	if map != null:
		map.queue_free()
	await _frames(2)
	TSave.delete_slot(0)


func _item(id: StringName, item_name: String, pocket: StringName, order: int = 0) -> TItem:
	var item: TItem = TItem.new()
	item.id = id
	item.name = item_name
	item.pocket = pocket
	item.sort_order = order
	TItems.register(item)
	return item


func _define() -> void:
	TItems.register_pocket(TItemPocket.create(&"test_small", "BAG_POCKET_ITEMS", 20))
	TItems.pocket(&"test_small").slot_limit = 2
	TItems.pocket(&"test_small").stack_limit = 5
	_item(&"test_herb", "Herb", TItems.POCKET_ITEMS, 30).plural_name = "Herbs"
	_item(&"test_apple", "Apple", TItems.POCKET_ITEMS, 10)
	_item(&"test_rope", "Rope", TItems.POCKET_ITEMS, 20)
	var map_item: TItem = _item(&"test_map", "Map", TItems.POCKET_KEY_ITEMS)
	map_item.key_item = true
	map_item.countable = false
	map_item.registrable = true
	_item(&"test_a", "A", &"test_small")
	_item(&"test_b", "B", &"test_small")
	_item(&"test_c", "C", &"test_small")
	_item(&"test_lost", "Lost", &"no_such_pocket")
	var tonic: TItem = _item(&"test_tonic", "Tonic", TItems.POCKET_ITEMS)
	tonic.field_effect = &"test_drink"
	tonic.description = "BAG_TITLE"


func _test_registry() -> void:
	check(TSave.get_section(TBagSection.ID) != null, "registry: the bag section is registered by the boot")
	check(TItems.pocket(TItems.POCKET_ITEMS) != null and TItems.pocket(TItems.POCKET_KEY_ITEMS) != null, "registry: the runtime has an items and a key items pocket")
	check_eq(TItems.item(&"test_herb").display_name(), "Herb", "registry: an item is found by id")
	check_eq(TItems.item(&"test_herb").display_name(3), "Herbs", "registry: the plural name is used for several")
	check_eq(TItems.item(&"test_tonic").display_description(), "Bag", "registry: a description that is a key is translated")
	check(TItems.item(&"nothing") == null and not TItems.has(&"nothing"), "registry: an unknown id gives null")
	check_eq(TItems.find("ITEM_TEST_HERB"), &"test_herb", "registry: a script constant resolves")
	check_eq(TItems.find("Test_Herb"), &"test_herb", "registry: case does not matter")
	check_eq(TItems.find("ITEM_NOTHING"), &"", "registry: an unknown constant resolves to nothing")
	check_eq(TItems.pocket_of(&"test_lost"), TItems.pockets()[0].id, "registry: an item of an unknown pocket goes to the first one")
	var order: Array[StringName] = TItems.pocket_ids()
	check(order.find(TItems.POCKET_ITEMS) < order.find(&"test_small") and order.find(&"test_small") < order.find(TItems.POCKET_KEY_ITEMS), "registry: pockets are listed by order")
	TItems.add_source(_resolve, _list)
	check_eq(TItems.item(&"test_made").display_name(), "Made", "registry: a source makes an item on demand")
	check(TItems.ids().has("test_made") and TItems.ids().has("test_herb"), "registry: ids lists registered items and the sources'")
	check(not TItems.item(&"test_map").can_toss() and not TItems.item(&"test_map").can_hold(), "registry: a key item is neither tossed nor held")
	check(TItems.item(&"test_herb").can_toss() and TItems.item(&"test_herb").can_hold(), "registry: an ordinary item is both")
	var priced: TItem = TItem.new()
	priced.price = 300
	check_eq(priced.sell_value(), 150, "registry: an item sells for half its price by default")


static func _resolve(id: StringName) -> TItem:
	if id != &"test_made":
		return null
	var item: TItem = TItem.new()
	item.id = id
	item.name = "Made"
	return item


static func _list() -> PackedStringArray:
	return PackedStringArray(["test_made"])


func _test_bag() -> void:
	var bag: TBag = TBag.current()
	var changes: Array[int] = [0]
	var counter: Callable = func() -> void: changes[0] += 1
	bag.changed.connect(counter)
	check(bag == TBagSection.shared().bag and bag.is_empty(), "bag: the current bag is the section's and starts empty")
	check(bag.add(&"test_herb", 3), "bag: adding an item works")
	check_eq(bag.count(&"test_herb"), 3, "bag: the quantity is kept")
	check(bag.add(&"test_herb", 2) and bag.count(&"test_herb") == 5, "bag: adding again stacks")
	check_eq(bag.items_in(TItems.POCKET_ITEMS), [&"test_herb"] as Array[StringName], "bag: one place per item in its pocket")
	check(bag.has(&"test_herb", 5) and not bag.has(&"test_herb", 6) and not bag.has(&"test_apple"), "bag: has compares quantities")
	check(not bag.add(&"nothing") and not bag.add(&"test_herb", 0) and not bag.add(&"test_herb", -1), "bag: unknown items and bad quantities are refused")
	check(not bag.remove(&"test_herb", 6) and bag.count(&"test_herb") == 5, "bag: removing more than there is removes nothing")
	check(bag.remove(&"test_herb", 2) and bag.count(&"test_herb") == 3, "bag: removing takes the quantity")
	check(bag.remove(&"test_herb", 3) and bag.items_in(TItems.POCKET_ITEMS).is_empty() and bag.is_empty(), "bag: removing the last frees the place")
	check_eq(changes[0], 4, "bag: changed is emitted once per change")
	bag.add(&"test_lost")
	check_eq(bag.pocket_of(&"test_lost"), TItems.pockets()[0].id, "bag: an item of an unknown pocket is kept in the first one")
	bag.remove(&"test_lost")
	bag.changed.disconnect(counter)


func _test_limits() -> void:
	var bag: TBag = TBag.current()
	check_eq(bag.room_for(&"test_herb"), 999, "limits: a pocket holds 999 of an item by default")
	check(bag.add(&"test_herb", 999) and not bag.add(&"test_herb", 1), "limits: the stack limit is enforced")
	check_eq(bag.room_for(&"test_map"), 1, "limits: there is one of an item that is not countable")
	check(bag.add(&"test_map") and not bag.has_room(&"test_map"), "limits: a second one does not fit")
	check(not bag.add(&"test_a", 6) and bag.add(&"test_a", 5), "limits: a pocket can set its own stack limit")
	check(bag.add(&"test_b"), "limits: the second place of a two-place pocket")
	check(not bag.has_room(&"test_c") and not bag.add(&"test_c"), "limits: the pocket is full of different items")
	check(bag.has_room(&"test_b", 4) and not bag.has_room(&"test_b", 5), "limits: an item already inside still stacks")
	bag.clear()


func _test_sort_and_move() -> void:
	var bag: TBag = TBag.current()
	bag.add(&"test_rope", 7)
	bag.add(&"test_herb", 2)
	bag.add(&"test_apple", 4)
	var pocket: StringName = TItems.POCKET_ITEMS
	check_eq(bag.items_in(pocket), [&"test_rope", &"test_herb", &"test_apple"] as Array[StringName], "order: items stay in the order they came")
	bag.sort(pocket, TBag.Sort.NAME)
	check_eq(bag.items_in(pocket), [&"test_apple", &"test_herb", &"test_rope"] as Array[StringName], "order: by name")
	bag.sort(pocket, TBag.Sort.QUANTITY)
	check_eq(bag.items_in(pocket), [&"test_rope", &"test_apple", &"test_herb"] as Array[StringName], "order: by quantity, largest first")
	bag.sort(pocket, TBag.Sort.TYPE)
	check_eq(bag.items_in(pocket), [&"test_apple", &"test_rope", &"test_herb"] as Array[StringName], "order: by the items' sort order")
	bag.move(pocket, 0, 2)
	check_eq(bag.items_in(pocket), [&"test_rope", &"test_herb", &"test_apple"] as Array[StringName], "order: an item is moved by hand")
	bag.move(pocket, 5, 0)
	check_eq(bag.items_in(pocket).size(), 3, "order: a move out of range does nothing")
	bag.set_cursor(pocket, 2)
	check_eq(bag.cursor(pocket), 2, "order: the cursor of a pocket is remembered")
	bag.clear()


func _test_registered() -> void:
	var bag: TBag = TBag.current()
	bag.set_registered(&"test_map", true)
	check(not bag.is_registered(&"test_map"), "registered: an item the bag lacks is not registered")
	bag.add(&"test_map")
	check(bag.toggle_registered(&"test_map") and bag.is_registered(&"test_map"), "registered: toggling registers it")
	check_eq(bag.registered, [&"test_map"] as Array[StringName], "registered: it is listed")
	check(not bag.toggle_registered(&"test_map") and bag.registered.is_empty(), "registered: toggling again takes it off")
	bag.set_registered(&"test_map", true)
	bag.remove(&"test_map")
	check(bag.registered.is_empty(), "registered: removing the item takes it off the list")
	bag.clear()


func _test_money() -> void:
	var bag: TBag = TBag.current()
	var seen: Array[int] = []
	var listener: Callable = func(amount: int) -> void: seen.append(amount)
	bag.money_changed.connect(listener)
	bag.add_money(500)
	check(bag.money == 500 and bag.has_money(500) and not bag.has_money(501), "money: added and compared")
	check(not bag.spend(600) and bag.money == 500, "money: spending more than there is takes nothing")
	check(bag.spend(200) and bag.money == 300, "money: spending takes it")
	bag.add_money(-1000)
	check_eq(bag.money, 0, "money: it does not go below zero")
	bag.add_money(TBag.MAX_MONEY + 50)
	check_eq(bag.money, TBag.MAX_MONEY, "money: it stops at the maximum")
	check_eq(seen, [500, 300, 0, TBag.MAX_MONEY] as Array[int], "money: money_changed carries each new amount")
	bag.money_changed.disconnect(listener)
	bag.clear()


func _test_section() -> void:
	var section: TBagSection = TBagSection.shared()
	var bag: TBag = TBag.current()
	bag.add(&"test_herb", 12)
	bag.add(&"test_apple", 1)
	bag.add(&"test_map")
	bag.set_registered(&"test_map", true)
	bag.set_money(4321)
	bag.last_pocket = TItems.POCKET_KEY_ITEMS
	var data: Dictionary = section.write()
	check_eq(var_to_bytes(data).size() > 0 and bytes_to_var(var_to_bytes(data)) == data, true, "section: what it writes is plain data")
	check_eq(section.summary(), {"money": 4321, "items": 3}, "section: the summary has the money and the item count")
	section.reset()
	check(bag.is_empty() and bag.money == 0 and bag.registered.is_empty(), "section: reset empties the bag")
	section.read(data)
	check(TBag.current() == bag, "section: reading keeps the same bag object")
	check(bag.count(&"test_herb") == 12 and bag.count(&"test_apple") == 1 and bag.count(&"test_map") == 1, "section: quantities come back")
	check_eq(bag.items_in(TItems.POCKET_ITEMS), [&"test_herb", &"test_apple"] as Array[StringName], "section: the order of a pocket comes back")
	check(bag.is_registered(&"test_map") and bag.money == 4321 and bag.last_pocket == TItems.POCKET_KEY_ITEMS, "section: registered items, money and the last pocket come back")
	section.read({"pockets": {"items": [["test_herb", 2], ["test_herb", 9], ["", 3], ["test_apple", 0], "junk", [5, 5], ["gone_item", 4]], 7: [], "odd": "text"}, "registered": ["test_apple", "gone_item", 3], "money": "many", "last_pocket": 9})
	check(bag.count(&"test_herb") == 2 and bag.count(&"test_apple") == 0, "section: wrong entries are skipped")
	check(bag.count(&"gone_item") == 4 and bag.items_in(TItems.POCKET_ITEMS).has(&"gone_item"), "section: an item no one registered stays in its saved pocket")
	check(bag.registered == ([&"gone_item"] as Array[StringName]) and bag.money == 0 and bag.last_pocket == &"", "section: wrong values fall back to defaults")
	check_eq((section.write()["pockets"] as Dictionary)["items"], [["test_herb", 2], ["gone_item", 4]], "section: the unknown item is written back")
	section.read({})
	check(bag.is_empty(), "section: empty data gives an empty bag")
	bag.add(&"test_rope", 3)
	bag.set_money(77)
	check_eq(TSave.save_slot(0), OK, "save: the slot is written")
	var info: Dictionary = TSave.slot_info(0)
	check_eq((info.get("sections", {}) as Dictionary).get(String(TBagSection.ID), (info.get("sections", {}) as Dictionary).get(TBagSection.ID)), {"money": 77, "items": 1}, "save: slot_info carries the bag summary")
	TSave.new_game()
	check(bag.is_empty() and bag.money == 0, "save: a new game empties the bag")
	check_eq(TSave.load_slot(0), OK, "save: the slot loads")
	check(bag.count(&"test_rope") == 3 and bag.money == 77, "save: the bag is back after loading")
	TSave.new_game()


static func _drink(_screen: TGameScreen, item: TItem) -> bool:
	return item.id == &"test_tonic"


func _test_use() -> void:
	check(not TItemUse.can_use(TItems.item(&"test_tonic")), "use: an effect no one registered cannot be used")
	TItemUse.register(&"test_drink", _drink)
	check(TItemUse.can_use(TItems.item(&"test_tonic")) and not TItemUse.can_use(TItems.item(&"test_herb")), "use: an item is usable when its effect has a handler")
	check(await TItemUse.use(null, TItems.item(&"test_tonic")), "use: the handler's answer is returned")
	check(not await TItemUse.use(null, TItems.item(&"test_herb")), "use: an item without effect is not used")
	TItemUse.unregister(&"test_drink")


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, limit: int = 900) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames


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


func _start(body: String, target: TesseraActor = null) -> TScriptContext:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, PATH)
	check(program.error.is_empty(), "the test script compiles (%s)" % program.error)
	return runner.run_program(program, "Main", target)


func _run(body: String) -> TScriptContext:
	var context: TScriptContext = _start(body)
	await _until(func() -> bool: return context.done and not runner.is_running())
	return context


func _printed() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_printed()


func _shown() -> String:
	var box: TMessageScreen = TMessage.box()
	return box.text.shown_text() if box != null else ""


func _result() -> int:
	return TScript.get_var(TScript.RESULT)


func _test_commands() -> void:
	TSave.new_game()
	TScript.clear_memory()
	map = TScriptFixtures.town("")
	root.add_child(map)
	current_scene = map
	await _frames(3)
	runner = TesseraMapScripts.of(map)
	var bag: TBag = TBag.current()
	for command: String in ["giveitem", "finditem", "additem", "removeitem", "checkitem", "checkitemspace", "bufferitemname", "addmoney", "removemoney", "checkmoney"]:
		check(TScript.has_command(command) and not TScript.is_stub(command), "commands: %s is no longer a stub" % command)
	await _run("additem(ITEM_TEST_HERB, 4)")
	check(_result() == 1 and bag.count(&"test_herb") == 4, "additem: adds and sets the result")
	await _run("additem(ITEM_TEST_APPLE)")
	check_eq(bag.count(&"test_apple"), 1, "additem: the quantity defaults to one")
	await _run("additem(ITEM_TEST_HERB, 999)")
	check(_result() == 0 and bag.count(&"test_herb") == 4, "additem: the result is 0 when they do not fit")
	await _run("checkitem(ITEM_TEST_HERB, 4)")
	check_eq(_result(), 1, "checkitem: there are enough")
	await _run("checkitem(ITEM_TEST_HERB, 5)")
	check_eq(_result(), 0, "checkitem: there are not enough")
	await _run("checkitemspace(ITEM_TEST_HERB, 995)")
	check_eq(_result(), 1, "checkitemspace: they fit")
	await _run("checkitemspace(ITEM_TEST_HERB, 996)")
	check_eq(_result(), 0, "checkitemspace: they do not fit")
	await _run("removeitem(ITEM_TEST_HERB, 3)")
	check(_result() == 1 and bag.count(&"test_herb") == 1, "removeitem: removes and sets the result")
	await _run("removeitem(ITEM_TEST_HERB, 3)")
	check(_result() == 0 and bag.count(&"test_herb") == 1, "removeitem: the result is 0 when there are fewer")
	await _run("bufferitemname(STR_VAR_1, ITEM_TEST_ROPE)")
	check_eq(TMessage.text_var("STR_VAR_1"), "Rope", "bufferitemname: the name goes to the text buffer")
	await _run("if (checkitem(ITEM_TEST_APPLE)) { setvar(VAR_TEMP_1, 7) }")
	check_eq(TScript.get_var("VAR_TEMP_1"), 7, "checkitem: works as a condition")
	var unknown: TScriptContext = await _run("additem(ITEM_DOES_NOT_EXIST)")
	check(_result() == 0 and not unknown.error.is_empty(), "additem: an unknown item is reported and gives 0")
	await _run("addmoney(1500)")
	check_eq(bag.money, 1500, "addmoney: adds")
	await _run("checkmoney(1500)")
	check_eq(_result(), 1, "checkmoney: there is enough")
	await _run("checkmoney(1501)")
	check_eq(_result(), 0, "checkmoney: there is not enough")
	await _run("removemoney(400)")
	check_eq(bag.money, 1100, "removemoney: takes")
	await _run("removemoney(5000)")
	check_eq(bag.money, 0, "removemoney: stops at zero")
	var context: TScriptContext = _start("giveitem(ITEM_TEST_ROPE)\nsetvar(VAR_TEMP_2, 1)")
	await _until(_printed)
	check_eq(_shown(), "Player obtained Rope!", "giveitem: says what was obtained")
	check(bag.count(&"test_rope") == 1 and _result() == 1 and TScript.get_var("VAR_TEMP_2") == 0, "giveitem: the item is in the bag and the script waits for the message")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	check(TScript.get_var("VAR_TEMP_2") == 1 and not TMessage.is_open(), "giveitem: the script goes on when the message closes")
	context = _start("giveitem(ITEM_TEST_HERB, 3)")
	await _until(_printed)
	check_eq(_shown(), "Player obtained 3 Herbs!", "giveitem: several use the plural name")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	context = _start("giveitem(ITEM_TEST_HERB, 999)")
	await _until(_printed)
	check(_shown() == "The Bag is full..." and _result() == 0 and bag.count(&"test_herb") == 4, "giveitem: a full bag is told and nothing is added")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	var guard: TesseraActor = TScriptFixtures.named(map, "Guard")
	context = runner.run_program(TPksProgram.from_source("script Main {\nfinditem(ITEM_TEST_APPLE, 2)\n}\n", PATH), "Main", guard)
	await _until(_printed)
	check_eq(_shown(), "Player found 2 Apple!", "finditem: says what was found")
	check(bag.count(&"test_apple") == 3 and _result() == 1, "finditem: the items are in the bag")
	check(not guard.visible or not guard.is_inside_tree() or map.world.get_actor(guard.actor.id) == null, "finditem: the object that held it leaves the map")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	bag.add(&"test_a", 5)
	context = _start("finditem(ITEM_TEST_A)")
	await _until(_printed)
	check(_shown() == "Player found A, but the Bag is full..." and _result() == 0, "finditem: a full bag is told")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	_event(TPad.A, false)
