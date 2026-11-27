class_name TBw2WildOverworld
extends Node
## Wild Pokémon seen on the map, as Let's Go, Sword and Shield and Legends: Arceus show them, with
## the flag `VAR_WILD_OVERWORLD` (a map's properties may set their own mode):
## - Classic: B2W2 as it is, encounters at random in grass and water, nothing shown.
## - Visible: no random encounters; every wild Pokémon is out on the map (Let's Go).
## - Mixed: Pokémon out on the map and the random encounters as well (Sword and Shield).
##
## A map that can have encounters gets one of these nodes. Every `SPAWN_TICKS` it may bring out a
## Pokémon of the map's table (the same slots, odds, levels and season as a random encounter) on a
## free encounter cell between `MIN_DISTANCE` and `MAX_DISTANCE` cells from the player, up to
## `MAX_OUT` at once. How each moves comes from its species (`TBw2WildProfile`): walking, flying,
## floating, or on water swimming or diving.
## Each one (`TBw2WildActor`) wanders around where it came out; walking into it, being walked into
## or pressing A on it starts the wild battle of that very Pokémon, and it is gone afterwards. One
## that is left `DESPAWN_DISTANCE` cells behind or has been out `LIFETIME_TICKS` goes away.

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

var map: TesseraMap = null
var wild: Array[TBw2WildActor] = []
var ticks: int = 0
var rng: TBw2EncounterRandom = null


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


static func _on_flag_changed(name: StringName, _value: Variant) -> void:
	if name != FLAG:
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


## Takes every Pokémon off the map.
func clear() -> void:
	for one: TBw2WildActor in wild.duplicate():
		remove(one)


## The mode on `map`: its properties' own, else the flag.
static func mode_for(map: TesseraMap) -> int:
	var props: TBw2MapProperties = TBw2MapProperties.of(map) if map != null else null
	if props != null and props.wild_overworld >= 0:
		return props.wild_overworld
	return int(TGameFlags.value(FLAG))


## Whether walking in grass and water may still start random encounters on `map`.
static func allows_random(map: TesseraMap) -> bool:
	return mode_for(map) != MODE_VISIBLE


static func on_map_entered(target: TesseraMap, _entry: int) -> void:
	attach(target)


## The node of `target` (made when its mode shows Pokémon and it can have encounters), or null.
static func attach(target: TesseraMap) -> TBw2WildOverworld:
	if target == null or target.world == null:
		return null
	var existing: TBw2WildOverworld = target.get_node_or_null(NODE_NAME) as TBw2WildOverworld
	if existing != null:
		return existing
	if mode_for(target) == MODE_CLASSIC or not TBw2Encounters.is_active(target):
		return null
	var made: TBw2WildOverworld = TBw2WildOverworld.new()
	made.name = NODE_NAME
	made.map = target
	made.rng = TBw2EncounterRandom.shared()
	target.add_child(made, false, Node.INTERNAL_MODE_BACK)
	target.world.bumped.connect(made._on_bumped)
	target.actor_interacted.connect(made._on_interacted)
	return made


static func of(target: TesseraMap) -> TBw2WildOverworld:
	return target.get_node_or_null(NODE_NAME) as TBw2WildOverworld if target != null else null


func _physics_process(_delta: float) -> void:
	tick()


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
			remove(one)
	if ticks % SPAWN_TICKS == 0 and _can_spawn(player) and rng.lc(100) < SPAWN_CHANCE:
		spawn_near(player)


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
	node.actor.swimming = moves == TBw2WildProfile.Locomotion.SWIM or moves == TBw2WildProfile.Locomotion.DIVE
	node.actor.controller = TBw2WildController.new(self, node, rng.lc(0x7FFFFFFF))
	wild.append(node)
	return node


## Takes a Pokémon off the map.
func remove(one: TBw2WildActor) -> void:
	wild.erase(one)
	if is_instance_valid(one):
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
