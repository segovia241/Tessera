class_name TPksParser
extends RefCounted
## Parser of the .pks language (port of poryscript/parser/parser.go). Errors are kept in `error`
## as "line N: message", with the wording of Poryscript.

const TOP_LEVEL_TOKENS: Array = [TPksToken.SCRIPT, TPksToken.RAW, TPksToken.TEXT, TPksToken.MOVEMENT, TPksToken.MART,
	TPksToken.MAPSCRIPTS, TPksToken.CONST]
const TEXT_SUFFIXES: Dictionary = {"": "$", "ascii": "\\0", "braille": "$"}
const FORMAT_PARAMS: Array = ["fontId", "maxLineLength", "numLines", "cursorOverlapWidth"]

var error: String = ""

var _l: TPksLexer
var _cur: Dictionary
var _peek: Dictionary
var _peek2: Dictionary
var _peek3: Dictionary
var _peek4: Dictionary
var _autovars: Dictionary = {}
var _fonts: TPksFontConfig
var _default_font_id: String = ""
var _max_line_length: int = 0
var _switches: Dictionary = {}
var _constants: Dictionary = {}
var _inline_texts: Array = []
var _inline_texts_set: Dictionary = {}
var _inline_text_counts: Dictionary = {}
var _inline_movements: Array = []
var _inline_movements_set: Dictionary = {}
var _inline_movement_counts: Dictionary = {}
var _text_statements: Array = []
var _break_stack: Array = []
var _continue_stack: Array = []


func _init(lexer: TPksLexer, command_config: Dictionary = {}, fonts: TPksFontConfig = null,
		default_font_id: String = "", max_line_length: int = 0, switches: Dictionary = {}) -> void:
	_l = lexer
	_autovars = command_config.get("autovar_commands", {})
	_fonts = fonts
	_default_font_id = default_font_id
	_max_line_length = max_line_length
	_switches = switches
	_cur = {}
	for i: int in 5:
		_next_token()


func _fail(tok: Dictionary, message: String) -> Variant:
	if error.is_empty():
		error = "line %d: %s" % [int(tok.get("line", 0)), message]
	return null


func _next_token() -> void:
	_cur = _peek
	_peek = _peek2
	_peek2 = _peek3
	_peek3 = _peek4
	_peek4 = _l.next_token()


func _peek_is(t: String) -> bool:
	return _peek.get("type", "") == t


func _cur_is(t: String) -> bool:
	return _cur.get("type", "") == t


func _expect_peek(t: String) -> bool:
	if _peek_is(t):
		_next_token()
		return true
	return false


func _expect_peek_err(t: String) -> bool:
	if _expect_peek(t):
		return true
	_fail(_peek, "expected next token to be '%s', got '%s' instead" % [t, _peek["literal"]])
	return false


func _apply_text_replacements(text: String) -> String:
	if _fonts == null or not _fonts.loaded:
		return text
	return _fonts.apply_text_replacements(text)


func _try_replace_with_constant(value: String) -> String:
	return _constants.get(value, value)


func _format_text_terminator(text: String, str_type: String) -> String:
	if not TEXT_SUFFIXES.has(str_type):
		return text
	var suffix: String = TEXT_SUFFIXES[str_type]
	if not text.ends_with(suffix):
		text += suffix
	return text


static func _new_imp() -> Dictionary:
	return {"texts": [], "movements": []}


static func _imp_add(a: Dictionary, b: Variant) -> void:
	if b == null:
		return
	a["texts"].append_array(b["texts"])
	a["movements"].append_array(b["movements"])


func parse_program() -> TPksAst.Program:
	var program: TPksAst.Program = TPksAst.Program.new()
	while not _cur_is(TPksToken.EOF):
		var statement: Variant = _parse_top_level_statement()
		if not error.is_empty():
			return null
		if statement != null:
			program.top_level_statements.append(statement)
		_next_token()
	program.texts.append_array(_inline_texts)
	for ts: Variant in _text_statements:
		var t: TPksAst.Text = TPksAst.Text.new()
		t.value = ts.value
		t.string_type = ts.string_type
		t.name = ts.name
		t.is_global = ts.scope == TPksToken.GLOBAL
		t.token = ts.token
		program.texts.append(t)
	var names: Dictionary = {}
	for t: Variant in program.texts:
		if names.has(t.name):
			_fail(t.token, "duplicate text label '%s'. Choose a unique label that won't clash with the auto-generated text labels" % t.name)
			return null
		names[t.name] = true
	program.top_level_statements.append_array(_inline_movements)
	var movement_names: Dictionary = {}
	for stmt: Variant in program.top_level_statements:
		if stmt is TPksAst.MovementStatement:
			if movement_names.has(stmt.name):
				_fail(movement_names[stmt.name].token, "duplicate movement label '%s'. Choose a unique label that won't clash with the auto-generated movement labels" % stmt.name)
				return null
			movement_names[stmt.name] = stmt
	return program


func _parse_top_level_statement() -> Variant:
	match _cur["type"]:
		TPksToken.SCRIPT:
			var r: Variant = _parse_script_statement()
			if r == null:
				return null
			_add_implicit_data(r[1])
			return r[0]
		TPksToken.RAW:
			return _parse_raw_statement()
		TPksToken.TEXT:
			return _parse_text_statement()
		TPksToken.MOVEMENT:
			return _parse_movement_statement()
		TPksToken.MART:
			return _parse_mart_statement()
		TPksToken.MAPSCRIPTS:
			var r: Variant = _parse_mapscripts_statement()
			if r == null:
				return null
			_add_implicit_data(r[1])
			return r[0]
		TPksToken.CONST:
			_parse_constant()
			return null
	return _fail(_cur, "could not parse top-level statement for '%s'" % _cur["literal"])


func _add_implicit_data(imp: Variant) -> void:
	if imp == null:
		return
	for t: Variant in imp["texts"]:
		var key: Array = [t["text"]["literal"], t["string_type"]]
		var k: String = str(key)
		if _inline_texts_set.has(k):
			t["command"].args[t["arg_pos"]] = _inline_texts_set[k]
		else:
			var count: int = _inline_text_counts.get(t["script_name"], 0)
			var label: String = "%s_Text_%d" % [t["script_name"], count]
			t["command"].args[t["arg_pos"]] = label
			_inline_text_counts[t["script_name"]] = count + 1
			_inline_texts_set[k] = label
			var text: TPksAst.Text = TPksAst.Text.new()
			text.name = label
			text.value = t["text"]["literal"]
			text.token = t["text"]
			text.string_type = t["string_type"]
			text.is_global = false
			_inline_texts.append(text)
	for m: Variant in imp["movements"]:
		var key: String = ""
		for mv: Variant in m["movements"]:
			key += "%s:" % mv["literal"]
		if _inline_movements_set.has(key):
			m["command"].args[m["arg_pos"]] = _inline_movements_set[key]
		else:
			var count: int = _inline_movement_counts.get(m["script_name"], 0)
			var label: String = "%s_Movement_%d" % [m["script_name"], count]
			m["command"].args[m["arg_pos"]] = label
			_inline_movement_counts[m["script_name"]] = count + 1
			_inline_movements_set[key] = label
			var ms: TPksAst.MovementStatement = TPksAst.MovementStatement.new()
			ms.token = m["command"].token
			ms.name = label
			ms.movement_commands = m["movements"]
			ms.scope = TPksToken.LOCAL
			_inline_movements.append(ms)


