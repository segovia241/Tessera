extends TTest
## The DexNav's search on the map (`TBw2DexNavSearch`), seeded: the chances rolled on a Pokémon; the
## searched Pokémon hidden 4 to 6 cells away on its section's ground, marked (not shown), with the HUD
## (a silhouette named "???" until caught); no random encounters meanwhile; walking into its cell
## starting its battle with the chances applied, and the search level and chain going up; running
## near it scaring it and breaking the chain; losing it; water at the shore, reached by walking
## against it; the rods' species in the water section; another search replacing one.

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
	check(TBw2DexNavSearch.kinds_of(TBw2EncounterTable.SURF).has(TBw2EncounterTable.SUPER_ROD) and TBw2DexNavSearch.kinds_of(TBw2EncounterTable.RIPPLING_SURF).has(TBw2EncounterTable.RIPPLING_FISHING), "sections: the water ones hold the rods' species")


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
	TBw2Pokedex.shared().set_species(species, false)
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var start: Vector2i = _grass_middle(map)
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	var hud_scene: PackedScene = load(HUD_SCENE) as PackedScene
	var search: TBw2DexNavSearch = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, hud_scene, TBw2EncounterRandom.new(SEED))
	check(search != null, "search: %s hides near the player" % species)
	if search == null:
		return
	check(record.chain == 0 and record.chain_species.is_empty(), "search: another species than the chain's breaks it")
	var distance: int = _distance(player.actor.cell, search.cell)
	check(distance >= TBw2DexNavSearch.MIN_DISTANCE and distance <= TBw2DexNavSearch.MAX_DISTANCE, "search: 4 to 6 cells away (%d)" % distance)
	check(TBw2Encounters.kind_of(map.grid.behavior_at(search.cell)) == TBw2EncounterTable.GRASS, "search: on its section's ground")
	check(search.pokemon.species == species and _perfect(search.pokemon) >= 3, "search: that species, level 100's three perfect IVs (%d)" % _perfect(search.pokemon))
	check(search.marker != null and search.marker.is_inside_tree() and not search.marker.water and map.world.actor_at(search.cell) == null, "search: its cell is marked, the Pokémon not shown")
	check(TBw2WildOverworld.of(map) == null, "search: no wild Pokémon put on the map in Classic mode")
	var hud: TBw2DexNavHud = search.hud
	check(hud != null and hud.name_label.text == "???" and hud.picture.icon_rect.material == hud.unknown_icon_material and hud.unknown_icon_material != null, "hud: not caught yet, a silhouette named ??? (%s)" % (hud.name_label.text if hud != null else ""))
	check(hud != null and hud.level_label.text.contains("100"), "hud: the search level (%s)" % (hud.level_label.text if hud != null else ""))
	var quiet: bool = true
	for i: int in 60:
		quiet = quiet and not TBw2Encounters.on_motion_ended(map, player, true)
	check(quiet and not TBw2Encounters.is_busy(), "search: no random encounters while it goes on")
	var ended: Array[StringName] = []
	search.ended.connect(func(reason: StringName) -> void: ended.append(reason))
	var next: Vector2i = _beside(map, search.cell)
	map.world.place_actor(player.actor, next, _facing(next, search.cell))
	await physics_frame
	await physics_frame
	check(search.hud != null and search.hud.hint_label.text == tr(TBw2DexNavSearch.HINT_CLOSE), "search: close, the hint says to walk slowly")
	map.world.force_step(player.actor, _facing(next, search.cell), TMotion.WALK)
	await _settle(player.actor)
	check(TBw2Encounters.is_busy(), "battle: walking into its cell starts its battle")
	var found: TPokemon = search.pokemon
	var fought: Array[TPokemon] = await _finish_battle()
	check(fought.size() == 1 and fought[0] == found and _perfect(fought[0]) >= 3, "battle: against the very Pokémon hidden, with the chances rolled on it")
	await _frames(4)
	check(ended == [TBw2DexNavSearch.BATTLED], "battle: the search ends with it (%s)" % str(ended))
	check(record.search_level(species) == 101 and record.chain_of(species) == 1, "battle: search level +1 and the chain starts (%d, %d)" % [record.search_level(species), record.chain_of(species)])
	check(not is_instance_valid(hud) or hud.is_queued_for_deletion(), "battle: the HUD goes")
	check(TBw2DexNavSearch.of(map) == null, "battle: no search left on the map")

	TBw2Pokedex.shared().set_species(species, true)
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	await _frames(2)
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, hud_scene, TBw2EncounterRandom.new(SEED + 1))
	check(search != null and record.chain_of(species) == 1, "chain: searching the same species keeps it")
	if search == null:
		return
	check(search.hud.name_label.text == BattleDex.get_species(species).name and search.hud.picture.icon_rect.material == null, "hud: caught, its name and colours (%s)" % search.hud.name_label.text)
	var walked: Vector2i = _approach(map, search.cell)
	map.world.place_actor(player.actor, walked, _facing(walked, search.cell))
	await physics_frame
	map.world.force_step(player.actor, _facing(walked, search.cell), TMotion.WALK)
	search.step()
	check(not search.finished, "sneak: walking near it does not scare it")
	await _settle(player.actor)
	map.world.place_actor(player.actor, walked, _facing(walked, search.cell))
	await physics_frame
	var marker: TBw2DexNavMarker = search.marker
	var fled: Array[StringName] = []
	search.ended.connect(func(reason: StringName) -> void: fled.append(reason))
	map.world.force_step(player.actor, _facing(walked, search.cell), TMotion.RUN)
	search.step()
	check(fled == [TBw2DexNavSearch.FLED] and record.chain_of(species) == 0, "sneak: running within 3 cells scares it and the chain breaks (%s)" % str(fled))
	check(not is_instance_valid(marker) or marker.is_queued_for_deletion(), "sneak: its mark is gone")
	await _settle(player.actor)

	map.world.place_actor(player.actor, start, TDir.RIGHT)
	await _frames(2)
	record.record_battle(species)
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 2))
	if search != null:
		var lost: Array[StringName] = []
		search.ended.connect(func(reason: StringName) -> void: lost.append(reason))
		var far: Vector2i = _far_from(map, search.cell)
		map.world.place_actor(player.actor, far, TDir.DOWN)
		search.step()
		check(lost == [TBw2DexNavSearch.LOST] and record.chain_of(species) == 0, "lost: left behind, the search ends and the chain breaks (%s, %s)" % [str(lost), str(far)])
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	search = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 3))
	var first_marker: TBw2DexNavMarker = search.marker if search != null else null
	var again: TBw2DexNavSearch = TBw2DexNavSearch.begin(map, species, TBw2EncounterTable.GRASS, null, TBw2EncounterRandom.new(SEED + 4))
	check(search != null and search.finished and again != null and not again.finished and (not is_instance_valid(first_marker) or first_marker.is_queued_for_deletion()), "another search: the first ends and its mark goes")
	if again != null:
		again.finish(TBw2DexNavSearch.CANCELLED)
	check(TBw2DexNavSearch.begin(map, "Mewtwo", TBw2EncounterTable.GRASS) == null, "search: a species not in the section finds nothing")
	await _test_water(map, player)


