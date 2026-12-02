extends TTest
## Trainer classes in a project (`TTrainerClassFiles`, `TBw2TrainerClasses`): a Tessera class changed
## and restored, one of the project's own with an imported sprite, the game reading both; the Trainers
## module's Classes tab (`TTrainerClassesPanel`) and the trainer sheet's class picker with sprites and
## a search; the Music tab (`TBattleMusicFiles`, `TBattleMusicPanel`) and the class's music pickers
## offering only its tracks.

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/trainer_classes")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("i18n"))
	var csv: FileAccess = FileAccess.open(project.path_join("i18n/game.csv"), FileAccess.WRITE)
	csv.store_string("keys,en,es\nGAME_HELLO,Hello,Hola\n")
	csv.close()
	var ids: PackedStringArray = TTrainerClassFiles.ids(project)
	check(ids.size() > 200 and ids.has("youngster") and ids.has("lass"), "Tessera's classes (%d)" % ids.size())
	TTrainerClassFiles.set_field(project, "youngster", "money", 9)
	check(TTrainerClassFiles.is_changed(project, "youngster") and int(TTrainerClassFiles.data(project, "youngster")["money"]) == 9, "a Tessera class changed in the project")
	TTrainerClassFiles.set_field(project, "youngster", "money", int(TBw2TrainerClasses.tessera()["youngster"]["money"]))
	check(not TTrainerClassFiles.is_changed(project, "youngster"), "its own value again takes the change away")
	TTrainerClassFiles.set_field(project, "youngster", "name", "Kid")
	TTrainerClassFiles.restore(project, "youngster")
	check_eq(str(TTrainerClassFiles.data(project, "youngster")["name"]), "Youngster", "Restore original")
	var own: String = TTrainerClassFiles.create(project, "Ranger Pro")
	check(own == "ranger_pro" and TTrainerClassFiles.is_new(project, own) and TTrainerClassFiles.ids(project).has(own), "a class of the project's own")
	var picture: Image = Image.create_empty(40, 60, false, Image.FORMAT_RGBA8)
	picture.fill(Color(0.8, 0.3, 0.2))
	var file: String = project.path_join("ranger.png")
	picture.save_png(file)
	check_eq(TTrainerClassFiles.import_sprite(project, own, file), OK, "a sprite imported for it")
	var anim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(project.path_join("assets/trainers/front/ranger_pro/anim.json"))) as Dictionary
	check(str(TTrainerClassFiles.data(project, own)["front"]) == own and ((anim["frames"] as Array)[0] as Dictionary)["offset"] == [-20.0, -60.0],
		"one frame standing on its bottom middle")
	var sprite: Texture2D = TTrainerClassFiles.sprite_texture(project, own)
	check(sprite != null and sprite.get_size() == Vector2(40, 60) and TTrainerClassFiles.sprite_texture(project, "lass") != null, "its sprite and Tessera's read for the editor")
	check(TTrainerClassFiles.sprite_names(project).has(own) and TTrainerClassFiles.sprite_names(project).has("lass"), "the sprites to choose from")
	_game_reads()
	await _classes_panel()
	await _trainer_picker()
	await _music()
	TProjectService.delete_dir(project)


## The game reads the project's classes file and sprites (as `res://data/trainer_classes.json`).
func _game_reads() -> void:
	var data_dir: String = ProjectSettings.globalize_path("res://data")
	var made_data: bool = not DirAccess.dir_exists_absolute(data_dir)
	var sprites: String = ProjectSettings.globalize_path(TBw2TrainerClasses.PROJECT_SPRITE_DIR).path_join("ranger_pro")
	DirAccess.make_dir_recursive_absolute(data_dir)
	DirAccess.make_dir_recursive_absolute(sprites)
	DirAccess.copy_absolute(TTrainerClassFiles.path(project), ProjectSettings.globalize_path(TBw2TrainerClasses.PROJECT_FILE))
	for name: String in ["frames.png", "anim.json"]:
		DirAccess.copy_absolute(project.path_join("assets/trainers/front/ranger_pro").path_join(name), sprites.path_join(name))
	TBw2TrainerClasses.forget()
	check(str(TBw2TrainerClasses.data("ranger_pro").get("name", "")) == "Ranger Pro" and TBw2TrainerClasses.ids().has("ranger_pro"), "the game knows the project's class")
	check_eq(TBw2TrainerClasses.front_sprite("ranger_pro"), TBw2TrainerClasses.PROJECT_SPRITE_DIR.path_join("ranger_pro"), "and finds its sprite in the project")
	check_eq(TBw2TrainerClasses.front_sprite("lass"), TBw2TrainerClasses.SPRITE_DIR.path_join("lass"), "Tessera's sprites still come from Tessera")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TBw2TrainerClasses.PROJECT_FILE))
	for name: String in ["frames.png", "anim.json"]:
		DirAccess.remove_absolute(sprites.path_join(name))
	DirAccess.remove_absolute(sprites)
	for dir: String in [sprites.get_base_dir(), sprites.get_base_dir().get_base_dir(), ProjectSettings.globalize_path("res://assets")]:
		if DirAccess.get_files_at(dir).is_empty() and DirAccess.get_directories_at(dir).is_empty():
			DirAccess.remove_absolute(dir)
	if made_data:
		DirAccess.remove_absolute(data_dir)
	TBw2TrainerClasses.forget()


