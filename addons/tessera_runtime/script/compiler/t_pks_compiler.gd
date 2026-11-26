class_name TPksCompiler
extends RefCounted
## Compiles .pks scripts (the Poryscript language, same syntax) into the pokeemerald script
## assembly Poryscript writes, text for text: TPksLexer, TPksParser, TPksEmitter.
## `compile(source, options)` returns {ok, output, error}. Options, as on the command line of
## Poryscript: `optimize` (true), `line_markers` (false; needs `path`), `path`, `command_config`,
## `font_config` (a TPksFontConfig or a path), `font_id`, `max_line_length`, `switches`.

const ADDON_DIR: String = "res://addons/tessera_runtime/script"
const COMMAND_CONFIG: String = ADDON_DIR + "/config/command_config.json"
const FONT_CONFIG: String = ADDON_DIR + "/config/font_config.json"

static var _default_command_config: Variant = null
static var _default_fonts: TPksFontConfig


static func default_command_config() -> Dictionary:
	if _default_command_config == null:
		_default_command_config = {}
		if FileAccess.file_exists(COMMAND_CONFIG):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(COMMAND_CONFIG))
			if d is Dictionary:
				_default_command_config = d
	return _default_command_config


static func default_fonts() -> TPksFontConfig:
	if _default_fonts == null:
		_default_fonts = TPksFontConfig.load_file(FONT_CONFIG)
	return _default_fonts


static func compile(source: String, options: Dictionary = {}) -> Dictionary:
	var fonts: Variant = options.get("font_config", null)
	if fonts is String:
		fonts = TPksFontConfig.load_file(fonts)
	elif fonts == null:
		fonts = default_fonts()
	var cc: Dictionary = options.get("command_config", default_command_config())
	var parser: TPksParser = TPksParser.new(TPksLexer.new(source), cc, fonts, String(options.get("font_id", "")),
		int(options.get("max_line_length", 0)), options.get("switches", {}))
	var program: TPksAst.Program = parser.parse_program()
	if program == null:
		return {"ok": false, "output": "", "error": parser.error}
	var emitter: TPksEmitter = TPksEmitter.new(program, bool(options.get("optimize", true)),
		bool(options.get("line_markers", false)), String(options.get("path", "")))
	var out: String = emitter.emit()
	if not emitter.error.is_empty():
		return {"ok": false, "output": "", "error": emitter.error}
	return {"ok": true, "output": out, "error": ""}
