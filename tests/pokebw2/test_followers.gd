extends TTest

const SCRIPT: String = "res://tests/fixtures/script/followers.pks"
const ALLY_SHEET: String = "res://templates/pokebw2/assets/bw2/characters/bianca.png"
const MAP_A: String = "res://tests/followers_a.tscn"
const MAP_B: String = "res://tests/followers_b.tscn"
const MAP_C: String = "res://tests/followers_c.tscn"
const WATER_X: int = 12

var map: TesseraMap = null


func run() -> void:
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/followers")
	TSettings.user_path = cache.path_join("settings.cfg")
	TSave.directory = cache.path_join("saves")
	TMapTravel.change_scenes = false
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	_test_eligible()
	_test_sheets()
	TBw2Followers.set_count(2)
	var party: TParty = TParty.current()
	party.clear()
	party.add(_pokemon("Pikachu", false, "M"))
	party.add(_pokemon("Eevee", true, "F"))
	party.add(_pokemon("Garchomp", false, "F"))
	await _open(MAP_A)
	_test_line()
	_test_walk_and_run()
	_test_turn_and_pass_through()
	_test_surf()
	await _test_talk()
	_test_count_option()
	_test_pair()
	await _test_persistence()
	await _test_connection()
	await _test_save_load()
	await _test_maps_without_followers()
	await _close()
	TMapTravel.change_scenes = true


func _test_eligible() -> void:
	var fainted: TPokemon = _pokemon("Pikachu", false, "M")
	fainted.hp = 0
	var egg: TPokemon = _pokemon("Eevee", false, "M")
	egg.egg = true
	var a: TPokemon = _pokemon("Garchomp", false, "M")
	var b: TPokemon = _pokemon("Lucario", false, "M")
	var c: TPokemon = _pokemon("Gengar", false, "M")
	var members: Array[TPokemon] = [fainted, egg, a, b, c]
	var chosen: Array[TPokemon] = TBw2Followers.eligible(members, 2)
	check(chosen.size() == 2 and chosen[0] == a and chosen[1] == b, "the first two members with HP that are not eggs come out")
	check_eq(TBw2Followers.eligible(members, 0).size(), 0, "none when the option is 0")
	check_eq(TBw2Followers.eligible(members, 6).size(), 3, "never more than the able members")


func _test_sheets() -> void:
	var dir: String = "res://addons/tessera_pokebw2/art/pokemon/overworld/"
	check_eq(TBw2Followers.sheet_path("Pikachu"), dir + "pikachu/normal.png", "a species has its sheet")
	check_eq(TBw2Followers.sheet_path("Eevee", true), dir + "eevee/shiny.png", "and its shiny one")
	check_eq(TBw2Followers.sheet_path("Garchomp", true, true), dir + "garchomp/female_shiny.png", "and a female shiny one when there is one")
	check_eq(TBw2Followers.sheet_path("Eevee", true, true), dir + "eevee/shiny.png", "else the nearest")
	check_eq(TBw2Followers.sheet_path("Pikachu-World"), dir + "pikachuworld/normal.png", "a form with a sheet uses it")
	check_eq(TBw2Followers.sheet_path("Pikachu-Alola", false, false, "Pikachu"), dir + "pikachu/normal.png", "a later form (not shipped, as only B2W2 species are) uses its base species")
	check_eq(TBw2Followers.sheet_path("Charizard-Mega-X", false, false, "Charizard"), dir + "charizard/normal.png", "a form without one uses its base species")
	check_eq(TBw2Followers.sheet_path("Notamon"), "", "a species without a sheet has none")
	var sheet: Texture2D = TFollowers.load_sheet(dir + "pikachu/normal.png", TFollowers.FLAG_STRIP)
	check(sheet != null and sheet.get_size() == Vector2(96, 128), "a strip becomes a 3 by 4 character sheet")
	check(TFollowers.load_sheet(dir + "pikachu/normal.png", TFollowers.FLAG_STRIP) == sheet, "made once")
	var image: Image = sheet.get_image()
	var left: Image = image.get_region(Rect2i(0, 64, 32, 32))
	var right: Image = image.get_region(Rect2i(0, 96, 32, 32))
	right.flip_x()
	check(left.get_data() == right.get_data(), "its right row is the left row mirrored")


