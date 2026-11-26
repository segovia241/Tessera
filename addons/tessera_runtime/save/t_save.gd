class_name TSave
extends RefCounted
## Save slots of the game. Every system that keeps progress registers a [TSaveSection]; the
## [TGameState] section is always registered. A save keeps the sections no registered system knows,
## such as those of a module this build leaves out, and writes them back untouched, so one save works in
## builds with and without the module. The number of slots comes from the project setting
## `tessera/save/slots` (one by default, like BW2). Files live in [member directory].

const SLOTS_SETTING: String = "tessera/save/slots"
const DEFAULT_DIRECTORY: String = "user://saves"
const FILE_PATTERN: String = "slot_%d.tsav"
const KEY_SAVED_AT: String = "saved_at"
const KEY_SECTIONS: String = "sections"
const KEY_VERSION: String = "v"
const KEY_DATA: String = "d"
const KEY_SUMMARY: String = "s"

static var directory: String = DEFAULT_DIRECTORY
static var _state: TGameState
static var _sections: Dictionary[StringName, TSaveSection] = {}
static var _unknown: Dictionary[StringName, Dictionary] = {}
static var _pending_location: bool = false


static func state() -> TGameState:
	_ensure_state()
	return _state


static func register_section(section: TSaveSection) -> Error:
	_ensure_state()
	if section == null or section.id == &"" or section.version < 1:
		return ERR_INVALID_PARAMETER
	if _sections.has(section.id):
		return OK if _sections[section.id] == section else ERR_ALREADY_EXISTS
	if _unknown.has(section.id):
		var entry: Dictionary = _unknown[section.id]
		var data: Variant = _entry_data(entry, section)
		if data == null:
			return ERR_FILE_UNRECOGNIZED
		_unknown.erase(section.id)
		section.read(data)
	else:
		section.reset()
	_sections[section.id] = section
	return OK


static func unregister_section(section_id: StringName) -> void:
	if section_id != TGameState.ID:
		_sections.erase(section_id)


static func get_section(section_id: StringName) -> TSaveSection:
	_ensure_state()
	return _sections.get(section_id)


static func section_ids() -> Array[StringName]:
	_ensure_state()
	var out: Array[StringName] = []
	out.assign(_sections.keys())
	return out


static func kept_section_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_unknown.keys())
	return out


static func slot_count() -> int:
	return maxi(1, int(ProjectSettings.get_setting(SLOTS_SETTING, 1)))


static func slot_path(slot: int) -> String:
	return directory.path_join(FILE_PATTERN % slot)


static func has_save(slot: int = 0) -> bool:
	return _valid_slot(slot) and TSaveFile.exists(slot_path(slot))


static func new_game() -> void:
	_ensure_state()
	_unknown.clear()
	_pending_location = false
	for section: TSaveSection in _sections.values():
		section.reset()


static func save_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot):
		return ERR_PARAMETER_RANGE_ERROR
	_ensure_state()
	var sections: Dictionary = {}
	for section_id: StringName in _unknown:
		sections[String(section_id)] = _unknown[section_id]
	for section: TSaveSection in _sections.values():
		sections[String(section.id)] = {
			KEY_VERSION: section.version,
			KEY_DATA: section.write(),
			KEY_SUMMARY: section.summary(),
		}
	var doc: Dictionary = {KEY_SAVED_AT: int(Time.get_unix_time_from_system()), KEY_SECTIONS: sections}
	return TSaveFile.write(slot_path(slot), doc)


static func load_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot):
		return ERR_PARAMETER_RANGE_ERROR
	_ensure_state()
	var path: String = slot_path(slot)
	if not TSaveFile.exists(path):
		return ERR_FILE_NOT_FOUND
	var sections: Dictionary = _sections_of(TSaveFile.read(path))
	if sections.is_empty():
		return ERR_FILE_CORRUPT
	var loaded: Dictionary[StringName, Dictionary] = {}
	var unknown: Dictionary[StringName, Dictionary] = {}
	for key: Variant in sections:
		var entry: Variant = sections[key]
		if not (key is String) or not (entry is Dictionary):
			continue
		var section_id: StringName = StringName(key)
		var section: TSaveSection = _sections.get(section_id)
		if section == null:
			unknown[section_id] = entry
			continue
		var data: Variant = _entry_data(entry, section)
		if data == null:
			return ERR_FILE_UNRECOGNIZED
		loaded[section_id] = data
	for section: TSaveSection in _sections.values():
		if loaded.has(section.id):
			section.read(loaded[section.id])
		else:
			section.reset()
	_unknown = unknown
	_pending_location = _state.map_path != ""
	return OK


