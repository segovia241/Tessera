extends TTest

var app: TesseraApp = null


func run() -> void:
	var base: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/editor_screen")
	TProjectService.delete_dir(base)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	app = (load("res://app/main.tscn") as PackedScene).instantiate() as TesseraApp
	app.registry_path = base.path_join("projects.json")
	app.settings_path = base.path_join("settings.cfg")
	app.locale_path = base.path_join("locale.cfg")
	app.projects_dir = base.path_join("projects")
	app.exports_dir = base.path_join("exports")
	app.manage_window = false
	viewport.add_child(app)
	await _frames(3)
	var project: String = base.path_join("project")
	for folder: String in ["maps", "tilesets", "assets/emerald/tilesets/general_petalburg", "assets/emerald/tilesets/general_rustboro"]:
		var source: String = ProjectSettings.globalize_path("res://templates/pokebw2").path_join(folder)
		DirAccess.make_dir_recursive_absolute(project.path_join(folder))
		for file: String in DirAccess.get_files_at(source):
			if not file.ends_with(".import"):
				DirAccess.copy_absolute(source.path_join(file), project.path_join(folder).path_join(file))
	TTestMapFixture.install(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("addons/tessera_pokebw2"))
	TEditorTileSet.forget()
	var editor: TEditorScreen = TEditorScreen.new(app, {"name": "Template", "path": project})
	app.push_screen(editor)
	await _frames(4)
	check(editor.maps.has("res://maps/petalburg_city.tscn"), "the project's maps are listed")
	check(editor.map != null and not editor.map_empty.visible, "the first map opens")
	check(editor.open_map("res://maps/petalburg_city.tscn") and editor.map.name == "PetalburgCity", "a map opens from the list")
	await _frames(2)
	var view: TMapView = editor.map_view
	view.fit()
	var fitted: float = view.zoom
	check(fitted > 0.0, "the map is fitted to the view")
	view.zoom_step(1)
	check(view.zoom > fitted, "zoom in")
	_key(editor, KEY_0, true)
	check(is_equal_approx(view.zoom, fitted), "Ctrl+0 fits again")
	_key(editor, KEY_G, true)
	check(view.show_grid, "Ctrl+G shows the grid")
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.ctrl_pressed = true
	wheel.position = view.size / 2.0
	view._gui_input(wheel)
	check(view.zoom > fitted, "Ctrl + wheel zooms")
	var before: Vector2 = view.offset
	wheel.ctrl_pressed = false
	view._gui_input(wheel)
	check(view.offset.y > before.y, "the wheel scrolls")
	var cell: Vector2i = view.cell_at(view.offset + Vector2(16, 16) * view.zoom * 3.5)
	check_eq(cell, Vector2i(3, 3), "the cell under the pointer")
	view.set_layer_visible("Cover", false)
	check(not view.is_layer_visible("Cover"), "a layer can be hidden")
	editor.show_tab_id(&"tiles")
	await _frames(2)
	var checks: Array[Node] = editor.find_children("*", "CheckBox", true, false)
	check(checks.size() == editor.map.tile_layers().size(), "the Tiles tab lists the map's tile layers, the data layers apart (%d)" % checks.size())
	check(editor.maps_tree.listed_maps().size() == editor.maps.size() and editor.maps_dock.visible, "the map tree is on the left, every map in it")
	editor.maps_filter.text = "route"
	editor.maps_filter.text_changed.emit("route")
	check(editor.maps_tree.listed_maps().size() == 3, "the map tree filters: Routes 101, 102 and 104 (%d)" % editor.maps_tree.listed_maps().size())
	editor.maps_filter.text = ""
	editor.maps_filter.text_changed.emit("")
	await _test_map_tree(editor)
	var ctrl_b: InputEventKey = InputEventKey.new()
	ctrl_b.pressed = true
	ctrl_b.keycode = KEY_B
	ctrl_b.ctrl_pressed = true
	editor.handle_editor_key(ctrl_b)
	check(not editor.maps_dock.visible and not editor.maps_toggle.button_pressed, "Ctrl + B hides the map list")
	editor.handle_editor_key(ctrl_b)
	check(editor.maps_dock.visible, "and shows it again")
	check(editor.show_tab_id(&"properties") and editor.properties_panel != null and editor.properties_panel.group == TMapPropertiesPanel.ALL_GROUPS, "one Properties tab")
	var groups: PackedStringArray = editor.properties_panel.sections.keys()
	check(groups.has("APP_MAP_GROUP_PLACE") and groups.has("APP_MAP_GROUP_AMBIENCE") and groups.has("APP_MAP_GROUP_RULES") and not groups.has(TMapPropertiesPanel.CONNECTIONS_GROUP),
		"with every group in a section, the connections apart (%s)" % ", ".join(groups))
	check(editor.show_tab_id(&"connections") and editor.properties_panel.group == TMapPropertiesPanel.CONNECTIONS_GROUP, "the connections have their own tab")
	check(editor.show_tab_id(&"properties:APP_MAP_GROUP_CONNECTIONS") and editor.tab_entries[editor._shown_tab].get("id") == &"connections", "and the old id leads there")
	editor.show_tab_id(&"properties")
	editor.properties_panel.sections["APP_MAP_GROUP_AMBIENCE"].folded = true
	check(editor.show_tab_id(&"properties:APP_MAP_GROUP_AMBIENCE") and not editor.properties_panel.sections["APP_MAP_GROUP_AMBIENCE"].folded, "a group's id opens the tab on its section, unfolded")
	editor.properties_panel.sections["APP_MAP_GROUP_RULES"].folded = true
	editor.show_tab_id(&"properties")
	check(editor.properties_panel.sections["APP_MAP_GROUP_RULES"].folded, "a folded section stays folded")
	editor.properties_panel.sections["APP_MAP_GROUP_RULES"].folded = false
	await _test_effects_tab(editor)
	await _test_events(editor)
	await _test_new_map(editor)
	await _test_extras(editor)
	await _test_layers(editor)
	await _test_tool_visibility(editor)
	await _test_tiles_extras(editor)
	await _test_module_tabs(editor)
	await _test_collision_tab(editor)
	check(not view.is_layer_visible("Collision") and not view.is_layer_visible("Behavior"), "data layers start hidden")
	check(editor.status_label.text.contains("petalburg_city"), "the status line names the map")
	await _test_animated_tile(editor)
	await _test_painting(editor)
	app.pop_screen()
	await _frames(2)
	viewport.queue_free()
	await _frames(2)
	TProjectService.delete_dir(base)


