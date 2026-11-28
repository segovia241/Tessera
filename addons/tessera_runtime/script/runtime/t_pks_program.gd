class_name TPksProgram
extends RefCounted
## A compiled .pks file, ready to run: the pokeemerald script assembly `TPksCompiler` gives (or
## Poryscript, or a `raw` block), read as a list of instructions with labels. Data lines
## (`.string`, `.byte`, `.2byte`) are instructions too. `text`, `movement`, `mart`, `map_scripts`
## and `map_script_table` read what a label holds; `TScriptContext` runs scripts from a label.
## Compile errors are kept in `error` as "file: line N: message".

class Op:
	extends RefCounted
	var op: String = ""
	var args: PackedStringArray = PackedStringArray()
	var line: int = 0


var path: String = ""
var error: String = ""
var source_inc: String = ""
var ops: Array[Op] = []
var labels: Dictionary[String, int] = {}
var mapscripts_labels: PackedStringArray = PackedStringArray()

var _label_indices: Dictionary[int, bool] = {}
var _last_label: String = ""


static func from_source(source: String, file_path: String = "", options: Dictionary = {}) -> TPksProgram:
	var settings: Dictionary = options.duplicate()
	settings["line_markers"] = true
	settings["path"] = file_path if not file_path.is_empty() else "script.pks"
	var result: Dictionary = TPksCompiler.compile(source, settings)
	var program: TPksProgram = TPksProgram.new()
	program.path = file_path
	if not bool(result["ok"]):
		program.error = "%s: %s" % [file_path, result["error"]]
		return program
	program.load_inc(str(result["output"]))
	return program


func load_inc(p_text: String) -> void:
	source_inc = p_text
	var line: int = 0
	for raw_line: String in p_text.split("\n"):
		var s: String = raw_line.strip_edges()
		if s.is_empty():
			continue
		if s.begins_with("# ") and s.contains("\""):
			line = s.substr(2).get_slice(" ", 0).to_int()
			continue
		if s.begins_with("@") or s.begins_with("//"):
			continue
		var colon: int = _label_end(s)
		if colon > 0:
			_last_label = s.substr(0, colon)
			labels[_last_label] = ops.size()
			_label_indices[ops.size()] = true
			s = s.substr(colon + (2 if s.substr(colon, 2) == "::" else 1)).strip_edges()
			if s.is_empty():
				continue
		var space: int = s.find(" ")
		var tab: int = s.find("\t")
		if tab >= 0 and (space < 0 or tab < space):
			space = tab
		var instruction: Op = Op.new()
		instruction.op = s if space < 0 else s.substr(0, space)
		var rest: String = "" if space < 0 else s.substr(space + 1).strip_edges()
		if not rest.is_empty():
			instruction.args = split_args(rest)
		instruction.line = line
		if instruction.op == "map_script" and not instruction.args.is_empty() and not mapscripts_labels.has(_last_label):
			mapscripts_labels.append(_last_label)
		ops.append(instruction)


static func _label_end(s: String) -> int:
	for i: int in s.length():
		var c: String = s[i]
		if c == ":":
			return i if i > 0 else -1
		if not (c == "_" or c == "." or (c >= "0" and c <= "9") or (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c.unicode_at(0) > 127):
			return -1
	return -1


static func split_args(s: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var depth: int = 0
	var in_string: bool = false
	var current: String = ""
	var i: int = 0
	while i < s.length():
		var c: String = s[i]
		if in_string:
			current += c
			if c == "\\" and i + 1 < s.length():
				current += s[i + 1]
				i += 1
			elif c == "\"":
				in_string = false
		elif c == "\"":
			in_string = true
			current += c
		elif c == "(":
			depth += 1
			current += c
		elif c == ")":
			depth -= 1
			current += c
		elif c == "," and depth == 0:
			out.append(current.strip_edges())
			current = ""
		else:
			current += c
		i += 1
	if not current.strip_edges().is_empty() or not out.is_empty():
		out.append(current.strip_edges())
	return out


func has_label(label: String) -> bool:
	return labels.has(label)


func index_of(label: String) -> int:
	return labels.get(label, -1)


func line_at(index: int) -> int:
	return ops[index].line if index >= 0 and index < ops.size() else 0


func text(label: String) -> String:
	if not labels.has(label):
		return ""
	var out: String = ""
	var i: int = labels[label]
	while i < ops.size():
		var instruction: Op = ops[i]
		var op: String = instruction.op
		if not op.begins_with(".") or op == ".align" or op == ".byte" or op == ".2byte" or op == ".4byte":
			break
		out += unquote(" ".join(instruction.args))
		i += 1
		if _label_indices.has(i):
			break
	if out.ends_with("$"):
		out = out.substr(0, out.length() - 1)
	elif out.ends_with("\\0"):
		out = out.substr(0, out.length() - 2)
	return out


static func unquote(s: String) -> String:
	var out: String = s.strip_edges()
	if out.length() >= 2 and out.begins_with("\"") and out.ends_with("\""):
		out = out.substr(1, out.length() - 2)
	return out.replace("\\\"", "\"")


func movement(label: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if not labels.has(label):
		return out
	for i: int in range(labels[label], ops.size()):
		var op: String = ops[i].op
		if op == "step_end":
			break
		out.append(op)
	return out


func mart(label: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if not labels.has(label):
		return out
	for i: int in range(labels[label], ops.size()):
		var instruction: Op = ops[i]
		if instruction.op == ".align":
			continue
		if instruction.op != ".2byte" or instruction.args.is_empty() or instruction.args[0] == "ITEM_NONE":
			break
		out.append(instruction.args[0])
	return out


func map_scripts(label: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	if not labels.has(label):
		return out
	for i: int in range(labels[label], ops.size()):
		var instruction: Op = ops[i]
		if instruction.op != "map_script" or instruction.args.size() < 2:
			break
		out.append(PackedStringArray([instruction.args[0], instruction.args[1]]))
	return out


func map_script_table(label: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	if not labels.has(label):
		return out
	for i: int in range(labels[label], ops.size()):
		var instruction: Op = ops[i]
		if instruction.op != "map_script_2" or instruction.args.size() < 3:
			break
		out.append(PackedStringArray([instruction.args[0], instruction.args[1], instruction.args[2]]))
	return out
