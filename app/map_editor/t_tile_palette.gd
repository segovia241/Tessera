class_name TTilePalette
extends Control
## One atlas source of a tile set to pick tiles from, drawn at a whole zoom: click picks a tile,
## drag picks a block (as porymap's metatile selector). Put it in a ScrollContainer.

signal stamp_chosen(stamp: TTileStamp)

## The zooms the palette steps through, and the one it starts at.
const ZOOMS: Array[float] = [1.0, 1.5, 2.0, 3.0, 4.0]
const DEFAULT_ZOOM: float = 2.0

## How big the sheet is drawn (kept while the app runs).
static var zoom: float = DEFAULT_ZOOM

var tile_set: TEditorTileSet = null
var source_id: int = 0
var selection: Rect2i = Rect2i(0, 0, 1, 1)
var has_selection: bool = false

var _dragging: bool = false
var _drag_from: Vector2i = Vector2i.ZERO


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows a source of `value` (null: nothing).
func show_source(value: TEditorTileSet, id: int) -> void:
	tile_set = value
	source_id = id
	has_selection = false
	_fit()


## Steps the zoom up (`direction` 1) or down (-1) through `ZOOMS`.
func step_zoom(direction: int) -> void:
	var at: int = ZOOMS.find(zoom)
	at = clampi((at if at >= 0 else ZOOMS.find(DEFAULT_ZOOM)) + direction, 0, ZOOMS.size() - 1)
	set_zoom(ZOOMS[at])


func set_zoom(value: float) -> void:
	zoom = value
	_fit()


func _fit() -> void:
	var source: TEditorTileSet.Source = _source()
	custom_minimum_size = Vector2(source.texture.get_size() * zoom) if source != null and source.texture != null else Vector2.ZERO
	queue_redraw()


## The sheet shown (its texture's file, its grid in tiles and its tile size), or null.
func shown_source() -> TEditorTileSet.Source:
	return _source()


## Marks the atlas block of a stamp picked elsewhere (the eyedropper), when it is one of this source.
func mark(stamp: TTileStamp) -> void:
	has_selection = false
	if stamp == null or stamp.tiles.size() != stamp.size.x * stamp.size.y:
		queue_redraw()
		return
	var first: TTileCells.Tile = stamp.tiles.get(Vector2i.ZERO)
	if first == null or first.source != source_id:
		queue_redraw()
		return
	for offset: Vector2i in stamp.tiles:
		var tile: TTileCells.Tile = stamp.tiles[offset]
		if tile.source != source_id or tile.atlas != first.atlas + offset:
			queue_redraw()
			return
	selection = Rect2i(first.atlas, stamp.size)
	has_selection = true
	queue_redraw()


func _source() -> TEditorTileSet.Source:
	return tile_set.sources.get(source_id) if tile_set != null else null


func _cell_at(point: Vector2) -> Vector2i:
	var source: TEditorTileSet.Source = _source()
	if source == null:
		return Vector2i.ZERO
	var step: Vector2 = Vector2(source.region_size + source.separation) * zoom
	var cell: Vector2i = Vector2i(floori((point.x - source.margins.x * zoom) / step.x), floori((point.y - source.margins.y * zoom) / step.y))
	var grid: Vector2i = source.grid_size()
	return Vector2i(clampi(cell.x, 0, maxi(0, grid.x - 1)), clampi(cell.y, 0, maxi(0, grid.y - 1)))


func _draw() -> void:
	var source: TEditorTileSet.Source = _source()
	if source == null or source.texture == null:
		return
	draw_texture_rect(source.texture, Rect2(Vector2.ZERO, source.texture.get_size() * zoom), false)
	if has_selection:
		var start: Rect2 = source.region(selection.position)
		var end: Rect2 = source.region(selection.end - Vector2i.ONE)
		var rect: Rect2 = Rect2(start.position * zoom, (end.end - start.position) * zoom)
		draw_rect(rect, Color(get_theme_color(&"accent", TTokens.COLORS_TYPE), 0.25))
		draw_rect(rect, get_theme_color(&"accent", TTokens.COLORS_TYPE), false, 2.0)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_dragging = true
			_drag_from = _cell_at(button.position)
			_select(_drag_from, _drag_from)
		elif _dragging:
			_dragging = false
			stamp_chosen.emit(TTileStamp.from_atlas(source_id, selection.position, selection.end - Vector2i.ONE))
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		_select(_drag_from, _cell_at(motion.position))
		accept_event()


func _select(a: Vector2i, b: Vector2i) -> void:
	var start: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	selection = Rect2i(start, Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1))
	has_selection = true
	queue_redraw()
