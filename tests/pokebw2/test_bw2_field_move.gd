extends TTest
## Field move and item animations of the Pokémon module (`TBw2FieldMove`, `TBw2FieldMoveCutIn`):
## the poses and Nate's and Rosa's sheets, the cut-in's phases tick by tick (white fade out and in,
## the Pokémon, the cry tick, gone at once), the order of the Surf start on Route 104 (message, pose,
## cut-in, walking frames, the Pokémon on the water, the hop), the script commands `fieldmoveanim`,
## `playhmcutineffect` / `PlayHMCutInEffect` and `finditem` holding a Potion up as Nate.

const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"
const SHORE: Vector2i = Vector2i(20, 8)
const WATER: Vector2i = Vector2i(20, 9)
const ROSA: String = "res://templates/pokebw2/assets/bw2/characters/rosa.png"
const PATH: String = "res://tests/field_move.pks"

var map: TesseraMap = null


func run() -> void:
	time_limit = 120.0
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/field_move/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	_test_registration()
	change_scene_to_file(ROUTE_104)
	await _frames(40)
	map = current_scene as TesseraMap
	check(map != null, "route: Route 104 loads")
	if map == null:
		return
	TGameScreens.close_all()
	var player: TesseraPlayer = map.get_players()[0]
	_test_sheets(player)
	await _test_cut_in()
	await _test_surf_order(player)
	await _test_commands(player)
	await _test_found_item(player)
	TParty.current().clear()


func _test_registration() -> void:
	check(TFieldPose.named(TFieldPose.FIELD_MOVE) != null and TFieldPose.named(TFieldPose.ITEM_USE) != null, "boot: the module registers both poses")
	check_eq(TFieldPose.named(TFieldPose.FIELD_MOVE).total_ticks(), 16, "pose: the HM pose is four faces of two field frames")
	check_eq(TFieldPose.named(TFieldPose.ITEM_USE).total_ticks(), 18, "pose: the item pose is B2W2's nine field frames")
	check_eq(TGameScreens.scene_path(TBw2FieldMove.SCREEN_ID), TBw2FieldMove.SCENE, "boot: the cut-in is a registered screen")
	for command: String in ["fieldmoveanim", "playhmcutineffect", "PlayHMCutInEffect"]:
		check(TScript.has_command(command) and not TScript.is_stub(command), "boot: %s is registered" % command)


func _test_sheets(player: TesseraPlayer) -> void:
	var hm: Texture2D = TFieldPose.sheet_for(player, TFieldPose.named(TFieldPose.FIELD_MOVE))
	check(hm != null and hm.resource_path.ends_with("nate_field_move.png"), "sheets: Nate's HM pose is beside his sheet")
	var item: Texture2D = TFieldPose.sheet_for(player, TFieldPose.named(TFieldPose.ITEM_USE))
	check(item != null and item.resource_path.ends_with("nate_item_use.png") and item.get_width() == 64, "sheets: Nate's item pose, two frames")
	var rosa: TesseraActor = TesseraActor.new()
	rosa.sheet = load(ROSA) as Texture2D
	var rosa_hm: Texture2D = TFieldPose.sheet_for(rosa, TFieldPose.named(TFieldPose.FIELD_MOVE))
	check(rosa_hm != null and rosa_hm.resource_path.ends_with("rosa_field_move.png") and rosa_hm.get_width() == 128, "sheets: Rosa's HM pose, four frames")
	rosa.free()


