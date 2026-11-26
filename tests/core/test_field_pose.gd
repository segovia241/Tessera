extends TTest
## Field poses and the picture over the head (`TPose`, `TFieldPose`, `TesseraActor.set_pose_frame`
## and `show_overhead`): frames played on ticks and held, lifts, the end, the sheet beside the
## character's sheet, the item pose of `finditem` and `giveitem` (it ends once the text is printed,
## not on the water), and the script commands `playerpose`, `itemuseanim` and `playerposeend`.

const PATH: String = "res://tests/field_pose.pks"

var map: TesseraMap = null
var runner: TesseraMapScripts = null
var player: TesseraPlayer = null
var strip: ImageTexture = null
var icon: ImageTexture = null


func run() -> void:
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/field_pose/settings.cfg")
	TSave.directory = OS.get_environment("HOME").path_join(".cache/tessera_tests/field_pose/saves")
	TGameBoot.ensure()
	TMessage.set_style(null)
	TSettings.set_value(TSettings.TEXT_SPEED, 2, false)
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	strip = ImageTexture.create_from_image(Image.create(128, 32, false, Image.FORMAT_RGBA8))
	icon = ImageTexture.create_from_image(Image.create(24, 24, false, Image.FORMAT_RGBA8))
	_test_pose_data()
	map = TScriptFixtures.town("")
	root.add_child(map)
	current_scene = map
	await _frames(3)
	runner = TesseraMapScripts.of(map)
	player = TScriptFixtures.player_of(map)
	await _test_play()
	_test_overhead()
	await _test_overhead_rise()
	_test_sheet_beside()
	await _test_found_item()
	await _test_commands()
	TGameScreens.close_all()
	map.queue_free()
	await _frames(2)


func _pose(frames: PackedInt32Array, ticks: PackedInt32Array, lifts: PackedInt32Array = PackedInt32Array()) -> TPose:
	var pose: TPose = TPose.new()
	pose.sheet = strip
	pose.frames = frames
	pose.ticks = ticks
	pose.lifts = lifts
	return pose


func _test_pose_data() -> void:
	var pose: TPose = _pose(PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 4, 4, 4]))
	check_eq(pose.total_ticks(), 16, "pose: four frames of four ticks")
	check_eq(pose.lift_at(2), 0, "pose: no lifts means no lift")
	check_eq(TesseraActor.pose_frame_size(strip), Vector2i(32, 32), "pose: a strip has square frames as tall as it")
	check_eq(TesseraActor.pose_frame_size(strip, Vector2i(16, 32)), Vector2i(16, 32), "pose: an explicit frame size wins")


func _test_play() -> void:
	var pose: TPose = _pose(PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 4, 4, 4]))
	var seen: PackedInt32Array = PackedInt32Array()
	var done: Array[bool] = [false]
	_play(pose, done)
	for i: int in 20:
		seen.append(player.pose_frame() if player.is_posing() else -1)
		await physics_frame
	check(done[0], "play: returns once the last frame has stayed its ticks")
	check_eq(seen.slice(0, 13), PackedInt32Array([0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3]), "play: each frame stays its ticks (%s)" % str(seen))
	check(player.is_posing() and player.pose_frame() == 3, "play: the last frame is held")
	check(player.pose_texture() == strip, "play: drawn from the pose's sheet")
	TFieldPose.end(player)
	check(not player.is_posing(), "end: the walking frames come back")
	var lifted: TPose = _pose(PackedInt32Array([0, 1, 1, 1]), PackedInt32Array([10, 4, 2, 2]), PackedInt32Array([0, 4, 3, 0]))
	var lifts: PackedInt32Array = PackedInt32Array()
	_play(lifted, done)
	for i: int in 20:
		lifts.append(player.pose_lift())
		await physics_frame
	check_eq(lifts.slice(9, 17), PackedInt32Array([0, 4, 4, 4, 4, 3, 3, 0]), "play: the lifts follow the frames (%s)" % str(lifts))
	TFieldPose.end(player)
	check_eq(player.pose_lift(), 0, "end: no lift")
	var aborted: Array[bool] = [false]
	var result: Array[bool] = [true]
	_play_result(pose, aborted, result)
	await _frames(3)
	TFieldPose.end(player)
	await _frames(20)
	check(aborted[0] and not result[0] and not player.is_posing(), "end: a pose ended while it plays stops there")
	TFieldPose.register(&"test_pose", pose)
	check(TFieldPose.named(&"test_pose") == pose and TFieldPose.pose_names().has(&"test_pose"), "registry: a pose by name")
	check(TFieldPose.can_play(player, &"test_pose"), "registry: the player can play a pose with its own sheet")
	TFieldPose.unregister(&"test_pose")
	check(not TFieldPose.can_play(player, &"test_pose"), "registry: an unknown pose cannot play")


