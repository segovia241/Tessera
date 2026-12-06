class_name TBw2DexNavSearch
extends Node
## A DexNav search going on (Omega Ruby / Alpha Sapphire's): the species chosen in the DexNav screen
## comes out on the map, awake and in sight, and the player sneaks up to it.
##
## `begin` puts it on the map being played (node `NODE_NAME`, one at a time):
## - the Pokémon is made from the place's table as a random encounter of that section would make it
##   (a level of one of its slots, gender, nature, shininess, held item), then given what the DexNav
##   promises (`TBw2DexNav.chances`, `apply_chances`): its hidden ability, an egg move, perfect IVs;
## - it comes out `MIN_DISTANCE` to `MAX_DISTANCE` cells from the player on a free cell of the
##   section's terrain (`fits_kind`): tall grass for grass, dark grass for dark grass, any encounter
##   ground (a cave's floor) for a cave's section, water for Surf. Fishing has no hook here: a
##   Pokémon of a fishing section comes out swimming in the water, next to the shore when the player
##   walks, and is reached with A from the shore or surfing;
## - it stands as one of the wild Pokémon on the map (`TBw2WildOverworld`, made without Pokémon of
##   its own on a map in Classic mode): it wanders near where it came out and never notices the
##   player on its own;
## - the HUD (`hud_scene`, a `TBw2DexNavHud`, on the map's overlay `HUD_LAYER`) shows the species,
##   its search level and the chain, and a hint: `HINT_CLOSE` once the player is `CLOSE_DISTANCE`
##   cells from it, else `HINT_SEARCHING`.
## Walking is careful enough. Running (or anything faster) within `CLOSE_DISTANCE` cells scares it:
## it runs away (`TBw2WildController.flee`) and the chain breaks. Touching it, or it being touched,
## starts its wild battle; when the battle is over, whatever its end, the search level and the chain
## go up (`TBw2DexNav.record_battle`). The search ends there (`ended` with `BATTLED`), when it flees
## (`FLED`), when it is lost (left behind or gone: `LOST`, the chain breaks), when another search
## starts or the map is left (`CANCELLED`); the HUD goes with it. Searching another species than the
## chain's breaks the chain first.

signal ended(reason: StringName)

const NODE_NAME: String = "DexNavSearch"
const HUD_LAYER: int = 52
const MIN_DISTANCE: int = 4
const MAX_DISTANCE: int = 6
const CLOSE_DISTANCE: int = 3
const HINT_SEARCHING: String = "BW2_DEXNAV_HINT_SEARCHING"
const HINT_CLOSE: String = "BW2_DEXNAV_HINT_CLOSE"
const BATTLED: StringName = &"battled"
const FLED: StringName = &"fled"
const LOST: StringName = &"lost"
const CANCELLED: StringName = &"cancelled"
const FISHING_KINDS: Array[StringName] = [TBw2EncounterTable.FISHING, TBw2EncounterTable.RIPPLING_FISHING,
		TBw2EncounterTable.OLD_ROD, TBw2EncounterTable.GOOD_ROD, TBw2EncounterTable.SUPER_ROD]
const STATS: Array[String] = ["hp", "atk", "def", "spa", "spd", "spe"]
const PERFECT_IV: int = 31
const MAX_MOVES: int = 4

var map: TesseraMap = null
var species_name: String = ""
var kind: StringName = &""
var spawner: TBw2WildOverworld = null
var target: TBw2WildActor = null
var pokemon: TPokemon = null
var hud: TBw2DexNavHud = null
var rng: TBw2EncounterRandom = null
var in_battle: bool = false
var finished: bool = false
var _hint: String = ""


## Starts a search of `p_species` from the section `p_kind` of the map's table: its Pokémon on the
## map and the HUD made from `hud_scene` (none when null). Null when the map has no table, the
## species is not in that section or no cell fits.
static func begin(p_map: TesseraMap, p_species: String, p_kind: StringName, hud_scene: PackedScene = null,
		p_rng: TBw2EncounterRandom = null) -> TBw2DexNavSearch:
	if p_map == null or not p_map.is_inside_tree():
		return null
	var current: TBw2DexNavSearch = of(p_map)
	if current != null:
		current.finish(CANCELLED)
	var table: TBw2EncounterTable = TBw2Encounters.table_for(p_map)
	var player: TesseraPlayer = TBw2Encounters.local_player(p_map)
	if table == null or player == null or player.actor == null:
		return null
	var record: TBw2DexNav = TBw2DexNav.shared()
	if not record.chain_species.is_empty() and record.chain_species != TBw2Pokedex.key_of(p_species):
		record.break_chain()
	var spawner_node: TBw2WildOverworld = TBw2WildOverworld.attach(p_map, true)
	if spawner_node == null:
		return null
	var search: TBw2DexNavSearch = TBw2DexNavSearch.new()
	search.name = NODE_NAME
	search.map = p_map
	search.species_name = p_species
	search.kind = p_kind
	search.spawner = spawner_node
	search.rng = p_rng if p_rng != null else TBw2EncounterRandom.shared()
	search.pokemon = make_pokemon(table, p_kind, p_species, search.rng, record.chances(p_species))
	if search.pokemon == null:
		search.free()
		return null
	p_map.add_child(search, false, Node.INTERNAL_MODE_BACK)
	search.target = search._spawn(player)
	if search.target == null:
		search.queue_free()
		return null
	if hud_scene != null:
		search.hud = hud_scene.instantiate() as TBw2DexNavHud
		if search.hud != null:
			TMapOverlay.viewport(p_map.get_tree(), HUD_LAYER).add_child(search.hud)
	search._update_hint(player)
	return search


