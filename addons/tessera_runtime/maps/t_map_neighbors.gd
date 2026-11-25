class_name TMapNeighbors
extends Node
## The maps a TesseraMap is connected to (TMapProperties.connections), so the world goes on past its
## edges as in pokeemerald. Each neighbour is loaded, instantiated and given its grid on a worker
## thread; its drawn layers go to the TMapStream, placed where the connection says, and the border of
## this map is cleared where a neighbour shows. `span_at` tells which neighbour covers a cell of this
## map's coordinates, with the neighbour's own grid, so the map can let the player walk across. The
## scenes and grids of the current map and its neighbours stay cached, so crossing into a neighbour
## never loads or rebuilds anything on that frame.

signal changed

class Span:
	extends RefCounted
	var map: String = ""
	var side: int = TDir.NONE
	var origin: Vector2i = Vector2i.ZERO
	var rect: Rect2i = Rect2i()
	var grid: TMapGrid
	var packed: PackedScene
	var instance: TesseraMap
	var task: int = -1

	func to_neighbor(cell: Vector2i) -> Vector2i:
		return cell - origin

	## The neighbour's scene, made in the background and without the layers the stream draws, ready
	## to become the current map; null when it is not ready yet.
	func take_instance() -> TesseraMap:
		if task >= 0:
			if not WorkerThreadPool.is_task_completed(task):
				return null
			WorkerThreadPool.wait_for_task_completion(task)
			task = -1
		var out: TesseraMap = instance
		instance = null
		return out


class Job:
	extends RefCounted
	var connection: TMapConnection
	var task: int = -1
	var packed: PackedScene
	var instance: TesseraMap
	var grid: TMapGrid
	var layers: Array[TileMapLayer] = []


static var _scenes: Dictionary[String, PackedScene] = {}
static var _abandoned: Array[Array] = []
static var _worker_lock: Mutex = Mutex.new()
static var _grids: Dictionary[String, TMapGrid] = {}

var map: TesseraMap
var stream: TMapStream
var spans: Array[Span] = []

var _jobs: Array[Job] = []
var _own_task: int = -1
var _own: Job


static func cached_grid(path: String) -> TMapGrid:
	return _grids.get(path)


static func remember(path: String, packed: PackedScene, grid: TMapGrid) -> void:
	if path.is_empty():
		return
	if packed != null:
		_scenes[path] = packed
	if grid != null:
		_grids[path] = grid


static func forget_all() -> void:
	_scenes.clear()
	_grids.clear()


func setup(p_map: TesseraMap) -> void:
	map = p_map
	name = "Neighbors"
	stream = TMapStream.of(map.get_tree())
	var own: String = map.scene_path()
	if not stream.has_view(own):
		stream.adopt(own, TMapStream.cut(map), Vector2i.ZERO, map.get_tile_size(), true)
	var keep: Dictionary[String, bool] = {own: true}
	for c: TMapConnection in map.get_properties().connections:
		if c == null or c.map.is_empty() or not ResourceLoader.exists(c.map):
			continue
		keep[c.map] = true
		var job: Job = Job.new()
		job.connection = c
		job.packed = _scenes.get(c.map)
		job.grid = _grids.get(c.map)
		if job.packed != null and job.grid != null and stream.has_view(c.map):
			_attach(job)
		else:
			job.task = WorkerThreadPool.add_task(_prepare.bind(job))
			_jobs.append(job)
	stream.keep_only(keep)
	for path: String in _scenes.keys():
		if not keep.has(path):
			_scenes.erase(path)
	for path: String in _grids.keys():
		if not keep.has(path):
			_grids.erase(path)
	_grids[own] = map.grid
	if not _scenes.has(own) and ResourceLoader.exists(own):
		_own = Job.new()
		_own.connection = TMapConnection.new()
		_own.connection.map = own
		_own_task = WorkerThreadPool.add_task(_load_own.bind(_own))
	set_process(not _jobs.is_empty() or _own_task >= 0)


func is_ready() -> bool:
	return _jobs.is_empty()


