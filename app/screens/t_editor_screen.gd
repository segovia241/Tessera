class_name TEditorScreen
extends TScreen
## Editor of an open project: app bar, then a rail of the editor's modules on the left. Maps: the
## map list, the map view with the tile palette under it, and a side panel (a bottom sheet on
## phones) with the tabs: Tiles (the layers), Events, the map property groups, Effects and the
## modules' map tabs. Data: the modules' tabs that are not about one map (`"area": &"data"` in
## `TAppModule.editor_tabs`), such as the marts.
## The map view's shortcuts work from anywhere in the screen (`TMapView`); tools as porymap:
## N pencil, B bucket, E eyedropper, Ctrl+Z / Ctrl+Y (or Ctrl+Shift+Z) undo / redo, Ctrl+S save.
## Leaving a map with unsaved changes asks first.
@warning_ignore_start("integer_division")

## Wide enough for the five tabs and the palettes at 2x.
const SIDE_WIDTH: int = 420
## The tabs across the top, each its own page in the right panel, as porymap: tiles (layers and
## palette), events, then a tab per group of map properties (place, music and weather, rules, the
## modules' groups, connections), step effects, and the modules' tabs.
const BUILTIN_TABS: Array[Dictionary] = [
	{"id": &"tiles", "title": "APP_EDITOR_TAB_TILES", "icon": &"grid"},
	{"id": &"collision", "title": "APP_EDITOR_TAB_COLLISION", "icon": &"layers"},
	{"id": &"events", "title": "APP_EDITOR_TAB_EVENTS", "icon": &"pointer"},
]
const EFFECTS_TAB: Dictionary = {"id": &"effects", "title": "APP_EDITOR_TAB_EFFECTS", "icon": &"layers"}
## The map's properties, every group in a section that folds (place, music and weather, rules, the
## modules' groups, connections). `show_tab_id(PROPERTY_TAB + group)` opens it on that group.
const PROPERTIES_TAB: Dictionary = {"id": &"properties", "title": "APP_EDITOR_TAB_PROPERTIES", "icon": &"map"}
const PROPERTY_TAB: String = "properties:"
## The editor's modules on the rail: id, icon and title.
const MODULE_MAPS: StringName = &"maps"
const MODULE_DATA: StringName = &"data"
## Height the tile palette under the map starts with.
const PALETTE_HEIGHT: int = 240
## Width of the map list on the left.
const MAPS_WIDTH: float = 200.0
const EVENT_ICON: int = 32
## Whether the map list shows (kept while the app runs).
## Whether the map list shows; on a phone or tablet it starts hidden so the map takes the screen.
static var maps_shown: bool = not OS.has_feature("mobile")

## Starts the project's game (the toolbar's Play, F5).
var play_runner: TProjectRunner = null
var play_button: TIconButton = null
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
var tool_buttons: Array[TIconButton] = []
var undo_button: TIconButton
var add_event_button: Button
var inspector: TEventInspector = null
var maps_dock: Control = null
var maps_list: ItemList = null
var maps_filter: LineEdit = null
var maps_toggle: TIconButton = null
var events_list: ItemList = null
var _listed_maps: PackedStringArray = PackedStringArray()
var _listed_events: Array[TMapEvent] = []
var _syncing_tool: bool = false
var properties_panel: TMapPropertiesPanel = null
var redo_button: TIconButton
var save_button: TIconButton
var more_button: TIconButton
const MORE_PLAYER_VIEW: int = 0
const MORE_RULER: int = 1
const MORE_GRID: int = 2
const MORE_HISTORY: int = 3
var palette: TTilePalette = null
## The tile palette under the map, shown with the Tiles tab: its caption, sheet picker and scroll.
var palette_dock: Control = null
var _palette_caption: Label = null
var _palette_picker: OptionButton = null
var _palette_scroll: ScrollContainer = null
var _palette_animated: Button = null
var _palette_ids: Array[int] = []
## Where the palette was scrolled for each tile set and sheet ("path:source"), kept when the layer
## or the sheet changes.
var _palette_scrolls: Dictionary[String, Vector2] = {}
var _palette_key: String = ""
var resize_button: TIconButton = null
## Whether the Collision tab is shown (the data layers painted and drawn), and the layers each tab
## paints, kept when the other one is shown.
var collision_mode: bool = false
var _tile_layer_name: String = ""
var _data_layer_name: String = "Collision"
## The rail's modules and the pages they show.
var module_buttons: Dictionary[StringName, TIconButton] = {}
var module_pages: Dictionary[StringName, Control] = {}
var shown_module: StringName = MODULE_MAPS
## The Data module's tabs (module tabs with `"area": &"data"`) and its page.
var data_entries: Array[Dictionary] = []
var data_tabs: TSegmented = null
var _data_body: VBoxContainer = null
var _tool_group: ButtonGroup = ButtonGroup.new()

const TOOLS: Array[Dictionary] = [
	{"tool": TMapView.Tool.PENCIL, "icon": &"pencil", "tip": "APP_EDITOR_TOOL_PENCIL", "key": KEY_N},
	{"tool": TMapView.Tool.BUCKET, "icon": &"bucket", "tip": "APP_EDITOR_TOOL_BUCKET", "key": KEY_B},
	{"tool": TMapView.Tool.EYEDROPPER, "icon": &"eyedropper", "tip": "APP_EDITOR_TOOL_EYEDROPPER", "key": KEY_E},
	{"tool": TMapView.Tool.SELECT, "icon": &"pointer", "tip": "APP_EDITOR_TOOL_SELECT", "key": KEY_V},
]
## What "Add event" offers: a key, the label and how the event is made.
const NEW_EVENTS: Array[Dictionary] = [
	{"id": &"character", "label": "APP_EVENT_NEW_CHARACTER", "base": "NPC"},
	{"id": &"sign", "label": "APP_EVENT_NEW_SIGN", "base": "Sign"},
	{"id": &"warp", "label": "APP_EVENT_NEW_WARP", "base": "warp"},
]


