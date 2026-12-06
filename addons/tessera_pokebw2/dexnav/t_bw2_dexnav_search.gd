class_name TBw2DexNavSearch
extends Node
## A DexNav search going on (Omega Ruby / Alpha Sapphire's): the species chosen in the DexNav screen
## hides in a cell near the player, which shakes (grass) or bubbles (water); the player walks up to
## it and steps into it.
##
## `begin` puts it on the map being played (node `NODE_NAME`, one at a time):
## - the Pokémon is made from the slots of the section (`kinds_of`: the water section holds Surf's and
##   every rod's species) with that species, as a random encounter there would make it (a level of
##   one of its slots, gender, nature, shininess, held item), then given what the DexNav promises
##   (`TBw2DexNav.chances`, `apply_chances`): its hidden ability, an egg move, perfect IVs;
## - it hides `MIN_DISTANCE` to `MAX_DISTANCE` cells from the player (at most `MAX_ROWS` rows up or
##   down, so it is in view) on a free cell of the section's
##   ground (`fits_kind`): tall grass for grass, dark grass for dark grass, any encounter ground (a
##   cave's floor) for a cave's section, water for the water sections; on water, next to the shore
##   when the player is not surfing. The Pokémon is not shown: a `TBw2DexNavMarker` marks the cell;
## - the HUD (`hud_scene`, a `TBw2DexNavHud`, on the map's overlay `HUD_LAYER`) shows the species (a
##   silhouette named "???" until it is caught), its search level and the chain, and a hint:
##   `HINT_CLOSE` once the player is `CLOSE_DISTANCE` cells from it, else `HINT_SEARCHING`.
## Walking is careful enough. Going faster than walking (running, `is_hurrying`) within
## `CLOSE_DISTANCE` cells scares it: it is gone in a puff and the chain breaks. Stepping into its cell,
## or walking against it from the shore, starts its wild battle; when the battle is over, whatever its
## end, the search level and the chain go up (`TBw2DexNav.record_battle`). Random encounters do not
## happen while a search goes on (`TBw2Encounters.on_motion_ended`). The search ends there (`ended`
## with `BATTLED`), when it flees (`FLED`), when it is lost (the player `LOSE_DISTANCE` cells away, or
## `LIFE_TICKS` gone by: `LOST`, the chain breaks), when another search starts or the map is left
## (`CANCELLED`); the HUD goes with it. Searching another species than the chain's breaks the chain
## first.

signal ended(reason: StringName)

const NODE_NAME: String = "DexNavSearch"
const HUD_LAYER: int = 52
const MIN_DISTANCE: int = 4
const MAX_DISTANCE: int = 6
## The most rows away it hides, so it is on screen (the camera shows five rows above and below).
const MAX_ROWS: int = 4
const CLOSE_DISTANCE: int = 3
const LOSE_DISTANCE: int = 13
const LIFE_TICKS: int = 60 * 120
const HINT_SEARCHING: String = "BW2_DEXNAV_HINT_SEARCHING"
const HINT_CLOSE: String = "BW2_DEXNAV_HINT_CLOSE"
const BATTLED: StringName = &"battled"
const FLED: StringName = &"fled"
const LOST: StringName = &"lost"
const CANCELLED: StringName = &"cancelled"
const WATER_KINDS: Array[StringName] = [TBw2EncounterTable.SURF, TBw2EncounterTable.FISHING,
		TBw2EncounterTable.OLD_ROD, TBw2EncounterTable.GOOD_ROD, TBw2EncounterTable.SUPER_ROD]
const RIPPLING_WATER_KINDS: Array[StringName] = [TBw2EncounterTable.RIPPLING_SURF, TBw2EncounterTable.RIPPLING_FISHING]
const STATS: Array[String] = ["hp", "atk", "def", "spa", "spd", "spe"]
const PERFECT_IV: int = 31
const MAX_MOVES: int = 4

var map: TesseraMap = null
var species_name: String = ""
var kind: StringName = &""
var cell: Vector2i = Vector2i.ZERO
var pokemon: TPokemon = null
var marker: TBw2DexNavMarker = null
var hud: TBw2DexNavHud = null
var rng: TBw2EncounterRandom = null
var in_battle: bool = false
var finished: bool = false
var ticks: int = 0
var _hint: String = ""


## Starts a search of `p_species` from the section `p_kind` of the map's table: it hides near the
## player and the HUD is made from `hud_scene` (none when null). Null when the map has no table, the
## species is not in that section or no cell fits.
static func begin(p_map: TesseraMap, p_species: String, p_kind: StringName, hud_scene: PackedScene = null,
		p_rng: TBw2EncounterRandom = null) -> TBw2DexNavSearch:
	if p_map == null or not p_map.is_inside_tree() or p_map.world == null:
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
	var random: TBw2EncounterRandom = p_rng if p_rng != null else TBw2EncounterRandom.shared()
	var made: TPokemon = make_pokemon(table, kinds_of(p_kind), p_species, random, record.chances(p_species))
	if made == null:
		return null
	var cells: Array[Vector2i] = cells_for(p_map, player.actor.cell, p_kind, not player.actor.swimming)
	if cells.is_empty():
		return null
	var search: TBw2DexNavSearch = TBw2DexNavSearch.new()
	search.name = NODE_NAME
	search.map = p_map
	search.species_name = p_species
	search.kind = p_kind
	search.rng = random
	search.pokemon = made
	search.cell = cells[random.lc(cells.size())]
	p_map.add_child(search, false, Node.INTERNAL_MODE_BACK)
	search._place_marker()
	p_map.world.cell_entered.connect(search._on_cell_entered)
	p_map.world.bumped.connect(search._on_bumped)
	if hud_scene != null:
		search.hud = hud_scene.instantiate() as TBw2DexNavHud
		if search.hud != null:
			TMapOverlay.viewport(p_map.get_tree(), HUD_LAYER).add_child(search.hud)
	search._update_hint(player)
	return search


