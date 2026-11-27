extends SceneTree
## Plays the template's opening in a project made from it, taking shots:
## godot --fixed-fps 60 --path <project> --resolution 1280x720 -s res://tools/check_opening.gd -- <out dir>
## Truck ride, stepping off with Mom, the house (blocked at the door, the room, Mom's TV talk), the
## lab's starter, Oldale's mart before and after the Poké Balls event.

var _out: String = ""
var _taken: Dictionary = {}
var _frame: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	TGameBoot.ensure()
	TSave.new_game()
	TSave.state().set_var(&"player_gender", 0)
	TSave.state().player_name = "Nate"
	TMessage.player_name = "Nate"
	change_scene_to_file("res://maps/inside_of_truck.tscn")
	await _wait(60)
	_shot("01_truck_black")
	await _wait(280)
	_shot("02_truck_driving")
	await _until_var(1, 1500)
	await _wait(10)
	_shot("03_truck_open")
	await _walk(TPad.DPAD_RIGHT, func() -> bool: return _map_name() == "littleroot_town", 300)
	await _wait(60)
	_shot("04_littleroot")
	await _until_message(600)
	await _wait(40)
	_shot("05_mom")
	await _until_var(3, 2400, true)
	await _until_map("littleroot_town_brendans_house_1f", 600, true)
	await _until_var(4, 2400, true)
	_shot("06_house")
	await _walk(TPad.DPAD_DOWN, func() -> bool: return TMessage.is_open(), 60)
	await _wait(30)
	_shot("07_not_yet")
	await _close_messages()
	await _script("warp(MAP_LITTLEROOT_TOWN_BRENDANS_HOUSE_2F, warp_0)")
	await _until_map("littleroot_town_brendans_house_2f", 600, true)
	await _until_var(5, 1200, true)
	_shot("08_room")
	await _script("warp(MAP_LITTLEROOT_TOWN_BRENDANS_HOUSE_1F, warp_2)")
	await _until_map("littleroot_town_brendans_house_1f", 600, true)
	await _until_message(600)
	await _wait(30)
	_shot("09_mom_tv")
	for i: int in 2400:
		var players: Array[TesseraPlayer] = (current_scene as TesseraMap).get_players() if current_scene is TesseraMap else []
		if not players.is_empty() and players[0].actor != null and players[0].actor.cell == Vector2i(4, 5) and TMessage.is_open():
			await _wait(20)
			break
		if TScript.get_var("VAR_LITTLEROOT_INTRO_STATE") >= 6:
			break
		await _wait(1, true)
	_shot("09b_tv_after")
	await _until_var(6, 2400, true)
	print("OPENING state=", TScript.get_var("VAR_LITTLEROOT_INTRO_STATE"))
	await _script("warp(MAP_LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB, warp_0)")
	await _until_map("littleroot_town_professor_birchs_lab", 600, true)
	await _wait(40)
	_shot("10_lab")
	await _talk_to("BallTepig", true)
	print("OPENING party=", TParty.current().size(), " starter=", TScript.get_flag("FLAG_RECEIVED_STARTER"))
	_shot("11_after_starter")
	await _script("warp(MAP_OLDALE_TOWN_MART, warp_0)")
	await _until_map("oldale_town_mart", 600, true)
	TSave.state().set_flag(&"FLAG_VISITED_OLDALE", true)
	var before: Array = TBw2Shop.game_stock("OLDALE_MART")
	print("OPENING mart before=", before)
	await _talk_to("Clerk", false)
	await _wait(60)
	_press(TPad.A)
	await _wait(40)
	_shot("12_mart_no_balls")
	TGameScreens.close_all()
	await _wait(10)
	await _script("warp(MAP_LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB, warp_0)")
	await _until_map("littleroot_town_professor_birchs_lab", 600, true)
	await _talk_to("Aide", true)
	print("OPENING balls=", TBag.current().count(&"pokeball"), " adventure=", TScript.get_flag("FLAG_ADVENTURE_STARTED"))
	print("OPENING mart after=", TBw2Shop.game_stock("OLDALE_MART"))
	quit()


func _map_name() -> String:
	return current_scene.scene_file_path.get_file().get_basename() if current_scene != null else ""


func _shot(shot_name: String) -> void:
	if _taken.has(shot_name):
		return
	_taken[shot_name] = true
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	var where: PackedStringArray = PackedStringArray()
	var map: TesseraMap = current_scene as TesseraMap
	if map != null:
		for node: Node in map.find_children("*", "TesseraActor", true, false):
			var actor: TesseraActor = node as TesseraActor
			if actor.actor != null and actor.visible:
				where.append("%s%s" % [actor.name, actor.actor.cell])
	print("CELLS ", shot_name, " ", _map_name(), " ", " ".join(where))
	if map != null:
		var players: Array[TesseraPlayer] = map.get_players()
		if not players.is_empty():
			var screen_at: Vector2 = players[0].get_global_transform_with_canvas().origin
			print("XFORM ", shot_name, " ", players[0].actor.cell.x, " ", players[0].actor.cell.y, " ", screen_at.x, " ", screen_at.y, " ", players[0].get_global_transform_with_canvas().get_scale().x, " ", root.get_visible_rect().size.x)


func _wait(frames: int, answer: bool = false) -> void:
	for i: int in frames:
		await process_frame
		_frame += 1
		if answer and TMessage.is_open() and _frame % 8 == 0:
			_press(TPad.A)


func _until_var(value: int, frames: int, answer: bool = false) -> void:
	for i: int in frames:
		if TScript.get_var("VAR_LITTLEROOT_INTRO_STATE") >= value:
			return
		await _wait(1, answer)
	print("OPENING timeout waiting state ", value, " at ", TScript.get_var("VAR_LITTLEROOT_INTRO_STATE"))


func _until_map(map_name: String, frames: int, answer: bool = false) -> void:
	for i: int in frames:
		if _map_name() == map_name:
			await _wait(20, answer)
			return
		await _wait(1, answer)
	print("OPENING timeout waiting map ", map_name, " at ", _map_name())


func _until_message(frames: int) -> void:
	for i: int in frames:
		if TMessage.is_open():
			return
		await _wait(1)


func _close_messages() -> void:
	for i: int in 400:
		if not TMessage.is_open():
			await _wait(10)
			if not TMessage.is_open():
				return
		await _wait(1, true)


func _walk(button: int, done: Callable, frames: int) -> void:
	Input.action_press(TPad.action(button))
	for i: int in frames:
		await process_frame
		if done.call():
			break
	Input.action_release(TPad.action(button))


func _script(source: String) -> void:
	TScript.register_program("test://opening", "script Go {\n\t%s\n}\n" % source)
	TScript.run(current_scene as TesseraMap, "test://opening", "Go")
	await _wait(5)


func _talk_to(node_name: String, answer_yes: bool) -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var actor: TesseraActor = map.find_child(node_name, true, false) as TesseraActor
	var event: TesseraEvent = actor.get_node("Event") as TesseraEvent
	TScript.run(map, map.get_node("Scripts").script_file, event.script_label, actor)
	if answer_yes:
		await _wait(1200, true)


func _press(button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(button)
	release.pressed = false
	Input.parse_input_event(release)
