class_name TTileCells
extends RefCounted
## The cells of a `TileMapLayer` as its `tile_map_data` stores them: a 2-byte format version, then
## 12 bytes per cell (x and y as signed 16-bit, then the source id, the atlas x and y and the
## alternative tile as unsigned 16-bit, little endian), written in a scene as
## `PackedByteArray("<base64>")`.

## One painted cell: which tileset source, which atlas tile and which alternative.
class Tile:
	extends RefCounted
	var source: int = 0
	var atlas: Vector2i = Vector2i.ZERO
	var alternative: int = 0

	static func make(p_source: int, p_atlas: Vector2i, p_alternative: int = 0) -> Tile:
		var tile: Tile = Tile.new()
		tile.source = p_source
		tile.atlas = p_atlas
		tile.alternative = p_alternative
		return tile

	func equals(other: Tile) -> bool:
		return other != null and source == other.source and atlas == other.atlas and alternative == other.alternative

const CELL_BYTES: int = 12
const HEADER_BYTES: int = 2

var cells: Dictionary[Vector2i, Tile] = {}
var version: int = 0


## Reads a `tile_map_data` value (`PackedByteArray("...")`).
static func from_value(value: String) -> TTileCells:
	var out: TTileCells = TTileCells.new()
	var inside: String = value.strip_edges().trim_prefix("PackedByteArray(").trim_suffix(")").strip_edges()
	if inside.begins_with("\"") and inside.ends_with("\""):
		out.read(Marshalls.base64_to_raw(inside.substr(1, inside.length() - 2)))
	return out


func read(bytes: PackedByteArray) -> void:
	cells.clear()
	if bytes.size() < HEADER_BYTES:
		return
	version = bytes.decode_u16(0)
	var at: int = HEADER_BYTES
	while at + CELL_BYTES <= bytes.size():
		var cell: Vector2i = Vector2i(bytes.decode_s16(at), bytes.decode_s16(at + 2))
		cells[cell] = Tile.make(bytes.decode_u16(at + 4), Vector2i(bytes.decode_u16(at + 6), bytes.decode_u16(at + 8)), bytes.decode_u16(at + 10))
		at += CELL_BYTES


func write() -> PackedByteArray:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(HEADER_BYTES + cells.size() * CELL_BYTES)
	bytes.encode_u16(0, version)
	var at: int = HEADER_BYTES
	for cell: Vector2i in cells:
		var tile: Tile = cells[cell]
		bytes.encode_s16(at, cell.x)
		bytes.encode_s16(at + 2, cell.y)
		bytes.encode_u16(at + 4, tile.source)
		bytes.encode_u16(at + 6, tile.atlas.x)
		bytes.encode_u16(at + 8, tile.atlas.y)
		bytes.encode_u16(at + 10, tile.alternative)
		at += CELL_BYTES
	return bytes


## The value to write back into the scene.
func to_value() -> String:
	return "PackedByteArray(\"%s\")" % Marshalls.raw_to_base64(write())


func get_tile(cell: Vector2i) -> Tile:
	return cells.get(cell)


## The rectangle the painted cells cover (empty when there are none).
func used_rect() -> Rect2i:
	var rect: Rect2i = Rect2i()
	var first: bool = true
	for cell: Vector2i in cells:
		if first:
			rect = Rect2i(cell, Vector2i.ONE)
			first = false
		else:
			rect = rect.expand(cell).expand(cell + Vector2i.ONE)
	return rect