static func of(p_map: TesseraMap) -> TBw2DexNavSearch:
	if p_map == null:
		return null
	var found: TBw2DexNavSearch = p_map.get_node_or_null(NODE_NAME) as TBw2DexNavSearch
	return found if found != null and not found.finished else null


## The table's kinds a section shows: the water section holds Surf's and every rod's species, the
## rippling water one rippling Surf's and rippling fishing's; any other is its own.
static func kinds_of(section_kind: StringName) -> Array[StringName]:
	if section_kind == TBw2EncounterTable.SURF:
		return WATER_KINDS
	if section_kind == TBw2EncounterTable.RIPPLING_SURF:
		return RIPPLING_WATER_KINDS
	var own: Array[StringName] = [section_kind]
	return own


static func is_water_kind(section_kind: StringName) -> bool:
	return WATER_KINDS.has(section_kind) or RIPPLING_WATER_KINDS.has(section_kind)


## A Pokémon of `p_species` from its slots among `kinds` in `table` (a level of one of them), made as
## a random encounter there makes it, with `chances` (`TBw2DexNav.chances`) rolled on it.
static func make_pokemon(table: TBw2EncounterTable, kinds: Array[StringName], p_species: String, p_rng: TBw2EncounterRandom,
		chances: Dictionary) -> TPokemon:
	var matching: Array[TBw2EncounterSlot] = []
	for one_kind: StringName in kinds:
		for slot: TBw2EncounterSlot in table.slots(one_kind):
			if slot != null and slot.species == p_species:
				matching.append(slot)
	if matching.is_empty():
		return null
	var chosen: TBw2EncounterSlot = matching[p_rng.lc(matching.size())]
	var param: TBw2WildPokemon.Param = TBw2WildPokemon.Param.new()
	param.species = p_species
	param.level = chosen.min_level + p_rng.lc(maxi(chosen.max_level - chosen.min_level, 0) + 1)
	var setup_kind: StringName = _setup_kind(kinds[0])
	var setup: TBw2WildPokemon.Setup = TBw2WildPokemon.make_setup(TParty.current(), setup_kind, TBw2WildPokemon.MODE_NORMAL, 0, false, false, p_rng)
	var made: TPokemon = TBw2WildPokemon.make(setup, param, p_rng, TBag.current().has(TBw2WildPokemon.SHINY_CHARM))
	if made != null:
		apply_chances(made, chances, p_rng)
	return made


static func _setup_kind(section_kind: StringName) -> StringName:
	if WATER_KINDS.has(section_kind):
		return TBw2EncounterTable.SURF
	if RIPPLING_WATER_KINDS.has(section_kind):
		return TBw2EncounterTable.RIPPLING_SURF
	return section_kind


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


## Whether a Pokémon of the section `p_kind` may hide on `p_cell` of `grid`.
static func fits_kind(grid: TMapGrid, p_cell: Vector2i, p_kind: StringName) -> bool:
	if not grid.is_inside(p_cell) or grid.is_blocked(p_cell):
		return false
	var behavior: int = grid.behavior_at(p_cell)
	if is_water_kind(p_kind):
		return grid.is_water(p_cell)
	match p_kind:
		TBw2EncounterTable.GRASS, TBw2EncounterTable.DARK_GRASS:
			return TBw2Encounters.kind_of(behavior) == p_kind
		TBw2EncounterTable.SHAKING_GRASS:
			return grid.is_tall_grass(p_cell) or behavior == TBw2Encounters.DARK_GRASS
	return false


