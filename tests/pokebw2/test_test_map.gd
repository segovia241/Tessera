extends TTest
## The Pokémon test map (`tests/fixtures/pokebw2_maps/maps/test_map.tscn`, built by
## `tools/maps/make_test_map.gd`): every station is there and its script runs. The player walks up to
## each sign and person and talks: three Pokémon from the nurse (followers), Surf refused before the
## badge and offered after it (with the HM pose and cut-in), the companion paired and parted, item
## balls and gifts, each screen opened by its person, messages, names, the place name and season
## banners, the ledge, and the door to Petalburg and back with the companion and the followers.

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const TEMPLATE_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/template_test_map.tscn"
const PETALBURG: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const SCRIPT_FILE: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.pks"
const LEDGE_TOP: Vector2i = Vector2i(33, 16)
const ICE_CELL: Vector2i = Vector2i(30, 25)
const GRASS_CELL: Vector2i = Vector2i(26, 17)
const SCREENS: Dictionary[String, StringName] = {"ScreenParty": &"party", "ScreenSummary": &"summary", "ScreenBag": &"bag",
	"ScreenOptions": &"options", "ScreenSave": &"save", "ScreenGender": &"gender_select", "ScreenTitleMenu": &"title_menu"}

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null


func run() -> void:
	time_limit = 600.0
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/test_map")
	TSettings.user_path = scratch.path_join("settings.cfg")
	TSave.directory = scratch.path_join("saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TGameBoot.ensure()
	TranslationServer.set_locale("en")
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	TSave.new_game()
	TScript.clear_memory()
	TScript.clear_cache()
	TParty.current().clear()
	TBw2Season.reset()
	_test_template_copy()
	change_scene_to_file(TEST_MAP)
	await _until(func() -> bool: return current_scene is TesseraMap and (current_scene as TesseraMap).world != null, 120)
	await _frames(10)
	_take_map()
	_test_structure()
	await _test_signs()
	await _test_followers()
	await _test_surf()
	await _test_companion_and_warp()
	await _test_items()
	await _test_screens()
	await _test_names()
	await _test_messages()
	await _test_banners()
	await _test_ledge()
	await _test_reset()
	await _test_commands()
	for pad: int in [TPad.A, TPad.B, TPad.DPAD_UP, TPad.DPAD_DOWN]:
		_event(pad, false)
	TGameScreens.close_all()
	TBw2Season.reset()
	DirAccess.remove_absolute(TSettings.user_path)


func _take_map() -> void:
	map = current_scene as TesseraMap
	runner = TesseraMapScripts.of(map)
	player = map.get_players()[0] if map != null and not map.get_players().is_empty() else null


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, limit: int = 900) -> bool:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return condition.call()


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _press(pad: int) -> void:
	_event(pad, true)
	await _frames(2)
	_event(pad, false)
	await _frames(2)


func _idle() -> bool:
	return runner != null and not runner.is_running() and not TMessage.is_open() and not TGameScreens.any_open() and not player.player_controller.is_locked()


func _shown() -> String:
	var box: TMessageScreen = TMessage.box()
	return box.text.shown_text() if box != null else ""


## Presses A through the messages until `done`; at each choice moves down `choices[n]` rows first.
func _drive(done: Callable, choices: Array[int] = [], limit: int = 1500) -> bool:
	var picked: int = 0
	var frames: int = 0
	while frames < limit:
		if done.call():
			return true
		var box: TMessageScreen = TMessage.box()
		if box != null and box.is_choosing():
			var rows: int = choices[picked] if picked < choices.size() else 0
			picked += 1
			await _frames(4)
			for i: int in rows:
				box._action(&"move_down")
			box._action(&"interact")
			await _frames(4)
			frames += 8
		elif box != null and (box.is_printed() or box.text.is_prompting()):
			await _frames(6)
			if TMessage.box() == box and (box.is_printed() or box.text.is_prompting()) and not box.is_choosing():
				await _press(TPad.A)
			frames += 10
		else:
			await physics_frame
			frames += 1
	return done.call()


## Stands below `node_name`, looks up and talks; then answers until `done` (the script's end).
func _talk(node_name: String, choices: Array[int] = [], done: Callable = Callable()) -> bool:
	var node: TesseraActor = map.get_node_or_null(node_name) as TesseraActor
	if node == null:
		check(false, "talk: %s is on the map" % node_name)
		return false
	await _until(_idle, 300)
	map.world.place_actor(player.actor, node.actor.cell + Vector2i(0, 1), TDir.UP)
	await _frames(3)
	for attempt: int in 3:
		await _press(TPad.A)
		if await _until(func() -> bool: return runner.is_running(), 30):
			break
	var started: bool = runner.is_running()
	var finished: bool = await _drive(done if done.is_valid() else _idle, choices)
	check(started and finished, "talk: %s's script ran and ended" % node_name)
	return started and finished