func _play(pose: TPose, done: Array[bool]) -> void:
	done[0] = false
	await TFieldPose.play(player, pose)
	done[0] = true


func _play_result(pose: TPose, done: Array[bool], result: Array[bool]) -> void:
	result[0] = await TFieldPose.play(player, pose)
	done[0] = true


func _test_overhead() -> void:
	TFieldPose.show_overhead(player, icon, 24, 10, 0)
	check(player.is_overhead_shown() and player.overhead_sprite().texture == icon, "overhead: the picture is shown")
	check_eq(player.overhead_sprite().position, Vector2(0, -24 - 10), "overhead: risen at once without rise ticks")
	TFieldPose.hide_overhead(player)
	check(not player.is_overhead_shown(), "overhead: hidden")


func _test_overhead_rise() -> void:
	TFieldPose.show_overhead(player, icon, 24, 10, 15)
	check_eq(player.overhead_risen(), 0, "overhead: starts low")
	var heights: PackedInt32Array = PackedInt32Array()
	for i: int in 16:
		await physics_frame
		heights.append(player.overhead_risen())
	check(heights[0] > 0 and heights[0] < 10 and heights[14] == 10 and heights[15] == 10, "overhead: rises in 15 ticks (%s)" % str(heights))
	var rising: bool = true
	for i: int in range(1, heights.size()):
		rising = rising and heights[i] >= heights[i - 1]
	check(rising, "overhead: never goes down while it rises")
	TFieldPose.hide_overhead(player)


func _test_sheet_beside() -> void:
	var sheet: ImageTexture = ImageTexture.create_from_image(Image.create(96, 128, false, Image.FORMAT_RGBA8))
	check(TFieldPose.sheet_beside(sheet, "_field_move") == null, "sheet: a sheet that is no file has none beside it")
	sheet.resource_path = "res://tests/fixtures/no_such_sheet.png"
	check(TFieldPose.sheet_beside(sheet, "_field_move") == null, "sheet: none beside when the file is missing")
	var pose: TPose = TPose.new()
	pose.suffix = "_no_such_pose"
	pose.frames = PackedInt32Array([0])
	check(TFieldPose.sheet_for(player, pose) == null, "sheet: a pose without a sheet of its own looks beside the character's")


func _item(id: StringName, item_name: String) -> TItem:
	var item: TItem = TItem.new()
	item.id = id
	item.name = item_name
	item.pocket = TItems.POCKET_ITEMS
	item.icon = icon
	TItems.register(item)
	return item


