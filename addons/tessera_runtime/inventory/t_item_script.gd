class_name TItemScript
extends RefCounted
## The script commands for items and money, registered by the inventory boot: `giveitem`,
## `finditem`, `additem`, `removeitem`, `checkitem`, `checkitemspace`, `bufferitemname`,
## `addmoney`, `removemoney`, `checkmoney`. They act on `TBag.current()`. When an item is found or
## obtained the player holds it up (`TFieldPose.start_item`, when a module registered the pose) until
## the fanfare is over and the message is printed, as B2W2's item scripts.

const KEY_OBTAINED: StringName = &"BAG_MSG_OBTAINED"
const KEY_OBTAINED_MANY: StringName = &"BAG_MSG_OBTAINED_MANY"
const KEY_NO_ROOM: StringName = &"BAG_MSG_NO_ROOM"
const KEY_FOUND: StringName = &"BAG_MSG_FOUND"
const KEY_FOUND_MANY: StringName = &"BAG_MSG_FOUND_MANY"
const KEY_FOUND_NO_ROOM: StringName = &"BAG_MSG_FOUND_NO_ROOM"
const KEY_FOUND_MANY_NO_ROOM: StringName = &"BAG_MSG_FOUND_MANY_NO_ROOM"


## Changes what `finditem` gives: `func(item_id: StringName, place: String) -> StringName`, `place`
## being `found_item_place` (a module's randomizer). Unset, the item is the script's.
static var found_item_filter: Callable = Callable()


## Where a `finditem` runs, the same every time: the map's path and the character's name.
static func found_item_place(ctx: TScriptContext) -> String:
	var map_path: String = ctx.map.scene_file_path if ctx.map != null else ""
	var who: String = str(ctx.target.name) if ctx.target != null else ""
	return "%s:%s" % [map_path, who]


static func register_all() -> void:
	TScript.register("giveitem", give_item)
	TScript.register("finditem", find_item)
	TScript.register("additem", add_item)
	TScript.register("removeitem", remove_item)
	TScript.register("checkitem", check_item)
	TScript.register("checkitemspace", check_item_space)
	TScript.register("bufferitemname", buffer_item_name)
	TScript.register("addmoney", add_money)
	TScript.register("removemoney", remove_money)
	TScript.register("checkmoney", check_money)


static func item_of(ctx: TScriptContext, argument: String) -> StringName:
	var id: StringName = TItems.find(argument)
	if id == &"":
		ctx.fail("there is no item '%s' (TItems.register)" % argument)
	return id


static func quantity_of(a: PackedStringArray) -> int:
	return TScript.value(TScriptCommands.arg(a, 1, "1"))


static func item_text(id: StringName, argument: String, quantity: int) -> String:
	var item: TItem = TItems.item(id)
	return item.display_name(quantity) if item != null else argument


static func add_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = item_of(ctx, TScriptCommands.arg(a, 0))
	TScript.set_var(TScript.RESULT, 1 if id != &"" and TBag.current().add(id, quantity_of(a)) else 0)
	return null


static func remove_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = item_of(ctx, TScriptCommands.arg(a, 0))
	TScript.set_var(TScript.RESULT, 1 if id != &"" and TBag.current().remove(id, quantity_of(a)) else 0)
	return null


static func check_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = item_of(ctx, TScriptCommands.arg(a, 0))
	TScript.set_var(TScript.RESULT, 1 if id != &"" and TBag.current().has(id, quantity_of(a)) else 0)
	return null


static func check_item_space(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = item_of(ctx, TScriptCommands.arg(a, 0))
	TScript.set_var(TScript.RESULT, 1 if id != &"" and TBag.current().has_room(id, quantity_of(a)) else 0)
	return null


static func buffer_item_name(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var argument: String = TScriptCommands.arg(a, 1)
	TScript.set_string_var(TScriptCommands.arg(a, 0), item_text(TItems.find(argument), argument, 1))
	return null


static func give_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var argument: String = TScriptCommands.arg(a, 0)
	var id: StringName = item_of(ctx, argument)
	var quantity: int = quantity_of(a)
	var added: bool = id != &"" and TBag.current().add(id, quantity)
	TScript.set_var(TScript.RESULT, 1 if added else 0)
	var text: String = str(TranslationServer.translate(KEY_NO_ROOM))
	if added and quantity <= 1:
		text = str(TranslationServer.translate(KEY_OBTAINED)).format({"item": item_text(id, argument, 1)})
	elif added:
		text = str(TranslationServer.translate(KEY_OBTAINED_MANY)).format({"count": quantity, "item": item_text(id, argument, quantity)})
	if TScriptCommands.show_message(ctx, text, false) == null:
		return null
	return hold_up(ctx, id if added else &"", -1)


static func find_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var argument: String = TScriptCommands.arg(a, 0)
	var id: StringName = item_of(ctx, argument)
	if id != &"" and found_item_filter.is_valid():
		id = StringName(found_item_filter.call(id, found_item_place(ctx)))
	var quantity: int = quantity_of(a)
	var added: bool = id != &"" and TBag.current().add(id, quantity)
	TScript.set_var(TScript.RESULT, 1 if added else 0)
	var many: bool = quantity > 1
	var key: StringName = KEY_FOUND_MANY if many else KEY_FOUND
	if not added:
		key = KEY_FOUND_MANY_NO_ROOM if many else KEY_FOUND_NO_ROOM
	var text: String = str(TranslationServer.translate(key)).format({"count": quantity, "item": item_text(id, argument, quantity)})
	if added and ctx.target != null and not (ctx.target is TesseraPlayer) and ctx.runner != null:
		ctx.movements.erase(ctx.target)
		ctx.runner.remove_object(ctx.target, true)
	if TScriptCommands.show_message(ctx, text, false) == null:
		return null
	return hold_up(ctx, id if added else &"", 0)


## Starts the player's item pose with the icon of `id` after `delay_ticks` (nothing for an empty
## id) and gives the wait of the message: the pose ends once it has played, no fanfare plays and the
## text is printed; the wait ends when the message closes. B2W2: `global_2800` (obtained, 4 frames
## after the fanfare starts) and `global_7000` Script_401 (an item ball, at once).
static func hold_up(ctx: TScriptContext, id: StringName, delay_ticks: int) -> Callable:
	var node: TesseraPlayer = ctx.player()
	var item: TItem = TItems.item(id) if id != &"" else null
	if item == null or node == null or not TFieldPose.start_item(node, item.get_icon(), delay_ticks):
		return TScriptCommands.wait_closed()
	var runner: TesseraMapScripts = ctx.runner
	return func() -> bool:
		var box: TMessageScreen = TMessage.box()
		var fanfare: bool = runner != null and is_instance_valid(runner) and runner.fanfare_playing()
		if box == null or (box.is_printed() and not fanfare and not TFieldPose.is_item_starting(node)):
			TFieldPose.end_item(node)
		return not TMessage.is_open()


static func add_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TBag.current().add_money(TScript.value(TScriptCommands.arg(a, 0)))
	return null


static func remove_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TBag.current().add_money(-TScript.value(TScriptCommands.arg(a, 0)))
	return null


static func check_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 1 if TBag.current().has_money(TScript.value(TScriptCommands.arg(a, 0))) else 0)
	return null
