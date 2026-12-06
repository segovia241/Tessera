class_name TBw2Randomizer
extends RefCounted
## The randomizer (Randomlocke is it with the Nuzlocke mode): wild Pokémon, trainers' teams, given and
## static Pokémon, items found on the map and abilities, each a switch, all drawn from one seed kept in
## the save, so the same save always meets the same Pokémon. Neither Black 2 / White 2 nor La Base de
## Sky have one; the options follow the Universal Pokémon Randomizer, which the community uses for
## Randomlockes:
##
## | Flag | Default | What |
## |---|---|---|
## | `FLAG_RANDOMIZER` | off | The mode. Every option below only applies while it is on. |
## | `FLAG_RANDOM_WILD` | on | Wild Pokémon: each species of an area becomes another one, the same every time in that area ("area 1 to 1"); the overworld's visible Pokémon too. |
## | `FLAG_RANDOM_TRAINERS` | on | Each Pokémon of each trainer's team, the same every battle. |
## | `FLAG_RANDOM_GIFTS` | on | Pokémon given by scripts (`givemon`) and static ones (`setwildbattle`). |
## | `FLAG_RANDOM_ITEMS` | off | Items found on the map (`finditem`: item balls, hidden items), never key items or machines. |
## | `FLAG_RANDOM_ABILITIES` | off | Each species' abilities, per slot (Wonder Guard and the abilities that cannot be suppressed left out); an evolution keeps the slot. |
## | `FLAG_RANDOM_SIMILAR_STRENGTH` | on | A species becomes one whose base stat total is within 10 % of its own (wider when too few are), as the randomizer's "similar strength". |
## | `VAR_RANDOMIZER_SEED` | 0 | The seed; made at random the first time it is needed (`current_seed()`), or set by the game. |
## | `VAR_RANDOMIZER_MAX_DEX` | 0 | The highest National Dex number a species may become; 0, the default, is every species of the battle Dex (649 keeps to Black 2 / White 2's). A species without battle pictures shows Black 2 / White 2's "?" Pokémon (the sprite provider's placeholder) and its "?" icon. |
##
## A legendary or mythical Pokémon only becomes another legendary, and an ordinary one never becomes
## one. Each choice is `hash` of the seed, what is chosen (`wild`, `trainer`...), where (the area, the
## trainer, the map) and the original, so it does not depend on the order things happen in.

const MODE: StringName = &"FLAG_RANDOMIZER"
const WILD: StringName = &"FLAG_RANDOM_WILD"
const TRAINERS: StringName = &"FLAG_RANDOM_TRAINERS"
const GIFTS: StringName = &"FLAG_RANDOM_GIFTS"
const ITEMS: StringName = &"FLAG_RANDOM_ITEMS"
const ABILITIES: StringName = &"FLAG_RANDOM_ABILITIES"
const SIMILAR: StringName = &"FLAG_RANDOM_SIMILAR_STRENGTH"
const SEED: StringName = &"VAR_RANDOMIZER_SEED"
const MAX_DEX: StringName = &"VAR_RANDOMIZER_MAX_DEX"
const SEED_MAX: int = 999999999
const DEFAULT_MAX_DEX: int = 0
const SECTION: String = "BW2_FLAGS_SECTION_RANDOMIZER"
const SECTION_ORDER: int = 60
const OPTIONS: Dictionary[StringName, bool] = {&"FLAG_RANDOM_WILD": true, &"FLAG_RANDOM_TRAINERS": true,
	&"FLAG_RANDOM_GIFTS": true, &"FLAG_RANDOM_ITEMS": false, &"FLAG_RANDOM_ABILITIES": false,
	&"FLAG_RANDOM_SIMILAR_STRENGTH": true}
