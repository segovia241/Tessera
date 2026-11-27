extends SceneTree
## Records every frame while the player walks north from Littleroot into Route 101 (a connection),
## to look for flicker: godot --fixed-fps 60 --path <project> --resolution 640x360 -s res://tools/check_crossing.gd -- <out dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	TGameBoot.ensure()
	TSave.new_game()
	TScript.set_var("VAR_LITTLEROOT_INTRO_STATE", 7)
	TParty.current().clear()
	TParty.current().add(TPokemon.create("Tepig", 10))
	TMapTravel.connection = {"map": "res://maps/littleroot_town.tscn", "cell": Vector2i(10, 3), "facing": TDir.UP}
	change_scene_to_file("res://maps/littleroot_town.tscn")
	for i: int in 60:
		await process_frame
	Input.action_press(TPad.action(TPad.DPAD_UP))
	var switched_at: int = -1
	var last: String = ""
	for i: int in 150:
		await process_frame
		var now: String = current_scene.scene_file_path.get_file() if current_scene != null else "-"
		if now != last:
			print("CROSS frame ", i, " scene ", now)
			last = now
		root.get_texture().get_image().save_png(out.path_join("f%03d.png" % i))
		var map: TesseraMap = current_scene as TesseraMap
		if map != null and i > 80 and i < 110:
			var followers: TFollowers = TFollowers.of(map)
			var info: String = ""
			if followers != null:
				for node: TesseraActor in followers.chain():
					info += " F%s mov=%s vis=%s pos=%s" % [node.actor.cell, node.actor.is_moving(), node.visible, node.position]
			var players: Array[TesseraPlayer] = map.get_players()
			if not players.is_empty():
				print("POS ", i, " P", players[0].actor.cell, " mov=", players[0].actor.is_moving(), " pos=", players[0].position, info)
	Input.action_release(TPad.action(TPad.DPAD_UP))
	quit()
