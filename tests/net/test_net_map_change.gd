extends TTest
## Two real games over ENet on this machine: this one hosts on Petalburg and a second Godot process
## (tests/lib/net_map_change_guest.gd) joins. They run off to opposite routes through the seamless
## connections, the session goes on across every map change, and back in Petalburg each one sees the
## other where it really is.

const PETALBURG: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const ROUTE_102: String = "res://tests/fixtures/pokebw2_maps/maps/route_102.tscn"
const ROUTE_104: String = "res://tests/fixtures/pokebw2_maps/maps/route_104.tscn"

var _pid: int = -1
var _out: FileAccess
var _text: String = ""
var _lines: Dictionary[String, PackedStringArray] = {}
var _guest: int = 0
var _guest_start: Vector2i = Vector2i(-1, -1)
var seen_moving_ms: int = 0
var seen_on_route_ms: int = 0
var corrections_sent: int = 0


func run() -> void:
	time_limit = 90.0
	var port: int = 27000 + OS.get_process_id() % 2000
	change_scene_to_file(PETALBURG)
	await create_timer(1.0).timeout
	var map: TesseraMap = current_scene as TesseraMap
	map.world.place_actor(_me(), Vector2i(4, 12), TDir.LEFT)
	check_eq(_network().host_enet(port), OK, "the host opens a session on Petalburg")
	var pipe: Dictionary = OS.execute_with_pipe(OS.get_executable_path(),
		["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/lib/net_map_change_guest.gd", "--", "port=%d" % guest_port(port)], false)
	_pid = int(pipe.get("pid", -1))
	_out = pipe.get("stdio")
	check(_pid > 0, "a second game starts as the guest")
	if _pid <= 0:
		return
	var joined: PackedStringArray = await _wait_line("joined", 20.0)
	check(joined.size() >= 5 and _network().session.players().size() == 2, "the guest joins on Petalburg")
	var guest: int = _guest_id()
	_guest = guest
	var rejected_before: int = _network().sync.intents_rejected
	_guest_start = _network().sync.remote_actor(guest).cell if _network().sync.remote_actor(guest) != null else Vector2i(-1, -1)
	process_frame.connect(_watch_guest)
	await _until(func() -> bool: return map.neighbors.is_ready() and map.neighbors.spans.size() == 2, 10.0)
	await _until(func() -> bool: return _network().remote_node(guest) != null, 5.0)
	check(_network().remote_node(guest) != null, "and the host sees it there")
	var first_look: TesseraActor = _network().remote_node(guest)
	check(first_look != null and first_look.sheet != null and first_look.sheet.resource_path.ends_with("rosa.png"), "the second player is Rosa")
	Input.action_press(TPad.action(TPad.B))
	Input.action_press(TPad.action(TPad.DPAD_LEFT))
	await create_timer(2.0).timeout
	Input.action_release(TPad.action(TPad.DPAD_LEFT))
	Input.action_release(TPad.action(TPad.B))
	var apart: PackedStringArray = await _wait_line("apart", 10.0)
	await create_timer(0.5).timeout
	check_eq(current_scene.name, &"Route104", "the host runs west into Route 104 without a fade (at %s, spans %d)" % [str(_me().cell), (current_scene as TesseraMap).neighbors.spans.size() if (current_scene as TesseraMap).neighbors != null else -1])
	check(apart.size() >= 5 and apart[2] == "Route102", "the guest runs east into Route 102 (%s)" % " ".join(apart))
	check(_network().is_online() and _network().session.players().size() == 2, "the session goes on across the map changes")
	check_eq(_network().sync.peer_map(guest), ROUTE_102, "the host knows the guest is on Route 102")
	check_eq(_network().sync.room_ids().size(), 2, "with one room for each route")
	check(_network().remote_node(guest) == null, "and does not see it on Route 104")
	await create_timer(1.0).timeout
	Input.action_press(TPad.action(TPad.B))
	await _until(func() -> bool: return (current_scene as TesseraMap).neighbors.is_ready(), 10.0)
	Input.action_press(TPad.action(TPad.DPAD_RIGHT))
	await create_timer(2.0).timeout
	Input.action_release(TPad.action(TPad.DPAD_RIGHT))
	Input.action_release(TPad.action(TPad.B))
	var back: PackedStringArray = await _wait_line("back", 15.0)
	await _until(func() -> bool: return _network().remote_node(guest) != null and _network().sync.room_ids().size() == 1, 5.0)
	check_eq(current_scene.name, &"PetalburgCity", "the host comes back to Petalburg")
	check(back.size() >= 5 and back[2] == "PetalburgCity", "and so does the guest, walking back over the edge it left by")
	check_eq(_network().sync.peer_map(guest), PETALBURG, "the host has it on Petalburg again")
	check_eq(_network().sync.room_ids(), PackedStringArray([PETALBURG]), "the empty route rooms are closed")
	var node: TesseraActor = _network().remote_node(guest)
	var cell: Vector2i = Vector2i(back[3].to_int(), back[4].to_int()) if back.size() >= 5 else Vector2i(-1, -1)
	check(node != null and node.is_inside_tree(), "they meet again: the host sees the guest on the map")
	check(node != null and node.sheet != null and node.sheet.resource_path.ends_with("rosa.png"), "still as Rosa")
	check(back.size() >= 8 and back[7] == "rosa.png", "the guest still wears Rosa after two map changes (%s)" % " ".join(back))
	check_eq(_network().sync.remote_actor(guest).cell, cell, "on the cell the guest says it is on")
	corrections_sent = _network().sync.intents_rejected - rejected_before
	process_frame.disconnect(_watch_guest)
	await measure()
	await _wait_exit(10.0)


