class_name TMapView
extends Control
## The map editor's canvas: draws a `TEditorMap`'s tile layers and lets the user look around it.
## Mouse: wheel scrolls (Shift: sideways), Ctrl + wheel zooms at the pointer, middle button or
## Space + left button drags the view. Keys: Ctrl + `+` / `-` zoom, Ctrl + 0 fits the map,
## Ctrl + G shows the grid. Data layers are not drawn here (they get their own view).
## Painting on `active_layer` with `stamp`: left button with the pencil (a stroke is one undo step;
## a block stamp tiles from where the stroke starts), the bucket (Ctrl: every matching cell) or the
## eyedropper; the right button picks from the map at any time (drag: a block; an empty cell
## erases), as porymap.

signal hovered(cell: Vector2i, inside: bool)
signal zoom_changed(zoom: float)
## The map changed (a stroke, a fill, an undo or redo).
signal edited
## The eyedropper picked a stamp from the map.
signal stamp_picked(stamp: TTileStamp)

enum Tool { PENCIL, BUCKET, EYEDROPPER }

const ZOOMS: Array[float] = [0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 6.0, 8.0]
const SCROLL_STEP: float = 48.0
const FIT_MARGIN: float = 24.0
## How see-through the data layers (collision, behavior) are over the map.
const DATA_ALPHA: float = 0.6
## How often animated tiles are redrawn (seconds).
const ANIMATION_STEP: float = 1.0 / 30.0
## How strong the grid lines are over the tiles (the theme's strong border colour).
const GRID_ALPHA: float = 0.45

var map: TEditorMap = null
var zoom: float = 2.0
var offset: Vector2 = Vector2.ZERO
var show_grid: bool = false
var hidden_layers: Dictionary[String, bool] = {}
var tool: Tool = Tool.PENCIL
var active_layer: TEditorMap.Layer = null
var stamp: TTileStamp = null

## Seconds since the map opened: drives animated tiles.
var time: float = 0.0
var _animated: bool = false
var _since_redraw: float = 0.0
var _painting: bool = false
var _stroke_origin: Vector2i = Vector2i.ZERO
var _last_painted: Vector2i = Vector2i(-99999, -99999)
var _picking: bool = false
var _pick_from: Vector2i = Vector2i.ZERO

var _panning: bool = false
var _space_down: bool = false
var _last_cell: Vector2i = Vector2i(-99999, -99999)


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows `value` (null: nothing) fitted to the view.
func show_map(value: TEditorMap) -> void:
	map = value
	time = 0.0
	_animated = false
	if map != null:
		for layer: TEditorMap.Layer in map.layers:
			if layer.tile_set != null and layer.tile_set.has_animations():
				_animated = true
	hidden_layers.clear()
	if map != null:
		for layer: TEditorMap.Layer in map.layers:
			if not layer.visible or layer.data:
				hidden_layers[layer.name] = true
	fit.call_deferred()
	queue_redraw()


func set_layer_visible(layer_name: String, on: bool) -> void:
	if on:
		hidden_layers.erase(layer_name)
	else:
		hidden_layers[layer_name] = true
	queue_redraw()


func is_layer_visible(layer_name: String) -> bool:
	return not hidden_layers.has(layer_name)


func set_grid(on: bool) -> void:
	show_grid = on
	queue_redraw()


## The whole map in view, at the largest zoom step that fits.
func fit() -> void:
	if map == null or size.x <= 0.0:
		return
	var rect: Rect2 = _map_rect()
	var best: float = ZOOMS[0]
	for step: float in ZOOMS:
		if rect.size.x * step <= size.x - FIT_MARGIN * 2.0 and rect.size.y * step <= size.y - FIT_MARGIN * 2.0:
			best = step
	_set_zoom(best, size / 2.0)
	offset = (size - rect.size * zoom) / 2.0 - rect.position * zoom
	queue_redraw()


## Zooms one step in (`direction` 1) or out (-1), keeping `focus` (a point of the view) in place.
func zoom_step(direction: int, focus: Vector2 = Vector2(-1, -1)) -> void:
	var at: int = ZOOMS.find(zoom)
	if at < 0:
		at = 2
	_set_zoom(ZOOMS[clampi(at + direction, 0, ZOOMS.size() - 1)], focus if focus.x >= 0.0 else size / 2.0)


## The cell under a point of the view.
func cell_at(point: Vector2) -> Vector2i:
	var tile: Vector2 = Vector2(_tile_size())
	var world: Vector2 = (point - offset) / zoom
	return Vector2i(floori(world.x / tile.x), floori(world.y / tile.y))


func _set_zoom(value: float, focus: Vector2) -> void:
	if is_equal_approx(value, zoom):
		return
	var world: Vector2 = (focus - offset) / zoom
	zoom = value
	offset = focus - world * zoom
	zoom_changed.emit(zoom)
	queue_redraw()


