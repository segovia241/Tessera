class_name TMapEdges
extends RefCounted
## The cells past a map's edges that belong to its connected maps (TMapProperties.connections), each
## with the neighbour's grid, and the move rule that lets players step onto them when they are free
## there. It lives in the map's TWorld (META), not in the map node, so a world kept without its scene,
## as the multiplayer host keeps the maps other players are on, still lets them cross.

const META: StringName = &"tessera_map_edges"

var spans: Array[TMapNeighbors.Span] = []


## Edges of a map that is not in the tree: the neighbours' grids come from the cache or are built here.
static func for_map(map: TesseraMap) -> TMapEdges:
	var edges: TMapEdges = TMapEdges.new()
	for c: TMapConnection in map.get_properties().connections:
		if c == null or c.map.is_empty() or not ResourceLoader.exists(c.map):
			continue
		var grid: TMapGrid = TMapNeighbors.cached_grid(c.map)
		if grid == null:
			var packed: PackedScene = load(c.map) as PackedScene
			var other: TesseraMap = packed.instantiate() as TesseraMap if packed != null else null
			if other == null:
				continue
			grid = other.build_grid()
			other.free()
		edges.spans.append(make_span(map.grid.rect, c, grid))
	return edges


static func make_span(own: Rect2i, c: TMapConnection, grid: TMapGrid) -> TMapNeighbors.Span:
	var s: TMapNeighbors.Span = TMapNeighbors.Span.new()
	s.map = c.map
	s.side = c.side
	s.grid = grid
	var size: Vector2i = grid.rect.size
	var at: Vector2i = Vector2i.ZERO
	match c.side:
		TDir.RIGHT:
			at = Vector2i(own.end.x, own.position.y + c.offset)
		TDir.LEFT:
			at = Vector2i(own.position.x - size.x, own.position.y + c.offset)
		TDir.UP:
			at = Vector2i(own.position.x + c.offset, own.position.y - size.y)
		_:
			at = Vector2i(own.position.x + c.offset, own.end.y)
	s.origin = at - grid.rect.position
	s.rect = Rect2i(at, size)
	return s


func attach(world: TWorld) -> void:
	world.set_meta(META, self)
	world.register_move_resolver(resolve)


func span_at(cell: Vector2i) -> TMapNeighbors.Span:
	for s: TMapNeighbors.Span in spans:
		if s.rect.has_point(cell):
			return s
	return null


func resolve(_world: TWorld, actor: TActor, _dir: int, dest: Vector2i, flags: int) -> int:
	if flags & TCollision.OUT_OF_BOUNDS == 0 or not actor.is_player:
		return flags
	var span: TMapNeighbors.Span = span_at(dest)
	if span == null or span.grid.is_blocked(span.to_neighbor(dest)):
		return flags
	return TCollision.NONE
