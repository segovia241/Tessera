extends SceneTree
## The guest of test_net_map_change, run as its own process: it joins the host on Petalburg as Rosa, runs
## east into Route 102, waits there and comes back, printing where it is on each stage.

const PETALBURG: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const ROSA: String = "res://templates/pokebw2/assets/bw2/characters/rosa.png"

var _port: int = 0
var _corrections: int = 0
var _scene_id: int = 0


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("port="):
			_port = arg.substr(5).to_int()
	_run.call_deferred()


func _say(stage: String) -> void:
	var map: TesseraMap = current_scene as TesseraMap
	var cell: Vector2i = map.get_players()[0].actor.cell
	var sheet: Texture2D = map.get_players()[0].sheet
	print("GUEST %s %s %d %d %d %d %s" % [stage, map.name, cell.x, cell.y, _rtt(), _corrections, sheet.resource_path.get_file() if sheet != null else "-"])


static func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func _rtt() -> int:
	var net: TesseraNetwork = _network()
	if net == null or net.transport == null or not (net.transport.peer is ENetMultiplayerPeer):
		return -1
	var host: ENetPacketPeer = (net.transport.peer as ENetMultiplayerPeer).get_peer(1)
	return int(host.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if host != null else -1


func _watch() -> void:
	if current_scene != null and current_scene.get_instance_id() != _scene_id:
		_scene_id = current_scene.get_instance_id()
		print("GUEST scene %s %d" % [current_scene.name, now_ms()])
		var net: TesseraNetwork = _network()
		if net != null and not net.sync.local_rejected.is_connected(_on_rejected):
			net.sync.local_rejected.connect(_on_rejected)


func _on_rejected(_cell: Vector2i, _flags: int) -> void:
	_corrections += 1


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
	create_timer(90.0).timeout.connect(quit.bind(1))
	process_frame.connect(_watch)
	change_scene_to_file(PETALBURG)
	await create_timer(1.0).timeout
	var map: TesseraMap = current_scene as TesseraMap
	map.world.place_actor(map.get_players()[0].actor, Vector2i(25, 17), TDir.RIGHT)
	_network().wear(ROSA)
	_network().join_enet("127.0.0.1:%d" % _port)
	while not _network().is_online():
		await create_timer(0.1).timeout
	await create_timer(1.0).timeout
	_say("joined")
	await _ready_to_cross()
	print("GUEST go %d" % now_ms())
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
