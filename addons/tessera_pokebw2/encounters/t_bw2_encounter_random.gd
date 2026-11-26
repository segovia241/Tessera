class_name TBw2EncounterRandom
extends RefCounted
## B2W2's linear congruential random numbers (`GFL_RandomLC`, `GFL_RandomLCAlt` in
## `src/system/gfl_use.c`, `MATH_Rand32`): a 64-bit state `x = x * MUL + ADD`, and a number below
## `max` taken from its high 32 bits as `(high * max) >> 32`. The encounters draw every roll from
## one of these (`shared()`), in the order pokebw2 does, so a seeded run gives pokebw2's results.

const MUL: int = 0x5D588B656C078965
const ADD: int = 0x269EC3
const LOW_32: int = 0xFFFFFFFF

static var _shared: TBw2EncounterRandom = null

var state: int = 0
## Stands in for B2W2's Mersenne Twister, which gives the IVs: seeded with the same seed.
var mt: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	seed_with(seed_value)


func seed_with(seed_value: int) -> void:
	state = seed_value
	mt.seed = seed_value


## The generator the encounters use, seeded from the clock the first time.
static func shared() -> TBw2EncounterRandom:
	if _shared == null:
		_shared = TBw2EncounterRandom.new(int(Time.get_unix_time_from_system() * 1000.0) ^ Time.get_ticks_usec())
	return _shared


## Seeds the shared generator (tests, replays).
static func reseed(seed_value: int) -> void:
	shared().seed_with(seed_value)


func _next_high() -> int:
	state = state * MUL + ADD
	return (state >> 32) & LOW_32


## `GFL_RandomLC(max)`: a number below `max`, or any 32-bit number when `max` is 0.
func lc(max_value: int) -> int:
	var high: int = _next_high()
	if max_value == 0:
		return high
	return (high * max_value) >> 32


## `GFL_RandomLCAlt(max)`: the same without the case for 0 (which gives 0).
func lc_alt(max_value: int) -> int:
	var high: int = _next_high()
	return (high * max_value) >> 32
