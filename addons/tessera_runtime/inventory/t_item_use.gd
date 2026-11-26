class_name TItemUse
extends RefCounted
## What using an item on the map does. Static registry of effects by name: an item names its
## effect in `TItem.field_effect`, and the system that knows how to carry it out registers a
## handler, `func(screen: TGameScreen, item: TItem) -> bool`, which may await (open a screen, show
## messages) and returns true when the item was used, so the bag takes one away if it is
## consumable. Handlers must be named static functions.
## Giving an item to someone to hold (Give in the bag) works the same way through one handler,
## `set_give_handler`, set by the system that has someone to give it to (a party).

static var _handlers: Dictionary[StringName, Callable] = {}
static var _give: Callable = Callable()


static func register(effect: StringName, handler: Callable) -> void:
	_handlers[effect] = handler


static func unregister(effect: StringName) -> void:
	_handlers.erase(effect)


static func has_effect(effect: StringName) -> bool:
	return _handlers.has(effect)


## Whether Use can do something with the item here.
static func can_use(item: TItem) -> bool:
	return item != null and item.field_effect != &"" and _handlers.has(item.field_effect)


## Runs the item's effect from `screen`. True when it was used.
static func use(screen: TGameScreen, item: TItem) -> bool:
	if not can_use(item):
		return false
	var handler: Callable = _handlers[item.field_effect]
	var used: Variant = await handler.call(screen, item)
	return used == true


## `func(screen: TGameScreen, item: TItem) -> bool`: asks who gets the item and gives it, true
## when it was given (the bag then takes one away). A named static function; an empty `Callable`
## removes it.
static func set_give_handler(handler: Callable) -> void:
	_give = handler


static func has_give_handler() -> bool:
	return _give.is_valid()


## Whether Give can do something with the item: it can be held and someone takes it.
static func can_give(item: TItem) -> bool:
	return item != null and item.can_hold() and _give.is_valid()


## Runs the give handler from `screen`. True when the item was given.
static func give(screen: TGameScreen, item: TItem) -> bool:
	if not can_give(item):
		return false
	var given: Variant = await _give.call(screen, item)
	return given == true


static func clear() -> void:
	_handlers.clear()
	_give = Callable()
