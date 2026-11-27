extends SceneTree
## godot --path . --resolution 1440x900 -s res://tests/ui/scene_lib/capture_map_editor.gd -- <output folder> [locale]

var out_dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/map_editor_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var base: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/map_editor_capture")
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
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Pokémon template", "path": ProjectSettings.globalize_path("res://templates/pokebw2")})
	app.push_screen(editor)
	await _frames(4)
	editor.open_map("res://maps/petalburg_city.tscn")
	await _frames(6)
	await _shot("01_petalburg_fit")
	editor.map_view.zoom_step(1)
	editor.map_view.set_grid(true)
	editor.show_tab_id(&"tiles")
	await _frames(6)
	await _shot("02_zoom_grid_layers")
	editor.open_map("res://maps/route_104.tscn")
	await _frames(6)
	await _shot("03_route_104")
	editor.open_map("res://maps/petalburg_city.tscn")
	await _frames(4)
	editor.map_view.zoom = 3.0
	editor.map_view.offset = Vector2(-200, -350)
	editor.show_tab_id(&"tiles")
	await _frames(4)
	editor.palette.stamp_chosen.emit(TTileStamp.from_atlas(0, Vector2i(0, 4), Vector2i(1, 5)))
	editor.palette.mark(editor.map_view.stamp)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(520, 420)
	editor.map_view._gui_input(motion)
	await _frames(6)
	await _shot("04_paint_tiles")
	editor.open_map("res://maps/test_map.tscn")
	await _frames(4)
	editor.map_view.zoom = 2.0
	editor.map_view.offset = Vector2(-500, -60)
	editor.set_active_layer(editor.map.layer("Collision"))
	editor.map_view.set_layer_visible("Behavior", true)
	editor.show_tab_id(&"tiles")
	await _frames(6)
	await _shot("05_collision")
	editor.set_active_layer(editor.map.layer("Behavior"))
	editor.show_tab_id(&"tiles")
	var pickers: Array[Node] = editor.find_children("*", "OptionButton", true, false)
	for node: Node in pickers:
		var picker: OptionButton = node as OptionButton
		if picker.item_count == 2:
			picker.select(1)
			picker.item_selected.emit(1)
	await _frames(6)
	await _shot("06_behavior")
	var sheet: String = ProjectSettings.globalize_path("res://templates/pokebw2/assets/emerald/tilesets/general_petalburg/anim_bottom.png")
	var water: Image = Image.load_from_file(sheet).get_region(Rect2i(0, 96, 64, 16))
	var water_file: String = base.path_join("water_sheet.png")
	DirAccess.make_dir_recursive_absolute(base)
	water.save_png(water_file)
	editor.set_active_layer(editor.map.layer("Ground"))
	var dialog: TDialog = editor.open_animation_dialog(water_file)
	await _frames(20)
	await _shot("07_animated_tile")
	dialog.close()
	editor.show_tab_id(&"effects")
	await _frames(20)
	await _shot("08_effects_tab")
	editor.open_map("res://maps/route_102.tscn")
	editor.show_tab_id(&"species_graphics")
	await _frames(40)
	await _shot("09_wild_pokemon")
	editor.open_map("res://maps/test_map.tscn")
	await _frames(10)
	editor.map_view.zoom = 3.0
	editor.map_view.offset = Vector2(-60, -180)
	editor.set_tool(TMapView.Tool.SELECT)
	editor.map_view.select_event(editor.map.event_named("Breeder"))
	await _frames(20)
	await _shot("10_events")
	editor.map_view.select_event(editor.map.event_named("door"))
	await _frames(20)
	await _shot("11_warp")
	editor.map_view.select_event(null)
	editor.open_map("res://maps/route_102.tscn")
	editor.show_tab_id(&"properties:APP_MAP_GROUP_POKEMON")
	await _frames(20)
	await _shot("12_map_properties")
	editor.show_tab_id(&"properties:APP_MAP_GROUP_CONNECTIONS")
	editor.map_view.zoom = 1.0
	editor.map_view.offset = Vector2(560, 260)
	editor.map_view.queue_redraw()
	await _frames(20)
	await _shot("13_connections")
	editor.show_tab_id(&"tiles")
	editor.set_maps_shown(false)
	await _frames(4)
	editor.map_view.fit()
	await _frames(20)
	await _shot("14_maps_hidden")
	editor.set_maps_shown(true)
	var dialog_new: TDialog = editor.open_new_map_dialog()
	await _frames(20)
	await _shot("15_new_map")
	dialog_new.close()
	var dialog_size: TDialog = editor.open_resize_dialog()
	await _frames(20)
	await _shot("16_resize")
	dialog_size.close()
	TProjectService.delete_dir(base)
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(name: String) -> void:
	await _frames(6)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
