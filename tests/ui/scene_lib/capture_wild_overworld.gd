extends SceneTree
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_wild_overworld.gd -- <output folder>

const MAP: String = "res://app/modules/pokebw2/demo/maps/test_map.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	TGameBoot.ensure()
	TSave.new_game()
	change_scene_to_file(MAP)
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	var map: TesseraMap = current_scene as TesseraMap
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Bulbasaur", 30))
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_VISIBLE)
	var spawner: TBw2WildOverworld = TBw2WildOverworld.of(map)
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var grass: Array[Vector2i] = []
	var water: Array[Vector2i] = []
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if map.grid.is_blocked(cell):
				continue
			if map.grid.is_tall_grass(cell):
				grass.append(cell)
			elif map.grid.is_water(cell):
				water.append(cell)
	var center: Vector2i = grass[grass.size() / 2]
	map.world.place_actor(player.actor, center + Vector2i(0, -2) if not map.grid.is_blocked(center + Vector2i(0, -2)) else center, TDir.DOWN)
	spawner.rng = TBw2EncounterRandom.new(7)
	var made: int = 0
	for cell: Vector2i in grass:
		if made >= 4:
			break
		if absi(cell.x - center.x) + absi(cell.y - center.y) in [2, 3, 4] and (cell.x + cell.y) % 3 == 0:
			if spawner.spawn_at(cell) != null:
				made += 1
	if not water.is_empty():
		spawner.spawn_at(water[water.size() / 2])
	for i: int in 90:
		await physics_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join("01_visible.png"))
	var lines: PackedStringArray = PackedStringArray()
	for one: TBw2WildActor in spawner.wild:
		lines.append("%s Lv%d shiny=%s state=%d sheet=%s" % [one.pokemon.species, one.pokemon.level, one.pokemon.shiny, one.state, TBw2OverworldArt.sheet_path(one.pokemon.species, one.state)])
	print("WILD\n" + "\n".join(lines))
	if not water.is_empty():
		map.world.place_actor(player.actor, water[water.size() / 2] + Vector2i(0, 3), TDir.UP)
		for i: int in 20:
			await physics_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(out_dir.path_join("02_water.png"))
	spawner.clear()
	var pond: Vector2i = water[water.size() / 2] if not water.is_empty() else center
	var stand: Vector2i = pond
	while map.grid.is_water(stand) or map.grid.is_blocked(stand):
		stand += Vector2i(0, 1)
	stand += Vector2i(-2, 1)
	map.world.place_actor(player.actor, stand, TDir.RIGHT)
	var trees: Vector2i = Vector2i(-1, -1)
	for dx: int in range(2, 12):
		if map.grid.is_blocked(pond + Vector2i(dx, 0)):
			trees = pond + Vector2i(dx + 1, -1)
			break
	spawner.add(TPokemon.create("Marill", 8), pond + Vector2i(-1, 0), TBw2EncounterTable.SURF, TBw2WildProfile.Locomotion.SWIM)
	spawner.add(TPokemon.create("Magikarp", 8), pond + Vector2i(1, 1), TBw2EncounterTable.SURF, TBw2WildProfile.Locomotion.DIVE)
	spawner.add(TPokemon.create("Pidgey", 6), trees if trees.x >= 0 else stand + Vector2i(3, -3), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.FLY)
	spawner.add(TPokemon.create("Gastly", 6), stand + Vector2i(2, 1), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.FLOAT)
	spawner.add(TPokemon.create("Poochyena", 6), stand + Vector2i(-2, 1), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	for one: TBw2WildActor in spawner.wild:
		(one.actor.controller as TBw2WildController).paused = true
	for i: int in 20:
		await physics_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join("03_locomotion.png"))
	quit()
