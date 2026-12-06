class_name TBw2WildSetup
extends RefCounted
## The `TBattleSetup` of a wild battle, made from the party as it is now (`BtlSetup_SetWildNormal`):
## each member with its current HP, status, PP (with its PP Ups), held item, ability, moves, level,
## nature, IVs, EVs and nickname, against the wild Pokémon. Eggs stay out; the first member able to
## fight leads and the others follow in party order (`indices` maps each team position to its party
## index). The setup's "wild" option carries what `TBw2WildEngine` needs that a Showdown team
## cannot say (see there).

const AI_NAME: String = "wild"

var setup: TBattleSetup = null
## Party index of each member of the player's battle team, in team order.
var indices: PackedInt32Array = PackedInt32Array()
var party: TParty = null
var wild: Array[TPokemon] = []


## Null when the party has nobody able to fight or there is no wild Pokémon. `player_name` is the
## player's name in the game ("" when it has none yet): a member whose trainer has another name
## counts as another trainer's (more experience).
static func build(from_party: TParty, opponents: Array[TPokemon], context: Dictionary = {}, bag: TBag = null,
		player_name: String = "") -> TBw2WildSetup:
	if from_party == null or opponents.is_empty() or from_party.first_able() < 0:
		return null
	var made: TBw2WildSetup = TBw2WildSetup.new()
	made.party = from_party
	made.wild = opponents
	made.indices = team_order(from_party)
	var entries: PackedStringArray = PackedStringArray()
	var party_data: Array = []
	for index: int in made.indices:
		var pokemon: TPokemon = from_party.at(index)
		entries.append(pokemon.to_packed())
		party_data.append(member_data(pokemon, player_name))
	var second: int = int(context.get("partner_count", 0))
	var first: int = opponents.size() - second
	var pair: bool = second > 0 and first > 0
	var foe_entries: PackedStringArray = PackedStringArray()
	var foes: Array = []
	for index: int in foe_order(first, second):
		var pokemon: TPokemon = opponents[index]
		foe_entries.append(pokemon.to_packed())
		foes.append({"hp": pokemon.hp, "status": pokemon.status})
	var double: bool = pair or ((bool(context.get("double", false)) or not String(context.get("partner", "")).is_empty()) and opponents.size() > 1)
	var battle_format: String = TBattleBackend.DOUBLES if double else TBattleBackend.SINGLES
	var name: String = player_name if not player_name.is_empty() else "Player"
	var foe_name: String = str(context.get("trainer_name", "")) if bool(context.get("trainer", false)) else ""
	made.setup = TBattleSetup.vs_ai("]".join(entries), "]".join(foe_entries), battle_format, name, foe_name if not foe_name.is_empty() else AI_NAME)
	if pair:
		var first_entries: PackedStringArray = PackedStringArray()
		var second_entries: PackedStringArray = PackedStringArray()
		for i: int in opponents.size():
			(first_entries if i < first else second_entries).append(opponents[i].to_packed())
		made.setup.partner_teams = {"p2a": "]".join(first_entries), "p2b": "]".join(second_entries)}
		made.setup.seats["p2a"] = TBattleSetup.Seat.AI
		made.setup.seats["p2b"] = TBattleSetup.Seat.AI
		made.setup.names["p2a"] = foe_name
		made.setup.names["p2b"] = str(context.get("partner_name", ""))
		made.setup.partner_team_size = 6
		made.setup.merge_partner_teams()
	made.setup.options = {"wild": {"party": party_data, "foes": foes, "items": medicine_effects(bag),
		"context": engine_context(context)}}
	return made


## The foes' order in the battle's team: one trainer's (`first` Pokémon), or two trainers' as
## `TBattleSetup.merge_partner_teams` puts them, each one's lead first, then the rest of the first's
## and of the second's (`second` Pokémon).
static func foe_order(first: int, second: int) -> PackedInt32Array:
	var order: PackedInt32Array = PackedInt32Array()
	if second <= 0 or first <= 0:
		for i: int in first + maxi(second, 0):
			order.append(i)
		return order
	order.append(0)
	order.append(first)
	for i: int in range(1, first):
		order.append(i)
	for i: int in range(first + 1, first + second):
		order.append(i)
	return order


