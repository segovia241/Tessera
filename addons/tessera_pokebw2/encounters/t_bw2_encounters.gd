class_name TBw2Encounters
extends RefCounted
## Wild encounters while walking in grass and surfing, after pokebw2's `src/ov036/field_encount.c`.
## The module's boot hooks every map on arrival ([signal TMapTravel.Events.map_entered]) and
## listens to its world's steps; only the local player's own steps count, so remote players never
## start one. Each finished motion (a step, or a turn in place, as B2W2's `walking`) climbs the rate
## of the terrain under the player (`EncSys_Update`, `EncSys_UpdateEncountRate`), and unless a warp,
## Repel wearing off, a script or a screen took the step, rolls for a battle (`EventWildBattleCall_CreateRandom`,
## `EncSys_CheckRNGEncounter`). An encounter makes the wild Pokémon ([TBw2WildPokemon]), plays the
## transition (screen id `encounter_transition`, [TBw2EncounterTransition]) and starts
## [TBw2WildBattle]; the player stays locked until the battle has finished.
##
## Tables are [TBw2EncounterTable] files named by the map's [member TBw2MapProperties.encounter_table]
## (per season: [method TBw2MapProperties.encounter_table_for]), looked up in `TABLE_DIRS`.

const TABLE_DIRS: PackedStringArray = ["res://assets/encounters", "res://templates/pokebw2/assets/encounters"]
const SCREEN_ID: StringName = &"encounter_transition"
## Dark grass: tall grass where 40 % of encounters are double battles (B2W2's `MapTile_IsTallGrassDoubleBtl`).
const DARK_GRASS: int = TBehavior.CUSTOM_START
## Ground with encounters that is not grass: cave and indoor floors (B2W2's `TILE_FLAG_ENCOUNT` there).
const ENCOUNTER_FLOOR: int = TBehavior.CUSTOM_START + 1
## The behavior flag of ground with encounters other than grass and water.
const F_ENCOUNTER: int = TBehavior.F_CUSTOM_START
const STEP_COUNTER_CAP: int = 10 * 4096
const KEY_REPEL_WORE_OFF: StringName = &"BW2_REPEL_WORE_OFF"

## The walking rate of B2W2's `EncountState`: the terrain it climbs on and how far it climbed.
class State:
	extends RefCounted
	var terrain: int = -1
	var step_counter: int = 0
	var block_counter: int = 0
	var step_increment: int = 0
	var rate: int = 1

	## `EncountState_SetTerrain`.
	func set_terrain(behavior: int) -> void:
		terrain = behavior
		step_counter = 0
		rate = 1
		block_counter = 0
		step_increment = 0


static var state: State = State.new()
static var _tables: Dictionary[StringName, TBw2EncounterTable] = {}
static var _from_cells: Dictionary[int, Vector2i] = {}
static var _bumped: Dictionary[int, bool] = {}
static var _busy: bool = false
static var _lock: RefCounted = RefCounted.new()
## The last encounter started (for tests and the debug menu): {kind, terrain, wild, context}.
static var last: Dictionary = {}


static func register() -> void:
	TBehavior.register(DARK_GRASS, "dark_grass", TBehavior.F_GRASS)
	TBehavior.register(ENCOUNTER_FLOOR, "encounter_floor", F_ENCOUNTER)
	TDataTiles.set_style("dark_grass", "DGRS", Color(0.1, 0.35, 0.15))
	TDataTiles.set_style("encounter_floor", "ENC", Color(0.55, 0.4, 0.25))
	TGameScreens.register(SCREEN_ID, TBw2EncounterTransition.SCENE)
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(on_map_entered):
		events.map_entered.connect(on_map_entered)


## The table `id` from the first of `TABLE_DIRS` that has `<id>.tres`, or null. An id that is a
## resource path ("res://...tres") is that file.
static func table(id: StringName) -> TBw2EncounterTable:
	if id == &"":
		return null
	if _tables.has(id):
		return _tables[id]
	var found: TBw2EncounterTable = null
	if String(id).begins_with("res://"):
		found = load(String(id)) as TBw2EncounterTable if ResourceLoader.exists(String(id)) else null
		_tables[id] = found
		return found
	for dir: String in TABLE_DIRS:
		var path: String = dir.path_join(String(id) + ".tres")
		if ResourceLoader.exists(path):
			found = load(path) as TBw2EncounterTable
			if found != null:
				break
	_tables[id] = found
	return found


