class_name TScreenScript
extends RefCounted
## Script commands that show game screens (Tessera's, no pokeemerald counterpart):
## `openscreen(ID)` opens the screen registered as ID and waits until it closes, `nameplayer` asks
## the player's name, `namebox(TEXT_X)` asks a box name kept in that saved text and `placename`
## shows the place name banner. A screen opened by a script gets the map in `args.map`.

const MAP_ARG: String = "map"


## What a screen gave back when it closed.
class Waiter:
	extends RefCounted
	var done: bool = false
	var result: Variant = null

	func take(value: Variant) -> void:
		done = true
		result = value


static func register() -> void:
	TScript.register("openscreen", open_screen)
	TScript.register("nameplayer", name_player)
	TScript.register("namebox", name_box)
	TScript.register("placename", place_name)


## The screen id an argument names: a text or a bare name.
static func screen_id(ctx: TScriptContext, argument: String) -> StringName:
	return StringName(TScriptCommands.text_of(ctx, argument).strip_edges())


## `openscreen(ID)`: VAR_RESULT is the screen's result when it is a number, 1 for any other result
## and 0 when it was cancelled (closed with nothing).
static func open_screen(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 0)
	var id: StringName = screen_id(ctx, TScriptCommands.arg(a, 0))
	if id == &"" or TGameScreens.scene_path(id).is_empty():
		ctx.fail("openscreen: there is no screen '%s' (TGameScreens.register)" % String(id))
		return null
	if ctx.immediate or ctx.tree() == null:
		return null
	TMessage.close()
	return wait(ctx, TGameScreens.open(ctx.tree(), id, {MAP_ARG: ctx.map}), store_result)


## `nameplayer`: asks the player's name and keeps it; VAR_RESULT 1 when a name was given.
static func name_player(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 0)
	if ctx.immediate or ctx.tree() == null:
		return null
	TMessage.close()
	return wait(ctx, TNameInput.ask_player_name(ctx.tree(), TSave.state().player_name), store_player_name)


## `namebox(TEXT_X)`: asks a box name starting from the saved text TEXT_X and keeps it there.
static func name_box(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	TScript.set_var(TScript.RESULT, 0)
	var text_name: String = TScriptCommands.arg(a, 0)
	if text_name.is_empty():
		ctx.fail("namebox needs the name of a text (TEXT_X)")
		return null
	if ctx.immediate or ctx.tree() == null:
		return null
	TMessage.close()
	return wait(ctx, TNameInput.ask_box_name(ctx.tree(), TScript.get_text(text_name)), store_text.bind(text_name))


## `placename([TEXT])`: the place name banner with TEXT, or with the map's place name. Does not wait.
static func place_name(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	if ctx.immediate or ctx.tree() == null:
		return null
	var text: String = ""
	if a.size() > 0 and not TScriptCommands.arg(a, 0).is_empty():
		text = TScript.format_text(TScriptCommands.text_of(ctx, TScriptCommands.arg(a, 0)))
	elif ctx.map != null and ctx.map.properties != null:
		text = ctx.map.properties.place_name()
	if text.is_empty():
		ctx.fail("placename: the map has no place name")
		return null
	TPlaceName.show_text(ctx.tree(), text)
	return null


## Waits until `screen` closes, then calls `apply(result)`. A screen that did not open ends the wait.
static func wait(ctx: TScriptContext, screen: TGameScreen, apply: Callable) -> Variant:
	if screen == null:
		ctx.fail("the screen did not open")
		return null
	var waiter: Waiter = Waiter.new()
	screen.closed.connect(waiter.take, CONNECT_ONE_SHOT)
	return func() -> bool:
		if not waiter.done:
			return false
		apply.call(waiter.result)
		return true


static func store_result(result: Variant) -> void:
	var value: int = 0
	if result is int:
		value = int(result)
	elif result != null:
		value = 1
	TScript.set_var(TScript.RESULT, value)


static func store_player_name(result: Variant) -> void:
	var given: bool = result is String and not String(result).is_empty()
	if given:
		TSave.state().player_name = String(result)
	TScript.set_var(TScript.RESULT, 1 if given else 0)


static func store_text(result: Variant, text_name: String) -> void:
	var given: bool = result is String and not String(result).is_empty()
	if given:
		TScript.set_text(text_name, String(result))
	TScript.set_var(TScript.RESULT, 1 if given else 0)
