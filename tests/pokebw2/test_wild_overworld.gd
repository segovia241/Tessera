extends TTest

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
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
	await _test_behaviors()


func _test_art() -> void:
	check_eq(TBw2OverworldArt.file_name(TBw2OverworldArt.State.FLY, Vector2i(1, 1)), "fly_female_shiny.png", "art: a state's file names")
	check_eq(TBw2OverworldArt.file_name(TBw2OverworldArt.State.SURF, Vector2i(0, 0)), "surf.png", "art: the surfing sheet")
	check_eq(TBw2OverworldArt.file_name(TBw2OverworldArt.State.WALK, Vector2i(0, 0)), "normal.png", "art: walking uses the followers' names")
	var walking: String = TBw2OverworldArt.sheet_path("Pikachu", TBw2OverworldArt.State.WALK)
	check(walking.ends_with("pikachu/normal.png"), "art: Pikachu's walking sheet")
	check_eq(TBw2OverworldArt.sheet_path("Pikachu", TBw2OverworldArt.State.SURF), walking, "art: a state without its own sheet walks")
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
		var from_icon: Texture2D = TBw2OverworldArt.icon_sheet("Pikachu")
		check(from_icon != null and from_icon.get_width() * 4 == from_icon.get_height() * 3, "art: a species with no overworld sheet walks as its menu icon (Pikachu's icon made a sheet)")
		check(TBw2OverworldArt.texture(TPokemon.create(nameless, 5), TBw2OverworldArt.State.WALK) == null, "art: %s, with neither (only test species ship art), has none" % nameless)


