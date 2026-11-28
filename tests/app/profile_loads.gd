extends SceneTree
## In a project made from the Pokémon template: how long the game takes to load a map (first time
## and again), to open the party, the summary, the bag, the storage and the start menu, and to cross
## into a connected map. Prints PROFILE lines in milliseconds.
## godot --path <project> --resolution 1280x720 -s res://tools/profile_loads.gd

var _frame_ms: Array[float] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var t: int = Time.get_ticks_usec()
	TGameBoot.ensure()
	_print("boot", t)
	TSave.new_game()
	TParty.current().clear()
	for species: String in ["Tepig", "Pikachu", "Snivy", "Oshawott", "Lillipup", "Eevee"]:
		TParty.current().add(TPokemon.create(species, 12))
	for map: String in ["res://maps/littleroot_town.tscn", "res://maps/route_101.tscn", "res://maps/oldale_town.tscn", "res://maps/littleroot_town.tscn"]:
		t = Time.get_ticks_usec()
		var packed: PackedScene = load(map) as PackedScene
		_print("load " + map.get_file(), t)
		t = Time.get_ticks_usec()
		change_scene_to_packed(packed)
		await process_frame
		await process_frame
		_print("enter " + map.get_file(), t)
		await _settle()
	for id: StringName in [&"start_menu", &"party", &"summary", &"bag", &"box", &"party", &"summary"]:
		TGameScreens.close_all()
		await _settle()
		t = Time.get_ticks_usec()
		var args: Dictionary = {"pokemon": TParty.current().members.duplicate(), "index": 0} if id == &"summary" else {}
		var screen: TGameScreen = TGameScreens.open(self, id, args)
		_print("open %s (call)" % id, t)
		await process_frame
		_print("open %s (first frame)" % id, t)
		await _settle()
		if screen == null:
			print("PROFILE no screen ", id)
	TGameScreens.close_all()
	await _settle()
	var map: TesseraMap = current_scene as TesseraMap
	var player: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(player.actor, Vector2i(10, 1), TDir.UP)
	await _settle()
	Input.action_press(TPad.action(TPad.DPAD_UP))
	_frame_ms.clear()
	var last: int = Time.get_ticks_usec()
	for i: int in 90:
		await process_frame
		var now: int = Time.get_ticks_usec()
		_frame_ms.append((now - last) / 1000.0)
		last = now
	Input.action_release(TPad.action(TPad.DPAD_UP))
	_frame_ms.sort()
	print("PROFILE crossing frames: worst %.1f ms, 2nd %.1f, median %.1f, now in %s" % [_frame_ms[-1], _frame_ms[-2], _frame_ms[_frame_ms.size() / 2], (current_scene as TesseraMap).scene_path().get_file()])
	quit()


func _settle() -> void:
	for i: int in 20:
		await process_frame


func _print(what: String, since: int) -> void:
	print("PROFILE %-40s %8.1f ms" % [what, (Time.get_ticks_usec() - since) / 1000.0])
