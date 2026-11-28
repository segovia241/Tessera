extends TTest


class SeasonalProperties:
	extends TMapProperties
	var override: AudioStream

	func resolve_music() -> AudioStream:
		return override if override != null else music


func run() -> void:
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_properties")
	_test_defaults()
	_test_connections()
	_test_tres_roundtrip()
	_test_template_resource()
	await _test_running_rule()
	await _test_subclass_music()
	await _test_music()
	await _test_off_tree_build_keeps_pending_location()
	TMapMusic.stop()
	TSave.delete_slot()
	TSave.new_game()
	await process_frame


func _test_defaults() -> void:
	var p: TMapProperties = TMapProperties.new()
	check_eq(p.place_name_key, &"", "no place name by default")
	check(p.show_place_name, "place name shown by default")
	check(p.allow_running, "running allowed by default")
	check(p.music == null, "no music by default")
	check_eq(p.weather, TMapProperties.Weather.NONE, "no weather by default")
	var map: TesseraMap = TesseraMap.new()
	check(map.get_properties() != null, "a map without properties gets defaults")
	var other: TesseraMap = TesseraMap.new()
	check(map.get_properties() == other.get_properties(), "the defaults are shared, not allocated per map")
	map.free()
	other.free()


func _test_connections() -> void:
	var p: TMapProperties = TMapProperties.new()
	var north: TMapConnection = TMapConnection.new()
	north.side = TDir.UP
	north.offset = -3
	north.map = "res://maps/route.tscn"
	p.connections = [null, north]
	check(p.connection_on(TDir.UP) == north, "connection found by side")
	check(p.connection_on(TDir.LEFT) == null, "no connection on a free side")


func _test_tres_roundtrip() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_properties")
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join("town.tres")
	var p: TMapProperties = TMapProperties.new()
	p.place_name_key = &"GAME_PLACE_TOWN"
	p.kind = TMapProperties.Kind.TOWN
	p.floor_number = -1
	p.music_volume_db = -6.0
	p.weather = TMapProperties.Weather.RAIN
	p.dark = true
	p.allow_running = false
	p.custom = {"festival": true}
	var c: TMapConnection = TMapConnection.new()
	c.side = TDir.RIGHT
	c.offset = 2
	c.map = "res://maps/route.tscn"
	p.connections = [c]
	check_eq(ResourceSaver.save(p, path), OK, "properties save as .tres")
	var back: TMapProperties = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TMapProperties
	check(back != null, "properties load from .tres")
	if back == null:
		return
	check_eq(back.place_name_key, &"GAME_PLACE_TOWN", "place name key kept")
	check_eq(back.kind, TMapProperties.Kind.TOWN, "kind kept")
	check_eq(back.floor_number, -1, "floor kept")
	check_eq(back.music_volume_db, -6.0, "volume kept")
	check_eq(back.weather, TMapProperties.Weather.RAIN, "weather kept")
	check(back.dark and not back.allow_running, "flags kept")
	check_eq(back.custom, {"festival": true}, "custom values kept")
	check(back.connections.size() == 1 and back.connections[0].side == TDir.RIGHT
		and back.connections[0].offset == 2 and back.connections[0].map == "res://maps/route.tscn",
		"connections kept")
	DirAccess.remove_absolute(path)


func _test_template_resource() -> void:
	var p: TMapProperties = load("res://templates/game_base/maps/start_map.tres") as TMapProperties
	check(p != null, "the template's map properties load")
	if p != null:
		check_eq(p.place_name_key, &"GAME_PLACE_DEMO_MEADOW", "the template map has a place name key")
	var csv: String = FileAccess.get_file_as_string("res://templates/game_base/i18n/game.csv")
	check(csv.contains("GAME_PLACE_DEMO_MEADOW,"), "the place name is translated in game.csv")
	var scene: String = FileAccess.get_file_as_string("res://templates/game_base/maps/start_map.tscn")
	check(scene.contains("res://maps/start_map.tres"), "the demo map uses its properties file")


