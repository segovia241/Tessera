extends TTest
## `TBw2Preload`: a species and the moves it knows at its level loaded on loader threads before they
## are needed; nothing loaded while it is off; a map's wild Pokémon and the party loaded when the
## map is asked for (`for_map`, which `TBw2Encounters` calls on arrival).

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"


func run() -> void:
	TGameBoot.ensure()
	var path: String = BattleDex.entry_path("species", "garchomp")
	check(not ResourceLoader.has_cached(path), "Garchomp is not loaded yet")
	TBw2Preload.enabled = false
	TBw2Preload.species([["Dragonite", 50]])
	check(TBw2Preload.is_idle() and not ResourceLoader.has_cached(BattleDex.entry_path("species", "dragonite")), "off, nothing is loaded")
	TBw2Preload.enabled = true
	TBw2Preload.species([["Garchomp", 50]])
	check(not TBw2Preload.is_idle(), "on, it loads in the background")
	await _until_idle()
	check(ResourceLoader.has_cached(path), "Garchomp loaded")
	var missing: PackedStringArray = PackedStringArray()
	for move: String in TPokemon.level_up_moves(BattleDex.get_species("garchomp"), 50):
		if not ResourceLoader.has_cached(BattleDex.entry_path("moves", move)):
			missing.append(move)
	check(missing.is_empty(), "and the moves it knows at level 50 (missing %s)" % [missing])
	TSave.new_game()
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Snorlax", 30))
	change_scene_to_file(TEST_MAP)
	for i: int in 20:
		await process_frame
	var map: TesseraMap = current_scene as TesseraMap
	check(map != null, "the test map loads")
	if map == null:
		return
	TBw2Preload.for_map(map)
	await _until_idle()
	var wild: PackedStringArray = PackedStringArray()
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	if table != null:
		for slot: TBw2EncounterSlot in table.grass + table.surf:
			if not ResourceLoader.has_cached(BattleDex.entry_path("species", BattleUtils.to_id(slot.species))):
				wild.append(slot.species)
	check(table != null and wild.is_empty(), "the map's wild Pokémon loaded (missing %s)" % [wild])
	check(ResourceLoader.has_cached(BattleDex.entry_path("species", "snorlax")), "and the party's")
	TBw2Preload.release()


func _until_idle() -> void:
	for i: int in 600:
		if TBw2Preload.is_idle():
			return
		await process_frame
