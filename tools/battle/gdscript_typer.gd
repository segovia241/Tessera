extends RefCounted
## Rewrites dynamically typed GDScript into Tessera's typed form: removes comments, gives every
## variable, constant, parameter, loop variable and function an explicit type (`Variant` where the
## type cannot be read from the code) and makes non-void functions return on every path.

const TYPE_VARIANT: String = "Variant"
const KEYWORDS: PackedStringArray = ["if", "elif", "while", "for", "match", "func", "return", "not", "and", "or",
	"in", "is", "as", "await", "assert", "print", "preload", "load", "super", "self"]


class Header:
	extends RefCounted
	var line: int = 0
	var is_lambda: bool = false
	var name: String = ""
	var func_start: int = 0
	var params_open: int = 0
	var params_close: int = 0
	var colon: int = 0
	var return_type: String = ""
	var inline_body: String = ""
	var block_end: int = -1
	var body_indent: int = 0
	var returns_value: bool = false
	var terminates: bool = false


class Model:
	extends RefCounted
	var lines: PackedStringArray = PackedStringArray()
	var indents: PackedInt32Array = PackedInt32Array()
	var continuation: PackedByteArray = PackedByteArray()
	var headers: Array[Header] = []
	var class_name_text: String = ""


static var _var_regex: RegEx
static var _const_regex: RegEx
static var _for_regex: RegEx
static var _func_regex: RegEx
static var _call_regex: RegEx
static var _static_call_regex: RegEx
static var _int_regex: RegEx
static var _float_regex: RegEx
static var _as_regex: RegEx
static var _ctor_regex: RegEx
static var _class_name_regex: RegEx


static func _regexes() -> void:
	if _var_regex != null:
		return
	_var_regex = RegEx.create_from_string("^(\\t*(?:@[\\w]+(?:\\([^)]*\\))?\\s+)*(?:static\\s+)?var\\s+)([A-Za-z_]\\w*)\\s*(:=|=|:)?(.*)$")
	_const_regex = RegEx.create_from_string("^(\\t*(?:static\\s+)?const\\s+)([A-Za-z_]\\w*)\\s*(:=|=)(.*)$")
	_for_regex = RegEx.create_from_string("^(\\t*for\\s+)([A-Za-z_]\\w*)(\\s+in\\s+)(.*)$")
	_func_regex = RegEx.create_from_string("^\\t*(?:static\\s+)?func\\s+([A-Za-z_]\\w*)\\s*\\(")
	_call_regex = RegEx.create_from_string("(?<![\\w.])(?:self\\.|super\\.)?([A-Za-z_]\\w*)\\s*\\(")
	_static_call_regex = RegEx.create_from_string("(?<![\\w.])([A-Z]\\w*)\\.([A-Za-z_]\\w*)\\s*\\(")
	_int_regex = RegEx.create_from_string("^-?(?:0x[0-9a-fA-F_]+|0b[01_]+|[0-9_]+)$")
	_float_regex = RegEx.create_from_string("^-?(?:[0-9_]+\\.[0-9_]*(?:e[-+]?[0-9]+)?|[0-9_]+e[-+]?[0-9]+|\\.[0-9_]+)$")
	_as_regex = RegEx.create_from_string("\\sas\\s+([A-Za-z_][\\w.]*(?:\\[[\\w., ]+\\])?)\\s*\\)?$")
	_ctor_regex = RegEx.create_from_string("^([A-Z][\\w]*(?:\\.[A-Z][\\w]*)?)\\.new\\(")
	_class_name_regex = RegEx.create_from_string("^class_name\\s+([A-Za-z_]\\w*)")