func _test_running_rule() -> void:
	var props: TMapProperties = TMapProperties.new()
	props.allow_running = false
	var map: TesseraMap = _make_map(props)
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	check(not player.player_controller.can_run, "a map that forbids running stops the player running")
	player.can_run = true
	check(not player.player_controller.can_run, "the player's own setting cannot override the map")
	player.map_allows_running = true
	check(player.player_controller.can_run, "running comes back when the map allows it")
	player.can_run = false
	check(not player.player_controller.can_run, "the player's own setting still applies")
	map.queue_free()
	await process_frame


func _test_subclass_music() -> void:
	var song_a: AudioStreamWAV = AudioStreamWAV.new()
	var song_b: AudioStreamWAV = AudioStreamWAV.new()
	var props: SeasonalProperties = SeasonalProperties.new()
	props.music = song_a
	props.override = song_b
	var map: TesseraMap = _make_map(props)
	root.add_child(map)
	await process_frame
	await process_frame
	check(TMapMusic.current() == song_b, "a subclass of TMapProperties chooses the music")
	map.queue_free()
	await process_frame
	props.override = null
	var again: TesseraMap = _make_map(props)
	root.add_child(again)
	await process_frame
	check(TMapMusic.current() == song_a, "the subclass falls back to the map's music")
	again.queue_free()
	await process_frame
	TMapMusic.stop()
	await process_frame


func _test_music() -> void:
	var song_a: AudioStreamWAV = AudioStreamWAV.new()
	var song_b: AudioStreamWAV = AudioStreamWAV.new()
	var props_a: TMapProperties = TMapProperties.new()
	props_a.music = song_a
	props_a.music_volume_db = -3.0
	var map_a: TesseraMap = _make_map(props_a)
	root.add_child(map_a)
	await process_frame
	await process_frame
	check(TMapMusic.current() == song_a, "a map plays its music")
	var player: AudioStreamPlayer = root.get_node_or_null("TesseraMapMusic")
	check(player != null, "the music player lives above the maps, so it survives map changes")
	if player != null:
		check_eq(player.volume_db, -3.0, "the map's volume applies")
	map_a.queue_free()
	await process_frame
	var silent: TesseraMap = _make_map(TMapProperties.new())
	root.add_child(silent)
	await process_frame
	check(TMapMusic.current() == song_a, "a map without music keeps the current track")
	silent.queue_free()
	await process_frame
	TMapMusic.stop()
	check(TMapMusic.current() == null, "music stops")


func _test_off_tree_build_keeps_pending_location() -> void:
	var map: TesseraMap = _make_map(null)
	map.scene_file_path = "res://pending_map.tscn"
	root.add_child(map)
	await process_frame
	var p: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(p.actor, Vector2i(4, 2), TDir.UP)
	TSave.save_game(map)
	map.queue_free()
	await process_frame
	TSave.new_game()
	TSave.load_slot()
	TSave.state().set_map_flag(&"kept")
	var preview: TesseraMap = _make_map(null)
	preview.scene_file_path = "res://pending_map.tscn"
	preview.build()
	check(TSave.state().map_flag(&"kept"), "a map built off the tree (network preview) leaves map flags alone")
	preview.free()
	var shown: TesseraMap = _make_map(null)
	shown.scene_file_path = "res://pending_map.tscn"
	root.add_child(shown)
	await process_frame
	check_eq(shown.get_players()[0].actor.cell, Vector2i(4, 2), "the pending location waits for the map on screen")
	shown.queue_free()
	await process_frame


func _make_map(props: TMapProperties) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.auto_tick = false
	map.properties = props
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "blocked")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	source.get_tile_data(Vector2i(1, 0), 0).set_custom_data("blocked", true)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = ts
	map.add_child(ground)
	for y: int in 6:
		for x: int in 8:
			var wall: bool = x == 0 or y == 0 or x == 7 or y == 5
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0) if wall else Vector2i(0, 0))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.camera_follow = false
	player.position = Vector2(2 * 16 + 8, 3 * 16 + 16)
	map.add_child(player)
	return map
