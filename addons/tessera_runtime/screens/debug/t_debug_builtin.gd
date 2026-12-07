class_name TDebugBuiltin
extends RefCounted
## The entries the debug menu always has: save and load a slot, change language, go to the test
## map or any map, open any registered screen, go back to the title, toggle fullscreen and show the
## FPS counter, force the touch pad shown or hidden.

const SECTION_GAME: String = "DEBUG_SECTION_GAME"
const SECTION_SCREENS: String = "DEBUG_SECTION_SCREENS"
const SECTION_DISPLAY: String = "DEBUG_SECTION_DISPLAY"
const TITLE_SCREEN: StringName = &"title"
const SAVE: StringName = &"save"
const LOAD: StringName = &"load"
const LANGUAGE: StringName = &"language"
const SCREENS: StringName = &"screens"
const TITLE: StringName = &"title"
const FULLSCREEN: StringName = &"fullscreen"
const FPS: StringName = &"fps"
const TOUCH_PAD: StringName = &"touch_pad"
const TEST_MAP: StringName = &"test_map"
const MAPS: StringName = &"maps"
## The scene "Go to the test map" looks for, beside the current map and in `MAPS_DIR`.
const TEST_MAP_FILE: String = "test_map.tscn"
const MAPS_DIR: String = "res://maps"

## A way to show a screen from the debug menu with sample data (`register_sample`).
class Sample:
	extends RefCounted
	var label: String = ""
	var screen: StringName = &""
	var opener: Callable = Callable()

static var _samples: Dictionary[String, Sample] = {}


static func register() -> void:
	register_samples()
	if TSave.slot_count() > 1:
		TDebugMenu.register_menu(SAVE, "DEBUG_SAVE", SECTION_GAME, slot_entries.bind(save), 10)
		TDebugMenu.register_menu(LOAD, "DEBUG_LOAD", SECTION_GAME, slot_entries.bind(load_game), 20)
	else:
		TDebugMenu.register(SAVE, "DEBUG_SAVE", SECTION_GAME, save.bind(0), 10)
		TDebugMenu.register(LOAD, "DEBUG_LOAD", SECTION_GAME, load_game.bind(0), 20)
	var language: TDebugMenu.Entry = TDebugMenu.register_menu(LANGUAGE, "DEBUG_LANGUAGE", SECTION_GAME, language_entries, 30)
	language.status = language_status
	var test_map: TDebugMenu.Entry = TDebugMenu.register(TEST_MAP, "DEBUG_TEST_MAP", SECTION_GAME, go_to_test_map, 32)
	test_map.visible_when = has_test_map
	TDebugMenu.register_menu(MAPS, "DEBUG_GO_TO_MAP", SECTION_GAME, map_entries, 34)
	TDebugMenu.register_menu(SCREENS, "DEBUG_OPEN_SCREEN", SECTION_SCREENS, screen_entries, 40)
	var title: TDebugMenu.Entry = TDebugMenu.register(TITLE, "DEBUG_TITLE_SCREEN", SECTION_SCREENS, to_title, 50)
	title.visible_when = has_title
	var fullscreen: TDebugMenu.Entry = TDebugMenu.register(FULLSCREEN, "DEBUG_FULLSCREEN", SECTION_DISPLAY, toggle_fullscreen, 60)
	fullscreen.status = fullscreen_status
	fullscreen.visible_when = TSettings.has_window
	var fps: TDebugMenu.Entry = TDebugMenu.register(FPS, "DEBUG_FPS", SECTION_DISPLAY, toggle_fps, 70)
	fps.status = fps_status
	var touch_pad: TDebugMenu.Entry = TDebugMenu.register(TOUCH_PAD, "DEBUG_TOUCH_PAD", SECTION_DISPLAY, cycle_touch_pad, 80)
	touch_pad.status = touch_pad_status


static func language_status() -> String:
	return TLocale.language_name(TLocale.current())


static func has_title() -> bool:
	return TGameScreens.has(TITLE_SCREEN)


static func fullscreen_status() -> String:
	return on_off(bool(TSettings.value(TSettings.DISPLAY_FULLSCREEN, false)))


static func fps_status() -> String:
	return on_off(TDebugMenu.fps_visible())


static func touch_pad_status() -> String:
	match TTouchControls.forced_mode():
		TTouchControls.MODE_SHOWN:
			return text("DEBUG_TOUCH_PAD_SHOWN")
		TTouchControls.MODE_HIDDEN:
			return text("DEBUG_TOUCH_PAD_HIDDEN")
	return text("DEBUG_TOUCH_PAD_AUTO")


static func on_off(on: bool) -> String:
	return text("DEBUG_ON") if on else text("DEBUG_OFF")


static func text(key: String, values: Dictionary = {}) -> String:
	return String(TranslationServer.translate(StringName(key))).format(values)


