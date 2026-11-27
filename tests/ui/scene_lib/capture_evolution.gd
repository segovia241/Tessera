extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_evolution.gd -- <output folder>

const MAP: String = "res://app/modules/pokebw2/demo/maps/test_map.tscn"

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/evolution_shots")
	DirAccess.make_dir_recursive_absolute(_out)
	TGameBoot.ensure()
	TSave.new_game()
	change_scene_to_file(MAP)
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	var mon: TPokemon = TPokemon.create("Snivy", 17)
	_drive(mon)
	await TBw2EvolutionScreen.play(self, mon, "Servine")
	quit()


func _drive(mon: TPokemon) -> void:
	var shots: int = 0
	for i: int in 3000:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		if top is TBw2EvolutionScreen and (top as TBw2EvolutionScreen)._animating and shots == 0:
			for j: int in 90:
				await process_frame
			_shot("evolution_flash")
			shots = 1
		elif TMessage.is_open():
			for j: int in 40:
				await process_frame
			if shots == 0:
				_shot("evolution_start")
			elif mon.species == "Servine" and shots == 1:
				_shot("evolution_done")
				shots = 2
			_press()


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
