extends TTest
## The water's look (`TWaterView`): the mask of a grid's water, the view placed on the last piece of
## the lowest layer with water tiles (never on a layer above the characters nor a data layer), none
## for a map with no water or with the project setting off, where a character is reflected.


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
	check(view.reflects_at(Vector2i(3, 3)) and view.reflects_at(Vector2i(3, 2)) and not view.reflects_at(Vector2i(3, 1)), "a character is reflected with water up to two cells under it")
	check(not view.is_processing(), "light only: nothing runs each frame without a map")
	holder.queue_free()
	await process_frame
	check(TWaterView.of("res://maps/test.tscn") == null, "forgotten when its layers go")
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
