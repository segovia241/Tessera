extends TTest


func run() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/marts_panel")
	DirAccess.make_dir_recursive_absolute(dir.path_join("data"))
	var file: FileAccess = FileAccess.open(dir.path_join("data/marts.json"), FileAccess.WRITE)
	file.store_string('{"OLDALE_MART": {"name": "Oldale", "items": [{"item": "potion"}]}}')
	file.close()
	var panel: TMartsPanel = TMartsPanel.new(dir)
	get_root().add_child(panel)
	check_eq(panel.current, "OLDALE_MART", "panel: opens the first mart")
	check_eq(panel.rows.get_child_count(), 1, "panel: its item rows")
	panel.new_id.text = "Petalburg Mart"
	panel.add_mart()
	check_eq(panel.current, "PETALBURG_MART", "panel: a new mart by its id")
	panel.add_row()
	panel._set_field("pokeball", 0, "item")
	panel._set_field("FLAG_ADVENTURE_STARTED", 0, "flag")
	panel._set_badges(2.0, 0)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("data/marts.json")))
	var row: Dictionary = (saved["PETALBURG_MART"] as Dictionary)["items"][0]
	check(str(row.get("item")) == "pokeball" and str(row.get("flag")) == "FLAG_ADVENTURE_STARTED" and int(row.get("badges", 0)) == 2, "panel: an item with its flag and badges is written (%s)" % str(row))
	check(saved.has("OLDALE_MART"), "panel: the other marts stay")
	panel._remove(0)
	saved = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("data/marts.json")))
	check(((saved["PETALBURG_MART"] as Dictionary)["items"] as Array).is_empty(), "panel: removing an item")
	panel.queue_free()
