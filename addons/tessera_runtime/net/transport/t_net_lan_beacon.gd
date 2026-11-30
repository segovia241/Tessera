class_name TNetLanBeacon
extends RefCounted
## Finding games on the local network without typing an address. It works both ways, so a room is
## found when either side can receive broadcasts (some phones and networks drop them):
##
## - A host that plays over ENet calls `announce` every frame (`TesseraNetwork` does while it hosts
##   with `announce_on_lan` on). Once a second it broadcasts the room (game id, room id, host name,
##   players, ENet port) to `PORT`; and it answers at once, to the sender only, every query that
##   arrives on `QUERY_PORT`.
## - A game looking for rooms calls `listen`, then `poll` every frame: it hears the announcements on
##   `PORT` and, once a second, broadcasts a query to `QUERY_PORT` from the same socket, so the
##   hosts' answers come straight back to it. When `PORT` is taken (another copy of the game on the
##   same computer is looking too) it listens on any free port and finds rooms through the answers
##   alone.
##
## Rooms are kept in `rooms` with the address they came from, only those of its own game id, and a
## room not heard from for `ROOM_TIMEOUT_MS` is forgotten. Packets go to 255.255.255.255, to the
## broadcast address of each local network (the address with its last number at 255, as home
## networks are /24) and to 127.0.0.1 (two copies on the same computer); when a room is heard both
## from the network and from 127.0.0.1 the network address is kept.
##
## Broadcasts stay inside the local network (the same Wi-Fi): rooms across the internet are joined
## by address or invite code.

signal rooms_changed

const PORT: int = 47801
const QUERY_PORT: int = 47802
const MAGIC: String = "TSRLAN1"
const QUERY_MAGIC: String = "TSRQRY1"
const ANNOUNCE_INTERVAL_MS: int = 1000
const QUERY_INTERVAL_MS: int = 1000
const ROOM_TIMEOUT_MS: int = 3500
const LOOPBACK: String = "127.0.0.1"
const BROADCAST: String = "255.255.255.255"


## A room heard on the network.
class Room:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var players: int = 0
	var max_players: int = 0
	var address: String = ""
	var port: int = 0
	var heard_ms: int = 0


var rooms: Array[Room] = []

var _sender: PacketPeerUDP = null
var _queries: PacketPeerUDP = null
var _listener: PacketPeerUDP = null
var _next_announce_ms: int = 0
var _next_query_ms: int = 0
var _game_id: String = ""
var _targets: PackedStringArray = PackedStringArray()


## A new room id, to tell the rooms of several hosts with the same name apart.
static func new_room_id() -> String:
	return "%08x" % (randi() & 0x7fffffff)


## Where broadcasts go: everyone, each local network's broadcast address, and this computer.
static func broadcast_targets() -> PackedStringArray:
	var targets: PackedStringArray = [BROADCAST]
	for address: String in IP.get_local_addresses():
		var parts: PackedStringArray = address.split(".")
		if parts.size() == 4 and parts[0] != "127" and not address.begins_with("169.254."):
			var subnet: String = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not targets.has(subnet):
				targets.append(subnet)
	targets.append(LOOPBACK)
	return targets


## Called every frame while hosting: answers the queries that arrived, and sends the announcement
## when a second has gone by since the last one.
func announce(game_id: String, room_id: String, host_name: String, players: int, max_players: int, enet_port: int) -> void:
	if _sender == null:
		_sender = _open_socket(0)
		_targets = broadcast_targets()
		if _sender == null:
			return
	if _queries == null:
		_queries = _open_socket(QUERY_PORT)
	var body: Dictionary = {"g": game_id, "r": room_id, "n": host_name, "p": players, "m": max_players, "port": enet_port}
	var packet: PackedByteArray = (MAGIC + JSON.stringify(body)).to_utf8_buffer()
	if _queries != null:
		while _queries.get_available_packet_count() > 0:
			var query: PackedByteArray = _queries.get_packet()
			if query.get_string_from_utf8() == QUERY_MAGIC + game_id:
				_queries.set_dest_address(_queries.get_packet_ip(), _queries.get_packet_port())
				_queries.put_packet(packet)
	var now: int = Time.get_ticks_msec()
	if now < _next_announce_ms:
		return
	_next_announce_ms = now + ANNOUNCE_INTERVAL_MS
	_send_all(_sender, packet, PORT)


