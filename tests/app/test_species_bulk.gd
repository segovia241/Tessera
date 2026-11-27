extends TTest

var base: String = ""


func run() -> void:
	base = OS.get_environment("HOME").path_join(".cache/tessera_tests/species_bulk")
	TProjectService.delete_dir(base)
	DirAccess.make_dir_recursive_absolute(base)
	_test_names()
	_test_template()
	_test_import()
	_test_own_json()
	_test_project_species()
	await _test_background()
	TProjectService.delete_dir(base)


func _test_names() -> void:
	var item: TSpeciesBulk.Item = TSpeciesBulk.parse("front_female_shiny@80x64@4.gif")
	check(item.error.is_empty() and item.slot == TSpeciesArt.Slot.FRONT and item.shiny and item.female, "name: front female shiny")
	check(item.frame_size == Vector2i(80, 64) and item.ticks == 4, "name: frame size and ticks")
	check(TSpeciesBulk.parse("back.png").slot == TSpeciesArt.Slot.BACK, "name: back")
	check(TSpeciesBulk.parse("Overworld_Shiny.PNG").error.is_empty(), "name: any case")
	check(TSpeciesBulk.parse("cry.ogg").cry, "name: cry")
	check_eq(TSpeciesBulk.parse("cry_shiny.ogg").error, "APP_SPECIES_ART_BULK_UNKNOWN_NAME", "name: a cry has no variants")
	check_eq(TSpeciesBulk.parse("sprite.png").error, "APP_SPECIES_ART_BULK_UNKNOWN_NAME", "name: unknown kind")
	check_eq(TSpeciesBulk.parse("front_blue.png").error, "APP_SPECIES_ART_BULK_UNKNOWN_NAME", "name: unknown variant")
	check_eq(TSpeciesBulk.parse("front@80.png").error, "APP_SPECIES_ART_BULK_UNKNOWN_NAME", "name: bad frame size")
	check_eq(TSpeciesBulk.parse("icon.ogg").error, "APP_SPECIES_ART_ERROR_FORMAT", "name: audio as an icon")
	check_eq(TSpeciesBulk.folder_name(6, "Charizard-Mega-X"), "0006 Charizard-Mega-X", "folder: number and form")
	check_eq(TSpeciesBulk.folder_name(772, "Type: Null"), "0772 Type Null", "folder: no characters a file system refuses")


func _test_template() -> void:
	var root: String = TSpeciesBulk.make_template(base, "", "template")
	check_eq(root, base.path_join("template"), "template: made")
	var folders: PackedStringArray = DirAccess.get_directories_at(root)
	check(folders.has("0006 Charizard") and folders.has("0006 Charizard-Mega-X") and folders.has("0025 Pikachu"), "template: a folder per form")
	check(folders.size() > 1300, "template: every form (%d)" % folders.size())
	check(FileAccess.file_exists(root.path_join("README.txt")) and FileAccess.get_file_as_string(root.path_join("README.txt")).contains("front_female_shiny"), "template: the README names the files")
	var example: String = root.path_join("_example/0025 Pikachu")
	check(FileAccess.file_exists(example.path_join("front.gif")) and FileAccess.file_exists(example.path_join("cry.wav")), "template: the example has real files")
	check(TSpeciesBulk.scan(root).is_empty(), "template: an empty template (and _example) imports nothing")


