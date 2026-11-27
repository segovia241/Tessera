extends TTest

const TEST_MAP: String = "res://app/modules/pokebw2/demo/maps/test_map.tscn"
const SEED: int = 0x1234


func run() -> void:
	time_limit = 240.0
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/settings.cfg")
	TGameBoot.ensure()
	TSave.new_game()
	TLocale.load_once()
	TranslationServer.set_locale("en")
	_test_art()
	_test_profiles()
	await _test_on_map()


func _test_art() -> void:
	check_eq(TBw2OverworldArt.file_name(TBw2OverworldArt.State.FLY, Vector2i(1, 1)), "fly_female_shiny.png", "art: a state's file names")
	check_eq(TBw2OverworldArt.file_name(TBw2OverworldArt.State.WALK, Vector2i(0, 0)), "normal.png", "art: walking uses the followers' names")
	var walking: String = TBw2OverworldArt.sheet_path("Pikachu", TBw2OverworldArt.State.WALK)
	check(walking.ends_with("pikachu/normal.png"), "art: Pikachu's walking sheet")
	check_eq(TBw2OverworldArt.sheet_path("Pikachu", TBw2OverworldArt.State.SWIM), walking, "art: a state without its own sheet walks")
	check(not TBw2OverworldArt.has_state("Pikachu", TBw2OverworldArt.State.FLY), "art: no flying sheet of its own")
	var pikachu: TPokemon = TPokemon.create("Pikachu", 5)
	var sheet: Texture2D = TBw2OverworldArt.texture(pikachu, TBw2OverworldArt.State.WALK)
	check(sheet != null and sheet.get_width() * 4 == sheet.get_height() * 3, "art: a character sheet of 3 by 4 frames")
	var nameless: String = ""
	for species: String in ["Poochyena", "Wurmple", "Lotad", "Zigzagoon", "Seedot", "Ralts", "Marill"]:
		if TBw2Followers.sheet_path(species).is_empty():
			nameless = species
			break
	if not nameless.is_empty():
		var from_icon: Texture2D = TBw2OverworldArt.texture(TPokemon.create(nameless, 5), TBw2OverworldArt.State.WALK)
		check(from_icon != null and from_icon.get_width() * 4 == from_icon.get_height() * 3, "art: %s, with no overworld sheet, walks as its menu icon" % nameless)


