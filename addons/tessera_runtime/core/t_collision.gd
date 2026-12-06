class_name TCollision
extends RefCounted
## Collision result flags, combinable with bitwise OR. Values from LEDGE_JUMP up are
## special results, not flags; modules use ids from CUSTOM_START up.

const NONE: int = 0
const OUT_OF_RANGE: int = 1
const BLOCKED: int = 2
const ACTOR: int = 4
const HEIGHT: int = 8
const OUT_OF_BOUNDS: int = 16
const BUSY: int = 32

const SPECIAL: int = 256
const LEDGE_JUMP: int = 256
const LEAVE_WATER: int = 257
## The player walks into a pushable actor that can move on ([TFieldObstacles]).
const PUSH: int = 258
const CUSTOM_START: int = 512


static func is_special(result: int) -> bool:
	return result >= SPECIAL


static func primary(flags: int) -> int:
	if flags >= SPECIAL:
		return flags
	if flags & BUSY:
		return BUSY
	if flags & OUT_OF_RANGE:
		return OUT_OF_RANGE
	if flags & OUT_OF_BOUNDS:
		return OUT_OF_BOUNDS
	if flags & BLOCKED:
		return BLOCKED
	if flags & HEIGHT:
		return HEIGHT
	if flags & ACTOR:
		return ACTOR
	return NONE


static func describe(result: int) -> String:
	match result:
		LEDGE_JUMP:
			return "ledge_jump"
		LEAVE_WATER:
			return "leave_water"
		PUSH:
			return "push"
	var parts: PackedStringArray = []
	if result & OUT_OF_RANGE:
		parts.append("out_of_range")
	if result & BLOCKED:
		parts.append("blocked")
	if result & ACTOR:
		parts.append("actor")
	if result & HEIGHT:
		parts.append("height")
	if result & OUT_OF_BOUNDS:
		parts.append("out_of_bounds")
	if result & BUSY:
		parts.append("busy")
	return "none" if parts.is_empty() else "|".join(parts)
