extends SceneTree
## In a project made from the Pokémon template: heals at Oldale's Pokémon Center (shots of the balls
## on the machine and the monitor), then loses a wild battle and checks the player wakes up there.
## godot --fixed-fps 60 --path <project> --resolution 1280x720 -s res://tools/check_center.gd -- <out dir>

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
	for species: String in ["Tepig", "Pikachu", "Eevee"]:
		var pokemon: TPokemon = TPokemon.create(species, 8)
		pokemon.hp = 3
		TParty.current().add(pokemon)
	TMapTravel.connection = {"map": "res://maps/oldale_town_pokemon_center_1f.tscn", "cell": Vector2i(7, 4), "facing": TDir.UP}
	change_scene_to_file("res://maps/oldale_town_pokemon_center_1f.tscn")
	await _wait(60)
	var map: TesseraMap = current_scene as TesseraMap
	var nurse: TesseraActor = map.find_child("Nurse", true, false) as TesseraActor
	TScript.run(map, "res://maps/oldale_town_pokemon_center_1f.pks", "PokemonCenter_Nurse", nurse)
	var shots: Array[String] = []
	for i: int in 2400:
		await process_frame
		var machine: TBw2HealMachine = map.find_child("HealMachine", true, false) as TBw2HealMachine
		if machine != null and machine.balls == 2 and not shots.has("1_balls"):
			_shot("1_balls")
			shots.append("1_balls")
		if machine != null and machine.flashing and not shots.has("2_monitor"):
			await _wait(20)
			_shot("2_monitor")
			shots.append("2_monitor")
		if TMessage.is_open() and i % 10 == 0:
			_press()
		if shots.size() == 2 and not TesseraMapScripts.of(map).is_running():
			break
	var healed: bool = true
	for pokemon: TPokemon in TParty.current().members:
		healed = healed and pokemon.hp == pokemon.max_hp()
	print("CENTER healed=", healed, " respawn=", TBw2HealPoint.map_path().get_file(), " ", TBw2HealPoint.cell())
	var lead: TPokemon = TParty.current().at(0)
	TParty.current().clear()
	TParty.current().add(lead)
	lead.hp = 1
	var foe: TPokemon = TPokemon.create("Zigzagoon", 40)
	var player: TesseraPlayer = map.get_players()[0]
	TMapTravel.connection = {}
	change_scene_to_file("res://maps/route_101.tscn")
	await _wait(40)
	var battle: TBw2WildBattle = TBw2WildBattle.start(current_scene as TesseraMap, (current_scene as TesseraMap).get_players()[0], [foe] as Array[TPokemon], {"speed": 0.0})
	battle.interactive = false
	for i: int in 6000:
		await process_frame
		if not battle.outcome.is_empty():
			break
		if battle.scene != null and battle.scene.request != null and battle.scene.command_menu.visible:
			battle.scene.command_menu.fight_button.pressed.emit()
			battle.scene.move_menu.move_chosen.emit(0, "")
	await _wait(60)
	var players: Array[TesseraPlayer] = (current_scene as TesseraMap).get_players() if current_scene is TesseraMap else []
	print("CENTER outcome=", battle.outcome, " map=", current_scene.scene_file_path.get_file(), " cell=", players[0].actor.cell if not players.is_empty() else Vector2i(-9, -9))
	_shot("3_after_blackout")
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame


func _shot(shot_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))


func _press() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.A)
	release.pressed = false
	Input.parse_input_event(release)