func _test_template_copy() -> void:
	var demo_text: String = FileAccess.get_file_as_string(TEST_MAP)
	var template_text: String = FileAccess.get_file_as_string(TEMPLATE_MAP)
	check(not template_text.is_empty() and not template_text.contains("res://app/") and not template_text.contains("res://templates/"), "template: the template's copy uses a project's paths")
	check(template_text.contains("\"res://maps/test_map.pks\"") and template_text.contains("res://tilesets/collision_tiles.tres"), "template: its scripts and data tile set are the project's")
	check(not template_text.contains("uid://"), "template: no UIDs of Tessera's files")
	check_eq(template_text.count("[node "), demo_text.count("[node "), "template: the same nodes as the demo's copy")
	check(not FileAccess.file_exists("res://templates/pokebw2/maps/test_map.tscn") and not FileAccess.get_file_as_string("res://templates/pokebw2/maps/petalburg_city.tscn").contains("test_map"), "template: the test map is a test fixture, not in the template")


func _test_structure() -> void:
	check(map != null and map.name == &"TestMap" and player != null, "map: the test map is playing with its player")
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	check(props != null and props.place_name() == "Test Map" and props.is_seasonal() and props.allow_followers and props.party_followers, "map: place name, seasonal, followers allowed")
	check(runner != null and runner.script_file == SCRIPT_FILE, "map: its scripts are the template's .pks")
	var program: TPksProgram = TScript.load_program(SCRIPT_FILE)
	check(program != null and program.error.is_empty(), "map: the scripts compile (%s)" % (program.error if program != null else "null"))
	var stations: int = 0
	for node: Node in map.get_children():
		var event: TesseraEvent = node.get_node_or_null("Event") as TesseraEvent if node is TesseraActor else null
		if event == null:
			continue
		stations += 1
		check(program != null and program.has_label(event.script_label), "map: %s's script %s exists" % [node.name, event.script_label])
	check(stations >= 30, "map: every station is there (%d)" % stations)
	check(not TScript.get_flag("FLAG_CAN_SURF") and TScript.get_flag("FLAG_TESTMAP_READY"), "map script: Surf is off the first time the map starts")
	check(map.get_node_or_null(TesseraMap.COLLISION_LAYER_NAME) is TileMapLayer and map.get_node_or_null(TesseraMap.BEHAVIOR_LAYER_NAME) is TileMapLayer, "map: Collision and Behavior data layers")
	var grid: TMapGrid = map.grid
	check(grid.behavior_at(ICE_CELL) == TBehavior.ICE, "map: ice painted on the Behavior layer")
	check(grid.behavior_at(GRASS_CELL) == TBehavior.TALL_GRASS, "map: tall grass")
	check(grid.behavior_at(LEDGE_TOP + Vector2i(0, 1)) == TBehavior.LEDGE_DOWN, "map: a ledge")
	check(grid.is_blocked((map.get_node("SignWelcome") as TesseraActor).actor.cell), "map: signs stand on blocked cells")
	var door: TesseraWarp = map.get_node_or_null("door") as TesseraWarp
	check(door != null and door.target_map == PETALBURG and door.target_warp == &"warp_0", "map: the door leads to Petalburg")
	var petalburg: TesseraMap = (load(PETALBURG) as PackedScene).instantiate() as TesseraMap
	var back: TesseraWarp = petalburg.get_node("warp_0") as TesseraWarp
	check(back.target_map == TEST_MAP and back.target_warp == &"door", "map: Petalburg's house door leads back")
	check((petalburg.get_node("Network") as TesseraNetwork).shared_maps.has(TEST_MAP) and (map.get_node("Network") as TesseraNetwork).shared_maps.has(PETALBURG), "map: shared maps for multiplayer")
	petalburg.free()


func _test_signs() -> void:
	for node: Node in map.get_children():
		if node is TesseraActor and String(node.name).begins_with("Sign"):
			var seen: Array[bool] = [false]
			var watch: Callable = func() -> bool:
				seen[0] = seen[0] or TMessage.is_open()
				return seen[0] and _idle()
			check(await _talk(String(node.name), [], watch) and seen[0], "signs: %s says its text" % node.name)


