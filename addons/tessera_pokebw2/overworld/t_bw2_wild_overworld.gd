class_name TBw2WildOverworld
extends Node
## Wild Pokémon seen on the map, as Let's Go, Sword and Shield and Legends: Arceus show them, with
## the flag `VAR_WILD_OVERWORLD` (a map's properties may set their own mode):
## - Classic: B2W2 as it is, encounters at random in grass and water, nothing shown.
## - Visible: no random encounters; every wild Pokémon is out on the map (Let's Go).
## - Mixed: Pokémon out on the map, and in tall grass the random encounters become rustling grass
##   with a "!" (`TBw2WildRustle`): step into it to meet the Pokémon hidden there (Sword and
##   Shield). Water keeps its random encounters.
##
## A map that can have encounters gets one of these nodes. Every `SPAWN_TICKS` it may bring out a
## Pokémon of the map's table (the same slots, odds, levels and season as a random encounter) on a
## free encounter cell between `MIN_DISTANCE` and `MAX_DISTANCE` cells from the player, up to
## `MAX_OUT` at once. How each moves comes from its species (`TBw2WildProfile`): walking, flying,
## floating, or on water surfing.
## Each one (`TBw2WildActor`) wanders around where it came out; walking into it, being walked into
## or pressing A on it starts the wild battle of that very Pokémon, and it is gone afterwards. One
## that is left `DESPAWN_DISTANCE` cells behind or has been out `LIFETIME_TICKS` goes away. They
## come and go in a little cloud (`TBw2WildPuff`), rustle the grass they come out of, sparkle when
## shiny, and at night most are found asleep (`TBw2WildProfile.sleeps_at_night`, `SLEEP_CHANCE`).
## How each reacts to the player is `TBw2WildController`'s.
@warning_ignore_start("integer_division")

const FLAG: StringName = &"VAR_WILD_OVERWORLD"
const MODE_CLASSIC: int = 0
const MODE_VISIBLE: int = 1
const MODE_MIXED: int = 2
const NODE_NAME: String = "WildOverworld"
const SPAWN_TICKS: int = 90
const SPAWN_CHANCE: int = 60
const MAX_OUT: int = 4
const MIN_DISTANCE: int = 3
const MAX_DISTANCE: int = 8
const DESPAWN_DISTANCE: int = 13
const LIFETIME_TICKS: int = 60 * 50
const SPAWN_TRIES: int = 12
const SLEEP_CHANCE: int = 60
const RUSTLE_MAX: int = 2
const RUSTLE_MIN_DISTANCE: int = 2
const RUSTLE_MAX_DISTANCE: int = 6

var map: TesseraMap = null
var wild: Array[TBw2WildActor] = []
var ticks: int = 0
var rng: TBw2EncounterRandom = null
var rustles: Array[TBw2WildRustle] = []
## Whether it is night for sleeping Pokémon (null: the clock and the season). Tests set it.
var night_override: Variant = null
## Whether Pokémon come out on their own: off on a map in Classic mode, where the node is only there
## for the DexNav's Pokémon (`TBw2DexNavSearch`).
var spawning: bool = true


static func register() -> void:
	var choices: Dictionary[int, String] = {MODE_CLASSIC: "BW2_WILD_MODE_CLASSIC", MODE_VISIBLE: "BW2_WILD_MODE_VISIBLE", MODE_MIXED: "BW2_WILD_MODE_MIXED"}
	var item: TGameFlags.Definition = TGameFlags.define_choice(FLAG, MODE_CLASSIC, choices, "BW2_FLAG_WILD_OVERWORLD", TBw2Flags.SECTION_FIELD, TBw2Flags.OWNER)
	item.description_key = "BW2_FLAG_WILD_OVERWORLD_INFO"
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(on_map_entered):
		events.map_entered.connect(on_map_entered)
	if not TGameFlags.events().changed.is_connected(_on_flag_changed):
		TGameFlags.events().changed.connect(_on_flag_changed)