func _test_water(map: TesseraMap, player: TesseraPlayer) -> void:
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	var names: PackedStringArray = TBw2DexNavScreen.species_of(table, TBw2DexNavSearch.kinds_of(TBw2EncounterTable.SURF))
	var shore: Vector2i = _shore_spot(map)
	if names.is_empty() or shore.x < 0:
		check(false, "water: the test map has water Pokémon and a shore")
		return
	map.world.place_actor(player.actor, shore, TDir.DOWN)
	player.actor.swimming = false
	var cells: Array[Vector2i] = TBw2DexNavSearch.cells_for(map, shore, TBw2EncounterTable.SURF, true)
	var all_shore: bool = not cells.is_empty()
	for one: Vector2i in cells:
		all_shore = all_shore and map.grid.is_water(one) and TBw2DexNavSearch.by_shore(map.grid, one)
	check(all_shore, "water: on foot, only water next to the shore (%d cells)" % cells.size())
	var search: TBw2DexNavSearch = TBw2DexNavSearch.begin(map, names[names.size() - 1], TBw2EncounterTable.SURF, null, TBw2EncounterRandom.new(SEED + 5))
	check(search != null and search.marker != null and search.marker.water and map.grid.is_water(search.cell), "water: %s hides in the water, bubbling" % names[names.size() - 1])
	if search == null:
		return
	var land: Vector2i = _land_beside(map, search.cell)
	map.world.place_actor(player.actor, land, _facing(land, search.cell))
	await physics_frame
	map.world.bump(player.actor, _facing(land, search.cell), 0)
	check(TBw2Encounters.is_busy(), "water: walking against it from the shore starts its battle")
	await _finish_battle()
	await _frames(4)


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