func _shore() -> Vector2i:
	var grid: TMapGrid = map.grid
	for y: int in range(grid.rect.position.y, grid.rect.end.y - 1):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			var land: Vector2i = Vector2i(x, y + 1)
			if grid.is_water(Vector2i(x, y)) and not grid.is_blocked(Vector2i(x, y)) and not grid.is_water(land) and not grid.is_blocked(land) and grid.elevation_at(land) == 3 and map.world.actor_at(land) == null:
				return land
	return Vector2i(-1, -1)


func _test_followers() -> void:
	check(TParty.current().is_empty(), "followers: the party starts empty")
	await _talk("Breeder")
	var party: TParty = TParty.current()
	check_eq(party.size(), 3, "followers: the nurse gives three Pokémon (givemon)")
	check(party.size() == 3 and party.at(0).knows_move("surf"), "followers: the first knows Surf (teachmove)")
	await _frames(10)
	var line: TFollowers = TFollowers.of(map)
	check(line != null and line.extras.size() == TBw2Followers.count() and line.extras.size() >= 1, "followers: party Pokémon walk behind the player")
	TBw2Followers.set_count(3)
	await _frames(10)
	check(TFollowers.of(map).extras.size() == 3, "followers: three follow with the option at 3")
	await _talk("Breeder")
	check_eq(TParty.current().size(), 3, "followers: the nurse gives them once")


func _test_surf() -> void:
	var shore: Vector2i = _shore()
	check(shore.x >= 0, "surf: the pond has a shore")
	map.world.place_actor(player.actor, shore, TDir.UP)
	TFollowers.of(map).place_all()
	await _frames(4)
	await _press(TPad.A)
	await _frames(30)
	check(not TMessage.is_open() and not player.actor.swimming, "surf: refused before the badge (FLAG_CAN_SURF off)")
	await _talk("Leader")
	check(TScript.get_flag("FLAG_CAN_SURF") and TScript.get_flag("FLAG_BADGE01_GET"), "surf: the leader gives the badge and FLAG_CAN_SURF")
	map.world.place_actor(player.actor, shore, TDir.UP)
	await _frames(4)
	await _press(TPad.A)
	var asked: bool = await _until(func() -> bool: return TMessage.box() != null and TMessage.box().is_choosing(), 120)
	check(asked, "surf: offered after the badge")
	var saw: Array[bool] = [false, false]
	await _press(TPad.A)
	var frames: int = 0
	while frames < 900 and not player.actor.swimming:
		saw[0] = saw[0] or TFieldPose.is_posing(player)
		saw[1] = saw[1] or TBw2FieldMove.cut_in() != null
		var box: TMessageScreen = TMessage.box()
		if box != null and box.is_printed():
			await _press(TPad.A)
			frames += 4
		else:
			await physics_frame
			frames += 1
	check(player.actor.swimming, "surf: the player surfs")
	check(saw[0] and saw[1], "surf: with the HM pose and the cut-in")
	await _until(func() -> bool: return not player.actor.is_moving() and not player.player_controller.is_locked(), 120)
	_event(TPad.DPAD_DOWN, true)
	await _until(func() -> bool: return not player.actor.swimming and not player.actor.is_moving(), 240)
	_event(TPad.DPAD_DOWN, false)
	await _frames(4)
	check(not player.actor.swimming, "surf: and lands again")


func _test_companion_and_warp() -> void:
	await _talk("Companion")
	check(TFollowers.is_paired() and TScript.get_flag("FLAG_TESTMAP_PAIRED"), "companion: actorpairset")
	await _talk("Season", [1])
	check_eq(TBw2Season.current(), TBw2Season.previous(TBw2Season.target()), "season: the world went back a season")
	await _until(_idle, 300)
	map.world.place_actor(player.actor, Vector2i(5, 6), TDir.UP)
	await _frames(4)
	_event(TPad.DPAD_UP, true)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == PETALBURG, 600)
	_event(TPad.DPAD_UP, false)
	await _until(func() -> bool: return not TMapTravel.is_traveling(), 600)
	await _frames(20)
	_take_map()
	check(current_scene != null and current_scene.scene_file_path == PETALBURG, "warp: the door leads to Petalburg")
	var line: TFollowers = TFollowers.of(map)
	check(line != null and line.npc != null and TFollowers.is_paired(), "warp: the companion came along (persistent)")
	check(line != null and line.extras.size() == 3, "warp: the followers came along")
	await _until(func() -> bool: return not player.player_controller.is_locked(), 300)
	var door_cell: Vector2i = (map.get_node("warp_0") as TesseraWarp).to_warp(map).first
	map.world.place_actor(player.actor, door_cell + Vector2i(0, 1), TDir.UP)
	await _frames(4)
	_event(TPad.DPAD_UP, true)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == TEST_MAP, 600)
	_event(TPad.DPAD_UP, false)
	await _until(func() -> bool: return not TMapTravel.is_traveling(), 600)
	await _frames(4)
	_take_map()
	check(current_scene != null and current_scene.scene_file_path == TEST_MAP, "warp: and back to the test map")
	var banner: bool = await _until(func() -> bool: return TBw2Season.banner() != null, 120)
	check(banner, "warp: the season banner shows on entry after the season went back")
	var place: bool = await _until(func() -> bool: return TPlaceName.popup() != null and TPlaceName.popup().is_showing(), 900)
	check(place, "warp: then the place name banner")
	check_eq(TBw2Season.current(), TBw2Season.target(), "warp: the world's season is the clock's again")
	check(TFollowers.is_paired(), "companion: still following on the test map")
	await _until(func() -> bool: return not player.player_controller.is_locked(), 300)
	await _talk("Rest")
	check(not TFollowers.is_paired() and not TScript.get_flag("FLAG_TESTMAP_PAIRED"), "companion: actorpairend")


