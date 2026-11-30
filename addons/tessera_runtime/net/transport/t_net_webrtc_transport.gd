class_name TNetWebRtcTransport
extends TNetTransport
## WebRTC data channels with NAT traversal through STUN (and TURN when configured). Before two
## peers can connect they swap an offer and an answer through a TNetSignaling provider (by default
## TNetInviteSignaling: invite codes). Desktop and mobile builds need the webrtc-native GDExtension;
## without it is_available() is false and host() / join() return ERR_UNAVAILABLE without touching
## WebRTC. Web exports have WebRTC built in.

const LIBRARY_CLASS: String = "WebRTCLibPeerConnection"
const DEFAULT_STUN_SERVERS: PackedStringArray = [
	"stun:stun.l.google.com:19302",
	"stun:stun1.l.google.com:19302",
	"stun:stun.cloudflare.com:3478",
]

var stun_servers: PackedStringArray = DEFAULT_STUN_SERVERS.duplicate()
var turn_servers: Array[Dictionary] = []
var signaling: TNetSignaling
var game_id: String = ""
var gather_timeout_ticks: int = 300
var is_host: bool = false

var _rtc: WebRTCMultiplayerPeer
## STUN host -> IPv4 lookup started by `host` and `join` (`IP.resolve_hostname_queue_item`), read by
## `ice_configuration` (see `stun_urls`).
var _stun_lookups: Dictionary[String, int] = {}
var _pending: Dictionary[int, Dictionary] = {}
var _done: Array[int] = []


static func is_supported() -> bool:
	return OS.has_feature("web") or ClassDB.class_exists(LIBRARY_CLASS)


func _init(p_signaling: TNetSignaling = null) -> void:
	set_signaling(p_signaling if p_signaling != null else TNetInviteSignaling.new())


## Starts looking up the STUN servers' IPv4 addresses when this device has no internet IPv6 (see
## `stun_urls`); `host` and `join` call it after closing what was open.
func _start_stun_lookups() -> void:
	if has_global_ipv6():
		return
	for url: String in stun_servers:
		var server: String = _stun_host(url)
		if not server.is_empty() and not server.is_valid_ip_address() and not _stun_lookups.has(server):
			_stun_lookups[server] = IP.resolve_hostname_queue_item(server, IP.TYPE_IPV4)


## Whether this device has an IPv6 address on the internet (2000::/3). Without one, a STUN server's
## IPv6 address cannot be reached: WebRTC would still try it and log "Send failed, errno=101"
## (network unreachable) before going on over IPv4.
static func has_global_ipv6() -> bool:
	for address: String in IP.get_local_addresses():
		if address.contains(":"):
			var first: String = address.split(":")[0].to_lower()
			if first.length() == 4 and (first.begins_with("2") or first.begins_with("3")):
				return true
	return false


## The STUN servers for ICE. On a device without internet IPv6, each one whose IPv4 address is
## already known goes as that address, so ICE asks it over IPv4 only; one not resolved yet keeps its
## name. Real failures (no server answers, a network that blocks the link) are reported as before.
func stun_urls() -> Array:
	var out: Array = []
	for url: String in stun_servers:
		var server: String = _stun_host(url)
		var id: int = _stun_lookups.get(server, -1)
		if id >= 0 and IP.get_resolve_item_status(id) == IP.RESOLVER_STATUS_DONE:
			var ip: String = IP.get_resolve_item_address(id)
			if ip.is_valid_ip_address() and not ip.contains(":"):
				out.append(url.replace(server, ip))
				continue
		out.append(url)
	return out


static func _stun_host(url: String) -> String:
	var rest: String = url.trim_prefix("stun:").trim_prefix("stuns:")
	return rest.split(":")[0] if not rest.begins_with("[") else ""


func kind() -> StringName:
	return &"webrtc"


func is_available() -> bool:
	return is_supported()


func unavailable_reason() -> String:
	if is_supported():
		return ""
	return String(TranslationServer.translate("NET_WEBRTC_UNAVAILABLE"))


func set_signaling(p_signaling: TNetSignaling) -> void:
	if signaling != null and signaling.received.is_connected(_on_blob):
		signaling.received.disconnect(_on_blob)
	signaling = p_signaling
	if signaling != null:
		signaling.received.connect(_on_blob)


func add_turn_server(url: String, username: String, credential: String) -> void:
	turn_servers.append({"urls": [url], "username": username, "credential": credential})


func ice_configuration() -> Dictionary:
	var servers: Array = []
	if not stun_servers.is_empty():
		servers.append({"urls": stun_urls()})
	for t: Dictionary in turn_servers:
		servers.append(t)
	return {"iceServers": servers}


func host() -> Error:
	if not is_supported():
		set_status_key("NET_WEBRTC_UNAVAILABLE")
		return ERR_UNAVAILABLE
	close()
	_start_stun_lookups()
	is_host = true
	_rtc = WebRTCMultiplayerPeer.new()
	var err: Error = _rtc.create_server()
	if err != OK:
		_rtc = null
		set_status_key("NET_WEBRTC_START_FAILED_ERROR", {"error": error_string(err)})
		return err
	peer = _rtc
	set_status_key("NET_WEBRTC_HOSTING")
	peer_created.emit(peer)
	return OK


func invite() -> int:
	if not is_host or _rtc == null:
		return 0
	var id: int = _new_peer_id()
	var conn: WebRTCPeerConnection = _make_connection(id)
	if conn == null:
		return 0
	_rtc.add_peer(conn, id)
	conn.create_offer()
	set_status_key("NET_WEBRTC_PREPARING_INVITE")
	return id


