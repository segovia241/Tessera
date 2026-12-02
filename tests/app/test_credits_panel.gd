extends TTest
## The editor's Credits module (`TCreditsPanel`) and its file (`TCredits`, `data/credits.json`):
## people added and renamed, what is used of each added, changed, moved and removed, the search,
## deleting a person, and the module on the editor's rail.

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/credits_panel")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project)
	var panel: TCreditsPanel = TCreditsPanel.new(project)
	root.add_child(panel)
	check(panel.current == -1 and panel.list.item_count == 0, "no credits: the empty state")
	check_eq(panel.new_person("Ana"), 0, "a person added")
	panel.add_use("Battle sprites of generation 6")
	panel.add_use("Route 1 music")
	panel.add_use("Title screen")
	check_eq(panel.use_fields.size(), 3, "three uses shown")
	panel.set_use(2, "Title screen logo")
	panel.move_use(2, -1)
	var saved: Dictionary = TCredits.read(project)
	check_eq(TCredits.uses_of(TCredits.people(saved)[0]), PackedStringArray(["Battle sprites of generation 6", "Title screen logo", "Route 1 music"]),
		"changed and moved up, written at once")
	panel.remove_use(0)
	check_eq(TCredits.uses_of(TCredits.people(TCredits.read(project))[0]).size(), 2, "a use removed")
	panel.set_person_name("Ana Pérez")
	panel.new_person("Showdown team")
	panel.add_use("Battle simulator")
	saved = TCredits.read(project)
	check(TCredits.people(saved).size() == 2 and TCredits.people(saved)[0]["name"] == "Ana Pérez", "two people, the first renamed")
	check(panel.list.get_item_text(0).contains("(2)") and panel.list.get_item_text(1).contains("(1)"), "the list shows how many uses each has")
	panel.search.text = "simulator"
	panel._refresh_list()
	check(panel.list.item_count == 1 and panel.list.get_item_text(0).begins_with("Showdown"), "search finds a person by what is used of theirs")
	panel.search.text = ""
	panel._refresh_list()
	panel.show_person(0)
	panel.delete_person()
	saved = TCredits.read(project)
	check(TCredits.people(saved).size() == 1 and TCredits.people(saved)[0]["name"] == "Showdown team" and panel.current == 0, "deleting a person")
	panel.queue_free()
	var again: TCreditsPanel = TCreditsPanel.new(project)
	root.add_child(again)
	check(again.current == 0 and again.name_field.text == "Showdown team" and again.use_fields.size() == 1, "opening the module again reads the file")
	again.queue_free()
	await process_frame
	TProjectService.delete_dir(project)