func _tile_size() -> Vector2i:
	return map.tile_size() if map != null else Vector2i(16, 16)


func _map_rect() -> Rect2:
	var cells: Rect2i = map.bounds()
	var tile: Vector2 = Vector2(_tile_size())
	return Rect2(Vector2(cells.position) * tile, Vector2(cells.size) * tile)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"sunken", TTokens.COLORS_TYPE))
	if map == null:
		return
	draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	var tile: Vector2 = Vector2(_tile_size())
	var view: Rect2 = Rect2(-offset / zoom, size / zoom).grow(tile.x)
	var ordered: Array[TEditorMap.Layer] = map.layers.duplicate()
	ordered.sort_custom(func(a: TEditorMap.Layer, b: TEditorMap.Layer) -> bool: return a.z_index < b.z_index)
	for layer: TEditorMap.Layer in ordered:
		if layer.tile_set == null or hidden_layers.has(layer.name):
			continue
		var tint: Color = Color(1, 1, 1, DATA_ALPHA) if layer.data else Color.WHITE
		for cell: Vector2i in layer.cells.cells:
			var target: Rect2 = Rect2(Vector2(cell) * tile, tile)
			if not view.intersects(target):
				continue
			var placed: TTileCells.Tile = layer.cells.cells[cell]
			var source: TEditorTileSet.Source = layer.tile_set.sources.get(placed.source)
			if source != null and source.texture != null:
				draw_texture_rect_region(source.texture, target, source.region_at(placed.atlas, time), tint)
	var bounds: Rect2 = _map_rect()
	if show_grid and zoom >= 1.0:
		var line: Color = get_theme_color(&"border_strong", TTokens.COLORS_TYPE)
		line.a = GRID_ALPHA
		var width: float = 1.0 / zoom
		var x: float = bounds.position.x
		while x <= bounds.end.x:
			draw_line(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y), line, width)
			x += tile.x
		var y: float = bounds.position.y
		while y <= bounds.end.y:
			draw_line(Vector2(bounds.position.x, y), Vector2(bounds.end.x, y), line, width)
			y += tile.y
	draw_rect(bounds, get_theme_color(&"border_strong", TTokens.COLORS_TYPE), false, 1.0 / zoom)
	_draw_cursor(tile, bounds)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Under the pointer: what the pencil would lay (half see-through), the block being picked, or
## the hovered cell.
func _draw_cursor(tile: Vector2, bounds: Rect2) -> void:
	var accent: Color = get_theme_color(&"accent", TTokens.COLORS_TYPE)
	if _picking:
		var start: Vector2i = Vector2i(mini(_pick_from.x, _last_cell.x), mini(_pick_from.y, _last_cell.y))
		var size_cells: Vector2i = (_pick_from - _last_cell).abs() + Vector2i.ONE
		draw_rect(Rect2(Vector2(start) * tile, Vector2(size_cells) * tile), accent, false, 2.0 / zoom)
		return
	if _last_cell.x <= -99999 or not bounds.has_point(Vector2(_last_cell) * tile + tile / 2.0):
		return
	var cursor_size: Vector2i = Vector2i.ONE
	if tool == Tool.PENCIL and stamp != null and active_layer != null and active_layer.tile_set != null:
		cursor_size = stamp.size
		var origin: Vector2i = _snap(_last_cell) if _painting else _last_cell
		for offset: Vector2i in stamp.tiles:
			var placed: TTileCells.Tile = stamp.tiles[offset]
			var source: TEditorTileSet.Source = active_layer.tile_set.sources.get(placed.source)
			if source != null and source.texture != null:
				draw_texture_rect_region(source.texture, Rect2(Vector2(origin + offset) * tile, tile), source.region(placed.atlas), Color(1, 1, 1, 0.65))
		draw_rect(Rect2(Vector2(origin) * tile, Vector2(cursor_size) * tile), accent, false, 2.0 / zoom)
		return
	draw_rect(Rect2(Vector2(_last_cell) * tile, Vector2(cursor_size) * tile), accent, false, 2.0 / zoom)


## Animated tiles advance; the view redraws a few times a second, only when the map has some.
func _process(delta: float) -> void:
	if not _animated or not is_visible_in_tree():
		return
	time += delta
	_since_redraw += delta
	if _since_redraw >= ANIMATION_STEP:
		_since_redraw = 0.0
		queue_redraw()


