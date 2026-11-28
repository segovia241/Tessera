extends SceneTree
## In a project made from the Pokémon template: faces the PC of Oldale's Pokémon Center, presses A
## and checks the storage screen opens and closes back to the map (shots of the PC and the boxes).
## godot --fixed-fps 60 --path <project> --resolution 1280x720 -s res://tools/check_pc.gd -- <out dir>

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	TGameBoot.ensure()
	TSave.new_game()
	TSave.state().player_name = "Nate"
	TParty.current().clear()
	for species: String in ["Tepig", "Pikachu"]:
		TParty.current().add(TPokemon.create(species, 8))
	TPokemonBoxes.shared().reset()
	TPokemonBoxes.shared().deposit(TPokemon.create("Eevee", 5))
	TMapTravel.connection = {"map": "res://maps/oldale_town_pokemon_center_1f.tscn", "cell": Vector2i(10, 2), "facing": TDir.UP}
	change_scene_to_file("res://maps/oldale_town_pokemon_center_1f.tscn")
	await _wait(60)
	var map: TesseraMap = current_scene as TesseraMap
	_shot("pc_0_facing")
	_button(TPad.A)
	var opened: bool = false
	for i: int in 900:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		if top is TBoxScreen:
			opened = true
			await _wait(20)
			_shot("pc_2_boxes")
			break
		if TMessage.is_open() and i % 15 == 0:
			if i < 30:
				_shot("pc_1_message")
			_button(TPad.A)
	await _wait(5)
	_button(TPad.B)
	await _wait(40)
	var running: bool = TesseraMapScripts.of(map).is_running()
	print("PC opened=", opened, " closed=", TGameScreens.top() == null, " script_running=", running)
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame


func _shot(shot_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))


func _button(button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await process_frame
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(button)
	release.pressed = false
	Input.parse_input_event(release)