func _test_line() -> void:
	var line: TFollowers = TFollowers.of(map)
	check(line != null and TFollowers.current() == line, "the map the player enters gets its followers")
	check_eq(line.extras.size(), 2, "two Pokémon follow with the option at 2")
	check(line.extras[0].sheet == TFollowers.load_sheet(TBw2Followers.sheet_path("Pikachu"), TFollowers.FLAG_STRIP), "the first member walks first, with its sheet")
	check(line.extras[1].sheet == TFollowers.load_sheet(TBw2Followers.sheet_path("Eevee", true, true), TFollowers.FLAG_STRIP), "the second with its shiny sheet")
	check(line.extras[0].idle_animation, "they step in place while standing")
	check_eq(line.extras[0].actor.cell, Vector2i(1, 3), "the first comes out behind the player")
	check_eq(line.extras[1].actor.cell, Vector2i(0, 3), "the second behind the first")
	check(line.extras[0].actor.follower and line.extras[0].actor.controller == null, "a follower walks by its follow component only")
	var actors: Array[TActor] = map.world.get_actors()
	var p: int = actors.find(_player().actor)
	check(actors.find(line.extras[0].actor) == p + 1 and actors.find(line.extras[1].actor) == p + 2, "each one is updated right after its leader")
	var looks: Array[Dictionary] = line.looks()
	check(looks.size() == 2 and String(looks[0]["path"]).ends_with("pikachu/normal.png") and int(looks[0]["flags"]) == TFollowers.FLAG_STRIP | TFollowers.FLAG_IDLE,
		"other players are told the sheet and flags of each follower")


func _test_walk_and_run() -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = _player()
	_press(TPad.DPAD_RIGHT)
	_tick(1)
	check(player.actor.is_moving() and line.extras[0].actor.is_moving() and line.extras[1].actor.is_moving(), "the line starts walking on the same tick")
	check_eq(line.extras[0].actor.motion, TMotion.WALK, "at the player's speed")
	_tick(15)
	_release(TPad.DPAD_RIGHT)
	_tick(1)
	check_eq(player.actor.cell, Vector2i(3, 3), "the player walked one cell")
	check_eq(line.extras[0].actor.cell, Vector2i(2, 3), "the first follower took the cell it left")
	check_eq(line.extras[1].actor.cell, Vector2i(1, 3), "and the second the first's")
	check(not line.extras[0].actor.is_moving(), "and they arrive together")
	_press(TPad.B)
	_press(TPad.DPAD_RIGHT)
	_tick(1)
	check_eq(player.actor.motion, TMotion.RUN, "the player runs")
	check_eq(line.extras[0].actor.motion, TMotion.FAST, "a follower walks fast behind a runner (dash becomes a fast walk)")
	_tick(15)
	_release(TPad.DPAD_RIGHT)
	_release(TPad.B)
	_tick(8)
	check_eq(player.actor.cell, Vector2i(5, 3), "two running steps")
	check_eq(line.extras[0].actor.cell, Vector2i(4, 3), "the line keeps up")
	check_eq(line.extras[1].actor.cell, Vector2i(3, 3), "to the last one")
	check_eq(TFollow.step_motion(TMotion.WALK, 2), TMotion.FAST, "two steps behind, a follower catches up one speed faster")


func _test_turn_and_pass_through() -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = _player()
	_press(TPad.DPAD_DOWN)
	_tick(1)
	_release(TPad.DPAD_DOWN)
	_tick(10)
	check_eq(player.actor.facing, TDir.DOWN, "the player turns in place")
	check_eq(player.actor.cell, Vector2i(5, 3), "without moving")
	check(line.extras[0].actor.cell == Vector2i(4, 3) and not line.extras[0].actor.is_moving(), "and the line stays put on a turn")
	_walk(TPad.DPAD_DOWN, 1)
	check_eq(line.extras[0].actor.cell, Vector2i(5, 3), "after a turn the line folds behind the player")
	check_eq(line.extras[1].actor.cell, Vector2i(4, 3), "one cell at a time")
	_walk(TPad.DPAD_UP, 1)
	check_eq(player.actor.cell, Vector2i(5, 3), "the player walks back through its follower")
	check_eq(line.extras[0].actor.cell, Vector2i(5, 4), "which swaps places with it")