func _key(editor: TEditorScreen, keycode: Key, ctrl: bool) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	key.ctrl_pressed = ctrl
	editor._unhandled_key_input(key)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _mouse(view: TMapView, button: MouseButton, cell: Vector2i, pressed: bool, ctrl: bool = false) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.ctrl_pressed = ctrl
	event.position = view.offset + (Vector2(cell) + Vector2(0.5, 0.5)) * 16.0 * view.zoom
	view._gui_input(event)


func _move(view: TMapView, cell: Vector2i) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = view.offset + (Vector2(cell) + Vector2(0.5, 0.5)) * 16.0 * view.zoom
	view._gui_input(event)


func _test_painting(editor: TEditorScreen) -> void:
	editor.open_map("res://maps/petalburg_city.tscn")
	await _frames(2)
	var view: TMapView = editor.map_view
	view.zoom = 1.0
	view.offset = Vector2.ZERO
	check(view.active_layer != null and view.active_layer.name == "Ground", "painting: Ground is the layer painted first")
	check(editor.save_button.disabled and editor.undo_button.disabled, "painting: nothing to save or undo yet")
	check(editor.play_button != null and editor.play_button.icon_name == &"play" and editor.play_button.tooltip_text.contains("F5"), "play: the toolbar's Play button (F5)")
	editor.show_tab_id(&"tiles")
	await _frames(2)
	check(editor.palette != null and editor.palette.custom_minimum_size.x > 0.0, "painting: the Tiles tab shows the tile set")
	check(editor.palette_dock.visible and editor.palette_dock.get_parent() is VSplitContainer, "painting: the palette sits under the map")
	check(editor.resize_button != null and editor.resize_button.get_parent() != null, "painting: Change size is on the toolbar")
	check(editor._palette_key.begins_with(editor.palette.tile_set.path), "palette: it remembers its scroll by tile set and sheet")
	editor.palette.stamp_chosen.emit(TTileStamp.from_atlas(0, Vector2i(1, 0), Vector2i(2, 1)))
	check(view.stamp.size == Vector2i(2, 2) and view.tool == TMapView.Tool.PENCIL, "painting: a block picked from the palette")
	var ground: TEditorMap.Layer = view.active_layer
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(4, 4), true)
	_move(view, Vector2i(6, 4))
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(6, 4), false)
	check(ground.cells.get_tile(Vector2i(4, 4)).atlas == Vector2i(1, 0) and ground.cells.get_tile(Vector2i(7, 5)).atlas == Vector2i(2, 1), "pencil: a stroke lays the block along its grid")
	check(not editor.save_button.disabled and not editor.undo_button.disabled and editor.status_label.text.contains("•"), "pencil: unsaved changes shown")
	_key(editor, KEY_Z, true)
	check(ground.cells.get_tile(Vector2i(7, 5)).atlas != Vector2i(2, 1), "Ctrl+Z undoes the stroke")
	_key(editor, KEY_Y, true)
	check(ground.cells.get_tile(Vector2i(7, 5)).atlas == Vector2i(2, 1), "Ctrl+Y redoes it")
	_key(editor, KEY_B, false)
	check(view.tool == TMapView.Tool.BUCKET and editor.tool_buttons[1].button_pressed, "B: the bucket")
	view.stamp = TTileStamp.single(TTileCells.Tile.make(0, Vector2i(3, 3)))
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(4, 4), true)
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(4, 4), false)
	check(ground.cells.get_tile(Vector2i(4, 4)).atlas == Vector2i(3, 3), "bucket: fills")
	_key(editor, KEY_N, false)
	_mouse(view, MOUSE_BUTTON_RIGHT, Vector2i(10, 10), true)
	_move(view, Vector2i(11, 11))
	_mouse(view, MOUSE_BUTTON_RIGHT, Vector2i(11, 11), false)
	check(view.stamp.size == Vector2i(2, 2) and view.stamp.tiles[Vector2i.ZERO].equals(ground.cells.get_tile(Vector2i(10, 10))), "right drag: picks a block from the map")
	_key(editor, KEY_S, true)
	check(not editor.map.history.is_dirty() and editor.save_button.disabled, "Ctrl+S saves")
	var reloaded: TEditorMap = TEditorMap.load_from(editor.project_path(), "res://maps/petalburg_city.tscn")
	check(reloaded.layer("Ground").cells.get_tile(Vector2i(4, 4)).atlas == Vector2i(3, 3), "the saved map has the changes")
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(2, 2), true)
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(2, 2), false)
	check(editor.handle_back(), "back with unsaved changes asks first")
	await _frames(2)
	for dialog: Node in app.find_children("*", "TConfirmDialog", true, false):
		(dialog as TConfirmDialog).confirmed.emit()
	await _frames(2)


