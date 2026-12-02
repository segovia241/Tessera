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
	var noise: ImageTexture = TWaterView.noise_texture()
	check(noise.get_size() == Vector2(64, 64) and noise == TWaterView.noise_texture(), "the noise, made once")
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