func _test_surf() -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = _player()
	player.set_surfing(true)
	_tick(1)
	check(line.extras.all(func(n: TesseraActor) -> bool: return not n.visible), "followers hide while the player surfs")
	check(line.extras.all(func(n: TesseraActor) -> bool: return n.actor.cell == player.actor.cell), "on the player's cell")
	_walk(TPad.DPAD_RIGHT, 2)
	check(line.extras.all(func(n: TesseraActor) -> bool: return n.actor.cell == player.actor.cell and not n.visible), "and stay hidden with it")
	map.world.place_actor(player.actor, Vector2i(WATER_X + 1, 3), TDir.RIGHT)
	_tick(1)
	player.set_surfing(false)
	_tick(1)
	check(line.extras.all(func(n: TesseraActor) -> bool: return n.visible), "when the player lands they come out")
	check_eq(line.extras[0].actor.cell, Vector2i(WATER_X + 1, 2), "beside it, not on the water behind it")
	check(not map.grid.is_water(line.extras[1].actor.cell), "none of them on water")
	map.world.place_actor(player.actor, Vector2i(5, 3), TDir.RIGHT)
	line.place_all()
	_tick(1)
	check_eq(line.extras[0].actor.cell, Vector2i(4, 3), "place_all puts the line behind the player again")


func _test_talk() -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = _player()
	var pikachu: TesseraActor = line.extras[0]
	var event: TesseraEvent = _event_of(pikachu)
	check(event != null and event.message == "Pikachu seems happy to be with you.", "a Pokémon follower says it is happy to be with you")
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
	check(scripts.event_of(pikachu) == event, "the map's scripts know its event")
	map.world.face(player.actor, TDir.LEFT)
	map.world.interact(player.actor)
	_tick(1)
	check(scripts.is_running(), "talking to it runs its talk (HGSS: cry, balloon, message)")
	var balloon_seen: bool = false
	for i: int in 240:
		balloon_seen = balloon_seen or pikachu.get_children().any(func(n: Node) -> bool: return n is TBw2WildEmote)
		if TMessage.is_open():
			TMessage.close()
		_tick(1)
		await process_frame
		if not scripts.is_running():
			break
	check(balloon_seen, "a balloon shows over it")
	check(not scripts.is_running(), "and the talk ends")
	map.world.face(player.actor, TDir.RIGHT)


func _test_count_option() -> void:
	var line: TFollowers = TFollowers.of(map)
	var first: TesseraActor = line.extras[0]
	check(TSettings.option(TBw2Followers.COUNT) != null and TSettings.option(TBw2Followers.COUNT).choice_list().size() == 7, "the options screen offers 0 to 6")
	TBw2Followers.set_count(3)
	check_eq(line.extras.size(), 3, "raising the option adds a follower at once")
	check(line.extras[0] == first, "the ones already out keep their node and place")
	TBw2Followers.set_count(1)
	check_eq(line.extras.size(), 1, "lowering it takes them away")
	TParty.current().at(0).hp = 0
	TParty.current().changed.emit()
	check(line.extras.size() == 1 and line.extras[0] != first, "a member that faints stops following")
	TParty.current().at(0).hp = TParty.current().at(0).max_hp()
	TBw2Followers.set_count(0)
	check_eq(line.extras.size(), 0, "with 0 nobody follows")
	TBw2Followers.set_count(2)
	check_eq(line.extras.size(), 2, "back to two")


func _test_pair() -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = _player()
	var ally: TesseraActor = map.get_node("Ally") as TesseraActor
	map.world.place_actor(ally.actor, Vector2i(4, 3), TDir.RIGHT)
	for i: int in line.extras.size():
		map.world.place_actor(line.extras[i].actor, Vector2i(8 + i, 6), TDir.DOWN)
	TScript.register_constant("TRAINER_ALLY", 7)
	_run_script("Followers_Pair")
	check(line.npc == ally and TFollowers.is_paired(), "actorpairset makes the character the companion")
	check_eq(ally.actor.cell, Vector2i(4, 3), "it follows from where it stands")
	check_eq(TFollowers.pair_trainer(), "TRAINER_ALLY", "it keeps its battle partner")
	check_eq(TScript.get_var("VAR_RESULT"), 7, "actorpairgettrid reads it")
	check(line.chain()[0] == ally and line.chain()[1] == line.extras[0], "the companion walks first, the Pokémon after it")
	check_eq(line.extras[0].actor.cell, Vector2i(3, 3), "the Pokémon move behind it")
	_walk(TPad.DPAD_RIGHT, 1)
	check_eq(ally.actor.cell, Vector2i(5, 3), "the companion takes the player's cell")
	check_eq(line.extras[0].actor.cell, Vector2i(4, 3), "and the Pokémon its")
	_run_script("Followers_Hold")
	_walk(TPad.DPAD_RIGHT, 1)
	check_eq(ally.actor.cell, Vector2i(5, 3), "actorpairsetmoveenable(FALSE) stops it")
	_run_script("Followers_Release")
	_tick(17)
	check_eq(ally.actor.cell, Vector2i(6, 3), "and TRUE lets it catch up")
	_run_script("Followers_End")
	check(line.npc == null and not TFollowers.is_paired(), "actorpairend ends it")
	check_eq(ally.actor.facing, TDir.DOWN, "facing the direction it was given")
	check(not ally.actor.follower and ally.actor.get_component(TFollow.NAME) == null, "it is an ordinary character again")
	_walk(TPad.DPAD_RIGHT, 1)
	check_eq(ally.actor.cell, Vector2i(6, 3), "and stays where it is")
	check_eq(line.extras[0].actor.cell, Vector2i(7, 3), "the Pokémon follow the player again")
	check(not line.pair_set(player), "the player cannot be a companion")


