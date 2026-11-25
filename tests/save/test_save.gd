extends TTest

const PARTY_ID: StringName = &"pokebw2.party"


class PartySection:
	extends TSaveSection
	var members: Array = []
	var migrated_from: int = 0

	func _init(p_version: int = 1) -> void:
		id = PARTY_ID
		version = p_version

	func reset() -> void:
		members = []

	func write() -> Dictionary:
		if version >= 2:
			return {"party": members.duplicate(true)}
		return {"members": members.duplicate(true)}

	func read(data: Dictionary) -> void:
		var key: String = "party" if version >= 2 else "members"
		var saved: Variant = data.get(key)
		members = (saved as Array).duplicate(true) if saved is Array else []

	func migrate(data: Dictionary, from_version: int) -> Dictionary:
		migrated_from = from_version
		return {"party": data.get("members", [])}

	func summary() -> Dictionary:
		return {"count": members.size()}


func run() -> void:
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/save")
	_clear_slots()
	_test_state_api()
	_test_playtime()
	_test_roundtrip()
	_test_rpg_without_module()
	_test_module_registers_after_load()
	_test_backup_fallback()
	_test_damaged_files()
	_test_objects_refused()
	_test_migration()
	_test_newer_version_refused()
	_test_slots()
	_test_new_game()
	await _test_map_location()
	_clear_slots()


func _clear_slots() -> void:
	ProjectSettings.set_setting(TSave.SLOTS_SETTING, 3)
	for slot: int in 3:
		TSave.delete_slot(slot)
	ProjectSettings.set_setting(TSave.SLOTS_SETTING, null)
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_state_api() -> void:
	var s: TGameState = TSave.state()
	check(TSave.get_section(TGameState.ID) == s, "the game state is always registered")
	s.set_flag(&"met_rival")
	check(s.flag(&"met_rival"), "flag set")
	s.set_flag(&"met_rival", false)
	check(not s.flag(&"met_rival"), "flag cleared")
	s.set_var(&"steps", 12)
	check_eq(s.get_var(&"steps"), 12, "var set")
	check_eq(s.get_var(&"missing", 7), 7, "missing var gives the default")
	s.set_var(&"steps", 0)
	check(not s.var_names().has(&"steps"), "a var set to 0 is not stored")
	s.set_map_flag(&"door_open")
	check(s.map_flag(&"door_open"), "map flag set")
	s.clear_map_flags()
	check(not s.map_flag(&"door_open"), "map flags clear")
	TSave.unregister_section(TGameState.ID)
	check(TSave.get_section(TGameState.ID) == s, "the game state cannot be unregistered")
	check_eq(TSave.register_section(TSaveSection.new()), ERR_INVALID_PARAMETER, "a section needs an id")
	var party: PartySection = PartySection.new()
	check_eq(TSave.register_section(party), OK, "module section registers")
	check_eq(TSave.register_section(party), OK, "registering the same section again is harmless")
	check_eq(TSave.register_section(PartySection.new()), ERR_ALREADY_EXISTS, "a second section with the same id is refused")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_playtime() -> void:
	var s: TGameState = TSave.state()
	s.set_playtime_ms(5000)
	check(s.playtime_ms() >= 5000 and s.playtime_ms() < 6000, "playtime starts from the set value")
	s.set_playtime_ms(TGameState.PLAYTIME_MAX_MS + 10)
	check_eq(s.playtime_ms(), TGameState.PLAYTIME_MAX_MS, "playtime stops at 999:59:59 like BW2")
	s.set_playtime_ms(-5)
	check(s.playtime_ms() >= 0 and s.playtime_ms() < 1000, "negative playtime clamps to 0")
	TSave.new_game()


