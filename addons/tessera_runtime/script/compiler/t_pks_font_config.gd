class_name TPksFontConfig
extends RefCounted
## Font widths and text replacements for format("...") in .pks scripts (port of
## poryscript/parser/formattext.go, without its width lint), read from config/font_config.json.

const TEST_FONT_ID: String = "TEST"

var default_font_id: String = ""
var fonts: Dictionary = {}
var text_replacements: Array = []
var _compiled: Array = []
var loaded: bool = false


static func load_file(path: String) -> TPksFontConfig:
	var fc: TPksFontConfig = TPksFontConfig.new()
	if path.is_empty() or not FileAccess.file_exists(path):
		return fc
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		fc.setup(data)
	return fc


func setup(data: Dictionary) -> void:
	default_font_id = String(data.get("defaultFontId", ""))
	fonts = data.get("fonts", {})
	text_replacements = data.get("textReplacements", [])
	_compiled.clear()
	for translation: Variant in text_replacements:
		var c: Dictionary = {"literal": "", "regex": null, "replacement": String(translation.get("replacement", ""))}
		if bool(translation.get("regex", false)):
			var re: RegEx = RegEx.new()
			if re.compile(String(translation.get("pattern", ""))) == OK:
				c["regex"] = re
		else:
			c["literal"] = String(translation.get("pattern", ""))
		_compiled.append(c)
	loaded = true


func apply_text_replacements(text: String) -> String:
	for c: Variant in _compiled:
		if c["regex"] != null:
			text = (c["regex"] as RegEx).sub(text, c["replacement"], true)
		elif not String(c["literal"]).is_empty():
			text = text.replace(c["literal"], c["replacement"])
	return text


func font(font_id: String) -> Dictionary:
	return fonts.get(font_id, {})


func is_font_id_valid(font_id: String) -> bool:
	return fonts.has(font_id)


func format_text(text: String, max_width: int, cursor_overlap_width: int, font_id: String, num_lines: int) -> Array:
	if not is_font_id_valid(font_id) and font_id.length() > 0 and font_id != TEST_FONT_ID:
		var keys: Array = fonts.keys()
		keys.sort()
		var ids: String = "[" + " ".join(keys) + "]"
		return ["", "unknown fontID '%s' used in format(). List of valid fontIDs are '%s'" % [font_id, ids]]
	text = text.replace("\n", " ")
	var formatted: String = ""
	var cur_line: String = ""
	var cur_width: int = 0
	var cur_line_num: int = 0
	var is_first_word: bool = true
	var space_width: int = _rune_width(" ", font_id)
	var nw: Array = _next_word(text)
	var pos: int = nw[0]
	var word: String = nw[1]
	if word.is_empty():
		return [formatted, ""]
	while word.length() > 0:
		var nx: Array = _next_word(text.substr(pos))
		pos += int(nx[0])
		var next_word: String = nx[1]
		if _is_line_break(word):
			cur_width = 0
			formatted += cur_line
			if word == "\\N":
				formatted += "\\n" if cur_line_num < num_lines - 1 else "\\l"
			else:
				formatted += word
			formatted += "\n"
			if word == "\\p":
				cur_line_num = 0
			else:
				cur_line_num += 1
			is_first_word = true
			cur_line = ""
		else:
			var word_width: int = _word_width(word, font_id)
			var next_word_width: int = word_width
			if not is_first_word:
				next_word_width += space_width
			var next_width: int = cur_width + next_word_width
			if next_word.length() > 0 and (cur_line_num >= num_lines - 1 or next_word == "\\p"):
				next_width += cursor_overlap_width
			if next_width > max_width and cur_line.length() > 0:
				formatted += cur_line
				formatted += "\\l" if cur_line_num >= num_lines - 1 else "\\n"
				cur_line_num += 1
				formatted += "\n"
				is_first_word = false
				cur_line = word
				cur_width = word_width
			else:
				cur_width += next_word_width
				if not is_first_word:
					cur_line += " "
				cur_line += word
				is_first_word = false
		word = next_word
	if cur_line.length() > 0:
		formatted += cur_line
	return [formatted, ""]


func _next_word(text: String) -> Array:
	var escape: bool = false
	var end_pos: int = 0
	var start_pos: int = 0
	var found_non_space: bool = false
	var found_regular: bool = false
	var end_on_next: bool = false
	var level: int = 0
	for pos: int in text.length():
		var c: String = text[pos]
		if end_on_next:
			return [pos, text.substr(start_pos, pos - start_pos)]
		if escape and (c == "l" or c == "n" or c == "p" or c == "N"):
			if found_regular:
				return [end_pos, text.substr(start_pos, end_pos - start_pos)]
			end_on_next = true
		elif c == "\\" and level == 0:
			escape = true
			if not found_regular:
				start_pos = pos
			found_non_space = true
			end_pos = pos
		else:
			if c == " ":
				if found_non_space and level == 0:
					return [pos, text.substr(start_pos, pos - start_pos)]
			else:
				if not found_non_space:
					start_pos = pos
				found_regular = true
				found_non_space = true
				if c == "{":
					level += 1
				elif c == "}":
					if level > 0:
						level -= 1
			escape = false
	if not found_non_space:
		return [text.length(), ""]
	return [text.length(), text.substr(start_pos)]


static func _is_line_break(word: String) -> bool:
	return word == "\\n" or word == "\\l" or word == "\\p" or word == "\\N"


func _word_width(word: String, font_id: String) -> int:
	var width: int = 0
	var re: RegEx = RegEx.new()
	re.compile("{[^}]*}")
	for m: RegExMatch in re.search_all(word):
		width += _control_code_width(m.get_string(), font_id)
	word = re.sub(word, "", true)
	for c: String in word:
		width += _rune_width(c, font_id)
	return width


func _rune_width(c: String, font_id: String) -> int:
	if font_id == TEST_FONT_ID:
		return 10
	return _width(c, font_id)


func _control_code_width(code: String, font_id: String) -> int:
	if font_id == TEST_FONT_ID:
		return 100
	return _width(code, font_id)


func _width(value: String, font_id: String) -> int:
	if not fonts.has(font_id):
		return 0
	var widths: Dictionary = fonts[font_id].get("widths", {})
	if widths.has(value):
		return int(widths[value])
	return int(widths.get("default", 0))
