extends SceneTree
## Reloads every script of addons/, app/, templates/ and tools/ so Godot prints their GDScript
## warnings (they only print under the debugger): tools/check_script_warnings.sh


func _initialize() -> void:
	var files: PackedStringArray = PackedStringArray()
	_scan("res://addons", files)
	_scan("res://app", files)
	_scan("res://templates", files)
	_scan("res://tools", files)
	for path: String in files:
		var script: GDScript = GDScript.new()
		script.source_code = FileAccess.get_file_as_string(path)
		script.resource_path = path
		script.reload()
	print("LOADED ", files.size())
	quit()


func _scan(dir: String, out: PackedStringArray) -> void:
	for name: String in DirAccess.get_files_at(dir):
		if name.ends_with(".gd"):
			out.append(dir.path_join(name))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_scan(dir.path_join(sub), out)
