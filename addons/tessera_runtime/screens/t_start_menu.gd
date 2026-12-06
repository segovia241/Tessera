class_name TStartMenu
extends RefCounted
## The entries of the in-game menu (the one `menu` opens on the map). Static registry: each system
## adds its entry from its `tessera_boot.gd`, and the menu screen (id `start_menu`) lists them by
## `order`. An entry opens a screen (`screen_id`) or calls `action`; `visible_when`, when set, hides
## it while it returns false. An entry with `listed` false is never a row of a menu that lists every
## entry: a menu scene reaches it only through `TStartMenuScreen.shortcuts` or `shortcut_buttons`, or
## by naming it in `entry_ids`.


class Entry:
	extends RefCounted
	var id: StringName = &""
	var title_key: String = ""
	var screen_id: StringName = &""
	var order: int = 0
	var icon: String = ""
	var action: Callable = Callable()
	var visible_when: Callable = Callable()
	var listed: bool = true

	func is_visible() -> bool:
		return not visible_when.is_valid() or bool(visible_when.call())


const SCREEN_ID: StringName = &"start_menu"

static var _entries: Dictionary[StringName, Entry] = {}


## Adds or replaces an entry. `icon` is a texture path the menu scene may show.
static func register(id: StringName, title_key: String, screen_id: StringName, order: int, icon: String = "") -> Entry:
	var found_entry: Entry = Entry.new()
	found_entry.id = id
	found_entry.title_key = title_key
	found_entry.screen_id = screen_id
	found_entry.order = order
	found_entry.icon = icon
	_entries[id] = found_entry
	return found_entry


static func unregister(id: StringName) -> void:
	_entries.erase(id)


static func entry(id: StringName) -> Entry:
	return _entries.get(id)


## Every entry, or only the visible ones, sorted by `order` and then by id.
static func entries(only_visible: bool = true) -> Array[Entry]:
	var list: Array[Entry] = []
	for item: Entry in _entries.values():
		if not only_visible or item.is_visible():
			list.append(item)
	list.sort_custom(func(a: Entry, b: Entry) -> bool:
		return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return list


static func clear() -> void:
	_entries.clear()
