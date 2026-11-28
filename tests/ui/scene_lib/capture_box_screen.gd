extends SceneTree
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_box_screen.gd -- <out dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	TGameBoot.ensure()
	TSave.new_game()
	TParty.current().clear()
	for species: String in ["Tepig", "Pikachu", "Snivy"]:
		TParty.current().add(TPokemon.create(species, 12))
	var boxes: TPokemonBoxes = TPokemonBoxes.shared()
	boxes.reset()
	var kinds: Array[String] = ["Lillipup", "Patrat", "Purrloin", "Pidove", "Oshawott", "Sewaddle", "Venipede", "Woobat", "Roggenrola", "Audino", "Drilbur", "Tympole"]
	for slot: int in [0, 1, 2, 4, 6, 7, 9, 13, 14, 20, 25, 28]:
		boxes.put(0, slot, TPokemon.create(kinds[slot % kinds.size()], 5 + slot))
	change_scene_to_file("res://tests/fixtures/pokebw2_maps/maps/test_map.tscn")
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	var screen: TBoxScreen = TGameScreens.open(self, &"box") as TBoxScreen
	screen.area = TBoxScreen.Area.BOX
	screen.index = 7
	screen.refresh()
	for i: int in 20:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("box_select.png"))
	screen.mode = TBoxScreen.Mode.MULTI
	screen.anchor = 0
	screen.index = 8
	screen.refresh()
	await process_frame
	screen.pick_up_selection()
	screen.index = 16
	screen.refresh()
	await process_frame
	root.get_texture().get_image().save_png(out.path_join("box_multi.png"))
	screen.held.clear()
	screen.anchor = -1
	screen.mode = TBoxScreen.Mode.MOVE
	screen.index = 14
	screen.pick_up()
	screen.index = 22
	screen.refresh()
	await process_frame
	root.get_texture().get_image().save_png(out.path_join("box_move.png"))
	screen.held.clear()
	screen.mode = TBoxScreen.Mode.SELECT
	screen.index = 4
	screen.refresh()
	screen.press()
	for i: int in 10:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("box_menu.png"))
	screen.menu.close_menu()
	screen.show_box_list()
	await process_frame
	root.get_texture().get_image().save_png(out.path_join("box_list.png"))
	TGameScreens.close_all()
	TGameScreens.open(self, &"party")
	for i: int in 20:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("party.png"))
	quit()