static func of(p_map: TesseraMap) -> TBw2DexNavSearch:
	return p_map.get_node_or_null(NODE_NAME) as TBw2DexNavSearch if p_map != null else null


## A Pokémon of `p_species` from the slots of `p_kind` in `table` (a level of one of them), made as a
## random encounter there makes it, with `chances` (`TBw2DexNav.chances`) rolled on it.
static func make_pokemon(table: TBw2EncounterTable, p_kind: StringName, p_species: String, p_rng: TBw2EncounterRandom,
		chances: Dictionary) -> TPokemon:
	var matching: Array[TBw2EncounterSlot] = []
	for slot: TBw2EncounterSlot in table.slots(p_kind):
		if slot != null and slot.species == p_species:
			matching.append(slot)
	if matching.is_empty():
		return null
	var chosen: TBw2EncounterSlot = matching[p_rng.lc(matching.size())]
	var param: TBw2WildPokemon.Param = TBw2WildPokemon.Param.new()
	param.species = p_species
	param.level = chosen.min_level + p_rng.lc(maxi(chosen.max_level - chosen.min_level, 0) + 1)
	var setup_kind: StringName = TBw2EncounterTable.SURF if FISHING_KINDS.has(p_kind) else p_kind
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(TParty.current(), setup_kind, TBw2WildPokemon.MODE_NORMAL, 0, false, false, p_rng)
	var made: TPokemon = TBw2WildPokemon.make(setup, param, p_rng, TBag.current().has(TBw2WildPokemon.SHINY_CHARM))
	if made != null:
		apply_chances(made, chances, p_rng)
	return made


## Rolls the DexNav's `chances` on `target_pokemon`: its hidden ability (percent), one of its egg
## moves in place of its first move (percent), and `perfect_ivs` stats, chosen at random, at 31.
static func apply_chances(target_pokemon: TPokemon, chances: Dictionary, p_rng: TBw2EncounterRandom) -> void:
	var entry: BattleSpecies = target_pokemon.dex_species()
	var data: BattleSpecies = entry.resolved() if entry != null else null
	if data != null and p_rng.lc(100) < int(chances.get("hidden_ability", 0)):
		var hidden: BattleAbility = data.abilities.get("H")
		if hidden != null:
			target_pokemon.ability = String(hidden.get_id())
	if p_rng.lc(100) < int(chances.get("egg_move", 0)):
		var moves: PackedStringArray = egg_moves(target_pokemon.species)
		for known: String in target_pokemon.moves:
			var at: int = moves.find(known)
			if at >= 0:
				moves.remove_at(at)
		if not moves.is_empty():
			var move: String = moves[p_rng.lc(moves.size())]
			if target_pokemon.moves.size() < MAX_MOVES:
				target_pokemon.moves.append(move)
			else:
				target_pokemon.moves[0] = move
			target_pokemon.restore_pp()
	var free_stats: Array[String] = STATS.duplicate()
	for i: int in mini(int(chances.get("perfect_ivs", 0)), STATS.size()):
		var stat: String = free_stats[p_rng.lc(free_stats.size())]
		free_stats.erase(stat)
		target_pokemon.ivs[stat] = PERFECT_IV
	target_pokemon.hp = target_pokemon.max_hp()


