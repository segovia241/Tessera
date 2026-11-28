extends SceneTree
## The Pokémon test map, station by station (needs a display):
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_test_map.gd -- <output folder>
## `overview.png` (the whole map), `overview_data.png` (with its Collision and Behavior layers shown),
## then one picture per station in action, numbered in the order they are visited: signs, the nurse
## and the followers, Surf refused and offered (the question, the cut-in, surfing), the companion,
## item balls and gifts, every screen opened by its person, messages, names, the banners, the ledge,
## the door to Petalburg and back (season and place name banners) and the debug menu.
## Options and saves go to a scratch folder.

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const PETALBURG: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const SCREENS: Dictionary[String, StringName] = {"ScreenParty": &"party", "ScreenSummary": &"summary", "ScreenBag": &"bag",
	"ScreenOptions": &"options", "ScreenSave": &"save", "ScreenGender": &"gender_select", "ScreenTitleMenu": &"title_menu"}

var out: String = ""
var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null
var shots: int = 0
var _held_frames: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/test_map_capture")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("locale.cfg")
	TSettings.user_path = scratch.path_join("settings.cfg")
	TSave.directory = scratch.path_join("saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	TSave.new_game()
	TParty.current().clear()
	TBw2Season.reset()
	change_scene_to_file(TEST_MAP)
	await _until(func() -> bool: return current_scene is TesseraMap and (current_scene as TesseraMap).world != null, 120)
	await _physics(10)
	_take_map()
	await _overview()
	await _until(func() -> bool: return TPlaceName.popup() == null or not TPlaceName.popup().is_showing(), 600)
	await _talk("SignWelcome", "sign_welcome", _printed)
	await _talk("SignDebug", "sign_debug", _printed)
	await _talk("Breeder", "nurse_gives_pokemon", _printed)
	TBw2Followers.set_count(3)
	await _physics(10)
	await _walk_show(TDir.RIGHT, 3, "followers_walking")
	var shore: Vector2i = _shore()
	map.world.place_actor(player.actor, shore, TDir.UP)
	TFollowers.of(map).place_all()
	await _physics(6)
	TSurf.on_interact(player)
	await _physics(30)
	await _shot("surf_refused_before_badge")
	await _talk("Leader", "leader_gives_badge", _printed)
	await _surf(shore)
	await _talk("Companion", "companion_asks", _choosing)
	await _walk_show(TDir.LEFT, 3, "companion_and_followers")
	await _talk("BallPotion", "item_ball_found", func() -> bool: return TMessage.is_open() and TFieldPose.is_posing(player) and _held(12))
	await _talk("Gifts", "giveitem_pose", func() -> bool: return _shown().contains("obtained") and TFieldPose.is_posing(player) and _held(20))
	for node_name: String in SCREENS:
		await _screen(node_name, SCREENS[node_name])
	await _name(&"NamePlayer", "name_input_player", "Ash")
	await _name(&"NameNickname", "name_input_nickname", "Bubbles")
	await _name(&"NameBox", "name_input_box", "Pokes")
	await _talk("Messages", "message_yes_no", _choosing, [0, 1])
	await _talk("Messages", "message_choices", func() -> bool: return _choosing() and _shown().begins_with("Which"), [0, 1])
	await _talk("Messages", "message_text_var", func() -> bool: return _shown().begins_with("You like") and _printed(), [0, 2])
	await _talk("PlaceName", "", Callable())
	await _until(_place_waiting, 300)
	await _shot("place_name_banner")
	await _until(func() -> bool: return TPlaceName.popup() == null or not TPlaceName.popup().is_showing(), 600)
	await _talk("Season", "season_banner", func() -> bool: return TBw2Season.banner() != null and _held(50), [0])
	await _ledge()
	await _talk("Season", "", Callable(), [1])
	await _round_trip()
	await _talk("Rest", "companion_parts", _printed)
	await _debug_menu()
	TGameScreens.close_all()
	DirAccess.remove_absolute(TSettings.user_path)
	print("captured ", shots, " pictures in ", out)
	quit()


func _take_map() -> void:
	map = current_scene as TesseraMap
	runner = TesseraMapScripts.of(map)
	player = map.get_players()[0]


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _press(pad: int) -> void:
	_event(pad, true)
	await _physics(2)
	_event(pad, false)
	await _physics(2)


func _until(done: Callable, limit: int = 900) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await physics_frame
	return done.call()


func _physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _held(count: int) -> bool:
	_held_frames += 1
	if _held_frames >= count:
		_held_frames = 0
		return true
	return false


func _place_waiting() -> bool:
	var popup: TPlaceNamePopup = TPlaceName.popup()
	return popup != null and popup.mode == TPlaceNamePopup.Mode.WAIT


func _printed() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and (box.is_printed() or box.text.is_prompting()) and not box.is_choosing()


func _choosing() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_choosing()


func _shown() -> String:
	var box: TMessageScreen = TMessage.box()
	return box.text.shown_text() if box != null else ""


func _idle() -> bool:
	return runner != null and not runner.is_running() and not TMessage.is_open() and not TGameScreens.any_open() and not player.player_controller.is_locked()


func _shot(shot_name: String) -> void:
	await _frames(3)
	RenderingServer.force_draw()
	shots += 1
	var file: String = "%02d_%s.png" % [shots, shot_name]
	root.get_texture().get_image().save_png(out.path_join(file))
	print("shot ", file)


## Answers messages and choices until `done` (or the script's end): at the n-th choice moves down
## `choices[n]` rows. With `shot_name`, the picture is taken the moment `done` is true.
func _drive(done: Callable, shot_name: String, choices: Array[int]) -> void:
	var picked: int = 0
	var taken: bool = shot_name.is_empty()
	for i: int in 3000:
		if not taken and done.is_valid() and done.call():
			await _shot(shot_name)
			taken = true
		if _idle():
			return
		var box: TMessageScreen = TMessage.box()
		if box != null and box.is_choosing():
			await _physics(4)
			for row: int in (choices[picked] if picked < choices.size() else 0):
				box._action(&"move_down")
			picked += 1
			box._action(&"interact")
			await _physics(4)
		elif box != null and (box.is_printed() or box.text.is_prompting()):
			await _physics(6)
			if TMessage.box() == box and (box.is_printed() or box.text.is_prompting()) and not box.is_choosing() and (taken or not done.is_valid() or not done.call()):
				box.press()
				await _physics(4)
		else:
			await physics_frame


func _talk(node_name: String, shot_name: String, done: Callable, choices: Array[int] = []) -> void:
	await _until(_idle, 600)
	var node: TesseraActor = map.get_node(node_name) as TesseraActor
	map.world.place_actor(player.actor, node.actor.cell + Vector2i(0, 1), TDir.UP)
	await _physics(4)
	map.world.interact(player.actor)
	await _until(func() -> bool: return runner.is_running(), 30)
	_held_frames = 0
	await _drive(done, shot_name, choices)


func _overview() -> void:
	var camera: Camera2D = Camera2D.new()
	camera.position = Vector2(map.grid.rect.get_center() * 16)
	camera.zoom = Vector2.ONE * (720.0 / float(map.grid.rect.size.y * 16)) * 0.98
	map.add_child(camera)
	camera.make_current()
	await _physics(4)
	await _shot("overview")
	for layer_name: String in [TesseraMap.COLLISION_LAYER_NAME, TesseraMap.BEHAVIOR_LAYER_NAME]:
		(map.get_node(layer_name) as TileMapLayer).visible = true
	await _shot("overview_data")
	for layer_name: String in [TesseraMap.COLLISION_LAYER_NAME, TesseraMap.BEHAVIOR_LAYER_NAME]:
		(map.get_node(layer_name) as TileMapLayer).visible = false
	camera.queue_free()
	player.camera.make_current()
	await _physics(2)


func _walk_show(dir: int, cells: int, shot_name: String) -> void:
	await _until(_idle, 300)
	var pad: int = {TDir.RIGHT: TPad.DPAD_RIGHT, TDir.LEFT: TPad.DPAD_LEFT, TDir.DOWN: TPad.DPAD_DOWN, TDir.UP: TPad.DPAD_UP}[dir]
	var goal: Vector2i = player.actor.cell + TDir.vector(dir) * cells
	_event(pad, true)
	await _until(func() -> bool: return player.actor.cell == goal, 200)
	_event(pad, false)
	await _until(func() -> bool: return not player.actor.is_moving(), 60)
	await _physics(20)
	await _shot(shot_name)


func _shore() -> Vector2i:
	var grid: TMapGrid = map.grid
	for y: int in range(grid.rect.position.y, grid.rect.end.y - 1):
		for x: int in range(grid.rect.position.x + 2, grid.rect.end.x):
			var land: Vector2i = Vector2i(x, y + 1)
			if grid.is_water(Vector2i(x, y)) and not grid.is_blocked(Vector2i(x, y)) and not grid.is_water(land) and not grid.is_blocked(land) and grid.elevation_at(land) == 3:
				return land
	return Vector2i(33, 10)


func _surf(shore: Vector2i) -> void:
	await _until(_idle, 300)
	map.world.place_actor(player.actor, shore, TDir.UP)
	TFollowers.of(map).place_all()
	await _physics(6)
	TSurf.on_interact(player)
	if not await _until(_choosing, 120):
		push_error("Surf was not offered")
		return
	await _shot("surf_offered")
	TMessage.box()._action(&"interact")
	var cut_in: bool = false
	for i: int in 900:
		if player.actor.swimming:
			break
		if not cut_in and TBw2FieldMove.cut_in() != null:
			await _physics(20)
			await _shot("surf_cut_in")
			cut_in = true
		var box: TMessageScreen = TMessage.box()
		if box != null and box.is_printed():
			await _physics(8)
			box.press()
			await _physics(4)
		else:
			await physics_frame
	await _until(func() -> bool: return not player.actor.is_moving() and not player.player_controller.is_locked(), 200)
	_event(TPad.DPAD_UP, true)
	await _physics(20)
	_event(TPad.DPAD_UP, false)
	await _until(func() -> bool: return not player.actor.is_moving(), 60)
	await _physics(10)
	await _shot("surfing")
	_event(TPad.DPAD_DOWN, true)
	await _until(func() -> bool: return not player.actor.swimming and not player.actor.is_moving(), 300)
	_event(TPad.DPAD_DOWN, false)
	await _physics(10)


func _screen(node_name: String, id: StringName) -> void:
	await _talk(node_name, "", func() -> bool: return TGameScreens.is_open(id))
	await _until(func() -> bool: return TGameScreens.is_open(id), 300)
	await _physics(40)
	await _shot("screen_" + String(id))
	TGameScreens.close_all()
	await _drive(Callable(), "", [])


func _name(node_name: String, shot_name: String, written: String) -> void:
	await _talk(node_name, "", func() -> bool: return TGameScreens.is_open(&"name_input"))
	await _until(func() -> bool: return TGameScreens.is_open(&"name_input"), 300)
	await _physics(30)
	await _shot(shot_name)
	TGameScreens.close(TGameScreens.top(), written)
	await _until(_printed, 300)
	await _shot(shot_name + "_done")
	await _drive(Callable(), "", [])


func _ledge() -> void:
	await _until(_idle, 300)
	map.world.place_actor(player.actor, Vector2i(33, 16), TDir.DOWN)
	TFollowers.of(map).place_all()
	await _physics(6)
	_event(TPad.DPAD_DOWN, true)
	await _until(func() -> bool: return player.actor.is_moving(), 30)
	await _physics(10)
	await _shot("ledge_jump")
	await _until(func() -> bool: return player.actor.cell.y >= 18, 120)
	_event(TPad.DPAD_DOWN, false)
	await _physics(20)


func _round_trip() -> void:
	await _until(_idle, 300)
	map.world.place_actor(player.actor, Vector2i(5, 6), TDir.UP)
	await _physics(4)
	_event(TPad.DPAD_UP, true)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == PETALBURG and not TMapTravel.is_traveling(), 600)
	_event(TPad.DPAD_UP, false)
	await _physics(30)
	_take_map()
	await _shot("petalburg_with_companion")
	await _until(func() -> bool: return not player.player_controller.is_locked(), 300)
	var door: Vector2i = (map.get_node("warp_0") as TesseraWarp).to_warp(map).first
	map.world.place_actor(player.actor, door + Vector2i(0, 1), TDir.UP)
	await _physics(4)
	_event(TPad.DPAD_UP, true)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == TEST_MAP, 600)
	_event(TPad.DPAD_UP, false)
	await _until(func() -> bool: return TBw2Season.banner() != null, 120)
	await _physics(40)
	await _shot("arrival_season_banner")
	await _until(TBw2Season.banner_done, 900)
	await _until(_place_waiting, 900)
	_take_map()
	await _shot("arrival_place_name")


func _debug_menu() -> void:
	await _until(_idle, 300)
	TDebugMenu.open(self)
	await _physics(20)
	await _shot("debug_menu_test_map_entry")
	TDebugMenu.close()
	await _physics(4)
