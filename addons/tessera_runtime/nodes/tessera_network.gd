class_name TesseraNetwork
extends Node
## Multiplayer for one TesseraMap. Host or join with ENet (LAN or internet by address) or WebRTC
## (invite codes); other players appear on the map as ordinary actors and collide with the same
## rules as NPCs (except that players walk through each other when players_pass_through is on,
## the default), wearing their own sprite sheet and name. Place it anywhere in the map scene. It
## runs before the map every physics tick. session_started fires once the map state has arrived;
## a map the host cannot load, or no answer in time, ends with session_failed. Node2D markers in
## the group "tessera_entry" mark where players may arrive when they come from another map.
## Without a UI it reads the command line: --host[=port], --join=address[:port], --name=Player.
## The session goes on across maps: when the map changes through a warp or a connection
## (TMapTravel), the online session is handed to the next map's TesseraNetwork, or to a copy of this
## node when that map has none, which moves the local player to the new map's room and emits
## session_started again once its state has arrived.

signal status_changed(text: String)
signal session_started
signal session_ended(reason: String)
signal session_failed(reason: String)
signal player_joined(peer_id: int, player_name: String)
signal player_left(peer_id: int)
signal remote_player_spawned(peer_id: int, node: TesseraActor)
signal remote_player_despawned(peer_id: int)
signal invite_code_ready(code: String)
signal upnp_finished(mapped: bool, public_address: String, message: String)

const ARG_HOST: String = "--host"
const ARG_JOIN: String = "--join="
const ARG_NAME: String = "--name="
const ARG_LOOK: String = "--look="
const ENTRY_GROUP: StringName = &"tessera_entry"
const REASON_ROOM_NOT_FOUND: String = "NET_ROOM_NOT_FOUND"
enum PassThrough { PROJECT_SETTING, ON, OFF }

const APPEARANCE_EXTENSIONS: PackedStringArray = ["png", "webp", "jpg", "jpeg", "svg", "tga", "bmp", "tres", "res"]

## Map to synchronize. Empty uses the closest TesseraMap above this node.
@export var map: TesseraMap
## Local player. Empty uses the first TesseraPlayer of the map.
@export var player: TesseraPlayer
## Only games with the same id can join each other. Empty uses the project name.
@export var game_id: String = ""
## Name shown to other players (control characters are removed, at most 24 characters).
@export var player_name: String = "Player"
## How other players see you: a res:// sprite sheet path (3 columns by 4 rows) that exists in every
## copy of the game. Empty uses their Remote Sheet.
@export var player_appearance: String = ""
## Players allowed in a session, the host included.
@export_range(2, 64) var max_players: int = 8
## UDP port used when hosting or joining with ENet.
@export_range(1024, 65535) var port: int = TNetEnetTransport.DEFAULT_PORT
## When hosting with ENet, ask the router to open the port with UPnP.
@export var use_upnp: bool = true
## Character sheet of other players. Empty uses the local player's sheet.
@export var remote_sheet: Texture2D
## Other map scenes players may be on while this one hosts. The host only loads maps listed here
## (this map is always allowed); a player entering any other map is refused.
@export_file("*.tscn", "*.scn") var shared_maps: PackedStringArray = PackedStringArray()
## Whether players walk through each other while this peer hosts. Project Setting reads
## tessera/multiplayer/players_pass_through (on when missing). Clients always follow the host.
@export var players_pass_through_mode: PassThrough = PassThrough.PROJECT_SETTING
## Host or join from the command line arguments after "--" when the map starts.
@export var command_line: bool = true
## Each player plays their own game: the map's characters (NPCs, trainers, items) are this game's
## own, moved and shown by its own story, and the other players are ghosts (`TActor.ghost`) that
## pass through everything and never get in the way of an event. Off, the host moves every
## character and all players see the same ones (a shared world).
@export var separate_games: bool = true
## While hosting with ENet, tell games on the same local network that the room is open, so their
## room search (`TNetLanBeacon`) lists it.
@export var announce_on_lan: bool = true
## How long a player who joins with an invite code waits for the host to paste the answer, which
## goes back through a chat. Joining by address waits the session's usual 10 seconds.
@export_range(10, 3600) var invite_wait_seconds: int = 300
## How long a player who types a room code waits for that room's host to answer before giving up.
@export_range(5, 120) var room_search_seconds: int = 20

