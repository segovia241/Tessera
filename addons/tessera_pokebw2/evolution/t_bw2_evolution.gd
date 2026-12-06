class_name TBw2Evolution
extends RefCounted
## When a Pokémon evolves and what into, from the Dex (each evolution's `evo_type`, `evo_level`,
## `evo_item`, `evo_move`, `evo_condition`, gender), and the change itself.
##
## By level (after a battle in which it grew): its level reached (`evo_level`), or high friendship
## (`levelFriendship`, 220 as the games), a held item (`levelHold`) or a known move (`levelMove`),
## by day or night when the condition says so. By item (`useItem`, the evolution stones from the
## bag). Trades and the rest are not done here. An Everstone held stops evolution by level.
##
## Regional forms: an evolution the Dex marks with a region (`evoRegion`: Raichu of Alola, Marowak
## of Alola, Weezing of Galar...) happens only on a map whose region (`TRegions.current`) evolves
## that region's forms (`REGION_FORMS_KEY`, set in the editor's Regions module), and there it comes
## before the evolution with no region that the same way gives (as Sun and Moon: Pikachu becomes
## Raichu of Alola in Alola and Raichu elsewhere).

const FRIENDSHIP_TO_EVOLVE: int = 220
const EVERSTONE: String = "everstone"
const TYPE_ITEM: String = "useItem"
const TYPE_FRIENDSHIP: String = "levelFriendship"
const TYPE_HOLD: String = "levelHold"
const TYPE_MOVE: String = "levelMove"
## The region's field naming whose regional forms evolve there ("Alola", "Galar"...; "" for none).
const REGION_FORMS_KEY: String = "evolution_forms"
## The regions whose forms the Dex marks (`evoRegion`) and a region can evolve.
const REGIONAL_FORMS: PackedStringArray = ["Alola", "Galar", "Hisui", "Paldea"]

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
## HP keep the damage taken and the ability keeps its slot. Returns the moves the new species learns
## at its level that it does not know, for `TBw2MoveLearning` (`PokeParty_LearnNextLevelMove`).
static func evolve(pokemon: TPokemon, into: String) -> PackedStringArray:
	var to_learn: PackedStringArray = PackedStringArray()
	var target: BattleSpecies = BattleDex.get_species(into)
	if pokemon == null or target == null:
		return to_learn
	var old_entry: BattleSpecies = pokemon.dex_species()
	var slot: String = "0"
	if old_entry != null:
		for key: String in old_entry.abilities:
			var ability: BattleAbility = old_entry.abilities[key]
			if ability != null and BattleUtils.to_id(ability.name) == BattleUtils.to_id(pokemon.ability):
				slot = key
	var old_max: int = pokemon.max_hp()
	var old_name: String = pokemon.species_name()
	var old_ability: String = pokemon.ability
	pokemon.species = target.name
	if pokemon.nickname == old_name:
		pokemon.nickname = ""
	var new_ability: BattleAbility = target.abilities.get(slot, target.abilities.get("0")) as BattleAbility
	if new_ability != null:
		pokemon.ability = new_ability.name
	TBw2Randomizer.evolve_ability(pokemon, old_name, old_ability)
	TBw2Pokedex.shared().register_owned(pokemon)
	if pokemon.hp > 0:
		pokemon.hp = clampi(pokemon.hp + pokemon.max_hp() - old_max, 1, pokemon.max_hp())
	for move: String in TPokemon.level_up_moves(target, pokemon.level):
		if not pokemon.knows_move(move) and _learned_at(target, move, pokemon.level) and not to_learn.has(move):
			to_learn.append(move)
	return to_learn


static func _learned_at(entry: BattleSpecies, move: String, at_level: int) -> bool:
	var before: PackedStringArray = TPokemon.level_up_moves(entry, at_level - 1) if at_level > 1 else PackedStringArray()
	return not before.has(move)


## What `pokemon` may evolve into here: the evolutions of this region's forms first, then the ones
## with no region; those of another region are left out.
static func _children(pokemon: TPokemon) -> Array[BattleSpecies]:
	var regional: Array[BattleSpecies] = []
	var out: Array[BattleSpecies] = []
	var entry: BattleSpecies = pokemon.dex_species()
	if entry == null:
		return out
	var forms: String = BattleUtils.to_id(str(TRegions.current().get(REGION_FORMS_KEY, "")))
	for evo: String in entry.evos:
		var child: BattleSpecies = BattleDex.get_species(evo)
		if child == null:
			continue
		var region: String = BattleUtils.to_id(str(child.extra.get("evoRegion", "")))
		if region.is_empty():
			out.append(child)
		elif region == forms:
			regional.append(child)
	regional.append_array(out)
	return regional


static func _fits_gender(child: BattleSpecies, pokemon: TPokemon) -> bool:
	return child.gender.is_empty() or child.gender == "N" or child.gender == pokemon.gender


static func _fits_time(child: BattleSpecies) -> bool:
	var condition: String = child.evo_condition.to_lower()
	if not condition.contains("night") and not condition.contains("day"):
		return true
	var night: bool = night_override == 1 if night_override >= 0 \
		else TBw2WildBattle.is_night(TBw2Season.current(), int(Time.get_time_dict_from_system()["hour"]))
	return night if condition.contains("night") else not night
