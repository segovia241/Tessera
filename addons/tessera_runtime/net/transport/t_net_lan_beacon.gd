class_name TNetLanBeacon
extends RefCounted
## Finding games on the local network without typing an address. A host that plays over ENet sends
## a small UDP broadcast every second (`announce`, which `TesseraNetwork` calls while it hosts with
## `announce_on_lan` on): the game id, a room id, the host's name, how many players there are and
## the ENet port. A game looking for rooms (`listen`, then `poll` every frame) collects them in
## `rooms` with the address they came from, keeps only those of its own game id, and forgets a room
## not heard from for `ROOM_TIMEOUT_MS`. The announcement also goes to 127.0.0.1 so two copies on
## the same computer find each other; when a room is heard both ways the network address is kept.
##
## Broadcasts stay inside the local network (the same Wi-Fi): rooms across the internet are joined
## by address or invite code. Some networks (guest Wi-Fi, some phones' hotspots) block them.

signal rooms_changed

const PORT: int = 47801
const MAGIC: String = "TSRLAN1"
const ANNOUNCE_INTERVAL_MS: int = 1000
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
var _listener: PacketPeerUDP = null
var _next_announce_ms: int = 0
var _game_id: String = ""


## A new room id, to tell the rooms of several hosts with the same name apart.
static func new_room_id() -> String:
	return "%08x" % (randi() & 0x7fffffff)


## Sends the announcement when a second has gone by since the last one. Called every frame while
## hosting.
func announce(game_id: String, room_id: String, host_name: String, players: int, max_players: int, enet_port: int) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _next_announce_ms:
		return
	_next_announce_ms = now + ANNOUNCE_INTERVAL_MS
	if _sender == null:
		_sender = PacketPeerUDP.new()
		_sender.set_broadcast_enabled(true)
		if _sender.bind(0) != OK:
			_sender = null
			return
	var body: Dictionary = {"g": game_id, "r": room_id, "n": host_name, "p": players, "m": max_players, "port": enet_port}
	var packet: PackedByteArray = (MAGIC + JSON.stringify(body)).to_utf8_buffer()
	for address: String in [BROADCAST, LOOPBACK]:
		_sender.set_dest_address(address, PORT)
		_sender.put_packet(packet)


## Starts listening for the rooms of `game_id`.
func listen(game_id: String) -> Error:
	stop_listening()
	_game_id = game_id
	_listener = PacketPeerUDP.new()
	var err: Error = _listener.bind(PORT)
	if err != OK:
		_listener = null
	return err


func is_listening() -> bool:
	return _listener != null


## Reads what arrived and forgets the rooms that went quiet; emits `rooms_changed` when the list or
## a room's players changed.
func poll() -> void:
	if _listener == null:
		return
	var changed: bool = false
	var now: int = Time.get_ticks_msec()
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
	if _sender != null:
		_sender.close()
	_sender = null
