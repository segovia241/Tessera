class_name TMapStream
extends Node2D
## The drawn tile layers of the current map and its connected neighbours, kept in one node under the
## root that outlives map scenes. Godot rebuilds a TileMapLayer's drawing whenever it enters the tree,
## so instead of every map scene drawing its own layers, the layers of each map are moved here once and
## stay: crossing into a neighbour only moves this node (shift), and nothing is rebuilt on that frame.
## Neighbour layers come cut into bands of at most CHUNK_CELLS cells (cut on a worker thread, `cut`)
## and one band is added per frame; the views of the last KEEP maps stay, and older ones are freed one
## layer per frame, so the cost of streaming never lands on a single frame.
@warning_ignore_start("integer_division")

const NAME: String = "TesseraMapStream"
const CHUNK_CELLS: int = 600
const KEEP: int = 6

var _views: Dictionary[String, Node2D] = {}
var _recent: Array[String] = []
var _incoming: Array[Array] = []
var _leaving: Array[Node2D] = []


static func of(tree: SceneTree, create: bool = true) -> TMapStream:
	var existing: Node = tree.root.get_node_or_null(NAME)
	if existing is TMapStream and not existing.is_queued_for_deletion():
		return existing as TMapStream
	if not create:
		return null
	var stream: TMapStream = TMapStream.new()
	stream.name = NAME
	tree.root.add_child(stream)
	tree.root.move_child(stream, 0)
	return stream


static func clear(tree: SceneTree) -> void:
	var stream: TMapStream = of(tree, false)
	if stream != null:
		stream.name = NAME + "Leaving"
		stream.queue_free()


## Frees the drawn layers of a map scene that is not in the tree yet, because the stream already draws
## that map.
static func strip(map_scene: TesseraMap) -> void:
	for layer: TileMapLayer in _take_drawn(map_scene):
		layer.free()


## Takes out of `map_scene` the layers the stream draws: every TileMapLayer except the data layers
## (collision, behavior) and decoration.
static func _take_drawn(map_scene: TesseraMap) -> Array[TileMapLayer]:
	var out: Array[TileMapLayer] = []
	var data_layers: Array[TileMapLayer] = map_scene.find_data_layers()
	for layer: TileMapLayer in map_scene.find_children("*", "TileMapLayer", true, false):
		if not data_layers.has(layer) and not layer.is_in_group(TesseraMap.DECORATION_GROUP):
			layer.get_parent().remove_child(layer)
			layer.owner = null
			out.append(layer)
	return out


func _exit_tree() -> void:
	TMapNeighbors.forget_all()
	for item: Array in _incoming:
		var layer: TileMapLayer = item[1]
		if layer.get_parent() == null:
			layer.free()
	_incoming.clear()


func _ready() -> void:
	visibility_layer = TesseraWorldView.WORLD_LAYER
	set_process(false)


func has_view(path: String) -> bool:
	return _views.has(path)


## The drawn layers of `map_scene` (not the collision layer, not decoration), taken out of it and cut
## into bands of at most CHUNK_CELLS cells. Safe on a worker thread while the scene is not in the tree.
static func cut(map_scene: TesseraMap) -> Array[TileMapLayer]:
	var out: Array[TileMapLayer] = []
	for layer: TileMapLayer in _take_drawn(map_scene):
		var cells: Array[Vector2i] = layer.get_used_cells()
		var area: Rect2i = layer.get_used_rect()
		if cells.size() <= CHUNK_CELLS or area.size.x == 0:
			out.append(layer)
			continue
		var rows: int = maxi(1, CHUNK_CELLS / area.size.x)
		var bands: Dictionary[int, TileMapLayer] = {}
		for cell: Vector2i in cells:
			var band: int = (cell.y - area.position.y) / rows
			if not bands.has(band):
				var piece: TileMapLayer = TileMapLayer.new()
				piece.name = "%s%d" % [layer.name, band]
				piece.tile_set = layer.tile_set
				piece.z_index = layer.z_index
				piece.y_sort_enabled = layer.y_sort_enabled
				piece.rendering_quadrant_size = layer.rendering_quadrant_size
				bands[band] = piece
			bands[band].set_cell(cell, layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell))
		for band: int in bands.keys():
			out.append(bands[band])
		layer.free()
	return out


## Draws `layers` for the map at `path`, `cells` away from the current map. With `now` they are added
## at once (the map the player is on); otherwise one per frame.
func adopt(path: String, layers: Array[TileMapLayer], cells: Vector2i, tile: int, now: bool) -> void:
	var holder: Node2D = Node2D.new()
	holder.name = path.get_file().get_basename()
	holder.position = Vector2(cells * tile)
	holder.visibility_layer = TesseraWorldView.WORLD_LAYER
	add_child(holder)
	_views[path] = holder
	_touch(path)
	for layer: TileMapLayer in layers:
		layer.position = Vector2.ZERO
		layer.visibility_layer = TesseraWorldView.WORLD_LAYER
		if now:
			holder.add_child(layer)
		else:
			_incoming.append([holder, layer])
	set_process(not _incoming.is_empty() or not _leaving.is_empty())


func place(path: String, cells: Vector2i, tile: int) -> void:
	if _views.has(path):
		_views[path].position = Vector2(cells * tile)
		_views[path].visible = true
		_touch(path)


## Moves the whole drawing by `cells` (when the current map changes, its old position becomes `-cells`).
func shift(cells: Vector2i, tile: int) -> void:
	for holder: Node2D in _views.values():
		holder.position += Vector2(cells * tile)


## Hides the views of maps not in `paths` and frees, one layer per frame, the ones beyond the KEEP most
## recent.
func keep_only(paths: Dictionary) -> void:
	for path: String in _views.keys():
		_views[path].visible = paths.has(path)
	for path: String in _recent.duplicate():
		if _recent.size() <= KEEP:
			break
		if not paths.has(path) and _views.has(path):
			_leaving.append(_views[path])
			_views.erase(path)
			_recent.erase(path)
	set_process(not _incoming.is_empty() or not _leaving.is_empty())


func _touch(path: String) -> void:
	_recent.erase(path)
	_recent.append(path)


func _process(_delta: float) -> void:
	if not _incoming.is_empty():
		var item: Array = _incoming.pop_front()
		var holder: Node2D = item[0]
		var layer: TileMapLayer = item[1]
		if is_instance_valid(holder) and not holder.is_queued_for_deletion():
			holder.add_child(layer)
		else:
			layer.free()
	elif not _leaving.is_empty():
		var holder: Node2D = _leaving.pop_front()
		if holder.get_child_count() > 0:
			var child: Node = holder.get_child(0)
			holder.remove_child(child)
			child.queue_free()
			_leaving.push_front(holder)
		else:
			holder.queue_free()
	set_process(not _incoming.is_empty() or not _leaving.is_empty())
