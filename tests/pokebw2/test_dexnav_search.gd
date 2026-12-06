extends TTest
## The DexNav's search on the map (`TBw2DexNavSearch`), seeded: the chances rolled on a Pokémon, the
## searched Pokémon coming out 4 to 6 cells away on its section's ground with the HUD, its battle
## (with the chances applied) raising the search level and the chain, running near it making it
## flee and breaking the chain, losing it, fishing next to the shore, and searching another species.

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const HUD_SCENE: String = "res://addons/tessera_kuronia/screens/dexnav/kuronia_dexnav_hud.tscn"
const SEED: int = 0x5EED


func run() -> void:
	time_limit = 300.0
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/dexnav_search/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_chances()
	await _test_on_map()


func _test_chances() -> void:
	var moves: PackedStringArray = TBw2DexNavSearch.egg_moves("Mightyena")
	check(not moves.is_empty() and moves == TBw2DexNavSearch.egg_moves("Poochyena"), "egg moves: an evolution has its first stage's (%d)" % moves.size())
	var rng: TBw2EncounterRandom = TBw2EncounterRandom.new(SEED)
	var full: TPokemon = TPokemon.create("Poochyena", 10)
	for stat: String in TBw2DexNavSearch.STATS:
		full.ivs[stat] = 0
	TBw2DexNavSearch.apply_chances(full, {"hidden_ability": 100, "egg_move": 100, "perfect_ivs": 3}, rng)
	var hidden: BattleAbility = full.dex_species().resolved().abilities.get("H")
	check(hidden != null and full.ability == String(hidden.get_id()), "chances: the hidden ability (%s)" % full.ability)
	var egg: int = 0
	for move: String in full.moves:
		if moves.has(move):
			egg += 1
	check(egg == 1 and full.move_pp.size() == full.moves.size(), "chances: one egg move among its moves (%s)" % ",".join(full.moves))
	check_eq(_perfect(full), 3, "chances: three perfect IVs")
	var plain: TPokemon = TPokemon.create("Poochyena", 10)
	for stat: String in TBw2DexNavSearch.STATS:
		plain.ivs[stat] = 0
	var ability: String = plain.ability
	var known: PackedStringArray = plain.moves.duplicate()
	TBw2DexNavSearch.apply_chances(plain, {"hidden_ability": 0, "egg_move": 0, "perfect_ivs": 0}, rng)
	check(plain.ability == ability and plain.moves == known and _perfect(plain) == 0, "chances: none at level 0 and no chain")