func _init(p_app: TesseraApp = null, p_project: Dictionary = {}) -> void:
	super(p_app)
	project = p_project
	var column: VBoxContainer = TUi.vbox(0)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(column)
	theme = TUi.load_dense_theme(app.is_dark if app != null else true)
	if app != null:
		app.theme_applied.connect(func(dark: bool) -> void: theme = TUi.load_dense_theme(dark))
	app_bar = TAppBar.new()
	app_bar.show_back = true
	app_bar.title = String(project.get("name", "APP_EDITOR_PROJECT"))
	app_bar.subtitle = TUi.pretty_path(project_path())
	app_bar.back_pressed.connect(func() -> void:
		if not handle_back():
			app.pop_screen())
	play_button = app_bar.add_action(&"play", "APP_EDITOR_PLAY")
	play_button.tooltip_text = "%s (F5)" % tr("APP_EDITOR_PLAY")
	play_button.pressed.connect(play_project)
	if not TProjectService.is_mobile():
		app_bar.add_action(&"folder", "APP_EDITOR_SHOW_FOLDER").pressed.connect(func() -> void:
			OS.shell_show_in_file_manager(project_path()))
	app_bar.add_action(&"gamepad", "APP_CONTROLS_OPEN").pressed.connect(open_controls)
	panel_toggle = app_bar.add_action(&"panel", "APP_EDITOR_TOGGLE_PANEL")
	column.add_child(app_bar)
	if app != null and app.modules != null:
		TMapEvent.component_scripts.merge(app.modules.event_components(project_path()), true)
	tab_entries.assign(BUILTIN_TABS)
	tab_entries.append(PROPERTIES_TAB)
	tab_entries.append(EFFECTS_TAB)
	if app != null and app.modules != null:
		for entry: Dictionary in app.modules.editor_tabs(project_path()):
			if entry.get("area", MODULE_MAPS) == MODULE_DATA:
				data_entries.append(entry)
			else:
				tab_entries.append(entry)
	var names: PackedStringArray = PackedStringArray()
	for t: Dictionary in tab_entries:
		names.append(String(t.get("title", "")))
	var tab_scroll: ScrollContainer = ScrollContainer.new()
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tab_row: MarginContainer = TUi.margin(0)
	tab_row.add_theme_constant_override("margin_left", TTokens.SPACE_S)
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs = TSegmented.new()
	tabs.compact = true
	tabs.expand = false
	tabs.options = names
	tabs.selected_changed.connect(_show_tab)
	tab_row.add_child(tabs)
	tab_scroll.add_child(tab_row)
	var body: HBoxContainer = TUi.hbox(0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	body.add_child(_build_rail())
	var maps_page: VBoxContainer = TUi.vbox(0)
	maps_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(maps_page)
	module_pages[MODULE_MAPS] = maps_page
	maps_page.add_child(tab_scroll)
	split = TAdaptiveSplit.new()
	split.side_width = SIDE_WIDTH
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	maps_page.add_child(split)
	if not data_entries.is_empty():
		var data_page: Control = _build_data_page()
		data_page.visible = false
		body.add_child(data_page)
		module_pages[MODULE_DATA] = data_page
	module_buttons[MODULE_DATA].visible = not data_entries.is_empty()
	panel_toggle.pressed.connect(split.toggle_side)
	split.breakpoint_changed.connect(func(_b: TTokens.Breakpoint) -> void:
		if (split.is_phone or split.is_drawer) and maps_dock != null and maps_dock.visible:
			set_maps_shown(false))
	split.main_area.add_child(_build_map_area())
	_tab_body = TUi.vbox(TTokens.SPACE_M)
	_tab_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.side_content.add_child(_tab_body)
	maps = TEditorMap.list(project_path())
	_fill_maps_list()
	_show_tab(0)
	if not maps.is_empty():
		open_map(maps[0])


## The rail of the editor's modules: Maps, and Data when a module has tabs that are not about a map.
func _build_rail() -> Control:
	var rail: PanelContainer = PanelContainer.new()
	rail.theme_type_variation = TTokens.TOOLBAR
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	rail.add_child(box)
	var group: ButtonGroup = ButtonGroup.new()
	for entry: Array in [[MODULE_MAPS, &"map", "APP_EDITOR_MODULE_MAPS"], [MODULE_DATA, &"layers", "APP_EDITOR_MODULE_DATA"]]:
		var button: TIconButton = TIconButton.new()
		button.icon_name = entry[1]
		button.tooltip_text = str(entry[2])
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = entry[0] == MODULE_MAPS
		button.pressed.connect(show_module.bind(entry[0] as StringName))
		box.add_child(button)
		module_buttons[entry[0] as StringName] = button
	return rail


## Shows one of the rail's modules.
func show_module(id: StringName) -> bool:
	if not module_pages.has(id):
		return false
	shown_module = id
	for key: StringName in module_pages:
		module_pages[key].visible = key == id
	module_buttons[id].set_pressed_no_signal(true)
	if id == MODULE_DATA and _data_body != null and _data_body.get_child_count() == 0:
		_show_data_tab(0)
	return true


## The Data module's page: its tabs across the top and the chosen tab's panel.
func _build_data_page() -> Control:
	var page: VBoxContainer = TUi.vbox(0)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var names: PackedStringArray = PackedStringArray()
	for entry: Dictionary in data_entries:
		names.append(String(entry.get("title", "")))
	var row: MarginContainer = TUi.margin(0)
	row.add_theme_constant_override("margin_left", TTokens.SPACE_S)
	data_tabs = TSegmented.new()
	data_tabs.compact = true
	data_tabs.expand = false
	data_tabs.options = names
	data_tabs.selected_changed.connect(_show_data_tab)
	row.add_child(data_tabs)
	page.add_child(row)
	var margin: MarginContainer = TUi.margin(TTokens.SPACE_M)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(margin)
	_data_body = TUi.vbox(TTokens.SPACE_M)
	_data_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(_data_body)
	return page


func _show_data_tab(index: int) -> void:
	for child: Node in _data_body.get_children():
		child.queue_free()
	var entry: Dictionary = data_entries[index]
	var panel: Control = null
	if entry.has("module") and app != null:
		var module: TAppModule = app.modules.get_module(StringName(entry["module"]))
		if module != null:
			panel = module.create_editor_panel(StringName(entry["id"]), project_path())
	if panel == null:
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = StringName(entry.get("icon", &"layers"))
		empty.title = String(entry.get("title", ""))
		empty.message = "APP_EDITOR_NOTHING"
		panel = empty
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_data_body.add_child(panel)


## Plays the project: saves the open map, then imports the project and starts its game in a separate
## engine process (`TProjectRunner`), from its main scene. Where other projects cannot be
## started from here (a phone, an exported app) it says so: open the project in Godot to play it.
func play_project() -> bool:
	if not TProjectRunner.can_launch():
		TToast.show_message(self, tr("APP_EDITOR_PLAY_UNAVAILABLE"), TToast.KIND_ERROR)
		return false
	if project_path().is_empty() or not save_map():
		return false
	if play_runner == null:
		play_runner = TProjectRunner.new(app.service if app != null else null)
	if play_runner.poll() == TProjectRunner.State.IMPORTING:
		return false
	if not play_runner.start(project_path(), ""):
		TToast.show_message(self, tr("APP_EDITOR_PLAY_FAILED"), TToast.KIND_ERROR)
		return false
	TToast.show_message(self, tr("APP_EDITOR_PLAY_STARTING"))
	if play_button != null:
		play_button.disabled = true
	_poll_play()
	return true


func _poll_play() -> void:
	while play_runner != null and is_inside_tree() and play_runner.poll() == TProjectRunner.State.IMPORTING:
		await get_tree().create_timer(0.25).timeout
	if play_runner != null and play_button != null and is_instance_valid(play_button):
		play_button.disabled = false


func project_path() -> String:
	return String(project.get("path", ""))


func _build_map_area() -> Control:
	var row: HBoxContainer = TUi.hbox(0)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_child(_build_maps_dock())
	var area: VBoxContainer = TUi.vbox(0)
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(area)
	var stack: Control = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(stack)
	map_view = TMapView.new()
	map_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_view.hovered.connect(_on_hovered)
	map_view.zoom_changed.connect(func(_z: float) -> void: _update_status())
	map_view.edited.connect(_on_edited)
	map_view.stamp_picked.connect(func(picked: TTileStamp) -> void:
		set_tool(TMapView.Tool.PENCIL)
		if palette != null:
			palette.mark(picked))
	map_view.event_selected.connect(_on_event_selected)
	map_view.warp_opened.connect(open_warp_target)
	map_view.neighbour_opened.connect(ask_open_map)
	stack.add_child(map_view)
	area.add_child(_build_toolbar())
	area.remove_child(stack)
	var map_and_palette: VSplitContainer = VSplitContainer.new()
	map_and_palette.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_and_palette.add_child(stack)
	map_and_palette.add_child(_build_palette_dock())
	map_and_palette.split_offset = -PALETTE_HEIGHT
	area.add_child(map_and_palette)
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
	return row


## The map list on the left (porymap's): a filter and the project's maps. Ctrl + B or the toolbar's
## first button hides it to give the map more room.
func _build_maps_dock() -> Control:
	var dock: PanelContainer = PanelContainer.new()
	dock.theme_type_variation = TTokens.TOOLBAR
	dock.custom_minimum_size = Vector2(MAPS_WIDTH, 0)
	dock.visible = maps_shown
	maps_dock = dock
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	dock.add_child(box)
	maps_filter = LineEdit.new()
	maps_filter.placeholder_text = "APP_EDITOR_FILTER_MAPS"
	maps_filter.clear_button_enabled = true
	maps_filter.text_changed.connect(func(_t: String) -> void: _fill_maps_list())
	box.add_child(maps_filter)
	maps_list = ItemList.new()
	maps_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	maps_list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	maps_list.item_selected.connect(func(i: int) -> void:
		ask_open_map(_listed_maps[i])
		if OS.has_feature("mobile"):
			set_maps_shown(false))
	box.add_child(maps_list)
	var create: Button = TUi.button("APP_EDITOR_NEW_MAP", TTokens.SECONDARY_BUTTON, &"plus")
	create.pressed.connect(open_new_map_dialog)
	box.add_child(create)
	return dock


## The tile new cells get when a map is made or grows: the pencil's tile when it paints a tile
## layer, else the first tile of the first tile layer.
func fill_tile() -> TTileCells.Tile:
	if map == null:
		return null
	var active: TEditorMap.Layer = map_view.active_layer
	if active != null and not active.data and map_view.stamp != null and map_view.stamp.tiles.has(Vector2i.ZERO):
		return map_view.stamp.tiles[Vector2i.ZERO]
	var layer: TEditorMap.Layer = _first_tile_layer()
	if layer == null or layer.tile_set.sources.is_empty():
		return null
	var first: int = layer.tile_set.sources.keys()[0]
	var source: TEditorTileSet.Source = layer.tile_set.sources[first]
	return TTileCells.Tile.make(first, source.tiles[0] if not source.tiles.is_empty() else Vector2i.ZERO)


## Asks a name and size for a new map made from the open one.
func open_new_map_dialog() -> TDialog:
	if map == null:
		return null
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_NEW_MAP"
	dialog.content.add_child(TUi.wrapped_label(tr("APP_EDITOR_NEW_MAP_FROM").format({"map": map.res_path.get_file().get_basename()}), TTokens.SECONDARY_TEXT))
	var name_field: LineEdit = LineEdit.new()
	name_field.placeholder_text = "APP_EDITOR_NEW_MAP_NAME"
	dialog.content.add_child(name_field)
	var size_now: Vector2i = map.bounds().size
	var width: SpinBox = _anim_spin(1, 512, 1, size_now.x, "APP_EDITOR_WIDTH")
	var height: SpinBox = _anim_spin(1, 512, 1, size_now.y, "APP_EDITOR_HEIGHT")
	dialog.content.add_child(_size_fields(width, height))
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	var make: Button = dialog.add_action("APP_EDITOR_CREATE", TTokens.PRIMARY_BUTTON)
	make.pressed.connect(func() -> void:
		if create_map(name_field.text, Vector2i(int(width.value), int(height.value))) != "":
			dialog.close())
	dialog.open(self)
	name_field.grab_focus.call_deferred()
	return dialog


## Makes a map `name` (as a file name in the open map's folder) of `size` from the open one and opens
## it. Returns its path, "" when it could not be made.
func create_map(map_name: String, p_size: Vector2i) -> String:
	var clean: String = map_name.strip_edges().to_snake_case().validate_filename()
	if clean.is_empty() or map == null:
		TToast.show_message(self, tr("APP_EDITOR_NEW_MAP_BAD_NAME"), TToast.KIND_ERROR)
		return ""
	var res_path: String = map.res_path.get_base_dir().path_join(clean + ".tscn")
	if maps.has(res_path):
		TToast.show_message(self, tr("APP_EDITOR_NEW_MAP_EXISTS"), TToast.KIND_ERROR)
		return ""
	var made: TEditorMap = TEditorMap.create(map, res_path, p_size, fill_tile())
	if made == null:
		TToast.show_message(self, tr("APP_EDITOR_NEW_MAP_FAILED"), TToast.KIND_ERROR)
		return ""
	maps = TEditorMap.list(project_path())
	var go: Callable = func() -> void: open_map(res_path)
	if map.history.is_dirty():
		_confirm_unsaved(go)
	else:
		go.call()
	return res_path


## Asks the open map's new size.
func open_resize_dialog() -> TDialog:
	if map == null:
		return null
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_RESIZE"
	dialog.content.add_child(TUi.wrapped_label("APP_EDITOR_RESIZE_HINT", TTokens.SECONDARY_TEXT))
	var size_now: Vector2i = map.bounds().size
	var width: SpinBox = _anim_spin(1, 512, 1, size_now.x, "APP_EDITOR_WIDTH")
	var height: SpinBox = _anim_spin(1, 512, 1, size_now.y, "APP_EDITOR_HEIGHT")
	dialog.content.add_child(_size_fields(width, height))
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_RESIZE_APPLY", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		resize_map(Vector2i(int(width.value), int(height.value)))
		dialog.close())
	dialog.open(self)
	return dialog


