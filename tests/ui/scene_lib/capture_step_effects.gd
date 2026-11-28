extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_step_effects.gd -- <output folder>

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SHEET: String = "res://templates/pokebw2/assets/emerald/step_effects/tall_grass.png"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/step_effects_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TStepEffects.file = out_dir.path_join("step_effects.json")
	var grass: TStepEffects.Effect = TStepEffects.Effect.from_dictionary({"behavior": "tall_grass", "sheet": SHEET, "frame": [16, 16], "frames": 5, "seconds": 0.1667, "front": true, "hold": true})
	var effects: Array[TStepEffects.Effect] = [grass]
	TStepEffects.write(TStepEffects.file, effects)
	TStepEffects.load_effects()
	TGameBoot.ensure()
	var map: TesseraMap = (load(MAP) as PackedScene).instantiate() as TesseraMap
	root.add_child(map)
	current_scene = map
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	var player: TesseraPlayer = map.get_players()[0]
	var target: Vector2i = Vector2i(-1, -1)
	for y: int in range(0, 40):
		for x: int in range(0, 50):
			if map.grid.behavior_at(Vector2i(x, y)) == TBehavior.TALL_GRASS and map.grid.behavior_at(Vector2i(x - 1, y)) == TBehavior.TALL_GRASS and map.grid.behavior_at(Vector2i(x, y - 1)) != TBehavior.TALL_GRASS:
				target = Vector2i(x, y)
				break
		if target.x >= 0:
			break
	map.world.place_actor(player.actor, target + Vector2i(0, -1), TDir.DOWN)
	for i: int in 10:
		await process_frame
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.DPAD_DOWN)
	press.pressed = true
	Input.parse_input_event(press)
	for i: int in 6:
		await physics_frame
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.DPAD_DOWN)
	release.pressed = false
	Input.parse_input_event(release)
	for i: int in 8:
		await physics_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join("01_rustle.png"))
	for i: int in 70:
		await physics_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join("02_standing_in_grass.png"))
	quit()
