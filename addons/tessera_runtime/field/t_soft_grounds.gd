class_name TSoftGrounds
extends Resource
## The soft grounds of a game (`TSoftGround`, one per behavior: `deep_snow`, `mud`, `deep_sand` and
## any other a game adds). The game's own list is `file` (`res://data/soft_grounds.tres`); without
## one, the runtime's `DEFAULT`. Read once, again when `file` changes or after `reload`.

## The runtime's list: deep snow, mud and deep sand with Black 2 / White 2's marks and ripple.
const DEFAULT: String = "res://addons/tessera_runtime/field/soft_ground/soft_grounds.tres"

## The game's list; tests point it elsewhere.
static var file: String = "res://data/soft_grounds.tres"

## The soft grounds, one per behavior.
@export var grounds: Array[TSoftGround] = []

static var _by_behavior: Dictionary[int, TSoftGround] = {}
static var _loaded_from: String = ""
static var _given: TSoftGrounds = null


## The path read: `file` when it exists, else `DEFAULT`.
static func path() -> String:
	return file if ResourceLoader.exists(file) else DEFAULT


## Uses `list` instead of the files until `reload` (null goes back to the files).
static func use(list: TSoftGrounds) -> void:
	_given = list
	_load()


## Reads the list again.
static func reload() -> void:
	_loaded_from = ""
	_load()


## The soft ground of a behavior id, or null.
static func for_behavior(id: int) -> TSoftGround:
	if _given == null and _loaded_from != file:
		_load()
	return _by_behavior.get(id)


## Rows of a character hidden on a cell with behavior `id` (0: none).
static func sink_depth(id: int) -> int:
	var ground: TSoftGround = for_behavior(id)
	return ground.sink_depth if ground != null else 0


## How fast characters walk on a cell with behavior `id` (1: as anywhere).
static func speed_factor(id: int) -> float:
	var ground: TSoftGround = for_behavior(id)
	return clampf(ground.speed_factor, 0.1, 1.0) if ground != null else 1.0


static func _load() -> void:
	_loaded_from = file
	_by_behavior.clear()
	var list: TSoftGrounds = _given
	if list == null:
		var at: String = path()
		list = load(at) as TSoftGrounds if ResourceLoader.exists(at) else null
	if list == null:
		return
	for ground: TSoftGround in list.grounds:
		if ground == null:
			continue
		var id: int = TBehavior.id_of(ground.behavior)
		if id != TBehavior.NORMAL:
			_by_behavior[id] = ground
