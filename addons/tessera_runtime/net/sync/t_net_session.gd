class_name TNetSession
extends RefCounted
## A lobby-less multiplayer session over any MultiplayerPeer. The host (peer 1) is the authority;
## clients only talk to it. A handshake checks the protocol version and the game id before a peer
## counts as joined; it also carries the player's display name and appearance (a res:// sprite
## sheet path), both sanitized on every peer, and the host's answer carries its world rules
## (players_pass_through), which clients adopt. Messages are raw byte packets whose first byte is a channel id: 0 is the
## session itself, 1..31 are reserved for the runtime (1 is TNetWorldSync) and modules register
## their own channels from CHANNEL_CUSTOM_START. Call poll() once per 60 Hz tick.

signal started
signal failed(reason: String)
signal ended(reason: String)
signal player_joined(peer_id: int, player_name: String)
signal player_left(peer_id: int)

const PROTOCOL_VERSION: int = 5
const MAGIC: int = 0x54
const AUTHORITY: int = 1

const CHANNEL_SESSION: int = 0
const CHANNEL_WORLD: int = 1
const CHANNEL_CUSTOM_START: int = 32
const CHANNEL_MAX: int = 255

const IDLE: int = 0
const CONNECTING: int = 1
const ONLINE: int = 2

const AUTH_OK: int = 0
const AUTH_VERSION: int = 1
const AUTH_GAME: int = 2
const AUTH_FULL: int = 3
const AUTH_MALFORMED: int = 4
const AUTH_CLOSED: int = 5

const MSG_PEER_LIST: int = 1
const MSG_PEER_JOINED: int = 2
const MSG_PEER_LEFT: int = 3
const MSG_PING: int = 4

const WORLD_FLAG_PLAYERS_PASS_THROUGH: int = 1

const KICK_DELAY_TICKS: int = 30
const NAME_MAX_LENGTH: int = 24
const APPEARANCE_MAX_LENGTH: int = 200
const DEFAULT_NAME: String = "Player"

const REASON_LEFT: String = "NET_REASON_LEFT"
const REASON_HOST_DISCONNECTED: String = "NET_REASON_HOST_DISCONNECTED"
const REASON_CONNECTION_LOST: String = "NET_REASON_CONNECTION_LOST"
const REASON_COULD_NOT_CONNECT: String = "NET_REASON_COULD_NOT_CONNECT"
const REASON_CONNECTION_TIMED_OUT: String = "NET_REASON_CONNECTION_TIMED_OUT"
const REASON_HANDSHAKE_TIMED_OUT: String = "NET_REASON_HANDSHAKE_TIMED_OUT"
const AUTH_REASONS: Dictionary[int, String] = {
	AUTH_VERSION: "NET_REASON_VERSION",
	AUTH_GAME: "NET_REASON_GAME",
	AUTH_FULL: "NET_REASON_FULL",
	AUTH_MALFORMED: "NET_REASON_MALFORMED",
	AUTH_CLOSED: "NET_REASON_CLOSED",
}
const REASON_REJECTED: String = "NET_REASON_REJECTED"

var game_id: String = ""
var player_name: String = DEFAULT_NAME
var player_appearance: String = ""
var max_players: int = 8
var accept_new_players: bool = true
var players_pass_through: bool = true
var connect_timeout_ticks: int = 600
var peer_timeout_ticks: int = 600
var ping_interval_ticks: int = 60
var api: SceneMultiplayer
var state: int = IDLE
var is_host: bool = false
var dedicated: bool = false
var tick: int = 0
var last_reason: String = ""
var packets_sent: int = 0
var packets_received: int = 0
var bytes_sent: int = 0
var bytes_received: int = 0

var _players: Dictionary[int, String] = {}
var _pending_names: Dictionary[int, String] = {}
var _appearances: Dictionary[int, String] = {}
var _pending_appearances: Dictionary[int, String] = {}
var _channels: Dictionary[int, Callable] = {}
var _last_heard: Dictionary[int, int] = {}
var _kicks: Dictionary[int, int] = {}
var _connect_tick: int = 0
var _polling: bool = false
var _deferred_end: String = ""
var _ping_packet: PackedByteArray = PackedByteArray([CHANNEL_SESSION, MSG_PING])
var _expired: Array[int] = []


static func reason_key(code: int) -> String:
	return AUTH_REASONS.get(code, REASON_REJECTED)


static func reason_text(code: int) -> String:
	return String(TranslationServer.translate(reason_key(code)))


static func sanitize_name(text: String, fallback: String = DEFAULT_NAME) -> String:
	var source: String = text.left(NAME_MAX_LENGTH * 4)
	var out: PackedStringArray = PackedStringArray()
	for i: int in source.length():
		if not _is_hidden_char(source.unicode_at(i)):
			out.append(source[i])
	var clean: String = "".join(out).strip_edges().left(NAME_MAX_LENGTH).strip_edges()
	return clean if not clean.is_empty() else fallback


