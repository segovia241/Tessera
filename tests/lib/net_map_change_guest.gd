extends SceneTree
## The guest of test_net_map_change, run as its own process: it joins the host on Petalburg, runs
## east into Route 102, waits there and comes back, printing where it is on each stage.

const PETALBURG: String = "res://app/modules/pokebw2/demo/maps/petalburg_city.tscn"

var _port: int = 0


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("port="):
			_port = arg.substr(5).to_int()
	_run.call_deferred()


func _say(stage: String) -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var cell: Vector2i = map.get_players()[0].actor.cell
	print("GUEST %s %s %d %d" % [stage, map.name, cell.x, cell.y])


func _ready_to_cross() -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var waited: float = 0.0
	while (map.neighbors == null or not map.neighbors.is_ready()) and waited < 10.0:
		await create_timer(0.1).timeout
		waited += 0.1


func _network() -> TesseraNetwork:
	return TesseraNameTags.find_network(current_scene)


func _run_for(action: StringName, seconds: float) -> void:
	Input.action_press(TPad.action(TPad.B))
	Input.action_press(action)
	await create_timer(seconds).timeout
	Input.action_release(action)
	Input.action_release(TPad.action(TPad.B))


func _run() -> void:
	create_timer(60.0).timeout.connect(quit.bind(1))
	change_scene_to_file(PETALBURG)
	await create_timer(1.0).timeout
	var map: TesseraMap = current_scene as TesseraMap
	map.world.place_actor(map.get_players()[0].actor, Vector2i(25, 17), TDir.RIGHT)
	_network().join_enet("127.0.0.1:%d" % _port)
	while not _network().is_online():
		await create_timer(0.1).timeout
	await create_timer(1.0).timeout
	_say("joined")
	await _ready_to_cross()
	await _run_for(TPad.action(TPad.DPAD_RIGHT), 2.0)
	await create_timer(1.0).timeout
	_say("apart")
	await create_timer(5.0).timeout
	await _ready_to_cross()
	await _run_for(TPad.action(TPad.DPAD_LEFT), 2.0)
	await create_timer(1.5).timeout
	_say("back")
	await create_timer(4.0).timeout
	_network().leave()
	await create_timer(0.5).timeout
	quit()
