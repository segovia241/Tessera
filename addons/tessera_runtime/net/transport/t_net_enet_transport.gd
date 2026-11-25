class_name TNetEnetTransport
extends TNetTransport
## Direct UDP connection with ENet: LAN, or internet by public address. When hosting it can ask the
## router to forward the port with UPnP, on a background thread; upnp_finished reports whether the
## mapping worked and the router's public address. Without UPnP the host forwards the UDP port by
## hand. The router is reached through a TNetPortMapper (UPnP by default; tests inject a fake), and
## results are collected in poll().

signal upnp_finished(mapped: bool, public_address: String, message: String)

const DEFAULT_PORT := 47800
const UPNP_DESCRIPTION := "Tessera game"

var use_upnp: bool = true
var upnp_timeout_ms: int = 2000
var upnp_deadline_ms: int = 15000
var port_mapper: TNetPortMapper
var peer_timeout_ms: int = 10000
var compress: bool = true
var port: int = DEFAULT_PORT
var public_address: String = ""
var upnp_mapped: bool = false
var upnp_busy: bool = false

var _enet: ENetMultiplayerPeer
var _mutex := Mutex.new()
var _generation: int = 0
var _workers: Dictionary[int, Thread] = {}
var _results: Array[Dictionary] = []
var _cleanups: Array[Thread] = []
var _deadline: int = 0
var _mapper: TNetPortMapper
var _mapped_port: int = 0


func kind() -> StringName:
	return &"enet"


func host(p_port: int = DEFAULT_PORT, max_clients: int = 16, bind_address: String = "*") -> Error:
	close()
	_enet = ENetMultiplayerPeer.new()
	_enet.set_bind_ip(bind_address)
	var err: Error = _enet.create_server(p_port, max_clients)
	if err != OK:
		_enet = null
		set_status("could not open UDP port %d (%s)" % [p_port, error_string(err)])
		return err
	port = p_port
	_configure_host()
	_enet.peer_connected.connect(_on_enet_peer_connected)
	peer = _enet
	set_status("hosting on UDP port %d" % port)
	peer_created.emit(peer)
	if use_upnp:
		start_upnp()
	return OK


func join(address: String, p_port: int = DEFAULT_PORT) -> Error:
	close()
	var parsed: Array = parse_address(address, p_port)
	var host_name: String = parsed[0]
	if host_name.is_empty():
		set_status("no address")
		return ERR_INVALID_PARAMETER
	_enet = ENetMultiplayerPeer.new()
	var err: Error = _enet.create_client(host_name, parsed[1])
	if err != OK:
		_enet = null
		set_status("could not connect to %s:%d (%s)" % [host_name, parsed[1], error_string(err)])
		return err
	port = parsed[1]
	_configure_host()
	var server: ENetPacketPeer = _enet.get_peer(TNetSession.AUTHORITY)
	if server != null:
		server.set_timeout(32, peer_timeout_ms / 2, peer_timeout_ms)
	peer = _enet
	set_status("connecting to %s:%d" % [host_name, port])
	peer_created.emit(peer)
	return OK


func start_upnp() -> void:
	if upnp_busy or _enet == null:
		return
	_remove_mapping()
	var gen: int = _next_generation()
	upnp_busy = true
	_deadline = Time.get_ticks_msec() + upnp_deadline_ms
	set_status("asking the router to open UDP port %d" % port)
	var mapper: TNetPortMapper = port_mapper if port_mapper != null else TNetUpnpPortMapper.new()
	var thread := Thread.new()
	_workers[gen] = thread
	thread.start(_upnp_work.bind(mapper, gen, port, upnp_timeout_ms))


func poll() -> void:
	if _workers.is_empty() and _cleanups.is_empty():
		return
	_collect_upnp_results()
	if upnp_busy and Time.get_ticks_msec() > _deadline:
		_next_generation()
		upnp_busy = false
		_finish_upnp(false, "", "the router did not answer in time; forward UDP port %d by hand" % port)
	for i: int in range(_cleanups.size() - 1, -1, -1):
		if not _cleanups[i].is_alive():
			_cleanups[i].wait_to_finish()
			_cleanups.remove_at(i)


func close() -> void:
	if _enet != null and _enet.peer_connected.is_connected(_on_enet_peer_connected):
		_enet.peer_connected.disconnect(_on_enet_peer_connected)
	super.close()
	_enet = null
	_next_generation()
	upnp_busy = false
	_remove_mapping()


func background_work_pending() -> bool:
	return not _workers.is_empty() or not _cleanups.is_empty()


static func local_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a: String in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