## Forgets loaded tables (after an editor or a test changed them).
static func clear_cache() -> void:
	_tables.clear()


## The id of the table `map` uses in the current season (empty without one).
static func table_id(map: TesseraMap) -> StringName:
	var props: TBw2MapProperties = TBw2MapProperties.of(map) if map != null else null
	if props == null:
		return &""
	return props.encounter_table_for(TBw2MapProperties.season)


static func table_for(map: TesseraMap) -> TBw2EncounterTable:
	return table(table_id(map))


## Whether walking on `map` can start wild battles: the game flag `FLAG_NO_ENCOUNTERS` is off, the
## map's Wild Encounters is on and it has a table.
static func is_active(map: TesseraMap) -> bool:
	if map == null or TBw2Flags.no_encounters():
		return false
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	return props != null and props.wild_encounters and table_for(map) != null


## The player node of this peer on `map` (never a remote one), or null.
static func local_player(map: TesseraMap) -> TesseraPlayer:
	if map == null:
		return null
	for player: TesseraPlayer in map.get_players():
		if player.player_controller != null and player.actor != null and player.actor.controller == player.player_controller:
			return player
	return null


static func on_map_entered(map: TesseraMap, _entry: int) -> void:
	attach(map)
	TBw2Preload.for_map(map)


## Listens to `map`'s steps and starts the rate on the terrain under the player.
static func attach(map: TesseraMap) -> void:
	if map == null or map.world == null:
		return
	var world: TWorld = map.world
	var started: Callable = _on_step_started
	if not world.step_started.is_connected(started):
		world.step_started.connect(started)
		world.bumped.connect(_on_bumped)
		world.step_finished.connect(_on_world_step_finished.bind(map.get_instance_id()))
	reset(map)


## Resets the walking rate to the terrain under the local player (arriving, after a battle).
static func reset(map: TesseraMap) -> void:
	var player: TesseraPlayer = local_player(map)
	state.set_terrain(behavior_under(map, player) if player != null else -1)


static func behavior_under(map: TesseraMap, player: TesseraActor) -> int:
	if map == null or map.grid == null or player == null or player.actor == null:
		return TBehavior.NORMAL
	return map.grid.behavior_at(player.actor.cell)


static func _on_step_started(actor: TActor, from_cell: Vector2i, _dir: int, _speed: int) -> void:
	if not actor.controller is TPlayerController:
		return
	_from_cells[actor.id] = from_cell
	_bumped.erase(actor.id)


static func _on_bumped(actor: TActor, _dir: int, _flags: int) -> void:
	if actor.controller is TPlayerController:
		_bumped[actor.id] = true


## The world's step carries the map by its instance id: the world may outlive the map (a
## multiplayer host keeps the world of a map nobody shows), and a freed map bound to a signal fails
## to convert before the handler can check it.
static func _on_world_step_finished(actor: TActor, map_id: int) -> void:
	var map: TesseraMap = instance_from_id(map_id) as TesseraMap if is_instance_id_valid(map_id) else null
	if map != null:
		_on_step_finished(actor, map)


static func _on_step_finished(actor: TActor, map: TesseraMap) -> void:
	if not is_instance_valid(map) or not map.is_inside_tree():
		return
	var player: TesseraPlayer = local_player(map)
	if player == null or player.actor != actor:
		return
	if _bumped.get(actor.id, false):
		return
	var moved: bool = actor.cell != _from_cells.get(actor.id, actor.cell)
	on_motion_ended(map, player, moved)


## What B2W2 does when the player's motion ends (`FieldEventProvider_Grid_CheckForEvent`): climb the
## rate, then the per-step events that come first (warps, Repel), then the encounter roll (none while
## a DexNav search goes on, `TBw2DexNavSearch`). Returns whether an encounter started.
static func on_motion_ended(map: TesseraMap, player: TesseraPlayer, moved: bool) -> bool:
	if not is_active(map):
		return false
	var behavior: int = behavior_under(map, player)
	var table_now: TBw2EncounterTable = table_for(map)
	update(table_now, behavior, moved)
	if TMapTravel.is_traveling():
		return false
	if moved and _repel_step(map):
		return false
	if is_blocked(player) or not TBw2WildOverworld.allows_random(map, behavior) or TBw2DexNavSearch.of(map) != null:
		return false
	return try_encounter(map, player, TBw2WildPokemon.MODE_NORMAL)