static func slot_entries(action: Callable) -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for slot: int in TSave.slot_count():
		list.append(TDebugMenu.make("DEBUG_SLOT", action.bind(slot), {"slot": slot + 1}))
	return list


static func save(slot: int) -> String:
	var map: TesseraMap = current_map()
	var err: Error = TSave.save_game(map, slot) if map != null else TSave.save_slot(slot)
	if err != OK:
		return text("DEBUG_SAVE_FAILED", {"slot": slot + 1, "error": error_string(err)})
	return text("DEBUG_SAVED", {"slot": slot + 1})


static func load_game(slot: int) -> String:
	if not TSave.has_save(slot):
		return text("DEBUG_LOAD_EMPTY", {"slot": slot + 1})
	var err: Error = TSave.load_slot(slot)
	if err != OK:
		return text("DEBUG_LOAD_FAILED", {"slot": slot + 1, "error": error_string(err)})
	var path: String = TSave.state().map_path
	if path.is_empty() or not ResourceLoader.exists(path):
		return text("DEBUG_LOADED_NO_MAP", {"slot": slot + 1})
	TGameScreens.close_all()
	err = TSave.continue_game(TDebugMenu.tree(), slot)
	if err != OK:
		push_warning("TDebugBuiltin: could not load slot %d (%s)" % [slot, error_string(err)])
	return ""


static func language_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = [TDebugMenu.make(String(TLocale.SYSTEM_KEY), set_language.bind(TLocale.SYSTEM))]
	for code: String in TLocale.available():
		list.append(TDebugMenu.make_named(TLocale.language_name(code), set_language.bind(code)))
	return list


static func set_language(code: String) -> String:
	if TSettings.is_defined(TSettings.LANGUAGE):
		TSettings.set_value(TSettings.LANGUAGE, code)
	else:
		TLocale.set_locale(code)
	return TLocale.language_name(TLocale.current())


## Adds to "Open screen" an entry `label` that shows `screen` the way the game would, with sample
## data: `opener(tree: SceneTree)` opens it and may return a text to show instead (when it cannot).
## A screen with samples is listed through them; one without opens with no arguments. A later
## sample with the same label replaces the earlier one, so a module can redo the runtime's.
static func register_sample(label: String, screen: StringName, opener: Callable) -> void:
	var sample: Sample = Sample.new()
	sample.label = label
	sample.screen = screen
	sample.opener = opener
	_samples[label] = sample


static func unregister_sample(label: String) -> void:
	_samples.erase(label)


static func samples_of(screen: StringName) -> Array[Sample]:
	var list: Array[Sample] = []
	for label: String in _samples:
		if _samples[label].screen == screen:
			list.append(_samples[label])
	list.sort_custom(func(a: Sample, b: Sample) -> bool: return a.label < b.label)
	return list


static func screen_entries() -> Array[TDebugMenu.Entry]:
	var ids: PackedStringArray = PackedStringArray()
	for id: StringName in TGameScreens.ids():
		if id != TDebugMenu.SCREEN_ID:
			ids.append(String(id))
	ids.sort()
	var list: Array[TDebugMenu.Entry] = []
	for id: String in ids:
		var samples: Array[Sample] = samples_of(StringName(id))
		if samples.is_empty():
			list.append(TDebugMenu.make_named(id, open_screen.bind(StringName(id))))
		for sample: Sample in samples:
			list.append(TDebugMenu.make_named(sample.label, open_sample.bind(sample.label)))
	return list


static func open_sample(label: String) -> String:
	var sample: Sample = _samples.get(label) as Sample
	if sample == null or not sample.opener.is_valid():
		return text("DEBUG_NO_SCREEN", {"screen": label})
	var tree: SceneTree = TDebugMenu.tree()
	TDebugMenu.close()
	var said: Variant = sample.opener.call(tree)
	return str(said) if said is String else ""


static func register_samples() -> void:
	register_sample("message", &"message", sample_message)
	register_sample("name_input · player", &"name_input", sample_player_name)
	register_sample("name_input · box", &"name_input", sample_box_name)
	register_sample("place_name", TPlaceName.SCREEN_ID, sample_place_name)


static func sample_message(tree: SceneTree) -> Variant:
	TMessage.open(tree, text("DEBUG_SAMPLE_MESSAGE"))
	return null


static func sample_player_name(tree: SceneTree) -> Variant:
	TNameInput.ask_player_name(tree, TSave.state().player_name)
	return null


static func sample_box_name(tree: SceneTree) -> Variant:
	TNameInput.ask_box_name(tree, text("DEBUG_SAMPLE_BOX"))
	return null


static func sample_place_name(tree: SceneTree) -> Variant:
	var map: TesseraMap = current_map()
	var place: String = map.properties.place_name() if map != null and map.properties != null else ""
	TPlaceName.show_text(tree, place if not place.is_empty() else text("PLACE_NAME_SAMPLE"))
	return null


