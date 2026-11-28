extends SceneTree
## Field move and item animations on Route 104, saved as PNGs (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_field_moves.gd -- <output folder>
## Nate asks to surf and says yes: `hm_pose_0.png` .. `hm_pose_3.png` (the four faces of the HM pose),
## `cutin_white.png` (the white fade), `cutin_enter.png`, `cutin_hold.png`, `cutin_leave.png` (the
## cut-in with Oshawott), `cutin_after.png` (the Pokémon on the water, before the hop). He lands and
## finds a Potion: `item_pose_0.png` (first face, the icon rising) and `item_pose_1.png` (held up,
## lifted). He surfs, saves and continues: `continue_surfing.png`. Options and saves go to a scratch
## folder.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const SHORE: Vector2i = Vector2i(20, 8)
const WATER: Vector2i = Vector2i(20, 9)
const PATH: String = "res://tests/capture_field_moves.pks"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/fieldmoves")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	var party: TParty = TParty.current()
	party.clear()
	var oshawott: TPokemon = TPokemon.create("Kyogre", 50)
	oshawott.hp = oshawott.max_hp()
	oshawott.learn_move("surf", 0)
	party.add(oshawott)
	TBw2Followers.set_count(1)
	change_scene_to_file(ROUTE_104)
	await _frames(40)
	var map: TesseraMap = current_scene as TesseraMap
	TGameScreens.close_all()
	var nate: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(nate.actor, SHORE, TDir.DOWN)
	TFollowers.of(map).place_all()
	await _physics(10)
	TSurf.on_interact(nate)
	await _answer_yes()
	for face: int in 4:
		await _until(func() -> bool: return nate.is_posing() and nate.pose_frame() == face)
		await _shot("hm_pose_%d" % face)
	await _until(func() -> bool: return TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().phase == TBw2FieldMoveCutIn.Phase.FLASH_OUT and TBw2FieldMove.cut_in().phase_tick >= 7)
	await _shot("cutin_white")
	await _until(func() -> bool: return TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().phase == TBw2FieldMoveCutIn.Phase.ENTER and TBw2FieldMove.cut_in().phase_tick >= 8)
	await _shot("cutin_enter")
	await _until(func() -> bool: return TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().phase == TBw2FieldMoveCutIn.Phase.HOLD and TBw2FieldMove.cut_in().phase_tick >= 20)
	await _shot("cutin_hold")
	await _until(func() -> bool: return TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().phase == TBw2FieldMoveCutIn.Phase.LEAVE and TBw2FieldMove.cut_in().phase_tick >= 7)
	await _shot("cutin_leave")
	await _until(func() -> bool: return nate.is_surf_mount_shown() and not nate.actor.swimming)
	await _physics(4)
	await _shot("cutin_after")
	await _until(func() -> bool: return nate.actor.swimming and not nate.actor.is_moving())
	await _physics(10)
	map.world.try_step(nate.actor, TDir.UP, TMotion.HOP)
	await _until(func() -> bool: return not nate.actor.is_moving())
	await _physics(20)
	var runner: TesseraMapScripts = TesseraMapScripts.of(map, true)
	await _physics(2)
	runner.run_program(TPksProgram.from_source("script Main {\nfinditem(ITEM_POTION)\n}\n", PATH), "Main")
	await _physics(4)
	await _shot("item_pose_0")
	await _until(func() -> bool: return nate.is_posing() and nate.pose_lift() == 4)
	await _shot("item_pose_1")
	await _until(func() -> bool: return not nate.is_posing())
	await _close_messages()
	map.world.place_actor(nate.actor, WATER, TDir.LEFT)
	nate.actor.swimming = true
	nate.sync_view()
	await _physics(10)
	TSave.save_game(map)
	TSave.new_game()
	TSave.continue_game(self)
	await _frames(40)
	TGameScreens.close_all()
	await _physics(30)
	await _shot("continue_surfing")
	TSave.delete_slot(0)
	DirAccess.remove_absolute(TSettings.user_path)
	quit()


func _answer_yes() -> void:
	var asked: bool = false
	for i: int in 600:
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		if box != null:
			if box.is_choosing() and box.text.is_finished() and not asked:
				asked = true
				box._action(&"interact")
			elif box.text.is_finished() or box.text.is_prompting():
				box.press()
		elif asked:
			return
		await physics_frame


func _close_messages() -> void:
	for i: int in 300:
		var box: TMessageScreen = TMessage.box()
		if box == null:
			return
		if box.is_printed():
			box.press()
		await physics_frame


func _until(done: Callable, limit: int = 600) -> void:
	for i: int in limit:
		if done.call():
			return
		await physics_frame


func _physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("shot ", shot_name)
