class_name TMapView
extends Control
## The map editor's canvas: draws a `TEditorMap`'s tile layers and lets the user look around it.
## Mouse: wheel scrolls (Shift: sideways), Ctrl + wheel zooms at the pointer, middle button or
## Space + left button drags the view. Keys: Ctrl + `+` / `-` zoom, Ctrl + 0 fits the map,
## Ctrl + G shows the grid. Data layers are not drawn here (they get their own view).
## Painting on `active_layer` with `stamp`: left button with the pencil (a stroke is one undo step;
## a block stamp tiles from where the stroke starts), the bucket (Ctrl: every matching cell) or the
## eyedropper; the right button picks from the map at any time (drag: a block; an empty cell
## erases), as porymap. Events (the player's start, characters, warps) are drawn over the tiles; the
## select tool picks one (click), moves it (drag; one undo step) and double-clicking a warp asks to
## open where it leads.
@warning_ignore_start("integer_division")

signal hovered(cell: Vector2i, inside: bool)
signal zoom_changed(zoom: float)
## The map changed (a stroke, a fill, an undo or redo).
signal edited
## The eyedropper picked a stamp from the map.
signal stamp_picked(stamp: TTileStamp)
## The select tool picked an event (null: none).
signal event_selected(event: TMapEvent)
## A warp was double-clicked.
signal warp_opened(event: TMapEvent)
## A connected map shown past an edge was double-clicked.
signal neighbour_opened(res_path: String)
## With `area_mode`, a rectangle dragged over the map, in cells.
signal area_drawn(rect: Rect2i)
## With `area_mode`, a click on the area `index` of `areas`.
signal area_clicked(index: int)

enum Tool { PENCIL, BUCKET, EYEDROPPER, SELECT }

## A part of the map drawn by its own canvas item, after a liquid or the game's colours: the tile
## layers of the drawing order from `from` to `to`, then, with `map_overlay`, the connected maps and
## the events, and with `top` the grid, the map's outline and the cursor.
class Pass:
	extends Node2D
	var view: TMapView = null
	var from: int = 0
	var to: int = -1
	var map_overlay: bool = false
	var top: bool = false

	func _draw() -> void:
		view._draw_pass(self)

const ZOOMS: Array[float] = [0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 6.0, 8.0]
const SCROLL_STEP: float = 48.0
const FIT_MARGIN: float = 24.0
## How see-through the data layers (collision, behavior) are over the map.
const DATA_ALPHA: float = 0.6
## How see-through the data layers are drawn over the map (the Collision tab's slider).
var data_alpha: float = DATA_ALPHA
## Layers that cannot be painted (the Layers card's Lock layer), by name; editor only.
var locked_layers: Dictionary[String, bool] = {}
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
var selected: TMapEvent = null
## How see-through warps are drawn.
const WARP_ALPHA: float = 0.35
## Shows the rectangle the game's camera sees around the pointer (porymap's player view), in cells.
var show_player_view: bool = false
var player_view_cells: Vector2i = Vector2i(20, 12)
## Measures instead of painting: left drag draws a ruler with its size in cells.
var ruler: bool = false
var _ruler_from: Vector2i = Vector2i.ZERO
var _measuring: bool = false
## How see-through connected maps are drawn past the edges.
const NEIGHBOUR_ALPHA: float = 0.45
## The connected maps drawn past the edges: {`map` (TEditorMap), `rect` (where, in this map's cells)}.
var neighbours: Array[Dictionary] = []
## The map's border as the game draws it (`TMapBorder`): its picture, repeated `border_margin` tiles
## past the map's edge, behind the map and under no neighbour. Null for none.
var border_texture: Texture2D = null
var border_margin: int = 0

## Shows the map's water and lava as the game draws them (`TMapLiquidView`); off, as their tiles.
var show_liquids: bool = true
## The liquids drawn now, in drawing order.
var liquids: Array[TMapLiquidView] = []
var _passes: Array[Pass] = []
var _ordered: Array[TEditorMap.Layer] = []
## The last tile layer `_draw` draws itself: the rest go to `_passes`, after the liquids.
var _own_last: int = -1
var _own_map_overlay: bool = true
var _own_top: bool = true
## Shows the game's colours over the map (`TMapScreenColours`) at `colours_hour`.
var show_colours: bool = false
var colours_hour: float = 12.0
var colours: TMapScreenColours = null