func _test_animated_tile(editor: TEditorScreen) -> void:
	editor.open_map("res://maps/petalburg_city.tscn")
	await _frames(2)
	var sheet: Image = Image.create_empty(64, 16, false, Image.FORMAT_RGBA8)
	for i: int in 4:
		sheet.fill_rect(Rect2i(i * 16, 0, 16, 16), Color.from_hsv(i / 4.0, 0.8, 0.9))
	var file: String = editor.project_path().get_base_dir().path_join("lava.png")
	sheet.save_png(file)
	var dialog: TDialog = editor.open_animation_dialog(file)
	await _frames(2)
	var preview: TAnimationPreview = dialog.find_children("*", "TAnimationPreview", true, false)[0] as TAnimationPreview
	check(preview.frames == 4 and preview.frame_size == Vector2i(16, 16), "animated tile: the window guesses four 16 px frames")
	dialog.close()
	var id: int = editor.add_animated_tile(file, Vector2i(16, 16), 4, 0.2)
	check(id >= 0 and editor.map_view.stamp.tiles[Vector2i.ZERO].source == id, "animated tile: added and ready to paint")
	check(editor.map_view._animated, "animated tile: the view plays animations")
	check(FileAccess.file_exists(editor.project_path().path_join("assets/tiles/animated/lava.png")), "animated tile: the sheet is in the project")
	var text: String = FileAccess.get_file_as_string(editor.project_path().path_join("tilesets/emerald_general_petalburg.tres"))
	check(text.contains("res://assets/tiles/animated/lava.png") and text.contains("0:0/animation_frame_3/duration = 0.2"), "animated tile: the tile set file has it")


func _test_effects_tab(editor: TEditorScreen) -> void:
	var map_tabs: Array = editor.tab_entries.map(func(entry: Dictionary) -> StringName: return StringName(entry.get("id", "")))
	check(not map_tabs.has(&"effects"), "effects: not a tab of the map")
	editor.show_tab_id(&"collision")
	await _frames(2)
	var link: Button = null
	for node: Node in editor.find_children("*", "Button", true, false):
		if (node as Button).text == "APP_EDITOR_EDIT_STEP_EFFECTS" and node.is_visible_in_tree():
			link = node as Button
	check(link != null, "effects: the Collision tab links to them")
	if link != null:
		link.pressed.emit()
	await _frames(2)
	var panels: Array[Node] = editor.find_children("*", "TStepEffectsPanel", true, false)
	check(panels.size() == 1 and editor.shown_module == TEditorScreen.MODULE_DATA, "effects: a tab of the Data module, opened from the link (%d)" % panels.size())
	if panels.is_empty():
		return
	var panel: TStepEffectsPanel = panels[0] as TStepEffectsPanel
	var sheet: Image = Image.create_empty(48, 16, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.2, 0.6, 1.0))
	var file: String = editor.project_path().get_base_dir().path_join("splash.png")
	sheet.save_png(file)
	var added: TStepEffects.Effect = panel.add_from_sheet(file)
	check(added != null and added.frames == 3 and added.frame_size == Vector2i(16, 16), "effects: a sheet becomes an effect, frames guessed")
	check(FileAccess.file_exists(editor.project_path().path_join("assets/step_effects/splash.png")), "effects: the sheet is copied into the project")
	var written: Array[TStepEffects.Effect] = TStepEffects.read(panel.file_path())
	check(written.size() == panel.effects.size() and written[written.size() - 1].sheet == "res://assets/step_effects/splash.png", "effects: written to data/step_effects.json")
	added.hold = true
	panel.save()
	check(TStepEffects.read(panel.file_path())[panel.effects.size() - 1].hold, "effects: changes are written")
	editor.show_tab_id(&"tiles")
	await _frames(1)
	editor.show_module(TEditorScreen.MODULE_MAPS)


