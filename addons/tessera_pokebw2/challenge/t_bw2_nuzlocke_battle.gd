class_name TBw2NuzlockeBattle
extends RefCounted
## The Nuzlocke rules in battle, through `TBw2BattleEvents` (connected by the challenge's late boot):
## - `wild_started`: the first-encounter rule judges the encounter (`TBw2Nuzlocke.judge`) and leaves its
##   verdict in the battle's context: the Ball's refusal (`TBw2WildBattle.ball_refusal`) and whether the
##   battle is the area's encounter;
## - `party_fainted`: permadeath marks the Pokémon dead at once (so no Revive can reach it in the same
##   battle) and writes it in the graveyard;
## - `battle_ended`: the area's result (caught, fled, defeated, lost), and the dead put away as
##   `VAR_NUZLOCKE_DEAD` says.


static func connect_events() -> void:
	var events: TBw2BattleEvents = TBw2BattleEvents.events()
	if not events.wild_started.is_connected(_on_wild_started):
		events.wild_started.connect(_on_wild_started)
	if not events.party_fainted.is_connected(_on_party_fainted):
		events.party_fainted.connect(_on_party_fainted)
	if not events.battle_ended.is_connected(_on_battle_ended):
		events.battle_ended.connect(_on_battle_ended)


static func _on_wild_started(battle_object: RefCounted) -> void:
	var battle: TBw2WildBattle = battle_object as TBw2WildBattle
	if battle == null or not TBw2Nuzlocke.is_on():
		return
	var area: String = str(battle.context.get(TBw2Nuzlocke.CONTEXT_AREA, TBw2Nuzlocke.area_of(battle.map)))
	battle.context.merge(TBw2Nuzlocke.judge(battle.wild, area), true)


static func _on_party_fainted(pokemon: TPokemon, battle_object: RefCounted) -> void:
	var battle: TBw2WildBattle = battle_object as TBw2WildBattle
	var area: String = ""
	var foe: String = ""
	if battle != null:
		area = str(battle.context.get(TBw2Nuzlocke.CONTEXT_AREA, TBw2Nuzlocke.area_of(battle.map)))
		foe = str(battle.context.get("trainer_name", ""))
		if foe.is_empty() and not battle.wild.is_empty():
			foe = battle.wild[0].species
	TBw2Nuzlocke.mark_dead(pokemon, area, foe)


static func _on_battle_ended(battle_object: RefCounted, outcome: StringName) -> void:
	var battle: TBw2WildBattle = battle_object as TBw2WildBattle
	if battle == null:
		return
	if bool(battle.context.get(TBw2Nuzlocke.CONTEXT_COUNTS, false)):
		var area: String = str(battle.context.get(TBw2Nuzlocke.CONTEXT_AREA, ""))
		TBw2ChallengeSection.shared().finish(area, result_of(outcome))
	if TBw2Nuzlocke.is_on():
		TBw2Nuzlocke.put_away_dead(TParty.current())


## The area's result for a battle's outcome.
static func result_of(outcome: StringName) -> StringName:
	match outcome:
		TBw2WildBattle.CAUGHT:
			return TBw2ChallengeSection.RESULT_CAUGHT
		TBw2WildBattle.WON:
			return TBw2ChallengeSection.RESULT_DEFEATED
		TBw2WildBattle.RAN:
			return TBw2ChallengeSection.RESULT_FLED
	return TBw2ChallengeSection.RESULT_LOST
