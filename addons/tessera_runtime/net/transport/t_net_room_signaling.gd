class_name TNetRoomSignaling
extends TNetSignaling
## Rooms over the internet with a short code (`K7Q2XM`) and no server of Tessera's own: the WebRTC
## offer and answer travel through public MQTT brokers (`brokers`, all at once, so one being down
## does not matter), as the Trystero library does for web games. Nobody copies or sends long codes:
##
## 1. The host opens the room (`open_host`): a random code of `CODE_LENGTH` characters from
##    `ALPHABET` (no 0/O nor 1/I), shown to the players to share by voice or chat. It listens on the
##    room's host topic.
## 2. A friend types the code (`open_guest`): its game listens on a topic of its own (a random
##    token) and says hello on the host topic every `HELLO_INTERVAL_MS` until the offer comes.
## 3. The host, on a new hello, emits `guest_arrived(token)`; the network makes an invite for it
##    (`TNetWebRtcTransport.invite`) and binds the invite's peer id to the token (`bind_peer`), so
##    the offer goes to that friend's topic. The friend's answer comes back on the host topic.
##
## Topics are named after a hash of the game id and the code, and every message is encrypted with
## AES-256-CBC with a key made from them (SHA-256): the brokers and anyone listening see only noise,
## and a game of another id or another code ignores it. The offer and answer travel as invite codes
## (`TNetInviteCode`: compressed, with a checksum). Each message carries a random id, as it arrives
## once per broker. Brokers are public test services with no guarantee: when none answers, a room
## cannot be found (`is_connected_anywhere`).

signal guest_arrived(token: String)

const DEFAULT_BROKERS: PackedStringArray = [
	"wss://broker.emqx.io:8084/mqtt",
	"wss://broker.hivemq.com:8884/mqtt",
	"wss://test.mosquitto.org:8081/mqtt",
]
const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 6
const HELLO_INTERVAL_MS: int = 1500
const TOPIC_ROOT: String = "tessera/"
const MAX_SEEN: int = 256

var brokers: PackedStringArray = DEFAULT_BROKERS.duplicate()
var code: String = ""
var is_host: bool = false
## This game's token while it joins (the topic the host answers on).
var token: String = ""

var _clients: Array[TNetMqttClient] = []
var _key: PackedByteArray = PackedByteArray()
var _base: String = ""
var _peer_tokens: Dictionary[int, String] = {}
var _tokens_seen: Dictionary[String, bool] = {}
var _seen: Array[String] = []
var _offered: bool = false
var _next_hello_ms: int = 0


## A new room code.
static func new_code() -> String:
	var out: String = ""
	for i: int in CODE_LENGTH:
		out += ALPHABET[randi() % ALPHABET.length()]
	return out


## A code as typed (any case, spaces and dashes around), or "" when it cannot be one.
static func normalize(text: String) -> String:
	var out: String = text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if out.length() != CODE_LENGTH:
		return ""
	for i: int in out.length():
		if not ALPHABET.contains(out[i]):
			return ""
	return out


## Opens a new room as its host and returns its code.
func open_host(game_id: String) -> String:
	is_host = true
	code = new_code()
	_open(game_id)
	_subscribe(_base + "/h")
	return code


## Starts joining the room of `room_code`; ERR_INVALID_PARAMETER when it cannot be a code.
func open_guest(game_id: String, room_code: String) -> Error:
	code = normalize(room_code)
	if code.is_empty():
		return ERR_INVALID_PARAMETER
	is_host = false
	token = "%08x%08x" % [randi(), randi()]
	_open(game_id)
	_subscribe(_base + "/g/" + token)
	_next_hello_ms = 0
	return OK


## Host: the invite made for a friend's hello goes to that friend.
func bind_peer(peer_id: int, guest_token: String) -> void:
	_peer_tokens[peer_id] = guest_token


func is_connected_anywhere() -> bool:
	for client: TNetMqttClient in _clients:
		if client.is_ready():
			return true
	return false


