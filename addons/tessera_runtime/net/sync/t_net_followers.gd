class_name TNetFollowers
extends RefCounted
## Tells every peer of a session which followers each player has (`TFollowers.looks()`: a sheet
## path and flags per follower), so each peer draws them behind that player's remote actor. Runtime
## channel `CHANNEL` (2). A peer sends its own list when it changes; the host keeps every list,
## relays it to the others and sends all of them to a peer that joins.
##
## `MSG_LOOKS`: `2, 1, u32 peer, u8 count, count × (u8 flags, u8 length, path bytes)`.

signal looks_changed(peer_id: int)

const CHANNEL: int = 2
const MSG_LOOKS: int = 1
const MAX_PATH_BYTES: int = 255

var session: TNetSession = null

var _looks: Dictionary[int, Array] = {}
var _sent: Array[Dictionary] = []
var _sent_once: bool = false


func _init(p_session: TNetSession) -> void:
	session = p_session
	session.register_channel(CHANNEL, _on_packet)
	session.player_joined.connect(_on_joined)
	session.player_left.connect(_on_left)
	session.ended.connect(_on_ended)


func dispose() -> void:
	if session == null:
		return
	session.unregister_channel(CHANNEL)
	if session.player_joined.is_connected(_on_joined):
		session.player_joined.disconnect(_on_joined)
	if session.player_left.is_connected(_on_left):
		session.player_left.disconnect(_on_left)
	if session.ended.is_connected(_on_ended):
		session.ended.disconnect(_on_ended)
	session = null


## The followers a peer has, as it last sent them.
func looks_of(peer_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for look: Variant in _looks.get(peer_id, []):
		out.append(look as Dictionary)
	return out


## Sends the local player's followers when they differ from what was sent.
func set_local(looks: Array[Dictionary]) -> void:
	if session == null or not session.is_online():
		return
	if _sent_once and looks == _sent:
		return
	_sent = looks.duplicate(true)
	_sent_once = true
	var me: int = session.local_peer_id()
	_looks[me] = _sent.duplicate(true)
	var packet: PackedByteArray = encode(me, _sent)
	if session.is_authority():
		session.broadcast(packet)
	else:
		session.send_to_authority(packet)


## Makes the next `set_local` send even an unchanged list (a new session, a new map).
func resend() -> void:
	_sent_once = false


static func encode(peer_id: int, looks: Array[Dictionary]) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(CHANNEL)
	b.put_u8(MSG_LOOKS)
	b.put_u32(peer_id)
	var count: int = mini(looks.size(), TFollowers.MAX_LOOKS)
	b.put_u8(count)
	for i: int in count:
		var bytes: PackedByteArray = String(looks[i].get("path", "")).to_utf8_buffer()
		if bytes.size() > MAX_PATH_BYTES:
			bytes = PackedByteArray()
		b.put_u8(int(looks[i].get("flags", 0)) & 0xFF)
		b.put_u8(bytes.size())
		b.put_data(bytes)
	return b.data_array


static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() < 7 or packet[1] != MSG_LOOKS:
		return {}
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(2)
	var peer: int = b.get_u32()
	var count: int = mini(b.get_u8(), TFollowers.MAX_LOOKS)
	var looks: Array[Dictionary] = []
	for i: int in count:
		if b.get_available_bytes() < 2:
			return {}
		var flags: int = b.get_u8()
		var length: int = b.get_u8()
		if b.get_available_bytes() < length:
			return {}
		var path: String = TNetSession.sanitize_appearance((b.get_data(length)[1] as PackedByteArray).get_string_from_utf8())
		looks.append({"path": path, "flags": flags})
	return {"peer": peer, "looks": looks}


func _on_packet(from: int, packet: PackedByteArray) -> void:
	var message: Dictionary = decode(packet)
	if message.is_empty():
		return
	var looks: Array[Dictionary] = message["looks"]
	var peer: int = int(message["peer"])
	if session.is_authority():
		peer = from
		session.broadcast(encode(peer, looks), from)
	elif from != TNetSession.AUTHORITY or peer == session.local_peer_id():
		return
	_looks[peer] = looks
	looks_changed.emit(peer)


func _on_joined(peer_id: int, _player_name: String) -> void:
	if not session.is_authority():
		return
	for id: int in _looks:
		if id != peer_id:
			session.send(peer_id, encode(id, looks_of(id)))


func _on_left(peer_id: int) -> void:
	if _looks.erase(peer_id):
		looks_changed.emit(peer_id)


func _on_ended(_reason: String) -> void:
	_looks.clear()
	_sent = []
	_sent_once = false