## Starts looking for the rooms of `game_id`: on `PORT` when it is free, else on any port (then only
## the hosts' answers to the queries arrive).
func listen(game_id: String) -> Error:
	stop_listening()
	_game_id = game_id
	_targets = broadcast_targets()
	_listener = _open_socket(PORT)
	if _listener == null:
		_listener = _open_socket(0)
	_next_query_ms = 0
	return OK if _listener != null else ERR_CANT_OPEN


func is_listening() -> bool:
	return _listener != null


## Whether this game hears the announcements too (it got `PORT`), not only the answers.
func hears_announcements() -> bool:
	return _listener != null and _listener.is_bound() and _listener.get_local_port() == PORT


## Sends the query when it is time, reads what arrived and forgets the rooms that went quiet; emits
## `rooms_changed` when the list or a room's players changed.
func poll() -> void:
	if _listener == null:
		return
	var now: int = Time.get_ticks_msec()
	if now >= _next_query_ms:
		_next_query_ms = now + QUERY_INTERVAL_MS
		_send_all(_listener, (QUERY_MAGIC + _game_id).to_utf8_buffer(), QUERY_PORT)
	var changed: bool = false
	while _listener.get_available_packet_count() > 0:
		var packet: PackedByteArray = _listener.get_packet()
		var address: String = _listener.get_packet_ip()
		changed = _heard(packet, address, now) or changed
	for i: int in range(rooms.size() - 1, -1, -1):
		if now - rooms[i].heard_ms > ROOM_TIMEOUT_MS:
			rooms.remove_at(i)
			changed = true
	if changed:
		rooms_changed.emit()


func _open_socket(port: int) -> PacketPeerUDP:
	var socket: PacketPeerUDP = PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	if socket.bind(port) != OK:
		return null
	return socket


func _send_all(socket: PacketPeerUDP, packet: PackedByteArray, port: int) -> void:
	for address: String in _targets:
		socket.set_dest_address(address, port)
		socket.put_packet(packet)


func _heard(packet: PackedByteArray, address: String, now: int) -> bool:
	var text: String = packet.get_string_from_utf8()
	if not text.begins_with(MAGIC):
		return false
	var parsed: Variant = JSON.parse_string(text.substr(MAGIC.length()))
	if not parsed is Dictionary:
		return false
	var body: Dictionary = parsed as Dictionary
	if str(body.get("g", "")) != _game_id or str(body.get("r", "")).is_empty():
		return false
	var id: String = str(body.get("r", ""))
	var room: Room = null
	for known: Room in rooms:
		if known.id == id:
			room = known
	var added: bool = room == null
	if added:
		room = Room.new()
		room.id = id
		rooms.append(room)
	var before: String = "%s %d %d %s" % [room.name, room.players, room.max_players, room.address]
	room.name = str(body.get("n", "")).left(24)
	room.players = int(body.get("p", 0))
	room.max_players = int(body.get("m", 0))
	room.port = int(body.get("port", TNetEnetTransport.DEFAULT_PORT))
	if room.address.is_empty() or room.address == LOOPBACK or address != LOOPBACK:
		room.address = address
	room.heard_ms = now
	return added or before != "%s %d %d %s" % [room.name, room.players, room.max_players, room.address]


func stop_listening() -> void:
	if _listener != null:
		_listener.close()
	_listener = null
	if not rooms.is_empty():
		rooms.clear()
		rooms_changed.emit()


func close() -> void:
	stop_listening()
	for socket: PacketPeerUDP in [_sender, _queries]:
		if socket != null:
			socket.close()
	_sender = null
	_queries = null
