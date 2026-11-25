class_name TNetWebRtcTransport
extends TNetTransport
## WebRTC data channels with NAT traversal through STUN (and TURN when configured). Before two
## peers can connect they swap an offer and an answer through a TNetSignaling provider (by default
## TNetInviteSignaling: invite codes). Desktop and mobile builds need the webrtc-native GDExtension;
## without it is_available() is false and host() / join() return ERR_UNAVAILABLE without touching
## WebRTC. Web exports have WebRTC built in.

const LIBRARY_CLASS := "WebRTCLibPeerConnection"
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
var _pending: Dictionary[int, Dictionary] = {}
var _done: Array[int] = []


static func is_supported() -> bool:
	return OS.has_feature("web") or ClassDB.class_exists(LIBRARY_CLASS)


func _init(p_signaling: TNetSignaling = null) -> void:
	set_signaling(p_signaling if p_signaling != null else TNetInviteSignaling.new())


func kind() -> StringName:
	return &"webrtc"


func is_available() -> bool:
	return is_supported()


func unavailable_reason() -> String:
	if is_supported():
		return ""
	return "WebRTC needs the webrtc-native GDExtension in the game's addons folder (see docs/user/MULTIPLAYER.md)"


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
		servers.append({"urls": Array(stun_servers)})
	for t: Dictionary in turn_servers:
		servers.append(t)
	return {"iceServers": servers}


func host() -> Error:
	if not is_supported():
		set_status(unavailable_reason())
		return ERR_UNAVAILABLE
	close()
	is_host = true
	_rtc = WebRTCMultiplayerPeer.new()
	var err: Error = _rtc.create_server()
	if err != OK:
		_rtc = null
		set_status("could not start WebRTC (%s)" % error_string(err))
		return err
	peer = _rtc
	set_status("hosting with WebRTC; create an invite for each player")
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
	set_status("preparing an invite code")
	return id


func join() -> Error:
	if not is_supported():
		set_status(unavailable_reason())
		return ERR_UNAVAILABLE
	close()
	is_host = false
	set_status("paste the host's invite code")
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
			set_status("invite code ready" if is_host else "answer code ready; send it to the host")
	if _done.is_empty():
		return
	for entry: int in _done:
		var id: int = absi(entry)
		_pending.erase(id)
		if entry < 0:
			if is_host and _rtc != null and _rtc.has_peer(id):
				_rtc.remove_peer(id)
			set_status("a WebRTC connection failed (NAT traversal did not work)")
	_done.clear()


func close() -> void:
	for id: int in _pending:
		var conn: WebRTCPeerConnection = _pending[id]["conn"]
		conn.close()
	_pending.clear()
	super.close()
	_rtc = null


func _new_peer_id() -> int:
	var id: int = randi_range(2, 0x7FFFFFFF)
	while _pending.has(id) or (_rtc != null and _rtc.has_peer(id)):
		id = randi_range(2, 0x7FFFFFFF)
	return id


func _make_connection(id: int) -> WebRTCPeerConnection:
	var conn := WebRTCPeerConnection.new()
	if conn.initialize(ice_configuration()) != OK:
		set_status("could not create a WebRTC connection")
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
		set_status("that code is for another game")
		return
	var id: int = blob.get("peer_id", 0)
	var type: String = blob.get("type", "")
	if is_host:
		if type != "answer":
			set_status("paste the player's answer code, not an invite code")
			return
		var p: Dictionary = _pending.get(id, {})
		if p.is_empty():
			set_status("that answer does not match an open invite")
			return
		var conn: WebRTCPeerConnection = p["conn"]
		conn.set_remote_description("answer", blob["sdp"])
		for c: Array in blob.get("candidates", []):
			conn.add_ice_candidate(c[0], c[1], c[2])
		set_status("connecting to the player")
		return
	if type != "offer":
		set_status("paste the host's invite code, not an answer code")
		return
	if _rtc != null:
		set_status("already joining")
		return
	if not is_supported():
		set_status(unavailable_reason())
		return
	_rtc = WebRTCMultiplayerPeer.new()
	if _rtc.create_client(id) != OK:
		_rtc = null
		set_status("could not start WebRTC")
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
	set_status("preparing the answer code")
	peer_created.emit(peer)