## How far a similar species' base stat total may be from the original's, and how much wider each try
## looks when fewer than `SIMILAR_MIN` species are that close.
const SIMILAR_SPREAD: float = 0.1
const SIMILAR_STEP: float = 0.05
const SIMILAR_MIN: int = 6
const LEGENDARY_TAGS: PackedStringArray = ["Restricted Legendary", "Sub-Legendary", "Mythical"]
const BANNED_ABILITIES: PackedStringArray = ["wonderguard", "noability"]
const ITEM_POCKETS: PackedStringArray = ["items", "medicine", "berries", "balls"]

## The species that may be chosen: {name, bst, legendary}, sorted by name; built on first use.
static var _pool: Array[Dictionary] = []
static var _pool_max_dex: int = -1
static var _abilities: PackedStringArray = PackedStringArray()
static var _items: PackedStringArray = PackedStringArray()


static func define() -> void:
	TGameFlags.define_section(SECTION, SECTION_ORDER)
	var mode: TGameFlags.Definition = TGameFlags.define_switch(MODE, false, "BW2_FLAG_RANDOMIZER", SECTION, TBw2Flags.OWNER)
	mode.description_key = "BW2_FLAG_RANDOMIZER_INFO"
	for option_name: StringName in OPTIONS:
		var label: String = "BW2_" + String(option_name).trim_prefix("FLAG_")
		var item: TGameFlags.Definition = TGameFlags.define_switch(option_name, OPTIONS[option_name], label, SECTION, TBw2Flags.OWNER)
		item.description_key = label + "_INFO"
	var seed_flag: TGameFlags.Definition = TGameFlags.define_number(SEED, 0, 0, SEED_MAX, "BW2_FLAG_RANDOMIZER_SEED", SECTION, TBw2Flags.OWNER)
	seed_flag.description_key = "BW2_FLAG_RANDOMIZER_SEED_INFO"
	var dex: TGameFlags.Definition = TGameFlags.define_number(MAX_DEX, DEFAULT_MAX_DEX, 0, 1025, "BW2_FLAG_RANDOMIZER_MAX_DEX", SECTION, TBw2Flags.OWNER)
	dex.description_key = "BW2_FLAG_RANDOMIZER_MAX_DEX_INFO"
	dex.presets = PackedInt32Array([0, 151, 251, 386, 493, 649])


## `TItemScript.found_item_filter`: items found on the map go through the randomizer.
static func register_script() -> void:
	TItemScript.found_item_filter = found_item


static func is_on() -> bool:
	return TGameFlags.flag(MODE)


## Whether `option_name` (a `FLAG_RANDOM_*`) applies now.
static func option(option_name: StringName) -> bool:
	return is_on() and TGameFlags.flag(option_name)


## Starts a randomized run with a new seed (call it after `TSave.new_game`); `with_seed` > 0 uses it.
static func start(with_seed: int = 0) -> int:
	TGameFlags.set_value(MODE, true)
	TGameFlags.set_value(SEED, with_seed if with_seed > 0 else 0)
	return current_seed()


## The save's seed, made the first time it is asked for.
static func current_seed() -> int:
	var value: int = TGameFlags.number(SEED)
	if value <= 0:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		value = rng.randi_range(1, SEED_MAX)
		TGameFlags.set_value(SEED, value)
	return value