## Puts the map being played in step with its mode: the node made or taken away with its Pokémon.
static func refresh(target: TesseraMap) -> void:
	if target == null:
		return
	var existing: TBw2WildOverworld = of(target)
	if mode_for(target) == MODE_CLASSIC:
		if existing != null:
			existing.clear()
			existing.queue_free()
		return
	attach(target)


static func _on_flag_changed(p_name: StringName, _value: Variant) -> void:
	if p_name != FLAG:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return
	var target: TesseraMap = scene as TesseraMap
	if target == null:
		for node: Node in scene.find_children("*", "TesseraMap", true, false):
			target = node as TesseraMap
			break
	refresh(target)


## Takes every Pokémon and rustling grass off the map.
func clear() -> void:
	for one: TBw2WildActor in wild.duplicate():
		remove(one)
	for rustle: TBw2WildRustle in rustles.duplicate():
		_drop_rustle(rustle)


## The mode on `map`: its properties' own, else the flag.
static func mode_for(p_map: TesseraMap) -> int:
	var props: TBw2MapProperties = TBw2MapProperties.of(p_map) if p_map != null else null
	if props != null and props.wild_overworld >= 0:
		return props.wild_overworld
	return int(TGameFlags.value(FLAG))


## Whether walking on `behavior` (any terrain when -1) may still start random encounters on `map`:
## never in Visible mode; in Mixed mode not in grass (the rustling grass is there instead).
static func allows_random(p_map: TesseraMap, behavior: int = -1) -> bool:
	var mode: int = mode_for(p_map)
	if mode == MODE_VISIBLE:
		return false
	if mode == MODE_MIXED and behavior >= 0 and TBehavior.flags(behavior) & TBehavior.F_GRASS:
		return false
	return true


static func on_map_entered(target: TesseraMap, _entry: int) -> void:
	attach(target)


## The node of `target` (made when its mode shows Pokémon and it can have encounters), or null.
## `for_search`: made in Classic mode too, without Pokémon of its own, for the DexNav's.
static func attach(target: TesseraMap, for_search: bool = false) -> TBw2WildOverworld:
	if target == null or target.world == null:
		return null
	var existing: TBw2WildOverworld = target.get_node_or_null(NODE_NAME) as TBw2WildOverworld
	if existing != null:
		return existing
	var classic: bool = mode_for(target) == MODE_CLASSIC
	if (classic and not for_search) or not TBw2Encounters.is_active(target):
		return null
	var made: TBw2WildOverworld = TBw2WildOverworld.new()
	made.name = NODE_NAME
	made.map = target
	made.spawning = not classic
	made.rng = TBw2EncounterRandom.shared()
	target.add_child(made, false, Node.INTERNAL_MODE_BACK)
	target.world.bumped.connect(made._on_bumped)
	target.world.cell_entered.connect(made._on_cell_entered)
	target.actor_interacted.connect(made._on_interacted)
	return made


static func of(target: TesseraMap) -> TBw2WildOverworld:
	return target.get_node_or_null(NODE_NAME) as TBw2WildOverworld if target != null else null


func _physics_process(_delta: float) -> void:
	_warm_step()
	tick()


var _warm: PackedStringArray = PackedStringArray()
var _warm_started: bool = false


## Readies the species of the map's table ahead, one a tick (their data and overworld sheets come
## from disk the first time): a Pokémon coming out then costs no load, as pokeemerald's species
## tables are always in memory.
func _warm_step() -> void:
	if not _warm_started:
		_warm_started = true
		var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
		if table != null:
			for kind: StringName in TBw2EncounterTable.KINDS:
				for slot: TBw2EncounterSlot in table.slots(kind):
					if slot != null and not slot.species.is_empty() and not _warm.has(slot.species):
						_warm.append(slot.species)
	if _warm.is_empty():
		return
	var species: String = _warm[_warm.size() - 1]
	_warm.remove_at(_warm.size() - 1)
	var sample: TPokemon = TPokemon.new()
	sample.species = species
	if BattleDex.get_species(species) != null:
		TBw2OverworldArt.texture(sample, TBw2OverworldArt.State.WALK)
		TBw2WildProfile.locomotion(species, false)