func _parse_scope_modifier(default_scope: String) -> Variant:
	if not _peek_is(TPksToken.LPAREN):
		return default_scope
	_next_token()
	if not _peek_is(TPksToken.GLOBAL) and not _peek_is(TPksToken.LOCAL):
		return _fail(_peek, "scope modifier must be 'global' or 'local', but got '%s' instead" % _peek["literal"])
	_next_token()
	if not _peek_is(TPksToken.RPAREN):
		return _fail(_cur, "missing ')' after scope modifier. Got '%s' instead" % _peek["literal"])
	var scope: String = _cur["type"]
	_next_token()
	return scope


func _parse_script_statement() -> Variant:
	var statement: TPksAst.ScriptStatement = TPksAst.ScriptStatement.new()
	statement.token = _cur
	var scope: Variant = _parse_scope_modifier(TPksToken.GLOBAL)
	if scope == null:
		return null
	statement.scope = scope
	if not _expect_peek(TPksToken.IDENT):
		return _fail(_cur, "missing name for script")
	statement.name = _cur["literal"]
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(statement.token, "missing opening curly brace for script '%s'" % statement.name)
	var brace: Dictionary = _cur
	_next_token()
	var r: Variant = _parse_block_statement(statement.name, brace)
	if r == null:
		return null
	statement.body = r[0]
	return [statement, r[1]]


func _parse_block_statement(script_name: String, start_token: Dictionary) -> Variant:
	var block: TPksAst.BlockStatement = TPksAst.BlockStatement.new()
	block.token = _cur
	var imp: Dictionary = _new_imp()
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.EOF):
			return _fail(start_token, "missing closing curly brace for block statement")
		var r: Variant = _parse_statement(script_name)
		if r == null:
			return null
		_imp_add(imp, r[1])
		block.statements.append_array(r[0])
		_next_token()
	return [block, imp]


func _parse_switch_block_statement(script_name: String, start_token: Dictionary) -> Variant:
	var block: TPksAst.BlockStatement = TPksAst.BlockStatement.new()
	block.token = _cur
	var imp: Dictionary = _new_imp()
	while not _cur_is(TPksToken.RBRACE) and not _cur_is(TPksToken.CASE) and not _cur_is(TPksToken.DEFAULT):
		if _cur_is(TPksToken.EOF):
			return _fail(start_token, "missing end for switch case body")
		var r: Variant = _parse_statement(script_name)
		if r == null:
			return null
		_imp_add(imp, r[1])
		block.statements.append_array(r[0])
		_next_token()
	return [block, imp]


func _parse_statement(script_name: String) -> Variant:
	var statements: Array = []
	var imp: Variant = null
	match _cur["type"]:
		TPksToken.IDENT:
			var label: TPksAst.LabelStatement = _try_parse_label_statement()
			if label != null:
				statements.append(label)
			else:
				var r: Variant = _parse_command_statement(script_name)
				if r == null:
					return null
				statements.append(r[0])
				imp = r[1]
		TPksToken.IF:
			var r: Variant = _parse_if_statement(script_name)
			if r == null:
				return null
			statements.append(r[0])
			imp = r[1]
		TPksToken.WHILE:
			var r: Variant = _parse_while_statement(script_name)
			if r == null:
				return null
			statements.append(r[0])
			imp = r[1]
		TPksToken.DO:
			var r: Variant = _parse_do_while_statement(script_name)
			if r == null:
				return null
			statements.append(r[0])
			imp = r[1]
		TPksToken.BREAK:
			var s: Variant = _parse_break_statement()
			if s == null:
				return null
			statements.append(s)
		TPksToken.CONTINUE:
			var s: Variant = _parse_continue_statement()
			if s == null:
				return null
			statements.append(s)
		TPksToken.SWITCH:
			var r: Variant = _parse_switch_statement(script_name)
			if r == null:
				return null
			if r[1] != null:
				statements.append(r[1])
			statements.append(r[0])
			imp = r[2]
		TPksToken.PORYSWITCH:
			var r: Variant = _parse_poryswitch_statement(script_name)
			if r == null:
				return null
			statements.append_array(r[0])
			imp = r[1]
		_:
			return _fail(_cur, "could not parse statement for '%s'" % _cur["literal"])
	return [statements, imp]


func _parse_command_statement(script_name: String) -> Variant:
	var command: TPksAst.CommandStatement = TPksAst.CommandStatement.new()
	command.token = _cur
	command.name = _cur["literal"]
	var imp: Dictionary = _new_imp()
	if _peek_is(TPksToken.LPAREN):
		_next_token()
		_next_token()
		var parts: Array = []
		var open_parens: int = 0
		while not (_cur_is(TPksToken.RPAREN) and open_parens == 0):
			if _cur_is(TPksToken.EOF):
				return _fail(command.token, "missing closing parenthesis for command '%s'" % command.token["literal"])
			var t: String = _cur["type"]
			if t == TPksToken.COMMA:
				command.args.append(" ".join(parts))
				parts = []
			elif t == TPksToken.LPAREN:
				open_parens += 1
				parts.append(_cur["literal"])
			elif t == TPksToken.RPAREN:
				open_parens -= 1
				parts.append(_cur["literal"])
			elif t == TPksToken.FORMAT:
				var f: Variant = _parse_format_string_operator()
				if f == null:
					return null
				var str_token: Dictionary = f[0].duplicate()
				str_token["literal"] = _format_text_terminator(f[1], f[2])
				imp["texts"].append({"command": command, "arg_pos": command.args.size(), "text": str_token,
					"string_type": f[2], "script_name": script_name})
				parts.append("")
			elif TPksToken.is_string_like(t):
				var str_token: Dictionary = _cur.duplicate()
				str_token["literal"] = _format_text_terminator(_apply_text_replacements(_cur["literal"]), "")
				imp["texts"].append({"command": command, "arg_pos": command.args.size(), "text": str_token,
					"string_type": "", "script_name": script_name})
				parts.append("")
			elif t == TPksToken.STRINGTYPE:
				var string_type: String = _cur["literal"]
				_next_token()
				if not TPksToken.is_string_like(_cur["type"]):
					return _fail(_cur, "expected a string literal after string type '%s'. Got '%s' instead" % [string_type, _cur["literal"]])
				var str_token: Dictionary = _cur.duplicate()
				str_token["literal"] = _format_text_terminator(_apply_text_replacements(_cur["literal"]), string_type)
				imp["texts"].append({"command": command, "arg_pos": command.args.size(), "text": str_token,
					"string_type": string_type, "script_name": script_name})
				parts.append("")
			elif t == TPksToken.MOVES:
				var movements: Variant = _parse_moves_operator()
				if movements == null:
					return null
				imp["movements"].append({"command": command, "arg_pos": command.args.size(), "movements": movements,
					"script_name": script_name})
				parts.append("")
			else:
				parts.append(_try_replace_with_constant(_cur["literal"]))
			_next_token()
		if not parts.is_empty():
			command.args.append(" ".join(parts))
	return [command, imp]


