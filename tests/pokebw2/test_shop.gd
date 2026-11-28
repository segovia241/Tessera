extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SCRIPT_PATH: String = "test://shop"
const SOURCE: String = "script Shop {\n\tlock\n\tpokemart(Stock)\n\trelease\n}\nmart Stock {\n\tITEM_POTION\n\tITEM_POKE_BALL\n}\n"

## What the driver does on each kind of prompt: a list of steps, consumed in order.
var _plan: Array[String] = []
var _driving: bool = false


func run() -> void:
	time_limit = 180.0
	TGameBoot.ensure()
	TSave.new_game()
	change_scene_to_file(MAP)
	await _frames(20)
	TGameScreens.close_all()
	_test_stock()
	await _test_buy()
	await _test_premier()
	await _test_sell()
	_driving = false


func _test_stock() -> void:
	for n: int in 8:
		TGameFlags.set_value(TBw2Flags.badge_flag(n + 1), false)
	var none: Array[StringName] = TBw2Shop.stock_of(null, "BADGE")
	var expected: Array[StringName] = [&"pokeball", &"potion"]
	check(none == expected, "stock: no badges, Poké Balls and Potions (%s)" % str(none))
	for n: int in 3:
		TGameFlags.set_value(TBw2Flags.badge_flag(n + 1), true)
	var three: Array[StringName] = TBw2Shop.stock_of(null, "BADGE")
	check(three.has(&"hyperpotion") and three.has(&"revive"), "stock: three badges, the third list (Hyper Potion, Revive)")
	check(not TBw2Shop.stock_of(null, "1").is_empty(), "stock: B2W2's other shops by number")
	var marts: Dictionary = {"TEST_MART": {"items": [{"item": "pokeball", "flag": "FLAG_TEST_BALLS"}, {"item": "potion"}, {"item": "superpotion", "badges": 4}]}}
	TScript.set_flag("FLAG_TEST_BALLS", false)
	check(TBw2Shop.game_stock("TEST_MART", marts) == ["potion"], "game mart: no Poké Balls before their flag, no Super Potion before 4 badges")
	TScript.set_flag("FLAG_TEST_BALLS", true)
	check(TBw2Shop.game_stock("TEST_MART", marts) == ["pokeball", "potion"], "game mart: the flag puts Poké Balls on sale")
	check_eq(TItems.find("ITEM_POKE_BALL"), &"pokeball", "items: ITEM_POKE_BALL is the module's Poké Ball")


func _shop_script(map: TesseraMap) -> TScriptContext:
	TScript.register_program(SCRIPT_PATH, SOURCE)
	return TScript.run(map, SCRIPT_PATH, "Shop")


func _test_buy() -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var bag: TBag = TBag.current()
	bag.set_money(3000)
	var potions: int = bag.count(&"potion")
	_plan = ["choose:0", "shop:buy:0", "quantity:3", "yes", "shop:leave", "choose:2"]
	_drive()
	_shop_script(map)
	var shown_stock: bool = false
	var expected: Array[StringName] = [&"potion", &"pokeball"]
	for i: int in 3000:
		await process_frame
		var shop: TBw2ShopScreen = _shop()
		if shop != null:
			shown_stock = shop.stock == expected
		if _plan.is_empty() and not TMessage.is_open() and TesseraMapScripts.of(map) != null and not TesseraMapScripts.of(map).is_running():
			break
	check(shown_stock, "buy: the script's mart block is the stock")
	check_eq(bag.count(&"potion"), potions + 3, "buy: three Potions in the bag")
	check_eq(bag.money, 3000 - 3 * TItems.item(&"potion").price, "buy: paid for them")
	await _frames(5)


func _test_premier() -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var bag: TBag = TBag.current()
	bag.set_money(5000)
	var premier: int = bag.count(&"premierball")
	_plan = ["choose:0", "shop:buy:1", "quantity:10", "yes", "shop:leave", "choose:2"]
	_shop_script(map)
	for i: int in 3000:
		await process_frame
		if _plan.is_empty() and not TMessage.is_open() and not TesseraMapScripts.of(map).is_running():
			break
	check_eq(bag.count(&"premierball"), premier + 1, "buy: ten Poké Balls bring a Premier Ball")
	await _frames(5)


func _test_sell() -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var bag: TBag = TBag.current()
	bag.set_money(0)
	var potions: int = bag.count(&"potion")
	_plan = ["choose:1", "bag:potion", "quantity:2", "yes", "bag:", "choose:2"]
	_shop_script(map)
	for i: int in 3000:
		await process_frame
		if _plan.is_empty() and not TMessage.is_open() and not TesseraMapScripts.of(map).is_running():
			break
	check_eq(bag.count(&"potion"), potions - 2, "sell: two Potions gone")
	check_eq(bag.money, TItems.item(&"potion").price, "sell: half the price each")


func _shop() -> TBw2ShopScreen:
	for screen: TGameScreen in TGameScreens.stack():
		if screen is TBw2ShopScreen:
			return screen
	return null


## Answers prompts by the plan: choices, the shop list, the quantity and the bag.
func _drive() -> void:
	if _driving:
		return
	_driving = true
	var wait: int = 0
	while _driving:
		await process_frame
		wait += 1
		if wait % 4 != 0:
			continue
		var top: TGameScreen = TGameScreens.top()
		var step: String = _plan[0] if not _plan.is_empty() else ""
		if top is TBw2QuantityScreen and step.begins_with("quantity:"):
			_plan.pop_front()
			(top as TBw2QuantityScreen).close(step.get_slice(":", 1).to_int())
		elif top is TBw2ShopScreen and step.begins_with("shop:"):
			var shop: TBw2ShopScreen = top
			if shop.busy:
				continue
			_plan.pop_front()
			if step == "shop:leave":
				shop.close()
			else:
				shop.buy(shop.stock[step.get_slice(":", 2).to_int()])
		elif top != null and top.screen_id == &"bag" and step.begins_with("bag:"):
			_plan.pop_front()
			top.close(step.get_slice(":", 1))
		elif TMessage.is_open():
			var box: TMessageScreen = TMessage.box()
			if box != null and not box._choices.is_empty():
				if step.begins_with("choose:"):
					_plan.pop_front()
					box.chosen.emit(step.get_slice(":", 1).to_int())
					box.end_choice()
				elif step == "yes":
					_plan.pop_front()
					box.chosen.emit(0)
					box.end_choice()
			else:
				_press(TPad.A)


func _press(button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(button)
	release.pressed = false
	Input.parse_input_event(release)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