## Seconds since the map opened: drives animated tiles.
var time: float = 0.0
var _animated: bool = false
var _since_redraw: float = 0.0
var _painting: bool = false
var _stroke_origin: Vector2i = Vector2i.ZERO
var _last_painted: Vector2i = Vector2i(-99999, -99999)
var _picking: bool = false
var _pick_from: Vector2i = Vector2i.ZERO
var _dragging_event: bool = false
var _drag_offset: Vector2i = Vector2i.ZERO
var _drag_before: Array[TMapEvent] = []
var _drag_moved: bool = false

## Rectangles a module's map tab shows over the map (`set_areas`, the Capture zones tab): each
## `{"rect": Rect2i (cells), "color": Color, "label": String}`; `area_selected` is drawn stronger.
var areas: Array[Dictionary] = []
var area_selected: int = -1
## A left drag draws a rectangle (`area_drawn`) and a click picks an area (`area_clicked`), instead of
## the tool; set by the tab that shows the areas and cleared when another tab opens.
var area_mode: bool = false
## How see-through an area's fill is.
const AREA_ALPHA: float = 0.22
var _area_from: Vector2i = Vector2i.ZERO
var _area_dragging: bool = false

var _panning: bool = false
var _space_down: bool = false
var _last_cell: Vector2i = Vector2i(-99999, -99999)


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	edited.connect(refresh_effects)


## Shows `value` (null: nothing) fitted to the view, or with `keep_view` at the zoom and place it
## was (the same map opened again after its layers changed).
func show_map(value: TEditorMap, keep_view: bool = false) -> void:
	map = value
	neighbours.clear()
	selected = null
	_dragging_event = false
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
	if not keep_view:
		fit.call_deferred()
	refresh_effects()


func set_layer_visible(layer_name: String, on: bool) -> void:
	if on:
		hidden_layers.erase(layer_name)
	else:
		hidden_layers[layer_name] = true
	refresh_effects()


## Shows or hides the water and lava drawn as in the game (the toolbar's water button).
func set_liquids_shown(on: bool) -> void:
	show_liquids = on
	refresh_effects()


## Shows or hides the game's colours over the map (the toolbar's sun button).
func set_colours_shown(on: bool) -> void:
	show_colours = on
	refresh_effects()


## The hour the game's colours show the map at.
func set_colours_hour(value: float) -> void:
	colours_hour = value
	if colours != null:
		colours.set_hour(value)
	queue_redraw()


## Makes the effects again from the map (opened, painted, a layer shown or hidden) and the parts the
## map is drawn in: this view draws the layers up to the first liquid's, then each liquid and a
## `Pass` with the layers up to the next liquid's, the last with the connected maps and the events;
## then the game's colours and a last `Pass` with the grid, the outline and the cursor. A liquid
## whose layer is hidden is not drawn.
func refresh_effects() -> void:
	for part: Pass in _passes:
		remove_child(part)
		part.free()
	_passes.clear()
	for liquid: TMapLiquidView in liquids:
		remove_child(liquid)
		liquid.free()
	liquids.clear()
	if colours != null:
		remove_child(colours)
		colours.free()
		colours = null
	_ordered = _drawing_order()
	_own_last = _ordered.size() - 1
	if map != null and show_liquids:
		for liquid: TMapLiquidView in TMapLiquidView.build_all(map, _ordered):
			if not hidden_layers.has(liquid.base_name):
				liquids.append(liquid)
	if map != null and show_colours:
		colours = TMapScreenColours.make(map, colours_hour)
	_own_map_overlay = liquids.is_empty()
	_own_top = liquids.is_empty() and colours == null
	if not liquids.is_empty():
		_own_last = liquids[0].base
	for i: int in liquids.size():
		add_child(liquids[i], false, Node.INTERNAL_MODE_BACK)
		var last: bool = i + 1 == liquids.size()
		_add_pass(liquids[i].base + 1, liquids[i + 1].base if not last else _ordered.size() - 1, last, last and colours == null)
	if colours != null:
		add_child(colours, false, Node.INTERNAL_MODE_BACK)
		_add_pass(0, -1, false, true)
	queue_redraw()


