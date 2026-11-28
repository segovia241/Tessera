extends TTest
## Surf in Pokémon projects: the module's condition (a party Pokémon that knows Surf, not an Egg,
## and the optional flag), the question and the start on an Emerald map (Route 104, water at
## elevation 1), the B2W2 mount and Nate's surf sheet, and the debug menu entry.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const SHORE: Vector2i = Vector2i(20, 8)
const WATER: Vector2i = Vector2i(20, 9)


func run() -> void:
	time_limit = 90.0
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_registration()
	_test_condition()
	await _test_on_route()


func _test_registration() -> void:
	check(TSurf.asker().is_valid(), "boot: the module answers interact facing water")
	check(TesseraActor.default_surf_mount != null and TesseraActor.default_surf_mount.resource_path == TBw2Surf.MOUNT, "boot: characters ride the module's Pokémon")
	check(TDebugMenu.entry(TBw2Debug.SURF) != null, "boot: the debug menu has the Surf entry")


func _surfing_pokemon(species: String, egg: bool = false) -> TPokemon:
	var pokemon: TPokemon = TPokemon.create(species, 30)
	pokemon.learn_move("surf", 0)
	pokemon.egg = egg
	return pokemon


func _test_condition() -> void:
	var party: TParty = TParty.new()
	party.add(TPokemon.create("Pikachu", 10))
	check(TBw2Surf.surfer(party) == null, "condition: nobody knows Surf")
	check(not TBw2Surf.allowed(party), "condition: not allowed without Surf")
	party.add(_surfing_pokemon("Marill", true))
	check(TBw2Surf.surfer(party) == null, "condition: an Egg does not count")
	var oshawott: TPokemon = _surfing_pokemon("Oshawott")
	party.add(oshawott)
	party.add(_surfing_pokemon("Lapras"))
	check(TBw2Surf.surfer(party) == oshawott, "condition: the first Pokémon that knows Surf")
	check(TBw2Surf.allowed(party), "condition: allowed, B2W2 asks for no badge")
	TBw2Surf.required_flag = "FLAG_TEST_SURF"
	check(not TBw2Surf.allowed(party), "condition: a required flag that is not set forbids it")
	TSave.state().set_flag(&"FLAG_TEST_SURF")
	check(TBw2Surf.allowed(party), "condition: allowed once the flag is set")
	TBw2Surf.required_flag = ""


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _answer(yes: bool, limit: int = 600) -> Vector2i:
	var questions: int = 0
	var pages: int = 0
	var frames: int = 0
	var idle: int = 0
	while frames < limit and idle < 10:
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		if box != null:
			idle = 0
			if box.is_choosing() and box.text.is_finished():
				questions += 1
				box._action(&"interact" if yes else &"cancel")
			elif box.text.is_finished() or box.text.is_prompting():
				pages += 1
				box.press()
		else:
			idle += 1
		await physics_frame
		frames += 1
	return Vector2i(questions, pages)


func _test_on_route() -> void:
	change_scene_to_file(ROUTE_104)
	await _frames(10)
	var map: TesseraMap = current_scene as TesseraMap
	check(map != null, "route: Route 104 loads")
	if map == null:
		return
	await _frames(30)
	TGameScreens.close_all()
	var player: TesseraPlayer = map.get_players()[0]
	var actor: TActor = player.actor
	map.world.place_actor(actor, SHORE, TDir.DOWN)
	check(TSurf.faces_water(map.world, actor), "route: the shore of Route 104 faces surfable water")
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Pikachu", 10))
	check(TSurf.on_interact(player), "route: interact facing water reaches the module")
	await _frames(5)
	check(not TMessage.is_open() and not actor.swimming, "route: without Surf nothing is asked")
	TParty.current().add(_surfing_pokemon("Oshawott"))
	TSurf.on_interact(player)
	check(tr(TBw2Surf.KEY_ASK).contains("deep blue"), "route: the question of B2W2")
	var refused: Vector2i = await _answer(false)
	check_eq(refused.x, 1, "route: the question is asked")
	await _frames(20)
	check(not actor.swimming and actor.cell == SHORE, "route: No keeps the player on land")
	check(not player.player_controller.is_locked(), "route: No unlocks the player")
	TSurf.on_interact(player)
	var accepted: Vector2i = await _answer(true)
	check(accepted.x == 1 and accepted.y >= 1, "route: Yes, then the message of who used Surf (%s)" % str(accepted))
	check_eq(tr(TBw2Surf.KEY_USED).format({"pokemon": "Oshawott"}), "Oshawott used Surf!", "route: the used Surf text")
	var surfed: bool = false
	for i: int in 400:
		if actor.swimming and not actor.is_moving():
			surfed = true
			break
		await physics_frame
	check(surfed and actor.cell == WATER, "route: the player hops onto the water (%s)" % str(actor.cell))
	check(player.is_surfing() and player.is_riding(), "route: the player surfs")
	var surf_sheet: Texture2D = player.resolved_surf_sheet()
	check(surf_sheet != null and surf_sheet.resource_path.ends_with("nate_surf.png"), "route: Nate wears his surf sheet")
	check(player.is_surf_mount_shown(), "route: on the Pokémon")
	await _frames(3)
	check(not player.player_controller.is_locked(), "route: free to move")
	check_eq(TBw2Debug.surf_status(), TDebugBuiltin.on_off(true), "debug: the entry shows Surf on")
	TBw2Debug.toggle_surf()
	check(not actor.swimming and not map.grid.is_water(actor.cell), "debug: toggling lands the player")
	TBw2Debug.toggle_surf()
	check(actor.swimming and map.grid.is_water(actor.cell), "debug: toggling again puts the player on the water")
	TBw2Debug.toggle_surf()
	TParty.current().clear()
