class_name TTitleMenu
extends RefCounted
## The entries of the menu after the title (screen id `title_menu`): Continue, New Game, Options
## and whatever a game or a module adds (a Mystery Gift). Static registry, filled from the
## `tessera_boot.gd` scripts and listed by `order`. An entry opens a screen (`screen_id`) or calls
## `action` with the menu screen; `visible_when`, when set, hides it while it returns false and
## `is_new` shows its "new" mark while it returns true. The callables must be named static
## functions. New Game goes to what the project setting `tessera/game/start` names: a scene path
## (`res://`, `uid://`) to change to, or the id of a screen to open (the first step of the game's
## opening). Continue and New Game first finish loading (`TGameLoading.run`, the screen `loading`).


class Entry:
	extends RefCounted
	var id: StringName = &""
	var title_key: String = ""
	var screen_id: StringName = &""
	var order: int = 0
	var action: Callable = Callable()
	var visible_when: Callable = Callable()
	var is_new: Callable = Callable()

	func is_visible() -> bool:
		return not visible_when.is_valid() or bool(visible_when.call())

	func shows_new() -> bool:
		return is_new.is_valid() and bool(is_new.call())


const SCREEN_ID: StringName = &"title_menu"
const START_SETTING: String = "tessera/game/start"
const CONTINUE: StringName = &"continue"
const NEW_GAME: StringName = &"new_game"
const OPTIONS: StringName = &"options"
const ORDER_CONTINUE: int = 10
const ORDER_NEW_GAME: int = 20
const ORDER_OPTIONS: int = 90
const SLOT: int = 0

static var _entries: Dictionary[StringName, Entry] = {}


## Adds or replaces an entry.
static func register(id: StringName, title_key: String, order: int, screen_id: StringName = &"") -> Entry:
	var item: Entry = Entry.new()
	item.id = id
	item.title_key = title_key
	item.order = order
	item.screen_id = screen_id
	_entries[id] = item
	return item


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
	list.sort_custom(_before)
	return list


static func clear() -> void:
	_entries.clear()


## Registers Continue, New Game and Options.
static func register_builtin() -> void:
	var resume: Entry = register(CONTINUE, "TITLE_MENU_CONTINUE", ORDER_CONTINUE)
	resume.action = continue_game
	resume.visible_when = has_save
	var fresh: Entry = register(NEW_GAME, "TITLE_MENU_NEW_GAME", ORDER_NEW_GAME)
	fresh.action = ask_new_game
	register(OPTIONS, "TITLE_MENU_OPTIONS", ORDER_OPTIONS, OPTIONS)


static func has_save() -> bool:
	return TSave.has_save(SLOT)


## What New Game starts: the project setting `tessera/game/start`.
static func start_target() -> String:
	return str(ProjectSettings.get_setting(START_SETTING, ""))


static func is_scene(target: String) -> bool:
	return target.begins_with("res://") or target.begins_with("uid://")


static func can_start(target: String) -> bool:
	if target.is_empty():
		return false
	return ResourceLoader.exists(target) if is_scene(target) else TGameScreens.has(StringName(target))


## Continue as the menu runs it: after what is left to load (`TGameLoading`). A save that cannot
## be read fails at once, without the loading screen.
static func continue_game(menu: TTitleMenuScreen) -> void:
	if TSave.slot_info(SLOT).is_empty():
		menu.fail("TITLE_MENU_CONTINUE_FAILED")
		return
	TGameLoading.run(menu.get_tree(), _continue_now.bind(menu))


static func _continue_now(menu: TTitleMenuScreen) -> void:
	var tree: SceneTree = menu.get_tree()
	var err: Error = TSave.continue_game(tree, SLOT)
	if err != OK:
		menu.fail("TITLE_MENU_CONTINUE_FAILED")
		return
	menu.stop_music()
	TGameScreens.close_all()


## New Game as the menu runs it: with a save in the slot the menu asks first.
static func ask_new_game(menu: TTitleMenuScreen) -> void:
	if has_save() and menu.ask_new_game():
		return
	new_game(menu)


## New Game without asking: after what is left to load (`TGameLoading`).
static func new_game(menu: TTitleMenuScreen) -> void:
	if not can_start(start_target()):
		menu.fail("TITLE_MENU_NO_START")
		return
	TGameLoading.run(menu.get_tree(), _new_game_now.bind(menu))


static func _new_game_now(menu: TTitleMenuScreen) -> void:
	var target: String = start_target()
	if not can_start(target):
		menu.fail("TITLE_MENU_NO_START")
		return
	var tree: SceneTree = menu.get_tree()
	TSave.new_game()
	TGameScreens.close_all()
	if is_scene(target):
		menu.stop_music()
		tree.change_scene_to_file(target)
	else:
		TGameScreens.open(tree, StringName(target))


static func _before(a: Entry, b: Entry) -> bool:
	return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)