static func _scan(line: String, depth: int) -> Array:
	var quote: String = ""
	var i: int = 0
	var size: int = line.length()
	while i < size:
		var c: String = line[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "#":
			return [line.substr(0, i), depth]
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth = maxi(depth - 1, 0)
		i += 1
	return [line, depth]


static func _match_close(code: String, open: int) -> int:
	var quote: String = ""
	var depth: int = 0
	var i: int = open
	while i < code.length():
		var c: String = code[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
			if depth == 0:
				return i
		i += 1
	return -1


static func _lambda_positions(code: String) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	var quote: String = ""
	var i: int = 0
	while i < code.length():
		var c: String = code[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "f" and code.substr(i, 4) == "func" and (i == 0 or not _is_ident(code[i - 1])):
			var j: int = i + 4
			while j < code.length() and code[j] == " ":
				j += 1
			if j < code.length() and code[j] == "(":
				result.append(i)
		i += 1
	return result


static func _is_ident(c: String) -> bool:
	return c == "_" or (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9")


static func _indent_of(line: String) -> int:
	var n: int = 0
	while n < line.length() and line[n] == "\t":
		n += 1
	return n


## Removes comment lines and trailing comments, collapses blank lines and fills emptied blocks.
static func strip_comments(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var depth: int = 0
	var blank_run: int = 0
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		var scanned: Array = _scan(raw, depth)
		var code: String = (scanned[0] as String).rstrip(" \t")
		depth = scanned[1]
		if code.strip_edges().is_empty():
			if raw.strip_edges().is_empty():
				blank_run += 1
				if blank_run <= 2 and not out.is_empty():
					out.append("")
			continue
		blank_run = 0
		out.append(code)
	while not out.is_empty() and out[out.size() - 1].is_empty():
		out.resize(out.size() - 1)
	return _fill_empty_blocks(out)


static func _fill_empty_blocks(lines: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var depth: int = 0
	for i: int in lines.size():
		var line: String = lines[i]
		var start_depth: int = depth
		depth = _scan(line, depth)[1]
		out.append(line)
		if start_depth > 0 or not line.ends_with(":"):
			continue
		var indent: int = _indent_of(line)
		var next: int = i + 1
		while next < lines.size() and lines[next].is_empty():
			next += 1
		if next >= lines.size() or _indent_of(lines[next]) <= indent:
			out.append("\t".repeat(indent + 1) + "pass")
	return out


static func analyze(text: String) -> Model:
	_regexes()
	var model: Model = Model.new()
	model.lines = strip_comments(text)
	var depth: int = 0
	for i: int in model.lines.size():
		var line: String = model.lines[i]
		model.indents.append(_indent_of(line))
		model.continuation.append(1 if depth > 0 else 0)
		depth = _scan(line, depth)[1]
		if line.ends_with(":") and not _lambda_positions(line).is_empty():
			depth = 0
		if model.class_name_text.is_empty():
			var found: RegExMatch = _class_name_regex.search(line)
			if found != null:
				model.class_name_text = found.get_string(1)
	for i: int in model.lines.size():
		_find_headers(model, i)
	for header: Header in model.headers:
		_measure_block(model, header)
	for header: Header in model.headers:
		_analyze_returns(model, header)
	return model


static func _find_headers(model: Model, index: int) -> void:
	var line: String = model.lines[index]
	if model.continuation[index] == 0:
		var named: RegExMatch = _func_regex.search(line)
		if named != null:
			var header: Header = _parse_header(line, line.find("func"), named.get_end() - 1)
			if header != null:
				header.line = index
				header.name = named.get_string(1)
				model.headers.append(header)
	for position: int in _lambda_positions(line):
		var open: int = line.find("(", position)
		var lambda: Header = _parse_header(line, position, open)
		if lambda != null:
			lambda.line = index
			lambda.is_lambda = true
			model.headers.append(lambda)


static func _parse_header(line: String, func_start: int, open: int) -> Header:
	var close: int = _match_close(line, open)
	if close < 0:
		return null
	var header: Header = Header.new()
	header.func_start = func_start
	header.params_open = open
	header.params_close = close
	var rest: int = close + 1
	var arrow: int = -1
	var i: int = rest
	while i < line.length() and line[i] == " ":
		i += 1
	if line.substr(i, 2) == "->":
		arrow = i
	var colon: int = line.find(":", rest)
	if colon < 0:
		return null
	if arrow >= 0:
		header.return_type = line.substr(arrow + 2, colon - arrow - 2).strip_edges()
	header.colon = colon
	header.inline_body = line.substr(colon + 1).strip_edges()
	return header


static func _measure_block(model: Model, header: Header) -> void:
	if not header.inline_body.is_empty():
		return
	var base: int = model.indents[header.line]
	var last: int = -1
	var i: int = header.line + 1
	while i < model.lines.size():
		if model.lines[i].is_empty():
			i += 1
			continue
		if model.indents[i] <= base and model.continuation[i] == 0:
			break
		if model.indents[i] <= base and header.is_lambda:
			break
		if last < 0:
			header.body_indent = model.indents[i]
		last = i
		i += 1
	header.block_end = last


static func _is_value_return(code: String) -> bool:
	var stripped: String = code.strip_edges()
	if not stripped.begins_with("return"):
		return false
	var rest: String = stripped.substr(6)
	return not rest.is_empty() and (rest[0] == " " or rest[0] == "(" or rest[0] == "[" or rest[0] == "{" or rest[0] == "\"")


static func _inline_returns(code: String) -> bool:
	var stripped: String = code.strip_edges()
	for keyword: String in ["if ", "elif ", "else:", "for ", "while "]:
		if stripped.begins_with(keyword):
			var colon: int = stripped.rfind(": return ")
			return colon > 0
	return false


static func _analyze_returns(model: Model, header: Header) -> void:
	if header.block_end < 0:
		header.returns_value = _is_value_return(header.inline_body)
		header.terminates = header.returns_value
		return
	var skip_until: int = -1
	for i: int in range(header.line + 1, header.block_end + 1):
		if i <= skip_until:
			continue
		var nested: Header = _block_lambda_at(model, i)
		if nested != null and nested.block_end > i:
			if _starts_with_return(model, i):
				header.returns_value = true
			skip_until = nested.block_end
			continue
		if model.continuation[i] == 1:
			continue
		if _is_value_return(model.lines[i]) or _inline_returns(model.lines[i]):
			header.returns_value = true
	header.terminates = _block_terminates(model, header.line + 1, header.block_end, header.body_indent)


static func _starts_with_return(model: Model, index: int) -> bool:
	return model.continuation[index] == 0 and _is_value_return(model.lines[index])


static func _block_lambda_at(model: Model, index: int) -> Header:
	for header: Header in model.headers:
		if header.line == index and header.is_lambda and header.block_end >= 0:
			return header
	return null


static func _statements(model: Model, from: int, to: int, indent: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for i: int in range(from, to + 1):
		if model.lines[i].is_empty() or model.continuation[i] == 1:
			continue
		if model.indents[i] == indent:
			result.append(i)
	return result


static func _block_terminates(model: Model, from: int, to: int, indent: int) -> bool:
	var statements: PackedInt32Array = _statements(model, from, to, indent)
	if statements.is_empty():
		return false
	var last: int = statements[statements.size() - 1]
	var text: String = model.lines[last].strip_edges()
	if text.begins_with("return"):
		return true
	if not (text.begins_with("else:") or text.begins_with("else :")):
		return false
	var position: int = statements.size() - 1
	while position >= 0:
		var clause: int = statements[position]
		var clause_text: String = model.lines[clause].strip_edges()
		var clause_end: int = to if position == statements.size() - 1 else statements[position + 1] - 1
		if not _clause_terminates(model, clause, clause_end, indent):
			return false
		if clause_text.begins_with("if ") or clause_text.begins_with("if("):
			return true
		if not (clause_text.begins_with("elif") or clause_text.begins_with("else")):
			return false
		position -= 1
	return false


static func _clause_terminates(model: Model, clause: int, clause_end: int, indent: int) -> bool:
	var text: String = model.lines[clause]
	var colon_return: int = text.find(": return")
	if colon_return > 0 and clause_end == clause:
		return true
	var body_indent: int = -1
	for i: int in range(clause + 1, clause_end + 1):
		if not model.lines[i].is_empty() and model.continuation[i] == 0:
			body_indent = model.indents[i]
			break
	if body_indent <= indent:
		return false
	return _block_terminates(model, clause + 1, clause_end, body_indent)


## Names of functions whose return value is used where GDScript resolves the call statically
## (`f(...)`, `self.f(...)`, `super.f(...)`, `SomeClass.f(...)` with a known class).
static func value_call_names(model: Model, classes: Dictionary, into: Dictionary) -> void:
	for i: int in model.lines.size():
		if model.lines[i].is_empty():
			continue
		var line: String = model.lines[i]
		var start: int = model.indents[i]
		var statement_start: bool = model.continuation[i] == 0
		for found: RegExMatch in _call_regex.search_all(line):
			var name: String = found.get_string(1)
			if KEYWORDS.has(name):
				continue
			if statement_start and found.get_start() == start:
				continue
			into[name] = true
		for found: RegExMatch in _static_call_regex.search_all(line):
			if not classes.has(found.get_string(1)):
				continue
			if statement_start and found.get_start() == start:
				continue
			into[found.get_string(2)] = true


static func infer_type(expression: String) -> String:
	_regexes()
	var text: String = expression.strip_edges()
	if text.is_empty():
		return TYPE_VARIANT
	var cast: RegExMatch = _as_regex.search(text)
	if cast != null and _match_close(text, 0) != text.length() - 1:
		return cast.get_string(1)
	if text.begins_with("&\""):
		return "StringName"
	if text.begins_with("^\""):
		return "NodePath"
	if (text.begins_with("\"") or text.begins_with("'")) and _string_end(text) == text.length() - 1:
		return "String"
	if text == "true" or text == "false":
		return "bool"
	if _int_regex.search(text) != null:
		return "int"
	if _float_regex.search(text) != null:
		return "float"
	if text.begins_with("[") and _match_close(text, 0) == text.length() - 1:
		return "Array"
	if text.begins_with("{") and _match_close(text, 0) == text.length() - 1:
		return "Dictionary"
	var ctor: RegExMatch = _ctor_regex.search(text)
	if ctor != null and _match_close(text, ctor.get_end() - 1) == text.length() - 1:
		return ctor.get_string(1)
	for builtin: String in ["PackedStringArray", "PackedInt32Array", "PackedInt64Array", "PackedFloat32Array",
			"PackedFloat64Array", "PackedByteArray", "Vector2", "Vector2i", "Vector3", "Vector3i", "Color",
			"Rect2", "Rect2i", "StringName", "String", "Callable", "RegEx"]:
		if text.begins_with(builtin + "(") and _match_close(text, builtin.length()) == text.length() - 1:
			return builtin
	for conversion: Array in [["int(", "int"], ["float(", "float"], ["str(", "String"], ["bool(", "bool"]]:
		var prefix: String = conversion[0]
		if text.begins_with(prefix) and _match_close(text, prefix.length() - 1) == text.length() - 1:
			return conversion[1]
	return TYPE_VARIANT


static func _string_end(text: String) -> int:
	var quote: String = text[0]
	var i: int = 1
	while i < text.length():
		if text[i] == "\\":
			i += 2
			continue
		if text[i] == quote:
			return i
		i += 1
	return -1


static func _split_top_level(text: String) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	var quote: String = ""
	var depth: int = 0
	var start: int = 0
	var i: int = 0
	while i < text.length():
		var c: String = text[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
		elif c == "," and depth == 0:
			parts.append(text.substr(start, i - start))
			start = i + 1
		i += 1
	parts.append(text.substr(start))
	return parts


static func _top_level_index(text: String, token: String) -> int:
	var quote: String = ""
	var depth: int = 0
	var i: int = 0
	while i < text.length():
		var c: String = text[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			depth -= 1
		elif depth == 0 and text.substr(i, token.length()) == token:
			return i
		i += 1
	return -1


static func type_params(params: String) -> String:
	if params.strip_edges().is_empty():
		return ""
	var typed: PackedStringArray = PackedStringArray()
	for raw: String in _split_top_level(params):
		var param: String = raw.strip_edges()
		if param.is_empty():
			continue
		if param.begins_with("..."):
			typed.append(param if param.contains(":") else param + ": Array")
			continue
		var inferred: int = _top_level_index(param, ":=")
		var colon: int = _top_level_index(param, ":")
		var equals: int = _top_level_index(param, "=")
		if inferred >= 0:
			var default_value: String = param.substr(inferred + 2).strip_edges()
			typed.append("%s: %s = %s" % [param.substr(0, inferred).strip_edges(), infer_type(default_value), default_value])
		elif colon >= 0 and (equals < 0 or colon < equals):
			typed.append(param)
		elif equals >= 0:
			typed.append("%s: %s = %s" % [param.substr(0, equals).strip_edges(), TYPE_VARIANT, param.substr(equals + 1).strip_edges()])
		else:
			typed.append("%s: %s" % [param, TYPE_VARIANT])
	return ", ".join(typed)


static func _return_type_for(header: Header, forced: Dictionary) -> String:
	if not header.return_type.is_empty():
		return header.return_type
	if not header.is_lambda:
		match header.name:
			"_init", "_static_init", "_ready", "_process", "_physics_process", "_notification":
				return "void"
			"_to_string":
				return "String"
	if header.returns_value:
		return TYPE_VARIANT
	if not header.is_lambda and forced.has(header.name):
		return TYPE_VARIANT
	return "void"


static func _rewrite_header(line: String, header: Header, forced: Dictionary) -> String:
	var params: String = line.substr(header.params_open + 1, header.params_close - header.params_open - 1)
	var return_type: String = _return_type_for(header, forced)
	var before: String = line.substr(0, header.params_open + 1)
	var after: String = line.substr(header.colon)
	return before + type_params(params) + ") -> " + return_type + after


static func _rewrite_statement(line: String) -> String:
	var var_match: RegExMatch = _var_regex.search(line)
	if var_match != null:
		var head: String = var_match.get_string(1) + var_match.get_string(2)
		var op: String = var_match.get_string(3)
		var rest: String = var_match.get_string(4)
		if op == ":=":
			return "%s: %s = %s" % [head, infer_type(rest), rest.strip_edges()]
		if op == "=":
			return "%s: %s = %s" % [head, TYPE_VARIANT, rest.strip_edges()]
		if op == ":":
			if rest.strip_edges().is_empty():
				return head + ": " + TYPE_VARIANT + ":"
			return line
		if rest.strip_edges().is_empty():
			return head + ": " + TYPE_VARIANT
		return line
	var const_match: RegExMatch = _const_regex.search(line)
	if const_match != null:
		var value: String = const_match.get_string(4).strip_edges()
		return "%s%s: %s = %s" % [const_match.get_string(1), const_match.get_string(2), infer_type(value), value]
	var for_match: RegExMatch = _for_regex.search(line)
	if for_match != null:
		var iterable: String = for_match.get_string(4)
		var loop_type: String = TYPE_VARIANT
		if iterable.begins_with("range(") or iterable.ends_with(".size():") or _int_regex.search(iterable.trim_suffix(":").strip_edges()) != null:
			loop_type = "int"
		return "%s%s: %s%s%s" % [for_match.get_string(1), for_match.get_string(2), loop_type, for_match.get_string(3), iterable]
	return line


## The typed source of `model`. `forced` holds the names of functions that must return `Variant`
## even when they never return a value (their value is used somewhere).
static func emit(model: Model, forced: Dictionary) -> String:
	var by_line: Dictionary[int, Array] = {}
	for header: Header in model.headers:
		if not by_line.has(header.line):
			by_line[header.line] = []
		by_line[header.line].append(header)
	var appended: Dictionary[int, Array] = {}
	for header: Header in model.headers:
		if header.block_end < 0 or header.terminates:
			continue
		if _return_type_for(header, forced) != TYPE_VARIANT:
			continue
		if not appended.has(header.block_end):
			appended[header.block_end] = []
		appended[header.block_end].append(header.body_indent)
	var out: PackedStringArray = PackedStringArray()
	for i: int in model.lines.size():
		var line: String = model.lines[i]
		if by_line.has(i):
			var headers: Array = by_line[i]
			headers.sort_custom(func(a: Header, b: Header) -> bool: return a.func_start > b.func_start)
			for header: Header in headers:
				line = _rewrite_header(line, header, forced)
		if model.continuation[i] == 0 and not line.is_empty():
			line = _rewrite_statement(line)
		out.append(line)
		if appended.has(i):
			var indents: Array = appended[i]
			indents.sort()
			indents.reverse()
			for indent: int in indents:
				out.append("\t".repeat(indent) + "return null")
	return "\n".join(out) + "\n"