func _test_events(editor: TEditorScreen) -> void:
	var was: String = editor.map.res_path
	check(editor.open_map("res://maps/test_map.tscn"), "events: the test map opens")
	await _frames(2)
	var count: int = editor.map.events.size()
	var added: TMapEvent = editor.add_event(&"character")
	check(added != null and editor.map.events.size() == count + 1 and editor.map_view.selected == added, "events: Add event places a character and selects it")
	check(editor.inspector != null and editor.inspector.visible and editor.map_view.tool == TMapView.Tool.SELECT and editor.tab_entries[editor._shown_tab].get("id") == &"events", "events: the Events tab shows it, the select tool is on")
	check(editor.events_list != null and editor.events_list.item_count == count + 1 and editor.events_list.is_selected(count), "events: listed and selected in the Events tab")
	editor.set_tool(TMapView.Tool.PENCIL)
	check(editor.tab_entries[editor._shown_tab].get("id") == &"tiles", "events: a painting tool shows the Tiles tab")
	check(editor.palette_dock.visible, "events: and the palette with it")
	editor.show_tab_id(&"events")
	check(not editor.palette_dock.visible, "events: the Events tab hides the palette")
	editor.set_tool(TMapView.Tool.PENCIL)
	editor.map_view.select_event(added)
	var ball: TMapEvent = editor.add_event(&"item_ball")
	check(ball != null and ball.component_name == "Pokemon" and ball.event_text("event_flag") == "FLAG_TEST_MAP_ITEM_BALL", "events: a module's item ball, with its hide flag")
	await _frames(1)
	check(not editor.find_children("*", "TBw2EventPanel", true, false).is_empty(), "events: its Pokémon fields in the Events tab")
	editor.map_view.undo()
	editor.map_view.select_event(added)
	var press: InputEventKey = InputEventKey.new()
	press.pressed = true
	press.keycode = KEY_D
	press.ctrl_pressed = true
	check(editor.handle_editor_key(press), "events: Ctrl + D")
	check(editor.map.events.size() == count + 2 and editor.map_view.selected != added and editor.map_view.selected.cell != added.cell, "events: duplicated next to it and selected")
	press.ctrl_pressed = false
	press.keycode = KEY_DELETE
	editor.handle_editor_key(press)
	check(editor.map.events.size() == count + 1 and editor.map_view.selected == null and not editor.inspector.visible, "events: Del deletes the selected one")
	editor.map_view.select_event(editor.map.event_named("Player"))
	editor.handle_editor_key(press)
	check(editor.map.event_named("Player") != null, "events: the player's start is never deleted")
	editor.map_view.undo()
	editor.map_view.undo()
	editor.map_view.undo()
	check_eq(editor.map.events.size(), count, "events: undone")
	editor.map.history.mark_saved()
	editor.open_warp_target(editor.map.event_named("door"))
	await _frames(2)
	check(editor.map.res_path == "res://maps/petalburg_city.tscn" and editor.map_view.selected != null and editor.map_view.selected.name == "warp_0", "warps: double-click opens where it leads, on the warp it arrives at")
	editor.open_map("res://maps/route_102.tscn")
	await _frames(1)
	check(editor.map_view.neighbours.size() == 1 and editor.map_view.neighbour_at(Vector2i(editor.map.bounds().position.x - 1, 0)) != null, "connections: Petalburg is drawn past the left edge")
	editor.map.history.mark_saved()
	editor.open_map(was)
	await _frames(2)


