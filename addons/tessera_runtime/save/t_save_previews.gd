class_name TSavePreviews
extends RefCounted
## What a save shows before it is loaded (title menu, save screen). Static registry of small
## scenes, each fed with the slot's `TSave.slot_info()`: the game state shows the player and the
## play time, a module adds its own (the party). The root node of a preview scene implements
## `func show_save(slot_info: Dictionary) -> void`. The screens place the previews in `order`.

static var _scenes: Dictionary[StringName, String] = {}
static var _orders: Dictionary[StringName, int] = {}


static func register(id: StringName, p_scene_path: String, order: int = 0) -> void:
	_scenes[id] = p_scene_path
	_orders[id] = order


static func unregister(id: StringName) -> void:
	_scenes.erase(id)
	_orders.erase(id)


static func ids() -> Array[StringName]:
	var list: Array[StringName] = _scenes.keys()
	list.sort_custom(func(a: StringName, b: StringName) -> bool:
		return _orders[a] < _orders[b] if _orders[a] != _orders[b] else String(a) < String(b))
	return list


static func scene_path(id: StringName) -> String:
	return _scenes.get(id, "")


## Instances every preview and shows `slot_info` on it. `overrides` gives a registered id another
## scene (a screen's own look for it); an id that is not registered is not shown.
static func build(slot_info: Dictionary, overrides: Dictionary[StringName, PackedScene] = {}) -> Array[Node]:
	var nodes: Array[Node] = []
	for id: StringName in ids():
		var packed: PackedScene = overrides.get(id, null) as PackedScene
		if packed == null:
			packed = load(_scenes[id]) as PackedScene if ResourceLoader.exists(_scenes[id]) else null
		var node: Node = packed.instantiate() if packed != null else null
		if node == null:
			continue
		if node.has_method(&"show_save"):
			node.call(&"show_save", slot_info)
		nodes.append(node)
	return nodes


static func clear() -> void:
	_scenes.clear()
	_orders.clear()
