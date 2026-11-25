class_name TNetDelayRelay
extends RefCounted
## A UDP relay for tests that makes a connection look far away: every datagram between one client
## and a server waits `one_way_ms` plus up to `jitter_ms` (in order, as on a real route), and a share
## `loss` of them is dropped. The client sends to `listen_port`; the relay forwards to `target_port`.
## It runs on its own thread, polling every 0.25 ms, so the delay does not depend on frames.

var one_way_ms: float = 0.0
var jitter_ms: float = 0.0
var loss: float = 0.0
var listen_port: int = 0
var target_port: int = 0
var forwarded: int = 0
var dropped: int = 0

var _front: PacketPeerUDP = PacketPeerUDP.new()
var _back: PacketPeerUDP = PacketPeerUDP.new()
var _client_ip: String = ""
var _client_port: int = 0
var _up: Array[Array] = []
var _down: Array[Array] = []
var _last_up: int = 0
var _last_down: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _thread: Thread = Thread.new()
var _running: bool = false


func _init(p_listen: int, p_target: int, p_one_way_ms: float, p_jitter_ms: float, p_loss: float, seed: int = 1) -> void:
	listen_port = p_listen
	target_port = p_target
	one_way_ms = p_one_way_ms
	jitter_ms = p_jitter_ms
	loss = p_loss
	_rng.seed = seed


func start() -> Error:
	var err: Error = _front.bind(listen_port, "127.0.0.1")
	if err != OK:
		return err
	err = _back.bind(0, "127.0.0.1")
	if err != OK:
		_front.close()
		return err
	_back.set_dest_address("127.0.0.1", target_port)
	_running = true
	return _thread.start(_loop)


func stop() -> void:
	if not _running:
		return
	_running = false
	_thread.wait_to_finish()
	_front.close()
	_back.close()


func _due(last: int) -> int:
	var at: int = Time.get_ticks_usec() + int((one_way_ms + _rng.randf() * jitter_ms) * 1000.0)
	return maxi(at, last)


func _loop() -> void:
	while _running:
		while _front.get_available_packet_count() > 0:
			var data: PackedByteArray = _front.get_packet()
			_client_ip = _front.get_packet_ip()
			_client_port = _front.get_packet_port()
			if _rng.randf() < loss:
				dropped += 1
				continue
			_last_up = _due(_last_up)
			_up.append([_last_up, data])
		while _back.get_available_packet_count() > 0:
			var data: PackedByteArray = _back.get_packet()
			if _rng.randf() < loss:
				dropped += 1
				continue
			_last_down = _due(_last_down)
			_down.append([_last_down, data])
		var now: int = Time.get_ticks_usec()
		while not _up.is_empty() and _up[0][0] <= now:
			_back.put_packet(_up.pop_front()[1])
			forwarded += 1
		if not _client_ip.is_empty():
			_front.set_dest_address(_client_ip, _client_port)
			while not _down.is_empty() and _down[0][0] <= now:
				_front.put_packet(_down.pop_front()[1])
				forwarded += 1
		OS.delay_usec(250)
