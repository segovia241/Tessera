extends TTest
## Saving while surfing and continuing, as B2W2 (`PlayerState.exState` saved in `SaveLocation`,
## `FieldPlayerGrid_Create` puts the player back in the surf form with the Pokémon under him): on
## Route 104 Nate surfs with two Pokémon following, saves, and Continue puts him back on the same
## water cell surfing (surf sheet, Pokémon, bobbing), his followers hidden, and he can swim and land
## with them coming out. A save made on land, or an old save without the field, continues on foot.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const SHORE: Vector2i = Vector2i(20, 8)
const WATER: Vector2i = Vector2i(20, 9)


func run() -> void:
	time_limit = 120.0
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/continue_surfing")
	TSettings.user_path = cache.path_join("settings.cfg")
	TSave.directory = cache.path_join("saves")
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	var party: TParty = TParty.current()
	party.clear()
	for species: String in ["Pikachu", "Tepig"]:
		var pokemon: TPokemon = TPokemon.create(species, 30)
		pokemon.hp = pokemon.max_hp()
		party.add(pokemon)
	party.at(1).learn_move("surf", 0)
	TBw2Followers.set_count(2)
	var map: TesseraMap = await _open_route()
	if map == null:
		return
	var nate: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(nate.actor, WATER, TDir.LEFT)
	nate.actor.swimming = true
	nate.sync_view()
	await _frames(5)
	check(nate.is_surfing() and _followers_hidden(map), "before: Nate surfs, his followers hidden")
	check_eq(TSave.save_game(map), OK, "save while surfing")
	check(TSave.state().swimming, "the surfing state is recorded")
	check(bool(TSave.slot_info(0).get("sections", {}).has(TGameState.ID)), "the slot has the state section")
	nate.actor.swimming = false
	map.world.place_actor(nate.actor, SHORE, TDir.DOWN)
	await _frames(2)
	TSave.new_game()
	check_eq(TSave.continue_game(self), OK, "continue")
	map = await _wait_map()
	if map == null:
		return
	nate = map.get_players()[0]
	check_eq(nate.actor.cell, WATER, "continue: on the saved water cell")
	check_eq(nate.actor.facing, TDir.LEFT, "continue: facing the saved way")
	check(nate.actor.swimming and nate.is_surfing() and nate.is_riding(), "continue: surfing again")
	var sheet: Texture2D = nate.resolved_surf_sheet()
	check(sheet != null and sheet.resource_path.ends_with("nate_surf.png"), "continue: in the surf form")
	check(nate.is_surf_mount_shown(), "continue: on the Pokémon")
	var bobs: Dictionary[int, bool] = {}
	for i: int in 40:
		bobs[nate.surf_bob_pixels()] = true
		await physics_frame
	check(bobs.size() > 1, "continue: bobbing with the Pokémon")
	check(_followers_hidden(map), "continue: the followers stay hidden on the water")
	map.world.try_step(nate.actor, TDir.DOWN, TMotion.FAST)
	await _until(func() -> bool: return not nate.actor.is_moving())
	map.world.try_step(nate.actor, TDir.UP, TMotion.FAST)
	await _until(func() -> bool: return not nate.actor.is_moving())
	check(nate.actor.swimming and nate.actor.cell == WATER, "continue: swims")
	map.world.try_step(nate.actor, TDir.UP, TMotion.HOP)
	await _until(func() -> bool: return not nate.actor.is_moving())
	await _frames(4)
	check(not nate.actor.swimming and nate.actor.cell == SHORE and not nate.is_surfing(), "continue: lands on the shore")
	check(not _followers_hidden(map) and TFollowers.of(map).extras.size() == 2, "continue: the followers come out on land")
	check_eq(TSave.save_game(map), OK, "save on land")
	check(not TSave.state().swimming, "on land nothing says surfing")
	TSave.new_game()
	TSave.continue_game(self)
	map = await _wait_map()
	if map == null:
		return
	nate = map.get_players()[0]
	check(nate.actor.cell == SHORE and not nate.actor.swimming and not nate.is_surfing(), "continue from land: on foot")
	var state: TGameState = TGameState.new()
	var old: Dictionary = state.write()
	old.erase("swimming")
	old["cell"] = WATER
	state.read(old)
	check(not state.swimming, "an old save without the field reads as on foot")
	state.read({"swimming": "yes"})
	check(not state.swimming, "a damaged field reads as on foot")
	TSave.delete_slot(0)
	TParty.current().clear()


func _followers_hidden(map: TesseraMap) -> bool:
	var line: TFollowers = TFollowers.of(map)
	if line == null:
		return true
	for node: TesseraActor in line.chain():
		if node.visible:
			return false
	return true


func _open_route() -> TesseraMap:
	change_scene_to_file(ROUTE_104)
	return await _wait_map()


func _wait_map() -> TesseraMap:
	await _frames(40)
	var map: TesseraMap = current_scene as TesseraMap
	check(map != null, "Route 104 loads")
	TGameScreens.close_all()
	await _frames(2)
	return map


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _until(condition: Callable, limit: int = 600) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames
