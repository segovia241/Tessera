class_name TNetEnetTransport
extends TNetTransport
## Direct UDP connection with ENet: LAN, or internet by public address. When hosting it can ask the
## router to forward the port with UPnP, on a background thread; upnp_finished reports whether the
## mapping worked and the router's public address. Without UPnP the host forwards the UDP port by
## hand.

signal upnp_finished(mapped: bool, public_address: String, message: String)

const DEFAULT_PORT := 47800
const UPNP_DESCRIPTION := "Tessera game"

var use_upnp: bool = true
var upnp_timeout_ms: int = 2000
var peer_timeout_ms: int = 10000
var compress: bool = true
var port: int = DEFAULT_PORT
var public_address: String = ""
var upnp_mapped: bool = false
var upnp_busy: bool = false

var _enet: ENetMultiplayerPeer
var _thread: Thread
var _cleanup_thread: Thread
var _mapped_port: int = 0
var _upnp: UPNP
var _mutex := Mutex.new()
var _cancelled: bool = false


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
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_set_cancelled(false)
	upnp_busy = true
	set_status("asking the router to open UDP port %d" % port)
	_thread = Thread.new()
	_thread.start(_upnp_work.bind(port, upnp_timeout_ms))


func close() -> void:
	if _enet != null and _enet.peer_connected.is_connected(_on_enet_peer_connected):
		_enet.peer_connected.disconnect(_on_enet_peer_connected)
	super.close()
	_enet = null
	_set_cancelled(true)
	upnp_busy = false
	_remove_mapping()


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


func _upnp_work(p_port: int, timeout_ms: int) -> void:
	var u := UPNP.new()
	var mapped: bool = false
	var ip: String = ""
	var message: String = ""
	var err: int = u.discover(timeout_ms, 2, "InternetGatewayDevice")
	if err != UPNP.UPNP_RESULT_SUCCESS:
		message = "no UPnP router answered; forward UDP port %d by hand" % p_port
	elif u.get_gateway() == null or not u.get_gateway().is_valid_gateway():
		message = "the router does not allow UPnP; forward UDP port %d by hand" % p_port
	else:
		var r: int = u.add_port_mapping(p_port, p_port, UPNP_DESCRIPTION, "UDP", 0)
		mapped = r == UPNP.UPNP_RESULT_SUCCESS
		ip = u.query_external_address()
		if not mapped:
			message = "the router refused to open UDP port %d; forward it by hand" % p_port
		elif is_private_address(ip):
			message = "port opened, but the router's own address %s is private (carrier-grade NAT): internet players cannot reach it directly" % ip
		else:
			message = "UDP port %d open; players join %s:%d" % [p_port, ip, p_port]
	if mapped and _is_cancelled():
		u.delete_port_mapping(p_port, "UDP")
		mapped = false
	_upnp_done.call_deferred(u if mapped else null, p_port, mapped, ip, message)


func _upnp_done(u: UPNP, p_port: int, mapped: bool, ip: String, message: String) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if _is_cancelled():
		if u != null:
			_upnp = u
			_mapped_port = p_port
			_remove_mapping()
		return
	upnp_busy = false
	if u != null:
		_upnp = u
		_mapped_port = p_port
	upnp_mapped = mapped
	public_address = ip
	set_status(message)
	upnp_finished.emit(mapped, ip, message)


func _set_cancelled(value: bool) -> void:
	_mutex.lock()
	_cancelled = value
	_mutex.unlock()


func _is_cancelled() -> bool:
	_mutex.lock()
	var value: bool = _cancelled
	_mutex.unlock()
	return value


func _remove_mapping() -> void:
	if _upnp == null or _mapped_port == 0:
		return
	if _cleanup_thread != null and _cleanup_thread.is_started():
		_cleanup_thread.wait_to_finish()
	_cleanup_thread = Thread.new()
	_cleanup_thread.start(_delete_mapping.bind(_upnp, _mapped_port))
	_upnp = null
	_mapped_port = 0
	upnp_mapped = false


static func _delete_mapping(u: UPNP, p_port: int) -> void:
	u.delete_port_mapping(p_port, "UDP")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_mutex.lock()
		_cancelled = true
		_mutex.unlock()
		if _thread != null and _thread.is_started():
			_thread.wait_to_finish()
		if _cleanup_thread != null and _cleanup_thread.is_started():
			_cleanup_thread.wait_to_finish()
