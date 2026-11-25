extends TTest


func run() -> void:
	var map: TesseraMap3D = _make_map()
	root.add_child(map)
	await process_frame
	var g: TMapGrid = map.grid
	check_eq(g.rect, Rect2i(0, 0, 6, 4), "the grid covers the used GridMap columns")
	check_eq(g.elevation_at(Vector2i(0, 0)), 3, "a block on level 0 is the floor")
	check_eq(map.height_at(Vector2i(0, 0)), 1.0, "characters stand on top of a full block")
	check_eq(g.elevation_at(Vector2i(5, 0)), 4, "a block on level 1 is one elevation higher")
	check_eq(map.height_at(Vector2i(5, 0)), 2.0, "and twice as tall")
	check(g.is_tall_grass(Vector2i(2, 1)), "an item named tall_grass gives its behavior")
	check_eq(g.elevation_at(Vector2i(2, 1)), 3, "a short item keeps the elevation of its level base")
	check_eq(map.height_at(Vector2i(2, 1)), 1.0, "characters stand inside a short item")
	check(g.is_blocked(Vector2i(3, 2)), "the cell under a collision shape is blocked")
	check(g.is_blocked(Vector2i(4, 2)), "a wide shape blocks every cell it covers")
	check(not g.is_blocked(Vector2i(3, 3)), "cells outside the shape stay free")
	check_eq(map.height_at(Vector2i(3, 2)), 1.0, "an obstacle keeps the ground under it")
	check(g.is_water(Vector2i(1, 3)), "a tag in square brackets gives the behavior")
	check_eq(g.elevation_at(Vector2i(4, 0)), TMapGrid.ELEVATION_TRANSITION, "a ramp joins two levels")
	check_eq(map.height_at(Vector2i(4, 0)), 1.5, "and stands halfway up")
	check_eq(TesseraMap3D.item_tags("Lake edge N [water ramp]"), PackedStringArray(["water", "ramp"]), "tags are read from the brackets")
	check(g.is_blocked(Vector2i(0, 3)), "an item in the collision map blocks the cell")
	check(g.is_blocked(Vector2i(1, 0)), "a second obstacle blocks its first cell")
	check(not g.is_blocked(Vector2i(2, 0)), "a free item in the collision map clears a blocked cell")
	check(not map.find_collision_map().visible, "the collision map is hidden in game")
	check_eq(map.find_grid_map().name, &"Terrain", "the collision map is not taken for the terrain")
	check(map.get_ponds().has(Vector2i(0, 2)), "a pond tile is drawn over by pond water")
	check(is_equal_approx(map.get_ponds()[Vector2i(0, 2)].y, 0.5), "and its shore climbs to the ground")
	check(g.is_water(Vector2i(0, 2)), "the pond is water")
	var internal_water: bool = map.get_children(true).any(func(n: Node) -> bool: return n is MeshInstance3D)
	var public_water: bool = map.get_children().any(func(n: Node) -> bool: return n is MeshInstance3D)
	check(internal_water and not public_water, "the water mesh is an internal child, not saved with the scene")
	_test_autotile()
	var player: TesseraActor3D = map.get_players()[0]
	check_eq(player.actor.cell, Vector2i(0, 1), "the actor starts on the cell under it")
	check(player.position.is_equal_approx(Vector3(0.5, 1.0, 1.5)), "and is snapped to its center on the floor")
	check(map.camera != null and map.camera.current, "the map makes a following camera")
	check_eq(map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "the player walks on the floor")
	for i: int in 20:
		map.tick()
	check_eq(player.actor.cell, Vector2i(1, 1), "the step lands on the next cell")
	check(player.position.is_equal_approx(Vector3(1.5, 1.0, 1.5)), "and the view follows it")
	map.world.place_actor(player.actor, Vector2i(5, 1), TDir.UP)
	check(map.world.try_step(player.actor, TDir.UP, TMotion.WALK) != TCollision.NONE, "a cliff blocks the step up")
	map.world.place_actor(player.actor, Vector2i(3, 0), TDir.RIGHT)
	check_eq(map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "the ramp can be walked onto")
	for i: int in 20:
		map.tick()
	check(is_equal_approx(player.position.y, 1.5), "halfway up the ramp")
	check_eq(map.world.try_step(player.actor, TDir.RIGHT, TMotion.WALK), TCollision.NONE, "and leads to the upper level")
	for i: int in 8:
		map.tick()
	check(player.position.y > 1.5 and player.position.y < 2.0, "the view climbs smoothly")
	for i: int in 12:
		map.tick()
	check_eq(player.actor.elevation, 4, "the player ends on the upper level")
	map.queue_free()
	await process_frame