func _test_new_map(editor: TEditorScreen) -> void:
	var was: String = editor.map.res_path
	var count: int = editor.maps.size()
	var made: String = editor.create_map("My Route", Vector2i(12, 9))
	await _frames(2)
	check(made == "res://maps/my_route.tscn" and editor.maps.size() == count + 1 and editor.map.res_path == made, "new map: made, listed and opened")
	check_eq(editor.map.bounds().size, Vector2i(12, 9), "new map: its size")
	check_eq(editor.create_map("My Route", Vector2i(3, 3)), "", "new map: not over another")
	var ground: TEditorMap.Layer = editor._first_tile_layer()
	var corner: TTileCells.Tile = TTileCells.Tile.make(ground.tile_set.sources.keys()[0], Vector2i(1, 0))
	ground.cells.cells[Vector2i(0, 0)] = corner
	editor.map_view.stamp = TTileStamp.single(TTileCells.Tile.make(ground.tile_set.sources.keys()[0], Vector2i(3, 0)))
	editor.resize_map(Vector2i(15, 9))
	check(editor.map.bounds().size == Vector2i(15, 9) and editor.map.history.is_dirty(), "resize: from the screen")
	var grown: TTileCells.Tile = ground.cells.get_tile(Vector2i(14, 4))
	check(grown != null and grown.atlas == Vector2i(1, 0), "resize: new cells take the top-left tile, not the pencil's")
	editor.map_view.undo()
	check_eq(editor.map.bounds().size, Vector2i(12, 9), "resize: undone")
	editor.map.history.mark_saved()
	editor.open_map(was)
	await _frames(2)


func _test_extras(editor: TEditorScreen) -> void:
	var zoom: int = editor.map.text.of_kind("node")[0].property("camera_zoom", "1").to_int()
	var expected: Vector2i = Vector2i(ceili(640.0 / (maxi(1, zoom) * 16)), ceili(360.0 / (maxi(1, zoom) * 16)))
	check_eq(editor.player_view_cells(), expected, "player view: the camera's cells")
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_P
	editor.handle_editor_key(key)
	check(editor.map_view.show_player_view, "player view: P shows it")
	editor.handle_editor_key(key)
	key.keycode = KEY_R
	editor.handle_editor_key(key)
	check(editor.map_view.ruler, "ruler: R turns it on")
	editor.set_tool(TMapView.Tool.PENCIL)
	editor.set_active_layer(editor.map.layer("Ground"))
	var view: TMapView = editor.map_view
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = view.offset + Vector2(8, 8) * view.zoom
	view._gui_input(press)
	press.pressed = false
	view._gui_input(press)
	check(not editor.map.history.can_undo(), "ruler: dragging measures, it does not paint")
	editor.set_ruler(false)
	view.stamp = TTileStamp.single(TTileCells.Tile.make(0, Vector2i(2, 0)))
	press.pressed = true
	view._gui_input(press)
	press.pressed = false
	view._gui_input(press)
	editor.resize_map(editor.map.bounds().size + Vector2i(1, 0))
	var steps: Array[Dictionary] = editor.map.history.steps()
	check(steps.size() == 2 and steps[0]["done"] and steps[1]["done"], "history: a stroke and a resize, one step each (%d)" % steps.size())
	editor.map.history.go_to(0)
	check(not editor.map.history.can_undo() and editor.map.history.steps().size() == 2 and not editor.map.history.steps()[0]["done"], "history: back to the opened map, both redoable")
	editor.map.history.go_to(2)
	check(not editor.map.history.can_redo(), "history: forward again")
	editor.map.history.go_to(0)
	editor.map.history.mark_saved()
	var dialog: TDialog = editor.open_history()
	check(dialog != null, "history: the dialog opens")
	if dialog != null:
		dialog.close()
	await _frames(2)


