class_name TNetLoopbackPeer
extends MultiplayerPeerExtension
## One end of a TNetLoopback network. Behaves like a MultiplayerPeer whose packets arrive after the
## hub latency, in order.

const EVENT_CONNECTED: int = 0
const EVENT_DISCONNECTED: int = 1
const EVENT_FAILED: int = 2
const EVENT_PACKET: int = 3

var _hub: WeakRef
var unique_id: int = 0

var _status: ConnectionStatus = CONNECTION_CONNECTING
var _queue: Array[Array] = []
var _ready: Array[Array] = []
var _links: Dictionary[int, bool] = {}
var _target: int = 0
var _channel: int = 0
var _mode: TransferMode = TRANSFER_MODE_RELIABLE
var _refusing: bool = false
var _cut: bool = false


func setup(p_hub: TNetLoopback, p_id: int) -> void:
	_hub = weakref(p_hub)
	unique_id = p_id
	if p_id == 1:
		_status = CONNECTION_CONNECTED


func hub() -> TNetLoopback:
	return _hub.get_ref() as TNetLoopback if _hub != null else null


func is_closed() -> bool:
	return _status == CONNECTION_DISCONNECTED or _cut


func schedule_event(due: int, kind: int, peer_id: int) -> void:
	_insert([due, kind, peer_id])


func schedule_packet(due: int, from: int, packet: PackedByteArray, channel: int, mode: int) -> void:
	_insert([due, EVENT_PACKET, from, packet, channel, mode])


func _insert(entry: Array) -> void:
	var i: int = _queue.size()
	while i > 0 and int(_queue[i - 1][0]) > int(entry[0]):
		i -= 1
	_queue.insert(i, entry)


func cut() -> void:
	_cut = true
	_queue.clear()
	_ready.clear()


func _poll() -> void:
	var h: TNetLoopback = hub()
	if _cut or h == null:
		return
	while not _queue.is_empty() and int(_queue[0][0]) <= h.tick:
		var entry: Array = _queue.pop_front()
		var kind: int = entry[1]
		var peer_id: int = entry[2]
		match kind:
			EVENT_PACKET:
				if _links.has(peer_id):
					_ready.append(entry)
			EVENT_CONNECTED:
				_links[peer_id] = true
				if unique_id != 1:
					_status = CONNECTION_CONNECTED
				peer_connected.emit(peer_id)
			EVENT_DISCONNECTED:
				if _links.erase(peer_id):
					peer_disconnected.emit(peer_id)
				if unique_id != 1:
					_status = CONNECTION_DISCONNECTED
			EVENT_FAILED:
				_status = CONNECTION_DISCONNECTED


func _get_available_packet_count() -> int:
	return _ready.size()


func _get_packet_script() -> PackedByteArray:
	if _ready.is_empty():
		return PackedByteArray()
	var entry: Array = _ready.pop_front()
	return entry[3]


func _put_packet_script(p_buffer: PackedByteArray) -> Error:
	var h: TNetLoopback = hub()
	if _cut or h == null or _status != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if unique_id != 1:
		if _links.has(1) and (_target == 0 or _target == 1):
			h.deliver(unique_id, 1, p_buffer, _channel, _mode)
		return OK
	if _target > 0:
		if _links.has(_target):
			h.deliver(1, _target, p_buffer, _channel, _mode)
		return OK
	for id: int in _links:
		if id != -_target:
			h.deliver(1, id, p_buffer, _channel, _mode)
	return OK


func _get_packet_peer() -> int:
	return int(_ready[0][2]) if not _ready.is_empty() else 0


func _get_packet_channel() -> int:
	return int(_ready[0][4]) if not _ready.is_empty() else 0


func _get_packet_mode() -> TransferMode:
	return (int(_ready[0][5]) if not _ready.is_empty() else TRANSFER_MODE_RELIABLE) as TransferMode


func _get_max_packet_size() -> int:
	return 1 << 20


func _set_transfer_channel(p_channel: int) -> void:
	_channel = p_channel


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(p_mode: TransferMode) -> void:
	_mode = p_mode


func _get_transfer_mode() -> TransferMode:
	return _mode


func _set_target_peer(p_peer: int) -> void:
	_target = p_peer


func _is_server() -> bool:
	return unique_id == 1


func _get_unique_id() -> int:
	return unique_id


func _get_connection_status() -> ConnectionStatus:
	return _status


func _set_refuse_new_connections(p_enable: bool) -> void:
	_refusing = p_enable


func _is_refusing_new_connections() -> bool:
	return _refusing


func _is_server_relay_supported() -> bool:
	return false


func _disconnect_peer(p_peer: int, _p_force: bool) -> void:
	var h: TNetLoopback = hub()
	if _cut or h == null:
		return
	if _links.erase(p_peer):
		h.notify_disconnect(unique_id, p_peer)
		peer_disconnected.emit(p_peer)


func _close() -> void:
	var h: TNetLoopback = hub()
	if h != null and not _cut:
		for id: int in _links.keys():
			h.notify_disconnect(unique_id, id)
	_links.clear()
	_queue.clear()
	_ready.clear()
	_status = CONNECTION_DISCONNECTED