func _test_roundtrip() -> void:
	var party: PartySection = PartySection.new()
	TSave.register_section(party)
	var s: TGameState = TSave.state()
	s.set_flag(&"badge_1")
	s.set_var(&"money", 3000)
	s.set_playtime_ms(61000)
	s.map_path = "res://maps/town.tscn"
	s.cell = Vector2i(4, -2)
	s.facing = TDir.LEFT
	s.elevation = 4
	party.members = [{"species": "fixture_a", "level": 5}]
	check_eq(TSave.save_slot(), OK, "save slot 0")
	check(TSave.has_save(), "slot 0 has a save")
	TSave.new_game()
	check(not s.flag(&"badge_1") and party.members.is_empty(), "new game clears every section")
	check_eq(TSave.load_slot(), OK, "load slot 0")
	check(s.flag(&"badge_1"), "flag restored")
	check_eq(s.get_var(&"money"), 3000, "var restored")
	check(s.playtime_ms() >= 61000 and s.playtime_ms() < 62000, "playtime restored")
	check_eq(s.map_path, "res://maps/town.tscn", "map restored")
	check_eq(s.cell, Vector2i(4, -2), "cell restored")
	check_eq(s.facing, TDir.LEFT, "facing restored")
	check_eq(s.elevation, 4, "elevation restored")
	check_eq(party.members, [{"species": "fixture_a", "level": 5}], "module section restored")
	var info: Dictionary = TSave.slot_info()
	check(info.get(TSave.KEY_SAVED_AT, 0) > 0, "slot info has the save time")
	var summaries: Dictionary = info.get(TSave.KEY_SECTIONS, {})
	check_eq(summaries.get(PARTY_ID, {}).get("count"), 1, "slot info has module summaries")
	check_eq(summaries.get(TGameState.ID, {}).get("map"), "res://maps/town.tscn", "slot info has the map")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_rpg_without_module() -> void:
	var party: PartySection = PartySection.new()
	TSave.register_section(party)
	party.members = [{"species": "fixture_b"}]
	TSave.state().set_flag(&"with_module")
	TSave.save_slot()
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()
	check_eq(TSave.load_slot(), OK, "a save with module data loads in a build without the module")
	check(TSave.state().flag(&"with_module"), "rpg progress loads without the module")
	check(TSave.kept_section_ids().has(PARTY_ID), "module data is kept while the module is missing")
	TSave.state().set_flag(&"without_module")
	check_eq(TSave.save_slot(), OK, "saving without the module succeeds")
	var fresh: PartySection = PartySection.new()
	TSave.register_section(fresh)
	TSave.new_game()
	check_eq(TSave.load_slot(), OK, "load again with the module back")
	check_eq(fresh.members, [{"species": "fixture_b"}], "module data survived a save made without the module")
	check(TSave.state().flag(&"without_module"), "progress made without the module is kept")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_module_registers_after_load() -> void:
	var party: PartySection = PartySection.new()
	TSave.register_section(party)
	party.members = [{"species": "fixture_c"}]
	TSave.save_slot()
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()
	TSave.load_slot()
	var late: PartySection = PartySection.new()
	check_eq(TSave.register_section(late), OK, "a module may register after the save loaded")
	check_eq(late.members, [{"species": "fixture_c"}], "a late section receives its saved data")
	check(not TSave.kept_section_ids().has(PARTY_ID), "the data is no longer kept apart")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()
	var empty: PartySection = PartySection.new()
	empty.members = [1]
	TSave.register_section(empty)
	check(empty.members.is_empty(), "a section with no saved data starts reset")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_backup_fallback() -> void:
	var s: TGameState = TSave.state()
	s.set_var(&"version", 1)
	TSave.save_slot()
	s.set_var(&"version", 2)
	TSave.save_slot()
	var path: String = TSave.slot_path(0)
	check(FileAccess.file_exists(path + TSaveFile.BACKUP_SUFFIX), "the previous save is kept as a backup")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	bytes[bytes.size() - 1] = bytes[bytes.size() - 1] ^ 0xFF
	_write_bytes(path, bytes)
	TSave.new_game()
	check_eq(TSave.load_slot(), OK, "a damaged save falls back to the backup")
	check_eq(s.get_var(&"version"), 1, "the backup holds the previous save")
	_write_bytes(path, bytes.slice(0, 20))
	TSave.new_game()
	check_eq(TSave.load_slot(), OK, "a truncated save falls back to the backup")
	s.set_var(&"version", 3)
	check_eq(TSave.save_slot(), OK, "saving over a damaged file works")
	TSave.new_game()
	TSave.load_slot()
	check_eq(s.get_var(&"version"), 3, "the new save loads")
	TSave.new_game()
	TSave.load_slot()
	DirAccess.remove_absolute(path)
	TSave.new_game()
	TSave.load_slot()
	check_eq(s.get_var(&"version"), 1, "the backup was not replaced by the damaged file")
	TSave.delete_slot()
	TSave.new_game()