## One tick: Pokémon that went too far or stayed too long go, and every `SPAWN_TICKS` one may come.
func tick() -> void:
	ticks += 1
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor == null:
		return
	for one: TBw2WildActor in wild.duplicate():
		if not is_instance_valid(one) or one.actor == null:
			wild.erase(one)
			continue
		var far: int = _distance(one.actor.cell, player.actor.cell)
		if far > DESPAWN_DISTANCE or ticks - one.born_tick > LIFETIME_TICKS:
			remove(one, far <= DESPAWN_DISTANCE)
	for rustle: TBw2WildRustle in rustles.duplicate():
		if ticks - rustle.born_tick > TBw2WildRustle.LIFE_TICKS or _distance(rustle.cell, player.actor.cell) > DESPAWN_DISTANCE:
			_drop_rustle(rustle)
	if not spawning:
		return
	if ticks % SPAWN_TICKS == 0 and _can_spawn(player) and rng.lc(100) < SPAWN_CHANCE:
		spawn_near(player)
	if ticks % SPAWN_TICKS == SPAWN_TICKS / 2 and mode_for(map) == MODE_MIXED and rustles.size() < RUSTLE_MAX and _can_spawn(player) and rng.lc(100) < SPAWN_CHANCE:
		rustle_near(player)


func _can_spawn(player: TesseraPlayer) -> bool:
	return wild.size() < MAX_OUT and not TBw2Encounters.is_busy() and not TBw2WildBattle.is_running() \
		and not TMapTravel.is_traveling() and not player.player_controller.is_locked() and TParty.current().first_able() >= 0


## Brings out a Pokémon on a free encounter cell around the player; null when none fits.
func spawn_near(player: TesseraPlayer) -> TBw2WildActor:
	for i: int in SPAWN_TRIES:
		var offset: Vector2i = Vector2i(rng.lc(MAX_DISTANCE * 2 + 1) - MAX_DISTANCE, rng.lc(MAX_DISTANCE * 2 + 1) - MAX_DISTANCE)
		if _distance(Vector2i.ZERO, offset) < MIN_DISTANCE:
			continue
		var made: TBw2WildActor = spawn_at(player.actor.cell + offset)
		if made != null:
			return made
	return null


## Brings out a Pokémon of the map's table at `cell` when it is a free encounter cell; else null.
func spawn_at(cell: Vector2i) -> TBw2WildActor:
	var grid: TMapGrid = map.grid
	if not grid.is_inside(cell) or grid.is_blocked(cell) or map.world.actor_at(cell) != null:
		return null
	var behavior: int = grid.behavior_at(cell)
	if not TBw2Encounters.has_encounters(behavior):
		return null
	var kind: StringName = TBw2Encounters.kind_of(behavior)
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	if kind == &"" or table == null or table.rate(kind) == 0:
		return null
	var pokemon: TPokemon = make_pokemon(table, kind)
	if pokemon == null:
		return null
	var moves: TBw2WildProfile.Locomotion = TBw2WildProfile.locomotion(pokemon.species, grid.is_water(cell))
	if not TBw2WildProfile.fits(moves, grid, cell):
		return null
	return add(pokemon, cell, kind, moves)


## A Pokémon of `kind` from the table, as a random encounter would choose and make it.
func make_pokemon(table: TBw2EncounterTable, kind: StringName) -> TPokemon:
	var props: TBw2MapProperties = TBw2MapProperties.of(map)
	var weather: int = int(props.weather) if props != null else 0
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(TParty.current(), kind, TBw2WildPokemon.MODE_NORMAL, weather, TBw2Flags.repel_steps() > 0, false, rng)
	var params: Array[TBw2WildPokemon.Param] = TBw2WildPokemon.choose(table, setup, rng)
	if params.is_empty():
		return null
	return TBw2WildPokemon.make(setup, params[0], rng, TBag.current().has(TBw2WildPokemon.SHINY_CHARM))