static func open_screen(id: StringName) -> String:
	var path: String = TGameScreens.scene_path(id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return text("DEBUG_NO_SCREEN", {"screen": String(id)})
	var tree: SceneTree = TDebugMenu.tree()
	TDebugMenu.close()
	TGameScreens.open(tree, id)
	return ""


## The folders whose scenes "Go to a map" lists: the current map's, then `MAPS_DIR`.
static func map_dirs() -> PackedStringArray:
	var dirs: PackedStringArray = PackedStringArray()
	var map: TesseraMap = current_map()
	if map != null and not map.scene_file_path.is_empty():
		dirs.append(map.scene_file_path.get_base_dir())
	if not dirs.has(MAPS_DIR) and DirAccess.dir_exists_absolute(MAPS_DIR):
		dirs.append(MAPS_DIR)
	return dirs


## Every map scene of `map_dirs()`, sorted by file name within each folder; `MAPS_DIR` also with
## the maps of its subfolders (the map editor's folders), after its own.
static func map_paths() -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for dir: String in map_dirs():
		_add_scenes(dir, dir == MAPS_DIR, paths)
	return paths


static func _add_scenes(dir: String, deep: bool, paths: PackedStringArray) -> void:
	var files: PackedStringArray = PackedStringArray()
	var subdirs: PackedStringArray = PackedStringArray()
	for file: String in ResourceLoader.list_directory(dir):
		if file.ends_with("/"):
			if deep and not file.begins_with("."):
				subdirs.append(file.trim_suffix("/"))
		elif file.get_extension() == "tscn":
			files.append(file)
	files.sort()
	for file: String in files:
		if not paths.has(dir.path_join(file)):
			paths.append(dir.path_join(file))
	subdirs.sort()
	for sub: String in subdirs:
		_add_scenes(dir.path_join(sub), true, paths)


## The name a map has in "Go to a map": its path under `MAPS_DIR` (or its folder) without `.tscn`.
static func map_name(path: String) -> String:
	if path.begins_with(MAPS_DIR + "/"):
		return path.trim_prefix(MAPS_DIR + "/").get_basename()
	return path.get_file().get_basename()


## The test map of the game (`TEST_MAP_FILE` beside the current map or in `MAPS_DIR`), or "".
static func test_map_path() -> String:
	for dir: String in map_dirs():
		if ResourceLoader.exists(dir.path_join(TEST_MAP_FILE)):
			return dir.path_join(TEST_MAP_FILE)
	return ""


static func has_test_map() -> bool:
	return not test_map_path().is_empty()


static func go_to_test_map() -> String:
	var path: String = test_map_path()
	if path.is_empty():
		return text("DEBUG_NO_TEST_MAP")
	return go_to_map(path)


static func map_entries() -> Array[TDebugMenu.Entry]:
	var list: Array[TDebugMenu.Entry] = []
	for path: String in map_paths():
		list.append(TDebugMenu.make_named(map_name(path), go_to_map.bind(path)))
	return list


## Closes the menu and travels to `path`, where the player starts as the scene places them.
static func go_to_map(path: String) -> String:
	var tree: SceneTree = TDebugMenu.tree()
	if tree == null or not ResourceLoader.exists(path):
		return text("DEBUG_NO_MAP", {"map": path})
	var map: TesseraMap = current_map()
	if TMapTravel.is_traveling():
		return text("DEBUG_MAP_BUSY")
	TDebugMenu.close()
	TGameScreens.close_all()
	if map == null:
		tree.change_scene_to_file(path)
	elif TMapTravel.travel(map, path, &"") == null:
		return text("DEBUG_MAP_BUSY")
	return ""


static func to_title() -> String:
	var tree: SceneTree = TDebugMenu.tree()
	TGameScreens.close_all()
	TGameScreens.open(tree, TITLE_SCREEN)
	return ""


static func toggle_fullscreen() -> String:
	TSettings.set_value(TSettings.DISPLAY_FULLSCREEN, not bool(TSettings.value(TSettings.DISPLAY_FULLSCREEN, false)))
	return ""


## Auto, then always shown, then always hidden, then auto again.
static func cycle_touch_pad() -> String:
	TTouchControls.set_forced_mode(TDebugMenu.tree(), (TTouchControls.forced_mode() + 1) % 3)
	return ""


static func toggle_fps() -> String:
	TDebugMenu.set_fps_visible(not TDebugMenu.fps_visible())
	return ""


static func current_map() -> TesseraMap:
	var tree: SceneTree = TDebugMenu.tree()
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return null
	if scene is TesseraMap:
		return scene as TesseraMap
	for node: Node in scene.find_children("*", "TesseraMap", true, false):
		return node as TesseraMap
	return null
