class_name TBw2Experience
extends RefCounted
## Experience and effort values for defeating a Pokémon, as Black 2 / White 2 gives them (pokebw2
## `src/ov167/btl_server_flow_sub.c`: `AddExpAndEVs`, `ScaleExpGainedByLevel`, `AddEVs`;
## `btl_calc.c`: `CalcBaseExpGain`, `fixed_round`).
##
## - Base: base experience × the defeated Pokémon's level / 5 (×1.5 against a trainer).
## - An Exp. Share takes half, split among the holders still standing.
## - The rest is split among the Pokémon that faced the defeated one and still stand.
## - Each share is scaled by ((2D + 10) / (D + L + 10))^2.5 + 1 (D the defeated level, L the
##   gainer's), in fx32, capped at the experience of level 100.
## - Another trainer's Pokémon ×1.5 (×1.7 from another language), Lucky Egg ×1.5, at most 100000.
## - Effort values: the defeated species' yield, ×2 with a Macho Brace, +4 in its stat with a Power
##   item, ×2 with Pokérus.
##
## `award(base_exp, defeated_level, members)`: `members` holds one Dictionary per party member in
## battle order with `fainted`, `faced` (it faced the defeated one), `item`, `level`, `max_total`
## (its curve's experience at level 100) and optionally `traded`, `foreign`. Returns the experience
## of each, 0 for those that get none.
@warning_ignore_start("integer_division")

const EXP_SHARE: String = "expshare"
const LUCKY_EGG: String = "luckyegg"
const MACHO_BRACE: String = "machobrace"
const BOOST: int = 0x1800
const FOREIGN_BOOST: int = 0x1b33
const MAX_GAIN: int = 100000
const POWER_BONUS: int = 4
## `AddEVs` applies the stats in this order (`sEVParams`), which matters when the total runs out.
const EV_ORDER: PackedStringArray = ["hp", "atk", "def", "spe", "spa", "spd"]
const POWER_ITEMS: Dictionary[String, String] = {
	"powerweight": "hp", "powerbracer": "atk", "powerbelt": "def", "powerlens": "spa", "powerband": "spd",
	"poweranklet": "spe",
}


## `CalcBaseExpGain` with no level difference.
static func base_gain(base_exp: int, defeated_level: int) -> int:
	return base_exp * defeated_level / 5


## `ScaleExpGainedByLevel`.
static func scale(amount: int, level: int, defeated_level: int, max_total: int) -> int:
	var num: int = defeated_level * 2 + 10
	var den: int = defeated_level + level + 10
	var num_scaled: int = TBw2Fx.u32(TBw2Fx.sqrt_fx(num << TBw2Fx.SHIFT) * (num * num)) >> TBw2Fx.SHIFT
	var den_sqrt: int = TBw2Fx.sqrt_fx(den << TBw2Fx.SHIFT)
	var den_scaled: int = TBw2Fx.u32(den * den * den_sqrt) >> TBw2Fx.SHIFT
	if den_scaled == 0:
		return 1
	var result: int = TBw2Fx.u32(amount * num_scaled / den_scaled + 1)
	if max_total > 0 and result > max_total:
		result = max_total
	return result


## `AddExpAndEVs` (experience part).
static func award(base_exp: int, defeated_level: int, members: Array[Dictionary], trainer: bool = false) -> PackedInt32Array:
	var base: int = base_gain(base_exp, defeated_level)
	if trainer:
		base = base * 15 / 10
	var result: PackedInt32Array = PackedInt32Array()
	result.resize(members.size())
	var holders: int = 0
	for member: Dictionary in members:
		if not bool(member.get("fainted", false)) and String(member.get("item", "")) == EXP_SHARE:
			holders += 1
	if holders > 0:
		var shared: int = base / 2
		base -= shared
		shared = maxi(1, shared / holders)
		for i: int in members.size():
			if not bool(members[i].get("fainted", false)) and String(members[i].get("item", "")) == EXP_SHARE:
				result[i] = shared
	var standing: int = 0
	for member: Dictionary in members:
		if bool(member.get("faced", false)) and not bool(member.get("fainted", false)):
			standing += 1
	var each: int = base / standing if standing > 0 else 0
	each = maxi(1, each)
	for i: int in members.size():
		if bool(members[i].get("faced", false)) and not bool(members[i].get("fainted", false)):
			result[i] += each
	for i: int in members.size():
		if result[i] == 0:
			continue
		var member: Dictionary = members[i]
		var gained: int = scale(result[i], int(member.get("level", 1)), defeated_level, int(member.get("max_total", 0)))
		if bool(member.get("traded", false)):
			gained = TBw2Fx.fixed_round(gained, FOREIGN_BOOST if bool(member.get("foreign", false)) else BOOST)
		if String(member.get("item", "")) == LUCKY_EGG:
			gained = TBw2Fx.fixed_round(gained, BOOST)
		result[i] = mini(gained, MAX_GAIN)
	return result


## Whether the gain shows as "a boosted" one (another trainer's Pokémon or a Lucky Egg).
static func is_boosted(member: Dictionary) -> bool:
	return bool(member.get("traded", false)) or String(member.get("item", "")) == LUCKY_EGG


## `AddEVs`: adds the defeated species' yield to `evs` (by stat id), within `max_each` per stat and
## `max_total` in all. Returns what was added per stat.
static func add_evs(evs: Dictionary[String, int], species_yield: Dictionary[String, int], item: String, pokerus: bool,
		max_each: int, max_total: int) -> Dictionary[String, int]:
	var gains: Dictionary[String, int] = {}
	for stat: String in TBw2SpeciesData.EV_STATS:
		var amount: int = int(species_yield.get(stat, 0))
		if item == MACHO_BRACE:
			amount *= 2
		if POWER_ITEMS.get(item, "") == stat:
			amount += POWER_BONUS
		if pokerus:
			amount *= 2
		gains[stat] = amount
	var added: Dictionary[String, int] = {}
	for stat: String in EV_ORDER:
		var amount: int = gains[stat]
		if amount <= 0:
			continue
		var total: int = 0
		for key: String in evs:
			total += int(evs[key])
		var current: int = int(evs.get(stat, 0))
		var room: int = maxi(0, max_total - total)
		var value: int = current + mini(amount, room)
		value = mini(value, max_each)
		added[stat] = maxi(0, value - current)
		evs[stat] = maxi(current, value)
	return added