## Party indices in battle order: the first member able to fight, then the rest in party order
## (eggs left out).
static func team_order(from_party: TParty) -> PackedInt32Array:
	var order: PackedInt32Array = PackedInt32Array()
	var lead: int = from_party.first_able()
	if lead >= 0:
		order.append(lead)
	for index: int in from_party.battle_indices():
		if index != lead:
			order.append(index)
	return order


## What the engine keeps of a member: its current state and what it needs for experience.
static func member_data(pokemon: TPokemon, player_name: String = "") -> Dictionary:
	var max_pp: Array = []
	var pp: Array = []
	for i: int in pokemon.moves.size():
		max_pp.append(pokemon.move_max_pp(i))
		pp.append(pokemon.move_pp[i] if i < pokemon.move_pp.size() else pokemon.move_max_pp(i))
	var table: Array = []
	var curve: String = pokemon.growth_curve()
	for level: int in TPokemon.MAX_LEVEL + 1:
		table.append(TPokemonGrowth.experience_for(curve, level))
	var evs: Dictionary = {}
	for stat: String in TPokemon.STATS:
		evs[stat] = int(pokemon.evs.get(stat, 0))
	var traded: bool = not player_name.is_empty() and not pokemon.ot_name.is_empty() and pokemon.ot_name != player_name
	return {
		"hp": 0 if pokemon.is_fainted() else pokemon.hp,
		"status": pokemon.status,
		"pp": pp,
		"max_pp": max_pp,
		"level": pokemon.level,
		"experience": pokemon.experience,
		"exp_table": table,
		"learnset": learnset_after(pokemon),
		"item": pokemon.item,
		"evs": evs,
		"moves": Array(pokemon.moves),
		"traded": traded,
		"foreign": false,
		"pokerus": pokemon.has_pokerus(),
		"exp_limit": TBw2LevelCap.experience_limit(pokemon),
	}


## The moves a Pokémon learns by level from its next level on, as {"level": [move ids]}, from the
## newest generation with level-up data (the one `TPokemon.create` uses).
static func learnset_after(pokemon: TPokemon) -> Dictionary:
	var result: Dictionary = {}
	var entry: BattleSpecies = pokemon.dex_species()
	if entry == null:
		return result
	var learnset: Dictionary[StringName, PackedStringArray] = entry.get_learnset()
	for generation: int in range(9, 0, -1):
		var prefix: String = "%dL" % generation
		var found: bool = false
		for move_id: StringName in learnset:
			for source: String in learnset[move_id]:
				if not source.begins_with(prefix):
					continue
				found = true
				var at: int = int(source.substr(prefix.length()))
				if at > pokemon.level:
					var key: String = str(at)
					var list: Array = result.get(key, [])
					if not list.has(String(move_id)):
						list.append(String(move_id))
					result[key] = list
		if found:
			break
	for key: Variant in result:
		(result[key] as Array).sort()
	return result


## Medicine and battle item ids in `bag` to their effect parameters (the items `TBw2WildEngine`
## can use).
static func medicine_effects(bag: TBag) -> Dictionary:
	var result: Dictionary = {}
	if bag == null:
		return result
	for pocket: StringName in TItems.pocket_ids():
		for id: StringName in bag.items_in(pocket):
			var item: TItem = TItems.item(id)
			if item != null and (item.field_effect == TBw2Items.EFFECT_MEDICINE or item.has_tag(TBw2Items.TAG_BATTLE_ITEM)):
				result[String(id)] = item.effect_params.duplicate()
	return result


static func engine_context(context: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["can_run", "dark_grass", "fishing", "dark_place", "night", "dex_caught", "caught_species", "trainer", "capture_exp", "dynamax", "terastal", "raid", "raid_shields", "raid_shield_at", "raid_shield_damage", "raid_actions", "raid_players", "battle_weather", "battle_terrain"]:
		if context.has(key):
			result[key] = context[key]
	if not result.has("can_run"):
		result["can_run"] = true
	return result


## A `TBw2WildEngine` for this setup (the session's backend).
func make_engine() -> TBw2WildEngine:
	return TBw2WildEngine.new()