## The port the guest joins: the host's own, or a relay in front of it.
func guest_port(host_port: int) -> int:
	return host_port


func measure() -> void:
	pass


func line(stage: String) -> PackedStringArray:
	_read()
	return _lines.get(stage, PackedStringArray())


func _watch_guest() -> void:
	var net: TesseraNetwork = _network()
	if net == null:
		return
	var actor: TActor = net.sync.remote_actor(_guest)
	if seen_moving_ms == 0 and actor != null and _guest_start.x >= 0 and actor.cell != _guest_start:
		seen_moving_ms = int(Time.get_unix_time_from_system() * 1000.0)
	if seen_on_route_ms == 0 and net.sync.peer_map(_guest) == ROUTE_102:
		seen_on_route_ms = int(Time.get_unix_time_from_system() * 1000.0)


func _until(condition: Callable, seconds: float) -> void:
	var waited: float = 0.0
	while not condition.call() and waited < seconds:
		await create_timer(0.1).timeout
		waited += 0.1


func _network() -> TesseraNetwork:
	return TesseraNameTags.find_network(current_scene)


func _me() -> TActor:
	return (current_scene as TesseraMap).get_players()[0].actor


func _guest_id() -> int:
	for peer: int in _network().session.players().keys():
		if peer != _network().local_peer_id():
			return peer
	return 0


func _wait_line(stage: String, seconds: float) -> PackedStringArray:
	var waited: float = 0.0
	while not _lines.has(stage) and waited < seconds and OS.is_process_running(_pid):
		_read()
		await create_timer(0.1).timeout
		waited += 0.1
	_read()
	return _lines.get(stage, PackedStringArray())


func _read() -> void:
	if _out == null:
		return
	var chunk: PackedByteArray = _out.get_buffer(65536)
	if chunk.is_empty():
		return
	_text += chunk.get_string_from_utf8()
	var parts: PackedStringArray = _text.split("\n")
	_text = parts[parts.size() - 1]
	for i: int in parts.size() - 1:
		var words: PackedStringArray = parts[i].strip_edges().split(" ")
		if words.size() >= 3 and words[0] == "GUEST" and words[1] == "scene":
			_lines["scene " + words[2]] = words
		elif words.size() >= 2 and words[0] == "GUEST":
			_lines[words[1]] = words


func _wait_exit(seconds: float) -> void:
	var waited: float = 0.0
	while OS.is_process_running(_pid) and waited < seconds:
		await create_timer(0.1).timeout
		waited += 0.1
	if OS.is_process_running(_pid):
		OS.kill(_pid)
	check_eq(OS.get_process_exit_code(_pid), 0, "the guest game ends cleanly")
	_network().leave()