## Resizes the open map (one undo step).
func resize_map(p_size: Vector2i) -> void:
	if map == null:
		return
	map.resize(p_size, fill_tile())
	refresh_neighbours()
	map_view.queue_redraw()
	_on_edited()


func _size_fields(width: SpinBox, height: SpinBox) -> Control:
	var fields: GridContainer = GridContainer.new()
	fields.columns = 4
	fields.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	for spin: SpinBox in [width, height]:
		var label: Label = TUi.label(spin.tooltip_text, TTokens.FIELD_LABEL)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fields.add_child(label)
		fields.add_child(spin)
	return fields


## Lists the maps whose name holds the filter text, the open one selected.
func _fill_maps_list() -> void:
	if maps_list == null:
		return
	maps_list.clear()
	_listed_maps = PackedStringArray()
	var needle: String = maps_filter.text.strip_edges().to_lower()
	for res_path: String in maps:
		var shown: String = res_path.trim_prefix("res://").trim_prefix("maps/").get_basename()
		if not needle.is_empty() and not shown.to_lower().contains(needle):
			continue
		_listed_maps.append(res_path)
		maps_list.add_item(shown)
		maps_list.set_item_tooltip(maps_list.item_count - 1, res_path)
		if map != null and map.res_path == res_path:
			maps_list.select(maps_list.item_count - 1)


## Shows or hides the map list.
func set_maps_shown(on: bool) -> void:
	maps_shown = on
	maps_dock.visible = on
	if maps_toggle != null:
		maps_toggle.set_pressed_no_signal(on)


## The toolbar above the map: the map list toggle, the tools, then undo, redo and save.
func _build_toolbar() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = TTokens.TOOLBAR
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	panel.add_child(row)
	maps_toggle = TIconButton.new()
	maps_toggle.icon_name = &"menu"
	maps_toggle.toggle_mode = true
	maps_toggle.button_pressed = maps_shown
	maps_toggle.tooltip_text = "%s (Ctrl+B)" % tr("APP_EDITOR_TOGGLE_MAPS")
	maps_toggle.toggled.connect(set_maps_shown)
	row.add_child(maps_toggle)
	row.add_child(VSeparator.new())
	for entry: Dictionary in TOOLS:
		var button: TIconButton = TIconButton.new()
		button.icon_name = entry["icon"]
		button.tooltip_text = "%s (%s)" % [tr(entry["tip"]), OS.get_keycode_string(entry["key"])]
		button.toggle_mode = true
		button.button_group = _tool_group
		button.button_pressed = entry["tool"] == map_view.tool
		button.pressed.connect(set_tool.bind(entry["tool"]))
		tool_buttons.append(button)
		row.add_child(button)
	row.add_child(VSeparator.new())
	resize_button = _bar_button(row, &"grid", "APP_EDITOR_RESIZE", open_resize_dialog)
	row.add_child(VSeparator.new())
	undo_button = _bar_button(row, &"undo", "APP_EDITOR_UNDO", func() -> void: map_view.undo())
	redo_button = _bar_button(row, &"redo", "APP_EDITOR_REDO", func() -> void: map_view.undo(true))
	save_button = _bar_button(row, &"save", "APP_EDITOR_SAVE", save_map)
	row.add_child(VSeparator.new())
	more_button = _bar_button(row, &"settings", "APP_EDITOR_MORE", _show_more_menu)
	_update_buttons()
	return panel


func _bar_button(row: HBoxContainer, icon: StringName, tip: String, action: Callable) -> TIconButton:
	var button: TIconButton = TIconButton.new()
	button.icon_name = icon
	button.tooltip_text = tip
	button.pressed.connect(action)
	row.add_child(button)
	return button


## Sets the tool. As in porymap the select tool goes with the Events tab and the painting tools with
## the Tiles tab: picking one shows the other.
func set_tool(value: TMapView.Tool) -> void:
	map_view.tool = value
	for i: int in TOOLS.size():
		tool_buttons[i].set_pressed_no_signal(TOOLS[i]["tool"] == value)
	map_view.queue_redraw()
	if _syncing_tool or tab_entries.is_empty():
		return
	var shown: StringName = tab_entries[_shown_tab].get("id")
	if value == TMapView.Tool.SELECT and shown != &"events":
		show_tab_id(&"events")
	elif value != TMapView.Tool.SELECT and shown == &"events":
		show_tab_id(&"collision" if collision_mode else &"tiles")


## Shows the tab with this id. True when there is one.
func show_tab_id(id: StringName) -> bool:
	if String(id).begins_with(PROPERTY_TAB):
		if not show_tab_id(&"properties") or properties_panel == null:
			return false
		var section: FoldableContainer = properties_panel.open_section(String(id).trim_prefix(PROPERTY_TAB))
		if section != null:
			_scroll_to_section.call_deferred(section)
		return section != null
	for i: int in tab_entries.size():
		if tab_entries[i].get("id") == id:
			show_module(MODULE_MAPS)
			tabs.selected = i
			_show_tab(i)
			return true
	for i: int in data_entries.size():
		if data_entries[i].get("id") == id:
			show_module(MODULE_DATA)
			data_tabs.selected = i
			_show_data_tab(i)
			return true
	return false


