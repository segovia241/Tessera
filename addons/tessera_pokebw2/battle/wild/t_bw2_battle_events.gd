class_name TBw2BattleEvents
extends RefCounted
## What the game's battles tell the rest of the game, for rules that live outside the battle (a
## challenge mode, a Pokédex, an achievement): `events()` is the one object to connect to.
##
## - `wild_started(battle)`: a wild battle (not a trainer's, not a team battle followed from another
##   player) is about to start, its `TBw2WildBattle` already built: `battle.wild` are the wild
##   Pokémon, `battle.map` the map. A listener may change `battle.context` (the Nuzlocke rules mark
##   whether the encounter counts there).
## - `party_fainted(pokemon, battle)`: a Pokémon of the player's party fainted in a battle, when the
##   battle shows it (`|faint|` of the player's side).
## - `foe_seen(species, gender, shiny, battle)`: a foe was sent out or changed form in front of the
##   player (`|switch|`, `|drag|`, `|detailschange|`, `|replace|`), as Essentials' `pbSetSeen`.
## - `foe_defeated(species, battle)`: a foe fainted.
## - `battle_ended(battle, outcome)`: any battle of `TBw2WildBattle` ended, after its results were
##   written to the party and before `finished`.
## The battle is passed as a `RefCounted` (a `TBw2WildBattle`): naming the class here would compile the
## battle with every script that connects.

@warning_ignore("unused_signal")
signal wild_started(battle: RefCounted)
@warning_ignore("unused_signal")
signal party_fainted(pokemon: TPokemon, battle: RefCounted)
@warning_ignore("unused_signal")
signal foe_seen(species: String, gender: String, shiny: bool, battle: RefCounted)
@warning_ignore("unused_signal")
signal foe_defeated(species: String, battle: RefCounted)
@warning_ignore("unused_signal")
signal battle_ended(battle: RefCounted, outcome: StringName)

static var _events: TBw2BattleEvents = null


static func events() -> TBw2BattleEvents:
	if _events == null:
		_events = TBw2BattleEvents.new()
	return _events