## `EncSys_Update` with `moved` (a step) or a turn in place.
static func update(table_now: TBw2EncounterTable, behavior: int, moved: bool) -> void:
	if table_now == null:
		return
	if moved:
		update_terrain(behavior)
	if state.step_increment != 0:
		update_rate(table_now, behavior)
	elif moved:
		update_rate(table_now, behavior)
		state.step_increment = 1


## Whether a behavior has encounters (B2W2's `TILE_FLAG_ENCOUNT`).
static func has_encounters(behavior: int) -> bool:
	return (TBehavior.flags(behavior) & (TBehavior.F_GRASS | TBehavior.F_WATER | F_ENCOUNTER)) != 0


## The terrain an encounter on `behavior` happens in (`GetTileEncountType`): one of
## `TBw2WildBattle.TERRAIN_*`, or empty for none.
static func terrain_of(behavior: int) -> StringName:
	var flags: int = TBehavior.flags(behavior)
	if flags & TBehavior.F_WATER:
		return TBw2WildBattle.TERRAIN_WATER
	if behavior == DARK_GRASS:
		return TBw2WildBattle.TERRAIN_DARK_GRASS
	if flags & TBehavior.F_GRASS:
		return TBw2WildBattle.TERRAIN_GRASS
	if flags & F_ENCOUNTER:
		return TBw2WildBattle.TERRAIN_CAVE
	return &""


## `EncountState_UpdateTerrain`.
static func update_terrain(behavior: int) -> void:
	var encounters: bool = has_encounters(behavior)
	if encounters != has_encounters(state.terrain):
		state.set_terrain(behavior)
		return
	if behavior == state.terrain:
		return
	if not encounters:
		state.terrain = behavior
		return
	if ground_of(behavior) == ground_of(state.terrain):
		state.terrain = behavior
		return
	state.set_terrain(behavior)


## The ground a behavior is for the battle (`GetTileEncountType`): water, grass (dark grass too) or
## floor; empty for none.
static func ground_of(behavior: int) -> StringName:
	var flags: int = TBehavior.flags(behavior)
	if flags & TBehavior.F_WATER:
		return &"water"
	if flags & TBehavior.F_GRASS:
		return &"grass"
	if flags & F_ENCOUNTER:
		return &"floor"
	return &""


## `FieldEncount_DecideTypeByTerrain`: the table's kind for `behavior`, empty for none.
static func kind_of(behavior: int, mode: int = TBw2WildPokemon.MODE_NORMAL) -> StringName:
	if behavior < 0:
		return &""
	if mode != TBw2WildPokemon.MODE_EFFECT and not has_encounters(behavior):
		return &""
	if TBehavior.flags(behavior) & TBehavior.F_WATER:
		return TBw2EncounterTable.RIPPLING_SURF if mode == TBw2WildPokemon.MODE_EFFECT else TBw2EncounterTable.SURF
	if mode == TBw2WildPokemon.MODE_EFFECT:
		return TBw2EncounterTable.SHAKING_GRASS
	if behavior == DARK_GRASS:
		return TBw2EncounterTable.DARK_GRASS
	return TBw2EncounterTable.GRASS


## `EncSys_GetEncountRateConfig`: empty for fishing and no kind.
static func rate_config(table_now: TBw2EncounterTable, kind: StringName) -> PackedInt32Array:
	if kind == &"" or kind == TBw2EncounterTable.FISHING or kind == TBw2EncounterTable.RIPPLING_FISHING:
		return PackedInt32Array()
	return TBw2EncounterTable.rate_config(table_now.rate(kind))


## `EncSys_UpdateEncountRate`.
static func update_rate(table_now: TBw2EncounterTable, behavior: int) -> void:
	var kind: StringName = kind_of(behavior)
	var config: PackedInt32Array = rate_config(table_now, kind)
	if config.is_empty() or state.step_counter >= STEP_COUNTER_CAP:
		return
	state.step_counter += 1
	if state.step_counter <= config[3]:
		return
	state.block_counter += state.step_increment
	if state.block_counter < config[1]:
		return
	state.block_counter = 0
	state.rate = mini(state.rate + config[0], config[2])