func _test_cut_in() -> void:
	var pokemon: TPokemon = TPokemon.create("Oshawott", 20)
	var node: TBw2FieldMoveCutIn = TBw2FieldMove.show_cut_in(self, pokemon)
	check(node != null and TBw2FieldMove.cut_in() == node, "cut-in: shown over the map")
	if node == null:
		return
	check(node.get_parent() == TMapOverlay.viewport(self, TMapOverlay.FIELD_EFFECT_LAYER), "cut-in: on the field effect overlay")
	check_eq(node.picture.species, "Oshawott", "cut-in: the Pokémon's picture")
	check(node.picture.kind == TPokemonPicture.Kind.FRONT, "cut-in: its front sprite")
	var phases: Array[int] = []
	var cry_at: int = -1
	var white: Array[float] = []
	var finished: Array[bool] = [false]
	node.finished.connect(func() -> void: finished[0] = true)
	var total: int = node.total_ticks()
	var ticks: int = 0
	while not finished[0] and ticks < 300:
		phases.append(node.phase)
		white.append(node.flash.color.a if node.flash.visible else 0.0)
		if cry_at < 0 and node.cry_played:
			cry_at = ticks
		await physics_frame
		ticks += 1
	check(finished[0], "cut-in: it ends")
	check_eq(ticks, total, "cut-in: it lasts %d ticks" % total)
	check_eq(_runs(phases), "1x8 2x8 3x15 4x54 5x15", "cut-in: white out, white in, enter, hold, leave")
	check(white[7] > 0.8 and white[8] >= 0.99 and white[15] < 0.2, "cut-in: the screen goes white and back (%s)" % str(white.slice(0, 17)))
	check_eq(cry_at, 8 + 8 + 10, "cut-in: the cry on the fifth field frame after the fade in")
	await _frames(2)
	check(not is_instance_valid(node) and TBw2FieldMove.cut_in() == null, "cut-in: gone at once, no fade")


func _runs(values: Array[int]) -> String:
	var out: PackedStringArray = PackedStringArray()
	var count: int = 0
	for i: int in values.size():
		count += 1
		if i == values.size() - 1 or values[i + 1] != values[i]:
			out.append("%dx%d" % [values[i], count])
			count = 0
	return " ".join(out)


func _answer_and_record(player: TesseraPlayer, events: PackedStringArray) -> void:
	var asked: bool = false
	for tick: int in 900:
		var box: TMessageScreen = TGameScreens.top() as TMessageScreen
		if box != null:
			if box.is_choosing() and box.text.is_finished() and not asked:
				asked = true
				box._action(&"interact")
			elif box.text.is_finished() or box.text.is_prompting():
				box.press()
		var state: String = "message" if TMessage.is_open() else ""
		if player.is_posing():
			state = "pose%d" % player.pose_frame()
		if TBw2FieldMove.cut_in() != null:
			state += "+cutin%d" % TBw2FieldMove.cut_in().phase
		if player.is_surf_mount_shown() and not player.actor.swimming:
			state = "mount" if not player.is_posing() else "mount+pose"
		if player.actor.is_moving() and player.actor.motion == TMotion.HOP:
			state = "hop"
		if player.actor.swimming and not player.actor.is_moving():
			state = "surfing"
		if state.is_empty():
			state = "idle"
		if events.is_empty() or events[events.size() - 1].get_slice(":", 0) != state:
			events.append("%s:%d" % [state, tick])
		if state == "surfing":
			return
		await physics_frame


func _test_surf_order(player: TesseraPlayer) -> void:
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Pikachu", 10))
	var oshawott: TPokemon = TPokemon.create("Oshawott", 30)
	oshawott.learn_move("surf", 0)
	TParty.current().add(oshawott)
	map.world.place_actor(player.actor, SHORE, TDir.DOWN)
	await _frames(2)
	TSurf.on_interact(player)
	var events: PackedStringArray = PackedStringArray()
	await _answer_and_record(player, events)
	var states: PackedStringArray = PackedStringArray()
	var at: Dictionary[String, int] = {}
	for entry: String in events:
		states.append(entry.get_slice(":", 0))
		at[entry.get_slice(":", 0)] = int(entry.get_slice(":", 1))
	var wanted: PackedStringArray = PackedStringArray(["message", "pose0", "pose1", "pose2", "pose3", "pose3+cutin1", "pose3+cutin2",
		"pose3+cutin3", "pose3+cutin4", "pose3+cutin5", "mount", "hop", "surfing"])
	var order: PackedStringArray = PackedStringArray()
	for state: String in states:
		if wanted.has(state):
			order.append(state)
	check_eq(", ".join(order), ", ".join(wanted), "surf: message, HM pose, cut-in, the Pokémon on the water, the hop (%s)" % ", ".join(events))
	if at.has("pose0") and at.has("pose3") and at.has("pose3+cutin1"):
		check_eq(at["pose3"] - at["pose0"], 12, "surf: each face of the pose stays two field frames")
		check_eq(at["pose3+cutin1"] - at["pose3"], 4, "surf: the cut-in starts when the pose is over")
	if at.has("mount") and at.has("hop"):
		check_eq(at["hop"] - at["mount"], TSurf.WAIT_TICKS, "surf: the Pokémon waits 15 ticks before the hop")
	check(player.actor.swimming and player.actor.cell == WATER and not player.is_posing(), "surf: surfing on the walking sheet's surf form")
	await _frames(3)
	TSurf.place_on_land(player)
	map.world.place_actor(player.actor, SHORE, TDir.DOWN)
	await _frames(2)