func _test_persistence() -> void:
	var line: TFollowers = TFollowers.of(map)
	var ally: TesseraActor = map.get_node("Ally") as TesseraActor
	check(line.pair_set(ally, true, "TRAINER_ALLY"), "a persistent companion")
	await _open(MAP_B)
	line = TFollowers.of(map)
	check(line.npc != null and String(line.npc.name).begins_with("Ally") and map.get_node_or_null("Ally") != line.npc, "comes to another map as a copy")
	check(line.npc != null and line.npc.sheet.resource_path == ALLY_SHEET, "with its sheet")
	check(line.npc != null and _event_of(line.npc).script_label == SCRIPT + ":Followers_Ally", "and its script, from its own file")
	check(line.npc != null and line.npc.actor.cell == Vector2i(1, 3), "behind the player")
	check(line.chain().size() == 3 and line.chain()[1].actor.cell == Vector2i(0, 3), "with the Pokémon behind it")
	await _open(MAP_A)
	line = TFollowers.of(map)
	check(line.npc != null and line.npc == map.get_node("Ally"), "back on its own map it is the character itself")
	check(line.npc != null and line.npc.actor.cell == Vector2i(1, 3), "brought behind the player")
	line.pair_end()
	check(line.pair_set(map.get_node("Ally") as TesseraActor, false), "a companion that is not persistent")
	await _open(MAP_B)
	line = TFollowers.of(map)
	check(line.npc == null and not TFollowers.is_paired(), "ends when the player warps to another map")


func _test_connection() -> void:
	var line: TFollowers = TFollowers.of(map)
	var ally: TesseraActor = map.get_node("Ally") as TesseraActor
	line.pair_set(ally, false)
	_walk(TPad.DPAD_RIGHT, 3)
	var player: TesseraPlayer = _player()
	var offsets: Array[Vector2i] = []
	for node: TesseraActor in line.chain():
		offsets.append(node.actor.cell - player.actor.cell)
	TMapTravel.connection = {"map": MAP_C, "cell": Vector2i(1, 5), "facing": TDir.RIGHT}
	TMapTravel.switching = true
	root.remove_child(map)
	TMapTravel.switching = false
	map.queue_free()
	map = _make_map(MAP_C)
	root.add_child(map)
	await process_frame
	line = TFollowers.of(map)
	player = _player()
	check_eq(TMapTravel.last_entry, TMapTravel.Entry.CONNECTION, "the player walked into a connected map")
	check(line.npc != null and String(line.npc.name).begins_with("Ally"), "even a companion that is not persistent comes along")
	var same: bool = line.chain().size() == offsets.size()
	for i: int in mini(offsets.size(), line.chain().size()):
		same = same and line.chain()[i].actor.cell - player.actor.cell == offsets[i]
	check(same, "the line keeps its shape across the edge")
	_walk(TPad.DPAD_RIGHT, 1)
	check_eq(line.npc.actor.cell, player.actor.cell - Vector2i(1, 0), "and goes on walking behind the player")
	line.pair_end()


func _test_save_load() -> void:
	var line: TFollowers = TFollowers.of(map)
	await _open(MAP_A)
	line = TFollowers.of(map)
	line.pair_set(map.get_node("Ally") as TesseraActor, true, "TRAINER_ALLY")
	check_eq(TSave.save_slot(0), OK, "a game with a companion saves")
	TSave.new_game()
	check(not TFollowers.is_paired(), "a new game has no companion")
	check_eq(TSave.load_slot(0), OK, "and the save loads")
	check(TFollowers.is_paired() and TFollowers.pair_trainer() == "TRAINER_ALLY", "with its companion")
	await _open(MAP_B)
	line = TFollowers.of(map)
	check(line.npc != null and String(line.npc.name).begins_with("Ally"), "who follows on the next map")
	line.pair_end()


