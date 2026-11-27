class_name TBw2Evolution
extends RefCounted
## When a Pokémon evolves and what into, from the Dex (each evolution's `evo_type`, `evo_level`,
## `evo_item`, `evo_move`, `evo_condition`, gender), and the change itself.
##
## By level (after a battle in which it grew): its level reached (`evo_level`), or high friendship
## (`levelFriendship`, 220 as the games), a held item (`levelHold`) or a known move (`levelMove`),
## by day or night when the condition says so. By item (`useItem`, the evolution stones from the
## bag). Trades and the rest are not done here. An Everstone held stops evolution by level.

const FRIENDSHIP_TO_EVOLVE: int = 220
const EVERSTONE: String = "everstone"
const TYPE_ITEM: String = "useItem"
const TYPE_FRIENDSHIP: String = "levelFriendship"
const TYPE_HOLD: String = "levelHold"
const TYPE_MOVE: String = "levelMove"

## The field effect of the evolution items (the item data's field use 20).
const EFFECT_STONE: StringName = &"bw2_field_20"

## Tests set the time of day: -1 uses the clock, 0 day, 1 night.
static var night_override: int = -1


static func register() -> void:
	TItemUse.register(EFFECT_STONE, use_stone)


## `TItemUse` handler of the evolution stones: asks for a Pokémon on the party screen; one that
## evolves with the stone goes through the evolution scene (no stopping it, as in the games) and
## the stone is used up.
static func use_stone(screen: TGameScreen, item: TItem) -> bool:
	var tree: SceneTree = screen.get_tree()
	var party: TParty = TParty.current()
	if party.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(TBw2ItemEffects.KEY_NO_POKEMON)))
		return false
	var chooser: TGameScreen = screen.open(TBw2ItemEffects.PARTY_SCREEN, {"mode": "choose", "prompt": TBw2ItemEffects.KEY_PROMPT})
	if chooser == null:
		return false
	var chosen: Variant = await chooser.closed
	await tree.process_frame
	if not chosen is int:
		return false
	var pokemon: TPokemon = party.at(int(chosen))
	var target: String = by_item(pokemon, str(item.id))
	if target.is_empty():
		await TMessage.show(tree, str(TranslationServer.translate(&"BW2_EVOLUTION_NO_EFFECT")))
		return false
	return await TBw2EvolutionScreen.play(tree, pokemon, target, false)


## What `pokemon` evolves into on leveling up now, or "".
static func by_level(pokemon: TPokemon) -> String:
	if pokemon == null or pokemon.egg or BattleUtils.to_id(pokemon.item) == EVERSTONE:
		return ""
	for child: BattleSpecies in _children(pokemon):
		if not _fits_gender(child, pokemon) or not _fits_time(child):
			continue
		match child.evo_type:
			"":
				if child.evo_level > 0 and pokemon.level >= child.evo_level:
					return child.name
			TYPE_FRIENDSHIP:
				if pokemon.friendship >= FRIENDSHIP_TO_EVOLVE:
					return child.name
			TYPE_HOLD:
				if not child.evo_item.is_empty() and BattleUtils.to_id(pokemon.item) == BattleUtils.to_id(child.evo_item):
					return child.name
			TYPE_MOVE:
				if not child.evo_move.is_empty() and pokemon.knows_move(BattleUtils.to_id(child.evo_move)):
					return child.name
	return ""


## What `pokemon` evolves into with item `item_id` (an evolution stone), or "".
static func by_item(pokemon: TPokemon, item_id: String) -> String:
	if pokemon == null or pokemon.egg:
		return ""
	for child: BattleSpecies in _children(pokemon):
		if child.evo_type == TYPE_ITEM and BattleUtils.to_id(child.evo_item) == BattleUtils.to_id(item_id) and _fits_gender(child, pokemon):
			return child.name
	return ""


## Turns `pokemon` into `into`: a nickname equal to the old species name follows the new one, the
## HP keep the damage taken, the ability keeps its slot, and the moves the new species learns at
## its level are learned while there is room. Returns the moves learned.
static func evolve(pokemon: TPokemon, into: String) -> PackedStringArray:
	var learned: PackedStringArray = PackedStringArray()
	var target: BattleSpecies = BattleDex.get_species(into)
	if pokemon == null or target == null:
		return learned
	var old_entry: BattleSpecies = pokemon.dex_species()
	var slot: String = "0"
	if old_entry != null:
		for key: String in old_entry.abilities:
			var ability: BattleAbility = old_entry.abilities[key]
			if ability != null and BattleUtils.to_id(ability.name) == BattleUtils.to_id(pokemon.ability):
				slot = key
	var old_max: int = pokemon.max_hp()
	var old_name: String = pokemon.species_name()
	pokemon.species = target.name
	if pokemon.nickname == old_name:
		pokemon.nickname = ""
	var new_ability: BattleAbility = target.abilities.get(slot, target.abilities.get("0")) as BattleAbility
	if new_ability != null:
		pokemon.ability = new_ability.name
	if pokemon.hp > 0:
		pokemon.hp = clampi(pokemon.hp + pokemon.max_hp() - old_max, 1, pokemon.max_hp())
	for move: String in TPokemon.level_up_moves(target, pokemon.level):
		if pokemon.moves.size() < 4 and not pokemon.knows_move(move) and _learned_at(target, move, pokemon.level):
			if pokemon.learn_move(move):
				learned.append(move)
	return learned


static func _learned_at(entry: BattleSpecies, move: String, at_level: int) -> bool:
	var before: PackedStringArray = TPokemon.level_up_moves(entry, at_level - 1) if at_level > 1 else PackedStringArray()
	return not before.has(move)


static func _children(pokemon: TPokemon) -> Array[BattleSpecies]:
	var out: Array[BattleSpecies] = []
	var entry: BattleSpecies = pokemon.dex_species()
	if entry == null:
		return out
	for evo: String in entry.evos:
		var child: BattleSpecies = BattleDex.get_species(evo)
		if child != null:
			out.append(child)
	return out


static func _fits_gender(child: BattleSpecies, pokemon: TPokemon) -> bool:
	return child.gender.is_empty() or child.gender == "N" or child.gender == pokemon.gender


static func _fits_time(child: BattleSpecies) -> bool:
	var condition: String = child.evo_condition.to_lower()
	if not condition.contains("night") and not condition.contains("day"):
		return true
	var night: bool = night_override == 1 if night_override >= 0 \
		else TBw2WildBattle.is_night(TBw2Season.current(), int(Time.get_time_dict_from_system()["hour"]))
	return night if condition.contains("night") else not night
