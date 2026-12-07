class_name TBehavior
extends RefCounted
## Registry of tile behaviors. A behavior is an id with a name and a set of rule flags. Built-in
## behaviors cover generic grid RPG rules; modules register their own ids (from CUSTOM_START up).
## Unknown ids act as normal tiles.

const NORMAL: int = 0
const TALL_GRASS: int = 1
const WATER: int = 2
const NO_RUN: int = 3
const ICE: int = 4
const LEDGE_DOWN: int = 5
const LEDGE_UP: int = 6
const LEDGE_LEFT: int = 7
const LEDGE_RIGHT: int = 8
const WALL_DOWN: int = 9
const WALL_UP: int = 10
const WALL_LEFT: int = 11
const WALL_RIGHT: int = 12
const WALL_UP_LEFT: int = 13
const WALL_UP_RIGHT: int = 14
const WALL_DOWN_LEFT: int = 15
const WALL_DOWN_RIGHT: int = 16
const FORCE_DOWN: int = 17
const FORCE_UP: int = 18
const FORCE_LEFT: int = 19
const FORCE_RIGHT: int = 20
const COUNTER: int = 21
## Water at the edge of the water: surfed as water, drawn as an edge (`TWaterView`: only the pixels
## that look like water move).
const WATER_EDGE: int = 22
## Land the water laps at (a beach, a bank): walked as normal ground, its water pixels drawn as an
## edge of the water.
const SHORE: int = 23
## Lava: drawn as a moving surface in place of its tiles (`TWaterView`). It sets no rule: block it
## with the collision.
const LAVA: int = 24
## Lava drawn as an edge of the lava (rocks or a bank in its tile).
const LAVA_EDGE: int = 25
## A waterfall: water a swimmer is carried down (a force down), climbed only with
## [method TFieldObstacles.climb]. Drawn by its own tiles, not by the water's surface.
const WATERFALL: int = 26
## Dry tall grass (a desert's or a crag's): tall grass for every rule (wild Pokémon, hiding in it),
## with its own step effect.
const DRY_GRASS: int = 27
## Sand that keeps footprints: no rule, only its step effect.
const SAND: int = 28
## Deep snow: characters sink in it, walk slower and leave footprints (`TSoftGrounds`).
const DEEP_SNOW: int = 29
## Mud of a swamp: characters sink a little, walk slower and splash at each step (`TSoftGrounds`).
const MUD: int = 30
## Deep sand: characters sink to the ankles and leave footprints (`TSoftGrounds`).
const DEEP_SAND: int = 31
const CUSTOM_START: int = 64
const MAX_ID: int = 65535

const F_GRASS: int = 1
const F_WATER: int = 2
const F_NO_RUN: int = 4
const F_SLIDE: int = 8
const F_LEDGE: int = 16
const F_WALL_DOWN: int = 32
const F_WALL_UP: int = 64
const F_WALL_LEFT: int = 128
const F_WALL_RIGHT: int = 256
const F_FORCE: int = 512
const F_COUNTER: int = 1024
## The cell is an edge of the water for how the water is drawn.
const F_SHORE: int = 2048
const F_LAVA: int = 32768
## Soft ground characters sink into (deep snow, mud, deep sand): how deep, how slow and what it leaves
## behind come from `TSoftGrounds`.
const F_SINK: int = 1 << 16
const F_DIR_SHIFT: int = 12
const F_DIR_MASK: int = 7 << 12
const F_CUSTOM_START: int = 1 << 17

static var _flags: PackedInt32Array = PackedInt32Array()
static var _names: Dictionary[int, String] = {}
static var _ids: Dictionary[String, int] = {}


static func register(id: int, name: String, rule_flags: int = 0) -> void:
	if id < 0 or id > MAX_ID:
		push_error("TBehavior: id out of range: %d" % id)
		return
	_ensure_builtin()
	_put(id, name, rule_flags)


static func is_registered(id: int) -> bool:
	_ensure_builtin()
	return _names.has(id)


static func ids() -> PackedInt32Array:
	_ensure_builtin()
	var out: PackedInt32Array = PackedInt32Array()
	for id: int in _names:
		out.append(id)
	out.sort()
	return out


static func flags(id: int) -> int:
	if _flags.is_empty():
		_ensure_builtin()
	if id < 0 or id >= _flags.size():
		return 0
	return _flags[id]