## The Tiles tab's layers: "Add layer" saves the pending edits first, writes the layer just over
## the painted one and paints it; moving and removing rebuild the list.
func _test_layers(editor: TEditorScreen) -> void:
	editor.show_tab_id(&"tiles")
	var view: TMapView = editor.map_view
	var ground: TEditorMap.Layer = editor.map.layer("Ground")
	editor.set_active_layer(ground)
	view.stamp = TTileStamp.single(TTileCells.Tile.make(0, Vector2i(2, 2)))
	editor.set_tool(TMapView.Tool.PENCIL)
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(1, 1), true)
	_mouse(view, MOUSE_BUTTON_LEFT, Vector2i(1, 1), false)
	check(editor.map.history.is_dirty(), "layers: an unsaved stroke")
	var dialog: TDialog = editor.open_add_layer_dialog()
	check(dialog != null, "layers: Add layer asks its name and tile set")
	if dialog != null:
		dialog.close()
	var under: TEditorMap.Layer = editor.map.layer("Ground")
	var path: String = under.tile_set_path
	check(editor.change_layers(func() -> Error: return editor.map.add_layer("Details", path, false, under), "Details"), "layers: added")
	await _frames(2)
	check(not editor.map.history.is_dirty() and editor.map.layer("Ground").cells.get_tile(Vector2i(1, 1)).atlas == Vector2i(2, 2), "layers: the stroke was saved first")
	check(editor.map.layer("Details") != null and view.active_layer == editor.map.layer("Details"), "layers: the new layer is the one painted")
	var names: PackedStringArray = PackedStringArray()
	for layer: TEditorMap.Layer in editor.map.tile_layers():
		names.append(layer.name)
	check(names.find("Details") == names.find("Ground") + 1, "layers: just over the layer that was painted (%s)" % ", ".join(names))
	view.zoom = 3.0
	view.offset = Vector2(40, 24)
	await _frames(2)
	check(editor.change_layers(func() -> Error: return editor.map.move_layer(editor.map.layer("Details"), 1), "Details"), "layers: moved")
	await _frames(2)
	check(is_equal_approx(view.zoom, 3.0) and view.offset.is_equal_approx(Vector2(40, 24)), "layers: changing them keeps the zoom and the place (%s, %s)" % [view.zoom, view.offset])
	editor.set_active_layer(editor.map.layer("Details"))
	view.stamp = TTileStamp.single(TTileCells.Tile.make(0, Vector2i(1, 1)))
	view.locked_layers["Details"] = true
	check(not view.can_paint(), "layers: a locked layer cannot be painted")
	view.locked_layers.clear()
	check(view.can_paint(), "layers: unlocked it can")
	check(editor.duplicate_layer(editor.map.layer("Details")) and editor.map.layer("DetailsCopy") != null and view.active_layer == editor.map.layer("DetailsCopy"), "layers: duplicated, the copy painted")
	check(editor.change_layers(func() -> Error: return editor.map.remove_layer(editor.map.layer("DetailsCopy"))), "layers: the copy removed")
	check(editor.change_layers(func() -> Error: return editor.map.remove_layer(editor.map.layer("Details"))) and editor.map.layer("Details") == null, "layers: removed")


## The Collision tab: the data layers show and are painted, the palette shows theirs, a painting
## tool keeps the tab; back on Tiles they hide and the tile layer painted before comes back.
func _test_collision_tab(editor: TEditorScreen) -> void:
	editor.show_tab_id(&"tiles")
	var view: TMapView = editor.map_view
	editor.set_active_layer(editor.map.layer("Cover"))
	check(editor.show_tab_id(&"collision") and editor.collision_mode, "collision: its own tab")
	await _frames(2)
	check(view.active_layer != null and view.active_layer.data and view.is_layer_visible("Collision") and view.is_layer_visible("Behavior"), "collision: the data layers show and one is painted")
	check(editor.palette_dock.visible and editor.palette.tile_set == view.active_layer.tile_set, "collision: the palette shows the data tiles")
	editor.set_active_layer(editor.map.layer("Behavior"))
	editor.set_tool(TMapView.Tool.SELECT)
	editor.set_tool(TMapView.Tool.PENCIL)
	check(editor.tab_entries[editor._shown_tab].get("id") == &"collision", "collision: a painting tool after the events comes back to it")
	editor.show_tab_id(&"events")
	check(not view.is_layer_visible("Collision") and not view.is_layer_visible("Behavior") and not editor.collision_mode, "collision: the Events tab hides the data layers")
	editor.show_tab_id(&"collision")
	check(view.active_layer == editor.map.layer("Behavior"), "collision: back from the events, the data layer painted there")
	editor.show_tab_id(&"tiles")
	check(not editor.collision_mode and view.active_layer == editor.map.layer("Cover"), "collision: back on Tiles, the tile layer painted before")
	check(not view.is_layer_visible("Collision") and not view.is_layer_visible("Behavior"), "collision: the data layers hide")
	editor.show_tab_id(&"collision")
	check(view.active_layer == editor.map.layer("Behavior"), "collision: and the data layer painted there is kept")
	editor.show_tab_id(&"tiles")