## Rechecks whether the map has animated tiles (after a tile set changed).
func refresh_animations() -> void:
	_animated = false
	if map != null:
		for layer: TEditorMap.Layer in map.layers:
			if layer.tile_set != null and layer.tile_set.has_animations():
				_animated = true
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if button.pressed and not has_focus():
			grab_focus()
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
				if button.pressed:
					_wheel(button)
				accept_event()
			MOUSE_BUTTON_MIDDLE:
				_panning = button.pressed
				accept_event()
			MOUSE_BUTTON_LEFT:
				if _space_down or (_panning and not button.pressed):
					_panning = button.pressed
				else:
					_left(button)
				accept_event()
			MOUSE_BUTTON_RIGHT:
				_right(button)
				accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if _panning:
			offset += motion.relative
			queue_redraw()
		_hover(motion.position)
		if _painting and tool == Tool.PENCIL:
			_paint_at(_last_cell)
		return
	var key: InputEventKey = event as InputEventKey
	if key != null:
		if key.keycode == KEY_SPACE:
			_space_down = key.pressed
			if not key.pressed:
				_panning = false
			accept_event()
		elif key.pressed and handle_shortcut(key):
			accept_event()


## The view's keyboard shortcuts (also called by the screen). True when `key` was one.
func handle_shortcut(key: InputEventKey) -> bool:
	if not key.is_command_or_control_pressed():
		return false
	match key.keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			zoom_step(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_step(-1)
		KEY_0, KEY_KP_0:
			fit()
		KEY_G:
			set_grid(not show_grid)
		_:
			return false
	return true


## Whether the active layer can be painted (a tile layer, not a data layer).
func can_paint() -> bool:
	return map != null and active_layer != null and active_layer.tile_set != null and stamp != null


func _left(button: InputEventMouseButton) -> void:
	var cell: Vector2i = cell_at(button.position)
	if not button.pressed:
		if _painting:
			_painting = false
			if map.history.finish():
				edited.emit()
		elif _picking:
			_finish_pick(cell)
		queue_redraw()
		return
	if map == null:
		return
	match tool:
		Tool.EYEDROPPER:
			_picking = true
			_pick_from = cell
		Tool.BUCKET:
			if can_paint():
				map.history.begin(active_layer)
				map.fill(active_layer, cell, stamp, button.is_command_or_control_pressed())
				if map.history.finish():
					edited.emit()
		Tool.PENCIL:
			if can_paint():
				_painting = true
				_stroke_origin = cell
				_last_painted = Vector2i(-99999, -99999)
				map.history.begin(active_layer)
				_paint_at(cell)
	queue_redraw()


func _right(button: InputEventMouseButton) -> void:
	if map == null:
		return
	var cell: Vector2i = cell_at(button.position)
	if button.pressed:
		_picking = true
		_pick_from = cell
	elif _picking:
		_finish_pick(cell)
	queue_redraw()


func _finish_pick(cell: Vector2i) -> void:
	_picking = false
	if active_layer == null:
		return
	stamp = TTileStamp.from_layer(active_layer.cells, _pick_from, cell)
	stamp_picked.emit(stamp)


## Where a block stamp goes for `cell` during a stroke: the block's grid from the stroke's start.
func _snap(cell: Vector2i) -> Vector2i:
	if stamp == null or stamp.size == Vector2i.ONE:
		return cell
	var offset: Vector2i = cell - _stroke_origin
	return cell - Vector2i(posmod(offset.x, stamp.size.x), posmod(offset.y, stamp.size.y))


func _paint_at(cell: Vector2i) -> void:
	var origin: Vector2i = _snap(cell)
	if origin == _last_painted:
		return
	_last_painted = origin
	map.paint(active_layer, origin, stamp)
	queue_redraw()


## Undoes (or redoes) the last action. True when there was one.
func undo(redo_instead: bool = false) -> bool:
	if map == null:
		return false
	var layer: TEditorMap.Layer = map.history.redo() if redo_instead else map.history.undo()
	if layer == null:
		return false
	edited.emit()
	queue_redraw()
	return true


func _wheel(button: InputEventMouseButton) -> void:
	var up: bool = button.button_index == MOUSE_BUTTON_WHEEL_UP
	var down: bool = button.button_index == MOUSE_BUTTON_WHEEL_DOWN
	if button.is_command_or_control_pressed() and (up or down):
		zoom_step(1 if up else -1, button.position)
		return
	var step: float = SCROLL_STEP * maxf(1.0, button.factor)
	var sideways: bool = button.shift_pressed or button.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	var sign_value: float = 1.0 if up or button.button_index == MOUSE_BUTTON_WHEEL_LEFT else -1.0
	if sideways:
		offset.x += step * sign_value
	else:
		offset.y += step * sign_value
	queue_redraw()


func _hover(point: Vector2) -> void:
	if map == null:
		return
	var cell: Vector2i = cell_at(point)
	if cell == _last_cell:
		return
	_last_cell = cell
	hovered.emit(cell, map.bounds().has_point(cell))
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_last_cell = Vector2i(-99999, -99999)
		_panning = false
		if _painting:
			_painting = false
			if map.history.finish():
				edited.emit()
		_picking = false
		queue_redraw()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
