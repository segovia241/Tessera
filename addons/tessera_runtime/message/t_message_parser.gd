class_name TMessageParser
extends RefCounted
## Turns a message text into the list of things the box does with it: letters, line breaks, new
## pages, pauses, waits for a press and colour changes. Line breaks are a newline or the two
## characters `\n` or `\l`; a new page is a form feed, `\p` or an empty line. Codes go in braces:
## {PAUSE 30}, {WAIT}, {COLOR RED}, {SHADOW LIGHT_RED}. Codes of the GBA games that mean nothing
## here are dropped; anything else in braces is printed as written.

const CHAR: int = 0
const NEWLINE: int = 1
const PAGE: int = 2
const PAUSE: int = 3
const WAIT: int = 4
const COLOR: int = 5
const SHADOW: int = 6

const DEFAULT_COLOR: String = "DEFAULT"
const IGNORED_PREFIXES: PackedStringArray = ["FONT", "RESET_FONT", "PLAY_", "HIGHLIGHT", "PALETTE", "SHIFT_",
	"CLEAR", "SKIP", "MIN_LETTER_SPACING", "JPN", "ENG", "PAUSE_MUSIC", "RESUME_MUSIC", "WAIT_SE", "ESCAPE",
	"COLOR_HIGHLIGHT_SHADOW", "SPEED", "SIZE"]


class Op:
	extends RefCounted
	var kind: int = CHAR
	var code: int = 0
	var number: int = 0
	var name: String = ""

	func _init(p_kind: int, p_code: int = 0, p_number: int = 0, p_name: String = "") -> void:
		kind = p_kind
		code = p_code
		number = p_number
		name = p_name


static func normalize(text: String) -> String:
	var out: String = text.replace("\r\n", "\n").replace("\r", "\n")
	out = out.replace("\\p", "\f").replace("\\n", "\n").replace("\\l", "\n")
	while out.contains("\n\n\n"):
		out = out.replace("\n\n\n", "\n\n")
	out = out.replace("\n\n", "\f")
	out = out.replace("\n\f", "\f").replace("\f\n", "\f")
	return out


static func parse(text: String) -> Array[Op]:
	var source: String = normalize(text)
	var ops: Array[Op] = []
	var i: int = 0
	var length: int = source.length()
	while i < length:
		var c: String = source[i]
		if c == "\n":
			ops.append(Op.new(NEWLINE))
		elif c == "\f":
			ops.append(Op.new(PAGE))
		elif c == "{":
			var close: int = source.find("}", i + 1)
			var op: Op = _code(source.substr(i + 1, close - i - 1)) if close > i else null
			if close > i and op != null:
				if op.kind >= 0:
					ops.append(op)
				i = close + 1
				continue
			ops.append(Op.new(CHAR, c.unicode_at(0)))
		else:
			ops.append(Op.new(CHAR, c.unicode_at(0)))
		i += 1
	while not ops.is_empty() and (ops[ops.size() - 1].kind == NEWLINE or ops[ops.size() - 1].kind == PAGE):
		ops.remove_at(ops.size() - 1)
	return ops


## The text without codes, pages and line breaks joined by spaces.
static func plain(text: String) -> String:
	var out: String = ""
	for op: Op in parse(text):
		if op.kind == CHAR:
			out += char(op.code)
		elif op.kind == NEWLINE or op.kind == PAGE:
			out += " "
	return out


static func _code(inside: String) -> Op:
	var body: String = inside.strip_edges()
	if body.is_empty() or body != body.to_upper():
		return null
	if body == "WAIT" or body == "PAUSE_UNTIL_PRESS":
		return Op.new(WAIT)
	var argument: String = _argument(body, "PAUSE")
	if argument.is_valid_int():
		return Op.new(PAUSE, 0, maxi(0, argument.to_int()))
	argument = _argument(body, "COLOR")
	if not argument.is_empty() and not body.begins_with("COLOR_HIGHLIGHT"):
		return Op.new(COLOR, 0, 0, argument)
	argument = _argument(body, "SHADOW")
	if not argument.is_empty():
		return Op.new(SHADOW, 0, 0, argument)
	for prefix: String in IGNORED_PREFIXES:
		if body.begins_with(prefix):
			return Op.new(-1)
	return null


static func _argument(body: String, word: String) -> String:
	if not body.begins_with(word) or body.length() <= word.length() + 1:
		return ""
	var separator: String = body[word.length()]
	if separator != " " and separator != "_":
		return ""
	return body.substr(word.length() + 1).strip_edges().replace(" ", "_")
