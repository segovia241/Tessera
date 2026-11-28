class_name TScript
extends RefCounted
## Event scripts (.pks, the Poryscript language) for the rest of the game. Static, no autoload.
## `load_program(path)` compiles a file once; `run(map, path, label, target)` runs a script on a
## map. Commands live in a registry: `register(name, handler)` adds or replaces one, so modules
## bring `giveitem`, `givemon` or battles without the runtime knowing them. A handler is
## `func(ctx: TScriptContext, args: PackedStringArray) -> Variant` and returns null (go on), a
## Callable that returns true when the script may go on (wait), or `TScriptContext.STOP`.
## Flags and variables are the save's (`TSave.state()`): FLAG_* and VAR_* are saved, FLAG_TEMP_*
## and VAR_TEMP_* last until the map changes, VAR_RESULT, VAR_0x8000-VAR_0x8015, VAR_FACING and
## VAR_LAST_TALKED live in memory.

const CONSTANTS_PATH: String = "res://addons/tessera_runtime/script/config/constants.json"
const MOVEMENTS_PATH: String = "res://addons/tessera_runtime/script/config/movements.json"
const TRAINER_PREFIX: String = "trainer:"
const TEMP_FLAG_PREFIX: String = "FLAG_TEMP_"
const TEMP_VAR_PREFIX: String = "VAR_TEMP_"
const RESULT: String = "VAR_RESULT"
const PLAYER_ID: int = 255
const AUDIO_EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3", "tres"]

## Map scenes by script name (MAP_X). Others are looked up in `map_dirs` ("MAP_ROUTE_1" is
## route_1.tscn).
static var maps: Dictionary[String, String] = {}
static var map_dirs: PackedStringArray = PackedStringArray(["res://maps"])
## Sound effects by script name (SE_X). Others are looked up in `sound_dirs` ("SE_DOOR" is door.ogg).
static var sounds: Dictionary[String, String] = {}
static var sound_dirs: PackedStringArray = PackedStringArray(["res://audio/sfx", "res://assets/audio/sfx"])
## Music by script name (MUS_X). Others are looked up in `music_dirs`.
static var music: Dictionary[String, String] = {}
static var music_dirs: PackedStringArray = PackedStringArray(["res://audio/music", "res://assets/audio/music"])
## Fanfares by script name. Others are looked up in `fanfare_dirs`.
static var fanfares: Dictionary[String, String] = {}
static var fanfare_dirs: PackedStringArray = PackedStringArray(["res://audio/me", "res://assets/audio/me"])
## Source of `random`. Seed it for repeatable tests.
static var rng: RandomNumberGenerator = RandomNumberGenerator.new()

static var _commands: Dictionary[String, Callable] = {}
static var _stubs: Dictionary[String, bool] = {}
static var _specials: Dictionary[String, Callable] = {}
static var _constants: Dictionary[String, int] = {}
static var _movement_names: Dictionary[String, bool] = {}
static var _programs: Dictionary[String, TPksProgram] = {}
static var _temp_vars: Dictionary[String, int] = {}
static var _memory_vars: Dictionary[String, int] = {}
static var _var_getters: Dictionary[String, Callable] = {}
static var _var_setters: Dictionary[String, Callable] = {}
static var _loaded: bool = false
static var _token_pattern: RegEx = null


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var constants: Dictionary = _read_json(CONSTANTS_PATH)
	for key: Variant in constants:
		_constants[str(key)] = int(constants[key])
	for key: Variant in _read_json(MOVEMENTS_PATH):
		_movement_names[str(key)] = true
	TScriptCommands.register_all()
	TScriptStubs.register_all()


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


## Adds a command, or replaces the one with that name (a stub, or the runtime's own).
static func register(p_command: String, handler: Callable) -> void:
	ensure()
	_commands[p_command] = handler
	_stubs.erase(p_command)


static func unregister(p_command: String) -> void:
	_commands.erase(p_command)
	_stubs.erase(p_command)


## Registers a command that only reports it is not available, until a system replaces it.
static func register_stub(p_command: String) -> void:
	_commands[p_command] = TScriptStubs.not_available.bind(p_command)
	_stubs[p_command] = true


static func has_command(p_command: String) -> bool:
	ensure()
	return _commands.has(p_command)


static func is_stub(p_command: String) -> bool:
	ensure()
	return _stubs.has(p_command)


static func command(command_name: String) -> Callable:
	ensure()
	return _commands.get(command_name, Callable())


static func command_names() -> PackedStringArray:
	ensure()
	var out: PackedStringArray = PackedStringArray(_commands.keys())
	out.sort()
	return out


static func stub_names() -> PackedStringArray:
	ensure()
	var out: PackedStringArray = PackedStringArray(_stubs.keys())
	out.sort()
	return out


## `special(Name)` and `specialvar(VAR, Name)`: `handler` is `func(ctx: TScriptContext) -> Variant`;
## what it returns goes to the variable of `specialvar` (a Callable makes the script wait).
static func register_special(p_special: String, handler: Callable) -> void:
	ensure()
	_specials[p_special] = handler


