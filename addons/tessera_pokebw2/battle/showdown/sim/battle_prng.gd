class_name BattlePRNG
extends RefCounted

const NONCE: PackedByteArray = [76, 105, 98, 115, 111, 100, 105, 117, 109, 68, 82, 71]
const GEN5_A: int = 0x5D588B656C078965
const GEN5_C: int = 0x00269EC3

var starting_seed: String = ""
var _mode: String = ""
var _sodium_seed: PackedByteArray = PackedByteArray()
var _gen5_seed: int = 0


func _init(p_seed: String = "", initial_seed: String = "") -> void:
	if p_seed.is_empty():
		p_seed = generate_seed()
	starting_seed = initial_seed if not initial_seed.is_empty() else p_seed
	set_seed(p_seed)


func set_seed(p_seed: String) -> void:
	if p_seed.begins_with("sodium,"):
		_mode = "sodium"
		var hex: String = p_seed.split(",")[1].rpad(64, "0")
		_sodium_seed = hex.hex_decode()
	elif p_seed.begins_with("gen5,"):
		_mode = "gen5"
		var h: String = p_seed.substr(5)
		_gen5_seed = _pack16([h.substr(0, 4).hex_to_int(), h.substr(4, 4).hex_to_int(),
			h.substr(8, 4).hex_to_int(), h.substr(12, 4).hex_to_int()])
	elif not p_seed.is_empty() and p_seed[0] >= "0" and p_seed[0] <= "9":
		_mode = "gen5"
		var parts: PackedStringArray = p_seed.split(",")
		_gen5_seed = _pack16([int(parts[0]), int(parts[1]), int(parts[2]), int(parts[3])])
	else:
		push_error("BattlePRNG: unknown seed: " + p_seed)


func get_seed() -> String:
	if _mode == "sodium":
		return "sodium," + _sodium_seed.hex_encode()
	return "%d,%d,%d,%d" % [(_gen5_seed >> 48) & 0xFFFF, (_gen5_seed >> 32) & 0xFFFF,
		(_gen5_seed >> 16) & 0xFFFF, _gen5_seed & 0xFFFF]


func clone() -> BattlePRNG:
	return BattlePRNG.new(get_seed(), starting_seed)


static func generate_seed() -> String:
	var crypto: Crypto = Crypto.new()
	return "sodium," + crypto.generate_random_bytes(16).hex_encode()


func next_u32() -> int:
	if _mode == "sodium":
		return _sodium_next()
	_gen5_seed = _gen5_seed * GEN5_A + GEN5_C
	return (_gen5_seed >> 32) & 0xFFFFFFFF


func random_float() -> float:
	return float(next_u32()) / 4294967296.0


func random_int(n: int) -> int:
	return (next_u32() * n) >> 32


func random_range(m: int, n: int) -> int:
	return ((next_u32() * (n - m)) >> 32) + m


func random_chance(numerator: int, denominator: int) -> bool:
	return random_int(denominator) < numerator


func sample(items: Array) -> Variant:
	if items.is_empty():
		push_error("BattlePRNG.sample: empty array")
		return null
	return items[random_int(items.size())]


func shuffle(items: Array, start: int = 0, end: int = -1) -> void:
	if end < 0:
		end = items.size()
	while start < end - 1:
		var next_index: int = random_range(start, end)
		if start != next_index:
			var tmp: Variant = items[start]
			items[start] = items[next_index]
			items[next_index] = tmp
		start += 1


static func _pack16(w: Array) -> int:
	return (w[0] << 48) | (w[1] << 32) | (w[2] << 16) | w[3]


func _sodium_next() -> int:
	var buf: PackedByteArray = chacha20_keystream(_sodium_seed, NONCE, 0, 36)
	_sodium_seed = buf.slice(0, 32)
	return (buf[32] << 24) | (buf[33] << 16) | (buf[34] << 8) | buf[35]


static func _rotl(v: int, n: int) -> int:
	return ((v << n) | (v >> (32 - n))) & 0xFFFFFFFF


static func _quarter(s: PackedInt64Array, a: int, b: int, c: int, d: int) -> void:
	s[a] = (s[a] + s[b]) & 0xFFFFFFFF; s[d] = _rotl(s[d] ^ s[a], 16)
	s[c] = (s[c] + s[d]) & 0xFFFFFFFF; s[b] = _rotl(s[b] ^ s[c], 12)
	s[a] = (s[a] + s[b]) & 0xFFFFFFFF; s[d] = _rotl(s[d] ^ s[a], 8)
	s[c] = (s[c] + s[d]) & 0xFFFFFFFF; s[b] = _rotl(s[b] ^ s[c], 7)


static func chacha20_block(key: PackedByteArray, nonce: PackedByteArray, counter: int) -> PackedByteArray:
	var init: PackedInt64Array = PackedInt64Array()
	init.resize(16)
	init[0] = 0x61707865; init[1] = 0x3320646e; init[2] = 0x79622d32; init[3] = 0x6b206574
	for i: int in 8:
		init[4 + i] = _le32(key, i * 4)
	init[12] = counter & 0xFFFFFFFF
	for i: int in 3:
		init[13 + i] = _le32(nonce, i * 4)

	var s: PackedInt64Array = init.duplicate()
	for _r: int in 10:
		_quarter(s, 0, 4, 8, 12); _quarter(s, 1, 5, 9, 13)
		_quarter(s, 2, 6, 10, 14); _quarter(s, 3, 7, 11, 15)
		_quarter(s, 0, 5, 10, 15); _quarter(s, 1, 6, 11, 12)
		_quarter(s, 2, 7, 8, 13); _quarter(s, 3, 4, 9, 14)

	var out: PackedByteArray = PackedByteArray()
	out.resize(64)
	for i: int in 16:
		var w: int = (s[i] + init[i]) & 0xFFFFFFFF
		out[i * 4] = w & 0xFF
		out[i * 4 + 1] = (w >> 8) & 0xFF
		out[i * 4 + 2] = (w >> 16) & 0xFF
		out[i * 4 + 3] = (w >> 24) & 0xFF
	return out


static func chacha20_keystream(key: PackedByteArray, nonce: PackedByteArray, counter: int, length: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	var block: int = 0
	while out.size() < length:
		out.append_array(chacha20_block(key, nonce, counter + block))
		block += 1
	return out.slice(0, length)


static func _le32(b: PackedByteArray, i: int) -> int:
	return b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24)