var session: TNetSession
var sync: TNetWorldSync
var followers: TNetFollowers
var transport: TNetTransport
var port_mapper: TNetPortMapper
var last_reason: String = ""
## The address this game joined (empty while hosting or offline).
var joined_address: String = ""
var _usual_wait_ticks: int = -1
## The code of the internet room this game hosts or is joining (`host_room`, `join_room`).
var room_code: String = ""
var _room_deadline_ms: int = 0

var _hosting: bool = false
var _announced: bool = false
var _failing: bool = false
var _pending_failure: String = ""
var _remote_nodes: Dictionary[int, TesseraActor] = {}
var _remote_lines: Dictionary[int, TFollowers] = {}

static var _carried: Dictionary = {}
static var _room_id: String = ""
var _beacon: TNetLanBeacon = null
static var _worn: String = ""


func _init() -> void:
	process_physics_priority = -1
	session = TNetSession.new()
	sync = TNetWorldSync.new(session)
	followers = TNetFollowers.new(session)
	_bind()


func _bind() -> void:
	sync.map_loader = load_map_world
	session.started.connect(_on_started)
	session.ended.connect(_on_ended)
	session.failed.connect(_on_failed)
	session.player_joined.connect(_on_player_joined)
	session.player_left.connect(_on_player_left)
	sync.player_spawned.connect(_on_player_spawned)
	sync.player_despawned.connect(_on_player_despawned)
	sync.entered_map.connect(_on_entered_map)
	sync.enter_failed.connect(_on_enter_failed)
	followers.looks_changed.connect(_on_looks_changed)
	if transport != null:
		transport.status_changed.connect(_set_status)
		transport.peer_created.connect(_on_peer_created)


func _unbind() -> void:
	for pair: Array in [[session.started, _on_started], [session.ended, _on_ended], [session.failed, _on_failed],
			[session.player_joined, _on_player_joined], [session.player_left, _on_player_left],
			[sync.player_spawned, _on_player_spawned], [sync.player_despawned, _on_player_despawned],
			[sync.entered_map, _on_entered_map], [sync.enter_failed, _on_enter_failed],
			[followers.looks_changed, _on_looks_changed]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])
	if transport != null:
		if transport.status_changed.is_connected(_set_status):
			transport.status_changed.disconnect(_set_status)
		if transport.peer_created.is_connected(_on_peer_created):
			transport.peer_created.disconnect(_on_peer_created)


## Whether an online session is waiting for the next map (see TMapTravel).
static func is_carrying() -> bool:
	return not _carried.is_empty()


## Called when `map_node` is ready: a session carried from the previous map goes on there, in the
## map's own TesseraNetwork or, when it has none, in a copy of the previous one.
static func follow_into(map_node: TesseraMap) -> void:
	if _carried.is_empty() or TesseraNameTags.find_network(map_node) != null:
		return
	var copy: TesseraNetwork = _carried.get("copy")
	_carried.erase("copy")
	if copy != null:
		copy.map = null
		copy.player = null
		map_node.add_child(copy)


static func drop_carried() -> void:
	var copy: TesseraNetwork = _carried.get("copy")
	if copy != null:
		copy.free()
	var session_left: TNetSession = _carried.get("session")
	if session_left != null and session_left.is_active():
		session_left.leave(TNetSession.REASON_LEFT)
	var t: TNetTransport = _carried.get("transport")
	if t != null:
		t.close()
	var carried_followers: TNetFollowers = _carried.get("followers")
	if carried_followers != null:
		carried_followers.dispose()
	_carried = {}


func _carry() -> void:
	_unbind()
	_free_remote_nodes()
	var copy: TesseraNetwork = duplicate() as TesseraNetwork
	_carried = {"session": session, "sync": sync, "transport": transport, "port_mapper": port_mapper,
		"hosting": _hosting, "copy": copy, "followers": followers}
	transport = null
	session = TNetSession.new()
	sync = TNetWorldSync.new(session)
	followers = TNetFollowers.new(session)


func _adopt() -> void:
	_unbind()
	var copy: TesseraNetwork = _carried.get("copy")
	if copy != null:
		copy.free()
	followers.dispose()
	session = _carried["session"]
	sync = _carried["sync"]
	followers = _carried["followers"]
	transport = _carried["transport"]
	port_mapper = _carried["port_mapper"]
	_hosting = _carried["hosting"]
	_carried = {}
	_announced = false
	_bind()
	if map.world != null:
		_resume()
	else:
		map.map_ready.connect(_resume, CONNECT_ONE_SHOT)


