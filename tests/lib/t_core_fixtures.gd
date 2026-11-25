class_name TCoreFixtures
extends RefCounted


static func grid_from_rows(rows: PackedStringArray, tile_size: int = 16) -> TMapGrid:
	var width: int = 0
	for row: String in rows:
		width = maxi(width, row.length())
	var grid: TMapGrid = TMapGrid.new(Vector2i(width, rows.size()), tile_size)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var c: Vector2i = Vector2i(x, y)
			match row[x]:
				"#":
					grid.set_cell(c, true, 3, TBehavior.NORMAL)
				"v":
					grid.set_cell(c, false, 3, TBehavior.LEDGE_DOWN)
				"^":
					grid.set_cell(c, false, 3, TBehavior.LEDGE_UP)
				"<":
					grid.set_cell(c, false, 3, TBehavior.LEDGE_LEFT)
				">":
					grid.set_cell(c, false, 3, TBehavior.LEDGE_RIGHT)
				"~":
					grid.set_cell(c, false, 3, TBehavior.WATER)
				",":
					grid.set_cell(c, false, 3, TBehavior.TALL_GRASS)
				"i":
					grid.set_cell(c, false, 3, TBehavior.ICE)
				"_":
					grid.set_cell(c, false, 3, TBehavior.WALL_UP)
				"n":
					grid.set_cell(c, false, 3, TBehavior.NO_RUN)
				"H":
					grid.set_cell(c, false, 4, TBehavior.NORMAL)
				"s":
					grid.set_cell(c, false, 0, TBehavior.NORMAL)
				"B":
					grid.set_cell(c, false, 15, TBehavior.NORMAL)
				"W":
					grid.set_cell(c, false, 15, TBehavior.WATER)
				"d":
					grid.set_cell(c, false, 3, TBehavior.FORCE_DOWN)
				"r":
					grid.set_cell(c, false, 3, TBehavior.FORCE_RIGHT)
				"c":
					grid.set_cell(c, false, 3, TBehavior.COUNTER)
				"L":
					grid.set_cell(c, false, 3, TBehavior.WALL_DOWN_LEFT)
	return grid


static func run_ticks(world: TWorld, count: int) -> void:
	for i: int in count:
		world.tick()


static func run_until_idle(world: TWorld, actor: TActor, limit: int = 200) -> int:
	var n: int = 0
	while actor.is_moving() and n < limit:
		world.tick()
		n += 1
	return n