func _add_pass(from: int, to: int, map_overlay: bool, top: bool) -> void:
	var part: Pass = Pass.new()
	part.view = self
	part.from = from
	part.to = to
	part.map_overlay = map_overlay
	part.top = top
	part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(part, false, Node.INTERNAL_MODE_BACK)
	_passes.append(part)


## Whether water or lava is drawn as in the game now (shown, and the map has some).
func has_liquids() -> bool:
	return not liquids.is_empty()


## The map's layers in drawing order (by `z_index`, then as the map lists them).
func _drawing_order() -> Array[TEditorMap.Layer]:
	var ordered: Array[TEditorMap.Layer] = []
	if map != null:
		ordered = map.layers.duplicate()
		ordered.sort_custom(func(a: TEditorMap.Layer, b: TEditorMap.Layer) -> bool: return a.z_index < b.z_index)
	return ordered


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


## Scrolls so `cell` is in the middle of the view.
func center_on(cell: Vector2i) -> void:
	var tile: Vector2 = Vector2(_tile_size())
	offset = size / 2.0 - (Vector2(cell) + Vector2(0.5, 0.5)) * tile * zoom
	queue_redraw()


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
	if _ordered.size() != map.layers.size():
		_ordered = _drawing_order()
		_own_last = _ordered.size() - 1 if liquids.is_empty() else mini(_own_last, _ordered.size() - 1)
	draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	var tile: Vector2 = Vector2(_tile_size())
	var view: Rect2 = Rect2(-offset / zoom, size / zoom).grow(tile.x)
	_draw_border(tile, view)
	_draw_layers(self, 0, _own_last, tile, view)
	if _own_map_overlay:
		_draw_map_overlay(self, tile, view)
	if _own_top:
		_draw_top(self, tile, view)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for liquid: TMapLiquidView in liquids:
		liquid.place(offset, zoom)
	if colours != null:
		colours.place(self, offset, zoom)
	for part: Pass in _passes:
		part.queue_redraw()


## A `Pass`: its layers, then what goes over them.
func _draw_pass(canvas: Pass) -> void:
	if map == null:
		return
	canvas.draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	var tile: Vector2 = Vector2(_tile_size())
	var view: Rect2 = Rect2(-offset / zoom, size / zoom).grow(tile.x)
	_draw_layers(canvas, canvas.from, canvas.to, tile, view)
	if canvas.map_overlay:
		_draw_map_overlay(canvas, tile, view)
	if canvas.top:
		_draw_top(canvas, tile, view)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The tile layers of the drawing order from `from` to `to`, on `canvas` (data layers see-through).
func _draw_layers(canvas: CanvasItem, from: int, to: int, tile: Vector2, view: Rect2) -> void:
	for index: int in range(maxi(from, 0), mini(to, _ordered.size() - 1) + 1):
		var layer: TEditorMap.Layer = _ordered[index]
		if layer.tile_set == null or hidden_layers.has(layer.name):
			continue
		var tint: Color = Color(1, 1, 1, data_alpha) if layer.data else Color(1, 1, 1, layer.opacity)
		for cell: Vector2i in layer.cells.cells:
			var target: Rect2 = Rect2(Vector2(cell) * tile, tile)
			if not view.intersects(target):
				continue
			var placed: TTileCells.Tile = layer.cells.cells[cell]
			var source: TEditorTileSet.Source = layer.tile_set.sources.get(placed.source)
			if source != null and source.texture != null:
				canvas.draw_texture_rect_region(source.texture, target, source.region_at(placed.atlas, time), tint)


## What goes over the map's layers and takes the game's colours: the connected maps and the events.
func _draw_map_overlay(canvas: CanvasItem, tile: Vector2, view: Rect2) -> void:
	_draw_neighbours(canvas, tile, view)
	_draw_events(canvas, tile, view)