func _resume() -> void:
	if not _worn.is_empty():
		wear(_worn)
	if session.is_active():
		_on_started()


func _ready() -> void:
	if map == null:
		var node: Node = get_parent()
		while node != null and not (node is TesseraMap):
			node = node.get_parent()
		map = node as TesseraMap
	if is_carrying() and map != null:
		_adopt()
		return
	if command_line and map != null:
		if map.world != null:
			_start_from_command_line.call_deferred()
		else:
			map.map_ready.connect(_start_from_command_line, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if _beacon != null:
		_beacon.close()
		_beacon = null
	if is_online() and (TMapTravel.switching or TMapTravel.is_traveling()):
		_carry()
		return
	leave()


func _physics_process(_delta: float) -> void:
	if transport != null:
		transport.poll()
	if session.is_active():
		session.poll()
		sync.pre_tick()
		if session.is_online():
			followers.set_local(_local_looks())
			_announce()
	if _room_deadline_ms > 0 and (session.is_active() or Time.get_ticks_msec() > _room_deadline_ms):
		var found: bool = session.is_active()
		_room_deadline_ms = 0
		if not found:
			_pending_failure = REASON_ROOM_NOT_FOUND
	if not _pending_failure.is_empty():
		var reason: String = _pending_failure
		_pending_failure = ""
		_fail_session(reason)


func host_enet(p_port: int = -1) -> Error:
	var t: TNetEnetTransport = TNetEnetTransport.new()
	t.use_upnp = use_upnp
	t.port_mapper = port_mapper
	t.upnp_finished.connect(_on_upnp_finished)
	return _start(t, true, func() -> Error: return t.host(p_port if p_port > 0 else port, max_players))


func join_enet(address: String) -> Error:
	var t: TNetEnetTransport = TNetEnetTransport.new()
	var err: Error = _start(t, false, func() -> Error: return t.join(address, port))
	joined_address = address if err == OK else ""
	return err


func host_webrtc() -> Error:
	var t: TNetWebRtcTransport = TNetWebRtcTransport.new()
	return _start(t, true, t.host)


func join_webrtc() -> Error:
	var t: TNetWebRtcTransport = TNetWebRtcTransport.new()
	var err: Error = _start(t, false, t.join)
	if err == OK:
		if _usual_wait_ticks < 0:
			_usual_wait_ticks = session.connect_timeout_ticks
		session.connect_timeout_ticks = invite_wait_seconds * Engine.physics_ticks_per_second
	return err


## Opens a room over the internet with a short code (`room_code`) that friends type to join:
## WebRTC, with the offer and answer passed through public brokers (`TNetRoomSignaling`).
func host_room() -> Error:
	var signaling: TNetRoomSignaling = TNetRoomSignaling.new()
	var t: TNetWebRtcTransport = TNetWebRtcTransport.new(signaling)
	signaling.guest_arrived.connect(_on_guest_arrived)
	return _start(t, true, func() -> Error:
		room_code = signaling.open_host(session.game_id)
		return t.host())


## Joins the internet room of `code`; fails with NET_ROOM_NOT_FOUND when its host does not answer
## within `room_search_seconds`.
func join_room(code: String) -> Error:
	var signaling: TNetRoomSignaling = TNetRoomSignaling.new()
	if TNetRoomSignaling.normalize(code).is_empty():
		return ERR_INVALID_PARAMETER
	var t: TNetWebRtcTransport = TNetWebRtcTransport.new(signaling)
	var err: Error = _start(t, false, func() -> Error:
		var started: Error = t.join()
		if started == OK:
			started = signaling.open_guest(session.game_id, code)
			room_code = signaling.code
		return started)
	if err == OK:
		_room_deadline_ms = Time.get_ticks_msec() + room_search_seconds * 1000
	return err


func _on_guest_arrived(token: String) -> void:
	var t: TNetWebRtcTransport = transport as TNetWebRtcTransport
	if t == null or not (t.signaling is TNetRoomSignaling):
		return
	var id: int = t.invite()
	if id != 0:
		(t.signaling as TNetRoomSignaling).bind_peer(id, token)


func create_invite() -> int:
	var t: TNetWebRtcTransport = transport as TNetWebRtcTransport
	return t.invite() if t != null else 0


func submit_code(code: String) -> Error:
	var t: TNetWebRtcTransport = transport as TNetWebRtcTransport
	if t == null or not (t.signaling is TNetInviteSignaling):
		return ERR_UNAVAILABLE
	return (t.signaling as TNetInviteSignaling).submit(code)


func webrtc_available() -> bool:
	return TNetWebRtcTransport.is_supported()


func start_with_peer(peer: MultiplayerPeer, hosting: bool) -> Error:
	leave()
	_prepare_session()
	_hosting = hosting
	return session.host(peer) if hosting else session.join(peer)


func leave(reason: String = TNetSession.REASON_LEFT) -> void:
	_pending_failure = ""
	joined_address = ""
	room_code = ""
	_room_deadline_ms = 0
	if _usual_wait_ticks >= 0:
		session.connect_timeout_ticks = _usual_wait_ticks
		_usual_wait_ticks = -1
	if session.is_active():
		session.leave(reason)
	_close_transport()


func is_online() -> bool:
	return session.is_online()


func is_host() -> bool:
	return session.is_online() and session.is_host


func local_peer_id() -> int:
	return session.local_peer_id() if session.is_online() else 0


func configured_players_pass_through() -> bool:
	match players_pass_through_mode:
		PassThrough.ON:
			return true
		PassThrough.OFF:
			return false
	return TWorld.project_players_pass_through()


func players_pass_through() -> bool:
	return session.players_pass_through if session.is_online() else configured_players_pass_through()


func player_display_name(peer_id: int) -> String:
	return session.player_name_of(peer_id)


func player_appearance_of(peer_id: int) -> String:
	return session.appearance_of(peer_id)


func appearance_texture(path: String) -> Texture2D:
	var clean: String = TNetSession.sanitize_appearance(path)
	if clean.is_empty() or not APPEARANCE_EXTENSIONS.has(clean.get_extension().to_lower()):
		return null
	if not ResourceLoader.exists(clean, "Texture2D"):
		return null
	return load(clean) as Texture2D


## Sets `player_appearance` to the sheet at `path` and dresses the local player in it (its surf
## sheet follows: the one named like it plus `_surf`). False when the path is not a sheet.
func wear(path: String) -> bool:
	var look: Texture2D = appearance_texture(path)
	if look == null:
		return false
	player_appearance = TNetSession.sanitize_appearance(path)
	_worn = player_appearance
	var p: TesseraPlayer = _local_player()
	if p != null:
		p.sheet = look
		p.surf_sheet = null
	return true


func local_addresses() -> PackedStringArray:
	return TNetEnetTransport.local_addresses()


## The address other games on the same local network reach this one at: the first private IPv4
## address (192.168.x.x, 10.x.x.x, 172.16-31.x.x) before any other one (a VPN's, for instance).
func lan_address() -> String:
	var addresses: PackedStringArray = local_addresses()
	for address: String in addresses:
		var parts: PackedStringArray = address.split(".")
		if parts.size() != 4:
			continue
		var second: int = int(parts[1])
		if parts[0] == "192" and parts[1] == "168" or parts[0] == "10" or parts[0] == "172" and second >= 16 and second <= 31:
			return address
	return addresses[0] if not addresses.is_empty() else ""


## Sends the room's announcement on the local network (`TNetLanBeacon`) while this game hosts with
## ENet; the room keeps its id across maps.
func _announce() -> void:
	if not announce_on_lan or not session.is_host or not (transport is TNetEnetTransport):
		return
	if _room_id.is_empty():
		_room_id = TNetLanBeacon.new_room_id()
	if _beacon == null:
		_beacon = TNetLanBeacon.new()
	_beacon.announce(session.game_id, _room_id, session.player_name, session.players().size(), max_players,
		(transport as TNetEnetTransport).port)


func map_id() -> String:
	if map == null:
		return ""
	return map.scene_file_path if not map.scene_file_path.is_empty() else String(map.name)


func remote_node(peer_id: int) -> TesseraActor:
	return _remote_nodes.get(peer_id)


func is_shared_map(p_map_id: String) -> bool:
	return not p_map_id.is_empty() and (p_map_id == map_id() or shared_maps.has(p_map_id))


func entry_cells(map_node: TesseraMap) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if map_node == null:
		return out
	var t: float = map_node.get_tile_size()
	for node: Node in map_node.find_children("*", "Node2D", true, false):
		if not node.is_in_group(ENTRY_GROUP):
			continue
		var p: Vector2 = _position_in(node as Node2D, map_node)
		var c: Vector2i = Vector2i(floori(p.x / t), floori((p.y - 1.0) / t))
		if not out.has(c):
			out.append(c)
	return out


func _position_in(node: Node2D, ancestor: Node) -> Vector2:
	var xf: Transform2D = Transform2D.IDENTITY
	var n: Node = node
	while n != null and n != ancestor:
		if n is Node2D:
			xf = (n as Node2D).transform * xf
		n = n.get_parent()
	return xf.origin


func load_map_world(p_map_id: String) -> TWorld:
	if not is_shared_map(p_map_id) or not p_map_id.begins_with("res://") \
			or not ResourceLoader.exists(p_map_id, "PackedScene"):
		return null
	var packed: PackedScene = load(p_map_id) as PackedScene
	if packed == null:
		return null
	var root: Node = packed.instantiate()
	var loaded: TesseraMap = root as TesseraMap
	if loaded == null:
		root.free()
		return null
	for node: Node in loaded.find_children("*", "", true, false):
		if node is TesseraPlayer:
			(node as TesseraPlayer).camera_follow = false
	loaded.build()
	if not loaded.get_properties().connections.is_empty():
		TMapEdges.for_map(loaded).attach(loaded.world)
	for p: TesseraPlayer in loaded.get_players():
		if p.actor != null:
			loaded.world.remove_actor(p.actor.id)
	sync.set_entry_points(p_map_id, entry_cells(loaded))
	var w: TWorld = loaded.world
	loaded.free()
	return w


func _start(t: TNetTransport, hosting: bool, open: Callable) -> Error:
	leave()
	if not t.is_available():
		_set_status(t.unavailable_reason())
		return ERR_UNAVAILABLE
	_prepare_session()
	_hosting = hosting
	transport = t
	t.status_changed.connect(_set_status)
	t.peer_created.connect(_on_peer_created)
	if t is TNetWebRtcTransport:
		var rtc: TNetWebRtcTransport = t as TNetWebRtcTransport
		rtc.game_id = session.game_id
		if rtc.signaling is TNetInviteSignaling:
			(rtc.signaling as TNetInviteSignaling).code_ready.connect(_on_code_ready)
	var err: Error = open.call()
	if err != OK:
		_close_transport()
	return err


func _prepare_session() -> void:
	session.game_id = game_id if not game_id.is_empty() \
		else String(ProjectSettings.get_setting("application/config/name", "tessera"))
	session.player_name = player_name
	session.player_appearance = player_appearance
	session.max_players = max_players
	session.players_pass_through = configured_players_pass_through()
	sync.replicate_npcs = not separate_games
	sync.ghost_players = separate_games
	_room_id = ""
	_announced = false
	_pending_failure = ""


func _on_peer_created(peer: MultiplayerPeer) -> void:
	if session.is_active():
		return
	var err: Error = session.host(peer) if _hosting else session.join(peer)
	if err != OK:
		_set_status(String(tr("NET_SESSION_START_FAILED")).format({"error": error_string(err)}))


func _close_transport() -> void:
	if transport == null:
		return
	var t: TNetTransport = transport
	transport = null
	if t.status_changed.is_connected(_set_status):
		t.status_changed.disconnect(_set_status)
	if t.peer_created.is_connected(_on_peer_created):
		t.peer_created.disconnect(_on_peer_created)
	var rtc: TNetWebRtcTransport = t as TNetWebRtcTransport
	if rtc != null and rtc.signaling != null:
		rtc.signaling.close()
	t.close()


func _local_player() -> TesseraPlayer:
	if player == null and map != null:
		var list: Array[TesseraPlayer] = map.get_players()
		if not list.is_empty():
			player = list[0]
	return player


func _on_started() -> void:
	if map == null or map.world == null:
		return
	var p: TesseraPlayer = _local_player()
	followers.resend()
	sync.set_entry_points(map_id(), entry_cells(map))
	sync.set_local(map.world, map_id(), p.actor if p != null else null)


func _on_entered_map(_map_id: String) -> void:
	if _announced or not session.is_online():
		return
	_announced = true
	session_started.emit()


func _on_enter_failed(_map_id: String, reason: String) -> void:
	last_reason = sync.last_enter_failure
	_pending_failure = reason


func _fail_session(reason: String) -> void:
	var key: String = last_reason
	_failing = true
	if session.is_active():
		session.leave(reason)
	last_reason = key
	_failing = false
	_close_transport()
	_free_remote_nodes()
	_announced = false
	_set_status(reason)
	session_failed.emit(reason)


func _on_ended(reason: String) -> void:
	last_reason = session.last_reason
	_close_transport()
	_free_remote_nodes()
	_announced = false
	if not _failing:
		session_ended.emit(reason)


func _on_failed(reason: String) -> void:
	last_reason = session.last_reason
	_close_transport()
	_set_status(reason)
	session_failed.emit(reason)


func _on_player_joined(peer_id: int, p_name: String) -> void:
	player_joined.emit(peer_id, p_name)


func _on_player_left(peer_id: int) -> void:
	player_left.emit(peer_id)


func _on_player_spawned(peer_id: int, actor: TActor, world: TWorld) -> void:
	if map == null or world != map.world or _remote_nodes.has(peer_id):
		return
	var node: TesseraActor = TesseraActor.new()
	node.name = "Remote%d" % peer_id
	node.footprint = actor.size
	var p: TesseraPlayer = _local_player()
	var look: Texture2D = appearance_texture(session.appearance_of(peer_id))
	if look == null:
		look = remote_sheet if remote_sheet != null else (p.sheet if p != null else null)
	node.sheet = look
	if p != null and look == p.sheet:
		node.surf_sheet = p.surf_sheet
	var parent: Node = p.get_parent() if p != null else map
	parent.add_child(node)
	var before: TesseraActor = null
	for id: int in _remote_nodes:
		var other: TesseraActor = _remote_nodes[id]
		if id > peer_id and other.get_parent() == parent and (before == null or other.get_index() < before.get_index()):
			before = other
	if before != null:
		parent.move_child(node, before.get_index())
	map.attach_actor_node(node, actor)
	_remote_nodes[peer_id] = node
	var line: TFollowers = TFollowers.attach_remote(map, node, peer_id, followers.looks_of(peer_id))
	if line != null:
		_remote_lines[peer_id] = line
	remote_player_spawned.emit(peer_id, node)


func _on_player_despawned(peer_id: int, _actor: TActor, _world: TWorld) -> void:
	var node: TesseraActor = _remote_nodes.get(peer_id)
	if node == null:
		return
	_remote_nodes.erase(peer_id)
	var line: TFollowers = _remote_lines.get(peer_id)
	_remote_lines.erase(peer_id)
	if line != null and is_instance_valid(line):
		line.dispose()
	map.detach_actor_node(node)
	node.queue_free()
	remote_player_despawned.emit(peer_id)


## The line of followers shown behind another player, or null.
func remote_followers(peer_id: int) -> TFollowers:
	var line: TFollowers = _remote_lines.get(peer_id)
	return line if line != null and is_instance_valid(line) else null


func _local_looks() -> Array[Dictionary]:
	var line: TFollowers = TFollowers.of(map)
	return line.looks() if line != null else []


func _on_looks_changed(peer_id: int) -> void:
	var line: TFollowers = remote_followers(peer_id)
	if line != null:
		line.set_looks(followers.looks_of(peer_id))


func _free_remote_nodes() -> void:
	for peer_id: int in _remote_nodes.keys():
		_on_player_despawned(peer_id, null, null)


func _on_code_ready(_peer_id: int, code: String) -> void:
	invite_code_ready.emit(code)


func _on_upnp_finished(mapped: bool, address: String, message: String) -> void:
	upnp_finished.emit(mapped, address, message)


func _set_status(text: String) -> void:
	status_changed.emit(text)


func _start_from_command_line() -> void:
	var join_address: String = ""
	var host_port: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ARG_NAME):
			player_name = arg.substr(ARG_NAME.length())
		elif arg.begins_with(ARG_LOOK):
			wear(arg.substr(ARG_LOOK.length()))
		elif arg.begins_with(ARG_JOIN):
			join_address = arg.substr(ARG_JOIN.length())
		elif arg == ARG_HOST:
			host_port = port
		elif arg.begins_with(ARG_HOST + "=") and arg.substr(ARG_HOST.length() + 1).is_valid_int():
			host_port = arg.substr(ARG_HOST.length() + 1).to_int()
	if host_port > 0:
		host_enet(host_port)
	elif not join_address.is_empty():
		join_enet(join_address)
