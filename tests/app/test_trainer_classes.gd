extends TTest
## Trainer classes in a project (`TTrainerClassFiles`, `TBw2TrainerClasses`): a Tessera class changed
## and restored, one of the project's own with an imported sprite, the game reading both; the Trainers
## module's Classes tab (`TTrainerClassesPanel`) and the trainer sheet's class picker with sprites and
## a search.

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