func _test_damaged_files() -> void:
	var s: TGameState = TSave.state()
	s.set_flag(&"keep_me")
	var path: String = TSave.slot_path(0)
	_write_bytes(path, "not a save".to_utf8_buffer())
	check_eq(TSave.load_slot(), ERR_FILE_CORRUPT, "garbage is reported as corrupt")
	check(s.flag(&"keep_me"), "a failed load changes nothing")
	_write_bytes(path, PackedByteArray())
	check_eq(TSave.load_slot(), ERR_FILE_CORRUPT, "an empty file is reported as corrupt")
	check(TSave.slot_info().is_empty(), "slot info of a damaged slot is empty")
	TSave.delete_slot()
	check_eq(TSave.load_slot(), ERR_FILE_NOT_FOUND, "missing slot is reported")
	check(not TSave.has_save(), "deleted slot has no save")
	check(TSaveFile.decode(TSaveFile.encode({"a": 1})) == {"a": 1}, "encode and decode roundtrip")
	TSave.new_game()


func _test_objects_refused() -> void:
	var body: PackedByteArray = var_to_bytes_with_objects({"sections": {"x": RefCounted.new()}})
	var bytes: PackedByteArray = "TSAV".to_ascii_buffer()
	bytes.resize(12)
	bytes.encode_u32(4, TSaveFile.FORMAT)
	bytes.encode_u32(8, body.size())
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	bytes.append_array(ctx.finish())
	bytes.append_array(body)
	var doc: Dictionary = TSaveFile.decode(bytes)
	var sections: Variant = doc.get("sections", {})
	var stored: Variant = sections.get("x") if sections is Dictionary else null
	check(not (stored is Object) or stored == null, "a save never decodes objects")


func _test_migration() -> void:
	var old: PartySection = PartySection.new(1)
	TSave.register_section(old)
	old.members = [{"species": "fixture_d"}]
	TSave.save_slot()
	TSave.unregister_section(PARTY_ID)
	var current: PartySection = PartySection.new(2)
	TSave.register_section(current)
	check_eq(TSave.load_slot(), OK, "an older section version loads")
	check_eq(current.migrated_from, 1, "migrate receives the saved version")
	check_eq(current.members, [{"species": "fixture_d"}], "migrated data is read")
	TSave.save_slot()
	TSave.new_game()
	current.migrated_from = 0
	TSave.load_slot()
	check_eq(current.migrated_from, 0, "a save in the current version is not migrated again")
	check_eq(current.members, [{"species": "fixture_d"}], "migrated data was saved in the new shape")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()


func _test_newer_version_refused() -> void:
	var future: PartySection = PartySection.new(3)
	TSave.register_section(future)
	future.members = [9]
	TSave.save_slot()
	TSave.unregister_section(PARTY_ID)
	var current: PartySection = PartySection.new(2)
	TSave.register_section(current)
	TSave.state().set_flag(&"untouched")
	current.members = [1]
	check_eq(TSave.load_slot(), ERR_FILE_UNRECOGNIZED, "a save from a newer section version is refused")
	check(TSave.state().flag(&"untouched") and current.members == [1], "a refused load changes nothing")
	TSave.unregister_section(PARTY_ID)
	TSave.new_game()
	TSave.load_slot()
	check_eq(TSave.register_section(current), ERR_FILE_UNRECOGNIZED, "a late section refuses newer data")
	TSave.delete_slot()
	TSave.new_game()


