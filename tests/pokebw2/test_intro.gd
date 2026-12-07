extends TTest

const FALLBACK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/littleroot_town.tscn"


func run() -> void:
	time_limit = 240.0
	TGameBoot.ensure()
	TSave.new_game()
	check(TGameScreens.has(TBw2IntroScreen.SCREEN_ID), "intro: the screen is registered")
	var intro: TBw2IntroScreen = TGameScreens.open(get_root().get_tree(), TBw2IntroScreen.SCREEN_ID) as TBw2IntroScreen
	intro.start_map = "res://no/such_map.tscn"
	intro.fallback_map = FALLBACK_MAP
	check_eq(intro.start_map_path(), intro.fallback_map, "intro: a start map the game lacks gives way to the fallback map")
	intro.fallback_map = ""
	check_eq(intro.start_map_path(), "", "intro: with neither map New Game stays where it is")
	intro.start_map = ""
	await process_frame
	check(TTouchControls.hidden_by.has(TBw2IntroScreen.HIDES_PAD), "intro: the on-screen pad hides during the intro")
	var saw_pokemon: bool = false
	var saw_throw: bool = false
	for i: int in 12000:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		if top == null:
			break
		saw_pokemon = saw_pokemon or intro._pokemon_alpha >= 1.0
		saw_throw = saw_throw or intro.professor.animation == 2
		if top.screen_id == &"gender_select":
			top.close("girl")
		elif top.screen_id == &"name_input":
			top.close("Rosa")
		elif TMessage.is_open() and i % 6 == 0:
			_press()
	check(saw_throw and saw_pokemon, "intro: she throws the Poké Ball and Cinccino comes out")
	check_eq(TSave.state().get_var(&"player_gender"), 1, "intro: a girl is player_gender 1")
	check_eq(TSave.state().player_name, "Rosa", "intro: the name")
	check(not TGameScreens.any_open(), "intro: it closes at the end")
	check_eq(TBw2PlayerLook.swapped(load("res://templates/pokebw2/assets/bw2/characters/nate.png")).resource_path.get_file(), "rosa.png", "look: a girl's sheets are Rosa's")
	await process_frame
	check(not TTouchControls.hidden_by.has(TBw2IntroScreen.HIDES_PAD), "intro: the pad comes back after it")


func _press() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.A)
	release.pressed = false
	Input.parse_input_event(release)