## What goes over everything: the grid, the map's outline and the cursor.
func _draw_top(canvas: CanvasItem, tile: Vector2, _view: Rect2) -> void:
	var bounds: Rect2 = _map_rect()
	if show_grid and zoom >= 1.0:
		var line: Color = get_theme_color(&"border_strong", TTokens.COLORS_TYPE)
		line.a = GRID_ALPHA
		var width: float = 1.0 / zoom
		var x: float = bounds.position.x
		while x <= bounds.end.x:
			canvas.draw_line(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y), line, width)
			x += tile.x
		var y: float = bounds.position.y
		while y <= bounds.end.y:
			canvas.draw_line(Vector2(bounds.position.x, y), Vector2(bounds.end.x, y), line, width)
			y += tile.y
	canvas.draw_rect(bounds, get_theme_color(&"border_strong", TTokens.COLORS_TYPE), false, 1.0 / zoom)
	_draw_areas(canvas, tile)
	_draw_cursor(canvas, tile, bounds)


## Shows `list` over the map (see `areas`), `selected_index` stronger; `drawing` turns `area_mode` on.
func set_areas(list: Array[Dictionary], selected_index: int = -1, drawing: bool = false) -> void:
	areas = list
	area_selected = selected_index
	area_mode = drawing
	_area_dragging = false
	queue_redraw()


func clear_areas() -> void:
	set_areas([] as Array[Dictionary], -1, false)


## The last area of `areas` holding `cell`, or -1.
func area_at(cell: Vector2i) -> int:
	for index: int in range(areas.size() - 1, -1, -1):
		var rect: Rect2i = areas[index].get("rect", Rect2i()) as Rect2i
		if rect.has_point(cell):
			return index
	return -1


## The rectangle between two cells, both inside.
static func cells_between(a: Vector2i, b: Vector2i) -> Rect2i:
	var start: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return Rect2i(start, (a - b).abs() + Vector2i.ONE)


func _finish_area(cell: Vector2i) -> void:
	_area_dragging = false
	queue_redraw()
	if cell == _area_from and area_at(cell) >= 0:
		area_clicked.emit(area_at(cell))
		return
	var rect: Rect2i = cells_between(_area_from, cell).intersection(map.bounds()) if map != null else Rect2i()
	if rect.has_area():
		area_drawn.emit(rect)


func _draw_areas(canvas: CanvasItem, tile: Vector2) -> void:
	var font: Font = get_theme_default_font()
	for index: int in areas.size():
		var area: Dictionary = areas[index]
		var rect: Rect2i = area.get("rect", Rect2i()) as Rect2i
		var color: Color = area.get("color", get_theme_color(&"accent", TTokens.COLORS_TYPE)) as Color
		var box: Rect2 = Rect2(Vector2(rect.position) * tile, Vector2(rect.size) * tile)
		canvas.draw_rect(box, Color(color, AREA_ALPHA * (2.0 if index == area_selected else 1.0)))
		canvas.draw_rect(box, color, false, (3.0 if index == area_selected else 1.5) / zoom)
		var text: String = str(area.get("label", ""))
		if not text.is_empty() and font != null:
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var at: Vector2 = offset + box.position * zoom + Vector2(4, 4 + TTokens.FONT_SMALL)
			canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TTokens.FONT_SMALL, 4, Color(0, 0, 0, 0.8))
			canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, TTokens.FONT_SMALL, Color.WHITE)
			canvas.draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
	if _area_dragging:
		var accent: Color = get_theme_color(&"accent", TTokens.COLORS_TYPE)
		var dragged: Rect2i = cells_between(_area_from, _last_cell)
		var drawn: Rect2 = Rect2(Vector2(dragged.position) * tile, Vector2(dragged.size) * tile)
		canvas.draw_rect(drawn, Color(accent, AREA_ALPHA))
		canvas.draw_rect(drawn, accent, false, 2.0 / zoom)


