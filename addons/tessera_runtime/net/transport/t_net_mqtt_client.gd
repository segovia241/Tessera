class_name TNetMqttClient
extends RefCounted
## A minimal MQTT 3.1.1 client over a WebSocket (subprotocol `mqtt`), enough to pass small
## messages through a public broker: connect with a clean session, subscribe and publish at QoS 0,
## and keep the connection alive with pings. `TNetRoomSignaling` uses several at once (one per
## broker) to swap WebRTC offers and answers without a server of Tessera's own.
##
## `poll` must be called every frame. A topic subscribed before the broker accepted the connection
## is subscribed once it does; a message published before then is dropped (the callers repeat
## theirs). Incoming WebSocket frames are buffered, as an MQTT packet may come split or several in
## one frame.

signal connected
signal message(topic: String, payload: PackedByteArray)
signal closed

const KEEP_ALIVE_SECONDS: int = 60
const PING_INTERVAL_MS: int = 30000
const CONNECT_TIMEOUT_MS: int = 10000
const MAX_PACKET: int = 65536

const CONNECT: int = 0x10
const CONNACK: int = 0x20
const PUBLISH: int = 0x30
const SUBSCRIBE: int = 0x82
const SUBACK: int = 0x90
const PINGREQ: int = 0xC0
const PINGRESP: int = 0xD0
const DISCONNECT: int = 0xE0

var url: String = ""
var client_id: String = ""

var _socket: WebSocketPeer = null
var _accepted: bool = false
var _buffer: PackedByteArray = PackedByteArray()
var _topics: PackedStringArray = PackedStringArray()
var _next_packet_id: int = 1
var _next_ping_ms: int = 0
var _deadline_ms: int = 0
var _closed: bool = false
var _connect_sent: bool = false


func _init(p_url: String, p_client_id: String) -> void:
	url = p_url
	client_id = p_client_id


func open() -> Error:
	_socket = WebSocketPeer.new()
	_socket.supported_protocols = PackedStringArray(["mqtt"])
	_deadline_ms = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	var err: Error = _socket.connect_to_url(url)
	if err != OK:
		_socket = null
	return err


func is_ready() -> bool:
	return _accepted and _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func subscribe(topic: String) -> void:
	if _topics.has(topic):
		return
	_topics.append(topic)
	if is_ready():
		_send_subscribe(topic)


func publish(topic: String, payload: PackedByteArray) -> void:
	if not is_ready():
		return
	var body: PackedByteArray = _string(topic)
	body.append_array(payload)
	_send(PUBLISH, body)


func poll() -> void:
	if _socket == null:
		return
	_socket.poll()
	var state: int = _socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING:
		if Time.get_ticks_msec() > _deadline_ms:
			close()
		return
	if state == WebSocketPeer.STATE_CLOSED:
		_finish()
		return
	if state != WebSocketPeer.STATE_OPEN:
		return
	if not _connect_sent:
		_connect_sent = true
		_send_connect()
		_deadline_ms = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	elif not _accepted and Time.get_ticks_msec() > _deadline_ms:
		close()
		return
	while _socket != null and _socket.get_available_packet_count() > 0:
		_buffer.append_array(_socket.get_packet())
	_read_packets()
	if _accepted and Time.get_ticks_msec() >= _next_ping_ms:
		_next_ping_ms = Time.get_ticks_msec() + PING_INTERVAL_MS
		_send(PINGREQ, PackedByteArray())


func close() -> void:
	if _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send(DISCONNECT, PackedByteArray())
		_socket.close()
	_finish()


func _finish() -> void:
	_socket = null
	_accepted = false
	if not _closed:
		_closed = true
		closed.emit()


func _send_connect() -> void:
	var body: PackedByteArray = _string("MQTT")
	body.append(4)
	body.append(0x02)
	body.append((KEEP_ALIVE_SECONDS >> 8) & 0xFF)
	body.append(KEEP_ALIVE_SECONDS & 0xFF)
	body.append_array(_string(client_id))
	_send(CONNECT, body)


func _send_subscribe(topic: String) -> void:
	var body: PackedByteArray = PackedByteArray([(_next_packet_id >> 8) & 0xFF, _next_packet_id & 0xFF])
	_next_packet_id = _next_packet_id % 65535 + 1
	body.append_array(_string(topic))
	body.append(0)
	_send(SUBSCRIBE, body)


func _send(kind: int, body: PackedByteArray) -> void:
	var packet: PackedByteArray = PackedByteArray([kind])
	var left: int = body.size()
	while true:
		var digit: int = left & 0x7F
		left = left >> 7
		packet.append(digit | (0x80 if left > 0 else 0))
		if left == 0:
			break
	packet.append_array(body)
	_socket.send(packet, WebSocketPeer.WRITE_MODE_BINARY)


func _read_packets() -> void:
	while _buffer.size() >= 2:
		var length: int = 0
		var factor: int = 1
		var at: int = 1
		var complete: bool = false
		while at < _buffer.size() and at <= 4:
			var digit: int = _buffer[at]
			length += (digit & 0x7F) * factor
			factor *= 128
			at += 1
			if digit & 0x80 == 0:
				complete = true
				break
		if not complete:
			if at > 4:
				close()
			return
		if length > MAX_PACKET:
			close()
			return
		if _buffer.size() < at + length:
			return
		var kind: int = _buffer[0]
		var body: PackedByteArray = _buffer.slice(at, at + length)
		_buffer = _buffer.slice(at + length)
		_handle(kind, body)
		if _socket == null:
			return


func _handle(kind: int, body: PackedByteArray) -> void:
	match kind & 0xF0:
		CONNACK:
			if body.size() >= 2 and body[1] == 0:
				_accepted = true
				_next_ping_ms = Time.get_ticks_msec() + PING_INTERVAL_MS
				for topic: String in _topics:
					_send_subscribe(topic)
				connected.emit()
			else:
				close()
		PUBLISH:
			if body.size() < 2:
				return
			var topic_length: int = (body[0] << 8) | body[1]
			if body.size() < 2 + topic_length:
				return
			var topic: String = body.slice(2, 2 + topic_length).get_string_from_utf8()
			var start: int = 2 + topic_length
			if (kind >> 1) & 0x03 > 0:
				start += 2
			message.emit(topic, body.slice(start))


func _string(text: String) -> PackedByteArray:
	var bytes: PackedByteArray = text.to_utf8_buffer()
	var out: PackedByteArray = PackedByteArray([(bytes.size() >> 8) & 0xFF, bytes.size() & 0xFF])
	out.append_array(bytes)
	return out