func _try_parse_label_statement() -> TPksAst.LabelStatement:
	if _peek_is(TPksToken.COLON):
		var label: TPksAst.LabelStatement = TPksAst.LabelStatement.new()
		label.token = _cur
		label.name = _cur["literal"]
		_next_token()
		return label
	if _peek_is(TPksToken.LPAREN) and (_peek2["type"] == TPksToken.GLOBAL or _peek2["type"] == TPksToken.LOCAL) \
			and _peek3["type"] == TPksToken.RPAREN and _peek4["type"] == TPksToken.COLON:
		var label: TPksAst.LabelStatement = TPksAst.LabelStatement.new()
		label.token = _cur
		label.name = _cur["literal"]
		label.is_global = _peek2["type"] == TPksToken.GLOBAL
		for i: int in 4:
			_next_token()
		return label
	return null


func _parse_raw_statement() -> Variant:
	var statement: TPksAst.RawStatement = TPksAst.RawStatement.new()
	statement.token = _cur
	if not _expect_peek(TPksToken.RAWSTRING):
		return _fail(_cur, "raw statement must begin with a backtick character '`'")
	statement.value = _cur["literal"]
	return statement


func _parse_text_statement() -> Variant:
	var statement: TPksAst.TextStatement = TPksAst.TextStatement.new()
	statement.token = _cur
	var scope: Variant = _parse_scope_modifier(TPksToken.GLOBAL)
	if scope == null:
		return null
	statement.scope = scope
	if not _expect_peek(TPksToken.IDENT):
		return _fail(statement.token, "missing name for text statement")
	statement.name = _cur["literal"]
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(statement.token, "missing opening curly brace for text '%s'" % statement.name)
	_next_token()
	var r: Variant
	if _cur_is(TPksToken.PORYSWITCH):
		r = _parse_poryswitch_text_statement()
	else:
		r = _parse_text_value()
	if r == null:
		return null
	statement.value = r[0]
	statement.string_type = r[1]
	_text_statements.append(statement)
	if not _expect_peek(TPksToken.RBRACE):
		return _fail(_peek, "expected closing curly brace for text. Got '%s' instead" % _peek["literal"])
	return statement


func _parse_text_value() -> Variant:
	if _cur_is(TPksToken.FORMAT):
		var f: Variant = _parse_format_string_operator()
		if f == null:
			return null
		return [_format_text_terminator(f[1], f[2]), f[2]]
	elif TPksToken.is_string_like(_cur["type"]):
		return [_format_text_terminator(_apply_text_replacements(_cur["literal"]), ""), ""]
	elif _cur_is(TPksToken.STRINGTYPE):
		var string_type: String = _cur["literal"]
		_next_token()
		if not TPksToken.is_string_like(_cur["type"]):
			return _fail(_cur, "expected a string literal after string type '%s'. Got '%s' instead" % [string_type, _cur["literal"]])
		return [_format_text_terminator(_apply_text_replacements(_cur["literal"]), string_type), string_type]
	return _fail(_cur, "body of text statement must be a string or formatted string. Got '%s' instead" % _cur["literal"])


func _parse_poryswitch_header() -> Variant:
	if _switches.is_empty():
		return _fail(_cur, "poryswitch used, but no compile switches were specified with the '-s' option")
	if not _expect_peek(TPksToken.LPAREN):
		return _fail(_peek, "expected opening parenthesis for poryswitch value. Got '%s' instead" % _peek["literal"])
	if not _expect_peek(TPksToken.IDENT):
		return _fail(_peek, "expected poryswitch identifier value. Got '%s' instead" % _peek["literal"])
	var switch_case: String = _cur["literal"]
	if not _switches.has(switch_case):
		return _fail(_cur, "no poryswitch for '%s' was specified with the '-s' option" % switch_case)
	var switch_value: String = _switches[switch_case]
	if not _expect_peek(TPksToken.RPAREN):
		return _fail(_peek, "expected closing parenthesis for poryswitch value. Got '%s' instead" % _peek["literal"])
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(_peek, "expected opening curly brace for poryswitch statement. Got '%s' instead" % _peek["literal"])
	_next_token()
	return [switch_case, switch_value]


func _parse_poryswitch_text_statement() -> Variant:
	var start: Dictionary = _cur
	var h: Variant = _parse_poryswitch_header()
	if h == null:
		return null
	var cases: Dictionary = {}
	var types: Dictionary = {}
	var case_start: Dictionary = _cur
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.EOF):
			return _fail(case_start, "missing closing curly brace for poryswitch statement")
		if not _cur_is(TPksToken.IDENT) and not _cur_is(TPksToken.INT):
			return _fail(_cur, "invalid poryswitch case '%s'. Expected a simple identifier" % _cur["literal"])
		var case_value: String = _cur["literal"]
		_next_token()
		if _cur_is(TPksToken.COLON) or _cur_is(TPksToken.LBRACE):
			var used_brace: bool = _cur_is(TPksToken.LBRACE)
			_next_token()
			var r: Variant = _parse_text_value()
			if r == null:
				return null
			cases[case_value] = r[0]
			types[case_value] = r[1]
			_next_token()
			if used_brace:
				if not _cur_is(TPksToken.RBRACE):
					return _fail(case_start, "missing closing curly brace for poryswitch case '%s'" % case_value)
				_next_token()
		else:
			return _fail(_cur, "invalid token '%s' after poryswitch case '%s'. Expected ':' or '{'" % [_cur["literal"], case_value])
	var value: String = h[1]
	var str_type: String = types.get(value, "")
	if cases.has(value):
		return [cases[value], str_type]
	if cases.has("_"):
		return [cases["_"], str_type]
	return _fail(start, "no poryswitch case found for '%s=%s', which was specified with the '-s' option" % [h[0], value])


func _parse_poryswitch_list_statement(parse_func: Callable) -> Variant:
	var start: Dictionary = _cur
	var h: Variant = _parse_poryswitch_header()
	if h == null:
		return null
	var cases: Dictionary = {}
	var case_start: Dictionary = _cur
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.EOF):
			return _fail(case_start, "missing closing curly braces for poryswitch statement")
		if not _cur_is(TPksToken.IDENT) and not _cur_is(TPksToken.INT):
			return _fail(_cur, "invalid poryswitch case '%s'. Expected a simple identifier" % _cur["literal"])
		var case_value: String = _cur["literal"]
		_next_token()
		if _cur_is(TPksToken.COLON) or _cur_is(TPksToken.LBRACE):
			var used_brace: bool = _cur_is(TPksToken.LBRACE)
			_next_token()
			var items: Variant = parse_func.call(used_brace)
			if items == null:
				return null
			cases[case_value] = items
			if used_brace:
				if not _cur_is(TPksToken.RBRACE):
					return _fail(_cur, "missing closing curly brace for poryswitch case '%s'" % case_value)
				_next_token()
		else:
			return _fail(_cur, "invalid token '%s' after poryswitch case '%s'. Expected ':' or '{'" % [_cur["literal"], case_value])
	var value: String = h[1]
	var list: Variant = cases.get(value, cases.get("_"))
	if list == null:
		return _fail(start, "no poryswitch case found for '%s=%s', which was specified with the '-s' option" % [h[0], value])
	_next_token()
	return list