func _test_maps_without_followers() -> void:
	var line: TFollowers = TFollowers.of(map)
	line.pair_set(map.get_node("Ally") as TesseraActor, true)
	var no_party: TBw2MapProperties = TBw2MapProperties.new()
	no_party.party_followers = false
	await _open(MAP_C, no_party)
	line = TFollowers.of(map)
	check_eq(line.extras.size(), 0, "a map without party followers has no Pokémon behind the player")
	check(line.npc != null, "but the companion still follows")
	var none: TBw2MapProperties = TBw2MapProperties.new()
	none.allow_followers = false
	await _open(MAP_B, none)
	line = TFollowers.of(map)
	check(line.chain().is_empty(), "a map that allows no followers has none at all")
	check(TFollowers.is_paired(), "the persistent companion is still with the player")
	await _open(MAP_C)
	check(TFollowers.of(map).npc != null and TFollowers.of(map).extras.size() == 2, "and comes back on the next map, with the Pokémon")
	TFollowers.of(map).pair_end()


func _run_script(label: String) -> void:
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
	var context: TScriptContext = scripts.run(label)
	check(context != null, "the script %s runs" % label)
	for i: int in 4:
		_tick(1)


func _walk(button: int, cells: int) -> void:
	_press(button)
	_tick(16 * cells - 1)
	_release(button)
	_tick(10)


func _press(button: int) -> void:
	Input.action_press(TPad.action(button))


func _release(button: int) -> void:
	Input.action_release(TPad.action(button))


func _tick(count: int) -> void:
	for i: int in count:
		map.tick()
		var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
		if scripts != null:
			scripts.tick()
		var line: TFollowers = TFollowers.of(map)
		if line != null:
			line.update()


func _player() -> TesseraPlayer:
	return map.get_node("Player") as TesseraPlayer


func _event_of(node: TesseraActor) -> TesseraEvent:
	for child: Node in node.get_children():
		if child is TesseraEvent:
			return child as TesseraEvent
	return null


func _pokemon(species: String, shiny: bool, gender: String) -> TPokemon:
	var pokemon: TPokemon = TPokemon.create(species, 20)
	pokemon.shiny = shiny
	pokemon.gender = gender
	pokemon.hp = pokemon.max_hp()
	return pokemon


func _open(path: String, props: TMapProperties = null) -> void:
	await _close()
	map = _make_map(path, props)
	root.add_child(map)
	await process_frame


func _close() -> void:
	if map != null and is_instance_valid(map):
		root.remove_child(map)
		map.queue_free()
		map = null
		await process_frame


func _make_map(path: String, props: TMapProperties = null) -> TesseraMap:
	var tiles: TileSet = TileSet.new()
	tiles.tile_size = Vector2i(16, 16)
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(0, "blocked")
	tiles.set_custom_data_layer_type(0, TYPE_BOOL)
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(1, "behavior")
	tiles.set_custom_data_layer_type(1, TYPE_STRING)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(Image.create(32, 16, false, Image.FORMAT_RGBA8))
	atlas.texture_region_size = Vector2i(16, 16)
	tiles.add_source(atlas, 0)
	atlas.create_tile(Vector2i(0, 0))
	atlas.create_tile(Vector2i(1, 0))
	atlas.get_tile_data(Vector2i(1, 0), 0).set_custom_data("behavior", "water")
	var made: TesseraMap = TesseraMap.new()
	made.name = &"Map"
	made.scene_file_path = path
	made.auto_tick = false
	made.properties = props if props != null else TBw2MapProperties.new()
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tiles
	made.add_child(ground)
	for y: int in 8:
		for x: int in 16:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0) if x == WATER_X else Vector2i(0, 0))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.camera_follow = false
	player.menu_on_action = false
	player.facing = TDir.RIGHT
	player.position = Vector2(2 * 16 + 8, 3 * 16 + 16)
	made.add_child(player)
	var ally: TesseraActor = TesseraActor.new()
	ally.name = &"Ally"
	ally.sheet = load(ALLY_SHEET) as Texture2D
	ally.position = Vector2(7 * 16 + 8, 6 * 16 + 16)
	made.add_child(ally)
	var event: TesseraEvent = TesseraEvent.new()
	event.name = &"Event"
	event.local_id = 2
	event.script_label = "Followers_Ally"
	ally.add_child(event)
	var scripts: TesseraMapScripts = TesseraMapScripts.new()
	scripts.name = &"Scripts"
	scripts.script_file = SCRIPT
	made.add_child(scripts)
	return made
