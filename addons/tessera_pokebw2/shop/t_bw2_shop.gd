class_name TBw2Shop
extends RefCounted
## Poké Marts from scripts, as B2W2's clerk and `scrcmd_shop.c`:
##
## `pokemart STOCK`: "Welcome! May I help you?" with Buy / Sell / No thanks!; Buy opens the shop menu
## (`TBw2ShopScreen`), Sell the bag to pick what to sell ("X? How many will you sell?", "I can pay
## $P. Would that be OK?", "Turned over the X and received $P.", half the price; an item without a
## price: "X? Oh, no. I can't buy that."); after each, "Is there anything else I may do for you?";
## leaving, "Please come again!". STOCK is a script's `mart Name { ITEM_X ... }` block, `BADGE` for the
## Poké Mart's stock by the badges (`BADGE_SHOP_DAT_IDS` over `marts.json`'s "badge_marts", as B2W2's
## counters), a number for B2W2's other shops ("marts", their script id minus 6), or the id of one of
## the game's own marts in `GAME_MARTS` (`res://data/marts.json`, edited in Tessera's Marts tab):
## `{"OLDALE_MART": {"name": "...", "items": [{"item": "pokeball", "flag": "FLAG_ADVENTURE_STARTED"},
## {"item": "potion"}, {"item": "superpotion", "badges": 1}]}}`, each item on sale only while its
## flag is set (when it has one) and the player has at least its badges (when it says).
@warning_ignore_start("integer_division")

const MARTS_FILE: String = "res://addons/tessera_pokebw2/items/data/marts.json"
const GAME_MARTS: String = "res://data/marts.json"
const BADGE: String = "BADGE"
## The badge mart's list for 0..8 badges (`BADGE_SHOP_DAT_IDS`).
const BADGE_STAGES: PackedInt32Array = [0, 1, 1, 2, 2, 3, 3, 4, 5]
const BAG_SCREEN: StringName = &"bag"

static var _marts: Dictionary = {}


static func register() -> void:
	TScript.register("pokemart", pokemart_command)


static func pokemart_command(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var stock: Array[StringName] = stock_of(ctx, TScriptCommands.arg(a, 0, BADGE))
	var done: Array[bool] = [false]
	_run_clerk(ctx.map.get_tree() if ctx.map != null else Engine.get_main_loop() as SceneTree, stock, done)
	return func() -> bool: return done[0]


## The items a STOCK argument names.
static func stock_of(ctx: TScriptContext, which: String) -> Array[StringName]:
	var out: Array[StringName] = []
	var name: String = which.strip_edges()
	var ids: Array = []
	if name.is_empty() or name == BADGE:
		var stages: Array = _data().get("badge_marts", [])
		var stage: int = BADGE_STAGES[clampi(TBw2Flags.badge_count(), 0, BADGE_STAGES.size() - 1)]
		ids = stages[stage] if stage < stages.size() else []
	elif name.is_valid_int():
		var marts: Array = _data().get("marts", [])
		var index: int = name.to_int()
		ids = marts[index] if index >= 0 and index < marts.size() else []
	elif ctx != null and ctx.program != null and not ctx.program.mart(name).is_empty():
		for entry: String in ctx.program.mart(name):
			ids.append(entry.trim_prefix("ITEM_").to_lower().replace("_", ""))
	else:
		ids = game_stock(name)
	for id: Variant in ids:
		if str(id) != "none" and TItems.item(StringName(str(id))) != null:
			out.append(StringName(str(id)))
	return out


## The items of the game's mart `id` (`GAME_MARTS`) on sale now: those whose flag is set and whose
## badge count is reached.
static func game_stock(id: String, marts: Dictionary = {}) -> Array:
	var all: Dictionary = marts if not marts.is_empty() else game_marts()
	var mart: Variant = all.get(id)
	var out: Array = []
	if not mart is Dictionary:
		return out
	for entry: Variant in (mart as Dictionary).get("items", []):
		if not entry is Dictionary:
			continue
		var row: Dictionary = entry
		var flag: String = str(row.get("flag", ""))
		if not flag.is_empty() and not TScript.get_flag(flag):
			continue
		if TBw2Flags.badge_count() < int(row.get("badges", 0)):
			continue
		out.append(str(row.get("item", "")))
	return out


## The game's marts (`GAME_MARTS`), read again each time (the editor changes them).
static func game_marts() -> Dictionary:
	if not FileAccess.file_exists(GAME_MARTS):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GAME_MARTS))
	return parsed if parsed is Dictionary else {}


static func _data() -> Dictionary:
	if _marts.is_empty() and FileAccess.file_exists(MARTS_FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MARTS_FILE))
		if parsed is Dictionary:
			_marts = parsed
	return _marts


static func _run_clerk(tree: SceneTree, stock: Array[StringName], done: Array[bool]) -> void:
	await run(tree, stock)
	done[0] = true


## The clerk's menu until the player leaves.
static func run(tree: SceneTree, stock: Array[StringName]) -> void:
	var text: String = tr_text(&"BW2_SHOP_WELCOME")
	var choices: PackedStringArray = PackedStringArray([&"BW2_SHOP_BUY", &"BW2_SHOP_SELL", &"BW2_SHOP_NO_THANKS"])
	while true:
		var picked: int = await TMessage.choose(tree, text, choices, 0, 2)
		if picked == 0:
			await TBw2ShopScreen.browse(tree, stock)
		elif picked == 1:
			await sell(tree)
		else:
			break
		text = tr_text(&"BW2_SHOP_ANYTHING_ELSE")
	await TMessage.show(tree, tr_text(&"BW2_SHOP_COME_AGAIN"))


## Selling: the bag picks the item; then the amount, the price (half the item's) and the money.
static func sell(tree: SceneTree) -> void:
	if not TGameScreens.has(BAG_SCREEN):
		return
	while true:
		var screen: TGameScreen = TGameScreens.open(tree, BAG_SCREEN, {"mode": "choose", "prompt": "BW2_SHOP_SELL_PROMPT"})
		if screen == null:
			return
		var chosen: Variant = await screen.closed
		await tree.process_frame
		if not chosen is String or str(chosen).is_empty():
			return
		var id: StringName = StringName(str(chosen))
		var item: TItem = TItems.item(id)
		var bag: TBag = TBag.current()
		if item == null:
			continue
		var name: String = item.display_name()
		if item.price <= 0 or item.key_item:
			await TMessage.show(tree, tr_text(&"BW2_SHOP_CANT_BUY").format({"item": name}))
			continue
		var each: int = item.price / 2
		await TMessage.show(tree, tr_text(&"BW2_SHOP_HOW_MANY_SELL").format({"item": name}), {"hold": true})
		var amount: int = await TBw2QuantityScreen.ask(tree, bag.count(id), each)
		if amount <= 0:
			TMessage.close()
			continue
		var total: int = each * amount
		if not await TMessage.ask(tree, tr_text(&"BW2_SHOP_CAN_PAY").format({"money": total})):
			continue
		if bag.remove(id, amount):
			bag.add_money(total)
			await TMessage.show(tree, tr_text(&"BW2_SHOP_TURNED_OVER").format({"item": item.display_name(amount), "money": total}))


static func tr_text(key: StringName) -> String:
	return str(TranslationServer.translate(key))