func _parse_poryswitch_statement(script_name: String) -> Variant:
	var start: Dictionary = _cur
	var h: Variant = _parse_poryswitch_header()
	if h == null:
		return null
	var cases: Dictionary = {}
	var imps: Dictionary = {}
	var case_start: Dictionary = _cur
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.EOF):
			return _fail(case_start, "missing closing curly braces for poryswitch statement")
		if not _cur_is(TPksToken.IDENT) and not _cur_is(TPksToken.INT):
			return _fail(_cur, "invalid poryswitch case '%s'. Expected a simple identifier" % _cur["literal"])
		var case_token: Dictionary = _cur
		_next_token()
		if _cur_is(TPksToken.COLON) or _cur_is(TPksToken.LBRACE):
			var used_brace: bool = _cur_is(TPksToken.LBRACE)
			_next_token()
			var r: Variant = _parse_poryswitch_statements(script_name, used_brace)
			if r == null:
				return null
			cases[case_token["literal"]] = r[0]
			imps[case_token["literal"]] = r[1]
			if used_brace:
				if not _cur_is(TPksToken.RBRACE):
					return _fail(case_token, "missing closing curly brace for poryswitch case '%s'" % case_token["literal"])
				_next_token()
		else:
			return _fail(_cur, "invalid token '%s' after poryswitch case '%s'. Expected ':' or '{'" % [_cur["literal"], case_token["literal"]])
	var value: String = h[1]
	var statements: Variant = cases.get(value, cases.get("_"))
	if statements == null:
		return _fail(start, "no poryswitch case found for '%s=%s', which was specified with the '-s' option" % [h[0], value])
	var imp: Variant = imps.get(value, imps.get("_"))
	return [statements, imp]


func _parse_poryswitch_statements(script_name: String, allow_multiple: bool) -> Variant:
	var statements: Array = []
	var imp: Dictionary = _new_imp()
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.PORYSWITCH):
			var r: Variant = _parse_poryswitch_statement(script_name)
			if r == null:
				return null
			statements.append_array(r[0])
			_imp_add(imp, r[1])
			_next_token()
		else:
			var r: Variant = _parse_statement(script_name)
			if r == null:
				return null
			statements.append_array(r[0])
			_imp_add(imp, r[1])
			_next_token()
		if not allow_multiple:
			break
	return [statements, imp]


func _parse_movement_statement() -> Variant:
	var statement: TPksAst.MovementStatement = TPksAst.MovementStatement.new()
	statement.token = _cur
	var scope: Variant = _parse_scope_modifier(TPksToken.LOCAL)
	if scope == null:
		return null
	statement.scope = scope
	if not _expect_peek(TPksToken.IDENT):
		return _fail(statement.token, "missing name for movement statement")
	statement.name = _cur["literal"]
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(statement.token, "missing opening curly brace for movement '%s'" % statement.name)
	_next_token()
	var cmds: Variant = _parse_movement_value(true, TPksToken.RBRACE)
	if cmds == null:
		return null
	statement.movement_commands = cmds
	return statement


func _parse_movement_value(allow_multiple: bool, closing: String) -> Variant:
	var commands: Array = []
	while not _cur_is(closing):
		if _cur_is(TPksToken.PORYSWITCH):
			var r: Variant = _parse_poryswitch_list_statement(func(m: bool) -> Variant: return _parse_movement_value(m, closing))
			if r == null:
				return null
			commands.append_array(r)
		elif _cur_is(TPksToken.IDENT):
			var move: Dictionary = _cur
			_next_token()
			if _cur_is(TPksToken.MUL):
				_next_token()
				if not _cur_is(TPksToken.INT):
					return _fail(_cur, "expected mulplier number for movement command, but got '%s' instead" % _cur["literal"])
				if _int_overflows(_cur["literal"]):
					return _fail(_cur, "invalid movement mulplier integer '%s': strconv.ParseInt: parsing \"%s\": value out of range" % [_cur["literal"], _cur["literal"]])
				var num: int = _parse_int(_cur["literal"])
				if num <= 0:
					return _fail(_cur, "movement mulplier must be a positive integer, but got '%s' instead" % _cur["literal"])
				if num > 9999:
					return _fail(_cur, "movement mulplier '%s' is too large. Maximum is 9999" % _cur["literal"])
				for i: int in num:
					commands.append(move)
				_next_token()
			else:
				commands.append(move)
		elif _cur_is(TPksToken.COMMA):
			_next_token()
		else:
			return _fail(_cur, "expected movement command, but got '%s' instead" % _cur["literal"])
		if not allow_multiple:
			break
	return commands


func _parse_mart_statement() -> Variant:
	var statement: TPksAst.MartStatement = TPksAst.MartStatement.new()
	statement.token = _cur
	var scope: Variant = _parse_scope_modifier(TPksToken.LOCAL)
	if scope == null:
		return null
	statement.scope = scope
	if not _expect_peek(TPksToken.IDENT):
		return _fail(statement.token, "missing name for mart statement")
	statement.name = _cur["literal"]
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(statement.token, "missing opening curly brace for mart '%s'" % statement.name)
	_next_token()
	var items: Variant = _parse_mart_value(true)
	if items == null:
		return null
	statement.token_items = items
	for t: Variant in items:
		statement.items.append(_try_replace_with_constant(t["literal"]))
	return statement


func _parse_mart_value(allow_multiple: bool) -> Variant:
	var items: Array = []
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.PORYSWITCH):
			var r: Variant = _parse_poryswitch_list_statement(_parse_mart_value)
			if r == null:
				return null
			items.append_array(r)
		elif _cur_is(TPksToken.IDENT):
			items.append(_cur)
			_next_token()
		else:
			return _fail(_cur, "expected mart item, but got '%s' instead" % _cur["literal"])
		if not allow_multiple:
			break
	return items


