class_name TGameState
extends TSaveSection
## Progress every Tessera game keeps: story flags, variables, flags that reset each time a map
## starts, play time and where the player stands. Get it with [method TSave.state].

const ID: StringName = &"tessera.state"
const PLAYTIME_MAX_MS: int = ((999 * 60 + 59) * 60 + 59) * 1000

var map_path: String = ""
var cell: Vector2i = Vector2i.ZERO
var facing: int = TDir.DOWN
var elevation: int = -1
var swimming: bool = false
var player_name: String = ""
var player_sheet: String = ""
var place_key: String = ""
var from_save: bool = false

var _flags: Dictionary[StringName, bool] = {}
var _map_flags: Dictionary[StringName, bool] = {}
var _vars: Dictionary[StringName, int] = {}
var _playtime_ms: int = 0
var _clock_ms: int = 0


func _init() -> void:
	id = ID
	_clock_ms = Time.get_ticks_msec()


func reset() -> void:
	_flags.clear()
	_map_flags.clear()
	_vars.clear()
	map_path = ""
	cell = Vector2i.ZERO
	facing = TDir.DOWN
	elevation = -1
	swimming = false
	player_name = ""
	player_sheet = ""
	place_key = ""
	from_save = false
	set_playtime_ms(0)


func flag(flag_name: StringName) -> bool:
	return _flags.has(flag_name)


func set_flag(flag_name: StringName, on: bool = true) -> void:
	if on:
		_flags[flag_name] = true
	else:
		_flags.erase(flag_name)


func flag_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_flags.keys())
	return out


func map_flag(flag_name: StringName) -> bool:
	return _map_flags.has(flag_name)


func set_map_flag(flag_name: StringName, on: bool = true) -> void:
	if on:
		_map_flags[flag_name] = true
	else:
		_map_flags.erase(flag_name)


func clear_map_flags() -> void:
	_map_flags.clear()


func get_var(var_name: StringName, default: int = 0) -> int:
	return _vars.get(var_name, default)


func set_var(var_name: StringName, value: int) -> void:
	if value == 0:
		_vars.erase(var_name)
	else:
		_vars[var_name] = value


func var_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_vars.keys())
	return out


func playtime_ms() -> int:
	return mini(_playtime_ms + Time.get_ticks_msec() - _clock_ms, PLAYTIME_MAX_MS)


func set_playtime_ms(ms: int) -> void:
	_playtime_ms = clampi(ms, 0, PLAYTIME_MAX_MS)
	_clock_ms = Time.get_ticks_msec()


func write() -> Dictionary:
	var flags: PackedStringArray = PackedStringArray()
	for flag_name: StringName in _flags:
		flags.append(String(flag_name))
	var vars: Dictionary = {}
	for var_name: StringName in _vars:
		vars[String(var_name)] = _vars[var_name]
	return {
		"flags": flags,
		"vars": vars,
		"playtime_ms": playtime_ms(),
		"map": map_path,
		"cell": cell,
		"facing": facing,
		"elevation": elevation,
		"swimming": swimming,
		"name": player_name,
		"sheet": player_sheet,
		"place": place_key,
	}


func read(data: Dictionary) -> void:
	reset()
	var flags: Variant = data.get("flags")
	if flags is PackedStringArray or flags is Array:
		for flag_name: Variant in flags:
			if flag_name is String or flag_name is StringName:
				_flags[StringName(flag_name)] = true
	var vars: Variant = data.get("vars")
	if vars is Dictionary:
		for var_name: Variant in vars:
			var value: Variant = vars[var_name]
			if (var_name is String or var_name is StringName) and value is int:
				set_var(StringName(var_name), value)
	var played: Variant = data.get("playtime_ms")
	set_playtime_ms(played if played is int else 0)
	var path: Variant = data.get("map")
	map_path = path if path is String else ""
	var saved_cell: Variant = data.get("cell")
	cell = saved_cell if saved_cell is Vector2i else Vector2i.ZERO
	var saved_facing: Variant = data.get("facing")
	facing = saved_facing if saved_facing is int and TDir.is_valid(saved_facing) else TDir.DOWN
	var saved_elevation: Variant = data.get("elevation")
	elevation = clampi(saved_elevation, -1, 15) if saved_elevation is int else -1
	var saved_swimming: Variant = data.get("swimming")
	swimming = saved_swimming if saved_swimming is bool else false
	var saved_name: Variant = data.get("name")
	player_name = saved_name if saved_name is String else ""
	var saved_sheet: Variant = data.get("sheet")
	player_sheet = saved_sheet if saved_sheet is String else ""
	var saved_place: Variant = data.get("place")
	place_key = saved_place if saved_place is String else ""
	from_save = true


func summary() -> Dictionary:
	return {"playtime_ms": playtime_ms(), "map": map_path, "name": player_name, "sheet": player_sheet, "place": place_key}


## Records what a save preview shows of where the player is: the place name of `map` and the
## character sheet of `player` (the map's first player by default).
func capture_preview(map: TesseraMap, player: TesseraPlayer = null) -> void:
	if map == null:
		return
	place_key = String(map.get_properties().place_name_key)
	if player == null:
		var players: Array[TesseraPlayer] = map.get_players()
		player = players[0] if not players.is_empty() else null
	if player != null and player.sheet != null and not player.sheet.resource_path.is_empty():
		player_sheet = player.sheet.resource_path