## The egg moves of `p_species` and of the species it evolves from, each once, sorted.
static func egg_moves(p_species: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var entry: BattleSpecies = BattleDex.get_species(p_species)
	var steps: int = 0
	while entry != null and steps < 4:
		var learnset: Dictionary[StringName, PackedStringArray] = entry.get_learnset()
		for move_id: StringName in learnset:
			for source: String in learnset[move_id]:
				if source.ends_with("E") and not out.has(String(move_id)):
					out.append(String(move_id))
		entry = BattleDex.get_species(entry.prevo) if not entry.prevo.is_empty() else null
		steps += 1
	out.sort()
	return out


## Whether a Pokémon of the section `p_kind` may come out on `cell` of `grid`.
static func fits_kind(grid: TMapGrid, cell: Vector2i, p_kind: StringName) -> bool:
	if not grid.is_inside(cell) or grid.is_blocked(cell):
		return false
	var behavior: int = grid.behavior_at(cell)
	match p_kind:
		TBw2EncounterTable.GRASS, TBw2EncounterTable.DARK_GRASS:
			return TBw2Encounters.kind_of(behavior) == p_kind
		TBw2EncounterTable.SHAKING_GRASS:
			return grid.is_tall_grass(cell) or behavior == TBw2Encounters.DARK_GRASS
	return grid.is_water(cell)


## The cells `MIN_DISTANCE` to `MAX_DISTANCE` around `from` where a Pokémon of `p_kind` may come
## out, free of characters; for fishing and with `walking`, only water next to dry ground.
static func cells_for(p_map: TesseraMap, from: Vector2i, p_kind: StringName, walking: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var grid: TMapGrid = p_map.grid
	for y: int in range(-MAX_DISTANCE, MAX_DISTANCE + 1):
		for x: int in range(-MAX_DISTANCE, MAX_DISTANCE + 1):
			var distance: int = maxi(absi(x), absi(y))
			if distance < MIN_DISTANCE:
				continue
			var cell: Vector2i = from + Vector2i(x, y)
			if not fits_kind(grid, cell, p_kind) or p_map.world.actor_at(cell) != null:
				continue
			if walking and FISHING_KINDS.has(p_kind) and not _by_shore(grid, cell):
				continue
			out.append(cell)
	return out


static func _by_shore(grid: TMapGrid, cell: Vector2i) -> bool:
	for dir: int in [TDir.DOWN, TDir.UP, TDir.LEFT, TDir.RIGHT]:
		var next: Vector2i = cell + TDir.vector(dir)
		if grid.is_inside(next) and not grid.is_water(next) and not grid.is_blocked(next):
			return true
	return false


func _spawn(player: TesseraPlayer) -> TBw2WildActor:
	var cells: Array[Vector2i] = cells_for(map, player.actor.cell, kind, not player.actor.swimming)
	var grid: TMapGrid = map.grid
	while not cells.is_empty():
		var cell: Vector2i = cells[rng.lc(cells.size())]
		cells.erase(cell)
		var moves: TBw2WildProfile.Locomotion = TBw2WildProfile.locomotion(pokemon.species, grid.is_water(cell))
		if not TBw2WildProfile.fits(moves, grid, cell) and not (moves == TBw2WildProfile.Locomotion.SURF and grid.is_water(cell)):
			continue
		var made: TBw2WildActor = spawner.add(pokemon, cell, kind, moves)
		if made == null:
			continue
		var controller: TBw2WildController = made.actor.controller as TBw2WildController
		if controller != null:
			controller.behavior = TBw2WildProfile.Behavior.IGNORE
			controller.mode = TBw2WildController.Mode.WANDER
		made.wake()
		return made
	return null


func _physics_process(_delta: float) -> void:
	step()


## One tick: the battle over, the Pokémon gone, or the player scaring it.
func step() -> void:
	if finished:
		return
	if in_battle:
		if not TBw2Encounters.is_busy() and not TBw2WildBattle.is_running():
			TBw2DexNav.shared().record_battle(species_name)
			finish(BATTLED)
		return
	if not is_instance_valid(target) or not spawner.wild.has(target):
		var last_wild: Array = TBw2Encounters.last.get("wild", []) as Array
		if (TBw2Encounters.is_busy() or TBw2WildBattle.is_running()) and last_wild.has(pokemon):
			in_battle = true
			_hide_hud()
			return
		TBw2DexNav.shared().break_chain()
		finish(LOST)
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor == null:
		return
	if _distance(player.actor.cell, target.actor.cell) <= CLOSE_DISTANCE and is_hurrying(player.actor):
		scare()
		return
	_update_hint(player)


## Whether `actor` is going faster than walking (running, a bike).
static func is_hurrying(actor: TActor) -> bool:
	if not actor.is_moving():
		return false
	return actor.motion == TMotion.RUN or actor.motion == TMotion.FAST or actor.motion == TMotion.FASTER or actor.motion == TMotion.FASTEST


## The Pokémon noticed the player hurrying: it runs away and the chain breaks.
func scare() -> void:
	if finished:
		return
	var controller: TBw2WildController = target.actor.controller as TBw2WildController if is_instance_valid(target) and target.actor != null else null
	if controller != null:
		controller.flee()
	TBw2DexNav.shared().break_chain()
	finish(FLED)


## Ends the search: the HUD goes; `CANCELLED` also takes the Pokémon away.
func finish(reason: StringName) -> void:
	if finished:
		return
	finished = true
	if reason == CANCELLED and is_instance_valid(target) and spawner != null and spawner.wild.has(target):
		spawner.remove(target, true)
	_hide_hud()
	ended.emit(reason)
	if is_inside_tree():
		get_parent().remove_child(self)
	queue_free()


func _update_hint(player: TesseraPlayer) -> void:
	if hud == null or not is_instance_valid(target) or target.actor == null:
		return
	var hint: String = HINT_CLOSE if _distance(player.actor.cell, target.actor.cell) <= CLOSE_DISTANCE else HINT_SEARCHING
	if hint == _hint:
		return
	_hint = hint
	var record: TBw2DexNav = TBw2DexNav.shared()
	hud.show_search(species_name, record.search_level(species_name), record.chain_of(species_name), hint)


func _hide_hud() -> void:
	if is_instance_valid(hud):
		hud.queue_free()
	hud = null


func _exit_tree() -> void:
	if not finished:
		finished = true
		_hide_hud()
		ended.emit(CANCELLED)


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