func _parse_mapscripts_statement() -> Variant:
	var scope: Variant = _parse_scope_modifier(TPksToken.GLOBAL)
	if scope == null:
		return null
	var mapscripts_token: Dictionary = _cur
	if not _expect_peek(TPksToken.IDENT):
		return _fail(_cur, "missing name for mapscripts statement")
	var statement: TPksAst.MapScriptsStatement = TPksAst.MapScriptsStatement.new()
	statement.token = _cur
	statement.name = _cur["literal"]
	statement.scope = scope
	var imp: Dictionary = _new_imp()
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(mapscripts_token, "missing opening curly brace for mapscripts '%s'" % statement.name)
	_next_token()
	while not _cur_is(TPksToken.RBRACE):
		if not _cur_is(TPksToken.IDENT):
			return _fail(_cur, "expected map script type, but got '%s' instead" % _cur["literal"])
		var type_token: Dictionary = _cur
		_next_token()
		if _cur_is(TPksToken.COLON):
			if not _expect_peek(TPksToken.IDENT):
				return _fail(_peek, "expected map script label after ':', but got '%s' instead" % _peek["literal"])
			var ms: TPksAst.MapScript = TPksAst.MapScript.new()
			ms.type = type_token
			ms.name = _cur["literal"]
			statement.map_scripts.append(ms)
			_next_token()
		elif _cur_is(TPksToken.LBRACE):
			var brace: Dictionary = _cur
			_next_token()
			var script_name: String = "%s_%s" % [statement.name, type_token["literal"]]
			var r: Variant = _parse_block_statement(script_name, brace)
			if r == null:
				return null
			_imp_add(imp, r[1])
			var ms: TPksAst.MapScript = TPksAst.MapScript.new()
			ms.type = type_token
			ms.name = script_name
			ms.script_stmt = _inline_script(script_name, r[0])
			statement.map_scripts.append(ms)
			_next_token()
		elif _cur_is(TPksToken.LBRACKET):
			var entries: Array = []
			_next_token()
			var i: int = 0
			while not _cur_is(TPksToken.RBRACKET):
				var sb: String = ""
				var start: Dictionary = _cur
				while not _cur_is(TPksToken.COMMA):
					if not sb.is_empty():
						sb += " "
					sb += _try_replace_with_constant(_cur["literal"])
					_next_token()
					if _cur_is(TPksToken.EOF):
						return _fail(start, "missing ',' to specify map script table entry comparison value")
				var condition_value: String = sb
				if condition_value.is_empty():
					return _fail(start, "expected condition for map script table entry, but it was empty")
				_next_token()
				sb = ""
				while not _cur_is(TPksToken.COLON) and not _cur_is(TPksToken.LBRACE):
					if not sb.is_empty():
						sb += " "
					sb += _try_replace_with_constant(_cur["literal"])
					_next_token()
					if _cur_is(TPksToken.EOF):
						return _fail(start, "missing ':' or '{' to specify map script table entry")
				var comparison: String = sb
				if comparison.is_empty():
					return _fail(start, "expected comparison value for map script table entry, but it was empty")
				var condition_token: Dictionary = start.duplicate()
				condition_token["literal"] = condition_value
				var entry: TPksAst.TableMapScriptEntry = TPksAst.TableMapScriptEntry.new()
				entry.condition = condition_token
				entry.comparison = comparison
				if _cur_is(TPksToken.COLON):
					if not _expect_peek(TPksToken.IDENT):
						return _fail(_peek, "expected map script label after ':', but got '%s' instead" % _peek["literal"])
					entry.name = _cur["literal"]
					entries.append(entry)
					_next_token()
				elif _cur_is(TPksToken.LBRACE):
					var brace: Dictionary = _cur
					_next_token()
					var script_name: String = "%s_%s_%d" % [statement.name, type_token["literal"], i]
					var r: Variant = _parse_block_statement(script_name, brace)
					if r == null:
						return null
					_imp_add(imp, r[1])
					entry.name = script_name
					entry.script_stmt = _inline_script(script_name, r[0])
					entries.append(entry)
					_next_token()
				i += 1
			var table: TPksAst.TableMapScript = TPksAst.TableMapScript.new()
			table.type = type_token
			table.name = "%s_%s" % [statement.name, type_token["literal"]]
			table.entries = entries
			statement.table_map_scripts.append(table)
			_next_token()
		else:
			return _fail(_cur, "expected ':', '[', or '{' after map script type '%s', but got '%s' instead" % [type_token["literal"], _cur["literal"]])
	return [statement, imp]


static func _inline_script(script_name: String, body: TPksAst.BlockStatement) -> TPksAst.ScriptStatement:
	var s: TPksAst.ScriptStatement = TPksAst.ScriptStatement.new()
	s.name = script_name
	s.body = body
	s.scope = TPksToken.LOCAL
	return s


func _parse_moves_operator() -> Variant:
	if not _expect_peek(TPksToken.LPAREN):
		return _fail(_cur, "moves operator must begin with an open parenthesis '('")
	_next_token()
	return _parse_movement_value(true, TPksToken.RPAREN)


func _parse_format_string_operator() -> Variant:
	if not _expect_peek(TPksToken.LPAREN):
		return _fail(_cur, "format operator must begin with an open parenthesis '('")
	var string_type: String = ""
	if _peek_is(TPksToken.STRINGTYPE):
		_next_token()
		string_type = _cur["literal"]
	if _peek_is(TPksToken.AUTOSTRING):
		return _fail(_peek, "auto strings cannot be used with format()")
	if not _expect_peek(TPksToken.STRING):
		return _fail(_peek, "invalid format() argument '%s'. Expected a string literal" % _peek["literal"])
	var text_token: Dictionary = _cur.duplicate()
	text_token["literal"] = _apply_text_replacements(text_token["literal"])
	if _fonts == null:
		_fonts = TPksFontConfig.new()
	var font_id: String = _default_font_id if not _default_font_id.is_empty() else _fonts.default_font_id
	var font_id_token: Dictionary = {}
	var max_line_length: int = _max_line_length
	var num_lines: int = -1
	var cursor_overlap_width: int = -1
	var specified: Dictionary = {}
	if _peek_is(TPksToken.COMMA):
		_next_token()
		var expecting_named: bool = true
		var had_param: bool = false
		if _peek_is(TPksToken.INT) or _peek_is(TPksToken.STRING):
			had_param = true
			if _peek_is(TPksToken.STRING):
				_next_token()
				font_id = _cur["literal"]
				font_id_token = _cur
				specified["fontId"] = true
				if _peek_is(TPksToken.COMMA) and _peek2["type"] != TPksToken.IDENT:
					_next_token()
					if not _expect_peek(TPksToken.INT):
						return _fail(_peek, "invalid format() maxLineLength '%s'. Expected integer" % _peek["literal"])
					max_line_length = _parse_int(_cur["literal"])
			else:
				_next_token()
				max_line_length = _parse_int(_cur["literal"])
				specified["maxLineLength"] = true
				if _peek_is(TPksToken.COMMA) and _peek2["type"] != TPksToken.IDENT:
					_next_token()
					if not _expect_peek(TPksToken.STRING):
						return _fail(_peek, "invalid format() fontId '%s'. Expected string" % _peek["literal"])
					font_id = _cur["literal"]
					font_id_token = _cur
			expecting_named = _peek_is(TPksToken.COMMA)
			if expecting_named:
				_next_token()
		if expecting_named:
			while _peek_is(TPksToken.IDENT):
				had_param = true
				_next_token()
				if not FORMAT_PARAMS.has(_cur["literal"]):
					return _fail(_cur, "invalid format() named parameter '%s'" % _cur["literal"])
				var param_token: Dictionary = _cur
				var param: String = _cur["literal"]
				if not _expect_peek(TPksToken.ASSIGN):
					return _fail(_peek, "missing '=' after format() named parameter '%s'" % param)
				if specified.has(param):
					return _fail(param_token, "duplicate parameter '%s'" % param)
				specified[param] = true
				match param:
					"fontId":
						if not _expect_peek(TPksToken.STRING):
							return _fail(_peek, "invalid fontId '%s'. Expected string" % _peek["literal"])
						font_id = _cur["literal"]
						font_id_token = _cur
					"maxLineLength":
						if not _expect_peek(TPksToken.INT):
							return _fail(_peek, "invalid maxLineLength '%s'. Expected integer" % _peek["literal"])
						max_line_length = _parse_int(_cur["literal"])
					"numLines":
						if not _expect_peek(TPksToken.INT):
							return _fail(_peek, "invalid numLines '%s'. Expected integer" % _peek["literal"])
						num_lines = _parse_int(_cur["literal"])
					"cursorOverlapWidth":
						if not _expect_peek(TPksToken.INT):
							return _fail(_peek, "invalid cursorOverlapWidth '%s'. Expected integer" % _peek["literal"])
						cursor_overlap_width = _parse_int(_cur["literal"])
				if _peek_is(TPksToken.COMMA):
					_next_token()
					if not (_peek_is(TPksToken.IDENT) or _peek_is(TPksToken.RPAREN)):
						return _fail(_peek, "invalid parameter '%s'. Expected named parameter" % _peek["literal"])
		if not had_param:
			return _fail(_peek, "invalid format() parameter '%s'" % _peek["literal"])
	if not _expect_peek(TPksToken.RPAREN):
		return _fail(_peek, "missing closing parenthesis ')' for format()")
	var f: Dictionary = _fonts.font(font_id)
	if max_line_length <= 0:
		max_line_length = int(f.get("maxLineLength", 0))
	if num_lines <= 0:
		num_lines = int(f.get("numLines", 0))
		if num_lines <= 0:
			num_lines = 2
	if cursor_overlap_width <= 0:
		cursor_overlap_width = int(f.get("cursorOverlapWidth", 0))
	var r: Array = _fonts.format_text(text_token["literal"], max_line_length, cursor_overlap_width, font_id, num_lines)
	if not String(r[1]).is_empty():
		return _fail(font_id_token, r[1])
	return [text_token, r[0], string_type]