func _test_found_item() -> void:
	_item(&"test_pose_berry", "Berry")
	var item_pose: TPose = _pose(PackedInt32Array([0, 1, 1, 1]), PackedInt32Array([10, 4, 2, 2]), PackedInt32Array([0, 4, 3, 0]))
	TFieldPose.register(TFieldPose.ITEM_USE, item_pose)
	var context: TScriptContext = _start("finditem(ITEM_TEST_POSE_BERRY)\nsetvar(VAR_TEMP_3, 1)")
	await _frames(1)
	check(player.is_posing() and player.pose_frame() == 0, "finditem: the player holds the item up at once")
	check(player.is_overhead_shown() and player.overhead_sprite().texture == icon, "finditem: with its icon over the head")
	await _until(func() -> bool: return not TFieldPose.is_item_starting(player))
	await _until(_printed)
	await _frames(2)
	check(not player.is_posing() and not player.is_overhead_shown(), "finditem: the pose ends once the text is printed and the pose played")
	check(TMessage.is_open() and TScript.get_var("VAR_TEMP_3") == 0, "finditem: the message still waits")
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	context = _start("giveitem(ITEM_TEST_POSE_BERRY)")
	await _frames(2)
	check(not player.is_posing() and TFieldPose.is_item_starting(player), "giveitem: the pose waits its delay")
	await _frames(TFieldPose.item_delay_ticks)
	check(player.is_posing(), "giveitem: then the player holds it up")
	await _until(_printed)
	await _until(func() -> bool: return not player.is_posing())
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	player.actor.swimming = true
	context = _start("finditem(ITEM_TEST_POSE_BERRY)")
	await _frames(2)
	check(not player.is_posing() and not player.is_overhead_shown(), "finditem: no pose on the water")
	await _until(_printed)
	await _press(TPad.A)
	await _until(func() -> bool: return context.done)
	player.actor.swimming = false
	await _frames(2)


func _test_commands() -> void:
	for command: String in ["playerpose", "itemuseanim", "playerposeend"]:
		check(TScript.has_command(command) and not TScript.is_stub(command), "commands: %s is registered" % command)
	var hm: TPose = _pose(PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([4, 4, 4, 4]))
	TFieldPose.register(TFieldPose.FIELD_MOVE, hm)
	var context: TScriptContext = _start("playerpose(field_move)\nsetvar(VAR_TEMP_4, 1)")
	await _frames(1)
	check(player.is_posing() and TScript.get_var("VAR_TEMP_4") == 0, "playerpose: the script waits while the pose plays")
	var waited: int = await _until(func() -> bool: return context.done)
	check(waited >= 14 and player.is_posing() and player.pose_frame() == 3, "playerpose: then goes on with the last frame held (%d ticks)" % waited)
	await _run("playerposeend")
	check(not player.is_posing(), "playerposeend: the walking frames are back")
	TFieldPose.item_delay_ticks = 8
	context = _start("itemuseanim(ITEM_TEST_POSE_BERRY)")
	await _until(func() -> bool: return context.done)
	check(player.is_posing() and player.pose_frame() == 1 and player.is_overhead_shown(), "itemuseanim: the item held up with its icon")
	await _run("playerposeend")
	check(not player.is_posing() and not player.is_overhead_shown(), "playerposeend: the icon goes too")
	var unknown: TScriptContext = await _run("playerpose(no_such_pose)")
	check(not unknown.error.is_empty(), "playerpose: an unknown pose is reported")


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, limit: int = 900) -> int:
	var frames: int = 0
	while frames < limit and not condition.call():
		await physics_frame
		frames += 1
	return frames


func _event(pad: int, down: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = TPad.action(pad)
	event.pressed = down
	Input.parse_input_event(event)


func _press(pad: int) -> void:
	_event(pad, true)
	await _frames(2)
	_event(pad, false)
	await _frames(2)


func _start(body: String, target: TesseraActor = null) -> TScriptContext:
	var program: TPksProgram = TPksProgram.from_source("script Main {\n%s\n}\n" % body, PATH)
	check(program.error.is_empty(), "the test script compiles (%s)" % program.error)
	return runner.run_program(program, "Main", target)


func _run(body: String) -> TScriptContext:
	var context: TScriptContext = _start(body)
	await _until(func() -> bool: return context.done and not runner.is_running())
	return context


func _printed() -> bool:
	var box: TMessageScreen = TMessage.box()
	return box != null and box.is_printed()
