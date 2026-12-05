class_name TGameState
extends TSaveSection
## Progress every Tessera game keeps: story flags, variables, texts, flags that reset each time a
## map starts, play time and where the player stands. Get it with [method TSave.state]. A flag,
## variable or text the save never set reads as its default in `TGameFlags` (off, 0, empty when it
## is not defined there); every change is reported through `TGameFlags.events()`.

const ID: StringName = &"tessera.state"
const PLAYTIME_MAX_MS: int = ((999 * 60 + 59) * 60 + 59) * 1000
## The key of the variables a save preview reads (`show_in_summary`) in `summary()`.
const SUMMARY_VARS: String = "vars"

## Variables written in every save's summary, so a preview reads them without loading the save
## (a module's player gender). Static: modules add theirs from their `tessera_boot.gd`.
static var _summary_vars: Array[StringName] = []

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
var _texts: Dictionary[StringName, String] = {}
var _playtime_ms: int = 0
var _clock_ms: int = 0


func _init() -> void:
	id = ID
	_clock_ms = Time.get_ticks_msec()


func reset() -> void:
	_clear()
	TGameFlags.notify_reloaded()


func _clear() -> void:
	_flags.clear()
	_map_flags.clear()
	_vars.clear()
	_texts.clear()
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
	if _flags.has(flag_name):
		return _flags[flag_name]
	return TGameFlags.default_flag(flag_name)


## Turns a flag on or off. Off is stored only when the flag is on by default.
func set_flag(flag_name: StringName, on: bool = true) -> void:
	var before: bool = flag(flag_name)
	if on:
		_flags[flag_name] = true
	elif TGameFlags.default_flag(flag_name):
		_flags[flag_name] = false
	else:
		_flags.erase(flag_name)
	if before != on:
		TGameFlags.notify_changed(flag_name, on)


## Whether the save holds a value of its own for the flag (on, or off over a default that is on).
func has_flag(flag_name: StringName) -> bool:
	return _flags.has(flag_name)


## Forgets the flag's value, so it reads as its default.
func forget_flag(flag_name: StringName) -> void:
	var before: bool = flag(flag_name)
	_flags.erase(flag_name)
	if flag(flag_name) != before:
		TGameFlags.notify_changed(flag_name, not before)


## The flags that are on in the save.
func flag_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for flag_name: StringName in _flags:
		if _flags[flag_name]:
			out.append(flag_name)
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
	if _vars.has(var_name):
		return _vars[var_name]
	return TGameFlags.default_number(var_name, default)


## Sets a variable. 0 is stored only when the variable's default is not 0.
func set_var(var_name: StringName, value: int) -> void:
	var before: int = get_var(var_name)
	if value == 0 and TGameFlags.default_number(var_name, 0) == 0:
		_vars.erase(var_name)
	else:
		_vars[var_name] = value
	if before != value:
		TGameFlags.notify_changed(var_name, value)


func has_var(var_name: StringName) -> bool:
	return _vars.has(var_name)


## Forgets the variable's value, so it reads as its default.
func forget_var(var_name: StringName) -> void:
	var before: int = get_var(var_name)
	_vars.erase(var_name)
	var after: int = get_var(var_name)
	if after != before:
		TGameFlags.notify_changed(var_name, after)


func var_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_vars.keys())
	return out


func get_text(text_name: StringName, default: String = "") -> String:
	if _texts.has(text_name):
		return _texts[text_name]
	return TGameFlags.default_text(text_name, default)


## Sets a text. An empty text is stored only when the text's default is not empty.
func set_text(text_name: StringName, value: String) -> void:
	var before: String = get_text(text_name)
	if value.is_empty() and TGameFlags.default_text(text_name, "").is_empty():
		_texts.erase(text_name)
	else:
		_texts[text_name] = value
	if before != value:
		TGameFlags.notify_changed(text_name, value)


func has_text(text_name: StringName) -> bool:
	return _texts.has(text_name)


## Forgets the text, so it reads as its default.
func forget_text(text_name: StringName) -> void:
	var before: String = get_text(text_name)
	_texts.erase(text_name)
	var after: String = get_text(text_name)
	if after != before:
		TGameFlags.notify_changed(text_name, after)


func text_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_texts.keys())
	return out


func playtime_ms() -> int:
	return mini(_playtime_ms + Time.get_ticks_msec() - _clock_ms, PLAYTIME_MAX_MS)


func set_playtime_ms(ms: int) -> void:
	_playtime_ms = clampi(ms, 0, PLAYTIME_MAX_MS)
	_clock_ms = Time.get_ticks_msec()


func write() -> Dictionary:
	var flags: PackedStringArray = PackedStringArray()
	var flags_off: PackedStringArray = PackedStringArray()
	for flag_name: StringName in _flags:
		if _flags[flag_name]:
			flags.append(String(flag_name))
		else:
			flags_off.append(String(flag_name))
	var vars: Dictionary = {}
	for var_name: StringName in _vars:
		vars[String(var_name)] = _vars[var_name]
	var texts: Dictionary = {}
	for text_name: StringName in _texts:
		texts[String(text_name)] = _texts[text_name]
	return {
		"flags": flags,
		"flags_off": flags_off,
		"vars": vars,
		"texts": texts,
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
	_clear()
	_read_flags(data.get("flags_off"), false)
	_read_flags(data.get("flags"), true)
	var vars: Variant = data.get("vars")
	if vars is Dictionary:
		for var_name: Variant in vars:
			var value: Variant = vars[var_name]
			if (var_name is String or var_name is StringName) and value is int:
				_vars[StringName(var_name)] = value
	var texts: Variant = data.get("texts")
	if texts is Dictionary:
		for text_name: Variant in texts:
			var said: Variant = texts[text_name]
			if (text_name is String or text_name is StringName) and said is String:
				_texts[StringName(text_name)] = said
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
	TGameFlags.notify_reloaded()


func _read_flags(names: Variant, on: bool) -> void:
	if not (names is PackedStringArray or names is Array):
		return
	for flag_name: Variant in names:
		if flag_name is String or flag_name is StringName:
			_flags[StringName(flag_name)] = on


func summary() -> Dictionary:
	var shown: Dictionary = {}
	for var_name: StringName in _summary_vars:
		shown[String(var_name)] = get_var(var_name)
	return {"playtime_ms": playtime_ms(), "map": map_path, "name": player_name, "sheet": player_sheet, "place": place_key,
		SUMMARY_VARS: shown}


## Writes the variable `var_name` in every save's summary from now on (`summary_var` reads it).
static func show_in_summary(var_name: StringName) -> void:
	if not _summary_vars.has(var_name):
		_summary_vars.append(var_name)


## The variable `var_name` from a save summary (`summary()`), `default` when the save did not write
## it (made before it was shown).
static func summary_var(state_summary: Dictionary, var_name: StringName, default: int = 0) -> int:
	var shown: Variant = state_summary.get(SUMMARY_VARS)
	if not shown is Dictionary or not (shown as Dictionary).has(String(var_name)):
		return default
	var value: Variant = (shown as Dictionary)[String(var_name)]
	return int(value) if value is int or value is float else default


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
