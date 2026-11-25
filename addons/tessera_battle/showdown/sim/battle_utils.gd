class_name BattleUtils
extends RefCounted

const STAT_IDS: Array[String] = ["hp", "atk", "def", "spa", "spd", "spe"]
const BOOST_IDS: Array[String] = ["atk", "def", "spa", "spd", "spe", "accuracy", "evasion"]
const BOOST_TABLE: Array[float] = [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0]


static func to_id(text: Variant) -> String:
	if text is BattleDexEntry:
		return String((text as BattleDexEntry).get_id())
	if text is StringName:
		text = String(text)
	if text is Dictionary:
		text = text.get("id", text.get("name", ""))
	elif text is int or text is float:
		text = str(int(text))
	elif not (text is String):
		return ""

	var out: String = ""
	for ch: Variant in (text as String).to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


static func trunc(num: float, bits: int = 0) -> int:
	var n: int = int(num) & 0xFFFFFFFF
	if bits > 0:
		return n % (1 << bits)
	return n


static func clamp_int_range(num: float, minimum: int = -2147483648, maximum: int = 2147483647) -> int:
	return clampi(int(num), minimum, maximum)


static func modify(value: float, numerator: float, denominator: float = 1.0) -> int:
	var modifier: int = trunc(numerator * 4096.0 / denominator)
	return trunc(float(trunc(value * modifier) + 2048 - 1) / 4096.0)


static func chain(previous_mod: Variant, next_mod: Variant) -> float:
	var a: int = _mod_to_4096(previous_mod)
	var b: int = _mod_to_4096(next_mod)
	return float((a * b + 2048) >> 12) / 4096.0


static func _mod_to_4096(m: Variant) -> int:
	if m is Array:
		return trunc(float(m[0]) * 4096.0 / float(m[1]))
	return trunc(float(m) * 4096.0)


static func apply_boost(stat: int, boost: int) -> int:
	boost = clampi(boost, -6, 6)
	if boost >= 0:
		return int(floor(stat * BOOST_TABLE[boost]))
	return int(floor(stat / BOOST_TABLE[-boost]))
