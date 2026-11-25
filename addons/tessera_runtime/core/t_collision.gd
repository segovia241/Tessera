class_name TCollision
extends RefCounted
## Collision result flags, combinable with bitwise OR. Values from LEDGE_JUMP up are
## special results, not flags; modules use ids from CUSTOM_START up.

const NONE := 0
const OUT_OF_RANGE := 1
const BLOCKED := 2
const ACTOR := 4
const HEIGHT := 8
const OUT_OF_BOUNDS := 16
const BUSY := 32

const SPECIAL := 256
const LEDGE_JUMP := 256
const LEAVE_WATER := 257
const CUSTOM_START := 512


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