func _test_profiles() -> void:
	var L: Dictionary = {"walk": TBw2WildProfile.Locomotion.WALK, "fly": TBw2WildProfile.Locomotion.FLY, "swim": TBw2WildProfile.Locomotion.SWIM, "dive": TBw2WildProfile.Locomotion.DIVE, "float": TBw2WildProfile.Locomotion.FLOAT}
	TBw2WildProfile.file = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/none.json")
	TBw2WildProfile.load_file()
	check_eq(TBw2WildProfile.locomotion("Pidgey", false), L["fly"], "profile: a Flying type flies")
	check_eq(TBw2WildProfile.locomotion("Wingull", true), L["fly"], "profile: even out of water")
	check_eq(TBw2WildProfile.locomotion("Gastly", false), L["float"], "profile: Levitate floats")
	check_eq(TBw2WildProfile.locomotion("Magikarp", true), L["dive"], "profile: a fish dives")
	check_eq(TBw2WildProfile.locomotion("Marill", true), L["swim"], "profile: other water Pokémon swim")
	check_eq(TBw2WildProfile.locomotion("Poochyena", false), L["walk"], "profile: the rest walk")
	var file: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/profiles.json")
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify({"pidgey": {"locomotion": "walk"}, "poochyena": {"locomotion": "dive"}}))
	out.close()
	TBw2WildProfile.file = file
	TBw2WildProfile.load_file()
	check_eq(TBw2WildProfile.locomotion("Pidgey", false), L["walk"], "profile: the game's file sets one")
	check_eq(TBw2WildProfile.locomotion("Poochyena", false), L["walk"], "profile: a diver set on land walks")
	check_eq(TBw2WildProfile.locomotion("Poochyena", true), L["dive"], "profile: and dives on water")
	TBw2WildProfile.file = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/none.json")
	TBw2WildProfile.load_file()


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
	check(TBw2WildOverworld.of(map) == null, "classic: B2W2's default shows nobody")
	check(TBw2WildOverworld.allows_random(map), "classic: random encounters")
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_VISIBLE)
	var spawner: TBw2WildOverworld = TBw2WildOverworld.of(map)
	check(spawner != null, "visible: the flag brings the wild Pokémon in at once")
	check(not TBw2WildOverworld.allows_random(map), "visible: no random encounters")
	if spawner == null:
		return
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var start: Vector2i = _grass_row(map)
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	var before: Dictionary = TBw2Encounters.last
	for i: int in 20:
		await _step(map, player.actor, TDir.RIGHT if player.actor.cell.x == start.x else TDir.LEFT)
	check(TBw2Encounters.last == before and not TBw2Encounters.is_busy(), "visible: 20 steps in the grass start nothing")
	spawner.rng = TBw2EncounterRandom.new(SEED)
	var target: Vector2i = start + Vector2i(3, 0)
	var one: TBw2WildActor = spawner.spawn_at(target)
	check(one != null and one.pokemon != null and one.pokemon.species in ["Poochyena", "Wurmple", "Lotad", "Zigzagoon", "Ralts", "Seedot"], "spawn: one of the table's grass Pokémon (%s)" % (one.pokemon.species if one != null else "none"))
	check(one != null and one.sheet != null and one.locomotion == TBw2WildProfile.Locomotion.WALK, "spawn: walking, with its sheet")
	check(spawner.spawn_at(start + Vector2i(0, -40)) == null, "spawn: never off encounter ground")
	if one == null:
		return
	for i: int in 400:
		await physics_frame
	var cell: Vector2i = one.actor.cell
	check(absi(cell.x - target.x) <= TBw2WildController.HOME_RADIUS and absi(cell.y - target.y) <= TBw2WildController.HOME_RADIUS and map.grid.is_tall_grass(cell) or TBw2Encounters.has_encounters(map.grid.behavior_at(cell)), "wander: near where it came out, on its ground (%s)" % str(cell))
	var water: Vector2i = _water_row(map)
	var swimmer: TBw2WildActor = spawner.spawn_at(water) if water.x >= 0 else null
	check(swimmer != null and swimmer.locomotion == TBw2WildProfile.Locomotion.SWIM and swimmer.actor.swimming, "spawn: water gives a swimming Pokémon (%s)" % (swimmer.pokemon.species if swimmer != null else "none"))
	if swimmer != null:
		spawner.remove(swimmer)
	var diver: TBw2WildActor = spawner.add(TPokemon.create("Magikarp", 5), water, TBw2EncounterTable.SURF, TBw2WildProfile.Locomotion.DIVE) if water.x >= 0 else null
	await _frames(2)
	check(diver != null and not diver._sprite.visible and diver._shadow.visible, "dive: only its shadow shows under the water")
	if diver != null:
		spawner.remove(diver)
	var flier: TBw2WildActor = spawner.add(TPokemon.create("Pidgey", 5), start + Vector2i(2, 2), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.FLY)
	await _frames(2)
	check(flier != null and flier.lift_pixels() >= TBw2WildActor.FLY_HEIGHT - 2 and flier._shadow.visible and flier.z_index >= TBw2WildActor.FLY_Z, "fly: high above its shadow, over the treetops")
	var blocked: Vector2i = Vector2i(-1, -1)
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			if map.grid.is_blocked(Vector2i(x, y)):
				blocked = Vector2i(x, y)
				break
		if blocked.x >= 0:
			break
	check(TBw2WildProfile.fits(TBw2WildProfile.Locomotion.FLY, map.grid, blocked) and not TBw2WildProfile.fits(TBw2WildProfile.Locomotion.WALK, map.grid, blocked), "fly: over trees and walls, where walkers cannot")
	check(TBw2WildProfile.fits(TBw2WildProfile.Locomotion.FLOAT, map.grid, water) and not TBw2WildProfile.fits(TBw2WildProfile.Locomotion.WALK, map.grid, water), "float: over water too")
	var start_cell: Vector2i = flier.actor.cell if flier != null else Vector2i.ZERO
	for i: int in 400:
		await physics_frame
	check(flier != null and is_instance_valid(flier) and flier.actor.cell != start_cell, "fly: it moves around")
	if flier != null and is_instance_valid(flier):
		spawner.remove(flier)
	var placed: Vector2i = one.actor.cell + Vector2i(-1, 0)
	if map.grid.is_blocked(placed) or map.world.actor_at(placed) != null:
		placed = one.actor.cell + Vector2i(1, 0)
	(one.actor.controller as TBw2WildController).paused = true
	map.world.place_actor(player.actor, placed, TDir.RIGHT if placed.x < one.actor.cell.x else TDir.LEFT)
	var species: String = one.pokemon.species
	spawner._on_bumped(player.actor, player.actor.facing, 0)
	check(TBw2Encounters.is_busy() and not spawner.wild.has(one), "touch: walking into it starts its battle and it leaves the map")
	var battle_species: String = ""
	var waited: int = 0
	while TBw2Encounters.is_busy() and waited < 3600:
		var battle: TBw2WildBattle = TBw2WildBattle.active
		if battle != null and battle.scene != null:
			if battle_species.is_empty() and not battle.wild.is_empty():
				battle_species = battle.wild[0].species
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.run_button.pressed.emit()
		await physics_frame
		waited += 1
	check_eq(battle_species, species, "touch: the battle is against that very Pokémon")
	check(not TBw2Encounters.is_busy(), "touch: the battle ends")
	for i: int in TBw2WildOverworld.SPAWN_TICKS * 8:
		await physics_frame
	check(spawner.wild.size() >= 1 and spawner.wild.size() <= TBw2WildOverworld.MAX_OUT, "spawn: they keep coming out on their own, up to the limit (%d)" % spawner.wild.size())
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_CLASSIC)
	await _frames(2)
	check(TBw2WildOverworld.of(map) == null or not is_instance_valid(TBw2WildOverworld.of(map)), "classic: back to Classic takes them away")


func _step(map: TesseraMap, actor: TActor, dir: int) -> void:
	var waited: int = 0
	while (actor.is_moving() or TBw2Encounters.is_busy()) and waited < 600:
		await physics_frame
		waited += 1
	map.world.force_step(actor, dir, TMotion.WALK)
	await physics_frame
	waited = 0
	while actor.is_moving() and waited < 60:
		await physics_frame
		waited += 1


func _grass_row(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x - 3):
			var ok: bool = true
			for dx: int in 4:
				var cell: Vector2i = Vector2i(x + dx, y)
				ok = ok and map.grid.is_tall_grass(cell) and not map.grid.is_blocked(cell) and map.world.actor_at(cell) == null
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _water_row(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y, map.grid.rect.end.y):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if map.grid.is_water(cell) and not map.grid.is_blocked(cell) and map.world.actor_at(cell) == null:
				return cell
	return Vector2i(-1, -1)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