func _test_on_map() -> void:
	change_scene_to_file(TEST_MAP)
	await _frames(20)
	var map: TesseraMap = current_scene as TesseraMap
	if map == null:
		check(false, "map: the test map loads")
		return
	TGameScreens.close_all()
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Bulbasaur", 30))
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	var names: PackedStringArray = TBw2DexNavScreen.species_of(table, [TBw2EncounterTable.GRASS])
	if names.is_empty():
		check(false, "map: the test map has grass Pokémon")
		return
	var species: String = names[0]
	var record: TBw2DexNav = TBw2DexNav.shared()
	record.reset()
	record.levels[TBw2Pokedex.key_of(species)] = 100
	record.chain_species = "pikachu"
	record.chain = 7
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var start: Vector2i = _grass_middle(map)
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	var hud_scene: PackedScene = load(HUD_SCENE) as PackedScene
	var search: TBw2DexNavSearch = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, hud_scene, TBw2EncounterRandom.new(SEED))
	check(search != null and search.target != null, "search: %s comes out" % species)
	if search == null or search.target == null:
		return
	check(record.chain == 0 and record.chain_species.is_empty(), "search: another species than the chain's breaks it")
	var target: TBw2WildActor = search.target
	var distance: int = _distance(player.actor.cell, target.actor.cell)
	check(distance >= TBw2DexNavSearch.MIN_DISTANCE and distance <= TBw2DexNavSearch.MAX_DISTANCE, "search: 4 to 6 cells away (%d)" % distance)
	check(TBw2Encounters.kind_of(map.grid.behavior_at(target.actor.cell)) == TBw2EncounterTable.GRASS, "search: on its section's ground")
	check(target.pokemon.species == species and target.kind == TBw2EncounterTable.GRASS, "search: that very species")
	check(search.hud != null and search.hud.is_inside_tree() and search.hud.name_label.text.length() > 0, "search: the HUD shows (%s)" % (search.hud.name_label.text if search.hud != null else ""))
	check(search.hud != null and search.hud.level_label.text.contains("100"), "search: the HUD has the search level (%s)" % (search.hud.level_label.text if search.hud != null else ""))
	check(_perfect(target.pokemon) >= 3, "search: level 100 gives at least three perfect IVs (%d)" % _perfect(target.pokemon))
	var controller: TBw2WildController = target.actor.controller as TBw2WildController
	check(controller != null and controller.behavior == TBw2WildProfile.Behavior.IGNORE and controller.mode == TBw2WildController.Mode.WANDER, "search: awake, and it does not notice the player on its own")
	var hud: TBw2DexNavHud = search.hud
	var found: TPokemon = target.pokemon
	var ended: Array[StringName] = []
	search.ended.connect(func(reason: StringName) -> void: ended.append(reason))
	controller.paused = true
	var next: Vector2i = _beside(map, target.actor.cell)
	map.world.place_actor(player.actor, next, _facing(next, target.actor.cell))
	await physics_frame
	await physics_frame
	check(search.hud != null and search.hud.hint_label.text == tr(TBw2DexNavSearch.HINT_CLOSE), "search: close, the hint says to walk slowly")
	search.spawner._on_bumped(player.actor, player.actor.facing, 0)
	check(TBw2Encounters.is_busy(), "battle: touching it starts its battle")
	var fought: Array[TPokemon] = await _finish_battle()
	check(fought.size() == 1 and fought[0] == found, "battle: against the very Pokémon found, with the chances rolled on it")
	check(_perfect(fought[0]) >= 3, "battle: its perfect IVs are there in the battle (%d)" % (_perfect(fought[0]) if not fought.is_empty() else 0))
	await _frames(4)
	check(ended == [TBw2DexNavSearch.BATTLED], "battle: the search ends with it (%s)" % str(ended))
	check(record.search_level(species) == 101 and record.chain_of(species) == 1, "battle: search level +1 and the chain starts (%d, %d)" % [record.search_level(species), record.chain_of(species)])
	check(not is_instance_valid(hud) or hud.is_queued_for_deletion(), "battle: the HUD goes")
	check(TBw2DexNavSearch.of(map) == null or TBw2DexNavSearch.of(map).is_queued_for_deletion(), "battle: no search left on the map")

	map.world.place_actor(player.actor, start, TDir.RIGHT)
	await _frames(2)
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, hud_scene, TBw2EncounterRandom.new(SEED + 1))
	check(search != null and record.chain_of(species) == 1, "chain: searching the same species keeps it")
	if search == null:
		return
	(search.target.actor.controller as TBw2WildController).paused = true
	var walked: Vector2i = _approach(map, search.target.actor.cell)
	map.world.place_actor(player.actor, walked, _facing(walked, search.target.actor.cell))
	await physics_frame
	map.world.force_step(player.actor, _facing(walked, search.target.actor.cell), TMotion.WALK)
	search.step()
	check(not search.finished, "sneak: walking near it does not scare it")
	await _settle(player.actor)
	map.world.place_actor(player.actor, walked, _facing(walked, search.target.actor.cell))
	await physics_frame
	var fleeing: TBw2WildActor = search.target
	var fled: Array[StringName] = []
	search.ended.connect(func(reason: StringName) -> void: fled.append(reason))
	map.world.force_step(player.actor, _facing(walked, search.target.actor.cell), TMotion.RUN)
	search.step()
	check(fled == [TBw2DexNavSearch.FLED], "sneak: running within 3 cells scares it (%s)" % str(fled))
	check(record.chain_of(species) == 0, "sneak: and the chain breaks")
	var flee_controller: TBw2WildController = fleeing.actor.controller as TBw2WildController
	check(flee_controller.mode == TBw2WildController.Mode.FLEE, "sneak: it runs away")
	await _settle(player.actor)

	map.world.place_actor(player.actor, start, TDir.RIGHT)
	await _frames(2)
	record.record_battle(species)
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 2))
	if search != null:
		var lost: Array[StringName] = []
		search.ended.connect(func(reason: StringName) -> void: lost.append(reason))
		search.spawner.remove(search.target)
		search.step()
		check(lost == [TBw2DexNavSearch.LOST] and record.chain_of(species) == 0, "lost: when it is gone the search ends and the chain breaks")
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 3))
	var again: TBw2DexNavSearch = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 4))
	check(search != null and search.finished and again != null and not again.finished and again.spawner.wild.has(again.target) and not again.spawner.wild.has(search.target), "another search: the first ends and its Pokémon goes")
	if again != null:
		again.finish(TBw2DexNavSearch.CANCELLED)
	check(TBw2DexNavSearch.begin(map, "Mewtwo", TBw2EncounterTable.GRASS) == null, "search: a species not in the section finds nothing")

	var water: Vector2i = _water_near(map)
	if water.x >= 0:
		var shore_from: Vector2i = water
		map.world.place_actor(player.actor, _land_near(map, water), TDir.DOWN)
		var cells: Array[Vector2i] = TBw2DexNavSearch.cells_for(map, player.actor.cell, TBw2EncounterTable.SUPER_ROD, true)
		var all_shore: bool = true
		for cell: Vector2i in cells:
			all_shore = all_shore and map.grid.is_water(cell) and TBw2DexNavSearch._by_shore(map.grid, cell)
		check(all_shore, "fishing: on foot, only water next to the shore (%d cells near %s)" % [cells.size(), str(shore_from)])
	var grass_cells: Array[Vector2i] = TBw2DexNavSearch.cells_for(map, start, TBw2EncounterTable.GRASS, true)
	var only_grass: bool = not grass_cells.is_empty()
	for cell: Vector2i in grass_cells:
		only_grass = only_grass and map.grid.is_tall_grass(cell)
	check(only_grass, "grass: only tall grass cells (%d)" % grass_cells.size())


