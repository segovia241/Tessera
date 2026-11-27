extends SceneTree
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_party_background.gd -- <out dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	TGameBoot.ensure()
	TSave.new_game()
	TParty.current().clear()
	for species: String in ["Tepig", "Pikachu"]:
		TParty.current().add(TPokemon.create(species, 10))
	change_scene_to_file("res://app/modules/pokebw2/demo/maps/test_map.tscn")
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	TGameScreens.open(self, &"party")
	for i: int in 30:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("party_a.png"))
	for i: int in 600:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("party_b.png"))
	quit()
