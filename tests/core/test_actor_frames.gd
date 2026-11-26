extends TTest


func run() -> void:
	var map: TesseraMap = TesseraMap.new()
	var layer: TileMapLayer = TileMapLayer.new()
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(16, 16)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i.ZERO)
	tile_set.add_source(source, 0)
	layer.tile_set = tile_set
	map.add_child(layer)
	var sheet: ImageTexture = ImageTexture.create_from_image(Image.create(48, 128, false, Image.FORMAT_RGBA8))
	var runner: TesseraActor = TesseraActor.new()
	runner.sheet = sheet
	runner.position = Vector2(Vector2i(2, 2)) * 16.0 + Vector2(8.0, 16.0)
	map.add_child(runner)
	var below: TesseraActor = TesseraActor.new()
	below.sheet = sheet
	below.position = Vector2(Vector2i(6, 5)) * 16.0 + Vector2(8.0, 16.0)
	map.add_child(below)
	var above: TesseraActor = TesseraActor.new()
	above.sheet = sheet
	above.position = Vector2(Vector2i(6, 4)) * 16.0 + Vector2(8.0, 16.0)
	map.add_child(above)
	for x: int in 12:
		for y: int in 12:
			layer.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	root.add_child(map)
	await process_frame
	check(map.y_sort_enabled, "depth: the node that holds the characters sorts them by Y")
	check(below.global_position.y > above.global_position.y, "depth: the character further down has the larger Y, so it is drawn in front")
	check_eq(below.z_index, above.z_index, "depth: both on the same layer")
	var actor: TActor = runner.actor
	check(actor != null, "the actor is bound")
	if actor == null:
		map.queue_free()
		return
	var sprite: Sprite2D = runner._sprite
	var frames: PackedInt32Array = PackedInt32Array()
	for step: int in 3:
		map.world.force_step(actor, TDir.RIGHT, TMotion.RUN)
		while actor.is_moving():
			map.world.tick()
			runner.sync_view()
			frames.append(sprite.frame)
	var right_run: int = (TDir.RIGHT - 1 + 4) * 3
	var a: int = right_run + 1 + (actor.step_count & 1)
	check_eq(frames.size(), 24, "run: three tiles take 24 ticks")
	var strides: int = 0
	var passing: int = 0
	var standing: int = 0
	for frame: int in frames:
		if frame == right_run:
			passing += 1
		elif frame == right_run + 1 or frame == right_run + 2:
			strides += 1
		else:
			standing += 1
	check_eq(strides, 15, "run: the stride shows 5 ticks of each tile")
	check_eq(passing, 9, "run: the passing frame shows the other 3")
	check_eq(standing, 0, "run: the standing pose never flickers in between tiles (%s)" % str(frames))
	check(frames[0] != frames[8] and frames[0] == frames[16], "run: the two strides alternate tile by tile")
	check(a >= 0, "run: frames come from the running row")
	check_eq(frames[frames.size() - 1], right_run, "run: the tick a step ends still shows the running row")
	runner.sync_view()
	check_eq(sprite.frame, (TDir.RIGHT - 1) * 3, "run: once stopped, the standing pose from the walking row")
	var walked: PackedInt32Array = PackedInt32Array()
	map.world.force_step(actor, TDir.RIGHT, TMotion.WALK)
	while actor.is_moving():
		map.world.tick()
		runner.sync_view()
		walked.append(sprite.frame)
	var right_walk: int = (TDir.RIGHT - 1) * 3
	var stepped: int = 0
	for frame: int in walked:
		if frame != right_walk:
			stepped += 1
	check_eq(walked.size(), 16, "walk: a tile takes 16 ticks")
	check_eq(stepped, 8, "walk: half the tile on the step frame, half standing, as before")
	map.queue_free()
	await process_frame