## Shows the map's border (`picture` repeated `margin` tiles past the edge; null for none).
func set_border(picture: Image, margin: int) -> void:
	border_texture = ImageTexture.create_from_image(picture) if picture != null and not picture.is_empty() else null
	border_margin = margin
	queue_redraw()


## The border around the map, cell by cell (the visible ones), not over the map or its neighbours.
func _draw_border(tile: Vector2, view: Rect2) -> void:
	if border_texture == null or border_margin <= 0:
		return
	var cells: Rect2i = map.bounds()
	var reach: Rect2i = cells.grow(border_margin)
	var block: Vector2i = Vector2i(maxi(1, int(border_texture.get_width() / tile.x)), maxi(1, int(border_texture.get_height() / tile.y)))
	var first: Vector2i = Vector2i(maxi(reach.position.x, int(floor(view.position.x / tile.x))), maxi(reach.position.y, int(floor(view.position.y / tile.y))))
	var last: Vector2i = Vector2i(mini(reach.end.x, int(ceil(view.end.x / tile.x))), mini(reach.end.y, int(ceil(view.end.y / tile.y))))
	var covered: Array[Rect2i] = [cells]
	for entry: Dictionary in neighbours:
		covered.append(entry["rect"] as Rect2i)
	for y: int in range(first.y, last.y):
		for x: int in range(first.x, last.x):
			var cell: Vector2i = Vector2i(x, y)
			var under: bool = false
			for area: Rect2i in covered:
				if area.has_point(cell):
					under = true
					break
			if under:
				continue
			var inside: Vector2i = Vector2i(posmod(x - reach.position.x, block.x), posmod(y - reach.position.y, block.y))
			draw_texture_rect_region(border_texture, Rect2(Vector2(cell) * tile, tile), Rect2(Vector2(inside) * tile, tile))


## The connected maps past the edges, see-through, with their outline.
func _draw_neighbours(canvas: CanvasItem, tile: Vector2, view: Rect2) -> void:
	var tint: Color = Color(1, 1, 1, NEIGHBOUR_ALPHA)
	for entry: Dictionary in neighbours:
		var other: TEditorMap = entry["map"]
		var rect: Rect2i = entry["rect"]
		var shift: Vector2i = rect.position - other.bounds().position
		var area: Rect2 = Rect2(Vector2(rect.position) * tile, Vector2(rect.size) * tile)
		if not view.intersects(area):
			continue
		var ordered: Array[TEditorMap.Layer] = other.layers.duplicate()
		ordered.sort_custom(func(a: TEditorMap.Layer, b: TEditorMap.Layer) -> bool: return a.z_index < b.z_index)
		for layer: TEditorMap.Layer in ordered:
			if layer.tile_set == null or layer.data or not layer.visible:
				continue
			for cell: Vector2i in layer.cells.cells:
				var target: Rect2 = Rect2(Vector2(cell + shift) * tile, tile)
				if not view.intersects(target):
					continue
				var placed: TTileCells.Tile = layer.cells.cells[cell]
				var source: TEditorTileSet.Source = layer.tile_set.sources.get(placed.source)
				if source != null and source.texture != null:
					canvas.draw_texture_rect_region(source.texture, target, source.region_at(placed.atlas, time), tint)
		canvas.draw_rect(area, get_theme_color(&"border_strong", TTokens.COLORS_TYPE), false, 1.0 / zoom)


## The connected map drawn at a cell, or null.
func neighbour_at(cell: Vector2i) -> TEditorMap:
	if map == null or map.bounds().has_point(cell):
		return null
	for entry: Dictionary in neighbours:
		if (entry["rect"] as Rect2i).has_point(cell):
			return entry["map"]
	return null


