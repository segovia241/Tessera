class_name TNetInviteCode
extends RefCounted
## Compact text form of a WebRTC offer or answer: a binary layout (kind, peer id, game id, SDP,
## ICE candidates) compressed with deflate and written as base64url after the prefix "T1.".
## decode() returns an empty Dictionary for anything that is not a valid code, without errors.

const PREFIX: String = "T1."
const KIND_OFFER: int = 1
const KIND_ANSWER: int = 2
const MAX_RAW_SIZE: int = 65536
const ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"


static func encode(blob: Dictionary) -> String:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(KIND_ANSWER if String(blob.get("type", "")) == "answer" else KIND_OFFER)
	b.put_u32(int(blob.get("peer_id", 0)))
	TNetCodec.put_str8(b, String(blob.get("game", "")))
	TNetCodec.put_str16(b, String(blob.get("sdp", "")))
	var candidates: Array = blob.get("candidates", [])
	var n: int = mini(candidates.size(), 255)
	b.put_u8(n)
	for i: int in n:
		var c: Array = candidates[i]
		TNetCodec.put_str8(b, String(c[0]))
		b.put_u16(int(c[1]))
		TNetCodec.put_str16(b, String(c[2]))
	var raw: PackedByteArray = b.data_array
	var compressed: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	var packed: PackedByteArray = PackedByteArray()
	packed.resize(8)
	packed.encode_u32(0, raw.size())
	packed.encode_u32(4, checksum(compressed))
	packed.append_array(compressed)
	return PREFIX + TNetCodec.to_base64url(packed)


static func decode(code: String) -> Dictionary:
	var text: String = code.strip_edges()
	var start: int = text.find(PREFIX)
	if start < 0:
		return {}
	text = text.substr(start + PREFIX.length())
	var clean: String = ""
	for i: int in text.length():
		var ch: String = text[i]
		if ALPHABET.contains(ch):
			clean += ch
		elif ch != " " and ch != "\n" and ch != "\r" and ch != "\t" and ch != "=":
			return {}
	if clean.length() < 8 or clean.length() % 4 == 1:
		return {}
	var packed: PackedByteArray = TNetCodec.from_base64url(clean)
	if packed.size() < 9:
		return {}
	var raw_size: int = packed.decode_u32(0)
	if raw_size <= 0 or raw_size > MAX_RAW_SIZE:
		return {}
	var compressed: PackedByteArray = packed.slice(8)
	if checksum(compressed) != packed.decode_u32(4):
		return {}
	var raw: PackedByteArray = compressed.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_size:
		return {}
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = raw
	if b.get_available_bytes() < 6:
		return {}
	var kind: int = b.get_u8()
	if kind != KIND_OFFER and kind != KIND_ANSWER:
		return {}
	var peer_id: int = b.get_u32()
	var game: String = TNetCodec.get_str8(b)
	var sdp: String = TNetCodec.get_str16(b)
	if sdp.is_empty() or b.get_available_bytes() < 1:
		return {}
	var n: int = b.get_u8()
	var candidates: Array = []
	for i: int in n:
		if b.get_available_bytes() < 5:
			return {}
		var mid: String = TNetCodec.get_str8(b)
		if b.get_available_bytes() < 2:
			return {}
		var index: int = b.get_u16()
		var cand: String = TNetCodec.get_str16(b)
		candidates.append([mid, index, cand])
	return {
		"type": "answer" if kind == KIND_ANSWER else "offer",
		"peer_id": peer_id,
		"game": game,
		"sdp": sdp,
		"candidates": candidates,
	}


static func checksum(bytes: PackedByteArray) -> int:
	var h: int = 2166136261
	for v: int in bytes:
		h = ((h ^ v) * 16777619) & 0xFFFFFFFF
	return h