## The free walkable cell with the most hiding places of `TBw2EncounterTable.GRASS` around it.
func _grass_middle(map: TesseraMap) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_count: int = -1
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var one: Vector2i = Vector2i(x, y)
			if not map.grid.is_tall_grass(one) or map.grid.is_blocked(one) or map.world.actor_at(one) != null:
				continue
			var count: int = TBw2DexNavSearch.cells_for(map, one, TBw2EncounterTable.GRASS, true).size()
			if count > best_count:
				best_count = count
				best = one
	return best


## A land cell from which some water next to the shore is 4 to 6 cells away.
func _shore_spot(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var one: Vector2i = Vector2i(x, y)
			if map.grid.is_water(one) or map.grid.is_blocked(one) or map.world.actor_at(one) != null:
				continue
			if not TBw2DexNavSearch.cells_for(map, one, TBw2EncounterTable.SURF, true).is_empty():
				return one
	return Vector2i(-1, -1)


func _land_beside(map: TesseraMap, water: Vector2i) -> Vector2i:
	for dir: int in [TDir.UP, TDir.DOWN, TDir.LEFT, TDir.RIGHT]:
		var one: Vector2i = water + TDir.vector(dir)
		if map.grid.is_inside(one) and not map.grid.is_water(one) and not map.grid.is_blocked(one) and map.world.actor_at(one) == null:
			return one
	return water


func _far_from(map: TesseraMap, from: Vector2i) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var one: Vector2i = Vector2i(x, y)
			if _distance(one, from) > TBw2DexNavSearch.LOSE_DISTANCE and not map.grid.is_blocked(one) and not map.grid.is_water(one) and map.world.actor_at(one) == null:
				return one
	return from


## A free cell next to `target`.
func _beside(map: TesseraMap, target: Vector2i) -> Vector2i:
	for dir: int in [TDir.LEFT, TDir.RIGHT, TDir.UP, TDir.DOWN]:
		var one: Vector2i = target + TDir.vector(dir)
		if map.grid.is_inside(one) and not map.grid.is_blocked(one) and not map.grid.is_water(one) and map.world.actor_at(one) == null:
			return one
	return target


## A free cell 3 cells from `target` with a free cell one nearer, to step to.
func _approach(map: TesseraMap, target: Vector2i) -> Vector2i:
	for dir: int in [TDir.LEFT, TDir.RIGHT, TDir.UP, TDir.DOWN]:
		var at: Vector2i = target + TDir.vector(dir) * TBw2DexNavSearch.CLOSE_DISTANCE
		var nearer: Vector2i = at - TDir.vector(dir)
		var ok: bool = true
		for one: Vector2i in [at, nearer]:
			ok = ok and map.grid.is_inside(one) and not map.grid.is_blocked(one) and not map.grid.is_water(one) and map.world.actor_at(one) == null
		if ok:
			return at
	return target + Vector2i(TBw2DexNavSearch.CLOSE_DISTANCE, 0)


func _facing(from: Vector2i, to: Vector2i) -> int:
	var offset: Vector2i = to - from
	if absi(offset.x) >= absi(offset.y):
		return TDir.RIGHT if offset.x > 0 else TDir.LEFT
	return TDir.DOWN if offset.y > 0 else TDir.UP


func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
