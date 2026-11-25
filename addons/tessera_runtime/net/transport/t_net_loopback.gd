class_name TNetLoopback
extends RefCounted
## In-memory network for tests and offline play. Peers created from one hub exchange packets with a
## latency counted in hub ticks, plus an optional random jitter that never reorders the packets
## between two peers: call advance() once per game tick. Clients talk only to the server (peer 1),
## like every Tessera transport.

var latency: int = 0
var jitter: int = 0
var tick: int = 0

var _peers: Dictionary[int, TNetLoopbackPeer] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _last_due: Dictionary[int, int] = {}


func set_jitter(ticks: int, rng_seed: int = 0) -> void:
	jitter = maxi(ticks, 0)
	_rng.seed = rng_seed


func create_server() -> TNetLoopbackPeer:
	var peer: TNetLoopbackPeer = TNetLoopbackPeer.new()
	peer.setup(self, 1)
	_peers[1] = peer
	return peer


func create_client(peer_id: int) -> TNetLoopbackPeer:
	var peer: TNetLoopbackPeer = TNetLoopbackPeer.new()
	peer.setup(self, peer_id)
	_peers[peer_id] = peer
	var server: TNetLoopbackPeer = _peers.get(1)
	if server == null or server.is_closed() or server.is_refusing_new_connections():
		peer.schedule_event(tick + latency, TNetLoopbackPeer.EVENT_FAILED, 1)
		return peer
	server.schedule_event(tick + latency, TNetLoopbackPeer.EVENT_CONNECTED, peer_id)
	peer.schedule_event(tick + latency * 2, TNetLoopbackPeer.EVENT_CONNECTED, 1)
	return peer


func advance(ticks: int = 1) -> void:
	tick += ticks


func get_peer(peer_id: int) -> TNetLoopbackPeer:
	return _peers.get(peer_id)


func deliver(from: int, to: int, packet: PackedByteArray, channel: int, mode: int) -> void:
	var target: TNetLoopbackPeer = _peers.get(to)
	if target == null or target.is_closed():
		return
	target.schedule_packet(_due(from, to), from, packet, channel, mode)


func notify_disconnect(from: int, to: int) -> void:
	var target: TNetLoopbackPeer = _peers.get(to)
	if target != null and not target.is_closed():
		target.schedule_event(_due(from, to), TNetLoopbackPeer.EVENT_DISCONNECTED, from)


func drop(peer_id: int) -> void:
	var peer: TNetLoopbackPeer = _peers.get(peer_id)
	if peer != null:
		peer.cut()


func _due(from: int, to: int) -> int:
	var due: int = tick + latency
	if jitter > 0:
		due += _rng.randi_range(0, jitter)
	var key: int = (from << 32) | to
	var last: int = _last_due.get(key, 0)
	if due < last:
		due = last
	_last_due[key] = due
	return due