## `EncSys_CheckRNGEncounter`: the roll against `rate` (the rate after the lead's changes).
static func check_roll(table_now: TBw2EncounterTable, rate: int, kind: StringName, rng: TBw2EncounterRandom) -> bool:
	var config: PackedInt32Array = rate_config(table_now, kind)
	if config.is_empty():
		return false
	var chance: int = mini(rate, 100)
	if state.step_counter <= config[3]:
		return false
	return rng.lc(100) <= chance


## A battle, a transition, a script, a message, a screen or Surf's start holds the player.
static func is_blocked(player: TesseraPlayer) -> bool:
	if _busy or TBw2WildBattle.is_running():
		return true
	if player.player_controller.is_locked() or TGameScreens.any_open() or TMessage.is_open():
		return true
	return TSurf.is_busy(player)


static func is_busy() -> bool:
	return _busy or TBw2WildBattle.is_running()


## Repel's steps (`CheckRepelEvent`): one less each step; the step it wears off says so and has no
## encounter.
static func _repel_step(map: TesseraMap) -> bool:
	var left: int = TBw2Flags.repel_steps()
	if left <= 0:
		return false
	left -= 1
	TBw2Flags.set_repel_steps(left)
	if left > 0:
		return false
	TMessage.show(map.get_tree(), str(TranslationServer.translate(KEY_REPEL_WORE_OFF)))
	return true


## `EventWildBattleCall_CreateRandom`: rolls and, on an encounter, starts it. `skip_roll` starts
## one whatever the rate (the debug menu). `kind` overrides the terrain's kind.
static func try_encounter(map: TesseraMap, player: TesseraPlayer, mode: int, skip_roll: bool = false, kind: StringName = &"") -> bool:
	var table_now: TBw2EncounterTable = table_for(map)
	if table_now == null or player == null or is_busy():
		return false
	var behavior: int = behavior_under(map, player)
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	var weather: int = int(props.weather) if props != null else 0
	var result: Dictionary = roll(table_now, behavior, TParty.current(), mode, weather, TBw2Flags.repel_steps() > 0, TFollowers.is_paired() or TBw2LinkBattles.leads(), TBw2EncounterRandom.shared(), skip_roll, kind)
	if result.is_empty():
		return false
	var chosen: StringName = result["kind"]
	var double: bool = result["double"]
	var wild: Array[TPokemon] = []
	wild.assign(result["wild"])
	var context: Dictionary = make_context(map, behavior, chosen, double, table_id(map))
	last = {"kind": chosen, "terrain": context["terrain"], "wild": wild, "context": context}
	var effect: TBw2EncounterTransition.Effect = effect_for(behavior, double)
	if not has_encounters(behavior):
		effect = TBw2EncounterTransition.Effect.WATER if chosen == TBw2EncounterTable.SURF else TBw2EncounterTransition.Effect.GRASS
	play(map, player, wild, context, effect)
	return true


## The roll and the wild Pokémon of `EventWildBattleCall_CreateRandom`, without starting anything:
## {kind, double, wild: Array[TPokemon], slots: the slot of each}, or empty for no encounter. On an encounter the walking rate
## goes back to its start on `behavior` (`EncountState_SyncToPlayer`).
static func roll(table_now: TBw2EncounterTable, behavior: int, party: TParty, mode: int, weather: int, repel: bool, paired: bool, rng: TBw2EncounterRandom, skip_roll: bool = false, kind: StringName = &"") -> Dictionary:
	if table_now == null or party == null or party.able_count() == 0:
		return {}
	var chosen: StringName = kind if kind != &"" else kind_of(behavior, mode)
	if chosen == &"" or (table_now.rate(chosen) == 0 and chosen not in TBw2EncounterTable.EXTRA_KINDS):
		return {}
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(party, chosen, mode, weather, repel, paired, rng)
	if not setup.forced and not skip_roll:
		if not check_roll(table_now, TBw2WildPokemon.encounter_rate(setup, state.rate), chosen, rng):
			return {}
	var params: Array[TBw2WildPokemon.Param] = TBw2WildPokemon.choose(table_now, setup, rng)
	if params.is_empty():
		return {}
	if setup.double_battle and params.size() == 1:
		if setup.pair_active:
			return {}
		setup.double_battle = false
		setup.poke_count = 1
	var shiny_charm: bool = TBag.current().has(TBw2WildPokemon.SHINY_CHARM)
	var wild: Array[TPokemon] = []
	var slots: PackedInt32Array = PackedInt32Array()
	for param: TBw2WildPokemon.Param in params:
		var pokemon: TPokemon = TBw2WildPokemon.make(setup, param, rng, shiny_charm)
		if pokemon == null:
			return {}
		wild.append(pokemon)
		slots.append(param.slot)
	state.set_terrain(behavior)
	return {"kind": chosen, "double": setup.double_battle, "wild": wild, "slots": slots}


