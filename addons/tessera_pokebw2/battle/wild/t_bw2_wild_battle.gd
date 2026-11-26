class_name TBw2WildBattle
extends RefCounted
## A wild battle started from the field: the player's party against `wild` (one Pokémon, or two
## for a double battle). The field side (encounters) calls `start`; when the battle is over the
## party already holds the results and `finished` gives the outcome. One at a time (`active`).
##
## `context` keys: `terrain` (`TERRAIN_*`), `double` (bool), `environment` (a battle background
## id), `table` (the encounter table id), `can_run` (bool, default true).

signal finished(outcome: StringName)

const WON: StringName = &"won"
const RAN: StringName = &"ran"
const CAUGHT: StringName = &"caught"
const BLACKED_OUT: StringName = &"blacked_out"
const TERRAIN_GRASS: StringName = &"grass"
const TERRAIN_DARK_GRASS: StringName = &"dark_grass"
const TERRAIN_WATER: StringName = &"water"
const TERRAIN_CAVE: StringName = &"cave"

static var active: TBw2WildBattle = null

var map: TesseraMap = null
var player: TesseraActor = null
var wild: Array[TPokemon] = []
var context: Dictionary = {}
var outcome: StringName = &""


## Starts a wild battle; null when one is already running.
static func start(on_map: TesseraMap, by: TesseraActor, opponents: Array[TPokemon], battle_context: Dictionary = {}) -> TBw2WildBattle:
	if is_running():
		return null
	var battle: TBw2WildBattle = TBw2WildBattle.new()
	battle.map = on_map
	battle.player = by
	battle.wild = opponents
	battle.context = battle_context
	active = battle
	battle.run.call_deferred()
	return battle


static func is_running() -> bool:
	return active != null


## Plays the battle and ends it. Placeholder until the battle bridge exists: ends as `RAN`.
func run() -> void:
	end(RAN)


func end(result: StringName) -> void:
	outcome = result
	if active == self:
		active = null
	finished.emit(result)
