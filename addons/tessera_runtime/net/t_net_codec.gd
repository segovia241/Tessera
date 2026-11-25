class_name TNetCodec
extends RefCounted
## Little-endian helpers shared by the network messages: short strings with a one-byte length, and
## base64url text for binary blobs such as invite codes.


static func put_str8(b: StreamPeerBuffer, text: String) -> void:
	var bytes: PackedByteArray = text.to_utf8_buffer()
	if bytes.size() > 255:
		bytes.resize(255)
	b.put_u8(bytes.size())
	b.put_data(bytes)


static func get_str8(b: StreamPeerBuffer) -> String:
	if b.get_available_bytes() < 1:
		return ""
	var n: int = b.get_u8()
	if n == 0 or b.get_available_bytes() < n:
		return ""
	var r: Array = b.get_data(n)
	return (r[1] as PackedByteArray).get_string_from_utf8()


static func put_str16(b: StreamPeerBuffer, text: String) -> void:
	var bytes: PackedByteArray = text.to_utf8_buffer()
	if bytes.size() > 65535:
		bytes.resize(65535)
	b.put_u16(bytes.size())
	b.put_data(bytes)


static func get_str16(b: StreamPeerBuffer) -> String:
	if b.get_available_bytes() < 2:
		return ""
	var n: int = b.get_u16()
	if n == 0 or b.get_available_bytes() < n:
		return ""
	var r: Array = b.get_data(n)
	return (r[1] as PackedByteArray).get_string_from_utf8()


static func to_base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")


static func from_base64url(text: String) -> PackedByteArray:
	var s: String = text.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "").replace("\t", "")
	s = s.replace("-", "+").replace("_", "/")
	while s.length() % 4 != 0:
		s += "="
	if s.is_empty():
		return PackedByteArray()
	return Marshalls.base64_to_raw(s)