static func unregister_special(p_special: String) -> void:
	_specials.erase(p_special)


static func special(special_name: String) -> Callable:
	ensure()
	return _specials.get(special_name, Callable())


static func special_names() -> PackedStringArray:
	ensure()
	var out: PackedStringArray = PackedStringArray(_specials.keys())
	out.sort()
	return out


static func register_constant(constant_name: String, p_value: int) -> void:
	ensure()
	_constants[constant_name] = p_value


static func has_constant(constant_name: String) -> bool:
	ensure()
	return _constants.has(constant_name)


static func constant(constant_name: String, default_value: int = 0) -> int:
	ensure()
	return _constants.get(constant_name, default_value)


## Makes a variable read and written through code instead of the save (`getter() -> int`,
## `setter(value: int)`).
static func register_var(var_name: String, getter: Callable, setter: Callable) -> void:
	_var_getters[var_name] = getter
	_var_setters[var_name] = setter


static func unregister_var(var_name: String) -> void:
	_var_getters.erase(var_name)
	_var_setters.erase(var_name)


static func is_movement_name(movement: String) -> bool:
	ensure()
	return _movement_names.has(movement)


## The compiled program of a .pks file (compiled once). A file that is missing or does not compile
## gives a program with `error` set, which is also reported.
static func load_program(path: String, reload: bool = false) -> TPksProgram:
	ensure()
	if not reload and _programs.has(path):
		return _programs[path]
	var program: TPksProgram = null
	if not FileAccess.file_exists(path):
		program = TPksProgram.new()
		program.path = path
		program.error = "%s: file not found" % path
	else:
		program = TPksProgram.from_source(FileAccess.get_file_as_string(path), path)
	if not program.error.is_empty():
		push_error("TScript: " + program.error)
	_programs[path] = program
	return program


## Compiles `source` and keeps it as the program of `path` (a name, not a file): scripts that
## modules build in code for map events, run like any other (`"<path>:<label>"`).
static func register_program(path: String, source: String) -> TPksProgram:
	ensure()
	var program: TPksProgram = TPksProgram.from_source(source, path)
	if not program.error.is_empty():
		push_error("TScript: " + program.error)
	_programs[path] = program
	return program


static func clear_cache() -> void:
	_programs.clear()


## Runs the script `label` of the file `path` on `map`. `target` is the character talked to
## (`lock`, `faceplayer`). Null when the file does not compile or has no such label.
static func run(map: TesseraMap, path: String, label: String, target: TesseraActor = null) -> TScriptContext:
	var runner: TesseraMapScripts = TesseraMapScripts.of(map, true)
	if runner == null:
		return null
	return runner.run_file(path, label, target)


static func value(argument: String) -> int:
	ensure()
	var s: String = argument.strip_edges()
	if s.is_empty():
		return 0
	if is_var_name(s):
		return get_var(s)
	return _evaluate(s)


## Like `value`, but a variable name is not read as a variable (`setvar`, `compare_var_to_value`).
static func raw_value(argument: String) -> int:
	ensure()
	return _evaluate(argument.strip_edges())


static func _evaluate(s: String) -> int:
	if s.is_empty():
		return 0
	if s.is_valid_int():
		return s.to_int()
	if s.begins_with("0x") or s.begins_with("0X"):
		if s.substr(2).is_valid_hex_number():
			return s.substr(2).hex_to_int()
	if s.begins_with("-0x") and s.substr(3).is_valid_hex_number():
		return -s.substr(3).hex_to_int()
	if _constants.has(s):
		return _constants[s]
	if s == "TRUE" or s == "true":
		return 1
	if s == "FALSE" or s == "false":
		return 0
	if s.is_valid_ascii_identifier():
		push_warning("TScript: unknown constant '%s' (it counts as 0; TScript.register_constant)" % s)
		return 0
	if _token_pattern == null:
		_token_pattern = RegEx.create_from_string("[A-Za-z_][A-Za-z0-9_]*|0[xX][0-9a-fA-F]+|\\d+|<<|>>|[-+*/%&|^~()]")
	var source: String = ""
	for found: RegExMatch in _token_pattern.search_all(s):
		var token: String = found.get_string()
		if token.is_valid_int() or token.begins_with("0x") or token.begins_with("0X"):
			source += str(_evaluate(token))
		elif token.is_valid_ascii_identifier():
			source += str(value(token))
		else:
			source += token
		source += " "
	var expression: Expression = Expression.new()
	if source.is_empty() or expression.parse(source) != OK:
		push_warning("TScript: cannot read the value '%s'" % s)
		return 0
	var result: Variant = expression.execute([], null, false)
	if expression.has_execute_failed() or not (result is int or result is float or result is bool):
		push_warning("TScript: cannot read the value '%s'" % s)
		return 0
	return int(result)


