class_name JSRegExp
extends RefCounted

var source: String
var flags: String
var global: bool
var _re: RegEx


func _init(pattern: String = "", f: String = "") -> void:
	source = pattern
	flags = f
	global = f.contains("g")
	var prefix: String = ""
	if f.contains("i"):
		prefix += "i"
	if f.contains("m"):
		prefix += "m"
	if f.contains("s"):
		prefix += "s"
	_re = RegEx.new()
	var err: Error = _re.compile(("(?%s)" % prefix if not prefix.is_empty() else "") + _to_pcre(pattern))
	if err != OK:
		push_error("Invalid RegExp: /%s/%s" % [pattern, f])


func test(s: Variant) -> bool:
	return _re.search(JS.string(s)) != null


func exec(s: Variant) -> Variant:
	var m: RegExMatch = _re.search(JS.string(s))
	if m == null:
		return JS.NULL
	var out: Array = []
	for i: int in m.get_group_count() + 1:
		var g: String = m.get_string(i)
		if m.get_start(i) >= 0:
			out.append(g)
		else:
			out.append(null)
	return out


func match_all(s: Variant) -> Variant:
	if not global:
		return exec(s)
	var out: Array = []
	for m: RegExMatch in _re.search_all(JS.string(s)):
		out.append(m.get_string())
	if out.is_empty():
		return JS.NULL
	return out


func replace(s: String, replacement: Variant) -> String:
	var out: String = ""
	var last: int = 0
	var matches: Array = _re.search_all(s) if global else ([_re.search(s)] if _re.search(s) != null else [])
	for m: RegExMatch in matches:
		out += s.substr(last, m.get_start() - last)
		if replacement is Callable or replacement is JSFunction:
			var args: Array = []
			for i: int in m.get_group_count() + 1:
				args.append(m.get_string(i))
			args.append(m.get_start())
			args.append(s)
			out += JS.string(JS.call_fn(replacement, null, args))
		else:
			var r: String = JS.string(replacement)
			r = r.replace("$&", m.get_string())
			for i: int in range(m.get_group_count(), 0, -1):
				r = r.replace("$%d" % i, m.get_string(i))
			out += r
		last = m.get_end()
	return out + s.substr(last)


func split(s: String) -> Array:
	var out: Array = []
	var last: int = 0
	for m: RegExMatch in _re.search_all(s):
		if m.get_end() == m.get_start() and m.get_start() == last and last != 0:
			continue
		out.append(s.substr(last, m.get_start() - last))
		last = m.get_end()
	out.append(s.substr(last))
	return out


static func _to_pcre(p: String) -> String:
	var re: RegEx = RegEx.create_from_string("\\\\u\\{([0-9a-fA-F]+)\\}|\\\\u([0-9a-fA-F]{4})")
	var out: String = ""
	var last: int = 0
	for m: RegExMatch in re.search_all(p):
		var start: int = m.get_start()
		var backslashes: int = 0
		var k: int = start - 1
		while k >= 0 and p[k] == "\\":
			backslashes += 1
			k -= 1
		if backslashes % 2 == 1:
			continue
		out += p.substr(last, start - last)
		var hex: String = m.get_string(1) if m.get_string(1) != "" else m.get_string(2)
		out += "\\x{%s}" % hex
		last = m.get_end()
	return out + p.substr(last)
