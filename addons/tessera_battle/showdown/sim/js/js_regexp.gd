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
	var err: Variant = _re.compile(("(?%s)" % prefix if not prefix.is_empty() else "") + _to_pcre(pattern))
	if err != OK:
		push_error("RegExp inválida: /%s/%s" % [pattern, f])


func test(s: Variant) -> bool:
	return _re.search(JS.string(s)) != null


func exec(s: Variant) -> Variant:
	var m: Variant = _re.search(JS.string(s))
	if m == null:
		return JS.NULL
	var out: Array = []
	for i: Variant in m.get_group_count() + 1:
		var g: Variant = m.get_string(i)
		out.append(g if m.get_start(i) >= 0 else null)
	return out


func match_all(s: Variant) -> Variant:
	if not global:
		return exec(s)
	var out: Array = []
	for m: Variant in _re.search_all(JS.string(s)):
		out.append(m.get_string())
	return out if not out.is_empty() else JS.NULL


func replace(s: String, replacement: Variant) -> String:
	var out: String = ""
	var last: int = 0
	var matches: Array = _re.search_all(s) if global else ([_re.search(s)] if _re.search(s) != null else [])
	for m: RegExMatch in matches:
		out += s.substr(last, m.get_start() - last)
		if replacement is Callable or replacement is JSFunction:
			var args: Array = []
			for i: Variant in m.get_group_count() + 1:
				args.append(m.get_string(i))
			args.append(m.get_start())
			args.append(s)
			out += JS.string(JS.call_fn(replacement, null, args))
		else:
			var r: Variant = JS.string(replacement)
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
	var re: Variant = RegEx.create_from_string("\\\\u\\{([0-9a-fA-F]+)\\}|\\\\u([0-9a-fA-F]{4})")
	var out: String = ""
	var last: int = 0
	for m: Variant in re.search_all(p):
		var start: Variant = m.get_start()
		var backslashes: int = 0
		var k: Variant = start - 1
		while k >= 0 and p[k] == "\\":
			backslashes += 1
			k -= 1
		if backslashes % 2 == 1:
			continue
		out += p.substr(last, start - last)
		var hex: Variant = m.get_string(1) if m.get_string(1) != "" else m.get_string(2)
		out += "\\x{%s}" % hex
		last = m.get_end()
	return out + p.substr(last)
