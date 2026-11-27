class_name TEditorScreen
extends TScreen
## Editor of an open project: app bar, the map view and a side panel that becomes a bottom sheet
## on phones. The side panel's tabs: Maps (the project's maps; choosing one opens it), Layers
## (show or hide each layer, the grid), Tiles, then the tabs of the modules (`TModuleRegistry`).
## The map view's shortcuts work from anywhere in the screen (`TMapView`).

const BUILTIN_TABS: Array[Dictionary] = [
	{"id": &"maps", "title": "APP_EDITOR_TAB_MAPS", "icon": &"map"},
	{"id": &"layers", "title": "APP_EDITOR_TAB_LAYERS", "icon": &"layers"},
	{"id": &"tiles", "title": "APP_EDITOR_TAB_TILES", "icon": &"grid"},
]

var project: Dictionary = {}
var app_bar: TAppBar
var split: TAdaptiveSplit
var map_view: TMapView
var map_empty: TEmptyState
var status_label: Label
var tabs: TSegmented
var tab_entries: Array[Dictionary] = []
var panel_toggle: TIconButton
var maps: PackedStringArray = PackedStringArray()
var map: TEditorMap = null
var _tab_body: VBoxContainer
var _shown_tab: int = 0
var _cell_text: String = ""


func _init(p_app: TesseraApp = null, p_project: Dictionary = {}) -> void:
	super(p_app)
	project = p_project
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	app_bar = TAppBar.new()
	app_bar.show_back = true
	app_bar.title = String(project.get("name", "APP_EDITOR_PROJECT"))
	app_bar.subtitle = TUi.pretty_path(project_path())
	app_bar.back_pressed.connect(func() -> void: app.pop_screen())
	var play: TIconButton = app_bar.add_action(&"play", "APP_EDITOR_PLAY")
	play.disabled = true
	if not TProjectService.is_mobile():
		app_bar.add_action(&"folder", "APP_EDITOR_SHOW_FOLDER").pressed.connect(func() -> void:
			OS.shell_show_in_file_manager(project_path()))
	app_bar.add_action(&"gamepad", "APP_CONTROLS_OPEN").pressed.connect(open_controls)
	panel_toggle = app_bar.add_action(&"panel", "APP_EDITOR_TOGGLE_PANEL")
	column.add_child(app_bar)
	split = TAdaptiveSplit.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(split)
	panel_toggle.pressed.connect(split.toggle_side)
	split.main_area.add_child(_build_map_area())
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
	maps = TEditorMap.list(project_path())
	_show_tab(0)
	if not maps.is_empty():
		open_map(maps[0])


func project_path() -> String:
	return String(project.get("path", ""))


func _build_map_area() -> Control:
	var area: VBoxContainer = TUi.vbox(0)
	area.set_anchors_preset(Control.PRESET_FULL_RECT)
	var stack: Control = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(stack)
	map_view = TMapView.new()
	map_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_view.hovered.connect(_on_hovered)
	map_view.zoom_changed.connect(func(_z: float) -> void: _update_status())
	stack.add_child(map_view)
	map_empty = TEmptyState.new()
	map_empty.icon_name = &"map"
	map_empty.title = "APP_EDITOR_NO_MAPS"
	map_empty.message = "APP_EDITOR_NO_MAPS_MESSAGE"
	map_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.add_child(map_empty)
	var bar: PanelContainer = PanelContainer.new()
	bar.theme_type_variation = TTokens.TOOLBAR
	status_label = TUi.label("", TTokens.CAPTION)
	status_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar.add_child(status_label)
	area.add_child(bar)
	return area


## Opens a map of the project (its `res://` path) in the view. False when it cannot be read.
func open_map(res_path: String) -> bool:
	var loaded: TEditorMap = TEditorMap.load_from(project_path(), res_path)
	if loaded == null:
		TToast.show_message(self, tr("APP_EDITOR_MAP_UNREADABLE").format({"map": res_path.get_file()}), TToast.KIND_ERROR)
		return false
	map = loaded
	map_view.show_map(map)
	map_empty.visible = false
	_cell_text = ""
	_update_status()
	if tab_entries[_shown_tab].get("id") in [&"maps", &"layers"]:
		_show_tab(_shown_tab)
	return true


func _on_hovered(cell: Vector2i, inside: bool) -> void:
	_cell_text = "%d, %d" % [cell.x, cell.y] if inside else ""
	_update_status()


func _update_status() -> void:
	if map == null:
		status_label.text = ""
		return
	var size_cells: Vector2i = map.bounds().size
	var parts: PackedStringArray = [map.res_path.get_file().get_basename(), "%d×%d" % [size_cells.x, size_cells.y], "%d%%" % roundi(map_view.zoom * 100.0)]
	if not _cell_text.is_empty():
		parts.append(_cell_text)
	status_label.text = "  ·  ".join(parts)


func _show_tab(index: int) -> void:
	_shown_tab = index
	for child: Node in _tab_body.get_children():
		child.queue_free()
	var entry: Dictionary = tab_entries[index]
	var panel: Control = null
	match entry.get("id"):
		&"maps":
			panel = _maps_panel()
		&"layers":
			panel = _layers_panel()
	if panel == null and entry.has("module") and app != null:
		var module: TAppModule = app.modules.get_module(StringName(entry["module"]))
		if module != null:
			panel = module.create_editor_panel(StringName(entry["id"]), project_path())
	if panel == null:
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = StringName(entry.get("icon", &"tiles"))
		empty.title = String(entry.get("title", ""))
		empty.message = "APP_EDITOR_NOTHING"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel = empty
	_tab_body.add_child(panel)


func _maps_panel() -> Control:
	if maps.is_empty():
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = &"map"
		empty.title = "APP_EDITOR_NO_MAPS"
		empty.message = "APP_EDITOR_NO_MAPS_MESSAGE"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		return empty
	var list: ItemList = ItemList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for res_path: String in maps:
		list.add_item(res_path.trim_prefix("res://").trim_prefix("maps/").get_basename())
		list.set_item_tooltip(list.item_count - 1, res_path)
		if map != null and map.res_path == res_path:
			list.select(list.item_count - 1)
	list.item_selected.connect(func(i: int) -> void: open_map(maps[i]))
	return list


func _layers_panel() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	if map == null:
		return box
	for i: int in range(map.layers.size() - 1, -1, -1):
		var layer: TEditorMap.Layer = map.layers[i]
		var check: CheckBox = CheckBox.new()
		check.text = layer.name
		check.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		check.button_pressed = map_view.is_layer_visible(layer.name) and not layer.data
		check.disabled = layer.data
		check.tooltip_text = "APP_EDITOR_LAYER_DATA" if layer.data else ""
		check.toggled.connect(func(on: bool) -> void: map_view.set_layer_visible(layer.name, on))
		box.add_child(check)
	var grid: CheckButton = CheckButton.new()
	grid.text = "APP_EDITOR_GRID"
	grid.button_pressed = map_view.show_grid
	grid.toggled.connect(map_view.set_grid)
	box.add_child(grid)
	return box


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and map != null and map_view.handle_shortcut(key):
		get_viewport().set_input_as_handled()
		if key.keycode == KEY_G and tab_entries[_shown_tab].get("id") == &"layers":
			_show_tab(_shown_tab)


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