## The cells `MIN_DISTANCE` to `MAX_DISTANCE` around `from`, at most `MAX_ROWS` rows away, where a Pokémon of `p_kind` may hide,
## free of characters; on water with `walking`, only water next to dry ground.
static func cells_for(p_map: TesseraMap, from: Vector2i, p_kind: StringName, walking: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var grid: TMapGrid = p_map.grid
	for y: int in range(-MAX_DISTANCE, MAX_DISTANCE + 1):
		for x: int in range(-MAX_DISTANCE, MAX_DISTANCE + 1):
			if maxi(absi(x), absi(y)) < MIN_DISTANCE or absi(y) > MAX_ROWS:
				continue
			var one: Vector2i = from + Vector2i(x, y)
			if not fits_kind(grid, one, p_kind) or p_map.world.actor_at(one) != null:
				continue
			if walking and is_water_kind(p_kind) and not by_shore(grid, one):
				continue
			out.append(one)
	return out


## Whether a walker can stand next to `p_cell`.
static func by_shore(grid: TMapGrid, p_cell: Vector2i) -> bool:
	for dir: int in [TDir.DOWN, TDir.UP, TDir.LEFT, TDir.RIGHT]:
		var next: Vector2i = p_cell + TDir.vector(dir)
		if grid.is_inside(next) and not grid.is_water(next) and not grid.is_blocked(next):
			return true
	return false


func _place_marker() -> void:
	marker = TBw2DexNavMarker.new()
	marker.name = "DexNavMarker"
	marker.water = map.grid.is_water(cell)
	marker.effect = TStepEffects.for_behavior(map.grid.behavior_at(cell))
	marker.tile = float(map.get_tile_size())
	marker.z_index = 1
	map.add_child(marker)
	marker.position = map.cell_to_local(cell)


func _physics_process(_delta: float) -> void:
	step()


## One tick: the battle over, the Pokémon lost, or the player scaring it.
func step() -> void:
	if finished:
		return
	ticks += 1
	if in_battle:
		if not TBw2Encounters.is_busy() and not TBw2WildBattle.is_running():
			TBw2DexNav.shared().record_battle(species_name)
			finish(BATTLED)
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player == null or player.actor == null:
		return
	if _distance(player.actor.cell, cell) > LOSE_DISTANCE or ticks > LIFE_TICKS:
		TBw2DexNav.shared().break_chain()
		finish(LOST)
		return
	if _distance(player.actor.cell, cell) <= CLOSE_DISTANCE and is_hurrying(player.actor):
		scare()
		return
	_update_hint(player)


## Whether `actor` is going faster than walking (running; a bike's speeds).
static func is_hurrying(actor: TActor) -> bool:
	if not actor.is_moving():
		return false
	return actor.motion == TMotion.RUN or actor.motion == TMotion.FAST or actor.motion == TMotion.FASTER or actor.motion == TMotion.FASTEST


## The Pokémon heard the player hurrying: it is gone in a puff and the chain breaks.
func scare() -> void:
	if finished:
		return
	if is_instance_valid(marker) and marker.get_parent() != null:
		TBw2WildPuff.at(marker.get_parent(), marker.global_position + Vector2(marker.tile / 2.0, marker.tile / 2.0))
	TBw2DexNav.shared().break_chain()
	finish(FLED)


## Starts the battle of the hidden Pokémon with the local player; false when one cannot start now.
func start_battle() -> bool:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if finished or in_battle or player == null or TBw2Encounters.is_busy() or TBw2WildBattle.is_running():
		return false
	var behavior: int = map.grid.behavior_at(cell)
	var battle_kind: StringName = _setup_kind(kind)
	var context: Dictionary = TBw2Encounters.make_context(map, behavior, battle_kind, false, TBw2Encounters.table_id(map))
	in_battle = true
	_drop_marker()
	_hide_hud()
	TBw2Encounters.last = {"kind": battle_kind, "terrain": context["terrain"], "wild": [pokemon], "context": context}
	TBw2Encounters.play(map, player, [pokemon] as Array[TPokemon], context, TBw2Encounters.effect_for(behavior, false))
	return true


func _on_cell_entered(actor: TActor, entered: Vector2i, _behavior: int) -> void:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player != null and actor == player.actor and entered == cell:
		start_battle()


func _on_bumped(actor: TActor, dir: int, _flags: int) -> void:
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	if player != null and actor == player.actor and actor.cell + TDir.vector(dir) == cell:
		start_battle()


## Ends the search: the mark and the HUD go.
func finish(reason: StringName) -> void:
	if finished:
		return
	finished = true
	_disconnect()
	_drop_marker()
	_hide_hud()
	ended.emit(reason)
	if is_inside_tree():
		get_parent().remove_child(self)
	queue_free()


func _update_hint(player: TesseraPlayer) -> void:
	if hud == null:
		return
	var hint: String = HINT_CLOSE if _distance(player.actor.cell, cell) <= CLOSE_DISTANCE else HINT_SEARCHING
	if hint == _hint:
		return
	_hint = hint
	var record: TBw2DexNav = TBw2DexNav.shared()
	hud.show_search(species_name, record.search_level(species_name), record.chain_of(species_name), hint,
			TBw2Pokedex.shared().is_caught(species_name))


func _drop_marker() -> void:
	if is_instance_valid(marker):
		marker.queue_free()
	marker = null


func _hide_hud() -> void:
	if is_instance_valid(hud):
		hud.queue_free()
	hud = null


func _disconnect() -> void:
	if map == null or map.world == null:
		return
	if map.world.cell_entered.is_connected(_on_cell_entered):
		map.world.cell_entered.disconnect(_on_cell_entered)
	if map.world.bumped.is_connected(_on_bumped):
		map.world.bumped.disconnect(_on_bumped)


func _exit_tree() -> void:
	if not finished:
		finished = true
		_disconnect()
		_drop_marker()
		_hide_hud()
		ended.emit(CANCELLED)


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