func _test_commands(player: TesseraPlayer) -> void:
	var runner: TesseraMapScripts = TesseraMapScripts.of(map, true)
	var program: TPksProgram = TPksProgram.from_source("script Main {\nfieldmoveanim(1)\nsetvar(VAR_TEMP_5, 1)\n}\n", PATH)
	check(program.error.is_empty(), "commands: fieldmoveanim compiles (%s)" % program.error)
	var context: TScriptContext = runner.run_program(program, "Main")
	await _frames(2)
	check(player.is_posing() and TScript.get_var("VAR_TEMP_5") == 0, "fieldmoveanim: the pose plays and the script waits")
	var cut: bool = false
	for i: int in 300:
		cut = cut or (TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().species == "Oshawott")
		if context.done:
			break
		await physics_frame
	check(cut and context.done and TScript.get_var("VAR_TEMP_5") == 1, "fieldmoveanim: the cut-in with party slot 1, then the script goes on")
	check(not player.is_posing(), "fieldmoveanim: the walking frames are back")
	program = TPksProgram.from_source("script Main {\nPlayHMCutInEffect(0)\n}\n", PATH)
	context = runner.run_program(program, "Main")
	await _frames(2)
	check(TBw2FieldMove.cut_in() != null and TBw2FieldMove.cut_in().species == "Pikachu" and not player.is_posing(), "PlayHMCutInEffect: only the cut-in, slot 0")
	await _until(func() -> bool: return context.done)
	check(context.done and TBw2FieldMove.cut_in() == null, "PlayHMCutInEffect: the script waits for it")
	program = TPksProgram.from_source("script Main {\nplayhmcutineffect(5)\n}\n", PATH)
	context = runner.run_program(program, "Main")
	await _until(func() -> bool: return context.done)
	check(not context.error.is_empty(), "playhmcutineffect: an empty slot is reported")


func _test_found_item(player: TesseraPlayer) -> void:
	var runner: TesseraMapScripts = TesseraMapScripts.of(map, true)
	var program: TPksProgram = TPksProgram.from_source("script Main {\nfinditem(ITEM_POTION)\n}\n", PATH)
	var context: TScriptContext = runner.run_program(program, "Main")
	var lifted: int = 0
	for i: int in 12:
		await physics_frame
		lifted = maxi(lifted, player.pose_lift())
	var drawn: Texture2D = player.pose_texture()
	check(drawn != null and drawn.resource_path.ends_with("nate_item_use.png"), "finditem: Nate holds the Potion up")
	check_eq(lifted, 4, "finditem: lifted 4 pixels as B2W2's Move 154")
	var icon: Texture2D = player.overhead_sprite().texture if player.is_overhead_shown() else null
	check(icon != null and icon.resource_path.ends_with("potion.png"), "finditem: the Potion's icon over his head")
	await _until(func() -> bool: return not player.is_posing())
	for i: int in 600:
		var box: TMessageScreen = TMessage.box()
		if box != null and box.is_printed():
			box.press()
		if context.done:
			break
		await physics_frame
	check(context.done and not player.is_posing() and not player.is_overhead_shown(), "finditem: everything ends with the message")


func _frames(n: int) -> void:
	for i: int in n:
		await physics_frame


func _until(condition: Callable, limit: int = 900) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames
