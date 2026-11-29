extends TTest

const PLAIN: String = "res://addons/tessera_runtime/screens/place_name/place_name_popup.tscn"

var entries: Array[int] = []


func run() -> void:
	TGameBoot.ensure()
	TPlaceName.reset()
	TMapTravel.events().map_entered.connect(_on_entered)
	await _test_entries()
	await _test_name_changes()
	await _test_hold_and_travel()
	_test_plain_timing()
	await _test_real_time()
	_test_overlay()
	TPlaceName.reset()
	TMapOverlay.clear(self)
	await process_frame


func _on_entered(_map: TesseraMap, entry: int) -> void:
	entries.append(entry)


func _make_map(key: StringName, show: bool = true, display: TMapProperties.PlaceDisplay = TMapProperties.PlaceDisplay.ALWAYS) -> TesseraMap:
	var map: TesseraMap = TesseraMap.new()
	map.auto_tick = false
	var props: TMapProperties = TMapProperties.new()
	props.place_name_key = key
	props.show_place_name = show
	props.place_display = display
	props.place_name_scene = load(PLAIN) as PackedScene
	map.properties = props
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)
	source.create_tile(Vector2i.ZERO)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.tile_set = ts
	for y: int in 4:
		for x: int in 4:
			ground.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	map.add_child(ground)
	var player: TesseraPlayer = TesseraPlayer.new()
	player.position = Vector2(24, 32)
	player.camera_follow = false
	map.add_child(player)
	return map


## Adds the map as the current scene, as a scene change does, and lets the banner request through.
func _enter(map: TesseraMap) -> void:
	var old: Node = current_scene
	if old != null:
		root.remove_child(old)
		old.queue_free()
	root.add_child(map)
	current_scene = map
	await process_frame
	await process_frame


func _shown_text() -> String:
	var p: TPlaceNamePopup = TPlaceName.popup()
	return p.last_text if p != null and p.is_showing() else ""


func _test_entries() -> void:
	entries.clear()
	await _enter(_make_map(&"PLACE_A"))
	check_eq(entries, [TMapTravel.Entry.START] as Array[int], "a map that starts reports how the player came in: start")
	TMapTravel.connection = {"map": "", "cell": Vector2i(1, 1), "facing": TDir.UP}
	await _enter(_make_map(&"PLACE_A"))
	check_eq(entries[-1], TMapTravel.Entry.CONNECTION, "walking in from a connected map")
	check_eq(TMapTravel.last_entry, TMapTravel.Entry.CONNECTION, "and remembers it")
	var off: TesseraMap = _make_map(&"PLACE_B")
	off.build()
	check_eq(entries.size(), 2, "a map built off the tree (a network preview) reports nothing")
	off.free()


func _test_name_changes() -> void:
	TPlaceName.reset()
	await _enter(_make_map(&"PLACE_A"))
	var p: TPlaceNamePopup = TPlaceName.popup()
	check(p != null and p.scene_file_path == PLAIN, "the map's own banner scene shows")
	check_eq(_shown_text(), "PLACE_A", "arriving at a named place shows its name")
	check(p.get_parent() == TMapOverlay.viewport(self, TMapOverlay.PLACE_NAME_LAYER), "drawn on the place name overlay")
	p.hide_now()
	await _enter(_make_map(&"PLACE_A"))
	check_eq(_shown_text(), "", "the next map with the same name shows nothing")
	await _enter(_make_map(&"PLACE_B", false))
	check_eq(_shown_text(), "", "a map that hides its name shows nothing")
	check_eq(TPlaceName.last_key, &"PLACE_B", "but it is still the previous place")
	await _enter(_make_map(&"PLACE_A"))
	check_eq(_shown_text(), "PLACE_A", "so coming back to A shows A again")
	p = TPlaceName.popup()
	p.hide_now()
	await _enter(_make_map(&""))
	check_eq(_shown_text(), "", "a map without a name shows nothing")
	await _enter(_make_map(&"PLACE_C", true, TMapProperties.PlaceDisplay.ONLY_ON_CONTINUE))
	check_eq(_shown_text(), "", "only-on-continue does not show on a normal arrival")
	TPlaceName.on_map_entered(current_scene as TesseraMap, TMapTravel.Entry.CONTINUE)
	await process_frame
	check_eq(_shown_text(), "PLACE_C", "and shows when a saved game continues there, even with the same name")
	TPlaceName.popup().hide_now()
	await _enter(_make_map(&"PLACE_D", true, TMapProperties.PlaceDisplay.NOT_ON_CONTINUE))
	check_eq(_shown_text(), "PLACE_D", "not-on-continue shows on a normal arrival")
	TPlaceName.popup().hide_now()
	TPlaceName.on_map_entered(current_scene as TesseraMap, TMapTravel.Entry.CONTINUE)
	await process_frame
	check_eq(_shown_text(), "", "but not when continuing")
	TPlaceName.reset()
	await _enter(_make_map(&"PLACE_TOWN"))
	check(TPlaceName.popup() != null and TPlaceName.popup().is_showing(), "arriving at a town shows its banner")
	await _enter(_make_map(&"PLACE_TOWN", false))
	TPlaceName.on_map_entered(current_scene as TesseraMap, TMapTravel.Entry.WARP)
	await process_frame
	check(not TPlaceName.popup().is_showing(), "warping into its Pokémon Center (name hidden) takes the town's banner away")
	var registered: String = TGameScreens.scene_path(TPlaceName.SCREEN_ID)
	check(registered != "" and ResourceLoader.exists(registered), "the screen id place_name names the game's banner (%s)" % registered)


func _test_hold_and_travel() -> void:
	TPlaceName.reset()
	var owner: RefCounted = RefCounted.new()
	TPlaceName.hold(owner)
	await _enter(_make_map(&"PLACE_E"))
	check(TPlaceName.has_pending() and _shown_text() == "", "while something holds the banner the name waits")
	TPlaceName.release(owner)
	await process_frame
	check_eq(_shown_text(), "PLACE_E", "and shows when it is released")
	TPlaceName.popup().hide_now()
	TMapTravel.change_scenes = false
	var travel: TMapTravel = TMapTravel.travel(current_scene, "res://nowhere.tscn", &"")
	check(travel != null, "a warp travel fades")
	await _enter(_make_map(&"PLACE_F"))
	check(TPlaceName.is_held_by(travel) and _shown_text() == "", "arriving through a warp waits for the fade to end")
	while TMapTravel.is_traveling():
		await process_frame
	await process_frame
	check_eq(_shown_text(), "PLACE_F", "then the name shows")
	check(TPlaceName.popup() != null and TPlaceName.popup().is_inside_tree(), "the banner made as the fade ends is on screen (in the tree)")
	TMapTravel.change_scenes = true
	TPlaceName.popup().hide_now()


func _test_plain_timing() -> void:
	var p: TPlaceNamePopup = (load(PLAIN) as PackedScene).instantiate() as TPlaceNamePopup
	root.add_child(p)
	p.auto_advance = false
	var finished: Array[bool] = [false]
	p.finished.connect(func() -> void: finished[0] = true)
	p.show_place("Town")
	var steps: int = 0
	var first_visible: int = -1
	while not finished[0] and steps < 200:
		p.step()
		steps += 1
		if first_visible < 0 and p.band.visible:
			first_visible = steps
	check_eq(first_visible, 16, "the plain banner comes in on frame 16, as B2W2 (1 + 14 preparing + 1)")
	check_eq(steps, 85, "and rests again 85 frames after the request (2.8 s at 30 fps)")
	check(not p.band.visible and not p.is_showing(), "hidden at the end")
	p.free()


func _test_real_time() -> void:
	TPlaceName.reset()
	var p: TPlaceNamePopup = (load(PLAIN) as PackedScene).instantiate() as TPlaceNamePopup
	TMapOverlay.viewport(self, TMapOverlay.PLACE_NAME_LAYER).add_child(p)
	var done: Array[bool] = [false]
	p.finished.connect(func() -> void: done[0] = true)
	var start: int = Time.get_ticks_msec()
	p.show_place("Town")
	while not done[0] and Time.get_ticks_msec() - start < 6000:
		await process_frame
	var seconds: float = float(Time.get_ticks_msec() - start) / 1000.0
	check(done[0] and seconds > 2.6 and seconds < 3.3, "in real time it lasts what B2W2's does (%.2f s)" % seconds)
	p.queue_free()


func _test_overlay() -> void:
	var host: TesseraScreenHost = TMapOverlay.host(self, TMapOverlay.PLACE_NAME_LAYER)
	check(host.see_through, "the overlay lets the map show through")
	check(host.mouse_filter == Control.MOUSE_FILTER_IGNORE and host.container.mouse_filter == Control.MOUSE_FILTER_IGNORE, "and takes no clicks or taps")
	check(host.viewport.gui_disable_input, "nor any input inside")
	check_eq(host.base_size, Vector2i(640, 360), "it is laid out at 640x360 like the screens")
	check((host.get_parent() as CanvasLayer).layer < TGameScreens.LAYER, "drawn under the game screens")
	var popup: TPlaceNamePopup = (load(PLAIN) as PackedScene).instantiate() as TPlaceNamePopup
	check(popup.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the banner itself ignores the pointer")
	popup.free()
