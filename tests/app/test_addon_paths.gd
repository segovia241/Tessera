extends TTest

const ADDONS: PackedStringArray = ["res://addons/tessera_runtime", "res://addons/tessera_pokebw2"]
const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres"]


func run() -> void:
	var files: PackedStringArray = PackedStringArray()
	for root_dir: String in ADDONS:
		_collect(root_dir, files)
	check(files.size() > 50, "addon files found (%d)" % files.size())
	var offending: PackedStringArray = PackedStringArray()
	for path: String in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			var line: String = lines[index]
			if line.contains("res://templates/") and not line.contains("res://assets/"):
				offending.append("%s:%d" % [path, index + 1])
	check(offending.is_empty(), "addon files never point at res://templates/ alone: a created project has the template at res://, so the path is missing there (%s)" % ", ".join(offending.slice(0, 10)))


func _collect(dir: String, out: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in EXTENSIONS:
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(sub), out)
