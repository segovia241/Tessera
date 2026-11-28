extends SceneTree
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_evolution.gd -- <output folder>

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"

var _out: String = ""
var _taken: Dictionary = {}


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
	var mon: TPokemon = TPokemon.create("Eevee", 30)
	_drive(mon)
	await TBw2EvolutionScreen.play(self, mon, "Pikachu")
	quit()


func _drive(mon: TPokemon) -> void:
	for i: int in 6000:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		var screen: TBw2EvolutionScreen = null
		for open: TGameScreen in TGameScreens.stack():
			if open is TBw2EvolutionScreen:
				screen = open
		if screen != null:
			if screen._curtain_frame == 30:
				_shot("1_curtains")
			if screen._curtain_frame == 62:
				_shot("2_curtains_open")
			if screen._view == TBw2EvolutionScreen.View.WAIT_PIECES:
				_shot("4_white")
			if screen._view == TBw2EvolutionScreen.View.MOVE and screen._pieces.move == TBw2EvolutionPieces.Move.GATHER and screen._pieces.bits[150].state == TBw2EvolutionPieces.Piece.GATHER:
				_shot("5_gather")
			if screen._pieces.move == TBw2EvolutionPieces.Move.SPIN and screen._pieces.frame == 20:
				_shot("6_spin")
			if screen._pieces.move == TBw2EvolutionPieces.Move.SPIN and screen._pieces.frame == 150:
				_shot("7_swap")
			if screen._pieces.move == TBw2EvolutionPieces.Move.RETURN and screen._pieces.bits[200].state == TBw2EvolutionPieces.Piece.RETURN:
				_shot("8_return")
			if screen._glow_state == TBw2EvolutionScreen.Glow.HOLD:
				_shot("9_glow")
			if screen._view == TBw2EvolutionScreen.View.WAIT_CRY:
				_shot("10_revealed")
		if TMessage.is_open():
			if not _taken.has("3_message") and screen != null and screen._view == TBw2EvolutionScreen.View.WHITEN and not screen._evolving:
				for j: int in 30:
					await process_frame
				_shot("3_message")
			elif mon.species == "Pikachu" and not _taken.has("11_done"):
				for j: int in 60:
					await process_frame
				_shot("11_done")
			if i % 20 == 0:
				_press()


func _shot(shot_name: String) -> void:
	if _taken.has(shot_name):
		return
	_taken[shot_name] = true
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
