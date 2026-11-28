extends SceneTree
## Wild encounters on the test map, saved as PNGs (needs a display):
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_encounters.gd -- <output folder>
## `grass_walk.png` (Nate walking in the tall grass), `grass_flash.png`, `grass_effect.png`,
## `grass_effect_late.png` and `grass_covered.png` (the grass transition: a flash, the capture zooming
## and turning, the white fade), `water_ripple.png`, `water_ripple_late.png` (surfing on the pond:
## the ripple), `dark_grass_effect.png`, `cave_effect.png` (the other two effects, from the debug
## samples), `debug_encounters.png` and `debug_table.png` (the debug menu's Wild encounters and the
## table with the chance of each slot).

const TEST_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/encounters")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	var party: TParty = TParty.current()
	party.clear()
	var lead: TPokemon = TPokemon.create("Pikachu", 20)
	lead.learn_move("surf", 0)
	party.add(lead)
	TBw2Followers.set_count(0)
	change_scene_to_file(TEST_MAP)
	await _physics(40)
	TGameScreens.close_all()
	var map: TesseraMap = current_scene as TesseraMap
	var player: TesseraPlayer = TBw2Encounters.local_player(map)
	var start: Vector2i = _row(map, false)
	map.world.place_actor(player.actor, start, TDir.RIGHT)
	TBw2Encounters.reset(map)
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, true)
	await _physics(60)
	for i: int in 2:
		map.world.force_step(player.actor, TDir.RIGHT, TMotion.WALK)
		await _until(func() -> bool: return not player.actor.is_moving())
	map.world.force_step(player.actor, TDir.RIGHT, TMotion.WALK)
	await _physics(6)
	await _shot("grass_walk")
	await _until(func() -> bool: return not player.actor.is_moving())
	TGameFlags.set_value(TBw2Flags.NO_ENCOUNTERS, false)
	TBw2Encounters.force(map)
	await _transition_shots(["grass_flash", "grass_effect", "grass_effect_late", "grass_covered"], [6, 26, 20, 10])
	await _until(func() -> bool: return not TBw2Encounters.is_busy())
	await _physics(20)
	var water: Vector2i = _row(map, true)
	map.world.place_actor(player.actor, water, TDir.RIGHT)
	player.actor.swimming = true
	player.set_surfing(true)
	await _physics(30)
	TBw2Encounters.force(map)
	await _transition_shots(["water_ripple", "water_ripple_late"], [45, 40])
	await _until(func() -> bool: return not TBw2Encounters.is_busy())
	await _physics(20)
	for sample: Array in [["dark_grass_effect", TBw2EncounterTransition.Effect.DARK_GRASS], ["cave_effect", TBw2EncounterTransition.Effect.CAVE]]:
		var transition: TBw2EncounterTransition = TBw2EncounterTransition.start(self, sample[1])
		transition.covered.connect(transition.release)
		await _physics(54)
		await _shot(String(sample[0]))
		await _until(func() -> bool: return TBw2EncounterTransition.current() == null)
	TDebugMenu.open(self)
	await _physics(5)
	var entry: TDebugMenu.Entry = TDebugMenu.entry(TBw2EncounterDebug.ENTRY)
	TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: entry})
	await _physics(5)
	await _shot("debug_encounters")
	for child: TDebugMenu.Entry in entry.children():
		if child.title_key == "DEBUG_BW2_ENC_TABLE":
			TGameScreens.open(self, TDebugMenu.SCREEN_ID, {TDebugMenu.ARG_MENU: child})
	await _physics(5)
	await _shot("debug_table")
	TGameScreens.close_all()
	DirAccess.remove_absolute(TSettings.user_path)
	quit()


func _transition_shots(names: Array, waits: Array) -> void:
	for i: int in names.size():
		await _physics(int(waits[i]))
		await _shot(String(names[i]))


func _row(map: TesseraMap, water: bool) -> Vector2i:
	var g: TMapGrid = map.grid
	for y: int in range(g.rect.position.y, g.rect.end.y):
		for x: int in range(g.rect.position.x, g.rect.end.x - 4):
			var ok: bool = true
			for dx: int in 4:
				var c: Vector2i = Vector2i(x + dx, y)
				ok = ok and not g.is_blocked(c) and (g.is_water(c) if water else g.is_tall_grass(c)) and map.world.actor_at(c) == null
			if ok:
				return Vector2i(x, y)
	return Vector2i.ZERO


func _until(done: Callable, limit: int = 600) -> void:
	for i: int in limit:
		if done.call():
			return
		await physics_frame


func _physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await _frames(1)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	print("shot ", shot_name)
