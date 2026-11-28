class_name TItems
extends RefCounted
## The items and pockets a game has. Static registry: a game or a module registers `TItem`s one by
## one (`register`, `register_folder`) or a source that makes them on demand (`add_source`, for
## data sets of hundreds of items that should not all load at start), and its `TItemPocket`s.

const POCKET_ITEMS: StringName = &"items"
const POCKET_KEY_ITEMS: StringName = &"key_items"
const ARGUMENT_PREFIX: String = "item_"

static var _items: Dictionary[StringName, TItem] = {}
static var _missing: Dictionary[StringName, bool] = {}
static var _pockets: Dictionary[StringName, TItemPocket] = {}
static var _resolvers: Array[Callable] = []
static var _listers: Array[Callable] = []


static func register(p_item: TItem) -> void:
	if p_item == null or p_item.id == &"":
		push_warning("TItems: an item needs an id")
		return
	_items[p_item.id] = p_item
	_missing.erase(p_item.id)


static func unregister(id: StringName) -> void:
	_items.erase(id)
	_missing.erase(id)


## Registers every `TItem` saved as `.tres` in a folder. Returns how many.
static func register_folder(folder: String) -> int:
	var count: int = 0
	var access: DirAccess = DirAccess.open(folder)
	if access == null:
		return 0
	for file: String in access.get_files():
		var file_name: String = file.trim_suffix(".remap")
		if file_name.get_extension() != "tres":
			continue
		var found_item: TItem = load(folder.path_join(file_name)) as TItem
		if found_item != null and found_item.id != &"":
			register(found_item)
			count += 1
	return count


## Adds a source of items made on demand. `resolver` is `func(id: StringName) -> TItem` (null when
## it has no such item) and `lister` is `func() -> PackedStringArray` with every id it can make.
## Both must be named static functions.
static func add_source(resolver: Callable, lister: Callable = Callable()) -> void:
	if resolver.is_valid() and not _resolvers.has(resolver):
		_resolvers.append(resolver)
	if lister.is_valid() and not _listers.has(lister):
		_listers.append(lister)
	_missing.clear()


static func remove_source(resolver: Callable, lister: Callable = Callable()) -> void:
	_resolvers.erase(resolver)
	_listers.erase(lister)


## The item with this id, null when no one has it.
static func item(id: StringName) -> TItem:
	if id == &"":
		return null
	var found: TItem = _items.get(id)
	if found != null or _missing.has(id):
		return found
	for resolver: Callable in _resolvers:
		found = resolver.call(id) as TItem
		if found != null:
			_items[id] = found
			return found
	_missing[id] = true
	return null


static func has(id: StringName) -> bool:
	return item(id) != null


## The id an argument of a script or a data file means: `ITEM_POTION`, `Potion`, `potion` and
## `ITEM_ORAN_BERRY` for an item registered as `oranberry` all resolve, to the item's own id (a
## resolver may accept other spellings, `poke_ball` for `pokeball`). Empty when there is none.
static func find(argument: String) -> StringName:
	var text: String = argument.strip_edges()
	if text.is_empty():
		return &""
	var lower: String = text.to_lower()
	var short: String = lower.trim_prefix(ARGUMENT_PREFIX)
	var candidates: PackedStringArray = PackedStringArray([text, lower, short.replace("_", ""), short, short.replace(" ", "_"), short.replace(" ", "").replace("-", "").replace("_", "")])
	for candidate: String in candidates:
		var found: TItem = item(StringName(candidate))
		if found != null:
			return found.id if found.id != &"" else StringName(candidate)
	return &""


## Every known id: the registered items and what the sources list.
static func ids() -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for id: StringName in _items:
		seen[String(id)] = true
	for lister: Callable in _listers:
		for id: String in lister.call() as PackedStringArray:
			seen[id] = true
	var list: PackedStringArray = PackedStringArray(seen.keys())
	list.sort()
	return list


static func register_pocket(p_pocket: TItemPocket) -> void:
	if p_pocket == null or p_pocket.id == &"":
		push_warning("TItems: a pocket needs an id")
		return
	_pockets[p_pocket.id] = p_pocket


static func unregister_pocket(id: StringName) -> void:
	_pockets.erase(id)


static func pocket(id: StringName) -> TItemPocket:
	return _pockets.get(id)


## The pockets by `order`, then by id.
static func pockets() -> Array[TItemPocket]:
	var list: Array[TItemPocket] = []
	list.assign(_pockets.values())
	list.sort_custom(_pocket_before)
	return list


static func pocket_ids() -> Array[StringName]:
	var list: Array[StringName] = []
	for entry: TItemPocket in pockets():
		list.append(entry.id)
	return list


## The pocket an item is kept in: its own when it is registered, else the first one.
static func pocket_of(id: StringName) -> StringName:
	var found: TItem = item(id)
	if found != null and _pockets.has(found.pocket):
		return found.pocket
	var list: Array[TItemPocket] = pockets()
	return list[0].id if not list.is_empty() else &""


static func clear() -> void:
	_items.clear()
	_missing.clear()
	_pockets.clear()
	_resolvers.clear()
	_listers.clear()


static func _pocket_before(a: TItemPocket, b: TItemPocket) -> bool:
	return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