## Writes the open map's changes. True when saved (or nothing to save).
func save_map() -> bool:
	if map == null or not map.history.is_dirty():
		return true
	var error: Error = map.save()
	if error != OK:
		TToast.show_message(self, tr("APP_EDITOR_SAVE_FAILED").format({"error": error_string(error)}), TToast.KIND_ERROR)
		return false
	TToast.show_message(self, tr("APP_EDITOR_SAVED").format({"map": map.res_path.get_file().get_basename()}), TToast.KIND_SUCCESS)
	_update_buttons()
	_update_status()
	return true


func _on_edited() -> void:
	_update_buttons()
	_update_status()


func _update_buttons() -> void:
	var history: TMapHistory = map.history if map != null else null
	undo_button.disabled = history == null or not history.can_undo()
	redo_button.disabled = history == null or not history.can_redo()
	save_button.disabled = history == null or not history.is_dirty()


## Opens a map, asking first when the open one has unsaved changes.
func ask_open_map(res_path: String) -> void:
	if map == null or not map.history.is_dirty() or map.res_path == res_path:
		open_map(res_path)
		return
	_confirm_unsaved(func() -> void: open_map(res_path))


func _confirm_unsaved(then: Callable) -> void:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_EDITOR_UNSAVED_TITLE"), tr("APP_EDITOR_UNSAVED_MESSAGE"), tr("APP_EDITOR_DISCARD"), true)
	d.confirmed.connect(then)


## Opens a map of the project (its `res://` path) in the view. False when it cannot be read.
func open_map(res_path: String) -> bool:
	var loaded: TEditorMap = TEditorMap.load_from(project_path(), res_path)
	if loaded == null:
		TToast.show_message(self, tr("APP_EDITOR_MAP_UNREADABLE").format({"map": res_path.get_file()}), TToast.KIND_ERROR)
		return false
	map = loaded
	map_view.show_map(map)
	map_view.player_view_cells = player_view_cells()
	refresh_neighbours()
	_refresh_inspector()
	map_empty.visible = false
	_cell_text = ""
	set_active_layer(_first_tile_layer())
	_update_status()
	_update_buttons()
	_fill_maps_list()
	if tab_entries[_shown_tab].get("id") != &"effects":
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
	var title: String = map.res_path.get_file().get_basename() + (" •" if map.history.is_dirty() else "")
	var parts: PackedStringArray = [title, "%d×%d" % [size_cells.x, size_cells.y], "%d%%" % roundi(map_view.zoom * 100.0)]
	if map_view.active_layer != null:
		parts.append(map_view.active_layer.name)
	if not _cell_text.is_empty():
		parts.append(_cell_text)
	status_label.text = "  ·  ".join(parts)


func _show_tab(index: int) -> void:
	_shown_tab = index
	for child: Node in _tab_body.get_children():
		_tab_body.remove_child(child)
		child.queue_free()
	var entry: Dictionary = tab_entries[index]
	var panel: Control = null
	inspector = null
	events_list = null
	_syncing_tool = true
	if entry.get("id") == &"events" and map_view.tool != TMapView.Tool.SELECT:
		set_tool(TMapView.Tool.SELECT)
	elif entry.get("id") == &"tiles" and map_view.tool == TMapView.Tool.SELECT:
		set_tool(TMapView.Tool.PENCIL)
	_syncing_tool = false
	if entry.get("id") == &"collision":
		_enter_collision()
	elif entry.get("id") == &"tiles":
		_leave_collision()
	match entry.get("id"):
		&"tiles":
			panel = _tiles_panel()
		&"collision":
			panel = _collision_panel()
		&"events":
			panel = _events_panel()
		&"effects":
			panel = TStepEffectsPanel.new(project_path())
		&"properties":
			panel = _properties_panel(TMapPropertiesPanel.ALL_GROUPS)
	if panel == null and entry.has("module") and app != null:
		var module: TAppModule = app.modules.get_module(StringName(entry["module"]))
		if module != null:
			panel = module.create_map_editor_panel(StringName(entry["id"]), project_path(), map)
	if panel == null:
		var empty: TEmptyState = TEmptyState.new()
		empty.icon_name = StringName(entry.get("icon", &"tiles"))
		empty.title = String(entry.get("title", ""))
		empty.message = "APP_EDITOR_NOTHING"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel = empty
	_tab_body.add_child(panel)
	refresh_palette()


## One group of the open map's properties, or its connections.
func _properties_panel(group: String) -> Control:
	if map == null:
		return null
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var extra: Array[Dictionary] = app.modules.map_property_fields(project_path()) if app != null else []
	properties_panel = TMapPropertiesPanel.new(map, extra, maps, group)
	properties_panel.connections_changed.connect(refresh_neighbours)
	properties_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(properties_panel)
	return scroll


func _scroll_to_section(section: FoldableContainer) -> void:
	var scroll: ScrollContainer = properties_panel.get_parent() as ScrollContainer if properties_panel != null else null
	if scroll != null and is_instance_valid(section):
		scroll.ensure_control_visible(section)


## Porymap's Events tab: add an event, the map's events (click one to select it and see it), then
## the selected one's properties.
func _events_panel() -> Control:
	if map == null:
		return null
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_event_button = TUi.button("APP_EVENT_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add_event_button.pressed.connect(_show_add_menu)
	box.add_child(add_event_button)
	events_list = ItemList.new()
	events_list.custom_minimum_size = Vector2(0, 140)
	events_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	events_list.size_flags_stretch_ratio = 0.35
	events_list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	events_list.fixed_icon_size = Vector2i(EVENT_ICON, EVENT_ICON)
	events_list.item_selected.connect(func(i: int) -> void:
		map_view.select_event(_listed_events[i])
		map_view.center_on(_listed_events[i].cell))
	box.add_child(events_list)
	_fill_events_list()
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	inspector = TEventInspector.new()
	inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector.maps = maps
	inspector.sheets = TEditorMap.character_sheets(project_path())
	if app != null:
		inspector.component_panel = func(on_map: TEditorMap, event: TMapEvent, apply: Callable) -> Control:
			return app.modules.create_event_panel(on_map, event, apply, project_path())
	inspector.changed.connect(func() -> void:
		map_view.queue_redraw()
		_on_edited()
		_fill_events_list()
		_refresh_inspector.call_deferred())
	inspector.delete_requested.connect(delete_selected_event)
	scroll.add_child(inspector)
	inspector.show_event(map, map_view.selected)
	return box


## Lists the map's events with their sprite (a sign or warp mark without one), the selected one
## selected.
func _fill_events_list() -> void:
	if events_list == null or map == null:
		return
	events_list.clear()
	_listed_events.clear()
	for event: TMapEvent in map.events:
		_listed_events.append(event)
		events_list.add_item(event.name, event_icon(map, event))
		if event == map_view.selected:
			events_list.select(events_list.item_count - 1)
			events_list.ensure_current_is_visible()


## An event's picture for lists: its sprite's first frame facing down, or a mark.
static func event_icon(on: TEditorMap, event: TMapEvent) -> Texture2D:
	if event.kind == TMapEvent.Kind.WARP:
		return TIcons.texture(&"open_external", EVENT_ICON)
	var frame: Texture2D = sheet_frame(on.sheet_texture(event.sheet))
	return frame if frame != null else TIcons.texture(&"info", EVENT_ICON)


## The first frame (standing, facing down) of a character sheet, or null.
static func sheet_frame(sheet: Texture2D) -> Texture2D:
	if sheet == null:
		return null
	var side: int = sheet.get_width() / 3
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, side, side)
	return atlas


## One row per layer, top layer first: the eye shows or hides it, the name makes it the one painted.
func _layers_panel() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	if map == null:
		return box
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var title: Label = TUi.label("APP_EDITOR_LAYERS", TTokens.CAPTION)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: TIconButton = TIconButton.new()
	add.icon_name = &"plus"
	add.tooltip_text = "APP_EDITOR_LAYER_ADD"
	add.pressed.connect(open_add_layer_dialog)
	head.add_child(add)
	box.add_child(head)
	var group: ButtonGroup = ButtonGroup.new()
	var tile_layers: Array[TEditorMap.Layer] = map.tile_layers()
	for i: int in range(tile_layers.size() - 1, -1, -1):
		box.add_child(_layer_row(tile_layers[i], group, i, tile_layers.size()))
	var grid: CheckButton = CheckButton.new()
	grid.text = "APP_EDITOR_GRID"
	grid.button_pressed = map_view.show_grid
	grid.toggled.connect(map_view.set_grid)
	box.add_child(grid)
	return box