## The events: characters as the first frame of their sheet facing their way (a sign without one
## as a marker), warps under them as a see-through block; the selected one outlined.
func _draw_events(canvas: CanvasItem, tile: Vector2, view: Rect2) -> void:
	var accent: Color = get_theme_color(&"accent", TTokens.COLORS_TYPE)
	var marker: Color = get_theme_color(&"warning", TTokens.COLORS_TYPE)
	var ordered: Array[TMapEvent] = []
	for event: TMapEvent in map.events:
		if event.kind == TMapEvent.Kind.WARP:
			ordered.append(event)
	for event: TMapEvent in map.events:
		if event.kind != TMapEvent.Kind.WARP:
			ordered.append(event)
	for event: TMapEvent in ordered:
		var area: Rect2 = Rect2(Vector2(event.cell) * tile, Vector2(event.size()) * tile)
		if not view.intersects(area):
			continue
		if event.kind == TMapEvent.Kind.WARP:
			canvas.draw_rect(area, Color(accent, WARP_ALPHA))
			canvas.draw_rect(area, accent, false, 1.0 / zoom)
		else:
			var sheet: Texture2D = map.sheet_texture(event.sheet)
			if sheet != null:
				var frame: float = sheet.get_width() / 3.0
				var facing: int = clampi(event.text("facing", "1").to_int(), 1, 4)
				var region: Rect2 = Rect2(0.0, (facing - 1) * frame, frame, frame)
				var at: Vector2 = Vector2(area.position.x + tile.x / 2.0 - frame / 2.0, area.end.y - frame)
				canvas.draw_texture_rect_region(sheet, Rect2(at, Vector2(frame, frame)), region)
			else:
				var inner: Rect2 = area.grow(-tile.x * 0.2)
				canvas.draw_rect(inner, Color(marker, 0.5))
				canvas.draw_rect(inner, marker, false, 1.0 / zoom)
		if event == selected:
			canvas.draw_rect(area.grow(1.0 / zoom), accent, false, 2.0 / zoom)


## Under the pointer: what the pencil would lay (half see-through), the block being picked, or
## the hovered cell; the player view and the ruler when they are on.
func _draw_cursor(canvas: CanvasItem, tile: Vector2, bounds: Rect2) -> void:
	var accent: Color = get_theme_color(&"accent", TTokens.COLORS_TYPE)
	if show_player_view and _last_cell.x > -99999:
		var corner: Vector2i = _last_cell - player_view_cells / 2
		var area: Rect2 = Rect2(Vector2(corner) * tile, Vector2(player_view_cells) * tile)
		canvas.draw_rect(area, Color(accent, 0.08))
		canvas.draw_rect(area, accent, false, 2.0 / zoom)
	if _measuring:
		var a: Vector2 = (Vector2(_ruler_from) + Vector2(0.5, 0.5)) * tile
		var b: Vector2 = (Vector2(_last_cell) + Vector2(0.5, 0.5)) * tile
		canvas.draw_line(a, Vector2(b.x, a.y), accent, 2.0 / zoom)
		canvas.draw_line(Vector2(b.x, a.y), b, accent, 2.0 / zoom)
		var delta: Vector2i = (_last_cell - _ruler_from).abs()
		var font: Font = get_theme_default_font()
		var text: String = "%d × %d" % [delta.x + 1, delta.y + 1]
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var at: Vector2 = offset + b * zoom + Vector2(12, -8)
		var font_size: int = TTokens.FONT_SMALL
		var box_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size) + Vector2(12, 6)
		canvas.draw_rect(Rect2(at - Vector2(6, box_size.y - 6), box_size), get_theme_color(&"toast_bg", TTokens.COLORS_TYPE))
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, get_theme_color(&"toast_text", TTokens.COLORS_TYPE))
		canvas.draw_set_transform(offset, 0.0, Vector2(zoom, zoom))
		return
	if _picking:
		var start: Vector2i = Vector2i(mini(_pick_from.x, _last_cell.x), mini(_pick_from.y, _last_cell.y))
		var size_cells: Vector2i = (_pick_from - _last_cell).abs() + Vector2i.ONE
		canvas.draw_rect(Rect2(Vector2(start) * tile, Vector2(size_cells) * tile), accent, false, 2.0 / zoom)
		return
	if _last_cell.x <= -99999 or not bounds.has_point(Vector2(_last_cell) * tile + tile / 2.0):
		return
	var cursor_size: Vector2i = Vector2i.ONE
	if tool == Tool.PENCIL and stamp != null and active_layer != null and active_layer.tile_set != null:
		cursor_size = stamp.size
		var origin: Vector2i = _snap(_last_cell) if _painting else _last_cell
		for shift: Vector2i in stamp.tiles:
			var placed: TTileCells.Tile = stamp.tiles[shift]
			var source: TEditorTileSet.Source = active_layer.tile_set.sources.get(placed.source)
			if source != null and source.texture != null:
				canvas.draw_texture_rect_region(source.texture, Rect2(Vector2(origin + shift) * tile, tile), source.region(placed.atlas), Color(1, 1, 1, 0.65))
		canvas.draw_rect(Rect2(Vector2(origin) * tile, Vector2(cursor_size) * tile), accent, false, 2.0 / zoom)
		return
	canvas.draw_rect(Rect2(Vector2(_last_cell) * tile, Vector2(cursor_size) * tile), accent, false, 2.0 / zoom)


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
		if _area_dragging:
			queue_redraw()
		elif _painting and tool == Tool.PENCIL:
			_paint_at(_last_cell)
		elif _dragging_event and selected != null:
			var target: Vector2i = _last_cell - _drag_offset
			if target != selected.cell:
				selected.cell = target
				_drag_moved = true
				queue_redraw()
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
	return map != null and active_layer != null and active_layer.tile_set != null and stamp != null and not locked_layers.has(active_layer.name)