func _test_slots() -> void:
	check_eq(TSave.slot_count(), 1, "one slot by default, like BW2")
	check_eq(TSave.save_slot(1), ERR_PARAMETER_RANGE_ERROR, "slot outside the count is refused")
	check(not TSave.has_save(1), "slot outside the count has no save")
	ProjectSettings.set_setting(TSave.SLOTS_SETTING, 3)
	TSave.state().set_var(&"slot", 2)
	check_eq(TSave.save_slot(2), OK, "the setting adds slots")
	TSave.state().set_var(&"slot", 0)
	TSave.save_slot(0)
	TSave.load_slot(2)
	check_eq(TSave.state().get_var(&"slot"), 2, "slots are independent")
	check(TSave.slot_path(0) != TSave.slot_path(2), "each slot has its own file")
	TSave.delete_slot(2)
	TSave.delete_slot(0)
	check(not TSave.has_save(2) and not TSave.has_save(0), "slots delete")
	ProjectSettings.set_setting(TSave.SLOTS_SETTING, null)
	TSave.new_game()


func _test_new_game() -> void:
	var party: PartySection = PartySection.new()
	TSave.register_section(party)
	party.members = [1]
	TSave.save_slot()
	TSave.unregister_section(PARTY_ID)
	TSave.load_slot()
	TSave.state().set_flag(&"x")
	TSave.new_game()
	check(not TSave.state().flag(&"x"), "new game resets the state")
	check(TSave.kept_section_ids().is_empty(), "new game drops data kept for missing modules")
	TSave.delete_slot()


func _test_map_location() -> void:
	var packed: PackedScene = _make_scene()
	var map: TesseraMap = packed.instantiate() as TesseraMap
	map.scene_file_path = "res://fixture_map.tscn"
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	check_eq(player.actor.cell, Vector2i(2, 3), "player starts at its scene position")
	map.world.place_actor(player.actor, Vector2i(5, 2), TDir.UP)
	TSave.state().set_map_flag(&"temp")
	check_eq(TSave.save_game(map), OK, "save from a map")
	check_eq(TSave.state().map_path, "res://fixture_map.tscn", "the map scene is recorded")
	check_eq(TSave.state().cell, Vector2i(5, 2), "the player cell is recorded")
	map.queue_free()
	await process_frame
	TSave.new_game()
	check_eq(TSave.load_slot(), OK, "load before the map starts")
	var again: TesseraMap = packed.instantiate() as TesseraMap
	again.scene_file_path = "res://fixture_map.tscn"
	root.add_child(again)
	await process_frame
	var moved: TesseraPlayer = again.get_players()[0]
	check_eq(moved.actor.cell, Vector2i(5, 2), "the loaded map puts the player on the saved cell")
	check_eq(moved.actor.facing, TDir.UP, "the player faces the saved way")
	check(again.world.actor_at(Vector2i(5, 2)) == moved.actor, "the world knows the new cell")
	check(again.world.actor_at(Vector2i(2, 3)) == null, "the scene cell is free")
	check(not TSave.state().map_flag(&"temp"), "map flags reset when a map starts")
	again.queue_free()
	await process_frame
	var other: TesseraMap = packed.instantiate() as TesseraMap
	other.scene_file_path = "res://fixture_map.tscn"
	root.add_child(other)
	await process_frame
	check_eq(other.get_players()[0].actor.cell, Vector2i(2, 3), "the saved cell applies only once")
	other.queue_free()
	await process_frame
	TSave.state().cell = Vector2i(0, 0)
	TSave.save_slot()
	TSave.load_slot()
	var walled: TesseraMap = packed.instantiate() as TesseraMap
	walled.scene_file_path = "res://fixture_map.tscn"
	root.add_child(walled)
	await process_frame
	check_eq(walled.get_players()[0].actor.cell, Vector2i(2, 3), "a saved cell that is now a wall is ignored")
	walled.queue_free()
	await process_frame
	TSave.delete_slot()
	TSave.new_game()


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _make_scene() -> PackedScene:
	var map: TesseraMap = TesseraMap.new()
	map.name = "Map"
	map.auto_tick = false
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var img: Image = Image.create(32, 16, false, Image.FORMAT_RGBA8)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.get_tile_data(Vector2i(0, 0), 0).set_custom_data("blocked", false)
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 6:
		for x: int in 8:
			var wall: bool = x == 0 or y == 0 or x == 7 or y == 5
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0) if wall else Vector2i(0, 0))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = "Player"
	player.camera_follow = false
	player.position = Vector2(2 * 16 + 8, 3 * 16 + 16)
	map.add_child(player)
	ground.owner = map
	player.owner = map
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(map)
	map.free()
	return packed if err == OK else null