static func sanitize_appearance(path: String) -> String:
	if path.length() > APPEARANCE_MAX_LENGTH or not path.begins_with("res://"):
		return ""
	if path.get_file().is_empty() or path.contains("..") or path.contains("\\"):
		return ""
	for i: int in path.length():
		if _is_hidden_char(path.unicode_at(i)):
			return ""
	return path


static func _is_hidden_char(c: int) -> bool:
	return c < 32 or (c >= 127 and c < 160) or (c >= 0x200B and c <= 0x200F) or (c >= 0x2028 and c <= 0x202E) \
		or (c >= 0x2060 and c <= 0x206F) or c == 0xFEFF


func host(peer: MultiplayerPeer, p_dedicated: bool = false) -> Error:
	if state != IDLE:
		return ERR_ALREADY_IN_USE
	if peer == null or peer.get_unique_id() != AUTHORITY:
		return ERR_INVALID_PARAMETER
	is_host = true
	dedicated = p_dedicated
	_setup(peer)
	if not dedicated:
		_players[AUTHORITY] = sanitize_name(player_name)
		_appearances[AUTHORITY] = sanitize_appearance(player_appearance)
	state = ONLINE
	started.emit()
	return OK


func join(peer: MultiplayerPeer) -> Error:
	if state != IDLE:
		return ERR_ALREADY_IN_USE
	if peer == null or peer.get_unique_id() == AUTHORITY:
		return ERR_INVALID_PARAMETER
	is_host = false
	dedicated = false
	_setup(peer)
	state = CONNECTING
	_connect_tick = tick
	return OK


func leave(reason: String = REASON_LEFT) -> void:
	if state == IDLE:
		return
	if _polling:
		_deferred_end = reason
		return
	if api != null and api.multiplayer_peer != null:
		api.multiplayer_peer.close()
	_end(reason)


func is_active() -> bool:
	return state != IDLE


func is_online() -> bool:
	return state == ONLINE


func is_authority() -> bool:
	return state == ONLINE and is_host


func local_peer_id() -> int:
	if api == null or api.multiplayer_peer == null:
		return 0
	return api.get_unique_id()


func players() -> Dictionary[int, String]:
	return _players


func player_name_of(peer_id: int) -> String:
	return _players.get(peer_id, "")


func appearance_of(peer_id: int) -> String:
	return _appearances.get(peer_id, "")


func register_channel(channel: int, handler: Callable) -> Error:
	if channel <= CHANNEL_SESSION or channel > CHANNEL_MAX:
		return ERR_INVALID_PARAMETER
	if _channels.has(channel):
		return ERR_ALREADY_EXISTS
	_channels[channel] = handler
	return OK


func unregister_channel(channel: int) -> void:
	_channels.erase(channel)


func send(peer_id: int, packet: PackedByteArray, reliable: bool = true) -> Error:
	if api == null or api.multiplayer_peer == null or state != ONLINE:
		return ERR_UNCONFIGURED
	var mode: MultiplayerPeer.TransferMode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable \
		else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	var err: Error = api.send_bytes(packet, peer_id, mode, 0)
	if err == OK:
		packets_sent += 1
		bytes_sent += packet.size()
	return err


func send_to_authority(packet: PackedByteArray, reliable: bool = true) -> Error:
	return send(AUTHORITY, packet, reliable)


func broadcast(packet: PackedByteArray, exclude: int = 0, reliable: bool = true) -> void:
	if not is_host:
		return
	for id: int in _players:
		if id != AUTHORITY and id != exclude:
			send(id, packet, reliable)


func poll() -> void:
	if api == null:
		return
	tick += 1
	_polling = true
	api.poll()
	_polling = false
	if not _deferred_end.is_empty():
		var reason: String = _deferred_end
		_deferred_end = ""
		_fail(reason)
		return
	if state == CONNECTING and connect_timeout_ticks > 0 and tick - _connect_tick > connect_timeout_ticks:
		_fail(REASON_CONNECTION_TIMED_OUT)
		return
	if state != ONLINE:
		return
	if not _kicks.is_empty():
		for id: int in _kicks:
			if tick >= _kicks[id]:
				_expired.append(id)
		for id: int in _expired:
			_kicks.erase(id)
			_drop_peer(id)
		_expired.clear()
	if ping_interval_ticks > 0 and tick % ping_interval_ticks == 0:
		if is_host:
			for id: int in _last_heard:
				send(id, _ping_packet, false)
		else:
			send(AUTHORITY, _ping_packet, false)
	if peer_timeout_ticks > 0:
		for id: int in _last_heard:
			if tick - _last_heard[id] > peer_timeout_ticks:
				_expired.append(id)
		if not _expired.is_empty():
			if not is_host:
				_expired.clear()
				leave(REASON_CONNECTION_LOST)
				return
			for id: int in _expired:
				_drop_peer(id)
			_expired.clear()


