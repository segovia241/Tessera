extends TTest

const SIZES: Array[Vector2i] = [Vector2i(360, 800), Vector2i(1280, 720)]

var base_dir: String = ""


func run() -> void:
	var own_project: PackedByteArray = FileAccess.get_file_as_bytes("res://project.godot")
	base_dir = OS.get_environment("HOME").path_join(".cache/tessera_tests/app_smoke")
	TProjectService.delete_dir(base_dir)
	DirAccess.make_dir_recursive_absolute(base_dir)
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", "")
	check_eq(main_scene, "res://app/main.tscn", "main scene configured")
	for s: Vector2i in SIZES:
		await _run_at(s)
	TProjectService.delete_dir(base_dir)
	check(FileAccess.get_file_as_bytes("res://project.godot") == own_project, "the app never rewrites its own project.godot")


func _frames(n: int = 3) -> void:
	for i: int in n:
		await process_frame


func _run_at(view_size: Vector2i) -> void:
	var tag: String = "%dx%d" % [view_size.x, view_size.y]
	var phone: bool = view_size.x < TTokens.PHONE_MAX_WIDTH
	var dir: String = base_dir.path_join(tag)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = view_size
	root.add_child(viewport)
	var app: TesseraApp = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = dir.path_join("projects.json")
	app.settings_path = dir.path_join("settings.cfg")
	app.locale_path = dir.path_join("locale.cfg")
	app.projects_dir = dir.path_join("projects")
	app.exports_dir = dir.path_join("exports")
	app.modules_dir = "res://tests/fixtures/modules"
	app.manage_window = false
	viewport.add_child(app)
	await _frames()
	check_eq(app.size, Vector2(view_size), "%s: app fills the viewport" % tag)
	var manager: TProjectManagerScreen = app.current_screen() as TProjectManagerScreen
	check(manager != null, "%s: project manager is the first screen" % tag)
	check(manager.empty_state.visible, "%s: empty state without projects" % tag)
	check(not "demos_button" in manager, "%s: no demos on the main screen (they are not part of the product)" % tag)

	var dialog: TCreateProjectDialog = manager.show_create_dialog()
	await _frames()
	check(dialog.is_open, "%s: create dialog open" % tag)
	check_eq(dialog.is_sheet, phone, "%s: create dialog sheet mode" % tag)
	check(dialog.template_picker != null, "%s: module template offered" % tag)
	check(dialog.draw_picker != null and dialog.selected_draw_mode() == TProjectService.DrawMode.HD, "%s: the drawing is offered, HD by default" % tag)
	if not phone:
		check(dialog.panel.size.x <= TTokens.DIALOG_MAX_WIDTH, "%s: dialog width capped" % tag)
		check(Rect2(Vector2.ZERO, app.size).encloses(dialog.panel.get_rect()), "%s: dialog inside the screen" % tag)
	dialog.name_field.text = ""
	dialog._on_submit()
	check(dialog.name_field.has_error(), "%s: empty name shows an error" % tag)
	dialog.name_field.text = "Smoke Game"
	dialog._on_submit()
	await _frames()
	var editor: TEditorScreen = app.current_screen() as TEditorScreen
	check(editor != null, "%s: editor opened after create" % tag)
	check(FileAccess.file_exists(dir.path_join("projects/Smoke Game/project.godot")), "%s: project on disk" % tag)
	var uses_pokemon: bool = DirAccess.dir_exists_absolute(editor.project_path().path_join("addons/tessera_pokebw2"))
	var module_tabs: int = 0
	for entry: Dictionary in editor.tab_entries:
		if entry.get("module") == &"pokebw2":
			module_tabs += 1
	check(editor.tab_entries.size() >= TEditorScreen.BUILTIN_TABS.size() + 2 and (module_tabs > 0) == uses_pokemon, "%s: built-in, properties and effects tabs; Pokémon tabs only when the project uses the module" % tag)
	var data_ids: Array[StringName] = []
	for entry: Dictionary in editor.data_entries:
		data_ids.append(StringName(entry.get("id")))
	check(editor.module_buttons[TEditorScreen.MODULE_DATA].visible == uses_pokemon and data_ids.has(&"marts") == uses_pokemon, "%s: the Data module (the marts) only with the Pokémon module" % tag)
	check(uses_pokemon == false or (editor.show_tab_id(&"marts") and editor.shown_module == TEditorScreen.MODULE_DATA and editor.show_tab_id(&"tiles") and editor.shown_module == TEditorScreen.MODULE_MAPS),
		"%s: a tab's id opens its module" % tag)
	if uses_pokemon:
		editor.show_tab_id(&"marts")
		await _frames()
		check(editor._data_body.get_child_count() > 0 and not (editor._data_body.get_child(0) is TEmptyState), "%s: the Data module's marts tab shows its panel" % tag)
		editor.show_tab_id(&"species_graphics")
		await _frames()
		check(editor._wide_shown and not editor._map_outer.visible and editor._wide_body.get_child_count() > 0, "%s: Wild Pokémon takes the map's place" % tag)
		editor.show_tab_id(&"tiles")
		await _frames()
		check(not editor._wide_shown and editor._map_outer.visible, "%s: and the map comes back" % tag)
	editor.show_tab_id(&"events")
	await _frames()
	check(editor.add_event_button is TIconButton and editor.add_event_button.text.is_empty(), "%s: Add event is an icon in the Events header" % tag)
	editor.show_tab_id(&"tiles")
	check_eq(editor.split.is_phone, phone, "%s: editor split mode" % tag)
	check_eq(editor.split.is_side_visible(), not phone, "%s: side panel default visibility" % tag)
	editor.split.toggle_side()
	await _frames()
	check_eq(editor.split.is_side_visible(), phone, "%s: side panel toggles" % tag)
	editor.tabs.buttons[2].emit_signal(&"pressed")
	await _frames()
	var controls: TProjectControlsScreen = editor.open_controls()
	await _frames()
	check(app.current_screen() == controls, "%s: controls page opens from the editor" % tag)
	check(controls.input.is_loaded(), "%s: controls page reads the new project" % tag)
	check(controls.input.validate().is_empty(), "%s: new project controls are valid" % tag)
	app.go_back()
	await _frames()
	check(app.current_screen() == editor, "%s: back from controls" % tag)
	app.go_back()
	await _frames()
	if phone:
		app.go_back()
		await _frames()
	check(app.current_screen() is TProjectManagerScreen, "%s: back returns to projects" % tag)
	check_eq(manager.grid.get_child_count(), 1, "%s: one project card" % tag)
	check_eq(manager.fab.visible, phone, "%s: FAB only on phone" % tag)
	check_eq(manager.new_button.visible, not phone, "%s: header button only on wide screens" % tag)

	var path: String = dir.path_join("projects/Smoke Game")
	var zip: String = manager.export_project(path)
	check(FileAccess.file_exists(zip), "%s: zip exported" % tag)
	await _frames()
	var toasts: Array = app.overlay.get_children().filter(func(n: Node) -> bool: return n is TToast)
	check(not toasts.is_empty(), "%s: toast shown" % tag)

	var confirm: TConfirmDialog = manager.confirm_delete(path)
	await _frames()
	check(confirm.is_open, "%s: confirm dialog open" % tag)
	check_eq(confirm.is_sheet, phone, "%s: confirm sheet mode" % tag)
	confirm.confirm_button.emit_signal(&"pressed")
	await _frames()
	check(not DirAccess.dir_exists_absolute(path), "%s: project deleted" % tag)
	check(manager.empty_state.visible, "%s: empty state again" % tag)

	app.open_settings()
	await _frames()
	var settings: TSettingsScreen = app.current_screen() as TSettingsScreen
	check(settings != null, "%s: settings open" % tag)
	var light_accent: Color = app.get_theme_color(&"accent", TTokens.COLORS_TYPE)
	settings.theme_picker.buttons[2].emit_signal(&"pressed")
	await _frames()
	check(app.is_dark, "%s: dark theme applied" % tag)
	check(app.get_theme_color(&"accent", TTokens.COLORS_TYPE) != light_accent, "%s: theme colors changed" % tag)
	settings.scale_picker.buttons[2].emit_signal(&"pressed")
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load(app.settings_path), OK, "%s: settings saved" % tag)
	check_eq(String(cfg.get_value("ui", "theme_mode", "")), "dark", "%s: theme persisted" % tag)
	check_eq(float(cfg.get_value("ui", "scale", 0.0)), TAppSettings.SCALES[2], "%s: scale persisted" % tag)
	app.go_back()
	await _frames()
	check(app.current_screen() is TProjectManagerScreen, "%s: back from settings" % tag)
	viewport.queue_free()
	await _frames()
