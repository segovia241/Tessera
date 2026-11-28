class_name TBw2Escape
extends RefCounted
## Running from a wild battle as Black 2 / White 2 does (pokebw2 `src/ov167/btl_server_flow.c`:
## `ServerControl_Escape`, `ServerControl_EscapeSub`, `ServerEvent_CheckSureEscape`).
##
## - A Smoke Ball or Run Away always escapes (`sure`), with its own message.
## - Faster than the first foe (raw Speed, no stat stages): escapes.
## - Otherwise the chance out of 256 is `((speed << 12) / foe_speed * 128 >> 12) + 30 * attempts`
##   (`attempts`: earlier failed tries this battle, at most 30) against `BattleRandom(256)`.
## - A failure costs the turn ("Couldn't get away!", message 0x49) and adds one attempt.
## Trapping (Shadow Tag, Arena Trap, Mean Look, binding moves...) is checked before: the player is
## told "Can't escape!" (0x4a) and chooses again.
@warning_ignore_start("integer_division")

const RESULT_ESCAPED: String = "escaped"
const RESULT_FAILED: String = "failed"
const MAX_ATTEMPTS: int = 30
const SURE_ITEM: String = "smokeball"
const SURE_ABILITY: String = "runaway"


## The chance out of 256, 256 or more when it cannot fail.
static func chance(speed: int, foe_speed: int, attempts: int) -> int:
	if foe_speed <= 0 or speed > foe_speed:
		return 256
	return ((((speed << 12) / foe_speed) * 128) >> 12) + mini(attempts, MAX_ATTEMPTS) * 30


## Whether the player escapes. `rng` is `func(n: int) -> int`; it is called (once, with 256) only
## when the escape can fail.
static func roll(speed: int, foe_speed: int, attempts: int, rng: Callable) -> bool:
	if foe_speed <= 0 or speed > foe_speed:
		return true
	return int(rng.call(256)) < chance(speed, foe_speed, attempts)


## `ServerEvent_CheckSureEscape`: "item" for a Smoke Ball, "ability" for Run Away, "" otherwise.
static func sure(item: String, ability: String) -> String:
	if item == SURE_ITEM:
		return "item"
	if ability == SURE_ABILITY:
		return "ability"
	return ""