func _setup(peer: MultiplayerPeer) -> void:
	api = SceneMultiplayer.new()
	api.root_path = NodePath("/root")
	api.server_relay = false
	api.allow_object_decoding = false
	api.auth_callback = _on_auth
	api.auth_timeout = maxf(connect_timeout_ticks / 60.0, 1.0)
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_authentication_failed)
	api.peer_connected.connect(_on_peer_connected)
	api.peer_disconnected.connect(_on_peer_disconnected)
	api.peer_packet.connect(_on_peer_packet)
	api.connected_to_server.connect(_on_connected_to_server)
	api.connection_failed.connect(_on_connection_failed)
	api.server_disconnected.connect(_on_server_disconnected)
	api.multiplayer_peer = peer
	_players.clear()
	_pending_names.clear()
	_appearances.clear()
	_pending_appearances.clear()
	_last_heard.clear()
	_kicks.clear()


func _end(reason: String) -> void:
	if _polling:
		_deferred_end = reason
		return
	var was_online: bool = state == ONLINE
	state = IDLE
	var old: SceneMultiplayer = api
	api = null
	if old != null:
		old.peer_authenticating.disconnect(_on_peer_authenticating)
		old.peer_authentication_failed.disconnect(_on_authentication_failed)
		old.peer_connected.disconnect(_on_peer_connected)
		old.peer_disconnected.disconnect(_on_peer_disconnected)
		old.peer_packet.disconnect(_on_peer_packet)
		old.connected_to_server.disconnect(_on_connected_to_server)
		old.connection_failed.disconnect(_on_connection_failed)
		old.server_disconnected.disconnect(_on_server_disconnected)
		old.auth_callback = Callable()
		old.multiplayer_peer = null
	_players.clear()
	_pending_names.clear()
	_appearances.clear()
	_pending_appearances.clear()
	_last_heard.clear()
	_kicks.clear()
	last_reason = reason
	var text: String = String(TranslationServer.translate(reason))
	if was_online:
		ended.emit(text)
	else:
		failed.emit(text)


func _fail(reason: String) -> void:
	if _polling:
		_deferred_end = reason
		return
	if api != null and api.multiplayer_peer != null:
		api.multiplayer_peer.close()
	_end(reason)


func _drop_peer(id: int) -> void:
	if api != null and api.multiplayer_peer != null:
		var mp: MultiplayerPeer = api.multiplayer_peer
		if mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			mp.disconnect_peer(id)
	_remove_player(id)


func _remove_player(id: int) -> void:
	_last_heard.erase(id)
	_pending_names.erase(id)
	_pending_appearances.erase(id)
	_appearances.erase(id)
	if _players.erase(id):
		if is_host:
			var packet: StreamPeerBuffer = StreamPeerBuffer.new()
			packet.put_u8(CHANNEL_SESSION)
			packet.put_u8(MSG_PEER_LEFT)
			packet.put_u32(id)
			broadcast(packet.data_array, id)
		player_left.emit(id)


func _handshake(result: int) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(MAGIC)
	b.put_u16(PROTOCOL_VERSION)
	TNetCodec.put_str8(b, game_id)
	if is_host:
		b.put_u8(result)
		b.put_u8(WORLD_FLAG_PLAYERS_PASS_THROUGH if players_pass_through else 0)
	else:
		TNetCodec.put_str8(b, sanitize_name(player_name))
		TNetCodec.put_str8(b, sanitize_appearance(player_appearance))
	return b.data_array


func _on_peer_authenticating(id: int) -> void:
	if not is_host and id == AUTHORITY:
		api.send_auth(AUTHORITY, _handshake(AUTH_OK))