## The map tree's views: by kind (towns, routes; an indoor map under the map it leads out to), groups
## made by hand (kept in the project's data/map_groups.json) and folders.
func _test_map_tree(editor: TEditorScreen) -> void:
	var tree: TMapTree = editor.maps_tree
	tree.set_view(TMapTree.View.KIND)
	var headings: PackedStringArray = PackedStringArray()
	for child: TreeItem in tree.tree.get_root().get_children():
		headings.append(child.get_text(0))
	check(headings.has(tr("APP_MAPS_TOWNS").to_upper()) and headings.has(tr("APP_MAPS_ROUTES").to_upper()), "tree: by kind, towns and routes (%s)" % ", ".join(headings))
	var house: String = "res://maps/littleroot_town_brendans_house_1f.tscn"
	if editor.maps.has(house):
		check_eq(tree.parent_of(house), "res://maps/littleroot_town.tscn", "tree: a house hangs under the town it leads out to")
		var upstairs: String = "res://maps/littleroot_town_brendans_house_2f.tscn"
		if editor.maps.has(upstairs):
			check_eq(tree.parent_of(upstairs), house, "tree: its upstairs under the house")
	check_eq(TMapTree.pretty_name("res://maps/oldale_town_mart.tscn", "res://maps/oldale_town.tscn"), "Mart", "tree: a map's name without its town's")
	check_eq(TMapTree.pretty_name("res://maps/littleroot_town_brendans_house_2f.tscn", "res://maps/littleroot_town.tscn"), "Brendans House 2F", "tree: floors as 2F")
	tree.set_view(TMapTree.View.GROUPS)
	check(tree.listed_maps().size() == editor.maps.size() and tree.group_bar.visible, "tree: groups, every map out of a group at first")
	tree.move_to_group(editor.maps[0], "Start")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(editor.project_path().path_join(TMapTree.GROUPS_FILE)))
	check(saved != null and (saved["groups"] as Array).size() == 1 and ((saved["groups"] as Array)[0]["maps"] as Array).has(editor.maps[0]), "tree: a group is kept in the project")
	check(tree.rename_group("Start", "Opening") and not tree.rename_group("Missing", "X"), "tree: a group renames")
	check_eq(tree.tree.get_root().get_child(0).get_text(0), "Opening", "tree: the group first, with its map")
	check(tree.group_bar.visible and tree.group_picker.item_count == 3, "tree: the Group picker under the tree: No group, Opening, New group…")
	tree.move_to_group(editor.maps[1], "Second")
	tree.set_current(editor.maps[0])
	tree.refresh()
	check_eq(tree.group_picker.get_item_text(tree.group_picker.selected), "Opening", "tree: the picker shows the open map's group")
	tree.group_picker.select(2)
	tree.group_picker.item_selected.emit(2)
	check_eq(tree.group_of(editor.maps[0]), "Second", "tree: the picker moves the open map to another group")
	tree.group_picker.item_selected.emit(0)
	check_eq(tree.group_of(editor.maps[0]), "", "tree: and out of every group")
	tree.move_to_group(editor.maps[0], "Opening")
	await _frames(1)
	var second_heading: TreeItem = null
	var first_row: TreeItem = null
	for heading: TreeItem in tree.tree.get_root().get_children():
		if heading.get_text(0) == "Second":
			second_heading = heading
		for row: TreeItem in heading.get_children():
			if str(row.get_metadata(0)) == editor.maps[0]:
				first_row = row
	check(second_heading != null and first_row != null, "tree: the rows to drag between")
	if second_heading != null and first_row != null:
		var from: Vector2 = tree.tree.get_item_area_rect(first_row).get_center()
		var to: Vector2 = tree.tree.get_item_area_rect(second_heading).get_center()
		var dragged: Variant = tree._drag_data(from)
		check(dragged is Dictionary and tree._can_drop(to, dragged), "tree: a map can be dragged onto a group")
		check_eq(str(tree.drop_group(to)), "Second", "tree: the group under the drop")
		tree._drop(to, dragged)
		check_eq(tree.group_of(editor.maps[0]), "Second", "tree: dropped on a group, the map moves there")
	tree.delete_group("Second")
	tree.delete_group("Opening")
	check(tree.groups().is_empty(), "tree: a group deletes, its maps out of every group")
	tree.set_view(TMapTree.View.FOLDERS)
	check(tree.tree.get_root().get_child(0).get_text(0) == "maps/" and tree.listed_maps().size() == editor.maps.size(), "tree: folders")
	tree.set_view(TMapTree.View.KIND)


