extends TTest
## The editor's Trainers module (`TTrainersPanel`, `TTrainerFiles`): a trainer made, its class (with
## the class's base money), its team's Pokémon and their fields written to the project's
## data/trainers/<id>.json as the game reads them, duplicated and deleted.


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/trainers_panel")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("i18n"))
	var csv: FileAccess = FileAccess.open(project.path_join("i18n/game.csv"), FileAccess.WRITE)
	csv.store_string("keys,en,es\nGAME_HELLO,Hello,Hola\n")
	csv.close()
	var panel: TTrainersPanel = TTrainersPanel.new(project)
	root.add_child(panel)
	await process_frame
	check(panel.trainer_id.is_empty() and panel.list.item_count == 0, "no trainers at first")
	var id: String = panel.new_trainer("Youngster Joey")
	check_eq(id, "youngster_joey", "a new trainer's id from its name")
	check(FileAccess.file_exists(TTrainerFiles.file(project, id)) and panel.list.item_count == 1 and panel.trainer_id == id, "written, listed and shown")
	await process_frame
	check(panel.find_child("TrainerWarning", true, false) != null and TTrainerFiles.problems(project, id) == PackedStringArray(["species", "BEFORE_BATTLE", "ON_DEFEAT"]),
		"a new trainer says what it lacks to be put on a map")
	check(panel.add_pokemon("Pikachu", 12) and panel.add_pokemon("Rattata"), "Pokémon added to the team")
	panel.set_pokemon_field(0, "item", "oranberry")
	panel.set_pokemon_field(0, "ability", "lightningrod")
	panel.set_pokemon_field(0, "difficulty", 255)
	panel.set_moves(0, 0, "thunderbolt")
	panel.set_moves(0, 1, "quickattack")
	panel.set_moves(0, 0, "")
	var data: Dictionary = TTrainerFiles.read(project, id)
	var pikachu: Dictionary = (data["party"] as Array)[0] as Dictionary
	check(pikachu["species"] == "Pikachu" and int(pikachu["level"]) == 12 and pikachu["item"] == "oranberry" and pikachu["ability"] == "lightningrod" and int(pikachu["difficulty"]) == 255,
		"a Pokémon's fields written")
	check(pikachu["moves"] == ["quickattack"], "an emptied move leaves the others in order (%s)" % [pikachu["moves"]])
	panel.set_pokemon_field(0, "item", "")
	check(not (TTrainerFiles.read(project, id)["party"] as Array)[0].has("item"), "an emptied field is left out")
	for i: int in 4:
		panel.add_pokemon("Pidgey")
	check(not panel.add_pokemon("Pidgey") and (TTrainerFiles.read(project, id)["party"] as Array).size() == 6, "six at most")
	panel.remove_pokemon(5)
	check_eq((TTrainerFiles.read(project, id)["party"] as Array).size(), 5, "a Pokémon removed")
	panel.set_field("class", "lass")
	check(TTrainerFiles.read(project, id)["class"] == "lass", "the class written")
	check(TGameTexts.languages(project) == PackedStringArray(["en", "es"]), "the game's languages from its texts")
	check(panel.language_picker != null and panel.language_picker.item_count == 2, "the dialogs' language is a picker of the game's languages")
	var boxes: int = 0
	for found: Node in panel.find_children("*", "TextEdit", true, false):
		boxes += 1
	check_eq(boxes, TTrainerFiles.MESSAGE_EVENTS.size(), "one box per event, in the language picked")
	panel.set_message("BEFORE_BATTLE", "en", "You're in my sight!")
	panel.set_message("BEFORE_BATTLE", "es", "¡Te tengo en la mira!")
	panel.set_message("LAST_POKEMON_SENT", "es", "¡Mi último Pokémon!")
	check_eq(TTrainerFiles.problems(project, id), PackedStringArray(["ON_DEFEAT"]), "with a team and Before the battle, only On defeat is missing")
	panel.set_message("ON_DEFEAT", "es", "Oh, perdí...")
	check(not TTrainerFiles.is_ready(project, id), "On defeat only in Spanish is not enough: the main language is English")
	panel.set_message("ON_DEFEAT", "en", "Oh, I lost...")
	check(TTrainerFiles.is_ready(project, id), "ready once On defeat is in the main language")
	panel.show_trainer(id)
	await process_frame
	check(panel.find_child("TrainerWarning", true, false) == null, "and the sheet's warning goes")
	var key: String = TTrainerFiles.message_key(id, "BEFORE_BATTLE")
	check(str((TTrainerFiles.read(project, id)["messages"] as Dictionary)["BEFORE_BATTLE"]) == key and key == "TRAINER_YOUNGSTER_JOEY_BEFORE_BATTLE", "a line's key kept in the trainer")
	var line: Dictionary[String, String] = TGameTexts.texts(project, key)
	check(line.get("en") == "You're in my sight!" and line.get("es") == "¡Te tengo en la mira!", "its text in each language in the game's texts")
	check(TGameTexts.texts(project, "GAME_HELLO").get("es") == "Hola", "the game's other texts kept")
	check(TGameTexts.texts(project, TTrainerFiles.message_key(id, "LAST_POKEMON_SENT")).get("en", "x") == "", "a line in one language leaves the others empty")
	check(TTrainersPanel.class_ids().has("youngster") and TTrainersPanel.abilities_of("Pikachu").size() >= 2, "the classes and a species' abilities to choose from")
	check(TTrainersPanel.move_list().has("Thunderbolt") and TTrainersPanel.move_id_of("Thunderbolt") == "thunderbolt", "the moves by name, written by id")
	var copy: String = panel.duplicate_trainer()
	check(copy == "youngster_joey_copy" and (TTrainerFiles.read(project, copy)["party"] as Array).size() == 5 and panel.list.item_count == 2, "a trainer duplicated, team and all")
	var copy_key: String = TTrainerFiles.message_key(copy, "BEFORE_BATTLE")
	check(TGameTexts.texts(project, copy_key).get("es") == "¡Te tengo en la mira!", "its lines copied under its own keys")
	panel.delete_trainer()
	check(not FileAccess.file_exists(TTrainerFiles.file(project, copy)) and panel.list.item_count == 1 and panel.trainer_id == id, "a trainer deleted, the next one shown")
	check(TGameTexts.texts(project, copy_key).is_empty() and not TGameTexts.texts(project, key).is_empty(), "its lines removed from the game's texts, the other's kept")
	var old: FileAccess = FileAccess.open(TTrainerFiles.file(project, "old_style"), FileAccess.WRITE)
	old.store_string(JSON.stringify({"name": "Old", "intro": "Rock on!", "party": ["Geodude 10"]}))
	old.close()
	var read_old: Dictionary = TTrainerFiles.read(project, "old_style")
	check((read_old["party"] as Array)[0] == {"species": "Geodude", "level": 10}, "\"Species level\" entries read as fields")
	check(TTrainerFiles.message_texts(project, read_old, "BEFORE_BATTLE").get("en") == "Rock on!", "an older file's intro shows as the first language's line")
	panel.refresh_list()
	panel.show_trainer("old_style")
	panel.set_message("BEFORE_BATTLE", "es", "¡Roca!")
	var moved: Dictionary[String, String] = TGameTexts.texts(project, TTrainerFiles.message_key("old_style", "BEFORE_BATTLE"))
	check(moved.get("en") == "Rock on!" and moved.get("es") == "¡Roca!" and not TTrainerFiles.read(project, "old_style").has("intro"), "editing it moves the old intro into the game's texts")
	panel.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
