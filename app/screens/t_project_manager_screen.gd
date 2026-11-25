class_name TProjectManagerScreen
extends TScreen
## Start screen: lists the recent projects and creates, opens, exports and deletes them.

var app_bar: TAppBar
var grid: TAdaptiveGrid
var empty_state: TEmptyState
var new_button: Button
var fab: Button
var count_label: Label
var _header: HBoxContainer


func _init(p_app: TesseraApp = null) -> void:
	super(p_app)
	var column := TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.title = "Tessera"
	app_bar.subtitle = "Grid RPG maker"
	app_bar.show_logo = true
	app_bar.add_action(&"settings", "Settings").pressed.connect(func() -> void: app.open_settings())
	column.add_child(app_bar)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var page := TContentColumn.new()
	page.padding_bottom = 112
	scroll.add_child(page)
	var body := TUi.vbox(TTokens.SPACE_XL)
	page.add_child(body)
	_header = TUi.hbox(TTokens.SPACE_M)
	body.add_child(_header)
	var titles := TUi.vbox(2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(titles)
	titles.add_child(TUi.label("Your projects", TTokens.TITLE))
	count_label = TUi.label("", TTokens.SECONDARY_TEXT)
	titles.add_child(count_label)
	new_button = TUi.button("New project", TTokens.PRIMARY_BUTTON, &"plus")
	new_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	new_button.pressed.connect(show_create_dialog)
	_header.add_child(new_button)
	grid = TAdaptiveGrid.new()
	grid.min_column_width = 340
	body.add_child(grid)
	empty_state = TEmptyState.new()
	empty_state.icon_name = &"tiles"
	empty_state.title = "No projects yet"
	empty_state.message = "Create your first game project. It is a normal Godot project you can also open in the Godot editor."
	empty_state.action_text = "Create project"
	empty_state.custom_minimum_size.y = 360
	empty_state.action_pressed.connect(show_create_dialog)
	body.add_child(empty_state)
	fab = TUi.button("New", TTokens.FAB_BUTTON, &"plus")
	fab.custom_minimum_size = Vector2(TTokens.TOUCH_COMFORT + 8, TTokens.TOUCH_COMFORT + 8)
	fab.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fab.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fab.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fab.offset_right = -TTokens.SPACE_L
	fab.offset_bottom = -TTokens.SPACE_L
	fab.tooltip_text = "New project"
	fab.pressed.connect(show_create_dialog)
	add_child(fab)
	resized.connect(_update_responsive)


func on_shown() -> void:
	refresh()
	_update_responsive()


func refresh() -> void:
	for child: Node in grid.get_children():
		child.queue_free()
		grid.remove_child(child)
	var projects := app.service.list_projects()
	for p: Dictionary in projects:
		var card := TProjectCard.new()
		card.set_project(String(p["name"]), String(p["path"]), int(p["last_opened"]))
		card.open_requested.connect(app.open_project)
		card.export_requested.connect(export_project)
		card.delete_requested.connect(confirm_delete)
		grid.add_child(card)
	var has_projects := not projects.is_empty()
	grid.visible = has_projects
	empty_state.visible = not has_projects
	count_label.text = ("1 project" if projects.size() == 1 else "%d projects" % projects.size()) if has_projects else "Start something new"
	_update_responsive()


func _update_responsive() -> void:
	var phone := is_phone()
	var has_projects := grid.visible
	new_button.visible = not phone and has_projects
	fab.visible = phone and has_projects
	fab.text = "" if phone else "New"


func show_create_dialog() -> TCreateProjectDialog:
	var dialog := TCreateProjectDialog.new(app.service, app.projects_dir, app.modules.project_templates())
	dialog.create_requested.connect(func(project_name: String, parent_dir: String, template_id: StringName) -> void:
		_create(dialog, project_name, parent_dir, template_id))
	dialog.open(self)
	return dialog


func _create(dialog: TCreateProjectDialog, project_name: String, parent_dir: String, template_id: StringName) -> void:
	var overlays: Array = []
	var template := app.modules.find_template(template_id)
	if not template.is_empty():
		overlays = template.get("overlays", [])
	var info := app.service.create_project(project_name, parent_dir, overlays)
	if info.is_empty():
		dialog.folder_field.error = app.service.last_error
		return
	dialog.close()
	TToast.show_message(self, "Created “%s”" % project_name, TToast.KIND_SUCCESS)
	app.open_project(String(info["path"]))


func confirm_delete(path: String) -> TConfirmDialog:
	var info := app.service.find_project(path)
	var project_name := String(info.get("name", path.get_file()))
	var dialog := TConfirmDialog.ask(self, "Delete “%s”?" % project_name,
		"This permanently deletes the folder %s and everything in it. Export a .zip first if you want a backup." % TUi.pretty_path(path),
		"Delete", true)
	dialog.confirmed.connect(func() -> void:
		if app.service.delete_project(path) == OK:
			TToast.show_message(self, "Deleted “%s”" % project_name)
		else:
			TToast.show_message(self, app.service.last_error, TToast.KIND_ERROR)
		refresh())
	return dialog


func export_project(path: String) -> String:
	var zip_path := app.service.default_zip_path(path) if app.exports_dir.is_empty() \
		else app.exports_dir.path_join(path.get_file() + ".zip")
	if app.service.export_zip(path, zip_path) != OK:
		TToast.show_message(self, app.service.last_error, TToast.KIND_ERROR)
		return ""
	var text := "Exported %s" % zip_path.get_file()
	if TProjectService.is_mobile():
		TToast.show_message(self, text, TToast.KIND_SUCCESS)
	else:
		TToast.show_message(self, "%s to %s" % [text, TUi.pretty_path(zip_path.get_base_dir())], TToast.KIND_SUCCESS, "Show",
			func() -> void: OS.shell_show_in_file_manager(zip_path), 6.0)
	return zip_path
