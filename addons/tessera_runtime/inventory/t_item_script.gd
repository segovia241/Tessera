class_name TItemScript
extends RefCounted
## The script commands for items and money, registered over the runtime's stubs: `giveitem`,
## `finditem`, `additem`, `removeitem`, `checkitem`, `checkitemspace`, `bufferitemname`,
## `addmoney`, `removemoney`, `checkmoney`. They act on `TBag.current()`.

const KEY_OBTAINED: StringName = &"BAG_MSG_OBTAINED"
const KEY_OBTAINED_MANY: StringName = &"BAG_MSG_OBTAINED_MANY"
const KEY_NO_ROOM: StringName = &"BAG_MSG_NO_ROOM"
const KEY_FOUND: StringName = &"BAG_MSG_FOUND"
const KEY_FOUND_MANY: StringName = &"BAG_MSG_FOUND_MANY"
const KEY_FOUND_NO_ROOM: StringName = &"BAG_MSG_FOUND_NO_ROOM"
const KEY_FOUND_MANY_NO_ROOM: StringName = &"BAG_MSG_FOUND_MANY_NO_ROOM"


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
	return TScriptCommands.wait_closed()


static func find_item(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var argument: String = TScriptCommands.arg(a, 0)
	var id: StringName = item_of(ctx, argument)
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
	return TScriptCommands.wait_closed()


static func add_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TBag.current().add_money(TScript.value(TScriptCommands.arg(a, 0)))
	return null


static func remove_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TBag.current().add_money(-TScript.value(TScriptCommands.arg(a, 0)))
	return null


static func check_money(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 1 if TBag.current().has_money(TScript.value(TScriptCommands.arg(a, 0))) else 0)
	return null
