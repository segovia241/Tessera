extends TTest
## The water's look (`TWaterView`): the mask of a grid's water, the view placed on the last piece of
## the lowest layer with water tiles (never on a layer above the characters nor a data layer), none
## for a map with no water or with the project setting off, where a character is reflected, the copies
## of a character that was freed dropped.


func run() -> void:
	var grid: TMapGrid = TMapGrid.new(Vector2i(6, 5), 16, Vector2i(2, 1))
	for y: int in range(4, 6):
		for x: int in range(2, 8):
			grid.set_behavior(Vector2i(x, y), TBehavior.WATER)
	var mask: Image = TWaterView.mask_image(grid)
	check(mask.get_size() == Vector2i(6, 5) and mask.get_pixel(0, 3).r > 0.5 and mask.get_pixel(5, 4).r > 0.5 and mask.get_pixel(0, 2).r < 0.5, "one pixel per cell, white on water")
	check_eq(TWaterView.first_water_cell(grid), Vector2i(2, 4), "the first water cell")
	check(TBehavior.flags(TBehavior.WATER_EDGE) & TBehavior.F_WATER != 0 and TBehavior.flags(TBehavior.SHORE) & TBehavior.F_WATER == 0
		and TBehavior.id_of("water_edge") == TBehavior.WATER_EDGE and TBehavior.id_of("shore") == TBehavior.SHORE, "water edge is surfed as water, shore walked as land")
	var wide: TMapGrid = TMapGrid.new(Vector2i(6, 6), 16)
	wide.fill(Rect2i(0, 1, 6, 5), false, 3, TBehavior.WATER)
	wide.set_behavior(Vector2i(3, 4), TBehavior.WATER_EDGE)
	wide.set_behavior(Vector2i(2, 0), TBehavior.SHORE)
	check(TWaterView.is_edge(wide, Vector2i(1, 1)) and not TWaterView.is_edge(wide, Vector2i(1, 3)) and not TWaterView.is_edge(wide, Vector2i(0, 5)), "water next to land is an edge; open water and the map's end are not")
	check(TWaterView.is_edge(wide, Vector2i(3, 4)) and TWaterView.is_edge(wide, Vector2i(2, 0)) and TWaterView.is_drawn(wide, Vector2i(2, 0)) and not TWaterView.is_drawn(wide, Vector2i(1, 0)), "a cell marked water edge or shore is one")
	var kinds: Image = TWaterView.mask_image(wide)
	check(kinds.get_pixel(1, 3) == Color(1, 0, 1) and kinds.get_pixel(3, 4) == Color(1, 1, 1) and kinds.get_pixel(2, 0) == Color(1, 1, 0) and kinds.get_pixel(1, 0).r == 0.0,
		"the mask: drawn, edge, water")
	check(TDataTiles.label_of(TBehavior.WATER_EDGE) == "WATR\nEDGE" and TDataTiles.behavior_ids().has(TBehavior.SHORE), "both can be painted in the editor's behaviors")
	var noise: ImageTexture = TWaterView.noise_texture()
	check(noise.get_size() == Vector2(128, 128) and noise == TWaterView.noise_texture(), "the noise, made once")
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var layers: Array[TileMapLayer] = []
	for layer_name: String in ["Ground0", "Ground1", "Cover", "Over", "Collision"]:
		var layer: TileMapLayer = TileMapLayer.new()
		layer.name = layer_name
		if layer_name.begins_with("Ground"):
			layer.set_meta(TWaterView.CUT_META, "Ground")
		layer.z_index = 1 if layer_name == "Over" else 0
		layer.set_cell(Vector2i(3, 4) if layer_name != "Ground0" else Vector2i(3, 1), 0, Vector2i.ZERO)
		holder.add_child(layer)
		layers.append(layer)
	check(layers[0].get_used_cells().size() == 1, "cells kept without a tile set")
	var dry: TMapGrid = TMapGrid.new(Vector2i(4, 4), 16)
	check(TWaterView.attach(layers, dry) == null, "a map with no water gets no view")
	ProjectSettings.set_setting(TWaterView.SETTING, false)
	check(TWaterView.attach(layers, grid) == null, "none with the project setting off")
	ProjectSettings.set_setting(TWaterView.SETTING, null)
	var view: TWaterView = TWaterView.attach(layers, grid, null, "res://maps/test.tscn")
	check(view != null and view.get_parent() == layers[1], "on the last piece of the lowest layer with water tiles")
	check(view.surface.position == Vector2(32, 16) and view.surface.scale == Vector2(96, 80), "the light covers the map")
	check(view.surface_material.get_shader_parameter(&"cells") == Vector2(6, 5) and view.surface_material.get_shader_parameter(&"mask") == view.mask, "with the mask of its cells")
	check(TWaterView.attach(layers, grid) == null, "only one view")
	check(view.water_color.a == 0.0 and TWaterView.tile_color(layers[1], grid).a == 0.0, "no calm patches when the tiles' colour cannot be read")
	check_eq(TWaterView.of("res://maps/test.tscn"), view, "found by its map's path")
	var sheet: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.2, 0.6, 0.8))
	sheet.set_pixel(1, 1, Color(0.4, 0.5, 0.9))
	sheet.set_pixel(2, 1, Color(0.4, 0.5, 0.9))
	sheet.set_pixel(3, 3, Color(0.1, 0.4, 0.7))
	sheet.set_pixel(0, 3, Color(0, 0, 0, 0))
	var colours: PackedColorArray = TWaterView.colors_in(sheet, Rect2i(0, 0, 4, 4))
	check(colours.size() == 3 and Vector3(colours[0].r - 0.2, colours[0].g - 0.6, colours[0].b - 0.8).length() < 0.01 and Vector3(colours[1].r - 0.4, colours[1].g - 0.5, colours[1].b - 0.9).length() < 0.01, "a water tile's colours, its waves too, the most used first")
	var busy: Image = Image.create_empty(16, 1, false, Image.FORMAT_RGBA8)
	for x: int in 16:
		busy.set_pixel(x, 0, Color(x / 16.0, 0.5, 1.0))
	check_eq(TWaterView.colors_in(busy, Rect2i(0, 0, 16, 1)).size(), TWaterView.MAX_TILE_COLORS, "at most as many colours as the surface knows")
	TWaterView.set_tile_colors(view.surface_material, colours)
	check(int(view.surface_material.get_shader_parameter(&"water_color_count")) == 3 and (view.surface_material.get_shader_parameter(&"water_color") as Color).is_equal_approx(colours[0]),
		"the surface is given every colour of the water tile, to cover an edge's waves as well")
	check(view.reflects_at(Vector2i(3, 3)) and view.reflects_at(Vector2i(3, 2)) and not view.reflects_at(Vector2i(3, 1)), "a character is reflected with water up to two cells under it")
	check(not view.is_processing(), "light only: nothing runs each frame without a map")
	var gone: TesseraActor = TesseraActor.new()
	var kept: TesseraActor = TesseraActor.new()
	var copies: Dictionary[TesseraActor, Sprite2D] = {gone: Sprite2D.new(), kept: Sprite2D.new()}
	var gone_copy: Sprite2D = copies[gone]
	holder.add_child(gone_copy)
	gone.free()
	view._drop_unseen(copies, {kept: true})
	check(copies.size() == 1 and copies.has(kept) and gone_copy.is_queued_for_deletion(), "the copy of a character already freed goes away, with no error")
	copies[kept].free()
	kept.free()
	holder.queue_free()
	await process_frame
	check(TWaterView.of("res://maps/test.tscn") == null, "forgotten when its layers go")
	_test_top_layer()
	var hot: TMapGrid = TMapGrid.new(Vector2i(6, 6), 16)
	hot.fill(Rect2i(0, 2, 6, 4), true, 3, TBehavior.LAVA)
	hot.set_behavior(Vector2i(3, 4), TBehavior.LAVA_EDGE)
	hot.set_behavior(Vector2i(0, 0), TBehavior.WATER)
	check(TBehavior.flags(TBehavior.LAVA) & TBehavior.F_WATER == 0 and not hot.is_water(Vector2i(1, 3)), "lava is not water")
	check(TWaterView.is_drawn(hot, Vector2i(1, 3), TBehavior.F_LAVA) and not TWaterView.is_drawn(hot, Vector2i(1, 3)) and not TWaterView.is_drawn(hot, Vector2i(0, 0), TBehavior.F_LAVA)
		and not TWaterView.is_drawn(hot, Vector2i(3, 4)), "each liquid has its own cells")
	check(TWaterView.is_edge(hot, Vector2i(1, 2), TBehavior.F_LAVA) and TWaterView.is_edge(hot, Vector2i(3, 4), TBehavior.F_LAVA) and not TWaterView.is_edge(hot, Vector2i(1, 4), TBehavior.F_LAVA), "lava's edges")
	var hot_holder: Node2D = Node2D.new()
	root.add_child(hot_holder)
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.set_cell(Vector2i(1, 3), 0, Vector2i.ZERO)
	ground.set_cell(Vector2i(0, 0), 0, Vector2i.ZERO)
	hot_holder.add_child(ground)
	var hot_layers: Array[TileMapLayer] = [ground]
	var water_view: TWaterView = TWaterView.attach(hot_layers, hot)
	var lava_view: TWaterView = ground.get_node_or_null(TWaterView.LAVA_NODE_NAME) as TWaterView
	check(water_view != null and water_view.liquid == TBehavior.F_WATER and lava_view != null and lava_view.liquid == TBehavior.F_LAVA
		and lava_view.surface_material.shader == TWaterView.LAVA_SHADER and not lava_view.is_processing(), "a map with both gets a view of each; lava reflects nobody")
	check(TDataTiles.behavior_ids().has(TBehavior.LAVA) and TDataTiles.label_of(TBehavior.LAVA) == "LAVA", "lava can be painted in the editor's behaviors")
	hot_holder.queue_free()
	await process_frame