## The Collision tab (porymap's): the data layers, painted from the palette under the map, and how
## see-through they are drawn.
func _collision_panel() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	if map == null:
		return null
	box.add_child(TUi.label("APP_EDITOR_TAB_COLLISION", TTokens.CAPTION))
	var group: ButtonGroup = ButtonGroup.new()
	for layer: TEditorMap.Layer in map.layers:
		if layer.data:
			box.add_child(_layer_row(layer, group, -1, 0))
	box.add_child(TUi.wrapped_label("%s\n%s" % [tr("APP_EDITOR_DATA_COLLISION_TIP"), tr("APP_EDITOR_DATA_BEHAVIOR_TIP")], TTokens.SECONDARY_TEXT))
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var label: Label = TUi.label("APP_EDITOR_DATA_OPACITY", TTokens.FIELD_LABEL)
	row.add_child(label)
	var opacity: HSlider = HSlider.new()
	opacity.min_value = 0.1
	opacity.max_value = 1.0
	opacity.step = 0.05
	opacity.value = map_view.data_alpha
	opacity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opacity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	opacity.value_changed.connect(func(value: float) -> void:
		map_view.data_alpha = value
		map_view.queue_redraw())
	row.add_child(opacity)
	box.add_child(row)
	return box


## Into the Collision tab: the data layers show and the last one painted there is painted again.
func _enter_collision() -> void:
	if map == null:
		collision_mode = true
		return
	collision_mode = true
	for layer: TEditorMap.Layer in map.layers:
		if layer.data:
			map_view.set_layer_visible(layer.name, true)
	var target: TEditorMap.Layer = map.layer(_data_layer_name)
	if target == null or not target.data:
		for layer: TEditorMap.Layer in map.layers:
			if layer.data:
				target = layer
				break
	if target != null and target != map_view.active_layer:
		set_active_layer(target)


## Back to the Tiles tab: the data layers hide and the tile layer painted before is painted again.
func _leave_collision() -> void:
	if not collision_mode:
		return
	collision_mode = false
	if map == null:
		return
	for layer: TEditorMap.Layer in map.layers:
		if layer.data:
			map_view.set_layer_visible(layer.name, false)
	var target: TEditorMap.Layer = map.layer(_tile_layer_name)
	set_active_layer(target if target != null and not target.data else _first_tile_layer())


## A layer's row: shown, its name (painted when chosen), and for a tile layer (`index` in the
## drawing order of `count`) up, down and a menu (rename, tile set, over the characters, delete).
func _layer_row(layer: TEditorMap.Layer, group: ButtonGroup, index: int, count: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var shown: CheckBox = CheckBox.new()
	shown.button_pressed = map_view.is_layer_visible(layer.name)
	shown.tooltip_text = "APP_EDITOR_LAYER_SHOWN"
	shown.toggled.connect(func(on: bool) -> void: map_view.set_layer_visible(layer.name, on))
	row.add_child(shown)
	var pick: Button = Button.new()
	pick.text = layer.name + ("  ↑" if layer.z_index > 0 else "")
	pick.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pick.toggle_mode = true
	pick.button_group = group
	pick.theme_type_variation = TTokens.FLAT_BUTTON
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.clip_text = true
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.tooltip_text = "APP_EDITOR_LAYER_DATA" if layer.data else "%s\n%s" % [tr("APP_EDITOR_LAYER_PAINT"), layer.tile_set_path]
	pick.button_pressed = layer == map_view.active_layer
	pick.pressed.connect(set_active_layer.bind(layer))
	row.add_child(pick)
	if index < 0:
		return row
	var up: TIconButton = TIconButton.new()
	up.icon_name = &"chevron_up"
	up.tooltip_text = "APP_EDITOR_LAYER_UP"
	up.disabled = index == count - 1
	up.pressed.connect(func() -> void: change_layers(func() -> Error: return map.move_layer(layer, 1), layer.name))
	row.add_child(up)
	var down: TIconButton = TIconButton.new()
	down.icon_name = &"chevron_down"
	down.tooltip_text = "APP_EDITOR_LAYER_DOWN"
	down.disabled = index == 0
	down.pressed.connect(func() -> void: change_layers(func() -> Error: return map.move_layer(layer, -1), layer.name))
	row.add_child(down)
	var more: TIconButton = TIconButton.new()
	more.icon_name = &"settings"
	more.tooltip_text = "APP_EDITOR_LAYER_MENU"
	more.pressed.connect(_show_layer_menu.bind(layer, more))
	row.add_child(more)
	return row


func _show_layer_menu(layer: TEditorMap.Layer, from: Control) -> void:
	var menu: PopupMenu = PopupMenu.new()
	menu.add_item(tr("APP_EDITOR_LAYER_RENAME"), 0)
	menu.add_item(tr("APP_EDITOR_LAYER_TILE_SET"), 1)
	menu.add_check_item(tr("APP_EDITOR_LAYER_ABOVE"), 2)
	menu.set_item_checked(2, layer.z_index > 0)
	menu.add_separator()
	menu.add_item(tr("APP_EDITOR_LAYER_DELETE"), 3)
	menu.id_pressed.connect(_on_layer_menu.bind(layer))
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(from.get_screen_position() + Vector2(0, from.size.y)), Vector2i.ZERO))


func _on_layer_menu(id: int, layer: TEditorMap.Layer) -> void:
	match id:
		0:
			open_rename_layer_dialog(layer)
		1:
			open_layer_tile_set_dialog(layer)
		2:
			change_layers(func() -> Error: return map.set_layer_above(layer, layer.z_index <= 0), layer.name)
		3:
			ask_delete_layer(layer)


## Changes the open map's layers: saves pending edits first, runs `change` (an `Error` back), then
## opens the map again with the layer `keep` painted. Not an undo step.
func change_layers(change: Callable, keep: String = "") -> bool:
	if map == null or not save_map():
		return false
	var error: Error = change.call()
	var res_path: String = map.res_path
	var hidden_before: Dictionary[String, bool] = map_view.hidden_layers.duplicate()
	open_map(res_path)
	map_view.hidden_layers = hidden_before
	if map != null and map.layer(keep) != null:
		set_active_layer(map.layer(keep))
	if tab_entries[_shown_tab].get("id") == &"tiles":
		_show_tab(_shown_tab)
	map_view.queue_redraw()
	if error != OK:
		TToast.show_message(self, tr("APP_EDITOR_LAYER_FAILED").format({"error": error_string(error)}), TToast.KIND_ERROR)
		return false
	return true


## The tile sets a new layer can use: the project's, the data layers' own left out.
func layer_tile_sets() -> PackedStringArray:
	var data_sets: Dictionary[String, bool] = {}
	for layer: TEditorMap.Layer in map.layers:
		if layer.data:
			data_sets[layer.tile_set_path] = true
	var out: PackedStringArray = PackedStringArray()
	for path: String in TEditorMap.tile_sets(project_path()):
		if not data_sets.has(path):
			out.append(path)
	return out


func _tile_set_picker(chosen: String) -> OptionButton:
	var picker: OptionButton = OptionButton.new()
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.clip_text = true
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for path: String in layer_tile_sets():
		picker.add_item(path.trim_prefix("res://"))
		picker.set_item_metadata(picker.item_count - 1, path)
		if path == chosen:
			picker.select(picker.item_count - 1)
	return picker


## "Add layer": its name, tile set (the painted layer's by default) and whether it is drawn over the
## characters; it goes just over the painted layer.
func open_add_layer_dialog() -> TDialog:
	if map == null:
		return null
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_LAYER_ADD"
	var name_field: LineEdit = LineEdit.new()
	name_field.placeholder_text = "APP_EDITOR_LAYER_NAME"
	var suggested: String = "Layer"
	var n: int = 2
	while not map.can_name_layer(suggested):
		suggested = "Layer%d" % n
		n += 1
	name_field.text = suggested
	dialog.content.add_child(name_field)
	var active: TEditorMap.Layer = map_view.active_layer if map_view.active_layer != null and not map_view.active_layer.data else null
	var picker: OptionButton = _tile_set_picker(active.tile_set_path if active != null else "")
	dialog.content.add_child(picker)
	var above: CheckBox = CheckBox.new()
	above.text = "APP_EDITOR_LAYER_ABOVE"
	above.tooltip_text = "APP_EDITOR_LAYER_ABOVE_TIP"
	dialog.content.add_child(above)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_CREATE", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		var layer_name: String = name_field.text.strip_edges()
		if not map.can_name_layer(layer_name):
			TToast.show_message(self, tr("APP_EDITOR_LAYER_BAD_NAME"), TToast.KIND_ERROR)
			return
		if picker.selected < 0:
			return
		var path: String = str(picker.get_item_metadata(picker.selected))
		var under: TEditorMap.Layer = active
		if change_layers(func() -> Error: return map.add_layer(layer_name, path, above.button_pressed, under), layer_name):
			dialog.close())
	dialog.open(self)
	name_field.grab_focus.call_deferred()
	return dialog