## The Pokémon module's tabs: the marts in the Data module with their panel, and Wild Pokémon in the
## map's place.
## Picking a tile keeps the painting tool; the map's border shows in the view; the map list and
## the layer options have no repeated buttons; a PNG becomes a sheet of the layer's tile set.
func _test_tiles_extras(editor: TEditorScreen) -> void:
	editor.show_tab_id(&"tiles")
	await _frames(1)
	var layer: TEditorMap.Layer = editor._first_tile_layer()
	editor.set_active_layer(layer)
	var source: int = layer.tile_set.sources.keys()[0]
	var stamp: TTileStamp = TTileStamp.single(TTileCells.Tile.make(source, Vector2i(1, 0)))
	editor.set_tool(TMapView.Tool.BUCKET)
	editor.palette.stamp_chosen.emit(stamp)
	check_eq(editor.map_view.tool, TMapView.Tool.BUCKET, "picking a tile keeps the bucket")
	editor.set_tool(TMapView.Tool.EYEDROPPER)
	editor.map_view.stamp_picked.emit(stamp)
	check_eq(editor.map_view.tool, TMapView.Tool.BUCKET, "the eyedropper goes back to the bucket")
	editor.set_tool(TMapView.Tool.PENCIL)
	editor.palette.stamp_chosen.emit(stamp)
	check_eq(editor.map_view.tool, TMapView.Tool.PENCIL, "and the pencil stays the pencil")
	check(TMapBorder.has_border(editor.map) == (editor.map_view.border_texture != null), "the map's border shows in the view (%s)" % editor.map.res_path)
	var texts: PackedStringArray = PackedStringArray()
	for node: Node in editor.maps_dock.find_children("*", "Button", true, false):
		texts.append((node as Button).text)
	check(not texts.has("APP_EDITOR_NEW_MAP") and not texts.has("APP_MAPS_NEW_GROUP"), "the map list has no New map / New group buttons below (the header has them)")
	var grids: int = 0
	for node: Node in editor.find_children("*", "CheckButton", true, false):
		if (node as CheckButton).text == "APP_EDITOR_GRID":
			grids += 1
	check_eq(grids, 0, "the layer options have no grid switch (the toolbar has it)")
	var sheet: Image = Image.create_empty(48, 32, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 1), Vector2i(0, 1)]:
		sheet.fill_rect(Rect2i(cell * 16 + Vector2i(4, 4), Vector2i(8, 8)), Color(0.2, 0.6, 0.9))
	var file: String = editor.project_path().path_join("incoming_sheet.png")
	sheet.save_png(file)
	var id: int = editor.add_atlas_sheet(file)
	check(id >= 0 and layer.tile_set.sources[id].tiles.size() == 4, "a PNG becomes a sheet of 4 tiles (the 2 clear cells left out)")
	var tileset_text: String = FileAccess.get_file_as_string(TGodotText.project_file(editor.project_path(), layer.tile_set.path))
	check(tileset_text.contains("res://assets/tiles/atlases/incoming_sheet.png") and tileset_text.contains("2:1/0 = 0") and not tileset_text.contains("atlas_incoming_sheet_%d\")\n1:1/0" % id), "written to the tile set file")
	check(FileAccess.file_exists(editor.project_path().path_join("assets/tiles/atlases/incoming_sheet.png")), "the sheet copied into the project")
	TEditorTileSet.forget()
	var reread: TEditorTileSet = TEditorTileSet.load_from(editor.project_path(), layer.tile_set.path)
	check(reread != null and reread.sources.has(id) and reread.sources[id].tiles.size() == 4, "read back as the editor reads tile sets")


## The toolbar's tools show on the Tiles and Collision tabs only.
func _test_tool_visibility(editor: TEditorScreen) -> void:
	for pair: Array in [[&"tiles", true], [&"events", false], [&"collision", true], [&"properties", false], [&"connections", false], [&"tiles", true]]:
		editor.show_tab_id(pair[0] as StringName)
		await _frames(1)
		var shown: bool = editor.tool_buttons[0].visible and editor.tool_buttons[3].visible and editor.tools_separator.visible
		var hidden: bool = not editor.tool_buttons[0].visible and not editor.tool_buttons[3].visible and not editor.tools_separator.visible
		check(shown if bool(pair[1]) else hidden, "tools %s on %s" % ["shown" if bool(pair[1]) else "hidden", pair[0]])


func _test_module_tabs(editor: TEditorScreen) -> void:
	check(editor.show_tab_id(&"marts") and editor.shown_module == TEditorScreen.MODULE_DATA, "module tabs: the marts in the Data module")
	await _frames(2)
	check(editor._data_body.get_child_count() > 0 and editor._data_body.get_child(0) is TMartsPanel, "module tabs: with their panel")
	check(editor.show_tab_id(&"species_graphics") and editor._wide_shown and not editor._map_outer.visible and not editor.split.is_side_visible() and editor.maps_dock.visible, "module tabs: Wild Pokémon takes the map's place, the map list stays")
	await _frames(2)
	check(editor._wide_body.get_child_count() > 0 and editor._wide_body.get_child(0) is TEncountersPanel, "module tabs: the wild table there")
	editor.show_tab_id(&"tiles")
	check(not editor._wide_shown and editor._map_outer.visible and editor.split.is_side_visible(), "module tabs: back on Tiles, the map and the side panel")
	check(editor.module_buttons.has(&"trainers") and editor.module_buttons[&"trainers"].visible, "module tabs: the Trainers module on the rail")
	check(editor.show_tab_id(&"trainers") and editor.shown_module == &"trainers", "module tabs: its page")
	await _frames(2)
	check(editor.area_bodies[&"trainers"].get_child_count() > 0 and editor.area_bodies[&"trainers"].get_child(0) is TTrainersPanel, "module tabs: the trainers panel")
	editor.show_module(TEditorScreen.MODULE_MAPS)