## Puts `pokemon` on the map at `cell`, moving as `moves` says.
func add(pokemon: TPokemon, cell: Vector2i, kind: StringName, moves: TBw2WildProfile.Locomotion) -> TBw2WildActor:
	var node: TBw2WildActor = TBw2WildActor.new()
	node.name = "Wild%s" % pokemon.species.validate_node_name().replace(" ", "")
	node.pokemon = pokemon
	node.kind = kind
	node.set_locomotion(moves)
	node.born_tick = ticks
	node.sheet = TBw2OverworldArt.texture(pokemon, node.state)
	node.idle_animation = true
	node.turns_to_talker = false
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var parent: Node = player.get_parent() if player != null else map
	parent.add_child(node, true)
	node.global_position = map.to_global(node.position_for_pixel(cell * map.get_tile_size()))
	if map.register_actor_node(node) == null:
		node.queue_free()
		return null
	node.actor.swimming = moves == TBw2WildProfile.Locomotion.SURF
	var controller: TBw2WildController = TBw2WildController.new(self, node, rng.lc(0x7FFFFFFF))
	node.actor.controller = controller
	node.actor.facing = TDir.DOWN + rng.lc(4)
	wild.append(node)
	TBw2WildPuff.at(parent, node.global_position)
	_rustle_grass(node, cell)
	if is_night() and TBw2WildProfile.sleeps_at_night(pokemon.species) and moves != TBw2WildProfile.Locomotion.FLY and rng.lc(100) < SLEEP_CHANCE:
		controller.fall_asleep()
	return node


## Whether it is night now (`night_override`, else the season's night hours).
func is_night() -> bool:
	if night_override != null:
		return bool(night_override)
	return TBw2WildBattle.is_night(TBw2Season.current(), int(Time.get_time_dict_from_system()["hour"]))


## Plays the step effect of the cell a Pokémon comes out on (tall grass rustles).
func _rustle_grass(node: TBw2WildActor, cell: Vector2i) -> void:
	var effect: TStepEffects.Effect = TStepEffects.for_behavior(map.grid.behavior_at(cell))
	if effect == null:
		return
	var sprite: TStepEffectSprite = TStepEffectSprite.new()
	sprite.setup(effect, node.actor, cell, map)
	map.add_child(sprite)


## Makes tall grass near the player rustle with a hidden Pokémon in it (Mixed mode); null when no
## cell fits.
func rustle_near(player: TesseraPlayer) -> TBw2WildRustle:
	for i: int in SPAWN_TRIES:
		var offset: Vector2i = Vector2i(rng.lc(RUSTLE_MAX_DISTANCE * 2 + 1) - RUSTLE_MAX_DISTANCE, rng.lc(RUSTLE_MAX_DISTANCE * 2 + 1) - RUSTLE_MAX_DISTANCE)
		if _distance(Vector2i.ZERO, offset) < RUSTLE_MIN_DISTANCE:
			continue
		var made: TBw2WildRustle = rustle_at(player.actor.cell + offset)
		if made != null:
			return made
	return null


## Rustling grass at `cell` when it is free tall grass; else null.
func rustle_at(cell: Vector2i) -> TBw2WildRustle:
	var grid: TMapGrid = map.grid
	if not grid.is_inside(cell) or grid.is_blocked(cell) or not grid.is_tall_grass(cell) or map.world.actor_at(cell) != null or rustle_on(cell) != null:
		return null
	var kind: StringName = TBw2Encounters.kind_of(grid.behavior_at(cell))
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	if kind == &"" or table == null or table.rate(kind) == 0:
		return null
	var pokemon: TPokemon = make_pokemon(table, kind)
	if pokemon == null:
		return null
	var rustle: TBw2WildRustle = TBw2WildRustle.new()
	rustle.cell = cell
	rustle.pokemon = pokemon
	rustle.kind = kind
	rustle.born_tick = ticks
	rustle.tile = float(map.get_tile_size())
	rustle.effect = TStepEffects.for_behavior(grid.behavior_at(cell))
	rustle.z_index = 1
	map.add_child(rustle)
	rustle.position = map.cell_to_local(cell)
	rustles.append(rustle)
	return rustle