func _test_autotile() -> void:
	check_eq(TAutotile47.masks().size(), 47, "the blob autotile has 47 pieces")
	check_eq(TAutotile47.piece(255), TAutotile47.PLAIN, "joined on every side is the plain piece")
	check_eq(TAutotile47.piece(0), 0, "alone is the first piece")
	check_eq(TAutotile47.piece(TAutotile47.NE), 0, "a diagonal alone does not count")
	var joins: Callable = func(c: Vector2i) -> bool: return c.y >= 0
	var mask: int = TAutotile47.mask_of(Vector2i(0, 0), joins)
	check_eq(mask, TAutotile47.E | TAutotile47.SE | TAutotile47.S | TAutotile47.SW | TAutotile47.W, "the mask of a top edge")


func _block(height: float) -> ArrayMesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.0, height, 1.0)
	var st: SurfaceTool = SurfaceTool.new()
	st.create_from(box, 0)
	var arrays: Array = st.commit_to_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in verts.size():
		verts[i].y += height / 2.0
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_map() -> TesseraMap3D:
	var lib: MeshLibrary = MeshLibrary.new()
	lib.create_item(0)
	lib.set_item_name(0, "grass")
	lib.set_item_mesh(0, _block(1.0))
	lib.create_item(1)
	lib.set_item_name(1, "tall_grass")
	lib.set_item_mesh(1, _block(0.4))
	lib.create_item(3)
	lib.set_item_name(3, "Pond [water]")
	lib.set_item_mesh(3, _block(1.0))
	lib.create_item(4)
	lib.set_item_name(4, "Stairs [ramp]")
	lib.set_item_mesh(4, _block(1.0))
	lib.create_item(5)
	lib.set_item_name(5, "Pond [water pond]")
	lib.set_item_mesh(5, _block(0.5))
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.0, 1.0, 1.0)
	lib.create_item(2)
	lib.set_item_name(2, "sign")
	lib.set_item_mesh(2, _block(1.0))
	lib.set_item_shapes(2, [shape, Transform3D(Basis(), Vector3(0.5, 0.5, 0.0))])
	var map: TesseraMap3D = TesseraMap3D.new()
	var gm: GridMap = GridMap.new()
	gm.name = "Terrain"
	gm.mesh_library = lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	map.add_child(gm)
	for z: int in 4:
		for x: int in 6:
			gm.set_cell_item(Vector3i(x, 0, z), 0)
	gm.set_cell_item(Vector3i(5, 1, 0), 0)
	gm.set_cell_item(Vector3i(2, 1, 1), 1)
	gm.set_cell_item(Vector3i(3, 1, 2), 2)
	gm.set_cell_item(Vector3i(1, 1, 0), 2)
	gm.set_cell_item(Vector3i(1, 0, 3), 3)
	gm.set_cell_item(Vector3i(0, 0, 2), 5)
	gm.set_cell_item(Vector3i(4, 1, 0), 4)
	var col_lib: MeshLibrary = MeshLibrary.new()
	col_lib.create_item(0)
	col_lib.set_item_name(0, "Blocked")
	col_lib.create_item(1)
	col_lib.set_item_name(1, "Free [free]")
	var col: GridMap = GridMap.new()
	col.name = TesseraMap3D.COLLISION_MAP_NAME
	col.mesh_library = col_lib
	map.add_child(col)
	map.move_child(col, 0)
	col.set_cell_item(Vector3i(0, 1, 3), 0)
	col.set_cell_item(Vector3i(2, 1, 0), 1)
	var player: TesseraActor3D = TesseraActor3D.new()
	player.is_player = true
	player.position = Vector3(0.5, 1.0, 1.5)
	map.add_child(player)
	return map