func _test_import() -> void:
	var filled: String = base.path_join("filled")
	check(TSpeciesBulk.copy_example(filled) >= 10, "the example copied as a filled folder")
	DirAccess.make_dir_recursive_absolute(filled.path_join("9999 Nothing"))
	FileAccess.open(filled.path_join("9999 Nothing/front.png"), FileAccess.WRITE).close()
	FileAccess.open(filled.path_join("0025 Pikachu/notes.png"), FileAccess.WRITE).close()
	var items: Array[TSpeciesBulk.Item] = TSpeciesBulk.scan(filled)
	var by_name: Dictionary[String, TSpeciesBulk.Item] = {}
	for item: TSpeciesBulk.Item in items:
		by_name[item.file.get_base_dir().get_file() + "/" + item.file.get_file()] = item
	check(by_name.has("0025 Pikachu/front.gif") and by_name["0025 Pikachu/front.gif"].species == "Pikachu", "scan: a form's files")
	check_eq(by_name["0006 Charizard-Mega-X/front.png"].species, "Charizard-Mega-X", "scan: a form folder")
	check_eq(by_name["9999 Nothing/front.png"].error, "APP_SPECIES_ART_BULK_UNKNOWN_FORM", "scan: an unknown folder")
	check_eq(by_name["0025 Pikachu/notes.png"].error, "APP_SPECIES_ART_BULK_UNKNOWN_NAME", "scan: an unknown name")
	var project: String = base.path_join("project")
	DirAccess.make_dir_recursive_absolute(project)
	var report: TSpeciesBulk.Report = TSpeciesBulk.apply(project, items)
	check_eq(report.imported, 14, "import: every example file")
	check_eq(report.species, 4, "import: four forms")
	check_eq(report.skipped.size(), 2, "import: the two wrong files skipped")
	var art: TSpeciesArt = TSpeciesArt.new(project, "Pikachu")
	for slot: TSpeciesArt.Slot in [TSpeciesArt.Slot.FRONT, TSpeciesArt.Slot.BACK, TSpeciesArt.Slot.ICON, TSpeciesArt.Slot.OVERWORLD, TSpeciesArt.Slot.FOOTPRINT]:
		check(FileAccess.file_exists(art.project_path(slot, false, false)), "import: %s" % art.relative_path(slot, false, false))
	check(FileAccess.file_exists(art.project_path(TSpeciesArt.Slot.FRONT, true, false)) and FileAccess.file_exists(art.project_path(TSpeciesArt.Slot.FRONT, false, true)), "import: shiny and female variants")
	var front_meta: Dictionary = TSpeciesSheets.read_meta(art.project_path(TSpeciesArt.Slot.FRONT, false, false))
	check(int(front_meta.get("frame_count", 0)) > 1, "import: the GIF became an animated sheet with its timeline")
	var back_meta: Dictionary = TSpeciesSheets.read_meta(art.project_path(TSpeciesArt.Slot.BACK, false, false))
	var cell: Array = back_meta.get("frame_size", [0, 0]) as Array
	check(Vector2i(int(cell[0]), int(cell[1])) == Vector2i(42, 47) and int(((back_meta["sequences"] as Array)[0]["frames"] as Array)[0][1]) == 6, "import: the sheet's name gave its frame size and ticks")
	check_eq(art.existing_cry().get_file(), "pikachu.wav", "import: the cry")
	var mega: TSpeciesArt = TSpeciesArt.new(project, "Charizard-Mega-X")
	check(FileAccess.file_exists(mega.project_path(TSpeciesArt.Slot.FRONT, false, false)), "import: a still PNG for a form")