func _parse_if_statement(script_name: String) -> Variant:
	var statement: TPksAst.IfStatement = TPksAst.IfStatement.new()
	statement.token = _cur
	var imp: Dictionary = _new_imp()
	var c: Variant = _parse_condition_expression(script_name, true)
	if c == null:
		return null
	_imp_add(imp, c[1])
	statement.consequence = c[0]
	while _peek_is(TPksToken.ELSEIF):
		_next_token()
		var e: Variant = _parse_condition_expression(script_name, true)
		if e == null:
			return null
		_imp_add(imp, e[1])
		statement.elif_consequences.append(e[0])
	if _peek_is(TPksToken.ELSE):
		_next_token()
		if not _expect_peek(TPksToken.LBRACE):
			return _fail(_cur, "missing opening curly brace of else statement")
		var brace: Dictionary = _cur
		_next_token()
		var b: Variant = _parse_block_statement(script_name, brace)
		if b == null:
			return null
		_imp_add(imp, b[1])
		statement.else_consequence = b[0]
	return [statement, imp]


func _parse_while_statement(script_name: String) -> Variant:
	var statement: TPksAst.WhileStatement = TPksAst.WhileStatement.new()
	statement.token = _cur
	var imp: Dictionary = _new_imp()
	_break_stack.append(statement)
	_continue_stack.append(statement)
	var c: Variant = _parse_condition_expression(script_name, false)
	if c == null:
		return null
	_imp_add(imp, c[1])
	_break_stack.pop_back()
	_continue_stack.pop_back()
	statement.consequence = c[0]
	return [statement, imp]


func _parse_do_while_statement(script_name: String) -> Variant:
	var statement: TPksAst.DoWhileStatement = TPksAst.DoWhileStatement.new()
	statement.token = _cur
	var imp: Dictionary = _new_imp()
	_break_stack.append(statement)
	_continue_stack.append(statement)
	var expression: TPksAst.ConditionExpression = TPksAst.ConditionExpression.new()
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(_cur, "missing opening curly brace of do...while statement")
	var brace: Dictionary = _cur
	_next_token()
	var b: Variant = _parse_block_statement(script_name, brace)
	if b == null:
		return null
	_imp_add(imp, b[1])
	expression.body = b[0]
	_break_stack.pop_back()
	_continue_stack.pop_back()
	if not _expect_peek(TPksToken.WHILE):
		return _fail(_cur, "missing 'while' after body of do...while statement")
	if not _expect_peek(TPksToken.LPAREN):
		return _fail(_cur, "missing '(' to start condition for do...while statement")
	var e: Variant = _parse_boolean_expression(false, false, script_name)
	if e == null:
		return null
	_imp_add(imp, e[1])
	expression.expression = e[0]
	statement.consequence = expression
	return [statement, imp]


func _parse_break_statement() -> Variant:
	var statement: TPksAst.BreakStatement = TPksAst.BreakStatement.new()
	statement.token = _cur
	if _break_stack.is_empty():
		return _fail(_cur, "'break' statement outside of any break-able scope")
	statement.scope_statement = _break_stack.back()
	return statement


func _parse_continue_statement() -> Variant:
	var statement: TPksAst.ContinueStatement = TPksAst.ContinueStatement.new()
	statement.token = _cur
	if _continue_stack.is_empty():
		return _fail(_cur, "'continue' statement outside of any continue-able scope")
	statement.loop_statement = _continue_stack.back()
	if not _peek_is(TPksToken.RBRACE):
		return _fail(_cur, "'continue' must be the last statement in block scope")
	return statement


func _expect_peek_var_or_autovar(script_name: String) -> Variant:
	if _peek_is(TPksToken.VAR):
		_next_token()
		if not _expect_peek(TPksToken.LPAREN):
			return _fail(_cur, "missing '(' after var operator. Got '%s` instead" % _peek["literal"])
		return [null, null, null]
	var cmd_name: String = _peek["literal"]
	if _autovars.has(cmd_name):
		var cfg: Dictionary = _autovars[cmd_name]
		_next_token()
		var command_token: Dictionary = _cur
		var r: Variant = _parse_command_statement(script_name)
		if r == null:
			return null
		var command: TPksAst.CommandStatement = r[0]
		var var_name: String = String(cfg.get("var_name", ""))
		if cfg.has("var_name_arg_position") and cfg["var_name_arg_position"] != null:
			var arg_pos: int = int(cfg["var_name_arg_position"])
			if arg_pos > command.args.size() - 1:
				return _fail(command_token, "auto-var command %s has an arg position of %d, but only %d arguments were provided" % [cmd_name, arg_pos, command.args.size()])
			var_name = command.args[arg_pos]
		return [var_name, command, r[1]]
	return _fail(_peek, "expected next token to be '%s' or auto-var command, got '%s' instead" % [TPksToken.VAR, _peek["literal"]])


func _peek_is_autovar() -> bool:
	return _peek_is(TPksToken.IDENT) and _autovars.has(_peek["literal"])


