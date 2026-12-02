class_name TMapNeighbors
extends Node
## The maps a TesseraMap is connected to (TMapProperties.connections), so the world goes on past its
## edges as in pokeemerald. Each neighbour is loaded, instantiated and given its grid on a worker
## thread (the scene file itself with ResourceLoader's threaded loading: a blocking load from a worker
## thread leaks Godot's load tokens); its drawn layers go to the TMapStream, placed where the connection says, and the border of
## this map is cleared where a neighbour shows. `edges` tells which neighbour covers a cell of this
## map's coordinates, with the neighbour's own grid, so the player can walk across. The scenes and
## grids of the current map and its neighbours stay cached, and each neighbour keeps a stripped
## instance ready, so crossing into one never loads, instantiates or rebuilds anything on that frame.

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

	## Whether its background work is over (it waits for it then).
	func poll() -> bool:
		if task >= 0:
			if not WorkerThreadPool.is_task_completed(task):
				return false
			WorkerThreadPool.wait_for_task_completion(task)
			task = -1
		return true

	func release() -> void:
		if instance != null:
			instance.free()
			instance = null


## Loads a map scene with ResourceLoader's threaded loading, then (unless `only_load`) instantiates it,
## builds its grid and cuts its drawn layers on a worker thread. Polled from the main thread.
class Job:
	extends RefCounted
	var path: String = ""
	var connection: TMapConnection
	var task: int = -1
	var packed: PackedScene
	var instance: TesseraMap
	var grid: TMapGrid
	var layers: Array[TileMapLayer] = []
	var only_load: bool = false
	var loading: bool = false

	func start() -> void:
		if packed != null:
			_build()
		elif ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			loading = true

	## Whether it is over, successfully or not.
	func poll() -> bool:
		if loading:
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			loading = false
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				packed = ResourceLoader.load_threaded_get(path) as PackedScene
				if packed != null:
					_build()
		if task >= 0:
			if not WorkerThreadPool.is_task_completed(task):
				return false
			WorkerThreadPool.wait_for_task_completion(task)
			task = -1
		return not loading

	func succeeded() -> bool:
		return packed != null and (only_load or grid != null)

	func _build() -> void:
		if not only_load:
			task = WorkerThreadPool.add_task(TMapNeighbors._prepare.bind(self))

	func free_layers() -> void:
		for layer: TileMapLayer in layers:
			layer.free()
		layers.clear()

	func release() -> void:
		free_layers()
		if instance != null:
			instance.free()
			instance = null


static var _scenes: Dictionary[String, PackedScene] = {}
static var _grids: Dictionary[String, TMapGrid] = {}
static var _abandoned: Array[RefCounted] = []
static var _worker_lock: Mutex = Mutex.new()

var map: TesseraMap
var stream: TMapStream
var edges: TMapEdges = TMapEdges.new()
var spans: Array[Span]:
	get:
		return edges.spans

var _jobs: Array[Job] = []
var _own: Job


static func cached_grid(path: String) -> TMapGrid:
	return _grids.get(path)


static func forget_all() -> void:
	_scenes.clear()
	_grids.clear()


func setup(p_map: TesseraMap) -> void:
	map = p_map
	name = "Neighbors"
	stream = TMapStream.of(map.get_tree())
	var own: String = map.scene_path()
	if not stream.has_view(own):
		var own_layers: Array[TileMapLayer] = TMapStream.cut(map)
		TWaterView.attach(own_layers, map.grid, map, own)
		stream.adopt(own, own_layers, Vector2i.ZERO, map.get_tile_size(), true)
	elif TWaterView.of(own) != null:
		TWaterView.of(own).map = map
	var keep: Dictionary[String, bool] = {own: true}
	for c: TMapConnection in map.get_properties().connections:
		if c == null or c.map.is_empty() or not ResourceLoader.exists(c.map):
			continue
		keep[c.map] = true
		var job: Job = Job.new()
		job.path = c.map
		job.connection = c
		job.packed = _scenes.get(c.map)
		job.grid = _grids.get(c.map)
		if job.packed != null and job.grid != null and stream.has_view(c.map):
			_attach(job)
		else:
			job.start()
			_jobs.append(job)
	stream.keep_only(keep)
	_prune(keep)
	_grids[own] = map.grid
	if not _scenes.has(own) and ResourceLoader.exists(own):
		_own = Job.new()
		_own.path = own
		_own.only_load = true
		_own.start()
	set_process(not _jobs.is_empty() or _own != null)


func is_ready() -> bool:
	return _jobs.is_empty()


func span_at(cell: Vector2i) -> Span:
	return edges.span_at(cell)


## Never waits for a worker here: a scene loading on a worker may need the main thread, so waiting
## would freeze. Unfinished work is handed to `collect_abandoned`, which frees it once it is done.
func _exit_tree() -> void:
	for s: Span in spans:
		_abandoned.append(s)
	if _own != null:
		_abandoned.append(_own)
		_own = null
	_abandoned.append_array(_jobs)
	_jobs.clear()
	collect_abandoned()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not _abandoned.is_empty() and not tree.process_frame.is_connected(collect_abandoned):
		tree.process_frame.connect(collect_abandoned)


## Whether no background work of maps that already left is pending (for a clean exit).
static func is_idle() -> bool:
	return _abandoned.is_empty()


static func collect_abandoned() -> void:
	for item: RefCounted in _abandoned.duplicate():
		if item is Span and (item as Span).poll():
			(item as Span).release()
			_abandoned.erase(item)
		elif item is Job and (item as Job).poll():
			(item as Job).release()
			_abandoned.erase(item)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if _abandoned.is_empty() and tree.process_frame.is_connected(collect_abandoned):
		tree.process_frame.disconnect(collect_abandoned)


static func _prune(keep: Dictionary[String, bool]) -> void:
	for path: String in _scenes.keys():
		if not keep.has(path):
			_scenes.erase(path)
	for path: String in _grids.keys():
		if not keep.has(path):
			_grids.erase(path)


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
	job.instance = job.packed.instantiate() as TesseraMap
	if job.instance != null:
		if job.grid == null:
			job.grid = job.instance.build_grid()
		job.layers = TMapStream.cut(job.instance)
	_worker_lock.unlock()


func _process(_delta: float) -> void:
	if _own != null and _own.poll():
		if _own.succeeded():
			_scenes[_own.path] = _own.packed
		_own = null
	for job: Job in _jobs:
		if not job.poll():
			continue
		_jobs.erase(job)
		if job.succeeded():
			_scenes[job.path] = job.packed
			_grids[job.path] = job.grid
			_attach(job)
		else:
			job.release()
		break
	set_process(not _jobs.is_empty() or _own != null)


func _attach(job: Job) -> void:
	var s: Span = TMapEdges.make_span(map.grid.rect, job.connection, job.grid)
	s.packed = job.packed
	spans.append(s)
	if stream.has_view(job.path):
		stream.place(job.path, s.origin, map.get_tile_size())
		job.free_layers()
	else:
		TWaterView.attach(job.layers, job.grid, null, job.path)
		stream.adopt(job.path, job.layers, s.origin, map.get_tile_size(), false)
		job.layers = []
	s.instance = job.instance
	job.instance = null
	if s.instance == null:
		s.task = WorkerThreadPool.add_task(_ready_instance.bind(s))
	map.clear_decoration(s.rect)
	changed.emit()