func open_rename_layer_dialog(layer: TEditorMap.Layer) -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_LAYER_RENAME"
	var name_field: LineEdit = LineEdit.new()
	name_field.text = layer.name
	dialog.content.add_child(name_field)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_LAYER_RENAME", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		var new_name: String = name_field.text.strip_edges()
		if new_name != layer.name and not map.can_name_layer(new_name, layer):
			TToast.show_message(self, tr("APP_EDITOR_LAYER_BAD_NAME"), TToast.KIND_ERROR)
			return
		if change_layers(func() -> Error: return map.rename_layer(layer, new_name), new_name):
			dialog.close())
	dialog.open(self)
	name_field.grab_focus.call_deferred()
	return dialog


func open_layer_tile_set_dialog(layer: TEditorMap.Layer) -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_LAYER_TILE_SET"
	dialog.content.add_child(TUi.wrapped_label("APP_EDITOR_LAYER_TILE_SET_HINT", TTokens.SECONDARY_TEXT))
	var picker: OptionButton = _tile_set_picker(layer.tile_set_path)
	dialog.content.add_child(picker)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_EDITOR_APPLY", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		if picker.selected < 0:
			return
		var path: String = str(picker.get_item_metadata(picker.selected))
		if change_layers(func() -> Error: return map.set_layer_tile_set(layer, path), layer.name):
			dialog.close())
	dialog.open(self)
	return dialog


func ask_delete_layer(layer: TEditorMap.Layer) -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_EDITOR_LAYER_DELETE"), tr("APP_EDITOR_LAYER_DELETE_ASK").format({"layer": layer.name}), tr("APP_EDITOR_LAYER_DELETE"), true)
	d.confirmed.connect(func() -> void: change_layers(func() -> Error: return map.remove_layer(layer)))
	return d


## The layer painted from now on; the palette follows its tile set.
func set_active_layer(layer: TEditorMap.Layer) -> void:
	var changed_set: bool = map_view.active_layer == null or layer == null or map_view.active_layer.tile_set != layer.tile_set
	map_view.active_layer = layer
	if layer != null and layer.data:
		_data_layer_name = layer.name
	elif layer != null:
		_tile_layer_name = layer.name
	if layer != null and layer.data:
		map_view.set_layer_visible(layer.name, true)
	if changed_set:
		map_view.stamp = null
	if map_view.stamp == null and layer != null and layer.tile_set != null and not layer.tile_set.sources.is_empty():
		var first: int = layer.tile_set.sources.keys()[0]
		var source: TEditorTileSet.Source = layer.tile_set.sources[first]
		var atlas: Vector2i = source.tiles[0] if not source.tiles.is_empty() else Vector2i.ZERO
		map_view.stamp = TTileStamp.single(TTileCells.Tile.make(first, atlas))
	_update_status()
	refresh_palette()


func _first_tile_layer() -> TEditorMap.Layer:
	for layer: TEditorMap.Layer in map.layers:
		if not layer.data and layer.tile_set != null:
			return layer
	return null


## The Tiles tab: the map's layers (the palette is under the map, `palette_dock`).
func _tiles_panel() -> Control:
	if map == null:
		return null
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_layers_panel())
	return box


## The tile palette under the map: what it is for (the active layer), a sheet picker when the tile
## set has several, the tiles, and "Animated tile". Shown with the Tiles tab.
func _build_palette_dock() -> Control:
	var dock: PanelContainer = PanelContainer.new()
	dock.theme_type_variation = TTokens.TOOLBAR
	dock.custom_minimum_size = Vector2(0, 96)
	palette_dock = dock
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	dock.add_child(box)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	box.add_child(head)
	_palette_caption = TUi.label("", TTokens.CAPTION)
	_palette_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(_palette_caption)
	_palette_picker = OptionButton.new()
	_palette_picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_palette_picker.clip_text = true
	_palette_picker.custom_minimum_size = Vector2(180, 0)
	_palette_picker.item_selected.connect(func(i: int) -> void: _show_palette_source(_palette_ids[i]))
	head.add_child(_palette_picker)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_palette_animated = TUi.button("APP_EDITOR_ANIM_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	_palette_animated.pressed.connect(pick_animation_sheet)
	head.add_child(_palette_animated)
	_palette_scroll = ScrollContainer.new()
	_palette_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_palette_scroll)
	palette = TTilePalette.new()
	_palette_scroll.add_child(palette)
	palette.stamp_chosen.connect(func(chosen: TTileStamp) -> void:
		map_view.stamp = chosen
		set_tool(TMapView.Tool.PENCIL))
	return dock


## Shows the active layer's tile set in the palette (the sheet of the pencil's tile when it is
## there), keeping where each tile set and sheet was scrolled.
func refresh_palette() -> void:
	if palette_dock == null:
		return
	var layer: TEditorMap.Layer = map_view.active_layer if map != null else null
	var shown: bool = layer != null and layer.tile_set != null and not layer.tile_set.sources.is_empty() and _palette_wanted()
	palette_dock.visible = shown
	if not shown:
		return
	_palette_caption.text = tr("APP_EDITOR_TILES_FOR").format({"layer": layer.name})
	_palette_ids.clear()
	for id: int in layer.tile_set.sources:
		_palette_ids.append(id)
	_palette_ids.sort()
	_palette_picker.clear()
	for id: int in _palette_ids:
		if layer.data:
			_palette_picker.add_item(tr("APP_EDITOR_DATA_COLLISION") if id == TDataTiles.SOURCE_COLLISION else tr("APP_EDITOR_DATA_BEHAVIOR"))
		else:
			_palette_picker.add_item(tr("APP_EDITOR_TILE_SOURCE").format({"n": id + 1}))
	_palette_picker.visible = _palette_ids.size() > 1
	_palette_picker.tooltip_text = "%s\n%s" % [tr("APP_EDITOR_DATA_COLLISION_TIP"), tr("APP_EDITOR_DATA_BEHAVIOR_TIP")] if layer.data else ""
	_palette_animated.visible = not layer.data
	var source: int = _palette_ids[0]
	if map_view.stamp != null and map_view.stamp.tiles.has(Vector2i.ZERO) and _palette_ids.has(map_view.stamp.tiles[Vector2i.ZERO].source):
		source = map_view.stamp.tiles[Vector2i.ZERO].source
	_palette_picker.select(_palette_ids.find(source))
	_show_palette_source(source)


func _show_palette_source(source: int) -> void:
	var layer: TEditorMap.Layer = map_view.active_layer
	if layer == null or layer.tile_set == null:
		return
	if not _palette_key.is_empty():
		_palette_scrolls[_palette_key] = Vector2(_palette_scroll.scroll_horizontal, _palette_scroll.scroll_vertical)
	_palette_key = "%s:%d" % [layer.tile_set.path, source]
	palette.show_source(layer.tile_set, source)
	palette.mark(map_view.stamp)
	var back: Vector2 = _palette_scrolls.get(_palette_key, Vector2.ZERO)
	_restore_palette_scroll.call_deferred(back)


func _restore_palette_scroll(back: Vector2) -> void:
	_palette_scroll.scroll_horizontal = int(back.x)
	_palette_scroll.scroll_vertical = int(back.y)


## The palette shows with the Tiles and Collision tabs of the Maps module.
func _palette_wanted() -> bool:
	return not tab_entries.is_empty() and tab_entries[_shown_tab].get("id") in [&"tiles", &"collision"]


## Asks for a sprite sheet, then opens the animated tile window for it.
func pick_animation_sheet() -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.png, *.webp ; Images"])
	picker.title = tr("APP_EDITOR_ANIM_ADD")
	picker.file_selected.connect(open_animation_dialog)
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)