func _left(button: InputEventMouseButton) -> void:
	var cell: Vector2i = cell_at(button.position)
	if not button.pressed:
		if _measuring:
			_measuring = false
			queue_redraw()
			return
		if _area_dragging:
			_finish_area(cell)
			return
		if _dragging_event:
			_dragging_event = false
			if _drag_moved:
				map.history.record_events(_drag_before, map.copy_events(), tr("APP_HISTORY_MOVE").format({"name": selected.name if selected != null else ""}))
				edited.emit()
		elif _painting:
			_painting = false
			if map.history.finish():
				edited.emit()
		elif _picking:
			_finish_pick(cell)
		queue_redraw()
		return
	if map == null:
		return
	if ruler:
		_measuring = true
		_ruler_from = cell
		queue_redraw()
		return
	if area_mode:
		_area_dragging = true
		_area_from = cell
		queue_redraw()
		return
	if button.double_click and neighbour_at(cell) != null:
		neighbour_opened.emit(neighbour_at(cell).res_path)
		return
	match tool:
		Tool.SELECT:
			_select_press(cell, button.double_click)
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
	var shift: Vector2i = cell - _stroke_origin
	return cell - Vector2i(posmod(shift.x, stamp.size.x), posmod(shift.y, stamp.size.y))


func _paint_at(cell: Vector2i) -> void:
	var origin: Vector2i = _snap(cell)
	if origin == _last_painted:
		return
	_last_painted = origin
	map.paint(active_layer, origin, stamp)
	queue_redraw()


## Selects the event at `cell` and starts dragging it; a double click on a warp opens it.
func _select_press(cell: Vector2i, double: bool) -> void:
	var event: TMapEvent = map.event_at(cell)
	select_event(event)
	if event == null:
		return
	if double and event.kind == TMapEvent.Kind.WARP:
		warp_opened.emit(event)
		return
	_dragging_event = true
	_drag_moved = false
	_drag_offset = cell - event.cell
	_drag_before = map.copy_events()


## Selects an event (null: none).
func select_event(event: TMapEvent) -> void:
	if event == selected:
		return
	selected = event
	event_selected.emit(event)
	queue_redraw()


## Undoes (or redoes) the last action. True when there was one.
func undo(redo_instead: bool = false) -> bool:
	if map == null:
		return false
	var edit: TMapHistory.Edit = map.history.redo() if redo_instead else map.history.undo()
	if edit == null:
		return false
	if edit.is_events:
		var keep: String = selected.name if selected != null else ""
		selected = null
		select_event(map.event_named(keep) if not keep.is_empty() else null)
		if selected == null:
			event_selected.emit(null)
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
		if _dragging_event:
			_dragging_event = false
			if _drag_moved:
				map.history.record_events(_drag_before, map.copy_events())
				edited.emit()
		queue_redraw()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
