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
	var project: String = ProjectSettings.globalize_path("res://templates/pokebw2")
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
	editor.tabs.selected = 1
	editor._show_tab(1)
	await _frames(2)
	var checks: Array[Node] = editor.find_children("*", "CheckBox", true, false)
	check(checks.size() == 4, "the Layers tab lists the map's layers (%d)" % checks.size())
	check(editor.status_label.text.contains("petalburg_city"), "the status line names the map")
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