func _parse_switch_statement(script_name: String) -> Variant:
	var statement: TPksAst.SwitchStatement = TPksAst.SwitchStatement.new()
	statement.token = _cur
	var imp: Dictionary = _new_imp()
	_break_stack.append(statement)
	var original: Dictionary = _cur
	if not _expect_peek(TPksToken.LPAREN):
		return _fail(_cur, "missing opening parenthesis of switch statement operand")
	var av: Variant = _expect_peek_var_or_autovar(script_name)
	if av == null:
		return null
	_imp_add(imp, av[2])
	var preamble: Variant = av[1]
	if av[0] == null:
		_next_token()
		var parts: Array = []
		var operand_token: Dictionary = _cur.duplicate()
		while not _cur_is(TPksToken.RPAREN):
			if _cur_is(TPksToken.EOF):
				return _fail(original, "missing closing parenthesis of switch statement value")
			parts.append(_try_replace_with_constant(_cur["literal"]))
			_next_token()
		_next_token()
		operand_token["literal"] = " ".join(parts)
		statement.operand = operand_token
	else:
		statement.operand = TPksToken.make(TPksToken.IDENT, av[0], 0)
		if not _expect_peek(TPksToken.RPAREN):
			return _fail(original, "missing closing parenthesis of switch statement value")
	if not _expect_peek(TPksToken.LBRACE):
		return _fail(_cur, "missing opening curly brace of switch statement")
	var brace: Dictionary = _cur
	_next_token()
	var case_values: Dictionary = {}
	while not _cur_is(TPksToken.RBRACE):
		if _cur_is(TPksToken.CASE):
			var case_token: Dictionary = _cur
			_next_token()
			var parts: Array = []
			var value_token: Dictionary = _cur.duplicate()
			while not _cur_is(TPksToken.COLON):
				parts.append(_try_replace_with_constant(_cur["literal"]))
				_next_token()
				if _cur_is(TPksToken.EOF):
					return _fail(case_token, "missing `:` after 'case'")
			var case_value: String = " ".join(parts)
			if case_values.has(case_value):
				return _fail(case_token, "duplicate switch cases detected for case '%s'" % case_value)
			case_values[case_value] = true
			_next_token()
			var b: Variant = _parse_switch_block_statement(script_name, brace)
			if b == null:
				return null
			_imp_add(imp, b[1])
			value_token["literal"] = case_value
			var sc: TPksAst.SwitchCase = TPksAst.SwitchCase.new()
			sc.value = value_token
			sc.body = b[0]
			statement.cases.append(sc)
		elif _cur_is(TPksToken.DEFAULT):
			if statement.default_case != null:
				return _fail(_cur, "multiple `default` cases found in switch statement. Only one `default` case is allowed")
			if not _expect_peek(TPksToken.COLON):
				return _fail(_cur, "missing `:` after default")
			_next_token()
			var b: Variant = _parse_switch_block_statement(script_name, brace)
			if b == null:
				return null
			_imp_add(imp, b[1])
			var sc: TPksAst.SwitchCase = TPksAst.SwitchCase.new()
			sc.is_default = true
			sc.body = b[0]
			statement.cases.append(sc)
			var dc: TPksAst.SwitchCase = TPksAst.SwitchCase.new()
			dc.body = b[0]
			statement.default_case = dc
		else:
			return _fail(_cur, "invalid start of switch case '%s'. Expected 'case' or 'default'" % _cur["literal"])
	_break_stack.pop_back()
	if statement.cases.is_empty() and statement.default_case == null:
		return _fail(statement.token, "switch statement has no cases or default case")
	return [statement, preamble, imp]


func _parse_condition_expression(script_name: String, require_expression: bool) -> Variant:
	var expression: TPksAst.ConditionExpression = TPksAst.ConditionExpression.new()
	var imp: Dictionary = _new_imp()
	if require_expression or not _peek_is(TPksToken.LBRACE):
		if not _expect_peek(TPksToken.LPAREN):
			return _fail(_cur, "missing '(' to start boolean expression")
		var e: Variant = _parse_boolean_expression(false, false, script_name)
		if e == null:
			return null
		_imp_add(imp, e[1])
		expression.expression = e[0]
	if not _expect_peek_err(TPksToken.LBRACE):
		return null
	var brace: Dictionary = _cur
	_next_token()
	var b: Variant = _parse_block_statement(script_name, brace)
	if b == null:
		return null
	_imp_add(imp, b[1])
	expression.body = b[0]
	return [expression, imp]


func _parse_boolean_expression(single: bool, negated: bool, script_name: String) -> Variant:
	var imp: Dictionary = _new_imp()
	var nested: bool = _peek_is(TPksToken.LPAREN)
	var negated_nested: bool = _peek_is(TPksToken.NOT) and _peek2["type"] == TPksToken.LPAREN
	if nested or negated_nested:
		_next_token()
		var open: Dictionary = _cur
		if nested:
			negated_nested = negated
		elif negated_nested:
			_next_token()
			negated_nested = not negated
		var n: Variant = _parse_boolean_expression(false, negated_nested, script_name)
		if n == null:
			return null
		_imp_add(imp, n[1])
		if not _cur_is(TPksToken.RPAREN):
			return _fail(open, "missing closing ')' for nested boolean expression")
		if _peek_is(TPksToken.AND) or _peek_is(TPksToken.OR):
			_next_token()
			var right: Variant = _parse_right_side_expression(n[0], single, negated, script_name)
			if right == null:
				return null
			_imp_add(imp, right[1])
			return [right[0], imp]
		_next_token()
		return [n[0], imp]
	var leaf: Variant = _parse_leaf_boolean_expression(script_name)
	if leaf == null:
		return null
	_imp_add(imp, leaf[1])
	var op: TPksAst.OperatorExpression = leaf[0]
	if negated:
		op.operator = _negated_operator(op.operator)
	if single:
		return [op, imp]
	var r: Variant = _parse_right_side_expression(op, single, negated, script_name)
	if r == null:
		return null
	_imp_add(imp, r[1])
	return [r[0], imp]


static func _negated_operator(op: String) -> String:
	match op:
		TPksToken.EQ: return TPksToken.NEQ
		TPksToken.NEQ: return TPksToken.EQ
		TPksToken.LT: return TPksToken.GTE
		TPksToken.GT: return TPksToken.LTE
		TPksToken.LTE: return TPksToken.GT
		TPksToken.GTE: return TPksToken.LT
		TPksToken.AND: return TPksToken.OR
		TPksToken.OR: return TPksToken.AND
	return op


func _parse_right_side_expression(left: TPksAst.BooleanExpression, _single: bool, negated: bool, script_name: String) -> Variant:
	var imp: Dictionary = _new_imp()
	var cur_type: String = _cur["type"]
	if negated:
		cur_type = _negated_operator(cur_type)
	if _cur_is(TPksToken.AND):
		var operator: String = cur_type
		var r: Variant = _parse_boolean_expression(true, negated, script_name)
		if r == null:
			return null
		_imp_add(imp, r[1])
		var grouped: TPksAst.BinaryExpression = TPksAst.BinaryExpression.new()
		grouped.left = left
		grouped.operator = operator
		grouped.right = r[0]
		if _cur["literal"] == TPksToken.RPAREN:
			return [grouped, imp]
		operator = _cur["type"]
		if negated:
			operator = _negated_operator(_cur["type"])
		var binary: TPksAst.BinaryExpression = TPksAst.BinaryExpression.new()
		binary.left = grouped
		binary.operator = operator
		var b: Variant = _parse_boolean_expression(false, negated, script_name)
		if b == null:
			return null
		_imp_add(imp, b[1])
		binary.right = b[0]
		return [binary, imp]
	elif _cur_is(TPksToken.OR):
		var operator: String = cur_type
		var r: Variant = _parse_boolean_expression(false, negated, script_name)
		if r == null:
			return null
		_imp_add(imp, r[1])
		var binary: TPksAst.BinaryExpression = TPksAst.BinaryExpression.new()
		binary.left = left
		binary.operator = operator
		binary.right = r[0]
		return [binary, imp]
	return [left, imp]


