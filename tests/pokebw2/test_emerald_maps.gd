extends TTest

const DEMO: String = "res://app/modules/pokebw2/demo"
const EMERALD: Array = [["littleroot_town.tscn", Vector2i(20, 20), 2, 4, 3], ["petalburg_city.tscn", Vector2i(30, 30), 5, 7, 6]]


func run() -> void:
	for entry: Array in EMERALD:
		var map: TesseraMap = (load(DEMO.path_join("maps").path_join(entry[0])) as PackedScene).instantiate() as TesseraMap
		var label: String = String(entry[0]).get_basename()
		check(map != null, "%s loads" % label)
		if map == null:
			continue
		var ground: TileMapLayer = map.get_node("Ground") as TileMapLayer
		check_eq(ground.tile_set.tile_size, Vector2i(16, 16), "%s: its tiles are 16 by 16" % label)
		check_eq(map.camera_zoom, 2, "%s: seen at twice the size, about as many tiles as the GBA shows" % label)
		var grid: TMapGrid = map.build_grid()
		check_eq(grid.rect, Rect2i(Vector2i.ZERO, entry[1]), "%s: the grid is the Emerald layout, without the border around it" % label)
		var border: TileMapLayer = map.get_node("Border/BorderGround") as TileMapLayer
		check(border.is_in_group(TesseraMap.DECORATION_GROUP) and border.get_used_rect().size.x > grid.rect.size.x, "%s: the border is drawn around it" % label)
		var collision: TileMapLayer = map.find_collision_layer()
		var same: bool = true
		for y: int in grid.rect.size.y:
			for x: int in grid.rect.size.x:
				var c: Vector2i = Vector2i(x, y)
				var atlas: Vector2i = collision.get_cell_atlas_coords(c)
				same = same and grid.is_blocked(c) == (atlas.y == 1) and grid.elevation_at(c) == atlas.x
		check(same, "%s: every cell has the collision and elevation of its block in map.bin" % label)
		var actors: Array[Node] = map.find_children("*", "TesseraActor", true, false)
		var people: int = actors.filter(func(n: Node) -> bool: return (n as TesseraActor).sheet != null and not (n is TesseraPlayer)).size()
		var signs: int = actors.filter(func(n: Node) -> bool: return (n as TesseraActor).sheet == null).size()
		check_eq(people, entry[2], "%s: the characters Emerald shows from the start" % label)
		check_eq(signs, entry[3], "%s: its signs" % label)
		var warps: Array[Node] = map.find_children("*", "TesseraWarp", true, false)
		check_eq(warps.size(), entry[4], "%s: its warps" % label)
		check(warps.all(func(w: Node) -> bool: return (w as TesseraWarp).kind == TesseraWarp.Kind.DOOR), "%s: its doors are taken by walking into them" % label)
		check(warps.all(func(w: Node) -> bool: return grid.is_blocked(map.local_to_cell((w as TesseraWarp).position))), "%s: and block, as in Emerald" % label)
		check_eq(map.get_players().size() + actors.filter(func(n: Node) -> bool: return n is TesseraPlayer).size(), 1, "%s: one player" % label)
		map.free()
	var petalburg: TesseraMap = (load(DEMO.path_join("maps/petalburg_city.tscn")) as PackedScene).instantiate() as TesseraMap
	var g: TMapGrid = petalburg.build_grid()
	check_eq(g.behavior_at(Vector2i(5, 26)), TBehavior.WATER, "the Petalburg pond is water")
	check(not g.is_blocked(Vector2i(5, 26)) and g.elevation_at(Vector2i(5, 26)) == 1, "at elevation 1, so only surfing reaches it")
	var gentleman: TesseraActor = petalburg.find_child("Gentleman", true, false) as TesseraActor
	check(gentleman != null and gentleman.movement == TesseraActor.Movement.WANDER and gentleman.directions == 3 and gentleman.walk_area == Vector2i(0, 1),
		"a character keeps its Emerald movement and range")
	var nate: Texture2D = (petalburg.find_child("Player", true, false) as TesseraActor).sheet
	check_eq(nate.get_size(), Vector2(96, 256), "the player is Nate, 32x32 frames with walking and running rows")
	check_eq(TesseraActor.sheet_rows(nate), TesseraActor.RUN_ROWS, "so the sheet has 8 rows")
	check_eq(TesseraActor.sheet_rows(gentleman.sheet), TesseraActor.WALK_ROWS, "and a walking-only character 4")
	petalburg.free()
	await _test_running()


func _test_running() -> void:
	var map: TesseraMap = (load(DEMO.path_join("maps/petalburg_city.tscn")) as PackedScene).instantiate() as TesseraMap
	root.add_child(map)
	await process_frame
	var player: TesseraPlayer = map.get_players()[0]
	var sprite: Sprite2D = player.get("_sprite") as Sprite2D
	check(sprite.frame < 3 and sprite.vframes == TesseraActor.RUN_ROWS, "standing faces down on the first row")
	var shade: Sprite2D = player.get("_shadow") as Sprite2D
	check(shade.visible and shade.texture.get_width() == 14 and shade.position.y < 0.0, "a 32-pixel character casts a 14-pixel shadow at its feet")
	var sign: TesseraActor = map.find_child("Sign1", true, false) as TesseraActor
	check(not (sign.get("_shadow") as Sprite2D).visible, "an invisible sign casts none")
	Input.action_press(TPad.action(TPad.B))
	Input.action_press(TPad.action(TPad.DPAD_RIGHT))
	var rows: Dictionary = {}
	for i: int in 12:
		map.tick()
		rows[sprite.frame / TesseraActor.SHEET_COLUMNS] = true
	Input.action_release(TPad.action(TPad.DPAD_RIGHT))
	Input.action_release(TPad.action(TPad.B))
	check(rows.has(7), "running right uses the running row for right (%s)" % str(rows.keys()))
	map.free()