## The animated tile window for a sprite sheet: its frames guessed, playing, adjustable; Add puts it
## in the active layer's tile set and selects it to paint.
func open_animation_dialog(file: String) -> TDialog:
	var layer: TEditorMap.Layer = map_view.active_layer
	var image: Image = Image.load_from_file(file)
	if layer == null or layer.tile_set == null or image == null or image.is_empty():
		TToast.show_message(self, tr("APP_EDITOR_ANIM_ERROR_READ"), TToast.KIND_ERROR)
		return null
	var guess: Array = TEditorTileSet.guess_frames(image)
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_ANIM_ADD"
	var preview: TAnimationPreview = TAnimationPreview.new()
	preview.texture = ImageTexture.create_from_image(image)
	preview.frame_size = guess[0]
	preview.frames = guess[1]
	preview.seconds = TEditorTileSet.DEFAULT_FRAME_SECONDS
	dialog.content.add_child(preview)
	var fields: GridContainer = GridContainer.new()
	fields.columns = 4
	fields.add_theme_constant_override("h_separation", TTokens.SPACE_S)
	fields.add_theme_constant_override("v_separation", TTokens.SPACE_S)
	var tile: Vector2i = layer.tile_set.tile_size
	var width: SpinBox = _anim_spin(tile.x, image.get_width(), tile.x, preview.frame_size.x, "APP_EDITOR_ANIM_WIDTH")
	var height: SpinBox = _anim_spin(tile.y, image.get_height(), tile.y, preview.frame_size.y, "APP_EDITOR_ANIM_HEIGHT")
	var count: SpinBox = _anim_spin(1, 256, 1, preview.frames, "APP_EDITOR_ANIM_FRAMES")
	var speed: SpinBox = _anim_spin(0.02, 5.0, 0.01, preview.seconds, "APP_EDITOR_ANIM_SECONDS")
	speed.suffix = "s"
	for spin: SpinBox in [width, height, count, speed]:
		var label: Label = TUi.label(spin.tooltip_text, TTokens.FIELD_LABEL)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fields.add_child(label)
		fields.add_child(spin)
	dialog.content.add_child(fields)
	var update: Callable = func(_v: float) -> void:
		preview.frame_size = Vector2i(int(width.value), int(height.value))
		preview.frames = int(count.value)
		preview.seconds = speed.value
		preview.queue_redraw()
	for spin: SpinBox in [width, height, count, speed]:
		spin.value_changed.connect(update)
	width.value_changed.connect(func(v: float) -> void: count.value = maxi(1, image.get_width() / maxi(1, int(v))))
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	var add: Button = dialog.add_action("APP_EDITOR_ANIM_CONFIRM", TTokens.PRIMARY_BUTTON)
	add.pressed.connect(func() -> void:
		if add_animated_tile(file, Vector2i(int(width.value), int(height.value)), int(count.value), speed.value) >= 0:
			dialog.close())
	dialog.open(self)
	return dialog


func _anim_spin(low: float, high: float, step: float, value: float, tip: String) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.tooltip_text = tip
	spin.custom_minimum_size = Vector2(96, 0)
	return spin


## Adds the animated tile to the active layer's tile set and selects its first frame to paint.
## Returns the new source id, or -1.
func add_animated_tile(file: String, frame_size: Vector2i, frames: int, seconds: float) -> int:
	var layer: TEditorMap.Layer = map_view.active_layer
	if layer == null or layer.tile_set == null or layer.data:
		return -1
	var id: int = layer.tile_set.add_animated(project_path(), file, frame_size, frames, seconds)
	if id < 0:
		TToast.show_message(self, tr(layer.tile_set.last_error), TToast.KIND_ERROR)
		return -1
	var block: Vector2i = Vector2i(frame_size.x / layer.tile_set.tile_size.x, frame_size.y / layer.tile_set.tile_size.y)
	map_view.stamp = TTileStamp.from_atlas(id, Vector2i.ZERO, block - Vector2i.ONE)
	map_view.refresh_animations()
	set_tool(TMapView.Tool.PENCIL)
	TToast.show_message(self, tr("APP_EDITOR_ANIM_ADDED"), TToast.KIND_SUCCESS)
	refresh_palette()
	return id


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or map == null:
		return
	if handle_editor_key(key):
		get_viewport().set_input_as_handled()


## The editor's shortcuts: tools, undo, redo, save, then the view's (zoom, grid). True when used.
func handle_editor_key(key: InputEventKey) -> bool:
	var command: bool = key.is_command_or_control_pressed()
	if map_view.selected != null and not command and key.keycode in [KEY_DELETE, KEY_BACKSPACE]:
		delete_selected_event()
		return true
	if map_view.selected != null and not command and key.keycode == KEY_ESCAPE:
		map_view.select_event(null)
		return true
	if not command and key.keycode == KEY_F5:
		play_project()
		return true
	if not command and not key.alt_pressed and key.keycode == KEY_P:
		set_player_view(not map_view.show_player_view)
		return true
	if not command and not key.alt_pressed and key.keycode == KEY_R:
		set_ruler(not map_view.ruler)
		return true
	if command and key.keycode == KEY_H:
		open_history()
		return true
	if command and key.keycode == KEY_B:
		set_maps_shown(not maps_shown)
		return true
	if command and key.keycode == KEY_D and map_view.selected != null:
		duplicate_selected_event()
		return true
	if not command and not key.alt_pressed:
		for entry: Dictionary in TOOLS:
			if key.keycode == entry["key"]:
				set_tool(entry["tool"])
				return true
	if command:
		match key.keycode:
			KEY_Z:
				map_view.undo(key.shift_pressed)
				return true
			KEY_Y:
				map_view.undo(true)
				return true
			KEY_S:
				save_map()
				return true
	if map_view.handle_shortcut(key):
		if key.keycode == KEY_G and tab_entries[_shown_tab].get("id") == &"tiles":
			_show_tab(_shown_tab)
		return true
	return false


## The rarely used tools, as porymap keeps them out of the way: player view (P), ruler (R), grid
## (Ctrl + G) and the history of changes (Ctrl + H).
func _show_more_menu() -> void:
	var menu: PopupMenu = PopupMenu.new()
	menu.add_check_item("%s\tP" % tr("APP_EDITOR_PLAYER_VIEW"), MORE_PLAYER_VIEW)
	menu.set_item_checked(menu.get_item_index(MORE_PLAYER_VIEW), map_view.show_player_view)
	menu.add_check_item("%s\tR" % tr("APP_EDITOR_RULER"), MORE_RULER)
	menu.set_item_checked(menu.get_item_index(MORE_RULER), map_view.ruler)
	menu.add_check_item("%s\tCtrl+G" % tr("APP_EDITOR_GRID"), MORE_GRID)
	menu.set_item_checked(menu.get_item_index(MORE_GRID), map_view.show_grid)
	menu.add_separator()
	menu.add_item("%s\tCtrl+H" % tr("APP_EDITOR_HISTORY"), MORE_HISTORY)
	menu.id_pressed.connect(_on_more_chosen)
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(more_button.get_screen_position() + Vector2(0, more_button.size.y)), Vector2i.ZERO))


func _on_more_chosen(id: int) -> void:
	if id == MORE_PLAYER_VIEW:
		set_player_view(not map_view.show_player_view)
	elif id == MORE_RULER:
		set_ruler(not map_view.ruler)
	elif id == MORE_GRID:
		map_view.set_grid(not map_view.show_grid)
	elif id == MORE_HISTORY:
		open_history()


func set_player_view(on: bool) -> void:
	map_view.show_player_view = on
	map_view.queue_redraw()


func set_ruler(on: bool) -> void:
	map_view.ruler = on
	map_view.queue_redraw()


## How many cells the game's camera shows on the open map: the project's viewport over the map's
## camera zoom (`camera_zoom` of its root) and tile size.
func player_view_cells() -> Vector2i:
	var config: ConfigFile = ConfigFile.new()
	var viewport: Vector2i = Vector2i(640, 360)
	if config.load(project_path().path_join("project.godot")) == OK:
		viewport = Vector2i(int(config.get_value("display", "window/size/viewport_width", 640)), int(config.get_value("display", "window/size/viewport_height", 360)))
	var zoom: int = 1
	if map != null and not map.text.of_kind("node").is_empty():
		zoom = maxi(1, map.text.of_kind("node")[0].property("camera_zoom", "1").to_int())
	var tile: Vector2i = map.tile_size() if map != null else Vector2i(16, 16)
	return Vector2i(ceili(float(viewport.x) / (zoom * tile.x)), ceili(float(viewport.y) / (zoom * tile.y)))