## The context [TBw2WildBattle] gets.
static func make_context(map: TesseraMap, behavior: int, kind: StringName, double: bool, id: StringName) -> Dictionary:
	var terrain: StringName = terrain_of(behavior)
	if terrain == &"":
		terrain = TBw2WildBattle.TERRAIN_WATER if kind == TBw2EncounterTable.SURF else TBw2WildBattle.TERRAIN_GRASS
	if kind == TBw2EncounterTable.DARK_GRASS:
		terrain = TBw2WildBattle.TERRAIN_DARK_GRASS
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	var environment: StringName = &"ground"
	if props != null:
		if props.battle_background != &"":
			environment = props.battle_background
		else:
			environment = StringName(String(TBw2MapProperties.BattleEnvironment.keys()[props.environment()]).to_lower())
	return {"terrain": terrain, "double": double, "environment": environment, "table": id, "kind": kind,
		"partner": TFollowers.pair_trainer() if TFollowers.is_paired() else ""}


## The transition of a wild battle (`EventBattleCall_DecideEnvWild`): water ripples, tall grass
## (the double battle one in dark grass doubles), anything else the cave one.
static func effect_for(behavior: int, double: bool) -> TBw2EncounterTransition.Effect:
	var flags: int = TBehavior.flags(behavior)
	if flags & TBehavior.F_WATER:
		return TBw2EncounterTransition.Effect.WATER
	if flags & TBehavior.F_GRASS:
		return TBw2EncounterTransition.Effect.DARK_GRASS if double else TBw2EncounterTransition.Effect.GRASS
	return TBw2EncounterTransition.Effect.CAVE


## The transition and the battle, the player locked meanwhile.
static func play(map: TesseraMap, player: TesseraPlayer, wild: Array[TPokemon], context: Dictionary, effect: TBw2EncounterTransition.Effect) -> void:
	_busy = true
	var tree: SceneTree = map.get_tree()
	player.player_controller.lock(_lock)
	TBw2WildBattle.start_music(tree, context.get("music") as AudioStream)
	var transition: TBw2EncounterTransition = TBw2EncounterTransition.start(tree, effect)
	if transition != null:
		await transition.covered
	var battle: TBw2WildBattle = TBw2WildBattle.start(map, player, wild, context)
	if battle != null:
		await battle.finished
	if is_instance_valid(transition):
		transition.release()
		await transition.finished
	if is_instance_valid(player) and player.player_controller != null:
		player.player_controller.unlock(_lock)
	_busy = false
	if is_instance_valid(map) and map.is_inside_tree():
		reset(map)


## The debug menu's "Wild encounter now": a Pokémon of the terrain under the player, or of the
## table's grass (else Surf) on any other ground.
static func force(map: TesseraMap) -> bool:
	var player: TesseraPlayer = local_player(map)
	var table_now: TBw2EncounterTable = table_for(map)
	if player == null or table_now == null:
		return false
	var kind: StringName = kind_of(behavior_under(map, player))
	if kind == &"" or not table_now.has_kind(kind):
		kind = &""
		for candidate: StringName in [TBw2EncounterTable.GRASS, TBw2EncounterTable.SURF, TBw2EncounterTable.DARK_GRASS]:
			if table_now.has_kind(candidate):
				kind = candidate
				break
	if kind == &"":
		return false
	return try_encounter(map, player, TBw2WildPokemon.MODE_NORMAL, true, kind)