func _classes_panel() -> void:
	var panel: TTrainerClassesPanel = TTrainerClassesPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(panel.list.item_count > 200 and not panel.class_id.is_empty(), "the Classes tab lists every class")
	panel.search.text = "ranger pro"
	panel.refresh_list()
	check(panel.list.item_count == 1 and panel.list.get_item_icon(0) != null, "search by name, with its sprite")
	panel.show_class("ranger_pro")
	panel.set_field("money", 20)
	check_eq(int(TTrainerClassFiles.data(project, "ranger_pro")["money"]), 20, "a field written")
	check_eq(TTrainerClassesPanel.id_of_label(TTrainerClassesPanel.label_of(project, "ace_trainer_f")), "ace_trainer_f", "a list label gives its id back")
	var made: String = panel.new_class("Mountain Guide")
	check(made == "mountain_guide" and panel.class_id == made, "New class shows it")
	panel.queue_free()
	await process_frame


func _trainer_picker() -> void:
	var panel: TTrainersPanel = TTrainersPanel.new(project)
	root.add_child(panel)
	await process_frame
	panel.new_trainer("Ana")
	await process_frame
	var picker: Button = panel.find_child("ClassPicker", true, false) as Button
	check(picker != null and picker.icon != null, "the trainer's class is a button with the class's sprite")
	panel.set_class("ranger_pro")
	await process_frame
	var data: Dictionary = TTrainerFiles.read(project, panel.trainer_id)
	check(data.get("class") == "ranger_pro" and int(data.get("money", 0)) == 20, "choosing a class sets it and its base money")
	picker = panel.find_child("ClassPicker", true, false) as Button
	check(picker != null and picker.text.contains("Ranger Pro") and picker.icon != null, "the button shows the project's class and sprite")
	panel.queue_free()
	await process_frame


func _music() -> void:
	check(not TBattleMusicFiles.is_set(project) and TBattleMusicFiles.configured(project, "battle") == PackedStringArray(["vs_trainer"])
		and TBattleMusicFiles.configured(project, "eye").has("eye_02"), "with no file, Tessera's tracks of each kind")
	check(TBattleMusicFiles.usage(project, "battle").get("vs_trainer", 0) > 200, "how many classes use a track")
	DirAccess.make_dir_recursive_absolute(project.path_join("assets/audio/music"))
	var source: String = ProjectSettings.globalize_path(TBw2TrainerClasses.MUSIC_DIR.path_join("win2.ogg"))
	DirAccess.copy_absolute(source, project.path_join("assets/audio/music/route.ogg"))
	check(TBattleMusicFiles.available(project, "battle").has("res://assets/audio/music/route.ogg")
		and TBattleMusicFiles.available(project, "battle").has("eye_01") and not TBattleMusicFiles.available(project, "battle").has("vs_trainer"),
		"to add: Tessera's other tracks and the project's music")
	var panel: TBattleMusicPanel = TBattleMusicPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(panel.find_child("Kind_eye", true, false) != null and panel.find_child("Kind_win", true, false) != null, "a card per kind")
	check_eq(panel.add_track("battle", "res://assets/audio/music/route.ogg"), OK, "a project track added")
	var imported: String = panel.import_file("battle", source)
	check(imported == "res://assets/audio/battle_music/win2.ogg" and FileAccess.file_exists(project.path_join("assets/audio/battle_music/win2.ogg")), "a file imported into the project")
	check_eq(panel.remove_track("battle", "vs_trainer"), OK, "Tessera's battle track taken out")
	check_eq(TBattleMusicFiles.configured(project, "battle"), PackedStringArray(["res://assets/audio/music/route.ogg", imported]), "written in its order")
	check(TBattleMusicFiles.stream(project, imported) != null, "a track read to listen to")
	panel.toggle_play("battle", imported)
	check(panel.playing == "battle:" + imported and panel.player.playing, "listening")
	panel.stop()
	panel.queue_free()
	await process_frame
	var classes: TTrainerClassesPanel = TTrainerClassesPanel.new(project)
	root.add_child(classes)
	await process_frame
	classes.show_class("lass")
	var battle: OptionButton = classes.find_child("Music_battle_music", true, false) as OptionButton
	check(battle != null and battle.item_count == 4 and battle.get_item_text(1) == "route" and battle.is_item_disabled(3) and battle.get_item_text(3).contains("vs_trainer"),
		"the battle picker offers only the Music tab's tracks; the class's own one marked")
	battle.select(2)
	battle.item_selected.emit(2)
	check_eq(str(TTrainerClassFiles.data(project, "lass")["battle_music"]), imported, "a project track chosen for the class")
	classes.queue_free()
	await process_frame
	var all_classes: Dictionary = TTrainerClassFiles.read_all(project)
	var game_data: String = ProjectSettings.globalize_path("res://data")
	var made_data: bool = not DirAccess.dir_exists_absolute(game_data)
	DirAccess.make_dir_recursive_absolute(game_data)
	var game_file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(TBw2TrainerClasses.PROJECT_FILE), FileAccess.WRITE)
	all_classes["lass"]["battle_music"] = TBw2TrainerClasses.MUSIC_DIR.path_join("win2.ogg")
	game_file.store_string(JSON.stringify(all_classes))
	game_file.close()
	TBw2TrainerClasses.forget()
	var played: AudioStream = TBw2TrainerClasses.battle_music("lass")
	check(played != null and played.resource_path.ends_with("win2.ogg"), "the game plays a track given as a file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TBw2TrainerClasses.PROJECT_FILE))
	if made_data:
		DirAccess.remove_absolute(game_data)
	TBw2TrainerClasses.forget()