func join() -> Error:
	if not is_supported():
		set_status_key("NET_WEBRTC_UNAVAILABLE")
		return ERR_UNAVAILABLE
	close()
	_start_stun_lookups()
	is_host = false
	set_status_key("NET_WEBRTC_PASTE_INVITE")
	return OK


func open_invites() -> int:
	return _pending.size()


func poll() -> void:
	if signaling != null:
		signaling.poll()
	if _rtc == null:
		return
	_rtc.poll()
	if _pending.is_empty():
		return
	for id: int in _pending:
		var p: Dictionary = _pending[id]
		var conn: WebRTCPeerConnection = p["conn"]
		var st: int = conn.get_connection_state()
		if st == WebRTCPeerConnection.STATE_CONNECTED:
			_done.append(id)
			continue
		if st == WebRTCPeerConnection.STATE_FAILED or st == WebRTCPeerConnection.STATE_CLOSED:
			_done.append(-id)
			continue
		if p["sent"] or String(p["sdp"]).is_empty():
			continue
		p["ticks"] = int(p["ticks"]) + 1
		if conn.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE \
				or int(p["ticks"]) >= gather_timeout_ticks:
			p["sent"] = true
			if signaling != null:
				signaling.send(id, {
					"type": p["type"],
					"peer_id": id if is_host else _rtc.get_unique_id(),
					"game": game_id,
					"sdp": p["sdp"],
					"candidates": p["candidates"],
				})
			set_status_key("NET_WEBRTC_INVITE_READY" if is_host else "NET_WEBRTC_ANSWER_READY")
	if _done.is_empty():
		return
	for entry: int in _done:
		var id: int = absi(entry)
		_pending.erase(id)
		if entry < 0:
			if is_host and _rtc != null and _rtc.has_peer(id):
				_rtc.remove_peer(id)
			set_status_key("NET_WEBRTC_NAT_FAILED")
	_done.clear()


func close() -> void:
	for id: int in _pending:
		var conn: WebRTCPeerConnection = _pending[id]["conn"]
		conn.close()
	_pending.clear()
	super.close()
	_rtc = null
	for id: int in _stun_lookups.values():
		IP.erase_resolve_item(id)
	_stun_lookups.clear()


func _new_peer_id() -> int:
	var id: int = randi_range(2, 0x7FFFFFFF)
	while _pending.has(id) or (_rtc != null and _rtc.has_peer(id)):
		id = randi_range(2, 0x7FFFFFFF)
	return id


func _make_connection(id: int) -> WebRTCPeerConnection:
	var conn: WebRTCPeerConnection = WebRTCPeerConnection.new()
	if conn.initialize(ice_configuration()) != OK:
		set_status_key("NET_WEBRTC_CREATE_FAILED")
		return null
	conn.session_description_created.connect(_on_description.bind(id))
	conn.ice_candidate_created.connect(_on_candidate.bind(id))
	_pending[id] = {"conn": conn, "type": "", "sdp": "", "candidates": [], "ticks": 0, "sent": false}
	return conn


func _on_description(type: String, sdp: String, id: int) -> void:
	var p: Dictionary = _pending.get(id, {})
	if p.is_empty():
		return
	(p["conn"] as WebRTCPeerConnection).set_local_description(type, sdp)
	p["type"] = type
	p["sdp"] = sdp


func _on_candidate(mid: String, index: int, candidate: String, id: int) -> void:
	var p: Dictionary = _pending.get(id, {})
	if not p.is_empty():
		(p["candidates"] as Array).append([mid, index, candidate])


func _on_blob(blob: Dictionary) -> void:
	var game: String = blob.get("game", "")
	if not game_id.is_empty() and not game.is_empty() and game != game_id:
		set_status_key("NET_WEBRTC_OTHER_GAME")
		return
	var id: int = blob.get("peer_id", 0)
	var type: String = blob.get("type", "")
	if is_host:
		if type != "answer":
			set_status_key("NET_WEBRTC_EXPECTED_ANSWER")
			return
		var p: Dictionary = _pending.get(id, {})
		if p.is_empty():
			set_status_key("NET_WEBRTC_UNKNOWN_ANSWER")
			return
		var answer_conn: WebRTCPeerConnection = p["conn"]
		answer_conn.set_remote_description("answer", blob["sdp"])
		for c: Array in blob.get("candidates", []):
			answer_conn.add_ice_candidate(c[0], c[1], c[2])
		set_status_key("NET_WEBRTC_CONNECTING_PLAYER")
		return
	if type != "offer":
		set_status_key("NET_WEBRTC_EXPECTED_INVITE")
		return
	if _rtc != null:
		set_status_key("NET_WEBRTC_ALREADY_JOINING")
		return
	if not is_supported():
		set_status_key("NET_WEBRTC_UNAVAILABLE")
		return
	_rtc = WebRTCMultiplayerPeer.new()
	if _rtc.create_client(id) != OK:
		_rtc = null
		set_status_key("NET_WEBRTC_START_FAILED")
		return
	var conn: WebRTCPeerConnection = _make_connection(TNetSession.AUTHORITY)
	if conn == null:
		_rtc = null
		return
	_rtc.add_peer(conn, TNetSession.AUTHORITY)
	conn.set_remote_description("offer", blob["sdp"])
	for c: Array in blob.get("candidates", []):
		conn.add_ice_candidate(c[0], c[1], c[2])
	peer = _rtc
	set_status_key("NET_WEBRTC_PREPARING_ANSWER")
	peer_created.emit(peer)