func _test_own_json() -> void:
	var filled: String = base.path_join("own_json")
	var folder: String = filled.path_join("0133 Eevee")
	DirAccess.make_dir_recursive_absolute(folder)
	var sheet: Image = Image.create_empty(60, 20, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(1, 0, 0, 1))
	sheet.save_png(folder.path_join("front.png"))
	var meta: Dictionary = {"fps": 60, "frame_size": [20, 20], "columns": 3, "frame_count": 3,
		"sequences": [{"loop": true, "loop_start": 0, "frames": [[0, 9], [2, 3], [1, 9]]}]}
	var file: FileAccess = FileAccess.open(folder.path_join("front.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(meta))
	file.close()
	var project: String = base.path_join("project")
	var report: TSpeciesBulk.Report = TSpeciesBulk.apply(project, TSpeciesBulk.scan(filled))
	check_eq(report.imported, 1, "own json: the sheet imported, the json is not a graphic")
	var written: Dictionary = TSpeciesSheets.read_meta(TSpeciesArt.new(project, "Eevee").project_path(TSpeciesArt.Slot.FRONT, false, false))
	check_eq(((written["sequences"] as Array)[0]["frames"] as Array), [[0.0, 9.0], [2.0, 3.0], [1.0, 9.0]], "own json: its timeline kept as it is")
	meta["columns"] = 9
	file = FileAccess.open(folder.path_join("front.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(meta))
	file.close()
	var bad: TSpeciesBulk.Report = TSpeciesBulk.apply(project, TSpeciesBulk.scan(filled))
	check(bad.imported == 0 and bad.skipped.size() == 1 and bad.skipped[0]["reason"] == "APP_SPECIES_ART_ERROR_TIMELINE", "own json: one that does not fit the image is refused")


func _test_project_species() -> void:
	var project: String = base.path_join("with_new_species")
	var dex: String = project.path_join(TSpeciesArt.PROJECT_DEX)
	DirAccess.make_dir_recursive_absolute(dex)
	var shipped: String = ProjectSettings.globalize_path(BattleDex.DEX_DIR.path_join("species"))
	for file: String in ["pikachu.tres", "pikachualola.tres"]:
		DirAccess.copy_absolute(shipped.path_join(file), dex.path_join(file))
	var made: FileAccess = FileAccess.open(dex.path_join("voltrix.tres"), FileAccess.WRITE)
	made.store_string('[gd_resource type="Resource" format=3]\n\n[resource]\nname = "Voltrix"\nnum = 1100\nother_formes = PackedStringArray("Voltrix-Storm")\n')
	made.close()
	made = FileAccess.open(dex.path_join("voltrixstorm.tres"), FileAccess.WRITE)
	made.store_string('[gd_resource type="Resource" format=3]\n\n[resource]\nbase_species = "Voltrix"\nforme = "Storm"\nname = "Voltrix-Storm"\nnum = 1100\n')
	made.close()
	var index: Array = TSpeciesArt.species_index(project)
	var names: Array = []
	for entry: Variant in index:
		names.append((entry as Dictionary)["name"])
	check_eq(names, ["Pikachu", "Voltrix"], "project dex: its own species, a new one included")
	var forms: Array = []
	for form: Variant in (index[1] as Dictionary)["forms"]:
		forms.append((form as Dictionary)["name"])
	check_eq(forms, ["Voltrix", "Voltrix-Storm"], "project dex: the new species' forms")
	var root: String = TSpeciesBulk.make_template(base.path_join("project_template"), project)
	var folders: PackedStringArray = DirAccess.get_directories_at(root)
	check(folders.has("1100 Voltrix") and folders.has("1100 Voltrix-Storm") and folders.has("0025 Pikachu-Alola"), "template: folders for the project's species, new ones too")
	check(not folders.has("0006 Charizard"), "template: only the project's species")
	var sheet: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 1, 1))
	sheet.save_png(root.path_join("1100 Voltrix-Storm/front.png"))
	var report: TSpeciesBulk.Report = TSpeciesBulk.apply(project, TSpeciesBulk.scan(root, project))
	check_eq(report.imported, 1, "import: a new species' form")
	check(FileAccess.file_exists(project.path_join("assets/bw2/pokemon/animated/voltrixstorm/front.png")), "import: saved under its id")
	check(TSpeciesArt.species_index("").size() >= 1000, "without a project dex: Tessera's species")


func _test_background() -> void:
	var filled: String = base.path_join("many")
	var source: String = ProjectSettings.globalize_path(TSpeciesBulk.EXAMPLE_DIR).path_join("0025 Pikachu")
	var names: Array[String] = ["Bulbasaur", "Charmander", "Squirtle", "Eevee", "Snorlax", "Lucario", "Garchomp", "Zorua"]
	for species_name: String in names:
		var folder: String = filled.path_join(TSpeciesBulk.folder_name(1, species_name))
		DirAccess.make_dir_recursive_absolute(folder)
		for file: String in DirAccess.get_files_at(source):
			DirAccess.copy_absolute(source.path_join(file), folder.path_join(file))
	var project: String = base.path_join("many_project")
	var items: Array[TSpeciesBulk.Item] = TSpeciesBulk.scan(filled)
	var job: TSpeciesBulk.Job = TSpeciesBulk.Job.new(project, items)
	job.start()
	var deadline: int = Time.get_ticks_msec() + 60000
	while not job.done() and Time.get_ticks_msec() < deadline:
		await process_frame
	check(job.done(), "background: finished")
	check_eq(job.report.imported, names.size() * 10, "background: every file of every form")
	check_eq(job.report.species, names.size(), "background: every form")
	check(job.report.skipped.is_empty(), "background: nothing skipped (%s)" % str(job.report.skipped.slice(0, 2)))
	check_eq(job.progress(), job.total, "background: progress reaches the total")
	var art: TSpeciesArt = TSpeciesArt.new(project, "Lucario")
	check(FileAccess.file_exists(art.project_path(TSpeciesArt.Slot.FRONT, true, false)) and int(TSpeciesSheets.read_meta(art.project_path(TSpeciesArt.Slot.FRONT, false, false)).get("frame_count", 0)) > 1, "background: files and timelines written")