func _parse_leaf_boolean_expression(script_name: String) -> Variant:
	var used_not: bool = false
	var op: TPksAst.OperatorExpression = TPksAst.OperatorExpression.new()
	op.comparison_value_type = TPksAst.NORMAL_COMPARISON
	if _peek_is(TPksToken.NOT):
		op.operator = TPksToken.EQ
		_next_token()
		used_not = true
	var is_autovar: bool = _peek_is_autovar()
	if not _peek_is(TPksToken.VAR) and not is_autovar and not _peek_is(TPksToken.FLAG) and not _peek_is(TPksToken.DEFEATED):
		return _fail(_peek, "left side of binary expression must be var(), flag(), defeated(), or autovar command. Instead, found '%s'" % _peek["literal"])
	var imp: Dictionary = _new_imp()
	if not is_autovar:
		_next_token()
		var operator_token: Dictionary = _cur
		op.type = operator_token["type"]
		if not _expect_peek(TPksToken.LPAREN):
			return _fail(operator_token, "missing opening parenthesis for condition operator '%s'" % op.type)
		if _peek_is(TPksToken.RPAREN):
			return _fail(operator_token, "missing value for condition operator '%s'" % op.type)
		_next_token()
		var parts: Array = []
		var operand: Dictionary = _cur.duplicate()
		while not _cur_is(TPksToken.RPAREN):
			parts.append(_try_replace_with_constant(_cur["literal"]))
			_next_token()
			if _cur_is(TPksToken.EOF):
				return _fail(operator_token, "missing closing ')' for condition operator value")
		operand["literal"] = " ".join(parts)
		op.operand = operand
	else:
		var av: Variant = _expect_peek_var_or_autovar(script_name)
		if av == null:
			return null
		op.type = TPksToken.VAR
		op.operand = TPksToken.make(TPksToken.IDENT, String(av[0]), 0)
		op.preamble_statement = av[1]
		_imp_add(imp, av[2])
	_next_token()
	if used_not:
		if op.type == TPksToken.VAR:
			op.comparison_value = "0"
		elif op.type == TPksToken.FLAG or op.type == TPksToken.DEFEATED:
			op.comparison_value = TPksToken.FALSE
	else:
		if op.type == TPksToken.VAR:
			if not _parse_condition_var_operator(op):
				return null
		elif op.type == TPksToken.FLAG:
			if not _parse_condition_flag_like_operator(op, "flag"):
				return null
		elif op.type == TPksToken.DEFEATED:
			if not _parse_condition_flag_like_operator(op, "defeated"):
				return null
	return [op, imp]


func _parse_condition_var_operator(expression: TPksAst.OperatorExpression) -> bool:
	var t: String = _cur["type"]
	if t != TPksToken.GT and t != TPksToken.GTE and t != TPksToken.LT and t != TPksToken.LTE and t != TPksToken.EQ and t != TPksToken.NEQ:
		expression.operator = TPksToken.NEQ
		expression.comparison_value = "0"
		return true
	var operator_token: Dictionary = _cur
	expression.operator = t
	_next_token()
	if _cur_is(TPksToken.RPAREN):
		_fail(operator_token, "missing comparison value for var operator")
		return false
	if _cur_is(TPksToken.VALUE):
		var value_token: Dictionary = _cur
		if not _expect_peek_err(TPksToken.LPAREN):
			return false
		_next_token()
		expression.comparison_value_type = TPksAst.STRICT_VALUE_COMPARISON
		var open: int = 0
		var parts: Array = []
		while true:
			if _cur_is(TPksToken.LPAREN):
				open += 1
			elif _cur_is(TPksToken.RPAREN):
				if open == 0:
					_next_token()
					if parts.size() > 1:
						parts.append(")")
						parts.push_front("(")
					break
				open -= 1
			parts.append(_try_replace_with_constant(_cur["literal"]))
			_next_token()
			if _cur_is(TPksToken.EOF):
				_fail(value_token, "missing ')' when evaluating 'value'")
				return false
		expression.comparison_value = " ".join(parts)
	else:
		var parts: Array = []
		var start: Dictionary = _cur
		while not _cur_is(TPksToken.RPAREN) and not _cur_is(TPksToken.AND) and not _cur_is(TPksToken.OR):
			parts.append(_try_replace_with_constant(_cur["literal"]))
			_next_token()
			if _cur_is(TPksToken.EOF):
				_fail(start, "missing ')', '&&' or '||' when evaluating 'var' operator")
				return false
		expression.comparison_value = " ".join(parts)
	return true


func _parse_condition_flag_like_operator(expression: TPksAst.OperatorExpression, name: String) -> bool:
	if not _cur_is(TPksToken.EQ) and not _cur_is(TPksToken.NEQ):
		expression.operator = TPksToken.EQ
		expression.comparison_value = TPksToken.TRUE
		return true
	var operator_token: Dictionary = _cur
	expression.operator = _cur["type"]
	_next_token()
	if _cur_is(TPksToken.RPAREN):
		_fail(operator_token, "missing comparison value for %s operator" % name)
		return false
	if not _cur_is(TPksToken.TRUE) and not _cur_is(TPksToken.FALSE):
		_fail(_cur, "invalid %s comparison value '%s'. Only TRUE and FALSE are allowed" % [name, _cur["literal"]])
		return false
	expression.comparison_value = _cur["type"]
	_next_token()
	return true


func _parse_constant() -> void:
	var initial: Dictionary = _cur
	if not _expect_peek(TPksToken.IDENT):
		_fail(_peek, "expected identifier after const, but got '%s' instead" % _peek["literal"])
		return
	var name: String = _cur["literal"]
	if _constants.has(name):
		_fail(_cur, "duplicate const '%s'. Must use unique const names" % name)
		return
	if not _expect_peek(TPksToken.ASSIGN):
		_fail(_cur, "missing equals sign after const name '%s'" % name)
		return
	var sb: String = ""
	while true:
		if TOP_LEVEL_TOKENS.has(_peek["type"]) or _cur_is(TPksToken.EOF):
			break
		_next_token()
		if not sb.is_empty():
			sb += " "
		sb += _try_replace_with_constant(_cur["literal"])
	if sb.is_empty():
		_fail(initial, "missing value for const '%s'" % name)
		return
	_constants[name] = sb


static func _int_overflows(s: String) -> bool:
	var digits: String = s.trim_prefix("-")
	if digits.begins_with("0x") or digits.begins_with("0X"):
		return digits.substr(2).lstrip("0").length() > 16 or (digits.substr(2).lstrip("0").length() == 16 and "89abcdefABCDEF".contains(digits.substr(2).lstrip("0")[0]))
	digits = digits.lstrip("0")
	if digits.length() != 19:
		return digits.length() > 19
	return digits > ("9223372036854775808" if s.begins_with("-") else "9223372036854775807")


static func _parse_int(s: String) -> int:
	if s.begins_with("0x") or s.begins_with("0X"):
		return s.substr(2).hex_to_int()
	if s.begins_with("-0x"):
		return -s.substr(3).hex_to_int()
	return int(s)