func send(peer_id: int, blob: Dictionary) -> void:
	var text: String = TNetInviteCode.encode(blob)
	if is_host:
		var guest: String = _peer_tokens.get(peer_id, "")
		if not guest.is_empty():
			_publish(_base + "/g/" + guest, {"k": "b", "c": text})
	else:
		_publish(_base + "/h", {"k": "b", "f": token, "c": text})


func poll() -> void:
	for client: TNetMqttClient in _clients:
		client.poll()
	if not is_host and not _offered and not _clients.is_empty() and Time.get_ticks_msec() >= _next_hello_ms:
		_next_hello_ms = Time.get_ticks_msec() + HELLO_INTERVAL_MS
		_publish(_base + "/h", {"k": "h", "f": token})


func close() -> void:
	for client: TNetMqttClient in _clients:
		client.close()
	_clients.clear()


func _open(game_id: String) -> void:
	close()
	_key = ("tessera-room|%s|%s" % [game_id, code]).sha256_buffer()
	_base = TOPIC_ROOT + ("topic|%s|%s" % [game_id, code]).sha256_text().left(24)
	_peer_tokens.clear()
	_tokens_seen.clear()
	_seen.clear()
	_offered = false
	for url: String in brokers:
		var client: TNetMqttClient = TNetMqttClient.new(url, "tsr%08x%08x" % [randi(), randi()])
		client.message.connect(_on_message)
		if client.open() == OK:
			_clients.append(client)


func _subscribe(topic: String) -> void:
	for client: TNetMqttClient in _clients:
		client.subscribe(topic)


func _publish(topic: String, body: Dictionary) -> void:
	var sealed: Dictionary = body.duplicate()
	sealed["n"] = "%08x%08x" % [randi(), randi()]
	var payload: PackedByteArray = _encrypt(JSON.stringify(sealed).to_utf8_buffer())
	for client: TNetMqttClient in _clients:
		client.publish(topic, payload)


func _on_message(_topic: String, payload: PackedByteArray) -> void:
	var plain: PackedByteArray = _decrypt(payload)
	if plain.is_empty():
		return
	var parsed: Variant = JSON.parse_string(plain.get_string_from_utf8())
	if not parsed is Dictionary:
		return
	var body: Dictionary = parsed as Dictionary
	var id: String = str(body.get("n", ""))
	if id.is_empty() or _seen.has(id):
		return
	_seen.append(id)
	if _seen.size() > MAX_SEEN:
		_seen.remove_at(0)
	var kind: String = str(body.get("k", ""))
	if is_host:
		var guest: String = str(body.get("f", ""))
		if guest.is_empty():
			return
		if kind == "h" and not _tokens_seen.has(guest):
			_tokens_seen[guest] = true
			guest_arrived.emit(guest)
		elif kind == "b":
			_deliver(str(body.get("c", "")))
	elif kind == "b" and not _offered:
		_offered = true
		_deliver(str(body.get("c", "")))


func _deliver(text: String) -> void:
	var blob: Dictionary = TNetInviteCode.decode(text)
	if not blob.is_empty():
		received.emit(blob)


func _encrypt(plain: PackedByteArray) -> PackedByteArray:
	var pad: int = 16 - plain.size() % 16
	var padded: PackedByteArray = plain.duplicate()
	for i: int in pad:
		padded.append(pad)
	var iv: PackedByteArray = Crypto.new().generate_random_bytes(16)
	var aes: AESContext = AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key, iv)
	var out: PackedByteArray = iv.duplicate()
	out.append_array(aes.update(padded))
	aes.finish()
	return out


func _decrypt(payload: PackedByteArray) -> PackedByteArray:
	if payload.size() < 32 or payload.size() % 16 != 0:
		return PackedByteArray()
	var aes: AESContext = AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key, payload.slice(0, 16))
	var padded: PackedByteArray = aes.update(payload.slice(16))
	aes.finish()
	var pad: int = padded[padded.size() - 1]
	if pad < 1 or pad > 16 or pad > padded.size():
		return PackedByteArray()
	for i: int in pad:
		if padded[padded.size() - 1 - i] != pad:
			return PackedByteArray()
	return padded.slice(0, padded.size() - pad)