static func slot_info(slot: int = 0) -> Dictionary:
	if not _valid_slot(slot):
		return {}
	var doc: Dictionary = TSaveFile.read(slot_path(slot))
	var sections: Dictionary = _sections_of(doc)
	if sections.is_empty():
		return {}
	var summaries: Dictionary = {}
	for key: Variant in sections:
		var entry: Variant = sections[key]
		if key is String and entry is Dictionary and entry.get(KEY_SUMMARY) is Dictionary:
			summaries[StringName(key)] = entry[KEY_SUMMARY]
	var saved_at: Variant = doc.get(KEY_SAVED_AT)
	return {KEY_SAVED_AT: saved_at if saved_at is int else 0, KEY_SECTIONS: summaries}


static func delete_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot):
		return ERR_PARAMETER_RANGE_ERROR
	return TSaveFile.remove(slot_path(slot))


static func capture_location(map: TesseraMap, player: TesseraPlayer = null) -> bool:
	_ensure_state()
	if map == null:
		return false
	if player == null:
		var players: Array[TesseraPlayer] = map.get_players()
		player = players[0] if not players.is_empty() else null
	if player == null or player.actor == null:
		return false
	_state.map_path = map.scene_path()
	_state.cell = player.actor.cell
	_state.facing = player.actor.facing
	_state.elevation = player.actor.elevation
	_state.swimming = player.actor.swimming
	return true


static func save_game(map: TesseraMap, slot: int = 0) -> Error:
	capture_location(map)
	return save_slot(slot)


static func continue_game(tree: SceneTree, slot: int = 0) -> Error:
	var err: Error = load_slot(slot)
	if err != OK:
		return err
	if _state.map_path == "" or not ResourceLoader.exists(_state.map_path):
		_pending_location = false
		return ERR_FILE_NOT_FOUND
	return tree.change_scene_to_file(_state.map_path)


## Whether `map` is where a game being continued puts the player (before `map_started` applies it).
static func is_continuing(map: TesseraMap) -> bool:
	return _pending_location and _state != null and map.scene_path() == _state.map_path


static func map_started(map: TesseraMap) -> void:
	_ensure_state()
	_state.clear_map_flags()
	if not _pending_location or map.scene_path() != _state.map_path:
		return
	_pending_location = false
	var players: Array[TesseraPlayer] = map.get_players()
	if players.is_empty() or players[0].actor == null or map.world == null:
		return
	var cell: Vector2i = _state.cell
	if not map.grid.rect.has_point(cell) or map.grid.is_blocked(cell):
		return
	var player: TesseraPlayer = players[0]
	map.world.place_actor(player.actor, cell, _state.facing)
	if _state.elevation >= 0 and map.grid.elevation_at(cell) == TMapGrid.ELEVATION_MULTI_LEVEL:
		player.actor.elevation = _state.elevation
		player.actor.draw_elevation = _state.elevation
	player.actor.swimming = _state.swimming and map.grid.is_water(cell)
	player.sync_view()


static func _ensure_state() -> void:
	if _state == null:
		_state = TGameState.new()
		_sections[_state.id] = _state


static func _valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < slot_count()


static func _sections_of(doc: Dictionary) -> Dictionary:
	var sections: Variant = doc.get(KEY_SECTIONS)
	return sections if sections is Dictionary else {}


static func _entry_data(entry: Dictionary, section: TSaveSection) -> Variant:
	var version: Variant = entry.get(KEY_VERSION, 1)
	var data: Variant = entry.get(KEY_DATA, {})
	if not (version is int) or version > section.version or not (data is Dictionary):
		return null
	if version < section.version:
		return section.migrate((data as Dictionary).duplicate(true), version)
	return data
