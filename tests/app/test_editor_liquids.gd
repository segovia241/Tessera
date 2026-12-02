extends TTest
## The map editor's water and lava drawn as in the game (`TMapLiquidView` in `TMapView`): the cells
## read as the game reads them (the tiles' behaviors, then the Behavior layer), a view over the layer
## with the liquid's tiles and the parts drawn after it, the Effects button and a hidden layer turning
## it off, lava painted in the Behavior layer, none for a map with no liquid.

var project: String = ""


func run() -> void:
	project = ProjectSettings.globalize_path("res://templates/pokebw2")
	var map: TEditorMap = TEditorMap.load_from(project, "res://maps/route_104.tscn")
	check(map != null, "Route 104 loads")
	if map == null:
		return
	var ground: TEditorMap.Layer = map.layer("Ground")
	var named: int = 0
	for source: TEditorTileSet.Source in ground.tile_set.sources.values():
		for value: String in source.behaviors.values():
			if value == "water":
				named += 1
	check(named > 0, "the tile set's behaviors are read (%d water tiles)" % named)
	var grid: TMapGrid = TMapLiquidView.grid_of(map, map.layers)
	check(grid.rect == map.bounds() and grid.tile_size == 16, "the grid covers the map")
	var first: Vector2i = TWaterView.first_water_cell(grid)
	check(TWaterView.is_drawn(grid, first) and not TWaterView.is_drawn(grid, TWaterView.first_water_cell(grid, TBehavior.F_LAVA), TBehavior.F_LAVA), "water from its tiles, no lava (first water %s)" % first)

	var view: TMapView = TMapView.new()
	view.size = Vector2(640, 360)
	root.add_child(view)
	view.show_map(map)
	await process_frame
	check_eq(view.liquids.size(), 1, "one liquid view")
	var water: TMapLiquidView = view.liquids[0] if view.has_liquids() else null
	check(water != null and water.liquid == TBehavior.F_WATER and water.base_name == "Ground" and water.get_parent() == view, "the water, over Ground")
	if water == null:
		view.queue_free()
		return
	check(water.surface_material.shader == TWaterView.SURFACE_SHADER and water.surface_material.get_shader_parameter(&"cells") == Vector2(grid.rect.size), "the game's shader over the map's cells")
	check((water.surface_material.get_shader_parameter(&"water_color") as Color).a > 0.0, "the water tiles' colour is read for the edges")
	var passes: Array[Node] = view.get_children(true).filter(func(node: Node) -> bool: return node is TMapView.Pass)
	check(passes.size() == 1 and (passes[0] as TMapView.Pass).map_overlay and (passes[0] as TMapView.Pass).top and (passes[0] as TMapView.Pass).from == water.base + 1, "the layers above and the events drawn after the water")
	check(view.get_children(true).find(water) < view.get_children(true).find(passes[0]), "the water under them")
	view.zoom_step(1)
	view.queue_redraw()
	await process_frame
	await process_frame
	check(is_equal_approx(float(water.surface_material.get_shader_parameter(&"world_scale")), view.zoom) and water.scale == Vector2(view.zoom, view.zoom), "placed at the view's zoom")

	view.set_liquids_shown(false)
	check(not view.has_liquids() and view.get_children(true).filter(func(node: Node) -> bool: return node is TMapView.Pass).is_empty(), "the button turns it off: the tiles only")
	view.set_liquids_shown(true)
	check(view.has_liquids(), "and on again")
	view.set_layer_visible("Ground", false)
	check(not view.has_liquids(), "none while its layer is hidden")
	view.set_layer_visible("Ground", true)
	check(view.has_liquids(), "back with its layer")

	var behaviors: TEditorMap.Layer = map.layer("Behavior")
	var lava: TTileCells.Tile = TTileCells.Tile.make(TDataTiles.SOURCE_BEHAVIOR, TDataTiles.behavior_coords(TBehavior.LAVA))
	var turned: int = 0
	for y: int in range(grid.rect.position.y, grid.rect.end.y):
		for x: int in range(grid.rect.position.x, grid.rect.end.x):
			if grid.is_water(Vector2i(x, y)) and y >= grid.rect.position.y + int(grid.rect.size.y * 0.5):
				behaviors.cells.cells[Vector2i(x, y)] = lava
				turned += 1
	view.edited.emit()
	var kinds: Array[int] = []
	for liquid: TMapLiquidView in view.liquids:
		kinds.append(liquid.liquid)
	var both: Array[int] = [TBehavior.F_WATER, TBehavior.F_LAVA]
	check(turned > 0 and kinds == both, "lava painted in the Behavior layer gets its own view")
	check(view.liquids.size() == 2 and view.liquids[1].surface_material.shader == TWaterView.LAVA_SHADER, "with the lava's shader")
	behaviors.cells.cells.clear()
	view.edited.emit()
	check_eq(view.liquids.size(), 1, "painted back, the water only")

	var house: TEditorMap = TEditorMap.load_from(project, "res://maps/littleroot_town_brendans_house_1f.tscn")
	view.show_map(house)
	check(house != null and not view.has_liquids() and view.get_children(true).filter(func(node: Node) -> bool: return node is TMapView.Pass).is_empty(), "a map with no water: drawn as before")
	view.queue_free()
	await process_frame
