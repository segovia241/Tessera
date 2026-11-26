class_name TDebugMenu
extends RefCounted
## The debug menu (screen id `debug`): a static registry of entries any system adds from its
## `tessera_boot.gd`, listed by section. It exists only in debug builds or when the project setting
## `tessera/debug/menu` is true; then `hotkey` (F6) opens and closes it from anywhere and the
## in-game menu lists it. An entry runs a `Callable` or opens a submenu of entries made on demand.

const SETTING: String = "tessera/debug/menu"
const SCREEN_ID: StringName = &"debug"
const ARG_MENU: String = "menu"
const FPS_SCENE: String = "res://addons/tessera_runtime/screens/debug/fps_overlay.tscn"
const HOTKEY_NODE: StringName = &"TesseraDebugHotkey"


class Entry:
	extends RefCounted
	var id: StringName = &""
	var title_key: String = ""
	var title_args: Dictionary = {}
	var title: String = ""
	var section: String = ""
	var order: int = 0
	var action: Callable = Callable()
	var status: Callable = Callable()
	var entries_from: Callable = Callable()
	var visible_when: Callable = Callable()

	func is_visible() -> bool:
		return not visible_when.is_valid() or bool(visible_when.call())

	func is_menu() -> bool:
		return entries_from.is_valid()

	func text() -> String:
		if not title.is_empty():
			return title
		return String(TranslationServer.translate(StringName(title_key))).format(title_args)

	func status_text() -> String:
		return str(status.call()) if status.is_valid() else ""

	func children() -> Array[Entry]:
		var list: Array[Entry] = []
		if entries_from.is_valid():
			list.assign(entries_from.call())
		return list


## The key that opens and closes the menu while it is available.
static var hotkey: Key = KEY_F6
## Behave as a release build: only the project setting makes the menu available (tests).
static var ignore_debug_build: bool = false

static var _entries: Dictionary[StringName, Entry] = {}
static var _hotkey_node: Node = null
static var _fps: Node = null


## Adds or replaces an entry. `section` is the translation key of the header it goes under;
## `action` takes no arguments and may return a text to show as the result. Sections are listed by
## the lowest `order` of their entries.
static func register(id: StringName, title_key: String, section: String, action: Callable, order: int = 0) -> Entry:
	var item: Entry = Entry.new()
	item.id = id
	item.title_key = title_key
	item.section = section
	item.action = action
	item.order = order
	_entries[id] = item
	return item


## Adds or replaces an entry that opens a submenu; `entries_from() -> Array[Entry]` builds its
## entries each time it opens (see `make` and `make_named`).
static func register_menu(id: StringName, title_key: String, section: String, entries_from: Callable, order: int = 0) -> Entry:
	var item: Entry = register(id, title_key, section, Callable(), order)
	item.entries_from = entries_from
	return item


## An entry for a submenu, titled with a translation key.
static func make(title_key: String, action: Callable, title_args: Dictionary = {}) -> Entry:
	var item: Entry = Entry.new()
	item.title_key = title_key
	item.title_args = title_args
	item.action = action
	return item


## An entry for a submenu, titled with a name that is not translated (an id, a file, a language).
static func make_named(title: String, action: Callable) -> Entry:
	var item: Entry = Entry.new()
	item.title = title
	item.action = action
	return item


static func unregister(id: StringName) -> void:
	_entries.erase(id)


static func entry(id: StringName) -> Entry:
	return _entries.get(id)


## Every entry, or only the visible ones, by `order` and then by id.
static func entries(only_visible: bool = true) -> Array[Entry]:
	var list: Array[Entry] = []
	for item: Entry in _entries.values():
		if not only_visible or item.is_visible():
			list.append(item)
	sort(list)
	return list


static func sort(list: Array[Entry]) -> void:
	list.sort_custom(func(a: Entry, b: Entry) -> bool:
		return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))


## The sections of a sorted list of entries, in the order their first entry appears.
static func sections_of(list: Array[Entry]) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for item: Entry in list:
		if not found.has(item.section):
			found.append(item.section)
	return found


static func clear() -> void:
	_entries.clear()


## Whether this build has the debug menu: a debug build, or `tessera/debug/menu` set to true.
static func available() -> bool:
	if OS.is_debug_build() and not ignore_debug_build:
		return true
	return bool(ProjectSettings.get_setting(SETTING, false))


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func is_open() -> bool:
	return TGameScreens.is_open(SCREEN_ID)


## Opens the menu on top of whatever is shown. Null when it is not available.
static func open(in_tree: SceneTree = null) -> TGameScreen:
	if not available():
		return null
	TGameBoot.ensure()
	return TGameScreens.open(in_tree if in_tree != null else tree(), SCREEN_ID)


## Closes the menu, its submenus and any screen opened over them.
static func close() -> void:
	for screen: TGameScreen in TGameScreens.stack():
		if screen.screen_id == SCREEN_ID:
			TGameScreens.close(screen)
			return


static func toggle(in_tree: SceneTree = null) -> void:
	if is_open():
		close()
	else:
		open(in_tree)


## Adds the node that listens for `hotkey` under the root, once.
static func install(in_tree: SceneTree = null) -> void:
	if _hotkey_node != null and is_instance_valid(_hotkey_node):
		return
	var target: SceneTree = in_tree if in_tree != null else tree()
	if target == null or target.root == null:
		return
	_hotkey_node = TDebugHotkey.new()
	_hotkey_node.name = HOTKEY_NODE
	target.root.add_child.call_deferred(_hotkey_node)


static func hotkey_node() -> Node:
	return _hotkey_node if _hotkey_node != null and is_instance_valid(_hotkey_node) else null


static func fps_visible() -> bool:
	return _fps != null and is_instance_valid(_fps)


## Shows or hides the frames-per-second counter over the game.
static func set_fps_visible(on: bool, in_tree: SceneTree = null) -> void:
	if on == fps_visible():
		return
	if not on:
		_fps.queue_free()
		_fps = null
		return
	var target: SceneTree = in_tree if in_tree != null else tree()
	var packed: PackedScene = load(FPS_SCENE) as PackedScene
	if target == null or packed == null:
		return
	_fps = packed.instantiate()
	target.root.add_child(_fps)
