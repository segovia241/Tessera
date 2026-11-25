class_name TAutotile47
extends RefCounted
## The 47-piece "blob" autotile. A cell's mask has one bit per neighbour that joins it: N 1, NE 2, E 4,
## SE 8, S 16, SW 32, W 64, NW 128. A diagonal only counts when both sides next to it join too, which
## leaves 47 different masks; piece i of an autotile set is the i-th of them from lowest to highest, so
## piece 46 (mask 255) is the plain tile with no edges.

const N: int = 1
const NE: int = 2
const E: int = 4
const SE: int = 8
const S: int = 16
const SW: int = 32
const W: int = 64
const NW: int = 128
const PLAIN: int = 46
const FULL: int = 255
const NEIGHBORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

static var _masks: PackedInt32Array = PackedInt32Array()
static var _pieces: PackedInt32Array = PackedInt32Array()


static func reduce(mask: int) -> int:
	var m: int = mask & 0xff
	if m & N == 0 or m & E == 0:
		m &= ~NE
	if m & S == 0 or m & E == 0:
		m &= ~SE
	if m & S == 0 or m & W == 0:
		m &= ~SW
	if m & N == 0 or m & W == 0:
		m &= ~NW
	return m


static func masks() -> PackedInt32Array:
	_ensure()
	return _masks


static func piece(mask: int) -> int:
	_ensure()
	return _pieces[mask & 0xff]


static func mask_of(cell: Vector2i, joins: Callable) -> int:
	var m: int = 0
	for i: int in NEIGHBORS.size():
		if joins.call(cell + NEIGHBORS[i]):
			m |= 1 << i
	return m


static func _ensure() -> void:
	if not _masks.is_empty():
		return
	var seen: Dictionary[int, bool] = {}
	for m: int in 256:
		seen[reduce(m)] = true
	var keys: Array[int] = []
	keys.assign(seen.keys())
	keys.sort()
	_masks = PackedInt32Array(keys)
	_pieces.resize(256)
	for m: int in 256:
		_pieces[m] = _masks.find(reduce(m))
