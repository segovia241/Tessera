class_name PSPRNG
extends PSObject

var startingSeed: Variant = null
var rng: BattlePRNG

static var trace_limit: int = -1
static var trace: Array = []


func _init(p_seed: Variant = null, initialSeed: Variant = null) -> void:
	if not JS.truthy(p_seed):
		p_seed = PSPRNG.generateSeed()
	if p_seed is Array:
		p_seed = JS.join(p_seed, ",")
	startingSeed = initialSeed if not JS.nullish(initialSeed) else p_seed
	rng = BattlePRNG.new(String(p_seed), String(startingSeed))


func setSeed(p_seed: Variant) -> void:
	rng.set_seed(String(p_seed))


func getSeed() -> String:
	return rng.get_seed()


func clone() -> PSPRNG:
	return PSPRNG.new(rng.get_seed(), startingSeed)


func random(from: Variant = null, to: Variant = null) -> Variant:
	var r: Variant = _random(from, to)
	if trace.size() < trace_limit:
		var frames: Array = get_stack().slice(1, 4).map(func(f: Dictionary) -> String: return "%s:%d" % [f["function"], f["line"]])
		trace.append([from, to, r, " < ".join(frames)])
	return r


func _random(from: Variant = null, to: Variant = null) -> Variant:
	var result: int = rng.next_u32()
	if JS.truthy(from):
		from = JS.floor_(from)
	if JS.truthy(to):
		to = JS.floor_(to)
	if from == null:
		return float(result) / 4294967296.0
	if not JS.truthy(to):
		return (result * int(from)) >> 32 if int(from) >= 0 else JS.floor_(float(result) * from / 4294967296.0)
	return JS.floor_(float(result) * (to - from) / 4294967296.0) + from if (to - from) < 0 else ((result * int(to - from)) >> 32) + int(from)


func randomChance(numerator: Variant, denominator: Variant) -> bool:
	return random(denominator) < numerator


func sample(items: Array) -> Variant:
	if items.is_empty():
		JS.throw_error("Cannot sample an empty array")
		return null
	return items[random(items.size())]


func shuffle(items: Array, start: Variant = 0, end: Variant = null) -> void:
	var s: int = int(JS.to_num(start)) if start != null else 0
	var e: int = items.size() if end == null else int(JS.to_num(end))
	while s < e - 1:
		var next_index: int = random(s, e)
		if s != next_index:
			var tmp: Variant = items[s]
			items[s] = items[next_index]
			items[next_index] = tmp
		s += 1


static func generateSeed() -> String:
	return BattlePRNG.generate_seed()


static func convertSeed(p_seed: Variant) -> String:
	return JS.join(p_seed, ",") if p_seed is Array else String(p_seed)


static func get_(prng: Variant = null) -> PSPRNG:
	if prng is PSPRNG:
		return prng
	return PSPRNG.new(prng)