func rustle_on(cell: Vector2i) -> TBw2WildRustle:
	for rustle: TBw2WildRustle in rustles:
		if is_instance_valid(rustle) and rustle.cell == cell:
			return rustle
	return null


func _drop_rustle(rustle: TBw2WildRustle) -> void:
	rustles.erase(rustle)
	if is_instance_valid(rustle):
		rustle.queue_free()


## Starts the battle of the Pokémon hidden in rustling grass the local player stepped into.
func encounter_rustle(rustle: TBw2WildRustle) -> bool:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if rustle == null or player == null or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return false
	var behavior: int = map.grid.behavior_at(rustle.cell)
	var context: Dictionary = TBw2Encounters.make_context(map, behavior, rustle.kind, false, TBw2Encounters.table_id(map))
	var pokemon: TPokemon = rustle.pokemon
	_drop_rustle(rustle)
	TBw2Encounters.last = {"kind": rustle.kind, "terrain": context["terrain"], "wild": [pokemon], "context": context}
	TBw2Encounters.play(map, player, [pokemon] as Array[TPokemon], context, TBw2Encounters.effect_for(behavior, false))
	return true


func _on_cell_entered(actor: TActor, cell: Vector2i, _behavior: int) -> void:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player != null and actor == player.actor:
		var rustle: TBw2WildRustle = rustle_on(cell)
		if rustle != null:
			encounter_rustle(rustle)


## Takes a Pokémon off the map (in a little cloud when `puff`).
func remove(one: TBw2WildActor, puff: bool = false) -> void:
	wild.erase(one)
	if is_instance_valid(one):
		if puff and one.get_parent() != null:
			TBw2WildPuff.at(one.get_parent(), one.global_position)
		map.unregister_actor_node(one)
		one.queue_free()


## The wild Pokémon standing at `cell`, or null.
func wild_at(cell: Vector2i) -> TBw2WildActor:
	for one: TBw2WildActor in wild:
		if is_instance_valid(one) and one.actor != null and one.actor.occupies(cell):
			return one
	return null


## Starts the battle of `one` with the local player; it leaves the map.
func encounter(one: TBw2WildActor) -> bool:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if one == null or player == null or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return false
	var behavior: int = map.grid.behavior_at(one.actor.cell)
	var context: Dictionary = TBw2Encounters.make_context(map, behavior, one.kind, false, TBw2Encounters.table_id(map))
	var effect: TBw2EncounterTransition.Effect = TBw2Encounters.effect_for(behavior, false)
	var pokemon: TPokemon = one.pokemon
	remove(one)
	TBw2Encounters.last = {"kind": one.kind, "terrain": context["terrain"], "wild": [pokemon], "context": context}
	TBw2Encounters.play(map, player, [pokemon] as Array[TPokemon], context, effect)
	return true


func _on_bumped(actor: TActor, dir: int, _flags: int) -> void:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor == null:
		return
	if actor == player.actor:
		encounter(wild_at(actor.cell + TDir.vector(dir)))
		return
	var one: TBw2WildActor = map.node_for_actor(actor) as TBw2WildActor
	if one != null and wild.has(one) and player.actor.occupies(actor.cell + TDir.vector(dir)):
		encounter(one)


func _on_interacted(by: TesseraActor, target: TesseraActor, _cell: Vector2i) -> void:
	if target is TBw2WildActor and by == TBw2Encounters.local_player(map) and wild.has(target as TBw2WildActor):
		encounter(target as TBw2WildActor)


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
