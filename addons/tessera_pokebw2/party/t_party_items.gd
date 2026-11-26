class_name TPartyItems
extends RefCounted
## How the party menu reaches the bag without knowing it. The bag system sets `store` (puts an item
## taken from a Pokémon back in the bag and tells whether it fit); giving an item opens the screen
## `GIVE_SCREEN` with `{"mode": "give", "pokemon": index}`, which closes with the id of the item it
## took out of the bag (a `String` or `{"item": id}`), or null.

const GIVE_SCREEN: StringName = &"bag"

## `func(item_id: String) -> bool`.
static var store: Callable = Callable()


static func can_give() -> bool:
	return TGameScreens.has(GIVE_SCREEN)


static func can_take() -> bool:
	return store.is_valid()


## Gives `item_id` back to the bag. False when there is no bag or it refused.
static func put_back(item_id: String) -> bool:
	if item_id.is_empty() or not store.is_valid():
		return false
	return store.call(item_id) == true


## The item id in what the give screen closed with, "" when it gave none.
static func item_of(result: Variant) -> String:
	if result is String or result is StringName:
		return BattleUtils.to_id(String(result))
	if result is Dictionary:
		return BattleUtils.to_id(str((result as Dictionary).get("item", "")))
	return ""
