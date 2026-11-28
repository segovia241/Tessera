class_name TBw2Fx
extends RefCounted
## The Nintendo DS fixed point the battle formulas of Black 2 / White 2 use (`fx32`, 12 bits of
## fraction, NitroSDK's `FX32_CONST`, `FX_MUL`, `FX_Div` and `FX_Sqrt`), so the results are the
## game's to the last unit.
@warning_ignore_start("integer_division")

const SHIFT: int = 12
const ONE: int = 1 << SHIFT
const MASK_32: int = 0xFFFFFFFF


## `FX32_CONST(x)`: the nearest fx32.
static func of(value: float) -> int:
	return int(value * ONE + (0.5 if value >= 0.0 else -0.5))


## `FX_MUL(a, b)`: `(a * b + 0x800) >> 12` on 64 bits.
static func mul(a: int, b: int) -> int:
	return (a * b + 0x800) >> SHIFT


## `FX_Div`: the divider's 64-bit quotient of `numer << 32` by `denom`, rounded to fx32.
static func div(numer: int, denom: int) -> int:
	if denom == 0:
		return 0
	var quotient: int = (numer << 32) / denom
	return (quotient + (1 << 19)) >> 20


## `FX_Sqrt`: the square root unit's result for `x << 32`, rounded to fx32.
static func sqrt_fx(value: int) -> int:
	if value <= 0:
		return 0
	return (isqrt(value << 32) + (1 << 9)) >> 10


## The integer square root (floor), as the DS square root unit gives it.
static func isqrt(value: int) -> int:
	if value <= 0:
		return 0
	var root: int = int(sqrt(float(value)))
	while root > 0 and root * root > value:
		root -= 1
	while (root + 1) * (root + 1) <= value:
		root += 1
	return root


## A value kept to an unsigned 32-bit register.
static func u32(value: int) -> int:
	return value & MASK_32


## A value kept to a signed 32-bit register (`s32` overflow wraps).
static func s32(value: int) -> int:
	var wrapped: int = value & MASK_32
	return wrapped - 0x100000000 if wrapped >= 0x80000000 else wrapped


## `fixed_round` (btl_calc.c): `value * ratio` in fx32, rounded up when the fraction is over half.
static func fixed_round(value: int, ratio: int) -> int:
	var product: int = u32(value * ratio)
	var fraction: int = product & 0xFFF
	var result: int = product >> SHIFT
	if fraction > 0x800:
		result += 1
	return result
