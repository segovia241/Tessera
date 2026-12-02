extends TTest

const CHECK_MAP: String = "res://tests/fixtures/pokebw2_maps/maps/zz_bw2_events_check.tscn"


func run() -> void:
	var project: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/bw2_events")
	TProjectService.delete_dir(project)
	for folder: String in ["maps", "assets/bw2/characters"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	var module: TAppModule = load("res://app/modules/pokebw2/module.gd").new() as TAppModule
	TMapEvent.component_scripts.merge(module.event_components(), true)
	var kinds: PackedStringArray = PackedStringArray()
	for entry: Dictionary in module.new_events():
		kinds.append(str(entry["id"]))
	check(kinds == PackedStringArray(["trainer", "item_ball", "hidden_item", "berry_tree", "static"]), "menu: the module's events")
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/route_102.tscn")
	var trainer: TMapEvent = TMapEvent.make_character("Joey", Vector2i(6, 6), "res://assets/bw2/characters/youngster.png")
	trainer.component_name = TBw2EventPanel.COMPONENT
	trainer.component["kind"] = str(TBw2EventPanel.TRAINER)
	var ball: TMapEvent = TMapEvent.make_character("ZzBall", Vector2i(8, 6), "res://assets/bw2/characters/item_ball.png")
	ball.component_name = TBw2EventPanel.COMPONENT
	ball.component["item"] = "\"potion\""
	ball.set_event_string("event_flag", "FLAG_ROUTE_102_ZZ_BALL")
	map.edit_events(func() -> void:
		map.events.append(trainer)
		map.events.append(ball))
	var edit: Callable = func(change: Callable) -> void: map.edit_events(change)
	var panel: TBw2EventPanel = TBw2EventPanel.new(map, trainer, edit, project)
	root.add_child(panel)
	panel.set_team(PackedStringArray(["Rattata 4", "Mr. Mime 6"]))
	check(TBw2EventPanel.team_of(trainer) == PackedStringArray(["Rattata 4", "Mr. Mime 6"]), "panel: a trainer's team")
	check(TBw2EventPanel.item_ids().has("potion") and TBw2EventPanel.item_icon("potion") != null, "panel: items to pick, with icons")
	map.history.undo()
	check(TBw2EventPanel.team_of(map.event_named("Joey")).is_empty(), "panel: the team change undoes")
	map.history.redo()
	panel.queue_free()
	trainer = map.event_named("Joey")
	var converting: TBw2EventPanel = TBw2EventPanel.new(map, trainer, edit, project)
	root.add_child(converting)
	trainer.set_component_raw("trainer_name", "\"Youngster Joey\"")
	var made: String = converting.make_project_trainer()
	trainer = map.event_named("Joey")
	var written: Dictionary = TTrainerFiles.read(project, made)
	check(made == "youngster_joey" and trainer.component_text("trainer_id") == made, "trainer: made a project trainer, the character battles with it")
	check(written.get("name") == "Youngster Joey" and (written.get("party", []) as Array).size() == 2 and (written["party"] as Array)[1] == {"species": "Mr. Mime", "level": 6},
		"trainer: its name and team written")
	converting.queue_free()
	var chosen_panel: TBw2EventPanel = TBw2EventPanel.new(map, trainer, edit, project)
	root.add_child(chosen_panel)
	var pickers: Array[Node] = chosen_panel.find_children("*", "OptionButton", true, false)
	var trainer_picker: OptionButton = pickers[1] as OptionButton if pickers.size() > 1 else null
	check(trainer_picker != null and trainer_picker.get_item_metadata(trainer_picker.selected) == made, "trainer: the picker shows the project trainer chosen")
	var lines: int = 0
	for found: Node in chosen_panel.find_children("*", "LineEdit", true, false):
		if found.get_parent() is GridContainer:
			lines += 1
	check(lines == 0, "trainer: with a project trainer the character's own fields hide (%d left)" % lines)
	chosen_panel.set_trainer("")
	check(map.event_named("Joey").component_text("trainer_id").is_empty(), "trainer: back to its own fields")
	chosen_panel.queue_free()
	var main: String = TGameTexts.languages(project)[0]
	var saved_trainer: Dictionary = TTrainerFiles.read(project, made)
	saved_trainer["messages"] = {}
	TTrainerFiles.write(project, made, saved_trainer)
	check_eq(TTrainerFiles.problems(project, made), PackedStringArray(["BEFORE_BATTLE", "ON_DEFEAT"]), "validation: a trainer with no Before the battle or On defeat line is not ready")
	var picking_panel: TBw2EventPanel = TBw2EventPanel.new(map, map.event_named("Joey"), edit, project)
	root.add_child(picking_panel)
	var picking: OptionButton = picking_panel.find_children("*", "OptionButton", true, false)[1] as OptionButton
	var at: int = -1
	for i: int in picking.item_count:
		if picking.get_item_metadata(i) == made:
			at = i
	check(at >= 0 and picking.is_item_disabled(at) and picking.get_item_text(at) == tr("APP_TRAINERS_INCOMPLETE").format({"name": "Youngster Joey"}) and picking.get_item_tooltip(at).contains(tr("APP_TRAINERS_EVENT_BEFORE_BATTLE")),
		"validation: listed disabled, with what it lacks")
	check(not picking_panel.set_trainer(made) and map.event_named("Joey").component_text("trainer_id").is_empty(), "validation: an incomplete trainer is refused")
	saved_trainer["party"] = [{"species": "", "level": 5}]
	TTrainerFiles.write(project, made, saved_trainer)
	check(TTrainerFiles.problems(project, made).has("species"), "validation: a team with no species is not ready")
	saved_trainer["party"] = [{"species": "Zigzagoon", "level": 5}]
	for event_name: String in ["BEFORE_BATTLE", "ON_DEFEAT"]:
		var key: String = TTrainerFiles.message_key(made, event_name)
		TGameTexts.set_text(project, key, main, "Line " + event_name)
		(saved_trainer["messages"] as Dictionary)[event_name] = key
	TTrainerFiles.write(project, made, saved_trainer)
	check(TTrainerFiles.is_ready(project, made), "validation: a species and both lines in the main language make it ready")
	check(picking_panel.set_trainer(made) and map.event_named("Joey").component_text("trainer_id") == made, "validation: then it can be chosen")
	picking_panel.queue_free()
	check_eq(map.save(), OK, "save: written")
	var reread: TEditorMap = TEditorMap.load_from(project, "res://maps/route_102.tscn")
	var joey: TMapEvent = reread.event_named("Joey")
	check(joey != null and joey.component_name == "Pokemon" and TBw2EventPanel.kind_of(joey) == TBw2EventPanel.TRAINER and TBw2EventPanel.team_of(joey).size() == 2, "save: the component reads back")
	var text: String = FileAccess.get_file_as_string(project.path_join("maps/route_102.tscn")).replace("\"res://tilesets/", "\"res://tests/fixtures/pokebw2_maps/tilesets/").replace("\"res://maps/", "\"res://tests/fixtures/pokebw2_maps/maps/").replace("\"res://assets/", "\"res://templates/pokebw2/assets/")
	var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(CHECK_MAP), FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var scene: PackedScene = ResourceLoader.load(CHECK_MAP, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var node: Node = scene.instantiate() if scene != null else null
	var data: TBw2FieldEvent = node.get_node_or_null("ZzBall/Pokemon") as TBw2FieldEvent if node != null else null
	var team: TBw2FieldEvent = node.get_node_or_null("Joey/Pokemon") as TBw2FieldEvent if node != null else null
	check(data != null and data.kind == TBw2FieldEvent.Kind.ITEM and data.item == "potion", "godot: the item ball's component")
	check(team != null and team.kind == TBw2FieldEvent.Kind.TRAINER and team.party.size() == 2 and team.trainer_id == "youngster_joey", "godot: the trainer's team and its project trainer")
	check(node != null and (node.get_node("ZzBall/Event") as TesseraEvent).event_flag == "FLAG_ROUTE_102_ZZ_BALL", "godot: the item's hide flag")
	if node != null:
		node.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CHECK_MAP))
	TProjectService.delete_dir(project)