static func parse_address(text: String, default_port: int = DEFAULT_PORT) -> Array:
	var s: String = text.strip_edges()
	var p: int = default_port
	if s.begins_with("["):
		var close_at: int = s.find("]")
		if close_at > 0:
			var rest: String = s.substr(close_at + 1)
			if rest.begins_with(":") and rest.substr(1).is_valid_int():
				p = rest.substr(1).to_int()
			s = s.substr(1, close_at - 1)
	elif s.count(":") == 1:
		var parts: PackedStringArray = s.split(":")
		if parts[1].is_valid_int():
			p = parts[1].to_int()
		s = parts[0]
	return [s, p]


static func is_private_address(ip: String) -> bool:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return false
	var a: int = parts[0].to_int()
	var b: int = parts[1].to_int()
	return a == 10 or (a == 172 and b >= 16 and b <= 31) or (a == 192 and b == 168) \
		or (a == 100 and b >= 64 and b <= 127) or a == 127


func _configure_host() -> void:
	if compress and _enet.host != null:
		_enet.host.compress(ENetConnection.COMPRESS_RANGE_CODER)


func _on_enet_peer_connected(id: int) -> void:
	if _enet == null:
		return
	var p: ENetPacketPeer = _enet.get_peer(id)
	if p != null:
		p.set_timeout(32, peer_timeout_ms / 2, peer_timeout_ms)


func _upnp_work(mapper: TNetPortMapper, gen: int, p_port: int, timeout_ms: int) -> void:
	var mapped: bool = false
	var ip: String = ""
	var message: String = ""
	var found: int = mapper.discover(timeout_ms)
	if found == TNetPortMapper.NO_ROUTER:
		message = "no UPnP router answered; forward UDP port %d by hand" % p_port
	elif found != TNetPortMapper.FOUND:
		message = "the router does not allow UPnP; forward UDP port %d by hand" % p_port
	else:
		mapped = mapper.add_mapping(p_port, UPNP_DESCRIPTION)
		ip = mapper.external_address() if mapped else ""
		if not mapped:
			message = "the router refused to open UDP port %d; forward it by hand" % p_port
		elif is_private_address(ip):
			message = "port opened, but the router's own address %s is private (carrier-grade NAT): internet players cannot reach it directly" % ip
		elif ip.is_empty():
			message = "UDP port %d open, but the router did not tell its public address" % p_port
		else:
			message = "UDP port %d open; players join %s:%d" % [p_port, ip, p_port]
	_mutex.lock()
	var stale: bool = gen != _generation
	_mutex.unlock()
	if mapped and stale:
		mapper.delete_mapping(p_port)
		mapped = false
	_mutex.lock()
	_results.append({"gen": gen, "mapper": mapper, "port": p_port, "mapped": mapped, "ip": ip, "message": message})
	_mutex.unlock()


func _collect_upnp_results() -> void:
	_mutex.lock()
	if _results.is_empty():
		_mutex.unlock()
		return
	var done: Array[Dictionary] = _results
	_results = []
	var current: int = _generation
	_mutex.unlock()
	for r: Dictionary in done:
		var gen: int = r["gen"]
		var thread: Thread = _workers.get(gen)
		if thread != null:
			thread.wait_to_finish()
			_workers.erase(gen)
		var mapped: bool = r["mapped"]
		if gen == current and upnp_busy:
			upnp_busy = false
			if mapped:
				_mapper = r["mapper"]
				_mapped_port = r["port"]
			_finish_upnp(mapped, r["ip"], r["message"])
		elif mapped:
			_start_cleanup(r["mapper"], r["port"])


func _finish_upnp(mapped: bool, ip: String, message: String) -> void:
	upnp_mapped = mapped
	public_address = ip
	set_status(message)
	upnp_finished.emit(mapped, ip, message)


func _next_generation() -> int:
	_mutex.lock()
	_generation += 1
	var gen: int = _generation
	_mutex.unlock()
	return gen


func _remove_mapping() -> void:
	if _mapper != null and _mapped_port != 0:
		_start_cleanup(_mapper, _mapped_port)
	_mapper = null
	_mapped_port = 0
	upnp_mapped = false


func _start_cleanup(mapper: TNetPortMapper, p_port: int) -> void:
	var thread := Thread.new()
	_cleanups.append(thread)
	thread.start(mapper.delete_mapping.bind(p_port))


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	_mutex.lock()
	_generation += 1
	_mutex.unlock()
	for gen: int in _workers:
		_workers[gen].wait_to_finish()
	_workers.clear()
	for r: Dictionary in _results:
		if r["mapped"]:
			(r["mapper"] as TNetPortMapper).delete_mapping(r["port"])
	_results.clear()
	if _mapper != null and _mapped_port != 0:
		_mapper.delete_mapping(_mapped_port)
	for thread: Thread in _cleanups:
		thread.wait_to_finish()
	_cleanups.clear()
