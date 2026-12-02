class_name TMapLiquidView
extends Node2D
## A map's water or lava in the map editor, drawn as the game draws it (`TWaterView`): the same mask
## of cells and the same shader over the map's rectangle, right after the layer that has the liquid's
## tiles, so the layers above (banks, bridges, rocks) and the events stay over it. The cells come from
## the map as the game reads them (`grid_of`): the tiles' behaviors, then the Behavior layer. The
## characters' reflections and the surfing shadow are the game's only: the editor has no characters
## moving. `TMapView` places it under its view (`place`) and turns it off with its Effects button.

## How many times a second the surface is drawn again so it moves (the shaders step at most 20).
const FRAME_STEP: float = 1.0 / 20.0

## `TBehavior.F_WATER` or `TBehavior.F_LAVA`.
var liquid: int = TBehavior.F_WATER
## The layer the liquid is drawn over, its place in `TMapView`'s drawing order.
var base: int = 0
var base_name: String = ""
var grid: TMapGrid = null
var surface: Sprite2D = null
var surface_material: ShaderMaterial = null
var _since: float = 0.0


## The views of `map`'s water and lava (none for a liquid it does not have). `ordered`: its layers in
## drawing order.
static func build_all(map: TEditorMap, ordered: Array[TEditorMap.Layer]) -> Array[TMapLiquidView]:
	var views: Array[TMapLiquidView] = []
	if map == null:
		return views
	var map_grid: TMapGrid = grid_of(map, ordered)
	for kind: int in [TBehavior.F_WATER, TBehavior.F_LAVA]:
		var view: TMapLiquidView = _make(map_grid, ordered, kind)
		if view != null:
			views.append(view)
	return views


## The cells' behaviors as the game builds them (`TesseraMap.build_grid`): over the map's rectangle,
## first each tile layer under the characters (a tile with a behavior other than normal sets it),
## then the data layers (a Behavior tile sets its behavior, normal too).
static func grid_of(map: TEditorMap, ordered: Array[TEditorMap.Layer]) -> TMapGrid:
	TGameBoot.ensure()
	var area: Rect2i = map.bounds()
	if area.size == Vector2i.ZERO:
		area = Rect2i(0, 0, 1, 1)
	var result: TMapGrid = TMapGrid.new(area.size, map.tile_size().x, area.position)
	for layer: TEditorMap.Layer in ordered:
		if layer.data or layer.tile_set == null or layer.z_index > 0:
			continue
		for cell: Vector2i in layer.cells.cells:
			var placed: TTileCells.Tile = layer.cells.cells[cell]
			var source: TEditorTileSet.Source = layer.tile_set.sources.get(placed.source)
			if source == null or not source.behaviors.has(placed.atlas):
				continue
			var id: int = TBehavior.from_value(source.behaviors[placed.atlas])
			if id != TBehavior.NORMAL:
				result.set_behavior(cell, id)
	for layer: TEditorMap.Layer in ordered:
		if not layer.data:
			continue
		for cell: Vector2i in layer.cells.cells:
			var placed: TTileCells.Tile = layer.cells.cells[cell]
			if placed.source == TDataTiles.SOURCE_BEHAVIOR:
				result.set_behavior(cell, TDataTiles.behavior_at_coords(placed.atlas))
	return result


## The most used colour of the tile a layer has on an open cell of the liquid (as
## `TWaterView.tile_color`), clear when it has none.
static func tile_color(layer: TEditorMap.Layer, map_grid: TMapGrid, kind: int) -> Color:
	for cell: Vector2i in layer.cells.cells:
		if (map_grid.behavior_flags_at(cell) & kind) == 0 or TWaterView.is_edge(map_grid, cell, kind):
			continue
		var placed: TTileCells.Tile = layer.cells.cells[cell]
		var source: TEditorTileSet.Source = layer.tile_set.sources.get(placed.source)
		if source == null or source.texture == null:
			return Color(0, 0, 0, 0)
		var sheet: Image = source.texture.get_image()
		if sheet == null:
			return Color(0, 0, 0, 0)
		var region: Rect2i = Rect2i(source.region(placed.atlas))
		var counts: Dictionary[Color, int] = {}
		var best: Color = Color(0, 0, 0, 0)
		for y: int in range(region.position.y, region.end.y):
			for x: int in range(region.position.x, region.end.x):
				var colour: Color = sheet.get_pixel(x, y)
				if colour.a < 1.0:
					continue
				counts[colour] = counts.get(colour, 0) + 1
				if best.a == 0.0 or counts[colour] > counts[best]:
					best = colour
		return best
	return Color(0, 0, 0, 0)


## The view of one liquid: over the lowest tile layer (under the characters) with a tile on it, as
## `TWaterView.attach` chooses; null when the map has none of it.
static func _make(map_grid: TMapGrid, ordered: Array[TEditorMap.Layer], kind: int) -> TMapLiquidView:
	if not TWaterView.is_drawn(map_grid, TWaterView.first_water_cell(map_grid, kind), kind):
		return null
	for index: int in ordered.size():
		var layer: TEditorMap.Layer = ordered[index]
		if layer.data or layer.tile_set == null or layer.z_index > 0:
			continue
		var has_tile: bool = false
		for cell: Vector2i in layer.cells.cells:
			if TWaterView.is_drawn(map_grid, cell, kind):
				has_tile = true
				break
		if not has_tile:
			continue
		var view: TMapLiquidView = TMapLiquidView.new()
		view.name = "Water" if kind == TBehavior.F_WATER else "Lava"
		view.liquid = kind
		view.base = index
		view.base_name = layer.name
		view.grid = map_grid
		view._build(tile_color(layer, map_grid, kind))
		return view
	return null


func _build(colour: Color) -> void:
	var rect: Rect2i = grid.rect
	var tile: int = grid.tile_size
	surface_material = ShaderMaterial.new()
	surface_material.shader = TWaterView.SURFACE_SHADER if liquid == TBehavior.F_WATER else TWaterView.LAVA_SHADER
	surface_material.set_shader_parameter(&"mask", ImageTexture.create_from_image(TWaterView.mask_image(grid, liquid)))
	surface_material.set_shader_parameter(&"noise", TWaterView.noise_texture())
	surface_material.set_shader_parameter(&"cells", Vector2(rect.size))
	surface_material.set_shader_parameter(&"tile", float(tile))
	surface_material.set_shader_parameter(&"water_color" if liquid == TBehavior.F_WATER else &"liquid_color", colour)
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.name = "Drawn"
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	var pixel: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	pixel.fill(Color.WHITE)
	surface = Sprite2D.new()
	surface.name = "Surface"
	surface.texture = ImageTexture.create_from_image(pixel)
	surface.centered = false
	surface.position = Vector2(rect.position * tile)
	surface.scale = Vector2(rect.size * tile)
	surface.material = surface_material
	add_child(surface)


## Puts the view where the map is drawn: `offset` and `zoom` of `TMapView`, so a map pixel is the
## shader's pixel at any zoom.
func place(offset: Vector2, zoom: float) -> void:
	position = offset
	scale = Vector2(zoom, zoom)
	var drawn: Transform2D = get_global_transform()
	surface_material.set_shader_parameter(&"world_origin", drawn.origin)
	surface_material.set_shader_parameter(&"world_scale", drawn.get_scale().x)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_since += delta
	if _since >= FRAME_STEP:
		_since = 0.0
		surface.queue_redraw()
