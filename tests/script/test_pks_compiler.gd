extends TTest

const REFERENCE: String = "res://tests/fixtures/script/pks_reference.json"
const EXAMPLES: String = "res://tests/fixtures/script/noomengine"
const SWITCHES: Dictionary = {"GAME_VERSION": "RUBY", "LANG": "DE"}


func run() -> void:
	_test_reference()
	_test_examples()
	_test_errors()
	_test_output()


func _test_reference() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	check(data is Array, "reference: the Poryscript corpus loads")
	if not (data is Array):
		return
	var total: int = 0
	var bad: int = 0
	var shown: int = 0
	for entry: Dictionary in data:
		for expected: Dictionary in entry["results"]:
			total += 1
			var got: Dictionary = TPksCompiler.compile(str(entry["input"]), {"optimize": expected["optimize"],
				"line_markers": expected["line_markers"], "path": "corpus.pks" if expected["line_markers"] else "",
				"switches": SWITCHES})
			var want_ok: bool = str(expected["err"]).is_empty()
			var same: bool = bool(got["ok"]) == want_ok
			if same and want_ok:
				same = str(got["output"]) == str(expected["out"])
			elif same:
				same = _same_error(str(got["error"]), str(expected["err"]))
			if same:
				continue
			bad += 1
			if shown < 10:
				shown += 1
				print("  --- %s (optimize %s, line markers %s)" % [entry["source"], expected["optimize"], expected["line_markers"]])
				if want_ok and bool(got["ok"]):
					_print_difference(str(expected["out"]), str(got["output"]))
				else:
					print("    expected: ", expected["err"] if not want_ok else "(output)")
					print("    got: ", got["error"] if not bool(got["ok"]) else "(output)")
	check(total > 700, "reference: %d cases" % total)
	check_eq(bad, 0, "reference: the same output or the same error as Poryscript in every case")


func _test_examples() -> void:
	for file: String in ["map_test.pks", "emerald_town.pks", "pokecenter.pks"]:
		var source: String = FileAccess.get_file_as_string(EXAMPLES.path_join(file))
		check(not source.is_empty(), "examples: %s is read" % file)
		var result: Dictionary = TPksCompiler.compile(source, {"line_markers": true, "path": file})
		check(bool(result["ok"]), "examples: %s compiles (%s)" % [file, result["error"]])
		var output: String = str(result["output"])
		check(output.contains("::") and output.contains(".string \""), "examples: %s gives scripts and texts" % file)
	var town: Dictionary = TPksCompiler.compile(FileAccess.get_file_as_string(EXAMPLES.path_join("map_test.pks")))
	check(str(town["output"]).contains("MapTest_MapScripts::") and str(town["output"]).contains("map_script MAP_SCRIPT_ON_TRANSITION"), "examples: map scripts of map_test.pks")
	check(str(town["output"]).contains("goto_if_set FLAG_MAPTEST_RECIBIO_EEVEE"), "examples: a flag condition becomes goto_if_set")


func _test_errors() -> void:
	var cases: Array[Array] = [
		["script A {\n\tlock\n", "line 1: missing closing curly brace for block statement"],
		["script A {\n\tif (flag(FLAG_A {\n\t}\n}\n", "line 2: missing closing ')' for condition operator value"],
		["script A {\n\tbreak\n}\n", "line 2: 'break' statement outside of any break-able scope"],
		["script {\n}\n", "line 1: missing name for script"],
		["\n\nfoo\n", "line 3: could not parse top-level statement for 'foo'"],
		["script A {\n\tmsgbox(\"hi\"\n}\n", "line 2: missing closing parenthesis for command 'msgbox'"],
	]
	for case: Array in cases:
		var result: Dictionary = TPksCompiler.compile(str(case[0]))
		check(not bool(result["ok"]), "errors: %s is refused" % str(case[1]))
		check_eq(str(result["error"]), str(case[1]), "errors: message with its line")
	var program: TPksProgram = TPksProgram.from_source("script A {\n\tlock\n", "res://maps/town.pks")
	check_eq(program.error, "res://maps/town.pks: line 1: missing closing curly brace for block statement", "errors: a program reports file and line")


func _test_output() -> void:
	var source: String = "const LOCALID_GUARD = 3\nscript Town_Guard {\n\tlock\n\tif (flag(FLAG_MET) && var(VAR_STAGE) >= 2) {\n\t\tmsgbox(\"Hello\\nagain.\")\n\t} else {\n\t\tapplymovement(LOCALID_GUARD, moves(walk_left * 2, face_down))\n\t}\n\trelease\n}\n"
	var result: Dictionary = TPksCompiler.compile(source)
	check(bool(result["ok"]), "output: compiles (%s)" % result["error"])
	var output: String = str(result["output"])
	check(output.begins_with("Town_Guard::\n\tlock\n\tgoto_if_set FLAG_MET, Town_Guard_4\n"), "output: scripts are labels with flat commands")
	check(output.contains("\tcompare VAR_STAGE, 2\n\tgoto_if_ge Town_Guard_2\n"), "output: var comparison")
	check(output.contains("\tapplymovement 3, Town_Guard_Movement_0\n"), "output: constants are replaced and moves get a label")
	check(output.contains("Town_Guard_Movement_0:\n\twalk_left\n\twalk_left\n\tface_down\n\tstep_end\n"), "output: inline moves are expanded")
	check(output.contains("Town_Guard_Text_0:\n\t.string \"Hello\\nagain.$\"\n"), "output: inline texts become .string data")
	var plain: Dictionary = TPksCompiler.compile(source, {"optimize": false})
	check(bool(plain["ok"]) and str(plain["output"]) != output, "output: the optimize option changes the order of the chunks")
	var marked: Dictionary = TPksCompiler.compile(source, {"line_markers": true, "path": "town.pks"})
	check(str(marked["output"]).contains("# 3 \"town.pks\"\n\tlock\n"), "output: line markers name the file and line")


static func _same_error(a: String, b: String) -> bool:
	var pattern: RegEx = RegEx.create_from_string("'\\[([^\\]]*)\\]'")
	var match_a: RegExMatch = pattern.search(a)
	var match_b: RegExMatch = pattern.search(b)
	if match_a == null or match_b == null:
		return a == b
	var list_a: Array = Array(match_a.get_string(1).split(" "))
	var list_b: Array = Array(match_b.get_string(1).split(" "))
	list_a.sort()
	list_b.sort()
	return list_a == list_b and pattern.sub(a, "", true) == pattern.sub(b, "", true)


func _print_difference(want: String, got: String) -> void:
	var a: PackedStringArray = want.split("\n")
	var b: PackedStringArray = got.split("\n")
	for i: int in maxi(a.size(), b.size()):
		var x: String = a[i] if i < a.size() else "<end>"
		var y: String = b[i] if i < b.size() else "<end>"
		if x != y:
			print("    line %d\n      expected: %s\n      got: %s" % [i + 1, x.c_escape(), y.c_escape()])
			return