static func id_of(name: String) -> int:
	_ensure_builtin()
	return _ids.get(name.strip_edges().to_lower(), NORMAL)


static func name_of(id: int) -> String:
	_ensure_builtin()
	return _names.get(id, "")


static func from_value(value: Variant) -> int:
	match typeof(value):
		TYPE_INT:
			return clampi(value, 0, MAX_ID)
		TYPE_FLOAT:
			return clampi(int(value), 0, MAX_ID)
		TYPE_STRING, TYPE_STRING_NAME:
			var text: String = str(value).strip_edges()
			if text.is_empty():
				return NORMAL
			if text.is_valid_int():
				return clampi(text.to_int(), 0, MAX_ID)
			return id_of(text)
	return NORMAL


static func dir_of(id: int) -> int:
	return (flags(id) & F_DIR_MASK) >> F_DIR_SHIFT


static func ledge_dir(id: int) -> int:
	var f: int = flags(id)
	return (f & F_DIR_MASK) >> F_DIR_SHIFT if f & F_LEDGE else TDir.NONE


static func force_dir(id: int) -> int:
	var f: int = flags(id)
	return (f & F_DIR_MASK) >> F_DIR_SHIFT if f & F_FORCE else TDir.NONE


static func wall_flag(dir: int) -> int:
	return F_WALL_DOWN << (dir - 1) if TDir.is_valid(dir) else 0


static func blocks_exit(id: int, dir: int) -> bool:
	return (flags(id) & wall_flag(dir)) != 0


static func blocks_enter(id: int, dir: int) -> bool:
	return (flags(id) & wall_flag(TDir.opposite(dir))) != 0


static func _ensure_builtin() -> void:
	if not _flags.is_empty():
		return
	_flags.resize(CUSTOM_START)
	_put(NORMAL, "normal", 0)
	_put(TALL_GRASS, "tall_grass", F_GRASS)
	_put(WATER, "water", F_WATER)
	_put(NO_RUN, "no_run", F_NO_RUN)
	_put(ICE, "ice", F_SLIDE)
	var dir_names: PackedStringArray = ["", "down", "up", "left", "right"]
	for dir: int in range(TDir.DOWN, TDir.RIGHT + 1):
		_put(LEDGE_DOWN + dir - 1, "ledge_" + dir_names[dir], F_LEDGE | (dir << F_DIR_SHIFT))
		_put(WALL_DOWN + dir - 1, "wall_" + dir_names[dir], wall_flag(dir))
		_put(FORCE_DOWN + dir - 1, "force_" + dir_names[dir], F_FORCE | (dir << F_DIR_SHIFT))
	_put(WALL_UP_LEFT, "wall_up_left", F_WALL_UP | F_WALL_LEFT)
	_put(WALL_UP_RIGHT, "wall_up_right", F_WALL_UP | F_WALL_RIGHT)
	_put(WALL_DOWN_LEFT, "wall_down_left", F_WALL_DOWN | F_WALL_LEFT)
	_put(WALL_DOWN_RIGHT, "wall_down_right", F_WALL_DOWN | F_WALL_RIGHT)
	_put(COUNTER, "counter", F_COUNTER)
	_put(WATER_EDGE, "water_edge", F_WATER | F_SHORE)
	_put(SHORE, "shore", F_SHORE)
	_put(LAVA, "lava", F_LAVA)
	_put(LAVA_EDGE, "lava_edge", F_LAVA | F_SHORE)
	_put(WATERFALL, "waterfall", F_WATER | F_FORCE | (TDir.DOWN << F_DIR_SHIFT))
	_put(DRY_GRASS, "dry_grass", F_GRASS)
	_put(SAND, "sand", 0)
	_put(DEEP_SNOW, "deep_snow", F_SINK)
	_put(MUD, "mud", F_SINK)
	_put(DEEP_SAND, "deep_sand", F_SINK)


static func _put(id: int, name: String, rule_flags: int) -> void:
	if id >= _flags.size():
		_flags.resize(id + 1)
	var key: String = name.strip_edges().to_lower()
	if _names.has(id):
		_ids.erase(_names[id])
	_flags[id] = rule_flags
	_names[id] = key
	if not key.is_empty():
		_ids[key] = id
