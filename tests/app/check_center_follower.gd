extends SceneTree
## In a project made from the Pokémon template: the first Pokémon fainted, so the second follows;
## healing at Oldale's Pokémon Center takes the follower in while the machine runs, and gives the
## first one back behind the player. Then talks to it (HGSS balloon).
## godot --fixed-fps 60 --path <project> --resolution 1280x720 -s res://tools/check_center_follower.gd -- <out dir>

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
	TParty.current().at(0).hp = 0
	TParty.current().at(1).status = "psn"
	TParty.current().changed.emit()
	TMapTravel.connection = {"map": "res://maps/oldale_town_pokemon_center_1f.tscn", "cell": Vector2i(7, 4), "facing": TDir.UP}
	change_scene_to_file("res://maps/oldale_town_pokemon_center_1f.tscn")
	await _wait(60)
	var map: TesseraMap = current_scene as TesseraMap
	_report(map, "before")
	_shot("1_before")
	var nurse: TesseraActor = map.find_child("Nurse", true, false) as TesseraActor
	TScript.run(map, "res://maps/oldale_town_pokemon_center_1f.pks", "PokemonCenter_Nurse", nurse)
	var during: bool = false
	for i: int in 2400:
		await process_frame
		var machine: TBw2HealMachine = map.find_child("HealMachine", true, false) as TBw2HealMachine
		if machine != null and machine.balls == 2 and not during:
			during = true
			_report(map, "during")
			_shot("2_during")
		if TMessage.is_open() and i % 10 == 0:
			_press(TPad.A)
		if during and not TesseraMapScripts.of(map).is_running():
			break
	await _wait(20)
	_report(map, "after")
	_shot("3_after")
	var player: TesseraPlayer = map.get_players()[0]
	map.world.face(player.actor, TDir.DOWN)
	await _wait(5)
	_press(TPad.A)
	for i: int in 50:
		await process_frame
	_shot("4_talk")
	for i: int in 200:
		await process_frame
		if TMessage.is_open():
			_shot("5_talk_message")
			break
	quit()


func _report(map: TesseraMap, when: String) -> void:
	var line: TFollowers = TFollowers.of(map)
	var player: TesseraPlayer = map.get_players()[0]
	var parts: PackedStringArray = PackedStringArray()
	if line != null:
		for node: TesseraActor in line.chain():
			var key: Variant = line.key_of(node)
			parts.append("%s%s vis=%s" % [(key as TPokemon).species if key is TPokemon else "?", node.actor.cell, node.visible])
	print("FOLLOW %s player%s %s" % [when, player.actor.cell, " ".join(parts)])


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame


func _shot(shot_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))


func _press(button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(button)
	release.pressed = false
	Input.parse_input_event.call_deferred(release)