func _on_auth(id: int, data: PackedByteArray) -> void:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = data
	var ok_header: bool = data.size() >= 4 and b.get_u8() == MAGIC
	var version: int = b.get_u16() if ok_header else -1
	var remote_game: String = TNetCodec.get_str8(b) if ok_header else ""
	if is_host:
		var result: int = AUTH_OK
		var remote_name: String = TNetCodec.get_str8(b) if ok_header else ""
		var remote_appearance: String = TNetCodec.get_str8(b) if ok_header else ""
		if not ok_header:
			result = AUTH_MALFORMED
		elif version != PROTOCOL_VERSION:
			result = AUTH_VERSION
		elif remote_game != game_id:
			result = AUTH_GAME
		elif not accept_new_players:
			result = AUTH_CLOSED
		elif _players.size() + _pending_names.size() >= max_players:
			result = AUTH_FULL
		api.send_auth(id, _handshake(result))
		if result == AUTH_OK:
			_pending_names[id] = sanitize_name(remote_name, "%s %d" % [DEFAULT_NAME, id])
			_pending_appearances[id] = sanitize_appearance(remote_appearance)
			api.complete_auth(id)
		else:
			_kicks[id] = tick + KICK_DELAY_TICKS
		return
	if id != AUTHORITY:
		return
	var host_result: int = b.get_u8() if ok_header and b.get_available_bytes() > 0 else AUTH_MALFORMED
	if ok_header and version != PROTOCOL_VERSION:
		host_result = AUTH_VERSION
	elif ok_header and remote_game != game_id:
		host_result = AUTH_GAME
	elif host_result == AUTH_OK and b.get_available_bytes() < 1:
		host_result = AUTH_MALFORMED
	if host_result == AUTH_OK:
		players_pass_through = (b.get_u8() & WORLD_FLAG_PLAYERS_PASS_THROUGH) != 0
		api.complete_auth(AUTHORITY)
	else:
		_fail(reason_key(host_result))


func _on_authentication_failed(id: int) -> void:
	if is_host:
		_pending_names.erase(id)
		_pending_appearances.erase(id)
		_kicks.erase(id)
		_last_heard.erase(id)
		return
	if id == AUTHORITY and state == CONNECTING:
		_fail(REASON_HANDSHAKE_TIMED_OUT)


func _on_peer_connected(id: int) -> void:
	_last_heard[id] = tick
	if not is_host:
		return
	var player: String = _pending_names.get(id, "%s %d" % [DEFAULT_NAME, id])
	var look: String = _pending_appearances.get(id, "")
	_pending_names.erase(id)
	_pending_appearances.erase(id)
	_players[id] = player
	_appearances[id] = look
	var list: StreamPeerBuffer = StreamPeerBuffer.new()
	list.put_u8(CHANNEL_SESSION)
	list.put_u8(MSG_PEER_LIST)
	list.put_u16(_players.size())
	for pid: int in _players:
		list.put_u32(pid)
		TNetCodec.put_str8(list, _players[pid])
		TNetCodec.put_str8(list, _appearances.get(pid, ""))
	send(id, list.data_array)
	var joined: StreamPeerBuffer = StreamPeerBuffer.new()
	joined.put_u8(CHANNEL_SESSION)
	joined.put_u8(MSG_PEER_JOINED)
	joined.put_u32(id)
	TNetCodec.put_str8(joined, player)
	TNetCodec.put_str8(joined, look)
	broadcast(joined.data_array, id)
	player_joined.emit(id, player)


func _on_peer_disconnected(id: int) -> void:
	if is_host:
		_remove_player(id)


func _on_connected_to_server() -> void:
	if state != CONNECTING:
		return
	state = ONLINE
	_players[local_peer_id()] = sanitize_name(player_name)
	_appearances[local_peer_id()] = sanitize_appearance(player_appearance)
	started.emit()


func _on_connection_failed() -> void:
	if state == CONNECTING:
		_end(REASON_COULD_NOT_CONNECT)


func _on_server_disconnected() -> void:
	if state == CONNECTING:
		_end(REASON_COULD_NOT_CONNECT)
	elif state == ONLINE:
		_end(REASON_HOST_DISCONNECTED)


func _on_peer_packet(id: int, packet: PackedByteArray) -> void:
	packets_received += 1
	bytes_received += packet.size()
	_last_heard[id] = tick
	if packet.is_empty():
		return
	var channel: int = packet[0]
	if channel == CHANNEL_SESSION:
		if not is_host and id == AUTHORITY and packet.size() >= 2:
			_on_session_message(packet)
		return
	var handler: Callable = _channels.get(channel, Callable())
	if handler.is_valid():
		handler.call(id, packet)


func _on_session_message(packet: PackedByteArray) -> void:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(1)
	var kind: int = b.get_u8()
	var me: int = local_peer_id()
	match kind:
		MSG_PEER_LIST:
			var count: int = b.get_u16()
			for i: int in count:
				if b.get_available_bytes() < 4:
					return
				_add_remote_player(b, me)
		MSG_PEER_JOINED:
			if b.get_available_bytes() >= 4:
				_add_remote_player(b, me)
		MSG_PEER_LEFT:
			var id: int = b.get_u32()
			_appearances.erase(id)
			if _players.erase(id):
				player_left.emit(id)


func _add_remote_player(b: StreamPeerBuffer, me: int) -> void:
	var id: int = b.get_u32()
	var player: String = sanitize_name(TNetCodec.get_str8(b), "%s %d" % [DEFAULT_NAME, id])
	var look: String = sanitize_appearance(TNetCodec.get_str8(b))
	if id == me or id == 0 or _players.has(id):
		return
	_players[id] = player
	_appearances[id] = look
	player_joined.emit(id, player)