## The surface goes over a later layer whose tiles draw water on the edges (a beach laid over the
## water), never over one with a tile on open water.
func _test_top_layer() -> void:
	var picture: Image = Image.create_empty(48, 16, false, Image.FORMAT_RGBA8)
	var water: Color = Color8(59, 159, 198)
	var wave: Color = Color8(108, 132, 237)
	picture.fill_rect(Rect2i(0, 0, 16, 16), water)
	picture.set_pixel(3, 3, wave)
	picture.fill_rect(Rect2i(16, 0, 16, 16), Color8(230, 207, 138))
	picture.fill_rect(Rect2i(16, 8, 16, 8), water)
	picture.fill_rect(Rect2i(32, 0, 16, 16), Color8(120, 80, 40))
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(picture)
	source.texture_region_size = Vector2i(16, 16)
	for x: int in 3:
		source.create_tile(Vector2i(x, 0))
	var tiles: TileSet = TileSet.new()
	tiles.add_source(source, 0)
	var grid: TMapGrid = TMapGrid.new(Vector2i(6, 6), 16)
	grid.fill(Rect2i(0, 2, 6, 4), false, 3, TBehavior.WATER)
	var layers: Array[TileMapLayer] = []
	for layer_name: String in ["Ground", "Beach", "Rocks", "Logs"]:
		var layer: TileMapLayer = TileMapLayer.new()
		layer.name = layer_name
		layer.tile_set = tiles
		layers.append(layer)
	for y: int in range(2, 6):
		for x: int in 6:
			layers[0].set_cell(Vector2i(x, y), 0, Vector2i(0, 0))
	layers[1].set_cell(Vector2i(1, 2), 0, Vector2i(1, 0))
	layers[1].set_cell(Vector2i(1, 1), 0, Vector2i(1, 0))
	layers[2].set_cell(Vector2i(4, 2), 0, Vector2i(2, 0))
	layers[3].set_cell(Vector2i(3, 4), 0, Vector2i(2, 0))
	var colours: PackedColorArray = TWaterView.tile_colors(layers[0], grid)
	check(colours.size() == 2 and colours.has(wave), "the open water tile's colours, its wave too")
	check_eq(TWaterView.top_layer(layers, "Ground", grid, colours), "Beach", "drawn over a beach laid on the water, under what stands on open water")
	check_eq(TWaterView.top_layer(layers.slice(0, 1), "Ground", grid, colours), "Ground", "the water's own layer when nothing is laid on it")
	check_eq(TWaterView.top_layer(layers, "Ground", grid, PackedColorArray()), "Ground", "the water's own layer when its colours are not known")
	for layer: TileMapLayer in layers:
		layer.free()
