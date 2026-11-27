extends SceneTree
## godot --path . --resolution 1440x900 -s res://tests/ui/scene_lib/capture_species_graphics.gd -- <output folder>

const FIXTURES: String = "res://tests/fixtures/species_art"

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/species_graphics/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var base: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/species_graphics/capture")
	TProjectService.delete_dir(base)
	DirAccess.make_dir_recursive_absolute(base.path_join("project"))
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base.path_join("projects.json")
	app.settings_path = base.path_join("settings.cfg")
	app.locale_path = base.path_join("locale.cfg")
	app.projects_dir = base.path_join("projects")
	app.exports_dir = base.path_join("exports")
	app.manage_window = false
	root.add_child(app)
	await _frames(4)
	if args.size() > 1:
		TLocale.set_locale(args[1])
	var screen: TSpeciesGraphicsScreen = TSpeciesGraphicsScreen.new(app, base.path_join("project"))
	app.push_screen(screen)
	await _frames(4)
	await _shot("01_empty")
	screen.search.text = "char"
	screen._filter("char")
	screen.select_species("Charizard")
	await _frames(20)
	await _shot("02_charizard")
	screen.shiny_toggle.button_pressed = true
	await _frames(20)
	await _shot("03_charizard_shiny")
	screen.select_species("Pikachu")
	screen.choose_file(TSpeciesArt.Slot.FRONT, ProjectSettings.globalize_path(FIXTURES.path_join("anim.gif")))
	screen.choose_file(TSpeciesArt.Slot.BACK, ProjectSettings.globalize_path(FIXTURES.path_join("sheet_3_of_4.png")))
	screen.choose_cry(ProjectSettings.globalize_path(FIXTURES.path_join("cry.wav")))
	await _frames(20)
	await _shot("04_pikachu_pending")
	screen.discard()
	screen.select_species("Charizard")
	screen.show_page(1)
	await _frames(10)
	await _shot("05_charizard_dex")
	screen.show_page(2)
	await _frames(10)
	await _shot("05b_charizard_map")
	screen.show_page(0)
	var dialog: TDialog = screen.open_bulk()
	await _frames(10)
	await _shot("06_bulk_dialog")
	dialog.close()
	var filled: String = base.path_join("filled")
	TSpeciesBulk.copy_example(filled)
	screen.bulk_import(TSpeciesBulk.scan(filled))
	screen.select_species("Pikachu")
	await _frames(30)
	await _shot("07_bulk_imported")
	var many: String = base.path_join("many")
	var source: String = filled.path_join("0025 Pikachu")
	for i: int in 30:
		var folder: String = many.path_join(TSpeciesBulk.folder_name(1, str((screen.index[i] as Dictionary)["name"])))
		DirAccess.make_dir_recursive_absolute(folder)
		for file: String in DirAccess.get_files_at(source):
			DirAccess.copy_absolute(source.path_join(file), folder.path_join(file))
	screen.bulk_import_in_background(TSpeciesBulk.scan(many))
	await _frames(20)
	await _shot("08_bulk_progress")
	while screen.progress_bar != null:
		await process_frame
	TProjectService.delete_dir(base)
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(6)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
