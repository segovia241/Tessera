class_name JS
extends RefCounted

static var global_obj: Dictionary = {"Config": NULL}

static var modules: Dictionary = {}


static var _json_cache: Dictionary = {}


static func require(path: Variant) -> Variant:
	var p: Variant = string(path).trim_suffix(".ts").trim_suffix(".js")
	if modules.has(p):
		return modules[p]
	if p.ends_with(".json"):
		if not _json_cache.has(p):
			var text: Variant = FileAccess.get_file_as_string("res://addons/tessera_battle/showdown/data/showdown".path_join(p))
			if text.is_empty():
				throw_error("require: no existe " + p)
				return NULL
			_json_cache[p] = json_parse(text)
		return _json_cache[p]
	var m: Variant = PSRequireRegistry.module(p)
	if m != null:
		return m
	throw_error("require: módulo no portado: " + p)
	return NULL


static func resolve_path(dir: String, rel: Variant) -> String:
	return dir.path_join(string(rel)).simplify_path()


static func error(msg: Variant, name: String = "Error") -> Dictionary:
	return {"message": string(msg), "name": name}


static func deep_equal(a: Variant, b: Variant, _memo: Array = []) -> bool:
	if typeof(a) != typeof(b):
		return is_number(a) and is_number(b) and float(a) == float(b)
	match typeof(a):
		TYPE_ARRAY:
			if is_same(a, b):
				return true
			if a.size() != b.size():
				return false
			if _in_memo(_memo, a, b):
				return true
			_memo.append([a, b])
			for i: int in a.size():
				if not deep_equal(a[i], b[i], _memo):
					return false
			return true
		TYPE_DICTIONARY, TYPE_OBJECT:
			if is_same(a, b):
				return true
			if typeof(a) == TYPE_OBJECT and (a == null or b == null or a.get_script() != b.get_script()):
				return false
			if _in_memo(_memo, a, b):
				return true
			var ka: Variant = keys(a)
			var kb: Variant = keys(b)
			if ka.size() != kb.size():
				return false
			_memo.append([a, b])
			for k: Variant in ka:
				if not deep_equal(getp(a, k), getp(b, k), _memo):
					return false
			return true
	return seq(a, b)


static func _in_memo(memo: Array, a: Variant, b: Variant) -> bool:
	for p: Variant in memo:
		if is_same(p[0], a) and is_same(p[1], b):
			return true
	return false


static var NULL: PackedByteArray = PackedByteArray()

const _INT_LIMIT: float = 9007199254740992.0

const RENAMED: Dictionary = {
	"self": "self_", "class": "class_", "func": "func_", "var": "var_", "const": "const_", "signal": "signal_",
	"static": "static_", "extends": "extends_", "in": "in_", "is": "is_", "as": "as_", "not": "not_", "and": "and_",
	"or": "or_", "match": "match_", "when": "when_", "enum": "enum_", "pass": "pass_", "return": "return_",
	"break": "break_", "continue": "continue_", "if": "if_", "elif": "elif_", "else": "else_", "for": "for_",
	"while": "while_", "await": "await_", "yield": "yield_", "super": "super_", "void": "void_", "assert": "assert_",
	"breakpoint": "breakpoint_", "preload": "preload_", "class_name": "class_name_", "namespace": "namespace_",
	"trait": "trait_", "get": "get_", "set": "set_", "free": "free_", "call": "call_", "callv": "callv_",
	"connect": "connect_", "disconnect": "disconnect_", "emit_signal": "emit_signal_", "notification": "notification_",
	"get_class": "get_class_", "is_class": "is_class_", "has_method": "has_method_", "to_string": "to_string_",
	"script": "script_", "get_script": "get_script_", "set_script": "set_script_", "tr": "tr_", "null": "null_",
	"true": "true_", "false": "false_", "PI": "PI_", "TAU": "TAU_", "INF": "INF_", "NAN": "NAN_",
}


static func member(k: String) -> String:
	return RENAMED.get(k, k)


static func is_null(v: Variant) -> bool:
	return typeof(v) == TYPE_PACKED_BYTE_ARRAY


static func nullish(v: Variant) -> bool:
	return v == null or typeof(v) == TYPE_PACKED_BYTE_ARRAY


static func truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_PACKED_BYTE_ARRAY:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT:
			return v != 0
		TYPE_FLOAT:
			return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return not String(v).is_empty()
	return true


static func seq(a: Variant, b: Variant) -> bool:
	var ta: Variant = typeof(a)
	var tb: Variant = typeof(b)
	if ta == tb:
		match ta:
			TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY:
				return is_same(a, b)
			TYPE_FLOAT:
				return a == b
		return a == b
	if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT):
		return float(a) == float(b)
	if (ta == TYPE_STRING or ta == TYPE_STRING_NAME) and (tb == TYPE_STRING or tb == TYPE_STRING_NAME):
		return String(a) == String(b)
	return false


static func sne(a: Variant, b: Variant) -> bool:
	return not seq(a, b)


static func leq(a: Variant, b: Variant) -> bool:
	if nullish(a) or nullish(b):
		return nullish(a) and nullish(b)
	if is_number(a) and (b is String or b is StringName):
		return float(a) == to_num(b)
	if is_number(b) and (a is String or a is StringName):
		return float(b) == to_num(a)
	if a is bool or b is bool:
		return to_num(a) == to_num(b)
	return seq(a, b)


static func is_number(v: Variant) -> bool:
	var t: Variant = typeof(v)
	return t == TYPE_INT or t == TYPE_FLOAT