func span_at(cell: Vector2i) -> Span:
	for s: Span in spans:
		if s.rect.has_point(cell):
			return s
	return null


## Never waits for a worker here: a scene loading on a worker may need the main thread, so waiting
## would freeze. Unfinished work is handed to `collect_abandoned`, which frees it once it is done.
func _exit_tree() -> void:
	for s: Span in spans:
		if s.task >= 0:
			_abandoned.append([s.task, s])
			s.task = -1
		elif s.instance != null:
			s.instance.free()
			s.instance = null
	if _own_task >= 0:
		_abandoned.append([_own_task, _own])
		_own_task = -1
	for job: Job in _jobs:
		_abandoned.append([job.task, job])
	_jobs.clear()
	collect_abandoned()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not _abandoned.is_empty() and not tree.process_frame.is_connected(collect_abandoned):
		tree.process_frame.connect(collect_abandoned)


static func collect_abandoned() -> void:
	for entry: Array in _abandoned.duplicate():
		var task: int = entry[0]
		if not WorkerThreadPool.is_task_completed(task):
			continue
		WorkerThreadPool.wait_for_task_completion(task)
		_abandoned.erase(entry)
		var item: Object = entry[1]
		if item is Span and (item as Span).instance != null:
			(item as Span).instance.free()
		elif item is Job:
			var job: Job = item as Job
			if job.instance != null:
				job.instance.free()
			for layer: TileMapLayer in job.layers:
				layer.free()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if _abandoned.is_empty() and tree.process_frame.is_connected(collect_abandoned):
		tree.process_frame.disconnect(collect_abandoned)


static func _load_own(job: Job) -> void:
	_worker_lock.lock()
	job.packed = ResourceLoader.load(job.connection.map) as PackedScene
	_worker_lock.unlock()


static func _ready_instance(s: Span) -> void:
	_worker_lock.lock()
	s.instance = s.packed.instantiate() as TesseraMap
	if s.instance != null:
		TMapStream.strip(s.instance)
	_worker_lock.unlock()


## Workers take turns: map scenes share their TileSets, and building two at once from two threads
## races on them.
static func _prepare(job: Job) -> void:
	_worker_lock.lock()
	_build_job(job)
	_worker_lock.unlock()


static func _build_job(job: Job) -> void:
	if job.packed == null:
		job.packed = ResourceLoader.load(job.connection.map) as PackedScene
	if job.packed == null:
		return
	job.instance = job.packed.instantiate() as TesseraMap
	if job.instance != null and job.grid == null:
		job.grid = job.instance.build_grid()
	if job.instance != null:
		job.layers = TMapStream.cut(job.instance)


func _process(_delta: float) -> void:
	if _own_task >= 0 and WorkerThreadPool.is_task_completed(_own_task):
		WorkerThreadPool.wait_for_task_completion(_own_task)
		_own_task = -1
		remember(map.scene_path(), _own.packed, null)
	for job: Job in _jobs.duplicate():
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_jobs.erase(job)
		if job.packed != null and job.grid != null:
			remember(job.connection.map, job.packed, job.grid)
			_attach(job)
		break
	if _jobs.is_empty() and _own_task < 0:
		set_process(false)


func _attach(job: Job) -> void:
	var c: TMapConnection = job.connection
	var s: Span = Span.new()
	s.map = c.map
	s.side = c.side
	s.grid = job.grid
	s.packed = job.packed
	var own: Rect2i = map.grid.rect
	var size: Vector2i = s.grid.rect.size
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
	s.origin = at - s.grid.rect.position
	s.rect = Rect2i(at, size)
	spans.append(s)
	if stream.has_view(c.map):
		stream.place(c.map, s.origin, map.get_tile_size())
		if job.instance != null:
			job.instance.free()
		for layer: TileMapLayer in job.layers:
			layer.free()
		job.layers.clear()
		s.task = WorkerThreadPool.add_task(_ready_instance.bind(s))
	elif job.instance != null:
		stream.adopt(c.map, job.layers, s.origin, map.get_tile_size(), false)
		s.instance = job.instance
	map.clear_decoration(s.rect)
	changed.emit()
