class_name TBag
extends RefCounted
## What the player carries: items by pocket with their quantities, the items registered for quick
## use, and money. `TBag.current()` is the game's bag, kept in the save section `tessera.bag`.
## An item takes one place in its pocket whatever its quantity; adding or removing is all or
## nothing.

signal changed
signal money_changed(amount: int)

enum Sort { NAME, TYPE, QUANTITY }

const MAX_MONEY: int = 9999999
const KEY_POCKETS: String = "pockets"
const KEY_REGISTERED: String = "registered"
const KEY_MONEY: String = "money"
const KEY_LAST_POCKET: String = "last_pocket"

var money: int = 0
var registered: Array[StringName] = []
var last_pocket: StringName = &""

var _lists: Dictionary[StringName, Array] = {}
var _counts: Dictionary[StringName, int] = {}
var _pocket_by_item: Dictionary[StringName, StringName] = {}
var _cursors: Dictionary[StringName, int] = {}


## The game's bag.
static func current() -> TBag:
	return TBagSection.shared().bag


func clear() -> void:
	_lists.clear()
	_counts.clear()
	_pocket_by_item.clear()
	_cursors.clear()
	registered.clear()
	last_pocket = &""
	money = 0
	changed.emit()
	money_changed.emit(money)


## The pocket an item is in: where the bag already keeps it, else where its definition says.
func pocket_of(id: StringName) -> StringName:
	if _pocket_by_item.has(id):
		return _pocket_by_item[id]
	return TItems.pocket_of(id)


## The ids in a pocket, in the bag's order.
func items_in(pocket: StringName) -> Array[StringName]:
	var list: Array[StringName] = []
	list.assign(_lists.get(pocket, []))
	return list


func slot_count(pocket: StringName) -> int:
	return (_lists.get(pocket, []) as Array).size()


func count(id: StringName) -> int:
	return _counts.get(id, 0)


func has(id: StringName, quantity: int = 1) -> bool:
	return quantity > 0 and count(id) >= quantity


func is_empty() -> bool:
	return _counts.is_empty()


## How many different items the bag holds.
func item_count() -> int:
	return _counts.size()


## How many more of an item fit. 0 for an item no one registered.
func room_for(id: StringName) -> int:
	var item: TItem = TItems.item(id)
	if item == null:
		return 0
	var pocket: TItemPocket = TItems.pocket(pocket_of(id))
	var stack_limit: int = pocket.stack_limit if pocket != null else 999
	if not item.countable:
		stack_limit = 1
	var held: int = count(id)
	if held == 0 and pocket != null and pocket.slot_limit >= 0 and slot_count(pocket.id) >= pocket.slot_limit:
		return 0
	return maxi(0, stack_limit - held)


func has_room(id: StringName, quantity: int = 1) -> bool:
	return quantity > 0 and room_for(id) >= quantity


## Adds `quantity` of an item. False, adding nothing, when they do not all fit or the item does
## not exist.
func add(id: StringName, quantity: int = 1) -> bool:
	if not has_room(id, quantity):
		return false
	if not _counts.has(id):
		var pocket: StringName = TItems.pocket_of(id)
		_pocket_by_item[id] = pocket
		_list(pocket).append(id)
	_counts[id] = count(id) + quantity
	changed.emit()
	return true


## Removes `quantity` of an item. False, removing nothing, when there are fewer.
func remove(id: StringName, quantity: int = 1) -> bool:
	if not has(id, quantity):
		return false
	var left: int = count(id) - quantity
	if left > 0:
		_counts[id] = left
	else:
		_counts.erase(id)
		_list(pocket_of(id)).erase(id)
		_pocket_by_item.erase(id)
		registered.erase(id)
	changed.emit()
	return true


## Moves an item to another place of its pocket.
func move(pocket: StringName, from: int, to: int) -> void:
	var list: Array = _list(pocket)
	if from < 0 or from >= list.size() or to < 0 or to >= list.size() or from == to:
		return
	var id: StringName = list[from]
	list.remove_at(from)
	list.insert(to, id)
	changed.emit()


