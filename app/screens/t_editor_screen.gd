class_name TEditorScreen
extends TScreen
## Placeholder editor of an open project: app bar, map area and a side panel that becomes a bottom
## sheet on phones. Module tabs from [TModuleRegistry] are appended to the panel tabs.

const BUILTIN_TABS: Array[Dictionary] = [
	{"id": &"tiles", "title": "APP_EDITOR_TAB_TILES", "icon": &"grid"},
	{"id": &"layers", "title": "APP_EDITOR_TAB_LAYERS", "icon": &"layers"},
]

var project: Dictionary = {}
var app_bar: TAppBar
var split: TAdaptiveSplit
var map_canvas: TMapCanvas
var tabs: TSegmented
var tab_entries: Array[Dictionary] = []
var panel_toggle: TIconButton
var _tab_body: VBoxContainer


func _init(p_app: TesseraApp = null, p_project: Dictionary = {}) -> void:
	super(p_app)
	project = p_project
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.show_back = true
	app_bar.title = String(project.get("name", "APP_EDITOR_PROJECT"))
	app_bar.subtitle = TUi.pretty_path(String(project.get("path", "")))
	app_bar.back_pressed.connect(func() -> void: app.pop_screen())
	var play: TIconButton = app_bar.add_action(&"play", "APP_EDITOR_PLAY")
	play.disabled = true
	if not TProjectService.is_mobile():
		app_bar.add_action(&"folder", "APP_EDITOR_SHOW_FOLDER").pressed.connect(func() -> void:
			OS.shell_show_in_file_manager(String(project.get("path", ""))))
	app_bar.add_action(&"gamepad", "APP_CONTROLS_OPEN").pressed.connect(open_controls)
	panel_toggle = app_bar.add_action(&"panel", "APP_EDITOR_TOGGLE_PANEL")
	column.add_child(app_bar)
	split = TAdaptiveSplit.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(split)
	panel_toggle.pressed.connect(split.toggle_side)
	map_canvas = TMapCanvas.new()
	map_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.main_area.add_child(map_canvas)
	var empty: TEmptyState = TEmptyState.new()
	empty.icon_name = &"map"
	empty.title = "APP_EDITOR_NO_MAPS"
	empty.message = "APP_EDITOR_NO_MAPS_MESSAGE"
	empty.action_text = "APP_EDITOR_NEW_MAP"
	empty.action_pressed.connect(func() -> void:
		TToast.show_message(self, tr("APP_EDITOR_MAP_SOON")))
	map_canvas.add_child(empty)
	tab_entries.assign(BUILTIN_TABS)
	if app != null and app.modules != null:
		tab_entries.append_array(app.modules.editor_tabs())
	var names: PackedStringArray = PackedStringArray()
	for t: Dictionary in tab_entries:
		names.append(String(t.get("title", "")))
	tabs = TSegmented.new()
	tabs.options = names
	tabs.selected_changed.connect(_show_tab)
	split.side_content.add_child(tabs)
	_tab_body = TUi.vbox(TTokens.SPACE_M)
	_tab_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.side_content.add_child(_tab_body)
	_show_tab(0)


func _show_tab(index: int) -> void:
	for child: Node in _tab_body.get_children():
		child.queue_free()
	var entry: Dictionary = tab_entries[index]
	var panel: Control = null
	if entry.has("module") and app != null:
		var module: TAppModule = app.modules.get_module(StringName(entry["module"]))
		if module != null:
			panel = module.create_editor_panel(StringName(entry["id"]), String(project.get("path", "")))
	if panel == null:
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = StringName(entry.get("icon", &"tiles"))
		empty.title = String(entry.get("title", ""))
		empty.message = "APP_EDITOR_NOTHING"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel = empty
	_tab_body.add_child(panel)


func open_controls() -> TProjectControlsScreen:
	var screen: TProjectControlsScreen = TProjectControlsScreen.new(app, project)
	if app != null:
		app.push_screen(screen)
	return screen


func handle_back() -> bool:
	if split.is_phone and split.is_side_visible():
		split.set_side_open(false)
		return true
	return false