static func is_string(v: Variant) -> bool:
	var t: Variant = typeof(v)
	return t == TYPE_STRING or t == TYPE_STRING_NAME


static func type_of(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "undefined"
		TYPE_BOOL:
			return "boolean"
		TYPE_INT, TYPE_FLOAT:
			return "number"
		TYPE_STRING, TYPE_STRING_NAME:
			return "string"
		TYPE_CALLABLE:
			return "function"
		TYPE_OBJECT:
			return "function" if v is JSFunction else "object"
	return "object"


static func num(v: Variant) -> Variant:
	if typeof(v) == TYPE_FLOAT and v == floorf(v) and absf(v) < _INT_LIMIT:
		return int(v)
	return v


static func div(a: Variant, b: Variant) -> Variant:
	var fb: float = float(to_num(b))
	var fa: float = float(to_num(a))
	if fb == 0.0:
		if fa == 0.0 or is_nan(fa):
			return NAN
		return INF if (fa > 0.0) == (1.0 / fb > 0.0) else -INF
	return num(fa / fb)


static func mod(a: Variant, b: Variant) -> Variant:
	if typeof(a) == TYPE_INT and typeof(b) == TYPE_INT and b != 0:
		return a % b
	return num(fmod(float(to_num(a)), float(to_num(b))))


static func add(a: Variant, b: Variant) -> Variant:
	if is_string(a) or is_string(b) or (typeof(a) in [TYPE_ARRAY, TYPE_OBJECT, TYPE_DICTIONARY]) or (typeof(b) in [TYPE_ARRAY, TYPE_OBJECT, TYPE_DICTIONARY]):
		return string(a) + string(b)
	return num(to_num(a) + to_num(b))


static func to_num(v: Variant) -> Variant:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return v
		TYPE_BOOL:
			return 1 if v else 0
		TYPE_NIL:
			return NAN
		TYPE_PACKED_BYTE_ARRAY:
			return 0
		TYPE_STRING, TYPE_STRING_NAME:
			var s: Variant = String(v).strip_edges()
			if s.is_empty():
				return 0
			if s.is_valid_int():
				return s.to_int()
			if s.is_valid_float():
				return num(s.to_float())
			if s == "Infinity":
				return INF
			if s == "-Infinity":
				return -INF
			return NAN
	return NAN


static func parse_int(v: Variant, radix: int = 10) -> Variant:
	var s: Variant = string(v).strip_edges()
	var sign: int = 1
	if s.begins_with("-"):
		sign = -1
		s = s.substr(1)
	elif s.begins_with("+"):
		s = s.substr(1)
	var digits: String = ""
	for ch: Variant in s:
		var d: int = "0123456789abcdefghijklmnopqrstuvwxyz".find(ch.to_lower())
		if d < 0 or d >= radix:
			break
		digits += ch
	if digits.is_empty():
		return NAN
	return sign * (digits.to_int() if radix == 10 else digits.hex_to_int() if radix == 16 else digits.bin_to_int())


static func parse_float(v: Variant) -> Variant:
	var s: Variant = string(v).strip_edges()
	var end: int = 0
	var seen_dot: bool = false
	var seen_digit: bool = false
	while end < s.length():
		var c: Variant = s[end]
		if c >= "0" and c <= "9":
			seen_digit = true
		elif c == "." and not seen_dot:
			seen_dot = true
		elif (c == "-" or c == "+") and end == 0:
			pass
		else:
			break
		end += 1
	if not seen_digit:
		return NAN
	return num(s.substr(0, end).to_float())


static func is_nan_(v: Variant) -> bool:
	var n: Variant = to_num(v)
	return typeof(n) == TYPE_FLOAT and is_nan(n)


static func is_integer(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == floorf(v) and not is_inf(v))


static func floor_(v: Variant) -> Variant:
	var f: float = float(to_num(v))
	return int(floor(f)) if absf(f) < _INT_LIMIT else f


static func ceil_(v: Variant) -> Variant:
	var f: float = float(to_num(v))
	return int(ceil(f)) if absf(f) < _INT_LIMIT else f


static func round_(v: Variant) -> Variant:
	var f: float = float(to_num(v))
	return int(floor(f + 0.5)) if absf(f) < _INT_LIMIT else f


static func trunc_(v: Variant) -> Variant:
	var f: float = float(to_num(v))
	return int(f) if absf(f) < _INT_LIMIT else f


static func max_(...args: Array) -> Variant:
	if args.is_empty():
		return -INF
	var best: Variant = to_num(args[0])
	for i: int in range(1, args.size()):
		var n: Variant = to_num(args[i])
		if is_nan_(n):
			return NAN
		if n > best:
			best = n
	return best


static func min_(...args: Array) -> Variant:
	if args.is_empty():
		return INF
	var best: Variant = to_num(args[0])
	for i: int in range(1, args.size()):
		var n: Variant = to_num(args[i])
		if is_nan_(n):
			return NAN
		if n < best:
			best = n
	return best


static func to_uint32(v: Variant) -> int:
	var f: float = float(to_num(v))
	if is_nan(f) or is_inf(f):
		return 0
	var i: Variant = int(f) if absf(f) < _INT_LIMIT else int(fmod(f, 4294967296.0))
	return i & 0xFFFFFFFF


static func to_int32(v: Variant) -> int:
	var u: Variant = to_uint32(v)
	return u - 0x100000000 if u >= 0x80000000 else u


static func urshift(a: Variant, b: Variant) -> int:
	return to_uint32(a) >> (int(to_num(b)) & 31)


static func rshift(a: Variant, b: Variant) -> int:
	return to_int32(a) >> (int(to_num(b)) & 31)


static func lshift(a: Variant, b: Variant) -> int:
	return to_int32(to_int32(a) << (int(to_num(b)) & 31))


static func bit_and(a: Variant, b: Variant) -> int:
	return to_int32(to_int32(a) & to_int32(b))


static func bit_or(a: Variant, b: Variant) -> int:
	return to_int32(to_int32(a) | to_int32(b))


static func bit_xor(a: Variant, b: Variant) -> int:
	return to_int32(to_int32(a) ^ to_int32(b))


static func string(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "undefined"
		TYPE_PACKED_BYTE_ARRAY:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return String.num_int64(v)
		TYPE_FLOAT:
			return num_to_str(v)
		TYPE_STRING:
			return v
		TYPE_STRING_NAME:
			return String(v)
		TYPE_ARRAY:
			return join(v, ",")
		TYPE_OBJECT:
			if v is JSFunction:
				return "function"
			if v.has_method("toString"):
				return string(v.toString())
			return "[object Object]"
		TYPE_DICTIONARY:
			return "[object Object]"
	return String(v)


static func num_to_str(f: float) -> String:
	if is_nan(f):
		return "NaN"
	if is_inf(f):
		return "Infinity" if f > 0 else "-Infinity"
	if f == floorf(f) and absf(f) < 1e21:
		return String.num_int64(int(f)) if absf(f) < _INT_LIMIT else String.num(f, 0)
	var s: Variant = var_to_str(f)
	if s.contains("e"):
		var a: Variant = absf(f)
		if a >= 1e-6 and a < 1e21:
			s = String.num(f, 20).rstrip("0").trim_suffix(".")
		else:
			var parts: Variant = s.split("e")
			var ex: int = int(parts[1])
			s = parts[0] + "e" + ("+" if ex >= 0 else "-") + string(absi(ex))
	return s


static func to_lower(s: Variant) -> String:
	return String(s).to_lower()


static func to_upper(s: Variant) -> String:
	return String(s).to_upper()


static func str_slice(s: Variant, start: Variant = 0, end: Variant = null) -> String:
	var t: String = String(s)
	var r: Variant = _range(t.length(), start, end)
	return t.substr(r[0], maxi(0, r[1] - r[0]))


static func substr(s: Variant, start: Variant = 0, length: Variant = null) -> String:
	var t: String = String(s)
	var a: int = int(to_num(start))
	if a < 0:
		a = maxi(0, t.length() + a)
	var n: Variant = t.length() - a if length == null else int(to_num(length))
	return t.substr(a, maxi(0, n))


static func substring(s: Variant, start: Variant = 0, end: Variant = null) -> String:
	var t: String = String(s)
	var a: Variant = clampi(int(to_num(start)) if not is_nan_(start) else 0, 0, t.length())
	var b: Variant = t.length() if end == null else clampi(int(to_num(end)) if not is_nan_(end) else 0, 0, t.length())
	if a > b:
		var tmp: Variant = a
		a = b
		b = tmp
	return t.substr(a, b - a)


static func char_at(s: Variant, i: Variant) -> String:
	var t: String = String(s)
	var n: int = int(to_num(i))
	return t[n] if n >= 0 and n < t.length() else ""


static func char_code_at(s: Variant, i: Variant = 0) -> Variant:
	var t: String = String(s)
	var n: int = int(to_num(i))
	return t.unicode_at(n) if n >= 0 and n < t.length() else NAN


static func from_char_code(...codes: Array) -> String:
	var out: String = ""
	for c: Variant in codes:
		out += String.chr(int(to_num(c)))
	return out


static func str_index_of(s: Variant, sub: Variant, from: Variant = 0) -> int:
	var t: String = String(s)
	var start: Variant = clampi(int(to_num(from)), 0, t.length())
	var needle: Variant = string(sub)
	if needle.is_empty():
		return start
	return t.find(needle, start)


static func str_last_index_of(s: Variant, sub: Variant) -> int:
	var needle: Variant = string(sub)
	if needle.is_empty():
		return String(s).length()
	return String(s).rfind(needle)


static func str_includes(s: Variant, sub: Variant) -> bool:
	var needle: Variant = string(sub)
	return needle.is_empty() or String(s).contains(needle)


static func starts_with(s: Variant, sub: Variant, pos: Variant = 0) -> bool:
	return String(s).substr(int(to_num(pos))).begins_with(string(sub))


static func ends_with(s: Variant, sub: Variant) -> bool:
	return String(s).ends_with(string(sub))


static func trim(s: Variant) -> String:
	return String(s).strip_edges()


static func trim_start(s: Variant) -> String:
	return String(s).strip_edges(true, false)


static func trim_end(s: Variant) -> String:
	return String(s).strip_edges(false, true)


static func pad_start(s: Variant, n: Variant, fill: Variant = " ") -> String:
	var t: String = String(s)
	var f: Variant = string(fill)
	while t.length() < int(to_num(n)) and not f.is_empty():
		t = f + t
	return t.right(maxi(int(to_num(n)), String(s).length())) if t.length() > int(to_num(n)) else t


static func pad_end(s: Variant, n: Variant, fill: Variant = " ") -> String:
	var t: String = String(s)
	var f: Variant = string(fill)
	while t.length() < int(to_num(n)) and not f.is_empty():
		t += f
	return t.left(maxi(int(to_num(n)), String(s).length()))


static func repeat(s: Variant, n: Variant) -> String:
	return String(s).repeat(int(to_num(n)))


static func split(s: Variant, sep: Variant = null, limit: Variant = null) -> Array:
	var t: String = String(s)
	var out: Array = []
	if sep == null:
		out = [t]
	elif sep is JSRegExp:
		out = (sep as JSRegExp).split(t)
	elif string(sep).is_empty():
		for ch: Variant in t:
			out.append(ch)
	else:
		for p: Variant in t.split(string(sep)):
			out.append(p)
	if limit != null:
		out = out.slice(0, int(to_num(limit)))
	return out


static func replace(s: Variant, pattern: Variant, replacement: Variant) -> String:
	var t: String = String(s)
	if pattern is JSRegExp:
		return (pattern as JSRegExp).replace(t, replacement)
	var p: Variant = string(pattern)
	var i: Variant = t.find(p)
	if i < 0:
		return t
	var rep: String = string(call_fn(replacement, null, [p, i, t])) if _is_fn(replacement) else string(replacement).replace("$&", p)
	return t.substr(0, i) + rep + t.substr(i + p.length())


static func replace_all(s: Variant, pattern: Variant, replacement: Variant) -> String:
	if pattern is JSRegExp:
		return (pattern as JSRegExp).replace(String(s), replacement)
	return String(s).replace(string(pattern), string(replacement))


static func regex(pattern: String, flags: String = "") -> JSRegExp:
	return JSRegExp.new(pattern, flags)


static func key(k: Variant) -> Variant:
	match typeof(k):
		TYPE_STRING:
			return k
		TYPE_STRING_NAME:
			return String(k)
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_NIL, TYPE_PACKED_BYTE_ARRAY:
			return string(k)
	return k


const OBJECT_CTOR: String = "Object"


static func getp(o: Variant, k: Variant) -> Variant:
	match typeof(o):
		TYPE_DICTIONARY:
			if k is String and k == "constructor" and not o.has("constructor"):
				return OBJECT_CTOR
			return o.get(key(k))
		TYPE_OBJECT:
			if o == null:
				_type_error("Cannot read properties of undefined (reading '%s')" % string(k))
				return null
			return (o as Object).call(&"_js_get", key(k)) if o.has_method(&"_js_get") else _obj_get(o, key(k))
		TYPE_ARRAY:
			if typeof(k) == TYPE_INT or typeof(k) == TYPE_FLOAT:
				var i: int = int(k)
				return o[i] if i >= 0 and i < o.size() else null
			var ks: Variant = string(k)
			if ks == "length":
				return o.size()
			if ks.is_valid_int():
				var j: Variant = ks.to_int()
				return o[j] if j >= 0 and j < o.size() else null
			return null
		TYPE_STRING, TYPE_STRING_NAME:
			var t: String = String(o)
			if typeof(k) == TYPE_INT or typeof(k) == TYPE_FLOAT:
				var i: int = int(k)
				return t[i] if i >= 0 and i < t.length() else null
			if string(k) == "length":
				return t.length()
			return null
		TYPE_NIL, TYPE_PACKED_BYTE_ARRAY:
			_type_error("Cannot read properties of %s (reading '%s')" % [string(o), string(k)])
			return null
	return null


static var _prop_cache: Dictionary = {}
static var _ctor_fields_cache: Dictionary = {}


static func ctor_fields(o: Object) -> Dictionary:
	var s: Script = o.get_script()
	if s == null:
		return {}
	var cached: Variant = _ctor_fields_cache.get(s)
	if cached != null:
		return cached
	var out: Dictionary = {}
	var cur: Script = s
	while cur != null:
		var consts: Dictionary = cur.get_script_constant_map()
		for c: Variant in consts:
			if String(c).begins_with("_CTOR_FIELDS_") and consts[c] is Dictionary:
				out.merge(consts[c])
		cur = cur.get_base_script()
	_ctor_fields_cache[s] = out
	return out


static func has_prop(o: Object, k: String) -> bool:
	var s: Variant = o.get_script()
	var cache_key: Variant = s if s != null else o.get_class()
	var props: Variant = _prop_cache.get(cache_key)
	if props == null:
		props = {}
		for p: Variant in o.get_property_list():
			props[p["name"]] = true
		_prop_cache[cache_key] = props
	return props.has(k)


static func _obj_get(o: Object, k: String) -> Variant:
	if k == "constructor" and o is PSObject:
		return o.get_script()
	if k == "name" and o is Script:
		var gn: String = String((o as Script).get_global_name())
		return gn.trim_prefix("PS") if gn.begins_with("PS") else gn
	k = RENAMED.get(k, k)
	if has_prop(o, k):
		return o.get(k)
	var dyn: Variant = o.get(&"_dyn")
	if dyn is Dictionary and dyn.has(k):
		return dyn[k]
	if o.has_method(k):
		return Callable(o, k)
	return null


static func setp(o: Variant, k: Variant, v: Variant) -> Variant:
	match typeof(o):
		TYPE_DICTIONARY:
			o[key(k)] = v
		TYPE_OBJECT:
			if o == null:
				_type_error("Cannot set properties of undefined (setting '%s')" % string(k))
				return v
			if o.has_method(&"_js_set"):
				o.call(&"_js_set", key(k), v)
				return v
			var ks: String = member(key(k))
			if has_prop(o, ks):
				o.set(ks, v)
				if o is PSObject:
					var po: PSObject = o as PSObject
					po._deleted_keys.erase(ks)
					if v == null:
						po._undef_keys[ks] = true
			else:
				var dyn: Variant = o.get(&"_dyn")
				if dyn is Dictionary:
					dyn[ks] = v
				else:
					_type_error("No se puede añadir la propiedad '%s' a %s" % [ks, o])
		TYPE_ARRAY:
			if string(k) == "length":
				o.resize(int(to_num(v)))
			else:
				var i: int = int(to_num(k))
				if i >= o.size():
					o.resize(i + 1)
				o[i] = v
		_:
			_type_error("Cannot set properties of %s (setting '%s')" % [string(o), string(k)])
	return v


static func del(o: Variant, k: Variant) -> bool:
	match typeof(o):
		TYPE_DICTIONARY:
			o.erase(key(k))
		TYPE_OBJECT:
			if o != null and o.has_method(&"_js_del"):
				o.call(&"_js_del", key(k))
			elif o != null:
				var ks: String = member(key(k))
				var dyn: Variant = o.get(&"_dyn")
				if dyn is Dictionary and dyn.has(ks):
					dyn.erase(ks)
				elif has_prop(o, ks):
					o.set(ks, null)
					if o is PSObject:
						(o as PSObject)._undef_keys.erase(ks)
						(o as PSObject)._deleted_keys[ks] = true
		TYPE_ARRAY:
			var i: int = int(to_num(k))
			if i >= 0 and i < o.size():
				o[i] = null
	return true


static func has_key(o: Variant, k: Variant) -> bool:
	match typeof(o):
		TYPE_DICTIONARY:
			return o.has(key(k))
		TYPE_OBJECT:
			if o == null:
				return false
			if o.has_method(&"_js_has"):
				return o.call(&"_js_has", key(k))
			var ks: String = member(key(k))
			var dyn: Variant = o.get(&"_dyn")
			if dyn is Dictionary and dyn.has(ks):
				return true
			if has_prop(o, ks):
				if o.get(ks) != null:
					return true
				if o is PSObject:
					var po: PSObject = o as PSObject
					if po._deleted_keys.has(ks):
						return false
					return po._undef_keys.has(ks) or ctor_fields(o).has(ks)
				return false
			return o.has_method(ks)
		TYPE_ARRAY:
			var i: int = int(to_num(k))
			return string(k) == "length" or (i >= 0 and i < o.size())
	return false


static func call_method(o: Variant, k: String, args: Array) -> Variant:
	if (o is JSFunction or o is Callable) and (k == "call" or k == "apply"):
		var this_arg: Variant = args[0] if args.size() > 0 else null
		if k == "call":
			return call_fn(o, this_arg, args.slice(1))
		return call_fn(o, this_arg, iter(args[1]) if args.size() > 1 and not nullish(args[1]) else [])
	match typeof(o):
		TYPE_OBJECT:
			if o == null:
				_type_error("Cannot read properties of undefined (reading '%s')" % k)
				return null
			if k == "hasOwnProperty":
				return has_key(o, args[0] if args.size() > 0 else null)
			k = member(k)
			if o.has_method(k):
				return o.callv(k, fit_args(Callable(o, k), args))
			var f: Variant = _obj_get(o, k)
			if f == null:
				_type_error("%s.%s is not a function" % [o, k])
				return null
			return call_fn(f, o, args)
		TYPE_DICTIONARY:
			var f2: Variant = o.get(k)
			if f2 == null:
				return _builtin_method(o, k, args)
			return call_fn(f2, o, args)
		TYPE_ARRAY, TYPE_STRING, TYPE_STRING_NAME, TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			return _builtin_method(o, k, args)
	_type_error("Cannot read properties of %s (reading '%s')" % [string(o), k])
	return null


static func _builtin_method(o: Variant, k: String, args: Array) -> Variant:
	var a0: Variant = args[0] if args.size() > 0 else null
	var a1: Variant = args[1] if args.size() > 1 else null
	if o is Array:
		match k:
			"push": return push(o, args)
			"pop": return o.pop_back()
			"shift": return o.pop_front()
			"unshift": return unshift(o, args)
			"slice": return arr_slice(o, a0 if a0 != null else 0, a1)
			"splice": return splice(o, a0, a1, args.slice(2))
			"indexOf": return index_of(o, a0)
			"includes": return includes(o, a0)
			"join": return join(o, "," if a0 == null else a0)
			"map": return map(o, a0)
			"filter": return filter(o, a0)
			"some": return some(o, a0)
			"every": return every(o, a0)
			"find": return find(o, a0)
			"findIndex": return find_index(o, a0)
			"forEach": for_each(o, a0); return null
			"reduce": return reduce(o, a0, a1) if args.size() > 1 else reduce(o, a0)
			"concat": return concat(o, args)
			"sort": return sort(o, a0)
			"reverse": o.reverse(); return o
			"fill": return fill(o, a0)
			"entries": return entries_of(o)
			"keys": return range(o.size())
			"toString": return string(o)
			"next": return {"value": o.pop_front() if not o.is_empty() else null, "done": o.is_empty() and true}
	elif o is String or o is StringName:
		match k:
			"slice": return str_slice(o, a0 if a0 != null else 0, a1)
			"substr": return substr(o, a0, a1)
			"substring": return substring(o, a0, a1)
			"indexOf": return str_index_of(o, a0, a1 if a1 != null else 0)
			"includes": return str_includes(o, a0)
			"startsWith": return starts_with(o, a0, a1 if a1 != null else 0)
			"endsWith": return ends_with(o, a0)
			"split": return split(o, a0, a1)
			"replace": return replace(o, a0, a1)
			"toLowerCase": return to_lower(o)
			"toUpperCase": return to_upper(o)
			"trim": return trim(o)
			"charAt": return char_at(o, a0)
			"charCodeAt": return char_code_at(o, a0 if a0 != null else 0)
			"toString": return String(o)
	elif is_number(o):
		match k:
			"toString": return string(o)
			"toFixed": return to_fixed(o, a0 if a0 != null else 0)
	elif o is Dictionary:
		match k:
			"hasOwnProperty": return o.has(key(a0))
			"toString": return "[object Object]"
	_type_error("%s.%s is not a function" % [type_of(o), k])
	return null


static func to_fixed(n: Variant, digits: Variant = 0) -> String:
	return String.num(float(to_num(n)), int(to_num(digits))).pad_decimals(int(to_num(digits)))


static func _is_fn(f: Variant) -> bool:
	return f is Callable or f is JSFunction


static func call_fn(f: Variant, this_arg: Variant, args: Array) -> Variant:
	if f is JSFunction:
		return (f as JSFunction).invoke(this_arg, args)
	if f is Callable:
		return (f as Callable).callv(fit_args(f, args))
	_type_error("%s is not a function" % string(f))
	return null


static var _arg_cache: Dictionary = {}


static func release() -> void:
	_prop_cache = {}
	_ctor_fields_cache = {}
	_arg_cache = {}
	_json_cache = {}
	errors = PackedStringArray()


static func fit_args(c: Callable, args: Array) -> Array:
	var limit: Variant = arg_limit(c)
	if limit < 0 or args.size() == limit:
		return args
	if args.size() > limit:
		return args.slice(0, limit)
	var out: Variant = args.duplicate()
	out.resize(limit)
	return out


static func arg_limit(c: Callable) -> int:
	if not c.is_standard():
		return c.get_argument_count()
	var obj: Object = c.get_object()
	if obj == null:
		return -1
	var script: Variant = obj.get_script() if not (obj is Script) else obj
	var key: Variant = "%s:%s" % [script.resource_path if script != null else obj.get_class(), c.get_method()]
	if _arg_cache.has(key):
		return _arg_cache[key]
	var n: Variant = c.get_argument_count()
	var methods: Array = (script as Script).get_script_method_list() if script is Script else obj.get_method_list()
	for m: Variant in methods:
		if m["name"] == c.get_method():
			if int(m["flags"]) & METHOD_FLAG_VARARG:
				n = -1
			break
	_arg_cache[key] = n
	return n


static func invoke(f: Variant, args: Array) -> Variant:
	return call_fn(f, null, args)


static func _type_error(msg: String) -> void:
	push_error("TypeError: " + msg + _where())


static func _where() -> String:
	for fr: Variant in get_stack():
		var src: String = fr["source"]
		if not src.ends_with("/js.gd") and not src.ends_with("/js_function.gd") and not src.ends_with("/js_map.gd"):
			return " @ %s:%d %s" % [src.get_file(), fr["line"], fr["function"]]
	return ""


static var errors: PackedStringArray = PackedStringArray()


static func throw_error(msg: Variant) -> void:
	var m: Variant = string(msg.get("message", "")) if msg is Dictionary else string(msg)
	errors.append(m)
	push_error("Showdown Error: " + m + _where())


static func _range(n: int, start: Variant, end: Variant) -> Array:
	var a: Variant = 0 if start == null else int(to_num(start))
	var b: Variant = n if end == null else int(to_num(end))
	if a < 0:
		a = maxi(0, n + a)
	if b < 0:
		b = maxi(0, n + b)
	return [mini(a, n), mini(b, n)]


static func push(arr: Array, items: Array) -> int:
	arr.append_array(items)
	return arr.size()


static func unshift(arr: Array, items: Array) -> int:
	for i: int in range(items.size() - 1, -1, -1):
		arr.push_front(items[i])
	return arr.size()


static func arr_slice(arr: Array, start: Variant = 0, end: Variant = null) -> Array:
	var r: Variant = _range(arr.size(), start, end)
	return arr.slice(r[0], r[1]) if r[1] > r[0] else []


static func splice(arr: Array, start: Variant, delete_count: Variant = null, items: Array = []) -> Array:
	var n: Variant = arr.size()
	var a: Variant = int(to_num(start)) if start != null else 0
	if a < 0:
		a = maxi(0, n + a)
	a = mini(a, n)
	var dc: Variant = n - a if delete_count == null else clampi(int(to_num(delete_count)), 0, n - a)
	var removed: Variant = arr.slice(a, a + dc)
	for i: Variant in dc:
		arr.remove_at(a)
	for i: int in items.size():
		arr.insert(a + i, items[i])
	return removed


static func index_of(arr: Variant, v: Variant, from: Variant = 0) -> int:
	if arr is String or arr is StringName:
		return str_index_of(arr, v, from)
	for i: int in range(int(to_num(from)), arr.size()):
		if seq(arr[i], v):
			return i
	return -1


static func last_index_of(arr: Array, v: Variant) -> int:
	for i: int in range(arr.size() - 1, -1, -1):
		if seq(arr[i], v):
			return i
	return -1


static func includes(arr: Variant, v: Variant) -> bool:
	if arr is String or arr is StringName:
		return str_includes(arr, v)
	for x: Variant in arr:
		if seq(x, v) or (typeof(x) == TYPE_FLOAT and typeof(v) == TYPE_FLOAT and is_nan(x) and is_nan(v)):
			return true
	return false


static func join(arr: Array, sep: Variant = ",") -> String:
	var parts: PackedStringArray = PackedStringArray()
	for x: Variant in arr:
		parts.append("" if nullish(x) else string(x))
	return string(sep).join(parts)


static func map(arr: Array, f: Variant) -> Array:
	var out: Array = []
	out.resize(arr.size())
	for i: int in arr.size():
		out[i] = call_fn(f, null, [arr[i], i, arr])
	return out


static func filter(arr: Array, f: Variant) -> Array:
	var out: Array = []
	for i: int in arr.size():
		if truthy(call_fn(f, null, [arr[i], i, arr])):
			out.append(arr[i])
	return out


static func some(arr: Array, f: Variant) -> bool:
	for i: int in arr.size():
		if truthy(call_fn(f, null, [arr[i], i, arr])):
			return true
	return false


static func every(arr: Array, f: Variant) -> bool:
	for i: int in arr.size():
		if not truthy(call_fn(f, null, [arr[i], i, arr])):
			return false
	return true


static func find(arr: Array, f: Variant) -> Variant:
	for i: int in arr.size():
		if truthy(call_fn(f, null, [arr[i], i, arr])):
			return arr[i]
	return null


static func find_index(arr: Array, f: Variant) -> int:
	for i: int in arr.size():
		if truthy(call_fn(f, null, [arr[i], i, arr])):
			return i
	return -1


static func for_each(arr: Array, f: Variant) -> void:
	var i: int = 0
	while i < arr.size():
		call_fn(f, null, [arr[i], i, arr])
		i += 1


static func reduce(arr: Array, f: Variant, ...init: Array) -> Variant:
	var i: int = 0
	var acc: Variant
	if init.is_empty():
		if arr.is_empty():
			_type_error("Reduce of empty array with no initial value")
			return null
		acc = arr[0]
		i = 1
	else:
		acc = init[0]
	while i < arr.size():
		acc = call_fn(f, null, [acc, arr[i], i, arr])
		i += 1
	return acc


static func concat(arr: Array, items: Array) -> Array:
	var out: Variant = arr.duplicate()
	for it: Variant in items:
		if it is Array:
			out.append_array(it)
		else:
			out.append(it)
	return out


static func fill(arr: Array, v: Variant) -> Array:
	arr.fill(v)
	return arr


static func entries_of(arr: Array) -> Array:
	var out: Array = []
	for i: int in arr.size():
		out.append([i, arr[i]])
	return out


static func flat(arr: Array) -> Array:
	var out: Array = []
	for x: Variant in arr:
		if x is Array:
			out.append_array(x)
		else:
			out.append(x)
	return out


static func is_array(v: Variant) -> bool:
	return v is Array


static func array_from(src: Variant, f: Variant = null) -> Array:
	var out: Array = iter(src) if not (src is Dictionary and src.has("length")) else range(int(src["length"])).map(func(_i: int) -> Variant: return null)
	if f != null:
		var mapped: Array = []
		for i: int in out.size():
			mapped.append(call_fn(f, null, [out[i], i]))
		return mapped
	return out.duplicate()


static func new_array(args: Array) -> Array:
	if args.size() == 1 and is_number(args[0]):
		var out: Array = []
		out.resize(int(args[0]))
		return out
	return args.duplicate()


static func sort(arr: Array, cmp: Variant = null) -> Array:
	var n: Variant = arr.size()
	if n < 2:
		return arr
	var undef_count: int = 0
	var items: Array = []
	for x: Variant in arr:
		if x == null:
			undef_count += 1
		else:
			items.append(x)
	var sorted: Variant = _merge_sort(items, cmp)
	for i: int in sorted.size():
		arr[i] = sorted[i]
	for i: int in range(sorted.size(), n):
		arr[i] = null
	return arr


static func _less_eq(a: Variant, b: Variant, cmp: Variant) -> bool:
	if cmp == null:
		return string(a) <= string(b)
	var r: Variant = to_num(call_fn(cmp, null, [a, b]))
	return not (r > 0)


static func _merge_sort(items: Array, cmp: Variant) -> Array:
	if items.size() <= 1:
		return items
	var mid: Variant = items.size() / 2
	var left: Variant = _merge_sort(items.slice(0, mid), cmp)
	var right: Variant = _merge_sort(items.slice(mid), cmp)
	var out: Array = []
	var i: int = 0
	var j: int = 0
	while i < left.size() and j < right.size():
		if _less_eq(left[i], right[j], cmp):
			out.append(left[i])
			i += 1
		else:
			out.append(right[j])
			j += 1
	while i < left.size():
		out.append(left[i])
		i += 1
	while j < right.size():
		out.append(right[j])
		j += 1
	return out


static func iter(v: Variant) -> Array:
	match typeof(v):
		TYPE_ARRAY:
			return v
		TYPE_STRING, TYPE_STRING_NAME:
			var out: Array = []
			for ch: Variant in String(v):
				out.append(ch)
			return out
		TYPE_OBJECT:
			if v is JSMap:
				return (v as JSMap).entries()
			if v is JSSet:
				return (v as JSSet).values()
			if v != null and v.has_method(&"_js_iter"):
				return v.call(&"_js_iter")
		TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY:
			return Array(v)
	_type_error("%s is not iterable" % type_of(v))
	return []


static func keys(o: Variant) -> Array:
	match typeof(o):
		TYPE_DICTIONARY:
			return _order_keys(o.keys())
		TYPE_ARRAY:
			return range(o.size()).map(func(i: int) -> String: return string(i))
		TYPE_OBJECT:
			if o == null:
				return []
			if o.has_method(&"_js_keys"):
				return o.call(&"_js_keys")
			var out: Array = []
			for p: Variant in o.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p["name"]).begins_with("_") and o.get(p["name"]) != null:
					out.append(p["name"])
			var dyn: Variant = o.get(&"_dyn")
			if dyn is Dictionary:
				out.append_array(dyn.keys())
			return out
		TYPE_STRING, TYPE_STRING_NAME:
			return range(String(o).length()).map(func(i: int) -> String: return string(i))
	return []


static func _order_keys(ks: Array) -> Array:
	var ints: Array = []
	var rest: Array = []
	for k: Variant in ks:
		var s: Variant = string(k)
		if s.is_valid_int() and int(s) >= 0 and string(int(s)) == s:
			ints.append(s)
		else:
			rest.append(s)
	if ints.is_empty():
		return rest
	ints.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	return ints + rest


static func values(o: Variant) -> Array:
	var out: Array = []
	for k: Variant in keys(o):
		out.append(getp(o, k))
	return out


static func entries(o: Variant) -> Array:
	var out: Array = []
	for k: Variant in keys(o):
		out.append([k, getp(o, k)])
	return out


static func from_entries(list: Variant) -> Dictionary:
	var out: Dictionary = {}
	for e: Variant in iter(list):
		out[key(e[0])] = e[1]
	return out


static func assign(target: Variant, ...sources: Array) -> Variant:
	for src: Variant in sources:
		if nullish(src):
			continue
		for k: Variant in keys(src):
			setp(target, k, getp(src, k))
	return target


static func spread(o: Variant) -> Dictionary:
	var out: Dictionary = {}
	if nullish(o):
		return out
	for k: Variant in keys(o):
		out[k] = getp(o, k)
	return out


static func merge(parts: Array) -> Dictionary:
	var out: Dictionary = {}
	for p: Variant in parts:
		if nullish(p):
			continue
		if p is Dictionary:
			for k: Variant in p:
				out.erase(k)
				out[k] = p[k]
		else:
			for k: Variant in keys(p):
				out.erase(k)
				out[k] = getp(p, k)
	return out


static func deep_clone(v: Variant) -> Variant:
	match typeof(v):
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in v:
				out.append(deep_clone(x))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in v:
				d[k] = deep_clone(v[k])
			return d
		TYPE_OBJECT:
			if v == null or v is JSFunction or not (v is PSObject):
				return v
			PSObject._skip_init = true
			var copy: PSObject = (v as PSObject).get_script().new()
			PSObject._skip_init = false
			for p: Variant in v.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					copy.set(p["name"], deep_clone(v.get(p["name"])))
			return copy
	return v


static func json_stringify(v: Variant, _replacer: Variant = null, indent: Variant = null) -> Variant:
	if v == null or v is JSFunction or v is Callable:
		return null
	return _json(v, "" if indent == null else (" ".repeat(int(indent)) if is_number(indent) else string(indent)), "")


static func _json(v: Variant, ind: String, cur: String) -> String:
	match typeof(v):
		TYPE_NIL, TYPE_PACKED_BYTE_ARRAY:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return string(v)
		TYPE_FLOAT:
			return "null" if is_nan(v) or is_inf(v) else num_to_str(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(String(v))
		TYPE_ARRAY:
			if v.is_empty():
				return "[]"
			var nxt: Variant = cur + ind
			var parts: PackedStringArray = PackedStringArray()
			for x: Variant in v:
				parts.append("null" if (x == null or x is Callable or x is JSFunction) else _json(x, ind, nxt))
			if ind.is_empty():
				return "[" + ",".join(parts) + "]"
			return "[\n" + nxt + (",\n" + nxt).join(parts) + "\n" + cur + "]"
		TYPE_OBJECT, TYPE_DICTIONARY:
			if typeof(v) == TYPE_OBJECT and v != null and v.has_method(&"toJSON"):
				return _json(v.toJSON(), ind, cur)
			var nxt2: Variant = cur + ind
			var parts2: PackedStringArray = PackedStringArray()
			for k: Variant in keys(v):
				var val: Variant = getp(v, k)
				if val == null or val is Callable or val is JSFunction:
					continue
				parts2.append(JSON.stringify(string(k)) + (":" if ind.is_empty() else ": ") + _json(val, ind, nxt2))
			if parts2.is_empty():
				return "{}"
			if ind.is_empty():
				return "{" + ",".join(parts2) + "}"
			return "{\n" + nxt2 + (",\n" + nxt2).join(parts2) + "\n" + cur + "}"
	return "null"


static func json_parse(text: Variant) -> Variant:
	var j: JSON = JSON.new()
	if j.parse(string(text)) != OK:
		throw_error("JSON.parse: " + j.get_error_message())
		return null
	return _from_json(j.data)


static func _from_json(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL:
			return NULL
		TYPE_FLOAT:
			return num(v)
		TYPE_ARRAY:
			var out: Array = []
			for x: Variant in v:
				out.append(_from_json(x))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in v:
				d[k] = _from_json(v[k])
			return d
	return v