## A generator for one choice: the seed and `parts` decide it.
static func roll(parts: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("%d|%s" % [current_seed(), parts]).hash()
	return rng


## The species a wild `species_name` met in `area` becomes (itself when the option is off).
static func wild_species(species_name: String, area: String) -> String:
	if not option(WILD):
		return species_name
	return species_for(species_name, "wild|" + area)


## The wild species of the map the player is on (`TBw2WildPokemon.make`).
static func wild_here(species_name: String) -> String:
	if not option(WILD):
		return species_name
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var map: TesseraMap = tree.current_scene as TesseraMap if tree != null else null
	return wild_species(species_name, TBw2Nuzlocke.area_of(map) if map != null else "")


## The species `species_name` becomes for a choice made at `where`: from the pool, a legendary for a
## legendary, of similar strength when `FLAG_RANDOM_SIMILAR_STRENGTH` is on.
static func species_for(species_name: String, where: String) -> String:
	var entry: BattleSpecies = BattleDex.get_species(species_name)
	if entry == null:
		return species_name
	var candidates: Array[Dictionary] = _candidates(entry)
	if candidates.is_empty():
		return species_name
	var rng: RandomNumberGenerator = roll(where + "|" + BattleUtils.to_id(entry.name))
	return str(candidates[rng.randi() % candidates.size()]["name"])


## A trainer's team after the randomizer: each Pokémon another species at its level, its moves those
## it learns by then. `key` is the trainer's (`TBw2Trainers`: map and character, or the trainer id).
static func trainer_team(team: Array[TPokemon], key: String) -> Array[TPokemon]:
	if not option(TRAINERS) and not option(ABILITIES):
		return team
	var out: Array[TPokemon] = []
	for i: int in team.size():
		var original: TPokemon = team[i]
		var made: TPokemon = original
		if option(TRAINERS):
			made = _remade(original, species_for(original.species, "trainer|%s|%d" % [key, i]), "trainer|%s|%d" % [key, i])
		apply_ability(made)
		out.append(made)
	return out


## A Pokémon a script gives (`givemon`) or a static one (`setwildbattle`), after the randomizer; `where`
## is the map's path.
static func gift(pokemon: TPokemon, where: String) -> TPokemon:
	if pokemon == null or not is_on():
		return pokemon
	var made: TPokemon = pokemon
	if option(GIFTS):
		var place: String = "gift|%s" % where
		made = _remade(pokemon, species_for(pokemon.species, place), place)
	apply_ability(made)
	return made


## Gives `pokemon` its species' random ability for the slot its ability is in.
static func apply_ability(pokemon: TPokemon) -> void:
	if pokemon == null or not option(ABILITIES):
		return
	var entry: BattleSpecies = pokemon.dex_species()
	if entry == null:
		return
	var slot: String = "0"
	for key: String in entry.resolved().abilities:
		var ability: BattleAbility = entry.resolved().abilities[key]
		if ability != null and String(ability.get_id()) == BattleUtils.to_id(pokemon.ability):
			slot = key
	pokemon.ability = ability_for(entry.name, slot)


## The random ability of `species_name`'s `slot` ("0", "1", "H").
static func ability_for(species_name: String, slot: String) -> String:
	var pool: PackedStringArray = _ability_pool()
	if pool.is_empty():
		return ""
	var rng: RandomNumberGenerator = roll("ability|%s|%s" % [BattleUtils.to_id(species_name), slot])
	return pool[rng.randi() % pool.size()]


## After an evolution (`TBw2Evolution.evolve`): a random ability of the old species' slot becomes the
## new species' random ability of the same slot.
static func evolve_ability(pokemon: TPokemon, old_species: String, old_ability: String) -> void:
	if pokemon == null or not option(ABILITIES):
		return
	for slot: String in ["0", "1", "H"]:
		if ability_for(old_species, slot) == BattleUtils.to_id(old_ability):
			pokemon.ability = ability_for(pokemon.species, slot)
			return


## `TItemScript.found_item_filter`: the item found at `where` (map and character) after the randomizer.
static func found_item(item_id: StringName, where: String) -> StringName:
	if not option(ITEMS):
		return item_id
	var original: TItem = TItems.item(item_id)
	if original == null or original.key_item or original.has_tag(TBw2Items.TAG_MACHINE):
		return item_id
	var pool: PackedStringArray = _item_pool()
	if pool.is_empty():
		return item_id
	var rng: RandomNumberGenerator = roll("item|%s|%s" % [where, item_id])
	return StringName(pool[rng.randi() % pool.size()])


## Forgets the pools (the species data changed).
static func release() -> void:
	_pool.clear()
	_pool_max_dex = -1
	_abilities = PackedStringArray()
	_items = PackedStringArray()


## A copy of `original` as `species_name`: same level, gender kept when the new species allows it,
## the moves it learns by that level, full HP.
static func _remade(original: TPokemon, species_name: String, where: String) -> TPokemon:
	if species_name == original.species:
		return original
	var rng: RandomNumberGenerator = roll("make|" + where)
	var made: TPokemon = TPokemon.create(species_name, original.level, rng)
	if made == null:
		return original
	made.item = original.item
	made.ivs = original.ivs.duplicate()
	made.evs = original.evs.duplicate()
	made.ot_name = original.ot_name
	made.ot_id = original.ot_id
	made.nickname = ""
	made.shiny = original.shiny
	made.met_level = original.met_level
	return made


static func _candidates(entry: BattleSpecies) -> Array[Dictionary]:
	var pool: Array[Dictionary] = _species_pool()
	var legendary: bool = is_legendary(entry)
	var same_kind: Array[Dictionary] = []
	for row: Dictionary in pool:
		if bool(row["legendary"]) == legendary and str(row["name"]) != entry.name:
			same_kind.append(row)
	if same_kind.is_empty():
		same_kind = pool
	if not TGameFlags.flag(SIMILAR):
		return same_kind
	var bst: int = entry.resolved().get_base_stat_total()
	var spread: float = SIMILAR_SPREAD
	while spread < 1.0:
		var close: Array[Dictionary] = []
		for row: Dictionary in same_kind:
			if absf(float(int(row["bst"]) - bst)) <= float(bst) * spread:
				close.append(row)
		if close.size() >= SIMILAR_MIN or close.size() == same_kind.size():
			return close
		spread += SIMILAR_STEP
	return same_kind


static func is_legendary(entry: BattleSpecies) -> bool:
	for tag: String in entry.resolved().tags:
		if LEGENDARY_TAGS.has(tag):
			return true
	return false


## The base forms of every standard species of the battle Dex, up to `VAR_RANDOMIZER_MAX_DEX` when
## it is not 0.
static func _species_pool() -> Array[Dictionary]:
	var max_dex: int = TGameFlags.number(MAX_DEX)
	if _pool_max_dex == max_dex and not _pool.is_empty():
		return _pool
	_pool.clear()
	_pool_max_dex = max_dex
	var ids: PackedStringArray = PackedStringArray(BattleDex.get_all_ids("species"))
	ids.sort()
	for id: String in ids:
		var entry: BattleSpecies = BattleDex.get_species(id)
		if entry == null or entry.num <= 0 or (max_dex > 0 and entry.num > max_dex) or not entry.is_standard():
			continue
		if not entry.forme.is_empty() or not entry.changes_from.is_empty():
			continue
		_pool.append({"name": entry.name, "bst": entry.resolved().get_base_stat_total(), "legendary": is_legendary(entry)})
	return _pool


static func _ability_pool() -> PackedStringArray:
	if not _abilities.is_empty():
		return _abilities
	for id: String in BattleDex.get_all_ids("abilities"):
		var ability: BattleAbility = BattleDex.get_ability(id)
		if ability == null or ability.num <= 0 or not ability.is_standard() or BANNED_ABILITIES.has(id):
			continue
		if ability.flags.has("cantsuppress"):
			continue
		_abilities.append(id)
	return _abilities


static func _item_pool() -> PackedStringArray:
	if not _items.is_empty():
		return _items
	var ids: PackedStringArray = PackedStringArray(TBw2Items.data().keys())
	ids.sort()
	for id: String in ids:
		var item: TItem = TItems.item(StringName(id))
		if item == null or item.key_item or item.price <= 0 or item.has_tag(TBw2Items.TAG_MACHINE):
			continue
		if not ITEM_POCKETS.has(String(item.pocket)):
			continue
		_items.append(id)
	return _items