## The list of changes since the map opened (undone ones greyed); a click goes back or forward to
## right after that change.
func open_history() -> TDialog:
	if map == null:
		return null
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_EDITOR_HISTORY"
	var list: ItemList = ItemList.new()
	list.custom_minimum_size = Vector2(360, 300)
	list.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var fill: Callable = func() -> void:
		list.clear()
		list.add_item(tr("APP_HISTORY_OPENED"))
		var steps: Array[Dictionary] = map.history.steps()
		for step: Dictionary in steps:
			list.add_item(str(step["label"]))
			if not step["done"]:
				list.set_item_custom_fg_color(list.item_count - 1, get_theme_color(&"text_3", TTokens.COLORS_TYPE))
		var current: int = 0
		for step: Dictionary in steps:
			if step["done"]:
				current += 1
		list.select(current)
	fill.call()
	list.item_selected.connect(func(i: int) -> void:
		map.history.go_to(i)
		map_view.select_event(null)
		map_view.queue_redraw()
		_on_edited()
		fill.call())
	dialog.content.add_child(list)
	dialog.add_action("UI_CLOSE", TTokens.SECONDARY_BUTTON, true)
	dialog.open(self)
	return dialog


## Shows the open map's connected maps past its edges.
func refresh_neighbours() -> void:
	map_view.neighbours.clear()
	if map == null:
		return
	for link: TMapConnections.Link in TMapConnections.read(map):
		var other: TEditorMap = TEditorMap.load_from(project_path(), link.map)
		if other == null:
			continue
		var size_cells: Vector2i = other.bounds().size
		map_view.neighbours.append({"map": other, "rect": Rect2i(TMapConnections.origin(map.bounds(), link, size_cells), size_cells)})
	map_view.queue_redraw()


## Opens the map a warp leads to and selects the warp it arrives at (asking first when the open map
## has unsaved changes).
func open_warp_target(event: TMapEvent) -> void:
	var target: String = event.text("target_map")
	if target.is_empty() or not maps.has(target):
		TToast.show_message(self, tr("APP_EVENT_NO_TARGET"), TToast.KIND_ERROR)
		return
	var arrive: String = event.text("target_warp", event.name)
	var go: Callable = func() -> void:
		if open_map(target):
			set_tool(TMapView.Tool.SELECT)
			map_view.select_event(map.event_named(arrive))

	if map.history.is_dirty():
		_confirm_unsaved(go)
	else:
		go.call()


func _on_event_selected(event: TMapEvent) -> void:
	if event != null and map_view.tool != TMapView.Tool.SELECT:
		set_tool(TMapView.Tool.SELECT)
	_refresh_inspector()


## Shows the selected event in the Events tab (when it shows) and selects it in the list.
func _refresh_inspector() -> void:
	if inspector == null or not is_instance_valid(inspector):
		return
	inspector.show_event(map, map_view.selected if map != null else null)
	if events_list != null and is_instance_valid(events_list) and map != null and _listed_events.size() != map.events.size():
		_fill_events_list()
	if events_list != null and is_instance_valid(events_list):
		events_list.deselect_all()
		var at: int = _listed_events.find(map_view.selected)
		if at >= 0:
			events_list.select(at)
			events_list.ensure_current_is_visible()


func _show_add_menu() -> void:
	if map == null:
		return
	var menu: PopupMenu = PopupMenu.new()
	var entries: Array[Dictionary] = new_event_entries()
	for i: int in entries.size():
		if i == NEW_EVENTS.size():
			menu.add_separator()
		menu.add_item(tr(entries[i]["label"]), i)
	menu.id_pressed.connect(func(id: int) -> void: add_event(entries[id]["id"]))
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(add_event_button.get_screen_position() + Vector2(0, add_event_button.size.y)), Vector2i.ZERO))


## Adds an event (`NEW_EVENTS` id) at the free cell nearest the middle of the view, selects it and
## returns it.
## What "Add event" offers: the rpg events, then the modules'.
func new_event_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(NEW_EVENTS)
	if app != null and app.modules != null:
		out.append_array(app.modules.new_events(project_path()))
	return out


func add_event(kind: StringName) -> TMapEvent:
	if map == null:
		return null
	var entry: Dictionary = {"base": "NPC"}
	for candidate: Dictionary in new_event_entries():
		if candidate["id"] == kind:
			entry = candidate
	var at: Vector2i = _free_cell(map_view.cell_at(map_view.size / 2.0))
	var event_name: String = map.free_name(entry["base"])
	var sheets: PackedStringArray = TEditorMap.character_sheets(project_path())
	var event: TMapEvent = null
	match kind:
		&"warp":
			event = TMapEvent.make_warp(event_name, at)
		&"sign":
			event = TMapEvent.make_character(event_name, at, "", false)
		&"character":
			event = TMapEvent.make_character(event_name, at, _first_person_sheet(sheets), true)
		_:
			event = TMapEvent.make_character(event_name, at, _sheet_named(sheets, str(entry.get("sheet", ""))), entry.get("solid", true))
			if not entry.get("turns", true):
				event.set_raw("turns_to_talker", "false")
			if entry.get("flag", false):
				event.set_event_string("event_flag", "FLAG_%s_%s" % [map.name.to_snake_case().to_upper(), event_name.to_snake_case().to_upper()])
			if entry.has("component"):
				event.component_name = entry["component"]
				var values: Dictionary = entry.get("values", {})
				for key: Variant in values:
					event.component[str(key)] = str(values[key])
	map.edit_events(func() -> void: map.events.append(event), tr("APP_HISTORY_ADD").format({"name": event.name}))
	set_tool(TMapView.Tool.SELECT)
	map_view.select_event(event)
	_on_edited()
	map_view.queue_redraw()
	return event


## Deletes the selected event (not the player's start).
func delete_selected_event() -> void:
	var event: TMapEvent = map_view.selected
	if map == null or event == null or event.kind == TMapEvent.Kind.PLAYER:
		return
	map.edit_events(func() -> void: map.events.erase(event), tr("APP_HISTORY_DELETE").format({"name": event.name}))
	map_view.select_event(null)
	_on_edited()
	map_view.queue_redraw()


## Copies the selected event to the next free cell to its right (Ctrl + D) and selects the copy.
func duplicate_selected_event() -> TMapEvent:
	var event: TMapEvent = map_view.selected
	if map == null or event == null or event.kind == TMapEvent.Kind.PLAYER:
		return null
	var copy: TMapEvent = event.copy()
	copy.unique_id = ""
	copy.name = map.free_name(event.name.rstrip("0123456789"))
	copy.cell = _free_cell(event.cell + Vector2i.RIGHT)
	map.edit_events(func() -> void: map.events.append(copy), tr("APP_HISTORY_ADD").format({"name": copy.name}))
	map_view.select_event(copy)
	_on_edited()
	map_view.queue_redraw()
	return copy


## `cell` or the nearest cell inside the map with no event, looking right then down.
func _free_cell(cell: Vector2i) -> Vector2i:
	var bounds: Rect2i = map.bounds()
	var start: Vector2i = Vector2i(clampi(cell.x, bounds.position.x, bounds.end.x - 1), clampi(cell.y, bounds.position.y, bounds.end.y - 1))
	for dy: int in bounds.size.y:
		for dx: int in bounds.size.x:
			var at: Vector2i = Vector2i(bounds.position.x + posmod(start.x - bounds.position.x + dx, bounds.size.x), bounds.position.y + posmod(start.y - bounds.position.y + dy, bounds.size.y))
			if map.event_at(at) == null:
				return at
	return start


static func _sheet_named(sheets: PackedStringArray, base: String) -> String:
	for sheet: String in sheets:
		if sheet.get_file().get_basename() == base:
			return sheet
	return ""


static func _first_person_sheet(sheets: PackedStringArray) -> String:
	for sheet: String in sheets:
		var base: String = sheet.get_file().get_basename()
		if base != "item_ball" and not base.contains("_surf") and not base.contains("_field_move") and not base.contains("_item_use"):
			return sheet
	return ""


func open_controls() -> TProjectControlsScreen:
	var screen: TProjectControlsScreen = TProjectControlsScreen.new(app, project)
	if app != null:
		app.push_screen(screen)
	return screen


func handle_back() -> bool:
	if map != null and map.history.is_dirty():
		_confirm_unsaved(func() -> void:
			map.history.mark_saved()
			if app != null:
				app.pop_screen())
		return true
	if (split.is_phone or split.is_drawer) and split.is_side_visible():
		split.set_side_open(false)
		return true
	return false
