class_name TProjectManagerScreen
extends TScreen
## Start screen: lists the recent projects and creates, opens, exports and deletes them.

var app_bar: TAppBar
var grid: TAdaptiveGrid
var empty_state: TEmptyState
var new_button: Button
var fab: Button
var demos_button: Button
var demo_runner: TDemoRunner
var demo_launch: bool = TDemoRunner.can_launch()
var demo_export_dir: String = ""
var count_label: Label
var _header: HBoxContainer


func _init(p_app: TesseraApp = null) -> void:
	super(p_app)
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.title = "Tessera"
	app_bar.subtitle = "APP_TAGLINE"
	app_bar.show_logo = true
	app_bar.add_action(&"settings", "APP_SETTINGS_TITLE").pressed.connect(func() -> void: app.open_settings())
	column.add_child(app_bar)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var page: TContentColumn = TContentColumn.new()
	page.padding_bottom = 112
	scroll.add_child(page)
	var body: VBoxContainer = TUi.vbox(TTokens.SPACE_XL)
	page.add_child(body)
	_header = TUi.hbox(TTokens.SPACE_M)
	body.add_child(_header)
	var titles: VBoxContainer = TUi.vbox(2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(titles)
	titles.add_child(TUi.label("APP_PROJECTS_TITLE", TTokens.TITLE))
	count_label = TUi.label("", TTokens.SECONDARY_TEXT)
	titles.add_child(count_label)
	new_button = TUi.button("APP_PROJECTS_NEW", TTokens.PRIMARY_BUTTON, &"plus")
	if app != null and not app.modules.demos().is_empty():
		demos_button = TUi.button("APP_DEMOS_TITLE", TTokens.SECONDARY_BUTTON, &"play")
		demos_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		demos_button.pressed.connect(show_demos)
		_header.add_child(demos_button)
	new_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	new_button.pressed.connect(show_create_dialog)
	_header.add_child(new_button)
	grid = TAdaptiveGrid.new()
	grid.min_column_width = 340
	body.add_child(grid)
	empty_state = TEmptyState.new()
	empty_state.icon_name = &"tiles"
	empty_state.title = "APP_PROJECTS_EMPTY_TITLE"
	empty_state.message = "APP_PROJECTS_EMPTY_MESSAGE"
	empty_state.action_text = "APP_PROJECTS_CREATE"
	empty_state.custom_minimum_size.y = 360
	empty_state.action_pressed.connect(show_create_dialog)
	body.add_child(empty_state)
	fab = TUi.button("APP_PROJECTS_NEW_SHORT", TTokens.FAB_BUTTON, &"plus")
	fab.custom_minimum_size = Vector2(TTokens.TOUCH_COMFORT + 8, TTokens.TOUCH_COMFORT + 8)
	fab.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fab.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fab.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fab.offset_right = -TTokens.SPACE_L
	fab.offset_bottom = -TTokens.SPACE_L
	fab.tooltip_text = "APP_PROJECTS_NEW"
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
	var projects: Array[Dictionary] = app.service.list_projects()
	for p: Dictionary in projects:
		var card: TProjectCard = TProjectCard.new()
		card.set_project(String(p["name"]), String(p["path"]), int(p["last_opened"]))
		card.open_requested.connect(app.open_project)
		card.export_requested.connect(export_project)
		card.delete_requested.connect(confirm_delete)
		grid.add_child(card)
	var has_projects: bool = not projects.is_empty()
	grid.visible = has_projects
	empty_state.visible = not has_projects
	if not has_projects:
		count_label.text = tr("APP_PROJECTS_START")
	elif projects.size() == 1:
		count_label.text = tr("APP_PROJECTS_COUNT_ONE")
	else:
		count_label.text = tr("APP_PROJECTS_COUNT").format({"count": projects.size()})
	_update_responsive()


func retranslate() -> void:
	if app != null and app.service != null:
		refresh()


func _update_responsive() -> void:
	var phone: bool = is_phone()
	var has_projects: bool = grid.visible
	new_button.visible = not phone and has_projects
	fab.visible = phone and has_projects
	fab.text = "" if phone else "APP_PROJECTS_NEW_SHORT"


func show_create_dialog() -> TCreateProjectDialog:
	var dialog: TCreateProjectDialog = TCreateProjectDialog.new(app.service, app.projects_dir, app.modules.project_templates())
	dialog.create_requested.connect(func(project_name: String, parent_dir: String, template_id: StringName, p_size: Vector2i) -> void:
		_create(dialog, project_name, parent_dir, template_id, p_size))
	dialog.open(self)
	return dialog


func _create(dialog: TCreateProjectDialog, project_name: String, parent_dir: String, template_id: StringName,
		p_size: Vector2i = Vector2i.ZERO) -> void:
	var overlays: Array = []
	var template: Dictionary = app.modules.find_template(template_id)
	if not template.is_empty():
		overlays = template.get("overlays", [])
	var screens: Dictionary = template.get("screens", {}) as Dictionary
	var art: PackedStringArray = PackedStringArray(template.get("art", []))
	var info: Dictionary = app.service.create_project(project_name, parent_dir, overlays, p_size, screens, art, template.get("settings", {}) as Dictionary)
	if info.is_empty():
		dialog.folder_field.error = app.service.last_error
		return
	dialog.close()
	TToast.show_message(self, tr("APP_PROJECTS_CREATED").format({"name": project_name}), TToast.KIND_SUCCESS)
	app.open_project(String(info["path"]))


func show_demos() -> TDemoDialog:
	var dialog: TDemoDialog = TDemoDialog.new(app.modules.demos())
	dialog.play_requested.connect(func(_demo: Dictionary, scene: Dictionary) -> void:
		dialog.close()
		play_inside(String(scene.get("play", ""))))
	dialog.project_requested.connect(func(demo: Dictionary, scene: Dictionary) -> void:
		dialog.close()
		play_demo(demo, String(scene.get("scene", ""))))
	dialog.open(self)
	return dialog


func play_inside(scene: String) -> TDemoSession:
	var session: TDemoSession = TDemoSession.start(get_tree(), scene)
	if session == null:
		TToast.show_message(self, tr("APP_DEMOS_FAILED").format({"error": scene}), TToast.KIND_ERROR)
	return session


func play_demo(demo: Dictionary, scene: String) -> bool:
	if demo_runner == null:
		demo_runner = TDemoRunner.new(app.service)
	var overlays: Array = app.modules.find_template(StringName(demo.get("template", ""))).get("overlays", [])
	if not demo_launch:
		return export_demo(demo, overlays, scene) != null
	var project: String = demo_runner.prepare(demo, overlays, scene)
	if project.is_empty() or not demo_runner.start(project, scene):
		TToast.show_message(self, tr("APP_DEMOS_FAILED").format({"error": demo_runner.last_error}), TToast.KIND_ERROR)
		return false
	TToast.show_message(self, tr("APP_DEMOS_PREPARING").format({"name": String(demo.get("name", ""))}))
	set_process(true)
	return true


func export_demo(demo: Dictionary, overlays: Array, scene: String) -> TDemoExportedDialog:
	var parent: String = demo_export_dir if not demo_export_dir.is_empty() else TDemoRunner.shared_dir(app.projects_dir)
	var project: String = demo_runner.export_to(parent, demo, overlays, scene)
	if project.is_empty():
		TToast.show_message(self, tr("APP_DEMOS_FAILED").format({"error": demo_runner.last_error}), TToast.KIND_ERROR)
		return null
	app.service.register(project, String(demo.get("name", "")))
	refresh()
	var dialog: TDemoExportedDialog = TDemoExportedDialog.new(project)
	dialog.open(self)
	return dialog


func _process(_delta: float) -> void:
	if demo_runner == null or demo_runner.poll() != TDemoRunner.State.IMPORTING:
		set_process(false)


func confirm_delete(path: String) -> TConfirmDialog:
	var info: Dictionary = app.service.find_project(path)
	var project_name: String = String(info.get("name", path.get_file()))
	var dialog: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_PROJECTS_DELETE_TITLE").format({"name": project_name}),
		tr("APP_PROJECTS_DELETE_MESSAGE").format({"path": TUi.pretty_path(path)}), "APP_PROJECTS_DELETE", true)
	dialog.confirmed.connect(func() -> void:
		if app.service.delete_project(path) == OK:
			TToast.show_message(self, tr("APP_PROJECTS_DELETED").format({"name": project_name}))
		else:
			TToast.show_message(self, app.service.last_error, TToast.KIND_ERROR)
		refresh())
	return dialog


func export_project(path: String) -> String:
	var zip_path: String = app.service.default_zip_path(path) if app.exports_dir.is_empty() \
		else app.exports_dir.path_join(path.get_file() + ".zip")
	if app.service.export_zip(path, zip_path) != OK:
		TToast.show_message(self, app.service.last_error, TToast.KIND_ERROR)
		return ""
	var file: String = zip_path.get_file()
	if TProjectService.is_mobile():
		TToast.show_message(self, tr("APP_PROJECTS_EXPORTED").format({"file": file}), TToast.KIND_SUCCESS)
	else:
		var text: String = tr("APP_PROJECTS_EXPORTED_TO").format({"file": file, "folder": TUi.pretty_path(zip_path.get_base_dir())})
		TToast.show_message(self, text, TToast.KIND_SUCCESS, "APP_PROJECTS_SHOW",
			func() -> void: OS.shell_show_in_file_manager(zip_path), 6.0)
	return zip_path
