class_name TNetLoopback
extends RefCounted
## In-memory network for tests and offline play. Peers created from one hub exchange packets with a
## latency counted in hub ticks: call advance() once per game tick. Clients talk only to the server
## (peer 1), like every Tessera transport.

var latency: int = 0
var tick: int = 0

var _peers: Dictionary[int, TNetLoopbackPeer] = {}


func create_server() -> TNetLoopbackPeer:
	var peer := TNetLoopbackPeer.new()
	peer.setup(self, 1)
	_peers[1] = peer
	return peer


func create_client(peer_id: int) -> TNetLoopbackPeer:
	var peer := TNetLoopbackPeer.new()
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
	target.schedule_packet(tick + latency, from, packet, channel, mode)


func notify_disconnect(from: int, to: int) -> void:
	var target: TNetLoopbackPeer = _peers.get(to)
	if target != null and not target.is_closed():
		target.schedule_event(tick + latency, TNetLoopbackPeer.EVENT_DISCONNECTED, from)


func drop(peer_id: int) -> void:
	var peer: TNetLoopbackPeer = _peers.get(peer_id)
	if peer != null:
		peer.cut()