func _perfect(pokemon: TPokemon) -> int:
	var count: int = 0
	for stat: String in TBw2DexNavSearch.STATS:
		if pokemon.ivs[stat] == TBw2DexNavSearch.PERFECT_IV:
			count += 1
	return count


func _finish_battle() -> Array[TPokemon]:
	var wild: Array[TPokemon] = []
	var waited: int = 0
	while TBw2Encounters.is_busy() and waited < 3600:
		var battle: TBw2WildBattle = TBw2WildBattle.active
		if battle != null and battle.scene != null:
			if wild.is_empty():
				wild.assign(battle.wild)
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.run_button.pressed.emit()
		await physics_frame
		waited += 1
	return wild


func _settle(actor: TActor) -> void:
	var waited: int = 0
	while actor.is_moving() and waited < 60:
		await physics_frame
		waited += 1


## The tall grass cell with the most tall grass around it.
func _grass_middle(map: TesseraMap) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_count: int = -1
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not map.grid.is_tall_grass(cell) or map.grid.is_blocked(cell) or map.world.actor_at(cell) != null:
				continue
			var count: int = TBw2DexNavSearch.cells_for(map, cell, TBw2EncounterTable.GRASS, true).size()
			if count > best_count:
				best_count = count
				best = cell
	return best


## A free cell next to `cell`.
func _beside(map: TesseraMap, cell: Vector2i) -> Vector2i:
	for dir: int in [TDir.LEFT, TDir.RIGHT, TDir.UP, TDir.DOWN]:
		var next: Vector2i = cell + TDir.vector(dir)
		if map.grid.is_inside(next) and not map.grid.is_blocked(next) and not map.grid.is_water(next) and map.world.actor_at(next) == null:
			return next
	return cell


## A free cell 3 cells from `cell` with a free cell next to it, one nearer, to step to.
func _approach(map: TesseraMap, cell: Vector2i) -> Vector2i:
	for dir: int in [TDir.LEFT, TDir.RIGHT, TDir.UP, TDir.DOWN]:
		var at: Vector2i = cell + TDir.vector(dir) * TBw2DexNavSearch.CLOSE_DISTANCE
		var back: Vector2i = at - TDir.vector(dir)
		var ok: bool = true
		for one: Vector2i in [at, back]:
			ok = ok and map.grid.is_inside(one) and not map.grid.is_blocked(one) and not map.grid.is_water(one) and map.world.actor_at(one) == null
		if ok:
			return at
	return cell + Vector2i(TBw2DexNavSearch.CLOSE_DISTANCE, 0)


func _facing(from: Vector2i, to: Vector2i) -> int:
	var offset: Vector2i = to - from
	if absi(offset.x) >= absi(offset.y):
		return TDir.RIGHT if offset.x > 0 else TDir.LEFT
	return TDir.DOWN if offset.y > 0 else TDir.UP


func _water_near(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if map.grid.is_water(cell) and TBw2DexNavSearch._by_shore(map.grid, cell):
				return cell
	return Vector2i(-1, -1)


func _land_near(map: TesseraMap, water: Vector2i) -> Vector2i:
	for radius: int in range(1, 6):
		for dir: int in [TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]:
			var cell: Vector2i = water + TDir.vector(dir) * radius
			if map.grid.is_inside(cell) and not map.grid.is_water(cell) and not map.grid.is_blocked(cell) and map.world.actor_at(cell) == null:
				return cell
	return water


func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