## Orders a pocket by name, by type (`TItem.sort_order`, then id) or by quantity, largest first.
func sort(pocket: StringName, mode: Sort = Sort.NAME) -> void:
	var list: Array[StringName] = items_in(pocket)
	var keys: Dictionary[StringName, String] = {}
	var orders: Dictionary[StringName, int] = {}
	for id: StringName in list:
		var item: TItem = TItems.item(id)
		keys[id] = item.display_name().to_lower() if item != null else String(id)
		orders[id] = item.sort_order if item != null else 0
	var counts: Dictionary[StringName, int] = _counts
	match mode:
		Sort.NAME:
			list.sort_custom(func(a: StringName, b: StringName) -> bool:
				return keys[a].naturalnocasecmp_to(keys[b]) < 0 if keys[a] != keys[b] else String(a) < String(b))
		Sort.TYPE:
			list.sort_custom(func(a: StringName, b: StringName) -> bool:
				return orders[a] < orders[b] if orders[a] != orders[b] else String(a) < String(b))
		Sort.QUANTITY:
			list.sort_custom(func(a: StringName, b: StringName) -> bool:
				return counts[a] > counts[b] if counts[a] != counts[b] else String(a) < String(b))
	_lists[pocket] = Array(list)
	changed.emit()


func is_registered(id: StringName) -> bool:
	return registered.has(id)


## Registers an item the bag holds for quick use, or takes it off the list.
func set_registered(id: StringName, on: bool) -> void:
	if on == registered.has(id) or (on and not has(id)):
		return
	if on:
		registered.append(id)
	else:
		registered.erase(id)
	changed.emit()


func toggle_registered(id: StringName) -> bool:
	set_registered(id, not is_registered(id))
	return is_registered(id)


func has_money(amount: int) -> bool:
	return money >= amount


## Adds money (or takes it with a negative amount), kept between 0 and `MAX_MONEY`.
func add_money(amount: int) -> void:
	set_money(money + amount)


func set_money(amount: int) -> void:
	var clamped: int = clampi(amount, 0, MAX_MONEY)
	if clamped == money:
		return
	money = clamped
	money_changed.emit(money)


## Takes `amount` when there is enough. False, taking nothing, otherwise.
func spend(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false
	set_money(money - amount)
	return true


## Where the bag screen left its cursor in a pocket.
func cursor(pocket: StringName) -> int:
	return _cursors.get(pocket, 0)


func set_cursor(pocket: StringName, index: int) -> void:
	_cursors[pocket] = maxi(0, index)


func to_data() -> Dictionary:
	var pockets: Dictionary = {}
	for pocket: StringName in _lists:
		var entries: Array = []
		for id: StringName in _lists[pocket]:
			entries.append([String(id), count(id)])
		if not entries.is_empty():
			pockets[String(pocket)] = entries
	var marked: Array = []
	for id: StringName in registered:
		marked.append(String(id))
	return {KEY_POCKETS: pockets, KEY_REGISTERED: marked, KEY_MONEY: money, KEY_LAST_POCKET: String(last_pocket)}


## Fills the bag from saved data. Missing or wrongly typed values are skipped. An item no one
## registered any more stays in the pocket it was saved in, so it is not lost.
func from_data(data: Dictionary) -> void:
	_lists.clear()
	_counts.clear()
	_pocket_by_item.clear()
	_cursors.clear()
	registered.clear()
	var pockets: Variant = data.get(KEY_POCKETS)
	if pockets is Dictionary:
		for key: Variant in pockets as Dictionary:
			var entries: Variant = (pockets as Dictionary)[key]
			if not (key is String or key is StringName) or not entries is Array:
				continue
			for entry: Variant in entries as Array:
				_read_entry(StringName(str(key)), entry)
	var marked: Variant = data.get(KEY_REGISTERED)
	if marked is Array:
		for value: Variant in marked as Array:
			var id: StringName = StringName(str(value))
			if _counts.has(id) and not registered.has(id):
				registered.append(id)
	var saved_money: Variant = data.get(KEY_MONEY)
	money = clampi(int(saved_money), 0, MAX_MONEY) if saved_money is int or saved_money is float else 0
	var saved_pocket: Variant = data.get(KEY_LAST_POCKET)
	last_pocket = StringName(str(saved_pocket)) if saved_pocket is String or saved_pocket is StringName else &""
	changed.emit()
	money_changed.emit(money)


func _read_entry(saved_pocket: StringName, entry: Variant) -> void:
	if not entry is Array or (entry as Array).size() < 2:
		return
	var raw_id: Variant = (entry as Array)[0]
	var raw_count: Variant = (entry as Array)[1]
	if not (raw_id is String or raw_id is StringName) or not (raw_count is int or raw_count is float):
		return
	var id: StringName = StringName(str(raw_id))
	var quantity: int = int(raw_count)
	if id == &"" or quantity <= 0 or _counts.has(id):
		return
	var pocket: StringName = TItems.pocket_of(id) if TItems.has(id) else saved_pocket
	_counts[id] = quantity
	_pocket_by_item[id] = pocket
	_list(pocket).append(id)


func _list(pocket: StringName) -> Array:
	if not _lists.has(pocket):
		_lists[pocket] = []
	return _lists[pocket]
