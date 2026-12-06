class_name TBw2DexNav
extends TSaveSection
## The DexNav's record (save section `pokebw2.dexnav`, `shared()`): the search level of each species
## and the chain going on. Omega Ruby / Alpha Sapphire's DexNav, kept simple (Black 2 / White 2 have
## none; La Base de Sky has none either):
## - search level: one up each time a Pokémon found with the DexNav is battled to the end (caught,
##   defeated or fled), per species, up to `MAX_LEVEL`;
## - chain: Pokémon of the same species found one after the other with the DexNav, each battled to
##   the end; searching another species, running from one before the battle, or it fleeing because
##   the player ran, breaks it;
## - what a found Pokémon may have (`chances`): its hidden ability, an egg move and up to three
##   perfect IVs, more likely with a higher search level, and the chain adds perfect IVs at 10, 20...
## The numbers are Tessera's, in the constants below; ORAS's own tables (by level bands, with its
## extra chances at chain 5 and 10 and its shiny odds) are not reproduced.
@warning_ignore_start("integer_division")

const ID: StringName = &"pokebw2.dexnav"
const VERSION: int = 1
const KEY_LEVELS: String = "levels"
const KEY_CHAIN_SPECIES: String = "chain_species"
const KEY_CHAIN: String = "chain"
const MAX_LEVEL: int = 999
## Search level from which each chance applies, and the chance there, in percent.
const HIDDEN_ABILITY_STEPS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(5, 5), Vector2i(25, 10), Vector2i(50, 15), Vector2i(100, 20)]
const EGG_MOVE_STEPS: Array[Vector2i] = [Vector2i(0, 20), Vector2i(25, 35), Vector2i(100, 50)]
## Search level from which each count of perfect IVs is given.
const PERFECT_IV_STEPS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(5, 1), Vector2i(25, 2), Vector2i(100, 3)]
## Each this many links of the chain adds one perfect IV.
const CHAIN_IV_STEP: int = 10
const MAX_PERFECT_IVS: int = 3

static var _shared: TBw2DexNav = null

var levels: Dictionary[String, int] = {}
var chain_species: String = ""
var chain: int = 0


func _init() -> void:
	id = ID
	version = VERSION


static func shared() -> TBw2DexNav:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TBw2DexNav = TSave.get_section(ID) as TBw2DexNav
		if existing != null:
			_shared = existing
		else:
			_shared = TBw2DexNav.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TBw2DexNav: could not register the DexNav section (%s)" % error_string(error))
	return _shared


func search_level(species_name: String) -> int:
	return levels.get(TBw2Pokedex.key_of(species_name), 0)


## The chain of `species_name`: the current one when it is that species, else 0.
func chain_of(species_name: String) -> int:
	return chain if not chain_species.is_empty() and chain_species == TBw2Pokedex.key_of(species_name) else 0


## A Pokémon of `species_name` found with the DexNav was battled to the end: its level and the chain
## go up.
func record_battle(species_name: String) -> void:
	var key: String = TBw2Pokedex.key_of(species_name)
	if key.is_empty():
		return
	levels[key] = mini(levels.get(key, 0) + 1, MAX_LEVEL)
	chain = chain + 1 if chain_species == key else 1
	chain_species = key


func break_chain() -> void:
	chain = 0
	chain_species = ""


## What a Pokémon of `species_name` found now may have: {hidden_ability (percent), egg_move
## (percent), perfect_ivs (count)}.
func chances(species_name: String) -> Dictionary:
	var level: int = search_level(species_name)
	var ivs: int = mini(_step(PERFECT_IV_STEPS, level) + chain_of(species_name) / CHAIN_IV_STEP, MAX_PERFECT_IVS)
	return {"hidden_ability": _step(HIDDEN_ABILITY_STEPS, level), "egg_move": _step(EGG_MOVE_STEPS, level), "perfect_ivs": ivs}


static func _step(steps: Array[Vector2i], level: int) -> int:
	var value: int = 0
	for step: Vector2i in steps:
		if level >= step.x:
			value = step.y
	return value


func reset() -> void:
	levels.clear()
	break_chain()


func write() -> Dictionary:
	return {KEY_LEVELS: levels.duplicate(), KEY_CHAIN_SPECIES: chain_species, KEY_CHAIN: chain}


func read(data: Dictionary) -> void:
	reset()
	var stored: Variant = data.get(KEY_LEVELS, {})
	if stored is Dictionary:
		for key: Variant in (stored as Dictionary):
			levels[str(key)] = int((stored as Dictionary)[key])
	chain_species = str(data.get(KEY_CHAIN_SPECIES, ""))
	chain = int(data.get(KEY_CHAIN, 0))
