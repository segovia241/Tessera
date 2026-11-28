extends SceneTree
## In a project made from the Pokémon template: Route 101 with every wild Pokémon out on the map
## (Visible mode); prints the frames around each Pokémon coming out and the worst frames overall.
## godot --path <project> --resolution 1280x720 -s res://tools/profile_wild.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Tepig", 12))
	TScript.set_var(TBw2WildOverworld.FLAG, TBw2WildOverworld.MODE_VISIBLE)
	TMapTravel.connection = {"map": "res://maps/route_101.tscn", "cell": Vector2i(10, 10), "facing": TDir.DOWN}
	change_scene_to_file("res://maps/route_101.tscn")
	for i: int in 30:
		await process_frame
	var map: TesseraMap = current_scene as TesseraMap
	var times: Array[float] = []
	var spawn_frames: Array[int] = []
	var last_count: int = 0
	var last: int = Time.get_ticks_usec()
	for i: int in 60 * 70:
		await process_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		var count: int = map.find_children("*", "TBw2WildActor", true, false).size()
		if count > last_count:
			spawn_frames.append(i)
		if times[-1] > 20.0:
			print("WILD long frame %d (%.1f ms): actors %d (was %d), orphans %d, objects %d" % [i, times[-1], count, last_count, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
		last_count = count
	for f: int in spawn_frames:
		var around: PackedStringArray = PackedStringArray()
		for k: int in range(maxi(0, f - 2), mini(times.size(), f + 3)):
			around.append("%.1f" % times[k])
		print("WILD spawn at frame %d: %s" % [f, " ".join(around)])
	for k: int in times.size():
		if times[k] > 30.0:
			print("WILD long frame %d: %.1f ms" % [k, times[k]])
	var sorted: Array[float] = times.duplicate()
	sorted.sort()
	print("WILD %d spawns; frames worst %.1f %.1f %.1f, median %.1f, over 16.7 ms: %d" % [spawn_frames.size(), sorted[-1], sorted[-2], sorted[-3], sorted[sorted.size() / 2], times.filter(func(t: float) -> bool: return t > 16.7).size()])
	quit()