func _test_items() -> void:
	var bag: TBag = TBag.current()
	var potions: int = bag.count(TItems.find("ITEM_POTION"))
	await _talk("BallPotion")
	check_eq(bag.count(TItems.find("ITEM_POTION")), potions + 1, "items: the item ball gives a Potion (finditem)")
	check(not (map.get_node("BallPotion") as TesseraActor).visible and TScript.get_flag("FLAG_TESTMAP_BALL_POTION"), "items: and is gone")
	await _talk("BallPokeBall")
	check(bag.count(TItems.find("ITEM_POKE_BALL")) >= 3, "items: Poké Balls")
	await _talk("BallBerry")
	check(bag.count(TItems.find("ITEM_ORAN_BERRY")) >= 2, "items: berries")
	var posed: Array[bool] = [false]
	var watch: Callable = func() -> bool:
		posed[0] = posed[0] or TFieldPose.is_posing(player)
		return _idle()
	await _talk("Gifts", [], watch)
	check(bag.count(TItems.find("ITEM_TM01")) >= 1 and bag.count(TItems.find("ITEM_BICYCLE")) >= 1 and bag.count(TItems.find("ITEM_SUPER_POTION")) >= 2, "items: the clerk gives a TM, a key item and medicine (giveitem)")
	check(posed[0], "items: the player holds the item up")


func _screen_open(id: StringName) -> Callable:
	return func() -> bool: return TGameScreens.is_open(id)


func _test_screens() -> void:
	for node_name: String in SCREENS:
		var id: StringName = SCREENS[node_name]
		var opened: bool = await _talk(node_name, [], _screen_open(id))
		check(opened and TGameScreens.is_open(id), "screens: %s opens %s" % [node_name, id])
		await _frames(10)
		TGameScreens.close_all()
		await _drive(_idle, [], 300)
		check(_idle(), "screens: %s's script ends when the screen closes" % node_name)


func _close_top(result: Variant) -> void:
	var top: TGameScreen = TGameScreens.top()
	if top != null:
		TGameScreens.close(top, result)


func _test_names() -> void:
	check(await _talk("NamePlayer", [], _screen_open(&"name_input")), "names: the player's name entry opens")
	await _frames(5)
	_close_top("Ash")
	await _drive(_idle, [], 600)
	check_eq(TSave.state().player_name, "Ash", "names: nameplayer keeps the name")
	check(await _talk("NameNickname", [], _screen_open(&"name_input")), "names: the nickname entry opens")
	await _frames(5)
	_close_top("Bubbles")
	await _drive(_idle, [], 600)
	check_eq(TParty.current().at(0).nickname, "Bubbles", "names: ChangePokemonNickname keeps the nickname")
	check(await _talk("NameBox", [], _screen_open(&"name_input")), "names: the box name entry opens")
	await _frames(5)
	_close_top("Pokes")
	await _drive(_idle, [], 600)
	check_eq(TScript.get_text("TEXT_TESTMAP_BOX"), "Pokes", "names: namebox keeps the box name in its text")


func _test_messages() -> void:
	var texts: PackedStringArray = PackedStringArray()
	var watch: Callable = func() -> bool:
		var shown: String = _shown()
		if not shown.is_empty() and (texts.is_empty() or texts[-1] != shown):
			texts.append(shown)
		return _idle()
	await _talk("Messages", [0, 1], watch)
	check(texts.has("Me too!"), "messages: Yes/No answered Yes")
	check_eq(TScript.get_text("TEXT_TESTMAP_COLOR"), "green", "messages: the choice is kept with setstringvar")
	var shown_var: bool = false
	for text: String in texts:
		shown_var = shown_var or text.begins_with("You like green.")
	check(shown_var, "messages: {TEXT_X} shows it (%s)" % " / ".join(texts))


