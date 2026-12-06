class_name TBw2LevelCap
extends RefCounted
## The level cap: a level the game sets at any moment, above which none of the player's Pokémon can
## grow by any way the game has: battle experience (Exp. Share and a capture's experience included,
## `TBw2WildEngine`), a Rare Candy, the Exp. Candies (`TBw2ItemEffects`), and whatever is added later
## that gives experience or levels (a daycare) through `limit_gain`. It works in any game, not only in
## the Nuzlocke mode. Neither Black 2 / White 2 nor La Base de Sky have one; it follows the common
## fangame rule ("hard cap", as Pokémon Radical Red and Emerald Imperium have it).
##
## Stored in the save as game flags (`docs/dev/FLAGS.md`):
## - `VAR_LEVEL_CAP` (0..100, 0: no cap): the cap. Scripts: `setlevelcap(N)`, `clearlevelcap`,
##   `getlevelcap` (the cap in VAR_RESULT, 0 without one).
## - `FLAG_LEVEL_CAPS` (on): whether the caps the game sets apply; the player's choice at New Game
##   (off: the game plays without caps although its scripts set them).
## - `VAR_LEVEL_CAP_EXP`: what a Pokémon at the cap gets from experience. `EXP_NONE` (the default):
##   nothing, its experience stays where the cap's level starts; `EXP_FILL`: it keeps gaining up to
##   one point short of the next level, so it grows as soon as the cap is raised.
## A Pokémon already above the cap (given at a higher level, or the cap lowered) keeps its level and
## gains nothing. The debug menu's level change is a developer's tool and does not look at the cap.

const CAP: StringName = &"VAR_LEVEL_CAP"
const ENABLED: StringName = &"FLAG_LEVEL_CAPS"
const EXP_MODE: StringName = &"VAR_LEVEL_CAP_EXP"
const EXP_NONE: int = 0
const EXP_FILL: int = 1
const SECTION: String = "BW2_FLAGS_SECTION_LEVEL_CAP"
const SECTION_ORDER: int = 40
const KEY_ITEM_REFUSED: StringName = &"BW2_LEVEL_CAP_ITEM_REFUSED"


static func define() -> void:
	TGameFlags.define_section(SECTION, SECTION_ORDER)
	var cap_flag: TGameFlags.Definition = TGameFlags.define_number(CAP, 0, 0, TPokemon.MAX_LEVEL, "BW2_FLAG_LEVEL_CAP", SECTION, TBw2Flags.OWNER)
	cap_flag.description_key = "BW2_FLAG_LEVEL_CAP_INFO"
	cap_flag.presets = PackedInt32Array([12, 20, 30, 50])
	var enabled: TGameFlags.Definition = TGameFlags.define_switch(ENABLED, true, "BW2_FLAG_LEVEL_CAPS", SECTION, TBw2Flags.OWNER)
	enabled.description_key = "BW2_FLAG_LEVEL_CAPS_INFO"
	var mode: TGameFlags.Definition = TGameFlags.define_choice(EXP_MODE, EXP_NONE,
		{EXP_NONE: "BW2_FLAG_LEVEL_CAP_EXP_NONE", EXP_FILL: "BW2_FLAG_LEVEL_CAP_EXP_FILL"} as Dictionary[int, String],
		"BW2_FLAG_LEVEL_CAP_EXP", SECTION, TBw2Flags.OWNER)
	mode.description_key = "BW2_FLAG_LEVEL_CAP_EXP_INFO"


static func register_script() -> void:
	TScript.register("setlevelcap", set_cap_command)
	TScript.register("clearlevelcap", clear_cap_command)
	TScript.register("getlevelcap", get_cap_command)


## The cap in force, 0 when there is none (none set, or caps turned off).
static func cap() -> int:
	if not TGameFlags.flag(ENABLED):
		return 0
	return TGameFlags.number(CAP)


static func set_cap(level: int) -> void:
	TGameFlags.set_value(CAP, clampi(level, 0, TPokemon.MAX_LEVEL))


static func clear() -> void:
	TGameFlags.set_value(CAP, 0)


## The highest level the player's Pokémon may reach now.
static func max_level() -> int:
	var limit: int = cap()
	return limit if limit > 0 else TPokemon.MAX_LEVEL


## Whether `pokemon` is at or above the cap.
static func is_capped(pokemon: TPokemon) -> bool:
	var limit: int = cap()
	return pokemon != null and limit > 0 and pokemon.level >= limit


## The most experience `pokemon` may hold under the cap, -1 without a cap.
static func experience_limit(pokemon: TPokemon) -> int:
	var limit: int = cap()
	if pokemon == null or limit <= 0 or limit >= TPokemon.MAX_LEVEL:
		return -1
	if TGameFlags.number(EXP_MODE) == EXP_FILL:
		return pokemon.experience_at(limit + 1) - 1
	return pokemon.experience_at(limit)


## How much of `amount` experience `pokemon` may take under the cap.
static func limit_gain(pokemon: TPokemon, amount: int) -> int:
	var top: int = experience_limit(pokemon)
	if top < 0:
		return maxi(0, amount)
	return clampi(top - pokemon.experience, 0, maxi(0, amount))


## The message when an item that gives levels or experience cannot be used on `pokemon`.
static func refusal(pokemon: TPokemon) -> String:
	return str(TranslationServer.translate(KEY_ITEM_REFUSED)).format({"name": pokemon.display_name(), "level": cap()})


static func set_cap_command(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	set_cap(TScript.value(TScriptCommands.arg(a, 0, "0")))
	return null


static func clear_cap_command(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	clear()
	return null


## `getlevelcap`: the cap in VAR_RESULT (0 without one); `getlevelcap(VAR_X)` writes it there instead.
static func get_cap_command(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var target: String = TScriptCommands.arg(a, 0)
	TScript.set_var(target if TScript.is_var_name(target) else TScript.RESULT, TGameFlags.number(CAP) if TGameFlags.flag(ENABLED) else 0)
	return null
