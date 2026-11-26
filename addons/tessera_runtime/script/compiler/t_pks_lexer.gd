class_name TPksLexer
extends RefCounted
## Lexer of the .pks language (port of poryscript/lexer/lexer.go). It keeps line numbers only.
## Several "..." in a row are joined with a newline; a string that spans several lines is an
## AUTOSTRING whose breaks become \n, \l or \p (an empty line is a new paragraph).

var _input: String
var _pos: int = 0
var _read_pos: int = 0
var _ch: String = ""
var _line: int = 1
var _queued: Array = []


func _init(input: String) -> void:
	_input = input
	_read_char()


func _read_char() -> void:
	var prev: String = _ch
	_ch = _input[_read_pos] if _read_pos < _input.length() else ""
	_pos = _read_pos
	if _read_pos < _input.length():
		_read_pos += 1
	else:
		_read_pos = _input.length() + 1
	if prev == "\n":
		_line += 1


func _peek_char() -> String:
	return _input[_read_pos] if _read_pos < _input.length() else ""


func next_token() -> Dictionary:
	if not _queued.is_empty():
		return _queued.pop_front()
	_skip_whitespace_and_comments()
	var tok: Dictionary
	match _ch:
		"*":
			tok = TPksToken.make(TPksToken.MUL, _ch, _line)
		"=":
			tok = _maybe_two("=", TPksToken.EQ, TPksToken.ASSIGN)
		"!":
			tok = _maybe_two("=", TPksToken.NEQ, TPksToken.NOT)
		"<":
			tok = _maybe_two("=", TPksToken.LTE, TPksToken.LT)
		">":
			tok = _maybe_two("=", TPksToken.GTE, TPksToken.GT)
		"&":
			tok = _maybe_two("&", TPksToken.AND, TPksToken.ILLEGAL)
		"|":
			tok = _maybe_two("|", TPksToken.OR, TPksToken.ILLEGAL)
		"(":
			tok = TPksToken.make(TPksToken.LPAREN, _ch, _line)
		")":
			tok = TPksToken.make(TPksToken.RPAREN, _ch, _line)
		"[":
			tok = TPksToken.make(TPksToken.LBRACKET, _ch, _line)
		"]":
			tok = TPksToken.make(TPksToken.RBRACKET, _ch, _line)
		",":
			tok = TPksToken.make(TPksToken.COMMA, _ch, _line)
		":":
			tok = TPksToken.make(TPksToken.COLON, _ch, _line)
		"\"":
			return _read_string_token()
		"`":
			var line: int = _line
			var raw: String = _read_raw()
			return TPksToken.make(TPksToken.RAWSTRING, raw, line, _line)
		"{":
			tok = TPksToken.make(TPksToken.LBRACE, _ch, _line)
		"}":
			tok = TPksToken.make(TPksToken.RBRACE, _ch, _line)
		"0":
			var line: int = _line
			if _peek_char() == "x":
				_read_char()
				_read_char()
				return TPksToken.make(TPksToken.INT, "0x" + _read_hex_number(), line, _line)
			return TPksToken.make(TPksToken.INT, _read_number(), line, _line)
		"":
			return TPksToken.make(TPksToken.EOF, "", _line)
		_:
			if _is_letter(_ch):
				var line: int = _line
				var literal: String = _read_identifier()
				tok = TPksToken.make(TPksToken.ident_type(literal), literal, line, _line)
				if _ch == "\"":
					_queued.append(_read_string_token())
					tok["type"] = TPksToken.STRINGTYPE
				return tok
			elif _is_digit(_ch) or (_ch == "-" and _is_digit(_peek_char())):
				var line: int = _line
				var literal: String = ""
				if _ch == "-":
					_read_char()
					literal = "-" + _read_number()
				else:
					literal = _read_number()
				return TPksToken.make(TPksToken.INT, literal, line, _line)
			tok = TPksToken.make(TPksToken.ILLEGAL, _ch, _line)
	_read_char()
	return tok


func _maybe_two(second: String, two_type: String, one_type: String) -> Dictionary:
	if _peek_char() == second:
		var first: String = _ch
		_read_char()
		return TPksToken.make(two_type, first + _ch, _line)
	return TPksToken.make(one_type, _ch, _line)


func _read_string_token() -> Dictionary:
	var line: int = _line
	var r: Array = _read_string()
	return TPksToken.make(TPksToken.AUTOSTRING if r[1] else TPksToken.STRING, r[0], line, r[2])


func _skip_whitespace() -> void:
	while _ch == " " or _ch == "\t" or _ch == "\n" or _ch == "\r":
		_read_char()


func _skip_whitespace_and_comments() -> void:
	_skip_whitespace()
	while _ch == "#" or (_ch == "/" and _peek_char() == "/"):
		_skip_to_next_line()
		_skip_whitespace()


func _skip_to_next_line() -> void:
	while _ch != "\n" and _ch != "":
		_read_char()
	_read_char()


func _read_identifier() -> String:
	var start: int = _pos
	while _is_letter(_ch) or (start != _pos and _is_digit(_ch)):
		_read_char()
	return _input.substr(start, _pos - start)


func _read_string() -> Array:
	var sb: String = ""
	var is_auto: bool = false
	var new_paragraph: bool = true
	var end_line: int = _line
	while _ch == "\"":
		if not sb.is_empty():
			sb += "\n"
		_read_char()
		while _ch != "\"" and _ch != "":
			if _ch == "\n" or _ch == "\r":
				var newlines: int = 0
				while true:
					while _ch == "\n" or _ch == "\r":
						if _ch == "\n":
							newlines += 1
						_read_char()
					while _ch == " " or _ch == "\t":
						_read_char()
					if _ch == "\n" or _ch == "\r":
						continue
					break
				if _ch == "\"" or _ch == "":
					break
				is_auto = true
				if newlines >= 2:
					sb += "\\p\n"
					new_paragraph = true
				elif new_paragraph:
					sb += "\\n\n"
					new_paragraph = false
				else:
					sb += "\\l\n"
				continue
			sb += _ch
			_read_char()
		_read_char()
		end_line = _line
		_skip_whitespace_and_comments()
	return [sb, is_auto, end_line]


func _read_raw() -> String:
	var sb: String = ""
	_read_char()
	while _ch != "`" and _ch != "":
		sb += _ch
		_read_char()
	_read_char()
	return sb.rstrip(" \t\n\r\v\f")


func _read_number() -> String:
	var start: int = _pos
	while _is_digit(_ch):
		_read_char()
	return _input.substr(start, _pos - start)


func _read_hex_number() -> String:
	var start: int = _pos
	while _ch != "" and "0123456789abcdefABCDEF".contains(_ch):
		_read_char()
	return _input.substr(start, _pos - start)


static func _is_letter(c: String) -> bool:
	if c.is_empty():
		return false
	if c == "_":
		return true
	var u: int = c.unicode_at(0)
	if (u >= 65 and u <= 90) or (u >= 97 and u <= 122):
		return true
	return u > 127 and (c.to_upper() != c.to_lower() or u >= 0x3040)


static func _is_digit(c: String) -> bool:
	return not c.is_empty() and c.unicode_at(0) >= 48 and c.unicode_at(0) <= 57
