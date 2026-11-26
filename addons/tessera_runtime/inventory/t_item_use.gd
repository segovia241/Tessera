class_name TItemUse
extends RefCounted
## What using an item on the map does. Static registry of effects by name: an item names its
## effect in `TItem.field_effect`, and the system that knows how to carry it out registers a
## handler, `func(screen: TGameScreen, item: TItem) -> bool`, which may await (open a screen, show
## messages) and returns true when the item was used, so the bag takes one away if it is
## consumable. Handlers must be named static functions.

static var _handlers: Dictionary[StringName, Callable] = {}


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


static func clear() -> void:
	_handlers.clear()