static func is_var_name(s: String) -> bool:
	if s.begins_with("VAR_"):
		return s.is_valid_ascii_identifier()
	if (s.begins_with("0x") or s.begins_with("0X")) and s.substr(2).is_valid_hex_number():
		var number: int = s.substr(2).hex_to_int()
		return (number >= 0x4000 and number <= 0x40FF) or (number >= 0x8000 and number <= 0x8015)
	return false


static func _var_key(var_name: String) -> String:
	if var_name.begins_with("0x") or var_name.begins_with("0X"):
		var number: int = var_name.substr(2).hex_to_int()
		if number == 0x800D:
			return RESULT
		return "VAR_0x%04X" % number
	return var_name


static func _is_memory_var(key: String) -> bool:
	return key == RESULT or key.begins_with("VAR_0x80") or key.begins_with("VAR_SPECIAL") \
		or key == "VAR_FACING" or key == "VAR_LAST_TALKED"


static func get_var(var_name: String) -> int:
	var key: String = _var_key(var_name)
	if _var_getters.has(key):
		return int(_var_getters[key].call())
	if key.begins_with(TEMP_VAR_PREFIX):
		return _temp_vars.get(key, 0)
	if _is_memory_var(key):
		return _memory_vars.get(key, 0)
	return TSave.state().get_var(StringName(key))


static func set_var(var_name: String, new_value: int) -> void:
	var key: String = _var_key(var_name)
	var stored: int = new_value & 0xFFFF
	if _var_setters.has(key):
		_var_setters[key].call(stored)
	elif key.begins_with(TEMP_VAR_PREFIX):
		_temp_vars[key] = stored
	elif _is_memory_var(key):
		_memory_vars[key] = stored
	else:
		TSave.state().set_var(StringName(key), stored)


static func get_flag(flag_name: String) -> bool:
	if flag_name.begins_with(TEMP_FLAG_PREFIX):
		return TSave.state().map_flag(StringName(flag_name))
	return TSave.state().flag(StringName(flag_name))


static func set_flag(flag_name: String, on: bool) -> void:
	if flag_name.is_empty():
		return
	if flag_name.begins_with(TEMP_FLAG_PREFIX):
		TSave.state().set_map_flag(StringName(flag_name), on)
	else:
		TSave.state().set_flag(StringName(flag_name), on)


## A text of the save (`setstringvar`), or its default in `TGameFlags`.
static func get_text(text_name: String) -> String:
	return TSave.state().get_text(StringName(text_name))


static func set_text(text_name: String, text: String) -> void:
	if not text_name.is_empty():
		TSave.state().set_text(StringName(text_name), text)


## Forgets the VAR_TEMP_* variables. The map scripts node does it when its map starts.
static func clear_temp() -> void:
	_temp_vars.clear()


static func clear_memory() -> void:
	_temp_vars.clear()
	_memory_vars.clear()


static func trainer_defeated(trainer: String) -> bool:
	return TSave.state().flag(StringName(TRAINER_PREFIX + trainer))


static func set_trainer_defeated(trainer: String, on: bool) -> void:
	TSave.state().set_flag(StringName(TRAINER_PREFIX + trainer), on)


static func format_text(text: String) -> String:
	return TMessage.format(text)


static func set_string_var(var_name: String, text: String) -> void:
	TMessage.set_text_var(var_name, text)


## The scene of MAP_X, of a name in `maps` or of a res:// path; empty when there is none.
static func map_scene_path(argument: String) -> String:
	return _named_file(argument, PackedStringArray(["MAP_"]), maps, map_dirs, PackedStringArray(["tscn"]))


static func sound_stream(argument: String) -> AudioStream:
	return _stream(_named_file(argument, PackedStringArray(["SE_"]), sounds, sound_dirs, AUDIO_EXTENSIONS))


static func music_stream(argument: String) -> AudioStream:
	return _stream(_named_file(argument, PackedStringArray(["MUS_", "SEQ_BGM_"]), music, music_dirs, AUDIO_EXTENSIONS))


static func fanfare_stream(argument: String) -> AudioStream:
	return _stream(_named_file(argument, PackedStringArray(["MUS_", "SEQ_ME_", "ME_"]), fanfares, fanfare_dirs, AUDIO_EXTENSIONS))


static func _stream(path: String) -> AudioStream:
	return load(path) as AudioStream if not path.is_empty() else null


static func _named_file(argument: String, prefixes: PackedStringArray, table: Dictionary[String, String],
		dirs: PackedStringArray, extensions: PackedStringArray) -> String:
	var name: String = TPksProgram.unquote(argument)
	if name.begins_with("res://"):
		return name if ResourceLoader.exists(name) else ""
	if table.has(name):
		return table[name]
	for prefix: String in prefixes:
		if name.begins_with(prefix):
			name = name.substr(prefix.length())
			break
	name = name.to_lower()
	for dir: String in dirs:
		for extension: String in extensions:
			var path: String = "%s/%s.%s" % [dir, name, extension]
			if ResourceLoader.exists(path):
				return path
	return ""
