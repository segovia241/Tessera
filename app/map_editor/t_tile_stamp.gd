class_name TTileStamp
extends RefCounted
## What the pencil and the bucket paint: a block of tiles (one or more), picked from the palette or
## copied from the map. A cell of the block with no tile erases.

var size: Vector2i = Vector2i.ONE
var tiles: Dictionary[Vector2i, TTileCells.Tile] = {}


## A one-tile stamp (`tile` null erases).
static func single(tile: TTileCells.Tile) -> TTileStamp:
	var stamp: TTileStamp = TTileStamp.new()
	if tile != null:
		stamp.tiles[Vector2i.ZERO] = tile
	return stamp


## A block of a tile set source: the atlas cells from `from` to `to` (any corners).
static func from_atlas(source: int, from: Vector2i, to: Vector2i) -> TTileStamp:
	var stamp: TTileStamp = TTileStamp.new()
	var start: Vector2i = Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var end: Vector2i = Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	stamp.size = end - start + Vector2i.ONE
	for y: int in stamp.size.y:
		for x: int in stamp.size.x:
			stamp.tiles[Vector2i(x, y)] = TTileCells.Tile.make(source, start + Vector2i(x, y))
	return stamp


## A block copied from a layer: the cells from `from` to `to` (empty cells erase).
static func from_layer(cells: TTileCells, from: Vector2i, to: Vector2i) -> TTileStamp:
	var stamp: TTileStamp = TTileStamp.new()
	var start: Vector2i = Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var end: Vector2i = Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	stamp.size = end - start + Vector2i.ONE
	for y: int in stamp.size.y:
		for x: int in stamp.size.x:
			var tile: TTileCells.Tile = cells.get_tile(start + Vector2i(x, y))
			if tile != null:
				stamp.tiles[Vector2i(x, y)] = tile
	return stamp


## The tile of the block for `cell` when the block is laid in a pattern from `origin` (null erases).
func tile_for(cell: Vector2i, origin: Vector2i) -> TTileCells.Tile:
	var offset: Vector2i = cell - origin
	return tiles.get(Vector2i(posmod(offset.x, size.x), posmod(offset.y, size.y)))


func is_erase() -> bool:
	return tiles.is_empty()
