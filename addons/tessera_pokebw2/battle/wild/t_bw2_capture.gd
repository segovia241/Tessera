class_name TBw2Capture
extends RefCounted
## Black 2 / White 2's capture (pokebw2 `src/ov167/btl_server_flow_sub.c`: `CheckBallCapture`,
## `GetBallCaptureMod`, `GetDarkGrassCaptureMod`, `CheckCriticalCapture`) in the DS's fixed point
## (`TBw2Fx`), so the shakes are the game's for the same random numbers.
##
## `attempt(target, rng)`: `target` keys `ball` (item id), `catch_rate` (else from `species`),
## `max_hp`, `hp`, `status`, `level`, `types`, `turn` (turns already played, 0 on the first),
## `already_caught`, `dex_caught` (species caught), `dark_grass`, `fishing`, `dark_place` (a cave
## background, dark at any hour), `night`. `rng` is `func(n: int) -> int` in [0, n), the battle's
## random numbers (`BattleRandom`). Returns {caught, shakes (0..3), critical}.
##
## Not in B2W2, so ×1 here as there: the Apricorn Balls, Safari, Sport, Park, Dream, Cherish,
## Premier, Luxury, Heal and Friend Balls (Heal and Friend do their thing after the capture). The
## Pass Power capture bonus does not exist in Tessera.
@warning_ignore_start("integer_division")

const MASTER_BALL: String = "masterball"
const MAX_SHAKES: int = 3
const SHAKE_RANGE: int = 65536
const CRITICAL_RANGE: int = 256


## `GetBallCaptureMod`: the ball's multiplier in fx32.
static func ball_modifier(target: Dictionary) -> int:
	var types: PackedStringArray = PackedStringArray(target.get("types", PackedStringArray()))
	var turn: int = int(target.get("turn", 0))
	match String(target.get("ball", "pokeball")):
		"greatball":
			return TBw2Fx.of(1.5)
		"ultraball":
			return TBw2Fx.of(2.0)
		"netball":
			if types.has("Water") or types.has("Bug"):
				return TBw2Fx.of(3.0)
		"diveball":
			if bool(target.get("fishing", false)):
				return TBw2Fx.of(3.5)
		"nestball":
			var level: int = int(target.get("level", 100))
			if level < 30:
				return TBw2Fx.of(float(mini(41 - level, 40))) / 10
		"repeatball":
			if bool(target.get("already_caught", false)):
				return TBw2Fx.of(3.0)
		"timerball":
			return mini(turn * TBw2Fx.of(0.3) + TBw2Fx.ONE, TBw2Fx.of(4.0))
		"duskball":
			if bool(target.get("dark_place", false)) or bool(target.get("night", false)):
				return TBw2Fx.of(3.5)
		"quickball":
			if turn == 0:
				return TBw2Fx.of(5.0)
	return TBw2Fx.ONE


## `GetDarkGrassCaptureMod`: harder the fewer species caught.
static func dark_grass_modifier(caught: int) -> int:
	if caught > 600:
		return TBw2Fx.ONE
	if caught > 450:
		return TBw2Fx.of(0.9)
	if caught > 300:
		return TBw2Fx.of(0.8)
	if caught > 150:
		return TBw2Fx.of(0.7)
	if caught > 30:
		return TBw2Fx.of(0.5)
	return TBw2Fx.of(0.3)


## The capture value (fx32) that `CheckBallCapture` compares with 255.
static func capture_value(target: Dictionary) -> int:
	var max_hp: int = TBw2Fx.u32(maxi(1, int(target.get("max_hp", 1))) * 3)
	var hp: int = clampi(int(target.get("hp", 1)), 0, maxi(1, int(target.get("max_hp", 1))))
	var base: int = TBw2Fx.u32(max_hp - hp * 2)
	var rate: int = TBw2Fx.s32(base << TBw2Fx.SHIFT)
	if bool(target.get("dark_grass", false)):
		rate = TBw2Fx.s32(TBw2Fx.mul(rate, dark_grass_modifier(int(target.get("dex_caught", 0)))))
	var species_rate: int = int(target["catch_rate"]) if target.has("catch_rate") else TBw2SpeciesData.catch_rate(String(target.get("species", "")))
	rate = TBw2Fx.s32(rate * (species_rate & 0xFFFF))
	rate = TBw2Fx.u32(TBw2Fx.mul(rate, ball_modifier(target))) / max_hp
	rate = TBw2Fx.s32(rate)
	match String(target.get("status", "")):
		"slp", "frz":
			rate = TBw2Fx.mul(rate, TBw2Fx.of(2.5))
		"par", "brn", "psn", "tox":
			rate = TBw2Fx.mul(rate, TBw2Fx.of(1.5))
	return rate


## The chance out of 65536 of each shake for a capture value under 255.
static func shake_threshold(value: int) -> int:
	if value <= 0:
		return 0
	return TBw2Fx.div(TBw2Fx.of(65536.0), TBw2Fx.sqrt_fx(TBw2Fx.sqrt_fx(TBw2Fx.div(TBw2Fx.of(255.0), value)))) >> TBw2Fx.SHIFT


## `CheckCriticalCapture`: likelier the more species caught; never with 30 or fewer (and then
## no random number is drawn).
static func critical(caught: int, value: int, rng: Callable) -> bool:
	var ratio: int = 0
	if caught > 600:
		ratio = TBw2Fx.of(2.5)
	elif caught > 450:
		ratio = TBw2Fx.of(2.0)
	elif caught > 300:
		ratio = TBw2Fx.of(1.5)
	elif caught > 150:
		ratio = TBw2Fx.ONE
	elif caught > 30:
		ratio = TBw2Fx.of(0.5)
	else:
		return false
	var capped: int = mini(value, TBw2Fx.of(255.0))
	capped = TBw2Fx.mul(capped, ratio) / 6
	return int(rng.call(CRITICAL_RANGE)) < (capped >> TBw2Fx.SHIFT)


## `CheckBallCapture`.
static func attempt(target: Dictionary, rng: Callable) -> Dictionary:
	if String(target.get("ball", "")) == MASTER_BALL:
		return {"caught": true, "shakes": MAX_SHAKES, "critical": false}
	var value: int = capture_value(target)
	var is_critical: bool = critical(int(target.get("dex_caught", 0)), value, rng)
	if value >= TBw2Fx.of(255.0):
		return {"caught": true, "shakes": 1 if is_critical else MAX_SHAKES, "critical": is_critical}
	var checks: int = 1 if is_critical else MAX_SHAKES
	var threshold: int = shake_threshold(value)
	var shakes: int = 0
	for i: int in checks:
		if int(rng.call(SHAKE_RANGE)) < threshold:
			shakes += 1
		else:
			return {"caught": false, "shakes": shakes, "critical": is_critical}
	return {"caught": true, "shakes": shakes, "critical": is_critical}