func _test_banners() -> void:
	await _until(func() -> bool: return TPlaceName.popup() == null or not TPlaceName.popup().is_showing(), 600)
	var place: Array[bool] = [false]
	var watch: Callable = func() -> bool:
		var popup: TPlaceNamePopup = TPlaceName.popup()
		place[0] = place[0] or (popup != null and popup.is_showing())
		return _idle()
	await _talk("PlaceName", [], watch)
	await _until(func() -> bool: return TPlaceName.popup() != null and TPlaceName.popup().is_showing(), 120)
	check(place[0] or (TPlaceName.popup() != null and TPlaceName.popup().is_showing()), "banners: placename shows the place name banner")
	var season: Array[bool] = [false]
	var watch_season: Callable = func() -> bool:
		season[0] = season[0] or TBw2Season.banner() != null
		return _idle()
	await _talk("Season", [0], watch_season)
	check(season[0], "banners: seasonbanner shows the season banner")
	check(TBw2Season.banner_done(), "banners: and the script waited for its end")


func _test_ledge() -> void:
	await _until(_idle, 300)
	map.world.place_actor(player.actor, LEDGE_TOP, TDir.DOWN)
	await _frames(4)
	_event(TPad.DPAD_DOWN, true)
	await _until(func() -> bool: return player.actor.cell.y >= LEDGE_TOP.y + 2, 120)
	_event(TPad.DPAD_DOWN, false)
	await _until(func() -> bool: return not player.actor.is_moving(), 60)
	check_eq(player.actor.cell, LEDGE_TOP + Vector2i(0, 2), "ledge: the player jumps down over it")


func _test_reset() -> void:
	TBw2Season.set_current(TBw2Season.previous(TBw2Season.target()))
	await _talk("Reset", [0])
	check(not TScript.get_flag("FLAG_CAN_SURF") and not TScript.get_flag("FLAG_BADGE01_GET") and not TScript.get_flag("FLAG_TESTMAP_GOT_MONS"), "reset: the badge, Surf and the gifts start over")
	check(not TScript.get_flag("FLAG_TESTMAP_BALL_POTION") and TBw2Season.current() == TBw2Season.target(), "reset: the item balls come back and the season is the clock's (resetseason)")


func _run_source(body: String) -> void:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, "res://test_commands.pks")
	runner.run_program(program, "Main")
	await _until(_idle, 300)


func _test_commands() -> void:
	var party: TParty = TParty.current()
	party.clear()
	await _run_source("givemon(SPECIES_NOT_A_POKEMON, 5)")
	check(party.is_empty() and TScript.get_var("VAR_RESULT") == 2, "givemon: an unknown species gives nothing (2)")
	await _run_source("givemon(\"Pikachu\", 7, ITEM_ORAN_BERRY)\ngetpartysize")
	check(party.size() == 1 and party.at(0).level == 7 and party.at(0).item == String(TItems.find("ITEM_ORAN_BERRY")), "givemon: a species by name, its level and held item")
	check_eq(TScript.get_var("VAR_RESULT"), 1, "getpartysize: the party's size")
	for i: int in 5:
		party.add(TPokemon.create("Tepig", 5))
	await _run_source("givemon(SPECIES_TEPIG, 5)")
	check(party.size() == 6 and TScript.get_var("VAR_RESULT") == 2, "givemon: a full party takes nothing (2, no PC yet)")
	var eevee: TPokemon = party.at(1)
	while eevee.moves.size() < 4:
		eevee.learn_move(["tackle", "growl", "tailwhip", "sandattack"][eevee.moves.size()])
	var first: String = eevee.moves[0]
	await _run_source("teachmove(1, MOVE_SURF)")
	check(not eevee.knows_move("surf") and TScript.get_var("VAR_RESULT") == 0, "teachmove: four moves and no move to forget learns nothing")
	await _run_source("teachmove(1, MOVE_SURF, 0)")
	check(eevee.knows_move("surf") and not eevee.knows_move(first) and TScript.get_var("VAR_RESULT") == 1, "teachmove: forgets the move given")
	await _run_source("getseason(VAR_0x8006)\nsetseason(SEASON_AUTUMN)\ngetseason")
	check(TScript.get_var("VAR_RESULT") == 2 and TBw2Season.current() == 2, "setseason, getseason: the world's season")
	await _run_source("resetseason")
	check_eq(TBw2Season.current(), TBw2Season.target(), "resetseason: the clock's season")