func _test_profiles() -> void:
	var L: Dictionary = {"walk": TBw2WildProfile.Locomotion.WALK, "fly": TBw2WildProfile.Locomotion.FLY, "surf": TBw2WildProfile.Locomotion.SURF, "float": TBw2WildProfile.Locomotion.FLOAT}
	TBw2WildProfile.file = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/none.json")
	TBw2WildProfile.load_file()
	check_eq(TBw2WildProfile.locomotion("Pidgey", false), L["fly"], "profile: a Flying type flies")
	check_eq(TBw2WildProfile.locomotion("Wingull", false), L["fly"], "profile: on land too")
	check_eq(TBw2WildProfile.locomotion("Wingull", true), L["surf"], "profile: out on water even a Flying type is in the water")
	check_eq(TBw2WildProfile.locomotion("Gastly", true), L["surf"], "profile: and a Levitate one")
	check_eq(TBw2WildProfile.locomotion("Gastly", false), L["float"], "profile: Levitate floats")
	check_eq(TBw2WildProfile.locomotion("Magikarp", true), L["surf"], "profile: out on water, a Pokémon surfs")
	check_eq(TBw2WildProfile.locomotion("Marill", true), L["surf"], "profile: any of them")
	check_eq(TBw2WildProfile.locomotion("Poochyena", false), L["walk"], "profile: the rest walk")
	var file: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/profiles.json")
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	out.store_string(JSON.stringify({"pidgey": {"locomotion": "walk"}, "poochyena": {"locomotion": "surf"}}))
	out.close()
	TBw2WildProfile.file = file
	TBw2WildProfile.load_file()
	check_eq(TBw2WildProfile.locomotion("Pidgey", false), L["walk"], "profile: the game's file sets one")
	check_eq(TBw2WildProfile.locomotion("Poochyena", false), L["walk"], "profile: a surfer set on land walks")
	check_eq(TBw2WildProfile.locomotion("Poochyena", true), L["surf"], "profile: and surfs on water")
	TBw2WildProfile.file = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/none.json")
	TBw2WildProfile.load_file()
	var B: Dictionary = {"ignore": TBw2WildProfile.Behavior.IGNORE, "flee": TBw2WildProfile.Behavior.FLEE, "approach": TBw2WildProfile.Behavior.APPROACH, "aggressive": TBw2WildProfile.Behavior.AGGRESSIVE}
	check_eq(TBw2WildProfile.behavior("Starly"), B["flee"], "behavior: small and fast flees")
	check_eq(TBw2WildProfile.behavior("Gible"), B["aggressive"], "behavior: a Dragon charges")
	check_eq(TBw2WildProfile.behavior("Eevee"), B["approach"], "behavior: a small Field Pokémon comes closer")
	check_eq(TBw2WildProfile.behavior("Bulbasaur"), B["ignore"], "behavior: the rest ignore you")
	check(TBw2WildProfile.sleeps_at_night("Pidgey") and not TBw2WildProfile.sleeps_at_night("Gastly") and not TBw2WildProfile.sleeps_at_night("Poochyena"), "sleep: Ghost and Dark types stay awake at night")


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
	spawner.night_override = false
	var calm: Dictionary = {}
	for species: String in ["poochyena", "wurmple", "lotad", "zigzagoon", "ralts", "seedot", "marill", "pidgey", "magikarp"]:
		calm[species] = {"behavior": "ignore"}
	var calm_file: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/calm.json")
	var out: FileAccess = FileAccess.open(calm_file, FileAccess.WRITE)
	out.store_string(JSON.stringify(calm))
	out.close()
	TBw2WildProfile.file = calm_file
	TBw2WildProfile.load_file()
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
	check(one != null and one.locomotion == TBw2WildProfile.Locomotion.WALK, "spawn: walking")
	var drawn: TBw2WildActor = spawner.add(TPokemon.create("Pikachu", 5), start + Vector2i(-2, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	check(drawn != null and drawn.sheet != null, "spawn: with its sheet (Pikachu, one of the test species that ship art)")
	if drawn != null:
		spawner.remove(drawn)
	check(spawner.spawn_at(start + Vector2i(0, -40)) == null, "spawn: never off encounter ground")
	if one == null:
		return
	for i: int in 400:
		await physics_frame
	var cell: Vector2i = one.actor.cell
	check(absi(cell.x - target.x) <= TBw2WildController.HOME_RADIUS and absi(cell.y - target.y) <= TBw2WildController.HOME_RADIUS and map.grid.is_tall_grass(cell) or TBw2Encounters.has_encounters(map.grid.behavior_at(cell)), "wander: near where it came out, on its ground (%s)" % str(cell))
	var water: Vector2i = _water_row(map)
	var swimmer: TBw2WildActor = spawner.spawn_at(water) if water.x >= 0 else null
	check(swimmer != null and swimmer.locomotion == TBw2WildProfile.Locomotion.SURF and swimmer.actor.swimming and not swimmer._riding, "spawn: water gives a surfing Pokémon, without a Surf mount (%s)" % (swimmer.pokemon.species if swimmer != null else "none"))
	if swimmer != null:
		spawner.remove(swimmer)
	var surfer: TBw2WildActor = spawner.add(TPokemon.create("Oshawott", 5), water, TBw2EncounterTable.SURF, TBw2WildProfile.Locomotion.SURF) if water.x >= 0 else null
	await _frames(2)
	check(surfer != null and surfer.state == TBw2OverworldArt.State.SURF and surfer._sprite.visible and not surfer._mount.visible, "surf: itself on the water with its surf sheet, no mount")
	var in_water: ShaderMaterial = surfer._sprite.material as ShaderMaterial if surfer != null else null
	check(in_water != null and in_water.shader == TBw2WildActor.IN_WATER_SHADER and float(in_water.get_shader_parameter(&"waterline")) < float(in_water.get_shader_parameter(&"frame_height")),
		"surf: in the water, the rows under the waterline not drawn")
	check(surfer != null and not surfer.shadow and not surfer._shadow.visible and surfer._ring != null and surfer._ring.visible, "surf: no shadow, rings of ripples around it")
	var water_view: TWaterView = TWaterView.of(map.scene_file_path)
	check(surfer != null and (water_view == null or water_view.surf_shadow_of(surfer) == null), "surf: no dark blob of the Surf mount under it either")
	check(TBw2WaterRing.ellipse(4.0, 1.0).has(Vector2i(4, 0)) and TBw2WaterRing.ellipse(4.0, 1.0).has(Vector2i(0, 1)), "surf: the ripples are an ellipse of whole pixels")
	if surfer != null:
		spawner.remove(surfer)
	var flier: TBw2WildActor = spawner.add(TPokemon.create("Pikachu", 5), start + Vector2i(2, 2), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.FLY)
	await _frames(2)
	check(flier != null and flier.lift_pixels() >= TBw2WildActor.FLY_HEIGHT - 2 and flier._shadow.visible and flier.z_index >= TBw2WildActor.FLY_Z, "fly: high above its shadow, over the treetops")
	check(flier != null and flier._sprite.material == null and (flier._ring == null or not flier._ring.visible), "fly: drawn as it is, not cut by water")
	var beats: Dictionary[int, bool] = {}
	for i: int in 120:
		if flier != null and not flier.actor.is_moving():
			beats[flier._step_column()] = true
		await _frames(1)
	check(flier != null and flier.flap_ticks > 0 and beats.size() >= 3, "fly: its wings keep beating while it stands (columns %s)" % [beats.keys()])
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


func _test_behaviors() -> void:
	var map: TesseraMap = current_scene as TesseraMap
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_VISIBLE)
	await _frames(2)
	var spawner: TBw2WildOverworld = TBw2WildOverworld.of(map)
	if spawner == null:
		check(false, "behaviors: the spawner")
		return
	spawner.clear()
	spawner.night_override = false
	TBw2WildProfile.file = OS.get_environment("HOME").path_join(".cache/tessera_tests/wild_overworld/none.json")
	TBw2WildProfile.load_file()
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var start: Vector2i = _grass_row(map)
	var open: Vector2i = _open_row(map)
	map.world.place_actor(player.actor, open, TDir.LEFT)
	var eevee: TBw2WildActor = spawner.add(TPokemon.create("Eevee", 5), open + Vector2i(3, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	var controller: TBw2WildController = eevee.actor.controller as TBw2WildController
	map.world.face(eevee.actor, TDir.LEFT)
	check(controller.notices(map.world, eevee.actor, player.actor), "sight: it sees the player 3 cells ahead")
	map.world.face(eevee.actor, TDir.RIGHT)
	check(not controller.notices(map.world, eevee.actor, player.actor), "sight: not behind it")
	player.actor.motion = TMotion.RUN
	player.actor.motion_frame = 0
	check(controller.notices(map.world, eevee.actor, player.actor) == (player.actor.is_moving()), "noise: running is heard around")
	player.actor.motion = -1
	var steering: TPlayerController = player.actor.controller as TPlayerController
	map.world.face(eevee.actor, TDir.LEFT)
	steering.set_input(TDir.NONE, false, true)
	check(not controller.notices(map.world, eevee.actor, player.actor), "sneak: holding the sneak button, it does not see you ahead")
	steering.set_input(TDir.NONE, true, true)
	check(controller.notices(map.world, eevee.actor, player.actor), "sneak: running wins over sneaking")
	steering.set_input(TDir.NONE, false, false)
	spawner.remove(eevee)
	var in_grass: Vector2i = start
	map.world.place_actor(player.actor, in_grass, TDir.RIGHT)
	var watcher: TBw2WildActor = spawner.add(TPokemon.create("Eevee", 5), in_grass + Vector2i(3, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	map.world.face(watcher.actor, TDir.LEFT)
	check(not (watcher.actor.controller as TBw2WildController).notices(map.world, watcher.actor, player.actor), "stealth: walking in tall grass, it does not see you 3 cells away")
	spawner.remove(watcher)
	map.world.place_actor(player.actor, open, TDir.RIGHT)
	var puffs_before: int = map.find_children("*", "TBw2WildPuff", true, false).size()
	var starly: TBw2WildActor = spawner.add(TPokemon.create("Starly", 5), open + Vector2i(3, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	check(map.find_children("*", "TBw2WildPuff", true, false).size() > puffs_before, "puff: it comes out in a little cloud")
	map.world.face(starly.actor, TDir.LEFT)
	var fled: bool = false
	var marked: bool = false
	var starly_control: TBw2WildController = starly.actor.controller as TBw2WildController
	var start_cell: Vector2i = starly.actor.cell
	for i: int in 400:
		await physics_frame
		if is_instance_valid(starly) and not starly.find_children("*", "TBw2WildEmote", false, false).is_empty():
			marked = true
		if starly_control.mode == TBw2WildController.Mode.FLEE:
			fled = true
		if fled and starly_control.mode == TBw2WildController.Mode.WANDER:
			break
	check(marked, "flee: a worried balloon when it notices you")
	var moved: int = absi(starly.actor.cell.x - start_cell.x) + absi(starly.actor.cell.y - start_cell.y)
	check(fled and spawner.wild.has(starly) and starly_control.mode == TBw2WildController.Mode.WANDER and moved <= TBw2WildController.FLEE_DISTANCE + 1, "flee: it walks a few cells away (%d) and stays to be caught" % moved)
	map.world.face(starly.actor, _toward_dir(starly.actor.cell, player.actor.cell))
	var again: bool = false
	for i: int in 120:
		await physics_frame
		if starly_control.mode == TBw2WildController.Mode.FLEE:
			again = true
	check(not again, "flee: once calm it does not react again at once (no balloon loop)")
	starly.show_emote(TBw2WildEmote.Kind.WORRIED)
	starly.show_emote(TBw2WildEmote.Kind.WORRIED)
	await process_frame
	var balloons: int = 0
	for emote: Node in starly.find_children("*", "TBw2WildEmote", false, false):
		if not emote.is_queued_for_deletion() and (emote as TBw2WildEmote).kind == TBw2WildEmote.Kind.WORRIED:
			balloons += 1
	check_eq(balloons, 1, "balloons: a new one takes the place of the one showing, never two stacked")
	spawner.remove(starly)
	var gible: TBw2WildActor = spawner.add(TPokemon.create("Gible", 5), open + Vector2i(4, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	map.world.face(gible.actor, TDir.LEFT)
	var charged: bool = false
	for i: int in 400:
		await physics_frame
		if TBw2Encounters.is_busy():
			charged = true
			break
	check(charged, "charge: an aggressive one runs at you and the battle starts")
	await _finish_battle()
	var sleeper: TBw2WildActor = spawner.add(TPokemon.create("Bulbasaur", 5), open + Vector2i(3, 0), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	(sleeper.actor.controller as TBw2WildController).fall_asleep()
	var asleep_at: Vector2i = sleeper.actor.cell
	for i: int in 300:
		await physics_frame
	check(sleeper.is_asleep() and sleeper.actor.cell == asleep_at, "sleep: \"…\" over it and it stays put")
	spawner.remove(sleeper, true)
	var shiny: TPokemon = TPokemon.create("Poochyena", 5)
	shiny.shiny = true
	var sparkler: TBw2WildActor = spawner.add(shiny, open + Vector2i(3, 2), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
	await _frames(3)
	var sparkles: int = 0
	for child: Node in sparkler.find_children("*", "TBw2WildEmote", false, false):
		if (child as TBw2WildEmote).kind == TBw2WildEmote.Kind.SPARKLE:
			sparkles += 1
	check(sparkles >= 1, "shiny: it sparkles")
	spawner.remove(sparkler)
	spawner.night_override = true
	spawner.rng = TBw2EncounterRandom.new(3)
	var slept: int = 0
	for i: int in 10:
		var one: TBw2WildActor = spawner.add(TPokemon.create("Bulbasaur", 5), open + Vector2i(2 + i % 4, 2 + i / 4), TBw2EncounterTable.GRASS, TBw2WildProfile.Locomotion.WALK)
		if one != null:
			if one.is_asleep():
				slept += 1
			spawner.remove(one)
	check(slept >= 3 and slept <= 9, "sleep: at night most are found asleep (%d of 10)" % slept)
	spawner.night_override = false
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_MIXED)
	await _frames(2)
	spawner = TBw2WildOverworld.of(map)
	check(not TBw2WildOverworld.allows_random(map, TBehavior.TALL_GRASS) and TBw2WildOverworld.allows_random(map, TBehavior.WATER), "mixed: no random encounters in grass, still in water")
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	var rustle: TBw2WildRustle = spawner.rustle_at(start + Vector2i(1, 0))
	check(rustle != null and rustle.pokemon != null, "mixed: the grass rustles with a Pokémon hidden in it (%s)" % (rustle.pokemon.species if rustle != null else "none"))
	if rustle != null:
		var hidden: String = rustle.pokemon.species
		await _step(map, player.actor, TDir.RIGHT)
		check(TBw2Encounters.is_busy() and spawner.rustle_on(start + Vector2i(1, 0)) == null, "mixed: stepping into it meets the Pokémon hidden there")
		var met: String = await _finish_battle()
		check_eq(met, hidden, "mixed: the very Pokémon that was hidden")
	TGameFlags.set_value(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_CLASSIC)
	await _frames(2)


## Ends the running battle by running from it; returns the wild species it was against.
func _finish_battle() -> String:
	var species: String = ""
	var waited: int = 0
	while TBw2Encounters.is_busy() and waited < 3600:
		var battle: TBw2WildBattle = TBw2WildBattle.active
		if battle != null and battle.scene != null:
			if species.is_empty() and not battle.wild.is_empty():
				species = battle.wild[0].species
			battle.interactive = false
			battle.scene.presenter.speed = 0.0
			if battle.scene.command_menu.visible:
				battle.scene.command_menu.run_button.pressed.emit()
		await physics_frame
		waited += 1
	return species


## A row of 6 open cells (no grass, no water, nothing in the way) for the behavior tests.
func _open_row(map: TesseraMap) -> Vector2i:
	for y: int in range(map.grid.rect.position.y + 2, map.grid.rect.end.y - 4):
		for x: int in range(map.grid.rect.position.x, map.grid.rect.end.x - 6):
			var ok: bool = true
			for dy: int in 4:
				for dx: int in 7:
					var cell: Vector2i = Vector2i(x + dx, y + dy)
					ok = ok and not map.grid.is_blocked(cell) and not map.grid.is_water(cell) and not map.grid.is_tall_grass(cell) and map.world.actor_at(cell) == null
			if ok:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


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


func _toward_dir(from: Vector2i, to: Vector2i) -> int:
	var offset: Vector2i = to - from
	if absi(offset.x) >= absi(offset.y):
		return TDir.RIGHT if offset.x > 0 else TDir.LEFT
	return TDir.DOWN if offset.y > 0 else TDir.UP
